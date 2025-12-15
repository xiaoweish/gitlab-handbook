---
title: "Unified Artifact Registry ADR 001: Organization-Level Scope"
owning-stage: "~devops::package"
description: "Decision to scope the entire registry (repositories, artifacts, lifecycle policies, workspaces, etc.) to the organization level rather than project or group level"
toc_hide: true
---

<!-- Design Documents often contain forward-looking statements -->
<!-- vale gitlab.FutureTense = NO -->

## Context

This is THE foundation for the new SKU. It determines where **everything** belongs: artifacts, repositories, workspaces, lifecycle policies, access controls, cost tracking, and all management capabilities.

While we could technically keep artifacts linked to projects or groups (similar to today's package and container registries) and aggregate them at the organization level, the choice of scope level has far-reaching implications for:

- **Architecture simplicity**: How complex the data model and queries become
- **Management overhead**: Effort required to configure and maintain artifacts
- **Organizational flexibility**: Impact of renaming/moving groups and projects
- **Centralized visibility**: Ability to answer questions such as "What artifacts does our organization have?"
- **Cells alignment**: Compatibility with GitLab's infrastructure sharding strategy
- **Cost attribution**: Ability to easily track and attribute storage costs
- **Performance**: Query patterns and aggregation complexity

## Decision

**The entire Unified Artifact Registry will operate at the organization level, not projects or groups.**

This means:

- Repositories are created directly under organizations (or within workspaces inside organizations)
- Artifacts are published to organization-level repositories, not project repositories
- Workspaces (for organizational structure mapping) exist within organizations
- The topmost lifecycle policies, access controls, and security settings are configured at organization level
- There is no hierarchical relationship between projects/groups and the artifact registry, only soft links
- Projects consume artifacts from organization-level repositories via CI/CD integration

Organizations serve as the primary boundary for:

- All registry entities (repositories, workspaces, artifacts)
- All management capabilities (lifecycle policies, access controls, analytics)
- Storage and cost attribution
- Storage deduplication scope (see [ADR-002](002_organization_scoped_storage_deduplication.md))
- Cells sharding alignment

## Consequences

### Positive

1. **Drastically simplified architecture**: No hierarchical constraints from groups/projects. Flat organization-level structure eliminates complex aggregation queries and multi-level permission inheritance.

2. **No rename/move complexity**: Artifacts are independent of project and group hierarchies. Renaming or moving groups/projects has zero impact on artifact repositories, eliminating a major source of operational complexity.

3. **Centralized management**: Single control plane for all artifacts in an organization. Configure lifecycle policies, access rules, and security settings once at the organization level rather than repeatedly across hundreds of projects.

4. **Organization-wide visibility**: Easily answer "What artifacts does our organization have?" and "What's our total storage cost?" with simple organization-scoped queries instead of expensive cross-group/project aggregations.

5. **Cells architecture alignment**: Organizations are the natural sharding boundary in GitLab's [Cells architecture](https://handbook.gitlab.com/handbook/engineering/architecture/design-documents/cells/), enabling clean isolation and independent scaling.

6. **Performance**: Organization-scoped operations (API requests, DB queries, GC, backups) have bounded scope and  performance characteristics.

7. **No legacy constraints**: Starting fresh at the organization level avoids inheriting 6+ years of technical debt and design decisions from project-level registries.

### Negative

1. **CI/CD integration considerations**: Projects publish to organization-level repositories rather than their own repositories. Requires clear conventions for repository naming and access.

2. **Organization maturity dependency**: Feature depends on Organizations concept in GitLab.

3. **Migration required**: Existing project-level artifacts will require migration to organization-level repositories (planned for post-MVP).

### Neutral

1. **New organizational structure**: Enterprise customers must organize their artifact repositories at the organization level, potentially using workspaces for team-based grouping.

2. **Access control patterns**: Projects are granted access to organization-level repositories rather than owning their own repositories.

## Alternatives

### Alternative: Project or Group-Level Artifacts with Organization-Level Aggregation

#### Approach

Link artifacts to projects or groups (like current package/container registries) and provide organization-level visibility by aggregating across them.

#### Why Rejected

This perpetuates the fundamental problems we're solving:

- **Hierarchy constraints**: Projects/groups create complex hierarchies with rename/move complications and unclear boundaries for cost tracking
- **Expensive aggregation**: Organization-level views require costly queries across hundreds or thousands of projects/groups
- **No centralized control**: Lifecycle policies and access rules must be configured repeatedly or inherited through complex hierarchies
- **Cells misalignment**: Project/group-level architecture conflicts with Organizations as the Cells sharding boundary
- **Performance unpredictability**: Queries spanning the hierarchy have unbounded scope
- **Legacy constraints**: Inherits 6+ years of technical debt from existing project-level registries

While seeming less disruptive, this approach keeps us limited by hierarchy constraints, rename/move complexity, and performance issues. Organization-level scope provides the clean, flat boundary needed for Cells sharding and operational simplicity.

## Implementation Notes

- Repositories are created at the organization level (or within workspaces for logical grouping in v1.0+)
- Projects reference and publish to organization-level repositories via CI/CD integration
- Access control uses standard GitLab member roles (guest, reporter, developer, maintainer, owner) at the organization/workspace/repository levels
- Migration tooling (post-MVP) will help transition artifacts from project-level registries to organization-level repositories

## References

- [ADR-002: Organization-Scoped Storage Deduplication](002_organization_scoped_storage_deduplication.md) - Related decision on deduplication scope within organizations
- [Cells Design Document](https://handbook.gitlab.com/handbook/engineering/architecture/design-documents/cells/)
- [Organizations Development Documentation](https://docs.gitlab.com/ee/development/organization/)
