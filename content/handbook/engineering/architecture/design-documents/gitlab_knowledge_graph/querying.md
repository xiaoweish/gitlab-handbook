---
title: Querying Architecture
description: How Knowledge Graph queries run end-to-end across MCP and deployed services.
---

## Overview

The deployed HTTP server (`http-server-deployed`) exposes a REST + MCP surface so agents can run graph queries without having to understand Kùzu or Cypher directly. The stack adds two capabilities:

- An intermediate query language expressed as JSON schemas that LLMs or UI clients can fill in deterministically. These schemas translate into parameterized Cypher statements executed by the Rust query engine.
- A dedicated web server (`gkg-webserver`) that serves queries by mounting namespace graph Kùzu files in read-only mode and enriching responses with Gitaly-backed file slices when needed.

## Intermediate Query Language

We encode Knowledge Graph tools as JSON schemas that describe intent, required fields, and guardrails. Inside `namespace_graph/tools/registry.rs` each tool implements a `ToolDefinition` containing:

- `name` and `description` for LLM guidance.
- `parameters`: a JSON Schema structure (types, enums, max hops, property filters, etc.) that constrains input.

Example snippets:

```json
{
  "type": "object",
  "required": ["node_label"],
  "properties": {
    "node_label": {"type": "string"},
    "limit": {"type": "integer", "default": 30, "maximum": 30}
  }
}
```

```json
{
  "type": "object",
  "required": ["start_node"],
  "properties": {
    "start_node": {
      "type": "object",
      "required": ["label", "node_id"],
      "properties": {
        "label": {"type": "string"},
        "node_id": {"type": "integer"}
      }
    },
    "max_hops": {"type": "integer", "default": 2, "maximum": 3}
  }
}
```

During runtime the MCP adapter (`namespace_graph/mcp_adapter.rs`) publishes these definitions to Model Context Protocol clients. When an agent selects a tool, the adapter:

1. Validates the JSON arguments against the schema.
2. Converts the JSON payload into a strongly typed `GraphToolCall` (labels, filters, relationship selectors).
3. Uses the namespace querying service (`namespace_graph/querying`) to compile a Cypher query and parameter map.
4. Executes the Cypher against the active Kùzu database and returns:
   - The generated Cypher string (for observability / debugging).
   - Tabular results (rows + properties) as JSON.

```mermaid
sequenceDiagram
    participant Agent as MCP Client / LLM
    participant Adapter as NamespaceGraphMcpAdapter
    participant Compiler as Querying Service
    participant Cypher as Generated Cypher + Params
    participant Kuzu as Kùzu DB (read-only)

    Agent->>Adapter: JSON tool call
    Adapter->>Adapter: Validate against schema
    Adapter->>Adapter: Build GraphToolCall
    Adapter->>Compiler: Execute tool call
    Compiler->>Compiler: Translate to Cypher + parameters
    Compiler->>Cypher: Emit Cypher text + bound params
    Compiler->>Kuzu: Run read-only query
    Kuzu-->>Compiler: Result rows
    Cypher-->>Adapter: Cypher string for audit
    Compiler-->>Adapter: Tabular results
    Adapter-->>Agent: Response (Cypher + rows)
```

This design gives LLMs a stable vocabulary—“find_nodes”, “traverse_relationships”, “find_paths”, etc.—while allowing the backend to enforce hop limits, relationship whitelists, and projection logic. The same schema surfaces through the CLI and HTTP API, so manual consumers can provide JSON bodies that map 1:1 to the tool contracts.

For code graphs, the MCP tools in `crates/mcp/src/tools` follow the same pattern: each tool defines a JSON schema, the service resolves the project database, and the query layer emits parameterized Cypher via `QueryLibrary` helpers, keeping runtime safe from arbitrary query construction.

## Guaranteed File Context from Gitaly

Several endpoints (for example, `/api/v1/references` and `/api/v1/dependency`) enrich query hits with the surrounding code snippet. The sequence is:

