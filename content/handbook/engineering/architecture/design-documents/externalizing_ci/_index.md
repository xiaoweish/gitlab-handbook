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

## Architecture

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

### Layered Complexity Model

The design follows a "simple made easy" philosophy through progressive disclosure:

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

## Design Decisions

### Why Jobs Creating Jobs?

This single capability enables emergent complexity without platform complexity. Instead of building every orchestration pattern into GitLab CI syntax, we provide the primitive that lets users build their own patterns.

### Why gRPC Services in Job Environments?

- **Language agnostic**: Any language with gRPC support can orchestrate pipelines
- **Secure by default**: Local socket access only, no network exposure
- **Composable**: Services can be mixed and matched as needed
- **Debuggable**: Standard tooling works with gRPC services

### Why Build on Steps?

Steps provide the consistent execution model that makes this possible. They already support delegation, debugging, and service injection. We're not inventing new concepts—we're connecting existing ones.

### How Does This Preserve Simplicity?

Users only engage with the complexity they need:
- Simple scripts stay as simple scripts
- Complex logic can be extracted to orchestrator jobs
- The platform provides both the floor (easy things) and ceiling (hard things possible)

## Integration Points

### With Step Runner
- Job Service runs as a downward service in Step Runner
- Steps can discover and connect to the service via environment metadata
- Debug API enables breakpoint debugging of orchestration logic

### With GitLab Rails
- New API endpoints for dynamic job creation
- Pipeline state management handles mixed static/dynamic jobs
- Job parent-child relationships track orchestration lineage

### With Job Router (Future)
- Dynamic jobs participate in intelligent routing decisions
- Orchestrator jobs can request locality for data-intensive pipelines
- Priority and cost optimization apply to both static and dynamic jobs

## Patterns Enabled

### Conditional Execution
```python
def orchestrate(job_service):
    test_result = create_and_wait("run-tests")
    if test_result.failed:
        create_job("debug-failures", runner_id=test_result.runner_id)
    else:
        create_job("deploy-production")
```

### Dynamic Parallelization
```python
def orchestrate(job_service):
    files = discover_files("tests/**/*.test.js")
    jobs = [create_job(f"test-{i}", steps=[test_step(f)]) 
            for i, f in enumerate(files)]
    wait_all(jobs)
    create_job("aggregate-coverage")
```

### Progressive Materialization
```python
def orchestrate(job_service):
    while not should_stop():
        next_job = determine_next_job(get_pipeline_state())
        if next_job:
            create_job(next_job)
        wait_for_state_change()
```

## Benefits

### For Developers
- **Faster iteration**: Debug CI logic locally before pushing
- **Real programming**: Use actual languages, not YAML pseudo-code
- **Clearer pipelines**: Complex logic lives in testable code
- **Interactive development**: REPL-driven pipeline development

### For Organizations  
- **Reduced complexity**: Move from 10,000-line YAMLs to modular code
- **Better resource usage**: Create only the jobs actually needed
- **Improved velocity**: Teams can solve their own CI problems
- **Platform flexibility**: Adapt to new requirements without platform changes

### For GitLab
- **Simplified platform**: Fewer built-in features, more emergent capabilities
- **Competitive parity**: Match and exceed competitor flexibility
- **Innovation enabler**: New CI patterns possible without platform changes
- **Scalability**: Complexity moves from Rails monolith to distributed jobs

## Success Metrics

- Reduction in average `.gitlab-ci.yml` size for complex pipelines
- Decrease in "just in case" job materialization
- Increase in CI iteration speed (time from edit to test)
- Adoption of orchestrator patterns for complex workflows
- Reduction in external CI tooling built outside GitLab

## Summary

Externalizing CI is not about replacing YAML—it's about providing an escape hatch when YAML isn't enough. By enabling jobs to create other jobs through a simple service API, we transform CI from a static configuration system into a dynamic, programmable platform. Simple pipelines remain simple, while complex orchestration becomes possible, debuggable, and maintainable.

## References

- [GitLab Steps Design](https://handbook.gitlab.com/handbook/engineering/architecture/design-documents/gitlab_steps/)
- [Step Runner Repository](https://gitlab.com/gitlab-org/step-runner)
- [CI/CD Steps Documentation](https://docs.gitlab.com/ci/steps/)
- [Debug API Design](https://gitlab.com/gitlab-org/step-runner/-/merge_requests/168)
- [GitLab CI Complexity Discussion](https://gitlab.zoom.us/rec/share/TZ7LCapGi7kOXTF0Df7Qk220Dt5rgRW9UEpLq64U45HXCZ3EYMqMRdVy1RraKvfE.3RevUJrJVYx61WkQ)
- [Modern CI Complexity Analysis](https://gregoryszorc.com/blog/2021/04/07/modern-ci-is-too-complex-and-misdirected/)
