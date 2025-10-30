# Container Registry Batched Background Migrations

| Status | Authors | Coach | DRIs | Owning Stage | Created |
|--------|---------|-------|------|--------------|---------|
| implemented | @registry-team | TBD | TBD | devops package | 2024-08-15 |

## Summary

Batched Background Migrations (BBMs) provide a mechanism for performing large-scale database migrations efficiently and safely in the GitLab Container Registry, without compromising system performance or availability. This approach divides extensive migration tasks into smaller, manageable chunks that can be processed incrementally in the background.

## Motivation

### Usage of the GitLab Container Registry

The GitLab Container Registry is a critical component for building and deploying software across GitLab.com and self-managed instances. Each day on GitLab.com, between 150k and 200k images are pushed to the registry, generating about 700k API events. More than 96% of GitLab instances use the container registry, making it essential infrastructure for the GitLab ecosystem.

As the registry evolves with new features and performance optimizations, there is an increasing need to modify existing data structures, backfill columns with calculated data, transform data formats, and add indexes on large tables containing billions of rows.

### Current Architecture

The Container Registry currently relies on traditional schema migrations executed during deployment. These migrations run synchronously as part of the `migrate up` command.

```
┌─────────────────────┐
│  Registry Instance  │
│                     │
│  ┌──────────────┐  │
│  │   Schema     │  │
│  │  Migration   │──┼────► Database
│  │  (Blocking)  │  │      (Table locked during migration)
│  └──────────────┘  │
│                     │
└─────────────────────┘
         │
         ▼
  Downtime or
  Read-Only Mode
```

**Characteristics:**

- Migrations execute sequentially during deployment
- Large data migrations block the entire deployment process
- Tables may be locked for the duration of the migration
- No visibility into migration progress or completion time
- Migrations must complete in a single transaction or fail entirely

### Challenges

**Availability**: Performing large-scale migrations on production databases can require extended maintenance windows lasting hours or even days. This is not feasible for platforms like GitLab.com with tight availability requirements. Traditional migrations that lock tables or require read-only mode create unacceptable downtime for users.

**Scale**: Registry databases contain billions of rows across partitioned tables. Single-transaction migrations that process entire tables can consume excessive memory and connection resources, block concurrent operations for extended periods, and risk transaction timeouts leading to rollbacks. As data grows, the time required for these operations becomes prohibitive.

**Performance**: Even during execution, large migrations can severely impact registry performance by consuming database resources, generating high write-ahead log (WAL) pressure, creating replication lag in distributed deployments, and preventing other critical operations from completing in a timely manner.

**Consistency**: During rolling deployments or version upgrades, multiple registry instances may run simultaneously with different code versions. Migrations must maintain data consistency across distributed worker instances processing migration jobs, concurrent read and write operations from active users, and potential rollback scenarios during failed deployments.

**Operational Complexity**: Large migrations require progress monitoring and estimation capabilities, retry mechanisms for transient failures, the ability to pause, resume, or rollback operations, and clear error reporting and debugging information. Without these capabilities, operators are left unable to effectively manage migration processes.

**Feature Dependencies**: New registry features often depend on completed data migrations. Without a robust migration system, features cannot safely activate until migrations complete, schema changes risk introducing breaking changes, and rollback scenarios become complex and error-prone.

Due to these constraints, a new approach is needed to enable the registry to perform complex database operations while maintaining data consistency and system reliability.

## New Architecture

To overcome the challenges described above, the registry implements a batched background migration system that divides large-scale database operations into smaller, manageable chunks that execute incrementally in the background.

### Architecture Overview

The new architecture introduces asynchronous migration processing alongside the existing synchronous migration system:

