---
title: "Knowledge Graph: Observability"
status: proposed
creation-date: "2025-10-10"
authors: [ "@jgdoyon1", "@bohdanpk" ]
coach: ""
owning-stage: "~devops::create"
participating-stages: []
# Hides this page in the left sidebar. Recommended so we don't pollute it.
toc_hide: true
---

{{< engineering/design-document-header >}}

## Summary

This document details the observability strategy for Knowledge Graph services (Indexer and Web Service). It outlines the current architecture, plans for self-managed instances, deployment considerations and logging standards. The goal is to ensure robust and actionable monitoring across all deployment environments.

## How Observability Works Today (GitLab.com)

On GitLab.com, the Knowledge Graph services will integrate with our existing observability stack. Our stack is composed of the following technologies:

- **Metrics and Visualization**: [Grafana](https://grafana.com/) and [Grafana Mimir](https://grafana.com/oss/mimir/)
- **Log Aggregation and Analysis**: [Elasticsearch](https://www.elastic.co/elasticsearch/) and [Logstash](https://www.elastic.co/logstash/)

These services provide a comprehensive view of the services' health and performance which is built on the following pillars:

### Metrics

The Knowledge Graph will expose a Prometheus `/metrics` endpoint which allows for the collection of detailed time-series data about the services' operations.

**KG HTTP Server (Indexer and Web Service):**

- HTTP error and success rate by HTTP method and path
- HTTP latency (p50, p95, p99) by HTTP method and path

**KG Indexer Service:**

- Indexing success rate and duration (p50, p95, p99)
- Code indexing per-phase (parsing, analysis, writing) durations
- Ongoing indexing operations
- Language specific parsing metrics

**KG Web Service:**

- Query execution time based on its type (aggregation, traversal, etc.)
- MCP Tools latency (p50, p95, p99), usage and success rate

**Shared Infrastructure Metrics:**

- Disk and Memory usage per container
- Network traffic between services

These metrics are collected by our central Prometheus infrastructure, stored in Grafana Mimir, and are used to populate Grafana dashboards, providing visualizations and insights into the services' behavior.

### Logging

We use structured logging, with all logs formatted as JSON. This allows for efficient parsing, searching, and analysis in our log aggregation platform powered by Logstash and Elasticsearch. Each log entry is to include a correlation ID, which is fundamental to our observability strategy as it enables tracing of a request across multiple services.

## Logging Structure and Format

A consistent and structured logging format is essential for effective observability. All log output from the Knowledge Graph services will be in JSON format. Each log entry will contain a set of standard fields, along with a payload of context-specific information.

**Standard Fields:**

| Field            | Type   | Description                               |
| ---------------- | ------ | ----------------------------------------- |
| `timestamp`      | String | ISO 8601 formatted timestamp (UTC)        |
| `level`          | String | Log level (e.g., `info`, `warn`, `error`) |
| `service`        | String | Name of the service (e.g., `gkg-indexer`) |
| `correlation_id` | String | A unique ID for tracing a request         |
| `message`        | String | The log message                           |

**Example Log Entry:**

```json
{
  "timestamp": "2025-10-10T12:00:00.000Z",
  "level": "info",
  "service": "gkg-indexer",
  "correlation_id": "req-xyz-123",
  "message": "Indexing started for project"
}
```

### Tracing

We will support distributed tracing with an OpenTelemetry integration. This allows us to follow a single request as it passes through the various components of the Knowledge Graph services and other GitLab services. This is usefull for debugging complex interactions and identifying performance bottlenecks.

### Health Checks

The services expose a `/health` endpoint, which  be used by our infrastructure to manage the service lifecycle, ensuring that traffic is only routed to healthy instances.

## Self-Managed Instances

For self-managed deployments, we expose a stable integration surface so operators can integrate our metrics, logs and tracing into their existing observability stacks.

Interface contracts (what we provide):

- **Metrics**: Each service exposes a Prometheus-compatible `/metrics` endpoint for service-level KPIs; we also expose gauges for graph database disk usage where applicable. CPU and host/container resource utilization are expected to be collected via standard exporters alongside our service metrics.
- **Logs**: All services emit structured JSON to `stdout`/`stderr` using the schema defined in [Logging Structure and Format](#logging-structure-and-format) (including `correlation_id`).
- **Tracing**: Services are instrumented with OpenTelemetry, which operators can configure an OTLP exporter (gRPC/HTTP) to a customer-managed collector or backend.
- **Health**: Liveness and readiness `/health` endpoints for orchestration and local SLOs.

Operator responsibilities:

- Scrape `/metrics` with your Prometheus (or compatible) and manage storage, alerting and retention.
- Collect node/container resource metrics (CPU, memory, disk I/O and usage) via standard exporters (e.g., cAdvisor, kube-state-metrics, node_exporter) and correlate with service metrics.
- Collect and ship JSON logs (e.g., Fluentd/Vector/Filebeat) to your aggregator (e.g., Elasticsearch/Loki/Splunk) and manage parsing/retention.
- Provide and operate an OpenTelemetry collector or tracing backend if traces are required.
- Secure endpoints and govern egress in accordance with your environment.

## Deployment to Omnibus-adjacent Kubernetes Environment

In a Kubernetes environment observability is highly automated:

- **Metrics**: The Prometheus Operator will automatically discover and scrape the metrics endpoints of the Knowledge Graph services. Cluster exporters (e.g., cAdvisor, kube-state-metrics, node_exporter) should provide CPU, memory, and disk utilization metrics.
- **Logging**: Logs written to `stdout` and `stderr` by the service containers will be automatically collected by the cluster's logging agent (e.g., Fluentd, Vector) and shipped to a central log aggregator.
- **Health Checks**: Kubernetes will use the liveness and readiness probes to manage pod health, automatically restarting unhealthy pods and managing traffic during deployments.
