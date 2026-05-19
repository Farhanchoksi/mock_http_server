import 'dart:collection';
import '../middleware/middleware.dart';
import '../models/mock_response.dart';
import '../models/recorded_request.dart';

/// Implements a simple token-bucket rate limiter.
class RateLimiter extends MockHttpServerMiddleware {
  /// Maximum bucket size (allowable burst).
  final int maxRequests;

  /// Time interval for refreshing the quota bucket.
  final Duration window;

  final Map<String, Queue<int>> _clients = {};

  /// Creates a [RateLimiter] middleware.
  RateLimiter({
    required this.maxRequests,
    required this.window,
  });

  @override
  Future<RecordedRequest> onRequest(RecordedRequest request) async {
    // Simple client identifier (e.g. using IP or falling back to a global key)
    final clientIp = request.headers['host'] ?? 'global_client';
    final now = DateTime.now().millisecondsSinceEpoch;

    final history = _clients.putIfAbsent(clientIp, () => Queue<int>());

    // Purge requests outside the active sliding window
    final boundary = now - window.inMilliseconds;
    while (history.isNotEmpty && history.first < boundary) {
      history.removeFirst();
    }

    if (history.length >= maxRequests) {
      final retryAfterSeconds =
          (window.inSeconds - ((now - history.first) ~/ 1000))
              .clamp(1, window.inSeconds);

      final response = MockResponse()
          .setStatusCode(429)
          .setHeader('Content-Type', 'application/json')
          .setHeader('Retry-After', retryAfterSeconds.toString())
          .setBody(
              '{"error": "Too many requests. Limit exceeded.", "retry_after": $retryAfterSeconds}');

      throw MiddlewareResponseException(response);
    }

    history.addLast(now);
    return request;
  }
}
