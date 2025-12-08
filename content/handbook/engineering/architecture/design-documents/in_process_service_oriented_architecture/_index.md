---
title: In-process service-oriented architecture
status: proposed
creation-date: "2025-11-20"
authors: [ "@minac" ]
coaches: [ TBD ]
dris: [ "minac" ]
owning-stage: "~devops::security risk management"
participating-stages: []
# Hides this page in the left sidebar. Recommended so we don't pollute it.
toc_hide: true
---

<!-- Design Documents often contain forward-looking statements -->
<!-- vale gitlab.FutureTense = NO -->

<!-- This renders the design document header on the detail page, so don't remove it-->
{{< engineering/design-document-header >}}

## Summary

Splitting our monolithic Rails application into domain-focused Rails Engines will bring clear architectural boundaries, improved maintainability, and higher development velocity. By encapsulating each domain—such as CI, SEC, etc.—inside its own engine, we ensure that domain logic, data models, and business rules remain isolated and easier to reason about. This modular structure reduces accidental coupling, and makes it far easier to understand and extend individual parts of the system. Each engine becomes a cohesive unit with its own responsibilities, internal APIs, and test suite, significantly increasing the clarity and predictability of the overall codebase.

We acknowledge that a [previous proposal](/handbook/engineering/architecture/design-documents/composable_codebase_using_rails_engines) suggested using Rails Engines based on technical layers—such as splitting the application into REST API, GraphQL API, and similar boundaries—and that approach was ultimately rejected. However, the proposal here differs fundamentally in its intent and design. Rather than separating the application by interface layers, this proposal focuses on splitting it by domains, aligning with natural business boundaries and domain-driven architecture principles. This domain-oriented approach avoids the pitfalls of the earlier layered proposal by creating cohesive vertical slices of functionality rather than artificial technical separations, offering clearer ownership, better isolation, and more meaningful long-term architectural benefits.

## Motivation

Adopting a domain-based Rails Engine architecture will give us a cleaner, more modular foundation that improves both day-to-day development and long-term scalability. By isolating each domain into its own engine, we reduce cognitive overhead, limit the blast radius of changes, and make the system easier to understand and maintain. This separation allows our CI pipeline to run faster by testing only the affected components, improving productivity while reducing computational costs. It also protects developers from flaky tests in unrelated areas of the codebase, resulting in more stable builds and smoother workflows. Most importantly, this modular structure positions us for a gradual and low-risk evolution toward a Service-Oriented Architecture (SOA) in the future, giving us flexibility as the system grows.

### Key motivations

- Clear separation of domains, making the codebase easier to reason about
- Reduced CI pipeline time, increasing productivity and lowering compute cost
- Less exposure to flaky tests in unrelated parts of the system
- Easier future transition toward a Service-Oriented Architecture (SOA)

### Goals

As a first step toward a more modular architecture, the initial goal of this project will be to extract the SEC domain into its own Rails Engine. This domain is a strong candidate for extraction because it represents a cohesive set of responsibilities that can be isolated without disrupting the rest of the system. By encapsulating SEC into a dedicated engine, we will validate our approach, establish the patterns and tooling needed for future extractions, and immediately benefit from clearer boundaries around its logic and behavior. This initial extraction will serve as both a proof of concept and a foundation for further modularization efforts, allowing us to refine our methodology while delivering tangible improvements to maintainability, testing reliability, and development efficiency.

### Non-Goals

At this stage, the scope of the project is intentionally limited to extracting only the SEC domain into its own Rails Engine. The rest of the application will remain exactly as it is, without any structural changes or domain extractions. We are not attempting a full-scale modularization, a multi-engine refactor, or any form of service decomposition beyond the SEC domain. No other domains will be reorganized, renamed, or isolated during this phase. The objective is to keep the overall system intact while validating the modularization approach in a controlled and low-risk manner. If successful, this groundwork will inform future decisions, but those efforts are explicitly out of scope for this initial project.

## Proposal

To move toward a more maintainable and scalable architecture, we propose extracting the SEC domain into a dedicated Rails Engine. While the current monolith offers simplicity, ease of deployment, and a single shared codebase, it also comes with growing drawbacks—tightly coupled domains, increased cognitive load, slow CI pipelines, and a higher likelihood that changes in one area will unintentionally affect others. By shifting the SEC domain into an engine, we retain the operational simplicity of a monolith while gaining many of the benefits of modularization: clearer boundaries, independent testing, improved isolation from flaky or unrelated code, and a more predictable development experience. Although an engine introduces some overhead the trade-off is favorable, as it positions us for better long-term maintainability and provides a smoother path toward service-oriented architecture if we choose to evolve in that direction.

