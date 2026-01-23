---
title: "Unified Artifact Registry ADR 005: System Requirements and Technology Stack"
owning-stage: "~devops::package"
description: "Decision on infrastructure components and performance/scale requirements for the Unified Artifact Registry"
toc_hide: true
---

## Context

The Unified Artifact Registry requires a robust infrastructure foundation to support enterprise-scale artifact management. This ADR documents infrastructure components, technology choices, and performance requirements.

The registry must support:

- **Reliable background job processing** for async operations, migrations, and lifecycle policies
- **Persistent metadata storage** for artifacts, repositories, access control, and audit logs
- **Content-addressable blob storage** for artifact data with organization-level deduplication
- **Analytics and insights** for cost tracking, usage patterns, and AI-powered recommendations
- **Distributed caching** for frequently accessed data, rate limiting, and session management
- **Event-driven architecture** for real-time notifications and platform integration

The technology choices in this ADR follow from the decision to build within the Rails monolith (see [ADR-007](007_implementation_architecture.md)). This provides access to existing tooling for distribution, database migrations, [Geo support](https://docs.gitlab.com/development/geo/) and background migrations without additional infrastructure.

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
- Native Rails integration
- Existing expertise and operational runbooks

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

**Database Decomposition**: Given the expected scale, ideally the Unified Artifact Registry should use a dedicated logical database for isolation purposes, following the pattern established for `main` and `ci` databases. See the [multiple databases documentation](https://docs.gitlab.com/ee/development/database/multiple_databases.html) for implementation patterns.

### 3. Blob Storage Backend: Object Storage

**Purpose**: Content-addressable storage for artifact deduplication, supporting top-level group scope and GitLab's consolidated object storage.

**Use Cases**:

- Store actual artifact data (container layers, package files, binary blobs)
- Support top-level group deduplication (see [ADR-002](002_top_level_group_scoped_storage_deduplication.md))
- Enable efficient garbage collection and lifecycle management
- Support multi-region replication and disaster recovery

**Why Object Storage**:

- Aligns with GitLab's [consolidated object storage](https://docs.gitlab.com/administration/object_storage/#configure-a-single-storage-connection-for-all-object-types-consolidated-form) strategy
- Supports all [supported providers](https://docs.gitlab.com/administration/object_storage/#supported-object-storage-providers) (AWS S3, Google Cloud Storage, Azure Blob Storage, MinIO, etc.)
- Proven at scale with existing GitLab registries and CI artifacts
- Cost-effective for large-scale blob storage
- Existing operational expertise and integration patterns

**Deployment-Specific Choices**:

- **GitLab.com (SaaS)**: Google Cloud Storage (GCS), leveraging existing infrastructure and operational expertise
- **Dedicated**: Amazon S3, aligning with established Dedicated deployment patterns
- **Self-Managed**: Any [supported provider](https://docs.gitlab.com/administration/object_storage/#supported-object-storage-providers) based on organizational preferences

**Bucket Isolation**: Although the design supports shared buckets using path prefixes, the Unified Artifact Registry should use a dedicated bucket. This isolates lifecycle policies, access controls, cost tracking, and operational management from other GitLab storage.

### 4. Content Delivery Network (CDN)

**Purpose**: Edge caching for artifact downloads, reducing latency and origin load for frequently accessed content.

**Use Cases**:

- Cache artifact blob downloads at edge locations close to users
- Reduce load on object storage and origin servers
- Improve download latency for geographically distributed teams
- Cost optimization through reduced egress from primary storage

**Deployment-Specific**:

CDN is deployment-specific and optional:

- **GitLab.com (SaaS)**: Use Google Cloud CDN, as the Container Registry currently does (achieving [~87% cache hit rate](https://gitlab.com/gitlab-com/content-sites/handbook/-/merge_requests/17524#note_3023542021))
- **Dedicated**: Optional use of AWS CloudFront, also supported by the Container Registry
- **Self-Managed**: Optional; customers can configure either Cloud CDN or CloudFront

### 5. Analytics Engine: ClickHouse (or similar)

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

**Alternative**: We may evaluate other analytical databases (for example, Elasticsearch for event search, Prometheus for metrics) during implementation based on query patterns and performance requirements.

### 6. Cache: Redis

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

### 7. Event Bus: EventStore (MVP) with NATS as Future Alternative

**Purpose**: Event-driven architecture for real-time notifications and platform integration.

**Use Cases**:

- Publish events for all actions on artifacts (upload, download, delete, tag, etc.)
- Trigger actions from events (cache invalidation, analytics ingestion, security scanning)
- Integrate with other GitLab platform components
- Real-time notifications to subscribers
- Event streaming for audit and compliance

**MVP Decision: GitLab EventStore**

For MVP, the registry will use [GitLab's EventStore library](https://docs.gitlab.com/ee/development/event_store.html), which provides an abstraction over Redis Pub/Sub:

**Pros**:

- Aligns with GitLab's existing infrastructure and patterns
- Less plumbing to write compared to raw Redis Pub/Sub
- Abstraction layer simplifies future migration to more sophisticated event systems
- Simple publish/subscribe semantics with event-oriented API
- Low latency for real-time events
- No additional infrastructure required

**Cons**:

- Messages are not persisted (fire-and-forget semantics, inherited from Redis Pub/Sub)
- No message replay capability
- Limited consumer group management
- Subscribers must be connected to receive messages

**Future Alternative: NATS**

As the registry evolves beyond MVP, **NATS** (specifically [NATS JetStream](/handbook/engineering/architecture/abstractions/candidate/nats/)) may be considered when:

- Event persistence and replay become critical requirements
- Audit and compliance requirements demand event sourcing
- Complex event routing and filtering patterns emerge
- GitLab's infrastructure includes NATS as a standard component

Using EventStore's abstraction in the MVP makes migration to NATS or other event systems easier, since the code already uses event semantics rather than raw pub/sub primitives.

**Why NATS (for future consideration)**:

- Persistent event streaming with JetStream
- Message replay and consumer groups
- Better for event sourcing patterns
- Aligns with [GitLab's NATS abstraction](/handbook/engineering/architecture/abstractions/candidate/nats/)
- Supports complex event routing and filtering

**Note**: NATS is not yet available in standard GitLab installations, so it remains a future option. The [NATS abstraction page](/handbook/engineering/architecture/abstractions/candidate/nats/) currently lacks implementation details; this is a known gap.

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

## Performance, Scale, and Operational Constraints

The Unified Artifact Registry targets large enterprise organizations and GitLab.com scale. This section captures high-level constraints; detailed capacity planning will follow.

### Expected Usage Characteristics

- High read volume (downloads, metadata reads) with sustained write activity (uploads, tag updates, lifecycle policy actions).
- Strong skew toward a small number of "hot" repositories and artifacts, with a long tail of rarely accessed content.
- Spiky traffic patterns driven primarily by CI/CD workloads (for example, deploy waves, large pipelines).
- Many large organizations with thousands of repositories and millions of artifacts.

### Key Performance and Reliability Goals

- API and registry operations remain responsive under typical enterprise workloads, with predictable degradation under load rather than widespread failures.
- Core operations (upload, download, garbage collection, lifecycle policies) are safe and correct under high concurrency.
- Metadata operations (listing, searching, resolving versions) perform well at "millions of artifacts per organization" scale.
- Background processing can drain backlogs created during peak events within an acceptable window.

### Capacity and Growth Considerations

The Unified Artifact Registry launches as a new service with no initial data. Growth will be organic as customers adopt the offering. We plan migration tooling for a later phase, enabling customers to move artifacts from existing registries over time.

As customers migrate, load and storage will shift gradually from existing registries (Container Registry, Package Registry) to the Unified Artifact Registry. The combined load across all registries should remain stable, with the unified registry growing as existing registries shrink.

Current GitLab.com registry metrics provide guidance for the scale the Unified Artifact Registry may eventually reach. For detailed metrics, see the [internal capacity planning note](https://gitlab.com/gitlab-com/content-sites/handbook/-/merge_requests/17524#note_3024864366).

- **Traffic (GitLab.com projection)**:

  - API traffic: thousands of requests per second steady-state, scaling to low tens of thousands during CI burst peaks.
  - Background job throughput (GC, lifecycle, migrations, analytics): tens to hundreds of jobs per second, with peaks during cleanup operations.
  - Storage throughput: hundreds of MB/s upload, several GB/s download.

- **Data volume (GitLab.com projection)**:

  - Total stored artifact data: tens of petabytes across all customers.
  - Object count: around one billion objects in blob storage.
  - Artifact metadata: millions of artifacts per large organization, resulting in PostgreSQL datasets that can grow into the TB range.
  - Audit/event records retained: estimates to be determined based on usage patterns; typical enterprise retention is 90-365 days.

- **Storage patterns**:

  - Existing registries show that most artifact data is infrequently accessed after initial push/pull cycles, with the majority of storage eventually moving to cold/archive tiers (over 80% in cold storage classes). The Unified Artifact Registry should plan for similar tiered storage to optimize costs.

Detailed infrastructure sizing, deployment topologies, and environment-specific SLAs are out of scope for this ADR.

## References

- [ADR-001: Top-Level Group Scope](001_top_level_group_scope.md) - The entire registry operates at the top-level group
- [ADR-002: Top-Level Group-Scoped Storage Deduplication](002_top_level_group_scoped_storage_deduplication.md) - Deduplication scoped to top-level groups
- [ADR-003: Content-Addressable Storage](003_content_addressable_storage.md) - Storage approach enabling deduplication
- [ADR-004: High Level Database Organization](004_high_level_database_organization.md) - Database schema organization
- [ADR-007: Implementation Architecture](007_implementation_architecture.md) - Rails monolith decision that informs technology choices
- [GitLab Object Storage Documentation](https://docs.gitlab.com/administration/object_storage/)
- [GitLab NATS Abstraction](/handbook/engineering/architecture/abstractions/candidate/nats/)
- [Sidekiq Documentation](https://sidekiq.org/)
- [PostgreSQL Documentation](https://www.postgresql.org/docs/)
- [Redis Documentation](https://redis.io/documentation)
- [ClickHouse Documentation](https://clickhouse.com/docs/)
