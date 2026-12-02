# Backend Prometheus Metrics Documentation

## Overview
This document describes the Prometheus metrics exposed by the backend service. All metrics are served on the `/metrics` HTTP endpoint and follow the Prometheus exposition format. They are intended for monitoring the health, performance, and reliability of the backend.

## Metric Types
- **Counter** – Monotonically increasing values (e.g., total requests).
- **Gauge** – Values that can go up and down (e.g., current number of active connections).
- **Histogram** – Distribution of observations (e.g., request latency).
- **Summary** – Quantile estimation of observations (used less frequently; histograms are preferred).

## Exported Metrics

| Metric Name | Type | Description | Labels |
|-------------|------|-------------|--------|
| `backend_http_requests_total` | Counter | Total number of HTTP requests received by the backend. | `method`, `endpoint`, `status_code` |
| `backend_http_requests_duration_seconds` | Histogram | Duration of HTTP requests in seconds. | `method`, `endpoint` |
| `backend_active_connections` | Gauge | Current number of active client connections. | — |
| `backend_database_queries_total` | Counter | Total number of database queries executed. | `query_type` |
| `backend_database_query_duration_seconds` | Histogram | Duration of database queries in seconds. | `query_type` |
| `backend_error_total` | Counter | Total number of errors encountered by the backend. | `error_type` |
| `backend_cpu_usage_seconds_total` | Counter | Cumulative CPU time consumed by the process. | `mode` (`user`, `system`) |
| `backend_memory_usage_bytes` | Gauge | Current memory usage of the process in bytes. | — |
| `backend_goroutine_count` | Gauge | Number of goroutines (or threads) currently running. | — |
| `backend_up` | Gauge | Backend health status (1 = up, 0 = down). | — |

## Label Details

- **method** – HTTP method used for the request (`GET`, `POST`, `PUT`, `DELETE`, etc.).
- **endpoint** – Normalized endpoint path (e.g., `/api/v1/users`).
- **status_code** – HTTP response status code (`200`, `404`, `500`, etc.).
- **query_type** – Type of database query (`SELECT`, `INSERT`, `UPDATE`, `DELETE`).
- **error_type** – Categorization of the error (`validation`, `timeout`, `internal`).
- **mode** – CPU time mode (`user` or `system`).

## Histogram Buckets
The following bucket boundaries are used for request and query duration histograms (in seconds):

- 0.005
- 0.01
- 0.025
- 0.05
- 0.1
- 0.25
- 0.5
- 1
- 2.5
- 5
- 10

## Exporter Configuration
The backend uses the official Prometheus client library for the implementation language. The metrics endpoint is registered during application startup:

```go
http.Handle("/metrics", promhttp.Handler())
```

or for Python:

```python
from prometheus_client import start_http_server
start_http_server(8000)
```

## Alerting Rules (example)

```yaml
- alert: BackendHighErrorRate
  expr: rate(backend_error_total[5m]) > 0.05
  for: 2m
  labels:
    severity: critical
  annotations:
    summary: High error rate on backend
    description: "Error rate is above 5% over the last 5 minutes."

- alert: BackendLatencyHigh
  expr: histogram_quantile(0.95, sum(rate(backend_http_requests_duration_seconds_bucket[5m])) by (le)) > 0.5
  for: 3m
  labels:
    severity: warning
  annotations:
    summary: 95th percentile latency > 0.5s
    description: "The 95th percentile request latency has exceeded 0.5 seconds."
```

## Best Practices
- **Avoid high cardinality labels**: Do not use user IDs or request IDs as labels.
- **Consistent naming**: Follow the `backend_<component>_<metric>` pattern.
- **Versioning**: Increment metric names only when semantics change; otherwise, add new metrics.
- **Scrape interval**: Configure Prometheus to scrape the `/metrics` endpoint at a suitable interval (e.g., 15s) based on the granularity required.

## References
- Prometheus Documentation: https://prometheus.io/docs/
- Client Library Guides:
  - Go: https://github.com/prometheus/client_golang
  - Python: https://github.com/prometheus/client_python
  - Java: https://github.com/prometheus/client_java

--- 

*Generated on 2026-12-02*