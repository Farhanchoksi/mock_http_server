# MockForge Architecture Design Guide

This guide details the internal structural layout, sequence workflows, and architectural patterns utilized under the hood by the `mockforge` package.

---

## Architecture Diagram

```
                        +----------------------------+
                        |     HTTP/HTTPS Client      |
                        +--------------+-------------+
                                       |
                                       | HTTP / WebSocket Upgrade
                                       v
                        +--------------+-------------+
                        |        MockWebServer       | <--- Port binding Loopback
                        +--------------+-------------+
                                       |
                                       v
                        +--------------+-------------+
                        |    Chained Middlewares     | (Auth, CORS, Logging, Rate Limits)
                        +--------------+-------------+
                                       |
                                       v
                     +-----------------+-----------------+
                     |                                   |
                     v (Standard Paths)                  v (WS Connection upgrade)
        +------------+------------+         +------------+------------+
        |   Active Dispatcher     |         |    WebSocketHandler     |
        |  (FIFO/Route/GraphQL)   |         +------------+------------+
        +------------+------------+                      |
                     |                                   v
                     v                      +------------+------------+
        +------------+------------+         | MockWebSocketConnection |
        |       MockResponse      |         +-------------------------+
        +-------------------------+
```

---

## Core Components

### 1. MockWebServer
The server engine responsible for lifecycle coordination (`start`, `shutdown`), standard TCP socket binding, TLS/HTTPS security configurations, and request interception loops.

### 2. Dispatcher System
Standard request routing is decoupled into separate specialized dispatch subclasses:
* **`QueueDispatcher`** – Manages standard First-In-First-Out response lists.
* **`RouteDispatcher`** – Matches incoming request methods, paths, parametrized templates, and regular expressions dynamically.
* **`GraphQLDispatcher`** – Resolves operational schemas based on matching GraphQL query names.

### 3. Middleware Pipeline
Requests pass through a chain of filters (`onRequest`) prior to routing, and outbound responses pass through a reversed chain (`onResponse`) before writing to sockets. Middlewares can cleanly intercept execution (e.g., throwing a `MiddlewareResponseException` to return 401 Unauthorized instantly).

### 4. Client Plugin Adapters
Bypasses standard client mapping issues:
* **Dio Adapter** – Dynamically translates base paths and routes relative configurations directly to MockForge ports.
* **Chopper Interceptor** – Updates chopper client requests dynamically.
* **GraphQL Link** – Binds graphql query link adapters.
