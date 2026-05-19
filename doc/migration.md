# MockForge Migration Guide

This guide assists in upgrading legacy test setups (e.g. from `mock_web_server` package) to the highly robust, enterprise-ready `mockforge` framework.

---

## Migrating from `mock_web_server`

### 1. Class Initializations

* **Before (mock_web_server):**
  ```dart
  import 'package:mock_web_server/mock_web_server.dart';
  final server = MockWebServer();
  await server.start();
  ```

* **After (mock_forge):**
  ```dart
  import 'package:mockforge/mockforge.dart';
  final server = MockWebServer();
  await server.start();
  ```

---

### 2. Response Builders

* **Before (mock_web_server):**
  ```dart
  server.enqueue(body: '{"status": "ok"}', httpCode: 200, headers: {'content-type': 'application/json'});
  ```

* **After (mock_forge):** (Employs a fluent, type-safe builder design pattern)
  ```dart
  server.enqueue(MockResponse()
      .setStatusCode(200)
      .setHeader('Content-Type', 'application/json')
      .setBody('{"status": "ok"}'));
  ```

---

### 3. Queue vs Routing

If your test suite uses path routing instead of standard queues, map it directly to `RouteDispatcher`:

* **Before (mock_web_server):**
  ```dart
  server.registerHandler((request) {
    if (request.uri.path == '/status') {
      return MockResponse()..write('OK');
    }
  });
  ```

* **After (mock_forge):** (Separates concern cleanly into dedicated router classes)
  ```dart
  final router = RouteDispatcher();
  server.dispatcher = router;

  router.get('/status', (request) => MockResponse().setBody('OK'));
  ```
