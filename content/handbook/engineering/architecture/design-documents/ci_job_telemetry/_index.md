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

The proposed solution introduces a dedicated HTTP endpoint that runners call at job completion
to report structured telemetry data for **CI Functions** - the discrete operations that make up a CI job.
CI Functions are the unified abstraction for all timed operations within a job, encompassing:

- Traditional job sections (prepare, script, after_script)
- Built-in operations (image pull, cache restore, artifact upload)
- [CI/CD Functions](https://docs.gitlab.com/ci/steps/) as the platform adopts the new declarative model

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
- **CI/CD Functions**: Individual functions as jobs migrate to the declarative model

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
- Design a flexible schema that supports both current job stages and the CI/CD Functions model
- Store telemetry in ClickHouse for efficient querying and trend analysis
- Provide the DevExp team (as Customer 0) with data to build Grafana dashboards
- Decrease internal GitLab pipeline failure rate by enabling faster identification of bottlenecks

### Non-Goals

- **User-level telemetry**: Custom metrics from user scripts (test coverage, custom timings) are partially addressed by the existing `metrics_reports` feature. A separate epic handles this.
- **In-product visualization**: Initial delivery focuses on data collection; UI dashboards in GitLab are post-MVC scope
- **Real-time streaming**: This proposal covers batch reporting at job completion, not live streaming during job execution

## Proposal

Implement a dedicated HTTP endpoint that GitLab Runner calls when a job completes to report telemetry metrics. This approach was chosen over parsing trace logs because:

1. **Simplicity**: A dedicated endpoint is straightforward to implement and maintain
1. **Performance**: Avoids the computational cost of parsing potentially large job logs
1. **Reliability**: Structured data is less prone to parsing errors than log text
1. **Flexibility**: Allows the Runner to report metrics not present in logs (for example, internal timing data)
1. **Sufficient for use case**: System-level telemetry only needs a single transmission at job completion, so embedding data in streamed logs adds unnecessary complexity

### High-level architecture

```mermaid
sequenceDiagram
    participant Runner as GitLab Runner
    participant Rails as GitLab Rails
    participant PG as PostgreSQL
    participant Worker as CiFinishedBuildsSyncWorker
    participant CH as ClickHouse

    Runner->>Rails: POST /api/v4/jobs/:id/telemetry
    Rails->>Rails: Validate job token & payload
    Rails->>PG: Store telemetry (ci_build_telemetry table)
    Rails-->>Runner: 201 Created

    Note over Worker,CH: Async (existing worker)
    Worker->>PG: Read pending telemetry
    Worker->>CH: Sync to ci_finished_builds_telemetry
```

## Design and implementation details

### API endpoint

```plaintext
POST /api/v4/jobs/:id/telemetry
Job-Token: <job_token>
Authorization: Bearer <runner_token>
Content-Type: application/json
```

#### Request payload

```json
{
  "schema_version": "1.0",
  "reported_at": "2025-01-12T14:32:45.123Z",
  "functions": [
    {
      "name": "pull_image",
      "start_time": "2025-01-12T14:29:58.150Z",
      "finish_time": "2025-01-12T14:30:00.000Z",
      "metadata": {
        "docker_image": "registry.gitlab.com/mygroup/myproject/ci-image:v2.3.1"
      }
    },
    {
      "name": "get_sources",
      "start_time": "2025-01-12T14:30:02.400Z",
      "finish_time": "2025-01-12T14:30:08.900Z",
      "metadata": {
        "git_kind": "fetch",
        "git_depth": 50,
        "git_filter": "blob:none"
      }
    },
    {
      "name": "restore_cache",
      "start_time": "2025-01-12T14:30:08.900Z",
      "finish_time": "2025-01-12T14:30:12.100Z",
      "metadata": {
        "cache_key": "ruby-gems-a1b2c3d4e5f6",
        "cache_hit": true
      }
    },
    {
      "name": "step_script",
      "start_time": "2025-01-12T14:30:14.600Z",
      "finish_time": "2025-01-12T14:32:30.000Z"
    },
    {
      "name": "upload_artifacts",
      "start_time": "2025-01-12T14:32:35.500Z",
      "finish_time": "2025-01-12T14:32:45.000Z",
      "metadata": {
        "artifact_key": "rspec-junit-report",
        "artifact_type": "junit"
      }
    }
  ]
}
```

#### CI Function types

The telemetry system captures timing and metadata for CI Functions. Initially, these map to existing
Runner job stages, but the schema is designed to accommodate the evolving CI/CD Functions architecture.

| Function | Description | Metadata fields |
|----------|-------------|-----------------|
| `pull_image` | Docker image pull | `docker_image` |
| `prepare_executor` | Executor preparation | - |
| `prepare_script` | Script preparation | - |
| `get_sources` | Git clone/fetch | `git_kind`, `git_depth`, `git_filter` |
| `restore_cache` | Cache download | `cache_key`, `cache_hit` |
| `download_artifacts` | Artifact download | `artifact_key`, `artifact_type` |
| `step_script` | Main script execution | - |
| `after_script` | After script execution | - |
| `archive_cache` | Cache upload | `cache_key` |
| `upload_artifacts` | Artifact upload | `artifact_key`, `artifact_type` |

As CI/CD Functions adoption grows, additional types will be added (for example, `step_run`, `step_action`)
with their corresponding metadata fields. The `schema_version` field in the payload enables backward-compatible evolution.

### Database schema

#### PostgreSQL (staging table)

```ruby
# db/migrate/XXXXXX_create_ci_build_telemetry.rb
class CreateCiBuildTelemetry < Gitlab::Database::Migration[2.2]
  def change
    create_table :ci_build_telemetry do |t|
      t.bigint :build_id, null: false
      t.datetime_with_timezone :reported_at, null: false
      t.jsonb :functions, null: false, default: []
      t.boolean :processed, null: false, default: false
      t.datetime_with_timezone :created_at, null: false

      t.index :build_id, unique: true
      t.index [:processed, :created_at],
              where: 'processed = false',
              name: 'index_ci_build_telemetry_pending_sync'
    end
  end
end
```

#### ClickHouse schema

```sql
CREATE TABLE ci_build_telemetry
(
    build_id UInt64,
    project_id UInt64,
    reported_at DateTime64(3),
    function_name LowCardinality(String),
    start_time DateTime64(3),
    finish_time DateTime64(3),
    duration_ms UInt32,
    metadata String,  -- JSON string for flexibility
    created_at DateTime64(3) DEFAULT now()
)
ENGINE = MergeTree()
PARTITION BY toYYYYMM(reported_at)
ORDER BY (project_id, build_id, function_name, start_time)
TTL reported_at + INTERVAL 90 DAY;
```

### GitLab Runner changes

The Runner collects timing data for each CI Function during execution.
It calls the telemetry endpoint after the job completes (including after `after_script` and artifact upload).
Key implementation points:

1. **Timing collection**: Runner already tracks section start/end for trace log output; extend this to collect structured function data
1. **Metadata enrichment**: Add relevant context (image names, cache keys, Git parameters) from the job configuration
1. **Graceful degradation**: If the endpoint call fails, log the error but do not fail the job
1. **Feature negotiation**: Runner uses feature negotiation to determine GitLab capabilities. Add a new feature flag to `GitlabFeatures` (e.g., `JobTelemetry`) that GitLab returns when the endpoint is available. Runner checks this before attempting the telemetry call.
1. **CI/CD Functions support**: As the Runner adopts CI/CD Functions, each function becomes a telemetry entry

### Rate limiting and security

- Endpoint authenticated by both job token and runner token (dual authentication)
  - Job token validates the job exists and is in a valid state
  - Runner token validates the runner is authorized and is the one executing the job
- Rate limited per job (one call per job completion)
- Payload size limited to 64 KB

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
- Allowlist of permitted function names
- Metadata field validation (type checking, length limits)
- ClickHouse insertion via CSV files with proper escaping

#### T3: Denial of service via large payloads

**Threat**: Attacker sends oversized payloads to exhaust resources.

**Mitigations**:

- Payload size limit: 64 KB
- Maximum number of functions per request: 100
- Rate limiting: one telemetry submission per job

#### T4: Information disclosure via metadata

**Threat**: Sensitive information leaked through metadata fields (for example, image names containing tokens).

**Mitigations**:

- Metadata fields are predefined with known semantics
- No arbitrary key-value storage
- Documentation warns against embedding secrets in CI/CD Function metadata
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
| Authentication | CI job token |
| Authorization | Runner-to-job assignment verification |
| Input validation | JSON schema validation, allowlists |
| Rate limiting | Per-job submission limit |
| Size limiting | 64 KB payload, 100 functions max |
| Data isolation | Project-scoped queries in ClickHouse |

## Alternative Solutions

### Alternative 1: Parse telemetry from trace logs

**Approach**: Parse structured telemetry data embedded in job trace logs.

**Pros**:

- No new endpoint needed
- Runner changes minimal (just formatting)

**Cons**:

- Requires parsing potentially large log files
- Higher computational cost on GitLab side
- More brittle (log format changes could break parsing)
- Cannot capture data for operations after trace is closed

**Decision**: Rejected in favor of dedicated endpoint for simplicity and reliability.

### Alternative 2: OpenTelemetry format

**Approach**: Use OpenTelemetry Protocol (OTLP) for telemetry data format and potentially a separate collector.

**Pros**:

- Industry-standard format
- Enables future integration with observability platforms
- Rich semantic conventions for CI/CD

**Cons**:

- Steeper learning curve
- May be over-engineered for initial MVC

**Decision**: Under consideration.

### Alternative 3: gRPC endpoint

**Approach**: Use gRPC instead of HTTP/JSON for the telemetry endpoint.

**Pros**:

- More efficient serialization
- Better for future streaming use cases
- Type safety through protobuf

**Cons**:

- More complex to debug
- HTTP/JSON sufficient for current batch reporting needs

**Decision**: Deferred. HTTP/JSON is simpler for MVC; gRPC can be considered if we add real-time log streaming later.

## References

- Epic: [Build scalable CI job telemetry reporting](https://gitlab.com/groups/gitlab-org/quality/analytics/-/epics/22)
- Related: [Pipeline Insights epic #11835](https://gitlab.com/groups/gitlab-org/-/epics/11835)
- Existing worker: `ClickHouse::CiFinishedBuildsSyncWorker`
