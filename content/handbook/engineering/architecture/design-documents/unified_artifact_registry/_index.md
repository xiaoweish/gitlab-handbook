---
title: "Unified Artifact Registry"
status: proposed
creation-date: "2025-12-15"
authors: [ "@jdrpereira", "@10io" ]
coaches: []
dris: [ "@trizzi", "@crystalpoole" ]
owning-stage: "~devops::package"
participating-stages: []
toc_hide: true
---

<!--
Before you start:

- Copy this file to a sub-directory and call it `_index.md` for it to appear in
  the design documents list.
- Remove comment blocks for sections you've filled in.
  When your document ready for review, all of these comment blocks should be
  removed.

To get started with a document you can use this template to inform you about
what you may want to document in it at the beginning. This content will change
/ evolve as you move forward with the proposal.  You are not constrained by the
content in this template. If you have a good idea about what should be in your
document, you can ignore the template, but if you don't know yet what should
be in it, this template might be handy.

- **Fill out this file as best you can.** At minimum, you should fill in the
  "Summary", and "Motivation" sections.  These can be brief and may be a copy
  of issue or epic descriptions if the initiative is already on Product's
  roadmap.
- **Create a MR for this document.** Assign it to an Architecture Evolution
  Coach (i.e. a Principal+ engineer).
- **Merge early and iterate.** Avoid getting hung up on specific details and
  instead aim to get the goals of the document clarified and merged quickly.
  The best way to do this is to just start with the high-level sections and fill
  out details incrementally in subsequent MRs.

Just because a document is merged does not mean it is complete or approved.
Any document is a working document and subject to change at any time.

When editing documents, aim for tightly-scoped, single-topic MRs to keep
discussions focused. If you disagree with what is already in a document, open a
new MR with suggested changes.

If there are new details that belong in the document, edit the document. Once
a feature has become "implemented", major changes should get new blueprints.

