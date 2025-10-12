---
title: SDLC Graph Indexing Architecture
description: A high-level guide to how GitLab SDLC events are indexed into a queryable knowledge graph.
---

## Overview

The SDLC (Software Development Life Cycle) Graph, also known as the Namespace Graph, provides a queryable view of the interconnected entities and events within a GitLab namespace. It captures the relationships between projects, issues, merge requests, CI/CD pipelines, vulnerabilities, and more.

This document outlines the architecture of the indexing process, which functions as a large-scale ETL (Extract, Transform, Load) pipeline. This pipeline is designed to process a continuous stream of events from GitLab's production environment and transform them into a graph structure that can be efficiently queried by AI agents and other services.

## The SDLC Indexer as ETL

The indexing process is fundamentally an ETL pipeline that takes data from GitLab's primary PostgreSQL database and loads it into a graph database (Kùzu) after processing and transformation in a data lake.

```mermaid
flowchart TD
    subgraph Extract
        A[GitLab PostgreSQL] -- Logical Replication --> B[Siphon]
        B -- CDC Events --> C[NATS JetStream]
    end

    subgraph Transform
        C -- Streams --> D{Data Lake}
        D -- Option 1 --> E[ClickHouse]
        D -- Option 2 --> F[Delta Lake]
        E -- SQL Queries / Materialized Views --> G[DataFusion]
        F -- SQL Queries --> G
        G -- Parquet Files --> H[Graph Builder]
    end

    subgraph Load
        H -- Nodes & Edges --> I[Kùzu Graph Database]
    end

    subgraph Query
        I -- Cypher Queries --> J[Query Service / MCP]
    end
```

### 1. Extract: Capturing Change Data with Siphon

The pipeline begins with **Siphon**, GitLab's in-house Change Data Capture (CDC) service written in Go. Its sole responsibility is to reliably replicate data from a PostgreSQL database to a NATS JetStream topic.

#### Siphon's Architecture

Siphon operates on a producer/consumer model, but for the purpose of the Knowledge Graph's ETL pipeline, we are primarily concerned with the **Siphon Producer**.

```mermaid
flowchart LR
    subgraph PostgreSQL
        direction LR
        A[Primary DB]
        B[Replica DB]
    end

    subgraph "Siphon Producer"
        direction TB
        C[Replication Manager]
        D[Snapshot Manager]
        E[NATS Publisher]
    end

    F[NATS JetStream]

    A -- Manages Publication --> C
    B -- Logical Replication Stream --> C
    B -- Initial Data Snapshot --> D
    C -- CDC Events --> E
    D -- Snapshot Data --> E
    E -- Protobuf Messages --> F
```

- **Replication Manager**: This is the primary component that connects to a PostgreSQL logical replication slot. It uses the `pgoutput` plugin to decode the Write-Ahead Log (WAL) into a stream of logical changes (inserts, updates, deletes). It's responsible for managing the replication slot and acknowledging the WAL position to the database, ensuring that processed data is not sent again.

- **Snapshot Manager**: To bootstrap the data lake, Siphon must first perform an initial, full copy of the existing data. The Snapshot Manager handles this by running `COPY` commands against the tables to be replicated. To avoid impacting the primary database, this snapshot can be configured to run against a separate read-replica (`snapshot_database`). *This aspect is critical to Knowledge Graph to enable backfilling of the data lake in the event of schema migrations, data corruption, or other issues*.

- **NATS Publisher**: Both the live replication events and the initial snapshot data are converted into a standardized protobuf format (`LogicalReplicationEvents`) and published to NATS JetStream.

- **Configuration-driven**: Siphon is configured via a YAML file that specifies the database connections, replication slot names, and, most importantly, a `table_mapping`. This mapping defines which tables to watch and which NATS subject to publish their changes to. This allows for precise control over what data enters the pipeline.

    ```yaml
    table_mapping:
      - table: issues
        schema: public
        subject: issues
      - table: merge_requests
        schema: public
        subject: merge_requests
    ```

By using Siphon, the Knowledge Graph's indexing pipeline is cleanly decoupled from the production PostgreSQL database. It receives a reliable, real-time stream of data changes without imposing a significant load on the source system.

