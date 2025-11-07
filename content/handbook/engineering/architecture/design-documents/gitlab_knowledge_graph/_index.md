---
title: GitLab Knowledge Graph (DRAFT)
status: proposed
creation-date: "2025-10-12"
authors: ["@michaelangelo", "@dgruzd", "@michaelusa", "@OmarQunsulGitlab", "@jgdoyon1", "@bohdanpk"]
coaches: [ "@ahegyi", "@shekharpatnaik" ]
dris: [ "@michaelangelo", "@bvenker", "@mnohr" ]
owning-stage: "~devops::create"
participating-stages: ["~devops::analytics"]
---

## Motivation

### Problem Statement

Modern software development operates across a complex web of repositories, issues, merge requests, CI/CD pipelines, deployment environments, infrastructure, and assets. Both code data and SDLC platform metadata are inherently interconnected network graphs. While GitLab is a single vehicle to deliver these features in a cohesive way, our ability to consume and analyze this data is fragmented, forcing developers and AI agents to piece together context through dozens of API, GraphQL, and Agent-tool calls.

Additionally, our analytic platform should empower customers with data-driven answers to critical business questions, not just showcase GitLab features. Anlytical databases like ClickHouse provide strong capabilities for fast queries and aggregation use cases, which can be leveraged for queries over interconnected data graphs.

GitLab has hundreds of REST APIs and GraphQL Schema Elements. Users and AI agents need to be able to reason the data in a way that is not practical using traditional database queries directlty.

### Solution Proposal

Graph technology empowers both developers and AI agents to reason over a *large corpus of data types*.

We aim to build the *"Knowledge Graph as a service"*, which will as a separate component and service outside of GitLab Rails to index both Code and SDLC metadata. This service will expose an **API layer** that enables developers and AI agents to efficiently query over the entire software development lifecycle.

The Knowledge Graph as a Service also aims to unify GitLab's SDLC metadata with our existing Code Graph indexing technology. We aim for this service to transform how teams understand, navigate, and automate their software ecosystem.

## Modelling data as a graph

### A Graph Query Engine on a Columnar Store

While dedicated graph databases offer optimized traversal performance, the team has opted to build a Graph Query Engine on top of ClickHouse, a columnar store already in use at GitLab. This decision was made after validating various database options and concluding that the Property Graph data model can be effectively implemented on a columnar store, decoupling the model from the database technology. This approach provides significant operational efficiencies by leveraging our existing ClickHouse and PostgreSQL expertise, thereby avoiding the SRE and DBRE overhead of a new database system. Performance benchmarks have confirmed that high-speed graph traversals are a viable option in ClickHouse. Building on a familiar stack also accelerates our time-to-market and our architecture will allow the data pipeline to be repurposed for a dedicated graph database in the future if needed, making it a two-way door decision. This strategy also sidesteps the legal, procurement, and security hurdles of introducing a new database technology.

As a first iteration, the team will build a query engine that translates basic Cypher queries into SQL-compatible graph traversals on ClickHouse.

### GitLab Graph Structure example

Here is an example of GitLab's Graph Structure:

```mermaid
graph TD

    %% === STYLE DEFINITIONS ===
    classDef group fill:#ffeaea,stroke:#cc4444,stroke-width:2px,color:#aa2222,font-weight:bold;
    classDef project fill:#ffe8cc,stroke:#ff9900,stroke-width:2px,color:#cc6600,font-weight:bold;
    classDef epic fill:#fff5d6,stroke:#ffaa33,stroke-width:2px,color:#cc7700,font-weight:bold;
    classDef issue fill:#fff8e1,stroke:#ffb347,stroke-width:2px,color:#cc7a00,font-weight:bold;
    classDef mr fill:#fff1d6,stroke:#ff9900,stroke-width:2px,color:#cc6600,font-weight:bold;
    classDef file fill:#fff7e6,stroke:#ffaa33,stroke-width:2px,color:#cc7700,font-weight:bold;
    classDef codeGraph fill:#fffbe6,stroke:#ffcc33,stroke-width:2px,color:#cc9900,font-weight:bold;
    classDef classNode fill:#e7f1ff,stroke:#80aaff,stroke-width:1.5px,color:#004499;
    classDef methodNode fill:#ecffe7,stroke:#66cc66,stroke-width:1.5px,color:#006600;

    %% === GITLAB HIERARCHY ===
    subgraph "Parent Group"
        PG((Parent<br/>Group))
        EG((Epic A))
    end

    subgraph "Subgroup"
        SG((Subgroup))
        E2((Epic B))
    end

    subgraph "Project"
        PJ((User Service<br/>Project))
        IS1((Issue 1:<br/>Add Authentication))
        IS2((Issue 2:<br/>Fix Auth Bug))
        MR1((MR 1:<br/>Add Authentication))
        MR2((MR 2:<br/>Fix Auth Bug))
        F1((fileA.ts))
        F2((fileB.ts))
        CG((Code Graph))
    end

    %% === CODE GRAPH EXPANSION ===
    subgraph CODEGRAPH["Code Graph (Expanded)"]
        direction LR
        C1(("Class Foo"))
        M1(("hello()"))
        C2(("Class Bar"))
        M2(("myMethod()"))
        C1 -->|"defines"| M1
        C2 -->|"defines"| M2
        M1 -.->|"calls"| M2
    end

    %% === CONNECTIONS BETWEEN LAYERS ===
    PG --> SG
    PG --> EG
    SG --> E2
    SG --> PJ

    EG -->|contains| IS1
    E2 -->|contains| IS2

    PJ --> MR1
    PJ --> MR2
    MR1 -->|closes| IS1
    MR2 -->|closes| IS2

    MR1 --> F1
    MR1 --> F2
    MR2 --> F1
    MR2 --> F2

    F1 -->|belongs to| CG
    F2 -->|belongs to| CG
    CG --> CODEGRAPH

    %% === STYLE ASSIGNMENTS ===
    class PG,SG group
    class PJ project
    class EG,E2 epic
    class IS1,IS2 issue
    class MR1,MR2 mr
    class F1,F2 file
    class CG codeGraph
    class C1,C2 classNode
    class M1,M2 methodNode
```