```
┌────────────────────────────────────────────────────┐
│           Registry Cluster                         │
│                                                    │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────┐│
│  │ Instance A   │  │ Instance B   │  │Instance C││
│  │              │  │              │  │          ││
│  │ BBM Worker   │  │ BBM Worker   │  │BBM Worker││
│  │ (Active)     │  │ (Standby)    │  │(Standby) ││
│  └──────┬───────┘  └──────────────┘  └──────────┘│
│         │                                         │
└─────────┼─────────────────────────────────────────┘
          │
          │ 1. Acquire distributed lock
          │ 2. Fetch active migration  
          │ 3. Create/fetch job
          │ 4. Execute work function
          │ 5. Update status
          │ 6. Release lock
          ▼
┌──────────────────────────────────────────────────┐
│                Database                          │
│                                                  │
│  ┌──────────────────────────────────────────┐  │
│  │ batched_background_migrations           │  │
│  │  Tracks migration metadata              │  │
│  └──────────────┬───────────────────────────┘  │
│                 │                               │
│                 │ (1:N relationship)            │
│                 ▼                               │
│  ┌──────────────────────────────────────────┐  │
│  │ batched_background_migration_jobs       │  │
│  │  Tracks individual batch executions     │  │
│  └──────────────────────────────────────────┘  │
│                                                  │
│  ┌──────────────────────────────────────────┐  │
│  │ Target Tables (manifests, blobs, etc.)  │  │
│  │  Records being migrated in batches      │  │
│  └──────────────────────────────────────────┘  │
└──────────────────────────────────────────────────┘
```

The registry continues to support standard synchronous migrations for structural changes, while background migrations handle large-scale data transformations asynchronously.

### Components

**Migration Registry**

The system tracks all background migrations in the `batched_background_migrations` table, which stores:

- Migration identification and unique naming
- Current status (paused, active, running, finished, failed)
- Batching configuration (batch size, target table, pagination column)
- Execution boundaries (min/max values defining the migration scope)
- Work function reference that performs the actual migration logic
- Timing information (created, started, finished timestamps)
- Progress estimation data (total tuple count)

**Job Queue**

Individual batch executions are managed through the `batched_background_migration_jobs` table, which records:

- Reference to parent migration
- Batch boundaries (min/max values for this specific job)
- Job status (active, finished, failed)
- Retry tracking (attempt count, failure error codes)
- Execution timing (started, finished timestamps)

**Worker Process**

A background worker runs periodically on each registry instance:

- Polls for active migrations at configured intervals
- Acquires distributed locks to coordinate across multiple instances
- Creates new jobs or selects failed jobs for retry
- Invokes work functions to process each batch
- Updates job and migration status based on execution results
- Implements exponential back-off strategy for optimal resource utilization

**Work Functions**

Work functions are registered, idempotent operations that perform the actual data migration:

- Registered in the `AllWork` map with unique identifiers
- Receive batch parameters (table, column, min/max values, limit)
- Operate on a specific range of rows
- Must be safe for concurrent execution and retries
- Handle errors gracefully and return appropriate status

**Distributed Locking**

A locking mechanism ensures only one instance processes a given migration at a time:

- Prevents conflicts in multi-instance deployments
- Automatically releases locks after job completion
- Allows other instances to acquire locks when available
- Handles lock timeouts for crashed workers

### Database Schema

The system is underpinned by two key database tables that track migration metadata and job execution details.

**Migrations Table**

| Column | Type | Description |
|--------|------|-------------|
| id | bigint | Unique identifier (auto-generated) |
| name | text | Unique migration name (format: `timestamp_description`) |
| created_at | timestamp | When migration was created |
| updated_at | timestamp | Last modification time |
| started_at | timestamp | When migration last started |
| finished_at | timestamp | When migration completed successfully |
| min_value | bigint | Starting row ID for migration |
| max_value | bigint | Stopping row ID for migration |
| batch_size | integer | Rows to migrate per batch |
| status | smallint | Current migration state (0-4) |
| job_signature_name | text | Reference to work function |
| table_name | text | Target table (format: `schema.table`) |
| column_name | text | Column for batch pagination |
| total_tuple_count | bigint | Estimated total rows to migrate |

**Status Values:**

