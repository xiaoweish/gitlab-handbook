---
title: "Work Item Framework Engineering Vision"
status: proposed
creation-date: "2025-12-03"
authors: [ "@msaleiko" ]
coaches: []
dris: [ "@acroitor", "@gweaver" ]
owning-stage: "~devops::plan"
participating-stages: []
toc_hide: true
---

{{< engineering/design-document-header >}}

## Summary

This document serves as an engineering vision and decision-making framework for the Work Item Framework.
It establishes architectural principles and technical direction for the next 2-3 years to guide teams building enterprise agile planning capabilities in GitLab.

The vision is intentionally high-level to allow flexibility in implementation details while providing clear
boundaries on what we should and should not do to ensure our platform remains scalable, extensible, and flexible.

## Motivation

To build the future of enterprise agile planning at GitLab and implement the [Plan stage's strategic UX vision (internal link)](https://gitlab.com/gitlab-org/plan-stage/product-design/-/wikis/Plan-Strategic-UX-Vision/),
we need a flexible system on both backend and frontend that scales the work item framework beyond its current state.

Multiple teams work on the work item framework with varying levels of interaction. This vision functions as a blueprint that teams members can use
to check every decision they make along the way of implementing a feature. It helps ensure consistency across teams and prevents architectural drift.

## North Star: Everything's a Work Item

Everything is a work item. This principle unifies GitLab's planning and collaboration framework. The framework is built once, for all types. Capabilities scale across everything.

Every architectural decision in this document must work towards this vision.

## Related documents

- [Work Items Design Document](../work_items/_index.md) - Current implementation and architecture
- [Configurable Work Item Types](../configurable_work_item_types/_index.md) - Configuration-based approach for types
- [Work Items Custom Status](../work_items_custom_status/_index.md) - FixedItemsModel pattern and system-defined entities
- [Fields vs. widgets investigation](https://gitlab.com/gitlab-org/gitlab/-/issues/582173)
- [Plan: strategic UX vision (internal link)](https://gitlab.com/gitlab-org/plan-stage/product-design/-/wikis/Plan-Strategic-UX-Vision/)
- [Plan UX Vision Concepts (internal link)](https://www.figma.com/slides/RszQADhSrckltNpEZQp9w5/Plan-UX-Vision-Concepts?node-id=369-214114&t=aFCRoKAmf18tFY91-0)

## Core principles

### 0. Framework Alignment is Non-Negotiable

Every feature, fix, and addition must be framework-aligned. There are no excuses for quick fixes that work only for specific types or require hardcoded checks.

**What this means:**

- A feature built for issues must work for tickets, epics, tasks, and any future type
- The framework must be type-agnostic—it doesn't matter what types exist or which are available
- Configuration and data-driven design are requirements, not nice-to-haves
- Quick fixes that violate this principle delay the vision; doing it right accelerates it

**Why this matters:**

- Every framework-aligned feature automatically works for all types
- Type-agnostic design means organizations can configure their own work item types without code changes
- Future setups might not include issues at all—the framework must work regardless
- This is how we scale without fragmentation

**When to delay:**

If a feature can't be built framework-aligned, it should be delayed until it can be. See [When to delay a release](#when-to-delay-a-release) for details.

**Exception:**

Some types may have domain-specific functionality (see [Special type handling](#special-type-handling)). The exception is for specialized features, not core framework functionality.

### 1. Configuration over type checks

We use a configuration-based approach to control type behavior instead of hard-coded type checks throughout the application.

**What this means:**

- Multiple types can share the same configuration
- Configurations are boolean flags or value-based attributes that control how types behave and render
- We care about "what a type can do" instead of "what a type is"

**Why this matters:**

- Keeps the framework modular, composable, extensible, scalable, and flexible
- Reduces coupling between features and specific types
- Makes it easier to introduce new types without modifying existing code
- Enables custom types to leverage the same capabilities as system-defined types

**Examples:**

```ruby
# Backend: Checking configurations
type.configured_for?(:use_legacy_view)
type.configured_for?(:group_level)
type.configured_for?(:available_in_create_flow)

# Future: value-based configurations
type.configuration(:required_widgets)
```

Frontend should query configuration flags to determine behavior rather than performing type checks.

**Related work:**

- [Configurable Work Item Types](../configurable_work_item_types/_index.md) implements this principle
- Configuration interface defined for both backend and frontend

### 2. Data-driven frontend architecture

The frontend should be completely data-driven, relying on API responses to determine what to display and how to behave.

**What this means:**

- Filters are fueled by data from API responses (workItemTypes queries, metadata endpoints)
- Fields to show in lists are fueled by API responses
- Fields for bulk edit are fueled by API responses
- No hard-coded assumptions about what fields or widgets are available

**Why this matters:**

- Essential for easily extending the framework
- Supports complex custom fields that feel equal to GitLab-provided fields (widgets)
- Enables different views (table, list) where frontend only cares about visualizing available data
- Reduces frontend changes when backend capabilities evolve

**Open questions:**

1. Check feasibility for all interactions and optimistic updates with data-driven approach.

### 3. System thinking over isolated features

Because we work on a shared platform, we must share what we work on frequently with others to prevent isolated thinking and building silos.

**What this means:**

- Always think in systems instead of isolated components and features
- Abstract solutions to work for the whole framework
- Use configuration wherever it makes sense
- Consider impact on all work item types, not just the one you're implementing for

**Why this matters:**

- Prevents fragmentation and inconsistency
- Reduces technical debt from one-off solutions
- Makes the platform more maintainable long-term
- Ensures features work cohesively across the framework

**Team practices:**

- Share work frequently with other teams
- Review changes with framework-wide impact in mind
- Discourage solutions that only work for specific types
- Develop common understanding that we only do things the right way to protect scalable architecture, even if that means delaying a release

### 4. Make it simple to do the right thing

It should be hard to add code in a way that harms the principles of this engineering vision.

**What this means:**

- Reviewers should discourage code that violates these principles
- Architecture should guide developers toward correct patterns
- Common tasks should have clear, documented approaches
- Anti-patterns should be difficult to implement

**Why this matters:**

- Protects architectural integrity
- Reduces cognitive load for new contributors and makes contributing easier
- Prevents gradual degradation of code quality
- Makes reviews more objective and consistent

## API strategy and evolution

### GraphQL API improvements

#### Flatten widgets in work items query

Currently, widgets are nested in an array using inline fragments requiring frontend to walk through the array to find data. This creates complexity in multiple places.

**Proposed approach:**

- Flatten widgets at the top level of work item queries
- Use types for widgets so the whole widget is `null` when not available
- Eliminate need for inline fragments

**Benefits:**

- Reduces frontend complexity
- Makes GraphQL API easier to use for customers (reduces adoption barrier vs. REST)
- Simplifies data access patterns

**Related issue:**

1. [Spike: Flatten Work Items object structure](https://gitlab.com/gitlab-org/gitlab/-/issues/493472)
2. [MR: Expose work item widgets as separate fields](https://gitlab.com/gitlab-org/gitlab/-/merge_requests/214524)

### REST API strategy

We need to determine the long-term API strategy between GraphQL and REST.

**Key questions:**

- Should we have only one implementation where one API fuels the other?
- Which should be primary: GraphQL or REST?
- What are the performance implications of GraphQL serialization and authorization overhead?
- What is faster long-term?

**Action needed:**

1. TODO: Investigation needed to determine which API approach to prioritize

### Deprecation strategy for legacy endpoints

Provide clear migration path for customers moving from issue-specific endpoints to work item endpoints.

**Approach:**

- Deprecate issue and epic endpoints with clear timeline
- Potentially work towards deprecating whole `v4` version of REST API
- Deprecate GraphQL issue-specific endpoints
- Clearly state we won't add new functionality to legacy endpoints, but here's how you can migrate and it's easy

**Migration support:**

- Painless migration path is crucial for good customer experience
- Use guides, documentation, and videos
- Provide migration tools and examples

**Terminology transition:**

- Introduce work item terminology throughout (webhooks, integrations, etc.)
- Make it clear that everything issue-related is now work item-related and it exposes items of more types than just "issue"

## Performance and caching strategy

### Backend endpoint caching

Cache high-traffic and expensive queries to improve performance.

**Caching strategies to consider:**

1. **Full response caching** - Only works for queries where data changes infrequently and without post-processing
2. **Partial response caching** - Cache a resolver by serializing it in Rails cache (related to field caching, but might include sub-fields)
3. **Field-based caching** - Using Rails cache or different strategy

**Caching storage strategies:**

1. **Redis (default)** - Using Rails cache and RequestStore
2. **Pod-local memory cache** - Cache duplication intentional to prevent Redis traffic spikes
3. **Pod-local file-based cache** - Still very fast and we don't need to care about memory consumption
4. **Database storage** - Store cache content in database
5. **Object storage cache** - Slowest, but good for permanent caches

**Queries to prioritize for caching:**

Ideally those that block rendering:

- Work item types (by namespace)
- Metadata (by namespace)
- Work items slim (by namespace)
- Work item details
- Notes (ideally, maybe only first pages but hard to achieve because we need post-processing per user)

**Use cases:**

- Works great for almost static data
- For dynamic data scoped to namespaces, could restrict caching to licensed namespaces only for SaaS or `EE`

**Action needed:**

1. TODO: Figure out caching strategy and infrastructure constraints

### Frontend permanent caching

Investigate more persistent caching strategies for endpoints that don't change often or for items the
user accessed multiple times. Extend persistent caching to work item detail and potentially notes queries.

## Data model evolution

### Remove Issue model

Removing the `Issue` model reduces inheritance complexity and simplifies the codebase.

**Current problem:**

- Inheritance chain: base → issuables → issues → work items → 2x for CE and EE
- Creates "inheritance hell" for services
- Adds complexity and maintenance burden

**Proposed approach:**

- Remove `Issue` model altogether
- Migrate all functionality to work items
- Simplify service inheritance chain

**Related decisions:**

- Revisit `Issuables` approach since it would only include merge requests and work items
- Decide whether to separate them or make them one long-term

**Action needed:**

1. TODO: Make decision on Issuables approach - separate or unified?

### Fields and features

<!-- TODO: Reference the fields vs. widgets investigation: https://gitlab.com/gitlab-org/gitlab/-/issues/582173 -->

The relationship between fields, widgets, and custom fields needs clarification.

**Key considerations:**

- How do custom fields relate to widgets?
- Should custom fields feel equal to GitLab-provided fields?
- How does this support data-driven frontend?

## Frontend architecture details

### Notes rendering optimization

Notes need to load fast, especially the newest comments since users are more likely interested in newer comments than older.

**Approaches to investigate:**

1. **Fetch and render newest first** - Likely won't happen based on UX feedback
2. **Only fetch newest X records** - Display message about limitation with action to load everything. Doesn't solve layout jumps because we still render old to new. Potentially hard to calculate because we need to include new replies to old discussions.
3. **Load newest X pages first** - Then either:
   - Load all older pages, or
   - Stop and show message with button to load everything (might drop new comments on old discussions)

**Open questions:**

1. TODO: How do we handle deep links for items that aren't loaded yet and would only be loaded after selecting the "load all" button?

## Special type handling

Service Desk and Incident Management functionality is tied to specific work item types (`ticket` and `incident`).

**Approach:**

Use configuration flags and type providers rather than hard-coded type checks.

**Configuration flags for quick checks:**

```ruby
type.configured_for?(:service_desk)         # Is this the service desk type?
type.configured_for?(:incident_management)  # Is this the incident type?
```

**Type provider for lookups:**

```ruby
# Finding the designated type for a feature
WorkItems::TypeProvider.new(namespace).service_desk_type
WorkItems::TypeProvider.new(namespace).incident_type
```

**Required widgets:**

Types like `ticket` and `incident` have mandatory widgets needed for their associated features. These required widgets are:

- Defined as part of the system-defined type definition
- Inherited by converted custom types via `converted_from_system_defined_identifier`

**Related work:**

- [Configurable Work Item Types](../configurable_work_item_types/_index.md) defines this approach

## Licensing and downgrade strategy

When designing features for the work item framework, we must always consider tiering and downgrade paths from the start.

**Core principle:**

Keep existing configurations and data intact on downgrade, but disallow mutations. Simply hide licensed functionality rather than destroying or converting data.

**What this means:**

- **On reads:** Continue to use already-configured features and data as-is
- **On writes:** Block creating new configurations and modifying existing ones that require a higher tier
- **For widgets:** If a widget is licensed, hide it on downgrade rather than removing the underlying data
- **For relationships:** Keep existing relationships intact but prevent new ones that violate tier limits

**Why this matters:**

- Avoids destructive actions and perceived data loss
- Simplifies re-upgrade scenarios (no need to restore or migrate data)
- Provides clear, expected behavior for customers
- Reduces complexity in downgrade/upgrade logic

**Related work:**

- [License downgrades for custom work item types](https://gitlab.com/gitlab-org/gitlab/-/issues/579231) - Detailed downgrade strategy for configurable work item types
- [Work Items Custom Status](../work_items_custom_status/_index.md) - Existing pattern for status downgrades

## Decision-making framework

Use this framework when making architectural decisions:

### Questions to ask

1. **Does this solution work for all work item types, or just one?**
   - If just one, can it be generalized?
   - Should it be configuration-based instead?

2. **Does this require type checks, or can it use configuration?**
   - Prefer configuration over type checks
   - Think "what can this type do" not "what is this type"

3. **Is the frontend data-driven, or does it have hard-coded assumptions?**
   - Prefer metadata-driven over hard-coded
   - Can this be determined from API responses?
   - Work with backend counterparts to expose necessary fields and use `@gl-introduced` directive

4. **Does this create isolated functionality, or does it fit the system?**
   - Prefer system-level solutions
   - Can this be abstracted for reuse? Remember this is a framework!

5. **Will this make it simple for others to do the right thing?**
   - Is the pattern clear and documented?
   - Does it guide toward correct usage?

### When to delay a release

We should discuss delaying a release when:

- The implementation violates core principles
- A quick fix would create significant technical debt
- The solution only works for one type when it should work for all
- Hard-coded type checks are used instead of configuration

It's better to delay and do it right than to ship something that harms the framework's scalability.

Always clean up after you took shortcuts!

## Open investigations and decisions needed

This section tracks major technical decisions that need investigation and resolution.

### High priority

1. **REST vs. GraphQL strategy** - Which should be primary? Performance implications?
2. **Caching infrastructure** - Which strategies to use? Infrastructure constraints?
3. **Issuables future** - Separate from work items or unified?
4. **Fields vs. widgets** - How do these concepts relate? See [investigation issue](https://gitlab.com/gitlab-org/gitlab/-/issues/582173)

### Medium priority

1. **Notes rendering** - Which optimization approach to implement?
2. **Deep linking** - How to handle deep links to not-yet-loaded content?

### Lower priority

1. **Widget flattening** - Specific implementation approach?

## Success criteria

We'll know this vision is successful when:

1. **Teams make consistent decisions** - Different teams arrive at similar solutions for similar problems
2. **Type checks decrease** - Configuration-based approach becomes the norm
3. **Frontend is truly data-driven** - No hard-coded assumptions about available fields
4. **New types are easy to add** - Adding a new type doesn't require changes throughout the codebase
5. **Performance improves** - Performance optimizations and caching strategies are in place and effective
6. **Customer migration is smooth** - Clear path from legacy endpoints to work items

## Team collaboration

### Communication expectations

- Share significant work early and often
- Tag relevant teams on MRs with framework-wide impact
- Discuss architectural decisions before implementation
- Use this document as reference in design discussions
- Contribute to this design document

### Review standards

Reviewers should:

- Check alignment with this vision
- Question type checks (should it be configuration?)
- Verify data-driven frontend approach
- Ensure solutions work system-wide, not just for one type

### Teams involved

When making changes to this document feel free to include the entire stage or start with a subset and expand later on.

```text
@gitlab-org/plan-stage/project-management-group/engineers @gitlab-org/plan-stage/product-planning-group/engineers @johnhope @gweaver @nickleonard
```
