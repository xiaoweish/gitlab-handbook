---
title: ClickHouse Graph Query Engine
description: Plan for using ClickHouse as the primary database for graph queries and building a graph engine on top.
---

## Overview

We will use ClickHouse as the primary database for graph queries in deployed environments. The query tier compiles high‑level graph operations into ClickHouse SQL and executes them directly on adjacency‑ordered edge tables and typed node tables. This pairs OLAP throughput with property‑graph semantics (paths, traversals, pattern matching) without introducing another datastore.

This plan draws on the [team's research](https://gitlab.com/gitlab-org/rust/knowledge-graph/-/issues/267). The approach keeps the service stateless and focuses on schema design, SQL generation, and guardrails.

## Storage Model in ClickHouse

The storage model aims to replicate the CSR (Compressed Sparse Row) adjacency list index concepts from [KuzuDB’s whitepaper](https://www.cidrdb.org/cidr2023/papers/p48-jin.pdf).

- Nodes by type: separate ReplacingMergeTree tables per entity (e.g., `groups`, `projects`, `issues`, `merge_requests`, `files`, `symbols`).
  - Primary key and ORDER BY include `organization_id` and, when applicable, `version` (snapshot/commit for code) followed by the local identifier; e.g. `(organization_id, version, symbol_id)`.

- Edges by relationship: separate MergeTree tables per relationship (e.g., `has_subgroup`, `has_project`, `mr_closes_issue`, `imports`, `calls`).
  - ORDER BY `(organization_id[, version], src_id, dst_id)` to create contiguous adjacency lists per source. This is the on‑disk adjacency index the query engine exploits for fast neighbor scans.
  - Optional projection per edge table ordered by destination for reverse traversals: `ORDER BY (organization_id[, version], dst_id, src_id)`.
  - Versioned edges for code relationships; current‑state edges for SDLC hierarchy unless historical analysis is required.

- Multi‑tenancy and versioning are enforced in every query by prefix filtering on `organization_id` and `version` to keep scans local and safe.

## Query Engine Design

There will be two ways to interact with the graph engine:

1. Intermediate JSON tools (MCP/HTTP): existing JSON schemas describe graph intents (`find_nodes`, `neighbors`, `paths`, `aggregate_nodes`). The server validates input and compiles to parameterized SQL.
2. Cypher reader (optional): Cypher to SQL translation à la ClickGraph for teams that prefer property‑graph syntax or need Neo4j driver compatibility.

The planner emits ClickHouse SQL similar to these patterns:

- One‑hop neighbors: equality filter on the edge table’s leading keys, `WHERE organization_id = ? AND version = ? AND src_id IN (...)`, producing O(degree) scans per source.
- Multi‑hop fixed depth (2–3): chained JOINs/CTEs with DISTINCT frontiers between hops to avoid blow‑ups.
- Variable‑length paths: `WITH RECURSIVE` over the edge table(s) with a depth limit and optional accumulation of `nodes(path)` and `relationships(path)` as arrays.
- Reverse hops: use the destination‑ordered projection or a reversed view produced on the fly.
- Alternate relationship types: `UNION ALL` of the participating edge tables inside a single `edges_all` CTE, then join once per hop.
- Aggregations: push filters early; perform groupings on the smallest necessary sets; avoid post‑filtering of large results.

These choices preserve factorization: each hop operates on a compact frontier and prunes the next edge scan via semi‑joins, mirroring Kùzu’s accumulate → semijoin → probe execution.

## Request Flow (Deployed)

1. Client (MCP or REST) submits a tool call or Cypher.
2. Adapter validates/normalizes input, resolves `organization_id`, and selects the active `version`/snapshot for the target scope.
3. Planner compiles to ClickHouse SQL (CTEs, recursive CTEs, unions, joins) with bound parameters.
4. ClickHouse executes; the server returns rows plus the generated SQL for audit.

Namespace graph updates arrive through NATS. The indexer publishes a small state record (namespace → active version). The web tier caches and injects that version into queries; no file swapping is required.

## Authorization and Safety

- Hard filters in SQL: every query carries `organization_id` and an allow‑list of resource scopes (e.g., pre‑authorized projects).
- Redaction layer: final pass to drop rows the upstream filters could not precisely exclude (e.g., confidential flags). Avoid redaction for aggregates; either pre‑filter or block the query shape.
- All queries will be parameterized.
- Depth caps and relationship allow‑lists to prevent runaway traversals; row and time limits per request.

## Observability

- Per‑phase timings (parse/plan/render/execute) and row counts.
- Emitted SQL and parameter map for debugging.
- ClickHouse query metrics (system.query_log) correlated by request ID.

## Integration with Indexing

The indexer writes denormalized, typed node and edge tables in ClickHouse. For reverse access paths, projections are built per table. Where needed, materialized views precompute stable summaries (e.g., group closure) that change infrequently.

## References

- graphhouse experiments and benchmarks (multi‑table schema, adjacency ordering, recursive CTEs)
- ClickGraph engine (Cypher → ClickHouse SQL, recursive CTEs, path functions, Bolt/HTTP front ends)