- `0` (paused): No new jobs created, existing jobs can complete
- `1` (active): Ready for processing by available workers
- `2` (finished): All jobs completed successfully
- `3` (failed): At least one job exceeded maximum retries
- `4` (running): At least one job currently in progress

**Jobs Table**

| Column | Type | Description |
|--------|------|-------------|
| id | bigint | Unique job identifier |
| batched_background_migration_id | bigint | Reference to parent migration |
| min_value | bigint | Starting row ID for this batch |
| max_value | bigint | Stopping row ID for this batch |
| status | smallint | Job state (1=active, 2=finished, 3=failed) |
| failure_error_code | smallint | Error code if failed |
| attempts | smallint | Number of execution attempts |
| created_at | timestamp | Job creation time |
| updated_at | timestamp | Last update time |
| started_at | timestamp | Job start time |
| finished_at | timestamp | Job completion time |

**Failure Error Codes:**

| Code | Name | Description |
|------|------|-------------|
| 0 | unknown | Unclassified failure |
| 1 | invalid_bbm_table | Invalid table reference |
| 2 | invalid_bbm_column | Invalid column reference |
| 3 | invalid_job_signature | Work function not found |
| 4 | max_job_retry | Exceeded retry limit |

## Execution

### Asynchronous Execution

Background migrations run automatically during normal registry operation, minimizing impact on system performance.

**Process Flow:**

```
┌─────────────────┐
│ Registry Start  │
└────────┬────────┘
         │
         ▼
┌─────────────────────────┐
│ Initialize BBM Worker   │
└────────┬────────────────┘
         │
         ▼
    ┌────────────────────┐
    │ Wait for Interval  │◄─────┐
    │  (1-30 minutes)    │      │
    └────────┬───────────┘      │
             │                  │
             ▼                  │
    ┌────────────────────┐     │
    │ Try Acquire Lock   │     │
    └────────┬───────────┘     │
             │                  │
       ┌─────┴─────┐           │
       │           │           │
    Success      Fail          │
       │           │           │
       │           └───────────┤ (reset interval)
       ▼                       │
┌──────────────────┐           │
│ Fetch Migration  │           │
└────────┬─────────┘           │
         │                     │
         ▼                     │
    ┌────────────┐             │
    │ Has Jobs?  │             │
    └─────┬──────┘             │
          │                    │
     ┌────┴────┐               │
     │         │               │
    Yes       No               │
     │         │               │
     │         └───────────────┤ (increase interval)
     ▼                         │
┌─────────────────┐            │
│ Execute Job     │            │
└─────┬───────────┘            │
      │                        │
      ▼                        │
┌──────────────────┐           │
│ Update Status    │           │
└─────┬────────────┘           │
      │                        │
      ▼                        │
┌──────────────────┐           │
│ Release Lock     │           │
└─────┬────────────┘           │
      │                        │
      └────────────────────────┘
```

**Back-off Strategy:**

The worker implements exponential back-off to balance processing speed with resource consumption:

```
Initial interval: 1 minute

Reset to 1 minute when:
- Job found and executed successfully
- Failed to acquire lock (another worker active)

Increase exponentially (up to 30 minutes) when:
- No jobs found (reduce database load)
- Job execution failed (allow recovery time)
- High WAL pressure detected (ease database pressure)

Jitter: ±33% random variation prevents thundering herd
```

This strategy ensures rapid processing when work is available while minimizing resource consumption during idle periods.

### Synchronous Execution

Registry administrators can execute migrations manually via CLI, providing direct control and immediate results.

**Process Flow:**

