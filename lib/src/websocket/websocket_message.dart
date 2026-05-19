import 'dart:async';
import 'dart:io';

import '../models/recorded_request.dart';

/// Represents an active mock WebSocket connection.
/// Provides a broadcast stream of incoming frames, methods to transmit text/binary frames,
/// and helper methods to configure message-triggered auto-replies.
class MockWebSocketConnection {
  final WebSocket _socket;

  /// The HTTP request that initiated the handshake upgrade.
  final RecordedRequest handshakeRequest;

  final StreamController<dynamic> _incomingController =
      StreamController<dynamic>.broadcast();
  final List<dynamic> _receivedMessages = [];
  final List<dynamic Function(dynamic message)> _autoReplyRules = [];

  /// Creates a [MockWebSocketConnection] wrapper.
  MockWebSocketConnection(this._socket, this.handshakeRequest) {
    _socket.listen(
      (message) {
        _receivedMessages.add(message);
        _incomingController.add(message);

        // Process active auto-reply rules
        for (final rule in _autoReplyRules) {
          try {
            final reply = rule(message);
            if (reply != null) {
              send(reply);
            }
          } catch (_) {
            // Suppress errors inside user-provided auto reply builders
          }
        }
      },
      onError: (Object err) {
        if (!_incomingController.isClosed) {
          _incomingController.addError(err);
        }
      },
      onDone: () {
        if (!_incomingController.isClosed) {
          _incomingController.close();
        }
      },
      cancelOnError: true,
    );
  }

  /// Exposes a broadcast stream of all incoming WebSocket messages (String or List<int>).
  Stream<dynamic> get stream => _incomingController.stream;

  /// Returns an immutable history list of all messages received by the server in this connection.
  List<dynamic> get receivedMessages => List.unmodifiable(_receivedMessages);

  /// Transmits a text [String] or binary [List<int>] message frame to the client.
  void send(dynamic message) {
    if (message is String || message is List<int>) {
      _socket.add(message);
    } else {
      throw ArgumentError(
        'Unsupported message type: ${message.runtimeType}. '
        'WebSocket frames must be String or List<int>.',
      );
    }
  }

  /// Appends a dynamic auto-reply rule.
  /// If the [replyBuilder] returns a non-null [String] or [List<int>] in response
  /// to an incoming message, it will be automatically sent back to the client.
  void addAutoReply(dynamic Function(dynamic message) replyBuilder) {
    _autoReplyRules.add(replyBuilder);
  }

  /// Configures a simple static rule where an exact [incomingPattern] message
  /// automatically triggers a [replyContent] message back to the client.
  void addAutoReplyString(String incomingPattern, String replyContent) {
    addAutoReply((msg) => msg == incomingPattern ? replyContent : null);
  }

  /// Gracefully closes the connection socket.
  Future<void> close({int? code, String? reason}) async {
    await _socket.close(code, reason);
  }
}
