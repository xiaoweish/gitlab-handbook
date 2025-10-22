---
title: "Chocolate Cookie Services Architecture"
status: proposed
creation-date: "2025-10-22"
authors: [ "@grzesiek" ]
coach: [ ]
approvers: [ ]
owning-stage: ""
participating-stages: []
toc_hide: true
---

{{< engineering/design-document-header >}}

## Summary

Chocolate Cookie is an architectural pattern that bridges monolithic and
microservice architectures, enabling teams to build well-isolated services
without operational overhead. Services remain decoupled at the code level—each
maintaining independent dependencies and clear boundaries—while sharing a
common infrastructure layer that eliminates boilerplate for server setup,
database access, and observability.

The key innovation is topology-agnostic deployment: services are written once
but can run in-process for development simplicity, as separate processes for
resource isolation, or in sandboxed environments (gVisor, Firecracker) for
security boundaries. This flexibility is achieved through configuration rather
than code changes, allowing teams to optimize deployment strategy based on
operational needs without re-architecting services.

By centralizing infrastructure complexity in a shared layer maintained by
platform engineers, individual service developers focus purely on business
logic. This separation accelerates service creation—engineers simply add a
subdirectory, implement a standard interface, and merge—while the platform team
handles deployment topology, scaling, and operational concerns.

## Motivation

Software architecture spans a spectrum from monolithic applications to fully
distributed microservices, with numerous hybrid patterns available between these
extremes. Monoliths offer simplicity and fast development but may become
challenging to maintain as they scale. Microservices enable isolation and
independent scaling but come with operational complexity, network overhead, and
distributed system tradeoffs.

The chocolate cookie pattern occupies a middle ground on this spectrum,
combining the development velocity and operational simplicity of monoliths with
the modularity and clear boundaries of microservices. It addresses the need for
service isolation without requiring teams to immediately adopt full microservice
infrastructure.

### Goals

- Provide clear service boundaries without microservice complexity.
- Enable flexible deployment topologies through configuration.
- Reduce operational overhead through glueing layer and shared infrastructure.
- Maintain developer velocity with simplified service creation.

### Non-Goals

- Replace existing microservice architectures, we still need Runway.

### Relationship to Modular Monolith

While chocolate cookie shares similarities with [modular monolith](../modular_monolith/)
architectures, it enforces stronger isolation and decoupling. In a modular
monolith, modules share the same process space, memory, and often have implicit
coupling through shared code paths. The boundaries are primarily organizational
and enforced through tooling like Packwerk.

Chocolate cookie services are more isolated: each maintains independent
dependencies (except the shared infrastructure layer), communicates through
explicit network protocols even when deployed in-process, and can be deployed
to separate processes or isolated environments without code changes. This
stronger decoupling makes services easier to extract, test independently, and
scale separately. The tradeoff is additional infrastructure complexity in the
shared layer to manage inter-service communication and deployment topologies.

### Relationship to GitLab Runway

Chocolate cookie and [Runway](../runway/) address different concerns in the
service deployment lifecycle. Runway is GitLab's internal tooling to manage
decoupled services deployment to all GitLab Platforms.

Chocolate Cookie pattern focuses on how internally built services are
structured, how they share infrastructure code, and how deployment topology is
decoupled from service implementation. A chocolate cookie application would
typically be deployed using Runway, with the cookie's build pipeline producing
container images that Runway's reconciler deploys. Externally built services
will be managed by Runway directly, without using the Chocolate Cookie pattern.

The two patterns are complementary: chocolate cookie provides the service
structure and shared infrastructure layer that makes service development
efficient, while Runway provides the deployment platform that makes service
operations manageable. Teams using chocolate cookie would still rely on Runway
for production deployments, secret management, and runtime infrastructure.

## Proposal

Implement "chocolate cookie pattern" with:

1. **Infrastructure Layer** - Shared glue code providing:
   - GRPC server setup.
   - HTTP server primitives.
   - Database access.
   - Other infrastructure components such as Redis, NATS, etc.
   - Migration management.
   - Configuration primitives.
   - Observability (logging, metrics, tracing).

2. **Service Isolation** - Each service as a subdirectory with:
   - Independent dependency management (except shared layer).
   - Clear API boundaries.
   - Isolated domain logic.
   - Own database schema migrations.

3. **Deployment Flexibility** - Services can run:
   - In-process (different ports, separate RPCs).
   - Separate processes.
   - Isolated environments (gVisor, Firecracker).

4. **Build Pipeline** - Unified pipeline that:
   - Builds all services.
   - Runs integration tests across services.
   - Produces deployment artifacts per topology.
   - Deploys services to staging and production environments.

## Design

### Infrastructure Layer Responsibilities

Platform maintainers provide:

- Server lifecycle management.
- Database connection primitives.
- Configuration loading and validation.
- Request tracing and correlation.
- Metric collection and export.
- Migration orchestration.
- Service discovery.
- Health check aggregation.

### Service Developer Experience

Engineers create services by:

1. Creating service directories.
2. Implementing service interface.
3. Defining API contracts.
4. Writing migrations.
5. Adding new services in merge request.

### Build Pipeline

1. **Dependency Resolution** - Per-service dependency installation,
2. **Build** - Compile all services,
3. **Unit Tests** - Run service-specific tests.
4. **Integration Tests** - Deploy separate process, run E2E tests.
5. **Artifact Generation** - Create deployment artifacts for configured topologies.
6. **Production Deployment** - Deploy services to all GitLab Platforms.

### Inter-Service Communication

Services communicate through standard network protocols. The infrastructure
layer abstracts the communication mechanism based on deployment topology.

### Migration Strategy

Database migrations run through infrastructure layer. Teams owning services also
own their database schemas. The migrations infrastructure abstracts away the
database creation and data access.

### Observability

Cookie infrastructure provides:

- Structured logging with service context.
- Distributed tracing across deployment topologies.
- Standard metrics (latency, errors, saturation).
- Service-specific metric registration.

## Alternative Solutions

### Pure Microservices

**Pros**: Maximum isolation, independent scaling, technology flexibility.
**Cons**: Operational complexity, network overhead, distributed system challenges, slower development.

### Modular Monolith

**Pros**: Simple deployment, fast development, shared infrastructure.
**Cons**: All-or-nothing deployment, no isolation at runtime, difficult to extract services.

### Service Mesh

**Pros**: Advanced traffic management, security, observability.
**Cons**: Significant operational complexity, performance overhead, requires microservices.

### Do Nothing

**Pros**: No migration cost.
**Cons**: Continued monolith scaling challenges or continued microservice operational burden.
