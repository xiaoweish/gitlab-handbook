---
title: "Unified Artifact Registry ADR 002: Organization-Scoped Storage Deduplication"
owning-stage: "~devops::package"
description: "Decision to scope storage deduplication to individual organizations rather than instance-wide"
toc_hide: true
---

<!-- Design Documents often contain forward-looking statements -->
<!-- vale gitlab.FutureTense = NO -->

## Context

When using content-addressable storage (see [ADR-003](003_content_addressable_storage.md)), identical content can be deduplicated across different scopes. We need to decide the boundary for deduplication: should identical artifacts be stored once per organization, or once per entire GitLab instance?

This decision has profound implications for:

- **Cost attribution**: Ability to easily calculate and charge organizations for their storage usage
- **Performance**: Complexity of garbage collection and storage queries
- **Security**: Risk of information leakage through shared storage blobs
- **Architecture alignment**: Compatibility with Cells sharding strategy
- **Operational complexity**: Disaster recovery, backups, and cross-boundary operations

### Current State Analysis

Recent analysis of GitLab.com's container registry showed that [~95% of container images are not shared across top-level namespaces](https://gitlab.com/groups/gitlab-org/-/epics/13120#note_1874046581). This data suggests that the storage savings from instance-wide deduplication should be smaller than the operational complexity it introduces.

The current container registry implements instance-wide deduplication and has encountered [significant operational challenges](https://gitlab.com/gitlab-org/container-registry/-/issues/1242):

- Expensive cross-partition operations for cost calculations
- Complex garbage collection with cross-namespace dependencies
- Difficult to attribute storage costs to specific organizations
- Operational challenges in Cells architecture planning

### Deduplication Scope Options

We evaluated three approaches:

1. **Organization-scoped deduplication** (chosen)
2. Instance-wide deduplication
3. No deduplication

## Decision

**Storage deduplication will be scoped to individual organizations, not instance-wide.**

When identical content (same SHA256 hash) is uploaded multiple times within an organization, only one copy is stored. However, if the same content is uploaded to different organizations, it will be stored separately for each organization.

This decision applies to all artifact types (Docker images, Maven packages, npm modules, etc.) and all content (container layers, package files, binary blobs).

## Consequences

### Positive

1. **Clear cost attribution**: Each organization's storage usage is precisely calculable by summing their deduplicated content. No expensive cross-organization calculations needed.
2. **Predictable performance**: Organization-scoped operations (queries, GC, backups) have bounded scope with no cross-organization dependencies.
3. **Security isolation**: Organizations cannot reference or access other organizations' storage objects. No information leakage through shared references.
4. **Simplified garbage collection**: When an organization deletes content, GC only needs to check references within that organization. No cross-organization coordination.
5. **Disaster recovery**: Organization backups and restores are self-contained. Restoring one organization doesn't depend on other organizations' content.
6. **Cells alignment**: Alignment with [Cells architecture](https://handbook.gitlab.com/handbook/engineering/architecture/design-documents/cells/) where organizations are the sharding boundary. No cross-cell dependencies.
7. **Independent scaling**: Each organization can scale storage independently based on their growth patterns.
8. **Significant storage savings**: Deduplication within organizations should still provides substantial savings.

### Negative

1. **Cross-organization duplication**: Popular content (e.g., Docker base image layers, public npm packages) will be stored multiple times across organizations on the same instance.
2. **Higher total instance storage**: For SaaS instances, total storage across all organizations will be higher than with instance-wide deduplication.

## Alternatives

### Alternative 1: Instance-Wide Deduplication

#### Approach

Deduplicate artifacts across all organizations on an instance. Identical content stored once regardless of which organization uploaded it.

#### Pros

- Maximum storage efficiency across the entire instance
- Lower overall storage costs for GitLab SaaS
- Fewer total physical objects to manage in object storage

#### Cons

- **No clear cost attribution**: When multiple organizations share content, calculating each organization's storage usage requires expensive algorithms (reference counting across all orgs, etc.)
- **Complex garbage collection**: Deleting content from one organization requires checking if any other organization still references it. This requires cross-organization queries and coordination.
- **Performance unpredictability**: Storage operations may have unbounded scope, touching multiple organizations. Query performance becomes unpredictable (e.g., cross-partition cascades on deletes).
- **Security concerns**: Shared storage references between organizations could leak information about what content other organizations are using. Timing attacks possible.
- **Difficult Cells alignment**: Cross-organization references conflict with Cells sharding by organizations. Would require cross-cell coordination for storage operations.
- **Complicated disaster recovery**: Restoring one organization may require restoring or coordinating with content from other organizations.
- **Unfair cost burden**: Organizations that upload popular content first effectively subsidize other organizations' storage.

#### Why Rejected

- Fundamentally incompatible with Cells architecture (organizations must be isolated sharding boundaries)
- Data shows limited benefits: [~95% of images not shared across namespaces](https://gitlab.com/groups/gitlab-org/-/epics/13120#note_1874046581)
- Current container registry's instance-wide approach has proven [operationally expensive](https://gitlab.com/gitlab-org/container-registry/-/issues/1242)
- Security concerns about cross-organization storage sharing

### Alternative 2: No Deduplication

#### Approach

Store each uploaded artifact independently without any deduplication, even within an organization.

#### Pros
- Simplest implementation with no deduplication logic
- No reference tracking required
- Simple cascade deletes
- Perfectly clear cost attribution
- No hash calculation overhead

#### Cons

- **Massive storage waste**: Large number of duplicated objects within organizations
- **Higher costs for customers**: Organizations pay for redundant storage of identical content multiple times

#### Why Rejected

- Unacceptable storage inefficiency for enterprise customers
- Missing competitive feature (table stakes for enterprise artifact registries)
- Fails to address known limitation: package registry's lack of deduplication

## Implementation Notes

1. Deduplication is implemented through content-addressable storage with SHA256 hashing (see [ADR-003](003_content_addressable_storage.md))
2. Organization-level scope enforces clear boundaries (see [ADR-001](001_organization_level_scope.md))
3. Reference tracking for garbage collection is scoped to individual organizations
4. Cost calculations are simple summations of organization-scoped deduplicated content

## References

- [ADR-001: Organization-Level Scope](001_organization_level_scope.md) - The entire registry operates at the organization level
- [ADR-003: Content-Addressable Storage](003_content_addressable_storage.md) - Storage approach enabling deduplication
- [Storage Inefficiency Analysis](https://gitlab.com/groups/gitlab-org/-/epics/13120#note_1874046581) - Data showing ~95% of images not shared across namespaces
- [Container Registry Deduplication Complexity](https://gitlab.com/gitlab-org/container-registry/-/issues/1242) - Operational challenges with instance-wide approach
- [Cells Design Document](https://handbook.gitlab.com/handbook/engineering/architecture/design-documents/cells/)
