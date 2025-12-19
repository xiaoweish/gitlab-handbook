---
title: Cloud Cost Attribution Model
status: proposed
creation-date: "2025-12-05"
authors: [ "@abrandl" ]
coach: [ "@andrewn" ]
approvers: [ "@marin" ]
owning-stage: cloud_cost_utilization
participating-stages: ["production_engineering"]
toc_hide: true
---

# Cloud Cost Attribution Model

![Cloud Cost Attribution Header](/images/handbook/engineering/architecture/design-documents/cloud_cost_attribution/header.jpg)

## Summary

This design document proposes a flexible, rule-based attribution model for GitLab's cloud costs across all providers and environments. The model enables stage groups to understand both their direct ownership costs and their proportional usage of shared resources, supporting cost accountability and informed decision-making.

The challenge we face is that only 30% of our GCP costs have proper service catalog labels, and labeling consistency varies significantly across providers and environments. While labeling coverage and quality must improve, we don't have to wait for complete labeling coverage to work out attribution to stage groups. This proposal enables immediate progress through a **rule-based bucketing system** based on available cost metadata. Flexible rules can be applied to create cost buckets, each with its own attribution strategy.

The model supports two types of attribution:

1. **Ownership attribution** - Direct cost assignment to the team that owns and operates the resource
2. **Usage-based attribution** - Proportional cost distribution based on how teams use shared services and platform resources

This approach balances pragmatism with long-term improvement, allowing us to deliver value immediately while incrementally improving labeling coverage over time.

## Motivation

### Problem to Solve

Cloud costs across all providers and environments must be attributed to stage groups to enable cost accountability and informed decision-making. This includes spend from GCP, AWS, Anthropic, Cloudflare, and other cloud providers, spanning GitLab.com, GitLab Dedicated, Cells, and internal cloud infrastructure (e.g. sandbox environments). However, the current state of resource labeling makes this attribution challenging.

**Scale:**

- GCP alone: ~100M billing line items per month across ~1,300 GCP projects
- Multiple cloud providers (GCP, AWS, Anthropic, Cloudflare, and others)
- Multiple environments (GitLab.com, GitLab Dedicated, Cells, internal sandboxes)
- Significant monthly cloud spend across all providers requiring breakdown by team ownership and usage

**Labeling Challenges:**

- In GCP, only 30% of line items have a `gitlab_com_type` label that exists in the service catalog; labeling coverage varies across providers
- Labels are applied inconsistently and are not enforced across providers and environments
- Many resources are tagged with generic values like "shared" which don't enable attribution
- Different cloud providers have different tagging/labeling systems and capabilities
- The service catalog doesn't include all services we run across all environments
- Service catalog and actual type labels are not kept consistent
- A significant part of spend is for resource types that fundamentally cannot be labeled (e.g., project-level Networking costs in GCP - these aggregate costs across the entire project with no further drill-down available via labels)

### Intended Users

- **Stage Group Leaders**: Understanding their team's cloud cost footprint for budgeting and optimization
- **Engineering Leadership**: Making informed decisions about infrastructure investments and cost allocation
- **Engineering Teams**: Identifying optimization opportunities and understanding usage patterns
- **Cloud Cost Utilization Team**: Operating and evolving the attribution framework

### User Experience Goal

A stage group can:

- View their total attributed cloud costs broken down by ownership and usage
- Drill down into specific line items with full billing metadata (labels, projects, services)
- Understand which shared services contribute most to their usage-based costs
- Track cost trends over time
- Identify optimization opportunities

## Goals

1. **Cost attribution**: Attribute cost to the level of a **stage group**.
1. **Support multiple attribution types**: Both ownership and usage-based models
1. **Enable immediate attribution**: Attribute cloud costs without waiting for complete labeling coverage
1. **Handle multi-provider complexity**: Work across GCP, AWS, Anthropic, Cloudflare, and other providers
1. **Scale efficiently**: Process >1b line items per month
1. **Enable iteration**: Support incremental improvement of both rules and labeling coverage
1. **Provide transparency**: Make attribution logic visible and auditable
1. **Support drill-down**: Preserve full FOCUS schema metadata for detailed analysis

## Non-Goals

