---
owning-stage: "~devops::verify"
title: "Script-to-Functions Migration Test Plan"
toc_hide: false
---

Note: "Steps" has been renamed to "Functions".

The Script-to-Functions migration seamlessly transitions execution of existing jobs from a script-based model to a functions-based model in which scripts are run as functions by step-runner.
This requires the creation of backward-compatible functions which "wrap" the user's script.
And it requires step-runner to be placed into the job execution environment to run those wrapping functions.

This document outlines a test plan for verifying the migration is done safely and efficiently.
Jobs that run now must run just as well during and after the migration.

## Architecture

One key characteristic of the migration is that step-runner is being imported as a library into the gitlab-runner-helper.
That means the binary that is actually running the functions is the same one that is already in almost every job environment.
Additionally the backward-compatible functions are being inlined with the helper, so there is no additional binary to manage.

What is changing is that the job payload (the script wrapped in a function) is being delivered to the runner helper over a gRPC interface.
The runner helper itself will then be "running" the job and the runner just "connects" to the job to collect logs.
This facilitates decoupling the runner from the job environment as well as "reconnecting" to the job environment when disruption occurs.

## Test Dimensions

The GitLab Runner configuration surface is very large.
It is deployed to many operating systems in many different ways.
It is distributed as a binary, an image, a package, a Helm chart, etc...
It runs on Linux, Windows, MacOS, etc... and many versions of each.
There are many "executors" which run jobs on local or remotely autoscaled instances, in containers, in VMs, in Pods etc...
Multiple Fleeting plugins adapt runner autoscaling to multiple cloud providers.
And of course there are many, many features of runner such as caching, artifacts, secrets, provenance signing, etc...

To manage the complexity of our test dimensions we will select one level at which to thoroughly test each dimension.
Testing levels include unit, integration, end-to-end and dogfooding.
For example we will make sure that we test scripts running as functions on each of the officially supported Fleeting plugins (3) in at least one end-to-end test.
But we will not test Linux, Windows and MacOS runners (3) with each of the Fleeting plugins (3), because that would require 9 end-to-end tests (3 times 3).
Instead we will test all operating systems with one plugin (3), then choose one operating system to test with the rest (1 and 1), requiring only 4 end-to-end tests.

## Test Plan

### Unit Tests

- [ ] The `step-runner` packages MUST have 100% code coverage unless otherwise excluded.
  See Appendix A for a list of included and excluded packages.

- [ ] The `step-runner` unit tests MUST pass on Linux, Windows and MacOS runners.

- [ ] The `step-runner` pipeline MUST fail if code coverage is not 100% or any operating system fails.

- [ ] The `gitlab-runner` packages primarily dedicated to functions (`commands/steps` and `steps`) MUST have 100% code coverage.

- [ ] The `gitlab-runner` pipeline MUST fail if code coverage is not 100%.

- [ ] The `gitlab-runner` `common` Golang functions which use step-runner MUST have 100% code coverage.
  See Appendix A for a list of included functions.
  Because the `common` package has a lot of non-functions related code we won't enforce 100% coverage in the pipeline.

- [ ] All `moa` packages MUST have 100% coverage unless otherwise excluded.

- [ ] The `moa` pipeline MUST fail if code coverage is not 100%.

### Integration Tests

Integration Tests verify individual components (step-runner and gitlab-runner) work correctly in isolation, testing function execution, feature compatibility, job lifecycle, and executor support without requiring full pipeline infrastructure.

#### Step Runner

- [ ] The following scenarios in `step-runner` MUST be integration tested and the pipeline MUST fail if any fail.

1. Function Execution Core

- [x] Run a simple function and verify result
- [x] Run multiple functions in sequence
- [x] Run a failing function and verify error propagates
- [x] Pass inputs to a function and verify they are received
- [x] Capture outputs from a function
- [x] Delegate outputs from a nested function to parent
- [x] Run a composite function that calls other functions

1. Function Reference Resolution

- [x] Load function from relative filesystem path
- [x] Load function from absolute filesystem path
- [x] Load function from Git repository
- [ ] Load function from OCI registry (test exists but SKIPPED)
- [x] Load builtin function by name
- [x] Resolve function reference from expression at runtime

