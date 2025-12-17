---
title: GitLab Production Labeling Strategy
status: proposed
creation-date: "2025-12-10"
authors: [ "@irotman" ]
coaches: [ "@tonyganga" ]
dris: [ "@irotman", "@tonyganga" ]
owning-stage: cloud_cost_utilization
participating-stages: ["production_engineering"]
toc_hide: true
---

<!-- Design Documents often contain forward-looking statements -->
<!-- vale gitlab.FutureTense = NO -->

<!-- This renders the design document header on the detail page, so don't remove it-->
{{< engineering/design-document-header >}}

## Summary

This document outlines a phased approach to implementing a comprehensive labeling strategy for the `gitlab-production` GCP project and other monolith projects. The strategy enables granular cost allocation and improved cost visibility across GitLab's infrastructure through four key labels: `gl_product_category`, `gl_service_catalog_entry`, `gl_resource_type`, and `gl_env_type`. The implementation is divided into four phases: labeling high-cost resources, establishing environment type governance, allocating shared infrastructure costs, and validating coverage.

## Motivation

The `gitlab-production` project represents approximately **50% of GitLab's total GCP costs**. Without proper labeling and cost allocation, we cannot:

- Understand which product features drive infrastructure costs
- Allocate costs accurately to teams and services
- Make informed decisions about resource optimization
- Track cost trends by product category or service
- Implement governance and cost controls

This labeling strategy addresses these challenges by providing the foundation for accurate cost allocation, enabling data-driven infrastructure decisions, and establishing governance controls to prevent unlabeled resources from being created.

### Goals

- Implement comprehensive labeling across `gitlab-production` GCP resources
- Enable granular cost allocation by product category and service
- Establish governance to enforce labeling on all new resources
- Create allocation models for shared infrastructure costs
- Achieve >90% label coverage on high-cost services
- Prevent creation of non-sandbox resources without required labels

### Non-Goals

- Retroactively optimizing existing resource configurations beyond labeling
- Migrating resources between projects as part of this initiative
- Implementing automated cost optimization based on labels (future work)
- Changing existing service architectures or deployment patterns

## Proposal

We propose a four-phase implementation approach:

1. **Phase 1: Label High Cost Resources** - Focus on Cloud Storage, Pub/Sub, and Compute Engine resources, establishing baseline labeling for the highest cost areas
2. **Phase 2: Establish Environment Type Governance** - Implement `gl_env_type` labeling and enforce it through OPA policies
3. **Phase 3: Allocate Shared Infrastructure Costs** - Build allocation models for Kubernetes, HAProxy, Postgres, and Redis shared resources as they represent 93% of the compute engine cost
4. **Phase 4: Coverage & Validation** - Validate labeling accuracy and refine allocation models

This phased approach allows us to deliver value incrementally while learning from each phase to inform the next.

## Design and implementation details

### Label Taxonomy

We've identified four key labels for cost allocation:

1. **`gl_product_category`** - What product capability this resource supports (e.g., `runner_core`, `container_registry`, `shared`)
2. **`gl_service_catalog_entry`** - The specific service from the service catalog (e.g., `ci-runners`, `patroni`, `frontend`)
3. **`gl_resource_type`** - The type of resource (e.g., `database`, `loadbalancer`, `storage`, `node`)
4. **`gl_env_type`** - The environment type (values: `production`, `staging`, `development`, `sandbox`)

The label `gl_product_category=shared` is important as some resources are shared at the macro level, and we will allocate the shared cost with the resource usage metrics give these a granular level labels.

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

**Implementation Steps:**

1. Audit existing Terraform modules for Cloud Storage and Pub/Sub
2. Update module definitions to include all required labels
3. Create mapping documentation between resources and product categories
4. Execute Terraform apply to backfill existing resources
5. Create label coverage dashboard in Grafana

**Deliverables:**

- Updated Terraform modules with required labels
- Backfill existing resources via Terraform
- Label coverage dashboard to track progress

**Success Criteria:**

- >90% coverage on Cloud Storage
- >90% coverage on Pub/Sub
- All new resources automatically labeled

### Phase 2: Establish Environment Type Governance

**Objective:** Implement `gl_env_type` labeling and use it as a foundation for governance on non-sandbox resources.

**Implementation:**

**Label all resources with `gl_env_type`**

