import 'dart:io';

import '../core/mock_web_server.dart';
import '../exceptions/exceptions.dart';
import '../models/mock_response.dart';
import '../models/recorded_request.dart';
import 'websocket_message.dart';

/// Handler type invoked when a client successfully connects over WebSockets.
typedef WebSocketConnectionHandler = void Function(
    MockWebSocketConnection connection);

/// Manages and routes WebSocket handshake upgrades for the [MockWebServer].
class WebSocketHandler {
  final Map<String, WebSocketConnectionHandler> _handlers = {};
  final List<MockWebSocketConnection> _activeConnections = [];

  /// Creates a [WebSocketHandler].
  WebSocketHandler(MockWebServer server);

  /// Checks if a WebSocket connection handler is registered for the specified [path].
  bool hasRegisteredHandler(String path) {
    return _handlers.containsKey(path);
  }

  /// Registers a [handler] to manage WebSocket connections initiated at [path].
  void register(String path, WebSocketConnectionHandler handler) {
    _handlers[path] = handler;
  }

  /// Clears all route registrations and aggressively closes all active connections.
  void clear() {
    _handlers.clear();
    for (final conn in _activeConnections) {
      try {
        conn.close();
      } catch (_) {
        // Suppress secondary socket errors during close
      }
    }
    _activeConnections.clear();
  }

  /// Upgrades an active HTTP [request] to WebSocket, tracks it, and runs the registered callback.
  Future<void> handleUpgrade(
    HttpRequest request,
    RecordedRequest recorded,
    MockResponse response,
  ) async {
    final handler = _handlers[recorded.path];
    if (handler == null) {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }

    try {
      final socket = await WebSocketTransformer.upgrade(request);
      final connection = MockWebSocketConnection(socket, recorded);
      _activeConnections.add(connection);

      handler(connection);
    } catch (e) {
      throw WebSocketMockException(
        'Failed to upgrade HTTP connection to WebSocket at ${recorded.path}',
        e,
      );
    }
  }
}
