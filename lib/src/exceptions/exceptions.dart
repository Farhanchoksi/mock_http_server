/// Custom exceptions thrown by the [mock_http_server] mock server.
sealed class MockHttpServerException implements Exception {
  final String message;
  final Object? cause;

  const MockHttpServerException(this.message, [this.cause]);

  @override
  String toString() {
    final causeStr = cause != null ? ' (Cause: $cause)' : '';
    return 'MockHttpServerException: $message$causeStr';
  }
}

/// Thrown when server lifecycle operations (start, stop, configure) fail.
class ServerLifecycleException extends MockHttpServerException {
  const ServerLifecycleException(super.message, [super.cause]);
}

/// Thrown when the mock response queue is empty and no default fallback response is configured.
class EmptyQueueException extends MockHttpServerException {
  const EmptyQueueException(super.message);
}

/// Thrown when a WebSocket upgrade, connection, or framing error occurs.
class WebSocketMockException extends MockHttpServerException {
  const WebSocketMockException(super.message, [super.cause]);
}

/// Thrown when security certificate loading or TLS handshakes fail.
class TlsConfigurationException extends MockHttpServerException {
  const TlsConfigurationException(super.message, [super.cause]);
}
