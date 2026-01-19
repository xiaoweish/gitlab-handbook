---
title: "Labeling Strategy"
description: "Core labels for cost allocation and resource attribution in GCP"
---

## Overview

This page documents the core set of labels that the Cloud Cost Utilization team is implementing across GCP resources (to start with).
This is a subset of the [Infrastructure Labels and Tags](/handbook/company/infrastructure-standards/labels-tags/) standard.

This label forms the foundation of our cost allocation and resource attribution strategy:

- **`gl_service`** - Service Catalog Reference (most important one to establish ownership)

This label is being applied across GCP to start with, and we will expand this subset into a full label taxonomy that builds upon the existing [Infrastructure Labels and Tags standard](/handbook/company/infrastructure-standards/labels-tags/) as we go along.

### Why This Label?

This label provides the essential information needed for:

- **Cost allocation** - Understanding which services, products, and environments are driving costs
- **Resource attribution** - Identifying ownership and operational responsibility

The **`gl_service`** label provides direct ownership information by linking resources to entries in the [GitLab Service Catalog](https://gitlab.com/gitlab-com/runbooks/-/blob/master/services/service-catalog.yml). This establishes clear operational responsibility for cost allocation.

### How?

All of your services should have entries in the [GitLab Service Catalog](https://gitlab.com/gitlab-com/runbooks/blob/master/services/service-catalog.yml) and all of your resources should be in Terraform with the ability to label. Resources for a service should have the `gl_service` label that references the service catalog.

**Adding or updating services in the service catalog**

Need to add your service to the catalog, or update an existing entry? Check out the [service catalog documentation](https://gitlab.com/gitlab-com/runbooks/-/blob/master/services/README.md?ref_type=heads) for step-by-step instructions. Here is an [example MR](https://gitlab.com/gitlab-com/runbooks/-/merge_requests/9971/diffs#top)

**Adding the `gl_service` label to existing infrastructure via Terraform**

If you have existing infrastructure that needs the `gl_service` label, you can add it through a configuration update. Here is an [example MR](https://ops.gitlab.net/gitlab-com/gl-infra/config-mgmt/-/merge_requests/12985/diffs?commit_id=ea659632c3c3c66b80893faaec17e69a72cd8611).

## Service Catalog Reference (`gl_service`)

{{% alert color="warning" %}}
This label is the **most important** for cost allocation and ownership attribution.
{{% /alert %}}

```terraform
gl_service: 'ci-runners'
```

This label links resources to entries in the [GitLab service catalog](https://gitlab.com/gitlab-com/runbooks/-/blob/master/services/service-catalog.yml), establishing clear ownership and operational responsibility for cost allocation.

### Expected Values

Values must reference an entry in the GitLab service catalog. Example values include:

- `ci-runners` - GitLab Runner service
- `ci-jobs-api` - CI Jobs API service
- `frontend` - Frontend application service
- `patroni-ci` - Patroni cluster for CI

> Please consult the [service catalog](https://gitlab.com/gitlab-com/runbooks/-/blob/master/services/service-catalog.yml) for the complete list of valid service catalog entries. Consider [adding to the catalog](https://gitlab.com/gitlab-com/runbooks/-/blob/master/services/README.md?ref_type=heads) if a service is not represented yet.

## Related Documentation

For the complete infrastructure labels and tags standard, including additional labels and realm-specific requirements, see the [Infrastructure Labels and Tags](/handbook/company/infrastructure-standards/labels-tags/) handbook page.
