---
title: ClickHouse Graph Query Engine
description: Plan for using ClickHouse as the primary database for graph queries and building a graph engine on top.
---

## Overview

We will use ClickHouse as the primary backend for graph queries in deployed environments. The query tier compiles high‑level graph operations into ClickHouse SQL and executes them directly on adjacency‑ordered edge tables and typed node tables. This pairs OLAP throughput with property‑graph semantics (paths, traversals, pattern matching) without introducing another datastore. The local desktop tooling can continue to embed Kùzu for single‑binary workflows; the deployed service will route graph reads to ClickHouse.

This plan draws on the graphhouse work and the ClickGraph engine (a Brahmand fork) to validate performance and query coverage at scale. The approach keeps the service stateless and focuses on schema design, SQL generation, and guardrails.

## Storage Model in ClickHouse

- Nodes by type: separate MergeTree tables per entity (e.g., `groups`, `projects`, `issues`, `merge_requests`, `files`, `symbols`).
  - Primary key and ORDER BY include `tenant_id` and, when applicable, `version` (snapshot/commit) followed by the local identifier; e.g. `(tenant_id, version, symbol_id)`.
  - Strong typing for properties; avoid catch‑all JSON except for sparse attributes.

- Edges by relationship: separate MergeTree tables per relationship (e.g., `has_subgroup`, `has_project`, `mr_closes_issue`, `imports`, `calls`).
  - ORDER BY `(tenant_id[, version], src_id, dst_id)` to create contiguous adjacency lists per source. This is the on‑disk adjacency index the query engine exploits for fast neighbor scans.
  - Optional projection per edge table ordered by destination for reverse traversals: `ORDER BY (tenant_id[, version], dst_id, src_id)`.
  - Versioned edges for code relationships; current‑state edges for SDLC hierarchy unless historical analysis is required.

- Multi‑tenancy and versioning are enforced in every query by prefix filtering on `tenant_id` and `version` to keep scans local and safe.

## Query Engine Design

Two complementary front ends share a common planning core:

1. Intermediate JSON tools (MCP/HTTP): existing JSON schemas describe graph intents (find nodes, neighbors, paths, aggregates). The server validates input and compiles to parameterized SQL.
2. Cypher reader (optional): Cypher to SQL translation à la ClickGraph for teams that prefer property‑graph syntax or need Neo4j driver compatibility.

The planner emits ClickHouse SQL using these patterns:

- One‑hop neighbors: equality filter on the edge table’s leading keys, `WHERE tenant_id = ? AND version = ? AND src_id IN (...)`, producing O(degree) scans per source.
- Multi‑hop fixed depth (2–3): chained JOINs/CTEs with DISTINCT frontiers between hops to avoid blow‑ups.
- Variable‑length paths: `WITH RECURSIVE` over the edge table(s) with a depth limit and optional accumulation of `nodes(path)` and `relationships(path)` as arrays.
- Reverse hops: use the destination‑ordered projection or a reversed view produced on the fly.
- Alternate relationship types: `UNION ALL` of the participating edge tables inside a single `edges_all` CTE, then join once per hop.
- Aggregations: push filters early; perform groupings on the smallest necessary sets; avoid post‑filtering of large results.

These choices preserve factorization: each hop operates on a compact frontier and prunes the next edge scan via semi‑joins, mirroring Kùzu’s accumulate → semijoin → probe execution.

## Request Flow (Deployed)

1. Client (MCP or REST) submits a tool call or Cypher.
2. Adapter validates/normalizes input, resolves `tenant_id`, and selects the active `version`/snapshot for the target scope.
3. Planner compiles to ClickHouse SQL (CTEs, recursive CTEs, unions, joins) with bound parameters.
4. ClickHouse executes; the server returns rows plus the generated SQL for audit.

Namespace graph updates arrive through NATS. The indexer publishes a small state record (namespace → active version). The web tier caches and injects that version into queries; no file swapping is required.

## Authorization and Safety

- Hard filters in SQL: every query carries `tenant_id` and an allow‑list of resource scopes (e.g., pre‑authorized projects) when possible.
- Redaction layer: final pass to drop rows the upstream filters could not precisely exclude (e.g., confidential flags). Avoid redaction for aggregates; either pre‑filter or block the query shape.
- Depth caps and relationship allow‑lists to prevent runaway traversals; row and time limits per request.

## Observability

- Per‑phase timings (parse/plan/render/execute) and row counts.
- Emitted SQL and parameter map for debugging.
- ClickHouse query metrics (system.query_log) correlated by request ID.

## Integration with Indexing

The indexer writes denormalized, typed node and edge tables in ClickHouse. For reverse access paths, projections are built per table. Where needed, materialized views precompute stable summaries (e.g., group closure) that change infrequently.

## Local vs Deployed

- Local/desktop (`gkg` CLI): Kùzu remains embedded for single‑binary, file‑backed graphs and rapid iteration.
- Deployed service: ClickHouse is the source of truth for graph queries; the web tier is stateless.

## References

- graphhouse experiments and benchmarks (multi‑table schema, adjacency ordering, recursive CTEs)
- ClickGraph engine (Cypher → ClickHouse SQL, recursive CTEs, path functions, Bolt/HTTP front ends)




