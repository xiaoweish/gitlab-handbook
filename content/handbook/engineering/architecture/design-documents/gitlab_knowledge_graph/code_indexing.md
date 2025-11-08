---
title: Code Indexing Architecture
description: High-level guide to the GitLab Knowledge Graph code ETL pipeline and how the call graph lands in the database.
---

## Code Indexing Overview

The code indexer is a Rust service that turns code repositories into a graph database the rest of the Knowledge Graph platform can query.

It behaves like an ETL pipeline: we **extract** files from Git, **transform** them into a call graph and a filesystem hierarchy, then **load** the result into the database.

What is a call graph? Here is a simple example of a call graph between two files:

```typescript
// fileA.ts
export class Foo {
  hello() {
    const bar = new Bar();
    bar.myMethod();
  }
}
```

```typescript
// fileB.ts
export class Bar {
  myMethod() {
    console.log("Hello from Bar.myMethod()");
  }
}
```

**Explanation:**

* `fileA.ts` defines `class Foo` with a method `hello()`.
* Inside `hello()`, it creates an instance of `Bar` and calls `myMethod()`.
* `fileB.ts` defines `class Bar` with the `myMethod()` implementation.

We create a call graph between the two files, and the result looks like this:

```mermaid
graph LR
    %% Define subgraphs
    subgraph DIR["my_directory -"]
        subgraph FILEA["fileA.ts"]
            A1["class Foo"]
            A2["hello()"]
        end

        subgraph FILEB["fileB.ts"]
            B1["class Bar"]
            B2["myMethod()"]
        end
    end

    %% Edges
    FILEA --> A1
    FILEB --> B1
    A1 -->|"method"| A2
    B1 -->|"method"| B2
    A2 -.->|"calls"| B2

    %% Styling
    %% Lighter directory background
    style DIR fill:#fafafa,stroke:#bbb,stroke-width:1px,color:#111,font-weight:bold
    style FILEA fill:#dce9ff,stroke:#90c2ff,stroke-width:1px,color:#111,font-weight:bold
    style FILEB fill:#d9f7d9,stroke:#90e090,stroke-width:1px,color:#111,font-weight:bold

    %% Class and method nodes (colored distinctly)
    style A1 fill:#cce0ff,stroke:#4080ff,stroke-width:1px,color:#003366
    style A2 fill:#dde9ff,stroke:#4080ff,stroke-width:1px,color:#003366
    style B1 fill:#ccffcc,stroke:#33aa33,stroke-width:1px,color:#004400
    style B2 fill:#ddffdd,stroke:#33aa33,stroke-width:1px,color:#004400

    %% Edge styling
    linkStyle 0,1,2,3 stroke:#444,stroke-width:1.5px
    linkStyle 4 stroke:#5b32ff,stroke-width:2.5px,stroke-dasharray: 4 2,background-color:#f0f0ff

```

## Concepts and Vocabulary

We model code nodes and edges in a property graph format, which is *generalized* across languages, with language-specific properties and metadata as needed: 

* ***DirectoryNode*** and ***FileNode*** capture the physical layout of a repository.
* ***DefinitionNode*** represents exported symbols (classes, modules, structs, functions) with language-specific metadata and source ranges.
* ***ImportedSymbolNode*** represents usage sites that reach across files or packages.
* **Relationships** wire everything into a call graph: file → definition, definition → definition (calls, inheritance), definition → imported symbol, and directory containment edges.

## The Code Indexer Service ETL Pipeline

### Extract

The extract phase will involve, at a high level, listening to events from the Data Insights Platform NATS component and leveraging ClickHouse as both the data store and the mechanism for deriving project hierarchies and full paths. 

1. Push events from GitLab's PostgreSQL database are published to NATS JetStream subjects like `gkg_siphon_stream.events` and `gkg_siphon_stream.push_event_payloads`.
2. The indexing service subscribes to these NATS subjects and correlates events across tables:
 * **Events table**: Contains `event_id`, `project_id`, `author_id`, and push action.
 * **Push payloads table**: Contains `event_id`, `ref` (branch name), `commit_to` (SHA) and ref type.
3. When a branch push is detected, we will:
 1. **Validate**: Confirm it's a branch push (not tag) with action "pushed".
 2. **Coordinate**: Coordinates the indexing with the NATS KV store of the project branch.
4. If the above conditions are met and the worker can acquire the lock, we will then make a direct RPC call from the Knowledge Graph service to Gitaly to download the files temporarily to disk. 
5. The service will query ClickHouse as needed to build the namespace hierarchy and gather additional metadata to enrich both the project's code graph and NATS locking. 
6. As the indexing process kicks off for a particular queue item (project + branch + ref), we will use NATS to "lock" said event so that other pods do not overlap in jobs. 

