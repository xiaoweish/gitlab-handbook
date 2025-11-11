---
title: Security Architecture
description: How the Knowledge Graph enforces GitLab's permission model through a multi-layered security design.
---

## Overview

The Knowledge Graph unlocks querying capabilities across an entire GitLab namespace. To ensure data is never exposed to unauthorized users, the architecture implements a multi-layered security model that is enforced on every query. This document outlines the three layers of defense that work together to protect user data:

- Segregation and tenant isolation at the storage layer.
- Filtering at the query layer.
- Final redaction at the application layer.

All access to the Knowledge Graph is proxied through GitLab Rails, which acts as the primary authentication and authorization gateway. This ensures no user or agent can bypass GitLab's existing permission model. As part of the broader Auth Architecture program, these controls will evolve to integrate with GitLab future auth services. Until we have a finalized auth service, Rails remains the enforcement point and source of truth.

### Request Flow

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

    Rails->>+GKG: 3. Forward query + traversal_ids in JWT
    Note over GKG: 4. Layer 2: Pre-filter query<br/>using traversal IDs
    GKG-->>-Rails: 5. Return coarse-grained results

    Rails->>+AuthZ: 6. Layer 3: For each result,<br/>perform granular permission check
    Note over Rails, AuthZ: e.g., Ability.allowed?(user, :read_issue, issue)
    AuthZ-->>-Rails: Filtered list of allowed resources

    Rails->>-Client: 7. Return final, redacted data
```

## Layer 1: Data Segregation by Namespace

The first and most fundamental security boundary is the physical segregation of data at the storage layer. All SDLC data (issues, merge requests, pipelines, etc.) is indexed into data structures that are indexed by the top-level namespace.

- **At the ClickHouse Storage Layer**: When Siphon streams data from PostgreSQL, it is written into ClickHouse tables that are indexed by `tenant_id` that resembles the to level namespace.

This pattern creates a hard tenant boundary. A query executed against one namespace's data can never access or leak data belonging to another as all conditions must meet the user's top level namespace permissions. This is our strongest guarantee against cross-tenant data exposure.

```mermaid
graph TD
    subgraph Siphon_CDC ["Siphon CDC Ingestion"]
        direction LR
        PG[(PostgreSQL)] --> Siphon
    end

    subgraph Data_Lake ["Data Lake"]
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

```

## Layer 2: Query-Time Filtering with Traversal IDs

While Layer 1 isolates top-level namespaces, it does not handle permissions within a namespace (e.g., a user who only has access to a subset of projects). To solve this, we inject `traversal_ids` into every node of the graph.

As documented in the [GitLab Namespace documentation](https://docs.gitlab.com/development/namespaces/#querying-namespaces), the `traversal_ids` array represents the full ancestor hierarchy for any given namespace. For example, a project namespace with ID `300` inside a subgroup with ID `200` under a top-level group with ID `100` would have `traversal_ids` of `[100, 200, 300]`.

During indexing, we enrich every entity (Issue, MR, Pipeline, etc.) with the `traversal_ids` of its parent project or group. When a user initiates a query, GitLab Rails computes the set of all namespace `traversal_ids` they have access to and passes this list to the Knowledge Graph service in a JWT.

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
```

While this serves as an efficient first pass of authorization and reduces the result set, it does not account for resource-specific permissions like confidential issues, which is why a final redaction layer is required.

In addition to authorization filtering, the query engine implements further safeguards to protect against resource exhaustion. These include depth caps on graph traversals, allow-lists for relationship types, limits on the number of rows returned and query timeouts. These mechanisms prevent potential malicious or accidental runaway queries from impacting system stability.

## Layer 3: Final Redaction Layer in Rails (via GKG)

The final and most authoritative security layer is executed by the Knowledge Graph service, which calls back to GitLab Rails for permissions. After receiving the pre-filtered data, the Knowledge Graph batches the results, queries Rails for authorization decisions (for example, `Ability.allowed?(user, :read_issue, issue)`), removes any disallowed resources, and only then returns the sanitized response to Rails for delivery to the client. This keeps Rails as the source of truth while offloading the response parsing from the application layer.

```mermaid
sequenceDiagram
    participant GKG as Knowledge Graph Service
    participant Rails as GitLab Rails

    note over GKG: GKG holds pre-filtered results

    loop For each resource (batch aware)
        GKG->>Rails: 1. Permission check<br/>(user, resource)
        alt Authorized
            Rails-->>GKG: ALLOW
        else Unauthorized
            Rails-->>GKG: DENY
        end
    end

    GKG->>GKG: 2. Remove denied resources
    GKG-->>Rails: 3. Return sanitized payload
    Note right of Rails: Client receives filtered data
```

This final check guarantees that no matter what the graph query returns, the user only ever sees data they are explicitly authorized to view, closing any gaps left by the `traversal_ids` filtering and providing defense-in-depth for the entire system.

## Handling Aggregations

This is WIP by the Knowledge Graph and Analytics teams. A follow-up merge request will be created to address this.
