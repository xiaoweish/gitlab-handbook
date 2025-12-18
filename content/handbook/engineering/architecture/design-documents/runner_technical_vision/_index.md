---
title: "GitLab Runner Technical Vision"
status: proposed
creation-date: "2024-11-05"
authors: [ "@josephburnett", "@ajwalker" ]
coach:
approvers: [ ]
owning-stage: "~devops::verify"
participating-stages: [ ]
toc_hide: true
---

{{< engineering/design-document-header >}}

This document is a technical vision, not a product or feature
roadmap. It describes how to decompose the GitLab Runner problem space
in such a way that it can be reassembled into the products and
features we have, the ones we want, and the ones we haven’t thought of
yet.

> "Design is to take things apart in such a way that they can be put
> back together" - Rich Hickey
> https://www.infoq.com/presentations/Design-Composition-Performance
> (3:10)

## Objective ##

The composition and abstractions of this architecture are designed to
solve several long-standing difficulties in the GitLab Runner. They
will allow faster feature development by allowing external teams to
"solve their own problems" with plugins and functions independent of the
core runner team. Decomposition along orthogonal dimensions of
responsibility instead of "executors" will allow for more simple
components with higher test coverage and overall higher reliability.
Consistent use of fewer abstractions will allow easier understanding
of the codebase and less repeated work.

For a list of known problems see [GitLab Runner Technical Problems](./problems.md).

## Vision ##

### Environments ###

GitLab Runner is available for all major operating systems and
architectures. It can run thousands of jobs concurrently in local or
remote environments. It can autoscale remote environments based on
current and future load. It can be adapted to an unbounded number of
environments through a self-service plugin mechanism, such that
autoscaling works out-of-the-box.

The runner operating system and architecture does not need to match
that of the remote environment. GitLab Runner is capable of
discovering and reconnecting to jobs running in remote environments,
without losing job state. It provides observability of the remote
environment capacity and asserts back-pressure in response to resource
constraints (such as insufficient capacity). Autoscaling signals
flow downward from the Job Router with global knowledge to the Runner
for autoscaling. Resource consumption metrics flow upward from Runner
to the autoscaling logic in Job Router.

### Job Composition ###

Jobs are delivered as gRPC payloads. All jobs are composed of functions
which are executed by an agent (Step Runner) in the job
environment. Functions can be written in CI configuration (jobs) or downloaded
as pre-compiled OCI images. The results of a job are
returned over gRPC to GitLab (separately from the logs) and describe
the exact parameters of every function executed. Functions can be written to
be deterministic, allowing job results to be used to reproduce
artifacts, byte-for-byte.

Function and job policy is provided by GitLab and enforced by the
Job Router upon job enqueue and dequeue, in GitLab Runner and
Step Runner in the job environment. Policies may constrain available functions, resources consumed (such as network and disk), as well as Platform Services
available.

### Platform Services ###

Platform Services are gRPC services provided transparently to the job
environment via Step Runner. Alongside the Run() API on Step Runner lives
the ConnectServices() API which GitLab Runner uses to tunner service requests
back from the job environment. Step Runner doesn't enumerate of couple with
services in any way. It merely provides the transport and endpoint, either a
local socket or port on localhost. Functions can call Platform Services made
available by the GitLab Runner.

Services will include signing provenance metadata with a Runner identity,
getting presigned upload URLs for multipart uploads, creating additional jobs
in the pipeline which allows pipeline materialization and execution to be
externalized as a job, and even accessing a nearby cache of Git pack files,
artifacts and cache objects.

The service abstraction allows for local loopback, redirection by functions,
and redirection by GitLab Runner. This allows runner to provide an environment
with everything it needs, according to configuration and policy, which works
out-of-the-box.

### Delegation ###

Functions which are capable of creating their own environment locally,
such as a Docker function, can delegate additiona functions execution
into that environment with a
regular run request. Having full control of the results, they
can decide what to do with them and then incorporate the results in
the overall tree. In this way the final job results capture function
execution across environments and nested environments.

