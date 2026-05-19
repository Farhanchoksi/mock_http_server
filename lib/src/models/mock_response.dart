import 'dart:convert';
import 'dart:typed_data';

/// Represents a configurable mock response returned by the [MockWebServer].
/// Uses a fluent builder pattern to configure responses easily.
class MockResponse {
  int _statusCode = 200;
  final Map<String, List<String>> _headers = {};
  Uint8List? _body;
  Stream<List<int>>? _streamedBody;
  Duration? _delay;
  int? _throttleBandwidth;
  bool _disconnect = false;
  bool _isWebSocketUpgrade = false;

  /// Creates a default [MockResponse] with a status code of 200 OK.
  MockResponse();

  /// Gets the configured status code.
  int get statusCode => _statusCode;

  /// Gets the configured headers.
  Map<String, List<String>> get headers => Map.unmodifiable(_headers);

  /// Gets the configured raw body.
  Uint8List? get body => _body;

  /// Gets the configured streamed body.
  Stream<List<int>>? get streamedBody => _streamedBody;

  /// Gets the configured latency delay.
  Duration? get delay => _delay;

  /// Gets the configured bandwidth throttle rate (bytes/second).
  int? get throttleBandwidth => _throttleBandwidth;

  /// True if the server should force disconnect the connection instead of sending response.
  bool get disconnect => _disconnect;

  /// True if this response will upgrade the HTTP connection to a WebSocket.
  bool get isWebSocketUpgrade => _isWebSocketUpgrade;

  /// Sets the HTTP status code.
  MockResponse setStatusCode(int code) {
    _statusCode = code;
    return this;
  }

  /// Sets the response body. Accepts either a [String], [Uint8List], or [List<int>].
  MockResponse setBody(dynamic bodyContent) {
    if (bodyContent == null) {
      _body = null;
    } else if (bodyContent is String) {
      _body = Uint8List.fromList(utf8.encode(bodyContent));
    } else if (bodyContent is Uint8List) {
      _body = bodyContent;
    } else if (bodyContent is List<int>) {
      _body = Uint8List.fromList(bodyContent);
    } else {
      throw ArgumentError(
        'Unsupported body content type: ${bodyContent.runtimeType}. '
        'Must be String, Uint8List, or List<int>.',
      );
    }
    _streamedBody = null; // Overwrite stream if regular body is set
    return this;
  }

  /// Sets the body to be a stream of bytes for chunked/SSE responses.
  MockResponse setBodyStream(Stream<List<int>> stream) {
    _streamedBody = stream;
    _body = null; // Overwrite body if stream is set
    return this;
  }

  /// Adds a header to the response.
  MockResponse addHeader(String name, String value) {
    _headers.putIfAbsent(name, () => []).add(value);
    return this;
  }

  /// Sets a header, replacing any existing values for that header.
  MockResponse setHeader(String name, String value) {
    _headers[name] = [value];
    return this;
  }

  /// Sets multiple headers on the response.
  MockResponse setHeaders(Map<String, String> headers) {
    headers.forEach(setHeader);
    return this;
  }

  /// Configures a latency delay before the response is delivered to the client.
  MockResponse withDelay(Duration duration) {
    _delay = duration;
    return this;
  }

  /// Throttle the response bandwidth to [bytesPerSecond] to simulate a slow network.
  MockResponse throttle(int bytesPerSecond) {
    _throttleBandwidth = bytesPerSecond;
    return this;
  }

  /// Simulates a sudden TCP connection disconnect before returning headers or body.
  MockResponse disconnectClient() {
    _disconnect = true;
    return this;
  }

  /// Marks this response as a WebSocket upgrade response.
  MockResponse upgradeToWebSocket() {
    _isWebSocketUpgrade = true;
    return this;
  }
}
