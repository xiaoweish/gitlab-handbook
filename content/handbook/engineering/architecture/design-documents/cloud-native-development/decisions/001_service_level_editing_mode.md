---
owning-stage: "~devops::developer experience"
description: "Cloud-native Development ADR001: Service-level editing mode"
---

# GitLab CI Events ADR 001: Service-level editing mode

## Context

Early on we were discussing the idea that a cloud-enabled GDK or parts thereof can be started in a
["deployment mode" or "editing mode"](https://gitlab.com/gitlab-org/quality/tooling/team/-/issues/122#editdev-mode-options)
, depending on whetehr code-changes are needed or production-parity should be emphasized. 

Such an approach also provides performance and stability benefits, because as long as an individual does not want to contribute
code changes to such service, there is no compilation process.

Today, something to a similar effect is possible with some services, such as `gitaly`, using precompiled binaries
instead of recompiling from source code on disk or from the repository.


In [this issue](https://gitlab.com/gitlab-org/gitlab-development-kit/-/issues/3084#note_2864373908) we summarized key
findings, indicating that services have varying likelihood to be edited by any given person.
Furthermore, it makes sense that individuals will contribute to a subset of services at any given time, as per their
current goal. 

## Decision

Follow a hybrid approach where **individual components** can be configured to start either in "development mode", using sources on 
the local disk, or in a containerized "production mode".

## Consequences

The hybrid model decided upon will allow developers to benefit from increased isolation from their local system for services,
for which no code-changes are necessary in a session, while ensuring compatibility with their tooling for those services they want to
contribute code-changes to. 

This will improve stability and startup performance overall.

## Alternatives

Continuing with what we are doing today - that is deploying pre-compiled binaries, where feasible, was considered. 
The drawback compared with the selected model is that we'd have to continue to own building these binaries, for example, 
just as we do now for `gitaly`.
With the organization having decided to aim for CNG (Cloud-native GitLab) being the default way of deployment, it makes
more sense to rely on containers.

Another considered alternative was to reduce the granularity of this option by either allowing the GDK to start all services
in containers or all services from local sources. 
The disadvantage of this approach would be, that a developer contributing code changes could not harness any of the benefits of containerization.

Furthermore we conducted [spikes](https://gitlab.com/gitlab-org/quality/tooling/team/-/issues/121#note_2864497246) to use CNG's Helm Charts and / or the underlying container images directly to allow for cloud-native development workflows. 
However, at this point such a solution would [not be feasible](https://gitlab.com/groups/gitlab-org/-/epics/17447#note_2889556056), due to
a rather significant gap between the services which are supported by CNG and those who are supported by the GDK, as well as the difficulty to support
various tooling, such as emacs or custom shell extensions with this workflow.