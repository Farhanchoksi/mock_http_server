# MockHttpServer

**Created and Maintained by Farhan Choksi**

[![MockHttpServer CI](https://github.com/Farhanchoksi/mock_http_server/actions/workflows/ci.yml/badge.svg)](https://github.com/Farhanchoksi/mock_http_server)
[![pub package](https://img.shields.io/pub/v/mock_http_server.svg)](https://pub.dev/packages/mock_http_server)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://opensource.org/licenses/MIT)

An enterprise-grade, modern HTTP, HTTPS, and WebSocket mock server package built for Dart 3 and Flutter. Inspired by Square's MockWebServer and `mock_web_server`, redesigned with robust modern Dart APIs, full null safety, extensible route dispatchers, middleware systems, and advanced network simulation utilities.

---

## Key Features

🚀 **HTTP Mock Server** – Deploy loopback servers on static or random ports with IPv4 and IPv6 support. Expose hosts, ports, and dynamic URLs instantly.  
🔄 **FIFO Queue & Defaults** – Traditional First-In-First-Out response matching with configurable fallback responses.  
🛣️ **Route-Based Dispatcher** – Route HTTP requests using exact matches, path templates (`/users/:id`), regular expressions, and query filtering.  
🔐 **HTTPS / TLS Support** – Full HTTPS mock server support out of the box. Supply your own `SecurityContext` or utilize the pre-bundled self-signed testing certificate.  
🔌 **WebSocket upgrades** – Mock real-time full-duplex communication paths, monitor stream packets, and register automatic, rule-based message echos.  
📈 **Streaming & SSE (Server-Sent Events)** – Simulate chunked downloads, long-lived streams, and HTML5 event source tickers with ease.  
🕸️ **GraphQL mocking** – Automatic GraphQL operational extraction! Dispatch and match mocks based on `operationName` and queries.  
🛡️ **Chained Middleware** – Stack filters before requests and after responses. Perform header additions, validate credentials, and halt requests.  
🎨 **Colored Logger** – Pretty colored terminal logging to simplify local server debug sessions.  
🎛️ **Artificial Network Control** – Add latency delays, throttle bandwidth (e.g. 56Kbps dial-up, slow 3G), or simulate instant TCP disconnects.  
🎯 **Modern Dart 3** – Full Dart 3 capabilities (sealed exceptions, extension-based path parameters, record structures) and 100% sound null safety.

---

## Installation

Add `mockforge` to your project's development dependencies:

```yaml
dev_dependencies:
  mockforge: ^1.0.0
```

And run:

```bash
dart pub get
```

---

## Getting Started

### 1. Traditional Queue-Based Mocking
Perfect for unit tests where the request-response order is deterministic.

```dart
import 'package:http/http.dart' as http;
import 'package:mockforge/mockforge.dart';
import 'package:test/test.dart';

void main() async {
  final server = MockWebServer();
  await server.start(); // Dynamic port allocation

  // Enqueue responses
  server.enqueue(MockResponse().setStatusCode(200).setBody('{"hello": "world"}'));
  server.enqueue(MockResponse().setStatusCode(404));

  // Client requests
  final response1 = await http.get(Uri.parse(server.url));
  print(response1.body); // {"hello": "world"}

  final response2 = await http.get(Uri.parse(server.url));
  print(response2.statusCode); // 404

  // Assert request details
  final recorded = await server.takeRequest();
  expect(recorded.path, '/');
  expect(recorded.method, 'GET');

  await server.shutdown();
}
```

### 2. Route & Path Dispatcher
For routing requests dynamically based on paths, parameters, or methods.

```dart
import 'package:mockforge/mockforge.dart';

void main() async {
  final server = MockWebServer();
  final router = RouteDispatcher();
  server.dispatcher = router;

  // Exact Match
  router.get('/api/v1/status', (request) {
    return MockResponse().setStatusCode(200).setBody('{"healthy": true}');
  });

  // Path parameters segment extraction (/api/users/42)
  router.get('/api/users/:id', (request) {
    final params = request.pathParameters('/api/users/:id');
    final userId = params['id'];
    return MockResponse().setBody('{"user_id": "$userId"}');
  });

  // Regex paths matching
  router.post(RegExp(r'/items/\d+'), (request) {
    return MockResponse().setStatusCode(201).setBody('{"status": "created"}');
  });

  await server.start();
}
```

### 3. Middleware & Colored Logger
Add logging and token-based protection to your local server.

```dart
final server = MockWebServer();

// Colored logs on every request/response transition
server.addMiddleware(const LoggingMiddleware(printHeaders: true));

// Force authorization headers checking
server.addMiddleware(AuthMiddleware.bearer('super-secret-token-xyz'));
```

### 4. Advanced Network Control
Simulate bandwidth restrictions, delay start times, or abruptly terminate sockets.

```dart
// Introduce a 500ms delay and restrict download rate to 10 KB/s
final response = MockResponse()
    .setStatusCode(200)
    .setBody('A' * 100000)
    .withDelay(Duration(milliseconds: 500))
    .throttle(10240); // 10,240 bytes per second

// Simulate a sudden server disconnect
final disconnectResponse = MockResponse().disconnectClient();
```

### 5. WebSockets Upgrade & Echo Rules
Configure WebSockets paths and establish automated reply triggers.

```dart
server.webSocketHandler.register('/ws/feed', (connection) {
  // Transmit frame to client immediately on connection
  connection.send('Stream opened');

  // If client sends 'ping', auto respond with 'pong'
  connection.addAutoReplyString('ping', 'pong');

  // Stream listener
  connection.stream.listen((message) {
    print('WebSocket message: $message');
  });
});
```

### 6. GraphQL Interceptor
Extract operation names dynamically and serve mocked responses.

```dart
final gqlRouter = GraphQLDispatcher();
server.dispatcher = gqlRouter;

gqlRouter.query('FetchUserProfile', (request) {
  final variables = request.graphQL?.variables;
  return MockResponse().setBody('{"data": {"user": {"name": "Gulam"}}}');
});
```

### 7. Server-Sent Events (SSE)
Expose streaming event tickers cleanly using `SseResponseBuilder`.

```dart
router.get('/api/ticks', (request) {
  final controller = StreamController<SseEvent>();
  
  // Emit ticking frames
  controller.add(SseEvent(event: 'tick', data: 'One'));
  controller.add(SseEvent(event: 'tick', data: 'Two'));
  controller.close();

  return SseResponseBuilder.build(controller.stream);
});
```

---

## Verification & Tests

To view complete verification coverage, explore the `test/` directory.

Run package unit and integration tests locally:

```bash
dart test
```

Explore comprehensive usage examples in the `example/` folder, which highlights full integrations inside `Dio`, standard `http`, widget tests (`testWidgets`), and full Flutter E2E integration test runs.

---

## License

MockHttpServer is licensed under the MIT License. See [LICENSE](LICENSE) for more information.
