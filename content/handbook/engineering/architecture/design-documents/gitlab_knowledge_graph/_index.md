---
title: GitLab Knowledge Graph
status: proposed
creation-date: "2025-10-12"
authors: ["@michaelangelo", "@dgruzd", "@michaelusa", "@OmarQunsulGitlab", "@jgdoyon1", "@bohdanpk"]
coaches: [ "@ahegyi", "@shekharpatnaik" ]
dris: [ "@michaelangelo", "@bvenker", "@mnohr" ]
owning-stage: "~devops::create"
participating-stages: ["~devops::analytics"]
# Hides this page in the left sidebar. Recommended so we don't pollute it.
toc_hide: true
---

# Motivation

## Problem Statement
Modern software development operates across a complex web of repositories, issues, merge requests, CI/CD pipelines, deployment environments, infrastructure, and assets. Both code data and SDLC platform metadata are inherently interconnected network graphs. While GitLab is a single vehicle to deliver these features in a cohesive way, our ability to consume and analyze this data is fragmented, forcing developers and AI agents to piece together context through dozens of API, GraphQL, and Agent-tool calls.

Additionally, our analytic platform should empower customers with data-driven answers to critical business questions, not just showcase GitLab features. While anlytical databases like ClickHouse are well-suited for timeseries and aggregation use cases, they are not well-suited for complex queries over interconnected data graphs.

GitLab has hundreds of REST APIs and GraphQL Schema Elements. Users and AI agents need to be able to reason the data in a way that is not practical with traditional database queries. 

### Solution Proposal

Graph technology empowers both developers and AI agents to reason over a large corpus of data types.

We aim to build the "Knowledge Graph as a service", which will as a separate component and service outside of GitLab Rails to index both Code and SDLC metadata. This service will expose an API layer that enables developers and AI agents to efficiently query over the entire software development lifecycle.

The Knowledge Graph as a Service also aims to unify GitLab's SDLC metadata with our existing Code Graph indexing technology. We aim for this service to transform how teams understand, navigate, and automate their software ecosystem.

## Why a Graph Database?

### Graph DBs vs Relational DBs

Graph storage optimizes for adjacency lookups, making variable-length path searches, cycle detection, and neighborhood expansion operations near constant with respect to hop count. Relational databases store rows and rely on indexing strategies for traversal, which makes recursive joins or transitive closure computation slower and often impractical for large hierarchies.

Graph query languages (Cypher, GQL, openCypher) expose pattern matching, weighted path scoring, and graph algorithms that unlock impact analysis, dependency discovery, and traversal features that are awkward or impossible to express in SQL without custom procedures.

Graph schemas tolerate frequent evolution because new node and edge labels can be introduced without back-filling wide relational tables. This agility lets us incorporate new SDLC artifacts quickly while still enforcing constraints through the graph API layer.

### Knowledge Graph is OLAP, not OLTP

The Knowledge Graph can be best thought of as an **OLAP application** over an OLTP one. The service is not required to provide transaction guarantees or real-time data for the first iteration. The Knowledge Graph initial iteration will serve as a **read-only** analytical data store and data retrieval API for users and AI agents on code and SDLC metadata.


#### Code Indexing vs SDLC Metadata Indexing

Part of the goal is to marry the code graph with the SDLC metadata graph, so that both developers and AI agents can effectively reason over the entire software development lifecycle.

## Knowledge Graph Architecture High Level Overview

The Knowledge Graph problem to solve is a data engineering problem at heart. The Knowledge Graph service will leverage the prior work of the Data Insights Platform as the primary backbone for indexing both code and SDLC metadata at scale. For an end-to-end overview of that backbone (ingesters, logical replication, NATS JetStream, Delta Lake writers, and querying services), see the [Data Insights Platform design doc](/handbook/engineering/architecture/design-documents/data_insights_platform/).

We will then build a secure query layer on top of the Data Insights Platform to allow developers and AI agents to query the graph for various product use cases. Siphon acts as the CDC bridge that streams PostgreSQL logical replication events into NATS, compressing them with zstd, encoding protobuf payloads, and fanning topics per table so that downstream Knowledge Graph services can materialize Lake tables through either ClickHouse or Delta Lake. We then will build namespace graphs, and project-level indexes without touching production databases directly.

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

