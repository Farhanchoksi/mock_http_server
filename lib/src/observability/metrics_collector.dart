import 'dart:math' as math;

/// Diagnostics collector monitoring MockForge performance metrics.
class MetricsCollector {
  int _totalRequests = 0;
  int _activeConnections = 0;
  final Map<int, int> _statusCodes = {};
  final List<int> _latenciesMs = [];

  /// Increments the total count of requests received.
  void recordRequest() {
    _totalRequests++;
    _activeConnections++;
  }

  /// Records response metrics on request completion.
  void recordResponse(int statusCode, Duration latency) {
    if (_activeConnections > 0) {
      _activeConnections--;
    }
    _statusCodes[statusCode] = (_statusCodes[statusCode] ?? 0) + 1;
    _latenciesMs.add(latency.inMilliseconds);
    if (_latenciesMs.length > 100) {
      _latenciesMs.removeAt(0);
    }
  }

  /// Total count of client requests handled.
  int get totalRequests => _totalRequests;

  /// Current number of active TCP connections.
  int get activeConnections => _activeConnections;

  /// Map showing frequency distributions of returned HTTP status codes.
  Map<int, int> get statusCodes => Map.unmodifiable(_statusCodes);

  /// Rolling latency measurements (maximum of 100 recent entries).
  List<int> get latencyHistory => List.unmodifiable(_latenciesMs);

  /// Computes the mean response latency in milliseconds.
  double get averageLatencyMs {
    if (_latenciesMs.isEmpty) return 0.0;
    final sum = _latenciesMs.reduce((a, b) => a + b);
    return sum / _latenciesMs.length;
  }

  /// Computes the maximum recorded latency in milliseconds.
  int get maxLatencyMs {
    if (_latenciesMs.isEmpty) return 0;
    return _latenciesMs.reduce(math.max);
  }

  /// Resets all accumulated metrics.
  void reset() {
    _totalRequests = 0;
    _activeConnections = 0;
    _statusCodes.clear();
    _latenciesMs.clear();
  }

  /// Serializes active metrics to a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return {
      'totalRequests': _totalRequests,
      'activeConnections': _activeConnections,
      'averageLatencyMs': averageLatencyMs,
      'maxLatencyMs': maxLatencyMs,
      'statusCodes': _statusCodes.map((k, v) => MapEntry(k.toString(), v)),
      'latencyHistory': _latenciesMs,
    };
  }
}
