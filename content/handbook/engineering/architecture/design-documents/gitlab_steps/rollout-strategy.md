---
owning-stage: "~devops::verify"
title: "Rollout Strategy and Risk Mitigations"
toc_hide: true
---

# Runner CI Functions Migration: Rollout Strategy and Risk Mitigations

## Purpose

This document identifies the key risks of migrating GitLab Runner to a CI Functions-based architecture and defines strategies to mitigate each risk. The approach demonstrates how changes can be rolled out with minimal customer impact.

## How to Use This Document

This strategy serves as:

- **Decision framework** for rollout and promotion choices throughout the migration
- **Communication tool** between engineering, product, management, and customers
- **Risk management guide** for identifying and addressing potential issues
- **Resource planning reference** for staffing and tooling needs

Subsequent epics, issues, or test plans may be created following the direction outlined in this document.

### Out of Scope

- Specific test cases or scenarios
- Detailed test data requirements
- Individual bug reports or defect tracking
- Implementation timelines or project schedules

## 1. Risk - Changes to the Runner might break backwards compatibility

### Risk / Impact: **HIGH / HIGH**

### Context

The GitLab Runner is used by many customers in many different ways. Having comprehensive passing unit, integration and end-to-end tests is not sufficient to be confident that changing the Runner architecture will not break customers in ways that haven't been considered.

### Mitigation

Changes to the GitLab Runner architecture will be deployed in a phased roll-out:

1. Deploy to "edge" projects, those that are happy to accept any level of stability
   - Example: personal projects, a test project used for pilot runners e2e tests
   - Deploy when: every time the GitLab Runner `main` pipeline succeeds
2. Deploy to "beta" projects, those that are happy to accept low level of stability
   - Example: step-runner project, projects that build functions used in the step-runner pipeline
   - Deploy when: manual, should deploy what was deployed to edge
3. Deploy to "stable" projects, those that are happy to accept a moderate level of stability. Examples include the gitlab-runner project. Deployment will be manual
   - Deploy when: manual, should deploy what was deployed to beta
4. Deploy to GitLab Runners used for internal GitLab projects (3% of gitlab.com workload)
   - Deploy when:
     - There are two weeks with no high/critical issues found on stable deployments
     - Manual, by the runner platform team
     - Deploy what was deployed to stable
     - Metrics show the Runner stability and performance is comparable to old architecture Runners
5. Deploy to GitLab Runners used by gitlab.com for public projects
   - Deploy when:
     - There is one month with no high/critical issues found on internal GitLab projects
     - Manual, by the runner platform team
     - Deploy what was deployed to internal GitLab projects
     - Metrics show the Runner stability and performance is comparable to old architecture Runners
     - The team considers the implementation stable and does not expect any revolutionary changes to how it works
6. Phased deploy to remainder of GitLab Runners

### Considerations

- If something goes wrong on an edge, beta, and stable projects, the pilot runners should be turned off in the project settings. Giving the pilot runners the same names as the SaaS runners means the project pipeline will not be blocked while the issues are fixed
- If something goes wrong on GitLab Runners not controlled by the CI Functions team, Runner platforms should know how to disable the new architecture by turning off a feature flag
- Metrics will need to capture the version of the Runner and which feature flags (build stages as functions) are turned on

## 2. Risk: Releasing many changes at once creates large blast radius when failures occur

### Risk / Impact: **HIGH / HIGH**

### Context

The Runner architecture migration to CI Functions requires extensive changes. Large releases create three key risks: higher failure probability, difficult issue isolation, and broader user impact due to the scale of changes.

### Mitigation

Understand the path to production early. Release changes to the Runner architecture in small chunks. If practical, each build stage that is converted to a CI Function should be released separately.

### Considerations

- The team will be managing different versions of the Runner at the same time. For example:
  - Version A might have the script function turned on, and be deployed to internal GitLab Runners
  - Version B might have the script and artifact functions turned on, and be deployed to stable
  - A problem in A might result in a fix, version C. Version C should be deployed to internal GitLab runners with the artifact step turned off

## 3. Risk: Inability to detect issues in production before customer impact

### Risk / Impact: **HIGH / HIGH**

### Context

During the phased rollout, issues may manifest in production that weren't caught by pre-production testing. Without comprehensive observability, the team would rely on customer reports to detect problems, leading to delayed response, broader impact, and erosion of customer trust.

The Runner platforms team's existing dashboards collect combined metrics from both architectures. When new architecture Runners fail, these failures may be masked by successful old architecture runs, preventing early detection and automated alerting.

### Mitigation

