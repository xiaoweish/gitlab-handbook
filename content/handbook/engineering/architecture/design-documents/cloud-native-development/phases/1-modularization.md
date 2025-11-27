---
title: Modularized development components
status: proposed
creation-date: "2025-11-05"
authors: [ "@gitlab.mschoenlaub", "@kkloss" ]
coaches: [ "@username" ]
dris: [ "@mgamea" ]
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
> This is a sub-blueprint for [Cloud-native development](.) (link pending until first MR is merged).

## Summary

The current architectural design of the GitLab Development Kit (GDK)
poses significant scalability and ownership concerns that risk an
increasing maintenance cost for the GDK maintainers, stability concerns,
and adopting modern, cloud-native technologies in development.

By moving to a declarative, self-service model, we also align development
environment setups with the company-wide [Component Ownership Model](../../../infrastructure/production/component-ownership-model.md).

## Motivation

We use the GitLab Development Kit (GDK) to set up GitLab development
instances for local development and reviews. It orchestrates required and
optional services, manages service configuration, and assists in
troubleshooting.

Its architectural design has changed a lot since its creation in 2014 but
it hasn't kept up with the scaling needs of GitLab development. Today,
GDK already manages 40+ components, with more being added each year (7
added in 2024), especially as soon as GDK supports Runway services.

Adding a component to GDK requires changing core code in GDK in at least
six places across three different programming languages, such as
component configuration, its repository, installation and update
instructions, runtime metadata, or config file templates. Additionally,
there is no test framework for ensuring that component services are
working correctly.

This architectural debt also leaves the GDK maintainers (the Development
Tooling team) with the responsibility for service-caused instabilities,
while making it hard to collaborate without a clearly defined interface.

### Goals

- Create a decoupled, declarative interface to register GDK components.
- Separate GDK components from GDK core code.
- Establish clear component ownership (and stability!) attribution.
- Ease the integration of future components into GDK with the declarative interface and documentation.

### Non-Goals

- Improve stability of components.
- Physically isolate component services.

## Proposal

We propose modularizing the current GDK architecture by migrating Ruby
and `Procfile` service definitions, Makefiles, component configuration,
configuration file templates, Rake tasks, and Shell scripts to a single
definition file for each component.

We propose a multi-staged migration to ensure that GDK stability is not
negatively affected by it.

1. Create component definition files with only metadata
1. Add CI health checks
1. Implement the component definition parsing logic
1. Incrementally migrate component definition files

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
`gitaly.config.toml`, are stored in a the `components` directory in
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
use the `CODEOWNERS` feature of GitLab to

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
- `anything(name) { default_value }` - Unrestricted type for any value (e.g., URI objects)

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
1. **Service registration**: Services are registered with the runit process manager based on the configuration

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
    service :gitaly, runtime: :docker do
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

<!--
This section should contain enough information that the specifics of your
change are understandable. This may include API specs (though not always
required) or even code snippets. If there's any ambiguity about HOW your
proposal will be implemented, this is the place to discuss them.

If you are not sure how many implementation details you should include in the
document, the rule of thumb here is to provide enough context for people to
understand the proposal. As you move forward with the implementation, you may
need to add more implementation details to the document, as those may become
valuable context for important technical decisions made along the way. A
document is also a register of such technical decisions. If a technical
decision requires additional context before it can be made, you probably should
document this context in a document. If it is a small technical decision that
can be made in a merge request by an author and a maintainer, you probably do
not need to document it here. The impact a technical decision will have is
another helpful information - if a technical decision is very impactful,
documenting it, along with associated implementation details, is advisable.

If it's helpful to include workflow diagrams or any other related images.
Diagrams authored in GitLab flavored markdown are preferred. In cases where
that is not feasible, images should be placed under `images/` in the same
directory as the `index.md` for the proposal.
-->

## Alternative Solutions

<!--
It might be a good idea to include a list of alternative solutions or paths considered, although it is not required. Include pros and cons for
each alternative solution/path.

"Do nothing" and its pros and cons could be included in the list too.
-->
