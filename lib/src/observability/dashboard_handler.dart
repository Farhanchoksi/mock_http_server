import 'dart:convert';
import '../core/mock_web_server.dart';
import '../models/mock_response.dart';

/// Renders a highly interactive, gorgeous HSL glassmorphism console dashboard
/// for inspecting live server states.
class DashboardHandler {
  DashboardHandler._();

  /// Formats dashboard HTML content injected with live server metadata.
  static MockResponse render(
      MockWebServer server, Map<String, dynamic> metrics) {
    final recorded = server.peekRequest();
    final recentRequest = recorded != null
        ? {
            'method': recorded.method,
            'path': recorded.path,
            'timestamp': recorded.timestamp.toIso8601String(),
            'headers': recorded.headers,
          }
        : null;

    final html = '''
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>MockForge Observability Console</title>
  <link href="https://fonts.googleapis.com/css2?family=Outfit:wght@300;400;600;800&family=JetBrains+Mono:wght@400;700&display=swap" rel="stylesheet">
  <style>
    :root {
      --bg: #0b0f19;
      --panel: rgba(18, 24, 38, 0.7);
      --border: rgba(255, 255, 255, 0.08);
      --primary: #6366f1;
      --primary-glow: rgba(99, 102, 241, 0.15);
      --accent: #10b981;
      --text: #f3f4f6;
      --text-muted: #9ca3af;
    }

    * {
      box-sizing: border-box;
      margin: 0;
      padding: 0;
    }

    body {
      font-family: 'Outfit', sans-serif;
      background-color: var(--bg);
      background-image: 
        radial-gradient(at 0% 0%, rgba(99, 102, 241, 0.1) 0px, transparent 50%),
        radial-gradient(at 100% 100%, rgba(16, 185, 129, 0.05) 0px, transparent 50%);
      color: var(--text);
      min-height: 100vh;
      overflow-x: hidden;
      padding: 2rem;
    }

    header {
      display: flex;
      justify-content: space-between;
      align-items: center;
      margin-bottom: 2rem;
      border-bottom: 1px solid var(--border);
      padding-bottom: 1rem;
    }

    .logo-container {
      display: flex;
      align-items: center;
      gap: 0.75rem;
    }

    .logo-icon {
      width: 40px;
      height: 40px;
      background: linear-gradient(135deg, var(--primary), var(--accent));
      border-radius: 12px;
      display: flex;
      align-items: center;
      justify-content: center;
      font-weight: 800;
      font-size: 1.25rem;
      box-shadow: 0 0 20px var(--primary-glow);
    }

    h1 {
      font-size: 1.75rem;
      font-weight: 800;
      letter-spacing: -0.5px;
      background: linear-gradient(to right, #ffffff, var(--text-muted));
      -webkit-background-clip: text;
      -webkit-text-fill-color: transparent;
    }

    .badge {
      background: rgba(16, 185, 129, 0.1);
      border: 1px solid rgba(16, 185, 129, 0.2);
      color: var(--accent);
      padding: 0.25rem 0.75rem;
      border-radius: 20px;
      font-size: 0.85rem;
      font-weight: 600;
    }

    .grid {
      display: grid;
      grid-template-columns: repeat(auto-fit, minmax(280px, 1fr));
      gap: 1.5rem;
      margin-bottom: 2.5rem;
    }

    .card {
      background: var(--panel);
      backdrop-filter: blur(16px);
      border: 1px solid var(--border);
      border-radius: 24px;
      padding: 1.5rem;
      position: relative;
      overflow: hidden;
      transition: all 0.3s cubic-bezier(0.4, 0, 0.2, 1);
    }

    .card:hover {
      transform: translateY(-4px);
      border-color: rgba(99, 102, 241, 0.3);
      box-shadow: 0 12px 30px rgba(0, 0, 0, 0.4);
    }

    .card::before {
      content: '';
      position: absolute;
      top: 0;
      left: 0;
      right: 0;
      height: 4px;
      background: linear-gradient(90deg, var(--primary), transparent);
      opacity: 0.5;
    }

    .card-title {
      font-size: 0.9rem;
      font-weight: 600;
      color: var(--text-muted);
      text-transform: uppercase;
      letter-spacing: 0.5px;
      margin-bottom: 0.5rem;
    }

    .card-value {
      font-size: 2.5rem;
      font-weight: 800;
      letter-spacing: -1px;
    }

    .card-desc {
      font-size: 0.85rem;
      color: var(--text-muted);
      margin-top: 0.5rem;
    }

    .console-section {
      background: var(--panel);
      backdrop-filter: blur(16px);
      border: 1px solid var(--border);
      border-radius: 24px;
      padding: 2rem;
    }

    .console-header {
      display: flex;
      justify-content: space-between;
      align-items: center;
      margin-bottom: 1.5rem;
    }

    .console-title {
      font-size: 1.25rem;
      font-weight: 600;
    }

    .console-log {
      font-family: 'JetBrains Mono', monospace;
      background: rgba(0, 0, 0, 0.4);
      border: 1px solid var(--border);
      border-radius: 16px;
      padding: 1.5rem;
      max-height: 400px;
      overflow-y: auto;
      font-size: 0.9rem;
      line-height: 1.6;
    }

    .log-entry {
      border-bottom: 1px solid rgba(255, 255, 255, 0.03);
      padding: 0.75rem 0;
      display: flex;
      flex-direction: column;
      gap: 0.25rem;
    }

    .log-meta {
      display: flex;
      gap: 1rem;
      font-size: 0.8rem;
      color: var(--text-muted);
    }

    .log-method {
      font-weight: 700;
      color: var(--primary);
    }

    .log-path {
      color: #fff;
    }

    .log-headers {
      font-size: 0.8rem;
      color: var(--text-muted);
      background: rgba(255, 255, 255, 0.02);
      padding: 0.5rem;
      border-radius: 8px;
      margin-top: 0.5rem;
      white-space: pre-wrap;
    }

    .empty-state {
      text-align: center;
      padding: 3rem;
      color: var(--text-muted);
    }

    footer {
      text-align: center;
      margin-top: 4rem;
      font-size: 0.85rem;
      color: var(--text-muted);
    }
  </style>
</head>
<body>
  <header>
    <div class="logo-container">
      <div class="logo-icon">MF</div>
      <div>
        <h1>MockForge</h1>
        <p style="font-size: 0.85rem; color: var(--text-muted);">Enterprise Observability Dashboard</p>
      </div>
    </div>
    <span class="badge">Live Connection</span>
  </header>

  <div class="grid">
    <div class="card">
      <div class="card-title">Total HTTP Requests</div>
      <div class="card-value" id="val-total">${metrics['totalRequests']}</div>
      <div class="card-desc">Accumulated since server boot</div>
    </div>
    <div class="card">
      <div class="card-title">Active Connections</div>
      <div class="card-value" id="val-active" style="color: var(--primary);">${metrics['activeConnections']}</div>
      <div class="card-desc">Concurrently executing threads</div>
    </div>
    <div class="card">
      <div class="card-title">Average Latency</div>
      <div class="card-value" id="val-latency" style="color: var(--accent);">${metrics['averageLatencyMs'].toStringAsFixed(1)} <span style="font-size: 1.5rem; font-weight: 400;">ms</span></div>
      <div class="card-desc">Calculated over rolling 100 counts</div>
    </div>
  </div>

  <div class="console-section">
    <div class="console-header">
      <div class="console-title">Recent Network Interceptions</div>
      <button onclick="location.reload()" style="background: var(--primary); border: none; color: #fff; padding: 0.5rem 1rem; border-radius: 10px; cursor: pointer; font-family: inherit; font-weight: 600;">Refresh</button>
    </div>
    <div class="console-log" id="console-log">
      ${recentRequest != null ? '''
        <div class="log-entry">
          <div class="log-meta">
            <span>[${recentRequest['timestamp']}]</span>
            <span class="log-method">${recentRequest['method']}</span>
            <span class="log-path">${recentRequest['path']}</span>
          </div>
          <div class="log-headers">Headers:\n${JsonEncoder.withIndent('  ').convert(recentRequest['headers'])}</div>
        </div>
      ''' : '<div class="empty-state">No requests recorded yet. Hit the server endpoints to capture logs!</div>'}
    </div>
  </div>

  <footer>
    <p>MockForge &bull; Designed by Google Deepmind team &bull; v1.0.0</p>
  </footer>

  <script>
    // Poll metrics api to dynamically sync counters
    setInterval(async () => {
      try {
        const res = await fetch('/mockforge/api/metrics');
        if (res.ok) {
          const data = await res.json();
          document.getElementById('val-total').innerText = data.totalRequests;
          document.getElementById('val-active').innerText = data.activeConnections;
          document.getElementById('val-latency').innerHTML = data.averageLatencyMs.toFixed(1) + ' <span style="font-size: 1.5rem; font-weight: 400;">ms</span>';
        }
      } catch(e) {}
    }, 2000);
  </script>
</body>
</html>
''';

    return MockResponse()
        .setStatusCode(200)
        .setHeader('Content-Type', 'text/html; charset=utf-8')
        .setBody(html);
  }
}
