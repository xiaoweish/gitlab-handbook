---
title: "Labeling Strategy"
---

## Overview

The CCU team has developed the following labeling strategy for all of our cloud spend across GCP and AWS. This strategy leverages the GitLab Service Catalog to provide visibility into cloud costs, enable accurate cost allocation, and empower teams to make data-driven decisions about infrastructure spending.

## Label Definitions, Stakeholders & Example Values

| Label | Meaning | Stakeholders | Example Values |
|-------|---------|--------------|-----------------|
| `gl_product_category` | Maps resources to GitLab product capabilities and feature categories that the resource supports | FP&A Team, Product Management, Engineering Leadership | `runner_core`, `container_registry`, `gitaly`|
| `gl_service_catalog_entry` | Links resources to specific services in the GitLab service catalog for ownership and operational responsibility | Infrastructure, Service Owners| `ci-runners`, `ci-jobs-api`, `frontend`|
| `gl_resource_type` | Categorizes the type of cloud resource for cost allocation and infrastructure analysis | Infrastructure| `database`, `loadbalancer`, `storage` |
| `gl_env_type` | Identifies the environment where the resource is deployed | Infrastructure| `production`, `staging`, `development`, `sandbox` |

## Use Cases & Benefits

Some examples of what these data points enable for multiple teams at GitLab are:

- FP&A Team can use `gl_product_category` to generate monthly cost reports by product capability and feature category.
- Engineering Managers can use `gl_service_catalog_entry` to track costs for the services they own and identify cost anomalies.
- Infrastructure can use `gl_env_type` to identify production vs non-production spend ratios and make scaling decisions.
- Infrastructure can use `gl_resource_type` to break down costs by resource category and prioritize infrastructure optimization efforts.
