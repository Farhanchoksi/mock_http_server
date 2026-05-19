import 'package:http/http.dart' as http;
import 'package:mock_http_server/mock_http_server.dart';

void main() async {
  print('=== Running MockForge Latency Benchmark ===');
  final server = MockWebServer();
  server.defaultResponse(MockResponse().setStatusCode(200).setBody('OK'));
  await server.start();

  final client = http.Client();
  final List<int> durationsMs = [];
  const testIterations = 500;

  try {
    for (int i = 0; i < testIterations; i++) {
      final stopwatch = Stopwatch()..start();
      await client.get(Uri.parse(server.url));
      stopwatch.stop();
      durationsMs.add(stopwatch.elapsedMilliseconds);
    }

    final total = durationsMs.reduce((a, b) => a + b);
    final average = total / testIterations;

    print('Calculated over $testIterations sequential client requests');
    print('Average Latency: ${average.toStringAsFixed(2)} ms');
  } finally {
    client.close();
    await server.shutdown();
  }
}
