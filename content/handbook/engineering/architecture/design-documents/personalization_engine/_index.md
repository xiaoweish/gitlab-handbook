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
  level, or usage patterns.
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

#### Key Metrics to Track (Initial Scope)

Based on the POC requirements, the initial metrics include:

1. **Code Push Activity**: Number of times a user pushed code during a given period
2. **Pipeline Success**: Number of successful pipelines a user initiated during a given period
3. **Merge Request Completions**: Number of merged MRs the user authored during a given period
4. **Active Days**: How many days a user was active during a given period
5. **Team Growth**: For a namespace, the number of users that accepted an invite during a given period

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

### Database Schema

#### Personalization metrics table

```ruby
create_table :personalization_metrics do |t|
  t.timestamps_with_timezone null: false
  t.bigint :user_id, null: false
  t.integer :metric, null: false, limit: 2

  t.timestamps_with_timezone null: false

  t.index [:user_id, :metric_name],
          name: 'index_personalization_metrics_on_user_id_and_metric',
          unique: true
end

add_concurrent_foreign_key :personalization_metrics, :users,
                           column: :user_id,
                           target_column: :id,
                           validate: false,
                           on_delete: :cascade
```

#### Key Design Decisions

1. **User**: Initially, support only user-level metrics
2. **Metric**: String-based identifier for flexibility in adding new metrics
3. **Uniqueness constraint**: Ensuring data integrity

### Service Layer Architecture

The personalization engine will use a service-oriented architecture with clear separation of concerns and an abstraction
layer to enable future storage backend changes.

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
- Supporting user-level metrics (namespace-level may be added in future iterations)
- Delegating storage operations to the storage adapter
- Recording metrics asynchronously where possible to avoid impacting user-facing request performance

#### Metric Querying

A metric query service will provide:

- Checking if a user has completed specific metrics
- Retrieving user progress across all tracked metrics
- Supporting queries for personalization experiments and UI customization
- Delegating read operations to the storage adapter

The storage abstraction enables caching strategies and query optimizations to be implemented independently of the
business logic.

### Integration Points

The metric recording service will need to be triggered when specific user actions occur:

- **Code Push Events**: When a user pushes code to a repository
- **Pipeline Completion**: When a user's pipeline completes successfully
- **Merge Request Merge**: When a merge request authored by the user is merged
- **User Activity**: Daily tracking of user activity
- **Namespace Invitations**: When a user accepts an invitation to join a namespace

The specific integration points and implementation approach will be determined during development based on existing
GitLab patterns and performance requirements.

### Data Access

The personalization engine will need to expose metric data to support:

- **UI Personalization**: Frontend components need to query user metric completion status to customize the interface
- **Experimentation**: The experimentation framework needs access to metric data for variant assignment and analysis
- **Admin Tools**: Administrative interfaces for monitoring and managing personalization metrics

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

1. Create database table and indexes
2. Implement core service layer for recording and querying metrics
3. Integrate with 1-2 key events to validate the approach
4. Establish data access patterns for UI consumption

#### Phase 2: Expansion

1. Add remaining metric integrations
2. Expand data access capabilities
3. Create admin interface for metric management
4. Begin running personalization experiments

#### Phase 3: Optimization

1. Performance tuning based on real-world usage
2. Add advanced querying capabilities as needed
3. Integrate more deeply with experimentation framework
4. Evaluate and implement optimizations (caching, partitioning, etc.)

The specific timeline and milestone assignments will be tracked in
the [Implementation Epic](https://gitlab.com/groups/gitlab-org/-/epics/19831).

## Alternative Solutions

### Alternative 1: Direct Snowflake Integration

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
- **Rejected**: Does not align with architectural principles

### Alternative 2: Extend Data Insights Platform (DIP)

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

### Alternative 3: ClickHouse with DIP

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

### Alternative 4: Audit Event Filtering

**Description**: Dynamically filter and aggregate existing audit events for personalization.

**Pros**:

- Leverages existing data
- No new tracking infrastructure
- Comprehensive event coverage

**Cons**:

- Complex filtering logic
- Performance concerns with large audit tables
- Limited to events that are already audited
- Difficult to add custom metrics
- **Deferred**: May be considered for future enhancements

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