1. **Complete automation of labeling**: While we support labeling improvements, enforcing labels is a separate, complementary effort
2. **Real-time attribution**: Monthly batch processing is sufficient for initial implementation
3. **Chargeback implementation**: This model provides cost data; financial chargeback policies are out of scope
4. **Cost optimization recommendations**: We provide attribution data; optimization is a separate concern
5. **Historical recalculation**: Initial focus is on current and future months
6. **Feature category cost**: Cost attribution targets stage groups, not individual feature categories

## Proposal

### High-Level Architecture

The attribution model consists of three main components:

1. **Rule Engine**: Matches billing line items to buckets based on metadata patterns and defined rules
2. **Attribution Models**: Defines how costs in each bucket are distributed to stage groups for usage based attribution
3. **Output Layer**: Provides stage-level views with drill-down capabilities

### Input & Output Requirements

**Input:**

- Line items from all cloud provider bills (FOCUS schema format) including metadata such as labels, tags, project IDs, service types, and other billing metadata
- Additional metadata from the service catalog, organisational structure (stages) and other metrics

**Output:**

- For each stage (containing multiple stage groups/teams), provide all line items attributed to that stage with complete FOCUS schema information to support drill-down analysis (line item granularity).
- Line items may be partially attributed to a stage when appropriate.
- Each attributed line item must include attribution metadata explaining why the cost was assigned: which rule matched, which attribution model was applied, and the percentage allocated to the stage group.

### Attribution Types

The attribution model must support two distinct types of attribution:

**1. Ownership Attribution**

Identify who owns the cloud resource and attribute cost to the owning stage group.

For example, ownership can be established through:

- A service in the service catalog is owned by a specific stage group
- Direct labeling/tagging of resources with `gl_dept_group` without a service catalog association

**2. Usage-Based Attribution**

Attribute costs based on how stage groups use resources, including:

- Direct resources owned, operated and used by the stage group itself (via ownership attribution) - we use this if we don't have a usage-based attribution model in place yet
- Proportional usage of shared services owned by other teams (e.g., sidekiq, Redis, PostgreSQL). We can define proportional attribution models to distribute usage of a shared service across feature categories (and therefore stages)
- Proportional allocation of non-service-specific line items (e.g., Networking fees, Support feese)

Usage-based attribution requires weighted models to distribute shared costs. These models can range from simple approaches (equal-weight distribution) to estimation-based models (fixed percentages) to measurement-based models (e.g. traffic share derived from the `feature_category` tag in application logs).

### Rule-Based Bucketing Strategy

We need a flexible strategy to put line items into buckets and apply an attribution model to each of these buckets, as there are non-specific line items that can't be attributed directly using labels only and therefore need further breakdown.

Buckets are defined as rules matching the metadata available (labels, tags, cloud service, project name, etc.) in the FOCUS billing model.

**Example Rules:**

- Match on `labels[gl_resource_type] = 'ci_ephemeral'` → bucket owned directly by Runners stage
- Match on `labels[gitlab_com_type]` → lookup service owner from service catalog
- Match on `k8s-workload-name includes 'webservice'` → shared service requiring usage-based attribution
- Match on project name patterns like `gitlab-r-saas*` → Runners infrastructure

TODO: Copy over rules from other MR

**Rule Precedence:**

The set of rules has a precedence order to match on the desired and consistent labels available (e.g., `gitlab_com_type`) first and only then fall back into more specialized rules.

**Attributing cost buckets**

A rule defines a bucket by matching on metadata.

Additionally, it emits attribution-related information:

1. For **ownership attribution**: Which stage group owns this bucket directly?
2. For **usage based attribution**: Which proportional allocation model is applied to distribute cost based on usage?

