---
title: GitLab Runner Pluggable gRPC Executors
status: proposed
creation-date: "2025-01-30"
authors: [ "@josephburnett" ]
coaches: [ ]
dris: [ "@josephburnett" ]
owning-stage: "~devops::verify"
participating-stages: []
toc_hide: true
---

{{< engineering/design-document-header >}}

## Summary

This design document presents a fundamental architectural transformation of GitLab Runner from a monolithic executor framework to a pluggable gRPC executor architecture. The proposal introduces standalone gRPC executor plugins that replace GitLab Runner's built-in executors (Kubernetes, Docker, Shell, etc.) while maintaining complete backward compatibility with existing configurations.

The architecture enables three primary plugin types: **local** plugins for direct job execution, **autoscaled** plugins for managing fleets of execution environments, and **kubernetes** plugins for pod-based execution. Each plugin implements a standardized gRPC interface that supports all GitLab Runner features including real-time log streaming, artifact management, and job lifecycle management.

This transformation decouples execution logic from the core runner process, enabling users to implement custom executors that integrate seamlessly with GitLab's CI/CD pipeline without modifying GitLab Runner source code. The plugin system uses the HashiCorp go-plugin framework for cross-platform compatibility and robust process management.

## Motivation

GitLab Runner's current monolithic architecture presents several challenges that limit its extensibility, maintainability, and ability to serve diverse user needs. These challenges have grown more pronounced as the platform scales and users require increasingly specialized execution environments.

### Current Architectural Limitations

**Monolithic Executor Framework**: All executor logic is embedded within the GitLab Runner binary, making it difficult to add new executor types, customize execution behavior, or maintain independent versioning cycles for different execution capabilities.

**Limited Extensibility**: Users requiring custom execution environments must either modify GitLab Runner source code or use the limited "custom executor" which lacks native integration with GitLab features like artifact management, service containers, and real-time log streaming.

**Configuration Complexity**: The runner configuration file has become increasingly complex, with different sections for each executor type and limited validation capabilities, making it difficult to manage and troubleshoot in large deployments.

**Coupling Between Components**: Execution logic is tightly coupled with runner infrastructure, making it challenging to test executors independently, implement new features, or provide consistent behavior across different executor types.

**Policy Enforcement Limitations**: Administrators have limited ability to enforce organizational policies on job execution environments, such as constraining resource usage, applying security policies, or modifying container specifications.

### Opportunities

**Decoupled Architecture**: Moving to a plugin-based architecture enables independent development, testing, and deployment of executor functionality while maintaining backward compatibility with existing configurations.

**Enhanced Extensibility**: gRPC-based plugins provide a rich interface that supports all GitLab Runner features including real-time log streaming, artifact management, debugging capabilities, and service container management.

**User Empowerment**: Users can write custom executors that integrate seamlessly with GitLab's CI/CD pipeline, enabling solutions for specialized environments like edge computing, specialized hardware, or compliance-constrained environments.

**Policy and Governance**: Policy steps enable administrators to enforce organizational standards, security requirements, and resource constraints through composable, reusable components.

**Debugging and Observability**: The gRPC interface enables advanced debugging capabilities, including breakpoints, step-through debugging, and real-time inspection of job execution environments.

### Goals

- **Executor Decoupling**: Replace monolithic built-in executors with standalone gRPC plugins that implement the same functionality
- **Plugin Framework**: Establish a comprehensive gRPC plugin framework that supports all GitLab Runner features including log streaming, artifact management, and job lifecycle management
- **Backward Compatibility**: Ensure existing GitLab Runner configurations and job definitions continue to work without modification
- **Three Plugin Types**: Support local, autoscaled, and kubernetes plugin architectures for different execution patterns
- **Extensibility Platform**: Provide a platform for users to implement custom executors that integrate fully with GitLab's CI/CD ecosystem
- **Cross-Platform Support**: Enable plugin development across Linux, Windows, and macOS using the HashiCorp go-plugin framework

### Non-Goals

