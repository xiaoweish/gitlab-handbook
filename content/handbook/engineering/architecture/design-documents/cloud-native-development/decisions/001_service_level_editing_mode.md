---
title: 'Cloud-native Development ADR 001: Service-level local-only editing mode'
toc_hide: true
---

## Context

Early on we were discussing the idea that a cloud-enabled GDK or parts thereof can be started in a
["deployment mode" or "editing mode"](https://gitlab.com/gitlab-org/quality/tooling/team/-/issues/122#editdev-mode-options)
, depending on whether code-changes are needed or production-parity should be emphasized. 

Such an approach would provides performance and stability benefits, because as long as an individual does not want to contribute
code changes to such service, there is no compilation of services needed.

Today, something to a similar effect is possible with some services, such as `gitaly`, using precompiled binaries
instead of recompiling from source code on disk or from the repository.

This led to two questions:

1. Should the "development-optimized" version of these services be containerized?
2. Should we allow switching between "editing mode" and "production mode" for indivudual services or only globally?

In [this issue](https://gitlab.com/gitlab-org/gitlab-development-kit/-/issues/3084#note_2864373908) we summarized key
findings, indicating that services have varying likelihood to be edited by any given person.
Furthermore, it makes sense that individuals will contribute to a subset of services at any given time, as per their
current goal.

Furthermore [here](https://gitlab.com/gitlab-org/gitlab-development-kit/-/issues/3084) we summarize
tradeoffs between considered alternatives. 

## Decision

Follow a hybrid approach where **individual components** can be configured to start either in "development mode", using sources on
the local disk, or in a containerized "production mode".

## Consequences

The hybrid model decided upon will allow developers to benefit from increased isolation from their local system for services,
for which no code-changes are necessary in a session, while ensuring compatibility with their tooling for those services they want to
contribute code-changes to.

This will improve stability and startup performance overall.

## Alternatives

We considered several alternatives for the "editing-mode" of services, as described in [this issue](https://gitlab.com/gitlab-org/gitlab-development-kit/-/issues/3084).

One option considered was to continue with what we are doing today - that is deploying pre-compiled binaries, where feasible.
One drawback compared with the selected model is that we'd have to continue to own building these binaries, just as we do now for `gitaly`.
With the organization having decided to aim for CNG (Cloud-native GitLab) being the default way of deployment, it would make more sense to  rely on containers.

Furthermore we conducted [spikes](https://gitlab.com/gitlab-org/quality/tooling/team/-/issues/121#note_2864497246) to use CNG's Helm Charts and / or the underlying container images directly to allow for cloud-native development workflows.
However, at this point a solution harnessing CNG's artifacts would [not be feasible](https://gitlab.com/groups/gitlab-org/-/epics/17447#note_2889556056), due to
a rather significant gap between the services which are supported by CNG and those who are supported by the GDK.

Consequently, [containerizing edit-mode services](https://gitlab.com/gitlab-org/gitlab-development-kit/-/issues/3084#2-dockerized-edit-mode-writing_hand) was then rejected because it adds a host of complexities
around hot-reloading and debugging, due to additional filesystem and networking layers involved with containerized development environments.
Furthermore, while containerized workflows are supported by major IDEs in principle, it would likely disrupt workflows of individuals relying on shell extensions or other highly configurable local tooling, such as Emacs. 

Ultimately, without being able to effectively harness CNG for the editing-mode, the additional complexity by working around these challenges does not provide sufficient benefits compared to a local "edit mode", configurable on a
per-service level.
