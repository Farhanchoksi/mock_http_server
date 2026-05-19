import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:mock_http_server/mock_http_server.dart';

void main() async {
  print('=== Running MockForge HTTP Throughput Benchmark ===');
  final server = MockWebServer();
  server.defaultResponse(MockResponse().setStatusCode(200).setBody('OK'));
  await server.start();

  final client = http.Client();
  final stopwatch = Stopwatch()..start();
  const totalRequests = 1000;

  try {
    final futures = <Future<http.Response>>[];
    for (int i = 0; i < totalRequests; i++) {
      futures.add(client.get(Uri.parse(server.url)));
    }

    await Future.wait(futures);
    stopwatch.stop();

    final seconds = stopwatch.elapsedMilliseconds / 1000.0;
    final rps = totalRequests / seconds;

    print(
        'Processed $totalRequests requests in ${seconds.toStringAsFixed(3)}s');
    print('Throughput: ${rps.toStringAsFixed(1)} Requests/Second');
  } finally {
    client.close();
    await server.shutdown();
  }
}
