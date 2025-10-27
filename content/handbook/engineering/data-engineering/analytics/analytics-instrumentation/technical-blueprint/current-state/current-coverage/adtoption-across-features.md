---
title: Adoption Across Features
description: "How good is the instrumentation coverage by stage, section and categories"
---

## Overview

This [Current Metrics](https://10az.online.tableau.com/#/site/gitlab/views/AnalyticsInstrumentationCoverage/CurrentMetrics?:iid=1) tab within the [Analytics Instrumentation Coverage](https://10az.online.tableau.com/#/site/gitlab/workbooks/2437638/views) dashboard provides an overview of the coverage of metrics across the GitLab product. This page presents an aggregated view of the data displayed in the [Metrics Dictionary](https://metrics.gitlab.com/). 

The catetories listed in the dashboard are described in the [product categories](https://handbook.gitlab.com/handbook/product/categories/) handbook page, and sourced from the [categories.json](https://about.gitlab.com/categories.json) file. The [categories lookup](https://handbook.gitlab.com/handbook/product/categories/lookup/) page provides a lookup table with the details around each product category.

Selecting the `Product Categories` dimension and the `Total Metric Count` metric gives a breakdown of the different metrics by each category.

## Observations

### Product category information is missing in more than half of the metrics, but we have ways to attribute them.

- Currently there are a total of 4522 metrics
- Out of these, 4010 metrics are active.
- The metrics are owned by 39 distinct groups, across 16 stages and 11 sections. 
- Out of the 4010 active metrics, 111 metrics do not have any section+stage+group information.
- Out of 4010 active metrics, 2134 metrics do not have any product category information. 
- Out of 2134 metrics without any product category information, only 5 metrics are missing the team information as well.
  - **This means that 2129 active metrics can be labelled with product category information with the help of the teams that own them.**
- It is not clear how many metrics each category is supposed to have either.
