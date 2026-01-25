---
title: "GitLab Runner Job Volume Mounts"
status: proposed
creation-date: "2025-10-09"
authors: [ "@josephburnett" ]
coach: []
approvers: []
owning-stage: "~devops::verify"
participating-stages: []
toc_hide: true
---
{{< engineering/design-document-header >}}

## GitLab Runner Job Volume Mounts

## Overview

GitLab Runner Job Volume Mounts enable CI jobs to mount GitLab repositories and artifacts as filesystem volumes through `.gitlab-ci.yml` configuration. This feature leverages GitLab FUSE with copy-on-write capabilities to provide instant, lightweight access to repository content and build artifacts across all GitLab Runner executors.

## Problem Statement

Current CI workflows requiring multi-repository access or artifact consumption face significant limitations:

- **Full Git Clones**: 60-900 seconds for sparse access patterns, downloading entire repositories
- **Artifact Downloads**: Manual scripting required, no filesystem integration
- **Multi-Repository Builds**: Complex workarounds using git submodules or manual cloning
- **Cross-Project Dependencies**: No native way to access related repositories in CI jobs

Development teams need seamless filesystem access to repositories and artifacts without the overhead of full downloads or complex scripting.

## Solution Architecture

```text
.gitlab-ci.yml    GitLab Runner     GitLab FUSE       GitLab API
   volumes:    →   Volume Manager  →  Filesystem   →    Server
                        ↓
                   Executor Integration
                 (Docker/Shell/Instance)
```

### Job Configuration

```yaml
job:
  volumes:
    main-repo:
      source: "repository"
      mount_path: "/workspace/main"
      read_only: false

    shared-lib:
      source: "repository:group/shared-library@v2.1.0"
      mount_path: "/workspace/lib"
      read_only: true

    build-artifacts:
      source: "artifacts:upstream-build"
      mount_path: "/data/artifacts"
      read_only: false

    test-data:
      source: "artifacts:data-generation:main"
      mount_path: "/test/fixtures"
      read_only: true
```

### Volume Source Types

**Repository Sources**:

- `repository` - Current job's repository at job commit
- `repository:project/path@ref` - Specific project and reference
- `repository:123@abc123def` - Project ID and commit SHA

**Artifact Sources**:

- `artifacts:job-name` - Artifacts from job in same pipeline
- `artifacts:job-name:branch` - Artifacts from job in specific branch
- `artifacts:project/path:job-name:ref` - Cross-project artifacts

## Implementation Strategy

### Volume Manager Integration

```go
type VolumeConfig struct {
    Name      string
    Source    string  // "repository:..." or "artifacts:..."
    MountPath string
    ReadOnly  bool
}

type VolumeManager interface {
    CreateJobVolumes(ctx context.Context, volumes []VolumeConfig) error
    MountVolumes(ctx context.Context, containerConfig *ContainerConfig) error
    CleanupVolumes(ctx context.Context) error
}
```

### Executor Integration Points

**Shell Executor**:

- Mount FUSE volumes relative to job's build directory (`$CI_BUILDS_DIR/project-path/`)
- Ensures job isolation when multiple jobs run on same host
- Job executes with volumes available at relative paths

**Instance Executor**:

- Mount FUSE volumes relative to job's build directory on remote instance
- Prevents conflicts between concurrent jobs on shared instances
- Volumes available to shell environment at job-scoped paths

**Docker Executor**:

- Create FUSE mounts on Docker host
- Bind mount FUSE paths into containers as Docker volumes

**Docker+Machine Executor**:

- Install FUSE daemon during machine provisioning
- Create volumes on machine host before container creation

**Docker-Autoscaler Executor**:

- Configure FUSE during instance acquisition
- Integrate with Docker executor volume management

### Build Lifecycle Integration

```text
Executor Stages:
1. ExecutorStagePrepare
2. ExecutorStageCreatingJobVolumes  ← NEW
3. ExecutorStageCreatingUserVolumes
4. ExecutorStageCreatingServices
5. ExecutorStageRun
6. ExecutorStageCleanup
```

Volume creation occurs during `ExecutorStageCreatingJobVolumes` before user-defined volumes and services.

**Job Isolation Strategy**:

- **Docker Executors**: Volumes mounted into isolated containers
- **Shell/Instance Executors**: Volumes mounted relative to `$CI_PROJECT_DIR` or job-specific subdirectories
- **Path Resolution**: Mount paths resolved relative to job workspace to prevent conflicts

## Security Model

### Access Control

- **Repository Access**: Inherits GitLab project permissions through job token
- **Artifact Access**: Requires job token access to source project/pipeline
- **Cross-Project**: Explicit `job_token_scope` configuration required
- **Read-Only Enforcement**: Configurable per volume, prevents source modification

