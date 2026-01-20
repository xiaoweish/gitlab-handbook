---
title: "Unified Artifact Registry ADR 002: Top-Level Group-Scoped Storage Deduplication"
owning-stage: "~devops::package"
description: "Decision to scope storage deduplication to individual top-level groups rather than instance-wide"
toc_hide: true
---

<!-- Design Documents often contain forward-looking statements -->
<!-- vale gitlab.FutureTense = NO -->

## Context

When using content-addressable storage (see [ADR-003](003_content_addressable_storage.md)), identical content can be deduplicated across different scopes. We need to decide the boundary for deduplication: should identical artifacts be stored once per top-level group, or once per entire GitLab instance?

This decision has profound implications for:

- **Cost attribution**: Ability to easily calculate and charge top-level groups for their storage usage
- **Performance**: Complexity of garbage collection and storage queries
- **Security**: Risk of information leakage through shared storage blobs
- **Operational complexity**: Disaster recovery, backups, and cross-boundary operations

### Current State Analysis

Recent analysis of GitLab.com's container registry showed that [~95% of container images are not shared across top-level namespaces](https://gitlab.com/groups/gitlab-org/-/epics/13120#note_1874046581). This data suggests that the storage savings from instance-wide deduplication should be smaller than the operational complexity it introduces.

The current container registry implements instance-wide deduplication and has encountered [significant operational challenges](https://gitlab.com/gitlab-org/container-registry/-/issues/1242):

- Expensive cross-partition operations for cost calculations
- Complex garbage collection with cross-namespace dependencies
- Difficult to attribute storage costs to specific organizations

### Deduplication Scope Options

We evaluated three approaches:

1. **Top-level group-scoped deduplication** (chosen)
2. Instance-wide deduplication
3. No deduplication

## Decision

**Storage deduplication will be scoped to individual top-level groups, not instance-wide.**

When identical content (same SHA256 hash) is uploaded multiple times within a top-level group, only one copy is stored. However, if the same content is uploaded to different top-level groups, it will be stored separately for each top-level group.

This decision applies to all artifact types (Docker images, Maven packages, npm modules, etc.) and all content (container layers, package files, binary blobs).

## Consequences

### Positive

1. **Clear cost attribution**: Each top-level group's storage usage is precisely calculable by summing their deduplicated content. No expensive cross-group calculations needed.
2. **Predictable performance**: Top-level group scoped operations (queries, GC, backups) have bounded scope with no cross-group dependencies.
3. **Security isolation**: Top-level groups cannot reference or access other top-level groups' storage objects. No information leakage through shared references.
4. **Simplified garbage collection**: When a top-level group deletes content, GC only needs to check references within that group. No cross-group coordination.
5. **Disaster recovery**: Top-level group backups and restores are self-contained. Restoring one group doesn't depend on other groups' content.
6. **Independent scaling**: Each top-level group can scale storage independently based on their growth patterns.
7. **Significant storage savings**: Deduplication within top-level groups still provides substantial savings.

### Negative

1. **Cross-group duplication**: Popular content (for example, Docker base image layers, public npm packages) will be stored multiple times across top-level groups on the same instance.
2. **Higher total instance storage**: For SaaS instances, total storage across all top-level groups will be higher than with instance-wide deduplication.

## Alternatives

### Alternative 1: Instance-Wide Deduplication

#### Approach

Deduplicate artifacts across all top-level groups on an instance. Identical content stored once regardless of which top-level group uploaded it.

#### Pros

- Maximum storage efficiency across the entire instance
- Lower overall storage costs for GitLab SaaS
- Fewer total physical objects to manage in object storage

#### Cons

- **No clear cost attribution**: When multiple top-level groups share content, calculating each group's storage usage requires expensive algorithms (reference counting across all groups, and others)
- **Complex garbage collection**: Deleting content from one top-level group requires checking if any other group still references it. This requires cross-group queries and coordination.
- **Performance unpredictability**: Storage operations may have unbounded scope, touching multiple top-level groups. Query performance becomes unpredictable (for example, cross-partition cascades on deletes).
- **Security concerns**: Shared storage references between top-level groups could leak information about what content other groups are using. Timing attacks possible.
- **Complicated disaster recovery**: Restoring one top-level group may require restoring or coordinating with content from other groups.
- **Unfair cost burden**: Top-level groups that upload popular content first effectively subsidize other groups' storage.

#### Why Rejected

- Data shows limited benefits: [~95% of images not shared across namespaces](https://gitlab.com/groups/gitlab-org/-/epics/13120#note_1874046581)
- Current container registry's instance-wide approach has proven [operationally expensive](https://gitlab.com/gitlab-org/container-registry/-/issues/1242)
- Security concerns about cross-group storage sharing

### Alternative 2: No Deduplication

#### Approach

Store each uploaded artifact independently without any deduplication, even within a top-level group.

#### Pros

- Simplest implementation with no deduplication logic
- No reference tracking required
- Simple cascade deletes
- Perfectly clear cost attribution
- No hash calculation overhead

#### Cons

- **Massive storage waste**: Large number of duplicated objects within top-level groups
- **Higher costs for customers**: Top-level groups pay for redundant storage of identical content multiple times

#### Why Rejected

- Unacceptable storage inefficiency for enterprise customers
- Missing competitive feature (table stakes for enterprise artifact registries)
- Fails to address known limitation: package registry's lack of deduplication

## Implementation Notes

1. Deduplication is implemented through content-addressable storage with SHA256 hashing (see [ADR-003](003_content_addressable_storage.md))
2. Top-level group scope enforces clear boundaries (see [ADR-001](001_top_level_group_scope.md))
3. Reference tracking for garbage collection is scoped to individual top-level groups
4. Cost calculations are simple summations of top-level group scoped deduplicated content

## References

- [ADR-001: Top-Level Group Scope](001_top_level_group_scope.md) - The entire registry operates at the top-level group
- [ADR-003: Content-Addressable Storage](003_content_addressable_storage.md) - Storage approach enabling deduplication
- [Storage Inefficiency Analysis](https://gitlab.com/groups/gitlab-org/-/epics/13120#note_1874046581) - Data showing ~95% of images not shared across namespaces
- [Container Registry Deduplication Complexity](https://gitlab.com/gitlab-org/container-registry/-/issues/1242) - Operational challenges with instance-wide approach