1. Environment & Expression

- [x] Expand environment variable in function input
- [x] Reference output from previous function
- [x] Access job variable in expression
- [x] Evaluate arithmetic expression
- [x] Export environment variable to subsequent functions
- [x] Verify environment precedence (job > global > OS)
- [ ] Mark sensitive value and verify it propagates

1. gRPC Service API

- [x] Submit run request and receive response
- [x] Stream logs from running job
- [x] Query status of running job
- [x] Close job and verify cleanup
- [x] Run multiple concurrent jobs
- [x] Request status for non-existent job and verify error

1. CLI Commands

- [x] Run ci command with functions from environment variable
- [ ] Run run command with function from OCI registry (test exists but SKIPPED)
- [x] Run run command with function from filesystem
- [ ] Start serve command and accept connections
- [ ] Run proxy command and forward requests

1. Client-Server Communication

- [ ] Start server, connect client, and execute function
- [ ] Proxy stdin/stdout to server socket
- [ ] Execute function through full path: client -> proxy -> socket -> server
- [ ] Stream logs from server to client
- [ ] Shutdown server gracefully while job is running

1. OCI Workflow

- [x] Build OCI image from local files
- [x] Fetch function from OCI registry
- [x] Promote image to remote registry
- [x] Build, promote, fetch, and run in sequence
- [x] Authenticate with registry using credentials

1. Script Function (not the backward compatible one)

- [x] Execute shell script
- [x] Set environment variable via export file
- [ ] Set output value via output file
- [x] Verify script runs in correct working directory
- [ ] Run script that exits with non-zero code

#### GitLab Runner

- [ ] The following scenarios in `gitlab-runner` MUST be integration tested and the pipeline MUST fail if any fail.

1. Executor Compatibility

- [x] Execute step via `docker` executor
- [ ] Execute step via `shell` executor
- [ ] Execute step via `kubernetes` executor

1. Runner Features with Steps (Docker executor only)

- [x] Pass file variable to step and verify content accessible
- [x] Reference undefined variable in step and verify error
- [ ] Pass masked variable to step and verify logs are redacted
- [ ] Use local cache in step and verify cache populated
- [ ] Restore local cache in step and verify content accessible
- [ ] Start service container and access from step

1. Job Lifecycle (Docker executor only)

- [ ] Cancel job during step execution and verify cleanup
- [ ] Exceed job timeout during step execution and verify timeout error
- [ ] Execute step that fails and verify job fails with correct exit code

### End-to-End Tests

End-to-End Tests verify the complete Script-to-Functions migration by running actual GitLab CI/CD pipeline jobs against real runner infrastructure across different operating systems, executors, cloud providers, and GitLab features.

- [ ] The following scenarios MUST be end-to-end tested and `gitlab-runner` release MUST fail if any fail.

1. Core Functionality (Linux, `docker` executor)

- [ ] Run pipeline job with script step
- [ ] Run pipeline job with step from Git repository
- [ ] Upload artifact from step and download in subsequent job
- [ ] Pass CI/CD variable to step
- [ ] Pass secret from GitLab secrets to step
- [ ] Cancel running job from GitLab UI and verify cleanup
- [ ] Run pipeline job with step from OCI registry

1. Operating System Compatibility

- [ ] Run script step on Windows runner
- [ ] Run script step on macOS runner

1. Fleeting Plugin Compatibility (Linux, `docker-autoscaler`)

- [ ] Run script step on GCP autoscaled runner
- [ ] Run script step on AWS autoscaled runner
- [ ] Run script step on Azure autoscaled runner

1. Executor Compatibility

- [ ] Run script step via `kubernetes` executor
- [ ] Run script step via `instance` executor

### Dogfooding

Pilot projects are `step-runner`, `grit` and `gitlab-runner`.
They operate on runner infrastructure created and managed by the Runner Core and Functions teams.

- [ ] At least one pilot project MUST run at least one job in AWS.
- [ ] At least one pilot project MUST run at least one job in GCP.
- [ ] At least one pilot project MUST run at least one job in Azure.