### Knowledge Graph is OLAP, not OLTP

The Knowledge Graph can be best thought of as an **OLAP application** over an OLTP one. The service is not required to provide transaction guarantees or real-time data for the first iteration. The Knowledge Graph initial iteration will serve as a **read-only** analytical data store and data retrieval API for users and AI agents on code and SDLC metadata.

## Knowledge Graph Architecture High Level Overview

The Knowledge Graph problem to solve is a **data engineering** problem at heart. The Knowledge Graph service will leverage the prior work of the Data Insights Platform as the primary backbone for indexing both code and SDLC metadata at scale. For an end-to-end overview of that backbone (ingesters, logical replication, NATS JetStream, Delta Lake writers, and querying services), see the [Data Insights Platform design doc](/handbook/engineering/architecture/design-documents/data_insights_platform/).

We will then build a secure query layer on top of the Data Insights Platform to allow developers and AI agents to query the graph for various product use cases. Siphon acts as the CDC bridge that streams PostgreSQL logical replication events into NATS, compressing them with zstd, encoding protobuf payloads, and fanning topics per table so that downstream Knowledge Graph services can materialize Lake tables through either ClickHouse. We then will build namespace graphs, and project-level indexes without touching production databases directly.

```mermaid
graph TD
    RailsAPI["GitLab Rails API Server"]
    Postgres["PostgreSQL"]
    DataInsights["Data Insights Platform"]
    KGService["Knowledge Graph Service<br/><span style='font-size:12px'>Single Binary</span>"]

    subgraph KGS["Knowledge Graph as a Service"]
        Postgres
        DataInsights
        KGService
    end

    RailsAPI -->|Transactions| Postgres
    Postgres -->|Logical replication stream| DataInsights
    DataInsights <-->|Snapshots & change feeds| KGService
    RailsAPI -.->|Analytics queries| KGService
    KGService -.->|Authorization checks, Redaction| RailsAPI

    class RailsAPI external;
    class Postgres,DataInsights,KGService internal;
    classDef external fill:#f6f6f6,stroke:#8b5cf6,color:#1f2937;
    classDef internal fill:#eef2ff,stroke:#4338ca,color:#111827;
```

### Current State

Today, we offer a local code indexing CLI tool that agents can connect to with MCP. We currently include the following:

