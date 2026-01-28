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
- Some of the *scheduling* by adding job to a pipeline dynamically.

The *execution* (what happens inside jobs) remain unchanged except for the additional capability to create jobs.

### Key Concepts

To externalize CI we need to expose additional capabilities in the job environment. This proposal adds a framework for such capabilities called Platform Services, the first of which is the Job Creation API.

#### Platform Services

GitLab CI's existing `services:` keyword provides Docker containers to jobs (postgres, redis, etc.). Platform Services extend this concept to include GitLab-provided gRPC services accessible via local socket or localhost.

```yaml
test:
  services:
    - postgres:14         # Container service (user-provided)
    - job_creation        # Platform service (GitLab-provided)
  run:
    - name: create_test_jobs
      func: gitlab.com/my-org/test-orchestrator@v1
```

Platform Services will be provided by Step Runner as part of its core functionality. Step Runner is already being transparently placed into *all* job environments (Linux, Windows, MacOS, Docker, shell, Kuberentes, ...) and running all jobs as part of the [Script-to-Steps migration](https://gitlab.com/groups/gitlab-org/-/work_items/19901). So Platform Services will be available regardless of whether jobs use the `script:` or `run:` keywords. They will work uniformly across all environments, in all CI configurations.

The `job_creation` service is one platform service. Others (signing, upload URLs, ...) follow the same pattern—declared in `services:`, provided by Step Runner, accessed via local socket or localhost.

#### The Job API

The `job_creation` service exposes a gRPC API on a local socket. Jobs access it by connecting to `${{ services.job_creation.path }}`:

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

This design uses progressive disclosure. The system is built in layers and users engage with only the complexity they need:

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

#### Layer 1: Partial Dynamic CI

```yaml
test:
  stage: test
  services:
    - job_creation
  run:
    - name: create_test_jobs
      func: gitlab.com/my-org/test-orchestrator@v1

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
      func: gitlab.com/functions/ai-auto-devops@v1
```

The `.init` job runs the `ai-auto-devops` function (for example) which analyzes the project and generates the rest of the pipeline jobs, then finishes.

#### Layer 3: Fully Dynamic Pipeline Orchestration

```yaml
.init:
  services:
    - job_creation
  run:
    - name: python_pipeline
      func: gitlab.com/my-org/python-pipeline@v1
```

The `.init` job runs the `python-pipeline` function (for example) which runs a custom pipeline defined in Python code. The function creates an initial job, waiting for its completion in order to decide which additional jobs to create.

`pipeline.py`:

```python
def pipeline(job_service):
    test_result = create_and_wait("run-tests")
    if test_result.failed:
        create_job("diagnose-failures", job_id=test_result.job_id)
    else:
        create_job("deploy-production")
```

`func.yml`:

```yaml
spec: {}
---
exec:
  command: [
    python3,
    "${{ func_dir }}/pipeline.py",
    "--job-service",
    "${{ services.job_creation.path }}"
  ]
```

Fully dynamic pipeline orchestration requires the orchestrating job to continue running as long as the pipeline is running. This can be made more efficient by running many orchestrators concurrently on a dedicated runner, by using very lightweight runners (e.g. WASM-based) or by "replay" and rerunning the orchestrator job after each wave of jobs completes. This is why the Job API's `CreateJobs` was designed to be idempotent, similar to the AWS Flow Framework. None of this is necessary yet; it's just here to show we have room to grow.

### Use Cases

#### The 10,000-Line YAML Problem

Declarative CI has a scalability ceiling. What starts as simple configuration evolves into a programming language implemented in YAML—with control flow, abstraction layers, includes, and inheritance patterns. See for example the `gitlab-org/gitlab` pipeline!

This proposal provides an incremental escape hatch: teams can start with simple YAML, extract complex sections to orchestrator jobs as needed, and eventually move to fully programmable pipelines. The path from "simple config" to dynamic or "real code" becomes gradual.

#### Local Pipeline Development

One of the most requested and missing features: the ability to develop and debug CI pipelines locally.

With externalized CI, the same pipeline generation code runs locally and in production. The only difference is the Job Service implementation. When developing a pipeline locally, Step Runner will provide a "loopback" service which runs all jobs as another `Run()` request on itself. This bypasses GitLab entirely removing the need to run a local GitLab instance or stub out the GitLab APIs. All jobs are going to be running on Step Runner anyway!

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

This proposal builds on two projects in active development: [Job Router](../runner_job_router/) (Runner Core team) for routing and admission control, and [GitLab Functions](../gitlab_steps/) (Functions Platform team) for modular job decomposition. Together, they create a layered architecture with well-defined extension points:

- **Job Router**: Hook into job routing, admission control, and now job creation
- **GitLab Functions**: Modular, composable execution units
- **External CI**: Programmable pipeline creation and orchestration

## Technical Design

### Core Components

```text
┌──────────────────────────────────────────────────────────────┐
│                      GitLab Rails                            │
│  - Accepts job creation requests from Job Router.            │
│  - Maintains pipeline and job state                          │
│  - Handles both static and dynamic jobs uniformly            │
└──────────────────────────────────────────────────────────────┘
                        ▲
                        │ Job Creation API (POST)
                        │
┌──────────────────────────────────────────────────────────────┐
│                    Job Router                                │
│  - Central control point for all job traffic                 │
│  - Calls admission controllers before creating jobs          │
│  - Only Job Router can create jobs (enforced)                │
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
- **Consistent pattern**: GitLab Runner uses Unix sockets and localhost for local services throughout (Step Runner's own service endpoint, the Nesting service for macOS VMs, etc). This follows established conventions in the codebase.

### Why Route Through Job Router, Not Direct to Rails?

An easier approach would be a Rails REST API that jobs call directly. However, routing through the Job Router provides critical capabilities:

**Central Control Point**: All job traffic flows through Job Router—both jobs dispatched to runners and jobs created by runners. This makes Job Router the natural location for:

- Policy enforcement via Admission Controllers and OPA
- Entitlement and quota checking
- Autoscaling signal aggregation
- Audit logging of all job operations

### What about Pipeline Execution Policies?

[Pipeline Execution Policies](https://docs.gitlab.com/user/application_security/policies/pipeline_execution_policies/) (PEP) inject compliance jobs into pipelines at creation time. This continues to work with externalized CI:

**The Model:**

1. Pipeline creation happens normally in Rails—even if the pipeline contains only an orchestrator job
2. **PEP applies once at this point**: injecting `.pipeline-policy-pre` jobs, setting/overriding variables
3. The orchestrator job starts only after PEP has been applied
4. When the orchestrator creates jobs via the Job API, jobs are added to the existing pipeline
5. Created jobs inherit variables from the parent pipeline—they cannot override compliance-set values

**Why This Works:**

| Concern              | How It's Addressed                                         |
|----------------------|------------------------------------------------------------|
| Pre-execution gates  | `.pipeline-policy-pre` runs before orchestrator starts     |
| Variable enforcement | Orchestrator inherits locked variables, cannot escape them |
| Audit trail          | Created jobs are tracked in the pipeline                   |

### Local Pipeline Execution

The Job API is an abstraction, not a Rails client. Step Runner provides the implementation:

```text
CI Execution:
  Orchestrator → Step Runner → Runner → Job Router → Rails

Local Execution:
  Orchestrator → Step Runner → [loopback implementation]
```

In CI, Step Runner routes job creation through Runner to Job Router to Rails. Locally, Step Runner provides a loopback implementation that runs created jobs on the same machine. The orchestrator code is identical in both cases.

## Security & Compliance

Dynamic job creation introduces supply chain risks that require careful mitigation:

### Supply Chain Protection

A compromised CI component, include, or container image could alter the pipeline at runtime with unauthorized logic. Mitigations:

- **Dependency Locking**: Pipeline dependencies can be captured in a lock file with checksums. While we cannot fully predict which functions an orchestrator will use, we can guarantee they fall within an approved dependency graph. This is already something we [plan for GitLab Functions](https://gitlab.com/groups/gitlab-org/-/epics/17120).
- **Controlled Channel**: Jobs cannot create other jobs directly via API. All job creation flows through Runner to the Job Router, providing a central enforcement point.

## Constraints & Limits

### Bulk Jobs API

Job creation must support batch operations. Creating N jobs should not require N API calls. The API accepts arrays of job definitions:

- Reduces network round-trips for large pipelines
- Enables atomic validation (dependency cycles, stage ordering)

### Job Creation Quota

Entitlement checking at the Runner and Job Router layers can enforce:

- Maximum jobs per pipeline
- Maximum jobs per orchestrator invocation
- Rate limiting on job creation requests

### Recursive Job Creation Prohibited

Jobs created via `job_creation` cannot themselves have the `job_creation` service. This prevents fork bombs and limits blast radius.

Enforcement happens at Step Runner: the `job_creation` service rejects any `CreateJobs` request that includes `job_creation` in the services list. The constraint is enforced early, at the source of the request.

## Conclusion

Externalizing CI is about providing an escape hatch when YAML isn't enough. By enabling jobs to create other jobs through a Platform Service API, we transform CI from a static configuration system into a dynamic, programmable platform.

## References

### GitLab Architecture

- [GitLab Functions Design](../gitlab_steps/)
- [GitLab Steps Documentation](https://docs.gitlab.com/ci/steps/)
- [Job Router Design](../runner_job_router/)
- [Script-to-Steps Migration](https://gitlab.com/groups/gitlab-org/-/work_items/19901) - Transparently runs all jobs via Step Runner
- [Step Runner Repository](https://gitlab.com/gitlab-org/step-runner)
- [Debug API Design](https://gitlab.com/gitlab-org/step-runner/-/merge_requests/168)

### Prior Art

- [Generic Job API Issue #328489](https://gitlab.com/gitlab-org/gitlab/-/issues/328489) - Previous proposal for running compute tasks via API
- [Bazel Remote Execution API](https://github.com/bazelbuild/remote-apis) - Industry standard for distributed build execution; future integration target

### Background

- [GitLab CI Complexity Discussion](https://gitlab.zoom.us/rec/share/TZ7LCapGi7kOXTF0Df7Qk220Dt5rgRW9UEpLq64U45HXCZ3EYMqMRdVy1RraKvfE.3RevUJrJVYx61WkQ)
- [Modern CI Complexity Analysis](https://gregoryszorc.com/blog/2021/04/07/modern-ci-is-too-complex-and-misdirected/)

## Appendix: Open Questions

The following questions require further exploration and will be addressed in subsequent revisions:

### User Experience

- **UI/UX for dynamic pipelines**: How are dynamically created jobs visualized? How is progress shown when pipeline structure is unknown upfront?