```
┌──────────────────┐
│ Admin runs CLI   │
│ migrate command  │
└────────┬─────────┘
         │
         ▼
┌────────────────────┐
│ Unpause all        │
│ migrations         │
└────────┬───────────┘
         │
         ▼
    ┌─────────────────────┐
    │ Begin Transaction   │◄──────┐
    │ & Acquire Lock      │       │
    └────────┬────────────┘       │
             │                    │
             ▼                    │
    ┌─────────────────┐           │
    │ Find next job   │           │
    └────────┬────────┘           │
             │                    │
        ┌────┴────┐               │
        │         │               │
    Job Found   No Job            │
        │         │               │
        │         └──────────┐    │
        ▼                    │    │
┌───────────────┐            │    │
│ Execute job   │            │    │
└───────┬───────┘            │    │
        │                    │    │
    ┌───┴────┐               │    │
    │        │               │    │
 Success   Failed            │    │
    │        │               │    │
    │    ┌───┴─────┐         │    │
    │    │         │         │    │
    │  Retry   Max Retry     │    │
    │  Again   Exceeded      │    │
    │    │         │         │    │
    │    └──┐      │         │    │
    │       │      ▼         │    │
    │       │  ┌─────────┐  │    │
    │       │  │ Report  │  │    │
    │       │  │ Error & │  │    │
    │       │  │  Exit   │  │    │
    │       │  └─────────┘  │    │
    │       │               │    │
    ▼       ▼               │    │
┌─────────────────┐         │    │
│ Update Status   │         │    │
└────────┬────────┘         │    │
         │                  │    │
         ▼                  │    │
┌─────────────────┐         │    │
│ Commit & Release│         │    │
└────────┬────────┘         │    │
         │                  │    │
         ▼                  ▼    │
    ┌─────────────────────┐     │
    │ All migrations done?│     │
    └────────┬────────────┘     │
             │                  │
        ┌────┴────┐             │
        │         │             │
       No       Yes             │
        │         │             │
        └─────────┤             │
                  │             │
                  └─────────────┘
                  │
                  ▼
          ┌───────────────┐
          │ Report success│
          └───────────────┘
```

**CLI Commands:**

- `background-migrate status`: Show current status of all migrations
- `background-migrate pause`: Pause all active migrations
- `background-migrate resume`: Resume paused migrations
- `background-migrate run`: Execute all unfinished migrations

**Key Differences from Asynchronous:**

- Processes jobs in transactional batches for faster completion
- Exits immediately on critical errors
- Configurable max retry attempts via `--max-job-retry` flag
- Does not update attempt counts in database
- Provides immediate feedback to administrators

## Batching Strategies

The Registry supports two primary batching strategies optimized for different table structures and migration requirements.

### ID/Serial Keyset Batching

The default strategy uses a monotonically increasing column (typically `id`) for pagination:

```
Table: manifests
Column: id

Batch 1: WHERE id >= 1     AND id < 100000
Batch 2: WHERE id >= 100000 AND id < 200000
Batch 3: WHERE id >= 200000 AND id < 300000
...

Each batch processes exactly batch_size rows (e.g., 100,000)
Progress is predictable and linear
```

**Characteristics:**

- Efficient with indexed numeric columns
- Predictable batch boundaries
- Suitable for most tables with sequential IDs
- Leverages database index scans for performance

**Example Query Pattern:**

```
UPDATE target_table
SET new_column = calculated_value
WHERE id >= $min_value 
  AND id < $max_value;
```

### Null/Predicate Batching

This strategy targets rows meeting specific conditions, useful for tables without sequential IDs:

```
Table: blobs
Condition: WHERE id IS NULL

Batch 1: Process N rows WHERE id IS NULL
         UPDATE these rows SET id = nextval(...)
         (predicate changes, fewer NULL rows remain)

Batch 2: Process N rows WHERE id IS NULL
         UPDATE these rows SET id = nextval(...)
         
Progress decreases predicate matches over time
```

**Characteristics:**

- Targets rows matching a predicate (e.g., `IS NULL`)
- Modifies predicate within same transaction
- Requires partial indexes for performance
- Suitable for backfilling columns

**Performance Requirements:**

Critical: Must create partial index to avoid full table scans:

```
-- Without index: Full table scan on every batch (slow)
-- With index: Index-only scan (fast)

CREATE INDEX idx_blobs_id_null 
ON blobs(digest) 
WHERE id IS NULL;
```

