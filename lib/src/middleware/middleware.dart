import 'dart:async';

import '../models/mock_response.dart';
import '../models/recorded_request.dart';

/// Base abstract class for defining server middlewares.
/// Middlewares intercept incoming requests and outgoing responses, allowing modifications or
/// short-circuiting the request pipeline.
abstract class MockHttpServerMiddleware {
  /// Creates a [MockHttpServerMiddleware].
  const MockHttpServerMiddleware();

  /// Invoked before the server dispatcher processes the [request].
  /// Returns the request (possibly modified) to proceed, or throws a [MiddlewareResponseException]
  /// to short-circuit and return that response immediately.
  FutureOr<RecordedRequest> onRequest(RecordedRequest request) => request;

  /// Invoked after the dispatcher resolves the response, but before it is sent to the client.
  /// Allows transforming the resolved [response] or injecting custom headers.
  FutureOr<MockResponse> onResponse(
          RecordedRequest request, MockResponse response) =>
      response;
}

/// Thrown by middlewares to halt the request pipeline and return a custom response immediately.
class MiddlewareResponseException implements Exception {
  /// The [MockResponse] to send back to the client.
  final MockResponse response;

  /// Creates a [MiddlewareResponseException] with the specified [response].
  const MiddlewareResponseException(this.response);

  @override
  String toString() {
    return 'MiddlewareResponseException: Pipeline halted with status ${response.statusCode}';
  }
}
