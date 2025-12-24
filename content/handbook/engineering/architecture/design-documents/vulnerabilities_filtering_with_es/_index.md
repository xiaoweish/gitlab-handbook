---
title: "Vulnerabilities Filtering with Elastic Search"
status: ongoing
creation-date: "2025-03-06"
authors: [ "@schmil.monderer", "@bala.kumar" ]
coach: [ "@theoretick" ]
approvers: [  ]
owning-stage: ~"group::security infrastructure"
participating-stages: [~"group::global search"]
toc_hide: true
---

{{< design-document-header >}}

## Summary

This document details how Elastic Search (ES) is leveraged to implement search and filtering capabilities for vulnerabilities within the Vulnerability Report and Security Dashboard. The document outlines the architecture for data flow from PostgreSQL tables into Elastic Search indices and provides technical specifications for constructing queries to effectively retrieve and present vulnerability information.

### Project goals

- Improve scalability for containers (Groups/Projects) with large amounts of vulnerabilities
- Allow more complex filtering

### Project non-goals

### Main components

The main components are:

- **Data Ingestion** :
  - Data Backfills for migration to ES.
  - Continuous Updates sync to ES.
- **Querying**
  - Filtering with fields on ES to retrieve PKs.
  - Rendering of data from PostgreSQL with PKs retrieved from Filtering component.

## Motivation

The implementation based on Elastic Search addresses the critical needs of security teams who require filtering capabilities on scale. By transitioning from PostgreSQL's increasingly constrained performance to Elastic Search's optimized architecture, we enable security analysts to maintain rapid search speeds even as vulnerability databases grow to millions of records. This solution empowers teams to execute complex, multi-faceted filtering that identifies the most business-critical vulnerabilities quickly, allowing for more efficient prioritization of remediation efforts and ultimately strengthening the organization's overall security posture

## Framework Integration

The implemenation is based of the [Advanced Search Framework](https://docs.gitlab.com/development/advanced_search/) developed by ~"group::global search".

## Infrastructure Diagram

```mermaid
flowchart TD
    A["📥 Data Ingestion"] --> B["💾 ES Backfill migration"] & C["🔄 Continuous Updates"]
    B --> D["⬆️ Ingest existing Data into ES"]
    C --> E["⚡ Model Callback CUD Changes"] & F["💾 Bulk Updates without ActiveRecord"]
    E --> G["⬆️ Update ES with CUD Changes"]
    F --> H["⬆️ Perform Bulk Updates in ES"]
    I["🔍 Querying"] --> J["🔍 Filtering/Searching Operations"]
    J --> K["📋 Fetch Vulnerability IDs from ES"]
    K --> L["🎯 Presentation Logic from PG with the fetched IDs"]
```

```mermaid
graph TB
    subgraph "GitLab Application"
        A[Security Scanner] --> B[Security Report Artifact]
        B --> C[Security Report Ingestion]
        C --> P[BulkESOperationService]
        M["AR callbacks (Vulnerabilities::Read, Vulnerability)"]
        N[Elasticsearch migrations]
        O[Manual bookkeeping on CUD]

        I[GraphQL API] --> J[VulnerabilitiesResolver]
        J --> K[VulnerabilityElasticSearchFinder]
        K --> L[VulnerabilityQueryBuilder]
        L --> M1["Search::Elastic::VulnerabilityFilters"]
        M1 --> M2["Search::Elastic::Relation (Handles GraphQL pagination and executes query)"]

        M4["::Search::Elastic::ResponseMapper (Returns PG records from PKs of ES records)"]

        F["Gitlab::Elastic::BulkIndexer - Sidekiq cron 1m"]
    end

    subgraph "Redis Layer"
        R[Redis ZSet - Refs Queue]
    end

    subgraph "Elasticsearch Integration"
        G[Elasticsearch Cluster]
    end

    M --> R
    N --> R
    P --> R
    O --> R
    R --> F
    F --> G
    M2 --> G
    G --> M4
```

## Migration

For the vulnrabilities we cannot use an existing elasticsearch index and will need to create a new index and backfill existing data.
The Elasticsearch framework uses [migration framework](https://docs.gitlab.com/development/search/advanced_search_migration_styleguide) similar to rails migration to create indices and backfilling data.

Due to schema incompatibility between vulnerability requirements and existing indices, a new Elasticsearch index must be created and populated with historical data. The existing indices' structure does not align with the required data model for vulnerability representation and querying.

The Elasticsearch framework's migration system (analogous to Rails migrations) will be utilized for:

- Index creationn
- Backfill procedures to migrate existing vulnerability records into the conformant schema

### Index creation

To create a new index for vulnerabilities we will use [Search::Elastic::MigrationCreateIndexHelper](https://docs.gitlab.com/development/search/advanced_search_migration_styleguide/#searchelasticmigrationcreateindexhelper)

### Schema Mapping

Mapping of PostgreSQL records to Elasticsearch document is obtained using [Elastic Reference](https://docs.gitlab.com/development/advanced_search/#create-a-new-elastic-reference)
It allows of both single and bulk transaction for creating, updating and deleting documents

The transformation of PostgreSQL relational records into Elasticsearch document structures is implemented via [Elastic Reference](https://docs.gitlab.com/development/advanced_search/#create-a-new-elastic-reference).
This interface facilitates document operations through both individual and bulk transaction methods for CUD operations against the Elasticsearch index. The framework supports atomic single-document mutations as well as optimized bulk operations for higher throughput.

### Backfill Migration

The framework provides a number of [migration helpers](https://docs.gitlab.com/development/search/advanced_search_migration_styleguide/#migration-helpers) to:

- Backfills a single or multiple fields
- Remove fields from a document

### Continous Update

## Filtering/Searching

## Authorized data access

- At the time of quering:
  - we query with the [`by_search_level_and_membership`](https://docs.gitlab.com/development/advanced_search/#by_search_level_and_membership) filter, which includes a query condition to fetch the projects that the current_user has access to.
  - The query also includes `and` condition for the current_user `visibilty_level` [project setting](https://docs.gitlab.com/administration/settings/visibility_and_access_controls/#configure-project-visibility-defaults) and fetches the corresponding public, internal or private project(s) vulnerabilities.

## FAQ

1. Is On-Premise supported for vulnerability management on Elastic Search.

  For the [MVC](https://gitlab.com/groups/gitlab-org/-/epics/13510#mvc), we are targetting gitlab.com. Onpremise support is post MVC scope of the project and is being tracked in this [issue](https://gitlab.com/gitlab-org/gitlab/-/issues/525484).

1. Do we support Open search out of box.

  For the MVC features [OWASP 2021](https://gitlab.com/gitlab-org/gitlab/-/issues/440182) and [EPSS filtering](https://gitlab.com/gitlab-org/gitlab/-/issues/511286) we do not require any [vector embeddings](https://docs.gitlab.com/development/ai_features/embeddings/) functionality of Elastic Search. So the MVC features will work on both ES and OpenSearch when On-Premise support is provided.

## Post MVC Scope

- Feature enabling for On-Premise instances . https://gitlab.com/gitlab-org/gitlab/-/issues/525484
- Support count usecases from ES. https://gitlab.com/gitlab-org/gitlab/-/issues/480378
- Reduce ES sync delay. https://gitlab.com/gitlab-org/gitlab/-/issues/515543#note_2342251240
- Sync to ES without GitLab Rails application. Ideas like using PG triggers and a seperate change table with its own sync service, external replication infra to capture change data or Siphone for ES. https://gitlab.com/gitlab-org/gitlab/-/issues/525131
