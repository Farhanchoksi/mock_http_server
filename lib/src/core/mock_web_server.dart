import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:typed_data';

import '../dispatcher/dispatcher.dart';
import '../dispatcher/queue_dispatcher.dart';
import '../exceptions/exceptions.dart';
import '../middleware/middleware.dart';
import '../models/mock_response.dart';
import '../models/recorded_request.dart';
import '../utils/throttled_stream.dart';
import 'dart:convert';
import '../observability/dashboard_handler.dart';
import '../observability/metrics_collector.dart';
import '../websocket/websocket_handler.dart';

/// An enterprise-grade, modern HTTP/HTTPS mock server for Dart & Flutter.
///
/// By default, manages a FIFO queue of responses using a [QueueDispatcher].
/// You can replace this behavior by assigning a custom [Dispatcher] (e.g. [RouteDispatcher]).
class MockWebServer {
  final QueueDispatcher _queueDispatcher = QueueDispatcher();
  late Dispatcher _dispatcher;

  HttpServer? _server;
  bool _isSecure = false;

  /// Diagnostics collector monitoring performance metrics.
  final MetricsCollector metrics = MetricsCollector();
  final List<RecordedRequest> _recordedRequests = [];
  final Queue<Completer<RecordedRequest>> _requestCompleters = Queue();
  int _requestCountTaken = 0;

  final List<MockHttpServerMiddleware> _middlewares = [];
  late final WebSocketHandler _webSocketHandler;

  /// Debug mode turns on pretty colored console logging.
  bool debug = false;

  /// Creates a [MockWebServer].
  MockWebServer() {
    _dispatcher = _queueDispatcher;
    _webSocketHandler = WebSocketHandler(this);
  }

  /// Gets the currently assigned dispatcher.
  Dispatcher get dispatcher => _dispatcher;

  /// Replaces the active request dispatcher.
  set dispatcher(Dispatcher newDispatcher) {
    _dispatcher = newDispatcher;
  }

  /// Gets the default queue dispatcher if it is still active.
  /// Throws [ServerLifecycleException] if a custom dispatcher has been set.
  QueueDispatcher get queue {
    if (_dispatcher is QueueDispatcher) {
      return _dispatcher as QueueDispatcher;
    }
    throw ServerLifecycleException(
      'Custom dispatcher is active. Cannot access queue properties.',
    );
  }

  /// Returns the underlying [HttpServer] instance, or null if the server is stopped.
  HttpServer? get serverInstance => _server;

  /// Exposes the server host string. Returns 'localhost' if not started.
  String get host => _server?.address.host ?? 'localhost';

  /// Exposes the server active port. Returns 0 if not started.
  int get port => _server?.port ?? 0;

  /// Exposes the complete server URL (http://host:port/ or https://host:port/).
  /// Throws [ServerLifecycleException] if the server has not been started.
  String get url {
    final s = _server;
    if (s == null) {
      throw ServerLifecycleException(
          'Server is not running. Start the server first.');
    }
    final scheme = _isSecure ? 'https' : 'http';
    return '$scheme://${s.address.host}:${s.port}/';
  }

  /// Gets the total number of incoming requests recorded by the server so far.
  int get requestCount => _recordedRequests.length;

  /// Gets the WebSocket handler associated with this server.
  WebSocketHandler get webSocketHandler => _webSocketHandler;

  /// Appends a [MockResponse] to the FIFO queue.
  /// Helper method that maps directly to the active [QueueDispatcher].
  void enqueue(MockResponse response) {
    queue.enqueue(response);
  }

  /// Configures a fallback default response when the FIFO queue becomes empty.
  /// Helper method that maps directly to the active [QueueDispatcher].
  void defaultResponse(MockResponse? response) {
    queue.defaultResponse = response;
  }

  /// Registers a [MockHttpServerMiddleware] on the server.
  void addMiddleware(MockHttpServerMiddleware middleware) {
    _middlewares.add(middleware);
  }

  /// Removes a registered [MockHttpServerMiddleware].
  void removeMiddleware(MockHttpServerMiddleware middleware) {
    _middlewares.remove(middleware);
  }