## Design and implementation details

The implementation will begin by extracting the SEC domain into its own Rails Engine while introducing strict boundaries that control how it interacts with the rest of the monolith. Because the SEC engine may still require data or behavior from the main application, we will expose a dedicated set of Facade objects in the monolith that provide a stable and well-defined API for all SEC-related integrations. These facades will ensure that the engine communicates with the main application through explicit, intentional contracts rather than through direct dependencies on internal models or services.

Here you can see how different engines are planned to be communicating with each other and the core application;

```mermaid
flowchart LR
    Clients[Clients]

    subgraph RailsMonolith["GitLab Monolith"]
      direction TB

      ActionDispatch["Rails ActionDispatch"]

      subgraph EngineCI["Engine: CI"]
        direction TB

        subgraph EngineCIDomain["Domain Specific"]
            CIModels["Models"]
            CIControllers["Controllers"]
            CIServices["Services"]
            CIOthers["..."]
        end

        EngineCIFacade["CI Facade"]

        EngineCIFacade --> CIModels
        EngineCIFacade --> CIServices
        EngineCIFacade --> CIOthers
      end

      subgraph EngineSEC["Engine: SEC"]
        direction TB

        subgraph EngineSECDomain["Domain Specific"]
            SECModels["Models"]
            SECControllers["Controllers"]
            SECServices["Services"]
            SECOthers["..."]
        end

        EngineSECFacade["SEC Facade"]

        EngineSECFacade --> SECModels
        EngineSECFacade --> SECServices
        EngineSECFacade --> SECOthers
      end

      subgraph CoreApp["Core App"]
        direction TB

        subgraph CoreAppDomain["Domain Specific"]
            CoreModels["Models"]
            CoreControllers["Controllers"]
            CoreServices["Services"]
            CoreOthers["..."]
        end

        CoreAppFacade["Core App Facade"]

        CoreAppFacade --> CoreModels
        CoreAppFacade --> CoreServices
        CoreAppFacade --> CoreOthers
      end

      EngineSEC --> CoreAppFacade
      EngineSEC --> EngineCIFacade

      ActionDispatch --> CoreControllers
      ActionDispatch --> SECControllers
      ActionDispatch --> CIControllers
    end

    Clients --> ActionDispatch
```

Here we can see an example user facade that can be used by the SEC engine;

```ruby
# frozen_string_literal: true

module Gitlab
  module Facade
    # Engines must use only the facades from the Gitlab main application logic. And the facades
    # should be kept as small as possible. Facades can access the whole Gitlab application logic.
    #
    # Facades can be either directly accessed by the engine via `Gitlab::Facade::User` or
    # the engine can provide a configuration API to set the `User` model. Then the engine
    # can access it by `config.user_model`.
    #
    #    SecEngine.configure do |config|
    #      config.user_model = Gitlab::Facade::User
    #    end
    #
    class User < ApplicationRecord
      include FacadeModel

      self.use_columns :id, :username
    end
  end
end
```

The `FacadeModel` abstraction is as follows;

```ruby
# frozen_string_literal: true

module Gitlab
  module Facade
    module FacadeModel
      extend ActiveSupport::Concern

      class_methods do
        def use_columns(*columns)
          @used_columns = columns.flatten.map(&:to_s)
        end

        def ignored_columns
          super + not_checked_in_columns
        end

        private

        def not_checked_in_columns
          return [] if abstract_class?

          all_columns - @used_columns
        end

        def all_columns
          # Rails is loading the schema per model in a monitor to synchronize the work and
          # prevent loading the schema definition multiple times but we can skip it.
          connection.schema_cache.columns_hash(table_name).keys
        end
      end
    end
  end
end
```

### Open question

To enforce this architectural boundary, we can try to implement a lightweight mechanism for detecting when SEC code attempts to call main application logic without going through an approved facade. This protection will help maintain the integrity of the engine boundary, prevent accidental coupling, and make violations visible early in the development process. Together, the facades and boundary detection will provide a clear communication layer, enabling the SEC engine to function independently while still having controlled access to the functionality it needs from the rest of the monolith. This approach preserves modularity, reduces long-term complexity, and lays the groundwork for a smooth path toward service extraction in the future.
