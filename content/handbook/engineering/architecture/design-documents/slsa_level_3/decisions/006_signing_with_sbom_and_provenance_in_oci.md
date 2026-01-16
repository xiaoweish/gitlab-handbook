---
layout: handbook-page-toc
title: "ADR 006: Provenance attestation and SBOM signing for OCI images"
description: ""
---

## Context

- We've implemented the mechanisms to sign images and artifacts within the
  build. In order to achieve L3, according to the epic we are currently working
  towards, we need to ensure the build details are generated outside the build
  and within the control plane. More details below.
- We've implemented the technical mechanisms to attest artifacts within the
  control plane, we're investigating possible mechanisms to sign SBOM &
  Provenance attestations to an image.
- We're now looking into ways to integrate with Open Container Initiative (OCI)
  compatible registry storage in away that is level 3 SLSA compatible.

## Why is this change required?

- In order to meet the above tech requirements, and because it is a logical next
  step for our SLSA work.
- We can easily do this because of our work for signing artifacts.

## References

- [Open Container Initiative - Open Container Initiative](https://opencontainers.org/)
- [SLSA • Build: Requirements for producing artifacts](https://slsa.dev/spec/v1.2/build-requirements)
- [Registry Support - Sigstore](https://docs.sigstore.dev/cosign/system_config/registry_support/)
- [GitHub - google/go-containerregistry: Go library and CLIs for working with container registries](https://github.com/google/go-containerregistry)
- [How to Sign a Container with Cosign — Chainguard Academy](https://edu.chainguard.dev/open-source/sigstore/cosign/how-to-sign-a-container-with-cosign/)
- [Signing artifacts, attesting builds, and why you should do both](https://some-natalie.dev/blog/signing-attesting-builds/)
- [Calculate sha256 digest of artifact on PublishProvenanceService](https://gitlab.com/gitlab-org/gitlab/-/issues/559267)
- [[Discussion] UX to enable SLSA provenance generation (#547903)](https://gitlab.com/gitlab-org/gitlab/-/work_items/547903#note_2748278333)
- [Cosign Image Signatures. The protocol format explained!](https://medium.com/sigstore/cosign-image-signatures-77bab238a93)

## Technical background

### SLSA L3 Requirements

To be clear, this specific requirement will be met by doing the build in the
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

### High-level overview

At a high-level, regardless of which OCI registry we use, the process of
attesting a registry image is as follows:

- A build produces an image and uploads it to a registry. For example: [Build and push container images to the container registry](https://docs.gitlab.com/user/packages/container_registry/build_and_push_images/)
- The build, configured using the `gitlab-ci.yml` file, chooses to enable
  attestations for a container image. The UX for this is defined in the
  "[[Discussion] UX to enable SLSA provenance generation (#547903)](https://gitlab.com/gitlab-org/gitlab/-/work_items/547903#note_2748278333)"
  ticket.
- A background job is kicked off and calls the appropriate service.
- Within this service, the configuration is checked, and if appropriate `cosign
  attest --type slsaprovenance1 --predicate file.txt $DIGEST` is called.
- Information about this attestation is persisted in the `Ci::Slsa::Attestation`
  model
- Users can verify this attestation using `glab`.

### Authentication

By convention the required credentials are stored in the following variables,
which we can leverage to authenticate against the registries:

```
CI_JOB_TOKEN
CI_REGISTRY
CI_REGISTRY_USER
CI_REGISTRY_PASSWORD
```

As mentioned above, `cosign` uses `go-containerregistry` for integration with
registries. How that package handles authentication is documented in the [README file](https://github.com/google/go-containerregistry/blob/main/pkg/authn/README.md).

> The DefaultKeychain will use credentials as described in your Docker config
> file -- usually ~/.docker/config.json, or %USERPROFILE%\.docker\config.json on
> Windows -- or the location described by the DOCKER_CONFIG environment
> variable, if set.

In practice, this means we can authenticate in the backend job using the same
techniques `docker login` uses. Alternatively, we can use the `cosign` command's
`--registry*` parameters:

```
--registry-password='':
registry basic auth password
--registry-server-name='':
SAN name to use as the 'ServerName' tls.Config field to verify the mTLS connection to the registry
--registry-token='':
registry bearer auth token
--registry-username='':
registry basic auth username
```

Additional documentation regarding authentication:

* [Authenticate with the container registry](https://docs.gitlab.com/user/packages/container_registry/authenticate_with_container_registry/#use-gitlab-cicd-to-authenticate)
* [docker login](https://docs.docker.com/reference/cli/docker/login/)
* [Personal access tokens](https://docs.docker.com/security/access-tokens/#use-personal-access-tokens)
* [Private registry authentication in Amazon ECR - Amazon ECR](https://docs.aws.amazon.com/AmazonECR/latest/userguide/registry_auth.html)


We can access build variables as demonstrated in our [current implementation](https://gitlab.com/gitlab-org/gitlab/-/blob/de39b0f3e6901619aca2fd39fe2f17d35c3a552b/app/services/ci/slsa/publish_provenance_service.rb#L40).

### Cross-registry support

Information on cross-registry support is available in the "[Registry Support](https://docs.sigstore.dev/cosign/system_config/registry_support/)"
page. The summary of it is that `cosign` uses [google/go-containerregistry](https://github.com/google/go-containerregistry)
for registry interactions, which has broad compatibility.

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
- Errors may have an increased scope, for example artifact attestation failures
  may impact container images.

