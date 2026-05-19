import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import '../core/mock_web_server.dart';

/// A custom Dio [HttpClientAdapter] that transparently intercepts requests
/// and routes relative or loopback API calls to the active [MockWebServer].
class MockHttpServerDioAdapter implements HttpClientAdapter {
  /// The MockWebServer reference to route network calls to.
  final MockWebServer server;

  /// If true, rewrites all absolute URLs to redirect to the mock server loopback.
  final bool redirectAll;

  final HttpClientAdapter _delegate = IOHttpClientAdapter();

  /// Creates a [MockHttpServerDioAdapter].
  MockHttpServerDioAdapter(this.server, {this.redirectAll = true});

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    final originalUri = options.uri;

    // Redirect relative path routes, localhost calls, or all requests to loopback
    if (redirectAll ||
        !originalUri.isAbsolute ||
        originalUri.host == 'localhost' ||
        originalUri.host == '127.0.0.1') {
      final cleanPath = originalUri.path.startsWith('/')
          ? originalUri.path.substring(1)
          : originalUri.path;
      final query = originalUri.hasQuery ? '?${originalUri.query}' : '';

      options.path = '${server.url}$cleanPath$query';
    }

    return _delegate.fetch(options, requestStream, cancelFuture);
  }

  @override
  void close({bool force = false}) {
    _delegate.close(force: force);
  }
}
