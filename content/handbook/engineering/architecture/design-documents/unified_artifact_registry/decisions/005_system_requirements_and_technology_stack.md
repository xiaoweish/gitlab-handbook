---
title: "Unified Artifact Registry ADR 005: System Requirements and Technology Stack"
owning-stage: "~devops::package"
description: "Decision on infrastructure components and performance/scale requirements for the Unified Artifact Registry"
toc_hide: true
---

## Context

The Unified Artifact Registry requires a robust infrastructure foundation to support enterprise-scale artifact management. This ADR documents the infrastructure components needed, the technology choices for each component, and the performance/scale requirements that will guide implementation and deployment decisions.

The registry must support:

- **Reliable background job processing** for async operations, migrations, and lifecycle policies
- **Persistent metadata storage** for artifacts, repositories, access control, and audit logs
- **Content-addressable blob storage** for artifact data with organization-level deduplication
- **Analytics and insights** for cost tracking, usage patterns, and AI-powered recommendations
- **Distributed caching** for frequently accessed data, rate limiting, and session management
- **Event-driven architecture** for real-time notifications and platform integration

These components must align with GitLab's existing infrastructure, operational practices, and architectural patterns to minimize operational overhead and leverage existing expertise.

## Decision

The Unified Artifact Registry will use the following technology stack:

### 1. Background Job Processing: Sidekiq

**Purpose**: Asynchronous task execution for long-running operations with reliable retry logic and monitoring.

**Use Cases**:
- Event recording and audit log processing
- Async bulk operations (bulk delete, bulk tag, bulk move)
- Artifact migrations (from external providers, from existing GitLab registries)
- Lifecycle policy execution (retention cleanup, expiration management)
- Cache invalidation and warming
- Vulnerability scanning and security analysis
- Metadata extraction and enrichment

**Why Sidekiq**:
- Aligns with GitLab's existing infrastructure and operational practices
- Proven reliability at scale with extensive GitLab.com experience
- Rich feature set: retries, scheduling, monitoring, dead letter queues
- Tight Rails integration for the registry service
- Existing expertise and operational runbooks within GitLab

### 2. Relational Database: PostgreSQL

**Purpose**: Persistent storage for artifact metadata, repositories, workspaces, and access control.

**Use Cases**:
- Artifact, repository, and workspace metadata management
- Access control rules and RBAC definitions
- Audit logs and compliance tracking
- Lifecycle policy definitions and execution state
- Virtual repository configuration and upstream source management
- Organization and workspace hierarchy
- Reference tracking for garbage collection

**Why PostgreSQL**:
- Aligns with GitLab's existing infrastructure and database standards
- Proven at scale with GitLab.com's massive dataset
- Rich feature set: JSONB for flexible metadata, full-text search, advanced indexing
- Existing expertise, operational runbooks, and backup/recovery procedures
- Strong consistency guarantees for critical metadata

### 3. Blob Storage Backend: Object Storage

**Purpose**: Content-addressable storage for artifact deduplication with support for organization-level deduplication and compatibility with GitLab's consolidated object storage.

**Use Cases**:
- Store actual artifact data (container layers, package files, binary blobs)
- Support organization-level deduplication (see [ADR-002](002_organization_scoped_storage_deduplication.md))
- Enable efficient garbage collection and lifecycle management
- Support multi-region replication and disaster recovery

