import 'dart:async';
import '../models/recorded_request.dart';
import '../models/mock_response.dart';

/// An abstract interface representing a component that resolves a [RecordedRequest]
/// into a [MockResponse] on the [MockWebServer].
abstract class Dispatcher {
  const Dispatcher();

  /// Receives a [request] and decides what [MockResponse] to send back.
  /// Can be fully synchronous or asynchronous.
  FutureOr<MockResponse> dispatch(RecordedRequest request);
}
