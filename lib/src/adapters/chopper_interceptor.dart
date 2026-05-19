import 'dart:async';
import 'package:chopper/chopper.dart';
import '../core/mock_web_server.dart';

/// A custom Chopper [RequestInterceptor] that transparently intercepts requests
/// and routes relative or loopback API calls to the active [MockWebServer].
class MockForgeChopperInterceptor implements RequestInterceptor {
  /// The MockWebServer reference to route network calls to.
  final MockWebServer server;

  /// Creates a [MockForgeChopperInterceptor].
  const MockForgeChopperInterceptor(this.server);

  @override
  FutureOr<Request> onRequest(Request request) {
    final originalUri = request.url;
    
    // Redirect relative path routes or localhost calls to the mock server URL
    if (!originalUri.isAbsolute || originalUri.host == 'localhost' || originalUri.host == '127.0.0.1') {
      final cleanPath = originalUri.path.startsWith('/') ? originalUri.path.substring(1) : originalUri.path;
      final query = originalUri.hasQuery ? '?${originalUri.query}' : '';
      
      final newUrl = Uri.parse('${server.url}$cleanPath$query');
      return request.copyWith(uri: newUrl);
    }

    return request;
  }
}