- [ ] At least one pilot project MUST have at least one runner using the `docker+machine` executor.
- [ ] At least one pilot project MUST have at least one runner using the `docker-autoscaler` executor.
- [ ] At least one pilot project MUST have at least one runner using the `shell` executor.
- [ ] At least one pilot project MUST have at least one runner using the `kubernetes` executor.

- [ ] At least one pilot project MUST use a runner deployed as a binary.
- [ ] At least one pilot project MUST use a runner deployed via system package.
- [ ] At least one pilot project MUST use a runner deployed as a Docker image.
- [ ] At least one pilot project MUST use a runner deployed via Helm chart.
- [ ] At least one pilot project MUST use a runner deployed via Runner Operator.

## Appendix A - Unit Test Coverage

Step Runner included packages and their code coverage as of 2026-01-15:

```plaintext
  Code Coverage by Package
  ┌─────────────────────────────────────────────┬──────────┐
  │                   Package                   │ Coverage │
  ├─────────────────────────────────────────────┼──────────┤
  │ pkg/fileutil                                │ 100.0%   │
  ├─────────────────────────────────────────────┼──────────┤
  │ pkg/api/internal/variables                  │ 89.3%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ pkg/api/proxy                               │ 87.5%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ pkg/internal/expression                     │ 85.9%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ dist/steps/step/oci/internal/promote        │ 85.7%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ pkg/api/expression                          │ 84.6%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ pkg/api/internal/streamer/file              │ 84.1%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ pkg/api/service                             │ 84.1%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ cmd/ci                                      │ 83.3%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ pkg/api/internal/jobs                       │ 81.8%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ dist/steps/step/oci/internal                │ 81.0%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ pkg/di                                      │ 79.2%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ dist/steps/step/oci/fetch                   │ 78.3%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ dist/steps/step/oci/build                   │ 78.0%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ pkg/internal/syncmap                        │ 77.8%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ pkg/cache/git                               │ 77.0%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ schema/v1                                   │ 76.4%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ dist/steps/step/oci/internal/promote/remote │ 74.5%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ cmd/run                                     │ 71.7%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ dist/steps/step/oci/promote                 │ 71.4%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ dist/steps/script                           │ 69.2%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ dist/steps/step/oci/internal/fetch          │ 68.6%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ cmd/bootstrap                               │ 66.7%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ pkg/report                                  │ 66.7%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ dist/steps/step/oci/internal/build          │ 65.2%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ dist/steps/script/internal                  │ 62.5%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ pkg/runner                                  │ 57.8%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ pkg/api/client/basic                        │ 55.3%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ cmd/serve                                   │ 51.4%    │
  ├─────────────────────────────────────────────┼──────────┤
  │ pkg/api/client/extended                     │ 47.0%    │
  └─────────────────────────────────────────────┴──────────┘
```

Step Runner excluded packages:

