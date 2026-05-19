import 'dart:async';
import 'dart:convert';

import '../models/mock_response.dart';

/// Represents a single event frame emitted in a Server-Sent Events (SSE) connection stream.
class SseEvent {
  /// Unique identifier of the event. Useful for reconnection tracking.
  final String? id;

  /// Optional event name representing the custom event type (e.g. 'update', 'message').
  final String? event;

  /// Raw text data payload of the event.
  final String data;

  /// Reconnection timeout in milliseconds.
  final Duration? retry;

  /// Creates an [SseEvent] frame.
  const SseEvent({
    required this.data,
    this.id,
    this.event,
    this.retry,
  });

  /// Serializes the event frame into a UTF-8 list of bytes compliant with HTML5 SSE guidelines.
  List<int> toBytes() {
    final buffer = StringBuffer();
    if (id != null) {
      buffer.write('id: $id\n');
    }
    if (event != null) {
      buffer.write('event: $event\n');
    }
    if (retry != null) {
      buffer.write('retry: ${retry!.inMilliseconds}\n');
    }
    
    // Multiple line data formatting
    for (final line in data.split('\n')) {
      buffer.write('data: $line\n');
    }
    buffer.write('\n'); // Event delimiter

    return utf8.encode(buffer.toString());
  }
}

/// Helper utility to construct a chunked, persistent [MockResponse]
/// populated with a Server-Sent Events (SSE) stream.
class SseResponseBuilder {
  SseResponseBuilder._();

  /// Converts a stream of [SseEvent]s into a streaming [MockResponse]
  /// with standard HTTP headers (`text/event-stream`, `keep-alive`, etc.).
  static MockResponse build(Stream<SseEvent> eventStream) {
    final byteStream = eventStream.map((event) => event.toBytes());

    return MockResponse()
        .setStatusCode(200)
        .setHeader('Content-Type', 'text/event-stream; charset=utf-8')
        .setHeader('Cache-Control', 'no-cache')
        .setHeader('Connection', 'keep-alive')
        .setHeader('X-Accel-Buffering', 'no') // Inhibit proxy buffering
        .setBodyStream(byteStream);
  }
}