**Why Object Storage**:
- Aligns with GitLab's [consolidated object storage](https://docs.gitlab.com/administration/object_storage/#configure-a-single-storage-connection-for-all-object-types-consolidated-form) strategy
- Supports all [officially supported object storage providers](https://docs.gitlab.com/administration/object_storage/#supported-object-storage-providers) (AWS S3, Google Cloud Storage, Azure Blob Storage, MinIO, etc.)
- Proven at scale with existing GitLab registries and CI artifacts
- Cost-effective for large-scale blob storage
- Existing operational expertise and integration patterns

**Deployment-Specific Choices**:

- **GitLab.com (SaaS)**: Google Cloud Storage (GCS) is the chosen provider, leveraging existing infrastructure and operational expertise within GitLab.com
- **Dedicated**: Amazon S3 is the chosen provider, aligning with established patterns in Dedicated deployments
- **Self-Managed**: Organizations may choose from any of the [officially supported consolidated object storage providers](https://docs.gitlab.com/administration/object_storage/#supported-object-storage-providers) (AWS S3, Google Cloud Storage, Azure Blob Storage, MinIO, etc.) based on their infrastructure and operational preferences

### 4. Analytics Engine: ClickHouse (or similar)

**Purpose**: Efficiently filter, aggregate, and query across large datasets for analytics, cost tracking, and AI-powered insights.

**Use Cases**:
- Long-term event records (downloads, uploads, access patterns)
- Cost analytics and forecasting
- Usage trends and insights
- Feed AI/ML features for recommendations and optimization
- Performance analysis and bottleneck identification

**Why ClickHouse**:
- Optimized for analytical queries on large datasets
- May leverage existing GitLab infrastructure (ClickHouse is used for other analytics)
- Efficient columnar storage for time-series data
- Fast aggregations and filtering across millions of events
- Supports complex analytical queries needed for cost attribution and insights

**Alternative**: Other analytical databases (e.g., Elasticsearch for event search, Prometheus for metrics) may be evaluated during implementation based on specific query patterns and performance requirements.

### 5. Cache: Redis

**Purpose**: Cache for frequently accessed data, rate limiting, distributed locking, and ephemeral shared application state.

**Use Cases**:
- Cache metadata and session data
- Rate limiting and quota enforcement
- Distributed locking for concurrent operations
- Temporary upload session tracking
- Ephemeral shared application state
- Cache invalidation coordination

**Why Redis**:
- Aligns with GitLab's existing infrastructure and operational practices
- Proven reliability at scale with extensive GitLab.com experience
- Rich data structures (strings, hashes, sets, sorted sets, streams)
- Atomic operations for distributed locking
- Existing expertise and operational runbooks

### 6. Event Bus: Redis Pub/Sub (MVP) with NATS as Future Alternative

**Purpose**: Event-driven architecture for real-time notifications and platform integration.

**Use Cases**:
- Publish events for all actions on artifacts (upload, download, delete, tag, etc.)
- Trigger actions from events (cache invalidation, analytics ingestion, security scanning)
- Integrate with other GitLab platform components
- Real-time notifications to subscribers
- Event streaming for audit and compliance

**MVP Decision: Redis Pub/Sub**

For MVP, the registry will use **Redis Pub/Sub** for event distribution:

**Pros**:
- Aligns with GitLab's existing infrastructure
- Simple publish/subscribe semantics
- Low latency for real-time events
- Existing expertise and operational practices
- No additional infrastructure required
- Sufficient for MVP event distribution needs

**Cons**:
- Messages are not persisted (fire-and-forget semantics)
- No message replay capability
- Limited consumer group management
- Subscribers must be connected to receive messages

**Future Alternative: NATS**

As the registry evolves beyond MVP, **NATS** (specifically [NATS JetStream](https://handbook.gitlab.com/handbook/engineering/architecture/abstractions/candidate/nats/)) may be considered as an alternative when:

- Event persistence and replay become critical requirements
- Audit and compliance requirements demand event sourcing
- Complex event routing and filtering patterns emerge
- GitLab's infrastructure includes NATS as a standard component

**Why NATS (for future consideration)**:
- Persistent event streaming with JetStream
- Message replay and consumer groups
- Better for event sourcing patterns
- Aligns with [GitLab's NATS abstraction](https://handbook.gitlab.com/handbook/engineering/architecture/abstractions/candidate/nats/)
- Supports complex event routing and filtering
- Better for audit and compliance requirements

**Note**: NATS is not yet available in standard GitLab installations, so it remains a future option. The MVP will use Redis Pub/Sub, with a migration path to NATS documented for post-MVP phases if needed.

## Consequences

### Positive

1. **Operational alignment**: All components align with GitLab's existing infrastructure, reducing operational overhead and leveraging existing expertise
2. **Proven at scale**: All components have been proven at GitLab.com scale with massive datasets and high throughput
3. **Minimal new infrastructure**: Leverages existing GitLab infrastructure components, reducing deployment complexity
4. **Existing expertise**: GitLab teams have deep operational knowledge of all components
5. **Cost efficiency**: Leverages existing infrastructure investments
6. **Integrated monitoring**: Existing monitoring and alerting infrastructure covers all components
7. **Clear separation of concerns**: Each component has a well-defined responsibility
8. **Future flexibility**: Event bus can be upgraded to NATS when it becomes available in GitLab infrastructure

### Negative

1. **Operational complexity**: Managing multiple infrastructure components requires coordination
2. **Scaling challenges**: Each component must be scaled independently based on its specific bottlenecks
3. **Event bus limitations (MVP)**: Redis Pub/Sub lacks persistence; migration to NATS will be needed for advanced event sourcing
4. **Analytics latency**: ClickHouse may have higher latency than real-time metrics systems

## Performance and Scale Requirements

The following sections document expected performance targets and scale requirements. These are placeholders to be filled during detailed implementation planning based on current GitLab.com metrics and enterprise customer requirements.

### Expected Workload

**API Requests**:
- Peak requests per second: [PLACEHOLDER]
- Average requests per second: [PLACEHOLDER]
- Read/write ratio: [PLACEHOLDER]
- Request size distribution: [PLACEHOLDER]

**Database Queries**:
- Peak queries per second: [PLACEHOLDER]
- Average queries per second: [PLACEHOLDER]
- Read/write ratio: [PLACEHOLDER]
- Query complexity distribution: [PLACEHOLDER]

**Load Characteristics**:
- Peak vs average load ratio: [PLACEHOLDER]
- Burst patterns and duration: [PLACEHOLDER]
- Time-of-day variations: [PLACEHOLDER]

### Performance Targets

**API Latency**:
- p50 latency: [PLACEHOLDER] ms
- p95 latency: [PLACEHOLDER] ms
- p99 latency: [PLACEHOLDER] ms
- Max acceptable latency: [PLACEHOLDER] ms

**Database Performance**:
- p50 query latency: [PLACEHOLDER] ms
- p95 query latency: [PLACEHOLDER] ms
- p99 query latency: [PLACEHOLDER] ms
- Max acceptable query latency: [PLACEHOLDER] ms

**Upload/Download Performance**:
- Concurrent upload capacity: [PLACEHOLDER] uploads/sec
- Concurrent download capacity: [PLACEHOLDER] downloads/sec
- Upload throughput: [PLACEHOLDER] MB/sec
- Download throughput: [PLACEHOLDER] MB/sec
- Max artifact size: [PLACEHOLDER] GB

### Enterprise Scale Assumptions

**Organization Scale**:
- Repositories per organization (typical): [PLACEHOLDER]
- Repositories per organization (maximum): [PLACEHOLDER]
- Artifacts per repository (typical): [PLACEHOLDER]
- Artifacts per repository (maximum): [PLACEHOLDER]

**Storage Scale**:
- Storage per organization (typical): [PLACEHOLDER] GB
- Storage per organization (maximum): [PLACEHOLDER] TB
- Concurrent users per organization: [PLACEHOLDER]
- Concurrent uploads per organization: [PLACEHOLDER]

**Metadata Scale**:
- Total artifacts per organization: [PLACEHOLDER]
- Total metadata size per organization: [PLACEHOLDER] GB
- Audit log retention: [PLACEHOLDER] days
- Audit log volume: [PLACEHOLDER] events/day

### Growth Projections

**Storage Growth**:
- 1-year projection: [PLACEHOLDER] TB
- 3-year projection: [PLACEHOLDER] TB
- 5-year projection: [PLACEHOLDER] TB
- Growth rate: [PLACEHOLDER] % per year

**Request Volume Growth**:
- 1-year projection: [PLACEHOLDER] requests/sec
- 3-year projection: [PLACEHOLDER] requests/sec
- 5-year projection: [PLACEHOLDER] requests/sec
- Growth rate: [PLACEHOLDER] % per year

**User Growth**:
- 1-year projection: [PLACEHOLDER] users
- 3-year projection: [PLACEHOLDER] users
- 5-year projection: [PLACEHOLDER] users
- Growth rate: [PLACEHOLDER] % per year

## Infrastructure Implications

Based on the performance and scale requirements above, the following infrastructure implications should be considered during implementation planning:

### Database Sizing

- [PLACEHOLDER: Database instance type, storage allocation, replication strategy]
- [PLACEHOLDER: Connection pool sizing]
- [PLACEHOLDER: Backup and recovery procedures]

### Object Storage Requirements

- [PLACEHOLDER: Storage provider selection]
- [PLACEHOLDER: Storage allocation and growth planning]
- [PLACEHOLDER: Multi-region replication strategy]
- [PLACEHOLDER: Lifecycle policies for old objects]

### Caching Strategy

- [PLACEHOLDER: Redis instance sizing]
- [PLACEHOLDER: Cache eviction policies]
- [PLACEHOLDER: Cache warming strategies]
- [PLACEHOLDER: Cache invalidation patterns]

### Job Processing Capacity

- [PLACEHOLDER: Sidekiq worker count]
- [PLACEHOLDER: Job queue sizing]
- [PLACEHOLDER: Retry and dead letter queue policies]
- [PLACEHOLDER: Job scheduling and prioritization]

### Analytics Infrastructure

- [PLACEHOLDER: ClickHouse cluster sizing]
- [PLACEHOLDER: Data retention policies]
- [PLACEHOLDER: Query performance optimization]
- [PLACEHOLDER: Data ingestion rate]

## Implementation Notes

1. **Phased deployment**: Infrastructure components should be deployed and validated in phases, starting with core components (PostgreSQL, object storage) before adding optional components (ClickHouse, NATS)

2. **Monitoring and alerting**: Comprehensive monitoring should be established for all components, with clear alerting thresholds based on performance targets

3. **Capacity planning**: Regular capacity planning reviews should be conducted to ensure infrastructure can support projected growth

4. **Performance testing**: Load testing should be conducted before production deployment to validate that infrastructure meets performance targets

5. **Disaster recovery**: Backup and recovery procedures should be established for all stateful components

6. **Event bus migration path**: If NATS becomes available in GitLab infrastructure and event persistence becomes critical, a migration path from Redis Pub/Sub to NATS should be planned and documented

## References

- [ADR-001: Organization-Level Scope](001_organization_level_scope.md) - The entire registry operates at the organization level
- [ADR-002: Organization-Scoped Storage Deduplication](002_organization_scoped_storage_deduplication.md) - Deduplication scoped to organizations
- [ADR-003: Content-Addressable Storage](003_content_addressable_storage.md) - Storage approach enabling deduplication
- [ADR-004: High Level Database Organization](004_high_level_database_organization.md) - Database schema organization
- [GitLab Object Storage Documentation](https://docs.gitlab.com/administration/object_storage/)
- [GitLab NATS Abstraction](https://handbook.gitlab.com/handbook/engineering/architecture/abstractions/candidate/nats/)
- [Sidekiq Documentation](https://sidekiq.org/)
- [PostgreSQL Documentation](https://www.postgresql.org/docs/)
- [Redis Documentation](https://redis.io/documentation)
- [ClickHouse Documentation](https://clickhouse.com/docs/)