```plaintext
  1. Entry Points / Framework Code (Trivial)
  ┌────────────────┬───────┬───────────┬───────────────────────────────────────────────────────┐
  │    Package     │ Lines │ Functions │                  Why No Tests Needed                  │
  ├────────────────┼───────┼───────────┼───────────────────────────────────────────────────────┤
  │ main.go (root) │ 22    │ 1         │ Simple entry point calling cmd.NewRootCmd().Execute() │
  ├────────────────┼───────┼───────────┼───────────────────────────────────────────────────────┤
  │ cmd/ (root.go) │ 13    │ 1         │ Creates a Cobra command with hardcoded strings        │
  └────────────────┴───────┴───────────┴───────────────────────────────────────────────────────┘

  2. Data Structures Only (Trivial)
  ┌─────────────────┬───────┬───────────┬────────────────────────────────────────────────────────────────┐
  │     Package     │ Lines │ Functions │                      Why No Tests Needed                       │
  ├─────────────────┼───────┼───────────┼────────────────────────────────────────────────────────────────┤
  │ pkg/api/        │ 11    │ 2         │ Simple socket path utilities, no logic                         │
  ├─────────────────┼───────┼───────────┼────────────────────────────────────────────────────────────────┤
  │ pkg/api/client/ │ 43    │ 1         │ Enums, constants, and structs with one trivial String() method │
  ├─────────────────┼───────┼───────────┼────────────────────────────────────────────────────────────────┤
  │ pkg/precond/    │ 6     │ 1         │ Single MustNotBeNil() panic helper                             │
  └─────────────────┴───────┴───────────┴────────────────────────────────────────────────────────────────┘

  3. Thin CLI Wrapper (Low Complexity)
  ┌────────────┬───────┬───────────┬────────────────────────────────────────────────────────────────────┐
  │  Package   │ Lines │ Functions │                        Why No Tests Needed                         │
  ├────────────┼───────┼───────────┼────────────────────────────────────────────────────────────────────┤
  │ cmd/proxy/ │ 24    │ 1         │ Delegates immediately to proxyapi.Proxy() which has 87.5% coverage │
  └────────────┴───────┴───────────┴────────────────────────────────────────────────────────────────────┘

  4. Test Utilities / Builders (Test Infrastructure)
  ┌─────────────────────────┬───────┬───────┬───────────────────────────────────────┐
  │         Package         │ Lines │ Files │          Why No Tests Needed          │
  ├─────────────────────────┼───────┼───────┼───────────────────────────────────────┤
  │ pkg/testutil/           │ 101   │ 1     │ Test helper for running steps         │
  ├─────────────────────────┼───────┼───────┼───────────────────────────────────────┤
  │ pkg/testutil/bldr/      │ 869   │ 18    │ Builder pattern for test fixtures     │
  ├─────────────────────────┼───────┼───────┼───────────────────────────────────────┤
  │ dist/.../testutil/bldr/ │ 580   │ 9     │ OCI image/registry builders for tests │
  └─────────────────────────┴───────┴───────┴───────────────────────────────────────┘
  These are the test infrastructure. Their correctness is validated by the tests that use them.

  5. Integration Test Fixtures (Trivial CLI Tools)
  ┌────────────────────────────────────────┬───────┬───────────────────────────┐
  │                Package                 │ Lines │          Purpose          │
  ├────────────────────────────────────────┼───────┼───────────────────────────┤
  │ integration_test/steps/copy_file/      │ 47    │ Copies files for tests    │
  ├────────────────────────────────────────┼───────┼───────────────────────────┤
  │ integration_test/steps/echo/           │ 38    │ Outputs JSON for tests    │
  ├────────────────────────────────────────┼───────┼───────────────────────────┤
  │ integration_test/steps/exit/           │ 18    │ Exits with specified code │
  ├────────────────────────────────────────┼───────┼───────────────────────────┤
  │ integration_test/steps/export_env/     │ 37    │ Writes env vars           │
  ├────────────────────────────────────────┼───────┼───────────────────────────┤
  │ integration_test/steps/greeting/       │ 20    │ Simple greeting step      │
  ├────────────────────────────────────────┼───────┼───────────────────────────┤
  │ integration_test/steps/secret_factory/ │ 38    │ Generates test secrets    │
  ├────────────────────────────────────────┼───────┼───────────────────────────┤
  │ integration_test/steps/sleep/          │ 26    │ Sleeps for duration       │
  └────────────────────────────────────────┴───────┴───────────────────────────┘
  These are test fixtures - minimal binaries used during integration tests. They're tested implicitly.

  6. Generated Code
  ┌─────────┬───────┬──────────────────────────────────────────────┐
  │ Package │ Lines │             Why No Tests Needed              │
  ├─────────┼───────┼──────────────────────────────────────────────┤
  │ proto/  │ ~2000 │ Auto-generated protobuf code from step.proto │
  └─────────┴───────┴──────────────────────────────────────────────┘
  Generated code correctness is guaranteed by the protobuf compiler.
```

GitLab Runner functions in `common` using step-runner (21 total):