Without proper indexing, operations degrade to full table scans on large tables, causing severe performance issues.

### Progress Estimation

The system estimates migration progress without expensive full table scans by using PostgreSQL catalog statistics:

**For ID/Serial Keyset:**
```
total_tuple_count = pg_class.reltuples
progress = min(1.0, finished_jobs × batch_size / total_tuple_count)
```

**For Null/Predicate:**
```
total_tuple_count = pg_class.reltuples × pg_stats.null_frac
progress = min(1.0, finished_jobs × batch_size / total_tuple_count)
```

These estimates use database planner statistics which may not be perfectly accurate but provide fast, reliable approximations suitable for progress tracking.

## Retry and Recovery

The system implements robust retry mechanisms with different behaviors for asynchronous and synchronous execution.

### Retry Behavior

**Asynchronous Mode:**

```
Job Lifecycle:
    New Job → Execute → Success → Finished
                  ↓
                 Fail
                  ↓
           Attempts < 5?
             ↓         ↓
            Yes       No
             ↓         ↓
          Retry   Mark Failed
                      ↓
                 Migration
                  Failed
```

- Default maximum: 5 attempts per job
- All jobs run once before retrying failures
- Failed jobs retry up to maximum attempts
- Migration marked failed if any job exceeds maximum
- Attempts field updated in database

**Synchronous Mode:**

```
Job Execution:
    Execute Job → Success → Continue
            ↓
          Fail
            ↓
     Attempts < Max?
       ↓         ↓
      Yes       No
       ↓         ↓
     Retry    Report Error
               & Exit
```

- Maximum configurable via `--max-job-retry` (1-10, default: 2)
- Exits immediately on exceeding max attempts
- Does not update attempts field (preserves state)
- Provides error report to administrator

### Recovery Options

**Investigation:**
- Review `failure_error_code` in jobs table
- Check registry logs for detailed error messages
- Examine problematic data range using min/max values

**Resolution Approaches:**

1. Run migrations synchronously: `background-migrate run`
2. Downgrade registry and wait for async completion
3. Adjust parameters (reduce batch size, add indexes)
4. Fix work function logic and redeploy
5. Manually reset failed jobs and unpause migration

### Work Function Not Found

During rolling upgrades, temporary errors may occur when pods lack required function code:

```
Deployment State:
    Pod A: Old version (no function)
    Pod B: New version (has function)
    Pod C: Old version (no function)

Behavior:
- Work function not found errors logged
- Exponential back-off triggered (1-30 min)
- Does NOT permanently mark migration as failed
- Automatically resumes when deployment completes
- No manual intervention required
```

**Prevention:** Deploy function code before inserting migration records.

## Migration Dependencies

To ensure migrations complete before dependent features activate, the system enforces dependencies at two levels.

### Schema Migration Dependencies

```
Migration Timeline:
    
2024-08-15: Add column migration
            ↓
            Creates BBM to backfill column
            ↓
            BBM runs in background (days/weeks)
            ↓
2024-09-01: Swap columns migration
            ↓
            Checks: BBM finished?
               ↓           ↓
              Yes         No
               ↓           ↓
           Proceed      ERROR
                        (stops migration)
```

Migrations can specify required BBMs that must complete before execution. The migration system verifies completion status before applying dependent migrations.

**Enforcement Flow:**

