---
title: Personalization Engine
status: proposed
creation-date: "2025-11-18"
authors: [ "@jmontal", "@dstull" ]
coaches: [ ]
dris: [ "@jtucker_gl", "@ghosh-abhinaba", "@jmontal", "@dstull" ]
owning-stage: "~devops::growth"
participating-stages: []
toc_hide: true
---

{{< engineering/design-document-header >}}

## Summary

The Personalization Engine is a system designed to adapt the GitLab experience to individual users based on their
behavior, role, and context. This design document outlines the initial implementation approach using a user metric
completions tracking system that provides a foundation for personalization experiments while establishing patterns for
future extensibility.

The initial implementation focuses on tracking specific user actions and milestones to enable targeted personalization
experiments for new users, with a database-driven approach that allows the Growth team to iterate quickly without
dependencies on external data sources.

## Motivation

GitLab users face several challenges when navigating and utilizing the platform effectively:

- **Information Overload**: Users are presented with too much information and too many options, making it difficult to
  focus on what matters most to them.
- **Generic Experience**: All users receive the same interface and recommendations regardless of their role, experience
  level, or usage patterns
- **Poor Discoverability**: Valuable features and capabilities remain hidden or hard to find for users who would benefit
  from them.
- **Inefficient Workflows**: Users spend time navigating to frequently used features or recreating workflows that could
  be streamlined.
- **Onboarding Friction**: New users struggle to understand how to get started and achieve their goals quickly.
- **Feature Adoption Gaps**: Users don't discover relevant features that could improve their productivity and success.

### Goals

1. **Enable Rapid Experimentation**: Provide the Growth team with the ability to run personalization experiments quickly
   without waiting for complex data infrastructure.
2. **Track User Milestones**: Capture key user actions and completions that indicate progress and engagement.
3. **Support Targeted Experiences**: Enable personalized UI elements, recommendations, and guidance based on user
   behavior.
4. **Establish Extensible Patterns**: Create a foundation that can evolve to support more sophisticated personalization
   in the future.
5. **Maintain Performance**: Ensure the tracking system has minimal impact on application performance and user
   experience.

### Non-Goals

1. **Dynamic Audit Event Filtering**: The initial implementation will not dynamically pull data from existing audit
   events or other data sources.
2. **Snowflake Integration**: This implementation does not integrate with Snowflake or other analytics data warehouses
   for real-time personalization.
3. **Self-Managed Support (Initial)**: The first version is scoped to GitLab.com (SaaS) and will not support
   self-managed instances.
4. **Comprehensive User Profiling**: This is not a complete user profiling system; it focuses on specific, actionable
   metrics.
5. **Machine Learning Recommendations**: The initial version does not include ML-based recommendation engines.

## Proposal

### Path Forward: User Metric Completions

We propose implementing a database table design for tracking user metric completion in the personalization engine. This
provides a static solution for v1 with possible extensibility for future dynamic audit event filtering.

#### Overview

The system will track specific user actions and milestones through a dedicated database table that records completion
status for predefined metrics. This approach allows the Growth team to:

- Start working on personalization experiments faster
- Avoid dependencies on Snowflake or other external data sources
- Maintain control over what metrics are tracked
- Iterate quickly based on experiment results

#### User Journey Flow

![User Flow Diagram](static/images/engineering/architecture/design-documents/personalization_engine/user_flow_diagram.png)

#### Advantages

