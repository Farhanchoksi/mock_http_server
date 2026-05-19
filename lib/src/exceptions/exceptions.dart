/// Custom exceptions thrown by the [mockforge] mock server.
sealed class MockForgeException implements Exception {
  final String message;
  final Object? cause;

  const MockForgeException(this.message, [this.cause]);

  @override
  String toString() {
    final causeStr = cause != null ? ' (Cause: $cause)' : '';
    return 'MockForgeException: $message$causeStr';
  }
}

/// Thrown when server lifecycle operations (start, stop, configure) fail.
class ServerLifecycleException extends MockForgeException {
  const ServerLifecycleException(super.message, [super.cause]);
}

/// Thrown when the mock response queue is empty and no default fallback response is configured.
class EmptyQueueException extends MockForgeException {
  const EmptyQueueException(super.message);
}

/// Thrown when a WebSocket upgrade, connection, or framing error occurs.
class WebSocketMockException extends MockForgeException {
  const WebSocketMockException(super.message, [super.cause]);
}

/// Thrown when security certificate loading or TLS handshakes fail.
class TlsConfigurationException extends MockForgeException {
  const TlsConfigurationException(super.message, [super.cause]);
}
