---
title: "Unified Artifact Registry ADR 001: Top-Level Group Scope"
owning-stage: "~devops::package"
description: "Decision to scope the entire registry (repositories, artifacts, lifecycle policies, workspaces, etc.) to the top-level group rather than project or nested subgroup level"
toc_hide: true
---

<!-- Design Documents often contain forward-looking statements -->
<!-- vale gitlab.FutureTense = NO -->

## Context

This ADR determines where all registry components belong within a top-level group: artifacts, repositories, workspaces, lifecycle policies, access controls, cost tracking, and management capabilities.

**Note**: See [ADR-000](000_top_level_groups_as_anchor_point.md) for why the registry anchors to top-level groups rather than Organizations.

We could keep artifacts linked to projects or nested subgroups (similar to today's package and container registries) and aggregate them at the top-level group. The scope level choice affects:

- **Architecture simplicity**: Data model and query complexity
- **Management overhead**: Configuration and maintenance effort
- **Organizational flexibility**: Impact of renaming/moving nested subgroups and projects
- **Centralized visibility**: Answering questions like "What artifacts does our top-level group have?"
- **Cost attribution**: Storage cost tracking and attribution
- **Performance**: Query patterns and aggregation complexity

## Decision

**The entire Unified Artifact Registry will operate at the top-level group, not projects or nested subgroups.**

This means:

- Create repositories directly under a top-level group (or within workspaces inside the top-level group)
- Publish artifacts to top-level group repositories, not project repositories
- Place workspaces (for organizational structure mapping) within the top-level group
- Configure lifecycle policies, access controls, and security settings at the top-level group
- Projects link to (rather than own) artifact repositories, consuming them through CI/CD integration

**Note**: See [ADR-000](000_top_level_groups_as_anchor_point.md) for the recommendation to use a single dedicated top-level group for artifact management, particularly for Self-Managed and Dedicated installations with multiple top-level groups.

Top-level groups serve as the primary boundary for:

- All registry entities (repositories, workspaces, artifacts)
- All management capabilities (lifecycle policies, access controls, analytics)
- Storage and cost attribution
- Storage deduplication scope (see [ADR-002](002_top_level_group_scoped_storage_deduplication.md))

## Consequences

### Positive

1. **Simplified architecture**: Flat top-level group structure eliminates complex aggregation queries and multi-level permission inheritance.

2. **Rename/move independence**: Artifacts remain independent of project and nested subgroup hierarchies. Renaming or moving nested subgroups/projects has zero impact on artifact repositories.

3. **Centralized management**: Configure lifecycle policies, access rules, and security settings once at the top-level group rather than repeatedly across hundreds of projects.

4. **Top-level group visibility**: Answer "What artifacts does our top-level group have?" and "What's our total storage cost?" with simple top-level group scoped queries instead of expensive cross-nested-subgroup/project aggregations.

5. **Performance**: Top-level group scoped operations (API requests, DB queries, GC, backups) have bounded scope and performance characteristics.

6. **Clean slate**: Starting fresh at the top-level group avoids inheriting 6+ years of technical debt and design decisions from project-level registries.

### Negative

1. **CI/CD integration patterns**: Projects publish to top-level group repositories rather than their own repositories. Requires clear conventions for repository naming, access, and [CI job token permissions](https://docs.gitlab.com/ci/jobs/ci_job_token/#control-job-token-access-to-your-project).

2. **Migration required**: Existing project-level artifacts require migration to top-level group repositories (planned for post-MVP).

### Neutral

1. **Organizational model shift**: Enterprise customers organize their artifact repositories at the top-level group, potentially using workspaces for team-based grouping.

2. **Access control patterns**: Projects receive access to top-level group repositories rather than owning their own repositories.

## Alternatives

### Alternative: Project-Level Artifacts with Top-Level Group Aggregation

#### Approach

Link artifacts to projects or nested subgroups (like current package/container registries) and provide top-level group visibility by aggregating across them.

#### Why Rejected

This perpetuates the problems we're solving:

- **Hierarchy constraints**: Projects/nested subgroups create complex hierarchies with rename/move complications and unclear cost tracking boundaries
- **Expensive aggregation**: Top-level group views require costly queries across hundreds or thousands of projects/nested subgroups
- **Distributed control**: Lifecycle policies and access rules must be configured repeatedly or inherited through complex hierarchies
- **Performance unpredictability**: Queries spanning the hierarchy have unbounded scope
- **Legacy constraints**: Inherits 6+ years of technical debt from existing project-level registries

This approach retains hierarchy constraints, rename/move complexity, and performance issues. Top-level group scope provides the clean, flat boundary needed for operational simplicity.

## Implementation Notes

- Create repositories at the top-level group (or within workspaces for logical grouping in v1.0+)
- Projects reference and publish to top-level group repositories through CI/CD integration
- Access control uses standard GitLab member roles (guest, reporter, developer, maintainer, owner) at the top-level group/workspace/repository levels
- Migration tooling (post-MVP) will transition artifacts from project-level registries to top-level group repositories

## Open Questions

1. **CI job token access**: How do CI job tokens access registry resources?
   - Projects within the top-level group
   - Projects outside the top-level group, which require explicit access grants
2. **Repository naming conventions**: How to name repositories when multiple projects publish to shared top-level group repositories?
3. **Access control inheritance**: How do permissions cascade between top-level group, workspace, and repository levels?

## References

- [ADR-002: Top-Level Group-Scoped Storage Deduplication](002_top_level_group_scoped_storage_deduplication.md) - Related decision on deduplication scope within top-level groups
- [CI job token access control](https://docs.gitlab.com/ci/jobs/ci_job_token/#control-job-token-access-to-your-project) - GitLab documentation on controlling job token access
