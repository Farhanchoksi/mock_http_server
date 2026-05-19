import '../middleware/middleware.dart';
import '../models/mock_response.dart';
import '../models/recorded_request.dart';

/// Pre-built CORS (Cross-Origin Resource Sharing) middleware handler.
class CorsHandler extends MockHttpServerMiddleware {
  /// Whitelisted origins. Defaults to '*' (allow all).
  final List<String> allowedOrigins;

  /// Permitted HTTP action verbs.
  final List<String> allowedMethods;

  /// Accepted request header fields.
  final List<String> allowedHeaders;

  /// Permits credential tokens across domains.
  final bool allowCredentials;

  /// Creates a [CorsHandler] middleware configurations.
  const CorsHandler({
    this.allowedOrigins = const ['*'],
    this.allowedMethods = const [
      'GET',
      'POST',
      'PUT',
      'DELETE',
      'OPTIONS',
      'PATCH'
    ],
    this.allowedHeaders = const [
      'Content-Type',
      'Authorization',
      'X-Requested-With'
    ],
    this.allowCredentials = true,
  });

  @override
  Future<RecordedRequest> onRequest(RecordedRequest request) async {
    // Intercept OPTIONS requests to handle CORS Preflights instantly
    if (request.method.toUpperCase() == 'OPTIONS') {
      final headers = _corsHeaders(request);
      final response = MockResponse()
          .setStatusCode(204) // No Content for successful preflight
          .setBody('');

      headers.forEach((name, value) {
        response.setHeader(name, value);
      });

      // Halt the normal pipeline execution returning preflight headers
      throw MiddlewareResponseException(response);
    }
    return request;
  }

  @override
  Future<MockResponse> onResponse(
      RecordedRequest request, MockResponse response) async {
    // Append standard CORS headers to other outgoing server responses
    final headers = _corsHeaders(request);
    headers.forEach((name, value) {
      response.setHeader(name, value);
    });
    return response;
  }

  Map<String, String> _corsHeaders(RecordedRequest request) {
    final clientOrigin = request.headers['origin'] ?? '*';
    final origin = allowedOrigins.contains('*')
        ? clientOrigin
        : (allowedOrigins.contains(clientOrigin)
            ? clientOrigin
            : allowedOrigins.first);

    return {
      'Access-Control-Allow-Origin': origin,
      'Access-Control-Allow-Methods': allowedMethods.join(', '),
      'Access-Control-Allow-Headers': allowedHeaders.join(', '),
      if (allowCredentials) 'Access-Control-Allow-Credentials': 'true',
    };
  }
}
