---
title: "Unified Artifact Registry ADR 008: Technology Stack"
owning-stage: "~devops::package"
description: "Technology choices for the Unified Artifact Registry based on system requirements and architecture decisions"
toc_hide: true
---

## Context

This ADR maps system requirements ([ADR-005](005_system_requirements.md)) to specific technologies, given the decision to build within the Rails monolith ([ADR-007](007_implementation_architecture.md)).

Building in Rails provides access to existing tooling for distribution, database migrations, [Geo support](https://docs.gitlab.com/development/geo/), and background migrations without additional infrastructure.

## Decision

### 1. Background Job Processing: Sidekiq

**Why Sidekiq**:

- Aligns with GitLab's existing infrastructure and operational practices
- Proven reliability at scale with extensive GitLab.com experience
- Rich feature set: retries, scheduling, monitoring, dead letter queues
- Native Rails integration
- Existing expertise and operational runbooks

### 2. Relational Database: PostgreSQL

**Why PostgreSQL**:

- Aligns with GitLab's existing infrastructure and database standards
- Proven at scale with GitLab.com's massive dataset
- Rich feature set: JSONB for flexible metadata, full-text search, advanced indexing
- Existing expertise, operational runbooks, and backup/recovery procedures
- Strong consistency guarantees for critical metadata

**Database Decomposition**: Given the expected scale, ideally the Unified Artifact Registry should use a dedicated logical database for isolation purposes, following the pattern established for `main` and `ci` databases. See the [multiple databases documentation](https://docs.gitlab.com/ee/development/database/multiple_databases.html) for implementation patterns.

### 3. Blob Storage: Object Storage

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

CDN is deployment-specific and optional:

- **GitLab.com (SaaS)**: Google Cloud CDN, as the Container Registry currently does (achieving [~87% cache hit rate](https://gitlab.com/gitlab-com/content-sites/handbook/-/merge_requests/17524#note_3023542021))
- **Dedicated**: Optional use of AWS CloudFront, also supported by the Container Registry
- **Self-Managed**: Optional; customers can configure either Cloud CDN or CloudFront

### 5. Analytics Engine: ClickHouse

**Why ClickHouse**:

- Optimized for analytical queries on large datasets
- May leverage existing GitLab infrastructure (ClickHouse is used for other analytics)
- Efficient columnar storage for time-series data
- Fast aggregations and filtering across millions of events
- Supports complex analytical queries needed for cost attribution and insights

**Alternative**: We may evaluate other analytical databases (for example, Elasticsearch for event search, Prometheus for metrics) during implementation based on query patterns and performance requirements.

### 6. Cache: Redis

**Why Redis**:

- Aligns with GitLab's existing infrastructure and operational practices
- Proven reliability at scale with extensive GitLab.com experience
- Rich data structures (strings, hashes, sets, sorted sets, streams)
- Atomic operations for distributed locking
- Existing expertise and operational runbooks

### 7. Event Bus: EventStore (MVP) with NATS as Future Alternative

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

## Open Questions

1. **Dedicated logical database**: Should the Unified Artifact Registry use a dedicated logical database for isolation, following the `main`/`ci` pattern?
2. **Analytics engine**: Is ClickHouse the right choice for analytics and cost tracking, or is another technology better suited?

## References

- [ADR-005: System Requirements](005_system_requirements.md)
- [ADR-007: Implementation Architecture](007_implementation_architecture.md)
- [GitLab Object Storage Documentation](https://docs.gitlab.com/administration/object_storage/)
- [GitLab NATS Abstraction](/handbook/engineering/architecture/abstractions/candidate/nats/)
- [GitLab EventStore](https://docs.gitlab.com/ee/development/event_store.html)
- [Multiple Databases Documentation](https://docs.gitlab.com/ee/development/database/multiple_databases.html)
- [Sidekiq Development Guidelines](https://docs.gitlab.com/ee/development/sidekiq/)
