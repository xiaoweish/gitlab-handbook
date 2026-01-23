---
title: "Unified Artifact Registry ADR 003: Content-Addressable Storage"
owning-stage: "~devops::package"
description: "Decision to use content-addressable storage"
toc_hide: true
---

<!-- Design Documents often contain forward-looking statements -->
<!-- vale gitlab.FutureTense = NO -->

## Context

The Unified Artifact Registry must balance:

- **Deduplication efficiency**: Reducing redundant storage of identical content
- **Operational complexity**: Managing deduplication across different scopes
- **Cost attribution**: Clear tracking of storage costs per organization
- **Performance**: Fast artifact uploads and downloads
- **Integrity**: Verification that artifacts haven't been corrupted or tampered with

Artifact storage typically involves storing the same content multiple times:

- Multiple versions of packages with identical dependencies
- Base container layers shared across many images
- Binary files that haven't changed between versions

We evaluated three approaches for managing deduplication:

1. **Content-addressable storage (CAS)** (chosen)
2. Instance-wide content-addressable storage
3. No deduplication (simple storage)

## Decision

**We use content-addressable storage with SHA256-based identification and top-level group scoped deduplication.**

We identify all artifacts by their SHA256 content hash, enabling:

- Automatic deduplication within top-level groups (identical content stored once per top-level group) - see [ADR-002](002_top_level_group_scoped_storage_deduplication.md)
- Immutable content paths (integrity verification through content hash)
- Efficient storage utilization within top-level group boundaries
- Clear integrity verification through hash comparison

**Deduplication scope is limited to within individual top-level groups**, not instance-wide (see [ADR-002](002_top_level_group_scoped_storage_deduplication.md)). This provides storage efficiency within each top-level group while maintaining clear boundaries for security, predictable performance, and cost attribution.

### Storage Path Strategy (Under Evaluation)

The storage hierarchy uses multi-level sharding to ensure efficient access patterns and top-level group isolation:

```plaintext
artifact_registry/
├── {registry_hash[0..1]}/
│   └── {registry_hash[2..3]}/
│       └── {registry_hash[4..-1]}/
│           ├── objects/
│           │   └── {obj_key[0..1]}/
│           │       └── {obj_key[2..3]}/
│           │           └── {obj_key[4..-1]}
│           └── uploads/
│               └── {upload_id}/
```

Where:

- `registry_hash`: SHA256 hash of the Registry ID (see [ADR-004](004_high_level_database_organization.md)) for registry isolation. Using the Registry ID rather than the top-level group ID ensures object storage paths remain stable if the feature's anchor point changes (for example, from top-level groups to Organizations)
- `obj_key`: The content identifier (implementation options detailed below)
- `upload_id`: UUID for temporary upload sessions

While artifacts are identified by their SHA256 content hash for deduplication and integrity verification purposes, the physical storage path implementation for `obj_key` is still being evaluated. Two approaches are under consideration:

1. **Content hash-based paths**: Use the SHA256 hash directly as the object key (for example, `{hash[0..1]}/{hash[2..3]}/{hash[4..-1]}`)
   - **Pros**: Direct mapping between content identity and storage location, simpler debugging
   - **Cons**: Potential information disclosure (hash enumeration), less flexibility for future storage optimizations

2. **Random identifier-based paths**: Use a randomly generated UUID or similar identifier as the object key, with content hash stored in database metadata
   - **Pros**: No information disclosure, flexibility for storage reorganization, better security isolation
   - **Cons**: Additional indirection layer, requires database lookup to map content hash to storage path

### Two-Phase Upload Strategy (Under Evaluation)

To maintain deduplication, uploads require a two-phase approach. Two implementation options are being evaluated:

1. **Move-based approach** (container registry pattern): Content is first uploaded to `uploads/{upload_id}`, then moved to `objects/{obj_key}` after hash calculation and deduplication check
2. **Confirm-in-place approach** (CI artifacts pattern): Content is uploaded with a temporary identifier, then confirmed in place using Redis tracking after deduplication check

The decision on storage path strategy and upload approach will be made during detailed implementation planning based on security considerations, performance characteristics, and operational requirements.

## Consequences

### Positive

1. **Immutable content**: Content-addressable storage keeps artifacts immutable. Once we store content at a hash-based location, any modification produces a different hash and thus a different storage location, preventing tampering

2. **Cryptographic integrity verification**: SHA256 hashes let clients verify artifact integrity by comparing computed hash with expected hash, detecting corruption or tampering during download

3. **Efficient upload optimization**: Before uploading, clients check if content already exists by hash, skipping redundant uploads of identical content

4. **Simplified concurrent uploads**: Multiple concurrent uploads of identical content naturally converge to the same storage location without conflicts

5. **Content-based caching**: HTTP caching layers use content hashes as cache keys, enabling efficient CDN and proxy caching strategies

### Negative

1. **Hash calculation overhead**: Every upload computes the SHA256 hash of the entire content before storage, adding CPU cost and latency

2. **Two-phase upload complexity**: Deduplication uploads to temporary location first, computes hash, checks for existing content, then moves/confirms, adding implementation complexity

3. **Database lookups required**: Each upload and download operation queries the database to track content references and manage deduplication metadata

## Alternatives

To be filled once a decision is made on the path and two-phase strategies described above.

## Open Questions

1. **Storage path strategy**: Use content hash directly as object key, or use random identifiers with hash stored in database metadata?
2. **Two-phase upload strategy**: Use move-based approach (container registry pattern) or confirm-in-place approach (CI artifacts pattern)?

## References

- [ADR-001: Top-Level Group Scope](001_top_level_group_scope.md) - The entire registry operates at the top-level group
- [ADR-002: Top-Level Group-Scoped Storage Deduplication](002_top_level_group_scoped_storage_deduplication.md) - Detailed decision on deduplication scope (top-level group vs instance-wide)
- [ADR-004: High Level Database Organization](004_high_level_database_organization.md) - Registry root table and database schema
- [Storage Inefficiency Analysis](https://gitlab.com/groups/gitlab-org/-/epics/13120#note_1874046581) - Shows ~95% of images are not shared across top-level namespaces
- [Container Registry Deduplication Complexity](https://gitlab.com/gitlab-org/container-registry/-/issues/1242)
- [Cells Design Document](../../cells/)
