import 'dart:async';
import '../models/mock_response.dart';
import '../models/recorded_request.dart';
import 'dispatcher.dart';

/// Callback handler type for a route in [RouteDispatcher].
typedef RouteHandler = FutureOr<MockResponse> Function(RecordedRequest request);

/// Represents a single route mapping an HTTP method and path pattern to a handler.
class MockRoute {
  /// The HTTP method for this route (e.g., 'GET', 'POST', or '*' for all).
  final String method;

  /// The path match pattern. Can be a [String] (supports `/users/:id`) or [RegExp].
  final Pattern pathPattern;

  /// The route callback handler that returns a response.
  final RouteHandler handler;

  const MockRoute({
    required this.method,
    required this.pathPattern,
    required this.handler,
  });

  /// Evaluates whether the incoming [request] matches this route.
  bool matches(RecordedRequest request) {
    // 1. Match HTTP Method
    if (method != '*' && method.toUpperCase() != request.method.toUpperCase()) {
      return false;
    }

    // 2. Match Path
    final path = request.path;
    final pattern = pathPattern;

    if (pattern is RegExp) {
      return pattern.hasMatch(path);
    } else if (pattern is String) {
      return _matchPathTemplate(pattern, path);
    }

    return false;
  }

  bool _matchPathTemplate(String template, String path) {
    final templateSegments =
        template.split('/').where((s) => s.isNotEmpty).toList();
    final pathSegments = path.split('/').where((s) => s.isNotEmpty).toList();

    if (templateSegments.length != pathSegments.length) {
      return false;
    }

    for (int i = 0; i < templateSegments.length; i++) {
      final tSeg = templateSegments[i];
      final pSeg = pathSegments[i];

      if (tSeg.startsWith(':')) {
        // Path parameter placeholder, match anything in this segment
        continue;
      }
      if (tSeg != pSeg) {
        return false;
      }
    }
    return true;
  }
}

/// A [Dispatcher] that routes HTTP requests to callback handlers based on HTTP methods
/// and path matching templates or regular expressions.
class RouteDispatcher implements Dispatcher {
  final List<MockRoute> _routes = [];
  MockResponse? _fallbackResponse;

  /// Creates a [RouteDispatcher].
  RouteDispatcher();

  /// Gets all registered routes.
  List<MockRoute> get routes => List.unmodifiable(_routes);

  /// Registers a custom route.
  void register(String method, Pattern pathPattern, RouteHandler handler) {
    _routes.add(MockRoute(
      method: method,
      pathPattern: pathPattern,
      handler: handler,
    ));
  }

  /// Registers a GET route.
  void get(Pattern pathPattern, RouteHandler handler) =>
      register('GET', pathPattern, handler);

  /// Registers a POST route.
  void post(Pattern pathPattern, RouteHandler handler) =>
      register('POST', pathPattern, handler);

  /// Registers a PUT route.
  void put(Pattern pathPattern, RouteHandler handler) =>
      register('PUT', pathPattern, handler);

  /// Registers a DELETE route.
  void delete(Pattern pathPattern, RouteHandler handler) =>
      register('DELETE', pathPattern, handler);

  /// Registers a PATCH route.
  void patch(Pattern pathPattern, RouteHandler handler) =>
      register('PATCH', pathPattern, handler);

  /// Sets a fallback response if no routes match the incoming request.
  set fallbackResponse(MockResponse? response) {
    _fallbackResponse = response;
  }

  /// Clears all registered routes.
  void clear() {
    _routes.clear();
    _fallbackResponse = null;
  }

  @override
  FutureOr<MockResponse> dispatch(RecordedRequest request) async {
    for (final route in _routes) {
      if (route.matches(request)) {
        return await route.handler(request);
      }
    }

    if (_fallbackResponse != null) {
      return _fallbackResponse!;
    }

    // Default 404 response if no routes are matched and no fallback exists
    return MockResponse()
        .setStatusCode(404)
        .setHeader('Content-Type', 'application/json')
        .setBody(
          '{"error": "Not Found", "message": "No route matches ${request.method} ${request.path}"}',
        );
  }
}

/// Extends [RecordedRequest] with route parameter parsing utilities.
extension PathParamsExtension on RecordedRequest {
  /// Extracts path parameter values from the request path based on a matching path [template].
  ///
  /// Example:
  /// For path `/users/42` and template `/users/:id`, this returns `{'id': '42'}`.
  Map<String, String> pathParameters(String template) {
    final params = <String, String>{};
    final templateSegments =
        template.split('/').where((s) => s.isNotEmpty).toList();
    final pathSegments = path.split('/').where((s) => s.isNotEmpty).toList();

    if (templateSegments.length != pathSegments.length) {
      return params;
    }

    for (int i = 0; i < templateSegments.length; i++) {
      final tSeg = templateSegments[i];
      if (tSeg.startsWith(':')) {
        final name = tSeg.substring(1);
        params[name] = pathSegments[i];
      }
    }
    return params;
  }
}
