---
title: "Unified Artifact Registry ADR 000: Top-Level Groups as Anchor Point"
owning-stage: "~devops::package"
description: "Decision to anchor the Unified Artifact Registry to top-level groups rather than Organizations"
toc_hide: true
---

<!-- Design Documents often contain forward-looking statements -->
<!-- vale gitlab.FutureTense = NO -->

## Context

The Unified Artifact Registry requires a GitLab entity to serve as its anchor point - the primary boundary for registry instances, storage, cost attribution, and access control. This foundational decision affects every other architectural choice in the system.

Two candidates exist:

1. **[Organizations](https://docs.gitlab.com/user/organization/)**: A new GitLab entity designed as the top-level container for groups and projects, intended to replace top-level groups as the primary organizational boundary
2. **Top-level groups**: The highest-level group entity currently available in GitLab, serving as the root of the group hierarchy

The original proposal targeted Organizations as the anchor point. Organizations align perfectly with the enterprise use case: a single entity representing an entire company or business unit, containing all their groups, projects, and now artifacts.

However, the Organizations feature faces timeline and stability constraints that conflict with the Unified Artifact Registry's delivery schedule.

### Organizations Timeline Assessment

After consultation with the [Organizations team](/handbook/engineering/infrastructure-platforms/tenant-scale/organizations/), we identified these constraints:

1. **Availability timeline**: Organizations are not expected to be available across all installation types (GitLab.com, Self-Managed, Dedicated) within the Unified Artifact Registry project timeline
2. **Stability uncertainty**: High uncertainty around Organizations introduces significant risk to forward compatibility
3. **Feature maturity**: Organizations remain under active development with evolving requirements and APIs

### Precedent

Other features initially designed for Organizations faced the same constraints and shifted to top-level groups:

- [Security Dashboard](https://docs.gitlab.com/user/application_security/security_dashboard/)
-  [Compliance Center](https://docs.gitlab.com/user/compliance/compliance_center/)
- [Value Stream Analytics](https://docs.gitlab.com/user/group/value_stream_analytics/)

These features successfully adopted GitLab's [recommendation for organizational visibility](https://docs.gitlab.com/user/group/#group-structure):

> "On GitLab Self-Managed, if you want to see an overview of your entire organization, you should create one top-level group... A top-level group offers insights in your entire organization through a complete Security Dashboard and Center, Vulnerability report, compliance center, and value stream analytics."

## Decision

**The Unified Artifact Registry will anchor to top-level groups, not Organizations.**

This means:

- All repositories, artifacts, lifecycle policies, and access controls belong to a top-level group
- Storage and cost attribution are calculated at the top-level group boundary
- Deduplication is scoped to the top-level group (see [ADR-002](002_top_level_group_scoped_storage_deduplication.md))
- Top-level groups serve as the isolation and sharding boundary

This decision applies to the MVP and likely v1.0 releases. We will evaluate migrating to Organizations once they become available and stable across all installation types.

## Consequences

### Positive

1. **Immediate availability**: Top-level groups are stable and available across all GitLab installation types (GitLab.com, Self-Managed, Dedicated)
2. **Reduced delivery risk**: No dependency on Organizations timeline or API stability
3. **Proven entity**: Top-level groups have years of production use at scale
4. **Precedent and guidance**: Other enterprise features use top-level groups successfully, providing user familiarity and existing documentation patterns
5. **Existing implementation alignment**: Virtual repositories are already developed and available (Beta) at the top-level group level, reducing implementation work

### Negative

1. **Setup complexity for multi top-level groups**: Customers with multiple top-level groups (Self-Managed and Dedicated) require additional setup and potentially a dedicated top-level group for artifact management
2. **Future migration burden**: Once Organizations become stable, migrating existing deployments from top-level groups to Organizations will require careful planning and execution
3. **Conceptual mismatch**: Top-level groups are hierarchical containers, while the artifact registry conceptually serves an entire organization (which may span multiple top-level groups)

### Neutral

1. **GitLab.com impact minimal**: Each GitLab.com tenant has a single top-level group, making this functionally equivalent to organization-level for SaaS customers

## Implications by Installation Type

### GitLab.com (SaaS)

Minimal impact. Each tenant has a single top-level group, making top-level group scoping functionally equivalent to organization-level scoping.

### Self-Managed and Dedicated

Customers with multiple top-level groups require additional setup:

**Recommendation**: Create a dedicated top-level group exclusively for artifact management.

**Rationale**:

1. Centralizes all artifact management in a single location
2. Facilitates future migration to Organizations (less restructuring needed)
3. Aligns with GitLab's existing recommendation for organizational visibility features
4. Prevents artifacts from being scattered across multiple top-level groups

**Enforcement**: We may require this dedicated top-level group structure as a prerequisite for the SKU to ensure clean future migration paths and operational simplicity.

## Future Migration Path

Once Organizations become available and stable across all installation types, we will evaluate migrating to organization-level scoping.

Two scenarios exist:

### Scenario 1: Migration Before GA

If Organizations stabilize before GA:

- Migrate architecture to Organizations before GA
- Minimal customer impact (early adopters only)
- Clean transition without supporting both entities long-term

### Scenario 2: Migration After GA

If Organizations stabilize after GA:

- **Option A**: Maintain the feature at both levels (top-level groups and Organizations)
  - Higher maintenance burden
  - Gradual customer migration
  - No breaking changes
- **Option B**: Participate in a wider breaking change across GitLab for features transitioning to organization-level
  - Coordinated transition with other affected features
  - Single migration event for customers
  - Requires cross-team planning
- **Option C**: Restrict to single top-level group per Organization
  - 1:1 mapping simplifies migration
  - Users not following the [single top-level group recommendation](#self-managed-and-dedicated) must consolidate first

**Note**: The decision on whether the feature will be available at top-level group level, organization level, or both has not been made and is out of scope for this ADR. This will be evaluated when Organizations become stable.

## Alternatives

### Alternative: Organizations

#### Approach

Wait for Organizations to become available and stable across all installation types before building the Unified Artifact Registry.

#### Why Deferred (Not Rejected)

Organizations remain the conceptually correct anchor point for enterprise artifact management. However:

- Timeline uncertainty conflicts with delivery commitments
- High forward compatibility risk with an evolving Organizations API
- Delays market entry and customer value delivery

This is **deferred, not rejected**. Once Organizations become stable, we will consider appropriate measures.

## Open Questions

1. **Single top-level group enforcement**: For [Self-Managed and Dedicated](#self-managed-and-dedicated) customers, should we recommend or enforce a single top-level group?
2. **Migration tooling scope**: If enforced, do we provide tooling to help customers consolidate from multiple top-level groups, or is this their responsibility?

## References

- [Organizations Development Documentation](https://docs.gitlab.com/ee/development/organization/)
- [Organizations Team Handbook](/handbook/engineering/infrastructure-platforms/tenant-scale/organizations/)
- [GitLab Group Structure Recommendation](https://docs.gitlab.com/user/group/#group-structure)
- [Cells Design Document](../../cells/)
- [ADR-001: Top-Level Group Scope](001_top_level_group_scope.md) - How scoping within top-level groups works
- [ADR-002: Top-Level Group-Scoped Storage Deduplication](002_top_level_group_scoped_storage_deduplication.md) - Deduplication boundary
- [ADR-004: High Level Database Organization](004_high_level_database_organization.md) - Database schema using `group_id`