**Supporting Data:**
An [analysis of the October 2025 GCP bill](https://gitlab.com/gitlab-com/gl-infra/finops/team/-/issues/313) demonstrates how a few example rules can identify buckets for the majority of monthly costs:

- 28% - `gitlab_com_type` label present and found in service catalog
- 13% - Runners infrastructure (via `gl_resource_type` label)
- 9% - `gl_product_category` set
- 6% - GitLab-production Networking
- 4% - Generic shared GKE cluster
- 4% - Webservice workloads
- 24% - Other buckets (AI framework, storage, specific services, etc.)

The buckets here illustrate the flexibility of a rule based bucketing approach.
Specific buckets can be defined and refined iteratively to match our needs.

A remainder of the bill remains in an unattributed bucket. This bucket requires further analysis and more rules, which can be executed incrementally and with priority on high-cost areas.

Unattributed cost can be distributed across stage groups using a defined proportional model, e.g. equal weight distribution to start with.

### Benefits of This Approach

1. **No labeling campaign blocker**: Attribution can begin immediately without waiting for complete label coverage
2. **Efficient coverage**: Low number of rules cover >80% of costs, allowing focus on highest-impact areas
3. **Prioritization data**: Cost ranking by bucket identifies which areas most benefit from improved labeling
4. **Parallel improvement**: Labeling campaigns can run alongside the rule-based attribution model
5. **Flexibility**: Different attribution models can be applied per bucket based on available data

## Design and Implementation Details

### Data Processing Architecture

```text
Cloud Provider Bills (FOCUS)
  → Ingestion and Normalization Layer (standardize across providers)
  → Rule Engine (bucket assignment)
  → Attribution Calculator (apply models)
  → Aggregation Layer (stage-level views)
  → Output (Dashboards, API, reports)
```

### Rule Engine Design

**Rule Definition Format:**

```yaml
rule_name: gitlab_com_type_service_catalog
priority: 100  # higher = evaluated first
match_conditions:
  - label: gitlab_com_type
    operator: exists
lookup:
  - source: service_catalog
    key: gitlab_com_type
    attribute: owning_stage_group
attribution_type: ownership
```

The format is conceptual only - this can be implemented with or transformed to SQL queries.

**Fallback Strategy:**

- Rules evaluated in priority order
- First matching rule wins
- Unmatched items go to "unattributed" bucket for analysis or can be attributed by other rules

### Attribution Model Types

**1. Direct Ownership (100% to one stage group)**

```yaml
attribution:
  type: ownership
  stage_group: <from_service_catalog>
```

**2. Equal Weight Distribution**

```yaml
attribution:
  type: usage_equal_weight
  stage_groups: [create, verify, package, release]
```

**3. Fixed Percentage Model**

```yaml
attribution:
  type: usage_fixed_percentage
  distribution:
    create: 40%
    verify: 30%
    package: 20%
    release: 10%
```

**4. Metric-Based Distribution**

```yaml
attribution:
  type: traffic_share
  metric: traffic_share_by_feature_category
  metric_source: application_logs
  refresh_cadence: daily
```

### Service Catalog and Product Categories

For services in the service catalog, wec use the `gitlab_com_type` labels to:

1. Lookup the service owner from the service catalog (for ownership attribution)
2. Retrieve the designated usage-based attribution model (if defined)
3. Access attribution model parameters (e.g., traffic share methodology, equal weight, etc.)

As a fallback and if present, we use the `gl_product_category` label to look up the owning stage group.

### Multi-Provider Ingestion & Normalization

**Challenge**: Different providers use different terminology and metadata structures.

**Solution**: Normalize to FOCUS schema with provider-specific metadata preserved, for example:

- GCP labels → `labels[]`
- AWS tags → `tags[]`

### Data Storage and Retention

- **Raw billing data**: Retained in original format for audit purposes
- **Attributed data**: Attribution data, stored with full FOCUS information (line item granularity)
- **Aggregations**: Pre-computed stage-level summaries for performance
- **Retention**: 2 years
- **Compaction**: Fine grained data (line items) can be compacted and transferred into long-term storage if needed.

### Reporting and Visualization

**Initial Implementation:**

- Grafana dashboards for stage-level cost views
- Drill-down capability to view line items
- Cost trends over time
- Bucket coverage and unattributed cost tracking

**Future Enhancements:**

- Self-service query interface
- API for programmatic access

## Alternative and complementary workstreams

### Alternative 1: Wait for Complete Labeling

**Approach**: Complete a labeling campaign before implementing attribution.

**Pros:**

- Simpler implementation
- More accurate attribution
- Less maintenance of rules

**Cons:**

- A significant part of resources fundamentally **cannot** be labeled (e.g. project-level networking cost, support fees, etc.)
- Delays value delivery by months or years
- Significant effort to establish consistent labeling use across everything
- Labeling campaigns are difficult to enforce across teams
- Doesn't solve the cross-provider challenge

**Decision**: Rejected. The rule-based approach provides immediate value while labeling improves incrementally.

### Alternative 2: AI/ML-Based Attribution

**Approach**: Use machine learning to predict cost attribution based on patterns.

**Pros:**

- Could discover non-obvious patterns
- Might handle edge cases better
- Potentially self-improving over time

**Cons:**

- Black box approach reduces transparency
- Requires significant training data
- Model accuracy unclear
- Difficult to explain to stakeholders
- Doesn't solve fundamental labeling gaps
- Over-engineered for the problem

**Decision**: Rejected. Explainability and transparency are critical for financial attribution.

### Complementary: Tag Enforcement with Cloud Policies

**Approach**: Use cloud provider policies to enforce tags before resource creation.

**Pros:**

- Ensures all new resources are properly tagged
- Reduces long-term rule complexity
- Industry best practice

**Cons:**

- Doesn't solve existing resource attribution
- Can't address resources that can't be labeled (networking, support fees)
- Requires coordination across many teams
- Different enforcement mechanisms per provider
- May block legitimate use cases (sandboxes, experiments)

**Recommendation**: This is a complementary workstream that should be started in parallel with the rule-based attribution model. Tag enforcement provides long-term improvements to labeling coverage and consistency, but doesn't replace the need for rule-based attribution to handle existing resources and non-specific cost categories without labels.

## Future Iterations

### Phase 1: GitLab.com (GCP)

- Implement rule engine and attribution calculator
- Support ownership and basic usage-based attribution
- Cover ~88% of GCP costs with ~30 rules
- Grafana dashboards for visualization

### Phase 2: GitLab Dedicated (AWS)

- Extend to GitLab Dedicated environment in AWS
- Normalize AWS billing data to FOCUS schema
- Adapt rule engine for AWS-specific patterns and tagging
- Handle multi-tenancy attribution for Dedicated customers

### Phase 3: Additional Provider Expansion

- Add Anthropic, other AWS accounts, Cloudflare providers
- Extend normalization layer for additional provider formats
- Unified cross-provider reporting

### Phase 4: Advanced Usage Models

- Implement metric-based attribution using application logs
- Dynamic distribution based on feature_category traffic
- Integration with observability systems
- Real-time vs. batch processing evaluation

### Phase 5: Shift-left rule management for stage groups

- Stage groups own and contribute to attribution models applied to service they own or use

### Building on this

Cost bucketing and attribution is a foundational aspect for:

- Optimization recommendations
- Budget forecasting
- Cost anomaly detection

## Success Criteria

A successful attribution model:

- Provides clear ownership accountability for cloud costs
- Enables stage groups to understand both their direct and indirect (usage-based) cloud spending
- Supports iterative improvement as labeling coverage increases
- Accounts for all costs, including those that cannot be directly labeled
- Processes monthly billing data within acceptable time windows (< 7 days from bill availability)
- Maintains >90% attribution coverage (≤10% unattributed)
- Supports drill-down to individual line items for all attributed costs

## Questions

1. **Attribution model governance**: Who decides which attribution model applies to each bucket? What's the approval process?
   1. **Answer**: Attribution model selection evolves iteratively. The initial implementation uses a best-effort rule system that can be improved incrementally based on stakeholder feedback and emerging requirements. Mid-term, we'd like stage groups to own their cost attribution models and contribute changes directly to configuration.
1. **Multi-tenancy handling**: How do we attribute Dedicated customer costs vs. platform costs?
   1. **Answer**: The attributed cost data includes dimensions for platform type (GitLab.com, GitLab Dedicated, etc.) and tenant, enabling drill-down analysis across different environments and customer contexts.
1. **Historical data**: Do we need to reprocess historical months as rules evolve, or only apply new rules prospectively?
   1. **Answer**: Each month uses a single set of attribution rules. Rules can evolve over time, but changes apply prospectively only—historical months retain their original attribution logic.
1. **Bucket ownership**: Who is responsible for maintaining and improving rules for each bucket?
   1. **Answer**: The Cloud Cost Utilization team owns rule maintenance and improvement initially, with potential expansion of ownership as the model matures.

## References

- [FOCUS Schema Specification](https://focus.finops.org/)
- [GitLab Service Catalog](https://gitlab.com/gitlab-com/runbooks/-/blob/master/services/service-catalog.yml?ref_type=heads) 
