---
title: Isolated service components
status: proposed
creation-date: 2025-11-26
authors:
  - "@gitlab.mschoenlaub"
  - "@kkloss"
coaches:
  - "@splattael"
dris:
  - "@mgamea"
owning-stage: ~devops::developer experience
participating-stages: []
toc_hide: true
---

<!-- Design Documents often contain forward-looking statements -->
<!-- vale gitlab.FutureTense = NO -->

<!-- This renders the design document header on the detail page, so don't remove it-->
{{< engineering/design-document-header >}}

<!--
Don't add a h1 headline. It'll be added automatically from the title front matter attribute.

For long pages, consider creating a table of contents.
-->

> [!note]
> This is a sub-blueprint for [Cloud-native development](../).

## Summary

This design document proposes **containerizing GitLab Development Kit (GDK) components** to address current pain points with the GDK's tight coupling to developers' local systems by isolating running services from each other and the developer's bare-metal.

## Motivation

The current architectural design of the GitLab Development Kit (GDK) is tightly coupled to the developers' local bare metal system.

This introduces certain caveats, such as:

1. Compilation of core services like PostgreSQL for the developer's bare-metal system architecture is needed.
2. Compilation of binaries for satellite services, such as Gitaly or Workhorse, for the developer's bare-metal system architecture is needed.
3. Dependencies on MacOS-specific system libraries and globally globally installed build tools are introduced.

The disadvantages become clearer, when considering that updates to GDK or some of the services it supports can trigger such updates.

While we have spent effort to alleviate the problem in the past quarter, for example by introducing custom CI/CD pipelines pre-building some binaries for satellite services, this solution does not adequately solve the problem for the following reasons.

