import 'dart:async';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:mock_http_server/mock_http_server.dart';

void main() async {
  print('=== Running MockForge Memory Footprint Benchmark ===');
  final server = MockWebServer();
  server.defaultResponse(
      MockResponse().setStatusCode(200).setBody('x' * 10000)); // 10KB body
  await server.start();

  final client = http.Client();
  const iterations = 5;
  const requestsPerBatch = 200;

  try {
    print(
        'Initial Memory Footprint: ${ProcessInfo.currentRss / (1024 * 1024)} MB');

    for (int batch = 1; batch <= iterations; batch++) {
      final futures = <Future<http.Response>>[];
      for (int i = 0; i < requestsPerBatch; i++) {
        futures.add(client.get(Uri.parse(server.url)));
      }

      await Future.wait(futures);
      print(
          'Batch $batch completed: Current Memory: ${(ProcessInfo.currentRss / (1024 * 1024)).toStringAsFixed(2)} MB');
    }

    print('Memory footprint benchmark finished successfully.');
  } finally {
    client.close();
    await server.shutdown();
  }
}