  /// Starts the HTTP mock server.
  ///
  /// * [host] defaults to 'localhost' (loopback IPv4 address 127.0.0.1).
  /// * Set [port] to `0` (default) to allocate a random free port.
  /// * Provide [securityContext] to launch as an HTTPS server.
  Future<void> start({
    dynamic host = 'localhost',
    int port = 0,
    SecurityContext? securityContext,
  }) async {
    if (_server != null) {
      throw ServerLifecycleException(
          'Server is already running on port ${_server!.port}');
    }

    dynamic bindAddress = InternetAddress.loopbackIPv4;
    if (host == '::1' || host == InternetAddress.loopbackIPv6) {
      bindAddress = InternetAddress.loopbackIPv6;
    } else if (host is InternetAddress) {
      bindAddress = host;
    } else if (host is String && host != 'localhost') {
      bindAddress = host;
    }

    try {
      if (securityContext != null) {
        _server = await HttpServer.bindSecure(
          bindAddress,
          port,
          securityContext,
          shared: false,
        );
        _isSecure = true;
      } else {
        _server = await HttpServer.bind(
          bindAddress,
          port,
          shared: false,
        );
        _isSecure = false;
      }

      _server!.listen(
        _handleRequest,
        onError: (Object err) {
          if (debug) print('MockWebServer Error: $err');
        },
      );
    } catch (e) {
      throw ServerLifecycleException(
          'Failed to bind server to $bindAddress:$port', e);
    }
  }

  /// Gracefully shutdowns the HTTP server and releases all bound ports.
  Future<void> shutdown() async {
    final s = _server;
    if (s == null) return;
    _server = null;
    await s.close(force: true);

    // Resolve any pending takeRequest completers with an exception
    while (_requestCompleters.isNotEmpty) {
      _requestCompleters.removeFirst().completeError(
            const ServerLifecycleException(
                'Server was shutdown while waiting for request.'),
          );
    }

    _recordedRequests.clear();
    _requestCountTaken = 0;
    _queueDispatcher.clear();
    _webSocketHandler.clear();
    _isSecure = false;
  }

  /// Asynchronously blocks and takes the next request from the recorded collection.
  /// Acts like a FIFO consumer, waiting if no new requests have arrived yet.
  ///
  /// Optional [timeout] restricts how long to wait before throwing a [TimeoutException].
  Future<RecordedRequest> takeRequest({Duration? timeout}) {
    if (_recordedRequests.length > _requestCountTaken) {
      final req = _recordedRequests[_requestCountTaken++];
      return Future.value(req);
    }

    final completer = Completer<RecordedRequest>();
    _requestCompleters.addLast(completer);

    if (timeout != null) {
      return completer.future.timeout(
        timeout,
        onTimeout: () {
          _requestCompleters.remove(completer);
          throw TimeoutException(
            'Timed out waiting for an incoming request after ${timeout.inMilliseconds}ms',
          );
        },
      ).then((req) {
        _requestCountTaken++;
        return req;
      });
    }

    return completer.future.then((req) {
      _requestCountTaken++;
      return req;
    });
  }

  /// Returns the most recently received request without consuming it from the `takeRequest` queue.
  /// Returns `null` if no requests have arrived yet.
  RecordedRequest? peekRequest() {
    if (_recordedRequests.isEmpty) return null;
    return _recordedRequests.last;
  }