```
┌────────────────────┐
│ migrate up command │
└──────────┬─────────┘
           │
           ▼
    ┌──────────────────┐
    │ Get eligible     │
    │ migrations       │
    └──────┬───────────┘
           │
           ▼
    ┌───────────────────┐
    │ For each          │
    │ migration         │◄──┐
    └──────┬────────────┘   │
           │                │
           ▼                │
    ┌──────────────────┐   │
    │ Already applied? │   │
    └──────┬───────────┘   │
           │                │
      ┌────┴────┐           │
      │         │           │
     Yes       No           │
      │         │           │
      └──┐      ▼           │
         │ ┌────────────────┐
         │ │ Has required   │
         │ │ BBMs?          │
         │ └──────┬─────────┘
         │        │         │
         │   ┌────┴────┐    │
         │   │         │    │
         │  Yes       No    │
         │   │         │    │
         │   ▼         └──┐ │
         │ ┌──────────┐  │ │
         │ │ Check    │  │ │
         │ │ BBM      │  │ │
         │ │ status   │  │ │
         │ └────┬─────┘  │ │
         │      │        │ │
         │ ┌────┴────┐   │ │
         │ │         │   │ │
         │Complete  Not  │ │
         │ │       Complete│
         │ │         │   │ │
         │ │         ▼   │ │
         │ │    ┌────────┴──┐
         │ │    │ ERROR &   │
         │ │    │ Exit      │
         │ │    └───────────┘
         │ │         ▼   │ │
         │ ▼             │ │
         │ ┌─────────────┘ │
         │ │ Apply        │ │
         │ │ migration    │ │
         │ └───────┬──────┘ │
         │         │        │
         ▼         ▼        │
         └─────────┴────────┘
                   │
                   ▼
           ┌───────────────┐
           │ More          │
           │ migrations?   │
           └───────┬───────┘
                   │
              ┌────┴────┐
              │         │
             Yes       No
              │         │
              └───┐     │
                  │     ▼
                  └► Done
```

### Code Path Dependencies

Application code can verify BBM completion before using new functionality:

```
Feature Activation Flow:

    ┌───────────────────┐
    │ Feature requested │
    └─────────┬─────────┘
              │
              ▼
    ┌────────────────────┐
    │ Check BBM status   │
    └─────────┬──────────┘
              │
         ┌────┴────┐
         │         │
    Finished   Not Finished
         │         │
         ▼         ▼
    ┌────────┐  ┌──────────┐
    │ Use    │  │ Return   │
    │ feature│  │ error    │
    └────────┘  └──────────┘
```

This prevents features from activating before their data dependencies are satisfied.

## Observability

### Database Monitoring

**Migration Status Query:**

View overall migration progress:

```
Migration Overview:
┌────────────────────┬─────────┬──────────┬────────────┐
│ Name               │ Status  │ Jobs     │ Progress   │
├────────────────────┼─────────┼──────────┼────────────┤
│ backfill_media_... │ running │ 450/1000 │ 45%        │
│ populate_blob_id   │ active  │ 0/5000   │ 0%         │
│ convert_timestamps │ finished│ 2000/2000│ 100%       │
└────────────────────┴─────────┴──────────┴────────────┘
```

**Failed Jobs Query:**

Identify problems requiring attention:

```
Failed Jobs Report:
┌────────────────┬─────────┬──────────┬─────────────┐
│ Migration      │ Job ID  │ Attempts │ Error Code  │
├────────────────┼─────────┼──────────┼─────────────┤
│ backfill_...   │ 12345   │ 5        │ 4 (max retry)│
│ backfill_...   │ 12389   │ 3        │ 1 (bad table)│
└────────────────┴─────────┴──────────┴─────────────┘
```

**Progress Calculation:**

```
Estimated Progress:
    finished_jobs × batch_size
    ─────────────────────────── × 100%
      total_tuple_count

Example:
    450 jobs × 100,000 rows/job
    ────────────────────────────  = 45%
         100,000,000 total rows
```

### Logging

Registry logs provide detailed execution information:

```
Log Entry Structure:

[timestamp] level=info component=registry.bbm.worker
  msg="starting BBM worker" interval=60s

[timestamp] level=info component=registry.bbm.migration
  msg="processing migration" name="backfill_media_type" 
  status=running jobs_pending=550

[timestamp] level=info component=registry.bbm.job
  msg="job completed" migration_id=1 job_id=123 
  duration=2.5s records_processed=100000

[timestamp] level=error component=registry.bbm.job
  msg="job failed" migration_id=1 job_id=456
  error="invalid table reference" attempts=3
```