- The `gkg` CLI provides local indexing for workspaces, supports parallel parsing across multiple repositories, emits statistics, and comes with server controls plus developer tools for direct graph queries via `gkg server`, `gkg index`, and related commands; see [Usage guide](https://gitlab-org.gitlab.io/rust/knowledge-graph/getting-started/usage/) and [Server reference](https://gitlab-org.gitlab.io/rust/knowledge-graph/cli/server/).
- [`Kuzu`](https://kuzudb.com/docs/) ships statically linked inside the CLI so the graph runtime travels as a single binary for local MCP servers, while contributors can switch to dynamic linking for faster builds; see the [Build guide](https://gitlab-org.gitlab.io/rust/knowledge-graph/contribute/build/).
- The bundled Vue/Vite UI is embedded in the desktop HTTP server, letting users launch `gkg server start` and browse indexed projects through the local web experience; see the [Usage guide](https://gitlab-org.gitlab.io/rust/knowledge-graph/getting-started/usage/).
- We have a *full delivery pipeline* for all major OSs for the CLI, including Windows. See this [epic](https://gitlab.com/groups/gitlab-org/rust/-/epics/3) and the [release page](https://gitlab.com/gitlab-org/rust/knowledge-graph/-/releases) for more details.

## Binary Breakdown

Below is a breakdown of the components, their respective binaries, and their roles in the system.

```mermaid
flowchart LR
    subgraph GitLab_VM [GitLab VM]
        PG[(PostgreSQL)]
        Gitaly[(Gitaly)]
    end

    subgraph GKE_Cluster [GKE Cluster]
        subgraph Siphon_Wrapper [Siphon - Go Binary]
            Siphon[siphon-main & siphon-ci]
        end

        subgraph NATS_Wrapper [NATS - Go Binary/Server]
            NATS[nats-jetstream]
        end

        subgraph KG_Wrapper [Knowledge Graph - Rust Binary]
            Indexer[gkg-indexer]
            Web[gkg-webserver]
        end

        subgraph Storage
            CH[(ClickHouse Server)]
            PD[(Persistent Disk)]
        end
    end

    %% Data Flow
    PG -- Logical Replication --> Siphon
    Siphon -- CDC Events --> NATS
    NATS -- Event Stream --> Indexer
    Indexer -- Writes Graph/Lake --> PD
    Indexer -- Ingests Data --> CH
    Web -- Reads Graph/Lake --> PD
    Web -- Queries Data --> CH
    Gitaly -- Git RPC --> Indexer
```

## Component Descriptions

- **GitLab VM (Omnibus) or CNG:** This is the source of truth. The production GitLab application runs here, with its **PostgreSQL** database providing the raw data via logical replication, and **Gitaly** serving repository content over RPC.

- **Siphon (Go Binary):** Siphon acts as the data extractor. This Go binary connects to the GitLab database's logical replication slot, captures every data change (CDC), and reliably publishes these events as protobuf messages to NATS. It also performs an initial bulk snapshot of the data.

- **NATS (Go Binary/Server):** NATS JetStream serves as the message bus and streaming backbone of the pipeline. This Go server receives events from Siphon and provides a persistent, bufferable stream that downstream services can subscribe to, ensuring data is not lost.

- **Knowledge Graph (Single Rust Binary):** This is the **new** service we'd be adding to GitLab. It's a single Rust binary deployed in two modes:
  - The **`gkg-indexer`** consumes the event stream from NATS or Data Lake (like ClickHouse or S3), transforms the data, and loads it into the storage backends. For code, it will fetch directly from Gitaly.
  - The **`gkg-webserver`** exposes an API (including GraphQL and MCP for AI agents) that allows users to query the processed data.

- **Storage Backends:**
  - **ClickHouse (Server):** Will be used as the primary data lake for storing and querying the raw, replicated SDLC data in a structured format.
  - **Persistent Disk:** A standard block storage volume mounted by the GKE pods. It's used to store the final, materialized Kùzu graph files and can also be used for Delta Lake/S3 tables. The webserver pods mount this read-only to serve graph queries.

### Architecture Goals

We aim to build the Knowledge Graph service with the following goals in mind:

#### Security

- Build a **multi-tenant architecture** so that customer data is completely isolated from each other.
- Add **authorization layers** throughout the service so that we can restrict access to nodes in the graph to only the necessary data based on the user's permissions.
- Have a **thorough review process** and **security test checks** for SDLC metadata indexing algorithms to ensure that customer data is not indexed incorrectly.
- **Sanitization, redaction, and validation** of all input queries to avoid Cypher injection and DDOS attacks.

Please see the [Security](/handbook/engineering/architecture/design-documents/gitlab_knowledge_graph/security/) design document for more details.

#### Operational Observability

- Integrate **observability metrics** into the service to monitor the service and database health and performance.
- Add **logging**  and **tracing** best practices to the service.
- Provide observability to both **self-managed** and **.com** customers.

Please see the [Observability](/handbook/engineering/architecture/design-documents/gitlab_knowledge_graph/observability/) design document for more details.

#### Scalability & Reliability

- Build a **multi-node and replica architecture** to provide high-availability and redundancy for the web service and database.
- Retain a **service performance obsession mindset** for handling an estimated throughput of up to 50MBs per second of data ingestion.
- Use the correct **database technology** to store and query up to 25GB of data in the graph database.

For how we will achieve this, please see the following design documents:

- See the [SDLC Indexing](/handbook/engineering/architecture/design-documents/gitlab_knowledge_graph/sdlc_indexing/) for how SDLC metadata will be indexed.
- See the [Querying](/handbook/engineering/architecture/design-documents/gitlab_knowledge_graph/querying/) for how queries will be served.

#### FinOps & Cost-Effectiveness

- Aim for **cost-effective storage and compute resource requirements** for self-managed customers with resource and budget constraints.
- For .com, aim for the ability to **scale up and down** based on demand.

#### Maintainability & Delivery

- Aim for **independent upgrade & security patch ability** without Rails as a dependency to enable continuous delivery to both .com and self-managed customers.
- The design of the Platform should also **allow deploying cluster-instances** for [Cells](/handbook/engineering/infrastructure-platforms/tenant-scale/cells_and_organizations/) as applicable.
- Build a **Data model configuration layer** for SDLC metadata sources to enable Rails database migrations, schema changes, and ability to add new data sources across teams and topics.
- Package service components and dependencies in a way for a **"one-click install" experience** for self-managed customers. Avoid requiring customers to run any scripts (rake tasks) to fix data state issues.

To get an overview of how we set out to understand how this would look like in a deployed environment, please see the [Hybrid Architecture Experiment](/handbook/engineering/architecture/design-documents/gitlab_knowledge_graph/hybrid_architecture/) design document.

## Code Indexing vs SDLC Metadata Indexing

Our eventual goal is to have a unified Code Indexing and SDLC data graph. It's important to distinguish between the two to understand the conceptual differences and similarities they share. The primary point to understand is that both indexing pipelines and query services can reuse the **same** architecture and codebase.

Here are the differences and similarities between the two:

### Differences

- **Where the data starts**:
  - *Code indexing* reads repositories directly—no database required. Everything is inferred from the files themselves.
  - *Namespace indexing* listens to GitLab PostgreSQL through Siphon, stages CDC events in Delta Lake, and queries them with DataFusion.
- **What transformation looks like**:
  - *Code indexing* is parser-driven and produces a call graph plus file system hierarchy.
  - *Namespace indexing* is SQL-on-lake driven, calculating nodes for namespaces, projects, issues, merge requests, pipelines, runners, vulnerabilities, and their relationships.
- **How the load phase runs**:
  - *Code indexing* writes Parquet, then creates or mutates a repository-scoped Kùzu file. Incremental updates happen by re-importing deltas inside a single transaction.
  - *Namespace indexing* writes Parquet manifests per top-level namespace, produces versioned Kùzu files (`namespace_graph_v<timestamp>.kz`), and hot-swaps them when ready.

### Similarities

- **What they share**:
  - Both indexing pipelines and query services can reuse the **same** architecture and codebase, as they will be able to share the same graph technology, indexing patterns, and architectural components. Because we are leveraging the Data Insights Platform, we will be able to share the same ingesters, NATS JetStream, and Lake writers (like ClickHouse). This allows us to have an event driven platform for both Code Indexing and SDLC Metadata Indexing.
  - They will share all technology choices outlined in [ADR-001: FFI vs Dedicated Process Integration](/handbook/engineering/architecture/design-documents/gitlab_knowledge_graph/decisions/001_dedicated_processes.md), including the same codebase, [observability patterns](/handbook/engineering/architecture/design-documents/gitlab_knowledge_graph/observability/), and [security patterns](/handbook/engineering/architecture/design-documents/gitlab_knowledge_graph/security/).

### Iteration Plan

While the topics of Code Indexing and SDLC Indexing differ in the *way* they are indexing, the above architecture enables a platform for both Code Indexing and SDLC data.

Please see the [Code Indexing](/handbook/engineering/architecture/design-documents/gitlab_knowledge_graph/code_indexing/) and [SDLC Metadata Indexing](/handbook/engineering/architecture/design-documents/gitlab_knowledge_graph/sdlc_indexing/) design documents for more details.

### Phase 1 - Project Level Code Graph Indexing and SDLC Metadata Indexing

For the first phase, we will keep code graphs and SDLC metadata graphs separate, but they will share the same architecture and codebase and API layer.

### Phase 2 - Multi-Project Code Graphs

For the second phase, we will allow users to query across multiple projects at once. This is a particularly hard engineering problem as we will need to handle the scale of the graph and the performance of the queries from the number of nodes and relationships.

We need to assess the benefits of cross graph analysis before analyzing where MCP tools can handle most cases, or if there are ways to create unified graphs but in a federated manner. See Neo4j's [Federated Graphs](https://neo4j.com/blog/master-data-management/graph-database-data-federation/) as an example of what this could look like.

### Phase 3 - Unified Code and SDLC Metadata Graphs

Phase 3 has similar engineering challenges as Phase 2, but with the added complexity of handling both code and SDLC metadata in unified queries.