### Transform (Call Graph Construction)

The next phase is documented at https://gitlab.com/gitlab-org/rust/knowledge-graph, however, some points to know:

* `parsing::processor::FileProcessor` chooses a language parser by extension and feeds the content through the analyzers in `parser_core`. Supported languages include Ruby, Python, Kotlin, Java, C#, TypeScript/JavaScript, and Rust.
* The parser output is normalized into `FileProcessingResult` objects that contain definitions, imports, and references with precise byte offsets.
* `analysis::AnalysisService` turns those results into a graph:
  * `FileSystemAnalyzer` builds directory and file nodes plus containment edges.
  * Language-specific analyzers emit definition and import nodes using consistent structs.
  * References are stitched into call-graph edges (definition → definition) and dependency edges (definition → imported symbol, imported symbol → definition/file). Python-specific helpers resolve module-style imports through `OptimizedFileTree`.
* `NodeIdGenerator` and `GraphMapper` assign stable numeric IDs to every node and relationship so later runs can upsert data without renumbering everything.

### Load

* `WriterService` converts nodes and edges into Arrow batches and writes Snappy-compressed Parquet files (`directory.parquet`, `file.parquet`, `definition.parquet`, `imported_symbol.parquet`, plus one Parquet file per relationship table defined in `RELATIONSHIP_TABLES`).
* `RepositoryIndexer::load_into_database` will then leverage the ClickHouse client to stream the parquet data into the appropriate node and edge tables.
* The finished database is ready for query services, MCP adapters, and AI tooling.

## The Code Indexer service High Availability