**Key Log Filters:**
- `component=registry.bbm.worker` - Worker lifecycle and coordination
- `component=registry.bbm.migration` - Migration-level events
- `component=registry.bbm.job` - Individual job execution

### Performance Testing

Before production deployment, test on production-scale database clone:

**Test Process:**

```
Testing Workflow:

1. Clone Database
   ↓
   postgres.ai Database Lab
   ↓
2. Configure Registry
   ↓
   Connect to clone
   Set realistic intervals
   ↓
3. Run Migration
   ↓
   Execute for 1+ hours
   ↓
4. Collect Metrics
   ↓
   - Records processed
   - Jobs completed
   - Migration rate
   - Error frequency
   ↓
5. Extrapolate Timeline
   ↓
   total_rows / records_per_hour = hours_needed
```

**Report Format:**

```
Migration Performance Report
─────────────────────────────
Table: manifests
Column: media_type_id

Run Settings:
• Batch size: 100,000 records
• Job interval: 10 seconds

Test Results (1.5 hour run):
• Jobs completed: 450
• Records migrated: 45,000,000
• Migration rate: 30,000,000 records/hour

Extrapolation:
• Total table records: 3,500,000,000
• Estimated completion: 116.7 hours (~4.9 days)

Observations:
• No errors encountered
• Consistent query performance
• Database CPU remained under 40%
```

## Availability

### Distributed Coordination

Multiple registry instances coordinate using distributed locks:

```
Multi-Instance Coordination:

Time →
Instance A: [Lock]──[Job 1]──[Release]─────────────[Lock]──[Job 4]──
Instance B: ─────────────────[Wait]──[Lock]──[Job 2]──[Release]─────
Instance C: ──────────────────────────────────[Wait]──[Lock]──[Job 3]

Key Properties:
• Only one instance processes migration at a time
• Lock held for single job execution
• Automatic lock release after completion
• Other instances queue for next available lock
```

### Performance Impact

Design minimizes impact on normal registry operations:

**Resource Management:**

```
Impact Mitigation Strategy:

Batch Size: 100,000 rows
    ↓
Limits transaction scope
Reduces lock duration
    ↓
Job Interval: 1-30 minutes
    ↓
Prevents constant execution
Allows database recovery
    ↓
Exponential Back-off
    ↓
Reduces load during low activity
Responds to system pressure
    ↓
Minimal Registry Impact
```

**Performance Considerations:**

- Each job uses one connection from pool
- Transaction duration typically < 30 seconds
- Index scans must be efficient (no full table scans)
- Monitor WAL generation and replication lag
- High WAL pressure triggers automatic back-off

## Deployment Strategy

The release follows a phased approach to validate functionality at each stage.

### Phase 1: Beta - GitLab.com (ID/Serial Keyset)

**Objective:** Validate BBM system with production workload

**Target:** Backfill `media_type_id_convert_to_bigint` in `manifests` table

```
Phase 1 Timeline:

Week 1: Enable BBM process (no migrations)
        ├─ Deploy to staging
        ├─ Monitor worker behavior
        └─ Deploy to production

Week 2: Deploy schema changes
        ├─ Add new column
        └─ Verify structure

Week 3: Deploy BBM to staging
        ├─ Insert migration record
        ├─ Monitor execution
        └─ Validate completion

Week 4: Deploy BBM to production
        ├─ Close monitoring
        ├─ Track progress
        └─ Validate data quality
```

**Success Criteria:**
- Zero migration failures
- No performance degradation
- Complete data backfill
- Successful multi-instance coordination

### Phase 2: Beta - Null/Predicate Batching

**Objective:** Support tables without sequential ID columns

**Target:** Backfill `id` column in `blobs` table