One form of delegation is for a function to create jobs through a Platform
Service. With job inputs and outputs, and with job results available,
a complete pipeline result can be constructed by the orchestrating job,
allowing for a complete view through a unified abstraction.

### Development ###

Jobs can be
debugged in-place by inserting breakpoints into functions and connecting
via gRPC to see the execution context and interact with the job
environment. Functions can be unit tested with a built-in testing
framework. They can be published and consumed through public and
private catalogs, as well as within the local repository. Functions can be
marked as deprecated or defective and consumers are automatically
notified through the catalog.

Platform services can be implmented locally as a "loopback" allowing
job creation and orchestration (which can run itself in a job) to run
locally. This allows writing, running and debugging full pipelines locally.

### Federated Ownership ###

Common aspects of jobs such as git clone, cache and artifacts are
implemented as functions, outside GitLab Runner and Step Runner. Vertical
integrations such as artifacts can be owned entirely by a single
team. E.g. The team who owns the artifact APIs in GitLab can also own
the functions that upload and download from them. GitLab Runner provides
an environment and injects the job payload. But it doesn’t control
exactly what runs in that payload. Ownership of various aspects of job
execution is federated to specialized teams. E.g. Artifact signing and
secret management are implemented as functions owned by other teams.

### Unified Execution ###

GitLab Runner has one way to execute jobs. All aspects of “executors”
are implemented by means of encapsulation functions (such as Docker) or as
pre/post hooks in the environment plugin mechanism. Runner is
responsible only for dispatching jobs to environments and connecting
to those environments to deliver the job payload and return results.

Executor responsibilities are pulled out entirely to one or more
plugins. E.g. "kubernetes" plugin(s) are capable of customizing pods
according to job requirements. There are no more built-in services,
just service functions which the runner prepends to the job payload.

Even pre-existing "scripts" are wrapped and delivered as function payloads
so all CI configuration gain the benefits of a unified functions-based
execution model.

### Management ###


GitLab Runner is supported by tools to setup, configure and maintain
small, medium and large installations. Fleet management tools
implement industry best practices such as blue-green
deployments. These tools are used to operate all runners on GitLab.com
as well as being available for self-hosted customers. Anyone can
contribute to GitLab.com’s runner infrastructure.


Default images for remote job environments are publicly
available. Tools to build private images are also available and work
out-of-the-box. Best practices for GitLab Runner efficiency and
reliability are implemented in the shared tool set.

### Observability ###

Time spans for every job, function and sub-function are exported via
OpenTelemetry and are available as observability data. Likewise
real-world resource consumption (CPU, memory, etc..) is available for
each job. Resource consumption is tracked over time and, when an
environment permits, resource requests are tailored automatically to
the job’s need.

Resource metrics are fetched by GitLab Runner through the
environment-specific plugin for each job. Time spans are returned to
GitLab Runner with function results. Overall capacity and load is
aggregated by the autoscaling component within GitLab Runner. This
metric data is pushed from GitLab Runner to a gRPC endpoint on GitLab
for observability purposes, so it can be proxied the the appropriate
time-series database. Load are also returned to the Job Router for
autoscaling and routing purposes.

### Routing ###

Job routing and autoscaling decisions are made centrally in a simple,
dedicated routing service. Jobs can be routed around outages and
capacity limitations. Created jobs are immediately known to the runner
autoscaling system, even before the jobs are ready for
execution. GitLab can provide policy which affects routing, including
preferred regions, providers and instance types.

Jobs can also be routed according to resource requirements and
available capacity, reported by individual runners. Jobs can also have
a relative priority which will affect queuing behavior.

## Architecture ##

Arrows are the flow of control

![Architecture Diagram](/images/handbook/engineering/architecture/design-documents/runner_technical_vision/tech-arch.drawio.png)

## Resources ##

- [Vision Walkthrough](https://www.youtube.com/watch?v=CTw3edURsoE)
- [RunUp and gRPC Functions (Steps)](https://youtu.be/qkXcL1ulwtY)
