---
title: "GitLab Production Labeling Strategy"
---

## Overview

This document outlines the phased approach to implementing a comprehensive labeling strategy for the `gitlab-production` GCP project and can be applied to other monolith projects. The goal is to enable granular cost allocation and improve cost visibility across GitLab's infrastructure.

## Why This Matters

The `gitlab-production` project represents approximately **50% of GitLab's total GCP costs**. Without proper labeling and cost allocation, we cannot:

- Understand which product features drive infrastructure costs
- Allocate costs accurately to teams and services
- Make informed decisions about resource optimization
- Track cost trends by product category or service
- Implement governance and cost controls

## Labels We're Using

We've identified four key labels for cost allocation:

1. **`gl_product_category`** - What product capability this resource supports (e.g., `runner_core`, `container_registry`, `shared`)
2. **`gl_service_catalog_entry`** - The specific service from the service catalog (e.g., `ci-runners`, `patroni`, `frontend`)
3. **`gl_resource_type`** - The type of resource (e.g., `database`, `loadbalancer`, `storage`, `node`)
4. **`gl_env_type`** - The environment type (values: `production`, `staging`, `development`, `sandbox` )

The label `gl_product_category=shared` is important as some resources are shared on the macro level, and we will allocate the shared cost with usage metrics or granular level labels (see Allocation Strategy)

## Phased Implementation Approach

### Phase 1: Label High Cost Resources

**Objective:** Establish baseline labeling for resources with high cost.

**Focus Areas:**

- **Cloud Storage** 
  - Most are Terraform-managed
  - Add all 4 labels to bucket resources
  - Identify which product category each bucket supports

- **Pub/Sub** 
  - Add all 4 labels to topics and subscriptions
  - Map to appropriate product categories

- **Compute Engine**
  - Label resources currently marked as `null` in `gl_product_category`
  - Assign appropriate service catalog entries

**Deliverables:**
- Updated Terraform modules with required labels
- Backfill existing resources via Terraform
- Label coverage dashboard showing progress

**Success Criteria:**
- >90% coverage on Cloud Storage
- >90% coverage on Pub/Sub
- All new resources automatically labeled

---

### Phase 2: Establish Environment Type Governance

**Objective:** Implement `gl_env_type` labeling and use it as a foundation for governance on non-sandbox resources.

**Implementation:**

**Label all resources with `gl_env_type`**
   - Values: `production`, `staging`, `development`, `sandbox` 
   - Apply to all resource types (Compute Engine, Storage, Pub/Sub, etc.)
   - Can be a project level label, so all resources inside a project are labeled accordingly.

**Deliverables:**
- All resources labeled with `gl_env_type`
- OPA policies enforcing labels on non-sandbox resources
- Updated handbook documentation
- Compliance dashboard

**Success Criteria:**
- 100% of resources have `gl_env_type` label
- OPA policies prevent creation of non-sandbox resources without required labels
- New resources automatically receive correct labels

---

### Phase 3: Allocate Shared Infrastructure Costs

**Objective:** Build allocation models for shared resources that cannot be directly attributed to a single product or service.

**Current Shared Spenders (Compute Engine, ~$1.6M monthly):**

| Resource | Current Status |
|----------|----------------|
| Kubernetes Cluster | Generic node pools, needs pod-level allocation |
| HAProxy | Shared load balancer infrastructure |
| Postgres | Shared database infrastructure |
| Redis | Shared cache infrastructure |

**Allocation Strategy:**

#### Kubernetes Clusters
Nodes already have a built in label: `goog-k8s-cluster-name` which verifies it is a node for a cluster.

1. **Generic Node-level labeling:** Set `gl_product_category=shared`, `gl_resource_type=node` 
   **Pod-level labeling:** Add `gl_product_category` and `gl_service_catalog_entry` labels to deployments
