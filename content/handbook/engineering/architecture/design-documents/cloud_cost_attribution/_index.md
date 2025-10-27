---
title: Cloud Cost Attribution
status: proposed
creation-date: "2025-10-27"
authors: [ "@abrandl" ]
coach: [ "" ]
approvers: [ "@lmcandrew", "@tonyganga", "@irotman" ]
owning-stage: "production_engineering"
participating-stages: []
---

<!-- Design Documents often contain forward-looking statements -->
<!-- vale gitlab.FutureTense = NO -->

<!-- This renders the design document header on the detail page, so don't remove it-->
{{< engineering/design-document-header >}}

## Cloud Cost Attribution to Stage Groups

## Summary

This blueprint defines the architecture and implementation for attributing GitLab's cloud infrastructure costs (GCP and AWS) within GitLab's organizational hierarchy. The system combines cloud billing data with resource labels, operational metrics, and ownership metadata to enable accurate cost allocation.

**Attribution Granularity**: We attribute costs at the most detailed level possible in the organizational hierarchy:

- **Stage Group** (ideal): Most granular level, enables direct team accountability
- **Stage** (fallback): When stage group attribution isn't possible
- **Section** (fallback): When only section-level attribution is possible

By establishing clear cost visibility, we enable teams to take ownership of cost optimization and support executive directives to reduce cost by X% with actionable data.

The attribution engine will be built using SQLMesh and BigQuery, owned end-to-end by the Cloud Cost Utilization team, and will provide daily cost attribution. **The approach is iterative**: we will start with a first iteration focused on database storage cost attribution, then progressively expand coverage to other resource types and attribution models.

## Motivation

### Problem Statement

GitLab's cloud infrastructure costs are growing with the business, but today there is **no systematic way to attribute costs to the stage groups responsible for them**. This creates several critical challenges:

1. **No Accountability**: When leadership asks to "cut costs by 10%," stage groups cannot act because they don't know which costs are theirs
2. **Invisible Waste**: Teams cannot identify optimization opportunities in infrastructure they don't know they're using
3. **Inefficient Prioritization**: The Cloud Cost Utilization team cannot focus optimization efforts without knowing which stage groups drive the most cost
4. **FP&A Blind Spots**: Financial planning lacks granular visibility into cost drivers, making forecasting and budgeting difficult
5. **Distributed Ownership Without Data**: Stage groups own features that incur infrastructure costs, but have no visibility into the financial impact

The core technical challenge is bridging the gap between:

- **Cloud billing data** (line items per resource, with labels/tags)
- **Stage group ownership** (defined in stages.yml, feature ownership in code)

Resources are spread across multiple GCP projects and AWS accounts, with inconsistent and unenforced labeling. Some costs (like multi-tenant databases or shared networking) require proportional allocation using operational metrics, not just direct label mapping.

### Goals

1. **Enable Cost Transparency**: Provide daily visibility into cloud costs at the most detailed organizational level possible (stage group preferred, with fallback to stage or section)
2. **Support Cost Optimization**: Give teams the data they need to identify and act on optimization opportunities at their organizational level
3. **Iterative Coverage Expansion**: Start with database storage attribution (first iteration), then progressively expand to other resource types. Long-term aspiration is 80%+ attribution coverage
4. **Team Autonomy**: Build a system owned end-to-end by the Cloud Cost Utilization team, enabling rapid iteration without dependencies
5. **Scalable Attribution**: Design extensible attribution models that handle direct labeling, proportional allocation, hierarchical fallback, and future patterns
6. **Foundation for Maturity**: Establish the data foundation required for forecasting, budgeting, and wastage monitoring (per FinOps Maturity Model)

### Non-Goals

1. **Real-time Attribution**: Daily batch processing is sufficient; sub-hour latency not required initially
2. **Chargeback System**: This provides visibility and accountability, not a billing/invoicing system
3. **Dashboard Maintenance**: Cloud Cost Utilization provides reference dashboards; stage groups own customization if needed (per team handbook)
4. **Complete Attribution in First Iteration**: We will start with database storage as a concrete first example, then expand iteratively. 100% attribution is a long-term aspiration
5. **Cost Optimization Automation**: This blueprint focuses on attribution; automated optimization (rightsizing, cleanup) is separate work

## Proposal

### Architecture Overview

The cost attribution system consists of five primary layers:

```mermaid
graph TB
    subgraph DSL["Data Sources Layer"]
        GCP["GCP Billing<br/>(BigQuery)"]
        AWS["AWS Billing<br/>(S3→BQ)"]
        PROM["Prometheus/Mimir<br/>(metrics)"]
        META["GitLab Metadata<br/>www-gitlab-com: stages.yml<br/>gitlab: db/docs/*.yml"]
    end

    subgraph ING["Ingestion & Normalization<br/>(SQLMesh Models)"]
        NORM["• Normalize GCP and AWS billing formats<br/>• Import Prometheus metrics (table sizes, resource usage)<br/>• Load GitLab metadata (stages.yml, db/docs/*.yml)<br/>• Daily batch processing"]
    end

    subgraph AE["Attribution Engine<br/>(SQLMesh Models + BigQuery)"]
        REG["Attribution Model Registry:<br/>1. Direct Label Attribution (service, env)<br/>2. Proportional - Database Storage (table sizes)<br/>3. Proportional - GKE (namespace usage)<br/>4. Proportional - Network (egress by service)<br/>5. Unattributed (flagged for review)"]
    end

    subgraph ACD["Attributed Cost Data<br/>(BigQuery)"]
        DATA["• Normalized dimension model (FOCUS-compatible)<br/>• Daily granularity, stage group level<br/>• Attribution method and confidence tracking<br/>• Historical data retained for trending"]
    end

    subgraph CL["Consumption Layer"]
        BQ_SQL["BigQuery: Direct SQL access"]
        GRAF["Grafana: Reference dashboards"]
        SF["Snowflake: Optional export"]
        API["APIs: Future programmatic access"]
    end

    DSL --> ING
    ING --> AE
    AE --> ACD
    ACD --> CL

    style DSL fill:#e1f5ff
    style ING fill:#fff4e1
    style AE fill:#ffe1f5
    style ACD fill:#e8f5e9
    style CL fill:#f5e8ff
```

