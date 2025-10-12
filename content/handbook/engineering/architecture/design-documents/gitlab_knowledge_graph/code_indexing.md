---
title: Code Indexing Architecture
description: High-level guide to the GitLab Knowledge Graph code ETL pipeline and how the call graph lands in Kùzu.
---

## Code Indexing Overview

The code indexer is a Rust service that turns raw repositories into a graph database the rest of the Knowledge Graph platform can query. 

It behaves like an ETL pipeline: we **Extract** files from Git, **Transform** them into a call graph plus filesystem hierarchy, then **Load** the result into Kùzu.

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
- **Workspace**: collection of repositories discovered through `workspace-manager`; a single indexing run can cover one or many projects.
- **File Sources**: adapters that provide file lists and contents (`PathFileSource`, `GitaliskFileSource`, `ChangesFileSource`). All of them honour `IndexingConfig` for worker count, file size limit (5 MB default), and `.gitignore` behaviour.
- **Graph Data Model**:
  - *DirectoryNode* and *FileNode* capture the physical layout of a repository.
  - *DefinitionNode* represents exported symbols (classes, modules, structs, functions) with language-specific metadata and source ranges.
  - *ImportedSymbolNode* represents usage sites that reach across files or packages.
  - Relationships wire everything into a call graph: file → definition, definition → definition (calls, inheritance), definition → imported symbol, and directory containment edges.
- **Shared Database Services**: `crates/database` provides schema definitions, Arrow/Parquet converters, and `SchemaManager`. Code and SDLC pipelines plug into the same functions so their outputs look and behave the same once they hit Kùzu.
- **Eventing and Stats**: `IndexingExecutor` publishes lifecycle events to the NATS event bus and produces per-project and per-workspace statistics that surface in telemetry dashboards or the desktop UI.

## The Code Indexer as ETL

### Extract
- `IndexingExecutor` registers the workspace, lists projects, and selects the right file source.
- Files are read asynchronously (`project::io::read_text_file`) with size and UTF-8 checks. Skipped files keep the run moving while leaving an audit trail.
- Progress logging reports processed/skipped/error counts roughly every 10 % so operators can see large runs advance.

### Transform (Call Graph Construction)
- `parsing::processor::FileProcessor` chooses a language parser by extension and feeds the content through the analyzers in `parser_core`. Supported languages include Ruby, Python, Kotlin, Java, C#, TypeScript/JavaScript, and Rust.
- The parser output is normalised into `FileProcessingResult` objects that contain definitions, imports, and references with precise byte offsets.
- `analysis::AnalysisService` turns those results into a graph:
  - `FileSystemAnalyzer` builds directory and file nodes plus containment edges.
  - Language-specific analyzers emit definition and import nodes using consistent structs.
  - References are stitched into call-graph edges (definition → definition) and dependency edges (definition → imported symbol, imported symbol → definition/file). Python-specific helpers resolve module-style imports through `OptimizedFileTree`.
- `NodeIdGenerator` and `GraphMapper` assign stable numeric IDs to every node and relationship so later runs can upsert data without re-numbering everything.

### Load
- `WriterService` converts nodes and edges into Arrow batches and writes Snappy-compressed Parquet files (`directory.parquet`, `file.parquet`, `definition.parquet`, `imported_symbol.parquet`, plus one Parquet file per relationship table defined in `RELATIONSHIP_TABLES`).
- `RepositoryIndexer::load_into_database` builds or replaces the Kùzu database file using `DatabaseConfig` (buffer sizes, compression toggles). `SchemaManager::initialize_schema` and `SchemaManager::import_graph_data` load the Parquet data and emit schema statistics for observability.
- The finished `.kuzu` database is ready for query services, MCP adapters, and AI tooling.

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
        PW --> DB[crates/database schema]
        DB --> SM[SchemaManager]
        SM --> KZ[Kùzu Graph]
    end

    ID -->|events + stats| EB[NATS Event Bus]
