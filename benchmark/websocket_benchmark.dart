import 'dart:async';
import 'package:mock_http_server/mock_http_server.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

void main() async {
  print('=== Running MockForge WebSocket Frame Rate Benchmark ===');
  final server = MockWebServer();
  
  server.webSocketHandler.register('/bench', (conn) {
    conn.stream.listen((msg) {
      conn.send('reply:$msg');
    });
  });

  await server.start();
  final wsUrl = server.url.replaceFirst('http', 'ws');

  final channel = WebSocketChannel.connect(Uri.parse('${wsUrl}bench'));
  final stopwatch = Stopwatch()..start();
  const totalFrames = 1000;
  final completer = Completer<void>();
  int count = 0;

  channel.stream.listen((_) {
    count++;
    if (count >= totalFrames) {
      completer.complete();
    }
  });

  for (int i = 0; i < totalFrames; i++) {
    channel.sink.add('msg_$i');
  }

  await completer.future;
  stopwatch.stop();

  final seconds = stopwatch.elapsedMilliseconds / 1000.0;
  final fps = totalFrames / seconds;

  print('Processed $totalFrames frames in ${seconds.toStringAsFixed(3)}s');
  print('Frame rate: ${fps.toStringAsFixed(1)} Frames/Second');

  await channel.sink.close();
  await server.shutdown();
}
