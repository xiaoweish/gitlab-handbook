---
title: Intermediate Query Language
description: How the Knowledge Graph intermediate query language is designed to serve queries across MCP and deployed services.
---

## Overview

We will encode Knowledge Graph tools as JSON schemas that describe intent, required fields, and guardrails. Inside `namespace_graph/tools/registry.rs` each tool implements a `ToolDefinition` containing:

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
3. Uses the namespace querying service (`namespace_graph/querying`) to compile ClickHouse SQL and a parameter map.
4. Executes the SQL against ClickHouse and returns:
   - The generated SQL string (for observability / debugging).
   - Tabular results (rows + properties) as JSON.

```mermaid
sequenceDiagram
    participant Agent as MCP Client / LLM
    participant Adapter as NamespaceGraphMcpAdapter
    participant Compiler as Querying Service
    participant SQL as Generated SQL + Params
    participant CH as ClickHouse (read-only)

    Agent->>Adapter: JSON tool call
    Adapter->>Adapter: Validate against schema
    Adapter->>Adapter: Build GraphToolCall
    Adapter->>Compiler: Execute tool call
    Compiler->>Compiler: Compile to Cypher-like SQL for ClickHouse + parameters
    Compiler->>SQL: Emit SQL text + bound params
    Compiler->>CH: Run read-only query
    CH-->>Compiler: Result rows
    SQL-->>Adapter: SQL string for audit
    Compiler-->>Adapter: Tabular results
    Adapter-->>Agent: Response (Cypher-like SQL string + rows)
```

This design gives LLMs a stable vocabulary—“find_nodes”, “traverse_relationships”, “find_paths”, etc.—while 
allowing the backend to enforce hop limits, relationship allow-lists, sanitization, and projection logic. The same schema 
surfaces through the CLI and HTTP API, so manual consumers can provide JSON bodies that map 1:1 to the tool 
contracts.

## Available Knowledge Graph LLM Tools

The Knowledge Graph provides eight primary tools for querying the graph. Each tool is designed for specific graph query patterns while enforcing security and performance constraints.

### 1. `get_graph_schema`

Retrieves the complete schema of the knowledge graph including all node types, their properties, and all relationship types with their directionality. This tool helps agents and users discover what data exists and how entities connect. 

To reduce context window size, we will only return node types and relationship types, with the ability to expand the schema's nodes and relationship properties via a parameter (example):

```json
{
  "type": "object",
  "parameters": {
    "type": "object",
    "properties": {
      "expand_schema": { "type": "boolean", "default": false},
      "node_properties": { "array": {"type": "string"}},
    }
  }
}
```

### 2. `find_nodes`

Gets nodes in the graph by their type and property values to use as a starting point for other queries. This is the most flexible search tool, allowing filtering by any combination of node properties with support for operators like equality, comparison, containment, and null checks. We can later expand this to support search via Elasticsearch or other search engines (Zoekt).

### 3. `traverse_relationships`

Follows relationships from starting nodes to discover connected entities. Supports multi-hop traversal and variable-length paths. This is the primary tool for navigating the graph along known relationship types.

### 4. `explore_neighbors`

Discovers all nodes connected to a starting node within a specified number of hops, regardless of relationship type or direction. This provides an exploratory view of everything related to an entity. LLMs will also be able to filter by node type, relationship type, and property values.

### 5. `find_paths`

Finds specific paths (sequences of nodes and relationships) connecting two known nodes. This reveals how entities are related through intermediate connections, useful for impact analysis and dependency tracking. LLMs will also be able to filter by node type, relationship type, and property values.

### 6. `aggregate_nodes`

Performs aggregations like count, sum, average, minimum, and maximum on nodes, optionally grouped by their relationships to other nodes. This is the analytics tool for understanding patterns and metrics.