1. The current approach for pre-compiled binaries is [not fully reliable](https://gitlab.com/gitlab-org/gitlab-development-kit/-/issues/3111). The same goes for the [precompilation](https://gitlab.com/gitlab-org/gitlab-development-kit/-/jobs?statuses=FAILED&name=compile&kind=BUILD) itself.
2. The current solution uses compute resources to precompile binaries for Mac-specific arm64 architecture.
   These artifacts are not useful for production or they are already compiled somewhere else for production.
3. Development Tooling became the owner of compiling and distributing binaries for services we don't own.

> [!note]
> The [GitLab Compose Kit](https://gitlab.com/gitlab-org/gitlab-compose-kit) was an earlier effort to isolate services from the hardware, by containerization. But it does not support MacOS.

### Goals

- Isolate third-party and satellite services from the bare metal the GDK runs on.
- Improve stability of common GDK workflows by reducing compilation
- Ease the integration of future components by

### Non-Goals

- Create a development-platform built for or on top of CNG
- Isolate the monolith from the developers' bare metal
- Manage Kubernetes clusters or any kind of physical or virtual infrastructure in GDK
- Support remote Docker hosts to run containers

## Proposal

We propose introducing a **Component Runtime** abstraction layer that decouples GDK from how services are executed. Currently, GDK directly manages services as host processes. We will refactor this into a generic **Service Runtime interface** with two implementations:

1. **Process Runtime**: Manages services as native host processes (the current approach, preserved for backward compatibility)
2. **Container Runtime**: Manages services as isolated containers (the new default for improved stability)

This abstraction allows GDK to switch between execution modes without changing its core orchestration logic, enabling a gradual migration path from process-based to container-based service management.

### Service Runtime

A minimum viable component runtime exposes the functionality to:

1. Start a (sub)set of services belonging to a component.
2. Stop a (sub)set of services belonging to a component .
3. Restart a (sub)set of services belonging to a component.
4. Tail the service logs for a component.
5. Get the status (last exit code, running, stopped,...) of a any or all services.

The service runtime **must** be decoupled from the services it runs,
to ensure a high degree of testability by separation of concerns and would have to work largely from a service's configuration.

This interface should be a formalization of what GDK currently offers through its integration to [runit](https://smarden.org/runit/runsv.8)
The configured `version` of a service generally refers to a git reference, which can either be a tag, branch or commit reference.

> [!note]
> While a subset of services is also still run by virtue of a Procfile for legacy reasons, we do intend to [fully deprecate](https://gitlab.com/gitlab-org/gitlab-development-kit/-/work_items/904) this in an effort to provide a golden path forward.

### A Runit Runtime

As mentioned above, the GDK currently executes most services by using [runit](https://smarden.org/runit/runsv.8), orchestrating the creation of various templated files and starting one process per service on the user's bare metal system.

The configured `version` is used to either download a pre-built binary or checkout and build a specific git reference of the associated repository.

This is intentionally modeled after the feature set we currently offer, and so rather constitutes a refactoring.

### Docker Service Runtime

To facilitate a solution working on Linux and MacOS in a transparent and decoupled way, we propose an implementation of the Service Runtime, which can communicate through a socket-based Docker API.

For the time being we propose to only support Docker hosts running on the same physical machine, to avoid an entire class of failure modes related to real-world networking.

This will be a implemented using a to-be-selected Ruby library. While [docker-api](https://github.com/upserve/docker-api) is an unofficial client library it is at least mentioned in the [official documentation](https://docs.docker.com/reference/api/engine/sdk/) and such should be considered a candidate.

This service runtime will expect the corresponding component to define full image references to services container images.

In the context of this runtime, the user-configurable `version` can generally be any kind of git reference at the moment, as long as a container image exists for this git reference.

### Runway Support

Runway is a Platform-as-a-Service [supporting the deployment of services](https://docs.runway.gitlab.com/runtimes/cloud-run/supported-features/) on Cloud-Run and Kubernetes.
While it is currently somewhat [coupled to GCP](https://docs.runway.gitlab.com/team/guiding_principles/), eventually it is expected to mature and be widely adopted across the organization.

While the Docker Service Runtime is the defined goal of the first iteration, our design is meant to be open to extension.
Future iterations of the GDK could support a subset of Runway's service configuration and map this to Docker or Kubernetes concepts
eventually resulting in a Runway-supporting Service Runtime.

#### Container Images

As production-parity is out of scope, viable container images can come from a variety of sources.

> [!note]
> Ultimately these images are not development-optimized images. They are simply the images needed to deploy a service in a containerized environment. As such, [following the Component Ownership Model](/handbook/engineering/infrastructure/production/component-ownership-model/#roles) they are artifacts intended to be owned by the Component Owner.

1. In an ideal world, CNG images would be great candidates for being used in a cloud-enabled GDK. However, due to current limitations, which are outlined below, this strategy has to be supplemented by alternative sources for container images.
2. A subset of satellite services, such as the GitLab Runner, are readily available in the form of a [container image](https://gitlab.com/gitlab-org/gitlab-runner/container_registry/29383).
3. Third-party services, such as PostgreSQL or NGINX, have officially backed and maintained container images readily available for newer releases.
4. As a fallback, container images can be built on the developers' hardware.

##### CNG Container Images

Using CNG images is a double-edged sword at the moment.

On the one hand, CNG images are already built and are an endorsed way to deploy our services. This means they are tested to work.

On the other hand, the following drawbacks do still exist.

1. Only a subset of services is actually supported by CNG.
2. Furthermore, even for this subset, builds are triggered by the monolith's repository for specific versions.
3. The only guaranteed version to be available is a daily nightly build of all services supported by CNG.

This means, that images are generally only available for the versions of a satellite service, which  have been part of an actual release, not for arbitrary commit references in a satellite service.

Alternatively the images can be used from the [CNG Nightly Builds](https://gitlab.com/gitlab-org/build/CNG/-/pipeline_schedules), proving a sensible default for users which simply do not care what version of a service they use.

##### Images provided by Service Repository

A minority of services, such as the [GitLab Runner](https://gitlab.com/gitlab-org/gitlab-runner/container_registry) do provide working container images with useful tags out of the box.  For these services, commit references or tags would just yield a relevant container image.

##### Locally built images as fallback

If neither the team owning a service, nor Release and Deploy (through [CNG](https://gitlab.com/gitlab-org/build/CNG)) can provide a specific image for what the user has configured, an image must be built locally.
The goal is to minimize local builds and minimize the risk of Development Tooling owning the "recipes" for building the container images, as per the [Component Ownership Model](/handbook/engineering/infrastructure/production/component-ownership-model/#roles).

#### A note on Architecture-specific images

In principle, it has to be considered that multi-arch images would be the best case.

MacOS hardware runs on arm64, while some team members and members of the community will likely have the need for amd64 images.
Even so, amd64 container images can currently be used through [Rosetta](https://podman-desktop.io/docs/podman/rosetta) on Mac hardware, which is supported by all major tools used to create and run containers on MacOS.

> [!note]
> There's the risk that the [planned phase-out of Rosetta in MacOS 28](https://developer.apple.com/documentation/apple-silicon/about-the-rosetta-translation-environment/) will impact containerization tools. However, it is worth noting that even before Rosetta was available, these tools were working using QEMU's emulation layer. A performance degradation for containers on MacOS can be expected.

CNG seems to currently build multi-arch images successfully.

## Alternative Solutions

For a detailed discussion of alternative solutions, please refer to the [decision record related to containerized production mode](../decisions/002_containerized_production_mode).

> [!note]
> There are [architectural proposals](https://gitlab.com/gitlab-com/content-sites/handbook/-/merge_requests/16581) underway which could change the variables on the long run. It is worth noting that this proposal enables us to implement a Service Runner deploying services on a local Kubernetes cluster, should the need therefor arise.

We have also considered using MacOS' new container runtime briefly. However, as this is still a relatively new feature with likely instabilities and missing features, we discarded this option for the moment. As it does not provide a Docker API - compatible interface, it would require us to implement a separate Service Runner just for MacOS. At a future point we could revisit this option.

## Rollout Plan

We intend to migrate existing components one by one to the new Service Runner,
as this would allow us to demonstrate value early on in the process and
would also provide valuable examples to guide component owning teams in the integration of new services.
We also intend to use tasks to implement new features for existing services to nudge teams into migrating existing services to the new runner.
