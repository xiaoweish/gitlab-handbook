---
title: "Unified Artifact Registry ADR 002: Top-Level Group-Scoped Storage Deduplication"
owning-stage: "~devops::package"
description: "Decision to scope storage deduplication to individual top-level groups rather than instance-wide"
toc_hide: true
---

<!-- Design Documents often contain forward-looking statements -->
<!-- vale gitlab.FutureTense = NO -->

## Context

Content-addressable storage (see [ADR-003](003_content_addressable_storage.md)) deduplicates identical content. We must choose the deduplication boundary: instance-wide, top-level group, or repository.

This choice affects:

- **Cost attribution**: How easily we calculate and bill storage per top-level group
- **Performance**: Garbage collection and query complexity
- **Security**: Whether shared blobs leak information across boundaries
- **Operations**: Disaster recovery, backups, and cross-boundary coordination

### Current State

The container registry uses instance-wide deduplication and suffers [operational problems](https://gitlab.com/gitlab-org/container-registry/-/issues/1242):

- Cross-partition queries for cost calculations
- Garbage collection blocked by cross-namespace dependencies
- Storage costs difficult to attribute to specific organizations

The Package registry has no deduplication.

### Analysis

We evaluated three boundaries: instance-wide, top-level group, and repository.

**Container Registry** ([analysis](https://gitlab.com/gitlab-com/content-sites/handbook/-/merge_requests/17524#note_3023542021)):

| Deduplication scope | Total storage | Overhead vs instance-wide |
| ------------------- | ------------- | ------------------------- |
| Instance-wide | 13 PB | baseline |
| Top-level group | 13.5 PB | +4% (+530 TB) |
| Repository | ~17 PB | +36% (~4 PB) |

At least ~95% of blobs appear in exactly one top-level group. Only ~5% span multiple groups. Top-level group deduplication adds only 4% storage overhead compared to instance-wide, while repository-level loses significant benefit (+36%).

**Maven Package Registry** ([analysis](https://gitlab.com/gitlab-com/content-sites/handbook/-/merge_requests/17524#note_3023014429)):

| Deduplication scope | Storage savings (deduplication benefit) |
| ------------------- | --------------------------------------- |
| Instance-wide | 3.68% |
| Top-level group | 3.62% |
| Repository | 2.11% |

Top-level group deduplication captures nearly the same benefit as instance-wide (3.62% vs 3.68%). The difference is only 0.06 percentage points. Repository-level loses almost half the benefit (2.11% vs 3.68%).

**Maven Virtual Registry** ([analysis](https://gitlab.com/gitlab-com/content-sites/handbook/-/merge_requests/17524#note_3027109326)):

| Metric | Value |
| ------ | ----- |
| Cache entries analyzed | 161,832 |
| Cache storage | ~44 GB |
| Duplicated with Package Registry (same group) | ~8-9% |

~92% of Virtual Registry cache entries are external dependencies not found in the same group's Package Registry. This confirms Virtual Registries primarily cache upstream content rather than content already stored locally. The Maven Virtual Registry is in beta with limited adoption, so these figures have lower confidence.

**Conclusion**: Top-level group scope captures nearly all deduplication benefit (96%+ for containers, 98%+ for Maven) while avoiding cross-group complexity. The small additional storage overhead is an acceptable tradeoff for simpler operations, clearer cost attribution, and security isolation.

## Decision

**Scope deduplication to individual top-level groups.**

Identical content (same SHA256 hash) within a top-level group stores once. Identical content across different top-level groups stores separately in each.

This applies to all artifact types (Docker images, Maven packages, npm modules) and all content (container layers, package files, binary blobs).

## Consequences

### Positive

1. **Clear cost attribution**: Sum blob sizes per top-level group. No cross-group calculations.
2. **Fair customer billing**: Customers pay once per unique blob.
3. **Predictable performance**: Operations (queries, GC, backups) stay within one top-level group. No cross-group dependencies.
4. **Security isolation**: Top-level groups cannot reference other groups' blobs. No information leakage.
5. **Simpler garbage collection**: GC checks references within one group only. No cross-group coordination.
6. **Self-contained disaster recovery**: Restore one group without touching others.
7. **Independent scaling**: Each top-level group scales storage independently.

### Negative

1. **Cross-group duplication**: Popular content (base images, public packages) stores separately in each top-level group.
2. **Higher total instance storage**: Top-level group scope adds ~4% overhead vs instance-wide. This does *not* translate to an extra net expense as storage is billed to customers.
3. **Broader scope than repository-level**: Storage usage must track deduplicated blobs across repositories. GC must operate across all repositories, handling concurrent operations on shared blobs.

## Alternatives

### Alternative 1: Instance-Wide Deduplication

Store identical content once per instance-wide scope, regardless of which top-level group uploads it.

**Pros:**

- Minimum overall storage cost
- Fewer physical objects in object storage

**Cons:**

- **Cost attribution requires cross-group algorithms**: Reference counting across all groups to calculate each group's usage
- **GC requires cross-group coordination**: Deleting content forces checking all groups for remaining references
- **Unbounded query scope**: Operations may cascade across partitions unpredictably
- **Information leakage risk**: Shared references reveal what content other groups use
- **Disaster recovery couples groups**: Restoring one group may require content from others
- **First uploader subsidizes others**: Groups uploading popular content first pay for everyone

**Why rejected:**

- Analysis shows only low single-digit savings over top-level group scope (container ~4%; Maven is much smaller)
- Container registry's instance-wide approach proved [operationally expensive](https://gitlab.com/gitlab-org/container-registry/-/issues/1242)
- Security risk from cross-group blob sharing

### Alternative 2: Repository-Scoped Deduplication

Deduplicate only within a single repository.

**Pros:**

- Strongest isolation (no cross-repository references)
- Simplest GC and cost attribution

**Cons:**

- **~36% storage increase** over top-level group scope
- **Unfair customer billing**: Customers charged multiple times for identical content across repositories

**Why rejected:**

- Analysis shows substantial savings loss at repository scope
- Billing customers repeatedly for the same blob is likely unacceptable
- Top-level group scope provides better cost-benefit balance

## Implementation Notes

1. Content-addressable storage with SHA256 hashing (see [ADR-003](003_content_addressable_storage.md))
2. Top-level group boundaries enforced per [ADR-001](001_top_level_group_scope.md)
3. Reference tracking scoped to individual top-level groups
4. Cost calculation: sum blob sizes per top-level group

## References

- [Container Registry Deduplication Analysis](https://gitlab.com/gitlab-com/content-sites/handbook/-/merge_requests/17524#note_3023542021)
- [Maven Package Registry Deduplication Analysis](https://gitlab.com/gitlab-com/content-sites/handbook/-/merge_requests/17524#note_3023014429)
- [Maven Virtual Registry Cache Analysis](https://gitlab.com/gitlab-com/content-sites/handbook/-/merge_requests/17524#note_3027109326)
- [ADR-001: Top-Level Group Scope](001_top_level_group_scope.md)
- [ADR-003: Content-Addressable Storage](003_content_addressable_storage.md)
- [Container Registry Deduplication Complexity](https://gitlab.com/gitlab-org/container-registry/-/issues/1242)