```plaintext
  ┌───────────────────────────┬──────────┬───────────────────────────────────────────────────────────────────────────────┐
  │         Function          │ Coverage │                             Direct/Indirect Usage                             │
  ├───────────────────────────┼──────────┼───────────────────────────────────────────────────────────────────────────────┤
  │ newJobInputs              │ 90.9%    │ Direct - uses expression.Sensitive, expression.Input, expression.NewEvaluator │
  ├───────────────────────────┼──────────┼───────────────────────────────────────────────────────────────────────────────┤
  │ Expand                    │ 81.8%    │ Direct - uses expression.Sensitive                                            │
  ├───────────────────────────┼──────────┼───────────────────────────────────────────────────────────────────────────────┤
  │ Error                     │ 100.0%   │ Indirect - error wrapper                                                      │
  ├───────────────────────────┼──────────┼───────────────────────────────────────────────────────────────────────────────┤
  │ MoaKind                   │ 100.0%   │ Indirect - type conversion                                                    │
  ├───────────────────────────┼──────────┼───────────────────────────────────────────────────────────────────────────────┤
  │ UnmarshalJSON (JobInput)  │ 83.3%    │ Indirect - calls validate                                                     │
  ├───────────────────────────┼──────────┼───────────────────────────────────────────────────────────────────────────────┤
  │ validate                  │ 100.0%   │ Indirect - validates input                                                    │
  ├───────────────────────────┼──────────┼───────────────────────────────────────────────────────────────────────────────┤
  │ UnmarshalJSON (JobInputs) │ 87.5%    │ Indirect - calls newJobInputs                                                 │
  ├───────────────────────────┼──────────┼───────────────────────────────────────────────────────────────────────────────┤
  │ All                       │ 0.0%     │ Indirect - iterates expression.Input slice                                    │
  ├───────────────────────────┼──────────┼───────────────────────────────────────────────────────────────────────────────┤
  │ Attr                      │ 80.0%    │ Indirect - accesses expression.Input slice                                    │
  ├───────────────────────────┼──────────┼───────────────────────────────────────────────────────────────────────────────┤
  │ Get                       │ 66.7%    │ Indirect - calls Attr                                                         │
  ├───────────────────────────┼──────────┼───────────────────────────────────────────────────────────────────────────────┤
  │ Keys                      │ 75.0%    │ Indirect - iterates expression.Input slice                                    │
  ├───────────────────────────┼──────────┼───────────────────────────────────────────────────────────────────────────────┤
  │ Len                       │ 100.0%   │ Indirect - returns length of inputs                                           │
  ├───────────────────────────┼──────────┼───────────────────────────────────────────────────────────────────────────────┤
  │ Values                    │ 0.0%     │ Indirect - iterates expression.Input slice                                    │
  ├───────────────────────────┼──────────┼───────────────────────────────────────────────────────────────────────────────┤
  │ WithMarks                 │ 0.0%     │ Indirect - returns JobInputs                                                  │
  ├───────────────────────────┼──────────┼───────────────────────────────────────────────────────────────────────────────┤
  │ ExpandInputs              │ 83.3%    │ Indirect - calls processStruct                                                │
  ├───────────────────────────┼──────────┼───────────────────────────────────────────────────────────────────────────────┤
  │ processStruct             │ 88.5%    │ Indirect - calls Expand                                                       │
  ├───────────────────────────┼──────────┼───────────────────────────────────────────────────────────────────────────────┤
  │ tryExpanderInterface      │ 87.5%    │ Indirect - calls Expand interface                                             │
  ├───────────────────────────┼──────────┼───────────────────────────────────────────────────────────────────────────────┤
  │ expandStringField         │ 77.8%    │ Indirect - calls inputs.Expand                                                │
  ├───────────────────────────┼──────────┼───────────────────────────────────────────────────────────────────────────────┤
  │ expandSlice               │ 85.7%    │ Indirect - calls expand functions                                             │
  ├───────────────────────────┼──────────┼───────────────────────────────────────────────────────────────────────────────┤
  │ expandStringSlice         │ 100.0%   │ Indirect - calls expandStringField                                            │
  ├───────────────────────────┼──────────┼───────────────────────────────────────────────────────────────────────────────┤
  │ expandStructSlice         │ 100.0%   │ Indirect - calls processStruct                                                │
  └───────────────────────────┴──────────┴───────────────────────────────────────────────────────────────────────────────┘
```