### Job Token Scope

```yaml
# Source project configuration
job:
  id_tokens:
    GITLAB_TOKEN:
      aud: https://gitlab.com
  token:
    access:
      - project: group/shared-library
        job_token_scope: read_repository
      - project: frontend/components
        job_token_scope: read_repository
```

### Isolation

- **Per-Job Volumes**: Each job gets isolated FUSE mounts in job-specific directories
- **Build Directory Scoping**: Shell/instance executors mount volumes relative to build directory
- **Automatic Cleanup**: Volumes unmounted and cleaned up on job completion
- **Write Layer Isolation**: Copy-on-write changes isolated per job
- **No Host Access**: No arbitrary host path mounting

## Platform Support

### Linux (Primary Implementation)

- **FUSE Integration**: Native GitLab FUSE with copy-on-write
- **Performance**: 15-300x faster than Git clone for sparse access
- **Storage Efficiency**: 90%+ reduction in bandwidth and storage usage

### Other Operating Systems

- **Windows/macOS**: Fallback to download-based implementation
- **Future Enhancement**: Platform-specific lazy filesystem technologies
- **Compatibility**: Same `.gitlab-ci.yml` syntax across platforms

## Performance Characteristics

```text
Repository Access (30 files out of 10,000+):
- Git Clone: 60-900 seconds + full repository storage
- Volume Mount: 2-6 seconds + minimal cache storage
- Improvement: 15-300x faster, 90%+ less resource usage

Artifact Access:
- Manual Download: 10-60 seconds + full artifact storage
- Volume Mount: 1-3 seconds + on-demand file access
- Improvement: 5-20x faster, 80%+ less storage usage

Multi-Repository Builds:
- Traditional: Multiple git clone operations (serial)
- Volume Mount: Parallel FUSE mounts (concurrent)
- Improvement: 10-50x faster overall build times
```

## Use Cases

### Multi-Repository Development

```yaml
integration-test:
  volumes:
    api-service:
      source: "repository:backend/api@main"
      mount_path: "/workspace/api"
      read_only: true
    frontend:
      source: "repository:frontend/web@main"
      mount_path: "/workspace/web"
      read_only: true
    shared-config:
      source: "repository:config/shared@v1.2.0"
      mount_path: "/config"
      read_only: true
  script:
    - cd /workspace && docker-compose up -d
    - run-integration-tests
```

### Artifact-Based Workflows

```yaml
deploy:
  volumes:
    build-output:
      source: "artifacts:build-job"
      mount_path: "/app/dist"
      read_only: true
    deployment-config:
      source: "artifacts:config-generation:main"
      mount_path: "/config"
      read_only: true
  script:
    - deploy-application /app/dist /config
```

### Code Generation

```yaml
generate-docs:
  volumes:
    source-code:
      source: "repository"
      mount_path: "/src"
      read_only: true
    templates:
      source: "repository:docs/templates@main"
      mount_path: "/templates"
      read_only: true
    output:
      source: "repository"
      mount_path: "/workspace"
      read_only: false
  script:
    - generate-docs --source /src --templates /templates --output /workspace/docs
  artifacts:
    paths:
      - docs/
```

## Technical Requirements

### GitLab FUSE Integration

- Requires GitLab FUSE with copy-on-write implementation
- Linux kernel with FUSE support (kernel 2.6+)
- GitLab Runner with FUSE daemon integration

### Runner Configuration

- FUSE filesystem support enabled
- Appropriate permissions for FUSE mounting
- Temporary storage for write layers

### GitLab API Requirements

- Repository API access through job token
- Artifact API access through job token
- Cross-project token scope validation

## Migration and Compatibility

### Backward Compatibility

- Existing volume configurations continue to work unchanged
- New job volumes work alongside existing Docker volumes
- No breaking changes to current `.gitlab-ci.yml` syntax

This design transforms GitLab CI from single-repository workflows to seamless multi-repository and artifact-based development, enabling new patterns for microservices, monorepos, and complex build pipelines.

## References

- [GitLab FUSE Blueprint](https://gitlab.com/gitlab-com/content-sites/handbook/-/merge_requests/16401)
- [GitLab Runner Issue #28121 - Volume Mounts for Services](https://gitlab.com/gitlab-org/gitlab-runner/-/issues/28121)
- [GitLab Runner Issue #3207 - Configure Docker Volumes](https://gitlab.com/gitlab-org/gitlab-runner/-/issues/3207)
- [GitLab CI Job Token Documentation](https://docs.gitlab.com/ee/ci/jobs/ci_job_token.html)