### 2. Transform: Shaping Data in the Lake

The raw CDC events from NATS are consumed and written into a data lake. This intermediate storage allows for batch processing, historical analysis, and schema evolution. We have two primary options for the data lake technology.

#### Option 1: ClickHouse (Primary)

**ClickHouse** is GitLab's standard OLAP (Online Analytical Processing) database, chosen for its high performance on large-scale analytical queries.

- **Ingestion**: A dedicated consumer reads the NATS streams and writes the data into corresponding tables in ClickHouse. To handle the high volume of writes, events are batched before being inserted. This is crucial for ClickHouse's `MergeTree` engine family, which performs best with fewer, larger inserts rather than many small ones.
- **Streaming Data Handling**: The batching mechanism is key to handling the stream of events without overwhelming memory or the database. Data is accumulated in memory or a local buffer by the consumer, and flushed to ClickHouse periodically or when a certain batch size is reached.
- **Denormalization**: Once in ClickHouse, we use **Materialized Views** to transform and denormalize the raw, row-based data into a more analytics-friendly schema. For example, a materialized view might join `issues` with `project_authorizations` to pre-calculate visibility information, making queries much faster.
- **Querying the Lake**: **DataFusion** is then used to query these (potentially materialized) ClickHouse tables. It executes SQL queries to select, join, and aggregate the data needed to build the graph nodes and relationships.

#### Option 2: Delta Lake

**Delta Lake** is an alternative storage layer that brings ACID transactions to data lakes.

- **Ingestion**: Similar to the ClickHouse approach, a consumer writes NATS events into Delta Lake tables stored in object storage (e.g., GCS or S3).
- **Querying**: DataFusion can directly query the Delta Lake tables to perform the necessary transformations for the graph-building stage.

### 3. Load: Building and Storing the Graph

The final stage of the pipeline loads the transformed data into Kùzu, our embedded graph database.

- **Graph Builder**: A dedicated service (`namespace_graph/builder.rs`) orchestrates this step. It uses DataFusion to query the data lake (ClickHouse or Delta Lake) and constructs the graph entities.
- **Parquet as Intermediate Format**: The results of the DataFusion queries are written to Parquet files. This is an efficient, columnar storage format that Kùzu can ingest very quickly. There are separate Parquet files for each node type (e.g., `namespaces.parquet`, `projects.parquet`, `issues.parquet`) and each relationship type.
- **Loading into Kùzu**: The `SchemaManager` (from `crates/database`) takes these Parquet files and performs a bulk load into a Kùzu database file. This process is highly optimized and creates a self-contained graph file (e.g., `namespace_graph_v<timestamp>.kz`) for each top-level namespace.
- **Hot Reloading**: The use of versioned database files allows for hot reloading. When a new version of the graph is built, the query service can atomically swap its pointer to the new file, ensuring zero-downtime updates.

## How Streaming Data is Handled

A challenge is processing a high-throughput stream of database events without consuming excessive memory. The intended architecture addresses this in several ways:

1. **NATS as a Buffer**: NATS JetStream provides a persistent, replayable buffer. If a consumer fails, it can resume processing from where it left off, preventing data loss. It absorbs spikes in traffic, allowing consumers to process events at a steady pace.
2. **Batch Inserts**: As described above, consumers writing to the data lake (especially ClickHouse) do not perform one write per event. They collect events into batches, which is a memory-efficient way to handle high-volume streams and is optimal for the underlying storage engine.
3. **Processing in the Lake**: Complex transformations, joins, and aggregations are not performed in the memory of the streaming consumer. Instead, they are offloaded to the powerful query engines of ClickHouse and DataFusion, which are designed to operate on large datasets that far exceed available RAM. The streaming component's only job is to get the data into the lake efficiently.
4. **Streaming Indexer**: The indexer will read from the lake in a streaming fashion, resolving only the data that is needed to build the graph just in time. To avoid loading this data into the graph entirely in memory, the indexer will stream processed rows to an intermediate on-disk buffer, which will be then loaded into the graph in a several transcations (via bulk insert). 
