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

<!-- Design Documents often contain forward-looking statements -->
<!-- vale gitlab.FutureTense = NO -->

<!-- This renders the design document header on the detail page, so don't remove it-->
{{< engineering/design-document-header >}}

## Summary

The Unified Artifact Registry is a **new SKU** for GitLab that provides enterprise organizations with a centralized, organization-level artifact registry. This new product offering enables GitLab to compete directly with standalone tools like JFrog Artifactory and Sonatype Nexus.

Unlike GitLab's current fragmented approach with project-level package and container registries, the Unified Artifact Registry provides enterprises with centralized control, visibility, and management of all artifacts (containers, packages, ML models, etc.) across their organization.

As a new SKU, the Unified Artifact Registry targets large enterprises (1,000+ users) who currently rely on external tools and need tool consolidation, cost optimization, and centralized governance. The registry will offer:

- **Organization-level artifact management** with a unified control plane
- **Virtual repositories** that aggregate multiple upstream sources (public registries, cloud providers, legacy tools)
- **AI-powered configuration assistance** and cost optimization
- **Migration tooling** to onboard from other providers and existing GitLab package and container registries
- **Content-addressable storage** with organization-level deduplication
- **Multi-format support** starting with Docker, Maven, and npm

The architecture aligns with GitLab's Cells strategy, using organizations as the primary sharding and isolation boundary. Rather than enhancing existing registries, we are building a new registry from the ground up that is free from backward compatibility constraints and can implement modern, event-driven architecture from the start.

