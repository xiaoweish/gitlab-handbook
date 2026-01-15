
---
layout: handbook-page-toc
title: "ADR 006: Provenance attestation and SBOM signing for OCI images"
description: ""
---

## Context

- We've implemented the technical mechanisms to attest artifacts, we're
  investigating possible mechanisms to sign SBOM & Provenance attestations to
  an image.
- We're now looking into ways to integrate with Open Container Initiatiove (OCI)
  compatible registry storage in away that is level 3 slsa compatible.

## Technical background

To be clear, these specific requirements will be met by doing the build in the
backend instead of within the build itself:

- [Provenance is Unforgeable](https://slsa.dev/spec/v1.2/build-requirements#provenance-unforgeable):
  Every field in the provenance MUST be generated or verified by the build
  platform in a trusted control plane. The user-controlled build steps MUST NOT
  be able to inject or alter the contents, except as noted in Provenance is
  Authentic. More: [Architectural Decision: Where do we generate SLSA provenance? (#537049) · Issue · gitlab-org/gitlab](https://gitlab.com/gitlab-org/gitlab/-/work_items/537049) Here's how GH achieve this [Clarify Provenance is Unforgeable requirements at Build L3 · Issue #986 · slsa-framework/slsa](https://github.com/slsa-framework/slsa/issues/986)

Control plane is [defined](https://github.com/slsa-framework/slsa/blob/56e4016f3c3332d64caf19ef629a1e06ccc7d407/docs/spec/v1.2/terminology.md) as "Build platform component that orchestrates each
independent build execution and produces provenance. The control plane is
managed by an admin and trusted to be outside the tenant's control." More
discussion on [Clarify Provenance is Unforgeable requirements at Build L3 · Issue #986 · slsa-framework/slsa](https://github.com/slsa-framework/slsa/issues/986)


## References

* [Open Container Initiative - Open Container Initiative](https://opencontainers.org/)
* [SLSA • Build: Requirements for producing artifacts](https://slsa.dev/spec/v1.2/build-requirements)


## Why is this change required?

- In order to meet the above tech requirements, and because it is a logical next
  step for our SLSA work.
- We can easily do this because of our work for signing artifacts.

## Options Considered

- Create a new service PublishContainerProvenanceService
- Leverage current service PublishProvenanceService

## Decision

Leverage current service

Pros:

- Continues to do roughly the same thing
- Can easily be abstracted without creating separate infrastructure

Cons:
- May lead to increased complexity. Mitigated by good design
- Errors may have an increased scope, i.e. artifact attestation failures may
  impact container images.

## Consequences


## Related Links

- [Calculate sha256 digest of artifact on PublishProvenanceService](https://gitlab.com/gitlab-org/gitlab/-/issues/559267)
