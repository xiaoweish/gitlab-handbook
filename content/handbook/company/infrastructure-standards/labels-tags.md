---
title: "Infrastructure Labels and Tags"
description: "This handbook section defines the labeling strategy for cloud resources across AWS and GCP for all departments and groups at GitLab."
---

This handbook section defines the labeling strategy for cloud resources across AWS and GCP for all departments and groups at GitLab. This strategy leverages our service catalog and aligns with [FinOps Foundation Allocation capability guidelines](https://www.finops.org/framework/capabilities/allocation) to enable comprehensive cost allocation and resource management.

## Overview

We use the `gl_` prefix for all labels and tags. All keys use underscores (snake_case). All values should use hyphens (alpha-dash for slug'd values), however underscores are allowed.

## Global Labels and Tags

The following labels must be applied to all cloud resources to enable proper cost allocation, ownership tracking, and operational responsibility.

### Required Labels

| Label | Meaning | Stakeholders | Example Values | 
|-------|---------|--------------|----------------| 
| `gl_product_category` | Maps resources to GitLab product capabilities and feature categories that the resource supports | FP&A Team, Product Management, Engineering Leadership | `runner_core`, `container_registry`, `gitaly`| 
| `gl_service_catalog_entry` | Links resources to specific services in the GitLab service catalog for ownership and operational responsibility | Infrastructure, Service Owners | `ci-runners`, `ci-jobs-api`, `frontend`| 
| `gl_resource_type` | Categorizes the type of cloud resource for cost allocation and infrastructure analysis | Infrastructure | `database`, `loadbalancer`, `storage` | 
| `gl_env_type` | Identifies the environment where the resource is deployed | Infrastructure | `production`, `staging`, `development`, `sandbox` |

## Label Definitions and Usage

### gl_product_category

**Purpose:** Enables allocation of infrastructure costs to specific GitLab product capabilities and features, supporting product-level financial analysis and capacity planning.

**FinOps Foundation Reference:** This label supports the [Allocation Strategy](https://www.finops.org/framework/capabilities/allocation/#definition) by mapping costs to products and features, enabling product managers and engineering teams to understand the cost of cloud resources for which they are responsible.

**Usage Examples:**

```hcl
# Terraform example for a Runner resource (GCP)
resource "google_compute_instance" "runner" {
  name         = "runner-instance-001"
  machine_type = "n1-standard-4"
  
  labels = {
    gl_product_category      = "runner_core"
    gl_service_catalog_entry = "ci-runners"
    gl_resource_type         = "compute"
    gl_env_type              = "production"
  }
}
```

```hcl
# Terraform example for Container Registry (AWS)
resource "aws_s3_bucket" "container_registry" {
  bucket = "gitlab-container-registry-prod"
  
  tags = {
    gl_product_category      = "container_registry"
    gl_service_catalog_entry = "container-registry-storage"
    gl_resource_type         = "storage"
    gl_env_type              = "production"
  }
}
```

**Example Values (please consult the service catalog):**

- `runner_core` - CI Runner infrastructure
- `container_registry` - Container Registry services
- `gitaly` - Git repository storage and access
- `ci_pipeline` - CI/CD pipeline execution
- `monitoring` - Observability infrastructure
- `security_scanning` - Security scanning services

### gl_service_catalog_entry

**Purpose:** Links resources to entries in the [service catalog](https://gitlab.com/gitlab-com/runbooks/-/blob/master/services/service-catalog.yml), establishing clear ownership and operational responsibility for cost allocation and incident management.

**FinOps Foundation Reference:** Supports [organizational grouping and metadata strategy](https://www.finops.org/framework/capabilities/allocation/#definition) by connecting cloud resources to service ownership structures, enabling accurate showback and chargeback to responsible teams.

**Usage Examples:**

```hcl
# Terraform Kubernetes provider example
resource "kubernetes_service" "ci_jobs_api" {
  metadata {
    name = "ci-jobs-api"
    
    labels = {
      gl_product_category      = "ci_pipeline"
      gl_service_catalog_entry = "ci-jobs-api"
      gl_resource_type         = "application"
      gl_env_type              = "production"
    }
  }
  
  spec {
    selector = {
      app = "ci-jobs-api"
    }
    
    port {
      port        = 80
      target_port = 8080
    }
  }
}
```

```hcl
# Terraform AWS RDS example
resource "aws_db_instance" "gitaly_db" {
  identifier     = "gitaly-primary-db"
  engine         = "postgres"
  instance_class = "db.r5.xlarge"
  
  tags = {
    gl_product_category      = "gitaly"
    gl_service_catalog_entry = "gitaly-postgresql"
    gl_resource_type         = "database"
    gl_env_type              = "production"
  }
}
```

**Example Values (please consult the [service catalog](https://gitlab.com/gitlab-com/runbooks/-/blob/master/services/service-catalog.yml)):**

- `ci-runners` - GitLab Runner service
- `ci-jobs-api` - CI Jobs API service
- `frontend` - Frontend application service
- `gitaly-postgresql` - Gitaly database service
- `container-registry-storage` - Registry storage service
- `monitoring-prometheus` - Prometheus monitoring service

### gl_resource_type

**Purpose:** Categorizes cloud resources by their technical function to enable infrastructure analysis, cost optimization, and capacity planning across resource types.

**FinOps Foundation Reference:** Enables [allocation taxonomy](https://www.finops.org/framework/capabilities/allocation/#maturity_assessment) by categorizing resources for more granular cost allocation and analysis, supporting the "Walk" maturity level where "cost allocation can be done to an application or service level."

**Usage Examples:**

```hcl
# Terraform GCP Load Balancer example
resource "google_compute_global_forwarding_rule" "gitlab_lb" {
  name       = "gitlab-lb"
  target     = google_compute_target_http_proxy.default.id
  port_range = "80"
  
  labels = {
    gl_product_category      = "frontend"
    gl_service_catalog_entry = "frontend-lb"
    gl_resource_type         = "loadbalancer"
    gl_env_type              = "production"
  }
}
```

```hcl
# Terraform AWS S3 Storage example
resource "aws_s3_bucket" "artifact_storage" {
  bucket = "gitlab-ci-artifacts-prod"
  
  tags = {
    gl_product_category      = "ci_pipeline"
    gl_service_catalog_entry = "ci-artifacts"
    gl_resource_type         = "storage"
    gl_env_type              = "production"
  }
}
```

**Example Values (please consult the service catalog):**

- `database` - Relational or NoSQL databases
- `storage` - Object storage, block storage, file systems
- `compute` - VMs, containers, serverless functions
- `loadbalancer` - Load balancing infrastructure
- `network` - Networking components (VPCs, subnets, etc.)
- `cache` - Caching layers (Redis, Memcached)
- `queue` - Message queues and streaming services
- `application` - Application-level services

### gl_env_type

**Purpose:** Identifies the deployment environment to enable environment-based cost tracking, support proper resource isolation, and facilitate environment-specific optimization strategies.

**FinOps Foundation Reference:** Supports [hierarchical allocation](https://www.finops.org/framework/capabilities/allocation/#functional_activities) by enabling organizations to split costs by environment type, which is essential for understanding development costs versus production costs and for implementing appropriate shared cost strategies across environments.

**Usage Examples:**

```hcl
# Terraform development environment example (AWS)
resource "aws_instance" "dev_server" {
  ami           = "ami-12345678"
  instance_type = "t3.small"
  
  tags = {
    gl_product_category      = "ci_pipeline"
    gl_service_catalog_entry = "ci-test-environment"
    gl_resource_type         = "compute"
    gl_env_type              = "development"
  }
}
```

```hcl
# Terraform production environment example (GCP)
resource "google_sql_database_instance" "prod_db" {
  name             = "gitlab-prod-db"
  database_version = "POSTGRES_14"
  region           = "us-central1"
  
  settings {
    tier = "db-custom-4-16384"
  }
  
  labels = {
    gl_product_category      = "gitaly"
    gl_service_catalog_entry = "gitaly-postgresql"
    gl_resource_type         = "database"
    gl_env_type              = "production"
  }
}
```

**Common Values:**

- `production` - Production workloads
- `staging` - Pre-production testing environment
- `development` - Development and feature testing
- `sandbox` - Experimental or learning environments

## Compliance and Enforcement

### Tagging Compliance

According to the [FinOps Foundation maturity model](https://www.finops.org/framework/capabilities/allocation/#maturity_assessment), organizations should progress through stages of tagging compliance:

- **Crawl:** Basic tagging with some inconsistencies
- **Walk:** Consistent tagging in key areas
- **Run:** Universal and automated tagging compliance

GitLab aims to achieve "Run" level maturity where automation ensures consistent labeling across all resources.

### Policy Enforcement

GitLab will extend existing Open Policy Agent (OPA) policies to gradually enforce label compliance as coverage increases. This phased approach ensures:

- **Non-blocking validation initially:** Resources without proper labels trigger warnings but are not blocked
- **Progressive enforcement:** As teams achieve higher compliance rates, policies transition to blocking mode
- **Exemption process:** Critical resources can request temporary exemptions with documented justification
- **Continuous feedback:** Policy violations are reported to resource owners for remediation

The OPA policies will validate:

- Presence of all required labels
- Valid label values against approved lists
- Consistency across related resources
- Alignment with service catalog entries

### Automation

All infrastructure at GitLab is provisioned using Terraform as our authoritative Infrastructure as Code (IaC) tool. Label compliance is enforced through:

**Terraform Modules:**

- Shared Terraform modules include default labels for all resources
- Custom variables allow teams to override specific label values
- Module validation ensures all four required labels are present

**Example Terraform Module Usage:**

```hcl
module "gitlab_resource" {
  source = "gitlab.com/gitlab-com/terraform-modules/resource"
  
  product_category      = "runner_core"
  service_catalog_entry = "ci-runners"
  resource_type         = "compute"
  env_type              = "production"
  
  # Additional resource-specific configuration...
}
```

**CI/CD Pipeline Integration:**

- Terraform plans are validated in CI pipelines
- OPA policies check label presence and validity
- Merge requests with missing labels trigger automated comments
- Label validation runs before `terraform apply`

### Monitoring and Reporting

Teams should regularly monitor:

- **Label compliance rate:** Percentage of resources with all required labels
- **Unlabeled cost:** Total spend on resources without proper labels
- **Label accuracy:** Validation that label values match service catalog entries
- **Policy violation trends:** Tracking OPA policy violations over time

## Key Performance Indicators (KPIs)

To measure the success of our labeling strategy and track progress toward mature cost allocation practices, we monitor the following KPIs:

### Allocation Coverage

**Objective:** Achieve comprehensive cost allocation across all cloud resources

**KPI:** Percentage of total cloud spend with all four required labels (`gl_product_category`, `gl_service_catalog_entry`, `gl_resource_type`, `gl_env_type`)

**Targets:**

- **Crawl (Current):** 30% of cloud spend fully labeled
- **Walk (6 months):** 80% of cloud spend fully labeled
- **Run (12 months):** >90% of cloud spend fully labeled

**Measurement:** Monthly calculation from cloud billing data joined with resource metadata

---

### Uncategorized Cost Percentage

**Objective:** Minimize unallocated cloud costs that cannot be attributed to products or services

**KPI:** Percentage of cloud costs without valid `gl_product_category` or `gl_service_catalog_entry` labels

**Target:** < 5% of total monthly cloud spend

**Measurement:** Sum of costs for resources missing either label / total cloud spend

---

### Service Catalog Alignment

**Objective:** Ensure all labeled resources map to valid service catalog entries

**KPI:** Percentage of resources with `gl_service_catalog_entry` values that match active service catalog entries

**Target:** 100% of labeled resources

**Measurement:** Resources with validated service catalog entries / resources with `gl_service_catalog_entry` label

---

### Environment Cost Distribution

**Objective:** Track cost distribution across environments for capacity planning

**KPI:** Breakdown of spend by `gl_env_type` (production, staging, development, sandbox)

**Measurement:** Monthly spend by environment type / total cloud spend

---

### OPA Policy Violation Rate

**Objective:** Monitor and reduce labeling policy violations

**KPI:** Number of policy violations per 1,000 resource deployments

**Targets:**

- **Month 1-3:** < 100 violations per 1,000 deployments (warning mode)
- **Month 4-6:** < 50 violations per 1,000 deployments (warning mode)
- **Month 7+:** < 10 violations per 1,000 deployments (enforcement mode)

**Measurement:** OPA policy violation count / (total deployments / 1000)

## FinOps Alignment

This labeling strategy aligns with the FinOps Framework's [Allocation capability](https://www.finops.org/framework/capabilities/allocation/) to:

1. **Enable cost allocation** to products, services, and teams
2. **Support showback and chargeback** for financial accountability
3. **Facilitate shared cost allocation** by identifying resources that serve multiple teams
4. **Improve forecasting and budgeting** through detailed cost visibility
5. **Enable cost optimization** by identifying high-cost resource types and environments

## Related Documentation

- [FinOps Foundation: Cloud Cost Allocation Guide](https://www.finops.org/wg/cloud-cost-allocation/)
- [FinOps Foundation: Managing Shared Cloud Costs](https://www.finops.org/wg/identifying-shared-costs/)

## Deprecated Sections

### Department Realms

This section has been deprecated. 

### GitLab Department Group (`gl_dept_group`)

This section has been deprecated. 
