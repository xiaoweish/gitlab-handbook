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

## Overview

GitLab CI has reached a complexity inflection point. Our own `.gitlab-ci.yml` file exemplifies the problem—it has become a programming language implemented in YAML, complete with control flow, abstraction layers, and debugging nightmares. Teams across GitLab build external systems to work around CI limitations rather than extending the platform itself.

This design introduces a Job Service that allows jobs to programmatically create other jobs during pipeline execution. This simple capability unlocks profound architectural flexibility: pipelines can adapt based on runtime conditions, developers can debug CI logic interactively, and complex orchestration can be written in real programming languages—all while keeping simple pipelines simple.

The solution builds on our Step Runner architecture, exposing job creation as a local gRPC service within the job environment itself, turning pipeline materialization into just another debuggable, testable, evolvable piece of code.

## Motivation

### The Complexity Crisis

**GitLab's Own Pipeline**: Our `.gitlab-ci.yml` has become nearly unmanageable, requiring specialized knowledge to modify safely. The DevEx team builds external systems for flaky test detection. The AppSec team creates separate compliance enforcement tools. Each team solves the same problem differently because the platform doesn't provide adequate escape hatches.

**Static Materialization Limits**: All jobs must be defined upfront during pipeline creation. This leads to:

- Thousands of jobs created "just in case" they might run
- Complex conditional rules that are impossible to debug
- No ability to adapt pipelines based on intermediate results
- Wasted resources from materializing jobs that never execute

**The Debugging Desert**: CI development follows a painful commit-push-wait-fail-repeat cycle. There's no way to test configurations locally, set breakpoints in pipeline logic, or understand why certain jobs do or don't run.

### The Opportunity

By making one architectural change—allowing jobs to create other jobs—we enable:

- Pipeline logic in any programming language
- Interactive CI development with real debuggers
- Just-in-time job creation based on actual conditions
- Gradual migration from YAML complexity to programmatic clarity

### Use Cases

#### The 10,000-Line YAML Problem

GitLab's own `.gitlab-ci.yml` demonstrates the scalability ceiling of declarative-only CI. What starts as simple configuration evolves into a programming language implemented in YAML—with control flow, abstraction layers, includes, and inheritance patterns that require specialized knowledge to modify safely.

This proposal provides an incremental escape hatch: teams can start with simple YAML, extract complex sections to orchestrator jobs as needed, and eventually move to fully programmable pipelines. The path from "simple config" to "real code" becomes gradual, not cliff-like.

#### Local Pipeline Development

One of the most requested and missing features: the ability to develop and debug CI pipelines locally. Today, CI development follows a painful commit-push-wait-fail-repeat cycle.

With externalized orchestration, the same code runs locally and in CI. Developers can:

- Run orchestration logic on their laptop with real job execution (via loopback)
- Set breakpoints and step through pipeline decisions
- Test with different variable combinations without pushing
- Iterate in seconds, not minutes

#### AI-Powered CI

As AI agents become more capable, they need programmatic interfaces to systems—not YAML templates. Externalized CI provides a natural API for agents to:

- Generate pipelines based on code analysis
- Adapt pipelines based on test results
- Create optimized job graphs dynamically

This positions GitLab CI for the agentic future where pipelines are generated, not authored.

#### Third-Party Integration & Extensibility

Large customers increasingly want to mix and match: bring their own CD system, integrate specialized CI tools, or connect to existing build infrastructure. GitLab CI needs to be a platform, not just a product.

This proposal, combined with [Job Router](../runner_job_router/) (routing, admission control) and [Steps](../gitlab_steps/) (modular execution), creates a layered architecture with well-defined extension points:

- **Job Router**: Hook into job routing, admission control, and now job creation
- **Steps**: Modular, composable execution units
- **External CI**: Programmable pipeline creation

This is the Kubernetes model: provide an integrated solution as the default, but expose a layered architecture that enables customization, expansion, and connection. Customers who need it can go deep; those who don't never see the complexity.

