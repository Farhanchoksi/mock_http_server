import 'dart:async';

import '../models/mock_response.dart';
import '../models/recorded_request.dart';
import '../utils/ansi_colors.dart';
import 'middleware.dart';

/// A middleware that prints incoming requests and outgoing responses
/// with gorgeous ANSI colored console formats.
class LoggingMiddleware extends MockHttpServerMiddleware {
  /// Whether to print request headers along with the path.
  final bool printHeaders;

  /// Custom logging output stream. Defaults to printing to the standard console.
  final void Function(String message)? logger;

  /// Creates a [LoggingMiddleware].
  const LoggingMiddleware({
    this.printHeaders = false,
    this.logger,
  });

  void _log(String message) {
    if (logger != null) {
      logger!(message);
    } else {
      print(message);
    }
  }

  @override
  FutureOr<RecordedRequest> onRequest(RecordedRequest request) {
    final timestamp = AnsiColors.colorize(
        '[${DateTime.now().toLocal().toIso8601String().substring(11, 23)}]',
        AnsiColors.dim);
    final method = AnsiColors.colorizeMethod(request.method);
    final path = AnsiColors.colorize(request.path, AnsiColors.bold);

    _log('$timestamp → $method $path');

    if (printHeaders && request.headers.isNotEmpty) {
      request.headers.forEach((key, val) {
        _log('    ${AnsiColors.colorize(key, AnsiColors.dim)}: $val');
      });
    }

    return request;
  }

  @override
  FutureOr<MockResponse> onResponse(
      RecordedRequest request, MockResponse response) {
    final status = AnsiColors.colorizeStatus(response.statusCode);
    final method = AnsiColors.colorizeMethod(request.method);
    final path = AnsiColors.colorize(request.path, AnsiColors.bold);

    String flags = '';
    if (response.delay != null) {
      flags += AnsiColors.colorize(
          ' [delay: ${response.delay!.inMilliseconds}ms]', AnsiColors.yellow);
    }
    if (response.throttleBandwidth != null) {
      flags += AnsiColors.colorize(
          ' [throttle: ${response.throttleBandwidth} B/s]', AnsiColors.magenta);
    }
    if (response.disconnect) {
      flags += AnsiColors.colorize(' [force disconnect]', AnsiColors.red);
    }

    _log('← $status $method $path$flags');
    return response;
  }
}
