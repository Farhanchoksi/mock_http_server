import 'dart:convert';
import 'dart:typed_data';

/// Immutable model representing an HTTP request captured by the [MockWebServer].
class RecordedRequest {
  /// The HTTP request method (e.g. 'GET', 'POST', 'DELETE').
  final String method;

  /// The full [Uri] of the incoming request.
  final Uri uri;

  /// The headers of the request represented as a flat [Map] of [String] keys and values.
  /// If a header contains multiple values, this map contains the first one.
  final Map<String, String> headers;

  /// The raw headers of the request preserving all multiple values per key.
  final Map<String, List<String>> headersAll;

  /// The raw request body as bytes.
  final Uint8List body;

  /// The precise timestamp when this request reached the server.
  final DateTime timestamp;

  /// True if the request is trying to upgrade to a WebSocket connection.
  final bool isWebSocketHandshake;

  /// Returns the path portion of the request [uri] (e.g. '/api/users').
  String get path => uri.path;

  /// Returns the parsed query parameter [Map] of the request [uri].
  Map<String, String> get queryParameters => uri.queryParameters;

  /// Creates a [RecordedRequest] instance.
  const RecordedRequest({
    required this.method,
    required this.uri,
    required this.headers,
    required this.headersAll,
    required this.body,
    required this.timestamp,
    this.isWebSocketHandshake = false,
  });

  /// Decodes the raw [body] bytes into a [String] using UTF-8.
  String get bodyAsString => utf8.decode(body);

  /// Decodes the UTF-8 body string into a dynamic JSON object/list.
  dynamic get bodyAsJson => json.decode(bodyAsString);

  @override
  String toString() {
    return 'RecordedRequest(method: $method, path: $path, bodyBytes: ${body.length}, isWebSocket: $isWebSocketHandshake)';
  }
}
