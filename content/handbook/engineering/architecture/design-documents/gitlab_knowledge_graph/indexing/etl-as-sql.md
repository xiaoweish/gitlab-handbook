---
title: ETL as SQL
description: High-level guide to the GitLab Knowledge Graph ETL pipeline using SQL statements.
---

### ETL as SQL

This document outlines the approach of building the ETL pipeline for the Knowldege Graph using SQL statements. Instead of relying on the Rust `gkg-indexer` codebase, we will use SQL statements to transform the data into the desired format for Knowledge Graph database.

ClickHouse will be responsible for:

- Reading the data from the main ClickHouse database
- Transforming the data into the desired format
- Writing the data to the Knowledge Graph ClickHouse database

### Core components

- `gkg-indexer`: The ETL pipeline for GitLab's SDLC data.
- `gkg-webserver`: The REST + MCP interface to query the Knowledge Graph.
- `NATS KV`: The key-value store for the Knowledge Graph.
- `ClickHouse`: The OLAP database for GitLab and the Knowledge Graph.

### Data storage

The Knowledge Graph data is going to be stored in separate ClickHouse database.

- For `.com` this will probably be in a seprate instance.
- For small dedicated enviroments and self-hosted instances, this can be done in the same instance as the main ClickHouse database. This choice ultimately depends on what the operators think is best for their environment.

### Namespace Knowledge Graph access detection

The first step is to detect which top-levelnamespaces have access to the Knowledge Graph. This can be done following an approach similar to the one used for Zoekt, where the have a `zoekt_enabled_namespaces` tables that stores the namespaces that are enabled for Zoekt.

We could create a similar table for the Knowledge Graph, called `knowledge_graph_enabled_namespaces`, which would store the namespaces that are enabled for the Knowledge Graph and verious metadata about the namespaces.

```sql
CREATE TABLE knowledge_graph_enabled_namespaces (
    id UUID PRIMARY KEY,
    root_namespace_id UUID NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    last_indexed_at TIMESTAMP NULL,
    schema_version INT NOT NULL DEFAULT 1,
    ...
);
```

If the table is not present, we will assume that no namespaces have access to the Knowledge Graph.

```sql
SELECT * FROM knowledge_graph_enabled_namespaces;
```

### ETL

Here the options are pretty limited if we want to leverage SQL as much as possible. We need to have a solution that is keeps the data some what up to date without putting too much pressure on the main ClickHouse database.

**Note:** It is not clear if `Incremental materialized views` would work on cross-instance queries. It's unlikely that ClickHouse query pipeline would be able to intercept the insert trigger on a remote table to update the view. If we decide to use the same database for the Knowledge Graph and the main ClickHouse database, we can probably use incremental materialized views.

**Refreshable materialized views**

We can create [Refreshable materialized views](https://clickhouse.com/docs/materialized-view/refreshable-materialized-view) to create our graph layer on top of the existing tables.

```sql
CREATE MATERIALIZED VIEW database_b.transfer_mv
REFRESH EVERY 1 HOUR TO database_b.target_table -- Refresh interval to be determined
AS SELECT
    transform(column1) as column1,
    column2,
    column3 * 1.5 as column3
FROM remoteSecure('host_a:9440', 'database_a.source_table', 'user', 'password');
```

They have a few advantages that make them a good fit for our use case:

- They are easy to maintain and update.
- They remain queryable when they are being refreshed.
- They can be updated with zero-downtime by using the `RENAME` statement which is an atomic operation.

A downside to this approach is that this approach leaves us little control over refreshing the data in the view. It is possible that for big tables this would come with a few issues:

- Transferring big amounts of data in case of regular scans would require a lot of bandwidth, which would result in higher costs. We would need to investigate our compression options.
- Occasional table scan could be a performance bottleneck for the main ClickHouse database. If this is a concern, it is not clear if we want create a dedicated read-only instance just for refreshing the views.

### Zero-downtime schema changes

The Knowledge Graph schema is going to be declared in the `gkg-indexer` codebase. For running schema changes we have thought of two approaches:

**Indexer aware schema changes**

The indexer would be responsible for applying the schema changes to the database when it starts up.

Once a node with a newer schema version is detected, the `gkg-indexer` would acquire a lock using NATS KV to prevent other instances from applying the schema changes.

When the lock is acquired, the `gkg-indexer` would apply the schema changes to the database and update the schema version. Once the schema changes are applied, the lock would be released and the `gkg-indexer` would continue with its tasks.

Once the schema changes are applied, the `gkg-indexer` would notify the `gkg-webserver` instances by using NATS KV to reload their schema cache.

**CI/CD pipeline aware schema changes**

The CI/CD pipeline would be responsible for applying the schema changes to the database using a custom migration tool. This would allow us to apply the schema changes before rolling out the new version to the production environment.

### Closing notes

While the approach of using SQL statements to build the ETL pipeline for the Knowledge Graph is appealing, it is not clear if it is the best approach for our use case.

At first glance, it is a lot simpler than writing the ETL pipeline in Rust. It allows us to only worry about writing SQL migrations, handles data refreshes and schema changes with ease.

However, it is not clear if this approach is going to be sustainable in the long term. We would need to investigate if the performance of the materialized views will be acceptable and if the cost of the data transfers will be too high. We also need to investigate if the approach of using SQL statements to build the ETL pipeline for the Knowledge Graph is going to be sustainable in the long term.

Maybe after this problem is solved by using both approaches. Ship a MVP using SQL statements and then later migrate to Rust as we expand the scope of the project.
