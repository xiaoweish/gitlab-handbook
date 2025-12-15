---
title: Modularized development components
status: proposed
creation-date: "2025-11-05"
authors:
    - "@gitlab.mschoenlaub"
    - "@kkloss"
coaches:
    - "@splattael"
dris:
    - "@mgamea"
owning-stage: "~devops::developer experience"
participating-stages: []
# Hides this page in the left sidebar. Recommended so we don't pollute it.
toc_hide: true
---

<!-- Design Documents often contain forward-looking statements -->
<!-- vale gitlab.FutureTense = NO -->

<!-- This renders the design document header on the detail page, so don't remove it-->
{{< engineering/design-document-header >}}

<!--
Don't add a h1 headline. It'll be added automatically from the title front matter attribute.

For long pages, consider creating a table of contents.
-->

> [!note]
> This is a sub-blueprint for [Cloud-native development](../_index.md)

## Summary

The current architectural design of the GitLab Development Kit (GDK)
poses significant scalability and ownership concerns with a risk in
increasing maintenance cost for the GDK maintainers, stability concerns,
and adopting modern, cloud-native technologies in development.

By moving to a declarative, self-service model, we also align development
environment setups with the company-wide [Component Ownership Model](../../../../infrastructure/production/component-ownership-model.md).

## Motivation

We use the GitLab Development Kit (GDK) to set up GitLab development
instances for local development and reviews. It orchestrates required and
optional services, manages service configuration, and assists in
troubleshooting.

### Problem statement

The monolithic architecture of GDK creates significant pain points that
impact development velocity and system stability.

**Tight coupling between component integration and orchestration code**:
Component definitions are scattered across the GDK codebase in at least six
different locations spanning three programming languages (Ruby, Shell,
ERB templates). This includes component configuration in `config.rb`,
repository definitions in Makefiles, installation instructions in Make
targets, runtime metadata in static service files, and configuration
templates in a global directory. This tight coupling makes it impossible
to modify or test a component in isolation.

**Monolithic nature preventing modular ownership**: All component
integration code lives within GDK core, forcing every component addition
or modification to go through the Development Tooling team. There is no
clear interface or contract that component owners can implement
independently, creating a bottleneck for service integration and making
ownership attribution impossible.

**Lack of component integration testability**: GDK has no test framework
for validating that component services start correctly, respond to health
checks, or integrate properly with their dependencies. This results in
integration bugs regularly escaping to CI pipelines, the master branch,
and even production deployments. Developers discover broken integrations
only after time-consuming setup processes, often hours into their work.

**Absence of clear ownership boundaries**: Many component integrations
remain untested and unmaintained. When services fail, it's unclear
whether the issue lies in GDK orchestration code or the component itself,
leaving the Development Tooling team responsible for service-caused
instabilities they don't own.

### Current challenges

These architectural limitations manifest in concrete challenges:

**Reactive troubleshooting burden**: Developers spend significant time
troubleshooting GDK issues that are difficult to diagnose due to the lack
of component isolation.

**Slow component integration**: Setting up and integrating new services
takes 2–3 days for complex features such as AI services. This involves
navigating the GDK codebase to find all the places that need modification,
understanding implicit dependencies, and manually testing integration
points without automated verification.

**Unmaintained component integrations**: Without clear ownership
attribution, many component integrations deteriorate over time. Component
owners lack visibility into the GDK integration health of their services, and
the Development Tooling team lacks the domain expertise and capacity to
maintain all 40+ components effectively.

### Impact on business

This monolithic architecture directly impacts the GitLab development
velocity:

- **Engineering productivity**: The 2-3 day integration time for new
  services multiplied across teams significantly slows feature delivery,
  particularly for strategic initiatives like AI capabilities.
