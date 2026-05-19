import 'package:test/test.dart';
import '../core/mock_web_server.dart';
import '../models/recorded_request.dart';
import 'request_matcher.dart';

/// Standard expectation helper checking if a recorded request matches specific rules.
/// Throws a [TestFailure] if no matching request has been received.
Future<void> expectRequest(MockWebServer server, RequestMatcher matcher) async {
  final request = server.peekRequest();
  if (request == null) {
    throw TestFailure(
        'Assertion Failed: No request was recorded by the server.');
  }
  if (!matcher.matches(request)) {
    throw TestFailure(
      'Assertion Failed: The recorded request did not match configured expectations.\n'
      'Method: ${request.method}\n'
      'Path: ${request.path}\n'
      'Query: ${request.uri.queryParameters}',
    );
  }
}

/// Dynamic structural check validating matching key-values inside raw JSON payloads.
void expectJsonBody(
    RecordedRequest request, Map<String, dynamic> expectedJson) {
  try {
    final bodyNormalized = request.bodyAsJson;
    if (bodyNormalized is! Map) {
      throw TestFailure(
          'Assertion Failed: Body payload is not a JSON Map structure.');
    }

    expectedJson.forEach((key, val) {
      if (bodyNormalized[key] != val) {
        throw TestFailure(
          'Assertion Failed: JSON payload key mismatch.\n'
          'Key: "$key"\n'
          'Expected: $val\n'
          'Received: ${bodyNormalized[key]}',
        );
      }
    });
  } catch (e) {
    if (e is TestFailure) rethrow;
    throw TestFailure(
        'Assertion Failed: Failed to parse body payload as JSON: $e');
  }
}

/// Blocks asynchronously until a request is received, or throws [TimeoutException]
/// after the specified [timeout] window.
Future<RecordedRequest> waitForRequest(
  MockWebServer server, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  return server.takeRequest(timeout: timeout);
}