### Data Sources

#### 1. Cloud Billing Data

**GCP Billing Export (BigQuery)**

- **Location**: GCP billing export to BigQuery dataset
- **Granularity**: Line item per resource, hourly
- **Key Fields**:

  - `billing_account_id`, `project.id`, `project.name`
  - `service.description` (e.g., "Compute Engine", "Cloud Storage")
  - `sku.description` (specific resource type)
  - `usage_start_time`, `usage_end_time`
  - `cost`, `currency`
  - `labels.key`, `labels.value` (user-defined resource labels)
  - `resource.name`, `resource.global_name`
- **Volume**: ~Millions of line items per day
- **Challenges**: Label inconsistency, shared project structures

**AWS Billing (Cost and Usage Report)**

- **Location**: S3 export → imported to BigQuery
- **Granularity**: Line item per resource, hourly
- **Key Fields**:

  - `line_item/usage_account_id`, `line_item/product_code`
  - `line_item/resource_id`, `line_item/usage_type`
  - `line_item/usage_start_date`, `line_item/usage_end_date`
  - `line_item/blended_cost`, `line_item/unblended_cost`
  - `resource_tags/user:*` (user-defined tags)
- **Volume**: ~Millions of line items per day
- **Challenges**: Different schema than GCP, tag format differences

#### 2. Operational Metrics (Prometheus/Mimir)

**Database Table Sizes**

- **Source**: Prometheus metrics exported from PostgreSQL
- **Metric Example**: `pg_stat_user_tables_n_tup_ins{table="ci_builds"}` or custom table size metrics
- **Granularity**: Daily rollup sufficient
- **Usage**: Proportional allocation of database storage costs based on table size contribution
- **Access Pattern**: Query Mimir/Prometheus via API, import results to BigQuery

**GKE Resource Usage** (Future)

- **Source**: Kubernetes metrics (CPU, memory by namespace/pod)
- **Usage**: Allocate shared cluster costs proportionally
- **Granularity**: Hourly aggregates

**Network Egress** (Future)

- **Source**: Network flow logs, load balancer metrics
- **Usage**: Allocate shared networking costs by service traffic

#### 3. GitLab Metadata

**stages.yml - Stage Group Definitions**

- **Location**: `https://gitlab.com/gitlab-com/www-gitlab-com/blob/master/data/stages.yml`
- **Structure**:

  ```yaml
  - name: verify
    groups:
      - name: runner
        label: group::runner
  ```

- **Usage**: Canonical source of stage group names and labels

