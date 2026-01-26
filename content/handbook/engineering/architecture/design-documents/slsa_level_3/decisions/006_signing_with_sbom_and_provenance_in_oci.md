---
layout: handbook-page-toc
title: "ADR 006: Enable the creation of SLSA Level 3 Attestations for OCI images"
description: "This ADR establishes the technical mechanisms through which we can perform
Following on our original work, we can easily leverage specific aspects of our
previous integration in order to attestations of images within Open Container Initiative (OCI) registries within
the control plane."
---

## Context

GitLab provides mechanisms through which our users can generate SLSA Level 2
attestations, as mentioned in the "[Achieve SLSA Level 2 compliance with GitLab](https://about.gitlab.com/blog/achieve-slsa-level-2-compliance-with-gitlab/)" blog post.
Additionally, GitLab is working towards providing ways for users to perform
Level 3 attestations, as documented in the "[SLSA Level 3 Provenance Attestations](engineering/architecture/design-documents/slsa_level_3/)" epic.

To achieve this, it is a requirement of SLSA Level 3 that attestations are
generated outside the build, and within the control plane. Mechanisms for attesting artifacts in this way have already been released behind a feature
flag, as documented in the "[Attestations API](https://docs.gitlab.com/api/attestations/)"
and "[GitLab SLSA](https://docs.gitlab.com/ci/pipeline_security/slsa/)" pages.

This ADR establishes the technical mechanisms through which we can perform
attestations of images within Open Container Initiative (OCI) registries within
the control plane. Additionally, it documents why we are interested in
supporting this feature.

## Why is this change required?

Following on our work performing SLSA Level 3 attestations of artifacts, we can
leverage aspects of our previous integration to provide support for this very
common scenario. More information around the rationale for facilitating the
production of SLSA Level 3 artifacts and container images can
be found in the [epic page](engineering/architecture/design-documents/slsa_level_3/#goals).

From a SLSA Level 3 compliance perspective, this change is required as
documented below.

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

By performing attestations within the control plane, we are seeking to meet the [Provenance is Unforgeable](https://slsa.dev/spec/v1.2/build-requirements#provenance-unforgeable) requirement:

> Every field in the provenance MUST be generated or verified by the build
> platform in a trusted control plane. The user-controlled build steps MUST NOT
> be able to inject or alter the contents, except as noted in Provenance is
> Authentic.

More information on this topic is available on the "[Architectural Decision: Where do we generate SLSA provenance? (#537049) · Issue · gitlab-org/gitlab](https://gitlab.com/gitlab-org/gitlab/-/work_items/537049)"
ADR and the "[Clarify Provenance is Unforgeable requirements at Build L3 · Issue #986 · slsa-framework/slsa](https://github.com/slsa-framework/slsa/issues/986)"
ticket.

Control plane is [defined](https://github.com/slsa-framework/slsa/blob/56e4016f3c3332d64caf19ef629a1e06ccc7d407/docs/spec/v1.2/terminology.md) as:

> Build platform component that orchestrates each independent build execution and produces provenance. The control plane is managed by an admin and trusted to be outside the tenant's control.

### High-level overview

At a high-level, regardless of which OCI registry we use, the process of
attesting a registry image is as follows:

- A build produces an image and uploads it to a registry. For example, as documented in [Build and push container images to the container registry](https://docs.gitlab.com/user/packages/container_registry/build_and_push_images/).
- The build, configured using the `gitlab-ci.yml` file, enables attestations for
  a container image. The UX for this is defined in the "[[Discussion] UX to enable SLSA provenance generation (#547903)](https://gitlab.com/gitlab-org/gitlab/-/work_items/547903#note_2748278333)"
  ticket.
- A background job is started and calls [Ci::Slsa::PublishProvenanceService](https://gitlab.com/gitlab-org/gitlab/-/blob/master/app/services/ci/slsa/publish_provenance_service.rb).
- Within this service, the configuration is checked, and if appropriate `cosign
  attest --type slsaprovenance1 --predicate file.txt $DIGEST` is called.
- Information about this attestation is persisted in the `Ci::Slsa::Attestation`
  model
- Users can verify this attestation using `glab`.

### Cross-registry support

Information on cross-registry support is available in the "[Registry Support](https://docs.sigstore.dev/cosign/system_config/registry_support/)"
page. `cosign` uses [google/go-containerregistry](https://github.com/google/go-containerregistry) for registry interactions, which has broad compatibility.

### Authentication

By convention the required credentials are stored in the following variables,
which we can leverage to authenticate against the registries:

```
CI_JOB_TOKEN
CI_REGISTRY
CI_REGISTRY_USER
CI_REGISTRY_PASSWORD
```

We can access build variables as demonstrated in our [current implementation](https://gitlab.com/gitlab-org/gitlab/-/blob/de39b0f3e6901619aca2fd39fe2f17d35c3a552b/app/services/ci/slsa/publish_provenance_service.rb#L40).

As mentioned above, `cosign` uses `go-containerregistry` for integration with
registries. How that package handles authentication is documented in the [README file](https://github.com/google/go-containerregistry/blob/main/pkg/authn/README.md).

> The DefaultKeychain will use credentials as described in your Docker config
> file -- usually ~/.docker/config.json, or %USERPROFILE%\.docker\config.json on
> Windows -- or the location described by the DOCKER_CONFIG environment
> variable, if set.

In practice, this means we can authenticate in the backend job:

* Using the same techniques `docker login` uses, leveraging `cosign login`. By
  default, this way of authenticating stores credentials in a global location
  (specifically `~/.docker/config.json`). By overriding `DOCKER_CONFIG` as
  indicated above, we can override this behavior.
* Using the `cosign` command's `--registry*` parameters: ` --registry-password,
  --registry-server-name, --registry-token, --registry-username`. Passing the
  password with a command-line parameter can lead to disclosure. See [Sending passwords securely with command line without being exposed in ps/wmic](https://stackoverflow.com/questions/50960822/sending-passwords-securely-via-command-line-without-being-exposed-in-ps-wmic-wi)

Of these two, overriding the `DOCKER_CONFIG` environment variable seems like the
most viable, in combination with temporary directories. An example of this can
be seen in the [container attestation proof of concept](https://gitlab.com/gitlab-org/gitlab/-/blob/0a81968df87d0f18e648b3c81db47ba8a7f68886/app/services/ci/slsa/publish_provenance_service.rb#L70).

Additional documentation regarding authentication:

* [Authenticate with the container registry](https://docs.gitlab.com/user/packages/container_registry/authenticate_with_container_registry/#use-gitlab-cicd-to-authenticate)
* [docker login](https://docs.docker.com/reference/cli/docker/login/)
* [Personal access tokens](https://docs.docker.com/security/access-tokens/#use-personal-access-tokens)
* [Private registry authentication in Amazon ECR - Amazon ECR](https://docs.aws.amazon.com/AmazonECR/latest/userguide/registry_auth.html)

### Integration with `Ci::Slsa::Attestation` and `glab`

### New worker versus modifying the existing worker

### Testing

#### Overall

#### Performance

#### Availability