- The `gkg` CLI provides local indexing for workspaces, supports parallel parsing across multiple repositories, emits statistics, and comes with server controls plus developer tools for direct graph queries via `gkg server`, `gkg index`, and related commands; see [Usage guide][usage-doc] and [Server reference][server-doc].
- [`Kuzu`](https://kuzudb.com/docs/) ships statically linked inside the CLI so the graph runtime travels as a single binary for local MCP servers, while contributors can switch to dynamic linking for faster builds; see [Build guide][build-doc].
- The bundled Vue/Vite UI is embedded in the desktop HTTP server, letting users launch `gkg server start` and browse indexed projects through the local web experience; see [Usage guide][usage-doc].
- We have a *full delivery pipeline* for all major OSs for the CLI, including Windows. See this [epic](https://gitlab.com/groups/gitlab-org/rust/-/epics/3) and the [release page](https://gitlab.com/gitlab-org/rust/knowledge-graph/-/releases) for more details.
[usage-doc]: https://gitlab-org.gitlab.io/rust/knowledge-graph/getting-started/usage/
[server-doc]: https://gitlab-org.gitlab.io/rust/knowledge-graph/cli/server/
[build-doc]: https://gitlab-org.gitlab.io/rust/knowledge-graph/contribute/build/


### Binary Breakdown

- Diagram
- Knowledge Graph Service (embedded Rust service with Kuzu)
- Siphon Binary 
- Clickhouse 
- NATS Binary


Kubernetes / Omnibus Split 


Logical Replication Stream 

Varations on RDS 


### Architecture Goals

We aim to build the Knowledge Graph service with the following goals in mind:

#### Security
- Build a **multi-tenant architecture** so that customer data is completely isolated from each other.
- Add **authorization layers** throughout the service so that we can restrict access to nodes in the graph to only the necessary data based on the user's permissions.
- Have a **thorough review process** and **security test checks** for SDLC metadata indexing algorithms to ensure that customer data is not indexed incorrectly.
- **Sanitization, redaction, and validation** of all input queries to avoid Cypher injection and DDOS attacks.

##### Operational Observability
- Integrate **observability metrics** into the service to monitor the service and database health and performance.
- Add **logging**  and **tracing** best practices to the service.
- Provide observability to both **self-managed** and **.com** customers.

#### Scalability & Reliability
- Build a **multi-node and replica architecture** to provide high-availability and redundancy for the web service and database.
- Retain a **service performance obsession mindset** for handling an estimated throughput of up to 50MBs per second of data ingestion.
- Use the correct **database technology** to store and query up to 25GB of data in the graph database.

#### FinOps & Cost-Effectiveness
- Aim for **cost-effective storage and compute resource requirements** for self-managed customers with resource and budget constraints.
- For .com, aim for the ability to **scale up and down** based on demand.

#### Maintainability & Delivery
- Aim for **independent upgrade & security patch ability** without Rails as a dependency to enable continuous delivery to both .com and self-managed customers.
- The design of the Platform should also **allow deploying cluster-instances** for [Cells](/handbook/engineering/infrastructure-platforms/tenant-scale/cells_and_organizations/) as applicable.
- Build a **Data model configuration layer** for SDLC metadata sources to enable Rails database migrations, schema changes, and ability to add new data sources across teams and topics. 
- Package service components and dependencies in a way for a **"one-click install" experience** for self-managed customers. Avoid requiring customers to run any scripts (rake tasks) to fix data state issues.

## How Code Indexing Differs from SDLC (Namespace) Indexing
- **Where the data starts**:
  - *Code indexing* reads repositories directly—no database required. Everything is inferred from the files themselves.
  - *Namespace indexing* listens to GitLab PostgreSQL through Siphon, stages CDC events in Delta Lake, and queries them with DataFusion.
- **What transformation looks like**:
  - *Code indexing* is parser-driven and produces a call graph plus file system hierarchy.
  - *Namespace indexing* is SQL-on-lake driven, calculating nodes for namespaces, projects, issues, merge requests, pipelines, runners, vulnerabilities, and their relationships.
- **How the load phase runs**:
  - *Code indexing* writes Parquet, then creates or mutates a repository-scoped Kùzu file. Incremental updates happen by re-importing deltas inside a single transaction.
  - *Namespace indexing* writes Parquet manifests per top-level namespace, produces versioned Kùzu files (`namespace_graph_v<timestamp>.kz`), and hot-swaps them when ready.
- **What they share**:
  - Both pipelines reuse the same schema definitions, Parquet conversion helpers, and `SchemaManager`, so query services, MCP adapters, and AI experiences can traverse either dataset without translation layers.
  - Eventing, configuration knobs, and observability patterns are consistent, which keeps operations predictable even though the upstream data sources differ.

### Iteration Plan

While the topics of Code Indexing and SDLC Indexing differ in the *way* they are indexing, the above architecture enables a platform for both Code Indexing and SDLC data.

### Phase 1 - Project Level Code Graph Indexing and SDLC Metadata Indexing

### Phase 2 - Multi-Project Code Graphs

### Phase 3 - Self-Sovereign GitLab AI Agents
