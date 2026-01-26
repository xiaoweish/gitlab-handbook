---
title: CI Job Telemetry Reporting
status: proposed
creation-date: "2026-01-20"
authors: [ "@pedropombeiro" ]
coaches: [ "@fabiopitino" ]
dris: [ "@rutshah", "@golnazs" ]
owning-stage: "~devops::verify"
participating-stages: [ ~"devops::developer experience" ]
toc_hide: true
---

{{< engineering/design-document-header >}}

## Summary

This design document proposes implementing a dedicated endpoint for GitLab Runner to report
CI job telemetry metrics directly to GitLab.
When operating complex CI/CD pipelines at scale, teams need visibility into system-level metrics such as
Docker image pull times, Git operation durations, cache hit/miss rates, and artifact upload/download times.
No robust solution exists today - existing ad-hoc instrumentation runs from jobs, is brittle to maintain,
and cannot capture operations that happen after the `after_script` block.

The proposed solution introduces a telemetry infrastructure where multiple sources can contribute spans for the same job:

1. **Rails**: Job lifecycle transitions (created→pending duration, wrap-up processing)
1. **Job Router**: Scheduling and routing metrics (pending→accepted, admission control)
1. **Runner**: Execution-level metrics (CI Functions, resource operations)

Telemetry is streamed in real-time through gRPC to Workhorse, then to the Data Insights Platform.
Both Runner and KAS (Job Router) stream spans directly to Workhorse - the same pattern used for job logging.
See [Open Question: Job Router telemetry](#open-questions) for Job Router integration details.
CI Functions are the unified abstraction for all timed operations within a job, encompassing:

- Traditional job sections (`prepare`, `script`, `after_script`)
- Built-in operations (image pull, cache restore, artifact upload)
- [CI Functions](https://docs.gitlab.com/ci/steps/) as the platform adopts the new declarative model

This telemetry system captures timing and metadata for any CI Function type,
providing a foundation for comprehensive CI/CD observability regardless of how jobs are defined.

GitLab stores this data and syncs it to ClickHouse through the existing `ClickHouse::CiFinishedBuildsSyncWorker`.
This enables teams to analyze CI/CD performance trends and identify bottlenecks without manually parsing job logs.

## Motivation

When operating complex CI/CD pipelines at scale, teams need to track not just pipeline and job runtimes,
but also detailed metrics for the individual **CI Functions** that comprise each job:

- **Prepare functions**: Docker image pull times, executor preparation duration
- **Git functions**: Clone/fetch times, operation types, and parameters used
- **Cache functions**: Hit/miss rates, download/upload times
- **Artifact functions**: Upload/download durations and sizes
- **Script functions**: User-defined script execution (`script`, `before_script`, `after_script` blocks)
- **CI Functions**: Individual functions as jobs migrate to the declarative model

These metrics help identify problems early and assess impact without manually diving into separate job logs.

### Customer verbatim

1. "To analyze a specific job, some more detailed information would be required for the job in addition to the pipeline.
   The following parameters would help here: Duration (split into the sections of the log to identify
   the possible bottlenecks, and with the custom collapsible sections,
   it is possible to split the job into separate steps to analyze)" - [Epic #11835](https://gitlab.com/groups/gitlab-org/-/epics/11835#note_1631621923)

1. Users can only see what's happening at the application layer through job logs.
   To locate root causes, users need to correlate GitLab job-level data with runner and infrastructure-level
   information at the same moment.

### Goals

- Enable GitLab Runner to report structured telemetry data for each CI Function executed during a job
- Design a flexible schema that supports both current job stages and the CI Functions model
- Store telemetry in ClickHouse for efficient querying and trend analysis
- Provide the DevExp team (as Customer 0) with data to build Grafana dashboards
- Enable automated alerting when metrics deviate from baselines or show degradation trends
  (for example, cache hit rate drops, artifact upload times increase)
- Enable users and AI agents to identify optimization opportunities:
  - Pipeline bottlenecks and hotspots
  - Work parallelization opportunities
  - Job wait time reduction
  - Cache hit rate improvements
  - Job runtime cost reduction (CI minutes, cloud costs)
  - Overall pipeline duration reduction

### Non-Goals

- **User-level telemetry**: Custom metrics from user scripts (test coverage, custom timings) are partially addressed by
  the existing [`metrics_reports` feature](https://docs.gitlab.com/ci/testing/metrics_reports/). The suggested solution
  can also accommodate capturing test coverage metrics through a compliant CI Function reporting the relevant metadata.
- **In-product visualization**: Initial delivery focuses on data collection; UI dashboards in GitLab are post-MVC scope

### Scope and Phases

#### MVC (Minimum Viable Change)

The MVC focuses on establishing the core telemetry pipeline for GitLab.com:

1. **Runner telemetry collection**: Instrument GitLab Runner to collect timing and metadata for built-in build stages
   (`prepare_executor`, `pull_image`, `get_sources`, `restore_cache`, `step_script`, `after_script`, `archive_cache`, `upload_artifacts`)
1. **gRPC streaming endpoint**: Implement the Workhorse endpoint for receiving OTLP spans from Runner
1. **DIP pipeline**: Set up and configure a new Data Insights Platform instance to ingest, enrich,
   and store spans in ClickHouse
1. **ClickHouse schema**: Create `ci_finished_builds_telemetry` table with core columns
1. **Internal dashboards**: Enable the DevExp team (Customer 0) to build Grafana dashboards for GitLab.com CI/CD performance

**MVC explicitly excludes**:

- Job Router telemetry (KAS spans)
- Rails job lifecycle spans
- Self-Managed and Dedicated deployment
- In-product UI visualization
- Automated alerting
- Resource usage metrics (CPU, memory, disk I/O)
- CI Functions DAG telemetry (nested function calls)

#### Post-MVC phases

1. **Phase 2 - Job Router integration**: Add telemetry from KAS Job Router (scheduling spans: `job_pending`, `job_routing`, `job_admitted`, `job_assigned`, `job_running`)
1. **Phase 3 - Rails integration**: Add job lifecycle spans from Rails (created→pending duration, wrap-up processing)
1. **Phase 4 - Self-Managed and Dedicated**: Deploy DIP components for self-managed instances
1. **Phase 5 - Alerting**: Implement aggregated metrics and baseline alerting
1. **Phase 6 - CI Functions DAG**: Support nested spans for CI Functions calling other functions
1. **Phase 7 - In-product visualization**: Build GitLab UI dashboards for pipeline performance insights

### Cross-Team Dependencies (TODO)

This initiative requires coordination across multiple teams. MVC work items can proceed in parallel once the design is approved:

| Team/Domain | Responsibility | Blocking | Status |
|-------------|----------------|----------|--------|
| **Runner Core** (Verify) | [Instrument Runner to collect and stream telemetry spans](https://gitlab.com/gitlab-com/content-sites/handbook/-/merge_requests/17980#note_3022842795) | Yes (MVC) | Design phase |
| **Platform Insights** | [DIP instance setup and integration](https://gitlab.com/gitlab-com/content-sites/handbook/-/merge_requests/17980#note_3024525358) (OTEL Ingester, ClickHouse Exporter) | Yes (MVC) | Needs timeline alignment |
| **CI Platform** (Verify) | gRPC streaming endpoint implementation (Workhorse) | Yes (MVC) | Not started |
| **CI Platform** (Verify) | Enricher configuration (transforming OTLP spans into the `ci_finished_builds_telemetry` schema)  | Yes (MVC) | Not started |
| **Runner Core** (Verify) | Job Router telemetry integration | No (Phase 2) | Future |
| **Pipeline Execution** (Verify) | Rails job lifecycle telemetry | No (Phase 3) | Future |
| **Distribution** | [Self-Managed and Dedicated packaging and deployment](https://gitlab.com/gitlab-com/content-sites/handbook/-/merge_requests/17980#note_3024525358) | No (Phase 4) | Future |
| **Observability** | Potential integration with GitLab Observability (SigNoz) | No | Coordination only |

**Notes**:

- **Platform Insights scope** ([discussion](https://gitlab.com/gitlab-com/content-sites/handbook/-/merge_requests/17980#note_3024525358)):
  The [OTEL Ingester](https://gitlab.com/gitlab-org/opstrace/opstrace/-/tree/main/go/cmd/tracing) and
  [ClickHouse Exporter](https://gitlab.com/gitlab-org/opstrace/opstrace/-/blob/main/go/pkg/otel/exporter/gitlabobservabilityexporter/exporter_traces.go)
  already exist from GitLab Observability work. DIP is production-ready (powering Usage Billing for DAP).
  What's needed is a [company-wide DIP instance](https://gitlab.com/gitlab-com/gl-infra/readiness/-/merge_requests/248/diffs#77e394cdb92268108e369aaad1cd4146dbdaa9b3_0_26) to ingest telemetry from all environments (GitLab.com, Dedicated, Self-Managed), and
  integrating these existing components for CI telemetry ingestion.
- User authentication is handled by Workhorse before forwarding to DIP, so DIP receives pre-authenticated traffic.

**Key coordination points for MVC**:

- Platform Insights team capacity and timeline for DIP setup and integration
- Workhorse team guidance for CI Platform's gRPC endpoint implementation
- Runner Core team coordination for telemetry instrumentation implementation

## Proposal

Implement a gRPC streaming endpoint for real-time telemetry submission using **OpenTelemetry Protocol (OTLP)**.
Each CI Function is represented as a span with the job as the parent span.
Spans are streamed as state transitions occur, enabling:

- **Real-time visibility**: See job progress as it happens, not just after completion
- **Long-running job support**: No need to wait for job completion to analyze performance
- **Multi-source telemetry**: Job Router (KAS) and Runner stream spans independently through Workhorse

**Why a dedicated endpoint** (vs. parsing trace logs):

1. **Simplicity**: A dedicated endpoint is straightforward to implement and maintain
1. **Performance**: Avoids the computational cost of parsing potentially large job logs
1. **Reliability**: Structured data is less prone to parsing errors than log text
1. **Flexibility**: Allows the Runner to report metrics not present in logs (for example, internal timing data)
1. **Standards support**: Enables use of industry-standard protocols (OTLP) that would be impractical to embed in log streams

**Why OTLP** (vs. custom JSON):

1. **Industry standard**: OpenTelemetry is the widely-adopted standard for observability data
1. **Span hierarchy**: CI Functions naturally map to child spans under a job parent span
1. **Library support**: Go has mature OTLP support for Runner; existing OTEL Ingester handles server-side processing
1. **Future integration**: Enables potential integration with GitLab Observability (SigNoz) and external platforms
1. **Semantic conventions**: Rich, standardized attributes for CI/CD telemetry

### High-level architecture

The telemetry pipeline uses the [Data Insights Platform](/handbook/engineering/architecture/design-documents/data_insights_platform/)
to ingest OTLP data and write directly to ClickHouse, bypassing PostgreSQL staging.

```mermaid
sequenceDiagram
    box rgba(255, 180, 130, 0.5) Telemetry Sources
        participant Runner as GitLab Runner
        participant KAS as Job Router (KAS)
    end
    box rgba(180, 150, 220, 0.5) GitLab
        participant Workhorse as GitLab Workhorse
    end
    box rgba(130, 200, 200, 0.5) Data Insights Platform
        participant Ingester as OTEL Ingester
        participant NATS as NATS
        participant Enricher as Enricher
        participant Exporter as ClickHouse Exporter
    end
    box rgba(130, 180, 255, 0.5) Storage
        participant CH as ClickHouse
    end

    Note over KAS,Workhorse: Job Router streams its own spans during scheduling
    KAS->>Workhorse: gRPC stream: job_pending span
    Workhorse->>Ingester: Forward OTLP
    Ingester->>NATS: Publish event
    KAS->>Workhorse: gRPC stream: job_routing span
    KAS->>Workhorse: gRPC stream: job_admitted span
    KAS->>Workhorse: gRPC stream: job_assigned span
    KAS->>Workhorse: gRPC stream: job_running span

    Note over Runner,Workhorse: Runner streams directly to Workhorse (like logging)
    Runner->>Workhorse: gRPC stream: job_execution span (start)
    Workhorse->>Ingester: Forward OTLP
    Runner->>Workhorse: gRPC stream: prepare_executor span
    Runner->>Workhorse: gRPC stream: pull_image span
    Runner->>Workhorse: gRPC stream: get_sources span
    Runner->>Workhorse: gRPC stream: ... more spans
    Runner->>Workhorse: gRPC stream: job_execution span (end)

    Note over NATS,CH: Async processing (continuous)
    NATS->>Enricher: Consume events
    Enricher->>Enricher: Denormalize spans to rows
    Enricher->>NATS: Publish enriched events
    NATS->>Exporter: Consume enriched events
    Exporter->>CH: Insert into ci_finished_builds_telemetry
```

**Why gRPC streaming**:

- **Real-time collection**: Spans submitted as they complete, not batched at job end
- **Job Router alignment**: KAS uses gRPC for Runner communication; telemetry follows the same pattern
- **Long-running jobs**: No need to accumulate spans in memory for hours-long jobs
- **Efficient**: Persistent connection avoids per-request overhead

**Why Workhorse as entry point**:

- No firewall changes needed for self-managed runners (existing Workhorse connectivity)
- Runner streams telemetry directly to Workhorse (same pattern as job logging - bypasses KAS)
- KAS streams its own scheduling spans directly to Workhorse
- Authentication (job token + runner token) handled at the Workhorse layer using existing validation logic
- Workhorse forwards validated spans to the OTEL Ingester without Rails involvement

**Why Data Insights Platform**:

- No PostgreSQL staging table needed - data flows directly to ClickHouse
- NATS provides backpressure handling and decoupled ingestion/persistence
- Leverages existing [OTEL ingester](https://gitlab.com/gitlab-org/opstrace/opstrace/-/tree/main/go/cmd/tracing) and
  [ClickHouse exporter](https://gitlab.com/gitlab-org/opstrace/opstrace/-/blob/main/go/pkg/otel/exporter/gitlabobservabilityexporter/exporter_traces.go)
  from GitLab Observability work
- Platform is production-ready, currently powering Usage Billing for DAP

## Design and implementation details

### Telemetry ingestion endpoint

Telemetry sources (Runner, Job Router) stream spans through gRPC to Workhorse, which forwards to the OTEL Ingester.

```protobuf
service CITelemetry {
  // Stream spans for a job in real-time
  rpc StreamSpans(stream StreamSpansRequest) returns (StreamSpansResponse);
}

message StreamSpansRequest {
  string job_token = 1;
  string runner_token = 2;
  int64 job_id = 3;
  // OTLP-encoded span (one span per message)
  opentelemetry.proto.trace.v1.Span span = 4;
}

message StreamSpansResponse {
  // Number of spans successfully processed
  int32 accepted_count = 1;
}
```

The endpoint accepts OpenTelemetry Protocol (OTLP) encoded spans.
The Runner uses the OpenTelemetry Go SDK (`go.opentelemetry.io/otel`) to create spans and stream them.

**Streaming benefits**:

- Spans submitted immediately as CI Functions complete
- No memory accumulation for long-running jobs
- Graceful handling of job cancellation (partial telemetry preserved)

Workhorse validates authentication tokens (job token + runner token) using existing Runner authentication logic,
then forwards spans to the Data Insights Platform OTEL Ingester. Rails is not involved in the telemetry path.

**gRPC status codes**:

- `OK`: Span accepted for processing
- `INVALID_ARGUMENT`: Malformed span or schema validation failure
- `UNAUTHENTICATED`: Invalid or missing job/runner token
- `PERMISSION_DENIED`: Runner not assigned to this job
- `NOT_FOUND`: Job ID does not exist
- `RESOURCE_EXHAUSTED`: Rate limit exceeded or span too large

**Error handling**: Validation failures return gRPC errors with details. The Runner logs errors but does not
fail the job, as telemetry is non-critical. Transient errors (for example, `UNAVAILABLE`) may be retried with backoff.

#### Span format

Each streamed span follows the [OTLP specification](https://opentelemetry.io/docs/specs/otlp/). Each CI Function
is a span with:

- **Span name**: The function name (for example, `pull_image`, `restore_cache`)
- **Trace ID**: The job ID encoded as 32-character hex (simple, direct mapping enables easy job correlation)
- **Span ID**: Derived deterministically from job context (for example, hash of `job_id + span_name + start_time`) to ensure uniqueness for each span
- **Parent span ID**: The parent span's ID (for example, CI Function spans reference `job_execution` as parent)
- **Timestamps**: `start_time` and `end_time` as OTLP timestamps (see [Open Question: Clock synchronization](#open-questions))
- **Attributes**:
  - Core: `ci.span.status`
  - Resource: `ci.resource.type`, `ci.resource.key`, `ci.resource.operation`, `ci.resource.hit`
  - Network: `ci.network.rx_bytes`, `ci.network.tx_bytes`
  - Operation: `ci.operation.retry_count`, `ci.operation.error_message`
  - Extended: function-specific attributes (see [Metadata attributes by function type](#metadata-attributes-by-function-type))

Example OTLP span for a cache restore operation in job `12345` (JSON representation):

```json
{
  "name": "restore_cache",
  "traceId": "00000000000000000000000000003039",
  "spanId": "EEE19B7EC3C1B174",
  "parentSpanId": "DDD19B7EC3C1B173",
  "startTimeUnixNano": "1736690408900000000",
  "endTimeUnixNano": "1736690412100000000",
  "status": { "code": "STATUS_CODE_OK" },
  "attributes": [
    { "key": "ci.span.status", "value": { "stringValue": "success" } },
    { "key": "ci.operation.retry_count", "value": { "intValue": "0" } },
    { "key": "ci.resource.type", "value": { "stringValue": "cache" } },
    { "key": "ci.resource.key", "value": { "stringValue": "ruby-gems-a1b2c3d4e5f6" } },
    { "key": "ci.resource.operation", "value": { "stringValue": "restore" } },
    { "key": "ci.resource.hit", "value": { "boolValue": true } },
    { "key": "ci.network.rx_bytes", "value": { "intValue": "52428800" } }
  ]
}
```

Note: `parentSpanId` references the `job_execution` span (`DDD19B7EC3C1B173`), which is the Runner's root span for this job.

Example spans for a complete job (simplified, showing key attributes):

| Span name | Resource type | Resource key | Operation | Hit |
|-----------|---------------|--------------|-----------|-----|
| `pull_image` | `image` | `registry.gitlab.com/.../ci-image:v2.3.1` | `pull` | `false` |
| `get_sources` | `repository` | `https://gitlab.com/.../project.git` | `fetch` | - |
| `restore_cache` | `cache` | `ruby-gems-a1b2c3d4e5f6` | `restore` | `true` |
| `step_script` | - | - | - | - |
| `upload_artifacts` | `artifact` | `junit-report` | `upload` | - |
| `upload_artifacts` | `artifact` | `coverage-html` | `upload` | - |

Note: Multiple artifacts result in multiple `upload_artifacts` spans, each with its own timing and resource key.

#### CI Function types

The telemetry system captures timing and metadata for CI Functions. Initially, these map to existing
Runner job stages, but the schema is designed to accommodate the evolving CI Functions architecture
and user-defined functions.

| Function | Description | Resource type | Resource operation | Resource key example |
|----------|-------------|---------------|-------------------|----------------------|
| `pull_image` | Docker image pull | `image` | `pull` | `registry.gitlab.com/group/project:tag` |
| `prepare_executor` | Executor preparation | - | - | - |
| `prepare_script` | Script preparation | - | - | - |
| `get_sources` | Source repository retrieval | `repository` | `fetch`, `clone`, or `none` | `https://gitlab.com/group/project.git` |
| `restore_cache` | Cache download | `cache` | `restore` | `ruby-gems-a1b2c3d4` |
| `download_artifacts` | Artifact download | `artifact` | `download` | `rspec-junit-report` |
| `step_script` | Main script execution | - | - | - |
| `after_script` | After script execution | - | - | - |
| `archive_cache` | Cache upload | `cache` | `archive` | `ruby-gems-a1b2c3d4` |
| `upload_artifacts` | Artifact upload | `artifact` | `upload` | `rspec-junit-report` |

As CI Functions adoption grows, additional types will be added (for example, `step_run`, `step_action`)
with their corresponding attributes.

CI Functions execute as a directed acyclic graph (DAG). The step-runner will represent each function as a separate OTLP span. When a function calls another function, those calls will become child spans in the trace hierarchy.

If function authors want to emit custom metrics, the step-runner will provide a built-in mechanism. This will automatically handle telemetry context propagation, so function authors won't need to manually pass telemetry data between functions.

#### Metadata attributes by function type

In addition to the core columns, functions report extended attributes stored in the `metadata` JSON field:

| Function | Transfer columns | Metadata attributes |
|----------|------------------|---------------------|
| `pull_image` | `rx_bytes` = image size | - |
| `get_sources` | `rx_bytes` = data pulled | `ci.git.depth`, `ci.git.filter`, `ci.git.strategy` |
| `restore_cache` | `rx_bytes` = cache size | - |
| `archive_cache` | `tx_bytes` = cache size | - |
| `download_artifacts` | `rx_bytes` = artifact size | `ci.artifact.type` |
| `upload_artifacts` | `tx_bytes` = artifact size | `ci.artifact.type` |

Attribute descriptions:

- `ci.network.rx_bytes`: Bytes received (downloaded) during the operation. Stored in `rx_bytes` column.
- `ci.network.tx_bytes`: Bytes transmitted (uploaded) during the operation. Stored in `tx_bytes` column.
- `ci.git.depth`: Clone/fetch depth (for example, `50` for shallow clone)
- `ci.git.filter`: Partial clone filter (for example, `blob:none`)
- `ci.git.strategy`: Git strategy used (`fetch`, `clone`, `none`)
- `ci.artifact.type`: Artifact report type (`junit`, `coverage`, `archive`, etc.)
- `ci.operation.error_message`: Error details for failed operations (set through Operation attributes, not function-specific)

#### Resource abstraction

Many CI Functions interact with external resources (caches, artifacts, images, repositories). To enable efficient
aggregation queries across function types without parsing JSON, we extract common resource patterns into dedicated columns:

| Column | Type | Description |
|--------|------|-------------|
| `resource_type` | `LowCardinality(String)` | Category: `cache`, `artifact`, `image`, `repository` |
| `resource_key` | `String` | Identifier: cache key, artifact name, image URI, repo URL |
| `resource_operation` | `LowCardinality(String)` | Action: `pull`, `fetch`, `clone`, `none`, `restore`, `archive`, `upload`, `download` |
| `resource_hit` | `LowCardinality(String)` | Whether resource was found/cached (`'true'`), missing/pulled (`'false'`), or N/A (`''`) |

This enables queries like:

- "Average cache hit ratio across all projects" - filter by `resource_type = 'cache'`, aggregate `resource_hit`
- "Most frequently accessed artifacts" - filter by `resource_type = 'artifact'`, group by `resource_key`
- "Image pull frequency by registry" - filter by `resource_type = 'image'`, extract registry from `resource_key`

Functions without resources (for example, `prepare_executor`, `step_script`) leave these columns empty.

**Multiple resources**: When a function operates on multiple resources (for example, uploading several artifacts),
the Runner reports each as a separate function entry with its own timing. This enables per-resource performance analysis
and keeps the schema simple (one row = one resource operation).

### ClickHouse schema

```sql
CREATE TABLE ci_finished_builds_telemetry
(
    build_id UInt64 CODEC(DoubleDelta, LZ4) DEFAULT 0,
    project_id UInt64 CODEC(DoubleDelta, LZ4) DEFAULT 0,
    runner_id UInt64 CODEC(DoubleDelta, LZ4) DEFAULT 0,
    runner_manager_system_xid String CODEC(ZSTD(1)) DEFAULT '',
    trace_id FixedString(32) CODEC(ZSTD(1)) DEFAULT '',
    span_id FixedString(16) CODEC(ZSTD(1)) DEFAULT '',
    parent_span_id FixedString(16) CODEC(ZSTD(1)) DEFAULT '',
    traversal_path String CODEC(ZSTD(3)) DEFAULT multiIf(
      coalesce(project_id, 0) != 0, dictGetOrDefault('project_traversal_paths_dict', 'traversal_path', project_id, '0/'),
      '0/'
    ),
    span_name LowCardinality(String) DEFAULT '',
    status LowCardinality(String) DEFAULT '',
    start_time DateTime64(6, 'UTC') CODEC(Delta, ZSTD(1)) DEFAULT 0,
    duration_ms UInt32 DEFAULT 0,
    retry_count UInt8 DEFAULT 0,
    resource_type LowCardinality(String) DEFAULT '',
    resource_operation LowCardinality(String) DEFAULT '',
    resource_key String CODEC(ZSTD(1)) DEFAULT '',
    resource_hit LowCardinality(String) DEFAULT '',
    rx_bytes Int64 DEFAULT -1,
    tx_bytes Int64 DEFAULT -1,
    metadata String CODEC(ZSTD(3)) DEFAULT '',
    created_at DateTime64(6, 'UTC') CODEC(Delta, ZSTD(1)) DEFAULT now(),
    version DateTime64(6, 'UTC') CODEC(Delta, ZSTD(1)) DEFAULT now(),
    deleted Bool CODEC(ZSTD(1)) DEFAULT false
)
ENGINE = ReplacingMergeTree(version, deleted)
PARTITION BY toYYYYMM(created_at)
ORDER BY (traversal_path, build_id, span_name, start_time)
TTL created_at + INTERVAL 180 DAY;
```

Notes:

- Compression codecs are based on [preliminary research](https://gitlab.com/gitlab-org/analytics-section/siphon/-/issues/172) and should be validated with representative data before table creation.
- `trace_id`, `span_id`, and `parent_span_id` store OTLP trace context as fixed-length hex strings. These enable
  reconstructing span hierarchies for CI Functions DAG execution, where functions can call other functions.
- `status` captures span outcome: `success`, `failed`, or `skipped`. Enables filtering for failed operations.
- `retry_count` tracks retry attempts for operations that support retries (cache, artifact operations).
- `runner_id` and `runner_manager_system_xid` enable runner-level performance analysis without joining to `ci_finished_builds`.
- `traversal_path` enables org/group/project level reporting using
  [Siphon-like hierarchy de-normalization](https://docs.gitlab.com/development/database/clickhouse/clickhouse_table_design_with_siphon/#create-a-hierarchy-lookup-optimized-table).
  The value is computed at insert time from a dictionary lookup.
- `resource_type`, `resource_key`, `resource_operation`, and `resource_hit` enable efficient aggregation queries (for example, cache hit ratios) without JSON extraction. See [Resource abstraction](#resource-abstraction).
- `rx_bytes` and `tx_bytes` track bytes received and transmitted during network operations. This enables transfer rate analysis
  (`rx_bytes / duration_ms` for download speed) and cross-function aggregations. Populated based on function type:
  downloads (`pull_image`, `get_sources`, `restore_cache`, `download_artifacts`) set `rx_bytes`;
  uploads (`archive_cache`, `upload_artifacts`) set `tx_bytes`.
  Default is `-1` (not reported/unavailable) to distinguish from `0` (reported as zero bytes). Use `WHERE rx_bytes >= 0` to filter to spans that reported the metric.
- `metadata` is stored as `String` rather than ClickHouse's native `JSON` type. While the `JSON` type (stable since ClickHouse 24.1)
  offers direct path access, GitLab still supports ClickHouse 23.x and existing tables use `String` for JSON data.
  We follow this convention for consistency. The `resource_*` columns handle the most common query patterns;
  `metadata` is for less-frequently-queried fields.
- The ORDER BY columns `(traversal_path, build_id, span_name, start_time)` also serve as the PRIMARY KEY for deduplication in ReplacingMergeTree.
- `traversal_path` is first in ORDER BY to optimize queries filtering by project or namespace hierarchy.
- End time can be computed as `start_time + duration_ms` when needed; storing only `start_time` reduces storage.
- `duration_ms` is materialized for efficient filtering and aggregation without computing from timestamps.
- 180-day TTL matches existing time spans available in the GitLab dashboards.

#### Span hierarchy

The following diagram illustrates the span hierarchy for a typical job:

```mermaid
gantt
    title CI Job Telemetry - Span Hierarchy Example (Job #12345)
    dateFormat HH:mm:ss
    axisFormat %H:%M:%S

    section Depth 1 - Rails
    job_lifecycle (root)           :crit, rails, 00:00:00, 3m

    section Depth 2 - Job Router
    job_pending                    :active, jr1, 00:00:00, 3s
    job_routing                    :active, jr2, after jr1, 2s
    job_admitted                   :active, jr3, after jr2, 2s
    job_assigned                   :active, jr4, after jr3, 1s
    job_running                    :active, jr5, 00:00:08, 170s

    section Depth 3 - Runner
    job_execution                  :exec, 00:00:08, 170s

    section Depth 4 - CI Functions
    prepare_executor               :prep, 00:00:08, 4s
    pull_image                     :pull, after prep, 13s
    get_sources                    :git, after pull, 10s
    restore_cache                  :cache, after git, 7s
    step_script                    :script, after cache, 108s
    archive_cache                  :archive, after script, 8s
    upload_artifacts (junit)       :up1, after archive, 7s
    upload_artifacts (coverage)    :up2, after up1, 5s
```

The Job Router spans align with the [job state machine](/handbook/engineering/architecture/design-documents/runner_job_router/#phase-3-full-job-orchestration): `pending → routing → admitted → assigned → running`. The Runner's `job_execution` span runs within the Job Router's `job_running` state and owns all CI Function spans as children.

The hierarchy depth is extensible. As CI Functions mature, nested function calls (for example, `step_run` invoking `step_action`) would add deeper levels to the trace.

### Data Insights Platform pipeline

The telemetry pipeline leverages the [Data Insights Platform](/handbook/engineering/architecture/design-documents/data_insights_platform/)
components, reusing existing infrastructure from GitLab Observability:

1. **OTEL Ingester**: Receives OTLP telemetry from Runner, validates authentication, and publishes to NATS.
   Based on the existing [tracing ingester](https://gitlab.com/gitlab-org/opstrace/opstrace/-/tree/main/go/cmd/tracing).

1. **Enricher**: Consumes events from NATS and transforms OTLP spans into denormalized rows:
   - `span_name` ← OTLP span name
   - `start_time` ← OTLP span start timestamp
   - `duration_ms` ← computed from OTLP span timestamps
   - `resource_type`, `resource_key`, `resource_operation`, `resource_hit` ← extracted from `ci.resource.*` span attributes
   - `metadata` ← all span attributes serialized as JSON string
   - `project_id` ← extracted from OTLP resource attributes (used by ClickHouse to compute `traversal_path`)

   Enriched events are published back to NATS.

1. **ClickHouse Exporter**: Consumes enriched events from NATS and inserts into the `ci_finished_builds_telemetry` table.
   Based on the existing [GitLab Observability exporter](https://gitlab.com/gitlab-org/opstrace/opstrace/-/blob/main/go/pkg/otel/exporter/gitlabobservabilityexporter/exporter_traces.go).

**Benefits of this approach**:

- No PostgreSQL staging table - reduces database load and complexity
- NATS provides backpressure handling for high-volume telemetry
- Decoupled ingestion and persistence enables independent scaling
- Reuses battle-tested components from GitLab Observability

#### Data transformation example

This example shows how a job with multiple CI Functions is transformed as it flows through the pipeline.
Each streamed span results in a ClickHouse row.

**Trace and span ID encoding**:

- **Trace ID**: The job ID encoded as a zero-padded 32-character hex string: `fmt.Sprintf("%032x", jobID)`. For job ID `12345`, this produces `00000000000000000000000000003039`. All spans for the same job share this trace ID.
- **Span IDs**: All span IDs (including the root span) are derived from job context (for example, hash of `job_id + span_name + start_time`) to ensure uniqueness across job executions.
- **Parent span ID**: CI Function spans reference the `job_execution` span ID as their parent, establishing the hierarchy.

**1. Runner streams OTLP spans (shown as batch for illustration):**

```json
{
  "resourceSpans": [{
    "resource": {
      "attributes": [
        { "key": "ci.job.id", "value": { "intValue": "12345" } },
        { "key": "ci.project.id", "value": { "intValue": "67890" } },
        { "key": "ci.runner.id", "value": { "intValue": "1001" } },
        { "key": "ci.runner_manager.system_xid", "value": { "stringValue": "r_vMRp4ZzJkLy2" } }
      ]
    },
    "scopeSpans": [{
      "spans": [
        {
          "name": "restore_cache",
          "traceId": "00000000000000000000000000003039",
          "spanId": "EEE19B7EC3C1B174",
          "parentSpanId": "DDD19B7EC3C1B173",
          "startTimeUnixNano": "1736690408900000000",
          "endTimeUnixNano": "1736690412100000000",
          "attributes": [
            { "key": "ci.resource.type", "value": { "stringValue": "cache" } },
            { "key": "ci.resource.key", "value": { "stringValue": "ruby-gems-a1b2c3d4" } },
            { "key": "ci.resource.operation", "value": { "stringValue": "restore" } },
            { "key": "ci.resource.hit", "value": { "boolValue": true } }
          ]
        },
        {
          "name": "step_script",
          "traceId": "00000000000000000000000000003039",
          "spanId": "FFF19B7EC3C1B175",
          "parentSpanId": "DDD19B7EC3C1B173",
          "startTimeUnixNano": "1736690412100000000",
          "endTimeUnixNano": "1736690532100000000",
          "attributes": []
        },
        {
          "name": "upload_artifacts",
          "traceId": "00000000000000000000000000003039",
          "spanId": "AAA19B7EC3C1B176",
          "parentSpanId": "DDD19B7EC3C1B173",
          "startTimeUnixNano": "1736690532100000000",
          "endTimeUnixNano": "1736690535600000000",
          "attributes": [
            { "key": "ci.resource.type", "value": { "stringValue": "artifact" } },
            { "key": "ci.resource.key", "value": { "stringValue": "junit-report" } },
            { "key": "ci.resource.operation", "value": { "stringValue": "upload" } }
          ]
        },
        {
          "name": "upload_artifacts",
          "traceId": "00000000000000000000000000003039",
          "spanId": "BBB19B7EC3C1B177",
          "parentSpanId": "DDD19B7EC3C1B173",
          "startTimeUnixNano": "1736690535600000000",
          "endTimeUnixNano": "1736690538200000000",
          "attributes": [
            { "key": "ci.resource.type", "value": { "stringValue": "artifact" } },
            { "key": "ci.resource.key", "value": { "stringValue": "coverage-html" } },
            { "key": "ci.resource.operation", "value": { "stringValue": "upload" } }
          ]
        }
      ]
    }]
  }]
}
```

**2. Enricher extracts and denormalizes into multiple records:**

The enricher parses the OTLP structure and produces one record per span:

| `build_id` | `span_name` | `status` | `duration_ms` | `retry_count` | `resource_type` | `resource_key` | `resource_hit` |
|------------|-------------|----------|---------------|---------------|-----------------|----------------|----------------|
| 12345 | `restore_cache` | `success` | 3200 | 0 | `cache` | `ruby-gems-a1b2c3d4` | `true` |
| 12345 | `step_script` | `success` | 120000 | 0 | | | |
| 12345 | `upload_artifacts` | `success` | 3500 | 0 | `artifact` | `junit-report` | |
| 12345 | `upload_artifacts` | `failed` | 2600 | 2 | `artifact` | `coverage-html` | |

Field mapping:

- `build_id` ← `resource.attributes["ci.job.id"]`
- `project_id` ← `resource.attributes["ci.project.id"]`
- `runner_id` ← `resource.attributes["ci.runner.id"]`
- `runner_manager_system_xid` ← `resource.attributes["ci.runner_manager.system_xid"]`
- `traversal_path` ← computed automatically by ClickHouse from `project_id` through dictionary lookup
- `trace_id` ← `span.traceId`
- `span_id` ← `span.spanId`
- `parent_span_id` ← `span.parentSpanId`
- `span_name` ← `span.name`
- `status` ← `attributes["ci.span.status"]`
- `retry_count` ← `attributes["ci.operation.retry_count"]`
- `start_time` ← `span.startTimeUnixNano` (converted)
- `duration_ms` ← computed from `span.endTimeUnixNano - span.startTimeUnixNano`
- `resource_*` ← extracted from `ci.resource.*` span attributes
- `rx_bytes` ← `attributes["ci.network.rx_bytes"]`
- `tx_bytes` ← `attributes["ci.network.tx_bytes"]`
- `metadata` ← remaining span attributes serialized as JSON (includes `ci.operation.error_message` for failed spans)

**3. ClickHouse Exporter inserts multiple rows:**

```sql
INSERT INTO ci_finished_builds_telemetry
  (build_id, project_id, runner_id, runner_manager_system_xid,
   trace_id, span_id, parent_span_id, span_name, status,
   start_time, duration_ms, retry_count,
   resource_type, resource_key, resource_operation, resource_hit,
   rx_bytes, tx_bytes, metadata)
VALUES
  (12345, 67890, 1001, 'r_vMRp4ZzJkLy2',
   '00000000000000000000000000003039', 'EEE19B7EC3C1B174', 'DDD19B7EC3C1B173', 'restore_cache', 'success',
   '2025-01-12 14:30:08.900', 3200, 0,
   'cache', 'ruby-gems-a1b2c3d4', 'restore', 'true',
   52428800, 0, '{}'),
  (12345, 67890, 1001, 'r_vMRp4ZzJkLy2',
   '00000000000000000000000000003039', 'FFF19B7EC3C1B175', 'DDD19B7EC3C1B173', 'step_script', 'success',
   '2025-01-12 14:30:12.100', 120000, 0,
   '', '', '', '',
   0, 0, '{}'),
  (12345, 67890, 1001, 'r_vMRp4ZzJkLy2',
   '00000000000000000000000000003039', 'AAA19B7EC3C1B176', 'DDD19B7EC3C1B173', 'upload_artifacts', 'success',
   '2025-01-12 14:32:12.100', 3500, 0,
   'artifact', 'junit-report', 'upload', '',
   0, 1048576, '{"ci.artifact.type":"junit"}'),
  (12345, 67890, 1001, 'r_vMRp4ZzJkLy2',
   '00000000000000000000000000003039', 'BBB19B7EC3C1B177', 'DDD19B7EC3C1B173', 'upload_artifacts', 'failed',
   '2025-01-12 14:32:15.600', 2600, 2,
   'artifact', 'coverage-html', 'upload', '',
   0, 2097152, '{"ci.artifact.type":"coverage","ci.operation.error_message":"connection timeout"}');
```

The `traversal_path` column is computed automatically by ClickHouse using the `DEFAULT` expression
that looks up the project's namespace hierarchy from `project_traversal_paths_dict`.

### GitLab Runner changes

The Runner streams telemetry spans in real-time as each CI Function completes.
A persistent gRPC connection to Workhorse is established at job start and used throughout execution.
Key implementation points:

1. **gRPC streaming**: Open a `StreamSpans` connection at job start, stream spans as CI Functions complete
1. **Timing collection**: Runner already tracks section start/end for trace log output; extend this to stream structured span data. The trace context (`trace_id`, `span_id`) enables future [correlation with CI job logs](#ci-job-log-correlation).
1. **Metadata enrichment**: Add relevant context (image names, cache keys, Git parameters) from the job configuration
1. **Graceful degradation**: If the stream fails, buffer spans locally and retry; do not fail the job for telemetry issues
1. **Feature negotiation**: Runner uses feature negotiation to determine GitLab capabilities. Add a new feature `job_telemetry` to `GitlabFeatures` that GitLab returns when the endpoint is available through the `/api/v4/jobs/:id/request` response under the `features` object. Runner checks this before attempting to open the telemetry stream.
1. **CI Functions support**: As the Runner adopts CI Functions, each function becomes a streamed span
1. **Connection lifecycle**: Stream closes gracefully after `job_execution` span is sent (after `after_script` and artifact upload)

NOTE: See [Open Question: Runner implementation approach](#open-questions) for additional implementation details to be decided.

### Rate limiting and security

- gRPC stream authenticated by both job token and runner token (dual authentication)
  - Job token validates the job exists and is in a valid state
  - Runner token validates the runner is authorized and is the one executing the job
- Rate limited per stream: maximum spans per second per job (protects against runaway telemetry)
- Individual span size limited to 4 KB (sufficient for metadata, prevents abuse)
- Maximum spans per job: 1000 (covers complex jobs with many CI Functions)

## Threat Model

This section analyzes security considerations for the telemetry endpoint.

### Assets

| Asset | Description | Sensitivity |
|-------|-------------|-------------|
| Telemetry data | Timing and metadata for CI Functions | Low - operational metrics, no secrets |
| Job tokens | Authentication tokens for Runner-to-GitLab communication | High - grants job-scoped API access |
| ClickHouse data | Aggregated telemetry across projects | Medium - could reveal usage patterns |

### Threat actors

| Actor | Capability | Motivation |
|-------|------------|------------|
| Malicious Runner operator | Controls Runner infrastructure | Data exfiltration, resource abuse |
| Compromised job | Code execution within job container | Lateral movement, data injection |
| External attacker | Network access to GitLab API | DoS, data manipulation |

### Threats and mitigations

#### T1: Unauthorized telemetry submission

**Threat**: Attacker submits fake telemetry data for jobs they don't control.

**Mitigations**:

- Dual authentication required: both job token and runner token
- Job token validated against the specific job ID in the URL
- Runner token validated against the runner assigned to the job (`Ci::Build#runner_id`)

#### T2: Telemetry data injection

**Threat**: Malicious metadata values used to attack downstream systems (ClickHouse, Grafana).

**Mitigations**:

- Strict schema validation on all input fields
- Span names validated against known function types (built-in Runner functions and registered CI Functions)
- Metadata field validation (type checking, length limits)
- ClickHouse Exporter handles type conversion and escaping during batch insertion

#### T3: Denial of service through excessive streaming

**Threat**: Attacker streams excessive spans to exhaust resources.

**Mitigations**:

- Individual span size limit: 4 KB
- Maximum spans per job: 1000
- Rate limiting: Maximum spans per second per stream
- gRPC flow control provides natural backpressure
- Stream terminated if job completes or is cancelled

#### T4: Information disclosure through metadata

**Threat**: Sensitive information leaked through metadata fields (for example, image names containing tokens).

**Mitigations**:

- Metadata fields are predefined with known semantics (for example, only textual field allowed is `resource_key`)
- Maximum number of metadata fields available for storage per CI Function: 10
- Documentation warns against embedding secrets in CI/CD Function metadata
- Future: Consider some form of introspection on CI Functions so that administrators can review
  generated telemetry metadata.
- Future: Consider scrubbing patterns that look like tokens/credentials

#### T5: Timing-based information disclosure

**Threat**: Telemetry timing data reveals information about job internals to unauthorized users.

**Mitigations**:

- Telemetry data inherits project visibility permissions
- ClickHouse queries filtered by project access
- No cross-project aggregation without explicit permission

### Security controls summary

| Control | Implementation |
|---------|----------------|
| Authentication | CI job and runner token |
| Authorization | Runner-to-job assignment verification |
| Input validation | Schema validation, allowlists |
| Rate limiting | Per-stream rate limit, max spans per job |
| Size limiting | 4 KB per span, 1000 spans max per job |
| Data isolation | Project-scoped queries in ClickHouse |

## Relationship to GitLab Observability

[GitLab Observability](https://docs.gitlab.com/operations/observability/) is building a comprehensive observability platform
for monitoring applications and infrastructure. This CI job telemetry work is **complementary**, not competing:

### How they relate

| Aspect | GitLab Observability | CI Job Telemetry |
|--------|---------------------|------------------|
| **Focus** | Application and infrastructure monitoring | CI/CD pipeline performance |
| **Data source** | User applications, deployed services | GitLab Runner internals |
| **Instrumentation** | User-configured (OpenTelemetry SDKs, agents) | Automatic (Runner reports without user action) |
| **Scope** | Production runtime behavior | Build-time operations |
| **Data access** | SigNoz UI (embedded iframe) | Direct ClickHouse queries, GitLab APIs |

### Complementary value

This work **enables** GitLab Observability to gain deeper CI/CD insights by:

1. **Providing Runner-level data**: Telemetry from inside the Runner (image pulls, cache operations, Git fetches) is not accessible to user-space instrumentation
2. **Automatic collection**: No user configuration required - data flows automatically once the feature is enabled
3. **Correlation potential**: Future integration could correlate CI job telemetry with deployment traces

### Architecture differences

GitLab Observability embeds [SigNoz](https://signoz.io/) in an iframe, with SigNoz managing its own ClickHouse instance
for trace and metrics storage. This proposal uses GitLab's existing ClickHouse infrastructure (through `CiFinishedBuildsSyncWorker`),
keeping CI telemetry data within GitLab's direct control and existing data pipelines.

### Managing overlap risk

As both initiatives evolve, there is potential for duplicate work streams, particularly around visualization
(both may build dashboards for CI/CD metrics).

By adopting OTLP as our telemetry format, we significantly reduce format alignment risk - both this proposal
and GitLab Observability (through SigNoz) use OpenTelemetry.

To mitigate remaining risks:

1. **Regular sync**: Maintain communication between Verify and Observability teams
2. **Data bridging**: Evaluate whether CI telemetry could be exported to SigNoz for unified observability views
   (OTLP format makes this straightforward)

Regardless of these considerations, Runner job telemetry addresses an immediate need that cannot wait for
broader Observability platform alignment - teams need CI/CD performance data today.

## Alternative Solutions

### Alternative 1: Parse telemetry from trace logs

**Approach**: Parse structured telemetry data embedded in job trace logs.

**Pros**:

- No new endpoint needed
- Runner changes minimal (mostly log formatting)

**Cons**:

- Requires parsing potentially large log files
- Higher computational cost on GitLab side
- More brittle (log format changes could break parsing)
- Cannot capture data for operations after trace is closed

**Decision**: Rejected in favor of dedicated endpoint for simplicity and reliability.

### Alternative 2: Custom JSON format

**Approach**: Use a custom JSON schema instead of OTLP for telemetry data.

**Pros**:

- Simpler to implement initially
- Easier to debug (plain JSON)
- No dependency on OpenTelemetry libraries

**Cons**:

- Custom schema requires manual versioning and evolution
- No span hierarchy (flat list of functions)
- Requires conversion layer if we later want to integrate with observability platforms
- Misses opportunity to align with industry standards

**Decision**: Rejected. While simpler initially, the lack of span hierarchy and future integration
capabilities make this less attractive than OTLP, especially given that OpenTelemetry libraries
are already available in both Rails and Go.

<details>
<summary>Example custom JSON payload (for reference)</summary>

```json
{
  "schema_version": "1.0",
  "reported_at": "2025-01-12T14:32:45.123Z",
  "functions": [
    {
      "name": "pull_image",
      "start_time": "2025-01-12T14:29:58.150Z",
      "duration_ms": 1850,
      "metadata": {
        "resource_type": "image",
        "resource_key": "registry.gitlab.com/mygroup/myproject/ci-image:v2.3.1",
        "resource_operation": "pull",
        "resource_hit": false
      }
    },
    {
      "name": "get_sources",
      "start_time": "2025-01-12T14:30:02.400Z",
      "duration_ms": 6500,
      "metadata": {
        "resource_type": "repository",
        "resource_key": "https://gitlab.com/mygroup/myproject.git",
        "resource_operation": "fetch",
        "git_depth": 50,
        "git_filter": "blob:none"
      }
    },
    {
      "name": "restore_cache",
      "start_time": "2025-01-12T14:30:08.900Z",
      "duration_ms": 3200,
      "metadata": {
        "resource_type": "cache",
        "resource_key": "ruby-gems-a1b2c3d4e5f6",
        "resource_operation": "restore",
        "resource_hit": true
      }
    },
    {
      "name": "step_script",
      "start_time": "2025-01-12T14:30:14.600Z",
      "duration_ms": 135400
    },
    {
      "name": "upload_artifacts",
      "start_time": "2025-01-12T14:32:35.500Z",
      "duration_ms": 9500,
      "metadata": {
        "resource_type": "artifact",
        "resource_key": "rspec-junit-report",
        "resource_operation": "upload",
        "artifact_type": "junit"
      }
    }
  ]
}
```

</details>

### Alternative 3: HTTP batch endpoint

**Approach**: Use HTTP POST to submit all spans at job completion instead of gRPC streaming.

**Pros**:

- Simpler to implement initially
- Easier to debug (JSON payloads)
- Consistent with existing Runner-to-GitLab HTTP communication

**Cons**:

- No real-time visibility during job execution
- Memory accumulation for long-running jobs
- Doesn't align with Job Router's gRPC-based architecture
- All-or-nothing: job cancellation loses all telemetry

**Decision**: Rejected. gRPC streaming is necessary to support real-time telemetry and align with the Job Router architecture.

## Future Considerations

### Aggregated metrics for alerting

To enable automated alerting on metric deviations (a stated goal), we'll need pre-aggregated data in ClickHouse.
The MVC stores raw telemetry rows, which works for ad-hoc queries but doesn't scale for continuous alert evaluation.

**Future approach**:

1. **Materialized Views**: Create ClickHouse materialized views that aggregate metrics at useful granularities:
   - Hourly/daily cache hit rates per project
   - p50/p95 span durations per span name and project
   - Rolling averages for trend detection

1. **Baseline tables**: Store computed baselines (for example, 7-day rolling averages) that alerts can compare against

1. **Alert integration**: Integrate with GitLab's existing alerting infrastructure or external systems (Prometheus Alertmanager, PagerDuty) to trigger notifications when:
   - Cache hit rate drops below threshold
   - Artifact upload times exceed baseline by X%
   - New span types appear (potential misconfiguration)

These alerting queries aggregate by `traversal_path` and `span_name`, making them independent of span nesting depth.
Full trace reconstruction with span hierarchies (using `trace_id`, `span_id`, `parent_span_id`) is a separate,
more complex use case - see [GitLab Observability Backend traces querying](https://gitlab.com/gitlab-org/opstrace/opstrace/-/blob/main/go/pkg/query-api/traces/traces.go)
for reference patterns if this becomes a requirement.

This aggregation strategy will be designed in detail when we implement the alerting goal post-MVC.

### CI job log correlation

The trace context (`trace_id`, `span_id`) included in telemetry spans enables future correlation with CI job logs.
OTLP defines three observability signals: **traces** (what we're building), **logs**, and **metrics**.
These signals can be correlated through shared trace context.

**Future scenario**: CI job log lines could be enriched with trace context during collection:

```json
{
  "timestamp": "2025-01-12T14:30:10.123Z",
  "severity": "INFO",
  "body": "Restoring cache from ruby-gems-a1b2c3d4...",
  "trace_id": "00000000000000000000000000003039",
  "span_id": "EEE19B7EC3C1B174"
}
```

This would enable:

- **Log-to-trace navigation**: Click a log line to see the span it belongs to
- **Trace-to-log drill-down**: From a slow `restore_cache` span, jump to its log output
- **Cross-signal queries**: "Show me logs for all failed `upload_artifacts` spans in this project"

This correlation is a natural extension once CI job logs are ingested into an OTLP-compatible system.

## Open Questions

The following questions (non-exhaustive) need team discussion before finalizing the design:

1. **CI Function limit per job**: Is there an existing limit on the number of CI Functions that can be executed as
   part of a job? If not, should we introduce one?

1. **Clock synchronization**: CI Functions can be delegated to step runners executing on different hosts with
   potentially different system clocks.
   This affects absolute timestamps (start/finish times), so we should define a way to synchronize the clocks -
   for example clock skew estimation at request time (simplest),
   or [Hybrid Logical Clocks](https://sergeiturukin.com/2017/06/26/hybrid-logical-clocks.html) (more robust).

1. **Runner implementation approach**: How should telemetry collection integrate with existing Runner code?
   The Runner already tracks section timing for trace output (`common/build_section.go`). Key decisions:
   - Extend existing section tracking vs. separate telemetry collection
   - Which OpenTelemetry Go packages to use (`go.opentelemetry.io/otel` vs. manual span construction)
   - Memory management for span accumulation during long-running jobs (non-issue
     if using gRPC streaming)
   - Custom executor support: Where should telemetry submission code live to prevent custom executors
     from pushing arbitrary data? (The code should be in the Runner core, not executor-controlled)

1. **Job Router telemetry**: The [Job Router](/handbook/engineering/architecture/design-documents/runner_job_router/)
   (KAS Job Router Module) streams its own spans directly to Workhorse (same pattern as Runner).

   Job Router spans would capture the [job state transitions](/handbook/engineering/architecture/design-documents/runner_job_router/#phase-3-full-job-orchestration):
   - `job_pending`: Time waiting in queue
   - `job_routing`: Capability fingerprint matching and runner selection
   - `job_admitted`: Admission controller processing (instance → group → project)
   - `job_assigned`: Final assignment to specific runner
   - `job_running`: Duration of Runner execution phase

   While detailed Job Router telemetry is out of scope for the initial design, the architecture supports
   KAS streaming spans directly to Workhorse → DIP.

1. **Data Insights Platform deployment**: The design uses DIP for telemetry ingestion. Open considerations:
   - Self-Managed and Dedicated deployment approach still being finalized
   - Will require setting up and/or productionizing a new DIP instance for this effort
   - **Timeline commitment needed**: DIP is on the critical path for this feature. We need to align with the
     Platform Insights team on timeline and capacity for supporting this use case.

   Note: User authentication is handled by Workhorse before forwarding to DIP, so DIP receives pre-authenticated
   traffic and does not need its own authentication layer for this use case.

1. **Multiple span sources per job**: Multiple components may contribute spans for the same job (for example, Runner
   and Job Router). With the DIP approach, spans from multiple sources result in multiple ClickHouse rows,
   which is the desired behavior (one row per span).

   **Trace context coordination**: Rails could initialize the trace context (trace ID, root span ID) when the job
   becomes pending, then pass it to the Runner in the job request payload. This would allow:
   - All sources (Rails, Job Router, Runner) to reference the same trace ID
   - Observability platforms to join spans from different sources
   - The Runner to start its trace with the pre-initialized span ID

1. **Resource usage metrics**: Should we capture resource consumption (CPU, memory, disk I/O) at the job level
   and/or per span? This would enable answering questions like:
   - Which jobs are CPU-bound vs. I/O-bound?
   - Which jobs would benefit from larger instance types?
   - Are there resource-intensive spans that could be optimized?
   - What is the disk write throughput for cache archiving?

   **Proposed columns** (similar to `rx_bytes`/`tx_bytes` for network):
   - `disk_read_bytes` (`Int64`): Bytes read from disk during the span
   - `disk_write_bytes` (`Int64`): Bytes written to disk during the span
   - `cpu_time_ms` (`Int64`): CPU time consumed (user + system)

   All would default to `-1` (not reported) to distinguish from `0` (reported as zero), matching the pattern used for `rx_bytes`/`tx_bytes`.

   **OTLP attributes**: `ci.disk.read_bytes`, `ci.disk.write_bytes`, `ci.cpu.time_ms`

   **Use cases by function**:
   - `pull_image`: disk writes (extracted layers), CPU (decompression)
   - `restore_cache`: disk writes (extracted files), CPU (decompression)
   - `archive_cache`: disk reads (source files), disk writes (archive), CPU (compression)
   - `step_script`: varies by workload

   **Considerations**:
   - The Runner would need to collect resource metrics from the executor (container stats, cgroup metrics, `/proc` parsing)
   - Per-span measurement requires capturing deltas before/after each span
   - Not all executors can easily measure these (Docker executor vs. shell executor)
   - Impact on payload size and storage costs

1. **Capability fingerprint as telemetry metadata**: The [Job Router](/handbook/engineering/architecture/design-documents/runner_job_router/#capability-fingerprinting)
   uses capability fingerprinting - a stable hash identifying job-runner compatibility factors (tags, runner type, protected status, project access).

   Should we capture `capability_fingerprint` as a span attribute? This would enable queries like:
   - "Which capability groups have slow cache restores?"
   - "What's the average queue time per capability fingerprint?"
   - "Are certain runner configurations consistently slower?"

   The fingerprint is available from GitLab's runner check endpoint and GraphQL APIs, so it could be included
   in the job payload passed to the Runner.

## References

- Epic: [Build scalable CI job telemetry reporting](https://gitlab.com/groups/gitlab-org/quality/analytics/-/epics/22)
- Related: [Pipeline Insights epic #11835](https://gitlab.com/groups/gitlab-org/-/epics/11835)
- [GitLab Runner Job Router](/handbook/engineering/architecture/design-documents/runner_job_router/) - KAS-based intelligent job routing with capability fingerprinting
- [Data Insights Platform](/handbook/engineering/architecture/design-documents/data_insights_platform/)
- [OTEL Ingester](https://gitlab.com/gitlab-org/opstrace/opstrace/-/tree/main/go/cmd/tracing) (GitLab Observability)
- [ClickHouse Exporter](https://gitlab.com/gitlab-org/opstrace/opstrace/-/blob/main/go/pkg/otel/exporter/gitlabobservabilityexporter/exporter_traces.go) (GitLab Observability)

---

## Changelog (temporary, remove before merging)

<details>
<summary>Major direction changes during review</summary>

1. **OTLP over custom JSON**: Changed from custom JSON payload format to OpenTelemetry Protocol (OTLP) with JSON encoding for industry-standard span hierarchy and future observability integration.

1. **Resource abstraction**: Added generic `resource_type`, `resource_key`, `resource_operation`, `resource_hit` columns to handle diverse CI Functions (cache, artifacts, images, repositories) without function-specific metadata fields.

1. **Separate sync service**: Changed from extending `CiFinishedBuildsSyncService` to a new `CiFinishedBuildsTelemetrySyncService` called by the parent service for better separation of concerns. _(Superseded by #8)_

1. **`traversal_path` column**: Added Siphon-like hierarchy de-normalization to enable org/group/project level reporting in ClickHouse.

1. **`spans` column**: Renamed PostgreSQL column from `functions` to `spans` to align with OTLP terminology and support future data sources like Job Router. _(Superseded by #8)_

1. **Data Insights Platform consideration**: Added as open question - potential alternative to PostgreSQL staging that would use DIP's ingester → NATS → enricher → ClickHouse pipeline. Updated with feedback from the Platform Insights team: DIP is production-ready and an implementation of the OTEL ingester and ClickHouse exporter already exists from their previous work on Opstrace.

1. **Alerting goal**: Added goal for automated alerting when metrics deviate from baselines, with future considerations section on aggregated metrics strategy.

1. **Data Insights Platform adopted**: Replaced PostgreSQL staging approach with DIP pipeline. Workhorse acts as proxy to OTEL Ingester to avoid firewall issues for self-managed runners. Removed PostgreSQL schema and sync service sections.

1. **Runner and trace context**: Added `runner_id`, `runner_manager_system_xid`, `trace_id`, `span_id`, and `parent_span_id` columns to ClickHouse schema. Trace context enables reconstructing span hierarchies for CI Functions DAG execution.

1. **CI Functions terminology**: Renamed "CI/CD Functions" to "CI Functions" per Cameron's feedback. Added context about DAG execution model and automatic telemetry context propagation for custom metrics.

1. **Resource usage open question**: Added open question about capturing resource consumption metrics (CPU, memory, disk I/O) to identify bottlenecks and optimization opportunities.

1. **Fabio's feedback incorporated**:
   - Expanded goals to include AI agent optimization opportunities (bottlenecks, parallelization, cache hits, cost reduction)
   - Clarified multiple telemetry sources architecture (Rails, Job Router, Runner)
   - Added trace context coordination discussion (Rails initializing trace ID for multi-source correlation)
   - Added data access row to Observability comparison table (SigNoz UI vs. direct ClickHouse)
   - Added custom executor consideration to Runner implementation open question

1. **System-level metrics integration**: Aligned with [Epic &22](https://gitlab.com/groups/gitlab-org/quality/analytics/-/epics/22) requirements:
   - Added `status` column (`success`/`failed`/`skipped`) to track span outcomes
   - Added `retry_count` column for operations that support retries (cache, artifacts), sourced from `ci.operation.retry_count` attribute
   - Added "Metadata attributes by function type" table documenting extended attributes:
     - Git operations: `ci.git.depth`, `ci.git.filter`, `ci.git.strategy`
     - Cache operations: `ci.cache.size_bytes`
     - Artifact operations: `ci.artifact.size_bytes`, `ci.artifact.type`
   - Added `ci.operation.*` namespace for operation-level attributes (`ci.operation.retry_count`, `ci.operation.error_message`)
   - Updated data transformation example to show failed span with error in metadata

1. **ClickHouse schema optimizations**:
   - Added compression codecs based on [preliminary research](https://gitlab.com/gitlab-org/analytics-section/siphon/-/issues/172)
   - Removed `finish_time` column (end time = `start_time + duration_ms`)
   - Changed ORDER BY from `(project_id, ...)` to `(traversal_path, ...)` for efficient namespace hierarchy queries
   - Updated rate limiting to allow multiple requests per job per source (Runner, Job Router, Rails) with streaming support
   - Clarified alerting queries are independent of span nesting depth

1. **CI job log correlation**: Added future consideration for correlating telemetry spans with CI job logs through shared trace context (`trace_id`, `span_id`)

1. **Job Router alignment**:
   - Updated span hierarchy to align with Job Router state machine (`pending → routing → admitted → assigned → running`)
   - Fixed Job Router link to point to KAS Job Router Module design document
   - Clarified that Job Router submits telemetry directly to Workhorse (parallel to Runner)
   - Added open question about capturing capability fingerprint as telemetry metadata

1. **Pivot to gRPC streaming**:
   - Changed from HTTP batch endpoint to gRPC streaming for real-time telemetry collection
   - Spans streamed as CI Functions complete, not batched at job end
   - Both Runner and Job Router (KAS) stream through Workhorse to DIP
   - Updated sequence diagram to show streaming flow from both sources
   - Removed "real-time streaming" from non-goals (now a core feature)
   - Updated rate limiting for streaming (per-span limits vs. per-request)

1. **Cross-team dependencies and scope**:
   - Added "Scope and Phases" section with MVC scope and post-MVC phases
   - Added "Cross-Team Dependencies" table listing teams, responsibilities, blocking status
   - Clarified Platform Insights scope: company-wide DIP instance, existing OTEL Ingester and ClickHouse Exporter components
   - Clarified Workhorse auth: user authentication handled by Workhorse before forwarding to DIP
   - Added Workhorse implementation scope section
   - Simplified Self-Managed and Dedicated section (to be expanded by Platform Insights team)

</details>
