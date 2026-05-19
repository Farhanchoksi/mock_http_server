# MockForge Flutter & Dart Examples

This directory provides a rich set of production-grade examples demonstrating how to use `mockforge` in various scenarios, including Flutter widget tests, integration tests, and standard client integrations with `http` and `dio`.

---

## 1. Standard HTTP Package Integration

Here is how you configure `mockforge` in standard Dart CLI or Flutter service layer testing:

```dart
import 'package:http/http.dart' as http;
import 'package:mockforge/mockforge.dart';
import 'package:test/test.dart';

void main() {
  late MockWebServer server;

  setUp(() async {
    server = MockWebServer();
    await server.start();
  });

  tearDown(() async {
    await server.shutdown();
  });

  test('fetch user details successfully', () async {
    // Enqueue response on the mock server
    server.enqueue(MockResponse()
        .setStatusCode(200)
        .setHeader('Content-Type', 'application/json')
        .setBody('{"id": 1, "name": "Alice"}'));

    // Client makes request pointing to the mock server url
    final response = await http.get(Uri.parse('${server.url}users/1'));

    expect(response.statusCode, 200);
    expect(response.body, contains('Alice'));

    // Verify the server recorded the correct request details
    final request = await server.takeRequest();
    expect(request.path, '/users/1');
    expect(request.method, 'GET');
  });
}
```

---

## 2. Dio Client Integration

Integrating with the popular `dio` package is incredibly simple. Just configure your client baseUrl to point to `server.url`:

```dart
import 'package:dio/dio.dart';
import 'package:mockforge/mockforge.dart';
import 'package:test/test.dart';

void main() {
  late MockWebServer server;
  late Dio dio;

  setUp(() async {
    server = MockWebServer();
    await server.start();
    dio = Dio(BaseOptions(baseUrl: server.url));
  });

  tearDown(() async {
    await server.shutdown();
  });

  test('post new product', () async {
    server.enqueue(MockResponse()
        .setStatusCode(201)
        .setBody('{"id": "p_99", "status": "created"}'));

    final response = await dio.post('/products', data: {'name': 'Gaming Keyboard'});

    expect(response.statusCode, 201);
    expect(response.data['id'], 'p_99');

    final request = await server.takeRequest();
    expect(request.path, '/products');
    expect(request.method, 'POST');
    expect(request.bodyAsJson['name'], 'Gaming Keyboard');
  });
}
```

---

## 3. Flutter Widget Testing Support

In widget tests, you can spin up `MockWebServer` on localhost to feed realistic responses to your widgets, allowing you to test loaders, delays, error screens, and empty states:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockforge/mockforge.dart';
import 'package:http/http.dart' as http;

// Simple Widget fetching and showing a username
class UserProfileWidget extends StatefulWidget {
  final String apiUrl;
  const UserProfileWidget({required this.apiUrl, super.key});

  @override
  State<UserProfileWidget> createState() => _UserProfileWidgetState();
}

class _UserProfileWidgetState extends State<UserProfileWidget> {
  String _name = 'Loading...';

  @override
  void initState() {
    super.initState();
    _fetchUser();
  }

  Future<void> _fetchUser() async {
    try {
      final res = await http.get(Uri.parse(widget.apiUrl));
      if (res.statusCode == 200) {
        setState(() => _name = res.body);
      } else {
        setState(() => _name = 'Error');
      }
    } catch (_) {
      setState(() => _name = 'Network Error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Text(_name, style: const TextStyle(fontSize: 24)),
        ),
      ),
    );
  }
}

void main() {
  late MockWebServer server;

  setUp(() async {
    server = MockWebServer();
    await server.start();
  });

  tearDown(() async {
    await server.shutdown();
  });

  testWidgets('shows loading and loads username from mock server', (WidgetTester tester) async {
    server.enqueue(MockResponse()
        .setStatusCode(200)
        .withDelay(const Duration(milliseconds: 200)) // Add synthetic delay
        .setBody('Jane Doe'));

    await tester.pumpWidget(UserProfileWidget(apiUrl: server.url));

    // Initially shows Loading state
    expect(find.text('Loading...'), findsOneWidget);

    // Let the latency delay execute
    await tester.pump(const Duration(milliseconds: 250));

    // Now username is loaded
    expect(find.text('Jane Doe'), findsOneWidget);
  });
}
```

---

## 4. Flutter Integration Tests

For full end-to-end integration tests using `integration_test` package, you can run the mock server inside the test runner process. This isolates network traffic completely without making requests to live staging backends:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mockforge/mockforge.dart';
import 'package:my_app/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('End-to-End Integration Flow', () {
    late MockWebServer server;

    setUpAll(() async {
      server = MockWebServer();
      await server.start();
      
      // Inject server url into the app config / flavor
      app.apiBaseUrl = server.url;
    });

    tearDownAll(() async {
      await server.shutdown();
    });

    testWidgets('Login and verify user dashboard metrics', (WidgetTester tester) async {
      // Mock Login Successful
      server.enqueue(MockResponse()
          .setStatusCode(200)
          .setBody('{"token": "xyz_session_token"}'));

      // Mock Dashboard summary metrics
      server.enqueue(MockResponse()
          .setStatusCode(200)
          .setBody('{"completed_tasks": 12, "pending_reviews": 4}'));

      // Start application
      app.main();
      await tester.pumpAndSettle();

      // Perform interactions...
      // Tap on inputs, click login...
      
      // Assert dashboard shows dynamic loaded metrics correctly!
    });
  });
}
```

---

## 5. Retrofit/Chopper Integration

If you use code generators like `retrofit` or `chopper` in your Flutter projects, you can direct the client adapter to the mock server by swapping the underlying HTTP client base URI:

```dart
import 'package:dio/dio.dart';
import 'package:mockforge/mockforge.dart';
import 'package:test/test.dart';
import 'my_api_client.dart'; // Retrofit generated client

void main() {
  late MockWebServer server;
  late MyApiClient client;

  setUp(() async {
    server = MockWebServer();
    await server.start();
    
    // Retrofit is typically built on top of Dio
    final dio = Dio(BaseOptions(baseUrl: server.url));
    client = MyApiClient(dio);
  });

  tearDown(() async {
    await server.shutdown();
  });

  test('Retrofit client deserializes mock data', () async {
    server.enqueue(MockResponse()
        .setStatusCode(200)
        .setBody('{"id": 7, "roles": ["ADMIN", "USER"]}'));

    final user = await client.getUserProfile(7);

    expect(user.id, 7);
    expect(user.roles, contains('ADMIN'));
  });
}
```