- **Increased maintenance costs**: Around [77% of the internal support requests via Slack](https://gitlab.com/gitlab-org/quality/tooling/team/-/work_items/137)
  and [33% of bug-reports](https://gitlab.com/gitlab-org/gitlab-development-kit/-/issues/3152) relating to GDK, which are handled by the Development Tooling team,
  are about component-specific issues instead of improving core GDK
  functionality. This friction reduces the innovation velocity of this
  team.
- **Quality and stability concerns**: [Integration bugs](https://gitlab.com/groups/gitlab-org/-/epics/20070#note_2942099171) escaping to
  production create customer-facing incidents and erode confidence in the
  development workflow.

### Goals

- Create a decoupled, declarative interface to register GDK components.
- Separate GDK components from GDK core code.
- Establish clear component ownership (and stability!) attribution.
- Ease the integration of future components into GDK with the declarative interface and documentation.

### Non-Goals

- Improve stability of components.
- Physically isolate component services.

### Success Metrics

- **Service Integration Velocity**: 50% reduction in effort needed to integrate new services with GDK,
  including the first bug-fixing iterations.
- **Reduced Reactive Work for Developer Experience Team**: 50% reduction in number of bug-reports and support requests related to integrated services.

## Proposal

By modularizing GDK, we transform the current monolithic development
environment architecture into a **component-based architecture** where
each GitLab component (such as Rails, Gitaly, Workhorse, PostgreSQL, and
Redis) becomes a self-contained module that allows for integration
through a standardized interface and logical isolation from the core GDK
framework.

### Standardized component interface

Each GDK component exposes a consistent contract that defines:

- **Dependencies**: What other components this service requires (e.g., Rails requires PostgreSQL)
- **Configuration**: Environment variables, ports, and settings the component needs
- **Health checks**: How to verify the component is running correctly
- **Lifecycle hooks**: Service start commands, setup instructions, and initialization procedures

New components can be integrated by implementing this standard,
well-known interface without having to modify the core GDK code. This
makes it much easier for component owners to integrate their component
into GDK.

### Migration Path

The transition to modularized GDK happens incrementally.

1. **Foundation**: Establish the base component interface standard
1. **Health checks**: Introduce component ownership and smoke tests for each component
1. **Immediate results**: Refactor 3-5 core services (Rails, PostgreSQL, Redis)
1. **Default**: Make modular mode the default for new GDK installations
1. **Expansion**: Convert remaining services to modular components

This approach ensures that existing GDK installations continue to work
unchanged during the transition. It also provides immediate results by
adding smoke tests to yet untested components and refactoring a few
components as examples.

## Design and implementation details

We are proposing a Ruby DSL component definition that records the
following properties about a component in a single file per component:

- Name (inferred from directory)
- Owning product category
- Optional: Repository
- File templates
- Component configuration
- Automated installation commands
- CI verification steps (aka. integration smoke tests)
- Services
  - Enabled status
  - Runtime command
  - Environment variables

### Comparison

| Property | Before | After |
| --- | --- | --- |
| Ownership | Not defined | Defined in each `GDK.rb` |
| Repository | Defined in Makefiles and in global `config.rb` | Defined in each `GDK.rb` |
| File templates | In the global `support/templates/` directory | In `components/<name>/` directory |
| Component configuration | In global `config.rb` | Defined in each `GDK.rb` |
| Installation commands | In Makefiles | Defined in each `GDK.rb` |
| Service definition | In static `lib/gdk/services/*.rb` files | Dynamically in each `GDK.rb` |

### Component directory structure

Each component file and the associated file templates, such as
`gitaly.config.toml`, are stored in the `components` directory in
folder that's named in kebab-case after the component name, such as
`gitlab-http-router`. This allows GDK to infer the name from a single
source of truth.

```plaintext
<gdk_root>
└── components/
    ├── gitaly/
    │   ├── GDK.rb                    # Component definition
    │   └── gitaly.config.toml.erb    # Configuration template
    ├── workhorse/
    │   ├── GDK.rb
    │   └── config.toml.erb
    └── redis/
        ├── GDK.rb
        └── redis.conf.erb
```

This structure provides clear separation of concerns and makes component
ownership explicit through directory boundaries. It also enables us to
use the `CODEOWNERS` feature of GitLab to enforce component ownership boundaries.

### Code Ownership Integration

Each component directory is assigned to its **owning team** via `.gitlab/CODEOWNERS`:

\```plaintext
/components/gitaly/          @...
/components/workhorse/       @...
/components/redis/           @...
/components/gitlab-rails/    @...
\```

> [!note]
> It should be enforced that code owners for components are always teams, never individuals.

This integration provides:

- Automatic code review routing: Component changes require approval from the owning team, reducing bottlenecks on Development Tooling
- Clear accountability: Ownership is visible in the GitLab UI and embedded in the repository structure
- Stability attribution: Metrics dashboards can attribute GDK errors and performance issues to specific component teams
- Self-service improvements: Teams can iterate on their component definitions without waiting for GDK maintainer availability

For third-party components (PostgreSQL, Redis, Elasticsearch), ownership defaults to the Development Tooling team until component-specific owners are identified.

### Configuration type system

The configuration DSL supports the following types. This meta schema is
the same as is already being used in GDK to define config value types
and defaults, which speeds up migrations to components and keeps the
`gdk.yml` config file compatible.

- `bool(name) { default_value }` - Boolean configuration
- `path(name) { default_path }` - File system paths
- `string(name) { default_string }` - String values
- `int(name) / integer(name) { default_int }` - Integer values
- `array(name) { default_array }` - Array values
- `hash(name) / hash_setting(name) { default_hash }` - Hash/dictionary values
- `port(name, service_name) { default_port }` - Port numbers with service name mapping
- `settings(name) { ... }` - Nested configuration settings group
- `settings_array(name, size: -> { count }) { |i| ... }` - Array of settings groups with dynamic sizing
- `anything(name) { default_value }` - Unrestricted type for any value (like URI objects)

Configuration values are lazily evaluated, allowing them to reference
other configuration values and adapt to the development environment.

### Service runtime types

Services can specify different runtime types:

- **Command** (default): Traditional process execution
- **Docker** (future): Future container-based execution for isolated services
- **Runway** (future): Support for Runway-based services

The runtime specification allows GDK to evolve toward containerized
development without breaking existing components.

### Component lifecycle

Components follow a standardized lifecycle:

1. **Discovery**: GDK scans the `components/` directory and loads all `GDK.rb` files
1. **Configuration**: Component configuration is merged with user-provided settings
1. **Dependency resolution**: Component dependencies are resolved to determine initialization order
1. **Service registration**: Services are registered with the [service runtime](../2-isolation/#service-runtime) based on the configuration

After these steps, GDK can enter the components into the following
workflows:

1. **Update**: GDK performs a dependency-aware update of all components, setting up those that aren't set up yet
1. **Reconfigure**: GDK generates all config files based on the registered templates
1. **Runtime**: Services are started, stopped, and monitored according to their definitions
1. **Verify**: In CI, components are set up based on the instructions and smoke-tested

TODO: update steps

### Migration strategy

The migration follows a phased approach to minimize risk:

1. **Step 1 - Metadata only**: Create component definition files containing only metadata (name, owner, repository). This establishes the directory structure without changing GDK behavior.
1. **Step 2 - CI health checks**: Implement automated testing that validates component definitions and ensures services start correctly. This provides a safety net for subsequent migrations.
1. **Step 3 - Parser implementation**: Build the component definition parser and integrate it with GDK core. Initially, this runs in parallel with existing code paths for validation.
1. **Step 4 - Incremental migration**: Migrate components one at a time, starting with simple, stable components. Each migration is validated through CI before proceeding to the next component.
1. **Step 5 - Deprecation**: Once all components are migrated, remove the old component registration code paths.

### Ownership and stability attribution

Each component definition explicitly declares its owning product category
through the `owner` field. This enables:

- Clear accountability for component stability and maintenance
- Automated routing of component-related issues to the correct team
- Metrics and dashboards showing component health by owning team
- Self-service component updates without requiring GDK maintainer involvement

When a component service fails, GDK can display the owning team
information, directing developers to the appropriate support channels.

This also allows us to separately track core bugs of GDK, which alongside
additions and improvements to the component definition schema and core
CLI tool, is the only work the Development Tooling team should be
responsible for in GDK.

Likewise, this allows us to establish error budgets, similar to
production, so that GDK stability is attributed to component owners. To
visualize this, we will create a Grafana dashboard showing stability for
each component, which will be used by the owners to be aware of them and
remediate these themselves.

### Backward compatibility

During the migration period, GDK maintains backward compatibility by:

- Supporting both old and new component registration methods simultaneously
- Providing a compatibility layer that merges the definitions internally
- Ensuring that user-facing commands and workflows remain unchanged
- Validating that migrated components produce identical configuration output

This allows for a gradual migration without disrupting existing GDK users.

### Testing framework

TODO: maybe remove this

The new architecture enables comprehensive component testing:

- **Definition validation**: Ensure component definitions are syntactically correct and complete
- **Configuration generation**: Verify that templates render correctly with various configuration inputs
- **Service startup**: Test that services start successfully and respond to health checks
- **Dependency resolution**: Validate that component dependencies are correctly ordered
- **Integration tests**: Ensure components work together as expected

These tests run in CI for every component change, providing confidence in component stability.

## Example component definition

The component definition _could_—like the existing GDK configuration
syntax—be a Ruby DSL. It _could_ look something like this:

```rb
# /components/gitaly/GDK.rb
GDK.component do
  needs :gitlab
  owner :gitaly
  repository 'http://gitlab.com/gitlab-org/gitaly.git'

  templates do |tasks, config|
    tasks.add_template(name: 'gitaly/gitaly.config.toml', erb_extra_args: { node: config.gitaly })
    # ...
  end

  setup do
    # Before this is run, the repository will be cloned and checked out
    GDK::ToolVersionManager.install
    GDK::Shellout.new(%w[support/migrate-praefect]).stream
    GDK::Shellout.new(%w[make]).stream
  end

  verify do |config|
    # gitaly is a default service, so it's enabled by default

    GDK.services.start!
    GDK::Verify.wait_for_socket(config.gitaly.address)
    GDK::Verify.expect_socket_response(config.gitaly.address, '{"status":"OK"}')
  end

  config do
    bool(:skip_compile) { config.__supports_precompiled_binaries }
    bool(:skip_setup) { false }
    path(:dir) { config.gdk_root.join('gitaly') }
    bool(:enabled) { !config.praefect? || storage_count > 1 }
    path(:address) { config.gdk_root.join('gitaly.socket') }
    # ...
  end

  services do |config|
    service :gitaly do
      enabled { config.gitaly? }

      command do
        %(support/exec-cd gitaly #{config.gitaly.__gitaly_build_bin_path} serve #{config.gitaly.config_file})
      end

      env do
        {
          EXAMPLE_VARIABLE: "true"
        }
      end
    end

    config.gitaly.cluster_count.times do |i|
      service "gitaly-#{i}" do
        # ...
      end
    end
  end
end
```

## Alternative Solutions

### Assign ownership without modularization

- **Pros**: low upfront cost.
- **Cons**: stability stays near impossible to attribute and adding new services stays cumbersome.

### Do nothing

- **Pros**: no upfront cost.
- **Cons**: more reactive work for Development Tooling slowing planned efforts, worse developer experience due to inaction from other teams, and adding new services stays cumbersome.
