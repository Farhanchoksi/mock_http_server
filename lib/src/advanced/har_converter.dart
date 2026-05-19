import 'dart:convert';
import '../core/mock_web_server.dart';
import '../models/mock_response.dart';
import '../models/recorded_request.dart';

/// Exports and imports standard HAR (HTTP Archive v1.2) traffic profiles.
class HarConverter {
  HarConverter._();

  /// Converts a collection of [RecordedRequest] and their associated [MockResponse]
  /// entries into a valid HAR JSON string.
  static String exportHar({
    required List<RecordedRequest> requests,
    required List<MockResponse> responses,
  }) {
    final List<Map<String, dynamic>> entries = [];

    for (int i = 0; i < requests.length; i++) {
      final req = requests[i];
      final res = i < responses.length
          ? responses[i]
          : MockResponse().setStatusCode(200);

      entries.add({
        'startedDateTime': req.timestamp.toIso8601String(),
        'time': res.delay?.inMilliseconds ?? 0,
        'request': {
          'method': req.method,
          'url': req.uri.toString(),
          'httpVersion': 'HTTP/1.1',
          'headers': req.headers.entries
              .map((e) => {'name': e.key, 'value': e.value})
              .toList(),
          'queryString': req.uri.queryParameters.entries
              .map((e) => {'name': e.key, 'value': e.value})
              .toList(),
          'headersSize': -1,
          'bodySize': req.body.length,
          if (req.body.isNotEmpty)
            'postData': {
              'mimeType': req.headers['content-type'] ?? 'application/json',
              'text': utf8.decode(req.body, allowMalformed: true),
            }
        },
        'response': {
          'status': res.statusCode,
          'statusText': 'OK',
          'httpVersion': 'HTTP/1.1',
          'headers': res.headers.entries
              .expand((entry) =>
                  entry.value.map((v) => {'name': entry.key, 'value': v}))
              .toList(),
          'content': {
            'size': res.body?.length ?? 0,
            'mimeType':
                res.headers['content-type']?.first ?? 'application/json',
            'text': res.body != null ? utf8.decode(res.body!) : '',
          },
          'redirectURL': '',
          'headersSize': -1,
          'bodySize': res.body?.length ?? 0,
        },
        'cache': <String, dynamic>{},
        'timings': {
          'send': 0,
          'wait': res.delay?.inMilliseconds ?? 0,
          'receive': 0,
        }
      });
    }

    final harMap = {
      'log': {
        'version': '1.2',
        'creator': {'name': 'MockForge', 'version': '1.0.0'},
        'entries': entries,
      }
    };

    return const JsonEncoder.withIndent('  ').convert(harMap);
  }

  /// Parses a HAR JSON string and pre-loads the [server]'s FIFO queue with the recorded entries.
  static void loadHarSession(MockWebServer server, String harJson) {
    final data = json.decode(harJson) as Map<String, dynamic>;
    final log = data['log'] as Map<String, dynamic>;
    final entries = log['entries'] as List;

    for (final entry in entries) {
      final resData = entry['response'] as Map<String, dynamic>;
      final status = resData['status'] as int;
      final content = resData['content'] as Map<String, dynamic>;
      final bodyText = content['text'] as String? ?? '';

      final mockRes = MockResponse().setStatusCode(status).setBody(bodyText);

      final headers = resData['headers'] as List?;
      if (headers != null) {
        for (final h in headers) {
          final name = h['name'] as String;
          final value = h['value'] as String;
          mockRes.setHeader(name, value);
        }
      }

      final waitTime = entry['timings']?['wait'] as int? ?? 0;
      if (waitTime > 0) {
        mockRes.withDelay(Duration(milliseconds: waitTime));
      }

      server.enqueue(mockRes);
    }
  }
}