1. Resolve the project database path via `resolve_project_database_path` and fetch the primary Cypher results (definition FQNs, line ranges, import metadata).
2. If the caller supplied `gitaly` connection details—or the server can derive them via the internal GitLab client (`gitlab_client.rs`)—the handler instantiates a Gitaly client.
3. For each reference or import, the handler lazily retrieves the file at the requested revision (`revision` defaults to `HEAD`). Content is cached per file to minimize RPCs.
4. The response embeds `content` fields containing the requested line slices, so Duo tools or UI clients can display inline code.

This keeps query execution decoupled from repository storage while still returning actionable context. The same path is used by dependency analysis, references lookup, and future tools that need code slices.

## Hot Reloading with NATS JetStream

The deployed server supports “always-on” namespace graphs. The flow is:

1. **Indexer** (`namespace_graph` indexer workers) writes Delta Lake tables, builds a new Kùzu file, and publishes a `NamespaceGraphState` entry into NATS JetStream KV via `CodeIndexKv::put_namespace_graph_state`.
2. **Web server** starts a `ReloadService` subscriber (`namespace_graph/reload.rs`). The service watches the KV bucket for the `namespace_graph` key.
3. When a new state arrives the reload service drains in-flight requests, drops cached database handles from (`database::kuzu::KuzuDatabase`), and swaps the on-disk path (versioned filenames like `namespace_graph_v<timestamp>.kz`).
4. Subsequent queries automatically open the fresh database. Health checks remain green because request draining and reload are atomic.

This NATS pub/sub loop lets us swap namespace graphs as frequently as the indexer can produce them without downtime or manual restarts.

```mermaid
sequenceDiagram
    participant Indexer
    participant JetStream
    participant WebServer
    participant Kuzu as Kùzu Cache

    Indexer->>JetStream: Publish NamespaceGraphState
    JetStream-->>WebServer: KV update notification
    WebServer->>WebServer: Drain in-flight queries
    WebServer->>Kuzu: Drop cached database instances
    WebServer->>WebServer: Swap namespace graph path
    WebServer-->JetStream: Ack state applied
    WebServer->>Kuzu: Lazy-open new read-only database on next query
```

## Request Routing and Query Execution

- **REST endpoints** under `/api/graph/*` and `/api/v1/*` serve code graph workflows (symbols, references, dependencies) and namespace graph analytics. Each handler resolves the project database path, constructs a `DatabaseQueryingService`, executes parameterized Cypher, and optionally enriches results with Gitaly content.
- **MCP interface** mounts under `/mcp`. The adapter shares the same query services, exposing the intermediate JSON language so agents receive both the generated Cypher (for transparency) and the actual query results.
- **Project discovery** uses either NATS KV state (server mode) or local workspace metadata (desktop mode) to choose the correct database path. This keeps the query layer agnostic to where the graph file lives.
- **Web server process** (`gkg-webserver`) runs as the query front end in deployed environments. It opens namespace graph Kùzu files in read-only mode, ensuring the query tier cannot mutate graph state while still serving low-latency requests across multiple replicas.

```mermaid
flowchart LR
    subgraph MCP Client
        A[JSON tool call]
    end

    subgraph HTTP Server Deployed
        B[MCP Adapter]
        C[Querying Service]
        D[Kùzu Database]
    end

    subgraph GitLab Services
        E[Internal API]
        F[Gitaly]
    end

    subgraph Data Plane
        G[NATS JetStream]
        H[Namespace Indexer]
    end

    A --> B --> C
    C --> D
    C -->|Fetch schema / data| D
    C -->|Fetch file slices| F
    B -->|Resolve project| E
    H -->|Publish new graph state| G -->|Reload events| C
```

## Additional Observations

- All query paths reuse the shared schema and query helpers in `crates/database`, so code and namespace graphs adhere to the same table/relationship definitions.
- Cypher generation is guard-railed: hop limits (max three for namespace traversals), explicit relationship lists, and schema-driven validation prevent runaway queries.
- The response format is predictable: rows of JSON objects plus the Cypher string. That allows callers to audit what executed, retry manually, or feed the statement into alternative tools.

This architecture lets us expose rich graph operations to both human users and LLM-backed agents while keeping the backend safe, maintainable, and reloadable.
