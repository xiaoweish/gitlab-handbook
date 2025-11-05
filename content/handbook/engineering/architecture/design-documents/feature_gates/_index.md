---
title: "Feature Gates - A framework for feature rollout and access control"
status: proposed
creation-date: "2025-06-25"
authors: [ "@mgamea", "@nao.hashizume", "@nolith", "@splattael" ]
coach: "@rymai"
owning-stage: "~devops::developer experience"
participating-stages: []
toc_hide: true
---

{{< engineering/design-document-header >}}

## Executive Summary

Feature flags have been fundamental to GitLab's success, enabling us to safely and iteratively deliver features across our expanding product portfolio. However, our current solution has reached its operational limits, leading to increased time-to-market for new features, higher incident rates and competitive disadvantage in release management capabilities.

This blueprint introduces feature gates, a broader framework that would transform feature management from a tactical development utility into a strategic business enabler with better control over rollouts and incident management for GitLab SaaS platforms.

### In Scope

In this blueprint, the Feature Gates framework is scoped to GitLab SaaS platforms which establishes the groundwork for expanding the framework to encompass all GitLab platforms, Self-managed included.

## Out of Scope

- Implementation details, system architecture, and SDK APIs will be addressed in follow-up technical documents along with execution plan and timeline.
- Existing feature flags in the codebase will not be migrated automatically to the new Feature Gates solution. They will be assessed by the owners and either be removed entirely if expired or not used, converted to settings by the [Project Zero Console](https://gitlab.com/groups/gitlab-com/gl-infra/-/epics/1426) or be replaced by gates as per the guidelines in this document.
- The proposed solution does not cover Self-Managed or JiHu rollouts. 

## Motivation

GitLab's rapid growth has resulted in a portfolio of three major products deployed across diverse environments, supported by a feature flag solution managing over 700 active flags. Originally designed for a simpler architecture, this solution has not scaled with our business needs and technical evolution, limiting our competitive advantage in modern feature management and impeding our ability to deliver value efficiently and safely.

### The existing Feature Flag solution

GitLab.com currently uses a flipper-based, feature flag solution. Flags are manually controlled via Slack, with GitLab issues used to track the flag through its lifecycle. 

This solution has the following limitations: 

- **Rollout Strategy Limitation**: Without progressive delivery support in GitLab Dedicated, we cannot de-risk feature releases through gradual rollouts, potentially impacting customer experience and our ability to iterate quickly.
- **Product Limitations**: The lack of integration between technical and business metrics undermines confident, data-driven rollout decisions, ultimately impacting product quality, and business performance.
- **Operational Burden**: 700+ manually managed flags consume engineering time while abandoned flags accumulate as technical debt without clear ownership.
- **Compliance**: Limited user management and audit logs adds complexity for Compliance teams.
- **Language gaps**: Ruby-only implementation excludes Go/Python/JS services, and monolithic coupling prevents feature flags from being used on new architectures.
- **Business Impact**: Manual flag coordination consumes engineering time, compromises deployments' success, product teams lack usage data for decisions, and Dedicated customers don't have the same capabilities as .com users. As we scale, we need better tooling to manage features efficiently and meet compliance requirements.

## Objectives

Empower GitLab teams to deliver safe, controlled, and data-driven feature rollouts on GitLab SaaS platforms by eliminating operational bottlenecks, strengthening security and compliance, and supporting innovation at scale.

## Requirements

**Release Safety & Quality**

- **Guard monthly releases:** Prevent any leakage of incomplete features in monthly releases through robust automated gating controls and gradual rollouts.
- **Support multi-cell deployment:** Enable package deployment to all cells with cell-by-cell feature activation.

**Incident Response & Recovery**

- **Accelerate incident resolution:** Integrate with existing observability and monitoring tools to correlate errors with feature states and provide visibility during incidents.
- **Ensure system resilience:** Enable external control of feature gates independent of the GitLab monolith, ensuring features can be disabled even during system failures.

**Compliance & Governance**

- **Meet regulatory requirements:** Provide complete audit trails of all gate changes with role-based access controls to satisfy compliance standards.

**Operational Excellence**

- **Automate at scale:** Support GitLab's auto-deployments with automated workflows that trigger gate state changes based on predefined success criteria.
- **Democratize feature management:** Provide intuitive self-service tools allowing any team to create, configure, and retire feature gates independently.

**Development Productivity & Analytics**

- **Simplify feature testing:** Enable comprehensive testing across different gate configurations, manage inter-feature dependencies, and provide full observability of feature behavior.
- **Empower Dedicated operations:** Enable controlled access to beta features and give Dedicated operators kill switch capabilities for rapid response to customer-impacting issues without requiring code deployments.
- **Enable data-driven rollouts:** Track user engagement, conversion rates, and custom metrics for better decision making.

## Proposal

**Feature Gates** is a framework for feature rollout and access control for GitLab SaaS platforms. Evolving beyond tactical feature flags, it integrates feature management with **governance, automation, monitoring, and analytics**.

The framework is designed to meet modern software delivery needs-including multi-cloud, multi-cell architectures, and complex product portfolios. Be it new features or substantial changes, enhancements, or refactorings to existing GA features, the framework is set to manage the rollout progressively -while ensuring **stability, operability, scalability, and compliance**. 

### Key Characteristics

- **Centralized Control Plane:** A resilient, standalone service manages all gate definitions, rollout rules, and access controls, decoupled from the main application.
- **Multi-language SDKs:** Lightweight clients for Ruby, Go, Python, JavaScript, and more, ensuring consistent gate evaluation across diverse services and environments as well as fault tolerance via local caching.
- **Comprehensive APIs & UI:** Rich management interfaces for self-service gate creation, configuration, and monitoring, supporting both automated and manual workflows.
- **Automated Workflows:** Standardized development and release workflows with built-in safety checks, staged rollouts, and lifecycle automation.
- **Advanced Governance:** Role-based permissions, audit trails, and ownership tracking for all gates, supporting regulatory compliance and operational excellence.
- **Integrated Monitoring & Analytics:** Real-time dashboards and alerting to track feature health, adoption, and impact, enabling data-driven decision making and rapid incident response.
- **Cell and Ring Awareness:** Native support for multi-cell deployments and ring-based rollouts, minimizing blast radius and enabling progressive delivery within complex distributed architectures.

### Deployment Overview

The **Feature Gates Control Plane** is not part of the monolith and operates under a **centralised-first architecture**, where a single, globally managed service instance governs all SaaS instances/tenants. Each tenant consumes signed configurations and metrics policies through APIs or controlled distribution channels. 

Each tenant/instance has a **Local Gate Proxy**, a lightweight service that caches and serves signed feature gate configurations to the feature gates SDKs for performance and fault tolerance. These proxies are included in base deployment templates (Terraform modules, Helm charts, or cluster bootstrap manifests). When an environment (Cell, tenant, or instance) is created, the proxy is automatically deployed.
These **Local Gate Proxies** are a resilience layer, yet all gate definitions, signing, and updates originate from the same central service. 

The control plane itself must run HA (e.g. multi-AZ/region, failover, and tested DR runbooks).

```mermaid
flowchart TB

%% --- GLOBAL CONTROL PLANE ---
subgraph Global["🧭 Global Control Plane (GitLab-managed)"]
    FGCS[(🌐 Global FGCS<br/>Feature Gates Centralized Service)]:::core
    FGObs[(📈 FGObs<br/>Observability Index & Metadata Correlation)]:::data
    FGCS --> FGObs
end

%% --- GITLAB.COM / CELLS ---
subgraph SaaS["☁️ GitLab.com / Cells (Multi-tenant SaaS)"]
    direction TB
    ProxyCell1[(Local Gate Proxy<br/>per Cell)]:::infra
    SDKsSaaS[(Feature Gate SDKs<br/>Rails, Gitaly, Workhorse)]:::client
    ProxyCell1 --> SDKsSaaS
end

%% --- DEDICATED ---
subgraph DedicatedComm["🔐 GitLab Dedicated"]
    direction TB
    SW[(Switchboard<br/>Ops Control Layer)]:::infra
    ProxyTenant[(Local Gate Proxy<br/>per Tenant)]:::infra
    SDKsComm[(Feature Gate SDKs<br/>Tenant Services)]:::client
    ProxyTenant --> SDKsComm
end

%% --- DEVELOPMENT / GDK ---
subgraph Dev["🧩 GDK / Development & Testing"]
    direction TB
    LocalDevFGCS[(Ephemeral FGCS<br/>Containerized / Namespace)]:::core
    SDKsDev[(Feature Gate SDKs<br/>Dev / CI)]:::client
    LocalDevFGCS --> SDKsDev
end

%% --- CONNECTIONS ---
FGCS -->|API Sync - Signed Configs| ProxyCell1
FGCS -->|Signed Bundles via Switchboard| SW
SW -->|Tenant Sync| ProxyTenant
FGCS -->|Sandbox Configs| LocalDevFGCS

%% --- STYLES ---
classDef core fill:#2563eb,stroke:#1e3a8a,color:#fff,stroke-width:2px;
classDef infra fill:#fcd34d,stroke:#92400e,color:#000;
classDef client fill:#fef9c3,stroke:#78350f,color:#000;
classDef data fill:#a5b4fc,stroke:#312e81,color:#000;

```

**Development**

- **Topology:** Each development environment runs an **ephemeral instance** of control plane, typically containerized, alongside the GDK installation. This allows engineers to test new feature gates and lifecycle transitions as they develop their features.

- **Maintenance & Updates:** Containerised images will be provisioned and updated by **GitLab infrastructure** through universal build toolchain (UBT), reflecting lastest updates from main branch.

**GitLab Multi-tenant SaaS (GitLab.com)**

- **Topology:** The central control plane is deployed on **independent GitLab-managed infrastructure**, separate from the main SaaS application clusters. Each **Cell** hosts a **Local Gate Proxy** service. Cell's SDKs (Rails, Gitaly, Workhorse, etc.) interact only with their local proxy for gate lookups and telemetry.

- **Maintenance & Updates:** Fully managed by the **GitLab Infrastructure team**, with continuous delivery of configuration, schema, and rollout updates. 

```mermaid
sequenceDiagram
  participant FGCS as Global Control Plane
  participant CellProxy as Local Gate Proxy (per Cell)
  participant CellSDK as SDKs in Cell (Rails, Gitaly, Workhorse)
  FGCS ->> CellProxy: Signed config bundle / deltas (push or on-demand pull)
  CellProxy ->> CellSDK: Serve gate evaluation (API/cache)
  CellSDK ->> CellProxy: Query gate state
  CellProxy -->> FGCS: Periodic heartbeat + aggregated metrics
```

**GitLab Dedicated**

- **Topology:** The central control plane pushes feature gates as **signed configuration bundles** to **Switchboard**, the operational control layer for Dedicated. Switchboard validates tenant eligibility and distributes bundles to each tenant's **Local Gate Proxy** service. Tenants' SDKs (Rails, Gitaly, Workhorse, etc.) interact only with their local proxy for gate lookups and telemetry. For **GitLab Dedicated - Public Sector**, outbound network access is tightly regulated (e.g. mTLS, IP whitelisting, approval workflow), allowing tenants to securely sync with the central control plane.
 
- **Maintenance & Updates:** The central control plane and signing infrastructure are maintained by **GitLab Infrastructure**. **Dedicated Ops** manages Switchboard and per-tenant proxies, ensuring controlled rollout, version compatibility, and SLA compliance. **Tenant Admins** are responsible for managing local change approvals, caching policies, and connectivity windows under their compliance framework maintaining regulatory control.

```mermaid
sequenceDiagram
    participant FGCS as Central Feature Gates Control Plane
    participant Switchboard as Switchboard (Ops Control Layer)
    participant Proxy as Local Gate Proxy (Per Tenant)
    participant SDK as GitLab Service SDKs (Rails, Gitaly, etc.)

    FGCS->>Switchboard: Sync feature gate definitions (signed configs)
    Switchboard->>Proxy: Push per-tenant configuration bundle (signed)
    Proxy->>SDK: Serve gate states locally via API or cache
    SDK->>Proxy: Query gate state
    Proxy-->>SDK: Return gate evaluation (ON/OFF/Rules)
    SDK->>Proxy: Report metrics
    Proxy->>Switchboard: Periodic metrics sync (aggregated)
    Switchboard->>FGCS: Periodic meta data sync (aggregated)
```

## Framework Pillars

### Automated & Standardized Workflows

Feature Gates enforce mandatory gating as an integral part of every feature's lifecycle. This is ensured during feature inception via a new mandatory development stage called **Discovery** in our [Experimental, Beta, and Public Availability workflow](https://docs.gitlab.com/policy/development_stages_support).

In the gate-driven development workflow, all features would start at the **Discovery** phase where all gates are disabled by default. Advancement between workflow stages is automated and conditional on meeting predefined criteria (e.g., test results, performance,..) ensuring that only validated, production-ready features reach broader audiences, reducing the risk of regressions and incomplete launches.

The following chart explains the Feature Gates development workflow:

  ```mermaid
  flowchart TD
    Start([Start: New Feature]) --> Discovery[Discovery]
    
    Discovery --> Decision{Feature<br/>Complexity?}
    
    Decision -->|Complex| Experiment[Experiment]
    Decision -->|Simple| Public[Public Availability]
    
    Experiment --> Beta[Beta]
    Beta --> Public
    
    Public --> End([End: Released])
    
    %% Styling
    style Start fill:#f9f,stroke:#333,stroke-width:2px
    style Discovery fill:#663399,color:#fff,stroke:#333,stroke-width:2px
    style Experiment fill:#7d3f98,color:#fff,stroke:#333,stroke-width:2px
    style Beta fill:#8b4f9f,color:#fff,stroke:#333,stroke-width:2px
    style Public fill:#9966cc,color:#fff,stroke:#333,stroke-width:2px
    style End fill:#9f9,stroke:#333,stroke-width:2px
    style Decision fill:#ffd700,stroke:#333,stroke-width:2px
    
    %% Notes
    Discovery -.-> DiscNote[1.New stage introduced by Feature Gates workflow.<br/>2.Every feature begins here.<br/>3.Only available within predefined workflows for a safe rollout mechanism.<br/> 4.Gates are off]
    
    Experiment -.-> ExpNote[1.More gradual rollout.<br/>2.Opt-in mechanism.<br/>3.Preview of upcoming functionality is the core of development stages support policy.]
    
    Beta -.-> BetaNote[1.Wider testing phase with expanded user access.<br/>2.Opt-in mechanism.<br/>3.Final testing before release.]
    
    Public -.-> PubNote[1.Feature gate defaulted to ON.<br/>2.Available to all users.]
    
    Decision -.-> DecNote[Simple features can jump directly to Public Availability.]
    
    %% Style notes
    style DiscNote fill:#f9f9f9,stroke:#666,stroke-width:1px,stroke-dasharray: 5 5
    style ExpNote fill:#e6f3ff,stroke:#4169e1,stroke-width:1px,stroke-dasharray: 5 5
    style BetaNote fill:#f9f9f9,stroke:#666,stroke-width:1px,stroke-dasharray: 5 5
    style PubNote fill:#f9f9f9,stroke:#666,stroke-width:1px,stroke-dasharray: 5 5
    style DecNote fill:#ffebcd,stroke:#666,stroke-width:1px,stroke-dasharray: 5 5
  ```

#### How does this match to the monthly release?

Let's recap the process:

- When the monthly release is cut, the code for all gated merged features is included in the release, regardless of rollout stage.
- Feature gates control which features are visible or active:
  - Gates for new/incomplete features are OFF by default in the shipped release.

  - Only features that have completed the gating workflow ("Public Availability" or "GA") are enabled by default in releases - product decides on GA features.

  - Features in "Experiment" or "Beta" stages are only enabled to respective cohorts (e.g. internal staff, beta users) yet remain disabled by default for remaining cohorts in the release package unless promoted.

- Feature teams check that only completed, approved features are enabled by default.
- Progressive rollouts/partial enablement have no effect on the default gate state in the monthly release.

#### Interaction between Application and Feature Gates

1. A Developer uses the **Gate Management UI** or API to configure the gate of their feature. 
2. These settings are stored in the **Centralized Feature Gate Service**.
3. The merged code for the gated feature is deployed as per deployment pipelines to designated environments.
4. When a user accesses the GitLab application instance, the application's **Feature Gate SDK** makes a call to the **Local Gate Proxy**, fetching the state of the gate given the platform and environment context. The local proxy will fetch from **Centralized Feature Gate Service** as required. Note that self-managed instances will fallback to defaults instead.
5. The **Feature Gate SDK** uses the information received from  the **Centralized Feature Gate Service** to evaluate the gate state locally and cache it.
6. The application instance then decides whether to show the feature to that specific user using the **Feature Gate SDK**.

### Progressive & Guarded Rollouts

With the introduction of automated workflows, feature releases are now managed via progressive, cohort-based rollouts. This approach enables features to be incrementally exposed to targeted user groups -such as internal teams (dogfooding), beta testers, or randomized user cohorts-through beta programs, and controlled experiments. The process is tightly coupled with real-time monitoring and automated safeguards to ensure user impact is minimized.

#### How It Works

- **Cohort-Based Rollout** - A cohort is a specific, isolated group of users who are exposed to a feature based on a defined rule (e.g., all internal staff, all users in Cell X, or users who have explicitly opted into a Beta program). Each stage of the rollout workflow includes one or more cohorts. The framework uses targeting rules to advance rollout between cohorts until the feature has made it to all cohorts.
- **Incremental Rollout** - Rollouts begin with minimal exposure such as 1% of users, and are gradually ramped up in stages. The increase in exposure is governed by predefined rules and automated checks, allowing the team to quickly halt or reverse the rollout if issues arise.
- **Automated Safeguards and Immediate Rollback** - Feature Gates would continuously monitor key health metrics-such as error rate, latency, and resource utilization-using integrations with monitoring and alerting platforms (e.g., Grafana). If any metric were to exceed a pre-defined threshold, the feature gate system would automatically roll back (e.g. Kill switches) or scale down exposure, and notify the appropriate teams. **Thresholds and rollback rules** are configured by feature engineers directly in the feature gate management UI or configuration files. These can be static values or dynamic, based on historical baselines or statistical analysis. **SRE Teams** assist in defining, tuning, and enforcing these thresholds, leveraging their expertise in system health and reliability.

#### Rollout Across Deployment Environments

The rollout is managed independently of the code deployment schedule, treating each environment (e.g., staging-canary, production-canary, staging, production) as a distinct stage for a controlled feature rollout. This approach ensures the code is deployed first (e.g. gate off by default), and the feature is enabled later in a staged manner.

- **Interaction with Deployment Pipeline Tests:** - The gate rollout is contingent on the underlying code being stable:

  - **Tests Must Know Gate State:** - Automated tests must be explicitly aware of the feature gate states to verify application behavior under various gate states (on, off, fallback).

  - **Gate Waits for Tests:** - The gate rollout is a subsequent step in the overall workflow and must wait for the deployment pipeline's tests to succeed:
    - The Automated Workflows that control the progressive rollout are conditional on the CI/CD integration. This ensures the underlying code package has passed all basic environmental and functional tests before the feature gate begins its guarded rollout in the new environment.
    - Once tests pass and the code is deployed, the guarded rollouts phase begins. At this point, the gate is enabled for a small cohort, and the focus shifts from pipeline tests to live monitoring for guarded rollbacks based on health metrics.

  - **Triggering the Next Rollout Stage:** - The Centralized Control Plane monitors aggregated metrics (error rate, latency, etc.) coming from the current environment (e.g., staging-canary). Once these metrics are stable and meet all predefined success criteria for a set time, the gate's rollout for that environment is considered validated. This validation acts as the "gate has completed rollout" signal. The Automated Workflows then trigger the promotion of the feature gate's enablement policy to the next target environment (e.g., production-canary).

#### Automated Workflow Example

1. A new feature is deployed to 5% of users.
2. Predefined thresholds are set for critical metrics (e.g., error rate \< 1%, latency increase \< 100ms).
3. Monitoring tools continuously track these metrics in real time.
4. If a threshold is breached (e.g., error rate spikes to 1.5%), the feature gate system triggers an immediate rollback for all or affected cohorts on affected platforms, and sends alerts to engineering.
5. All rollout actions, threshold breaches, and rollbacks are logged for audit and future analysis.
6. Once the issue is addressed, the rollout can safely resume.

#### Dependencies

- Supporting controls (e.g. Observability, Metrics & usage instrumentation).

### Integrated Incident Response & Monitoring

The Feature Gates framework establishes a **feature-centric observability and incident response layer** across GitLab SaaS platforms. It connects **feature behaviour**, **configuration**, and **system health**, allowing incidents, triage, and rollbacks to be driven by *feature context* rather than isolated system metrics.

**Observability Strategy** - Currently each GitLab platform operates an independent observability stack to meet **privacy**, **compliance**, and **scalability** requirements. The framework layers on top of these existing stacks rather, implementing a **federated observability model** that connects feature-level insight through **standardized metadata** and **alert routing**, not raw telemetry.

| Platform                      | Observability Setup                                                | Data Control                  |
| ----------------------------- | ------------------------------------------------------------------ | ----------------------------- |
| **GitLab.com**                | Central multi-tenant observability stack                           | GitLab-managed        |
| **Dedicated (Commercial)**    | One observability stack per tenant                                 | GitLab-managed |

**Federated Aggregation Model** - Feature gate operates through local telemetry storage and global metadata aggregation::

| Layer                                    | What It Holds                                                                                       | Who Owns It                    | Purpose                                                                    |
| ---------------------------------------- | --------------------------------------------------------------------------------------------------- | ------------------------------ | -------------------------------------------------------------------------- |
| **Local Observability (Cell / Tenant)**  | Full metrics, traces, logs collected by Prometheus, Grafana, and Loki                               | GitLab SRE         | Deep debugging and performance insight                                     |
| **Alertmanager Routing**                 | Structured, rule-based alerts enriched with feature-gate metadata (ID, version, stage, severity)    | GitLab SRE       | Primary signal channel for real-time health and incident detection         |
| **Local Gate Proxy**                     | Lightweight feature analytics (activation counts, adoption metrics) + configuration health metadata | GitLab SRE  | Provides periodic summaries for product-level insight and long-term trends |
| **Central Control Plane** | Aggregated alert metadata, gate configurations, version history, correlation summaries              | GitLab Engineering / Product   | Global visibility, automated rollback, and cross-environment correlation   |

To ensure a **secure aggregation path** the framework enforces the following:

- **No raw telemetry leaves tenant boundaries** - Tenant/Cell's telemetry remains local; only structured alert metadata and feature analytics summaries are exported.
- **Standardized alert ingestion** - Feature-related alerts are routed to the control plane through **Alertmanager webhooks**, following the same routing tree used for `.com` and Dedicated.
- **Controlled, schema-validated data exchange** - The control plane accepts only signed, schema-validated metadata (e.g., gate ID, environment, version, severity).
- **Anonymized and auditable** - All metadata excludes PII and customer identifiers; events are logged in control plane with audit trail continuity.

**Core Capabilities**

- **Guarded Rollouts & Kill Switches** - Rollouts are bound to **alert thresholds** and **feature health**. Auto-rollbacks and kill switches allow instant disablement of problematic gates, without redeployment. Operational controls (e.g., disabling a Sidekiq worker) can also use the same gate model — simply as **ops gates** with no rollout rules.

- **Contextual Gate State Tags** - Instead of logging every gate state on every log line, only the states of **directly relevant feature gates** are logged as tags or metadata with error/exception events and key rollout changes. This dynamic tagging ensures critical context is available for diagnosis:
  - For feature-specific errors, the state of the guarding gate (and its direct dependencies) is included.
  - For global incidents, states of predefined **high-impact, recently changed, or potentially problematic gates** are captured.

**Standard Dashboards & Alerts** - The framework registers **standardized dashboard panels and alerts** for the following dimensions:

- **Health:** enablement state, rollout progress, configuration freshness
- **Performance:** latency, error rate, resource consumption, Apdex
- **Environment comparison:** staging vs. production, canary vs. main
- **Business impact:** adoption, activation rate, usage analytics

  **How does it work?** - Each feature gate automatically emits **self-describing telemetry** through standardized metrics including gate metadata and thresholds. Observability stack now leverages **metric-driven visibility** — allowing dashboards and alerts to adapt dynamically to the live state of feature gates across environments:

  - **Templates Deployment** - Templates stored in runbooks as centralized assets — version-controlled, reviewed, and are part of the observability infrastructure deployment pipeline that already manages observability stack configuration.

  - **Metric Emission (Application Layer)** - Each application service emits metrics containing feature gate metadata:
    - metadata in labels (feature gate name, feature category, rollout stage)
    - thresholds (alert & rollback thresholds)
    - Throuput, error and apdex metrics with the relevant information

  - **Dynamic Dashboards (Visualization Layer)** - Dashboards reference these emitted metrics using label filters. Panels automatically populate with live data for any gate — no need for compile-time configuration or redeployment.

  - **Reusable Alert Templates (Alerting Layer)** - Alert rules are label-aware, evaluating thresholds from metric labels or the control plane metadata.

  This appoarch enables us to create [aggregation sets](https://gitlab.com/gitlab-com/runbooks/-/blob/81250cbf55d6461578cbd769bee6a1cb55d062df/metrics-catalog/README.md?plain=1#L133) to receive these metrics, add alerts based on the thresholds, and provide dashboards with configurable feature gate filters to display this information without having to deploy dashboards every time.

**Intelligent Alerting & Correlation** - Alertmanager serves as the **primary alert transport**, while the **Correlation Engine** in the control plane acts as the **reasoning layer** that interprets structured alerts from across tenants, rings, and environments.

- **Local detection** - Observability stack triggers alerts (e.g., `ai_code_suggestions_error_rate > 1%`) enriched with gate metadata:

   ``` bash
   feature_gate_id="ai_code_suggestions"
   rollout_stage="beta"
   environment="production"
   severity="critical"
   ```

- **Alert routing** - Alertmanager delivers alerts to Slack, PagerDuty, and control plane (via a webhook).

- **Global correlation** - The control plane **Correlation Engine** deduplicates, normalizes, and correlates alerts:

  - Identifies matching gate IDs and versions across multiple tenants.
  - Detects correlated degradation patterns.
  - Decides whether to freeze rollout, trigger rollback, or escalate.
  - This enables real-time, feature-centric monitoring without centralizing raw metrics.

- **Action & visibility** - When an error is detected locally and alert is routed to control plane, the following takes place:

  - Control plane updates global gate state and logs event context.
  - Global incident tooling (incident.io) receives a correlated incident.
  - Audit logs capture the alert trigger, decision, and resulting action.

**Error Correlation & Diagnostics** - In addition to **contextual gate state tags**, Feature gates uses the following mechanisms to establish consistent, lightweight correlation primitives across all telemetry types:

| Mechanism                   | Description                                                                                  |
| --------------------------- | -------------------------------------------------------------------------------------------- |
| **Auto-Annotations**        | Gate toggles automatically create Grafana/Kibana annotations for temporal correlation.       |
| **Configuration Snapshots** | Control plane records complete gate configurations at each rollout or change (GA, rollback). |
| **Audit Logs**              | Immutable records of all gate changes (who, what, when, where).                              |

In an **typical triage flow**, an engineer would do the following:

- Inspect error logs enriched with gate metadata.
- Review recent gate change events and audit trail.
- Compare configuration snapshots to confirm correlation.
- Roll back or adjust rollout in the control plane or local proxy.

**Example Correlation Flow**

- Local Prometheus in three Dedicated tenants fires alerts for `ai_code_suggestions` latency.
- Each tenant’s **Alertmanager** routes those alerts to:

  - Slack (feature team notification)
  - PagerDuty (on-call escalation)
  - Control Plane webhook (alert metadata)
- The **Correlation Engine** in the control plane detects a repeated pattern (same gate + version across tenants) and auto-pauses rollout.
- Control Plane updates with correlated trend and incident context.
- Incident tooling posts:

  > “Correlated error trend across Dedicated tenants – gate `ai_code_suggestions` v1.4 auto-paused globally.”

#### Dependencies

- Supporting controls (e.g. observability, metrics, and usage instrumentation).
- Integration APIs with incident management solutions.

### Built-in Product Analytics

Our goal is to move beyond simple activation metrics to understanding the **long-term business value** of new features. Feature Gates would achieve this by tightly integrating **cohort-based rollouts** with built-in analytics, transforming the rollout process into a structured, measurable experiment.

#### Impact on GitLab's internal teams and Customers

| Audience         | Impact of Cohort-Based Analytics |
| :--------------- | :------------------------------- |
| **GitLab Teams** | **Enables Data-Driven Rollouts** - Provides reliable, isolated data on feature performance, user engagement, and conversion rates, so teams can confidently stop, adjust, or accelerate a rollout based on real-world impact metrics, reducing time-to-market. |
| **Customers**    | **Consistent Experience** - Users assigned to a cohort are not subjected to the current traffic-based toggling, which can cause features to appear and disappear on page refresh throughout their session. |

#### How Cohorts Function Within Feature Gates

The framework would leverage cohorts to achieve both **engagement** and **conversion** goals:

**1. Engagement Impact (Increased Adoption)**
Cohorts allow for **gradual user exposure** to guide adoption strategically.

- **Strategic Guidance** - Features can be enabled first for users who are most likely to benefit, allowing Product Managers to measure discovery time and onboarding completion for that specific cohort.

**2. Conversion Impact (Optimized Journeys)**
Cohorts allow Product Managers to test which combinations of features and user journeys lead to better business outcomes.

- **Goal-oriented Cohorts** - Define cohorts around business objectives (e.g., free vs. trial users v. premium, or industry-based).
- **Isolation of Variables** - Isolated cohorts ensure that observed differences in conversion rates can be confidently attributed to the feature or journey under test.

#### Measuring Success with Cohort Data

Feature Gates would provide **auto-generated dashboards** with customized metrics that are tracked against each cohort, eliminating the need for separate instrumentation setup.

| Metric Category     | Key Cohort Metrics Tracked |
| :------------------ | :------------------------- |
| **Adoption**        | Percentage of users *in the target cohort* trying the new feature. |
| **Engagement**      | DAU/WAU/MAU, session duration, and discovery time within the exposed cohort. |
| **Conversion**      | Feature-specific conversion rates and funnel drop-offs (e.g., "Users in Cohort A complete the setup wizard 15% faster than Cohort B"). |
| **Retention/Churn** | Long-term weekly/monthly retention rates, showing the permanent impact of the feature on the exposed user group. |

### Streamlined Testing

The Feature Gates framework would simplify the testing process for features under development, ensuring robustness and reducing environment contamination via the following:

- **Configurable Features** - Feature teams should rely on using settings to represent configurations needed to customise a feature's behavior instead of using code toggles/flags, simply because flags are short-lived meanwhile settings are permanent and unique per user allowing different feature behaviours to be tested in isolation.

- **Environment Scoping** - Feature gate changes are scoped to individual environments (e.g., staging, CI test environments, preproduction), based on explicit configuration by engineers. When setting up a feature gate, engineers specify which environment the gate should apply to-either through configuration files, environment variables, or centralized management UI. This ensures that enabling or disabling a gate for testing in one environment does not impact production or other parallel environments, providing safe and isolated testing and rollout.

- **Ad-Hoc Test Environments namespaces** - Using the feature gates SDK, engineers can programmatically create dedicated, temporary test environment namespaces (or contexts) for automated tests. Each test or test suite generates a unique namespace, allowing it to define and manipulate feature gate states in complete isolation from production and other tests. These namespaces are managed logically within the feature gate service and do not require any additional physical infrastructure. 
  
  During the test run, only the specific test runner or CI process has access to its ephemeral namespace, ensuring that gate state changes are scoped exclusively to that test and invisible to others. After the test completes, the namespace and its gate state are automatically cleaned up, preventing state leakage or cross-test contamination.

#### Integration with GitLab's Testing Approach

The Feature Gates testing methodology is designed to fit seamlessly into and improve GitLab's existing testing tiers and across all development stages.

- **Development** - This aligns with **Unit and Local Integration Testing** by providing developers with immediate, isolated feedback:

  - **Offline Mode:** Developers can use **mock configuration files** to simulate gate states for unit tests, requiring no external dependencies and ensuring rapid local development.
  - **Online Mode:** For integration tests, developers connect to a **sandboxed environment** to set and verify actual gate states, ensuring the interaction with the control plane is correct before merging code.
  - **Fallback Validation:** The system mandates explicit testing of **fallback scenarios** (e.g., if the gate server is unreachable) and all possible gate states (enabled, disabled, custom percentages), promoting robust code.

- **Continuous Integration** - This significantly enhances the **CI Test Pipeline** by enabling parallel execution and eliminating state leakage:

  - **Parallel Test Isolation:** The framework uses **environment scoping** and **ad-hoc test environment namespaces** to isolate tests. Each test or test suite gets a unique, temporary namespace in the feature gate service, allowing it to define and manipulate its gate state **without impacting other parallel tests**.
  - **Comprehensive Verification:** Engineers can verify application behavior under various gate states, simulate edge conditions, and test fallback scenarios during the pipeline run.
  - **Traceability:** Test reports capture the exact feature gate configuration and environment context used for each test, which is critical for debugging failures by connecting them to specific gate states.

- **Staging** - The framework resolves the long-standing problem of contamination in shared environments like Staging, which is crucial for **End-to-End (E2E) testing** using **Cohort-Based Testing**. This method relies on **user identity/cohort membership** to achieve both reliable isolation and comprehensive test coverage.
  
  - **Test Isolation and Reliability** - The framework enables the feature based on the identity of the user running the test:

    - **Test User:** During test setup, the automated test would be configured to use a **test user** that is explicitly tagged in the Feature Gate system with a unique, staging-exclusive cohort ID (e.g., `staging-team-A-exp1`).
    - **Targeted Activation:** When the test runs, the Feature Gate SDK resolves the gate state by querying the system to find out if the user running this test part of the desginated cohort e.g. (e.g., `staging-team-A-exp1`).
    - **Result:** The feature is active **only for that test user**. This allows multiple teams to run parallel E2E tests for different in-development features simultaneously on the same Staging environment without interference.

  - **Simulation and Coverage** - This method ensures we can fully test the required code paths:

    - **Positive Test Case:** The test is run with a staging user **in the cohort** to verify the new feature's functionality is correct.
    - **Negative/Legacy Test Case:** The test is run with a staging user **outside the cohort** to verify the legacy code path remains correct and that the new feature is not inadvertently leaking.

### Lifecycle Automation & Accountability

#### Gate Creation and Configuration

Feature Gates would be created early in the development process (e.g. discovery phase) by engineers through the UI or API. Automated bots may also suggest or pre-populate gate configurations based on new merge requests such as:

- Name, description, feature category, and expiry date
- Dependencies between gates (e.g. to be shown in a dependency graph)
- New gates start disabled by default

Dashboards and reports in the management UI would provide visibility into gate status, usage, ownership, and lifecycle events.
    
#### Gate Cleanup

Gates would be checked every release cycle for expiration. Cleanup MRs would be automatically created for ones that expired or fully rolledout, removing code references and tag the owning group.

##### Process

- Teams have 2 weeks to review and merge cleanup MRs
- Escalation: leadership of the stage → department → VP
- Department leadership can approve extensions due to priority changes or incidents

Once MR approved and merged, the gate gets deleted from the system.
  
#### Gate Ownership

Using feature category, feature gate ownership (e.g. group & stage) can be deducted using the handbook as a SSoT . In case feature groups change function or get dissolved, groups need to take a deliberate action on what to do with a feature category and respective gates accordingly: transition it to another group, put it in maintenance mode (with a new group owning), or remove it entirely.

### Security & Governonace

- Using feature gates' role-based permissions, we'd be able to govern who can do what in which environments.

- Example of roles and access level for environment:

  | Role                                         | Permissions                                                            |
  | -------------------------------------------- | ---------------------------------------------------------------------- |
  | **Developer**                                | Create and edit gates in *dev/staging*                                 |
  | **SET**                                      | Create and edit gates in *staging* and view *production* status        |
  | **Feature groups**                           | Toggle gates in *production* and manage rollout percentages            |
  | **Admin / Security**                         | Manage roles, audit logs, and gate ownership                           |
  | **Observer**                                 | Read-only access to gate status and metrics, e.g. Release Manager      |
  
  | Environment | Restrictions                          |
  | ----------- | ------------------------------------- |
  | Dev         | All devs can create & toggle          |
  | Staging     | Anyone can toggle                     |
  | Production  | Feature groups can toggle             |

- Example of operational workflows and the different roles:

  - Standard Gate Lifecycle
      1. **Creation**: Feature developer creates via Feature Gate platform
      2. **Review**: Product Manager approves rollout plan
      3. **Deployment**: Automated deployment through CI/CD
      4. **Activation**: Automated rollout based on rules
      5. **Monitoring**: Automated alerts for gate state changes
      6. **Cleanup**: Scheduled cleanup with Product Manager and EM confirmation

  - Emergency Procedures
      1. **Incident Detection**: SRE/Infra/RM identifies gate-related issues
      2. **Immediate Response**: Emergency rollback manual or automated using rules
      3. **Escalation**: Product Manager notified for business impact assessment
      4. **Resolution**: Coordinated fix with Feature developer, EM, SRE and Release Manager
  
- Logging feature gate state change would eliminate the need for rollout issues.  

- Gate state change notifications would be sent to owning and relevant groups and stakeholders (e.g. release managers, SRE, etc) in configured channels (e.g. Slack).

### Cell-architecture Support

The Feature Gates framework fundamentally resolves the synchronization and consistency issues faced by the current feature flag system in a Cell architecture by **decoupling feature state from the application's database, and tightly integrating version-awareness into the rollout logic.**

#### Decoupling and Resilience

The architecture utilizes a decentralized enforcement model to ensure each Cell is operationally autonomous for feature evaluation:

- **Centralized Control Plane** - The service is the single, global source of truth for all gate definitions, policies, and rollout rules, and is **decoupled from the main application monolith**.
- **Local Gate Proxy** - Each **Cell** hosts its own dedicated **Local Gate Proxy**. This proxy caches the signed feature gate configurations locally, allowing the Cell's SDKs to interact **only with their local proxy** for high-performance, fault-tolerant gate lookups. This eliminates the need to constantly query a global shared database, addressing the existing synchronization and consistency problems.

#### Rollout Granularity and Automated Inclusion

Rollout control is targeted at the **Ring** level, preventing the need for engineers to micromanage individual Cells:

- **Ring as the Unit of Customization** - The **Automated Workflows** and gradual rollouts primarily target the **Ring ID** (or user cohorts within that Ring). This abstracts the growing number of individual Cells away from the engineer, ensuring that policies are enforced consistently across all identical Cells within a given Ring.
- **Automated Inclusion** - When a new Cell is created and added to an existing Ring, it automatically inherits that Ring's current feature gate policy and rollout stage.
- **Drift Handling** - A Cell only receives specific, individual gate management if an incident forces it into a dedicated maintenance Ring. This process manages the temporary, necessary deviation from the standard Ring policy for stabilization:

  - **Incident Detection and Isolation** - The process begins with incident detection via the local observability stack. SRE intervenes by making a change in the central infrastructure configuration to move the problematic Cell into a Maintenance Ring, isolating its configuration state.
  - **Context Update** - The Centralized Control Plane is notified of this Ring change via an event or a configuration poll from the infrastructure source of truth. The service processes this event, recognizing the Cell's environment context has shifted from its standard Ring (e.g., Ring C) to the restrictive Maintenance Ring.
  - **Override Configuration Push** - The Centralized Control Plane activates its highly restrictive policies for the Maintenance Ring (e.g., setting non-essential features to OFF). It generates a temporary, unique, Cell-specific configuration bundle containing these overrides.
  - **Policy Enforcement and Stabilization** - This unique bundle is pushed to the affected Cell's Local Gate Proxy. The Cell's application immediately enforces this override upon the next gate lookup (e.g., enabling Kill Switches), stabilizing the service without requiring a code deploy. Once the Cell is stable, moving it back to its standard Ring automatically causes the Local Gate Proxy to revert to the standard Ring policy.

#### Version Discrepancy Control

Given that Cells in Rings could vary in GitLab versions, the system must treat the **GitLab Application Version** as a core dimension for both targeting and incident correlation:

- **Version Reporting as Context** - The Local Gate Proxy within each Cell must include the Cell's current application version in all aggregated metrics and metadata pushed to the control plane.
- **Regression Safety** - The **Correlation Engine** within the control plane uses this version tag to enforce safety and prevent regressions:
  - If a feature regression is detected in a Cell running version `V1`, the control plance can automatically enforce the gate state as `OFF` for the entire `V1` version segment globally. This ensures no other Cell running that vulnerable version receives the problematic feature.
  - Rollout policies can be defined using version predicates (e.g., "Enable feature X for Ring B only if app version is `> V1.0`"), tying feature enablement to proven code stability.

### Integration with GitLab SaaS
   
- The new [feature development workflow](https://docs.gitlab.com/policy/development_stages_support) would provide a consistent, unified experience for delivering preview functionality on SaaS platforms:

#### GitLab Multi-tenant SaaS (GitLab.com)

- All stages would be supported on multi-tenant SaaS.
  
- **Workflow:**
  - Workflow 1:
    > GitLab Controls Instance Features → Group Owners Enable → Project Maintainers Configure → Users Opt-in
  - Workflow 2:
    > GitLab Controls Instance Features → Organization Owners Enable → Users Opt-in
  - GitLab would control which features to be available via a **tiered enablement model**, example:
    - **Group Level:**
      - Group owners can enable specific features for their projects, example:       

        ```bash
        Group > Settings > General > Advanced Features (NEW)
        ├── Beta Features Program
        │   ├── [ ] Enable beta features for this group
        │   └── Select specific beta features:
        │       ├── [ ] Feature A (Beta)
        │       └── [ ] Feature B (Beta)
        └── Experimental Features Program
            ├── [ ] Enable experimental features (Ultimate only)
            ├── Warning: Experimental features may change or be removed
            └── Select specific experimental features:
                └── [ ] Feature C (experimental)
        ```

    - **Project Level:**
      - Project owners can enable specific features for their projects, example:       

          ```bash
          Project > Settings > General > Feature Programs
          ├── Inherit from group: [Group Name] ✓
          └── Override settings:
              ├── [ ] Disable beta features for this project
              └── [ ] Disable experimental features
          ```      
    
    - **User Level:**
      - Users can opt-in to specific features in their preferences, example: 

          ```bash
          User > Preferences > Feature Preferences
          ├── Beta Features (if enabled by group/project)
          │   ├── [ ] New merge request UI (Beta)
          │   └── [ ] Advanced code search (Beta)
          └── Experimental Features (if enabled)
              └── [ ] AI code suggestions (Experimental)
          ```

- Users can opt-in for Experimental and/or Beta features, but they can be disabled globally in case issues arise or incase of exceeding defined SLAs.

#### GitLab Dedicated

- All stages would be supported except **Discovery** and **Experimental**.

- **Workflow:**
  > Switchboard (Instance Admin) → Feature Availability → GitLab Instance → Admin Panel (Feature Gates) → Organisation Settings/ Group Settings/ User Settings/Project Settings
      
  - Since **Switchboard** serves as the primary connection between internal tenant operators and GitLab Dedicated tenant instances, it would be the logical place to manage feature availability at the instance level using a **two-tier enablement model**:
        
    - **Tier 1 - Instance Level (via Switchboard):**
      - Customer Instance Admin would enable feature availability categories in Switchboard. 
      - New section: "Admin Area > Settings > Feature Availability" with the following options:
        - Production features only (default)
        - Production + Beta features (New)
      - This acts as a "master switch" for what appears in the GitLab admin panel

    - **Tier 2 - Feature Level (via GitLab Admin Panel):**
      - Once enabled in Switchboard, individual features would appear in the GitLab instance's admin panel.
      - Instance admins could then selectively enable specific features.
      - Features would be clearly marked with badges: Beta, or GA.

    - The rest (e.g., Group Settings /User Settings/Project Settings) would follow a similar approach as with multi-tenant SaaS.

  - Customers can opt-in for Beta features via admin panel, but also admins can disable them in case issues arise and auto rollback can also be configured in switchboard incase of exceeding defined SLAs.

#### General Development Guidelines

- Flags belonging to Feature gates will be removed after 100 % rollout and pre-defined stability period to accomodate for adoption period per platform.
  
- It's up to the development team to define what is the correct actor for each feature, it could be a user, a project, a group, an organization, or the whole instance. This will enable us to develop a set of cascading controls where from the instance admin, down to the single user, a given feature preview could be enabled or not.
  
- Here is a wireframe of a possible "Feature Preview" admin page, where the instance administrator selects a features channel (e.g. stable, beta, or experiment) and a list of toggles is displayed to select what they want to enable. Based on the admin choices, a similar page will be available for other actors:

    ![feature_preview](/images/engineering/architecture/design-documents/feature_gates/feature_preview.png)

#### Dependencies

- Admin panel: Feature configuration UI.
- Organization, Project and User settings: Feature configuration.
- Operator driven Feature configuration: Dedicated Commercial & Gov.
- Aligned rollout process with clear ownership.
- Supporting controls (e.g. Observability, Metrics & usage instrumentation).

### Feature Gates In Practice - Examples

#### Scenario 1: A new feature without any preview stage - Multi-tenant SaaS

- If we have a feature that will not require a preview stage (Experiment or Beta), it will begin in the Discovery stage with an assigned feature gate.

- In this workflow, the feature gate acts as a simple control to enable a feature.

- **Workflow:**  
    1. In the first rollout, the gate will be OFF.
    2. When the development team is ready to validate the feature, they will enable it selectively for themselves and their PM.
    3. The feature may or may not require adjustments. When ready, they will enable it for all GitLab team members.
    4. The feature may or may not require adjustments. When ready, they will enable a gradual rollout that will safely increase the functionality exposure to our users.
    5. When the feature hits a full rollout and is stable for a while, it can be defaulted to ON and later the gate is removed from the codebase. Effectively moving the feature to the Public Availability stage.

#### Scenario 2: A new feature with Experiment and Beta - Multi-tenant SaaS

- Some features require a longer development time and benefit from early feedback from interested users without affecting the stability of customers not interested in these features.

- **Workflow:**
    1. In the first rollout, the gate will be OFF.
    2. When the development team is ready to validate the feature, they will enable it selectively for themselves and their PM.
    3. The feature may or may not require adjustments. When ready, they will enable it for all GitLab team members. 
    4. As we work on improving the new feature, the development team and their PM will decide when the feature should be moved to the Experimental stage.
    5. When the feature is set to Experimental, it will show up in the feature preview panel according to the decision made in the hierarchy of controls (instance admin > organization > group > user).
    6. Customers can opt-in and provide feedback according to the outlined [process](https://docs.gitlab.com/policy/development_stages_support).
    7. As the team keeps working on the feature and the feedback, it will move to Beta and later to Public Availability.

#### Scenario 3: A new feature with Beta - Dedicated

- **Workflow:**
  1. In the first rollout, the gate will be OFF.
  2. When the development team is ready to validate the feature, they will enable it selectively for themselves and their PM.
  3. The feature may or may not require adjustments. When ready, they will enable it for all GitLab team members. 
  4. As we work on improving the new feature, the development team and their PM will decide when the feature should be moved to the Beta stage.
  5. The Customer's instance Admin enables feature category in Switchboard (e.g. Opt-in action).
  6. Configuration deploys to tenant (immediate or maintenance window).
  7. The customer's instance admin sees new features in Admin Panel (Feature Preview).
  8. The Customer's instance admin selectively enables desired features.
  9. Features become available to end users with appropriate non-GA warnings.

## Success Metrics

The following are proposed success metrics to measure how effective the feature gates framework is:

### Quantitative Metrics (Data-Driven)

- **Deployment and rollout metrics**:

  - **Deployment frequency**: how often we deploy features behind gates (higher shows more agility).
  - **Time to market**: how quickly features go from development to users (shorter is better).
  - **Controlled rollout usage**: percentage of deployments using gradual rollouts (higher shows better risk management).

- **Risk and recovery metrics**:

  - **Rollback speed**: how quickly we can turn off problematic features (faster is better).
  - **Error rates**: incidents after enabling features via gates (fewer shows better quality).

- **System efficiency**:

  - **Gate lifecycle**: how long gates stay active (shorter shows cleaner code).
  - **Performance impact**: overhead from gate checks (minimal is better).

  - **Governance metrics**: number of stale/unused gates.

### Qualitative Metrics (Feedback-Based)

- **Developer Experience**: surveys and feedback on ease of use, e.g. developers should feel enabled, not burdened.
- **Product Team Autonomy**: non-technical teams can manage features independently, e.g. PMs should be able leverage feature gates without engineering help.
- **Customer Satisfaction**: tacks NPS, feedback, and support tickets, e.g. smooth rollouts would result in fewer disruption complaints.

## Requirements Correlation

**Release Safety & Quality**

- **Guard monthly releases:** Mandatory gating and staged workflows ensure only completed, approved features are released to customer.
- **Support multi-cell deployment:** Gates can be managed independently for each cell, allowing controlled and gradual feature rollouts across multiple, distributed environments.

**Incident Response & Recovery**

- **Accelerate incident resolution:** Instant gate toggling (e.g. Kill switches) and monitoring integrations enable rapid issue isolation and rollback.
- **Ensure system resilience:** Decoupled control plane and SDK caching allow gates to function even during outages.

**Compliance & Governance**

- **Meet regulatory requirements:** Role-based access and full audit trails ensure compliance and traceability for all gate changes.

**Operational Excellence**

- **Automate deployments at scale:** Automated workflows and CI/CD integration streamline safe, large-scale rollouts.
- **Democratize feature management:** Intuitive UI and permissions let teams independently manage gates without engineering bottlenecks.

**Development Productivity & Analytics**

- **Simplify feature testing:** Gates support environment simulation and parallel test isolation for efficient, comprehensive testing.
- **Empower Dedicated operations:** Dedicated operators gain direct control over feature management, including access to beta features and emergency kill switch capabilities.
- **Enable data-driven rollouts:** Built-in analytics and dashboards track feature adoption, engagement, and impact.

## Conclusion

Feature Gates empower GitLab to deliver features safely and efficiently at scale. By uniting automation, governonace, and monitoring, this framework supports rapid innovation, reduces risk, and ensures consistent, reliable releases.

## References

- [Feature Flags Survey results](https://docs.google.com/document/d/1eQuUTiiM8PzFs--NDgOacOa6m9Sqwh5A9sHvWsTMfnI/edit?tab=t.0#heading=h.7fhqmltt32dl)
- [Feature Gate research](https://docs.google.com/document/d/1dd2vo-drmZPrsIk5wUdRmXvIP_AdPjtjk63j4MzLX70/edit?tab=t.aku1f7yj1wwl)
- [Feature Gates](https://docs.google.com/document/d/19DCi1pTeiNKQPGX1Q0GwZDXbTi5G22IDvB8C0P3nFhg/edit?tab=t.0#heading=h.pcd43qwybjob)
- [Beyond Feature Gates](https://docs.google.com/document/d/1yqyXcqw21a4hYZjQvjjYm6N_wYb3zY4-UuuD0z3gl6U/edit?tab=t.0#heading=h.gouqe6g6xhle)
- [Feature flags - product feature](https://docs.gitlab.com/operations/feature_flags/#:~:text=GitLab%20implements%20a%20single%20backend,for%20various%20languages%20and%20frameworks.)
- [Feature flags in the development of GitLab](https://docs.gitlab.com/development/feature_flags/)
