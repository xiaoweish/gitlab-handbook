---
owning-stage: "~devops::developer experience"
description: "Cloud-native Development ADR002: Use containers for production mode deployments"
---

# GitLab CI Events ADR 002: Use containers for production mode deployments

## Context

As developers do rarely contribute to more than one components at the same time, it makes sense to fall back to some form of "production-like" deployment,
for services which are not to receive code-changes in the current session.

Currently the GDK supports running precompiled binaries for some services, like `gitaly` to avoid time-consuming recompilation, even when `gitaly` is 
not the service a developer wants to contribute to in a session.
One drawback of this approach is, that we have to maintain the compilation jobs and artifacts for each platform the GDK is supported on - in particular MacOS. 

In order to reduce coupling between the services and the host's system to some degree, we evaluated using a (local or remote) Kubernetes cluster as a deployment target.

The original idea was to reuse CNG Helm Charts and the underlying images to deploy services to Kubernetes when configured in production-mode,
while using extended images - based off the CNG images - in development mode. 

This should ensure smooth startup performance and  a level of production-parity, while using established tooling (e.g. SSH Development integrations in IDEs) for cloud-enabled development. 

However, our evaluation concluded that  using the CNG Helm charts, or even just the underlying images would [currently not be be feasible](https://gitlab.com/groups/gitlab-org/-/epics/17447#note_2889556056)
for a number of reasons, detailed in the referenced closing statement.

## Decision

Services, which are not to receive code-changes can be started in a containerized mode using a container runtime.

## Consequences

This will allow us to use use a lightweight approach to ensure isolation of configured services from the host system.
The decision will further ensure we harness stability and startup performance benefits, without introducing unnecessary
complexity and potential sources of instability.

## Alternatives

We considered both, remote and local Kubernetes clusters.

This seemed like a promising approach because of the organizations desire to focus on CNG and because there are tools like [DevSpace](https://devspace.sh)
and [Tilt](https://tilt.dev), which we were hoping to use to craft a cloud-native Development Environment.

However, there are some conceptual issues related to managing a Kubernetes cluster from within GDK.

Providing only the option to use remote Kubernetes clusters is likely not inclusive of community members since most lack access to hosted infrastructure. 
While team members could obtain budget approval, community support requires local Kubernetes options like MiniKube. 
This in turn, would either require manual setup by developers - increasing contribution friction, or adding maitenance overhead to GDK by providing automated management
of a local Kubernetes cluster. 

Additionally, while an SSH-based development workflow is in principle portable across IDEs, custom shell extensions and more "exotic" editors, such as emacs would require extra effort.

Furthermore, concerns were raised that Kubernetes itself could become a new source of instability in this context, especially if we had to support local and remote Kubernetes clusters.
