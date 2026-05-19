import 'dart:convert';
import 'dart:io';
import '../models/recorded_request.dart';

/// Implements request snapshot validation testing to prevent regression changes.
class SnapshotTester {
  /// The local directory folder storing JSON snapshot files.
  final String snapshotsDirectory;

  /// Creates a [SnapshotTester].
  const SnapshotTester({this.snapshotsDirectory = 'test/snapshots'});

  /// Asserts that a [request] details match the cached snapshot named [snapshotName].
  ///
  /// * If the snapshot does not exist, it automatically creates it and returns `true`.
  /// * Returns `false` or throws a [StateError] on mismatch regressions.
  bool assertMatch(RecordedRequest request, String snapshotName) {
    final dir = Directory(snapshotsDirectory);
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }

    final file = File('${dir.path}/$snapshotName.json');
    final Map<String, dynamic> currentData = {
      'method': request.method,
      'path': request.path,
      'query': request.uri.queryParameters,
      'body': utf8.decode(request.body, allowMalformed: true),
    };

    if (!file.existsSync()) {
      // Auto-generate snapshot file on first execution
      file.writeAsStringSync(
          const JsonEncoder.withIndent('  ').convert(currentData));
      return true;
    }

    // Compare with existing snapshot
    final cachedJson = file.readAsStringSync();
    final cachedData = json.decode(cachedJson) as Map<String, dynamic>;

    final match = cachedData['method'] == currentData['method'] &&
        cachedData['path'] == currentData['path'] &&
        _mapEquals(cachedData['query'] as Map<dynamic, dynamic>,
            currentData['query'] as Map<dynamic, dynamic>) &&
        cachedData['body'] == currentData['body'];

    if (!match) {
      throw StateError(
        'Regression detected! Request details do not match snapshot "$snapshotName".\n'
        'Expected: $cachedData\n'
        'Received: $currentData',
      );
    }

    return true;
  }

  bool _mapEquals(Map<dynamic, dynamic> a, Map<dynamic, dynamic> b) {
    if (a.length != b.length) return false;
    for (final key in a.keys) {
      if (a[key] != b[key]) return false;
    }
    return true;
  }
}
