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

This blueprint introduces feature gates, a broader framework that would transform feature management from a tactical development utility into a strategic business enabler with better control over rollouts and incident management.

## Out of Scope

- Implementation details, system architecture, and SDK APIs will be addressed in follow-up technical documents along with execution plan and timeline.
- Existing feature flags in the codebase will not be migrated automatically to the new Feature Gates solution. They will be assessed by the owners and either be removed entirely if expired or not used, converted to settings by the [Project Zero Console](https://gitlab.com/groups/gitlab-com/gl-infra/-/epics/1426) or be replaced by gates as per the guidelines in this document.

## Motivation

GitLab's rapid growth has resulted in a portfolio of three major products deployed across diverse environments, supported by a feature flag solution managing over 700 active flags. Originally designed for a simpler architecture, this solution has not scaled with our business needs and technical evolution, limiting our competitive advantage in modern feature management and impeding our ability to deliver value efficiently and safely.

### The existing Feature Flag solution

- **Market Limitations**: The GitLab Dedicated product lacks access to progressive delivery, creating inconsistent experiences across our product portfolio.
- **Product Limitations**: The lack of integration between technical and business metrics undermines confident, data-driven rollout decisions, ultimately impacting product quality, and business performance.
- **Operational Burden**: 700+ manually managed flags consume engineering time while abandoned features accumulate as technical debt without clear ownership.
- **Compliance**: Improved user management  and audit logs to simplify compliance workflows.
- **Technical Lock-in**: Ruby-only implementation excludes Go/Python/JS services, and monolithic coupling blocks expansion to new architectures.
- **Business Impact**: Manual flag coordination consumes engineering time, product teams lack usage data for decisions, and Dedicated customers don't have the same capabilities as .com users. As we scale, we need better tooling to manage features efficiently and meet compliance requirements.

## Objectives

Empower GitLab teams to deliver safe, controlled, and data-driven feature releases across all product portfolios by eliminating operational bottlenecks, strengthening security and compliance, and supporting innovation at scale.

## Requirements

**Release Safety & Quality**

- **Prevent incomplete features from reaching production** in monthly releases through robust automated gating controls and gradual rollouts.
- **Support multi-cell deployment:** Enable package deployment to all cells with cell-by-cell feature activation.

**Incident Response & Recovery**

- **Accelerate incident resolution:** Integrate with monitoring tools to correlate errors with feature states and provide instant visibility during incidents.
- **Ensure system resilience:** Enable external control of feature gates independent of the GitLab monolith, ensuring features can be disabled even during system failures.

**Compliance & Governance**

- **Meet regulatory requirements:** Provide complete audit trails of all gate changes with role-based access controls to satisfy compliance standards.

**Operational Excellence**

- **Automate at scale:** Support GitLab's auto-deployments with automated workflows that trigger gate state changes based on predefined success criteria.
- **Democratize feature management:** Provide intuitive self-service tools allowing any team to create, configure, and retire feature gates independently.

**Development Productivity & Analytics**

- **Simplify feature testing:** Enable comprehensive testing across different gate configurations, manage inter-feature dependencies, and provide full observability of feature behavior.
- **Empower Dedicated operations:** Enable controlled access to beta features and give Dedicated operators kill-switch capabilities for rapid response to customer-impacting issues without requiring code deployments.
- **Enable data-driven rollouts:** Track user engagement, conversion rates, and custom metrics for better decision making.

## Proposal

**Feature Gates** is a framework for feature rollout and access control across all GitLab environments and offerings. Evolving beyond tactical feature flags, it integrates feature management with **governance, automation, monitoring, and analytics**.

The framework is designed to meet modern software delivery needs-including multi-cloud, multi-cell architectures, and complex product portfolios. Be it new features or substantial changes, enhancements, or refactorings to existing GA features, the framework is set to manage the rollout progressively -while ensuring **stability, scalability, and compliance**. 

### Key Characteristics

- **Centralized Control Plane:** A resilient, standalone service manages all gate definitions, rollout rules, and access controls, decoupled from the main application.
- **Multi-language SDKs:** Lightweight clients for Ruby, Go, Python, JavaScript, and more, ensuring consistent gate evaluation across diverse services and environments.
- **Comprehensive APIs & UI:** Rich management interfaces for self-service gate creation, configuration, and monitoring, supporting both automated and manual workflows.
- **Automated Workflows:** Standardized development and release workflows with built-in safety checks, staged rollouts, and lifecycle automation.
- **Advanced Governance:** Role-based permissions, audit trails, and ownership tracking for all gates, supporting regulatory compliance and operational excellence.
- **Integrated Monitoring & Analytics:** Real-time dashboards and alerting to track feature health, adoption, and impact, enabling data-driven decision making and rapid incident response.
- **Cell and Ring Awareness:** Native support for multi-cell deployments and ring-based rollouts, minimizing blast radius and enabling progressive delivery within complex distributed architectures.

### Deployment Model

**Centrialised-first Model** - A single global service (FGCS) managed by GitLab, acts as the authoritative control plane for all connected environments. Local proxies cache and evaluate gates, but all definitions, signing, and updates originate from the same central service.
This applies for GitLab.com, Dedicated Commercial, non-air-gapped Government, connected Self-managed deployments.

Air-gapped installations (where customers demand or require it) are out of scope in this model, those instances (e.g. air-gapped self-managed and Dedicated Gov) will fall back to packaged/default gate values.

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

%% --- DEDICATED COMMERCIAL ---
subgraph DedicatedComm["🔐 GitLab Dedicated – Commercial"]
    direction TB
    SW[(Switchboard<br/>Ops Control Layer)]:::infra
    ProxyTenant[(Local Gate Proxy<br/>per Tenant)]:::infra
    SDKsComm[(Feature Gate SDKs<br/>Tenant Services)]:::client
    SW --> ProxyTenant --> SDKsComm
end

%% --- DEDICATED GOV (CONNECTED) ---
subgraph DedicatedGov["🏛️ GitLab Dedicated – Public Sector (Connected Mode)"]
    direction TB
    GovProxy[(Local Gate Proxy<br/>Controlled Connectivity)]:::infra
    SDKsGov[(Feature Gate SDKs)]:::client
    GovProxy --> SDKsGov
end

%% --- SELF-MANAGED (CONNECTED) ---
subgraph SelfManaged["🏠 GitLab Self-managed (Connected)"]
    direction TB
    SMProxy[(Local FGCS / Proxy<br/>Connected Mode)]:::infra
    SDKsSM[(Feature Gate SDKs)]:::client
    SMProxy --> SDKsSM
end

%% --- AIR-GAPPED (OUT OF SCOPE) ---
subgraph AirGapped["🚫 Air-gapped / Offline (Out of Scope)"]
    direction TB
    LocalFGCS[(Local FGCS Instance<br/>Manual Manifests / Packaged Configs)]:::core
    SDKsAir[(Feature Gate SDKs)]:::client
    LocalFGCS --> SDKsAir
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
FGCS -->|Controlled Sync e.g. mTLS - Signed| GovProxy
FGCS -->|Optional Sync e.g. mTLS - Signed| SMProxy
FGCS -->|Sandbox Configs| LocalDevFGCS
%% Note: Air-gapped FGCS instances operate offline with no sync

%% --- STYLES ---
classDef core fill:#2563eb,stroke:#1e3a8a,color:#fff,stroke-width:2px;
classDef infra fill:#fcd34d,stroke:#92400e,color:#000;
classDef client fill:#fef9c3,stroke:#78350f,color:#000;
classDef data fill:#a5b4fc,stroke:#312e81,color:#000;

```

| Deployment Type                      | Proposed Topology                                                                                                                                                        | Maintenance & Updates                                                                             |
| ------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------- |
| **GDK / Development**                | Local, ephemeral FGCS instance (containerized or namespace-scoped) running alongside the GDK installation for safe local testing.                                            | Maintained automatically by CI or developer environments; updated continuously from main branch.      |
| **GitLab.com (SaaS)**                | Global FGCS deployed on independent GitLab-managed infrastructure. Local **Gate Proxies** per Cell cache and serve feature states for performance and fault tolerance.       | Managed and updated by GitLab Infrastructure through continuous delivery.        |
| **GitLab Dedicated – Commercial**    | Central FGCS pushes **signed, tenant-scoped bundles** via **Switchboard** to each instance. Each tenant operates a **Local Gate Proxy** serving SDKs and collecting metrics. | FGCS maintained by GitLab Infra; Switchboard and tenant proxies managed by Dedicated Ops.             |
| **GitLab Dedicated – Public Sector (non-air-gapped)** | **Connected Gov mode**: tenant allows tightly controlled outbound connectivity (mTLS, IP whitelist, SSO+approval). Central FGCS syncs signed bundles; local cache & policies apply.             | Central FGCS managed by GitLab Infra; tenant operators manage local policy, change control and caching.                                                               |
| **Self-Managed (non-air-gapped)**                     | **Connected self-managed mode**: self-managed instances optionally connect to Central FGCS (+ mTLS, signed configs) for live gate updates. If connectivity unavailable, local fallback applies. | Central FGCS signs configs; updates shipped live when connected. Customer admins maintain instance and local overrides; release bundle still available for offline upgrades. |

Supporting air-gapped installations would require each tenant/instance to run its own autonomous FGCS instance, federated through schema consistency and optional metadata exchange.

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

%% --- DEDICATED COMMERCIAL ---
subgraph DedicatedComm["🔐 GitLab Dedicated – Commercial"]
    direction TB
    SW[(Switchboard<br/>Ops Control Layer)]:::infra
    ProxyTenant[(Local Gate Proxy<br/>per Tenant)]:::infra
    SDKsComm[(Feature Gate SDKs<br/>Tenant Services)]:::client
    SW --> ProxyTenant --> SDKsComm
end

%% --- DEDICATED GOV ---
subgraph DedicatedGov["🏛️ GitLab Dedicated – Public Sector (Air-gapped)"]
    direction TB
    LocalFGCS[(Local FGCS Instance<br/>Offline Control Plane)]:::core
    SDKsGov[(Feature Gate SDKs)]:::client
    LocalFGCS --> SDKsGov
end

%% --- SELF-MANAGED ---
subgraph SelfManaged["🏠 GitLab Self-managed"]
    direction TB
    EmbeddedFGCS[(Embedded FGCS<br/>Packaged in GitLab Release)]:::core
    SDKsSM[(Feature Gate SDKs)]:::client
    EmbeddedFGCS --> SDKsSM
end

%% --- DEVELOPMENT / GDK ---
subgraph Dev["🧩 GDK / Development & Testing"]
    direction TB
    LocalDevFGCS[(Ephemeral FGCS<br/>Containerized / Namespace)]:::core
    SDKsDev[(Feature Gate SDKs<br/>Dev / CI)]:::client
    LocalDevFGCS --> SDKsDev
end

%% --- CONNECTIONS ---
FGCS -->|Signed Configs / API Sync| ProxyCell1
FGCS -->|Signed Bundles via Switchboard| SW
SW -->|Tenant Sync| ProxyTenant
FGCS -->|Manual Signed Manifests| LocalFGCS
FGCS -->|Packaged Configs| EmbeddedFGCS
FGCS -->|Sandbox Configs| LocalDevFGCS

%% --- STYLES ---
classDef core fill:#2563eb,stroke:#1e3a8a,color:#fff,stroke-width:2px;
classDef infra fill:#fcd34d,stroke:#92400e,color:#000;
classDef client fill:#fef9c3,stroke:#78350f,color:#000;
classDef data fill:#a5b4fc,stroke:#312e81,color:#000;

```

| Deployment Type                                   | Proposed Topology (centralised-first)                                                                                                                                                      | Maintenance & Updates                                                                                                                                                    |
| ----------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |                                      
| **GitLab Dedicated – Public Sector (air-gapped)** | Fully isolated **Local FGCS instance** per environment. Feature gate bundles delivered as **signed YAML manifests** via secure, audited manual transfer.                     | Local FGCS operated by tenant or government operators; GitLab provides signed manifests and binaries. |
| **Self-managed (air-gapped)**                     | **Embedded FGCS** packaged with GitLab releases (Omnibus / Helm). Runs locally and evaluates gates offline; no dependency on Global FGCS.                                    | Maintained by customer admins as part of normal GitLab upgrades; updated with each release.           |

A federated FGCS deployment requires joint evaluation by compliance, product, and engineering teams to balance ROI, operational overhead, and compliance obligations before implementation.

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

1. A Developer uses the **Gate Management UI** to configure the gate of their feature. 
2. These settings are stored in the **Centralized Feature Gate Service**.
3. The merged code for the gated feature is deployed as per release pipelines to designated environments.
4. When a user accesses the GitLab application instance, the application's **Feature Gate SDK** makes a call to the **Centralized Feature Gate Service**, fetching the state of the gate given the platform and environment context.
5. The **Feature Gate SDK** uses the information received from  the **Centralized Feature Gate Service** to evaluate the gate state locally and cache it.
6. The application instance then decides whether to show the feature to that specific user using the **Feature Gate SDK**.

### Progressive & Guarded Rollouts

With the introduction of automated workflows, feature releases are now managed via progressive, cohort-based rollouts. This approach enables features to be incrementally exposed to targeted user groups -such as internal teams (dogfooding), beta testers, or randomized user cohorts-through beta programs, and controlled experiments. The process is tightly coupled with real-time monitoring and automated safeguards to ensure user impact is minimized.

#### How It Works

- **Cohort-Based Rollout** - A cohort is a specific, isolated group of users who are exposed to a feature based on a defined rule (e.g., all internal staff, all users in Cell X, or users who have explicitly opted into a Beta program). Each stage of the rollout workflow includes one or more cohorts. The framework uses targeting rules to advance rollout between cohorts until the feature has made it to all cohorts.
- **Incremental Rollout** - Rollouts begin with minimal exposure such as 1% of users, and are gradually ramped up in stages. The increase in exposure is governed by predefined rules and automated checks, allowing the team to quickly halt or reverse the rollout if issues arise.
- **Automated Safeguards and Immediate Rollback** - Feature Gates would continuously monitor key health metrics-such as error rate, latency, and resource utilization-using integrations with monitoring and alerting platforms (e.g., Grafana). If any metric were to exceed a pre-defined threshold, the feature gate system would automatically roll back or scale down exposure, and notify the appropriate teams.

#### Who Sets the Thresholds?

- **Product Managers and Engineers** set business and technical success criteria for each feature (e.g., "error rate must not exceed 1%," "latency increase must remain under 100ms") in collaboration with SRE and DevOps teams.
- **Thresholds and rollback rules** are configured directly in the feature gate management UI or configuration files. These can be static values or dynamic, based on historical baselines or statistical analysis.
- **SRE/DevOps Teams** assist in defining, tuning, and enforcing these thresholds, leveraging their expertise in system health and reliability.

#### Automated Workflow Example

1. A new feature is deployed to 5% of users.
2. Predefined thresholds are set for critical metrics (e.g., error rate \< 1%, latency increase \< 100ms).
3. Monitoring tools continuously track these metrics in real time.
4. If a threshold is breached (e.g., error rate spikes to 1.5%), the feature gate system triggers an immediate rollback for all or affected cohorts, and sends alerts to engineering.
5. All rollout actions, threshold breaches, and rollbacks are logged for audit and future analysis.
6. Once the issue is addressed, the rollout can safely resume.

#### Dependencies

- Supporting controls (e.g. Observability, Metrics & usage instrumentation).

### Integrated Incident Response & Monitoring

The framework establishes a feature-centric observability and incident response layer across all GitLab offerings.
It links feature behaviour, configuration, and system health, allowing incident detection, triage, and rollback to be driven by *feature context* rather than fragmented metrics (e.g. infrastructure or components).

**1. Observability Strategy**

Each GitLab offering operates an independent observability stack to meet privacy, compliance, and scalability requirements:

| Platform                      | Observability Setup                                | Data Control                  |
| ----------------------------- | -------------------------------------------------- | ----------------------------- |
| **GitLab.com**                | Central multi-tenant stack                         | GitLab                        |
| **Dedicated (Commercial)**    | One stack per tenant                               | Tenant-scoped, GitLab-managed |
| **Dedicated (Public Sector)** | Local, air-gapped stack per tenant                 | Operator-controlled           |
| **Self-Managed**              | Instance-local stack                               | Customer-controlled           |

The framework implements a federated observability model that relies on standardized feature metadata, lightweight summaries, and secure aggregation to provide cross-platform insight while respecting offering boundaries.

**2. Core Capabilities**

- **Feature-Context-Aware Observability** - Every feature gate includes a unique ID, version, rollout stage, offering, and environment scope.
  These attributes are automatically attached to metrics (e.g. labels, structured fields in logs, OpenTel tags). This enables accurate correlation between feature changes and performance signals.

- **Guarded Rollouts & Kill Switches** - Rollouts are bound to health metrics and alert thresholds. Auto-rollback and kill switches can instantly disable problematic gates without redeploying code.

- **Standard Dashboards & Alerts** - Each gate includes generated dashboards and alert templates for health, performance, environment comparisons, and business impact. Dashboards remain local to each observability stack; summarized metadata feeds back into the Global Feature Gates Centralized Service (**FGCS**) for correlation.

**3. Intelligent Alerting & Correlation**

- Alerts are **policy-driven** and **feature-aware**, triggered by anomalies after gate-state changes during rollout workflow.
- Alert payloads include gate ID, rollout stage, offering, environment, and timestamp.
- Local observability stacks retain raw alerts, while summarized metadata is exported to the global FGCS which serves as a global store of:

  - Gate-level alert counts and severities
  - Version and rollout metadata
  - Correlation timestamps and anomaly scores

Global FGCS runs a correlation engine that detects patterns such as multiple tenants or cells showing degradation for the same gate version, then triggers global incident workflows.

**4. Error Correlation & Diagnostics**

Feature gates establish consistent, lightweight correlation primitives across all telemetry types:

| Mechanism                   | Description                                                                                              |
| --------------------------- | -------------------------------------------------------------------------------------------------------- |
| **Contextual Gate Tags**    | Embeds gate state into logs, traces, and metrics upon significant change                                 |
| **Auto-Annotations**        | Gate toggles automatically create Grafana/Kibana annotations for temporal correlation                    |
| **Configuration Snapshots** | Records complete gate configurations at each deployment or significant change (e.g., GA, rollback)       |
| **Audit Logs**              | Immutable records of all gate changes (who, what, when, where) for compliance                            |

**Triage Workflow**

In case of an error, engineers (e.g. feature groups or on-call) would:

- Inspect error logs and traces enriched with gate metadata.
- Review recent gate-change and audit entries.
- Compare configuration snapshots to verify correlation.
- Roll back or adjust rollout policy via FGCS or local proxy.

**5. Federated Aggregation Model**

Feature-gate observability operates through local telemetry storage and global metadata aggregation:

| Layer                                   | What It Holds                                                                    | Who Owns It                                   | Purpose                                                                                   |
| --------------------------------------- | -------------------------------------------------------------------------------- | --------------------------------------------- | ----------------------------------------------------------------------------------------- |
| **Local Observability (Cell / Tenant)** | Full metrics, logs, traces                  | Local operators (GitLab SRE, tenant operator) | Fine-grained debugging and performance visibility                                        |
| **Local Exporter / Proxy**              | Aggregated gate metrics and alert events (no PII)                               | Shared (local + GitLab Ops)                  | Produces sanitized summaries for FGCS ingestion                                          |
| **FGCS (Global Observability)**  | Aggregated metadata: gate ID, environment, severity, config snapshot, timestamp | GitLab Engineering / Product.                 | Enables trend detection, cross-environment correlation, and feature-level health scoring |

**Secure Aggregation Path**

- Data is pushed into global FGCS since it has no direct access to tenant telemetry stores.
- Only signed, schema-validated summaries are accepted via the FGCS API.
- All metadata is anonymized and auditable, containing no customer-identifying content.

**6. Example Correlation Flow**

- Local Prometheus in three Dedicated tenants detects rising latency on `ai_code_suggestions`.
- Each tenant's Local Gate Proxy exports a JSON summary to FGObs.
- FGCS aggregates summaries, detects a common pattern across tenants, and triggers:
  - An alert to global incident management (incident.io, PagerDuty).
  - A recommendation or automated rollback through FGCS, e.g., "Correlated error trend across Dedicated tenants - gate `ai_code_suggestions` v1.4 auto-rolled back."
- FGCS logs the incident correlation, updates the gate configuration, and syncs rollback instructions downstream to affected environments.

> Only metadata is centralized - no raw logs or metrics leave tenant boundaries.

#### Dependencies

- Supporting controls (e.g. observability, metrics, and usage instrumentation).
- Integration APIs with incident management solutions.

### Built-in Product Analytics

Our goal is to move beyond simple activation metrics to understanding the **long-term business value** of new features. Feature Gates would achieve this by tightly integrating **cohort-based rollouts** with built-in analytics, transforming the rollout process into a structured, measurable experiment.

By using cohorts, Feature Gates would enable **A/B/N testing** and controlled progressive delivery, while providing the necessary isolation to reliably measure impact without contaminating the results of the control group.

#### Impact on GitLab and Users

| Audience         | Impact of Cohort-Based Analytics |
| :--------------- | :------------------------------- |
| **GitLab Teams** | **Enables Data-Driven Rollouts** - Provides reliable, isolated data on feature performance, user engagement, and conversion rates, so teams can confidently stop, adjust, or accelerate a rollout based on real-world impact metrics, reducing time-to-market. |
| **End Users**    | **Consistent Experience** - Users assigned to a cohort are not subjected to the current traffic-based toggling, which can cause features to appear and disappear on page refresh throughout their session. |

#### How Cohorts Function Within Feature Gates

The framework would leverage cohorts to achieve both **engagement** and **conversion** goals:

**1. Engagement Impact (Increased Adoption)**
Cohorts allow for **gradual user exposure** to guide adoption strategically.

- **Targeted Exposure** - Different cohorts can receive varied onboarding journeys, messaging, or notification strategies of feature updates to identify what drives discovery and adoption.
- **Strategic Guidance** - Features can be enabled first for users who are most likely to benefit, allowing Product Managers to measure discovery time and onboarding completion for that specific cohort.

**2. Conversion Impact (Optimized Journeys)**
Cohorts allow Product Managers to test which combinations of features and user journeys lead to better business outcomes.

- **Goal-oriented Cohorts** - Define cohorts around business objectives (e.g., free vs. trial users, .com vs dedicated vs self-managed, or industry-based).
- **Feature Variation Testing** - Different cohorts could be exposed to different versions or workflows of a feature where early feedback helps teams refine features before a full launch.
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

#### How to test features with Feature Gates

- **Testing in Devlopement Environments** - Integrated Feature Gates SDKs would grant the developers the following modes to test features during active development:

  - **Offline:** Engineers could use mock configuration files or objects to simulate gate states for unit tests. No external dependencies required.
  - **Online:** Engineers would connect to the actual feature gates service in a sandboxed environment for integration tests, directly setting and verifying gate states. 

  ##### Fallback & Validation

  Fallback scenarios should be explicitly tested, such as what happens if the gate server is unreachable or returns unexpected data, as well as behavior for all possible gate states: enabled, disabled, and any custom rollout percentages or audience targeting.

- **Testing on CI** - In CI pipelines, environment scoping and adhoc environment namspacing would enable safe, parallel execution of multiple tests-each with its own isolated feature gate configuration. Engineers can comprehensively verify application behavior under various gate states, simulate edge conditions, and test fallback scenarios, all without risk of conflict or unintended impact on other environments or users, preventing cross-test contamination. 

  - **Test Reporting** - Test reports would capture the exact feature gate configuration and environment context used for each test. This would aid in debugging by connecting test failures to specific gate states.

- **Testing on Staging** - For shared staging environments, the framework would use cohort-based and user-specific segmentation to allow multiple tests to run concurrently without interference.

  - **Cohort-Based Testing:** Apply the same cohort logic used in production. Feature teams would assign Staging users to specific staging-exclusive cohorts (e.g., staging-team-A-exp1). Feature gates are then configured to enable features only for users within these specific cohorts, isolating their experience from other staging users.

  - **User/Session-Specific Toggles:** Staging users can override feature flags (e.g. code toggles) for their individual user ID or current browser session in staging (e.g. Staging admin UI or developer menu on staging only), ensuring no impact on other concurrent tests. Flags would reset to default states configured for staging after specific time (e.g. session timeout).

#### Practical Examples

**Scenario: Testing "AI Code Suggestions" Feature Under Development**

| Context                                                 | Gate name             | Stage                          | Default State | Key Goal                                                      |
| ------------------------------------------------------- | --------------------- | ------------------------------ | ------------- | ------------------------------------------------------------- |
| Cross-product feature (SaaS + Dedicated + Self-managed) | `ai_code_suggestions` | **Experiment → Beta → Public** | OFF           | Validate performance, compliance, and user adoption before GA |

- **GitLab Multi-tenant SaaS (GitLab.com)**

  - **Environment Setup**

    - Gate created during *Discovery* phase; default **OFF** for all.
    - SaaS uses **cohort-based targeting** and **environment scoping** for rollout control.
    - Gate configuration managed by the **independent Feature Gates Control Plane**.

  - **Testing Workflow**

    **Step 1 - Developer Internal Testing**

    - Internal cohort (`gitlab_internal_team`) enabled.
    - Staging and Review Apps use Feature Gates SDK in **online** and **offline** modes for integration validation.

    **Step 2 - Cohort Staging Validation**

    - `staging_ai_exp1` vs `staging_control` cohorts compare new vs existing experience.
    - Metrics observed through Grafana dashboards (e.g. error <1%, latency <50 ms).

    **Step 3 - Controlled SaaS Rollout**

    - Gate promoted to **Experiment**; e.g. 10% of GitLab.com staff in Cohort 0 enabled.
    - After a stability period (e.g. 80% adoption amond Gitlab.com staff and 99% SLA for error rate), Gate promoted to **Beta**; 1% of GitLab.com users in Cohort 1 enabled.
    - Gradual rollout via Cohorts 1 → 3 based on health metrics.

    **Step 4 - Public Availability**

    - Product marks gate as **Public** once stable.
    - Defaults to ON for all multi-tenant SaaS users.
    - Next self-managed release bundle includes the gate marked "Public".

- **GitLab Dedicated - Commercial**

  - **Environment Setup**

    - Dedicated tenants begin testing at **Beta** stage.
    - Control via **Switchboard** (Tier 1) + **Tenant Admin Panel** (Tier 2).
    - Local **Gate Proxy** caches feature states per tenant.

  - **Testing Workflow**

    **Step 1 - Operator Validation**

    - GitLab Ops enable feature on staging tenant via Switchboard.
    - Internal testing cohort `dedicated_ops_beta` runs performance validation.

    **Step 2 - Beta Pilot Customers**

    - Switchboard enables "Beta features" for selected pilot tenants (e.g. 3 customers).
    - Tenant Admins toggle `ai_code_suggestions` for user groups/projects.

    **Step 3 - Feedback & Rollback**

    - Tenant metrics (Prometheus) and logs streamed to Feature Gate dashboard.
    - If SLA thresholds breach → automatic Switchboard rollback.

    **Step 4 - Public Release**

    - After validation, gate promoted to **Public**.
    - Switchboard updates tenant configs; feature ON by default at next update.

- **GitLab Dedicated - Public Sector (Gov)**

  - **Key Difference**

    - Fully **air-gapped** (no external API calls).
    - Local **FGCS** (Feature Gates Control Service) runs inside the tenant.
    - Configurations imported manually via **signed YAML manifests**.

  - **Testing Workflow**

    1. Feature merged behind gate (`ai_code_suggestions`).
    2. Operator imports signed gate manifest into local FGCS.
    3. Gate enabled for internal cohort (`ops_internal`).
    4. Metrics collected locally → exported via secure audit channel.
    5. After security/compliance validation → gate promoted to GA.

### Lifecycle Automation & Accountability

#### Gate Creation and Configuration

Feature Gates would be created early in the development process (e.g. discovery phase) by engineers through the UI or API. Automated bots may also suggest or pre-populate gate configurations based on new merge requests such as:

- Name, description, owner (e.g. feature group or stage), and expiry date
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

In case feature groups change function or get dissolved, feature gates in posession should be handed over to a new owner. If none is available or known, groups can still continue to own the gates on interim basis, else gates would get assigned to the respective stage.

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
  | Cell (X/Y)  | Role-based per cell                   |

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
  
The Cells project introduces the concept of [Rings](/handbook/engineering/architecture/design-documents/cells/infrastructure/#rings) partitioning our infrastructure into isolated segments called Cells. Each ring consists of a set of Cells, and successive rings incrementally expand coverage across the user base. Each organization and its users are assigned to a specific Cell and, by extension, a ring. All users within a ring share the same risk profile for changes. 

To control risk exposure, feature flags and staged feature rollouts would be key in -e.g. code changes can pause at a defined perimeter ring-protecting certain users from the latest updates (see [application deployment blueprint](/handbook/engineering/architecture/design-documents/cells/infrastructure/deployments/)). While [ProtoCells](https://gitlab.com/groups/gitlab-com/gl-infra/-/epics/1616) solution reduces database load by reallocating large sets of users and incrementally migrating them through rings as more features become Cell-ready, yet the use of feature flags remain a challenge as the current implmentation relies on a global shared database with the application, which complicates synchronization and consistency across distributed Cells. 

This where Feature Gates enhance this model by making each Cell operationally autonomous, requiring only periodic synchronization with the central global gates server and its independent database. This enables automatic, ring-by-ring feature rollouts, tightly isolates feature releases, and marries the familiar mental model of rings to both product and engineering processes.

  | Project                             | Isolation level |
  | ----------------------------------- | --------------- |
  | Cells                               | Infrastructure  |
  | ProtoCells (temporary solution)     | Code deployment |
  | Feature Gates                       | Feature release | 

### Integration with all GitLab offerings
   
- The new [feature development workflow](https://docs.gitlab.com/policy/development_stages_support) would provide a consistent, unified experience for delivering preview functionality to all of our platforms:

#### GitLab Multi-tenant SaaS

- All stages would be supported on multi-tenant SaaS.
  
- **Workflow:**
  - Workflow 1:
    > GitLab Controls Instance Features → Group Owners Enable → Project Maintainers Configure → Users Opt-in
  - Workflow 2:
    > GitLab Controls Instance Features → Organization Owners Enable → Users Opt-in
  - GitLab would control which features to be available via a **tiered enablement model**, example:
    - **Platform Level (Admin Panel):**
      - New section: "Admin Area > Settings > Feature Availability" with subsections for:
        - Experimental Features (disabled by default)
        - Beta Features (disabled by default)
        - Stable/GA Features (existing production features)
      - Example:

          ```bash
          Admin Area > Settings > General
          ├── Feature Availability (NEW)
          │   ├──[ ] Experimental (NEW)
          |       ├── [ ] Feature A (Beta)
          │       └── [ ] Feature B (Beta)
          │   ├── [ ] Beta (NEW)
          │   └── [ ] Generarally Available
          └── Monitoring
              └── Feature Health Dashboard (NEW)
          ```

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

#### GitLab Self-managed

- All stages would be supported except **Discovery**.

- **Workflow:**
  > Admin Panel → Feature Gates Section → Enable Feature Categories → Organisation Settings/ Group Settings /User Settings/Project Settings
  - Same enablement model as with multi-tenant SaaS with the difference that Self-managed customers would control everything directly through their GitLab instance's admin panel.
  - Users can opt-in for Experimental and/or Beta features, but they can be disabled by admins in case issues arise or incase of exceeding defined SLAs.

#### GitLab Dedicated

- All stages would be supported except **Discovery** and **Experimental**.

- **Workflow:**
  > Switchboard (Instance Admin) → Feature Availability → GitLab Instance → Admin Panel (Feature Gates) → Organisation Settings/ Group Settings/ User Settings/Project Settings
      
  - Since **Switchboard** serves as the primary connection between internal tenant operators and GitLab Dedicated tenant instances, it would be the logical place to manage feature availability at the instance level using a **two-tier enablement model**:
        
    - **Tier 1 - Instance Level (via Switchboard):**
      - GitLab Dedicated operators would enable feature availability categories in Switchboard. 
      - New section: "Admin Area > Settings > Feature Availability" with the following options:
        - Production features only (default)
        - Production + Beta features (New)
        - Production + Beta + Experimental features (New)
      - This acts as a "master switch" for what appears in the GitLab admin panel

    - **Tier 2 - Feature Level (via GitLab Admin Panel):**
      - Once enabled in Switchboard, individual features would appear in the GitLab instance's admin panel.
      - Instance admins could then selectively enable specific features.
      - Features would be clearly marked with badges: Experimental, Beta, or GA.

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
- Deploying Feature Gates on self-managed and Dedicated instances without external API calls with safe defaults.

### Feature Gates In Practice - Examples

#### Scenario 1: A new feature without any preview stage

- If we have a feature that will not require a preview stage (Experiment or Beta), it will begin in the Discovery stage with an assigned feature gate.

- In this workflow, the feature gate acts as a simple control to enable a feature.

- **Workflow:**  
    1. In the first rollout, the gate will be OFF.
    2. When the development team is ready to validate the feature, they will enable it selectively for themselves and their PM.
    3. The feature may or may not require adjustments. When ready, they will enable it for all GitLab team members.
    4. The feature may or may not require adjustments. When ready, they will enable a gradual rollout that will safely increase the functionality exposure to our users.
    5. When the feature hits a full rollout and is stable for a while, it can be defaulted to ON and later the gate is removed from the codebase. Effectively moving the feature to the Public Availability stage.

#### Scenario 2: A new feature with Experiment and Beta - multi-tenant SaaS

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
  5. Operator enables feature category in Switchboard.
  6. Configuration deploys to tenant (immediate or maintenance window).
  7. The customer's GitLab admin sees new features in Admin Panel (Feature Preview).
  8. Admin selectively enables desired features.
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

- **Prevent incomplete features from reaching production** in monthly releases: Mandatory gating and staged workflows ensure only completed, approved features enter production.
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
- **Empower Dedicated operations:** Dedicated operators gain direct control over feature management, including access to beta features and emergency kill-switch capabilities.
- **Enable data-driven rollouts:** Built-in analytics and dashboards track feature adoption, engagement, and impact.

## Conclusion

Feature Gates empower GitLab to deliver features safely and efficiently at scale. By uniting automation, governonace, and monitoring, this framework supports rapid innovation, reduces risk, and ensures consistent, reliable releases across all environments.

## References

- [Feature Flags Survey results](https://docs.google.com/document/d/1eQuUTiiM8PzFs--NDgOacOa6m9Sqwh5A9sHvWsTMfnI/edit?tab=t.0#heading=h.7fhqmltt32dl)
- [Feature Gate research](https://docs.google.com/document/d/1dd2vo-drmZPrsIk5wUdRmXvIP_AdPjtjk63j4MzLX70/edit?tab=t.aku1f7yj1wwl)
- [Feature Gates](https://docs.google.com/document/d/19DCi1pTeiNKQPGX1Q0GwZDXbTi5G22IDvB8C0P3nFhg/edit?tab=t.0#heading=h.pcd43qwybjob)
- [Beyond Feature Gates](https://docs.google.com/document/d/1yqyXcqw21a4hYZjQvjjYm6N_wYb3zY4-UuuD0z3gl6U/edit?tab=t.0#heading=h.gouqe6g6xhle)
- [Feature flags - product feature](https://docs.gitlab.com/operations/feature_flags/#:~:text=GitLab%20implements%20a%20single%20backend,for%20various%20languages%20and%20frameworks.)
- [Feature flags in the development of GitLab](https://docs.gitlab.com/development/feature_flags/)
