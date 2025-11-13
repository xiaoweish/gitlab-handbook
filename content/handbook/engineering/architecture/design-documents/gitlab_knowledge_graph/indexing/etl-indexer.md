---
title: ETL Indexer Architecture
description: High-level guide to the GitLab Knowledge Graph ETL pipeline in the `gkg-indexer`.
---

### ETL Indexer

This document outlines the approach of building the ETL pipeline for the Knowldege Graph in the `gkg-indexer`. Instead of relying on using SQL statements to transform the entites main ClickHouse database, we would write the ETL pipeline in Rust.

The ETL pipeline will be responsible for:

- Reading the data from the main ClickHouse database
- Transforming the data into the desired format
- Writing the data to the Knowledge Graph ClickHouse database

### Core components

- `gkg-indexer`: The ETL pipeline for GitLab's SDLC data.
- `gkg-webserver`: The REST + MCP interface to query the Knowledge Graph.
- `NATS JetStream`: The message broker for the Knowledge Graph.
- `NATS KV`: The key-value store for the Knowledge Graph.
- `ClickHouse`: The OLAP database for GitLab and the Knowledge Graph.

### Data storage

The Knowledge Graph data is going to be stored in separate ClickHouse database.

- For `.com` this will probably be in a seprate instance.
- For small dedicated enviromments and self-hosted instances, this can be done in the same instance as the main ClickHouse database. This choice ultimately depends on what the operators think is best for their environment.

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

### NATS JetStream and KV orchestration

**Indexing job creation**

The `gkg-indexer` will be responsible for getting the data for the Knowledge Graph. By querying the database to find out which namespaces are due for indexing, it will create a job message and publish it to the NATS JetStream.

It is important to differentiate between initial and incremental indexing when publishing the jobs. We want to have workers with different priorities for each type of indexing. This will prevent resource starvation by big initial indexing jobs and ensure that the indexing process remains efficient.

Example NATS JetStream stream: `GKG_INDEXING_JOBS`

Example NATS JetStream subjects:
- `gkg.indexing.jobs.initial`
- `gkg.indexing.jobs.incremental`

**Picking up an indexing job**

NATS JetStream ensures that each message is delivered at least once. This means that if a worker fails to process a message, it will be redelivered to another worker. To avoid duplicate processing on the same message, we will use the NATS KV store to store to acquire a lock on the namespace at the start of the indexing job.

Example NATS KV:
- Key: `/gkg-indexer/indexing/{namespace_id}/lock`
- Value: `{ "worker_id": String, "started_at": Instant }`
- TTL: 1 hour (estimated based on the amount of resources)

If the lock is not present, the worker will acquire it and process the job. If the lock is present, the worker will check if the job has already started. If it has, the worker will proceed to the next job.

**Completing an indexing job**

When the worker has completed the indexing job, it will remove the lock from the NATS KV store and update the database to reflect the date of the last indexing alongside relevant metadata.

```sql
UPDATE knowledge_graph_enabled_namespaces
SET last_indexed_at = NOW(), result = 'success', ...
WHERE id = '{namespace_id}';
```

**Handling errors**

If the worker encounters a recoverable error, it should continue indexing the remaining data. The worker will update the database to reflect the error and the date of the last indexing alongside relevant metadata.

```sql
UPDATE knowledge_graph_enabled_namespaces
SET last_indexed_at = NOW(), result = 'partial_success', ...
WHERE id = '{namespace_id}';
```

If the worker encounters a non-recoverable error, it will update the database to reflect the error and the date of the last indexing alongside relevant metadata.

```sql
UPDATE knowledge_graph_enabled_namespaces
SET last_indexed_at = NOW(), result = 'error', ...
WHERE id = '{namespace_id}';
```

If the worker fails unexpectedly, the KV lock will eventually expire and the job will be re-created in the next indexing cycle. This leverages eventual consistency which is acceptable since we're not aiming for real-time consistency.

### ETL

**Data transformation**

The `gkg-indexer` will be responsible for querying the ClickHouse database and transforming it into the desired format.

