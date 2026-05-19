import '../middleware/middleware.dart';
import '../models/mock_response.dart';
import '../models/recorded_request.dart';

/// Manages registered API Keys and enforces authorization scopes.
class ApiKeyManager extends MockHttpServerMiddleware {
  /// Custom HTTP header field carrying the API Key. Defaults to `X-API-KEY`.
  final String keyHeaderName;

  final Map<String, List<String>> _registeredKeys = {};

  /// Creates a [ApiKeyManager] middleware.
  ApiKeyManager({this.keyHeaderName = 'x-api-key'});

  /// Registers a new api key along with its authorized scopes.
  void registerKey(String apiKey, List<String> scopes) {
    _registeredKeys[apiKey] = List.unmodifiable(scopes);
  }

  /// Revokes access for a registered API key.
  void revokeKey(String apiKey) {
    _registeredKeys.remove(apiKey);
  }

  @override
  Future<RecordedRequest> onRequest(RecordedRequest request) async {
    final providedKey = request.headers[keyHeaderName.toLowerCase()];
    if (providedKey == null) {
      _haltForbidden('Missing API Key in header "$keyHeaderName".');
    }

    if (!_registeredKeys.containsKey(providedKey)) {
      _haltForbidden('Invalid or expired API Key.');
    }

    return request;
  }

  /// Helper to enforce custom scopes checks dynamically inside route handlers.
  bool hasScope(String apiKey, String scope) {
    final scopes = _registeredKeys[apiKey];
    return scopes != null && scopes.contains(scope);
  }

  void _haltForbidden(String detail) {
    final response = MockResponse()
        .setStatusCode(403)
        .setHeader('Content-Type', 'application/json')
        .setBody('{"error": "Forbidden", "detail": "$detail"}');
    throw MiddlewareResponseException(response);
  }
}