- **Performance Optimization**: While decoupling may enable future performance improvements, this change prioritizes architectural flexibility over immediate performance gains
- **Breaking Changes**: This proposal does not introduce breaking changes to existing GitLab Runner APIs or configuration formats
- **Runner Core Modification**: The proposal does not require significant changes to GitLab Runner's core job processing logic beyond delegation
- **Immediate Migration**: Existing built-in executors will continue to function alongside the new plugin architecture during transition
- **Protocol Changes**: The proposal does not modify GitLab's job API or communication protocols with GitLab Rails

## Proposal

The proposed architecture introduces pluggable gRPC executors that directly replace GitLab Runner's built-in executors. This approach uses the HashiCorp go-plugin framework to enable external executor plugins that communicate with GitLab Runner via gRPC while maintaining full backward compatibility with existing configurations.

### Core Architecture Components

**Plugin Executor**: A new executor type in GitLab Runner that delegates job execution to external gRPC executor plugins, replacing the built-in executor implementations.

**gRPC Executor Interface**: A standardized interface that all executor plugins implement, providing methods for initialization, job execution, resource management, and lifecycle control.

**Plugin Lifecycle Management**: Process management using HashiCorp go-plugin framework, handling plugin discovery, startup, communication, and cleanup across different platforms.

**Three Plugin Types**:

- **Local Plugins**: Direct job execution on the runner host or in local containers
- **Autoscaled Plugins**: Management of dynamic fleets of VMs or containers for job execution
- **Kubernetes Plugins**: Pod-based job execution in Kubernetes clusters

### Execution Flow

1. **Job Reception**: GitLab Runner receives a job as normal
2. **Plugin Selection**: Runner identifies the appropriate executor plugin based on configuration
3. **Plugin Initialization**: Plugin is loaded and initialized with executor-specific configuration
4. **Resource Reservation**: Plugin reserves capacity for the incoming job
5. **Environment Creation**: Plugin creates the execution environment (VM, container, pod, etc.)
6. **Job Execution**: Plugin manages job execution with real-time log streaming back to Runner
7. **Resource Cleanup**: Plugin handles environment cleanup and resource release

### Plugin Interface

Executor plugins implement the `Executor` interface:

```go
type Executor interface {
    // SchemaSpec returns the plugins config and workload options schema.
    SchemaSpec(ctx context.Context) (config, workloadOptions schema.Type, err error)

    // Init initializes the executor, validating the provided json encoded config.
    Init(ctx context.Context, log *slog.Logger, config []byte) error

    // Discover discovers work that has been assigned to the executor, this
    // could be recent work or previous unfinished work from the past. Iteration
    // is controlled with the cursor.
    Discover(ctx context.Context, cursor uint64, follow bool, fn func(Credentials, uint64) error) error

    // WorkloadOptions returns the default workload options based on the provided workload spec.
    //
    // These workload options can then be modified by the manager and the result is provided
    // back to the executor when Create() is called.
    WorkloadOptions(ctx context.Context, meta Spec) (WorkloadOptions, error)

    // Create instructs the executor to create a new environment.
    Create(ctx context.Context, credentials Credentials, reservation string, w io.Writer, options WorkloadOptions) error

    // Delete deletes work.
    Delete(ctx context.Context, credentials Credentials) error

    // Connects to work.
    Connect(ctx context.Context, credentials Credentials) (io.ReadWriteCloser, error)

    // Reserve provides a reservation for ensuring work can be created.
    Reserve(ctx context.Context) (string, error)

    // Unreserves removes a reversation.
    Unreserve(ctx context.Context, reservation string) error
}
```

### Configuration Examples

Runner configuration remains familiar while adding plugin paths to existing executor sections:

**Kubernetes Plugin Configuration:**

```toml
[[runners]]
  name = "kubernetes-runner"
  url = "https://gitlab.com/"
  token = "runner-token"
  executor = "plugin"

  [runners.plugin]
    plugin_path = "./plugins/kubernetes-executor-plugin"

  [runners.kubernetes]
    # Existing kubernetes configuration preserved
    namespace = "gitlab-runner"
    cpu_limit = "1000m"
    memory_limit = "2Gi"
    service_account = "gitlab-runner"
```

