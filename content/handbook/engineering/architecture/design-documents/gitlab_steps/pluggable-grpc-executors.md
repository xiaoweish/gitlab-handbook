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

This design document presents the architectural transformation of GitLab Runner from built-in executors to pluggable gRPC executor plugins. The proposal introduces three plugins to replace existing executors: **local** (replaces shell/docker), **autoscaled** (replaces instance/docker-autoscaler), and **kubernetes** (replaces kubernetes executor), while maintaining complete backward compatibility.

Each plugin implements a standardized gRPC interface and uses the HashiCorp go-plugin framework. This decouples execution logic from GitLab Runner core, enabling users to implement custom executors without modifying GitLab Runner source code.

## Motivation

GitLab Runner's current architecture embeds all executor logic within the binary, creating limitations for extensibility and independent development. Users requiring custom execution environments must either modify GitLab Runner source code or use the limited "custom executor" which lacks native integration with GitLab features.

The plugin architecture addresses these limitations by:

- **Decoupling execution logic** from GitLab Runner core for independent development and testing
- **Enabling extensibility** through gRPC plugins with full GitLab feature integration
- **Supporting specialized environments** like HPC clusters and specialized hardware

### Goals

- **Executor Decoupling**: Replace built-in executors with standalone gRPC plugins that implement the same functionality
- **Plugin Framework**: Establish a comprehensive gRPC plugin framework that supports all GitLab Runner features including log streaming, artifact management, and job lifecycle management
- **Backward Compatibility**: Ensure existing GitLab Runner configurations and job definitions continue to work without modification
- **Built-in Executor Replacement**: Implement three plugins to replace existing built-in executors: local plugin (replaces shell/docker), autoscaled plugin (replaces instance/docker-autoscaler), and kubernetes plugin (replaces kubernetes)
- **Extensibility Platform**: Provide a platform for users to implement custom executors that integrate fully with GitLab's CI/CD ecosystem
- **Cross-Platform Support**: Enable plugin development across Linux, Windows, and macOS using the HashiCorp go-plugin framework

### Non-Goals

- **Configuration Simplification**: This proposal does not address runner configuration complexity and maintains existing configuration formats
- **Performance Optimization**: While decoupling may enable future performance improvements, this change prioritizes architectural flexibility over immediate performance gains
- **Breaking Changes**: This proposal does not introduce breaking changes to existing GitLab Runner APIs or configuration formats
- **Runner Core Modification**: The proposal does not require significant changes to GitLab Runner's core job processing logic beyond delegation
- **Protocol Changes**: The proposal does not modify GitLab's job API or communication protocols with GitLab Rails

### Plugin Architecture vs Custom Executor

The plugin architecture provides significant advantages over the existing custom executor approach:

| Feature | Custom Executor | gRPC Plugin Architecture |
|---------|-----------------|-------------------------|
| **Integration** | Script-based with limited GitLab feature access | Native gRPC integration with full GitLab features |
| **Real-time Logging** | No real-time log streaming | Bidirectional streaming for real-time logs |
| **Artifact Management** | Limited artifact handling | Full artifact upload/download support |
| **Resource Management** | Manual script-based cleanup | Built-in reservation and cleanup lifecycle |
| **Debugging** | Basic script debugging only | Full debugging support through gRPC |
| **Language Support** | Any language via scripts | Go primary, other languages via gRPC |
| **Process Management** | Manual process handling | HashiCorp go-plugin framework |
| **Security** | Script execution risks | Process sandboxing and isolation |

## Proposal

The proposed architecture introduces pluggable gRPC executors that directly replace GitLab Runner's built-in executors. This approach uses the HashiCorp go-plugin framework to enable external executor plugins that communicate with GitLab Runner via gRPC while maintaining full backward compatibility with existing configurations.

### Core Architecture Components

**Plugin Executor**: A new executor type in GitLab Runner that delegates job execution to external gRPC executor plugins, replacing the built-in executor implementations.

**gRPC Executor Interface**: A standardized interface that all executor plugins implement, providing methods for initialization, job execution, resource management, and lifecycle control.

**Plugin Lifecycle Management**: Process management using HashiCorp go-plugin framework, handling plugin discovery, startup, communication, and cleanup across different platforms.

**Built-in Executor Replacements**:

- **Local Plugin**: Replaces shell and docker executors - direct job execution on the runner host or in local containers
- **Autoscaled Plugin**: Replaces instance and docker-autoscaler executors - manages dynamic fleets of VMs with optional containerization
- **Kubernetes Plugin**: Replaces kubernetes executor - creates and manages pods for job execution

### Execution Flow

The execution flow demonstrates how GitLab Runner coordinates with plugins through specific gRPC method calls:

