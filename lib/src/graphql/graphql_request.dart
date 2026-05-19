import '../models/recorded_request.dart';

/// Represents parsed metadata from a GraphQL request payload.
class GraphQLRequest {
  /// The raw GraphQL query or mutation block.
  final String? query;

  /// The name of the operation (query/mutation) being executed.
  final String? operationName;

  /// Input variables passed along with the operation.
  final Map<String, dynamic> variables;

  /// Creates a [GraphQLRequest] metadata wrapper.
  const GraphQLRequest({
    this.query,
    this.operationName,
    this.variables = const {},
  });

  /// Extracts GraphQL details from an incoming [RecordedRequest].
  /// Returns `null` if the request is not JSON or does not contain a query.
  static GraphQLRequest? fromRequest(RecordedRequest request) {
    final contentType = request.headers['content-type'] ?? '';
    if (!contentType.contains('application/json')) {
      return null;
    }

    try {
      final body = request.bodyAsJson;
      if (body is Map) {
        final query = body['query'] as String?;
        String? opName = body['operationName'] as String?;
        
        final variables = body['variables'] is Map
            ? Map<String, dynamic>.from(body['variables'] as Map)
            : const <String, dynamic>{};

        // Fallback: If operationName is omitted, parse it using regex from the raw query
        if (opName == null && query != null) {
          opName = _extractOperationName(query);
        }

        return GraphQLRequest(
          query: query,
          operationName: opName,
          variables: variables,
        );
      }
    } catch (_) {
      // Body is not valid JSON or doesn't map to a dictionary
    }
    return null;
  }

  static String? _extractOperationName(String query) {
    // Regex matching: (query|mutation|subscription) OperationName { ... }
    final regExp = RegExp(r'(query|mutation|subscription)\s+([a-zA-Z0-9_]+)');
    final match = regExp.firstMatch(query);
    if (match != null && match.groupCount >= 2) {
      return match.group(2);
    }
    return null;
  }
}

/// Extends [RecordedRequest] to provide easy access to GraphQL metadata.
extension GraphQLRecordedRequestExtension on RecordedRequest {
  /// Resolves the GraphQL payload if the request is standard JSON.
  /// Returns `null` otherwise.
  GraphQLRequest? get graphQL => GraphQLRequest.fromRequest(this);

  /// True if the request has a valid parsed GraphQL payload.
  bool get isGraphQL => graphQL != null;
}
