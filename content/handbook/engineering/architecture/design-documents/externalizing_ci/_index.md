---
title: "Externalizing CI"
status: proposed
creation-date: "2025-11-10"
authors: [ "@jburnett" ]
coach: []
approvers: [ "@fpitino", "@grzegorz" ]
owning-stage: "~devops::verify"
participating-stages: [ "~devops::verify" ]
toc_hide: true
---

{{< engineering/design-document-header >}}

## Summary

Externalizing CI transforms GitLab's pipeline execution from static, pre-materialized configurations to dynamic, programmatically-controlled workflows. By enabling CI jobs to create other jobs through a gRPC Job Service API, we provide an escape hatch from the limitations of YAML-based configuration while maintaining the simplicity of GitLab CI for straightforward use cases.

## Proposal

### Three Responsibilities Model

Today's `.gitlab-ci.yml` conflates three distinct responsibilities:

| Responsibility          | Description                                            | This Proposal                          |
|-------------------------|--------------------------------------------------------|----------------------------------------|
| **Pipeline Authoring**  | Workflow rules, conditional logic, variables expansion | A job can create pipeline jobs         |
| **Pipeline Scheduling** | Stages, needs, dependencies, DAG ordering              | A job can decide *when* to create jobs |
| **Job Execution**       | Image, environment, script, artifacts                  | (no change)                            |

This separation clarifies what can be externalized:

- The *authoring* logic that decides which jobs exist and with what configuration.
- The *scheduling* by adding to a pipeline dynamically.

The execution (what happens inside jobs) remain unchanged except for the additional capability to create jobs.

### Key Concepts

To externalize CI we need to expose additional capabilities to CI Jobs. This proposal adds a framework for capabilities called Platform Services, the first of which is the Job Creation API.

#### Platform Services

GitLab CI's existing `services:` keyword provides Docker containers to jobs (postgres, redis, etc.). Platform Services extend this concept to include GitLab-provided gRPC services accessible via local socket.

```yaml
test:
  services:
    - postgres:14         # Container service (user-provided)
    - job_creation        # Platform service (GitLab-provided)
  run:
    - name: create_test_jobs
      step: gitlab.com/my-org/test-orchestrator@v1
```

