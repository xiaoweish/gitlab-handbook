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

- Traditional job sections (`prepare`, `script`, `after_script`)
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

- **User-level telemetry**: Custom metrics from user scripts (test coverage, custom timings) are partially addressed by
  the existing [`metrics_reports` feature](https://docs.gitlab.com/ci/testing/metrics_reports/). The suggested solution
  can also accommodate capturing test coverage metrics through a compliant CI Function reporting the relevant metadata.
- **In-product visualization**: Initial delivery focuses on data collection; UI dashboards in GitLab are post-MVC scope
- **Real-time streaming**: This proposal covers batch reporting at job completion, not live streaming during
  job execution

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
        "resource_type": "image",
        "resource_key": "registry.gitlab.com/mygroup/myproject/ci-image:v2.3.1",
        "resource_operation": "pull",
        "resource_hit": false
      }
    },
    {
      "name": "get_sources",
      "start_time": "2025-01-12T14:30:02.400Z",
      "finish_time": "2025-01-12T14:30:08.900Z",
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
      "finish_time": "2025-01-12T14:30:12.100Z",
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
      "finish_time": "2025-01-12T14:32:30.000Z"
    },
    {
      "name": "upload_artifacts",
      "start_time": "2025-01-12T14:32:35.500Z",
      "finish_time": "2025-01-12T14:32:45.000Z",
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

#### CI Function types

The telemetry system captures timing and metadata for CI Functions. Initially, these map to existing
Runner job stages, but the schema is designed to accommodate the evolving CI/CD Functions architecture
and user-defined functions.

| Function | Description | Resource type | Resource key example |
|----------|-------------|---------------|----------------------|
| `pull_image` | Docker image pull | `image` | `registry.gitlab.com/group/project:tag` |
| `prepare_executor` | Executor preparation | - | - |
| `prepare_script` | Script preparation | - | - |
| `get_sources` | Git clone/fetch | `repository` | `https://gitlab.com/group/project.git` |
| `restore_cache` | Cache download | `cache` | `ruby-gems-a1b2c3d4` |
| `download_artifacts` | Artifact download | `artifact` | `rspec-junit-report` |
| `step_script` | Main script execution | - | - |
| `after_script` | After script execution | - | - |
| `archive_cache` | Cache upload | `cache` | `ruby-gems-a1b2c3d4` |
| `upload_artifacts` | Artifact upload | `artifact` | `rspec-junit-report` |

As CI/CD Functions adoption grows, additional types will be added (for example, `step_run`, `step_action`)
with their corresponding metadata fields. The `schema_version` field in the payload enables backward-compatible evolution.

#### Resource abstraction

Many CI Functions interact with external resources (caches, artifacts, images, repositories). To enable efficient
aggregation queries across function types without parsing JSON, we extract common resource patterns into dedicated columns:

| Column | Type | Description |
|--------|------|-------------|
| `resource_type` | `LowCardinality(String)` | Category: `cache`, `artifact`, `image`, `repository` |
| `resource_key` | `String` | Identifier: cache key, artifact name, image URI, repo URL |
| `resource_operation` | `LowCardinality(String)` | Action: `pull`, `push`, `fetch`, `clone`, `restore`, `archive`, `upload`, `download` |
| `resource_hit` | `LowCardinality(String)` | Whether resource was found/cached (`'true'`), missing/pulled (`'false'`), or N/A (`''`) |

This enables queries like:

- "Average cache hit ratio across all projects" - filter by `resource_type = 'cache'`, aggregate `resource_hit`
- "Most frequently accessed artifacts" - filter by `resource_type = 'artifact'`, group by `resource_key`
- "Image pull frequency by registry" - filter by `resource_type = 'image'`, extract registry from `resource_key`

Functions without resources (for example, `prepare_executor`, `step_script`) leave these columns empty/NULL.

**Multiple resources**: When a function operates on multiple resources (for example, uploading several artifacts),
the Runner reports each as a separate function entry with its own timing. This enables per-resource performance analysis
and keeps the schema simple (one row = one resource operation).

### Database schema

#### PostgreSQL (staging table)

The telemetry staging table uses a sliding list partitioning strategy (similar to `Ci::FinishedBuildChSyncEvent`)
to automatically drop old partitions. Sync status is tracked through the existing `p_ci_finished_build_ch_sync_events.processed`
column - the worker joins `p_ci_builds` with `p_ci_build_telemetry` when processing sync events.

```ruby
# db/migrate/XXXXXX_create_ci_build_telemetry.rb
class CreateCiBuildTelemetry < Gitlab::Database::Migration[2.2]
  def change
    create_table :p_ci_build_telemetry, primary_key: [:build_id, :partition],
                 options: 'PARTITION BY LIST (partition)' do |t|
      t.bigint :build_id, null: false
      t.bigint :partition, null: false
      t.datetime_with_timezone :reported_at, null: false
      t.jsonb :functions, null: false, default: []
      t.datetime_with_timezone :created_at, null: false
    end
  end
end
```

#### ClickHouse schema

```sql
CREATE TABLE ci_build_telemetry
(
    build_id UInt64 DEFAULT 0,
    project_id UInt64 DEFAULT 0,
    reported_at DateTime64(6, 'UTC') DEFAULT 0,
    function_name LowCardinality(String) DEFAULT '',
    start_time DateTime64(6, 'UTC') DEFAULT 0,
    finish_time DateTime64(6, 'UTC') DEFAULT 0,
    duration_ms UInt32 DEFAULT 0,
    resource_type LowCardinality(String) DEFAULT '',
    resource_key String DEFAULT '',
    resource_operation LowCardinality(String) DEFAULT '',
    resource_hit LowCardinality(String) DEFAULT '',
    metadata String DEFAULT '',
    version DateTime64(6, 'UTC') DEFAULT now(),
    deleted Bool DEFAULT false
)
ENGINE = ReplacingMergeTree(version, deleted)
PARTITION BY toYYYYMM(reported_at)
ORDER BY (project_id, build_id, function_name, start_time)
TTL reported_at + INTERVAL 180 DAY;
```

Notes:

- `resource_type`, `resource_key`, and `resource_hit` enable efficient aggregation queries (for example, cache hit ratios) without JSON extraction. See [Resource abstraction](#resource-abstraction).
- `metadata` (JSON as String) stores additional function-specific fields not covered by the resource columns.
- `project_id` is first in ORDER BY to optimize queries filtering by project.
- `duration_ms` is materialized for efficient filtering and aggregation without computing from timestamps.
- 180-day TTL matches existing time spans available in the GitLab dashboards.

### GitLab Runner changes

The Runner collects timing data for each CI Function during execution.
It calls the telemetry endpoint after the job completes (including after `after_script` and artifact upload).
Key implementation points:

1. **Timing collection**: Runner already tracks section start/end for trace log output; extend this to collect structured function data
1. **Metadata enrichment**: Add relevant context (image names, cache keys, Git parameters) from the job configuration
1. **Graceful degradation**: If the endpoint call fails, log the error but do not fail the job
1. **Feature negotiation**: Runner uses feature negotiation to determine GitLab capabilities. Add a new feature flag to `GitlabFeatures` (for example, `JobTelemetry`) that GitLab returns when the endpoint is available. Runner checks this before attempting the telemetry call.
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
- ClickHouse insertion through CSV files with proper escaping

#### T3: Denial of service through large payloads

**Threat**: Attacker sends oversized payloads to exhaust resources.

**Mitigations**:

- Payload size limit: 64 KB
- Maximum number of functions per request: 100
- Rate limiting: one telemetry submission per job

#### T4: Information disclosure through metadata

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

As both initiatives evolve, there is potential for duplicate work streams, particularly around:

- Telemetry data formats (this proposal uses custom JSON; Observability uses OpenTelemetry through SigNoz)
- Visualization (both may build dashboards for CI/CD metrics)

To mitigate this:

1. **Regular sync**: Maintain communication between Verify and Observability teams
2. **Format alignment**: Consider adopting OpenTelemetry semantics in future iterations (see [Alternative 2: OpenTelemetry format](#alternative-2-opentelemetry-format))
3. **Data bridging**: Evaluate whether CI telemetry could be exported to SigNoz for unified observability views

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

### Alternative 2: OpenTelemetry format

**Approach**: Use OpenTelemetry Protocol for telemetry data format and potentially a separate collector.

**Pros**:

- Industry-standard format
- CI Function telemetry could be represented as child spans under the job's parent span
- Enables future integration with observability platforms (including SigNoz)
- Rich semantic conventions for CI/CD
- Runners could potentially report directly to SigNoz (though may require a proxy in GitLab/Workhorse to comply
  with existing firewall rules)

**Cons**:

- Steeper learning curve
- May be over-engineered for initial MVC

**Decision**: Under consideration. The span hierarchy benefits are compelling.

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

## Open Questions

The following questions (non-exhaustive) need team discussion before finalizing the design:

1. **CI Function limit per job**: Is there an existing limit on the number of CI Functions that can be executed as
   part of a job? If not, should we introduce one?

1. **Clock synchronization**: CI Functions can be delegated to step runners executing on different hosts with
   potentially different system clocks.
   This affects absolute timestamps (start/finish times), so we should define a way to synchronize the clocks -
   for example clock skew estimation at request time (simplest),
   or [Hybrid Logical Clocks](https://sergeiturukin.com/2017/06/26/hybrid-logical-clocks.html) (more robust).

1. **OpenTelemetry adoption**: Should we adopt OpenTelemetry format from the start to enable span hierarchy
   (CI Functions as child spans of job spans), or start simple with JSON payload?

## References

- Epic: [Build scalable CI job telemetry reporting](https://gitlab.com/groups/gitlab-org/quality/analytics/-/epics/22)
- Related: [Pipeline Insights epic #11835](https://gitlab.com/groups/gitlab-org/-/epics/11835)
- Existing worker: `ClickHouse::CiFinishedBuildsSyncWorker`
