---
title: "Cloud Spanner Usage for Topology Service"
owning-stage: "~devops::tenant-scale"
group: cells-infrastructure
creation-date: "2025-08-29"
authors: ["@ayufan"]
toc_hide: true
---

{{< engineering/design-document-header >}}

## Status

Accepted

## Context

The Cells architecture requires global coordination capabilities across multiple cells while maintaining vendor independence and data integrity. The Topology Service provides coordination functions, and we need to determine appropriate data classification and storage strategies for different types of coordination data.

## Problem

Without clear data classification guidelines:

1. **Inappropriate Storage**: Risk of storing business data or short-lived data in Cloud Spanner
2. **Vendor Lock-in**: Direct dependencies on Cloud Spanner without abstraction
3. **Data Loss Risk**: Storing authoritative data in non-reconstructible format
4. **Performance Issues**: Using expensive global database for local-only data

## Decision

We establish a **three-tier data classification system** for Topology Service with Cloud Spanner as a **specialized coordination database only**:

### Data Classification

| Data Type | TTL | Storage | Cloud Spanner Usage |
|-----------|-----|---------|-------------------|
| **Short-lived** | Minutes-hours | Cell-local only | Never |
| **Medium-lived** | Hours-days | Cell-local + selective Spanner | Cross-cell coordination only |
| **Long-lived** | Weeks-permanent | Cell-local + Spanner | Global coordination |

### Cloud Spanner Usage Principles

1. **Coordination Only**: Cloud Spanner stores ONLY coordination data, never business data
2. **Non-Authoritative**: All Spanner data must be fully reconstructible from Cell databases
3. **Complete Abstraction**: All access through Topology Service APIs, no direct Spanner access
4. **Dual-Write Capability**: Support simultaneous writes to multiple databases for migrations

### What Cloud Spanner Stores

- **Claims Data**: Global uniqueness records (usernames, namespaces, emails)
- **Routing Mappings**: Resource-to-cell assignments for classification
- **Organization Mappings**: Organization-to-cell and user-to-organization mappings

### What Cloud Spanner Does NOT Store

- **Business Data**: User profiles, projects, issues, merge requests
- **Cell Information**: Configuration, health, capacity (managed via Topology Service config)
- **Sequences**: Database ID ranges (managed via configuration files)
- **Sessions**: Authentication tokens, temporary cache data
- **High-frequency Data**: Real-time operational metrics

## Consequences

### Positive

- **Vendor Independence**: Complete abstraction enables migration to alternative databases
- **Data Integrity**: All coordination data reconstructible from authoritative Cell sources
- **Performance**: Appropriate storage tiers based on data characteristics
- **Cost Efficiency**: Expensive global database used only when necessary
- **Operational Flexibility**: Dual-write capability enables seamless database transitions

### Negative

- **Complexity**: Additional abstraction layer and reconstruction processes
- **Consistency Management**: Need for reconciliation between Cell and Spanner data
- **Development Overhead**: Must support multiple database backends

### Risks

- **Reconstruction Failure**: If Cell data is corrupted, coordination data may be lost
- **Performance Impact**: Abstraction layer may introduce latency
- **Operational Complexity**: Managing consistency between multiple data stores

## Alternatives Considered

1. **General-purpose Cloud Spanner Usage**: Rejected due to vendor lock-in and cost concerns
2. **PostgreSQL Only**: Rejected due to multi-region complexity and operational overhead
3. **Direct Spanner Access**: Rejected due to vendor lock-in and migration inflexibility

## Implementation

### Phase 1: Abstraction Layer

- Implement Topology Service with complete Spanner abstraction
- Add dual-write capability for database transitions
- Establish reconstruction procedures

### Phase 2: Data Classification

- Implement data classification enforcement
- Add monitoring for reconstruction success
- Establish reconciliation jobs

### Phase 3: Multi-backend Support

- Add PostgreSQL backend support
- Implement seamless migration procedures
- Validate reconstruction capabilities

## Related Decisions

- [015: Spanner Multi-Regional](015_spanner_multiregional.md) - Regional deployment strategy
- [018: Topology Service Transactional Behavior](018_topology_service_transactional_behavior.md) - Transaction patterns

## References

- [Topology Service Architecture](../topology_service.md)
- [Cloud Spanner Data Classification](../cloud_spanner_data_classification.md)
- [Cells Architecture Blueprint](https://docs.gitlab.com/ee/architecture/blueprints/cells/index.html)
