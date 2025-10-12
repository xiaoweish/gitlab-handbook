---
title: Security Architecture
description: How the Knowledge Graph enforces GitLab's permission model through a multi-layered security design.
---

## Overview

The Knowledge Graph unlocks powerful querying capabilities across an entire GitLab namespace. To ensure data is never exposed to unauthorized users, the architecture implements a multi-layered security model that is rigorously enforced on every query. This document outlines the three layers of defense that work together to protect user data: segregation at the storage layer, filtering at the query layer, and final redaction at the application layer.

All access to the Knowledge Graph is proxied through GitLab Rails, which acts as the primary authentication and authorization gateway. This ensures no user or agent can bypass GitLab's existing permission model.

### Secure Request Flow

The following diagram illustrates the end-to-end flow of a secure query, from the initial tool call to the final, redacted response.

```mermaid
sequenceDiagram
    participant Client as AI Agent/Client
    participant Rails as GitLab Rails
    participant GKG as Knowledge Graph Service
    participant AuthZ as Rails Permission Model<br/>(Declarative Policy)

    Client->>+Rails: 1. Execute MCP tool call (e.g., query)
    Rails->>+AuthZ: 2. Get user's accessible traversal IDs
    AuthZ-->>-Rails: [[9970], [1234, 5678], ...]

    Rails->>+GKG: 3. Forward query + traversal_ids
    Note over GKG: 4. Layer 2: Pre-filter query<br/>using traversal IDs
    GKG-->>-Rails: 5. Return coarse-grained results

    Rails->>+AuthZ: 6. Layer 3: For each result,<br/>perform granular permission check
    Note over Rails, AuthZ: e.g., Ability.allowed?(user, :read_issue, issue)
    AuthZ-->>-Rails: Filtered list of allowed resources

    Rails->>-Client: 7. Return final, redacted data
```

## Layer 1: Data Segregation by Namespace

The first and most fundamental security boundary is the physical segregation of data at the storage layer. All SDLC data (issues, merge requests, pipelines, etc.) is indexed into data structures that are partitioned by the top-level namespace.

- **At the Data Lake**: When Siphon streams data from PostgreSQL, it is written into Delta Lake or ClickHouse tables that are partitioned by `top_level_namespace_id`.
- **At the Graph Database**: The namespace indexer builds a completely separate Kùzu graph database file for each top-level namespace (e.g., `namespace_9970.kz` for GitLab.org).

This architecture creates a hard tenant boundary. A query executed against one namespace's graph database can never access or leak data belonging to another. This is our strongest guarantee against cross-tenant data exposure.

```mermaid
graph TD
    subgraph Siphon_CDC ["Siphon CDC Ingestion"]
        direction LR
        PG[(PostgreSQL)] --> Siphon
    end

    subgraph Data_Lake ["Data Lake (Delta Lake / ClickHouse)"]
        direction TB
        subgraph Namespace_A ["Partition: namespace_id=A"]
            TableA1["issues"]
            TableA2["merge_requests"]
        end
        subgraph Namespace_B ["Partition: namespace_id=B"]
            TableB1["issues"]
            TableB2["merge_requests"]
        end
    end

    subgraph Graph_Databases ["Graph Databases (Kùzu)"]
        direction TB
        GraphA["namespace_A.kz"]
        GraphB["namespace_B.kz"]
    end

    Siphon --> Data_Lake
    Namespace_A --> GraphA
    Namespace_B --> GraphB

    style Namespace_A fill:#eef2ff,stroke:#4338ca
    style Namespace_B fill:#eef2ff,stroke:#4338ca
    style GraphA fill:#dcfce7,stroke:#16a34a
    style GraphB fill:#dcfce7,stroke:#16a34a
```

## Layer 2: Query-Time Filtering with Traversal IDs

While Layer 1 isolates top-level namespaces, it does not handle permissions within a namespace (e.g., a user who only has access to a subset of projects). To solve this, we inject `traversal_ids` into every node of the graph.

As documented in the [GitLab Namespace documentation](https://docs.gitlab.com/development/namespaces/#querying-namespaces), the `traversal_ids` array represents the full ancestor hierarchy for any given namespace. For example, a project with ID `300` inside a subgroup with ID `200` under a top-level group with ID `100` would have `traversal_ids` of `[100, 200, 300]`.

During indexing, we enrich every entity (Issue, MR, Pipeline, etc.) with the `traversal_ids` of its parent project or group. When a user initiates a query, GitLab Rails computes the set of all namespace `traversal_ids` they have access to and passes this list to the Knowledge Graph service.

The query engine then uses this list to pre-filter the query, ensuring that only nodes belonging to accessible namespaces are considered.

```mermaid
graph TD
    subgraph Knowledge Graph
        A("Issue<br/>id: 1<br/>traversal_ids: [10, 20]")
        B("Issue<br/>id: 2<br/>traversal_ids: [10, 30]")
        C("MR<br/>id: 5<br/>traversal_ids: [10, 20]")
        D("User<br/>id: 101")
        A --> C
        B --> D
    end

    subgraph Query
        direction LR
        U[User] --> R{Request}
    end

    subgraph Rails
        TIDs["Traversal IDs:<br/>{[10, 20]}"]
    end

    subgraph GKG_Service ["GKG Service"]
        Q["MATCH (n)<br/>WHERE n.traversal_ids<br/>STARTS WITH [10, 20]<br/>RETURN n"]
    end

    R --> TIDs
    TIDs --> Q
    Q -.-> A
    Q -.-> C

    style A fill:#dcfce7,stroke:#16a34a
    style C fill:#dcfce7,stroke:#16a34a
    style B fill:#fee2e2,stroke:#dc2626
    style D fill:#fee2e2,stroke:#dc2626
```
This serves as a highly efficient first pass of authorization, dramatically reducing the result set. However, it does not account for resource-specific permissions like confidential issues, which is why a final redaction layer is required.

## Layer 3: Final Redaction Layer in Rails

The final and most authoritative security layer is the redaction step performed in GitLab Rails after the Knowledge Graph service returns its results. This layer ensures perfect parity with GitLab's complex permission model, including custom roles, confidential resources, and private projects.

After receiving the pre-filtered data from the Knowledge Graph, Rails iterates through each resource in the response payload. For every item, it performs a permission check against the canonical GitLab policy engine (e.g., `Ability.allowed?(user, :read_issue, issue)`).

Any resource that fails this check is removed from the response before it is sent back to the client.

```mermaid
sequenceDiagram
    participant GKG as Knowledge Graph Service
    participant Rails as GitLab Rails
    participant AuthZ as Rails Permission Model

    GKG->>Rails: 1. Return pre-filtered results<br/>[{id:1, type:'Issue'}, {id:2, type:'Issue', confidential:true}]

    loop For each result
        Rails->>+AuthZ: 2. CheckPermission(user, :read, result)
        alt result is Issue 1 (public)
            AuthZ-->>-Rails: ALLOW
        else result is Issue 2 (confidential)
            AuthZ-->>-Rails: DENY
        end
    end

    Rails->>Rails: 3. Construct final response<br/>with allowed resources only
    Note right of Rails: Final payload: [{id:1, type:'Issue'}]
```
This final check guarantees that no matter what the graph query returns, the user only ever sees data they are explicitly authorized to view, closing any gaps left by the `traversal_ids` filtering and providing defense-in-depth for the entire system.
