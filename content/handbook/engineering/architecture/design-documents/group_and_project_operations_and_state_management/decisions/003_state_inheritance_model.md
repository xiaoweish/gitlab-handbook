---
owning-stage: "~devops::runtime"
title: 'Group and Project Operations ADR 003: State Inheritance Model'
status: accepted
creation-date: "2025-09-04"
authors: [ "@rymai" ]
---

## Context

In GitLab's hierarchical namespace structure (Organization > Group > Subgroup > Project), state management needs to handle inheritance efficiently. The current approach has several issues:

- State in descendants is sometimes inferred from ancestors inconsistently
- No clear rules for how state should propagate through the hierarchy
- Performance concerns with propagating state changes to all descendants
- Complexity in maintaining state consistency across large hierarchies

We need a clear model for how state inheritance works that balances consistency, performance, and simplicity.

## Decision

We will implement a **lookup-based state inheritance model** with the following rules:

### State Inheritance Rules

1. **Direct State Assignment**: When a namespace has an explicit `state` value (not `nil` or `ancestor_inherited`), that state takes precedence
2. **Ancestor Lookup**: When a namespace's state is `nil` or `ancestor_inherited`, the effective state is determined by traversing up the hierarchy to find the first ancestor with a defined state
3. **Default Fallback**: If no ancestor has a defined state, the effective state is `active` (normal operational state)

### State Validation Guards

- Cannot change state when current state is `*_in_progress`
- Cannot schedule deletion when ancestor is archived
- Cannot archive when ancestor or namespace itself (i.e. not through inheritance) is scheduled for deletion
- Can schedule deletion when namespace itself (i.e. not through inheritance) is archived

These guards prevent inconsistent state combinations that would create confusing user experiences

### Implementation Approach

```ruby
module Namespaces
  module Stateful
    extend ActiveSupport::Concern

    included do
      ...

      state_machine :state, initial: :ancestor_inherited, initialize: false do
        ...

        # Validation guards to prevent inconsistent state updates
        before_transition any => :deletion_scheduled do |namespace|
          if namespace.ancestor_archived?
              raise StateMachine::InvalidTransition, "Cannot schedule deletion when ancestor is archived"
          end
        end

        before_transition any => :archived do |namespace|
          if namespace.ancestor_deletion_scheduled?
            raise StateMachine::InvalidTransition, "Cannot archive when ancestor is scheduled for deletion"
          end
        end

        ...
      end
    end

    def effective_state
      return state if state.present? && state != :ancestor_inherited

      # When state is nil, lookup first ancestor up in the hierarchy with a state
      ancestors
        .select(:id, :state)
        .where.not(state: [nil, STATES[:ancestor_inherited]])
        .last&.state || :active
    end

    def archived?
      effective_state == :archived
    end

    def deletion_scheduled?
      effective_state == :deletion_scheduled
    end
  end
end
```

## Consequences

### Positive Consequences

- **Performance**: No need to propagate state changes to descendants, reducing database writes
- **Consistency**: Clear inheritance rules prevent state conflicts
- **Flexibility**: Descendants can override inherited state when needed
- **Simplicity**: Lookup-based approach is easier to understand and debug

### Technical Consequences

- **Query Overhead**: Effective state calculation requires ancestor lookup for inherited states
- **Caching Needs**: May need caching for frequently accessed state information
- **Validation Complexity**: State transition guards need to check ancestor states
- **Migration Complexity**: Existing state data needs careful migration to new model

## Alternatives

### Alternative 1: Propagation-based inheritance

Store the effective state directly on each namespace by propagating changes down the hierarchy.

- **Pros**: Fast state lookup, no ancestor queries needed
- **Cons**: Complex propagation logic, many database writes, consistency challenges

### Alternative 2: No inheritance

Each namespace manages its own state independently.

- **Pros**: Simple implementation, no inheritance complexity
- **Cons**: Inconsistent user experience, no way to apply organization-wide policies

### Alternative 3: Event-driven inheritance

Use events to notify descendants of state changes.

- **Pros**: Decoupled architecture, eventual consistency
- **Cons**: Complex event handling, potential for temporary inconsistencies