The code indexer service runs on the server and indexes remote code repositories. To ensure high efficiency and scalability, we leverage [Siphon](https://gitlab.com/gitlab-org/analytics-section/siphon) and [NATS JetStream](https://nats.io/) to receive events and distribute the workload across multiple workers.

## NATS

NATS KV provides distributed coordination to prevent multiple indexer workers from simultaneously processing the same repository branch. The system uses atomic operations and TTL-based expiration to ensure safe, scalable multi-worker indexing.

### Lock Buckets

* **LOCK_BUCKET**: Active locks with worker ownership
* **PENDING_BUCKET**: Job queue for branches awaiting indexing
* **STATE_BUCKET**: Completion state tracking
* **PATH_STATE_BUCKET**: Path-based lookups
* **NAMESPACE_GRAPH_BUCKET**: Global state management for assigning project full paths to `project_id`s

### Lock Mechanism

Each lock contains a project ID, a branch name, a worker ID, an acquisition timestamp, and a TTL (30 minutes by default). Locks use NATS revision numbers for optimistic concurrency control. Only the lock owner with the correct revision can release it.

### Coordination Workflow

1. **Event Detection**: GitLab push events check if a branch for a project (`project_id/branch`) is already locked before queuing.
2. **Lock Acquisition**: Workers attempt atomic lock creation via `create_with_ttl()` which either succeeds or returns `AlreadyLocked`.
3. **Processing**: Lock holder indexes the branch exclusively.
4. **Cleanup**: Worker records completion state, removes pending entry, and releases lock.

### Distributed Coordination

Multiple workers poll the pending queue independently. Lock acquisition is atomic and non-blocking. Failed attempts immediately skip to the next job. This provides natural load balancing and horizontal scalability without a central coordinator.

Transient errors (network issues, delta tables unavailable) release locks but keep jobs queued. Permanent errors (malformed data) release locks and remove jobs from the queue.

Here is a diagram of the complete flow:

```mermaid
flowchart TD
  %% === Sources & Messaging ===
  subgraph SOURCES["GitLab Events & Messaging"]
    PG["PostgreSQL (GitLab)"]
    SYP["Siphon (CDC)"]
    JS["NATS JetStream (gkg_siphon_stream.events, push_event_payloads)"]
    KV["NATS KV (LOCK, PENDING, STATE, PATH_STATE, NAMESPACE_GRAPH)"]
  end

  %% === Indexer Workers (Rust) ===
  subgraph INDEXER["Indexer Workers (Rust)"]
    W["Worker"]
    ACQ["Acquire Lock (create_with_ttl)"]
    GIT["Gitaly RPC (fetch refs & blobs)"]
    CHQ["ClickHouse lookups (namespace hierarchy, full paths)"]
    FP["FileProcessor (choose parser)"]
    ANA["Analyzers (lang-specific)"]
    AS["AnalysisService (FS, Defs, Imports, Refs)"]
    ID["NodeIdGenerator + GraphMapper"]
    PAR["WriterService → Arrow/Parquet (snappy)"]
  end

  %% === Storage & Query Surfaces ===
  subgraph SERVE["Storage & Query Surfaces"]
    CH["ClickHouse (node & edge tables)"]
    SCHEMA["Shared Schema Metadata"]
    QL["QueryLibrary"]
    MCP["MCP Tools"]
    API["HTTP / GraphQL surfaces"]
  end

  %% --- Event → Job Flow ---
  PG -->|logical replication| SYP
  SYP -->|publish| JS
  JS -->|enqueue job| KV
  KV -->|poll pending| W
  W --> ACQ
  ACQ -->|lock ok| GIT
  ACQ -->|lock ok| CHQ

  %% --- Indexing / Transform ---
  GIT --> FP
  FP --> ANA
  ANA --> AS
  AS --> ID
  ID --> PAR

  %% --- Load ---
  PAR -->|stream inserts| CH

  %% --- Query ---
  CH --> QL
  SCHEMA --> QL
  QL --> MCP
  QL --> API

  %% --- Coordination / State ---
  W -.->|state updates| KV
  PAR -.->|release lock / complete| KV

  %% === Styling ===
  classDef svc fill:#1e3a8a,stroke:#93c5fd,color:#fff,rx:12,ry:12;
  classDef msg fill:#1e40af,stroke:#60a5fa,color:#fff,rx:10,ry:10;
  classDef data fill:#065f46,stroke:#34d399,color:#fff,rx:10,ry:10;
  classDef proc fill:#374151,stroke:#9ca3af,color:#fff,rx:12,ry:12;

  class SYP,GIT svc
  class JS,KV msg
  class PG,CH,SCHEMA,CHQ,PAR data
  class W,ACQ,FP,ANA,AS,ID proc
  class QL,MCP,API svc
```

## How Code Querying Works Today

* **Purpose-built MCP tools**
  * The Knowledge Graph team originally built dedicated MCP tools, which include code-specific tools implemented under `crates/mcp/tools`. Each tool wraps a focused workflow on top of the indexed call graph. Reference documentation lives at [`docs/mcp/tools`](https://gitlab-org.gitlab.io/rust/knowledge-graph/docs/mcp/tools/).
* **What the tools currently do**
  * [`list_projects`](https://gitlab-org.gitlab.io/rust/knowledge-graph/docs/mcp/tools/#list_projects) enumerates indexed repositories for agent discovery.
  * [`search_codebase_definitions`](https://gitlab-org.gitlab.io/rust/knowledge-graph/docs/mcp/tools/#search_codebase_definitions) searches Definition nodes by name, FQN, or partial match and streams back signatures plus context.
  * [`get_definition`](https://gitlab-org.gitlab.io/rust/knowledge-graph/docs/mcp/tools/#get_definition) resolves a usage line to its Definition or ImportedSymbol node by leveraging call graph edges such as `CALLS` and `AMBIGUOUSLY_CALLS`.
  * [`get_references`](https://gitlab-org.gitlab.io/rust/knowledge-graph/docs/mcp/tools/#get_references) pivots the other way through relationships like `DEFINES_IMPORTED_SYMBOL` and `FILE_IMPORTS` to list every referencing definition with contextual snippets.
  * [`read_definitions`](https://gitlab-org.gitlab.io/rust/knowledge-graph/docs/mcp/tools/#read_definitions) batches definition bodies so agents can retrieve implementations efficiently.
  * [`repo_map`](https://gitlab-org.gitlab.io/rust/knowledge-graph/docs/mcp/tools/#repo_map) walks the directory nodes and summarizes contained definitions, using the graph to stay `.gitignore`-aware.
  * [`index_project`](https://gitlab-org.gitlab.io/rust/knowledge-graph/docs/mcp/tools/#index_project) invokes the repository indexer inside the MCP process, wiring the reindexing flow described earlier into an on-demand tool call.
* **How they execute queries**
  * Tools rely on `database::querying::QueryLibrary` (for example, `search_codebase_definitions` delegates to `QueryingService` via the shared query library) and on the same database connections managed by `crates/database`. This keeps query plans consistent with the schema imported during indexing.
  * Many tools supplement database hits with filesystem reads (see `file_reader_utils`) so responses include code snippets, respecting byte offsets captured in the graph.
* **Other consumers**
  * The HTTP/GQL surfaces continue to use the shared schema metadata published at [`docs/reference/schema`](https://gitlab-org.gitlab.io/rust/knowledge-graph/docs/reference/schema/); the MCP tools simply package the most common graph traversals for AI agents and IDE features while reusing the same underlying query service.

> **Important Note:** We intend to replace the above tools, where it makes sense, with the Graph Query Engine technology to enable agents and analytics to traverse the graph, which will be shared with SDLC querying. 
