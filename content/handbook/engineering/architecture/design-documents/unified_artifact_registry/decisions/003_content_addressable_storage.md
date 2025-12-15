---
title: "Unified Artifact Registry ADR 003: Content-Addressable Storage with Organization-Scoped Deduplication"
owning-stage: "~devops::package"
description: "Decision to use SHA256-based content-addressable storage with organization-level deduplication"
toc_hide: true
---

<!-- Design Documents often contain forward-looking statements -->
<!-- vale gitlab.FutureTense = NO -->

## Context

The Unified Artifact Registry needs a storage strategy that balances:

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

1. **Content-addressable storage (CAS) with organization-scoped deduplication** (chosen)
2. Instance-wide content-addressable storage
3. No deduplication (simple storage)

## Decision

**We will use content-addressable storage (CAS) with SHA256-based identification and organization-scoped deduplication.**

All artifacts are identified by their SHA256 content hash, enabling:

- Automatic deduplication within organizations (identical content stored once per organization) - see [ADR-002](002_organization_scoped_storage_deduplication.md)
- Immutable content paths (integrity verification via content hash)
- Efficient storage utilization within organizational boundaries
- Clear integrity verification through hash comparison

**Deduplication scope is limited to within individual organizations**, not instance-wide (see [ADR-002](002_organization_scoped_storage_deduplication.md)). This provides storage efficiency within each organization while maintaining clear boundaries for security, predictable performance, and cost attribution.

### Storage Path Strategy (Under Evaluation)

The storage hierarchy uses multi-level sharding to ensure efficient access patterns and organization-level isolation:

```plaintext
artifact_registry/
├── {org_hash[0..1]}/
│   └── {org_hash[2..3]}/
│       └── {org_hash[4..-1]}/
│           ├── objects/
│           │   └── {obj_key[0..1]}/
│           │       └── {obj_key[2..3]}/
│           │           └── {obj_key[4..-1]}
│           └── uploads/
│               └── {upload_id}/
```

Where:
- `org_hash`: SHA256 hash of the organization's ID (immutable identifier) for organization-level isolation
- `obj_key`: The content identifier (implementation options detailed below)
- `upload_id`: UUID for temporary upload sessions

While artifacts are identified by their SHA256 content hash for deduplication and integrity verification purposes, the physical storage path implementation for `obj_key` is still being evaluated. Two approaches are under consideration:

1. **Content hash-based paths**: Use the SHA256 hash directly as the object key (e.g., `{hash[0..1]}/{hash[2..3]}/{hash[4..-1]}`)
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

1. **Immutable content**: Content-addressable storage ensures artifacts cannot be modified in place. Once content is stored at a hash-based location, any modification would result in a different hash and thus a different storage location, preventing tampering

2. **Cryptographic integrity verification**: SHA256 hashes enable clients to verify artifact integrity by comparing computed hash with expected hash, detecting corruption or tampering during download

3. **Efficient upload optimization**: Before uploading, clients can check if content already exists by hash, skipping redundant uploads of identical content

4. **Simplified concurrent uploads**: Multiple concurrent uploads of identical content naturally converge to the same storage location without conflicts

5. **Content-based caching**: HTTP caching layers can use content hashes as cache keys, enabling efficient CDN and proxy caching strategies

### Negative

1. **Hash calculation overhead**: Every upload requires computing the SHA256 hash of the entire content before storage, adding CPU cost and latency

2. **Two-phase upload complexity**: Deduplication requires uploading to temporary location first, computing hash, checking for existing content, then moving/confirming, adding implementation complexity

3. **Database lookups required**: Each upload and download operation requires database queries to track content references and manage deduplication metadata

## Alternatives

To be filled once a decision is made on the path and two-phase strategies described above.

## References

- [ADR-001: Organization-Level Scope](001_organization_level_scope.md) - The entire registry operates at the organization level
- [ADR-002: Organization-Scoped Storage Deduplication](002_organization_scoped_storage_deduplication.md) - Detailed decision on deduplication scope (organization vs instance-wide)
- [Storage Inefficiency Analysis](https://gitlab.com/groups/gitlab-org/-/epics/13120#note_1874046581) - Shows ~95% of images are not shared across top-level namespaces
- [Container Registry Deduplication Complexity](https://gitlab.com/gitlab-org/container-registry/-/issues/1242)
- [Cells Design Document](https://handbook.gitlab.com/handbook/engineering/architecture/design-documents/cells/)