## Proposal

### The Core Idea: Jobs Creating Jobs

The fundamental capability is simple: allow CI jobs to create other CI jobs through a gRPC Job Service API.

This single primitive unlocks profound flexibility. Instead of building every orchestration pattern into GitLab CI syntax, we provide the building block that lets users construct their own patterns. Complex pipelines become programs—debuggable, testable, and maintainable.

### Three Responsibilities Model

Today's `.gitlab-ci.yml` conflates three distinct responsibilities:

| Responsibility | Description | This Proposal |
|----------------|-------------|---------------|
| **Pipeline Authoring** | Workflow rules, conditional logic, variables expansion | Externalizable via Job Service API |
| **Pipeline Scheduling** | Stages, needs, dependencies, DAG ordering | Remains in GitLab Rails |
| **Job Execution** | Image, environment, script, artifacts | Handled by Steps/CI Functions |

This separation clarifies what we're externalizing: the *authoring* logic that decides which jobs exist and with what configuration. The scheduling (how jobs relate and when they run) and execution (what happens inside jobs) remain unchanged.

### Layered Engagement

The design follows a "simple made easy" philosophy through progressive disclosure. Users engage with only the complexity they need:

#### Layer 0: Traditional CI (No Change)

```yaml
test:
  script: npm test

deploy:
  script: deploy.sh
```

Simple pipelines remain simple. No changes required.

#### Layer 1: Embedded Orchestration

```yaml
generate-tests:
  run:
    - name: discover_and_create_tests
      step: gitlab.com/my-org/test-orchestrator@v1  # Creates test jobs dynamically
```

Complex sections can be externalized while keeping the rest in YAML.

#### Layer 2: Full Externalization

```yaml
.init:
  stage: .pre
  run:
    - name: orchestrate_entire_pipeline
      step: github.com/myorg/pipeline-orchestrator@v2
      inputs:
        strategy: progressive
        config: pipeline.config.json
```

Entire pipeline logic moves to code for maximum flexibility.

#### Layer 3: Interactive Development

Connect to a running orchestrator job via Debug API:

```bash
$ step-runner debug --job-id abc123
Connected to orchestrator job

> jobs = discover_test_files("./tests")
> for job in jobs:
>   result = create_job(name=f"test-{job.name}", steps=job.steps)
>   print(f"Created: {result.job_id}")
```

REPL-driven CI development becomes possible.

## Technical Design

### System Evolution

```text
Current State:
GitLab Rails → Pipeline Processor → Static Jobs → Runner → Execution
             (all jobs materialized upfront)

Target State:
GitLab Rails → Orchestrator Job → Job Service → Dynamic Jobs → Execution
             (minimal bootstrap)  (creates jobs)  (created as needed)
```

### Core Components

```text
┌─────────────────────────────────────────────────────────────┐
│                     GitLab Rails                             │
│  - Accepts job creation requests via API                     │
│  - Maintains pipeline and job state                          │
│  - Handles both static and dynamic jobs uniformly            │
└───────────────────────┬─────────────────────────────────────┘
                        │ Job Creation API
                        │
┌───────────────────────▼─────────────────────────────────────┐
│                   GitLab Runner                              │
│  - Executes orchestrator jobs                                │
│  - Bridges job creation requests to Rails                    │
│  - Provides service connections to Step Runner               │
└───────────────────────┬─────────────────────────────────────┘
                        │ Service Bridge
                        │
┌───────────────────────▼─────────────────────────────────────┐
│                    Step Runner                               │
│  - Exposes Job Service as local gRPC socket                  │
│  - Executes steps in job environment                         │
│  - Integrates with Debug Service for interactive development │
│                                                              │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐      │
│  │ Job Service  │  │Debug Service │  │ Other Services│      │
│  └──────────────┘  └──────────────┘  └──────────────┘      │
└─────────────────────────────────────────────────────────────┘
```

### The Job Service API

A simple gRPC service available within any job environment:

