---
title: "Unified Artifact Registry ADR 007: Implementation Architecture"
owning-stage: "~devops::package"
description: "Decision on whether to build the Unified Artifact Registry within the Rails monolith or as a satellite service"
toc_hide: true
---

<!-- Design Documents often contain forward-looking statements -->
<!-- vale gitlab.FutureTense = NO -->

## Context

The Unified Artifact Registry needs a home: the GitLab Rails monolith or a separate satellite service. This choice affects development velocity, operational complexity, and feature capabilities.

### GitLab's Two Patterns

- **Rails monolith**: Most features live here, including the Package Registry. Shared infrastructure, tooling, and operational expertise.
- **Satellite service**: Standalone applications like the Container Registry (Go). Independent deployment and scaling, but limited monolith tooling access.

The Package stage has 6+ years operating both patterns: the Package Registry in the Rails monolith, and the Container Registry as a Go satellite service.

### What the Monolith Provides

- Mature and advanced [database migrations](https://docs.gitlab.com/ee/development/migration_style_guide/) tooling and processes
- [Feature flags](https://docs.gitlab.com/ee/development/feature_flags/) for lifecycle management
- [Geo self-service framework](https://docs.gitlab.com/ee/development/geo/framework.html) for replication (required for GitLab-generated data)
- [Sidekiq](https://docs.gitlab.com/ee/development/sidekiq/) job infrastructure
- Automated releases and deployment pipelines
- Monitoring and alerting setup

### What Satellite Services Provide

- Independent scaling separate from overall GitLab
- Technology flexibility (Go, Rust, etc. for high-throughput I/O)
- Isolation from monolith issues

### Current Constraints

- **Existing investment**: Virtual registries are a core MVP capability already underway in Rails. A satellite architecture would require rewriting this work and duplicating integration with GitLab's authentication, authorization, and group hierarchy.
- **Timeline**: The target is MVP readiness by Q2/Q3 FY26. Building the missing satellite tooling ecosystem would consume significant time. For a new product, time to market is critical.

## Decision

**Build the Unified Artifact Registry within the Rails monolith.**

This means:

- Registry code lives in the Rails application
- Database tables use Rails migrations
- Background jobs use Sidekiq
- Feature flags use GitLab's system
- Deployment follows standard release processes

Technology choices following from this decision are documented in [ADR-008](008_technology_stack.md).

## Consequences

### Positive

- Immediate access to all monolith infrastructure from day one
- Direct integration with GitLab models (groups, users) without API boundaries
- Consistent development patterns reduce onboarding time

### Negative

- Registry scales with GitLab, not independently. [Cells](https://docs.gitlab.com/ee/architecture/blueprints/cells/) may be required for GA on GitLab.com due to added load
- Ruby/Rails only; cannot optimize with Go or Rust for high-throughput I/O
- Adds size and complexity to the Rails application
- Shares memory space with other features

### Mitigations

- **Modular implementation**: Keep artifact registry code self-contained with [clear boundaries](https://docs.gitlab.com/development/software_design/#bounded-contexts) to facilitate extraction if needed
- **Database decomposition**: Separate logical database isolates registry data (see [ADR-008](008_technology_stack.md))

### Future Considerations

Scaling may become a concern as the registry grows. We do not rule out extracting portions to satellite service(s) if that need materializes and either:

1. We have time to build the missing tooling ecosystem, or
2. Emerging patterns like [Chocolate Cookie architecture](https://gitlab.com/gitlab-com/content-sites/handbook/-/merge_requests/16581) mature to address these gaps

The Chocolate Cookie pattern proposes a middle ground: services maintain independent code boundaries while sharing infrastructure for deployment, observability, and database access. Given our timeline and its early stage, we cannot be early adopters. If it matures, it could provide a viable extraction path.

## Alternatives Considered

### Satellite Service (Go)

Build as a standalone Go application like the Container Registry.

**Advantages**:

- Independent scaling separate from GitLab Rails
- Technology flexibility (Go excels at high-throughput I/O)
- Isolation from monolith resource contention

**Challenges**:

- **Missing tooling**: No access to advanced database migrations or feature flag lifecycle management. Teams must build or integrate these independently.
- **Geo support**: The Geo Self-Service Framework is Rails-only. Satellite services must implement their own replication logic.
- **Release process**: Automated releases tied to GitLab's cycle are monolith-only. Satellite services require manual release coordination.
- **Integration overhead**: API boundaries between satellite and Rails add complexity for features that span both (authentication, authorization, group hierarchy, audit logging).

**Why rejected**: The tooling gaps directly impact development velocity. Building the missing ecosystem would consume significant time that the Q2/Q3 timeline does not allow.

### Hybrid Approach

Management APIs in Rails, artifact transfers as a satellite service.

**Advantages**:

- Management features benefit from monolith tooling
- High-throughput transfers can use optimized Go/Rust service
- Clearer separation of concerns

**Challenges**:

- Two codebases to maintain with different tooling and release processes
- Data synchronization between services adds complexity
- Testing requires coordinating both components
- Operational overhead of running and monitoring separate services

**Why rejected**: Added complexity without proportional benefit for MVP. Reconsider if performance profiling reveals transfer bottlenecks.

## References

- [ADR-005: System Requirements](005_system_requirements.md)
- [ADR-008: Technology Stack](008_technology_stack.md)
- [Original Proposal](https://gitlab.com/gitlab-org/gitlab/-/issues/568349)
- [Database Migration Style Guide](https://docs.gitlab.com/ee/development/migration_style_guide/)
- [Batched Background Migrations](https://docs.gitlab.com/ee/development/database/batched_background_migrations.html)
- [Feature Flags](https://docs.gitlab.com/ee/development/feature_flags/)
- [Geo Self-Service Framework](https://docs.gitlab.com/ee/development/geo/framework.html)
- [Sidekiq Development Guidelines](https://docs.gitlab.com/ee/development/sidekiq/)
- [Chocolate Cookie Architecture (WIP)](https://gitlab.com/gitlab-com/content-sites/handbook/-/merge_requests/16581)
- [Modular Monolith](/handbook/engineering/architecture/design-documents/modular_monolith/)