Platform Services will be provided by Step Runner as part of its core functionality. Step Runner is already being placed in *all* job environments (Linux, Windows, MacOS, Docker, shell, Kuberentes, ...) as part of the [Script-to-Steps migration](https://gitlab.com/groups/gitlab-org/-/work_items/19901). So Platform Services will be available regardless of whether jobs use the `script:` or `run:` keywords. They will work uniformly across all environments, in all CI configurations.

The `job_creation` service is one platform service. Others (signing, upload URLs, ...) follow the same pattern—declared in `services:`, provided by Step Runner, accessed via local socket or localhost.

#### The Job API

The `job_creation` platform service exposes a gRPC API on a local socket. Jobs access it by connecting to `${{ services.job_creation.path }}`:

```protobuf
service JobService {
  // Create jobs in the current pipeline (batch, idempotent)
  rpc CreateJobs(CreateJobsRequest) returns (CreateJobsResponse);

  // Query job status (non-blocking)
  rpc GetJobStatus(GetJobStatusRequest) returns (GetJobStatusResponse);

  // List jobs created by this orchestrator
  rpc ListJobs(ListJobsRequest) returns (ListJobsResponse);
}

message CreateJobsRequest {
  string request_id = 1;
  repeated JobDefinition jobs = 2;
}

message JobDefinition {
  string name = 1;
  // Step Runner's proto representation of a Job
  steprunner.SpecDefinition job = 2;
  // Job inputs
  map<string,google.protobuf.Value> inputs = 3;
  // The rest (e.g. CI Variables) is inherited from the Pipeline
}
```

`CreateJobs` is idempotent for a given `request_id` and Pipeline. If a job calls the API multiple times with the same `request_id` it will get the same response. This enables multiple execution models (long-running, replay) without API changes.

### Layered Engagement

The design follows a "simple made easy" philosophy through progressive disclosure. The system is built in layers and users engage with only the complexity they need:

#### Layer 0: Traditional CI (No Change)

```yaml
test:
  stage: test
  script: npm test

deploy:
  stage: deploy
  script: deploy.sh
```

Simple pipelines remain simple. No changes required.

#### Layer 1: Partially Dynamic CI

```yaml
test:
  stage: test
  services:
    - job_creation
  run:
    - name: create_test_jobs
      step: gitlab.com/my-org/test-orchestrator@v1

deploy:
  stage: deploy
  script: ./deploy.sh
```

The `test` job uses the `job_creation` platform service to create test jobs dynamically. The `deploy` job is plain YAML. Static and dynamic jobs coexist.

#### Layer 2: Fully Dynamic Pipeline Creation

```yaml
.init:
  services:
    - job_creation
  run:
    - name: auto_devops
      step: gitlab.com/steps/ai-auto-devops@v1
```

The `.init` job runs the `ai-auto-devops` step (for example) which analyzes the project and generates the rest of the pipeline jobs, then finishes.

#### Layer 3: Fully Dynamic Pipeline Orchestration

```yaml
.init:
  services:
    - job_creation:
  run:
    - name: python_pipeline
      step: gitlab.com/my-org/python-pipeline@v1
```

The `.init` job runs the `python-pipeline` step (for example) which runs a custom pipeline defined in Python code. The step creates initial jobs, waiting for their completion in order to decide which additional jobs to create.

```python
def pipeline(job_service):
    test_result = create_and_wait("run-tests")
    if test_result.failed:
        create_job("diagnose-failures", runner_id=test_result.runner_id)
    else:
        create_job("deploy-production")
```

```yaml
spec: {}
---
exec:
  command: [
    python3,
    "${{ step_dir }}/pipeline.py",
    "--job-service",
    "${{ services.job_service.path }}"
  ]
```

### Use Cases

#### The 10,000-Line YAML Problem

Declarative CI has a scalability ceiling. What starts as simple configuration evolves into a programming language implemented in YAML—with control flow, abstraction layers, includes, and inheritance patterns.

This proposal provides an incremental escape hatch: teams can start with simple YAML, extract complex sections to orchestrator jobs as needed, and eventually move to fully programmable pipelines. The path from "simple config" to "real code" becomes gradual, not cliff-like.

#### Local Pipeline Development

One of the most requested and missing features: the ability to develop and debug CI pipelines locally.

With externalized CI, the same pipeline generation code runs locally and in production. The only difference is the Job Service implementation. When developing a pipeline locally, Step Runner will provide a "loopback" service which runs all jobs as another `Run()` request. This bypasses GitLab entirely removing the need to run a local GitLab instance or stub out the GitLab APIs.

#### AI-Powered CI

As AI agents become more capable, they need programmatic interfaces to systems—not YAML templates. Externalized CI provides a natural API for agents to:

- Generate pipelines based on code analysis
- Adapt pipelines based on test results
- Create optimized job graphs dynamically

This positions GitLab CI for a future where agents can seamlessly plug into and create pipelines.

#### Third-Party Integration & Extensibility

Large customers increasingly want to mix and match: bring their own CD system, integrate specialized CI tools, or connect to existing build infrastructure. GitLab CI needs to be a platform, not just a product.

This is the Kubernetes model: provide an integrated solution as the default, but expose a layered architecture that enables customization, expansion, and connection. Customers who need it can go deep; those who don't never see the complexity.

### Relationship to Other Projects

This proposal builds on two projects in active development: [Job Router](../runner_job_router/) (Runner Core team) for routing and admission control, and [Steps](../gitlab_steps/) (Functions Platform team) for modular job decomposition. Together, they create a layered architecture with well-defined extension points:

- **Job Router**: Hook into job routing, admission control, and now job creation
- **Steps**: Modular, composable execution units
- **External CI**: Programmable pipeline creation and orchestration

## Technical Design

### Core Components

```text
┌──────────────────────────────────────────────────────────────┐
│                      GitLab Rails                            │
│  - Accepts job creation requests from Job Router (KAS)       │
│  - Maintains pipeline and job state                          │
│  - Handles both static and dynamic jobs uniformly            │
└──────────────────────────────────────────────────────────────┘
                        ▲
                        │ Job Creation API (POST)
                        │
┌──────────────────────────────────────────────────────────────┐
│                    Job Router (KAS)                          │
│  - Central control point for all job traffic                 │
│  - Calls admission controllers before creating jobs          │
│  - Only Job Router (KAS) can create jobs (enforced)          │
└──────────────────────────────────────────────────────────────┘
                        ▲
                        │ Agent Connect (bidirectional)
                        │
┌─────────────────────────────────────────────────────────────────────┐
│                    GitLab Runner                                    │
│  - Receives jobs from Job Router, sends job creation requests up    │
│  - Calls AttachServices(job_id) to handle service requests          │
│  - Forwards requests to Job Router, relays responses to Step Runner │
└─────────────────────────────────────────────────────────────────────┘
                        │
                        │ AttachServices (bidirectional)
                        ▼
┌──────────────────────────────────────────────────────────────┐
│                     Step Runner                              │
│  - Hosts platform services on local gRPC sockets             │
│  - Job accesses via ${{ services.job_creation.path }}        │
│  - Sends service requests up to Runner via AttachServices    │
│                                                              │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐        │
│  │ Job Creation │  │   Signing    │  │ Upload URLs  │        │
│  └──────────────┘  └──────────────┘  └──────────────┘        │
└──────────────────────────────────────────────────────────────┘
                        ▲
                        │ Local gRPC socket
                        │
┌──────────────────────────────────────────────────────────────┐
│                   Orchestrator Job                           │
│  - Calls CreateJobs on the Job Creation service              │
│  - No auth needed (local socket, job context implied)        │
└──────────────────────────────────────────────────────────────┘
```

Job creation requests flow *upward* from the orchestrator job through each layer to Rails. Each layer can validate and enforce policies.

## Design Rationale

### Why gRPC Services in Job Environments?

- **Language agnostic**: Any language with gRPC support can orchestrate pipelines
- **Secure by default**: Local Unix socket access only, no network exposure
- **Composable**: Services can be mixed and matched as needed
- **Debuggable**: Standard tooling works with gRPC services
- **Consistent pattern**: GitLab Runner uses Unix sockets for local services throughout—Step Runner's own service endpoint, the Nesting service for macOS VMs, etc. This follows established conventions in the codebase.

### Why Route Through KAS, Not Direct to Rails?

An easier approach would be a Rails REST API that jobs call directly. However, routing through KAS provides critical capabilities:

**Central Control Point**: All job traffic flows through KAS—both jobs dispatched to runners and jobs created by runners. This makes KAS the natural location for:

- Policy enforcement via Admission Controllers and OPA
- Entitlement and quota checking
- Autoscaling signal aggregation
- Audit logging of all job operations

**Local Pipeline Execution**: The Job API is an abstraction, not a Rails client. Step Runner provides the implementation:

```text
CI Execution:
  Orchestrator → Step Runner → Runner → KAS → Rails

Local Execution:
  Orchestrator → Step Runner → [loopback implementation]
```

In CI, Step Runner routes job creation through Runner to KAS to Rails. Locally, Step Runner provides a loopback implementation that runs created jobs on the same machine. **The orchestrator code is identical in both cases.**

This enables:

- Testing pipeline logic locally without GitLab access
- Debugging orchestrators with real job execution
- Simulating pipelines without network connectivity
- Customers running pipelines in air-gapped environments

The question isn't "Rails API vs. KAS"—it's "coupled to GitLab vs. portable abstraction."

### Why Build on Steps?

Steps provide the consistent execution model that makes this possible. They already support delegation, debugging, and service injection. We're not inventing new concepts—we're connecting existing ones.

## Security & Compliance

Dynamic job creation introduces supply chain risks that require careful mitigation:

### Supply Chain Protection

A compromised CI component, include, or container image could alter the pipeline at runtime with unauthorized logic. Mitigations:

- **Single Orchestrator Level**: Jobs created by orchestrator jobs cannot themselves create jobs. This prevents fork bombs and limits the blast radius of compromised components.
- **Dependency Locking**: Pipeline dependencies can be captured in a lock file with checksums. While we cannot fully predict which steps an orchestrator will use, we can guarantee they fall within an approved dependency graph.
- **Controlled Channel**: Jobs cannot create other jobs directly via API. All job creation flows through Runner to KAS (the Job Router), providing a central enforcement point.

### Pipeline Execution Policy Integration

[Pipeline Execution Policies](https://docs.gitlab.com/user/application_security/policies/pipeline_execution_policies/) (PEP) inject compliance jobs into pipelines at creation time. This continues to work with externalized CI:

**The Model:**

1. Pipeline creation happens normally in Rails—even if the pipeline contains only an orchestrator job
2. **PEP applies once at this point**: injecting `.pipeline-policy-pre` jobs, setting/overriding variables
3. The orchestrator job starts only after PEP has been applied
4. When the orchestrator creates jobs via the Job API, jobs are added to the existing pipeline
5. Created jobs inherit variables from the parent pipeline—they cannot override compliance-set values

**Why This Works:**

| Concern | How It's Addressed |
|---------|-------------------|
| Pre-execution gates | `.pipeline-policy-pre` runs before orchestrator starts |
| Variable enforcement | Orchestrator inherits locked variables, cannot escape them |
| Audit trail | Created jobs are tracked in the pipeline |

**Limitation:** PEP cannot inspect pipeline structure today (it's static YAML injection). Structure-aware policies like "inject security scan before every deploy" require the runtime policy approach below.

### Policy Enforcement via Job Router

The [Job Router](../runner_job_router/) mediates all job traffic, providing three enforcement points:

```text
                    ┌─────────────────────────────────────┐
                    │            Job Router (KAS)         │
                    │                                     │
Jobs to Runner ────►│  ► Admission Controller             │────► Runner
                    │  ► OPA Policy Evaluation            │
                    │                                     │
Job Creation    ◄───│  ► Policy on created jobs           │◄─── Runner
(from orchestrator) │  ► Variable validation              │
                    │  ► Structure-aware rules            │
                    └─────────────────────────────────────┘
```

**Three enforcement points:**

1. **Jobs entering queue** - validate job definitions before scheduling
2. **Jobs dispatched to runner** - enforce runner selection policies
3. **Jobs created by orchestrator** - validate dynamically created jobs against policy

This enables runtime policies that PEP cannot express:

- "All jobs must have variable X set to Y" (even dynamically generated variables)
- "No job may run on runner tag Z without approval"
- "Jobs creating jobs tagged `deploy` must include a preceding security scan"

**Implementation:** Admission Controllers for programmatic validation, OPA/Rego for declarative policy rules. This is why job creation flows through KAS rather than directly to Rails—central policy enforcement.

### Ambient Credentials

The [Ambient Credentials proposal](https://gitlab.com/gitlab-org/architecture/auth-architecture/design-doc/-/blob/main/proposals/004-ambient-credentials-in-ci.md) addresses CI job token risks by ensuring the job never directly possesses the token. This applies equally to orchestrator jobs—they don't have special credentials, only the ability to call the Job Service through the controlled channel.

## Constraints & Limits

### Bulk Jobs API

Job creation must support batch operations. Creating N jobs should not require N API calls. The API accepts arrays of job definitions:

- Reduces network round-trips for large pipelines
- Enables atomic validation (dependency cycles, stage ordering)
- Leverages pipeline-level caching in Rails

### Job Creation Quota

Entitlement checking at the KAS layer can enforce:

- Maximum jobs per pipeline
- Maximum jobs per orchestrator invocation
- Rate limiting on job creation requests

### Recursive Job Creation Prohibited

Jobs created via `job_creation` cannot themselves have the `job_creation` service. This prevents fork bombs and limits blast radius.

Enforcement happens at Step Runner: the `job_creation` service rejects any `CreateJobs` request that includes `job_creation` in the services list. The constraint is enforced early, at the source of the request.

## Conclusion

Externalizing CI is not about replacing YAML—it's about providing an escape hatch when YAML isn't enough. By enabling jobs to create other jobs through a simple service API, we transform CI from a static configuration system into a dynamic, programmable platform. Simple pipelines remain simple, while complex orchestration becomes possible, debuggable, and maintainable.

## References

### GitLab Architecture

- [GitLab Steps Design](../gitlab_steps/)
- [Job Router Design](../runner_job_router/)
- [Script-to-Steps Migration](https://gitlab.com/groups/gitlab-org/-/work_items/19901) - Transparently runs all jobs via Step Runner
- [Step Runner Repository](https://gitlab.com/gitlab-org/step-runner)
- [CI/CD Steps Documentation](https://docs.gitlab.com/ci/steps/)
- [Debug API Design](https://gitlab.com/gitlab-org/step-runner/-/merge_requests/168)

### Prior Art

- [Generic Job API Issue #328489](https://gitlab.com/gitlab-org/gitlab/-/issues/328489) - Previous proposal for running compute tasks via API
- [Bazel Remote Execution API](https://github.com/bazelbuild/remote-apis) - Industry standard for distributed build execution; future integration target

### Background

- [GitLab CI Complexity Discussion](https://gitlab.zoom.us/rec/share/TZ7LCapGi7kOXTF0Df7Qk220Dt5rgRW9UEpLq64U45HXCZ3EYMqMRdVy1RraKvfE.3RevUJrJVYx61WkQ)
- [Modern CI Complexity Analysis](https://gregoryszorc.com/blog/2021/04/07/modern-ci-is-too-complex-and-misdirected/)

## Appendix: Open Questions

The following questions require further exploration and will be addressed in subsequent revisions:

### Architecture & Implementation

- **Rails API specification**: What specific Rails API changes are needed to support job creation from KAS?
- **Platform services architecture**: How are platform services declared, discovered, and provided? (Separate proposal needed)

### User Experience

- **UI/UX for dynamic pipelines**: How are dynamically created jobs visualized? How is progress shown when pipeline structure is unknown upfront?

### Compliance & Security

- **Audit trail**: How are dynamically created jobs tracked for compliance auditing?

### Scalability & Adoption

- **Performance at GitLab.com scale**: Will the Job Creation API handle the load of large customers?
- **User adoption validation**: Will users embrace programmatic CI, or will they continue demanding more powerful YAML?
- **Parallel architecture maintenance**: Are we committing to maintaining both static YAML and dynamic orchestration indefinitely?