- Values: `production`, `staging`, `development`, `sandbox`
- Apply to all resource types (Compute Engine, Storage, Pub/Sub, etc.)
- Can be a project level label, so all resources inside a project are labeled accordingly

**OPA Policy Updates:**
Update `https://gitlab.com/gitlab-com/gl-infra/config-mgmt/-/blob/main/policies/gitlab_labels.rego` to enforce:

1. All non-sandbox resources must have `gl_env_type` label
2. All non-sandbox resources must have `gl_product_category` label
3. All non-sandbox resources must have `gl_resource_type` label (where applicable, not needed on deployments)
4. All non-sandbox resources must have `gl_service_catalog_entry` label

**Deliverables:**

- All resources labeled with `gl_env_type`
- OPA policies enforcing labels on non-sandbox resources
- Updated handbook documentation
- Compliance dashboard

**Success Criteria:**

- 100% of resources have `gl_env_type` label
- OPA policies prevent creation of non-sandbox resources without required labels
- New resources automatically receive correct labels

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

Nodes already have a built-in label: `goog-k8s-cluster-name` which verifies it is a node for a cluster.

1. **Generic Node-level labeling:** Set `gl_product_category=shared`, `gl_resource_type=node`
2. **Pod-level labeling:** Add `gl_product_category` and `gl_service_catalog_entry` labels to deployments
3. **Specific Node-level labeling:** Add `gl_product_category` and `gl_service_catalog_entry` labels to the nodes
4. **Cost extraction:** Use GCP billing export to identify allocation in detailed billing
5. **Allocation:** Group costs by the labels

#### HAProxy (Load Balancers)

Currently HAProxy VMs are labeled with `gitlab_com_service=haproxy`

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

### Governance & Enforcement

#### Governance Flow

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

#### Terraform Modules

- Update all Terraform modules to include required labels by default
- Implement validation to prevent invalid label values

#### Monitoring & Alerts

- Create dashboards to track label coverage
- Alert on resources created without required labels
- Regular reports on compliance status

### References

- [GCP Cloud Tagging Best Practices](https://cloud.google.com/resource-manager/docs/best-practices-labels)
- [GitLab Service Catalog](https://gitlab.com/gitlab-com/runbooks/-/blob/master/services/service-catalog.yml)
- [GitLab Infrastructure Standards](../../../../company/infrastructure-standards/labels-tags.md)
- [OPA Policy Configuration](https://gitlab.com/gitlab-com/gl-infra/config-mgmt/-/blob/main/policies/gitlab_labels.rego)
- [FinOps Cloud Cost Allocation](https://www.finops.org/wg/cloud-cost-allocation/)

## Alternative Solutions

### Alternative 1: Project-based Separation

**Description:** Instead of using labels, separate resources into dedicated GCP projects by product category.

**Pros:**

- Native GCP billing separation
- Stronger isolation boundaries
- Simpler cost tracking per project

**Cons:**

- Massive migration effort for existing resources
- Increased operational complexity (multiple projects to manage)
- Shared resources still require allocation models
- Higher overhead for cross-project networking and permissions
- Does not solve the allocation problem for truly shared resources

**Why not chosen:** The migration cost and operational overhead outweigh the benefits, and it doesn't solve the fundamental shared resource allocation problem.

### Alternative 2: Service-based Cost Allocation Only

**Description:** Allocate costs only at the service level using `gl_service_catalog_entry` without product category mapping.

**Pros:**

- Simpler labeling taxonomy
- Faster initial implementation
- Aligns with existing service catalog

**Cons:**

- Does not provide product-level visibility needed for business decisions
- Cannot answer "what does feature X cost us?" questions
- Limits ability to track product category cost trends
- Less useful for product and engineering leadership

**Why not chosen:** Business stakeholders require product category visibility for strategic decisions, not just service-level costs.

### Alternative 3: Usage-based Allocation for Everything

**Description:** Skip labeling and allocate all costs based on usage metrics (API calls, storage usage, etc.).

**Pros:**

- More "accurate" allocation based on actual usage
- No labeling effort required
- Dynamic allocation adjusts automatically

**Cons:**

- Requires extensive instrumentation and metric collection
- Complex allocation logic for every resource type
- High maintenance burden
- Difficult to validate accuracy
- Cannot handle resources without clear usage metrics
- Significantly delays time to value

**Why not chosen:** The complexity and maintenance burden are too high, and many resources lack clear usage attribution. Labels provide immediate value with less complexity.
