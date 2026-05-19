import 'dart:convert';
import '../middleware/middleware.dart';
import '../models/mock_response.dart';
import '../models/recorded_request.dart';

/// Decodes and validates JWT (JSON Web Tokens) expiration and header formatting.
class JwtValidator extends MockHttpServerMiddleware {
  /// Custom issuer validation (optional).
  final String? expectedIssuer;

  /// Creates a [JwtValidator] middleware.
  const JwtValidator({this.expectedIssuer});

  @override
  Future<RecordedRequest> onRequest(RecordedRequest request) async {
    final authHeader = request.headers['authorization'];
    if (authHeader == null || !authHeader.startsWith('Bearer ')) {
      _haltUnauthorized('Missing or malformed Authorization header.');
    }

    final token = authHeader!.substring(7).trim();
    final parts = token.split('.');
    if (parts.length != 3) {
      _haltUnauthorized('Invalid JWT format.');
    }

    try {
      // Decode JWT Payload (segment 2)
      final payloadNormalized = base64Url.normalize(parts[1]);
      final payloadJson = utf8.decode(base64Url.decode(payloadNormalized));
      final payload = json.decode(payloadJson) as Map<String, dynamic>;

      // Check Expiration (exp)
      if (payload.containsKey('exp')) {
        final exp = payload['exp'] as int;
        final nowSeconds = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        if (nowSeconds >= exp) {
          _haltUnauthorized('Token has expired.');
        }
      }

      // Check Issuer (iss)
      if (expectedIssuer != null && payload['iss'] != expectedIssuer) {
        _haltUnauthorized('Token issuer is not allowed.');
      }
    } catch (_) {
      _haltUnauthorized('Failed to decode JWT payload.');
    }

    return request;
  }

  void _haltUnauthorized(String detail) {
    final response = MockResponse()
        .setStatusCode(401)
        .setHeader('Content-Type', 'application/json')
        .setBody('{"error": "Unauthorized", "detail": "$detail"}');
    throw MiddlewareResponseException(response);
  }
}
