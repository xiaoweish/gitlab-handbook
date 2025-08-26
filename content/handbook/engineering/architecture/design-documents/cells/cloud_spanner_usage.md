---
stage: core platform
group: Tenant Scale
title: 'Cells: Cloud Spanner Usage with Topology Service'
status: accepted
toc_hide: true
---

This document defines Cloud Spanner usage within the Cells architecture, establishing data classification and the role of Topology Service as an abstraction layer for global coordination.

## Overview

**Cloud Spanner is a specialized global coordination database, not a general-purpose data store.** Its role is strictly limited to cross-cell coordination functions. All data in Spanner must be fully reconstructible from authoritative Cell databases.

## Data Classification

Data is classified based on Time-To-Live (TTL) and change frequency to determine appropriate storage:

### Short-lived Data (Minutes to Hours)

- **Examples**: Session tokens, temporary cache keys, transient state
- **Storage**: Cell-local only (Redis, PostgreSQL)
- **Spanner Usage**: Never stored in Cloud Spanner

### Medium-lived Data (Hours to Days)

- **Examples**: Refresh tokens, access grants, cross-cell notifications
- **Storage**: Primarily cell-local, selective replication to Spanner for coordination
- **Spanner Usage**: Only when cross-cell visibility is required

### Long-lived Data (Weeks to Permanent)

- **Examples**: Routing information, global claims, cell metadata
- **Storage**: Cell-local, selective replication to Spanner for coordination
- **Spanner Usage**: Only when cross-cell visibility is required

## Cloud Spanner Usage Principles

### Cloud Spanner and Topology Service Relationship

**Cloud Spanner** is the storage backend used by **Topology Service** for global coordination data:

- **Topology Service**: Provides data access APIs for coordination functions (claims, routing, cell information)
- **Cloud Spanner**: Persistent storage for coordination data accessed through Topology Service
- **Clients**: HTTP/SSH routers and Cells use Topology Service APIs, never direct Spanner access

### Purpose - Global Coordination Only

Cloud Spanner stores data that enables these coordination functions in Topology Service:

1. **Identity Management**: Global uniqueness records for usernames, namespaces, emails, keys
2. **Routing Decisions**: Organization-to-cell mappings, resource classifications  
3. **Cross-cell Operations**: Metadata required for cluster-wide functionality

**Critical Limitation**: Cloud Spanner contains NO GitLab business logic data. All application data (users, projects, issues, etc.) remains in cell-local PostgreSQL databases.

### What Cloud Spanner Stores

- **Claims Data**: Global uniqueness records for routing and identity
- **Routing Mappings**: Resource-to-cell assignments for classification
- **Organization Mappings**: Organization-to-cell and user-to-organization mappings

### What Cloud Spanner Does NOT Store

- **Business Data**: User profiles, projects, issues, merge requests
- **Cell Information**: Cell configuration, health, capacity (managed via Topology Service configuration)
- **Sequences**: Database ID ranges (managed via configuration files)
- **Sessions**: Authentication tokens, temporary cache data
- **High-frequency Data**: Real-time operational metrics

### Access Patterns and Requirements

- **Read Operations**: High-volume routing decisions, classification requests
- **Write Operations**: Claims creation, routing table updates, cell status
- **Multi-region**: Deployed across multiple regions for availability and performance

## Topology Service as Data Access Layer

### Abstraction for Database Transitions

The Topology Service intentionally hides Cloud Spanner implementation details to enable seamless database transitions:

1. **API-First Design**: All access through gRPC/REST interfaces
2. **Storage Agnostic**: Clients cannot directly access Spanner
3. **Dual-Write Capability**: Can write to multiple databases simultaneously during migrations
4. **Migration Flexibility**: Storage backend can be changed without client impact
5. **Cloud Agnostic**: Can be deployed on different Clouds and use database appropriate for a given provider

### Service Architecture

```mermaid
graph TD
    A[HTTP Router] --> B[Topology Service API]
    C[SSH Router] --> B
    D[Cells] --> B
    
    B --> E[Coordination Logic]
    E --> F[Data Access Layer]
    F --> G[Cloud Spanner]
    F --> H[PostgreSQL Fallback]
    
    subgraph "Coordination Abstraction"
        B
        E
        F
    end
```

## Database Reconstruction and Non-Authoritative Design

### Core Principle

**Cloud Spanner is never authoritative.** All coordination data must be derivable from authoritative Cell databases. This ensures:

- Cell databases remain the single source of truth
- Complete reconstruction capability if Spanner fails
- Zero data loss during Spanner outages
- Migration path away from vendor lock-in

### Reconstruction Process

Refer to [Transactional Behavior](topology_service_transactional_behavior.md).

## Vendor Lock-in Mitigation

The coordination design minimizes vendor dependence through:

1. **Complete Abstraction**: No direct Spanner dependencies in client code
2. **PostgreSQL Fallback**: Full compatibility for development and self-managed
3. **Dual-Write Transitions**: Seamless migration capability
4. **Reconstruction Capability**: Complete data portability from Cell sources

## Implementation Guidelines

### Operational Requirements

- Regular reconciliation jobs to verify consistency
- Monitoring for reconstruction success and coordination latency
- Backup and recovery procedures for coordination state
- Multi-region deployment for coordination availability

## Related Documentation

- [Topology Service](topology_service.md) - Core service architecture
- [Cloud Spanner Data Classification Decision](decisions/019_cloud_spanner_data_classification.md) - Architecture decision record
- [Cells Architecture](https://docs.gitlab.com/ee/architecture/blueprints/cells/index.html) - Overall Cells design
- [Cloud Spanner Multi-Regional Decision](decisions/015_spanner_multiregional.md) - Regional deployment strategy
- [Transactional Behavior](decisions/018_topology_service_transactional_behavior.md) - Transaction patterns