The canonical place for the latest set of instructions (and the likely source
of this file) is
[content/handbook/engineering/architecture/design-documents/_template.md](https://gitlab.com/gitlab-com/content-sites/handbook/-/blob/main/content/handbook/engineering/architecture/design-documents/_template.md).

Document statuses you can use:

- "proposed"
- "accepted"
- "ongoing"
- "implemented"
- "postponed"
- "rejected"

-->

<!-- Design Documents often contain forward-looking statements -->
<!-- vale gitlab.FutureTense = NO -->

<!-- This renders the design document header on the detail page, so don't remove it-->
{{< engineering/design-document-header >}}

<!--
Don't add a h1 headline. It'll be added automatically from the title front matter attribute.

For long pages, consider creating a table of contents.
-->

## Summary

<!--
This section is very important, because very often it is the only section that
will be read by team members. We sometimes call it an "Executive summary",
because executives usually don't have time to read entire documents like this.
Focus on writing this section in a way that anyone can understand what it says,
the audience here is everyone: executives, product managers, engineers, wider
community members.

A good summary is probably at least a paragraph in length.
-->

The Unified Artifact Registry is a **new SKU** for GitLab that provides enterprises with centralized artifact management. This new product offering enables GitLab to compete directly with standalone tools like JFrog Artifactory and Sonatype Nexus.

Unlike GitLab's current fragmented approach with project-level package and container registries, the Unified Artifact Registry provides enterprises with centralized control, visibility, and management of all artifacts (containers, packages, ML models, etc.).

As a new SKU, the Unified Artifact Registry targets large enterprises (1,000+ users) who currently rely on external tools and need tool consolidation, cost optimization, and centralized governance. The registry will offer:

- **Top-level group artifact management** with a unified control plane
- **Virtual repositories** that aggregate multiple upstream sources (public registries, cloud providers, legacy tools)
- **AI-powered configuration assistance** and cost optimization
- **Migration tooling** to onboard from other providers and existing GitLab package and container registries
- **Content-addressable storage** with top-level group deduplication
- **Multi-format support** starting with Docker, Maven, and npm

Rather than enhancing existing registries, we are building a new registry from the ground up that is free from backward compatibility constraints and can implement modern, event-driven architecture from the start.

This initiative began with an [internal proposal](https://gitlab.com/gitlab-org/gitlab/-/issues/568349) and evolved into an [extended specification document](https://gitlab.com/gitlab-org/ci-cd/package-stage/unified-artifact-management/-/blob/main/blueprint.md) (internal, work in progress) containing comprehensive design and implementation details including user journeys, detailed capabilities, database schemas, and a phased implementation roadmap. This architecture blueprint provides the high-level design and architectural decisions that are SAFE for public disclosure, while the extended internal document contains additional strategic details not suitable for public sharing.

## Glossary

- **Top-Level Group**: The highest-level group entity in GitLab, serving as the primary isolation and sharding boundary. Top-level groups contain workspaces, repositories, and all artifacts. Each top-level group has independent storage, cost attribution, and deduplication scope.
- **Workspace**: A logical grouping of repositories within a top-level group that organizes artifacts by team, security domain, or product line. Workspaces enable organizational structure mapping and workspace-scoped access controls. (Post-MVP feature). The term "workspace" is subject to UX validation to avoid confusion with the workspaces feature in remote development environments.
- **Repository**: A typed container for artifacts of a specific format (Docker, Maven, npm, etc.). Repositories are either Local (stores the top-level group's own artifacts) or Virtual (aggregates upstream sources).
- **Local Repository**: A repository that stores artifacts published by the top-level group. Content-addressable storage persists artifacts; top-level group lifecycle policies manage them.
- **Virtual Repository**: A proxy/aggregation layer that caches artifacts from multiple upstream sources (public registries, cloud providers, legacy tools). Virtual repositories provide unified access to both local and remote artifacts.
- **Content-Addressable Storage (CAS)**: A storage approach where artifacts use their SHA256 hash as both identifier and storage key. This enables automatic deduplication, immutable storage paths, and integrity verification.
- **Artifact**: A versioned software package (Docker image, Maven package, npm module, etc.) stored in the registry. Artifacts consist of metadata and one or more blobs/files.
- **Blob**: The raw content of an artifact (container layers, package files, etc.). Content-addressable storage stores and deduplicates blobs within each top-level group.
- **Upstream Source**: An external artifact registry providing cached content to virtual repositories. Examples include Maven Central, npmjs.com, Docker Hub, AWS ECR, JFrog Artifactory, or other GitLab repositories.
- **Deduplication**: The automatic elimination of duplicate storage within a top-level group. When identical content (same SHA256 hash) is uploaded multiple times, only one copy is stored, optimizing object storage usage and cost.
- **OCI (Open Container Initiative)**: An open governance structure for creating industry standards around container formats and runtimes. OCI defines specifications for container images and distribution that extend beyond Docker's original format.
- **MVP (Minimum Viable Product)**: The first release phase (Phase 1) covering ~30% of enterprise use cases with core artifact storage, virtual repositories, and basic lifecycle management. Establishes the foundation for customer adoption.
- **GA (General Availability)**: The milestone when the Unified Artifact Registry reaches production-ready status for all customers across all installation types (GitLab.com, Self-Managed, Dedicated).
- **SKU (Stock Keeping Unit)**: A distinct product offering. The Unified Artifact Registry is a new premium SKU for GitLab, separate from the existing free-tier package and container registries.
- **RBAC (Role-Based Access Control)**: An access control model where permissions are assigned based on roles (guest, reporter, developer, maintainer, owner) at the top-level group, workspace, or repository level.

## Motivation

<!--
This section is for explicitly listing the motivation, goals and non-goals of
this document. Describe why the change is important, all the opportunities,
and the benefits to users.

The motivation section can optionally provide links to issues that demonstrate
interest in a document within the wider GitLab community. Links to
documentation for competing products and services is also encouraged in cases
where they demonstrate clear gaps in the functionality GitLab provides.

For concrete proposals we recommend laying out goals and non-goals explicitly,
but this section may be framed in terms of problem statements, challenges, or
opportunities. The latter may be a more suitable framework in cases where the
problem is not well-defined or design details not yet established.
-->

GitLab's current artifact management is fragmented and project-centric, with fundamental architectural constraints:

- **Project-level coupling**: All artifacts (container images, packages) are tightly bound to individual projects, creating a 1:N management burden where N can be hundreds or thousands of projects in large corporations
- **No centralized visibility**: Customers cannot see or manage their entire artifact landscape across hundreds or thousands of projects. Basic questions like "What artifacts do we have?", "What's our total storage cost?" or "In which project is this artifact used?" are difficult to answer efficiently
- **Separate implementations**: Package registry (Rails) and container registry (Go, forked from Docker Distribution) are completely separate applications built incrementally over 6+ years with different architectures, preventing unified experiences
- **Repetitive configuration overhead**: Security policies, lifecycle rules, and access controls must be configured per-project, creating enormous operational overhead with limited inheritance or centralization mechanisms
- **Event data silos**: Critical usage and security events are scattered across services with no centralized harvesting mechanism, preventing intelligent insights or automation. Security features like container scanning are reactive (acting after changes) rather than proactive (acting during or before changes)
- **Storage inefficiencies**: Package registry lacks deduplication (potentially redundant storage costs), while container registry's instance-wide deduplication creates operational complexity with expensive cross-partition operations
- **Development velocity disparities**: Container registry's development velocity is constrained by limited access to Rails monolith tooling and automation (database migrations, feature flags, automated releases), making features slower to deliver despite comparable complexity (see [ADR-007](decisions/007_implementation_architecture.md))
- **Limited enterprise features**: No support for virtual repositories, limited upstream proxying, or migration path from enterprise tools like JFrog/Nexus

**Target Market:**

Enterprise organizations that currently use competing offers and want to:

- **Consolidate tools** into GitLab to reduce costs and complexity
- **Centralize management** of their artifact landscape
- **Optimize costs** with visibility and AI-powered recommendations
- **Migrate seamlessly** from legacy tools

**Strategic Alignment:**

This initiative aligns with GitLab's strategic objectives and represents an optimal convergence of timing and opportunity:

**Why Now:**

- **Team expertise**: The Package stage has 6+ years of experience operating package and container registries, providing deep understanding of what works, what doesn't, and what customers actually need versus what we thought they needed
- **Technology maturity**: Modern storage systems, event streaming platforms, and AI/ML capabilities now exist that weren't available when our current registries were designed
- **Clean break advantage**: Starting fresh without automated migration right out of the gate gives us velocity and architectural freedom to build the right architecture for today's requirements rather than yesterday's constraints
- **Market opportunity**: While most competitors focus on traditional artifact management, we can leapfrog with an AI-native, top-level scoped solution

**Alignment:**

- **AI Integration**: Event-rich foundation from day one enables AI-powered configuration assistance, cost optimization, and predictive capabilities outlined in the [AI-Enhanced Artifact Management vision](https://unified-artifact-management-965acd.gitlab.io/)
- **Enterprise Positioning**: Directly competes with JFrog and Nexus in the enterprise artifact management market
- **Platform Consolidation**: Eliminates the need for external artifact management tools

### Goals

<!--
List the specific goals / opportunities of the document.

- What is it trying to achieve?
- How will we know that this has succeeded?
- What are other less tangible opportunities here?
-->

1. **Provide top-level group artifact management** that eliminates project-level fragmentation and enables centralized control
2. **Enable seamless migration** from JFrog Artifactory and Sonatype Nexus with tooling, validation, and safety controls
3. **Deliver AI-powered optimization** including configuration assistance, cost recommendations, and predictive insights
4. **Support virtual repositories** that aggregate upstream sources (public registries, cloud providers, legacy tools) with caching
5. **Reduce platform engineering effort** through automation, templates, and AI assistance
6. **Achieve cost savings** through deduplication, lifecycle policies, and optimization recommendations
7. **Better align with Cells architecture** using top-level groups as the primary isolation and sharding boundary
8. **Support multi-format artifacts** including containers (Docker, OCI), packages (Maven, npm), and future formats

### Non-Goals

<!--
Listing non-goals helps to focus discussion and make progress. This section is
optional.

- What is out of scope for this document?
-->

1. **Enhancing existing registries**: This is a new registry SKU, not an evolution of current package/container registries. The existing package and container registries will continue to exist in parallel with no current plans for sunset. The Free tier will continue to use the current container registry and package registry tools, while the Unified Artifact Registry will be available as a premium feature for paid tiers. Building new avoids the risk of disrupting tier 0 tools (mission-critical production systems) that enterprise customers depend on daily, while also eliminating backward compatibility constraints that would slow development and prevent optimal design decisions
2. **Supporting nested group artifact management**: Top-level groups are the isolation boundary, not nested subgroups
3. **Providing instance-wide deduplication**: Deduplication is scoped to top-level groups for clear cost attribution
4. **Supporting all artifact formats in MVP**: Starting with Docker, Maven, npm (additional formats in v1.0 and beyond)

## Proposal

<!--
This is where we get down to the specifics of what the proposal actually is,
but keep it simple!  This should have enough detail that reviewers can
understand exactly what you're proposing, but should not include things like
API designs or implementation. The "Design Details" section below is for the
real nitty-gritty.

You might want to consider including the pros and cons of the proposed solution so that they can be
compared with the pros and cons of alternatives.
-->

## Design and implementation details

<!--
This section should contain enough information that the specifics of your
change are understandable. This may include API specs (though not always
required) or even code snippets. If there's any ambiguity about HOW your
proposal will be implemented, this is the place to discuss them.

If you are not sure how many implementation details you should include in the
document, the rule of thumb here is to provide enough context for people to
understand the proposal. As you move forward with the implementation, you may
need to add more implementation details to the document, as those may become
valuable context for important technical decisions made along the way. A
document is also a register of such technical decisions. If a technical
decision requires additional context before it can be made, you probably should
document this context in a document. If it is a small technical decision that
can be made in a merge request by an author and a maintainer, you probably do
not need to document it here. The impact a technical decision will have is
another helpful information - if a technical decision is very impactful,
documenting it, along with associated implementation details, is advisable.

If it's helpful to include workflow diagrams or any other related images.
Diagrams authored in GitLab flavored markdown are preferred. In cases where
that is not feasible, images should be placed under `images/` in the same
directory as the `index.md` for the proposal.
-->

### Architecture Overview

TODO: To be completed based on ADR decisions (architecture diagram, etc.)

### Scalability Requirements

TODO: Document expected usage patterns and performance targets based on current GitLab.com package and container registry metrics.

#### Expected Workload

- API requests per second (with read/write ratio)
- Database queries per second (and read/write ratio)
- Peak vs average load characteristics

#### Expected Scale and Performance

- API latency targets (p50, p95, p99)
- Database query performance requirements
- Concurrent upload/download capacity
- Storage scaling projections (1 year, 3 year, 5 year)

#### Expected Enterprise Scale

- Repositories per top-level group
- Artifacts per repository
- Total storage per top-level group (typical and maximum)
- Concurrent users per top-level group

### Phased Implementation

The implementation follows a three-phase approach prioritized to enable customer adoption while building toward GitLab's differentiation capabilities.

#### MVP (Phase 1)

**Goal**: Table stakes for customer adoption, covering ~30% of enterprise use cases with top-level group management.

**Artifact Storage & Management:**

- Multi-format support (Docker, Maven, npm)
- Content-addressable storage with top-level group deduplication
- Metadata management
- Basic artifact operations (upload, download, delete, tag)
- Version management
- GitLab CI metadata capture (platform captures pipeline, commit, and job context in artifact metadata)

**Repository Management:**

- Repository types (local/virtual)
- Typed repositories per format
- Top-level group repositories (no workspaces)
- Repository configuration

**Virtual Repositories:**

- Public upstream proxying (Maven Central, npmjs.com, Docker Hub)
- Private upstream proxying with credentials management
- Multiple upstreams support where public and private upstreams can be mixed in a priority based list
- Shareable upstream configurations
- Connection testing and health monitoring
- Basic cache management with TTL

**Access Control:**

- Top-level group RBAC
- Authentication methods (personal access tokens, deploy tokens, CI/CD job tokens)
- Visibility controls (public, internal, private)

**Lifecycle Management:**

- Automated retention policies (basic)
- Expiration management
- Soft deletion with restoration capability
- Version cleanup
- Quarantine management

**Analytics & Observability:**

- Top-level group dashboard with unified visibility
- Download tracking
- Storage usage and trends
- Basic audit logging

**Integration:**

- RESTful API
- GraphQL API
- Native client support (Maven, npm, Docker)
- CI/CD integration/metadata

**Success Criteria for MVP:**

- Customers can publish and retrieve Docker, Maven, and npm artifacts through top-level group repositories
- Virtual repositories successfully proxy and cache artifacts from public upstream sources
- Top-level group administrators can configure lifecycle policies that apply across all repositories
- API performance meets or exceeds existing package/container registry benchmarks
- GitLab CI/CD pipelines can seamlessly publish artifacts with embedded metadata
- Early adopter customers validate the platform with production workloads

#### v1.0 and Beyond

**v1.0 Goal**: Expand format support and introduce advanced features to reach ~60% of enterprise use cases.

Key capabilities planned for v1.0 include:

- Additional artifact formats (PyPI, NuGet, RubyGems, Go modules)
- Workspace support for organizational structure mapping
- Enhanced virtual repository features (cloud provider integration, multi-upstream aggregation)
- Advanced lifecycle policies with pattern matching and usage-based rules
- Enhanced analytics and cost attribution

**Success Criteria for v1.0:**

- Support for 7+ artifact formats with consistent management experience
- Workspace-based organization enables large enterprises to map their team structure
- Customers successfully migrate from JFrog/Nexus using automated tooling
- AI-powered recommendations reduce configuration time by measurable percentage

For comprehensive capability prioritization including v1.0 (Phase 2) and Future (Phase 3+) features, see the [Capability Prioritization Matrix](https://gitlab.com/gitlab-org/ci-cd/package-stage/unified-artifact-management/-/blob/main/blueprint.md#capability-prioritization-matrix) in the extended blueprint (internal).

### Migration Strategy

The migration approach prioritizes service stability and user adoption before introducing migration capabilities.

#### MVP Approach: Organic Migration

The MVP **will not include migration tools**. Instead, the registry will stabilize and prove its value proposition, incentivizing users to adopt it organically for new workflows. This approach:

- Allows the service to mature and establish reliability
- Enables early adopters to validate the platform with new projects
- Reduces risk by avoiding premature migration tooling complexity
- Provides time to gather user feedback and refine migration requirements

Users can manually publish artifacts to the new registry using native package manager clients (npm, Maven, Docker) during this phase. Virtual repositories can also facilitate gradual adoption by proxying upstream sources while content is progressively migrated.

#### Post-MVP: Migration Tools

After service stabilization, migration capabilities will be introduced to accelerate adoption:

**From External Providers:**

- Bulk import from specific competitors
- Metadata extraction and preservation
- Dry-run validation before actual migration
- Progress tracking and error reporting
- Rollback capabilities
- Checksum verification and metadata completeness validation
- Dependency resolution validation and pre-flight compatibility checks
- Transitive dependencies support

**From GitLab Package and Container Registries:**

- Migration tooling to move artifacts from existing GitLab project-level registries to the unified registry
- Seamless transition path for GitLab customers

For detailed migration capability timeline and prioritization, see the [Capability Prioritization Matrix](https://gitlab.com/gitlab-org/ci-cd/package-stage/unified-artifact-management/-/blob/main/blueprint.md#capability-prioritization-matrix) in the extended blueprint.

## Alternative Solutions

<!--
It might be a good idea to include a list of alternative solutions or paths considered, although it is not required. Include pros and cons for
each alternative solution/path.

"Do nothing" and its pros and cons could be included in the list too.
-->

## Links

- **Direction**: [Package Stage Direction](https://about.gitlab.com/direction/package/)
- **Top-level Epic**: [Unified Artifact Registry](https://gitlab.com/groups/gitlab-org/-/epics/19844)
- **Original Proposal**: [Internal Proposal Issue](https://gitlab.com/gitlab-org/gitlab/-/issues/568349)
- **Extended Blueprint**: [Detailed Specification](https://gitlab.com/gitlab-org/ci-cd/package-stage/unified-artifact-management/-/blob/main/blueprint.md) (internal, includes strategic alignment, market analysis, detailed use cases, and comprehensive capability prioritization)
- **AI Vision**: [AI-Enhanced Artifact Management](https://unified-artifact-management-965acd.gitlab.io/)

## Decisions

Key architectural decisions are documented as Architecture Decision Records (ADRs):

0. [ADR-000: Top-Level Groups as Anchor Point](decisions/000_top_level_groups_as_anchor_point.md) - Why the registry anchors to top-level groups instead of Organizations
1. [ADR-001: Top-Level Group Scope](decisions/001_top_level_group_scope.md) - The entire registry operates at the top-level group
2. [ADR-002: Top-Level Group-Scoped Storage Deduplication](decisions/002_top_level_group_scoped_storage_deduplication.md) - Deduplication scoped to top-level groups rather than instance-wide
3. [ADR-003: Content-Addressable Storage](decisions/003_content_addressable_storage.md) - SHA256-based identification for deduplication and integrity verification
4. [ADR-004: High level database organization](decisions/004_high_level_database_organization.md) - Data tables organization for the registry
5. [ADR-005: System Requirements and Technology Stack](decisions/005_system_requirements_and_technology_stack.md) - Infrastructure components and performance/scale requirements
6. [ADR-006: High level API organization](decisions/006_high_level_api_organization.md) - API endpoints organization for the registry
7. [ADR-007: Implementation Architecture](decisions/007_implementation_architecture.md) - Rails monolith vs satellite service decision
