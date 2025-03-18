---
title: "Vulnerabilities Filtering with Elastic Search"
status: ongoing
creation-date: "2025-03-06"
authors: [ "@schmil.monderer", "@bala.kumar" ]
coach: [ "@theoretick" ]
approvers: [  ]
owning-stage: "~sec::security infrastructure"
participating-stages: []
toc_hide: true
---

{{< design-document-header >}}

## Summary

This document details how Elastic Search (ES) is leveraged to implement search and filtering capabilities for vulnerabilities within the Vulnerability Report and Security Dashboard. The document outlines the architecture for data flow from PostgreSQL tables into Elastic Search indices and provides technical specifications for constructing queries to effectively retrieve and present vulnerability information

### Project goals

- Improve scalability for containers (Groups/Projects) with large amounts of vulnerabilities
- Allow more complex filtering

### Project non-goals


### Main components

The main components are:

- **Data Ingestion** :
  - Backfill for migration to ES.
  - Continuous Updates
- **Querying**
  - Filtering with ES to retrieve PKs
  - Rendering of data from PostgreSQL with PKs retrieved from Filtering component

## Motivation
The implementation based on Elastic Search addresses the critical needs of security teams who require immediate access to vulnerability data regardless of scale. By transitioning from PostgreSQL's increasingly constrained performance to Elastic Search's optimized architecture, we enable security analysts to maintain rapid search speeds even as vulnerability databases grow to millions of records. This solution empowers teams to execute complex, multi-faceted filtering that identifies the most business-critical vulnerabilities quickly, allowing for more efficient prioritization of remediation efforts and ultimately strengthening the organization's overall security posture

## Framework Integration

The implemenation is based of the [Advanced Search Framework](https://docs.gitlab.com/development/advanced_search/) developed by the Global Search Team


## Infrastructure Diagram

TODO: Move the diagrams from the below link to Lucid.

https://gitlab.com/gitlab-org/gitlab/-/issues/514697#note_2311629764

## Migration
For the vulnrabilities we cannot use an existing elasticsearch index and will need to create a new index and backfill existing data
The Elasticsearch framework uses migration steps similar to rails migration to create indeces and backfilling data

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

2. Do we support Open search out of box.

  For the MVC features [OWASP 2021](https://gitlab.com/gitlab-org/gitlab/-/issues/440182) and [EPSS filtering](https://gitlab.com/gitlab-org/gitlab/-/issues/511286) we do not require any [vector embeddings](https://docs.gitlab.com/development/ai_features/embeddings/) functionality of Elastic Search. So the MVC features will work on both ES and OpenSearch when On-Premise support is provided.

## Post MVC Scope
- Feature enabling for On-Premise instances . https://gitlab.com/gitlab-org/gitlab/-/issues/525484
- Support count usecases from ES. https://gitlab.com/gitlab-org/gitlab/-/issues/480378
- Reduce ES sync delay. https://gitlab.com/gitlab-org/gitlab/-/issues/515543#note_2342251240
- Sync to ES without GitLab Rails application. Ideas like using PG triggers and a seperate change table with its own sync service, external replication infra to capture change data or Siphone for ES. https://gitlab.com/gitlab-org/gitlab/-/issues/525131