Since we're going to do a `ClickHouse` to `ClickHouse` transformation and the amount of rows for each individual entity being relatively small (reaching the low millions per namespaces). This means that we can use a simple `SELECT` statement to get the data and write it to the Knowledge Graph database.

```sql
INSERT INTO database_b.target_table
SELECT
    transform(column1) as column1,
    column2,
    column3 * 1.5 as column3
FROM remoteSecure('source_host:9440', 'database_a.source_table', 'user', 'password')
WHERE _siphon_replicated_at >= {since_date}
```

If we want to be extra cautious, we can use `LIMIT` and `OFFSET` to paginate the results, allowing us to process the data in chunks. This is tipically done in a loop and avoids overwhelming the database with a large amount of data at once.

In the above example you may have noticed that we're using `{since_date}` to filter the data. This is important for both the initial and incremental indexing. Why? Because we want to set a rendez-vous point for the indexing process to avoid gaps in the data that could be caused by data added bewteen the last insert statement and writing the `last_indexed_at` timestamp to the database. For the initial indexing, this value will be the date of the start of the indexing job, for incremental indexing, this value will be the date of the last indexing job.

**Data deletion**

Some entities may have been deleted from the database. This will be reflected by the `_siphon_deleted` column being set to `false`. Entities that marked as deleted in the Analytics ClickHouse database will need to be deleted from the Knowledge Graph database.

If we want to avoid deleting the entities immediately because of potential database performance concerns, we can filter the entities that are not marked as deleted at query time and then delete all the deleted entities at once in a deletion job.

```sql
DELETE FROM database_b.<table_name>
WHERE deleted = true;
```

### Zero-downtime schema changes

The Knowledge Graph schema is going to be declared in the `gkg-indexer` codebase. The schema needs to be versionned and the migrations need to be applied to the Knowledge Graph database.

The schema will need to be backward compatible with the previous version until the schema migration is complete for every namespace. A migration will be considered complete when the `schema_version` column is updated to the new version and all the data has been migrated or back-filled to the new schema.

There are multiple type of schema changes we will need to account for:

**New node/relationship type**

If we need to add a new entity type to the Knowledge Graph, we create a new table to the database and add the new entity type to the schema. The table will be filled on the next indexing job for the namespace.

```sql
CREATE TABLE database_b.<table_name> (
    id UUID PRIMARY KEY,
    ...
);
```

**New/Drop column**

If we need to add a new column to an existing entity type, we add the new column to the schema and the table. The column will be filled on the next indexing job for the namespace.

```sql
ALTER TABLE database_b.<table_name> ADD COLUMN <column_name> <column_type>;
ALTER TABLE database_b.<table_name> DROP COLUMN <column_name>;
```

**Major re-structure of an existing entity type**

If we introduce a change to a table that is not backward compatible or may cause downtime, we will use multi-step migration process which will be handled by the `gkg-indexer`.

We will start by creating a shadow table with the new schema. This shadow table will be backfilled with the data from the existing table. The previous table will still be available and used to serve queries. Once the shadow table is backfilled, we will `EXCHANGE` the shadow table to the new table name and drop the previous table.

**Initial schema creation**

The initial schema creation can be handled by the `gkg-indexer` or in the CI/CD pipeline via a custom migration tool which will be responsible for creating the schema.

**Schema updates**

The schema updates will be handled by the `gkg-indexer` or in the CI/CD pipeline via a custom migration tool which will be responsible for applying the schema changes to the database. The indexer will then be responsbile for backfilling the data to the new schema on the next indexing job for the namespace.

**Closing notes**

While the approach of using the `gkg-indexer` to build the ETL pipeline for the Knowledge Graph is appealing. It is not clear if it is the best approach for our use case.

There is obviously a lot of complexity involved in writing the ETL pipeline in Rust. It requires a lot of code to be written and maintained, components orchestration and robustness at scale.

However, if executed correctly, it is a very robust approach that can be easily extended and maintained. If we want to be able to support multiple databases and data sources, we would need to write the ETL pipeline in Rust.

Maybe after this problem is solved by using both approaches. Ship a MVP using SQL statements and then later migrate to Rust as we expand the scope of the project.
