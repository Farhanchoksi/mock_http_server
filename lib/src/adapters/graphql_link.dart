import 'package:graphql/client.dart';
import '../core/mock_web_server.dart';

/// A custom GraphQL [Link] that transparently intercepts requests
/// and routes all GraphQL client queries to the active [MockWebServer].
class MockHttpServerGraphqlLink extends Link {
  /// The MockWebServer reference to route network calls to.
  final MockWebServer server;

  late final HttpLink _httpLink;

  /// Creates a [MockHttpServerGraphqlLink].
  MockHttpServerGraphqlLink(this.server) {
    _httpLink = HttpLink(server.url);
  }

  @override
  Stream<Response> request(Request request, [NextLink? forward]) {
    // Transparently forward requests straight to the mock server's loopback URL
    return _httpLink.request(request, forward);
  }
}