**db/docs/*.yml - Database Table Ownership**

- **Location**: `https://gitlab.com/gitlab-org/gitlab/-/tree/master/db/docs`
- **Structure**:

  ```yaml
  table_name: ci_builds
  feature_categories:
    - continuous_integration
  gitlab_schema: gitlab_ci
  ```

- **Mapping**: Feature category → stage group (via features.yml or similar mapping)
- **Usage**: Attribute database table storage to stage groups
- **Coverage**: All tables documented

**features.yml - Feature Ownership**

- **Location**: `https://gitlab.com/gitlab-com/www-gitlab-com/blob/master/data/features.yml`
- **Usage**: Map features to stage groups for additional context

### Attribution Models

The attribution engine supports multiple attribution methods, applied in priority order:

#### Model 1: Direct Label Attribution

**Description**: Resources with explicit labels indicating their purpose/owner

**Labels Used**:

- `service`: Resource category (e.g., `postgresql`, `gitaly`, `redis`)
- `env`: Environment (`gprd` for production, `gstg` for staging)

**Example**:

```yaml
GCP Persistent Disk:
  labels:
    service: postgresql
    env: gprd
  cost: $500/day

Attribution:
  → Direct match to PostgreSQL service
  → Requires secondary attribution (see Model 2) to allocate to stage groups
```

**Coverage**: Depends on labeling maturity; initially low, improves over time

**Confidence**: HIGH (direct mapping)

**Note**: `stage_group` label is NOT directly applied to resources. Stage group attribution requires secondary models (proportional allocation).

#### Model 2: Proportional Attribution - Database Storage (Primary Example)

**Description**: Database storage costs allocated by table size contribution

**Data Sources**:

1. Cloud billing: PostgreSQL storage costs (disks, snapshots, backups) with `service=postgresql` label
2. Prometheus metrics: Daily table sizes (`pg_table_size` or similar)
3. db/docs/*.yml: Table to stage group mapping

**Attribution Algorithm**:

```text
For each day:
  1. Total PostgreSQL storage cost = SUM(billing items WHERE service=postgresql AND resource_type=storage)

  2. Total database size = SUM(table_size for all tables)

  3. For each stage group:
     - Stage group's tables = tables WHERE db/docs maps to stage_group
     - Stage group's total size = SUM(table_size for stage group's tables)
     - Allocation ratio = (stage group's total size) / (total database size)
     - Attributed cost = Total PostgreSQL storage cost × Allocation ratio

  4. Unattributed cost = costs for tables with no stage group mapping
```

**Example Calculation**:

```text
Day: 2025-10-27
Total PostgreSQL storage cost: $10,000

Table sizes (from Prometheus):
- ci_builds (stage_group: verify): 500 GB
- merge_requests (stage_group: code_review): 300 GB
- issues (stage_group: plan): 200 GB
- unmapped_table (no stage_group): 100 GB
Total DB size: 1,100 GB

Attribution:
- verify: $10,000 × (500/1100) = $4,545
- code_review: $10,000 × (300/1100) = $2,727
- plan: $10,000 × (200/1100) = $1,818
- unattributed: $10,000 × (100/1100) = $909 (flagged for review)

Attribution method: "proportional_table_size"
Confidence: MEDIUM (depends on metric accuracy)
```

**Scope**:

- Includes persistent disks, snapshots, and backups labeled as `service=postgresql`
- Excludes compute costs (future enhancement)

**Edge Cases**:

- **Missing table size data**: Exclude table from allocation for that period (don't guess)
- **Tables with no stage_group**: Flagged as "unattributed" to create visibility and pressure to document
- **Shared/system tables**: Can be labeled with special `stage_group=shared-platform` in db/docs

#### Model 3: Proportional Attribution - GKE Clusters (Future)

**Description**: Shared Kubernetes cluster costs allocated by namespace resource usage

**Data Sources**:

1. Cloud billing: GKE cluster costs with `service=gke` label
2. Kubernetes metrics: CPU/memory usage by namespace
3. Namespace labels: `stage_group` or service mapping

**Attribution Algorithm**:

```text
For each day:
  1. Total GKE cost = SUM(billing items WHERE service=gke)

  2. Total cluster usage = SUM(cpu_hours + memory_gb_hours across all namespaces)

  3. For each namespace:
     - Namespace usage = cpu_hours + memory_gb_hours
     - Allocation ratio = (namespace usage) / (total cluster usage)
     - Attributed cost = Total GKE cost × Allocation ratio
     - Stage group = lookup(namespace → stage_group)
```

**Confidence**: MEDIUM (requires namespace-to-stage-group mapping)

#### Model 4: Proportional Attribution - Network Egress (Future)

**Description**: Shared networking costs allocated by service egress traffic

**Data Sources**:

1. Cloud billing: Network egress costs
2. Network flow logs: Egress bytes by source service/resource
3. Service-to-stage-group mapping

**Confidence**: MEDIUM-LOW (requires detailed traffic attribution)

#### Model 5: Unattributed Costs

**Description**: Costs that cannot be attributed with available data

**Handling**:

- Tracked as separate line item: `stage_group=unattributed`
- Reported with reason codes: `missing_label`, `no_owner_mapping`, `shared_platform`
- Creates visibility and pressure to improve labeling/documentation
- Goal: Reduce to <20% of total spend over time

**Reporting**:

- Weekly reports of top unattributed costs
- Issues created automatically for high-value unattributed resources
- Dashboard showing unattributed cost trends

### Attribution Granularity & Organizational Hierarchy

While **stage group** is the ideal attribution granularity (enabling direct team accountability), it may not always be possible to attribute costs at this level. In such cases, we follow GitLab's organizational hierarchy and attribute at the most detailed level possible:

**Organizational Hierarchy** (from most to least granular):

```text
Section → Stage → Stage Group
```

**Attribution Fallback Logic**:

1. **Stage Group (Preferred)**: When we can definitively map costs to a specific stage group
   - Example: Database table `ci_builds` mapped to stage group `verify` via db/docs/*.yml
   - **Granularity Level**: `stage_group`

2. **Stage (Fallback)**: When we can only determine the stage, not the specific stage group
   - Example: Shared infrastructure used by multiple stage groups within a stage
   - Cost is allocated to the stage, and stage groups can see their parent stage's costs
   - **Granularity Level**: `stage`

3. **Section (Fallback)**: When we can only determine the section
   - Example: Cross-stage infrastructure like networking or platform services
   - Cost is allocated to the section level
   - **Granularity Level**: `section`

4. **Unattributed (Last Resort)**: When organizational attribution isn't possible
   - Tracked separately to create visibility and drive improvement
   - **Granularity Level**: `unattributed`

**Implementation in Attribution Models**:

For the database storage example (Model 2), the fallback works as follows:

```yaml
# Stage group level (preferred)
ci_builds:
  feature_categories: [continuous_integration]
  stage_group: verify         # ← Stage group attribution
  stage: verify               # Parent stage
  section: ops                # Parent section

# Stage level fallback example
shared_audit_table:
  feature_categories: [multiple]
  stage_group: null           # Cannot determine specific stage group
  stage: data_stores          # ← Fallback to stage attribution
  section: enablement         # Parent section

# Section level fallback example
platform_cache_table:
  feature_categories: [infrastructure]
  stage_group: null
  stage: null
  section: ops                # ← Fallback to section attribution
```

**Output Data Tracks Granularity**:

The attributed cost data includes a `granularity_level` field to indicate at which organizational level the cost was attributed:

```sql
SELECT
  usage_date,
  section,
  stage,
  stage_group,
  granularity_level,  -- 'stage_group', 'stage', 'section', or 'unattributed'
  attributed_cost_usd
FROM cost_attribution.fct_attributed_costs
WHERE usage_date = '2025-10-27';
```

This approach ensures:

- **Maximum visibility**: Costs are attributed at the most detailed level possible
- **Flexibility**: System accommodates varying levels of ownership metadata
- **Transparency**: Users can see at which level attribution occurred
- **Improvement pressure**: Lower granularity attribution creates incentive to document ownership more precisely

### Technical Design

#### Why SQLMesh over dbt?

**1. Team Autonomy (Primary Driver)**

The Cloud Cost Utilization team requires **end-to-end ownership** of the cost attribution pipeline to execute efficiently. Currently, dbt models are owned by the central Data team in a separate department, creating dependencies that slow iteration:

- Changes require coordination with Data team roadmap
- Cost attribution logic competes with other Data team priorities
- Different approval processes and timelines
- Limited ability to rapidly prototype and refine attribution models

**With SQLMesh and BigQuery**, the Cloud Cost Utilization team owns the full stack:

- Self-service pipeline development and deployment
- Rapid iteration on attribution models without cross-team dependencies
- Direct control over processing schedules and optimization
- Faster response to stakeholder needs and edge cases

**Trade-off**: We accept potential duplication with Data team tooling in exchange for velocity and autonomy. The Data team can optionally consume our output data into Snowflake if needed.

**2. Superior Iterative Development**

SQLMesh provides critical capabilities for refining attribution logic:

- **Virtual Data Environments**: Test model changes against production data without impacting live tables
- **Efficient Development Environment Management**: Each engineer can work in isolated environments with their own model versions, test data subsets, and schema changes without conflicts. This enables parallel development and safe experimentation with attribution logic
- **Incremental Model Evolution**: Modify logic and backfill historical data efficiently
- **Column-level Lineage**: Understand exactly how attribution calculations flow through models
- **Built-in Testing Framework**: Validate attribution logic with data quality tests
- **Plan Preview**: See exactly what SQLMesh will do before applying changes

These features are essential for attribution work, where we expect to:

- Iteratively refine allocation algorithms as we learn
- Multiple team members working on different attribution models simultaneously
- Add new attribution models (GKE, network, etc.)
- Backfill historical data as labeling improves
- Debug and validate complex proportional allocation logic

#### Architecture: SQLMesh + BigQuery + (Optional) Airflow

**Data Processing Stack**:

```mermaid
graph TB
    subgraph ORCH["Orchestration Layer<br/>(Future: Cloud Composer)"]
        SCHED["• Schedule SQLMesh runs (daily)<br/>• Trigger metric imports from Prometheus<br/>• Monitor pipeline health and alerting<br/>• Coordinate multi-step workflows"]
    end

    subgraph SQLM["SQLMesh Engine"]
        ENGINE["• Define models in SQL with Jinja templating<br/>• Manage dependencies between models (DAG)<br/>• Execute transformations in BigQuery (push-down)<br/>• Handle incremental processing and backfills<br/>• Version control for model schemas"]
    end

    subgraph BQ["Google BigQuery"]
        STORAGE["• Raw billing data (GCP native, AWS imported)<br/>• Intermediate models (normalized, enriched)<br/>• Final attributed cost tables<br/>• All processing happens in-database (no data movement)"]
    end

    ORCH --> SQLM
    SQLM --> BQ

    style ORCH fill:#e1f5ff
    style SQLM fill:#fff4e1
    style BQ fill:#e8f5e9
```

**Why BigQuery?**

- GCP billing data lands natively in BigQuery (no export needed)
- Excellent performance for large-scale aggregations
- Cost-effective storage and compute separation
- Integrates seamlessly with Grafana for visualization
- Can remain within GCP security boundary

**Cloud Composer (Managed Airflow) vs. Dataflow**

| Aspect | Cloud Composer (Airflow) | Dataflow |
|--------|-------------------------|----------|
| **Purpose** | Workflow orchestration | Data processing engine |
| **Use Case** | Schedule and coordinate multi-step pipelines | Execute parallel data transformations |
| **For Attribution** | Trigger SQLMesh, import metrics, monitor | Not needed (SQLMesh executes in BigQuery) |
| **When to Use** | When pipeline grows complex (multiple dependencies) | When need stream processing or non-SQL transforms |
| **Cost** | ~$300-500/mo for always-on instance | Pay per job (serverless) |

**Recommendation**:

- **Initial Approach**: GitLab CI scheduled pipelines to trigger SQLMesh runs daily
  - Leverage existing GitLab infrastructure
  - Simple, no additional orchestration infrastructure needed
  - CI configuration provides scheduling, monitoring, and basic retry logic
- **Future Enhancement**: Add Cloud Composer when we need:

  - Complex multi-step dependencies (e.g., wait for Prometheus export before running attribution)
  - Advanced monitoring and alerting beyond CI capabilities
  - Multi-cloud orchestration (GCP + AWS coordination)
  - SLA tracking and sophisticated retry logic

**Reference Implementation**: The Observability team's [SLA analytics project](https://gitlab.com/gitlab-com/gl-infra/data/sla-analytics-pipeline) uses this same pattern (SQLMesh + BigQuery), providing a proven blueprint we can follow and a project we can fork off of.

#### SQLMesh Model Structure

```text
models/
├── raw/
│   ├── gcp_billing.sql              # GCP billing export (external table)
│   ├── aws_billing.sql              # AWS CUR imported to BigQuery
│   ├── prometheus_table_sizes.sql  # Daily import from Mimir API
│   └── gitlab_metadata.sql         # stages.yml, db/docs parsed and loaded
│
├── staging/
│   ├── stg_billing_normalized.sql  # Unified GCP + AWS schema
│   ├── stg_labels_parsed.sql       # Extract and normalize labels/tags
│   ├── stg_table_ownership.sql     # Table → stage group mapping
│   └── stg_resource_catalog.sql    # All resources with enriched metadata
│
├── intermediate/
│   ├── int_postgresql_storage.sql  # PostgreSQL storage costs by resource
│   ├── int_table_sizes.sql         # Table sizes with stage group mapping
│   └── int_allocation_ratios.sql   # Pre-calculated allocation percentages
│
└── marts/
    ├── fct_attributed_costs.sql    # Final fact table (star schema)
    ├── dim_stage_groups.sql        # Stage group dimension
    ├── dim_services.sql            # Service dimension
    └── dim_attribution_methods.sql # Attribution method dimension
```

**Example Model - Proportional Database Storage Attribution**:

```sql
-- models/marts/fct_attributed_costs.sql (simplified)

MODEL (
  name cost_attribution.fct_attributed_costs,
  kind INCREMENTAL_BY_TIME_RANGE (
    time_column usage_date
  ),
  grain (usage_date, stage_group_id, service_id, attribution_method_id)
);

WITH postgresql_storage AS (
  SELECT
    DATE(usage_start_time) AS usage_date,
    SUM(cost) AS total_storage_cost
  FROM {{ ref('stg_billing_normalized') }}
  WHERE service = 'postgresql'
    AND resource_type IN ('disk', 'snapshot', 'backup')
    AND labels.env = 'gprd'
  GROUP BY 1
),

table_sizes AS (
  SELECT
    date AS usage_date,
    stage_group_id,
    SUM(table_size_gb) AS stage_group_size_gb
  FROM {{ ref('int_table_sizes') }}
  WHERE table_mapped = TRUE  -- Has stage group mapping
  GROUP BY 1, 2
),

total_sizes AS (
  SELECT
    usage_date,
    SUM(stage_group_size_gb) AS total_db_size_gb
  FROM table_sizes
  GROUP BY 1
)

SELECT
  ts.usage_date,
  ts.stage_group_id,
  sg.stage_group_name,
  'postgresql' AS service,
  'proportional_table_size' AS attribution_method,

  -- Attribution calculation
  ps.total_storage_cost * (ts.stage_group_size_gb / tss.total_db_size_gb) AS attributed_cost_usd,

  -- Metadata for transparency
  ts.stage_group_size_gb,
  tss.total_db_size_gb,
  (ts.stage_group_size_gb / tss.total_db_size_gb) AS allocation_ratio,
  'MEDIUM' AS confidence_level

FROM table_sizes ts
JOIN total_sizes tss USING (usage_date)
JOIN postgresql_storage ps USING (usage_date)
JOIN {{ ref('dim_stage_groups') }} sg USING (stage_group_id)
WHERE @start_date <= ts.usage_date AND ts.usage_date < @end_date;
```

### Label Strategy & Enforcement

#### Required Labels

All infrastructure resources MUST have the following labels:

| Label Key | Description | Valid Values | Example |
|-----------|-------------|--------------|---------|
| `service` | Resource category/service | `postgresql`, `redis`, `gitaly`, `gke`, `runners`, etc. | `service=postgresql` |
| `env` | Environment | `gprd` (prod), `gstg` (staging), `gdev` (dev) | `env=gprd` |

**Rationale**:

- **No `stage_group` label on resources**: Stage groups are determined via secondary attribution (proportional models), not direct resource labeling. This is because:
  - Many resources are multi-tenant (one database, many stage groups)
  - Stage group ownership is fluid (features move between teams)
  - Resource labels should describe WHAT the resource is, not WHO uses it

#### Label Enforcement

**Terraform Linting via common-ci-tasks**

All infrastructure is managed via Terraform. Label enforcement happens at CI time:

```text
common-ci-tasks/
└── terraform/
    └── lint/
        └── check_required_labels.sh
```

**Linting Rules**:

1. All GCP resources must have `service` and `env` labels
2. All AWS resources must have corresponding `Service` and `Environment` tags
3. Label values must match allowed list (defined in central config)
4. CI pipeline fails if labels are missing or invalid

**Example Terraform**:

```hcl
resource "google_compute_disk" "postgresql_data" {
  name = "postgresql-data-01"
  type = "pd-ssd"
  zone = "us-central1-a"
  size = 1000

  labels = {
    service = "postgresql"
    env     = "gprd"
  }
}
```

#### Migration Strategy for Existing Unlabeled Resources

**Challenge**: Large number of existing resources without required labels

**Approach**:

1. **Discovery Phase**:

   - Audit all resources, identify unlabeled count
   - Prioritize by cost (label highest-spend resources first)
   - Auto-generate labeling issues in GitLab

2. **Grace Period**:

   - CI warnings for missing labels (does not fail build)
   - Regular reports to DRIs showing unlabeled resources
   - Unattributed costs in dashboards create pressure to fix

3. **Enforcement**:

   - CI fails for missing labels on NEW resources
   - Existing unlabeled resources allowed (but flagged)
   - Gradual migration as resources are touched

**Visibility Strategy**:

- Unlabeled resources show up as `stage_group=unattributed` in cost reports
- % unattributed tracked as KPI
- Regular reports: "Top unattributed costs" to drive remediation

### Output Data Schema

#### FOCUS vs. Star Schema

**FOCUS (FinOps Open Cost and Usage Specification)**

FOCUS is an open standard for cloud cost and usage data, developed by the FinOps Foundation. It defines a common schema that normalizes cost data across cloud providers.

**Key Characteristics**:

- **Provider-agnostic**: Unified schema for GCP, AWS, Azure
- **Flat, denormalized structure**: All dimensions in one table (optimized for analytics)
- **Extensive metadata**: Standardized columns for billing period, charge type, pricing model, etc.
- **Column-level specifications**: Precise definitions for cost calculations, amortization, etc.

**Example FOCUS Schema**:

```text
BillingPeriodStart, BillingPeriodEnd, ProviderName, ServiceName,
ResourceId, ResourceName, Region, BilledCost, EffectiveCost, Tags, ...
```

**Pros**:

- Industry standard (easier to integrate with tools)
- Well-documented specifications
- Future-proof as standard evolves
- Potential to contribute back to community

**Cons**:

- Wider schema (more columns, some unused)
- Less flexible for custom dimensions (like attribution method)
- Denormalized (may incur higher storage costs)

**Star Schema (Dimensional Modeling)**

Traditional data warehouse design with fact table(s) and dimension tables.

**Structure**:

```text
Fact Table: fct_attributed_costs
- cost_id (PK)
- usage_date
- stage_group_id (FK) → dim_stage_groups (nullable for stage/section-level attribution)
- stage_id (FK) → dim_stages (nullable for section-level attribution)
- section_id (FK) → dim_sections
- service_id (FK) → dim_services
- attribution_method_id (FK) → dim_attribution_methods
- cloud_provider_id (FK) → dim_cloud_providers
- attributed_cost_usd
- allocation_ratio
- confidence_level
- granularity_level (enum: 'stage_group', 'stage', 'section', 'unattributed')

Dimensions:
- dim_stage_groups (stage_group_id, name, label, stage_id, section_id, dri)
- dim_stages (stage_id, name, section_id)
- dim_sections (section_id, name)
- dim_services (service_id, name, category)
- dim_attribution_methods (attribution_method_id, method_name, description)
- dim_cloud_providers (provider_id, name, billing_account)
```

**Pros**:

- Normalized (smaller storage footprint)
- Flexible for custom dimensions (attribution method, confidence)
- Better for drill-down queries (join only needed dimensions)
- Easier to maintain reference data (stage groups in one place)

**Cons**:

- Requires joins for analysis (slightly more complex queries)
- Not an industry standard (less portable)

#### Recommendation: Hybrid Approach

**Primary Schema: Star Schema**

- Use dimensional modeling for our core attributed cost data
- Optimized for our specific use cases (stage group analysis, attribution method comparison)
- Maintains normalization benefits

**Secondary View: FOCUS-Compatible**

- Create a BigQuery view that reshapes our star schema into FOCUS format
- Enables integration with FOCUS-compliant tools (if needed in future)
- Best of both worlds: optimized storage, standards-compliant output

**Implementation**:

```sql
-- Core fact table (star schema)
CREATE TABLE cost_attribution.fct_attributed_costs AS ...

-- FOCUS-compatible view
CREATE VIEW cost_attribution.focus_costs AS
SELECT
  fc.usage_date AS BillingPeriodStart,
  DATE_ADD(fc.usage_date, INTERVAL 1 DAY) AS BillingPeriodEnd,
  cp.name AS ProviderName,
  svc.name AS ServiceName,
  sg.name AS x_StageGroup,  -- Custom extension field
  am.method_name AS x_AttributionMethod,  -- Custom extension
  fc.attributed_cost_usd AS BilledCost,
  fc.attributed_cost_usd AS EffectiveCost,
  fc.confidence_level AS x_ConfidenceLevel,
  ...
FROM cost_attribution.fct_attributed_costs fc
JOIN cost_attribution.dim_stage_groups sg USING (stage_group_id)
JOIN cost_attribution.dim_services svc USING (service_id)
JOIN cost_attribution.dim_attribution_methods am USING (attribution_method_id)
JOIN cost_attribution.dim_cloud_providers cp USING (cloud_provider_id);
```

**References**:

- [FOCUS Specification](https://focus.finops.org/)
- [Star Schema vs. FOCUS: FinOps Foundation Discussion](https://www.finops.org/insights/)

### Implementation Approach

The implementation follows an **iterative approach**, starting with a concrete first iteration (database storage attribution) and expanding progressively to other resource types and attribution models.

#### Iteration 1: Database Storage Attribution

**Goal**: Deliver working cost attribution for one complete example (PostgreSQL storage)

**Infrastructure & Data Ingestion**

- Fork the [SLA analytics project](https://gitlab.com/gitlab-com/gl-infra/data/sla-analytics-pipeline) and adjust to use separate GCP project
- Set up GitLab CI scheduled pipeline for daily runs
- Implement foundational models:

  - `raw.gcp_billing` (external table pointing to billing export)
  - `raw.aws_billing` (import AWS CUR to BigQuery)
  - `stg_billing_normalized` (unified schema)

**Database Attribution Model**

- Import Prometheus table size metrics to BigQuery (daily job via GitLab CI) - use existing example from SLA analytics project to connect to Prometheus
- Parse `db/docs/*.yml` from `gitlab-org/gitlab` repo, load to BigQuery
- Parse `stages.yml` from `gitlab-com/www-gitlab-com` repo, load to BigQuery
- Build attribution models:

  - `int_table_sizes` (table sizes + stage group mapping)
  - `int_postgresql_storage` (storage costs by resource)
  - `fct_attributed_costs` (proportional allocation)
- Create dimension tables: `dim_stage_groups`, `dim_services`, `dim_attribution_methods`

**Validation & Consumption**

- Validate attribution logic with manual calculations
- Test edge cases: missing table sizes, unmapped tables
- Review results with database DRI and sample stage groups
- Refine allocation logic based on feedback
- Create reference Grafana dashboard: "PostgreSQL Storage by Stage Group"
- Document BigQuery schema and example queries

**First Iteration Deliverables**:

- Working attribution for PostgreSQL storage costs (disks, snapshots, backups)
- Daily automated runs via GitLab CI
- Reference Grafana dashboard
- Documentation for stage groups to query their costs

#### Iteration 2: Label Enforcement & Direct Attribution

**Goal**: Improve labeling coverage and enable direct attribution for resources with explicit labels

**Label Enforcement**

- Implement Terraform linting in common-ci-tasks
- Audit existing resources, generate labeling issues
- Begin grace period (CI warnings, not failures initially)
- Transition to enforcement after grace period

**Direct Label Attribution Model**

- Implement Model 1 (direct label attribution)
- Attribute costs for resources with `service` labels:

  - Redis, Gitaly VMs, Runner infrastructure
  - Any resource with clear `service=X` label
- Update `fct_attributed_costs` to include direct attribution method

**Expand Coverage**

- Add attribution for AWS resources (following GCP pattern)
- Backfill historical data (90+ days)
- Expand Grafana dashboards to cover all attributed services
- Establish regular "unattributed cost reports" to drive labeling improvements

**Second Iteration Deliverables**:

- Label enforcement in CI pipeline
- Direct attribution for labeled resources
- Multi-cloud coverage (GCP + AWS)
- Historical trend data

#### Future Iterations: Advanced Attribution Models

**Proportional GKE Attribution (Model 3)**

- Import Kubernetes resource usage metrics (CPU, memory by namespace)
- Map namespaces to stage groups (via labels or configuration)
- Implement proportional GKE cost allocation
- Attribute shared cluster costs

**Network Egress Attribution (Model 4)**

- Import network flow logs or load balancer metrics
- Build service-to-egress mapping
- Allocate shared networking costs proportionally

**System Refinement**

- Optimize SQLMesh models for performance
- Add Cloud Composer orchestration (when complexity justifies it)
- Implement automated anomaly detection (cost spikes)
- Build self-service documentation and query templates
- Expand to additional resource types based on cost impact analysis

### Integration with FinOps Maturity Model

This cost attribution system is a **prerequisite** for the FinOps Maturity Model:

| Maturity Dimension | Dependency on Attribution |
|--------------------|---------------------------|
| **Labeling** | Attribution measures labeling completeness; unattributed costs drive label adoption |
| **Cost Attribution** | This system IS the attribution dimension; coverage % = maturity score |
| **Forecasting** | Requires historical attributed costs by stage group to build forecasts |
| **Budgeting** | Cannot set budgets without knowing current attributed costs |
| **Wastage Monitoring** | Waste detection by stage group requires knowing who owns each cost |

### Key Performance Indicators

| KPI | Target | Measurement |
|-----|--------|-------------|
| **Attribution Coverage** | 80% of total spend | `SUM(attributed_costs) / SUM(total_billing_costs)` |
| **Labeling Coverage** | 60% of resources | `COUNT(resources WITH required labels) / COUNT(all resources)` |
| **Data Freshness** | <24 hours | `MAX(current_time - latest_attribution_date)` |
| **Attribution Accuracy** | ±10% variance | Spot-check validation with DRIs quarterly |
| **Stage Group Engagement** | 80% actively viewing data | Track Grafana dashboard usage, BigQuery queries |
| **Pipeline Reliability** | >95% successful runs | SQLMesh job completion rate |

## Alternative Solutions

### Alternative 1: Use dbt + Snowflake (Data Team's Stack)

**Description**: Build attribution models in dbt, managed by Data team, output to Snowflake

**Pros**:
- Leverage existing Data team expertise and infrastructure
- Standardized tooling across GitLab (consistency)
- Snowflake available for FP&A and other consumers

**Cons**:
- **Dependency on Data team roadmap** (major blocker for velocity)
- Cross-department coordination overhead
- Snowflake costs higher than BigQuery for this use case
- Data team already has competing priorities (product analytics, etc.)
- Cannot iterate rapidly on attribution logic

**Decision**: **Rejected**. Team autonomy is critical for FinOps success. We need the ability to iterate rapidly on attribution models without dependencies.

### Alternative 2: Buy a FinOps Tool (Cloudability, CloudHealth, Ternary)

**Description**: Purchase a commercial FinOps platform that includes cost attribution

**Pros**:
- Faster time-to-value (pre-built attribution models)
- Industry best practices built-in
- Includes dashboards, forecasting, recommendations

**Cons**:
- **Expensive**
- Limited customization for GitLab-specific attribution (db table ownership, stages.yml)
- Vendor lock-in
- Still requires label enforcement and metadata integration (same work)
- Black-box attribution logic (hard to debug or trust)

**Decision**: **Rejected**. Build vs buy tradeoff favors build:
- Our attribution needs are GitLab-specific (table ownership, stage groups)
- We have engineering capacity and domain expertise
- Building gives us full control and transparency
- Can invest tool cost savings into headcount

### Alternative 3: Simple Label-Only Attribution (No Proportional Models)

**Description**: Only attribute costs for resources with direct `stage_group` labels; don't tackle shared resources

**Pros**:
- Simpler implementation (no proportional allocation complexity)
- Faster to initial value
- Easier to understand and trust

**Cons**:
- **Low coverage**
- Doesn't address the hard problem (shared databases, shared infrastructure)
- Misses the highest-value attribution (databases, GKE)
- Still requires label enforcement

**Decision**: **Rejected**. Won't achieve 80% coverage goal. The hard problems (shared resources attribution and attribution to all stage groups) are where the value is.

## Open Questions

1. **Can a database table belong to multiple stage groups?**
   - **Question**: If a table has multiple feature categories in db/docs/*.yml, does it map to multiple stage groups? If so, how do we attribute the cost?
   - **Options**:
     - (A) Evenly distribute cost across all associated stage groups
     - (B) Assign to primary feature category only (requires defining "primary")
     - (C) Proportional split based on feature category usage metrics (complex)
   - **Impact**: Attribution accuracy, fairness, implementation complexity
   - **Target Resolution**: During first iteration validation phase

2. **How do we handle attribution changes over time?**
   - **Question**: When a resource moves between stage groups (e.g., feature ownership changes), do we restate historical costs or use point-in-time attribution?
   - **Options**:
     - (A) Restate historical data (accurate but complex)
     - (B) Point-in-time only (simpler but trend analysis has discontinuities)
   - **Impact**: Affects trending, forecasting, and stage group perception of fairness
   - **Target Resolution**: After first iteration (based on real examples)

3. **What's the acceptable margin of error for proportional allocation?**
   - **Question**: How precise must table size metrics be? What if Prometheus data is stale?
   - **Impact**: Confidence levels, validation frequency
   - **Target Resolution**: During validation phase

4. **How to handle the long tail of small, unattributable costs?**
   - **Question**: Thousands of tiny costs ($1-10/day) that are expensive to attribute. Leave as unattributed?
   - **Options**:
     - (A) Accept as unattributed overhead (focus on big costs)
     - (B) Allocate proportionally to all stage groups (platform tax)
     - (C) Create catch-all "platform" stage group
   - **Impact**: Attribution coverage %, perception of fairness
   - **Target Resolution**: Later iteration

5. **Grace period duration for label enforcement?**
   - **Question**: How long between "warnings" and "CI failures" for missing labels?
   - **Constraints**: Balance urgency vs disrupting teams' workflows
   - **Target Resolution**: During label enforcement iteration

6. **Should we use Cloud Composer (Airflow) from the start?**
   - **Question**: Begin with Airflow orchestration, or add later when complexity justifies it?
   - **Trade-off**: Upfront setup cost vs future migration effort
   - **Recommendation**: Start with GitLab CI, add Cloud Composer when needed
   - **Target Resolution**: During infrastructure setup

7. **How to handle cross-stage-group collaborations?**
   - **Example**: Two stage groups jointly build a feature that uses shared infrastructure
   - **Options**:
     - (A) Allocate 100% to primary owner
     - (B) Split 50/50 (requires manual config)
     - (C) Track as separate "joint" category
   - **Impact**: Fairness, accuracy
   - **Target Resolution**: After base attribution is working

8. **Deprecation of resources - how to handle costs for sunset services?**
   - **Question**: If a stage group is dissolved or service is deprecated, who owns the lingering costs?
   - **Options**: Keep attributing to last known owner, or create "legacy" category
   - **Impact**: Accountability for cleanup
   - **Target Resolution**: As-needed (when first case arises)

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| **SQLMesh expertise gap** (team unfamiliar with tool) | High | Medium | Pair with Observability team (SLA analytics experts), invest in training early |
| **Prometheus metric availability** (table sizes not reliably exported) | High | Low | Validate data quality early; build fallback to database queries if needed |
| **Low label adoption** (teams don't add required labels) | High | High | Executive sponsorship for labeling mandate; unattributed costs create pressure; automate issue creation |
| **Attribution logic disagreements** (stage groups dispute allocation) | Medium | High | Transparent methodology documentation; include allocation ratios in output; DRI review in first iteration |
| **db/docs/*.yml incompleteness** (tables missing stage group mapping) | Medium | Medium | Audit early; create issues to fill gaps; acceptable to have some unattributed initially |
| **Data quality issues** (billing data delayed, metrics stale) | Medium | Medium | Monitoring and alerting on data freshness; graceful degradation (skip day if data missing) |
| **Scope creep** (requests for real-time, 100% coverage, custom reports) | Medium | High | Strict iteration gating; clear non-goals; emphasize self-service over custom dashboards |
| **BigQuery costs** (processing and storage costs exceed expectations) | Low | Medium | Monitor costs regularly; optimize models (partitioning, clustering); budget appropriately |

## Success Criteria

### Iteration 1 Success: Database Storage Attribution

- ✅ PostgreSQL storage costs attributed to stage groups
- ✅ High attribution coverage for database storage specifically
- ✅ Daily automated pipeline running reliably via GitLab CI
- ✅ Reference Grafana dashboard live
- ✅ Validated accuracy with database DRI and sample stage groups

### Iteration 2 Success: Label Enforcement & Direct Attribution

- ✅ Required labels enforced in CI (grace period complete)
- ✅ Direct attribution working for labeled resources
- ✅ Multi-cloud coverage (GCP + AWS)
- ✅ Increased attribution coverage for total cloud spend
- ✅ Regular unattributed cost reports driving labeling improvements

### Advanced Iterations Success: Expanded Coverage

- ✅ Significant attribution coverage for total cloud spend
- ✅ GKE and network costs attributed proportionally
- ✅ Historical trend data available (90+ days)
- ✅ Stage groups actively using data for optimization decisions
- ✅ Cost Attribution maturity level progressing (per FinOps Maturity Model)

### Long-Term Success

- 📈 Measurable cost reductions driven by stage group optimization
- 📊 Accurate forecasting enabled by historical attributed costs
- 💰 Stage group budgets established based on attributed costs
- 🎯 Executive directive "cut costs" successfully executed with stage group accountability

## References

- [Issue #292: FinOps Maturity Model](https://gitlab.com/gitlab-com/gl-infra/finops/team/-/issues/292)
- [FinOps Maturity Model](https://gitlab.com/gitlab-com/gl-infra/finops/team/-/issues/292)
- [Cloud Cost Utilization Team Handbook](/handbook/engineering/infrastructure/team/cloud-cost-utilization/)
- [Stage Groups Metadata (stages.yml)](https://gitlab.com/gitlab-com/www-gitlab-com/blob/master/data/stages.yml)
- [Database Documentation (db/docs/*.yml)](https://gitlab.com/gitlab-org/gitlab/-/tree/master/db/docs)
- [SQLMesh Documentation](https://sqlmesh.readthedocs.io/)
- [FOCUS Specification](https://focus.finops.org/)
- [Observability SLA Analytics Project](https://gitlab.com/gitlab-com/gl-infra/data/sla-analytics-pipeline) (reference implementation)
- [GCP Billing Export](https://cloud.google.com/billing/docs/how-to/export-data-bigquery)
- [AWS Cost and Usage Report](https://docs.aws.amazon.com/cur/latest/userguide/what-is-cur.html)

## Appendix: Example Queries

### Query 1: Stage Group Cost Over Time

```sql
-- Daily cost trend for a specific stage group
SELECT
  fc.usage_date,
  sg.stage_group_name,
  SUM(fc.attributed_cost_usd) AS daily_cost
FROM cost_attribution.fct_attributed_costs fc
JOIN cost_attribution.dim_stage_groups sg USING (stage_group_id)
WHERE sg.stage_group_name = 'verify'
  AND fc.usage_date >= DATE_SUB(CURRENT_DATE(), INTERVAL 30 DAY)
GROUP BY 1, 2
ORDER BY 1;
```

### Query 2: Attribution Coverage Report

```sql
-- What percentage of costs are attributed vs unattributed?
WITH totals AS (
  SELECT
    usage_date,
    SUM(CASE WHEN stage_group_name != 'unattributed' THEN attributed_cost_usd ELSE 0 END) AS attributed,
    SUM(CASE WHEN stage_group_name = 'unattributed' THEN attributed_cost_usd ELSE 0 END) AS unattributed,
    SUM(attributed_cost_usd) AS total
  FROM cost_attribution.fct_attributed_costs fc
  JOIN cost_attribution.dim_stage_groups sg USING (stage_group_id)
  WHERE usage_date = CURRENT_DATE() - 1
  GROUP BY 1
)
SELECT
  usage_date,
  attributed,
  unattributed,
  total,
  ROUND(100.0 * attributed / total, 2) AS attribution_coverage_pct
FROM totals;
```

### Query 3: Top Unattributed Costs (Prioritization)

```sql
-- Find the most expensive unattributed costs to prioritize labeling efforts
SELECT
  service,
  resource_type,
  SUM(cost_usd) AS total_unattributed_cost,
  COUNT(DISTINCT resource_id) AS resource_count
FROM cost_attribution.stg_billing_normalized
WHERE labels.service IS NULL  -- Missing required label
  AND usage_date >= DATE_SUB(CURRENT_DATE(), INTERVAL 7 DAY)
GROUP BY 1, 2
ORDER BY 3 DESC
LIMIT 20;
```

### Query 4: Attribution Method Breakdown

```sql
-- How are costs being attributed? (Direct vs proportional)
SELECT
  am.method_name,
  am.confidence_level,
  SUM(fc.attributed_cost_usd) AS total_cost,
  COUNT(DISTINCT fc.stage_group_id) AS stage_groups_covered
FROM cost_attribution.fct_attributed_costs fc
JOIN cost_attribution.dim_attribution_methods am USING (attribution_method_id)
WHERE fc.usage_date >= DATE_SUB(CURRENT_DATE(), INTERVAL 7 DAY)
GROUP BY 1, 2
ORDER BY 3 DESC;
```

### Query 5: Attribution by Granularity Level

```sql
-- Breakdown of costs by organizational granularity level
SELECT
  fc.granularity_level,
  COUNT(DISTINCT CASE WHEN fc.granularity_level = 'stage_group' THEN fc.stage_group_id END) AS stage_groups_count,
  COUNT(DISTINCT CASE WHEN fc.granularity_level = 'stage' THEN fc.stage_id END) AS stages_count,
  COUNT(DISTINCT CASE WHEN fc.granularity_level = 'section' THEN fc.section_id END) AS sections_count,
  SUM(fc.attributed_cost_usd) AS total_cost,
  ROUND(100.0 * SUM(fc.attributed_cost_usd) / SUM(SUM(fc.attributed_cost_usd)) OVER (), 2) AS pct_of_total
FROM cost_attribution.fct_attributed_costs fc
WHERE fc.usage_date = CURRENT_DATE() - 1
GROUP BY 1
ORDER BY 5 DESC;
```

### Query 6: Section Rollup with Granularity Details

```sql
-- View costs rolled up to section level, showing granularity breakdown
SELECT
  sec.name AS section_name,
  fc.granularity_level,
  COUNT(*) AS line_items,
  SUM(fc.attributed_cost_usd) AS daily_cost
FROM cost_attribution.fct_attributed_costs fc
JOIN cost_attribution.dim_sections sec USING (section_id)
WHERE fc.usage_date >= DATE_SUB(CURRENT_DATE(), INTERVAL 30 DAY)
GROUP BY 1, 2
ORDER BY 1, 4 DESC;
```