```
Phase 2 Timeline:

Week 1: Implement strategy
        ├─ Develop null/predicate batching
        └─ Test on database clone

Week 2: Deploy schema changes
        ├─ Add id column to blobs
        └─ Create partial index

Week 3: Deploy to staging
        ├─ Deploy work function
        ├─ Insert migration record
        └─ Monitor to completion

Week 4: Deploy to production
        └─ Monitor closely
```

**Key Additions:**
- Null/predicate batching implementation
- Partial index for efficient scanning
- Idempotency validation through retries

### Phase 3: General Availability - Self-Managed

**Objective:** Release for self-managed GitLab instances

**Additional Requirements:**

```
GA Feature Set:

├─ Required Stop Integration
│  └─ BBM checks in upgrade process
│
├─ Admin UI
│  ├─ Status dashboard
│  ├─ Progress visualization
│  └─ Pause/resume controls
│
├─ API Endpoints
│  ├─ GET /admin/background_migrations
│  ├─ GET /admin/background_migrations/:id
│  ├─ POST /admin/background_migrations/:id/pause
│  └─ POST /admin/background_migrations/:id/resume
│
├─ Progress Estimation
│  ├─ Completion percentage
│  ├─ Time remaining
│  └─ Historical performance
│
└─ ChatOps Integration
   ├─ /registry bbm status
   ├─ /registry bbm pause
   └─ /registry bbm resume
```

**Documentation Requirements:**
- Self-managed upgrade guide
- Troubleshooting playbook
- Performance tuning guide
- Monitoring setup instructions

## Troubleshooting

### Common Scenarios

**Migration Dependency Error:**

```
Symptom:
  ERROR: Required BBM not complete: 
  20240815_backfill_media_type

Resolution Options:
  1. Run synchronously:
     $ registry database background-migrate run
     
  2. Downgrade and wait:
     ├─ Revert to previous version
     ├─ Allow async completion
     └─ Upgrade when finished
```

**Work Function Not Found:**

```
Symptom:
  ERROR: Work function not found
  
Cause:
  Rolling upgrade with version mismatch
  
Resolution:
  • Wait for deployment completion
  • System auto-retries with back-off
  • No manual action needed
  • Transient error only
```

**High Job Failure Rate:**

```
Investigation:
  1. Check failure error codes
  2. Review registry logs
  3. Examine batch data ranges
  4. Verify indexes exist
  
Common Causes:
  • Insufficient timeout
  • Missing indexes
  • Data edge cases
  • Resource contention
  
Resolution:
  • Reduce batch size
  • Add required indexes
  • Fix work function
  • Reset failed jobs
```

**Migration Stalled:**

```
Diagnosis:
  $ registry database background-migrate status
  
Check:
  ├─ Migration paused?
  ├─ Worker process running?
  ├─ Lock acquisition issues?
  └─ High WAL pressure?
  
Resolution:
  $ registry database background-migrate resume
```

## Limitations

**Current Scope Exclusions:**

- Concurrent migration processing (one at a time)
- Dynamic batch size optimization
- Sub-batching within jobs
- Down migration support

**Technical Constraints:**

- Work functions must be idempotent
- Requires PostgreSQL 12+
- Function code must exist before migration record
- Maximum 10 retry attempts (synchronous mode)

## Conclusion

Batched Background Migrations enable the Container Registry to perform large-scale database operations safely while maintaining high availability. The phased rollout validates the system at each stage, ensuring production readiness for GitLab.com and eventual self-managed support.

Key benefits include zero-downtime migrations, distributed worker coordination, comprehensive monitoring capabilities, and robust error handling with automatic retries. The system balances processing efficiency with minimal performance impact through intelligent back-off strategies and resource management.

## References

- [GitLab Background Migration System](https://gitlab.com/gitlab-org/gitlab/-/blob/master/db/structure.sql)
- [GitLab Database Guidelines](https://handbook.gitlab.com/handbook/engineering/development/database/)
- [Container Registry Migration Epic](https://gitlab.com/groups/gitlab-org/-/epics/13805)
- [Database Lab Access](https://docs.gitlab.com/ee/development/database/database_lab.html)