  /// Internally parses and dispatches the incoming request.
  Future<void> _handleRequest(HttpRequest request) async {
    late RecordedRequest recordedRequest;
    late MockResponse mockResponse;
    final stopwatch = Stopwatch()..start();
    metrics.recordRequest();

    try {
      // 1. Read Request Body
      final List<int> rawBody = await request.fold<List<int>>(
        [],
        (previous, element) => previous..addAll(element),
      );

      // 2. Parse Headers
      final Map<String, String> headers = {};
      final Map<String, List<String>> headersAll = {};
      request.headers.forEach((name, values) {
        headers[name] = values.join(', ');
        headersAll[name] = List.unmodifiable(values);
      });

      // 3. Create Immutable Request Model
      recordedRequest = RecordedRequest(
        method: request.method,
        uri: request.uri,
        headers: Map.unmodifiable(headers),
        headersAll: Map.unmodifiable(headersAll),
        body: Uint8List.fromList(rawBody),
        timestamp: DateTime.now(),
        isWebSocketHandshake: WebSocketTransformer.isUpgradeRequest(request),
      );

      // Intercept observability dashboard and api endpoints
      if (recordedRequest.path == '/mockforge/dashboard') {
        final res = DashboardHandler.render(this, metrics.toJson());
        await _writeResponse(request, res);
        stopwatch.stop();
        metrics.recordResponse(res.statusCode, stopwatch.elapsed);
        return;
      }
      if (recordedRequest.path == '/mockforge/api/metrics') {
        final res = MockResponse()
            .setStatusCode(200)
            .setHeader('Content-Type', 'application/json')
            .setBody(json.encode(metrics.toJson()));
        await _writeResponse(request, res);
        stopwatch.stop();
        metrics.recordResponse(res.statusCode, stopwatch.elapsed);
        return;
      }

      // 4. Run Before Request Middlewares
      for (final middleware in _middlewares) {
        recordedRequest = await middleware.onRequest(recordedRequest);
      }

      // 5. Check if it's a registered WebSocket path and should upgrade automatically
      if (recordedRequest.isWebSocketHandshake &&
          _webSocketHandler.hasRegisteredHandler(recordedRequest.path)) {
        mockResponse = MockResponse().upgradeToWebSocket();
      } else {
        // Resolve response using the active dispatcher
        mockResponse = await _dispatcher.dispatch(recordedRequest);
      }

      // 6. Run After Response Middlewares
      for (final middleware in _middlewares.reversed) {
        mockResponse =
            await middleware.onResponse(recordedRequest, mockResponse);
      }

      // 7. Record the completed request
      _recordRequest(recordedRequest);

      // 8. Process Connection Disconnect if requested
      if (mockResponse.disconnect) {
        final socket = await request.response.detachSocket();
        socket.destroy();
        return;
      }

      // 9. Process WebSocket Upgrade
      if (mockResponse.isWebSocketUpgrade) {
        await _webSocketHandler.handleUpgrade(
            request, recordedRequest, mockResponse);
        return;
      }

      // 10. Process Standard HTTP response
      await _writeResponse(request, mockResponse);
      stopwatch.stop();
      metrics.recordResponse(mockResponse.statusCode, stopwatch.elapsed);
    } catch (e) {
      if (debug) print('Error handling request: $e');

      // Attempt to return error if not upgraded or closed
      try {
        if (e is MiddlewareResponseException) {
          // A middleware explicitly requested to halt pipeline with a response
          await _writeResponse(request, e.response);
          stopwatch.stop();
          metrics.recordResponse(e.response.statusCode, stopwatch.elapsed);
        } else {
          request.response.statusCode = HttpStatus.internalServerError;
          request.response.headers.contentType = ContentType.json;
          request.response.write('{"error": "${e.toString()}"}');
          await request.response.close();
          stopwatch.stop();
          metrics.recordResponse(
              HttpStatus.internalServerError, stopwatch.elapsed);
        }
      } catch (_) {
        // Suppress secondary socket errors during close
      }
    }
  }

  void _recordRequest(RecordedRequest request) {
    _recordedRequests.add(request);
    if (_requestCompleters.isNotEmpty) {
      _requestCompleters.removeFirst().complete(request);
    }
  }

  Future<void> _writeResponse(
      HttpRequest request, MockResponse mockResponse) async {
    final response = request.response;

    // Apply delay latency simulation
    if (mockResponse.delay != null) {
      await Future<void>.delayed(mockResponse.delay!);
    }

    // Write Status Code
    response.statusCode = mockResponse.statusCode;

    // Write Headers
    mockResponse.headers.forEach((name, values) {
      for (final val in values) {
        response.headers.add(name, val);
      }
    });

    // Write Body bytes/stream with Throttling applied
    Stream<List<int>> stream;
    if (mockResponse.streamedBody != null) {
      stream = mockResponse.streamedBody!;
    } else if (mockResponse.body != null) {
      stream = Stream.value(mockResponse.body!);
    } else {
      stream = const Stream.empty();
    }

    if (mockResponse.throttleBandwidth != null) {
      stream = stream.transform(
          ThrottledStreamTransformer(mockResponse.throttleBandwidth!));
    }

    await response.addStream(stream);
    await response.close();
  }
}
