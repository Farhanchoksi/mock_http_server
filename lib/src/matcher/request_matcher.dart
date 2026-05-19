import 'dart:convert';
import '../models/recorded_request.dart';

/// Defines customizable, fluent rule sets to validate recorded client requests.
class RequestMatcher {
  final String? _method;
  final Pattern? _path;
  final Map<String, String>? _headers;
  final Map<String, String>? _query;
  final Pattern? _bodyPattern;

  /// Creates a [RequestMatcher].
  const RequestMatcher({
    String? method,
    Pattern? path,
    Map<String, String>? headers,
    Map<String, String>? query,
    Pattern? bodyPattern,
  })  : _method = method,
        _path = path,
        _headers = headers,
        _query = query,
        _bodyPattern = bodyPattern;

  /// Returns `true` if the [request] matches all configured rules.
  bool matches(RecordedRequest request) {
    final method = _method;
    if (method != null &&
        request.method.toUpperCase() != method.toUpperCase()) {
      return false;
    }

    final path = _path;
    if (path != null) {
      if (path is RegExp) {
        if (!path.hasMatch(request.path)) return false;
      } else if (path is String) {
        if (request.path != path) return false;
      }
    }

    final headers = _headers;
    if (headers != null) {
      for (final entry in headers.entries) {
        final val = request.headers[entry.key.toLowerCase()];
        if (val == null || !val.contains(entry.value)) return false;
      }
    }

    final query = _query;
    if (query != null) {
      for (final entry in query.entries) {
        final val = request.uri.queryParameters[entry.key];
        if (val != entry.value) return false;
      }
    }

    final bodyPattern = _bodyPattern;
    if (bodyPattern != null) {
      final bodyStr = utf8.decode(request.body, allowMalformed: true);
      if (bodyPattern is RegExp) {
        if (!bodyPattern.hasMatch(bodyStr)) return false;
      } else if (bodyPattern is String) {
        if (!bodyStr.contains(bodyPattern)) return false;
      }
    }

    return true;
  }
}
