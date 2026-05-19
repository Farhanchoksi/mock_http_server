import 'dart:async';

import '../dispatcher/dispatcher.dart';
import '../dispatcher/route_dispatcher.dart'; // For RouteHandler type
import '../models/mock_response.dart';
import '../models/recorded_request.dart';
import 'graphql_request.dart';

/// A [Dispatcher] tailored specifically for intercepting and mocking GraphQL endpoints.
/// Routes requests based on GraphQL [operationName] matching.
class GraphQLDispatcher implements Dispatcher {
  final Map<String, RouteHandler> _operations = {};
  MockResponse? _fallbackResponse;

  /// Creates a [GraphQLDispatcher].
  GraphQLDispatcher();

  /// Registers a mocked GraphQL query handler by [operationName].
  void query(String operationName, RouteHandler handler) =>
      register(operationName, handler);

  /// Registers a mocked GraphQL mutation handler by [operationName].
  void mutate(String operationName, RouteHandler handler) =>
      register(operationName, handler);

  /// Registers a general GraphQL handler for a given [operationName].
  void register(String operationName, RouteHandler handler) {
    _operations[operationName] = handler;
  }

  /// Sets a fallback response if a GraphQL request doesn't match any registered operation.
  set fallbackResponse(MockResponse? response) {
    _fallbackResponse = response;
  }

  /// Clears all registered operations.
  void clear() {
    _operations.clear();
    _fallbackResponse = null;
  }

  @override
  FutureOr<MockResponse> dispatch(RecordedRequest request) async {
    final gql = request.graphQL;

    if (gql == null || gql.operationName == null) {
      if (_fallbackResponse != null) return _fallbackResponse!;

      return MockResponse()
          .setStatusCode(400)
          .setHeader('Content-Type', 'application/json')
          .setBody(
            '{"errors": [{"message": "Request is not a valid GraphQL JSON payload, or operationName is missing."}]}',
          );
    }

    final handler = _operations[gql.operationName];
    if (handler != null) {
      return await handler(request);
    }

    if (_fallbackResponse != null) {
      return _fallbackResponse!;
    }

    return MockResponse()
        .setStatusCode(404)
        .setHeader('Content-Type', 'application/json')
        .setBody(
          '{"errors": [{"message": "GraphQL operation \'${gql.operationName}\' is not mocked on the server."}]}',
        );
  }
}