- Pilot runners Prometheus instances should alert on every error - everything needs to be investigated. This can be tuned as the solution matures
- Metrics sent to Prometheus/Grafana in environments managed by the Runner platforms team:
  - Should contain information about what Runner build stages are using CI Functions
    - The shard/host could be configured with the feature flag turned on
    - Each metric could have a label showing the configuration
  - Should alert based on errors where the Runner is using only the new architecture

## 4. Risk: Instability caused by Runner helper and Runner incompatibility

### Risk / Impact: **HIGH / MEDIUM**

### Context

Customers often update the GitLab Runner without updating the GitLab Runner Helper. The runner helper binary is the step-runner, it hosts an gRPC endpoint that accepts a Protobuf `RunRequest`. The `RunRequest` has a `Steps` field, which is the YAML for the CI Function.

If the runner helper binary is older than the runner binary, then new fields added to the JSON schema or the Protobuf may not be accepted by the runner helper, causing failed jobs.

### Mitigation

- Remove JSON/YAML from the `RunRequest` payload, instead the Runner should convert the YAML to a Protobuf message
- Build Protobuf messages to be forward and backward compatible [reference](https://protobuf.dev/programming-guides/proto3/#updating)
- Complete the rewrite of the Functions proto prior to promoting new architecture to a non-GitLab audience

Asking the customer to upgrade their version of the Runner helper is a workaround.

## 5. Risk: The new CI Functions architecture could result in a performance degradation

### Risk / Impact: **MEDIUM / MEDIUM**

### Context

The migration to a CI Functions-based approach introduces potential performance bottlenecks such as network overhead, function cold starts, resource allocation, serialization costs, and increased complexity.

Performance degradation would directly impact customer experience through longer job durations, potentially affecting developer productivity and CI/CD pipeline efficiency across GitLab's entire user base.

### Mitigation

- CI Functions will be written as "built-ins", Go functions that are written directly in the Runner codebase. This mitigates performance risks because a network isn't needed to fetch the image. As it's a Go function, the CI Function will be automatically compiled for the architecture used by the Runner.
- When promoting a new version of the Runner / build stage to a environment, the P50 latency should be verified to be within a set threshold. Failing to reach this threshold is considered a critical issue that should prevent promotion to the next environment.
  - Edge/Beta: <= 25% acceptable
  - Stable: <= 15% acceptable
  - Internal: <= 10% target
  - Public: <= 5% target
- Investigate if there are any performance tests for the GitLab Runner that could be extended to compare the old and new architecture performance.

## 6. Risk: Verifying working Runner across NxM dimensions could delay release

### Risk / Impact: **MEDIUM / LOW**

### Context

Runner testing involves these key dimensions:

- Platform: `linux/amd64`, `linux/arm64`, `linux/s390x`, `windows/amd64`, `darwin/arm64`, etc
- Cloud: GCP, Azure, AWS
- Runner Executor: `docker+machine`, `docker-autoscaler`, `shell`, `kubernetes`, etc
- Deployment method: binary, system package, docker image, Helm chart, Runner Operator
- Feature flag: build stage as a function turned on or off

Testing every single possible combination would take hours, cost lots of money, and block critical releases.

### Mitigation

Use Dogfooding on pilot projects to verify the Runner works in different setups. Ideally, each dimension should be tested somewhere, however this is likely not practical (such as testing all platforms).

Each pilot project should test multiple dimensions. For example, the step-runner could run jobs with a Runner using docker+machine AWS linux/arm64, docker-autoscaler GCP linux/amd64, shell Azure windows/amd64, etc.

### Considerations

- Pilot projects may need to create Runners for different cloud providers, platforms and executors
- Additional pilot projects that can be used include CI Functions projects used by the step runner. (changelog, create_gitlab_release, sign_files, upload_to_package_registry)
- Additional pilot projects may be found by asking if any internal GitLab teams would like to participate

## 7. Risk: Duplication of build stages may require features to be built in old and new architecture

### Risk / Impact: **MEDIUM / LOW**

### Context

The CI Functions team is rewriting build stages as CI Functions. This is a complete rewrite, not a duplication of what currently exists. Any new features added to a current build stage or any bug fixes may require the change to be implemented twice. As changes are made by different teams, the Runner Core team may not be aware that the change to the old build stage also requires a change to the new build stage CI Function.

### Mitigation

- The CI Functions team should communicate progress to Runner core so that everyone is aware when there are two implementations of the same build stage
- If practical, unit and integration tests in the Runner should run using the build stage feature flag toggle on and off
- Once a build stage is released for three months, and no high/critical issues have been discovered, the old architecture build stage should be removed from the Runner codebase
