import 'dart:async';

import '../models/mock_response.dart';
import '../models/recorded_request.dart';
import 'middleware.dart';

/// A middleware that validates incoming requests.
/// Halts the pipeline with a `401 Unauthorized` response if validation fails.
class AuthMiddleware extends MockHttpServerMiddleware {
  /// Custom validation logic. Returns `true` if the request is authorized.
  final bool Function(RecordedRequest request) validator;

  /// Optional custom response returned upon validation failure.
  /// Defaults to a standard `401 Unauthorized` JSON payload.
  final MockResponse? unauthorizedResponse;

  /// Creates a custom [AuthMiddleware].
  const AuthMiddleware({
    required this.validator,
    this.unauthorizedResponse,
  });

  /// Factory constructor to validate request by verifying a Bearer token in the `Authorization` header.
  factory AuthMiddleware.bearer(String token) {
    return AuthMiddleware(
      validator: (req) {
        final authHeader =
            req.headers['authorization'] ?? req.headers['Authorization'] ?? '';
        return authHeader == 'Bearer $token';
      },
    );
  }

  /// Factory constructor to validate request by checking for a specific API Key in the headers.
  factory AuthMiddleware.apiKey(String headerName, String expectedValue) {
    return AuthMiddleware(
      validator: (req) {
        final val = req.headers[headerName] ??
            req.headers[headerName.toLowerCase()] ??
            '';
        return val == expectedValue;
      },
    );
  }

  @override
  FutureOr<RecordedRequest> onRequest(RecordedRequest request) {
    if (!validator(request)) {
      final failResponse = unauthorizedResponse ??
          MockResponse()
              .setStatusCode(401)
              .setHeader('Content-Type', 'application/json')
              .setBody(
                  '{"error": "Unauthorized", "message": "Access denied due to invalid credentials."}');

      throw MiddlewareResponseException(failResponse);
    }
    return request;
  }
}
