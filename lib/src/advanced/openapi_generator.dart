import 'dart:convert';
import '../dispatcher/route_dispatcher.dart';
import '../models/mock_response.dart';

/// Automatically maps OpenAPI 3.0 specifications to [RouteDispatcher] routes.
class OpenApiMockGenerator {
  OpenApiMockGenerator._();

  /// Parses an OpenAPI JSON string and populates the routes of [router].
  static void generateMocks(RouteDispatcher router, String openApiJson) {
    final spec = json.decode(openApiJson) as Map<String, dynamic>;
    final paths = spec['paths'] as Map<String, dynamic>? ?? const {};

    paths.forEach((path, pathItem) {
      if (pathItem is! Map) return;

      // OpenAPI paths can use braces (e.g. /users/{id}). Convert to MockForge style /users/:id
      final normalizedPath =
          path.replaceAllMapped(RegExp(r'\{([a-zA-Z0-9_]+)\}'), (match) {
        return ':${match.group(1)}';
      });

      pathItem.forEach((dynamic methodKey, dynamic methodItem) {
        if (methodItem is! Map) return;

        final method = methodKey.toString();
        final uppercaseMethod = method.toUpperCase();
        final responses =
            methodItem['responses'] as Map<String, dynamic>? ?? const {};

        // Find a default or successful response (typically 200 or 201)
        final successKey = responses.keys.firstWhere(
          (k) => k.startsWith('2'),
          orElse: () =>
              responses.keys.isNotEmpty ? responses.keys.first : '200',
        );

        final responseSpec =
            responses[successKey] as Map<String, dynamic>? ?? const {};
        final content =
            responseSpec['content'] as Map<String, dynamic>? ?? const {};
        final jsonContent =
            content['application/json'] as Map<String, dynamic>? ?? const {};

        // Extract pre-packaged example payload if present
        dynamic bodyPayload = jsonContent['example'] ?? jsonContent['examples'];
        if (bodyPayload == null && jsonContent.containsKey('schema')) {
          bodyPayload = _generateFromSchema(
              jsonContent['schema'] as Map<String, dynamic>);
        }

        final statusCode = int.tryParse(successKey) ?? 200;
        final mockResponse = MockResponse()
            .setStatusCode(statusCode)
            .setHeader('Content-Type', 'application/json')
            .setBody(bodyPayload != null ? json.encode(bodyPayload) : '{}');

        _registerRoute(router, uppercaseMethod, normalizedPath, mockResponse);
      });
    });
  }

  static void _registerRoute(
    RouteDispatcher router,
    String method,
    String path,
    MockResponse response,
  ) {
    switch (method) {
      case 'GET':
        router.get(path, (_) => response);
        break;
      case 'POST':
        router.post(path, (_) => response);
        break;
      case 'PUT':
        router.put(path, (_) => response);
        break;
      case 'DELETE':
        router.delete(path, (_) => response);
        break;
      case 'PATCH':
        router.patch(path, (_) => response);
        break;
      default:
        // Skip unsupported methods
        break;
    }
  }

  static dynamic _generateFromSchema(Map<String, dynamic> schema) {
    final type = schema['type'] as String?;
    if (type == 'object') {
      final properties =
          schema['properties'] as Map<String, dynamic>? ?? const {};
      final result = <String, dynamic>{};
      properties.forEach((key, prop) {
        if (prop is Map) {
          result[key] = _generateFromSchema(prop as Map<String, dynamic>);
        }
      });
      return result;
    } else if (type == 'array') {
      final items = schema['items'] as Map<String, dynamic>? ?? const {};
      return [_generateFromSchema(items)];
    } else if (type == 'string') {
      final example = schema['example'] as String?;
      return example ?? 'mock_string';
    } else if (type == 'integer' || type == 'number') {
      final example = schema['example'] as num?;
      return example ?? 42;
    } else if (type == 'boolean') {
      final example = schema['example'] as bool?;
      return example ?? true;
    }
    return null;
  }
}
