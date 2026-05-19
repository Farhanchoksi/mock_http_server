# MockForge Troubleshooting Guide

This guide helps resolve common socket binding, SSL certification, or WebSocket networking issues.

---

## 1. Port Binding Collisions (`SocketException: Address already in use`)

### Issue
The mock server fails to bind because the selected port is already in use by another local process.

### Resolution
* **Dynamic Binding (Recommended):** Omit the port argument (or pass `port: 0`) when executing `start()`. This tells the operating system to automatically allocate a free, high-range port.
  ```dart
  // Automatically allocates an idle loopback port
  await server.start(port: 0); 
  ```

---

## 2. HTTPS Certificate Rejection Handshakes

### Issue
HTTP clients (like `http` or `dio`) throw a `HandshakeException` when communicating with MockForge running in HTTPS mode because the localhost SSL certificate is self-signed.

### Resolution
Configure your HTTP client's validation adapters to bypass verification in development:

* **Standard `HttpClient`:**
  ```dart
  final client = HttpClient()
    ..badCertificateCallback = (cert, host, port) => true;
  ```

* **Dio Client:**
  ```dart
  import 'package:dio/io.dart';

  final dio = Dio();
  (dio.httpClientAdapter as IOHttpClientAdapter).onHttpClientCreate = (client) {
    client.badCertificateCallback = (cert, host, port) => true;
    return client;
  };
  ```

---

## 3. WebSocket Connection Upgrades Fail (HTTP 404)

### Issue
WebSocket client connections throw upgrade handshake errors.

### Resolution
* Make sure you registered the exact WebSocket path handler *before* triggering client upgrade connections:
  ```dart
  server.webSocketHandler.register('/ws/channel', (conn) {
    // Registered successfully
  });
  ```
* Verify that you did not instantiate custom `RouteDispatcher` path interceptors that overlap or block raw WebSocket handshakes.