**Autoscaled Plugin Configuration:**

```toml
[[runners]]
  name = "autoscaled-runner"
  url = "https://gitlab.com/"
  token = "runner-token"
  executor = "plugin"

  [runners.plugin]
    plugin_path = "./plugins/autoscaled-executor-plugin"

  [runners.autoscaling]
    # Existing autoscaling configuration preserved
    max_instances = 100
    target_provider = "aws"

  [runners.docker]
    # Docker configuration for containers within VMs
    image = "alpine:latest"
```

**Local Plugin Configuration:**

```toml
[[runners]]
  name = "local-runner"
  url = "https://gitlab.com/"
  token = "runner-token"
  executor = "plugin"

  [runners.plugin]
    plugin_path = "./plugins/local-executor-plugin"

  [runners.docker]
    # Docker configuration for local containers
    image = "alpine:latest"
    volumes = ["/var/run/docker.sock:/var/run/docker.sock"]
```

## Supporting Evidence

This design is supported by proof-of-concept implementations that demonstrate the feasibility of the proposed architecture:

**Merge Requests:**

- **GitLab Runner Plugin Integration**: [MR 5748](https://gitlab.com/gitlab-org/gitlab-runner/-/merge_requests/5748) - Plugin executor implementation and job delegation
- **Kubernetes Executor Plugin**: [MR 1](https://gitlab.com/josephburnett/hello-kubernetes-executor-step/-/merge_requests/1) - Standalone Kubernetes executor plugin

**Documentation:**

- **Demo Video**: [End-to-End Demonstration](https://www.youtube.com/watch?v=5FoeeRnpBV8)
- **Architecture Overview**: Detailed plugin architecture and implementation examples

## Design and implementation details

### Plugin Architecture Overview

The plugin architecture uses the HashiCorp go-plugin framework to enable external executor plugins that communicate with GitLab Runner via gRPC. This provides cross-platform compatibility, robust process management, and secure plugin sandboxing.

**Plugin Discovery and Loading**:

- Plugins are discovered based on the `plugin_path` configuration
- Each plugin is a standalone executable implementing the gRPC Executor interface
- HashiCorp go-plugin handles process lifecycle, communication, and cleanup

**Three Plugin Types**:

**Local Plugins**: Execute jobs directly on the runner host or in local containers

- Direct job execution with minimal overhead
- Can use Docker for containerization or run directly on host
- Suitable for single-machine deployments or development environments

**Autoscaled Plugins**: Manage dynamic fleets of VMs or containers for job execution

- Creates and manages pools of execution environments
- Scales capacity based on job demand
- Integrates with cloud providers (AWS, GCP, Azure) or container orchestrators

**Kubernetes Plugins**: Execute jobs in Kubernetes pods

- Creates pods for job execution with full Kubernetes integration
- Supports service containers, volumes, and Kubernetes-specific features
- Manages pod lifecycle and resource cleanup

### GitLab Runner Integration

GitLab Runner integration requires minimal changes, focused on the new plugin executor:

**Plugin Executor Implementation** (`executors/plugin/plugin.go`):

```go
type executor struct {
    executors.AbstractExecutor
    plugin ExecutorPlugin
}

func (p *executor) Prepare(options common.ExecutorPrepareOptions) error {
    // Load and initialize plugin
    plugin, err := p.loadPlugin(p.Config.Plugin.PluginPath)
    if err != nil {
        return err
    }

    // Initialize plugin with configuration
    config, _ := json.Marshal(p.Config)
    return plugin.Init(context.Background(), p.Logger, config)
}

func (p *executor) Run(cmd common.ExecutorCommand) error {
    // Reserve capacity for job
    reservation, err := p.plugin.Reserve(context.Background())
    if err != nil {
        return err
    }
    defer p.plugin.Unreserve(context.Background(), reservation)

    // Create execution environment
    credentials, err := p.prepareCredentials()
    if err != nil {
        return err
    }

    workloadOptions, err := p.plugin.WorkloadOptions(context.Background(), p.buildSpec())
    if err != nil {
        return err
    }

    // Create and execute job
    err = p.plugin.Create(context.Background(), credentials, reservation, p.Trace, workloadOptions)
    if err != nil {
        return err
    }

    // Connect to execution environment and run job
    conn, err := p.plugin.Connect(context.Background(), credentials)
    if err != nil {
        return err
    }
    defer conn.Close()

    return p.executeJob(conn, cmd)
}
```

### Kubernetes Executor Plugin

The Kubernetes executor plugin demonstrates the full capabilities of the plugin architecture using Arran's interface:

**Plugin Structure**:

```text
plugins/kubernetes-executor-plugin/
├── bin/kubernetes-executor-plugin       # gRPC plugin binary
├── main.go                              # Plugin implementation
├── internal/
│   ├── executor/executor.go             # Kubernetes execution logic
│   └── types/types.go                   # Configuration types
└── examples/                            # Usage examples
```

**Core Implementation**:

```go
type KubernetesExecutorPlugin struct {
    kubeClient kubernetes.Interface
    config     *KubernetesConfig
    logger     *slog.Logger
}

func (k *KubernetesExecutorPlugin) Init(ctx context.Context, log *slog.Logger, config []byte) error {
    k.logger = log

    // Parse kubernetes configuration
    if err := json.Unmarshal(config, &k.config); err != nil {
        return err
    }

    // Create kubernetes client
    k.kubeClient, err = k.createKubernetesClient(k.config)
    return err
}

func (k *KubernetesExecutorPlugin) Reserve(ctx context.Context) (string, error) {
    // Generate unique reservation ID for pod
    return uuid.NewString(), nil
}

func (k *KubernetesExecutorPlugin) Create(ctx context.Context, credentials Credentials, reservation string, w io.Writer, options WorkloadOptions) error {
    // Create pod specification from options
    pod := k.buildPodSpec(credentials, options)

    // Create pod in cluster
    _, err := k.kubeClient.CoreV1().Pods(k.config.Namespace).Create(ctx, pod, metav1.CreateOptions{})
    if err != nil {
        return err
    }

    // Wait for pod to be ready
    return k.waitForPodReady(ctx, credentials.PodName)
}

func (k *KubernetesExecutorPlugin) Connect(ctx context.Context, credentials Credentials) (io.ReadWriteCloser, error) {
    // Create connection to pod for job execution
    return k.createPodConnection(ctx, credentials.PodName)
}

func (k *KubernetesExecutorPlugin) Delete(ctx context.Context, credentials Credentials) error {
    // Delete the pod
    return k.kubeClient.CoreV1().Pods(k.config.Namespace).Delete(ctx, credentials.PodName, metav1.DeleteOptions{})
}
```

### Migration Strategy

The migration strategy ensures backward compatibility while enabling gradual adoption:

**Phase 1: Plugin Framework** (Current)

- HashiCorp go-plugin integration in GitLab Runner
- Plugin executor implementation
- Base plugin infrastructure and interface definition

**Phase 2: Core Plugin Implementation** (In Progress)

- Kubernetes executor plugin
- Local executor plugin (Docker and shell variants)
- Autoscaled executor plugin

**Phase 3: Ecosystem Migration** (Future)

- Migration tools for existing configurations
- Plugin distribution and management system
- Community plugin development

**Phase 4: Legacy Deprecation** (Future)

- Gradual deprecation of built-in executors
- Migration timeline with extensive testing
- Documentation and community support

**Backward Compatibility**:

- Existing executor configurations continue to work without modification
- No changes to job definitions or GitLab Rails job API
- Plugin executor runs alongside existing executors during transition
- Gradual migration timeline with comprehensive testing

## Alternative Solutions

### Custom Executor Enhancement

**Description**: Enhance the existing custom executor to provide better integration with GitLab features.

**Pros**:

- Minimal architectural changes required
- Faster implementation timeline
- Lower risk of breaking existing functionality

**Cons**:

- Limited extensibility compared to gRPC plugins
- Still requires custom executor configuration complexity
- Doesn't solve the fundamental coupling issues
- No support for advanced features like debugging or policy enforcement

### Webhook-Based Executor

**Description**: Implement executor plugins through HTTP webhooks rather than gRPC.

**Pros**:

- Language-agnostic plugin development
- Simpler deployment model for some environments
- Familiar HTTP-based integration pattern

**Cons**:

- Lacks real-time bidirectional communication for log streaming
- Higher latency for frequent communication
- More complex authentication and security model
- No built-in support for debugging capabilities

### Container-Based Executors

**Description**: Package executors as container images that communicate via shared volumes or network protocols.

**Pros**:

- Strong isolation between executor and runner
- Simplified deployment and versioning
- Platform-independent execution

**Cons**:

- Increased complexity for local development and testing
- Performance overhead from container orchestration
- More complex communication patterns
- Resource overhead for container management

### Do Nothing

**Description**: Continue with the current monolithic architecture and address limitations through incremental improvements.

**Pros**:

- No architectural risk or migration complexity
- Continues to support existing use cases
- Minimal development investment required

**Cons**:

- Fails to address fundamental extensibility limitations
- Continues coupling between execution and runner infrastructure
- Limits GitLab's ability to support diverse user requirements
- Misses opportunity for enhanced debugging and policy enforcement
- Prevents users from solving their own execution environment challenges

The proposed gRPC plugin architecture provides the best balance of extensibility, flexibility, and backward compatibility while enabling advanced features that are not possible with alternative approaches.

## Implementation Challenges

### Plugin Lifecycle Management

- **Discovery and Loading**: Plugins must be discovered, validated, and loaded dynamically based on configuration references
- **Version Compatibility**: Managing compatibility between runner versions and plugin versions across different deployment environments
- **Failure Handling**: Graceful degradation when plugins fail to start, become unresponsive, or crash during execution
- **Resource Management**: Preventing plugin resource leaks, managing plugin memory usage, and ensuring proper cleanup on shutdown
- **Security**: Validating plugin authenticity, sandboxing plugin execution, and managing plugin permissions
- **Process Management**: Reliable plugin process lifecycle management across different platforms

### Deployment and Operations Complexity

- **Distribution**: Mechanism for distributing, versioning, and updating plugins across runner fleets
- **Configuration Management**: Managing plugin-specific configuration alongside runner configuration, including validation and schema evolution
- **Monitoring and Observability**: Comprehensive observability into plugin health, performance metrics, and failure modes
- **Debugging Distributed Systems**: Troubleshooting issues that span multiple processes and gRPC boundaries
- **Plugin Registry**: Centralized or distributed registry for plugin discovery and metadata management
- **Rollback Strategies**: Safe rollback mechanisms when plugin updates cause issues

### Development and Maintenance

- **Plugin SDK**: Comprehensive SDK and tooling for plugin development, testing, and debugging
- **API Stability**: Maintaining backward compatibility in plugin APIs while evolving functionality
- **Testing Strategy**: Integration testing across plugin boundaries and end-to-end validation
- **Documentation**: Comprehensive documentation for plugin developers and operators

## Implementation Status

This design document describes the target architecture for production implementation. A proof-of-concept has been developed to validate the feasibility of this approach, demonstrating end-to-end job execution through the proposed architecture with real Kubernetes clusters and GitLab.com integration.

The production implementation will require:

- **Requirements Breakdown**: Detailed analysis and breakdown into implementable issues
- **Comprehensive Testing Strategy**: Unit, integration, and end-to-end testing across all components
- **Migration Planning**: Phased migration approach with backward compatibility guarantees
- **Plugin Management Tooling**: Tools for plugin development, deployment, and lifecycle management
- **Security Review**: Comprehensive security analysis of the plugin architecture and sandboxing mechanisms
- **Performance Validation**: Benchmarking and optimization to ensure acceptable performance characteristics
- **Documentation and Training**: Complete documentation for users, administrators, and plugin developers
