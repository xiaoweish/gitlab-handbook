---
title: "Feature Gates - A framework for feature rollout and access control"
status: proposed
creation-date: "2025-06-25"
authors: [ "@mgamea", , "@nao.hashizume", "nolith", "@splattael" ]
coaches: [ "@rymai" ]
dris: []
owning-stage: "~group::developer tooling"
participating-stages: []
toc_hide: true
---

{{< engineering/design-document-header >}}

## Executive Summary

Feature flags have been fundamental to GitLab's success, enabling us to safely and iteratively deliver features across our expanding product portfolio. However, our current solution—which doesn't extend to GitLab Dedicated—has reached its operational limits leading to increased time-to-market for new features, higher incident rates and competitive disadvantage in release management capabilities.

This blueprint introduces feature gates, a broader solution that would transform feature management from a tactical development utility into a strategic business enabler.

## Context

### Scope

This document outlines the conceptual design, objectives, and requirements for the feature gates framework within GitLab.

### Non-Scope

- Implementation details, deployment architecture, and SDK APIs will be addressed in follow-up technical documents.
- Existing feature flags in the codebase will not be migrated to the new Feature Gates solution, they will either be removed entirely or converted to settings by the [Project Zero Console](https://gitlab.com/groups/gitlab-com/gl-infra/-/epics/1426).

## Problem Statement
GitLab's rapid growth has resulted in a portfolio of three major products with extensive feature sets, deployed across diverse environments including GPRD, GSTG, CNY variants, OPS, and Dedicated instances. While our feature flag implementation has enabled continuous integration and deployment, supporting over 700 active flags, it has not scaled with our business needs and technical evolution.

### The Current State Challenge
Our feature flag solution, originally designed for a simpler product architecture and rollout strategy, now creates critical bottlenecks that impede our ability to deliver value efficiently and safely to customers.

#### Critical Business Impacts

- **Market Reach Limitations**

  - GitLab Dedicated customers cannot access feature flags, excluding an entire product line from our progressive delivery capabilities.
  - Inability to provide consistent experiences across all deployment models.

- **Blind Product Development**

  - Lack of visibility into feature performance metrics (user engagement, conversion rates, adoption).
  - Product decisions made without data on feature impact or customer value.
  - No connection between feature releases and business outcomes.

- **Operational Inefficiency**

  - Manual processes consume significant engineering time across 700+ flags.
  - Lack of automated lifecycle management leads to technical debt accumulation.
  - Abandoned features persist without clear ownership or escalation paths.

- **Elevated Risk Profile**

  - No access controls: any authorized user can modify production features.
  - Incident response hampered by inability to correlate feature states with system health.
  - Missing audit trails for compliance and security requirements.

- **Technical Constraints**

  - Ruby-only implementation prevents adoption by Go, Python, and JavaScript services.
  - Tight coupling with monolithic architecture limits scalability to non-monolithic products and services.
  - No unified observability across the feature lifecycle.

## Objectives

- **Ensure environment-specific control and isolation** of feature releases, supporting the unique operational needs of GitLab SaaS, Dedicated, and self-managed platforms.

- **Improve incident response and resiliency** by allowing features to be disabled without triggering redeployments or rollbacks.

- **Enable progressive, data-driven rollouts** through built-in strategies like percentage-based gating, staged enablement, and environment-specific configurations.

- **Elevate observability and product insight** by integrating feature state into metrics, logs, and alerts, enabling correlation between feature exposure and system behavior.

- **Enhance development and release governance** by providing a clear audit trail, ownership structure, and lifecycle automation from creation to cleanup.


## Requirements

- **Business**
  - Support GitLab's feature rollout model to all GitLab offerings. 
  - Stabilize product releases and reduce incident rate.
  - Support automated feature rollouts.
  - Enhance feature analytics.

- **Technical**
  - Support satelite apps development(e.g. non-monolith apps).
  - Ease of testing on different environments.
  - Improved monitoring over feature quality and performance in relation to feature gate state change.

- **Operational**
  - Automated feature flag lifecycle management.
  - Feature flag state changes auditing and visibility.
  - Role-based access control to flag state changes (esp. production).

- **Scalability**
  - Support of Cell-architecture.

## Proposal

- Feature Gates is a comprehensive platform for managing feature rollouts across all GitLab products and deployment models. It transforms how we deliver features by providing centralized control, automated workflows, and data-driven decision making.

### System Overview

#### High-level Architecture
```mermaid
graph TB
    subgraph "Feature Gates System"
        subgraph "Feature Gates Control Plane"
            direction TB
            API[API Gateway]
            Core[Core Services<br/>• Configuration<br/>• State Management<br/>• Rollout Engine]
            Store[(Data Store<br/>• Feature States<br/>• Audit Logs<br/>• Metrics)]
            
            API --> Core
            Core <--> Store
        end
        
        subgraph "Observability"
            Monitor[Monitoring<br/>• Dashboards<br/>• Alerts<br/>• Analytics]
            Store --> Monitor
        end
        
        subgraph "SDKs & Evaluation"
            SDK[Language SDKs<br/>Ruby • Go • JS • Python<br/><br/>✓ Local evaluation<br/>✓ Caching<br/>✓ Fallbacks]
        end
        
        subgraph "Management Interfaces"
            direction LR
            Admin[Admin Panel]
            Dev[Dev Tools]
            User[User Settings]
        end
    end
    
    subgraph "GitLab Platforms"
        direction LR
        SaaS[SaaS<br/>Multi-tenant]
        Dedicated[Dedicated<br/>Single-tenant]
        SelfManaged[Self-Managed<br/>On-premise]
    end
    
    subgraph "External Integrations"
        direction LR
        CICD[CI/CD]
        Incident[Incident.io]
        Tools[Grafana<br/>Kibana<br/>Slack]
    end
    
    %% Connections inside system
    SDK <-->|Poll & Cache| API
    Admin --> API
    Dev --> API
    User --> API
    
    %% Connections from outside to system
    SaaS --> SDK
    Dedicated --> SDK
    SelfManaged --> SDK
    
    CICD --> API
    Incident <--> API
    Monitor --> Tools
    
    %% Feature Flow Annotation
    Note1[Feature Flow:<br/>1. Create via API/UI<br/>2. Configure rollout<br/>3. SDKs poll changes<br/>4. Local evaluation<br/>5. Monitor & adjust]
    
    %% Styling
    classDef system fill:#E3F2FD,stroke:#1976D2,stroke-width:3px
    classDef control fill:#2196F3,color:#fff,stroke:#1565C0,stroke-width:2px
    classDef platform fill:#9C27B0,color:#fff,stroke:#6A1B9A,stroke-width:2px
    classDef sdk fill:#4CAF50,color:#fff,stroke:#2E7D32,stroke-width:2px
    classDef ui fill:#FF5722,color:#fff,stroke:#D84315,stroke-width:2px
    classDef external fill:#FF9800,color:#fff,stroke:#E65100,stroke-width:2px
    classDef obs fill:#00BCD4,color:#fff,stroke:#00838F,stroke-width:2px
    classDef note fill:#FFF9C4,stroke:#F57F17,stroke-width:1px,stroke-dasharray: 5 5
    
    class Feature_Gates_System system
    class API,Core,Store control
    class SaaS,Dedicated,SelfManaged platform
    class SDK sdk
    class Admin,Dev,User ui
    class CICD,Incident,Tools external
    class Monitor obs
    class Note1 note
    
    %% Positioning hint
    Note1 -.-> SDK
```
### Core Components
The Feature Gates system consists of:

- **Centralized Control Platform**
  - Single source of truth for all feature states.
  - Independent service outside the Rails monolith.
  - Manages rollout strategies and access controls.

- **Multi-Platform SDKs**
  - Support for Ruby, Go, Python, JavaScript, and Rust.
  - Local evaluation for performance.
  - Built-in resilience with caching and fallbacks


- **Hierarchical Access Control**
  - Instance → Organization → Group → Project → User
  - Role-based permissions.
  - Platform-specific controls (SaaS, Dedicated, Self-managed).

- **Automated Rollout Pipeline**
  - Discovery → Experimental → Beta → General Availability.
  - Progressive rollouts with automated health checks.
  - Instant rollback capabilities.

- **Integrated Observability**
  - Real-time dashboards for feature health.
  - Business metrics (adoption, engagement, conversion).
  - Automated incident correlation.

### Feature Gates vs. Feature Flags

- Feature gates encompass the surrounding logic, rules, and processes that govern feature access while using feature flags as means for execution.
- In other words, Feature flags are toggles for switching features on or off, and often used to control feature availability for different users or groups without requiring a new deployment, mean while Feature gates are a specialized application of feature flags, often used for access control of features based on some rules/conditions, e.g. user segments, geographic locations, or specific environments. 

- Example of using Feature gates and flags: 
  - GitLab's Duo Code Suggestions (hypothetical feature):

    | Use Case                              | Tool Used        |   Description                                                                                                                                                                                                                                                                                                                         |
    | ------------------------------------- | ---------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
    | **1. Backend service integration**    | Feature **Flag** | Toggles access to inference engine logic. Developers may use `if Feature.enabled?(:ai_backend_inference)` in the Ruby code.                                                                                                                       |
    | **2. New UI button visibility**       | Feature **Flag** | Controls whether the “AI Suggestion” button appears in the Web IDE for certain users.                                                                                                                                                           |
    | **3. Full rollout control**           | Feature **Gate** | A **coarse-grained gate** like `ai_code_suggestions` governs whether the entire feature is considered active across environments (dev, staging, production) and scopes rollouts to users/groups.                                                                       |
    | **4. Monitoring & incident response** | Feature **Gate** | The gate integrates with Grafana and Slack for kill switch activation, visibility in logs, and alerting if the feature causes regressions.                                                                                                                      |
- Overview to draw more clarity:

  | Aspect                  | **Feature Flag**                                   | **Feature Gate**                                              |
  | ----------------------- | -------------------------------------------------- | ------------------------------------------------------------- |
  | **Granularity**         | Fine-grained: tied to specific logic or components | Coarse-grained: tied to a whole product feature or experience |
  | **Purpose**             | Toggle implementation detail or behavior           | Manage lifecycle of an entire feature end-to-end              |
  | **Usage Scope**         | Scattered in code (e.g., conditionals, APIs)       | Centralized, defined at feature level with global awareness   |
  | **Governance**          | Minimal: often temporary and unmanaged             | Enforced: includes ownership, TTL, cleanup automation         |
  | **Lifecycle Awareness** | Ad hoc: rarely cleaned up                          | Designed with rollout, monitoring, and retirement in mind     |
  | **Observability**       | Rarely integrated into metrics/logs                | Hooks into observability and incident tooling                 |
  | **Example Unit**        | “Show this button?” / “Enable tracking?”           | “Enable the new ‘AI Assistant’ experience for US market”      |
  | **Design Philosophy**   | Developer-centric, tactical                        | Product-aligned, strategic                                    |

- Through defining feature gate for every product feature, teams would be able to:
  - **Ship features safely** - Control exactly who sees what.
  - **Learn from data** - Measure real impact before full rollout.
  - **Respond instantly** - Disable problematic features in seconds.
  - **Scale confidently** - Same system works for 10 or 10 million users.
 
## Requirements Correlation

### Business

#### Support GitLab's feature rollout model to all GitLab offerings
  
  ##### Context
  - [Feature flags are not used in GitLab Dedicated](https://docs.gitlab.com/development/enabling_features_on_dedicated/#feature-flags)
  
  ##### Gap/Challenge
  - [GitLab Dedicated is only running generally available features](https://docs.gitlab.com/development/enabling_features_on_dedicated/#enabling-features).
  - [GitLab Dedicated is running the n-1 GitLab version](https://docs.gitlab.com/development/enabling_features_on_dedicated/#versioning).
  
  ##### Proposed solution
  - Feature Gates would extend our [Experimental, Beta, and Public Availability workflow](https://docs.gitlab.com/policy/development_stages_support), introducing a new mandatory development stage called **Discovery**.

  - The following chart explains the Feature Gates workflow:
  ```mermaid
  flowchart TD
    Start([Start: New Feature]) --> Discovery[Discovery]
    
    Discovery --> Decision{Feature<br/>Complexity?}
    
    Decision -->|Complex| Experiments[Experiments]
    Decision -->|Simple| Public[Public Availability]
    
    Experiments --> Beta[Beta]
    Beta --> Public
    
    Public --> End([End: Released])
    
    %% Styling
    style Start fill:#f9f,stroke:#333,stroke-width:2px
    style Discovery fill:#663399,color:#fff,stroke:#333,stroke-width:2px
    style Experiments fill:#7d3f98,color:#fff,stroke:#333,stroke-width:2px
    style Beta fill:#8b4f9f,color:#fff,stroke:#333,stroke-width:2px
    style Public fill:#9966cc,color:#fff,stroke:#333,stroke-width:2px
    style End fill:#9f9,stroke:#333,stroke-width:2px
    style Decision fill:#ffd700,stroke:#333,stroke-width:2px
    
    %% Notes
    Discovery -.-> DiscNote[1.New stage introduced by Feature Gates workflow.<br/>2.Every feature begins here.<br/>3.Only available within predefined workflows for a safe rollout mechanism.]
    
    Experiments -.-> ExpNote[1.More gradual rollout.<br/>2.Opt-in mechanism.<br/>3.Preview of upcoming functionality is the core of development stages support policy.]
    
    Beta -.-> BetaNote[1.Wider testing phase with expanded user access.<br/>2.Final testing before release.]
    
    Public -.-> PubNote[1.Feature gate removed from codebase OR defaulted to ON.<br/>2.Available to all users.]
    
    Decision -.-> DecNote[Simple features can jump directly to Public Availability.]
    
    %% Style notes
    style DiscNote fill:#f9f9f9,stroke:#666,stroke-width:1px,stroke-dasharray: 5 5
    style ExpNote fill:#e6f3ff,stroke:#4169e1,stroke-width:1px,stroke-dasharray: 5 5
    style BetaNote fill:#f9f9f9,stroke:#666,stroke-width:1px,stroke-dasharray: 5 5
    style PubNote fill:#f9f9f9,stroke:#666,stroke-width:1px,stroke-dasharray: 5 5
    style DecNote fill:#ffebcd,stroke:#666,stroke-width:1px,stroke-dasharray: 5 5
  ```
  - This workflow provides a consistent, unified experience for delivering preview functionality to all of our platforms:

    ###### GitLab Multi-tenant SaaS

    - All stages are supported on multi-tenant SaaS.
    
    - Workflow:
      > GitLab Controls Instance Features → Group Owners Enable → Project Maintainers Configure → Users Opt-in
      - GitLab controls which features are available via a **4-tier enablement model**:
        - Tier 1 - Platform Level (Admin Panel):
          - New section: "Admin Area > Settings > Feature Availability" with subsections for:
            - Experimental Features (disabled by default)
            - Beta Features (disabled by default)
            - Stable/GA Features (existing production features)
          - Example:
            ```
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
        - Tier 2 - Group Level:
          - Group owners can enable specific features for their projects, example:       
          ```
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
        - Tier 3 - User Level:
          - Users can opt-in to specific features in their preferences, example: 
            ```
            User > Preferences > Feature Preferences
            ├── Beta Features (if enabled by group/project)
            │   ├── [ ] New merge request UI (Beta)
            │   └── [ ] Advanced code search (Beta)
            └── Experimental Features (if enabled)
                └── [ ] AI code suggestions (Experimental)
            ```
        - Tier 4 - Project Level:
          - Project owners can enable specific features for their projects, example:       
            ```
            Project > Settings > General > Feature Programs
            ├── Inherit from group: [Group Name] ✓
            └── Override settings:
                ├── [ ] Disable beta features for this project
                └── [ ] Disable experimental features
            ```      
    
    - Users can opt-in for Experimental and/or Beta features, but they can be disabled globally in case issues arise or incase of exceeding defined SLAs.

    ###### GitLab Self-managed

    - All stages are supported with expection to Discovery on Self-managed.

    - Workflow:
      > Admin Panel → Feature Gates Section → Enable Feature Categories → Group Settings /User Settings/Project Settings
      - Same enablement model as with multi-tenant SaaS with the difference that Self-managed customers would control everything directly through their GitLab instance's admin panel.
      - Users can opt-in for Experimental and/or Beta features, but they can be disabled by admins in case issues arise or incase of exceeding defined SLAs.

    ###### GitLab Dedicated

      - All stages are supported except Discovery .

      - Workflow:
        > Switchboard (Instance Admin) → Feature Availability → GitLab Instance → Admin Panel (Feature Gates) → Group Settings /User Settings/Project Settings
        
        - Since **Switchboard** serves as the primary connection between internal tenant operators and GitLab Dedicated tenant instances, it would be the logical place to manage feature availability at the instance level using a **two-tier enablement model**:
          
          - Tier 1 - Instance Level (via Switchboard):
              - GitLab Dedicated operators would enable feature availability categories in Switchboard. 
              - New section: "Admin Area > Settings > Feature Availability" with the following options:
                  - Production features only (default)
                  - Production + Beta features (New)
                  - Production + Beta + Experimental features (New)
              - This acts as a "master switch" for what appears in the GitLab admin panel

          - Tier 2 - Feature Level (via GitLab Admin Panel):
            - Once enabled in Switchboard, individual features would appear in the GitLab instance's admin panel.
            - Instance admins could then selectively enable specific features.
            - Features would be clearly marked with badges: Experimental, Beta, or GA.

          - The rest (e.g., Group Settings /User Settings/Project Settings) would follow a similar approach as with multi-tenant SaaS.

        - Customers can opt-in for Experimental and/or Beta features via admin panel, but also admins can disable them in case issues arise and auto rollback can also be configured in switchboard incase of exceeding defined SLAs.

  - Feature gates will be removed after 100 % rollout and pre-defined stability period to accomodate for adoption period per platform.
  
  - It’s up to the development team to define what is the correct actor for each feature, it could be a user, a project, a group, an organization, or the whole instance. This will enable us to develop a set of cascading controls where from the instance admin, down to the single user, a given feature preview could be enabled or not.
  
  - Here is a wireframe of a possible “Feature Preview” admin page, where the instance administrator selects a features channel (e.g. stable, beta, or experiment) and a list of toggles is displayed to select what they want to enable. Based on the admin choices, a similar page will be available for other actors:

    ![alt text](/static/images/engineering/architecture/design-documents/feature_gates/feature_preview.png)
  - Practical examples:
    ###### Scenario 1: A new feature without any preview stage

    - If we have a feature that will not require a preview stage (Experiment or Beta) it will begin in the Discovery stage with an assigned feature gate.

    - Workflow:  
      1. In the first rollout the gate will be OFF
      2. When the development team is ready to validate the feature, they will enable it selectively for themselves and their PM.
      3. The feature may or may not require adjustments, when ready they will enable it for all gitlab employees. 
      4. The feature may or may not require adjustments, when ready they will enable a gradual rollout that will safely increase the functionality exposure to our users.
      5. When the feature hits a full rollout and is stable for a while, it can be defaulted to ON and later gate is removed from the codebase. Effectively moving the feature to the Public Availability stage.

    - In this workflow the feature gate acts as a simple control to enable a feature.

    ###### Scenario 2: A new feature with Experiment and Beta - SaaS

    - Some features require a longer development time and benefit from early feedback from interested users without affecting the stability of customers not interested in these features.

    - The development begins always in the Discovery stage and will only be available as a feature gate on our SaaS.

    - Workflow:
      1. In the first rollout the gate will be OFF.
      2. When the development team is ready to validate the feature, they will enable it selectively for themselves and their PM.
      3. The feature may or may not require adjustments, when ready they will enable it for all gitlab employees. 
      4. As we work on improving the new feature, the development team and their PM will decide when the feature should be moved to the Experimental stage.
      5. When the feature is set to Experimental, it will show up in the feature preview panel according to the decision made in the hierarchy of controls (instance admin > organization > group > user).
      6. Customers can opt-in and provide feedback according to the outlined [process](https://docs.gitlab.com/policy/development_stages_support).
      7. As the team keeps working on the feature and the feedback it will move to Beta and later to Public Availability.

    ###### Scenario 2: A new feature with Experiment and Beta - Dedicated

      1. In the first rollout the gate will be OFF.
      2. When the development team is ready to validate the feature, they will enable it selectively for themselves and their PM.
      3. The feature may or may not require adjustments, when ready they will enable it for all gitlab employees. 
      4. As we work on improving the new feature, the development team and their PM will decide when the feature should be moved to the Experimental/Beta stage.
      5. Operator enables feature category in Switchboard.
      6. Configuration deploys to tenant (immediate or maintenance window).
      7. Customer's GitLab admin sees new features in Admin Panel.
      8. Admin selectively enables desired features.
      9. Features become available to end users with appropriate non-GA warnings.

  ##### Dependencies
  - Admin panel: Feature configuration UI.
  - Organisation, Project and User settings: Feature configuration.
  - Operator driven Feature configuration: Dedicated Commercial & Gov.
  - Aligned rollout process with clear ownership.
  - Supporting controls (e.g. Observability, Metrics & usage instrumentation).
  - Deploying Feature Gates on self-managed and Dedicated instances without external API calls with safe defaults.


#### Support automated release workflows

  ##### Gap/Challenge
  - Release workflow is not standardised and requires some manual intervention in some parts (e.g. Package promotion, de/increase percentage, etc).

  ##### Proposed solution
  - Pre-approved and integrated feature development workflows are key to efficient and reliable feature rollouts. They are to guide feature groups from development to a complete feature release.
  - With the introduction of the new mandatory **Discovery** stage to the[Experimental, Beta, and Public Availability workflow](https://docs.gitlab.com/policy/development_stages_support), all features will undergo a set of standardised automated checks enabling us from controlling the rollout in the different stages before they make it into production.

  - Example workflow:
    | Phase                         | Rollout Activity                                   |
    | ----------------------------- | -------------------------------------------------- |
    | Discovery                     | Only development team + Subset of GitLab employees |
    | Experimental                  | GitLab employees + Canary (e.g. 5% → 10%  userbase)|
    | Beta                          |  25% → 50%  userbase                               |
    | General availability          |  75% → 100% userbase                               | 
 
  - Feature Gates would support the following rollouts strategies:
    - **Incremental/Percentage-based Rollouts**: feature is gradually enabled for a percentage of users or traffic rather than everyone at once based on some rules defined in the system for each feature gate and accessible via API and SDKs.
    - **Guarded Rollouts**: Using predefined thresholds (e.g. latency) or anomaly detection (e.g. error rate), gate rollout is gaurded to be automatically reverted (e.g. reduce % or disable) in case these thresolds are exceeded.

  - **Automated Rollout** would be viable through release pipelines -typically triggered after merging to main/master branch- that would leverage Feature Gates APIs to deploy code from source to production and move features between different rollout phases without manual intervention after fulfiling feature readiness checks(e.g. non/funtional tests, linting, latency, error rate, adoption rate, ...) or any additional metrics and threshold defined by respective feature groups to guide the automation for approving or rolling back a feature gate. As an example they could instrument a set of counters in the new feature code as well as in the error paths and instruct the feature gates backend to keep track of those metrics in evaluating feature adoption and rollback.
 
  ##### Dependencies
  - Supporting controls (e.g. Observability, Metrics & usage instrumentation).
  - Integration APIs with Feature readiness framework and tooling.

  
#### Stabilize product releases and reduce incident rate
  
  ##### Gap/Challenge
  - Despite having over 700 feature flags, they don't cover all the features existing in production, leading to incidents occuring and longer times to bring platforms back to stability in some cases.
  
  ##### Proposed solution
  - Feature Gates would be **mandatory** for every product feature.
  - Feature Gates would support 2 modes of incident mitigation:
    - Manual: 
      - Through API integration with incident management solutions such as incident.io offering the Engineer On-Call (EOC) the ability to quickly reduce % or disable features gates that are contributing to the respective ongoing incident.
    - Automated (e.g. guarded rollouts):
      - Using predefined thresholds (e.g. latency) or anomaly detection (e.g. error rate), gate rollout can be gaurded to:
        - be automatically reverted (e.g. reduce % or disable).
        - Trigger incident.io flows with gate state and logs attached.
  - Alerts could be enriched via including gate metadata to help identify whether the respective feature is the root cause:
    Example: “Error spike detected in environment Production — correlated with gate ai_code_suggestions recently toggled ON.”.

  - Feature Gates would offer caching and default values to fall back to incase of inavailability or large latency.

  ##### Dependencies
  - Supporting controls (e.g. Observability, Metrics & usage instrumentation).
  - Integration APIs with incident management solutions.
  - Feature readiness framework and tooling.



#### Enhance feature analytics
  
  ##### Gap/Challenge
  - Lack of insights on users behavior and interaction with features leading to challenges on making some business desicions related to user journeys, onboarding, feature exposure, etc.
  
  ##### Proposed solution
  - Feature gates would support capabilities like  user segmentation and A/B/N experiments. When combined together, they'd enable us to carefully control access to feature and accordingly guide users better through the product and create a more focused, user-friendly experience that leads to **higher engagement** and **increased conversions**.  
  - Here's a breakdown of how feature gates influence these key metrics:
    - **Impact on User Engagement**:
      - **Improved Onboarding**: Feature gates can be used to introduce users to core functionalities gradually, preventing overwhelm and increasing the likelihood of them adopting new features.
      - **Targeted Feature Exposure**: By selectively exposing features to specific user segments, we can ensure that users encounter the most relevant functionality, leading to higher engagement with those features.
      - **Reduced Feature Clutter**: Feature gates can help minimize feature overload by hiding less frequently used features, allowing users to focus on the most valuable aspects of the product and improving overall engagement.
      - **Increased Feature Adoption**: Strategic use of feature gates can lead to higher adoption rates as users are guided towards using features that align with their needs and skill levels. 
    - **Impact on Conversion Rates**:
      - **Optimized User Journey**: Feature gates can be used to guide users through a conversion-focused journey, ensuring they encounter key conversion points at the right time and in the right context.
      - **Reduced Friction**: By streamlining the user experience and minimizing distractions, feature gates can reduce friction in the conversion funnel, leading to higher conversion rates.
      - **Increased Value Perception**: By strategically showcasing features that are most relevant to users who are likely to convert, we can increase the perceived value of the product and encourage them to take the desired action. 
  - **Measuring the Impact**:
    - For each feature gate the following metrics would be measured:
      - Feature Adoption Rate:
        - Track the percentage of users who start using a new feature after it's been launched. 
      - User retention rate:
        - Measure the percentage of users who return to the feature over a specific period (e.g. 1st week of rollout). 
      - Engagement Metrics:
        - Track metrics like Daily Active Users (DAU),  Weekly Active Users (WAU), Monthly Active Users (MAU), session duration, and feature-specific interactions to understand user engagement levels:
          - Discovery time: tracks time between feature rollout and first action.
          - Onboarding Completion Rate: Assesses the onboarding process to improve initial interaction.
      - Conversion Rates:
        - Monitor conversion rates for specific feature and overall conversion rates to understand how feature gates influence the desired actions. 
        - Conversion Funnel Drop-Off Rate:
          - Tracks the steps users take before converting to highlight drop-offs.
      - Churn Rate:
        - Track the percentage of users who stop using the feature, which can be an indicator of engagement and satisfaction. 


### Technical

#### Support satelite apps development(e.g. non-monolith apps)

  ##### Context
  - Flags solution is part of the Rails monolith sharing the same DB.
  - Flags solution offers [Flipper]-based APIs.
  - Only features/components that are part of the Rails monolith can leverage the solution pretty easily.

  ##### Gap/Challenge
  - Due to the tightcoupling between flags solution and the Rails monolith, using flags in feature/components that are not part of the Rails monolith isn't applicable.
  - Flipper is a ruby gem, making Ruby the only language supported and APIs are exposed to JavaScript and Go.
  - Severity 1 Production incident [INC-851](https://gitlab.com/gitlab-com/gl-infra/production/-/issues/19806) where a feature flag toggled a broken behaviour on the database load balancing code, affecting our ability to disable the flag. This required manual intervention from the rails console and restarting the entire fleet of web, api, and sidekiq jobs.

  ##### Proposed solution
  - Feature gates would be self-contained and operate in an independent infrastructure (e.g. outside the Rails monolith).
  - Feature gates would offer Client-side and Server-side SDKs for majorly supported programming languages (e.g. Go, Python, Ruby, Rust, Vue).
  - Interactions with the backend APIs happen via Client-side and Server-side SDKs where gate evaluations take place locally.

  ``` mermaid
  ---
  title: Multi environment
  ---
  graph BT
    subgraph FF_INF["Infra"]
    FF["Feature Gates"]
    end

    subgraph PRD["Production infrastructure"]
    subgraph PRD_CELL["Legacy Cell"]
      PRD_RAILS["Rails"]
      PRD_WORKHORSE["Workhorse"]
      PRD_GITALY["Gitaly"]
    end
    end

    subgraph STG["Staging infrastructure"]
    subgraph STG_CELL["Legacy Cell"]
      STG_RAILS["Rails"]
      STG_WORKHORSE["Workhorse"]
      STG_GITALY["Gitaly"]
    end
    end


    PRD_RAILS ---|poll| FF
    PRD_WORKHORSE ---|poll| FF
    PRD_GITALY ---|poll| FF

    STG_RAILS ---|poll| FF
    STG_WORKHORSE ---|poll| FF
    STG_GITALY ---|poll| FF
  ```

#### Ease of testing on different environments
  
  ##### Gap/Challenge
  - Flaky tests due to lack of isolation when testing flag combinations in parallel on the same environment.

  ##### Proposed solution
  - Testing within **Development Environments**:
    - Local testing would be applicable in two ways:
      - Offline: using SDKs to create some mocks (i.e. configuration files) to test different states without interacting with the system. (e.g. unit tests)
      - Online: using SDKs to validate changes against the system based on different gate states. (e.g. integration & end-to-end tests).
    - The following gate combinations should be covered when testing:
      - Gates and their settings as they are in the current production state.
      - Gates and their settings as they will be in the upcoming production state. Multiple combinations can exist, one for each feature.
      - Gate fallback values. This is the variation the code will use if it can’t connect to the system, or there is some other error evaluating the gate.
      - Any state considered particularly important or problematic, especially if the state has previously caused errors.
  
  - Testing on **CI**:
    - Gate states changes are scoped per environment, enabling verifying changes on test environments in isolation.
    - SDKs would enable developer to configure ephemeral sandbox test enviroments for their tests where state changes for gates in question are scoped to allowing parallel execution of tests testing the same feature in isolation.
  - Test reports would include gate state and environement info to correlate failures more easily to gates and their configurations.

#### Improved monitoring over feature quality and performance

  ##### Context
  - Our dashboards and alerts are primilarly tailored for monitoring our backend services and infrastructure health and performance.

  ##### Gap/Challenge
  - Lack of insights on feature health and performance with respect to feature flag state changes.
  
  ##### Proposed solution
  - With establishing health and performance KPIs for each feature gate, we'd be able to gather insights for health and performance for their respective product feature across platforms and environments (e.g. not just their backend service or infrastructure).
  - Feature gates APIs would offer a way to integrate with existing monitoring tools (e.g. Kibana, Grafana, Sentry) with tested feature gate state included in events, logs and alerts.
  - Each feature gate would have a dashboard providing the following:
    - Automated correlation of error rates with feature gates state changes to quickly identify problematic features (e.g. send flag, environment, and project updates to Grafana as annotations to add context to graphs).
    - Performance impact tracking per feature gate state to measure how feature gates affect system response times and resource utilization.
    ###### Monitoring Dimensions
    
      - Global Feature Gate Status
        - Real-time overall health indicator
        - Color-coded status (Green/Yellow/Red)
        - Tracks operational state across environments
      - Performance Metrics
        - Response Latency Tracking
        - Average response times
        - P95 latency
        - Error Rate Monitoring
          - Total error count
          - Error percentage
        - Resource utilization
        - Feature gate availability
      - Environment Comparison
        - Side-by-side performance comparison
        - Metrics for:
          - Staging
          - Production
          - Canary environments
      - Rollout distribution and stage
      - Business impact (e.g. metrics from Enhance feature analytics section)
      - Detailed error breakdown

    ###### Alerting Configuration
    - Alerting on anomalous behavior after feature gate state changes
    - Multiple severity levels
    - Notification channels
    - Predefined alert rules
      - High error rate alerts
      - Performance degradation warnings
      - Unexpected rollout changes
  
  - Example:
    ![alt text](/static/images/engineering/architecture/design-documents/feature_gates/feature_gates_dashboard.png)
  
  - A comprehensive dashboard showing an overview of the feature gates across the platforms and environments in certain time frame (e.g. release, weekly, etc):
    - Newly instroduced gates in certain time frame.
    - Soon to expire gates in certain time frame.
    - Gates that transitioned from one stage to another in the release.
    - Gates that changed states.
    - Gates that changed percentage roll-out.
    - Gates that have recently changed owners.
   

### Operational

#### Automated feature gate lifecycle management
  ##### Context
  - lifecycle operations are carried out via chatops.
  - Guidelines on feature flag creation & cleanup are entailed in handbook.
  - Feature rollouts are tracked in rollout issues.

  ##### Gap/Challenge
  - Manual cleanup of obselete flags.
  - No monitoring over flag lifespan.
  - No clear escalation path for stale flags.
  - Rollout issues are manually raised and all over the place.

  ##### Proposed solution
  ###### Gate Creation and configuration

  - Feature gate creation would take place via UI or API (e.g. Danger bot could suggest gate creation for new features with Pre-filled metadata from MR context).
  - For creation, the followng meta data would be required for gate: Name, description, owner (e.g. group or stage), expiry date.
  - Dependency to other gates would be also captured during creation which would be later shown in gate details page in the depdendency graph.
  - Feature gates would be disabled by default upon creation.
  - Rollout issues would be replaced by alerts and dashboards covered in “Improved monitoring over feature quality and performance”.
    

  ###### Gate Cleanup

  - Automated checks for stale gates would take place on a monthly basis (e.g with every release).
  - A clean up MR removing code references would be automatically created, tagging owning group memebers for review. Once MR gets approved and merged by owning group/team, the gate would be deleted from the system.
  - Clean up MRs Have an action span of 2 weeks for owning feature group to review and merge. If this criteria is not met, the MR will be escalated to leadership of stage -> Department -> VP of enginnering.
  - Extensions can be granted upon approvals from Department leadership on a case by case basis, just to count for change in prioties or incidents that might stall the groups from completing the actions on time.
  
  ###### Gate Governonace
  - Operational Level (Day-to-Day Management)

    | Activity | Feature Owner | Product Teams | Feature Gate Admin | SRE/Infra/RM | Security | Feature Gate Tooling |
    |----------|---------------|---------------|-------------------|-----------|----------|---------|
    | **Gate Creation** | **R** | **A** | C | I | I | I |
    | **Gate Configuration** | **R** | **A** | C | I | C | I |
    | **Environment Rollouts** | **R** | **A** | C | C | I | C |
    | **Production Toggles** | C | **A** | I | **R** | C | **R** |
    | **Gate State Changes** | **R** | **A** | C | C | I | **R** |
    | **Gate Cleanup** | **R** | **A** | C | I | I | I |
    | **Cross-Environment Sync** | C | C | **R** | C | I | C |
    | **Emergency Rollbacks** | C | C | I | **R** | C | **R** |

  - Legend
    - **R** = Responsible (does the work)
    - **A** = Accountable (ensures it gets done)
    - **C** = Consulted (provides input)
    - **I** = Informed (kept in the loop)

  - Operational Workflows

    - Standard Gate Lifecycle
      1. **Creation**: Feature Owner creates via Feature Gate platform
      2. **Review**: Product Team approves based on risk assessment
      3. **Deployment**: Automated deployment through CI/CD
      4. **Activation**: commands for environment-specific rollouts
      5. **Monitoring**: Automated alerts for gate state changes
      6. **Cleanup**: Scheduled cleanup with Product Team confirmation

    - Emergency Procedures
      1. **Incident Detection**: SRE/Infra/RM identifies gate-related issues
      2. **Immediate Response**: emergency rollback commands
      3. **Escalation**: Product Team notified for business impact assessment
      4. **Resolution**: Coordinated fix with Feature Owner and Developer Tooling

    - Compliance & Auditing
      - **Change Tracking**: All gate operations logged with user attribution
      - **Approval Workflows**: Risk-based approval requirements
      - **Retention Policies**: Audit logs retained per compliance requirements

    - Ownership review
      - In case feature groups change function or get dissolved, feature gates in posession should be handed over to a new owner. If none is available or known, groups can still continue to own the gates on interim basis, else gates would get assigned to stage.

#### Feature gates state changes auditing and visibility

  ##### Gap/Challenge
  - With over 700 flags, and different tools (e.g. Sentry, Tableau, Kibana, etc) keeping track of flag status across key environments and different platforms is incredibly painful.

  ##### Proposed solution
  - Feature Gates would act as the SSoT for statuses of feature gates and flags offering auditing logs on who changed what when and why.
  - Example of information logged: 

    | Event             | Tracked Info                                                           |
    | ----------------- | -----------------------------------------------------------------------|
    | Gate toggled      | Who toggled, when, where, value before/after, url to MR/issue/incident |
    | Rule changed      | Who changed, What(e.g., % rollout from 5→10), url to MR/issue/incident |
    | Role modified     | Who updated access or ownership, url to issue                          |
    | Production access | Gate with approvals, track usage                                       |
  
  - Gate state change notifications would be sent to owning and relevant groups and stakeholders (e.g. release managers, SRE, etc) in configured channels (e.g. slack):
  e.g. @group-ai: Gate ai_code_suggestions enabled to 25% in canary.
  
  - A comprehensive dashboard would be provided showing the status of all gates across environments and platforms. The dashboard should cover the needs of Developers, SRE, and Product Managers.

  - The dashboard should be integrated with the information from the “Improved monitoring over feature quality and performance” requirement, showing the impact of each feature gate state change on our systems.

##### Dependencies
  - Supporting controls (e.g. Observability, Metrics & usage instrumentation).
  - Integration APIs with Slack.


#### Governonace over feature gate state changes (esp. production)

  ##### Context
  - Once access is granted to use Chatops, any authorized user can change the state of any flag on any environment.
  
  ##### Gap/Challenge
  - Flag solution doesn't support an access control atm.
 
  ##### Proposed solution
  - Feature gates would embrace a role-based access control.
  - Roles define who can do what on which gates in which environments.
  - Example of roles and access level per environment:

    | Role                    | Permissions                                                 |
    | ----------------------- | ----------------------------------------------------------- |
    | **Developer**           | Create & edit gates in *dev/staging*                        |
    | **QA / SAT**            | Enable/disable gates in *QA*, view production status        |
    | **Release Manager**     | Toggle gates in *production*, manage rollout %              |
    | **Admin / Security**    | Manage roles, audit logs, gate ownership                    |
    | **Observer**            | Read-only access to gate state & metrics                    |

    | Environment | Restrictions                          |
    | ----------- | ------------------------------------- |
    | Dev         | All devs can create & toggle          |
    | Staging     | QA, Product, Devs with limited rights |
    | Production  | Only release managers & SREs          |
    | Cell (X/Y)  | Role-based per cell, if multi-tenant  |

### Scalability

#### Support of Cell-architecture
  
  ##### Context
  - In the Cells project the concept of [Rings](https://handbook.gitlab.com/handbook/engineering/architecture/design-documents/cells/infrastructure/#rings) has been introduced to partition our infrastructure into isolated segments that will receive changes (e.g, deployment and configurations). This is how a ring is defined.
  - Rings serve as the basis of the mental model of how we group the Cells we provision and the existing infrastructure. Inside of a ring, there is X number of Cells, subsequent rings consist of more cells gradually covering the entire fleet.
  - Rollout in Cells:
    - Cells proposes that **feature changes cascade outwards from inner rings to outer rings in discrete stages**. For example If a change has reached ring 5, it would have already reached ring 4, 3, 2, and 1.
    - **Any type of rollout will start from ring 0 and move to subsequent rings if the change is successful, if it fails we can stop the rollout and we don’t affect all of our customers**. With this type of progressive rollout, we’ll get the following benefits:
      - Changes have a smaller blast radius, not affecting all customers at once.
      - Clear boundaries on how to roll out a change.
      - Removes the need of having different environments like [Staging](https://handbook.gitlab.com/handbook/engineering/architecture/design-documents/cells/infrastructure/#staging), all Cells will be production.
      - The more confident we are with a change the wider the audience.

  ##### Gap/Challenge
  - Flag changes can't be cascaded to all cells all at once.
  
  ##### Proposed solution
  ``` mermaid
  ---
  title: Cell setup
  ---
  graph BT
      subgraph FF_INF["Infra"]
      FF["Feature Gates"]
      end

      subgraph PRD["Production infrastructure"]

        subgraph R3["Ring 3"]
          subgraph C6["Cell Y"]
          C6_RAILS["Rails"]
          C6_WORKHORSE["..."]
          end
          

        subgraph R2["Ring 2"]

        subgraph R1["Ring 1"]
          subgraph R0["Ring 0"]
            subgraph C1["QA cell"]
              C1_RAILS["Rails"]
              C1_WORKHORSE["..."]
            end

            subgraph C2["Canary"]
              C2_RAILS["Rails"]
              C2_WORKHORSE["..."]
            end
          end

          subgraph C3["Main stage"]
            C3_RAILS["Rails"]
            C3_WORKHORSE["..."]
          end
        end

        subgraph C4["Cell X"]
          C4_RAILS["Rails"]
          C4_WORKHORSE["..."]
        end
      end
      end
      end

      C1_RAILS ---|poll| FF
      C1_WORKHORSE ---|poll| FF
      C2_RAILS ---|poll| FF
      C2_WORKHORSE ---|poll| FF
      C3_RAILS ---|poll| FF
      C3_WORKHORSE ---|poll| FF
      C4_RAILS ---|poll| FF
      C4_WORKHORSE ---|poll| FF
      C6_RAILS ---|poll| FF

  style R0 fill:#eee
  style C1 fill:#eee
  style C2 fill:#eee
  style C1_RAILS fill:#eee
  style C1_WORKHORSE fill:#eee
  style C2_RAILS fill:#eee
  style C2_WORKHORSE fill:#eee


  style R1 fill:#fee
  style C3 fill:#fee
  style C3_RAILS fill:#fee
  style C3_WORKHORSE fill:#fee

  style R2 fill:#efe
  style C4 fill:#efe
  style C4_RAILS fill:#efe
  style C4_WORKHORSE fill:#efe

  style R3 fill:#eef
  style C6 fill:#eef
  style C6_RAILS fill:#eef
  style C6_WORKHORSE fill:#eef
  ```

  - The aforementioned rollout strategy was conceived before the idea of Feature Gates, but these two greatly improve each other, building a powerful synergy.

  - In Cells, an Organization belongs to a specific Cell, because of that it belongs to a specific ring and all of its users share a risk-acceptance factor.
  
  - The approach taken in Cells is to mitigate risk by a strong infrastructure (and code) isolation. By pausing code changes on a predefined ring called the **perimeter**, we effectively protect certain users from the newest changes (more details on the [application deployment blueprint](https://handbook.gitlab.com/handbook/engineering/architecture/design-documents/cells/infrastructure/deployments/)).

  - We recently announced [ProtoCells](https://gitlab.com/gitlab-com/engineering-division/engineering/-/issues/50), a lightweight approach (a stop-gap solution) where our monolithic deployment is decomposed into smaller instances sharing some layers of infrastructure, but allowing a strong code deployment isolation. This allows us to split the existing userbase into rings without waiting for the completion of Cells 2.0 and the migration tools.

  - Feature Gates would elevate this, shifting the concept of rings left, dynamically binding our users to rings, and implementing automatic rollout strategies that enable features ring by ring. We would have feature release isolation and the same familiar concept, the ring, shared between Product, Development, and Infrastructure.


    | Project                             | Isolation level |
    | ----------------------------------- | --------------- |
    | Cells                               | Infrastructure  |
    | ProtoCells (temporary solution)     | Code deployment |
    | Feature Gates                       | Feature release | 

## Success Metrics

The following are proposed success metrics to measure the effectiveness of the feature gates solution:

### Quantitative Metrics (Data-Driven)

1. **Deployment Frequency**
- **What it shows:** How often new features are deployed behind gates.
- **Success Indicator:** Higher frequency indicates increased agility.

2. **Time to Rollout / Time to Market**
- **What it shows:** Time between development and feature exposure to users.
- **Success Indicator:** Shorter times show increased speed and flexibility.

3. **Rollback Frequency / Mean Time to Revert**
- **What it shows:** How often and how quickly a flagged feature is turned off due to issues.
- **Success Indicator:** Quick, low-effort rollbacks show effectiveness of flag-based mitigations.

4. **Percentage of Controlled Rollouts**
- **What it shows:** % of deployments using gradual or canary rollouts via gates.
- **Success Indicator:** Higher usage suggests good risk management and confidence in controlled exposure.

5. **Flag Lifecycle Duration**
- **What it shows:** How long feature gates remain active.
- **Success Indicator**: Shorter lifespans indicate cleaner code and disciplined flag cleanup.

6. **System Performance Impact**
- **What it shows:** CPU, memory, or latency overhead introduced by feature flag checks.
- **Success Indicator**: Minimal impact on performance.

7. **Error Rate/Incident Rate Post Rollout**
- **What it shows:** Errors or incidents after enabling features via gates.
- **Success Indicator**: Fewer issues imply gates are improving quality and safety.

### Qualitative Metrics (Feedback-Based)

1. **Developer Experience**
- **What it shows:** Ease of using, managing, and removing feature gates.
- **Measurement:** Surveys, interviews, or internal feedback loops.
- **Success Indicator:** Developers feel empowered and not burdened by gates.

2. **Product Team Autonomy**
- **What it shows:** Ability for non-engineers (e.g., PMs, marketers) to control feature exposure.
- **Success Indicator:** Positive feedback from cross-functional teams using gates independently.

3. **Customer Satisfaction**
- **What it shows:** User response to gradually introduced features.
- **Measurement:** NPS scores, feedback, support tickets.
- **Success Indicator:** Higher satisfaction and lower disruption reports.

4. **Bonus: Governance Metrics**
- Reduced number of stale/unused gates.
- Reduced frequency of flag reviews/cleanups.

## Conclusion

With a mature observability setup, well-defined governance and lifecycle management framework, and scalable infrastructure, the feature gates solution is poised to support our business through 2026 and beyond. Ongoing updates and maintenance will ensure the system remains aligned with technological advancements and evolving business requirements.

## References
- [Feature Flags Survey results](https://docs.google.com/document/d/1eQuUTiiM8PzFs--NDgOacOa6m9Sqwh5A9sHvWsTMfnI/edit?tab=t.0#heading=h.7fhqmltt32dl)
- [Feature Gate research](https://docs.google.com/document/d/1dd2vo-drmZPrsIk5wUdRmXvIP_AdPjtjk63j4MzLX70/edit?tab=t.aku1f7yj1wwl)
- [Feature Gates](https://docs.google.com/document/d/19DCi1pTeiNKQPGX1Q0GwZDXbTi5G22IDvB8C0P3nFhg/edit?tab=t.0#heading=h.pcd43qwybjob)
- [Beyond Feature Gates](https://docs.google.com/document/d/1yqyXcqw21a4hYZjQvjjYm6N_wYb3zY4-UuuD0z3gl6U/edit?tab=t.0#heading=h.gouqe6g6xhle)
- [Feature flags - product feature](https://docs.gitlab.com/operations/feature_flags/#:~:text=GitLab%20implements%20a%20single%20backend,for%20various%20languages%20and%20frameworks.)
- [Feature flags in the development of GitLab](https://docs.gitlab.com/development/feature_flags/)