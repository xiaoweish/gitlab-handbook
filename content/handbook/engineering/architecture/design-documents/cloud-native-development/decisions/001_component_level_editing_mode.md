---
title: 'Cloud-native Development ADR 001: Component-level local-only editing mode'
toc_hide: true
---

## Context

Today, GDK currently orchestrates around a large number of services, which can be executed in several ways:

**Source-based services**: Originally, GDK managed a per-service working directory coupled to a git repository compiling enabled services on demand, whenever the GDK users executed commands like `gdk start` or `gdk update`.
The Rails application / monolith, the [HTTP Router](https://gitlab.com/gitlab-org/cells/http-router), and the Topology Service are prominent examples of services that still work this way.

**Binary-only services**: These services can be run from pre-compiled binaries.
Developers can configure the binary path from the source directory of the service.
The GitLab Runner, Workhorse, and Gitaly are all supported by GDK in this way, for example.

**Cloud-native Services:** These services can be run from pre-built container images. The GitLab Runner is one such example.

**Third-party Services:** These services are exclusively run from binaries. PostgreSQL, ElasticSearch, and Redis are examples of third-party services.
These services are generally not modified on a code level, and they are integrated into GDK mostly for the convenience of developers.

It is worth noting that a developer is likely to work on a service and its direct dependencies, which together constitute a **component**.
Team members are also unlikely to frequently switch between development activities on multiple services in a short period of time.

Additionally, the number of active developers and the number of incoming code changes, per such component, have a high variance.
There is a stark contrast between services, such as the HTTP Router, which have reached a mature feature-state, and actively developed services such as the [AI Gateway](https://gitlab.com/gitlab-org/modelops/applied-ml/code-suggestions/ai-assist) or the interconnected monolith.

To improve the development workflow, especially the runtime of `gdk update`,
services with a comparatively low change rate, like the GitLab Runner,
were enabled to run from container images or binaries, instead of only being source-based services.

However, we did this iteratively, largely without adapting the GDK architecture and without involving the owners of the services.

One drawback of this approach is that [the GDK package registry](https://gitlab.com/gitlab-org/gitlab-development-kit/-/packages),
currently hosts MacOS native binaries for [Gitaly and other services](https://gitlab-org.gitlab.io/gitlab-development-kit/configuration/#skip-compile),
which are built within the GDK pipelines.

The drawback this document is concerned with is that adding new services does not scale well, both from a performance perspective and from a maintenance perspective.

First, the GDK core has no standard interface with the services it manages. Therefore, we can't delegate the integration with GDK to the teams owning a service.
Users have no intuitive way to switch between binary-, container-, and source-based deployments consistently across all services.

As an example, the default configuration in GDK today looks like this:

```yaml
gitaly:
  skip_compile: true
workhorse:
  skip_compile: true
runner:
  install_mode: 'binary'
```

Notice how there are multiple ways to toggle the same feature, and which one to choose can only be found by looking at the options for the service you are interested in.

Secondly, as it stands, we are faced with a choice whenever a new service is integrated in GDK.

**Option 1:** Integrate as a source-based service. Following this approach, users will have to install more build tools.
This reduces stability and performance, due to recompilation of services.

**Option 2:** Add capabilities to run from precompiled binaries. This increases the maintenance effort on our team, as we need to build MacOS native binaries.

**Option 3:** Add capabilities to run from a containerized image. This requires service owners to build container images, ideally for every commit of their service.

We conducted a comparison between the [different deployment modes](https://gitlab.com/gitlab-org/gitlab-development-kit/-/issues/3084),
as well as a [service-based feasibility analysis](https://gitlab.com/gitlab-org/gitlab-development-kit/-/issues/3084#note_2864373908) to identify a
suitable approach for the hybrid development environment as well as ideal candidate components for the first iteration.

## Alternatives

We considered several alternatives for running services where changes to the source code are reflected in the current instance.
This is described in [this issue](https://gitlab.com/gitlab-org/gitlab-development-kit/-/issues/3084).
One option considered was to continue deploying pre-compiled binaries, where possible, as we are doing today.
A drawback compared to the selected model is that we would have to continue being responsible for building these binaries, the same way we do now for Gitaly and other services.
With the organization having decided to aim for CNG (Cloud-native GitLab) being the default way of deployment, it makes more sense to rely on containers.

Furthermore, we conducted [spikes](https://gitlab.com/gitlab-org/quality/tooling/team/-/issues/121#note_2864497246) to use CNG Helm Charts
and/or the underlying container images directly to allow for cloud-native development workflows.
However, at this point, a solution harnessing CNG's artifacts would [not be feasible](https://gitlab.com/groups/gitlab-org/-/epics/17447#note_2889556056), due to
a significant gap between the services supported by CNG and those supported by GDK.

Consequently, [containerizing edit-mode services](https://gitlab.com/gitlab-org/gitlab-development-kit/-/issues/3084#2-dockerized-edit-mode-writing_hand) was rejected
because it adds various complexities around hot-reloading and debugging, due to additional filesystem and networking layers involved with containerized development environments.

Furthermore, while major IDEs support containerized workflows, it would likely disrupt the workflows of users
relying on shell extensions or other highly configurable local tooling, such as Emacs.

Ultimately, without being able to effectively harness CNG for the edit-mode, the additional complexity of working around these challenges does not provide sufficient benefits compared to a local "edit mode",
configurable on a per-service level.

## Decision

Follow a hybrid approach where **individual components** can be configured to start in one of two modes:

1. Run from a git working directory, compiling source code if necessary ("development mode")
2. Run from a pre-built containerized application ("production mode")

Ideally, because the highest change-rate is in the monolith, the default configuration should provide for a result, where

1. All Third-party services (PostgreSQL, ElasticSearch) are not compiled from source.
2. The monolith is managed as a source-based service.
3. All optional services are managed as a non-source-based service.

### Configuration Layer

As detailed above, the current configuration has at least two different ways to select "non-editable" deployment strategies for services, one being containers, the other being arm64 binaries.

Because support for containerization varies at the moment, we should abstract the containerization. As detailed in the blueprint itself, this will be tackled in Phase 2: Isolation.

Instead the proposal is to allow users to make certain services "editable", for example like so:

```yaml
runner:
  editable: true
```

Only when configured as being "editable" a component will be built on the user's machine from the source contained in the working directory.

A component (and only this component) should know whether it is deployable through containers, binaries or neither of these approaches.

As long as a component is not configured as being editable, the user should not have to care about whether the component is run from a container or a binary - at this stage.

A developer wishing to make changes to Gitaly should be able to do so simply by

```shell
gdk config set gitaly.editable true
gdk reconfigure
```

If they would like to compare certain behavior with a binary version, they could do so by

```shell
gdk config set gitaly.editable false
gdk reconfigure
```

Note that incompatibilities in the format of persisted data are explicitly out of scope.
As it is the case currently, if making changes that invalidate existing data, the developer would have to clean up.

It's worth to note, though, that a clean separation between GDK's orchestration core and a service's functionality would make some form of service-specific migration feasible.

### Separate GDK Core from Service Definition

As mentioned in the overall blueprint, we want to refactor GDK to separate the core functionality of orchestrating services from the service's definition itself. This will not entail any new tools to be used, but will rather entail changes to folder structure and existing `make`/`rake` tasks with the goal to define owners for components.

Component definitions will remain in the GDK repository but use `CODEOWNERS` to assign maintenance responsibility to component teams. In the future (Phase 3), we may evaluate moving component definitions to their respective service repositories as git submodules or using a package-based distribution model. For the time being, centralized definitions ensure atomic updates and simplified dependency management.

We envision a documentation guide on how to integrate new services with GDK. Existing services would likely be ported to the new model by our team initially, with component teams taking over maintenance after the migration.

### Components in Development Mode

As explained in the [glossary](../#glossary), components such as Gitaly, can have multiple services (like `praefect-gitaly-1`, `praefect-gitaly-2`, ...).
In this case, configuring `gitaly.editable` as being `true`, should result in all instances of this component's services to be run from source code.
This is fine, because it will not increase the compilation cost, after all it's only several logical nodes of the same service.
Should the need arise to run instances based on local source code together with already released versions of the same service, for example because one wants to test backwards-compatibility, we can follow up on this in future iterations by improving the service definition.

To reiterate: Only a component should know how it gets deployed and whether their configuration is valid.

## Consequences

The hybrid model decided upon will make it much easier and faster to integrate new services into GDK by allowing to move ownership to the teams owning the service.
They know best how to build their artifacts.

At the same time, this model will encourage teams to contribute to the respective service definitions, as they gain confidence that their changes would not have unintended consequences in GDK itself and errors would be compartmentalized. Teams owning their service definitions inside GDK would also reduce the need for our team to approve these changes. The rationale here is similar, teams know their services better than us.

Lastly, streamlining the configuration should encourage users to have higher confidence in optimizing it for their use case,
instead of simply relying on the default values of GDK.