```protobuf
service JobService {
  // Create a new job in the current pipeline
  rpc CreateJob(CreateJobRequest) returns (CreateJobResponse);
  
  // Query job status
  rpc GetJobStatus(GetJobStatusRequest) returns (GetJobStatusResponse);
  
  // Wait for job completion
  rpc WaitForJob(WaitForJobRequest) returns (WaitForJobResponse);
}

message CreateJobRequest {
  string name = 1;
  repeated Step steps = 2;
  map<string,string> variables = 3;
  JobRequirements requirements = 4;
}
```

### Execution Mechanics

#### Execution Model: Layered Approach

The Job API and orchestrator execution model are separate concerns that should be addressed in layers:

**Layer 1: Idempotent Job API**

The foundation is an idempotent Job API:

```protobuf
service JobService {
  // Idempotent: returns existing job if already created
  rpc CreateJob(CreateJobRequest) returns (CreateJobResponse);

  // Non-blocking status query
  rpc GetJobStatus(GetJobStatusRequest) returns (GetJobStatusResponse);

  // List jobs created by this orchestrator
  rpc ListJobs(ListJobsRequest) returns (ListJobsResponse);
}
```

Higher-level primitives (`wait_for()`, `wait_all()`) are built on top of these. The idempotency of `CreateJob` is critical—it enables multiple execution models without the API needing to know which one is in use.

**Layer 2: Orchestrator Execution Models**

Different models trade off simplicity vs. efficiency:

| Model | How It Works | Constraints | Efficiency |
|-------|--------------|-------------|------------|
| **Long-running** | Orchestrator runs continuously, polls/waits for jobs | None | Runner occupied while waiting |
| **Replay** | Re-run from scratch on each event, cached results for existing jobs | Must be deterministic | Runner only used when active |
| **Explicit state** | Serialize state on exit, deserialize on resume | Must design state schema | Runner only used when active |

**Recommended Approach:**

1. **Start with long-running model.** Simplest to implement and debug. No new infrastructure needed. Orchestrator jobs are lightweight (just making decisions), so the efficiency cost is acceptable for most pipelines.

2. **Idempotent API enables future optimization.** Because `CreateJob` returns the existing job if already created, users can adopt the replay pattern voluntarily—accepting the determinism constraint and wiring up re-triggers via webhooks or manual jobs.

3. **Productize replay if demand emerges.** If replay becomes common, add an "orchestrator job type" that automatically re-triggers when child jobs complete. But validate the pattern in practice first.

This layered approach lets us ship value quickly (long-running orchestrators work immediately) while leaving the door open for efficiency optimizations (replay model) without requiring them.

#### Static vs Dynamic Full Externalization

Full externalization can operate in two modes:

**Static Full Externalization**: The orchestrator job runs in `.pre` stage and creates the entire pipeline DAG at once. All jobs are materialized before any execute. This provides full visibility into the pipeline structure upfront and integrates cleanly with existing dependency management.

**Dynamic Full Externalization**: The orchestrator creates an initial bootstrap of jobs, then continues running and appending jobs based on results. Jobs are created progressively as the pipeline executes. This enables truly adaptive pipelines but requires more sophisticated progress visualization.

Both modes use the same Job Service API. The difference is in when and how often the orchestrator calls it.

#### CI/CD Inputs and Dynamic Jobs

