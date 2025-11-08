---
title: Code Indexing Architecture
description: High-level guide to the GitLab Knowledge Graph code ETL pipeline and how the call graph lands in the database.
---

## Code Indexing Overview

The code indexer is a Rust service that turns code repositories into a graph database the rest of the Knowledge Graph platform can query.

It behaves like an ETL pipeline: we **Extract** files from Git, **Transform** them into a call graph plus filesystem hierarchy, then **Load** the result into the database.

For example, here is a simple example of a call graph between two files:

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

## Core Concepts and Vocabulary

* **Workspace**: collection of repositories discovered through `workspace-manager`; a single indexing run can cover one or many projects.
* **File Sources**: adapters that provide file lists and contents (`PathFileSource`, `GitaliskFileSource`, `ChangesFileSource`). All of them honor `IndexingConfig` for worker count, file size limit (5 MB default), and `.gitignore` behaviour.
* **Graph Data Model**:
  * *DirectoryNode* and *FileNode* capture the physical layout of a repository.
  * *DefinitionNode* represents exported symbols (classes, modules, structs, functions) with language-specific metadata and source ranges.
  * *ImportedSymbolNode* represents usage sites that reach across files or packages.
  * Relationships wire everything into a call graph: file → definition, definition → definition (calls, inheritance), definition → imported symbol, and directory containment edges.
* **Shared Database Services**: `crates/database` provides schema definitions, Arrow/Parquet converters, and `SchemaManager`. Code and SDLC pipelines plug into the same functions so their outputs look and behave the same once they hit the database.
* **Eventing and Stats**: `IndexingExecutor` publishes lifecycle events to the NATS event bus and produces per-project and per-workspace statistics that surface in telemetry dashboards or the desktop UI.

## The Code Indexer as ETL

### Extract

* `IndexingExecutor` registers the workspace, lists projects, and selects the right file source.
* Files are read asynchronously with size and UTF-8 checks. Skipped files keep the run moving while leaving an audit trail.
  * Locally, the files are read from the filesystem using [Gitalisk](https://gitlab.com/gitlab-org/rust/gitalisk).
  * Server-side, the files are read from Git using [Gitaly](https://gitlab.com/gitlab-org/gitaly).
* Progress logging reports processed/skipped/error counts roughly every 10 % so operators can see large runs advance.

### Transform (Call Graph Construction)

* `parsing::processor::FileProcessor` chooses a language parser by extension and feeds the content through the analyzers in `parser_core`. Supported languages include Ruby, Python, Kotlin, Java, C#, TypeScript/JavaScript, and Rust.
* The parser output is normalized into `FileProcessingResult` objects that contain definitions, imports, and references with precise byte offsets.
* `analysis::AnalysisService` turns those results into a graph:
  * `FileSystemAnalyzer` builds directory and file nodes plus containment edges.
  * Language-specific analyzers emit definition and import nodes using consistent structs.
  * References are stitched into call-graph edges (definition → definition) and dependency edges (definition → imported symbol, imported symbol → definition/file). Python-specific helpers resolve module-style imports through `OptimizedFileTree`.
* `NodeIdGenerator` and `GraphMapper` assign stable numeric IDs to every node and relationship so later runs can upsert data without re-numbering everything.

### Load

* `WriterService` converts nodes and edges into Arrow batches and writes Snappy-compressed Parquet files (`directory.parquet`, `file.parquet`, `definition.parquet`, `imported_symbol.parquet`, plus one Parquet file per relationship table defined in `RELATIONSHIP_TABLES`).
* `RepositoryIndexer::load_into_database` builds or replaces the database file using `DatabaseConfig` (buffer sizes, compression toggles). `SchemaManager::initialize_schema` and `SchemaManager::import_graph_data` load the Parquet data and emit schema statistics for observability.
* The finished database is ready for query services, MCP adapters, and AI tooling.

```mermaid
flowchart LR
    subgraph Extract
        WM[workspace-manager] --> ID[Indexing Executor]
        GF[gitalisk / git iterators] --> FD[File Discovery]
        FS[filesystem walks] --> FD
        ID --> FD --> IO[Async file reads]
    end

    subgraph Transform
        IO --> FP[Language Parsers<br/>parser_core]
        FP --> AS[Analysis Service]
        AS --> CG[Call Graph & File Graph]
        CG --> NI[NodeIdGenerator & GraphMapper]
    end

    subgraph Load
        NI --> PW[Parquet Writer]
        PW --> DBS[crates/database schema]
        DBS --> SM[SchemaManager]
        SM --> DB[Database]
    end

    ID -->|events + stats| EB[NATS Event Bus]
```

## The Code Indexer service

The code indexer service runs on the server and is responsible for indexing remote code repositories. To ensure high efficiency and scalability, we leverage [Siphon](https://gitlab.com/gitlab-org/analytics-section/siphon) and [NATS JetStream](https://nats.io/) to receive events and distribute the workload across multiple workers.

## Siphon

### Event Streaming

Push events from GitLab's PostgreSQL database are published to NATS JetStream subjects like `gkg_siphon_stream.events` and `gkg_siphon_stream.push_event_payloads`.

### Event Processing

The indexing service subscribes to these NATS subjects and correlate events across tables:

* **Events table**: Contains `event_id`, `project_id`, `author_id` and push action.
* **Push payloads table**: Contains `event_id`, `ref` (branch name), `commit_to` (SHA) and ref type.

### Indexing Trigger

When a branch push is detected:

1. **Validate**: Confirm it's a branch push (not tag) with action "pushed".
2. **Coordinate**: Coordinates the indexing with NATS KV store of the project branch.

## NATS

NATS KV provides distributed coordination to prevent multiple indexer workers from simultaneously processing the same repository branch. The system uses atomic operations and TTL-based expiration to ensure safe, scalable multi-worker indexing.

### Lock Buckets

* **LOCK_BUCKET**: Active locks with worker ownership
* **PENDING_BUCKET**: Job queue for branches awaiting indexing
* **STATE_BUCKET**: Completion state tracking
* **PATH_STATE_BUCKET**: Path-based lookups
* **NAMESPACE_GRAPH_BUCKET**: Global state management

### Lock Mechanism

Each lock contains project ID, branch name, worker ID, acquisition timestamp, and a TTL (30 minutes by default). Locks use NATS revision numbers for optimistic concurrency control. Only the lock owner with the correct revision can release it.

### Coordination Workflow

1. **Event Detection**: GitLab push events check if a branch for a project (`project_id/branch`) is already locked before queuing.
1. **Lock Acquisition**: Workers attempt atomic lock creation via `create_with_ttl()` which either succeeds or returns `AlreadyLocked`.
1. **Processing**: Lock holder indexes the branch exclusively.
1. **Cleanup**: Worker records completion state, removes pending entry, and releases lock.

### Distributed Coordination

Multiple workers poll the pending queue independently. Lock acquisition is atomic and non-blocking. Failed attempts immediately skip to the next job. This provides natural load balancing and horizontal scalability without a central coordinator.

Transient errors (network issues, delta tables unavailable) release locks but keep jobs queued. Permanent errors (malformed data) release locks and remove jobs from the queue.

## How Code Querying Works

* **Purpose-built MCP tools**
  * The Knowledge Graph MCP service surfaces code-specific tools implemented under `crates/mcp/tools`. Each tool wraps a focused workflow on top of the indexed call graph. Reference documentation lives at [`docs/mcp/tools`](https://gitlab-org.gitlab.io/rust/knowledge-graph/docs/mcp/tools/).
* **What the tools do**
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
