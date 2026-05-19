/// An enterprise-grade, modern HTTP, HTTPS, and WebSocket mock server package
/// designed for Dart and Flutter testing suites.
library mock_http_server;

export 'src/core/mock_web_server.dart';
export 'src/dispatcher/dispatcher.dart';
export 'src/dispatcher/queue_dispatcher.dart';
export 'src/dispatcher/route_dispatcher.dart';
export 'src/exceptions/exceptions.dart';
export 'src/graphql/graphql_matcher.dart';
export 'src/graphql/graphql_request.dart';
export 'src/middleware/auth_middleware.dart';
export 'src/middleware/logger_middleware.dart';
export 'src/middleware/middleware.dart';
export 'src/models/mock_response.dart';
export 'src/models/recorded_request.dart';
export 'src/streaming/sse_handler.dart';
export 'src/tls/tls_manager.dart';
export 'src/websocket/websocket_handler.dart';
export 'src/websocket/websocket_message.dart';

// Client Adapters
export 'src/adapters/dio_adapter.dart';
export 'src/adapters/chopper_interceptor.dart';
export 'src/adapters/graphql_link.dart';

// Expectation Matchers
export 'src/matcher/request_matcher.dart';
export 'src/matcher/test_matchers.dart';

// Security Middlewares
export 'src/security/cors_handler.dart';
export 'src/security/rate_limiter.dart';
export 'src/security/jwt_validator.dart';
export 'src/security/api_key_manager.dart';

// Advanced Mocking
export 'src/advanced/har_converter.dart';
export 'src/advanced/openapi_generator.dart';
export 'src/advanced/json_schema.dart';
export 'src/advanced/faker.dart';
export 'src/advanced/snapshot_tester.dart';

// Observability
export 'src/observability/metrics_collector.dart';
export 'src/observability/dashboard_handler.dart';
