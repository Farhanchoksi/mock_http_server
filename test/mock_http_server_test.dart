import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;
import 'package:mock_http_server/mock_http_server.dart';
import 'package:test/test.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

void main() {
  group('MockForge HTTP Server Tests', () {
    late MockWebServer server;

    setUp(() async {
      server = MockWebServer();
      await server.start();
    });

    tearDown(() async {
      await server.shutdown();
    });

    test('Standard HTTP Queue FIFO matching', () async {
      server.enqueue(MockResponse().setStatusCode(200).setBody('First'));
      server.enqueue(MockResponse().setStatusCode(201).setBody('Second'));

      final client = http.Client();
      try {
        final res1 = await client.get(Uri.parse(server.url));
        expect(res1.statusCode, 200);
        expect(res1.body, 'First');

        final res2 = await client.get(Uri.parse(server.url));
        expect(res2.statusCode, 201);
        expect(res2.body, 'Second');

        expect(server.requestCount, 2);

        final req1 = await server.takeRequest();
        expect(req1.path, '/');
        expect(req1.method, 'GET');

        final req2 = await server.takeRequest();
        expect(req2.path, '/');
      } finally {
        client.close();
      }
    });

    test('Queue fallback Default Response', () async {
      server.defaultResponse(MockResponse().setStatusCode(204));

      final client = http.Client();
      try {
        final res = await client.get(Uri.parse(server.url));
        expect(res.statusCode, 204);
        expect(res.body, isEmpty);
      } finally {
        client.close();
      }
    });
  });

  group('MockForge RouteDispatcher Tests', () {
    late MockWebServer server;
    late RouteDispatcher router;

    setUp(() async {
      server = MockWebServer();
      router = RouteDispatcher();
      server.dispatcher = router;
      await server.start();
    });

    tearDown(() async {
      await server.shutdown();
    });

    test('Exact path matching and dynamic parameters', () async {
      router.get('/status', (request) => MockResponse().setBody('OK'));
      router.get('/users/:id', (request) {
        final params = request.pathParameters('/users/:id');
        return MockResponse().setBody('User:${params['id']}');
      });

      final client = http.Client();
      try {
        final res1 = await client.get(Uri.parse('${server.url}status'));
        expect(res1.body, 'OK');

        final res2 = await client.get(Uri.parse('${server.url}users/999'));
        expect(res2.body, 'User:999');

        final res3 = await client.get(Uri.parse('${server.url}not-found'));
        expect(res3.statusCode, 404);
      } finally {
        client.close();
      }
    });

    test('Regex route matching', () async {
      router.post(RegExp(r'/items/\d+/edit'), (request) {
        return MockResponse().setStatusCode(200).setBody('Edited');
      });

      final client = http.Client();
      try {
        final res1 =
            await client.post(Uri.parse('${server.url}items/123/edit'));
        expect(res1.statusCode, 200);
        expect(res1.body, 'Edited');

        final res2 =
            await client.post(Uri.parse('${server.url}items/abc/edit'));
        expect(res2.statusCode, 404);
      } finally {
        client.close();
      }
    });
  });

  group('MockForge Middleware Tests', () {
    late MockWebServer server;

    setUp(() async {
      server = MockWebServer();
    });

    tearDown(() async {
      await server.shutdown();
    });

    test('API Key authentication middleware rejection', () async {
      server.addMiddleware(AuthMiddleware.apiKey('X-API-KEY', 'secret'));
      server
          .enqueue(MockResponse().setStatusCode(200).setBody('Authenticated'));
      await server.start();

      final client = http.Client();
      try {
        // Missing key
        final res1 = await client.get(Uri.parse(server.url));
        expect(res1.statusCode, 401);

        // Invalid key
        final res2 = await client
            .get(Uri.parse(server.url), headers: {'X-API-KEY': 'wrong'});
        expect(res2.statusCode, 401);

        // Valid key
        final res3 = await client
            .get(Uri.parse(server.url), headers: {'X-API-KEY': 'secret'});
        expect(res3.statusCode, 200);
        expect(res3.body, 'Authenticated');
      } finally {
        client.close();
      }
    });

    test('Bearer Token authentication middleware', () async {
      server.addMiddleware(AuthMiddleware.bearer('session-123'));
      server.enqueue(MockResponse().setBody('OK'));
      await server.start();

      final client = http.Client();
      try {
        final res1 = await client.get(Uri.parse(server.url));
        expect(res1.statusCode, 401);

        final res2 = await client.get(Uri.parse(server.url),
            headers: {'Authorization': 'Bearer session-123'});
        expect(res2.statusCode, 200);
      } finally {
        client.close();
      }
    });
  });

  group('MockForge WebSockets Tests', () {
    late MockWebServer server;

    setUp(() async {
      server = MockWebServer();
      await server.start();
    });

    tearDown(() async {
      await server.shutdown();
    });

    test('WebSocket upgrade and auto replies', () async {
      server.webSocketHandler.register('/ws', (connection) {
        connection.send('Hello client');
        connection.addAutoReplyString('hello', 'hi there');
      });

      // Replace server.url http:// to ws://
      final wsUrl = server.url.replaceFirst('http', 'ws');
      final channel = WebSocketChannel.connect(Uri.parse('${wsUrl}ws'));

      final completer = Completer<void>();
      final List<String> received = [];

      channel.stream.listen((message) {
        received.add(message as String);
        if (received.length == 1) {
          channel.sink.add('hello');
        } else if (received.length == 2) {
          completer.complete();
        }
      });

      await completer.future.timeout(const Duration(seconds: 2));
      expect(received[0], 'Hello client');
      expect(received[1], 'hi there');

      await channel.sink.close();
    });
  });

  group('MockForge GraphQL Tests', () {
    late MockWebServer server;
    late GraphQLDispatcher gqlDispatcher;

    setUp(() async {
      server = MockWebServer();
      gqlDispatcher = GraphQLDispatcher();
      server.dispatcher = gqlDispatcher;
      await server.start();
    });

    tearDown(() async {
      await server.shutdown();
    });

    test('GraphQL operation name matching', () async {
      gqlDispatcher.query('GetUsers', (request) {
        return MockResponse().setBody('{"data": {"users": []}}');
      });

      final client = http.Client();
      try {
        final payload = <String, dynamic>{
          'query': 'query GetUsers { users { id } }',
          'operationName': 'GetUsers',
          'variables': <String, dynamic>{}
        };

        final res = await client.post(
          Uri.parse(server.url),
          headers: {'Content-Type': 'application/json'},
          body: json.encode(payload),
        );

        expect(res.statusCode, 200);
        expect(res.body, contains('users'));

        final recorded = await server.takeRequest();
        expect(recorded.isGraphQL, isTrue);
        expect(recorded.graphQL?.operationName, 'GetUsers');
      } finally {
        client.close();
      }
    });
  });

  group('MockForge Advanced Streaming Tests', () {
    late MockWebServer server;

    setUp(() async {
      server = MockWebServer();
      await server.start();
    });

    tearDown(() async {
      await server.shutdown();
    });

    test('Server-Sent Events streaming ticker', () async {
      final router = RouteDispatcher();
      server.dispatcher = router;

      router.get('/sse', (request) {
        final controller = StreamController<SseEvent>();

        controller.add(const SseEvent(event: 'ping', data: 'first'));
        controller.add(const SseEvent(event: 'ping', data: 'second'));
        controller.close();

        return SseResponseBuilder.build(controller.stream);
      });

      final client = http.Client();
      try {
        final request = http.Request('GET', Uri.parse('${server.url}sse'));
        final response = await client.send(request);

        expect(response.headers['content-type'], contains('text/event-stream'));

        final bodyString = await response.stream.bytesToString();
        expect(bodyString, contains('event: ping'));
        expect(bodyString, contains('data: first'));
        expect(bodyString, contains('data: second'));
      } finally {
        client.close();
      }
    });
  });

  group('MockForge Network Controls Tests', () {
    late MockWebServer server;

    setUp(() async {
      server = MockWebServer();
      await server.start();
    });

    tearDown(() async {
      await server.shutdown();
    });

    test('Network latency delay simulation', () async {
      server.enqueue(
        MockResponse()
            .setBody('delayed')
            .withDelay(const Duration(milliseconds: 300)),
      );

      final stopwatch = Stopwatch()..start();
      final client = http.Client();
      try {
        await client.get(Uri.parse(server.url));
        stopwatch.stop();
        expect(stopwatch.elapsed.inMilliseconds, greaterThanOrEqualTo(280));
      } finally {
        client.close();
      }
    });

    test('Bandwidth throttling simulation', () async {
      // 1000 bytes. At 2000 B/s, it should take at least ~300-500ms to download completely
      final largeData = 'x' * 1000;
      server.enqueue(
        MockResponse().setBody(largeData).throttle(2000), // 2 KB/s
      );

      final stopwatch = Stopwatch()..start();
      final client = http.Client();
      try {
        final res = await client.get(Uri.parse(server.url));
        stopwatch.stop();
        expect(res.body.length, 1000);
        // Average expected time is around 500ms
        expect(stopwatch.elapsed.inMilliseconds, greaterThanOrEqualTo(300));
      } finally {
        client.close();
      }
    });

    test('Socket abrupt disconnect simulation', () async {
      server.enqueue(MockResponse().disconnectClient());

      final client = http.Client();
      try {
        await client.get(Uri.parse(server.url));
        fail('Should throw socket close exception');
      } catch (e) {
        expect(e, isA<Exception>());
      } finally {
        client.close();
      }
    });
  });

  group('MockForge HTTPS Tests', () {
    test('Secure HTTPS loopback server handshake', () async {
      final server = MockWebServer();
      final context = TlsManager.localhostSecurityContext;

      await server.start(securityContext: context);
      expect(server.url, startsWith('https://'));

      // Use a custom HttpClient that bypasses self-signed certificate rejections
      final ioClient = HttpClient()
        ..badCertificateCallback = (cert, host, port) => true;

      final request = await ioClient.getUrl(Uri.parse(server.url));

      server.enqueue(MockResponse().setBody('Secure Connection'));

      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();

      expect(response.statusCode, 200);
      expect(body, 'Secure Connection');

      await server.shutdown();
    });
  });

  group('MockForge Enterprise Upgrades Tests', () {
    late MockWebServer server;

    setUp(() async {
      server = MockWebServer();
      await server.start();
    });

    tearDown(() async {
      await server.shutdown();
    });

    test('CORS Handler preflight and response headers', () async {
      server.addMiddleware(const CorsHandler(
        allowedOrigins: ['https://example.com'],
      ));
      server.enqueue(MockResponse().setStatusCode(200).setBody('OK'));

      final client = http.Client();
      try {
        // 1. Test Preflight OPTIONS
        final requestOptions = http.Request('OPTIONS', Uri.parse(server.url));
        requestOptions.headers['origin'] = 'https://example.com';
        final resOptions = await client.send(requestOptions);

        expect(resOptions.statusCode, 204);
        expect(resOptions.headers['access-control-allow-origin'],
            'https://example.com');
        expect(resOptions.headers['access-control-allow-methods'],
            contains('GET'));

        // 2. Test standard response appending CORS headers
        final resGet = await client.get(Uri.parse(server.url),
            headers: {'origin': 'https://example.com'});
        expect(resGet.statusCode, 200);
        expect(resGet.headers['access-control-allow-origin'],
            'https://example.com');
      } finally {
        client.close();
      }
    });

    test('Rate Limiter quota enforcement', () async {
      // Allow max 2 requests inside a 10-second window
      server.addMiddleware(RateLimiter(
        maxRequests: 2,
        window: const Duration(seconds: 10),
      ));
      server.defaultResponse(
          MockResponse().setStatusCode(200).setBody('Allowed'));

      final client = http.Client();
      try {
        final res1 = await client.get(Uri.parse(server.url));
        expect(res1.statusCode, 200);

        final res2 = await client.get(Uri.parse(server.url));
        expect(res2.statusCode, 200);

        final res3 = await client.get(Uri.parse(server.url));
        expect(res3.statusCode, 429); // Exceeded limit!
      } finally {
        client.close();
      }
    });

    test('JWT Validator validation logic', () async {
      server.addMiddleware(const JwtValidator(expectedIssuer: 'issuer-test'));
      server.enqueue(MockResponse().setStatusCode(200).setBody('Secure'));

      final client = http.Client();
      try {
        // Missing Authorization header
        final res1 = await client.get(Uri.parse(server.url));
        expect(res1.statusCode, 401);

        // Expired or bad token
        final res2 = await client.get(Uri.parse(server.url),
            headers: {'Authorization': 'Bearer bad_jwt'});
        expect(res2.statusCode, 401);

        // Valid JWT payload (base64 encoded {"iss": "issuer-test", "exp": 9999999999})
        final payload = base64Url
            .encode(utf8.encode('{"iss": "issuer-test", "exp": 9999999999}'));
        final validToken = 'header.$payload.signature';
        final res3 = await client.get(Uri.parse(server.url),
            headers: {'Authorization': 'Bearer $validToken'});
        expect(res3.statusCode, 200);
        expect(res3.body, 'Secure');
      } finally {
        client.close();
      }
    });

    test('OpenAPI Mock Routing generation', () async {
      final router = RouteDispatcher();
      final specServer = MockWebServer()..dispatcher = router;
      await specServer.start();

      const openApiJson = '''
      {
        "openapi": "3.0.0",
        "info": {"title": "Test Spec", "version": "1.0"},
        "paths": {
          "/users/{id}": {
            "get": {
              "responses": {
                "200": {
                  "description": "Success",
                  "content": {
                    "application/json": {
                      "example": {"id": 123, "name": "Swagger User"}
                    }
                  }
                }
              }
            }
          }
        }
      }
      ''';

      OpenApiMockGenerator.generateMocks(router, openApiJson);

      final client = http.Client();
      try {
        final res = await client.get(Uri.parse('${specServer.url}users/99'));
        expect(res.statusCode, 200);
        expect(res.body, contains('Swagger User'));
      } finally {
        client.close();
        await specServer.shutdown();
      }
    });

    test('JSON Schema Payload Validations', () async {
      final validator = JsonSchemaValidator(const {
        'required': ['username', 'age'],
        'properties': {
          'username': {'type': 'string'},
          'age': {'type': 'integer'},
        }
      });

      final validData = {'username': 'Alice', 'age': 30};
      final invalidData = {
        'username': 42
      }; // Missing age, username type mismatch

      expect(validator.validate(validData), isTrue);
      expect(validator.validate(invalidData), isFalse);
    });

    test('Faker mock data generator', () async {
      final name = MockFaker.name();
      final email = MockFaker.email();
      final profile = MockFaker.generateProfile();

      expect(name, isNotEmpty);
      expect(email, contains('@'));
      expect(profile['id'], isA<int>());
    });

    test('RequestMatcher and expectRequest assertion verification', () async {
      server.enqueue(MockResponse().setStatusCode(200));

      final client = http.Client();
      try {
        await client.get(Uri.parse('${server.url}profile?search=active'),
            headers: {'X-Custom': 'secret'});

        final matcher = const RequestMatcher(
          method: 'GET',
          path: '/profile',
          headers: {'X-Custom': 'secret'},
          query: {'search': 'active'},
        );

        await expectRequest(server, matcher);
      } finally {
        client.close();
      }
    });

    test('Dio Interceptor client adapter redirection', () async {
      final dio = Dio();
      dio.httpClientAdapter = MockHttpServerDioAdapter(server);
      server
          .enqueue(MockResponse().setStatusCode(200).setBody('Redirection OK'));

      final res = await dio.get<String>('https://some-remote-api.com/users');
      expect(res.statusCode, 200);
      expect(res.data, 'Redirection OK');
    });
  });
}
