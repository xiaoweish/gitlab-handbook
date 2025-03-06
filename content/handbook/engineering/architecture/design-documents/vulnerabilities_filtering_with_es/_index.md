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

The main components of Siphon are:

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

## Backfill Migration

## Continous Update

## Schema Mapping

## Filtering/Searching

## Data Access