[CI/CD Inputs](https://docs.gitlab.com/ci/inputs/) (`spec:inputs`) are evaluated at job execution time, not pipeline creation time. This is their defining characteristic—input expressions are resolved by Runner or Step Runner when the job is picked up, using the job's execution context.

This works naturally with dynamic job creation:

```python
def orchestrate():
    # Orchestrator creates jobs with unbound expressions
    create_job("deploy",
        inputs={
            "environment": "${{ pipeline.variables.DEPLOY_ENV }}",
            "version": "${{ needs.build.outputs.version }}"
        }
    )
```

The orchestrator builds job *definitions*, not resolved values. When the created job is picked up by a runner:

1. Job definition + context are sent to Runner
2. Runner/Step Runner evaluates input expressions
3. Job executes with resolved values

This means orchestrators can create jobs with expressions referencing:

- Pipeline variables
- Outputs from other jobs (including jobs not yet created)
- Any context available at job execution time

No special input propagation is needed—the existing evaluation model handles it.

### Integration Points

#### With Step Runner

- Job Service runs as a downward service in Step Runner
- Steps can discover and connect to the service via environment metadata
- Debug API enables breakpoint debugging of orchestration logic

#### With GitLab Rails

- New API endpoints for dynamic job creation
- Pipeline state management handles mixed static/dynamic jobs
- Job parent-child relationships track orchestration lineage

#### With Job Router (Future)

- Dynamic jobs participate in intelligent routing decisions
- Orchestrator jobs can request locality for data-intensive pipelines
- Priority and cost optimization apply to both static and dynamic jobs

## Design Rationale

### Why gRPC Services in Job Environments?

- **Language agnostic**: Any language with gRPC support can orchestrate pipelines
- **Secure by default**: Local Unix socket access only, no network exposure
- **Composable**: Services can be mixed and matched as needed
- **Debuggable**: Standard tooling works with gRPC services
- **Consistent pattern**: GitLab Runner uses Unix sockets for local services throughout—Step Runner's own service endpoint, the Nesting service for macOS VMs, etc. This follows established conventions in the codebase.

### Why Route Through KAS, Not Direct to Rails?

A simpler approach would be a Rails REST API that jobs call directly. However, routing through KAS provides critical capabilities:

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

### How Does This Preserve Simplicity?

Users only engage with the complexity they need:

- Simple scripts stay as simple scripts
- Complex logic can be extracted to orchestrator jobs
- The platform provides both the floor (easy things) and ceiling (hard things possible)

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
2. PEP applies at this point: injecting `.pipeline-policy-pre` jobs, setting/overriding variables
3. The orchestrator job starts only after PEP has been applied
4. When the orchestrator creates jobs via the Job API, each batch becomes a **lightweight child pipeline**
5. Child pipelines inherit variables from the parent—they cannot override compliance-set values
6. The UI presents all dynamic children as a unified view (labeled "dynamic" rather than "child")

**Why This Works:**

| Concern | How It's Addressed |
|---------|-------------------|
| Pre-execution gates | `.pipeline-policy-pre` runs before orchestrator starts |
| Variable enforcement | Orchestrator inherits locked variables, cannot escape them |
| Audit trail | Each child pipeline is a real database entity |
| UI clarity | Dynamic jobs smooshed into unified stage-aligned view |

**Limitation:** PEP cannot inspect pipeline structure today (it's static YAML injection). Structure-aware policies like "inject security scan before every deploy" require the runtime policy approach below.

### Policy Enforcement via Job Router

The [Job Router](../runner_job_router/) mediates all job traffic, providing three enforcement points:

```text
                    ┌─────────────────────────────────────┐
                    │            Job Router (KAS)         │
                    │                                     │
Jobs to Runner ────►│  ► Admission Controller            │────► Runner
                    │  ► OPA Policy Evaluation            │
                    │                                     │
Job Creation    ◄───│  ► Policy on created jobs          │◄─── Runner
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

Jobs created by the orchestrator cannot create additional jobs. The job creation capability is restricted to designated orchestrator jobs only. This is enforced by the Job Service—only jobs marked as orchestrators receive the service endpoint.

## Patterns & Benefits

### Patterns Enabled

#### Conditional Execution

```python
def orchestrate(job_service):
    test_result = create_and_wait("run-tests")
    if test_result.failed:
        create_job("debug-failures", runner_id=test_result.runner_id)
    else:
        create_job("deploy-production")
```

#### Dynamic Parallelization

```python
def orchestrate(job_service):
    files = discover_files("tests/**/*.test.js")
    jobs = [create_job(f"test-{i}", steps=[test_step(f)])
            for i, f in enumerate(files)]
    wait_all(jobs)
    create_job("aggregate-coverage")
```

#### Progressive Materialization

```python
def orchestrate(job_service):
    while not should_stop():
        next_job = determine_next_job(get_pipeline_state())
        if next_job:
            create_job(next_job)
        wait_for_state_change()
```

### Benefits

#### For Developers

- **Faster iteration**: Debug CI logic locally before pushing
- **Real programming**: Use actual languages, not YAML pseudo-code
- **Clearer pipelines**: Complex logic lives in testable code
- **Interactive development**: REPL-driven pipeline development

#### For Organizations

- **Reduced complexity**: Move from 10,000-line YAMLs to modular code
- **Better resource usage**: Create only the jobs actually needed
- **Improved velocity**: Teams can solve their own CI problems
- **Platform flexibility**: Adapt to new requirements without platform changes

#### For GitLab

- **Simplified platform**: Fewer built-in features, more emergent capabilities
- **Competitive parity**: Match and exceed competitor flexibility
- **Innovation enabler**: New CI patterns possible without platform changes
- **Scalability**: Complexity moves from Rails monolith to distributed jobs

## Tradeoffs & Mitigations

### Declarative vs Imperative

The declarative approach of `.gitlab-ci.yml` makes dependency management straightforward—you can see all jobs and their relationships in one file. Externalizing pipeline creation introduces imperative patterns with different tradeoffs:

| Concern | Impact | Mitigation |
|---------|--------|------------|
| **Dependency management** | Jobs created dynamically may have dependencies on jobs not yet created | Use stage anchors; allow `needs:` to reference stages, not just job names |
| **Distributed logic** | Pipeline structure spread across scripts makes optimization harder | Step Results capture full execution graph for analysis |
| **Progress visibility** | Dynamic pipelines lack upfront structure for progress estimation | Display materialized DAG from orchestrator output; show "in progress" for active orchestrators |

### DAG Visualization

How do we visualize dynamically created job graphs?

1. **Step Results Protocol**: The [Step Results proto](https://gitlab.com/gitlab-org/step-runner/-/blob/main/proto/step.proto) captures execution traces including inputs, outputs, and timing. This provides the data needed for visualization.

2. **Orchestrator Output**: When using an official DAG-processing step, the materialized DAG is available as step output. The UI can display this structure.

3. **Progressive Rendering**: For dynamic externalization, the UI renders jobs as they're created, similar to how we handle child pipelines today. The orchestrator job shows as "running" while its created jobs appear below it.

### Testing Pipeline Logic

One significant benefit: pipeline authoring logic becomes testable code. Users can:

- Write unit tests for their orchestration functions
- Test locally with mocked Job Service responses
- Debug with standard language tooling before pushing

## Success Metrics

- Reduction in average `.gitlab-ci.yml` size for complex pipelines
- Decrease in "just in case" job materialization
- Increase in CI iteration speed (time from edit to test)
- Adoption of orchestrator patterns for complex workflows
- Reduction in external CI tooling built outside GitLab

## Conclusion

Externalizing CI is not about replacing YAML—it's about providing an escape hatch when YAML isn't enough. By enabling jobs to create other jobs through a simple service API, we transform CI from a static configuration system into a dynamic, programmable platform. Simple pipelines remain simple, while complex orchestration becomes possible, debuggable, and maintainable.

## References

### GitLab Architecture

- [GitLab Steps Design](../gitlab_steps/)
- [Job Router Design](../runner_job_router/)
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

- **Rails API specification**: What specific Rails API changes are needed to support job creation from Runner?

### Compliance & Security

- **Audit trail**: How are dynamically created jobs tracked for compliance auditing?

### Scalability & Adoption

- **Performance at GitLab.com scale**: Will the Job Creation API handle the load of large customers?
- **User adoption validation**: Will users embrace programmatic CI, or will they continue demanding more powerful YAML?
- **Parallel architecture maintenance**: Are we committing to maintaining both static YAML and dynamic orchestration indefinitely?
