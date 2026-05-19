# MockForge Cookbook Recipes

This cookbook provides copy-paste ready recipes to solve common testing and mocking requirements.

---

## 1. Simulating Loading States in Widget Tests
Using delay parameters to test loaders, busy widgets, or timing constraints:

```dart
testWidgets('shows circular loader then loads list data', (tester) async {
  final server = MockWebServer();
  await server.start();

  // Return list with a 300ms latency delay
  server.enqueue(MockResponse()
      .setStatusCode(200)
      .setBody('[{"id": 1, "title": "Mock Task"}]')
      .withDelay(Duration(milliseconds: 300)));

  // Pump your widget referencing server.url ...
  await tester.pumpWidget(MyTodoApp(apiUrl: server.url));

  // Assert loader is visible
  expect(find.byType(CircularProgressIndicator), findsOneWidget);

  // Trigger frame transition after delay
  await tester.pump(Duration(milliseconds: 350));

  // Assert loader disappeared and items show
  expect(find.byType(CircularProgressIndicator), findsNothing);
  expect(find.text('Mock Task'), findsOneWidget);

  await server.shutdown();
});
```

---

## 2. Dynamic JWT Authorization Matching
Authenticating calls dynamically with `JwtValidator` in routers:

```dart
final server = MockWebServer();
final router = RouteDispatcher();
server.dispatcher = router;

// Enforce JWT validation rules
server.addMiddleware(const JwtValidator(expectedIssuer: 'auth.mockforge.dev'));

router.get('/api/dashboard', (req) {
  return MockResponse().setBody('{"metrics": [1, 2, 3]}');
});
```

---

## 3. Auto-generating Mocks from OpenAPI/Swagger Spec
Rapidly deploy test schemas without writing custom paths:

```dart
import 'dart:io';
import 'package:mockforge/mockforge.dart';

void main() async {
  final router = RouteDispatcher();
  final server = MockWebServer()..dispatcher = router;

  // Load local schema file
  final schemaJson = File('schemas/swagger.json').readAsStringSync();
  
  // Auto map routes
  OpenApiMockGenerator.generateMocks(router, schemaJson);

  await server.start(port: 8080);
}
```