1. **Job Reception**: GitLab Runner receives a job as normal
2. **Plugin Selection**: Runner identifies the appropriate executor plugin based on configuration
3. **Plugin Initialization**: `Init(ctx, logger, config)` - Plugin is loaded and initialized with executor-specific configuration
4. **Resource Reservation**: `Reserve(ctx)` - Plugin reserves capacity and returns a reservation ID
5. **Environment Creation**: `Create(ctx, credentials, reservation, writer, options)` - Plugin creates the execution environment (VM, container, pod, etc.)
6. **Job Execution**: `Connect(ctx, credentials)` - Plugin provides connection for job execution with real-time log streaming back to Runner
7. **Resource Cleanup**: `Delete(ctx, credentials)` and `Unreserve(ctx, reservation)` - Plugin handles environment cleanup and resource release

**Example Method Call Sequence:**

```go
// Plugin initialization
plugin.Init(ctx, logger, configBytes)

// Job execution cycle
reservationID, _ := plugin.Reserve(ctx)
workloadOpts, _ := plugin.WorkloadOptions(ctx, jobSpec)
plugin.Create(ctx, creds, reservationID, logWriter, workloadOpts)
conn, _ := plugin.Connect(ctx, creds)
// ... execute job through connection ...
plugin.Delete(ctx, creds)
plugin.Unreserve(ctx, reservationID)
```

### Plugin Interface

Executor plugins implement the `Executor` interface:

```go
type Executor interface {
    // SchemaSpec returns the plugins config and workload options schema.
    SchemaSpec(ctx context.Context) (config, workloadOptions schema.Type, err error)

    // Init initializes the executor, validating the provided json encoded config.
    Init(ctx context.Context, log *slog.Logger, config []byte) error

    // Discover discovers work that has been assigned to the executor, this
    // could be recent work or previous unfinished work from the past. This method
    // is used for reconnecting to existing jobs after a runner restart. Iteration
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

    // Unreserves removes a reservation.
    Unreserve(ctx context.Context, reservation string) error
}
```

### Configuration Examples

Runner configuration remains familiar while adding plugin paths to existing executor sections. The `plugin_path` specifies the executable binary that implements the gRPC Executor interface for the desired plugin:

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

**Built-in Executor Replacements**:

**Local Plugin**: Replaces shell and docker executors

- Direct job execution with minimal overhead
- Can use Docker for containerization or run directly on host
- Suitable for single-machine deployments or development environments

**Autoscaled Plugin**: Replaces instance and docker-autoscaler executors

- Creates and manages pools of VMs for job execution
- Scales capacity based on job demand
- Integrates with cloud providers (AWS, GCP, Azure)
- Can run jobs with or without Docker within the VMs

**Kubernetes Plugin**: Replaces kubernetes executor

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

The Kubernetes executor plugin demonstrates the full capabilities of the plugin architecture:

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

Existing executor configurations continue to work without modification. Users can gradually migrate when ready:

**Before (Current Configuration):**

```toml
[[runners]]
  name = "kubernetes-runner"
  url = "https://gitlab.com/"
  token = "runner-token"
  executor = "kubernetes"

  [runners.kubernetes]
    namespace = "gitlab-runner"
    cpu_limit = "1000m"
    memory_limit = "2Gi"
```

**After (Plugin Configuration):**

```toml
[[runners]]
  name = "kubernetes-runner"
  url = "https://gitlab.com/"
  token = "runner-token"
  executor = "plugin"

  [runners.plugin]
    plugin_path = "./plugins/kubernetes-executor-plugin"

  [runners.kubernetes]
    # Same configuration preserved
    namespace = "gitlab-runner"
    cpu_limit = "1000m"
    memory_limit = "2Gi"
```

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

- **Distribution**: Mechanism for distributing, versioning, and updating plugins across runner fleets. Initially, plugins will be deployed as standalone binaries alongside GitLab Runner installations.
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

**Current Status**: This design document describes the target architecture for production implementation. A proof-of-concept has been developed and successfully tested, demonstrating end-to-end job execution through the plugin architecture with real Kubernetes clusters and GitLab.com integration.

**Proof-of-Concept Scope**: The PoC validates the core plugin framework, gRPC communication, and basic job execution flow. It demonstrates that the proposed architecture is technically feasible but is not production-ready for customer use.

**Production Readiness**: Full production implementation requires additional development work outlined below.

The production implementation will require:

- **Requirements Breakdown**: Detailed analysis and breakdown into implementable issues
- **Comprehensive Testing Strategy**: Unit, integration, and end-to-end testing across all components
- **Migration Planning**: Phased migration approach with backward compatibility guarantees
- **Plugin Management Tooling**: Tools for plugin development, deployment, and lifecycle management
- **Security Review**: Comprehensive security analysis of the plugin architecture and sandboxing mechanisms
- **Performance Validation**: Benchmarking and optimization to ensure acceptable performance characteristics
- **Documentation and Training**: Complete documentation for users, administrators, and plugin developers