This initiative began with an [internal proposal](https://gitlab.com/gitlab-org/gitlab/-/issues/568349) and evolved into an [extended specification document](https://gitlab.com/gitlab-org/ci-cd/package-stage/unified-artifact-management/-/blob/main/blueprint.md) (internal, work in progress) containing comprehensive design and implementation details including user journeys, detailed capabilities, database schemas, and a phased implementation roadmap. This architecture blueprint provides the high-level design and architectural decisions that are SAFE for public disclosure, while the extended internal document contains additional strategic details not suitable for public sharing.

## Glossary

- **Organization**: The top-level entity in GitLab that serves as the primary isolation and sharding boundary. Organizations contain workspaces, repositories, and all artifacts. Each organization has independent storage, cost attribution, and deduplication scope.
- **Workspace**: A logical grouping of repositories within an organization, used to organize artifacts by team, security domain, or product line. Workspaces enable organizational structure mapping and workspace-scoped access controls. (Post-MVP feature)
- **Repository**: A typed container for artifacts of a specific format (Docker, Maven, npm, etc.). Repositories can be either Local (for storing an organization's own artifacts) or Virtual (for aggregating upstream sources).
- **Local Repository**: A repository that stores artifacts published by the organization. Artifacts are persisted in content-addressable storage and managed with organization-level lifecycle policies.
- **Virtual Repository**: A proxy/aggregation layer that caches artifacts from multiple upstream sources (public registries, cloud providers, legacy tools). Virtual repositories provide unified access to both local and remote artifacts.
- **Content-Addressable Storage (CAS)**: A storage approach where all artifacts are identified and stored by their SHA256 hash. This enables automatic deduplication, immutable storage paths, and integrity verification.
- **Artifact**: A versioned software package (Docker image, Maven package, npm module, etc.) stored in the registry. Artifacts consist of metadata and one or more blobs/files.
- **Blob**: The raw content of an artifact (container layers, package files, etc.). Blobs are stored using content-addressable storage and deduplicated within an organization.
- **Upstream Source**: An external artifact registry that a virtual repository proxies and caches from. Examples include Maven Central, npmjs.com, Docker Hub, AWS ECR, JFrog Artifactory, or other GitLab repositories.
- **Deduplication**: The automatic elimination of duplicate artifact storage within an organization. When identical content (same SHA256 hash) is uploaded multiple times, only one copy is stored.
- **OCI (Open Container Initiative)**: An open governance structure for creating industry standards around container formats and runtimes. OCI defines specifications for container images and distribution that extend beyond Docker's original format.

## Motivation

GitLab's current artifact management is fragmented and project-centric, with fundamental architectural constraints:

- **Project-level coupling**: All artifacts (container images, packages) are tightly bound to individual projects, creating a 1:N management burden where N can be hundreds or thousands of projects in large organizations
- **No centralized visibility**: Organizations cannot see or manage their entire artifact landscape across hundreds or thousands of projects. Basic questions like "What artifacts does our organization have?" or "What's our total storage cost?" are difficult to answer efficiently
- **Separate implementations**: Package registry (Rails) and container registry (Go, forked from Docker Distribution) are completely separate applications built incrementally over 6+ years with different architectures, preventing unified experiences
- **Repetitive configuration overhead**: Security policies, lifecycle rules, and access controls must be configured per-project, creating enormous operational overhead with limited inheritance or centralization mechanisms
- **Event data silos**: Critical usage and security events are scattered across services with no centralized harvesting mechanism, preventing intelligent insights or automation. Security features like container scanning are reactive (acting after changes) rather than proactive (acting during or before changes)
- **Storage inefficiencies**: Package registry lacks deduplication (potentially redundant storage costs), while container registry's instance-wide deduplication creates operational complexity with expensive cross-partition operations
- **Development velocity disparities**: Container registry's development velocity is constrained by limited access to Rails monolith tooling and automation (database migrations, feature flags, automated releases), making features slower to deliver despite comparable complexity
- **Limited enterprise features**: No support for virtual repositories, upstream proxying, or migration from enterprise tools like JFrog/Nexus

**Target Market:**

Enterprise organizations that currently use competing offers and want to:

- **Consolidate tools** into GitLab to reduce costs and complexity
- **Centralize management** of their artifact landscape
- **Optimize costs** with visibility and AI-powered recommendations
- **Migrate seamlessly** from legacy tools

**Strategic Alignment:**

This initiative aligns with GitLab's strategic objectives and represents an optimal convergence of timing and opportunity:

**Why Now:**

- **Team expertise**: The Package team has 6+ years of experience operating package and container registries, providing deep understanding of what works, what doesn't, and what customers actually need versus what we thought they needed
- **Technology maturity**: Modern storage systems, event streaming platforms, and AI/ML capabilities now exist that weren't available when our current registries were designed
- **Clean break advantage**: Starting fresh without automated migration right out of the gate gives us velocity and architectural freedom to build the right architecture for today's requirements rather than yesterday's constraints
- **Market opportunity**: While most competitors focus on traditional artifact management, we can leapfrog with an AI-native, organization-scoped solution

**Alignment:**

- **[Cells Architecture](https://handbook.gitlab.com/handbook/engineering/architecture/design-documents/cells/)**: Organizations serve as the natural sharding boundary, enabling clean isolation and independent scaling. Building at the Organization level ensures native compatibility with this architecture
- **AI Integration**: Event-rich foundation from day one enables AI-powered configuration assistance, cost optimization, and predictive capabilities outlined in the [AI-Enhanced Artifact Management vision](https://unified-artifact-management-965acd.gitlab.io/)
- **Enterprise Positioning**: Directly competes with JFrog and Nexus in the enterprise artifact management market
- **Platform Consolidation**: Eliminates the need for external artifact management tools

### Goals

1. **Provide organization-level artifact management** that eliminates project-level fragmentation and enables centralized control
2. **Enable seamless migration** from JFrog Artifactory and Sonatype Nexus with tooling, validation, and safety controls
3. **Deliver AI-powered optimization** including configuration assistance, cost recommendations, and predictive insights
4. **Support virtual repositories** that aggregate upstream sources (public registries, cloud providers, legacy tools) with caching
5. **Reduce platform engineering effort** through automation, templates, and AI assistance
6. **Achieve cost savings** through deduplication, lifecycle policies, and optimization recommendations
7. **Align with Cells architecture** using organizations as the primary isolation and sharding boundary
8. **Support multi-format artifacts** including containers (Docker, OCI), packages (Maven, npm), and future formats

### Non-Goals

1. **Enhancing existing registries**: This is a new registry SKU, not an evolution of current package/container registries. The existing package and container registries will continue to exist in parallel with no current plans for sunset. Building new avoids the risk of disrupting tier 0 tools (mission-critical production systems) that enterprise customers depend on daily, while also eliminating backward compatibility constraints that would slow development and prevent optimal design decisions
2. **Supporting group-level artifact management**: Organizations are the isolation boundary, not groups
3. **Providing instance-wide deduplication**: Deduplication is scoped to organizations for clear cost attribution
4. **Supporting all artifact formats in MVP**: Starting with Docker, Maven, npm (additional formats in v1.0 and beyond)

## Proposal

TODO: To be filled based on ADR decisions

## Design and implementation details

TODO: To be filled based on ADR decisions

## Alternative Solutions

TODO

## Links

- **Direction**: [Package Stage Direction](https://about.gitlab.com/direction/package/)
- **Top-level Epic**: [Unified Artifact Registry](https://gitlab.com/groups/gitlab-org/-/epics/19844)
- **Original Proposal**: [Internal Proposal Issue](https://gitlab.com/gitlab-org/gitlab/-/issues/568349)
- **Extended Blueprint**: [Detailed Specification](https://gitlab.com/gitlab-org/ci-cd/package-stage/unified-artifact-management/-/blob/main/blueprint.md) (internal, includes strategic alignment, market analysis, detailed use cases, and comprehensive capability prioritization)
- **AI Vision**: [AI-Enhanced Artifact Management](https://unified-artifact-management-965acd.gitlab.io/)

## Decisions

Key architectural decisions are documented as Architecture Decision Records (ADRs):

1. [ADR-001: Organization-Level Scope](decisions/001_organization_level_scope.md) - The entire registry operates at the organization level
2. [ADR-002: Organization-Scoped Storage Deduplication](decisions/002_organization_scoped_storage_deduplication.md) - Deduplication scoped to organizations rather than instance-wide
3. [ADR-003: Content-Addressable Storage](decisions/003_content_addressable_storage.md) - SHA256-based identification for deduplication and integrity verification