```

## Guided Walkthrough
1. **Start a workspace run**  
   `IndexingExecutor::execute_workspace_indexing` discovers projects, sends a `WorkspaceIndexingStarted` event, and prepares per-project configs.
2. **Process each repository**  
   `RepositoryIndexer::index_files` drives file discovery, parsing, analysis, Parquet writing, and database load. A `RepositoryIndexingResult` captures skipped/errored files plus timing information.
3. **Publish results**  
   Statistics flow through `finalize_project_statistics` and roll up into `WorkspaceStatistics`. Completion events reference the workspace folder and include the list of indexed projects.
4. **Expose the graph**  
   The new Kùzu file can be mounted by the desktop server, queried through the MCP adapter, or fed into AI experiences as part of the wider Knowledge Graph platform.

## Incremental Updates
- `FileChanges` derives changed and deleted paths from Git status or file watcher inputs. `ChangesFileSource` narrows extraction to the affected files.
- `RepositoryIndexer::reindex_repository` parses only those files, rebuilds a mini graph, and uses `KuzuChanges` to:
  - Query current max IDs so new nodes continue existing sequences.
  - Delete stale nodes/relationships via `NodeDatabaseService`.
  - Import the fresh Parquet files within a single transaction (`SchemaManager::import_graph_data_with_existing_connection`).
- The workflow preserves the same ETL shape, just scoped to a delta. Output directories are flushed before writing to avoid mixing stale Parquet parts.

## Outputs You Can Rely On
- **Nodes** carry repository name, relative and absolute paths, language labels, definition signatures, and import metadata. Byte offsets make it possible to map a graph node back to exact lines of code.
- **Relationships** capture:
  - Directory hierarchy.
  - Files defining symbols.
  - Files depending on imported symbols.
  - Call graph edges (definition → definition) including language-specific semantics like inheritance or mixins.
  - Import edges linking usage sites back to definitions when the analyzer can resolve them.
- Everything conforms to the schema in `crates/database/src/schema`, so downstream queries can pivot between code graphsand namespace graphs using the same table names.

## Operating the Indexer
- **Concurrency**: async IO plus a bounded `tokio_rayon` pool keep CPU usage predictable. `IndexingConfigBuilder::build(0)` defaults to the machine’s core count.
- **Resilience**: unsupported languages or non-text files are skipped with clear log entries; fatal pipeline errors bubble up with context (`FailedToGetFiles`, `FailedToAnalyze`, `FailedToWrite`, `FailedToLoadDatabase`, `FailedToSyncChanges`).
- **Observability**: every run emits structured logs for progress and totals, publishes event-bus signals, and produces JSON statistics if configured.
- **Configuration**: operators can tweak worker threads, file-size thresholds, and gitignore handling to suit desktop agents, CI jobs, or fleet workers running inside the GitLab infrastructure.


## Operating the Indexer
- **Concurrency**: async IO plus a bounded `tokio_rayon` pool keep CPU usage predictable. `IndexingConfigBuilder::build(0)` defaults to the machine’s core count.
- **Resilience**: unsupported languages or non-text files are skipped with clear log entries; fatal pipeline errors bubble up with context (`FailedToGetFiles`, `FailedToAnalyze`, `FailedToWrite`, `FailedToLoadDatabase`, `FailedToSyncChanges`).
- **Observability**: every run emits structured logs for progress and totals, publishes event-bus signals, and produces JSON statistics if configured.
- **Configuration**: operators can tweak worker threads, file-size thresholds, and gitignore handling to suit desktop agents, CI jobs, or fleet workers running inside the GitLab infrastructure.

## How Code Querying Works
- **Purpose-built MCP tools**  
  - The Knowledge Graph MCP service surfaces code-specific tools implemented under `crates/mcp/tools`. Each tool wraps a focused workflow on top of the indexed call graph. Reference documentation lives at [`docs/mcp/tools`](https://gitlab-org.gitlab.io/rust/knowledge-graph/docs/mcp/tools/).
- **What the tools do**  
  - [`list_projects`](https://gitlab-org.gitlab.io/rust/knowledge-graph/docs/mcp/tools/#list_projects) enumerates indexed repositories for agent discovery.
  - [`search_codebase_definitions`](https://gitlab-org.gitlab.io/rust/knowledge-graph/docs/mcp/tools/#search_codebase_definitions) searches Definition nodes by name, FQN, or partial match and streams back signatures plus context.
  - [`get_definition`](https://gitlab-org.gitlab.io/rust/knowledge-graph/docs/mcp/tools/#get_definition) resolves a usage line to its Definition or ImportedSymbol node by leveraging call graph edges such as `CALLS` and `AMBIGUOUSLY_CALLS`.
  - [`get_references`](https://gitlab-org.gitlab.io/rust/knowledge-graph/docs/mcp/tools/#get_references) pivots the other way through relationships like `DEFINES_IMPORTED_SYMBOL` and `FILE_IMPORTS` to list every referencing definition with contextual snippets.
  - [`read_definitions`](https://gitlab-org.gitlab.io/rust/knowledge-graph/docs/mcp/tools/#read_definitions) batches definition bodies so agents can retrieve implementations efficiently.
  - [`repo_map`](https://gitlab-org.gitlab.io/rust/knowledge-graph/docs/mcp/tools/#repo_map) walks the directory nodes and summarizes contained definitions, using the graph to stay `.gitignore`-aware.
  - [`index_project`](https://gitlab-org.gitlab.io/rust/knowledge-graph/docs/mcp/tools/#index_project) invokes the repository indexer inside the MCP process, wiring the reindexing flow described earlier into an on-demand tool call.
- **How they execute queries**  
  - Tools rely on `database::querying::QueryLibrary` (for example, `search_codebase_definitions` delegates to `QueryingService` via the shared query library) and on the same Kùzu connections managed by `crates/database`. This keeps query plans consistent with the schema imported during indexing.
  - Many tools supplement database hits with filesystem reads (see `file_reader_utils`) so responses include code snippets, respecting byte offsets captured in the graph.
- **Other consumers**  
  - The HTTP/GQL surfaces continue to use the shared schema metadata published at [`docs/reference/schema`](https://gitlab-org.gitlab.io/rust/knowledge-graph/docs/reference/schema/); the MCP tools simply package the most common graph traversals for AI agents and IDE features while reusing the same underlying query service.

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