3. **Specific Node-level labeling** Add `gl_product_category` and `gl_service_catalog_entry` labels to the nodes.
3. **Cost extraction:** Use GCP billing export to identify allocation in detailed billing
4. **Allocation:** Group costs by the labels

#### HAProxy (Load Balancers)
Currently postgres VMs are labeled with `gitlab_com_service=haproxy`

- **Label:** `gl_product_category=shared`, `gl_service_catalog_entry=frontend`, `gl_resource_type=loadbalancer`
- **Allocation Model:** Traffic-based distribution or declare as Cost of Doing Business (CODB)

#### Postgres Infrastructure
Currently postgres VMs are labeled with `gitlab_com_service=postgres`

- **Label:** `gl_product_category=shared`, `gl_service_catalog_entry=patroni`, `gl_resource_type=database`
- **Allocation Model:** Table size-based distribution
- **Process:** Aggregate all costs for postgres infrastructure, then split by table size metrics

#### Redis Infrastructure
Currently redis VMs are labeled with `gitlab_com_service=redis`

- **Label:** `gl_product_category=shared`, `gl_service_catalog_entry=redis`, `gl_resource_type=cache`
- **Allocation Model:** Usage-based distribution or declare as CODB

**Deliverables:**
- Allocation models documented for each shared resource type
- Cost distribution logic implemented in BigQuery
- Validation against actual bills
- Allocation accuracy report

---

### Phase 4: Coverage & Validation

**Objective:** Validate labeling accuracy and refine allocation models based on real-world data.

**Activities:**

1. **Track label coverage metrics**
   - Monitor label coverage
   - Target: >90% coverage on high-cost services

2. **Validate allocated costs**
   - Compare allocated costs against actual GCP bills
   - Identify discrepancies and root causes

3. **Iterate on allocation models**
   - Gather feedback from stakeholders
   - Refine allocation methodologies
   - Document lessons learned

4. **Optimize resource organization**
   - Reduce wastage per `gl_product_category` or `gl_service_catalog_entry`

**Deliverables:**
- Coverage dashboard showing progress over time (Grafana)
- Refinement recommendations
- Updated allocation models based on feedback

---

## Governance & Enforcement

### Governance Flow

1. **Terraform/IaC Deployment**
   - Built-in validation
   - Enforces label requirements

2. **Policy Controller**
   - Additional validation layer
   - Prevents manual non-compliant resources

3. **Resource Created with Labels**

4. **Cloud Asset Inventory Monitoring**
   - Compliance reporting
   - Alert on violations

5. **Billing Export with Labels**
   - Cost allocation by labels

### OPA Policies

Update `https://gitlab.com/gitlab-com/gl-infra/config-mgmt/-/blob/main/policies/gitlab_labels.rego` to enforce:

1. All non-sandbox resources must have `gl_env_type` label
2. All non-sandbox resources must have `gl_product_category` label
3. All non-sandbox resources must have `gl_resource_type` label (where applicable, not needed on deployment)
4. All non-sandbox resources must have `gl_service_catalog_entry` label

### Terraform Modules

- Update all Terraform modules to include required labels by default
- Implement validation to prevent invalid label values

### Monitoring & Alerts

- Create dashboards to track label coverage
- Alert on resources created without required labels
- Regular reports on compliance status

## References

- [GCP Cloud Tagging Best Practices](https://cloud.google.com/resource-manager/docs/best-practices-labels)
- [GitLab Service Catalog](https://gitlab.com/gitlab-com/runbooks/-/blob/master/services/service-catalog.yml)
- [GitLab Infrastructure Standards](https://handbook.gitlab.com/handbook/company/infrastructure-standards/labels-tags/)
- [OPA Policy Configuration](https://gitlab.com/gitlab-com/gl-infra/config-mgmt/-/blob/main/policies/gitlab_labels.rego)
- [FinOps Cloud Cost Allocation](https://www.finops.org/wg/cloud-cost-allocation/)
