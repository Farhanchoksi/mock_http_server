import 'dart:async';
import 'dart:collection';

import '../exceptions/exceptions.dart';
import '../models/mock_response.dart';
import '../models/recorded_request.dart';
import 'dispatcher.dart';

/// A [Dispatcher] that resolves requests using a First-In-First-Out (FIFO) queue
/// of [MockResponse]s. Falls back to [defaultResponse] if the queue is empty.
class QueueDispatcher implements Dispatcher {
  final Queue<MockResponse> _queue = Queue<MockResponse>();
  MockResponse? _defaultResponse;

  /// Creates a [QueueDispatcher].
  QueueDispatcher();

  /// Gets the number of responses currently waiting in the queue.
  int get queueCount => _queue.length;

  /// Adds a response to the end of the queue.
  void enqueue(MockResponse response) {
    _queue.addLast(response);
  }

  /// Sets the default fallback response when the queue is empty.
  set defaultResponse(MockResponse? response) {
    _defaultResponse = response;
  }

  /// Gets the currently configured default response.
  MockResponse? get defaultResponse => _defaultResponse;

  /// Clears all enqueued responses and resets the default response.
  void clear() {
    _queue.clear();
    _defaultResponse = null;
  }

  @override
  FutureOr<MockResponse> dispatch(RecordedRequest request) {
    if (_queue.isNotEmpty) {
      return _queue.removeFirst();
    }
    
    if (_defaultResponse != null) {
      return _defaultResponse!;
    }

    throw EmptyQueueException(
      'No responses enqueued in the mock server queue, '
      'and no default fallback response is configured for: ${request.method} ${request.path}',
    );
  }
}