- **Faster Time to Market**: Allows Growth to start working on personalization experiments faster, supporting epics such
  as:
  - [Epic 19917](https://gitlab.com/groups/gitlab-org/-/epics/19917)
  - [Epic 19918](https://gitlab.com/groups/gitlab-org/-/epics/19918)
  - [Epic 19919](https://gitlab.com/groups/gitlab-org/-/epics/19919)

- **Proven Pattern**: Similar to implementation patterns that were proposed
  in [Epic 18068](https://gitlab.com/groups/gitlab-org/-/epics/18068) and in current namespace
  based Onboarding progress.
- **Performance Control**: Direct database access provides predictable performance characteristics
- **Flexibility**: Easy to add new metrics as experiments evolve

#### Trade-offs

- **Not Dynamically Driven**: Data is not pulled from existing data sources (such as audit events and Snowflake)
- **Scope Limitation**: Most likely scoped to new users initially
- **Maintenance Overhead**: Requires maintaining separate tracking logic rather than leveraging existing event streams
- **Data Duplication**: Some tracked data may duplicate information available elsewhere in the system

## Design and implementation details

![Data Model](static/images/engineering/architecture/design-documents/personalization_engine/data_model_diagram.png)

### Database Schema

#### Personalization metrics table

The design uses a single table with normalization on read, keeping user-level tracking as the primary model while adding optional namespace context for future aggregation capabilities.

```ruby
create_table :personalization_metrics do |t|
    t.bigint :user_id, null: false
    t.integer :metric, null: false, limit: 2
    t.bigint :namespace_id, null: true
    t.timestamps_with_timezone null: false

    t.index [:user_id, :metric], unique: true, name: 'index_personalization_metric_completions_on_user_id_and_metric'
    t.index [:namespace_id, :metric], name: 'index_personalization_metrics_on_namespace_id_and_metric'
end
```

#### Key Design Decisions

1. **User-level tracking**: Maintains user-level metrics as the primary tracking mechanism (as currently designed)
2. **Optional namespace context**: Adds `namespace_id` to capture the context where the action occurred, enabling future namespace-level personalization
3. **Normalization on read**: Data is stored at the user level and normalized/aggregated when querying for namespace-level personalization
4. **Metric identifier**: Integer-based identifier for flexibility in adding new metrics
5. **Uniqueness constraint**: Ensures data integrity at the user-metric level
6. **Composite indexing**: Supports efficient queries for both user-level and namespace-level lookups

#### Trade-offs

**Query complexity vs. write simplicity**:

- **Write simplicity**: Maintaining user-level tracking keeps the write path straightforward and performant. Recording metrics remains a simple insert/upsert operation without complex aggregation logic.
- **Query complexity**: Namespace-level personalization requires aggregating user-level data at query time. This adds computational overhead to read operations but provides flexibility in how data is aggregated and interpreted.
- **Scalability consideration**: As the number of tracked metrics and users grows, namespace-level queries may require optimization through caching, materialized views, or eventual migration to a CQRS pattern with pre-aggregated read models.

### Service Layer Architecture

The personalization engine will use a service-oriented architecture with clear separation of concerns and an abstraction
layer to enable future storage backend changes.

## Internal Events Integration

### Leveraging Analytics Single instrumentation layer

The Personalization Engine will integrate with GitLab's existing Internal Events system using the proven [Single Instrumentation Layer](https://docs.gitlab.com/development/internal_analytics/instrumentation_layer/), similar to how AI usage tracking is
[implemented](https://docs.gitlab.com/development/internal_analytics/instrumentation_layer/#additional-tracking-systems).

#### Architecture Overview

Instead of modifying core tracking logic, we'll extend the event tracking system through event definition configuration:

1. **PersonalizationTracking Module:** A dedicated tracking module that receives events from the Internal Events router
2. **Event Configuration:** YAML-based event definitions that declare personalization tracking
3. **Storage Adapter:** An abstraction layer supporting multiple backends (PostgreSQL, and ClickHouse)

#### Implementation Pattern

**Tracking Module Example**
_lib/gitlab/tracking/personalization_tracking.rb_

```ruby
module Gitlab
    module Tracking
        module PersonalizationTracking
            class << self
                def track_event(event_name, **context)
                    storage_adapter.record_metric(event_name, context)
                end

                private

                def storage_adapter
                    if Feature.enabled?(:personalization_clickhouse_storage)
                        ClickHouseAdapter.new
                    else
                        PostgresAdapter.new
                    end
                end
            end

            class PostgresAdapter
                def record_metric(event_name, context)
                    user = context[:user]
                    namespace = context[:namespace] || context[:project]&.namespace
                    metric_type = METRIC_MAPPINGS[event_name]

                    return unless user && metric_type

                    PersonalizationMetric.upsert(
                        { 
                            user_id: user.id, 
                            metric: metric_type,
                            namespace_id: namespace&.id
                        },
                        unique_by: [:user_id, :metric]
                    )
                end

                METRIC_MAPPINGS = {
                    'push_code' => :code_push_activity,
                    'pipeline_succeeded' => :pipeline_success,
                    'merge_request_merged' => :merge_request_completion
                }.freeze
            end

            class ClickHouseAdapter
                def record_metric(event_name, context)
                    # Future implementation for ClickHouse/DIP
                end
            end
        end
    end
end
```

**Event Configuration**
_config/events/push_code.yml_

```yml
action: push_code
category: source_code
internal_events: true
extra_trackers:
    - tracking_class: Gitlab::Tracking::PersonalizationTracking
      protected_properties: {}
```

#### Event Flow

**Application code triggers event**
`Gitlab::InternalEvents.track_event('push_code', user: current_user, project: project)`

Automatic routing:

1. Snowplow tracking (if enabled)
2. Redis counter updates
3. PersonalizationTracking.track_event (via extra_trackers)
4. Record to personalization_metrics table

#### Advantages

- Non-Invasive: No modifications are required to Internal events core logic
- Proven Pattern: Follows the same architecture as [ee/lib/gitlab/tracking/ai_tracking.rb](https://gitlab.com/gitlab-org/gitlab/blob/dabea7ad3f68f0ae1d0bac09191f4b82b30dc3a6/ee/lib/gitlab/tracking/ai_tracking.rb#L7-7)
- Declarative Configuration: Events configured via YAML, similar to [ee/config/events/code_suggestion_rejected_in_ide.yml](https://gitlab.com/gitlab-org/gitlab/blob/dabea7ad3f68f0ae1d0bac09191f4b82b30dc3a6/ee/config/events/code_suggestion_rejected_in_ide.yml#L1-1)
- Independent Testing: Personalization tracking can be tested in isolation
- Feature Flag Control: Easy to enable/disable without code changes
- Future-Proof: Storage adapter pattern enables seamless migration to ClickHouse/DIP

#### Reference Implementations

- Core Internal Events: [lib/gitlab/internal_events.rb](https://gitlab.com/gitlab-org/gitlab/blob/dabea7ad3f68f0ae1d0bac09191f4b82b30dc3a6/lib/gitlab/internal_events.rb#L4-4) - Event routing and extra_trackers invocation
- AI Tracking Example: [ee/lib/gitlab/tracking/ai_tracking.rb](https://gitlab.com/gitlab-org/gitlab/blob/dabea7ad3f68f0ae1d0bac09191f4b82b30dc3a6/ee/lib/gitlab/tracking/ai_tracking.rb#L7-7) - Similar multi-backend tracking pattern
- Event Schema: [db/docs/ai_code_suggestion_events.yml](https://gitlab.com/gitlab-org/gitlab/blob/dabea7ad3f68f0ae1d0bac09191f4b82b30dc3a6/db/docs/ai_code_suggestion_events.yml#L5-5) - Documentation pattern for tracked events
- Event Configuration: [ee/config/events/code_suggestion_rejected_in_ide.yml](https://gitlab.com/gitlab-org/gitlab/blob/dabea7ad3f68f0ae1d0bac09191f4b82b30dc3a6/ee/config/events/code_suggestion_rejected_in_ide.yml#L1-1) - YAML configuration example

#### Migration Path to CQRS

The storage adapter pattern naturally supports future CQRS evolution:

- Write Path: PostgresAdapter → ClickHouseAdapter for high-volume event ingestion
- Read Path: Direct PostgreSQL queries → DIP querying API for analytics
- Transition: Feature flags control gradual migration without API changes
- Compatibility: Maintains same interface as DIP support evolves

This approach aligns with the design document's goals of rapid experimentation while establishing extensible patterns for future sophistication.

#### Storage Abstraction

To support future migration to alternative storage backends (such as ClickHouse, DIP, or other data stores), the
implementation should use an adapter pattern or similar abstraction:

- **Storage Interface**: Define a clear interface for metric recording and querying operations
- **Initial Implementation**: ActiveRecord-backed adapter using the application database
- **Future Flexibility**: Enable swapping storage backends without rewriting application logic
- **Insulation Layer**: Isolate storage implementation details from business logic and API consumers

This abstraction allows the MVC to start simple with ActiveRecord and the local database while preserving the ability to
migrate to more specialized storage solutions (for example, ClickHouse for analytics workloads) as requirements evolve.

#### Metric Recording

A metric recording service will be responsible for:

- Validating and recording user metric completions
- Supporting user-level metrics with optional namespace context
- Capturing the namespace where the action occurred when available
- Delegating storage operations to the storage adapter
- Recording metrics asynchronously where possible to avoid impacting user-facing request performance

#### Metric Querying

A metric query service will provide:

- Checking if a user has completed specific metrics
- Retrieving user progress across all tracked metrics
- Normalizing and aggregating user-level data for namespace-level personalization queries
- Supporting queries for personalization experiments and UI customization
- Delegating read operations to the storage adapter

The storage abstraction enables caching strategies and query optimizations to be implemented independently of the
business logic. For namespace-level queries, the service will aggregate user-level metrics at read time, allowing
flexible interpretation of namespace progress and engagement patterns.

### Integration Points

The metric recording service will need to be triggered when specific user actions occur, for example:

- [Prompting users to merge their first MR](https://gitlab.com/groups/gitlab-org/-/epics/19912)

The specific integration points and implementation approach will be determined during development based on existing
GitLab patterns and performance requirements.

### Data Access

The personalization engine will need to expose metric data to support:

- **UI Personalization**: Frontend components need to query user metric completion status to customize the interface

The specific access patterns and technologies will be determined during implementation based on performance requirements
and existing GitLab patterns.

### Performance Considerations

The personalization engine must maintain GitLab's performance standards:

- **Metric Recording**: Should not block or slow down user-facing operations
- **Metric Querying**: Must support real-time UI personalization without introducing latency
- **Database Impact**: Minimize load on the primary database
- **User Scalability**: Design should accommodate growth in number of users
- **Metric Extensibility**: As an MVC, adding new metrics will require code changes; future iterations may explore more
  dynamic approaches

Specific optimization strategies (caching, indexing, partitioning, etc.) will be determined during implementation based
on measured performance characteristics and actual usage patterns.

### Monitoring and Observability

The personalization engine will require monitoring to ensure it operates reliably and performs well:

- **System Health**: Monitor the recording and querying services for errors and performance issues
- **Usage Patterns**: Track which metrics are being used and how frequently
- **Business Impact**: Measure the effectiveness of personalization experiments

Specific metrics, logging formats, and monitoring dashboards will be defined during implementation.

### Implementation Approach

The personalization engine will be implemented in phases to enable rapid iteration and learning:

#### Phase 1: Foundation

1. Create database table and indexes with system for recording and querying metrics

  (Implemented in [MR](https://gitlab.com/gitlab-org/gitlab/-/merge_requests/213365))
2. Extend internal events to include personalization efforts outlined in [internal events integration section](#internal-events-integration)
3. Implement the following:

- https://gitlab.com/groups/gitlab-org/-/epics/19917
- https://gitlab.com/groups/gitlab-org/-/epics/19918
- https://gitlab.com/groups/gitlab-org/-/epics/19919

#### Phase 2: Expansion

1. Add remaining metric integrations
2. Expand data access capabilities
3. Begin running personalization experiments

## Alternative Solutions

### Alternative 1: POC Connector - Direct Snowflake Integration

**Description**: Query Snowflake directly for user behavior data.

**Pros**:

- Access to comprehensive historical data
- Leverage existing analytics infrastructure
- No need to maintain separate tracking

**Cons**:

- Violates architectural charter (Snowflake for analytics, not operational use)
- High latency for real-time personalization
- Requires complex data access patterns
- Dependency on external system for core functionality
- Does not use existing infrastructure (DIP)
- **Rejected**: Does not align with architectural principles

### Alternative 2: DIP Extension - Access to Snowflake Data

**Description**: Extend DIP to support Snowflake connectivity and use it as the data access layer.

**Pros**:

- Aligns with architectural mandate to use DIP
- Centralized data access layer
- Future-proof solution

**Cons**:

- DIP does not currently support Snowflake
- Not on DIP roadmap for FY26
- Timeline exceeds Growth team's needs
- Blocks personalization experiments
- **Rejected**: Timeline incompatible with business needs

### Alternative 3: DIP Extension - Snowplow Events Direct to ClickHouse

**Description**: Add ClickHouse as an additional destination in the Snowplow pipeline so DIP can access it.

**Pros**:

- Aligns with DIP architecture
- Leverages existing event streams
- Scalable for high-volume data

**Cons**:

- Requires infrastructure work with unclear ownership
- Timeline uncertainty (likely FY27Q1)
- Dependency on Analytics team roadmap
- Blocks immediate experimentation needs
- **Deferred**: May be considered for future iterations

**Blockers**

- This is currently blocked by https://gitlab.com/groups/gitlab-org/architecture/gitlab-data-analytics/-/work_items/10

## Future Considerations

### Extensibility Path

The current design provides a foundation for future enhancements:

1. **Dynamic Metric Definitions**: Allow defining new metrics without code changes
2. **Metric Aggregation**: Support complex aggregations across multiple base metrics
3. **Predictive Metrics**: Use ML to predict user behavior and needs
4. **Real-time Streaming**: Integrate with event streaming for real-time updates

### CQRS Pattern Evolution

The storage abstraction layer enables evolution toward a possible Command Query Responsibility Segregation ([CQRS](https://martinfowler.com/bliki/CQRS.html)) pattern:

- **Separate Write and Read Models**: The adapter pattern allows different storage backends for writes (commands) and
  reads (queries)
- **Write Optimization**: Metric recording could write directly to ClickHouse, optimized for high-volume event ingestion
- **Read Optimization**: Metric querying could use DIP (Data Insights Platform) as the read interface, providing a
  standardized querying layer
- **Async Synchronization**: ClickHouse data would be accessible through DIP's querying API once DIP supports ClickHouse
  as a backend
- **Independent Scaling**: Write and read workloads could scale independently based on their specific performance
  characteristics

This approach would allow the system to handle high-volume metric recording while providing fast, complex queries for
personalization through GitLab's standard data access patterns.

### Migration to DIP

When DIP supports the required data sources, we can:

1. Maintain the same API surface
2. Gradually migrate backend to query DIP instead of local database
3. Use feature flags to control rollout
4. Deprecate local tracking once DIP is proven

### Self-Managed Support

Future iterations may include:

1. Opt-in metric tracking for self-managed instances

## References

- [Parent Epic: Personalization Engine](https://gitlab.com/groups/gitlab-org/-/epics/18239)
- [Implementation Epic](https://gitlab.com/groups/gitlab-org/-/epics/19831)
- [Spike Analysis: Personalization Data](https://gitlab.com/gitlab-org/gitlab/-/issues/568940)
- [Personalization Data Document](https://docs.google.com/document/d/136wSMfHG7yK-5iIJEKu9B6N-5weDaWy30dh1NnHPdUE/edit?tab=t.0#heading=h.qg4rq88euedq)
- [Data Insights Platform Design](../data_insights_platform/)
- [DIP Querying API](../data_insights_platform_querying_api/)
- [Internal Analytics Documentation](https://docs.gitlab.com/ee/development/internal_analytics/)
