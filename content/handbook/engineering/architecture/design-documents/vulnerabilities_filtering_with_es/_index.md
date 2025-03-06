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

This document describes the architecture of using Elastic Search (ES) for searching/filtering vulnerabilities used in Vulnerability Report and Security Dashboard. It describes how the data is ingested from PostgresQL table into Elastic Search Index and how to create queries to retrieve the information are implemented

### Project goals

- Improve scalability for containers (Groups/Projects) with large amounts of vulnerabilities
- Allow more complex filtering

### Project non-goals


### Main components

The main components of Siphon are:

- **Data Ingestion** :
  - Backfill for migration to ES.
  - Continuous Updates
- **Querying**
  - Filtering with ES to retrieve PKs
  - Rendering of data from PostgreSQL with PKs retrieved from Filtering component

## Motivation



## Alternative options

We have considered the following tools:



### Infrastructure Diagram


