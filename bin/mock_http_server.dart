import 'dart:async';
import 'dart:io';
import 'package:args/args.dart';
import 'package:mock_http_server/mock_http_server.dart';

void main(List<String> arguments) async {
  final parser = ArgParser();

  // START COMMAND
  final startParser = ArgParser()
    ..addOption('port',
        abbr: 'p', defaultsTo: '8080', help: 'Target port bind allocation.')
    ..addOption('host',
        abbr: 'h', defaultsTo: 'localhost', help: 'Loopback interface mapping.')
    ..addFlag('cors',
        defaultsTo: true,
        help: 'Automatically enable standard CORS preflight headers.')
    ..addFlag('dashboard',
        defaultsTo: true,
        help:
            'Serve gorgeous glassmorphism UI console at /mock_http_server/dashboard.');

  parser.addCommand('start', startParser);

  // REPLAY COMMAND
  final replayParser = ArgParser()
    ..addOption('port', abbr: 'p', defaultsTo: '8080')
    ..addOption('file',
        abbr: 'f', mandatory: true, help: 'Source HAR session path.');

  parser.addCommand('replay', replayParser);

  // GENERATE COMMAND
  final generateParser = ArgParser()
    ..addOption('port', abbr: 'p', defaultsTo: '8080')
    ..addOption('schema',
        abbr: 's',
        mandatory: true,
        help: 'OpenAPI Swagger configuration JSON file.');

  parser.addCommand('generate', generateParser);

  try {
    final results = parser.parse(arguments);
    final command = results.command;

    if (command == null) {
      _printUsage(parser);
      return;
    }

    if (command.name == 'start') {
      await _runStart(command);
    } else if (command.name == 'replay') {
      await _runReplay(command);
    } else if (command.name == 'generate') {
      await _runGenerate(command);
    } else {
      _printUsage(parser);
    }
  } catch (e) {
    print('Error: ${e.toString()}');
    exit(1);
  }
}

void _printUsage(ArgParser parser) {
  print('=========================================');
  print('       MockHttpServer CLI Installer       ');
  print('=========================================');
  print('Usage: mock_http_server <command> [arguments]\n');
  print('Available Commands:');
  print(
      '  start     Boots an active server instance with dashboard endpoints.');
  print('  replay    Restores a recording directly from a HAR session file.');
  print(
      '  generate  Generates and registers routes from OpenAPI specifications.\n');
  print(
      'Run "mock_http_server <command> --help" to view parameter descriptions.');
}

Future<void> _runStart(ArgResults opts) async {
  final port = int.parse(opts['port'] as String);
  final host = opts['host'] as String;
  final cors = opts['cors'] as bool;
  final dashboard = opts['dashboard'] as bool;

  final server = MockWebServer();
  server.debug = true;

  if (cors) {
    server.addMiddleware(const CorsHandler());
  }

  // Pre-load a welcome response
  server.defaultResponse(
    MockResponse()
        .setStatusCode(200)
        .setHeader('Content-Type', 'application/json')
        .setBody(
            '{"message": "Welcome to MockHttpServer Standalone Server", "observability": "/mock_http_server/dashboard"}'),
  );

  await server.start(host: host, port: port);
  print('=========================================');
  print('🚀 MockHttpServer active loopback running!');
  print('🔗 Base Server: ${server.url}');
  if (dashboard) {
    print('📊 Dashboard:  ${server.url}mock_http_server/dashboard');
  }
  print('=========================================');
  print('Press Ctrl+C to gracefully shutdown...');

  await ProcessSignal.sigint.watch().first;
  print('\nShutting down MockHttpServer server...');
  await server.shutdown();
  exit(0);
}

Future<void> _runReplay(ArgResults opts) async {
  final port = int.parse(opts['port'] as String);
  final filePath = opts['file'] as String;

  final file = File(filePath);
  if (!file.existsSync()) {
    print('Error: Input HAR session file not discovered at $filePath');
    exit(1);
  }

  final server = MockWebServer();
  server.debug = true;

  final harJson = file.readAsStringSync();
  HarConverter.loadHarSession(server, harJson);

  await server.start(port: port);
  print('=========================================');
  print('🔁 Replaying HAR session ($filePath)');
  print('🔗 Server Url: ${server.url}');
  print('=========================================');

  await ProcessSignal.sigint.watch().first;
  await server.shutdown();
  exit(0);
}

Future<void> _runGenerate(ArgResults opts) async {
  final port = int.parse(opts['port'] as String);
  final schemaPath = opts['schema'] as String;

  final file = File(schemaPath);
  if (!file.existsSync()) {
    print('Error: Swagger schema file not discovered at $schemaPath');
    exit(1);
  }

  final router = RouteDispatcher();
  final server = MockWebServer()..dispatcher = router;
  server.debug = true;

  final schemaJson = file.readAsStringSync();
  OpenApiMockGenerator.generateMocks(router, schemaJson);

  await server.start(port: port);
  print('=========================================');
  print('🎨 OpenAPI mock server generated successfully ($schemaPath)');
  print('🔗 Server Url: ${server.url}');
  print('=========================================');

  await ProcessSignal.sigint.watch().first;
  await server.shutdown();
  exit(0);
}
