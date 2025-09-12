---
title: "Development Analytics Group"
description: "Development Analytics Group under Developer Experience Stage"
---

## Common Links

| **Category**            | **Handle**                                                                                                                 |
|-------------------------|----------------------------------------------------------------------------------------------------------------------------|
| **GitLab Group Handle** | [`@gl-dx/development-analytics`](https://gitlab.com/gl-dx/development-analytics)                                           |
| **Slack Channel**       | [`#g_development_analytics`](https://gitlab.enterprise.slack.com/archives/C064M4D2V37)                                     |
| **Slack Handle**        | `@dx-development-analytics`                                                                                                |
| **Team Boards**         | [`Team Issues Board`](https://gitlab.com/groups/gitlab-org/-/boards/8966549?label_name%5B%5D=group::development%20analytics), [`Team Epics Board`](https://gitlab.com/groups/gitlab-org/-/epic_boards/2068920?label_name[]=group%3A%3Adevelopment%20analytics), [`Support Requests`](https://gitlab.com/groups/gitlab-org/-/boards/9098093?label_name%5B%5D=development-analytics::support-request)                                           |
| **Issue Tracker**       | [`tracker`](https://gitlab.com/groups/gitlab-org/quality/dx/analytics/-/issues)                                            |
| **Team Repositories** | [development-analytics](https://gitlab.com/gitlab-org/quality/analytics)                                                   |

## Mission

Our mission is to enhance developer efficiency by delivering actionable insights, optimizing pipeline performance, and building scalable productivity tools that measurably improve the software development lifecycle.

## Vision

We envision a future where GitLab's development workflows are seamless, insightful, and empowered by data. The Development Analytics team will:

- Establish GitLab as the industry benchmark for measurable developer productivity
- Improve cycle time to industry-leading standards through tooling and practices
- Create intuitive, powerful analytics dashboards that drive informed development decisions
- Deploy AI-powered systems that optimize pipeline performance and resource utilization

## Team members

{{< team-by-manager-slug manager="pjphillips" team="Development Analytics(.*)" >}}

## Core Responsibilities

```mermaid
flowchart LR
    DA[Development Analytics Team]

    DA --> MRCT[MR Cycle Time Improvement]
    DA --> Tools[Tooling Maintenance]

    MRCT --> Analytics[Analytics & Observability]
    MRCT --> ExecTime[Pipeline Execution Time Optimization]
    MRCT --> ReviewEng[Review Engagement Enhancement]
    MRCT --> PipeStab[Pipeline Stability Assurance]

    Tools --> Triage[Triage Ops]
    Tools --> Roulette[GitLab Roulette]
    Tools --> Danger[Dangerfiles]
    Tools --> EPInfra[Engineering Productivity Infrastructure]
    Tools --> CNG[CLI for Cloud Native GitLab deployment]

    click Triage "https://gitlab.com/gitlab-org/quality/triage-ops"
    click Roulette "https://gitlab.com/gitlab-org/gitlab-roulette"
    click Danger "https://gitlab.com/gitlab-org/ruby/gems/gitlab-dangerfiles"
    click EPInfra "https://gitlab.com/gitlab-org/quality/engineering-productivity-infrastructure"
    click Analytics "https://gitlab.com/groups/gitlab-org/-/epics/16185"
    click ExecTime "https://gitlab.com/groups/gitlab-org/-/epics/15989"
    click ReviewEng "https://gitlab.com/groups/gitlab-org/-/epics/16028"
    click PipeStab "https://gitlab.com/groups/gitlab-org/-/epics/16186"
    click MRCT "https://gitlab.com/groups/gitlab-org/-/epics/16026"
    click CNG "https://gitlab.com/gitlab-org/gitlab/-/tree/master/qa/gems/gitlab-cng"
```

## Roadmap

As part of our commitment to aligning with GitLab's company goals, our team conducts a thorough review of company-level Roadmap and [Objectives and Key Results (OKRs)](/handbook/company/okrs/) at the beginning of each quarter. This process ensures that our efforts are strategically focused on delivering high-impact results that contribute to the broader organizational objectives. View the [Development Analytics Roadmap for FY26](https://gitlab.com/groups/gitlab-org/-/epics/16026) for detailed insights and upcoming priorities

## Custom Tooling and Dogfooding

GitLab [dogfoods](/handbook/values/#dogfooding) extensively. The Development Analytics team builds custom tooling to address GitLab functionality gaps, creating a valuable feedback loop between internal needs and product development.

### The Custom Data ↔ Custom Tooling Loop

Over the years, we've built custom tooling for missing GitLab features (triage-ops, test health management, CI observability, in-job metrics). This custom tooling generates **custom data** that's not part of GitLab's production database.

**By integrating custom tooling as product features, we achieve:**

- Features that benefit customers (if it helps us as customer zero, it likely helps others)
- Custom data becomes product data, available by default in visualizations
- Reduced technical debt from maintaining custom solutions
- Every improvement benefits both customers and internal teams

### Current Custom Tooling

#### CI/CD Pipeline Observability

| Tool | Purpose | Repository | Status | Product Potential |
|------|---------|------------|--------|-------------------|
| **CI Alerts** | Real-time alerting for pipeline failures and performance issues | [ci-alerts](https://gitlab.com/gitlab-org/quality/analytics/ci-alerts) | Active | High - Could become native pipeline alerting |
| **CI/CD Pipelines Observability** | Pipeline visualizer, failure categorization, CI log scraping for custom metrics, and comprehensive analytics requiring tests as first-class citizens and runner improvements | [Epic #22](https://gitlab.com/groups/gitlab-org/quality/analytics/-/epics/22), [Pipeline Visualizer](https://pipeline-visualizer-gitlab-org-quality-engineeri-bcf92e4999c4df.gitlab.io/), [Failure Categories](https://gitlab.com/gitlab-org/quality/triage-ops/-/blob/master/doc/failure_categories.md) | Active | High - Requires runner epic and native test concept in product |
| **Snowflake Observability** | Custom dashboards and analytics for GitLab.com operations and performance | [snowflake-dashboard-sql](https://gitlab.com/gitlab-org/quality/analytics/snowflake-dashboard-sql) | Active | High - Could be integrated directly in product |

#### Triage and Issue Management Automation

| Tool | Purpose | Repository | Status | Product Potential |
|------|---------|------------|--------|-------------------|
| **Triage Ops (Reactive)** | Real-time automated issue and MR triage using custom policies and reactive engine | [triage-ops](https://gitlab.com/gitlab-org/quality/triage-ops) | Active | High - Advanced real-time triage automation |
| **Triage Ops (Scheduled)** | Scheduled triage operations including weekly team reports and batch processing | [triage-ops](https://gitlab.com/gitlab-org/quality/triage-ops) | Active | High - Could benefit many customers (for example, weekly team reports) |

#### Review and Code Quality Tools

| Tool | Purpose | Repository | Status | Product Potential |
|------|---------|------------|--------|-------------------|
| **GitLab Roulette** | Intelligent reviewer assignment system that considers domain expertise, availability, and workload | [gitlab-roulette](https://gitlab-org.gitlab.io/gitlab-roulette/) | Active | High - Core developer workflow improvement |
| **GitLab Danger Files** | Standardized CI-based code review automation and policy enforcement | [gitlab-dangerfiles](https://gitlab.com/gitlab-org/ruby/gems/gitlab-dangerfiles) | Active | High - Demonstrates advanced merge request automation |
| **Renovate Bot** | Automated dependency management across GitLab projects | [renovate-gitlab-bot](https://gitlab.com/gitlab-org/frontend/renovate-gitlab-bot) | Active | High - Multiple teams built similar solutions, clear product need |

#### Test Health and Quality Management

| Tool | Purpose | Repository | Status | Product Potential |
|------|---------|------------|--------|-------------------|
| **Flaky Tests Management** | RSpec report parsing from job artifacts, automated test behavior analysis, GitLab issue creation for test health tracking, and data pipeline to GCS/Snowflake | [gitlab_quality-test_tooling](https://gitlab.com/gitlab-org/ruby/gems/gitlab_quality-test_tooling) | Active | High - Native test results concept missing from product |
| **Slow Tests Management** | RSpec profiling and analysis with custom frontend/backend for test performance insights | [RSpec profiling stats](https://gitlab-org.gitlab.io/rspec_profiling_stats/), [gitlab_quality-test_tooling](https://gitlab.com/gitlab-org/ruby/gems/gitlab_quality-test_tooling) | Active | Medium - Built but limited team adoption/reaction |

#### Incident and Process Management

| Tool | Purpose | Repository | Status | Product Potential |
|------|---------|------------|--------|-------------------|
| **Main Branch Broken Process** | Automated identification, incident management, response, and revert MR handling | [broken main branch workflow](/handbook/engineering/workflow/#broken-master) | Active | High - Critical workflow for maintaining stable main branches |

#### Data and Analytics Infrastructure

| Tool | Purpose | Repository | Status | Product Potential |
|------|---------|------------|--------|-------------------|
| **Data Pipelines** | Custom data processing pipelines feeding Snowflake dashboards and analytics | [test_tooling project](https://gitlab.com/gitlab-org/ruby/gems/gitlab_quality-test_tooling), various GCS buckets, [internal events](https://docs.gitlab.com/development/internal_analytics/internal_event_instrumentation/), [Snowflake SQL queries](https://gitlab.com/gitlab-org/quality/analytics/snowflake-dashboard-sql), [alerting](https://gitlab.com/gitlab-org/quality/analytics/ci-alerts) | Active | Medium - Could be integrated directly in product |

## Dashboards

### Pipeline Duration Analytics

- [Pipeline Duration Analytics](https://app.snowflake.com/ys68254/gitlab/#/dx-pipeline-durations-d4NWA2TAT)
- [Job Execution Analytics](https://app.snowflake.com/ys68254/gitlab/#/dx-job-durations-dPkG7M61u)
- [Pipeline Tier Analysis](https://app.snowflake.com/ys68254/gitlab/#/dx-pipeline-tiers-dS2zNDPHP)
- [Long-Running Test Analysis](https://app.snowflake.com/ys68254/gitlab/#/dx-weekly-long-running-qa-jobs-d8JKf0WUW)

### Pipeline Stability Analytics

- [Main Branch Incident Analytics](https://app.snowflake.com/ys68254/gitlab/#/dx-master-broken-incident-overview-dVcWBjizf)
- [E2E Test Analytics](https://dashboards.quality.gitlab.net/)

*Note: Access to these dashboards requires appropriate permissions. Contact team leads for access requests.*

## How we work

### Philosophy

- We prioritize asynchronous communication and a handbook-first approach, in line with GitLab's all-remote, timezone-distributed structure.
- We emphasize the [Maker's Schedule](https://www.paulgraham.com/makersschedule.html), focusing on productive, uninterrupted work.
- Most critical recurring meetings are scheduled on Tuesdays and Thursdays.
- We dedicate 3–4 hours weekly for focused learning and innovation. This protected time enables the team to explore emerging technologies, conduct proof-of-concepts, and stay current with industry trends. Meeting requests during these blocks require advance notice.
- All meeting agendas can be found in the [Team Shared Drive](https://drive.google.com/drive/folders/1uZg0J5hYsOUu3WMNR-PoAcmrhhmDxxoA?usp=drive_link) as well as in the meeting invite.

### Meetings/Events

| Event                        | Cadence                                     | Agenda                                                                                                                                                          |
|------------------------------|---------------------------------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------|
| End-of-Week progress update  | Once a week (Wednesday)                     | Summarize status, progress, ETA, and areas needing support in the weekly update in issues and Epics. We leverage [epic-issue-summaries bot](https://gitlab.com/gitlab-com/gl-infra/epic-issue-summaries) for automated status checks |
| Team meeting                 | Twice a month on Tuesday 4:00 pm UTC        | [Agenda](https://docs.google.com/document/d/1gtghZCYeg42cMbQ8mWnjBcsu4maMO4OFA0xcQ8MfRHE/edit?usp=sharing)                                                      |
| Monthly Social Time          | Monthly on last Thursday 4:00 pm UTC        | No agenda, fun gathering. Choose one of the slots based on your timezone alignment. Read [Virtual team building](/handbook/finance/expenses/#team-building)     |
| Quarterly Business Report    | Quarterly                                   | Contribute to [team's success, learnings, innovations and improvement opportunities for each business quarter](https://gitlab.com/groups/gitlab-org/quality/quality-engineering/-/epics/61) |
| 1:1 with Engineering Manager | Weekly                                      | Discuss development goals (see the [1:1 guidelines](/handbook/leadership/1-1/))                                                                                |
| Team member's coffee chats   | Once/twice a month                          | Optional meetings for team members to regularly connect                                                                                                        |

### Yearly Roadmap Planning

- Each financial year, we create a roadmap to ensure visibility and alignment.
- We conduct an intensive month-long exercise (usually in Q4) to gather input from stakeholders.
- DRIs take the lead drafting the roadmap using the [roadmap prep-work template](https://gitlab.com/gitlab-org/quality/analytics/work-log/-/blob/main/templates/roadmap-pre-work-template.md?ref_type=heads)).
- Once the roadmap is approved, during our bi‑weekly team meetings, we review progress, address blockers, and gather feedback on the planned roadmap work.

### Iterations

Once the yearly roadmap is defined, we structure our work using [GitLab Iterations](https://docs.gitlab.com/ee/user/group/iterations/) within a twice-a-month iteration model. This approach ensures consistent progress tracking, clear priorities, and iterative improvements. Here are our [current iteration board](https://gitlab.com/groups/gitlab-org/-/boards/9114071?label_name%5B%5D=group::development%20analytics&iteration_id=Current) and [previous iterations](https://gitlab.com/groups/gitlab-org/-/boards/9114585?label_name%5B%5D=group::development%20analytics) for reference. As a team, we make sure:

1. Each issue is assigned to a [Development Analytics Iteration](https://gitlab.com/groups/gitlab-org/-/cadences/).
2. Issues that are not worked on within the iteration automatically roll over to the next iteration.
3. In every twice-a-month team meeting, we review the iteration boards and track velocity using burndown charts.

### Internal Rotation & Support Requests

#### Internal Rotation

We use [an internal rotation](https://gitlab.com/gitlab-org/quality/analytics/internal-rotation#process) for support requests and other team maintenance tasks. This frees up time for other Engineers in the team to work on planned work.

#### Support Requests

- If one finds a bug, needs assistance, or identifies an improvement opportunity then raise support requests using the `~"group::Development Analytics"` and `~"development-analytics::support-request"` labels. If the issue is urgent, escalate to the designated Slack channel - [`#g_development_analytics`](https://gitlab.enterprise.slack.com/archives/C064M4D2V37).
- If a request first comes through Slack, either the requester or a `group::Development Analytics` member should open an issue with the correct labels to ensure proper tracking and triage.
- The team reviews the [support request board](https://gitlab.com/groups/gitlab-org/-/boards/9098093?label_name%5B%5D=development-analytics%3A%3Asupport-request) and prioritizes accordingly. Generally, the team reserves ~20% of weekly time for support tasks, though this may vary based on current priorities.

### Tools/Repository Maintenance

- Team does not automatically watch every new issue created in each group-owned repository—use the group labels or escalate in Slack to ensure visibility.
- We highly promote self-served Merge Requests. If one already identified a fix or improvement, we request opening an MR for faster turnaround. The `~group::development analytics` maintainers will review and merge as appropriate.
- Feature work and bug fixes follow the team's current priorities.
- Find the version management rituals for `~group::development analytics` owned repositories:

| Repository                             | Release Process                                                                                 |
|----------------------------------------|-------------------------------------------------------------------------------------------------|
| **gitlab-roulette**                    | Version updates are not scheduled on a set cadence. A release can be cut whenever a version-update MR is submitted. |
| **gitlab-dangerfiles**                 | Same as above—no regular cadence; release triggered by a version-update MR.                     |
| **triage-ops**                         | A new release is initiated after merging a new commit into the default branch.                            |
| **engineering-productivity-infrastructure** | Dependency update MRs are generated by Renovate bot.                                            |

### Automated Label Migration

For details on label migration, see the [Handbook entry for creating label migration triage policy with GitLab Duo Workflow](https://handbook/engineering/infrastructure-platforms/developer-experience/development-analytics/create-triage-policy-with-gitlab-duo-workflow-guide).

### Our Data Needs

Our team requires flexible and responsive data infrastructure to support **rapid experimentation** and **real-time monitoring**. This section outlines our current platform capabilities and decision-making framework for choosing the appropriate data platform.

#### Current State Analysis

| Requirement | Our Expectation | Why We Need This | Snowflake | Internal Events (Snowflake)* | BigQuery + Grafana |
|-------------|-----------------|------------------|-----------|-------------------|-------------------|
| **Data Latency** | < 30 minutes | Real-time incident detection, main branch broken monitoring | ❌ 12+ hours for GitLab.com data** | ❌ 12+ hours for GitLab.com data** | ✅ < 5 minutes |
| **Self-service Access** | No approval workflows | Rapid experimentation without delays | ❌ Approval needed | ✅ MR review only | ✅ Available |
| **Email/Slack Alerts** | Native integration | Automated incident response and monitoring | ❌ Not available (requires Tableau) | ❌ Not available | ✅ Native support |
| **Flexible Data Sources** | Self-service addition | Quick iteration from idea to experiment | ❌ Data team required | ✅ MR review only | ✅ Self-service |
| **Programmatic API** | Full API access | Automated data processing and integration | ⚠️ Some friction, high security requirements | ⚠️ Some friction, high security requirements | ✅ Full Ruby client |

*Internal Events is a mechanism to push data to Snowflake through MR reviews rather than data team projects, but the resulting data still suffers from GitLab.com data availability delays and other limitations.

**GitLab.com Data Limitations:** We can ingest data from a GCS bucket quite quickly, including real-time streaming if needed. For GitLab.com, we're constrained by the schedule of when data becomes available to us. More details are available in the [internal handbook](https://internal.gitlab.com/handbook/enterprise-data/platform/pipelines/saas-gitlab-com/#slo-explaination).

**TLDR:** We receive a snapshot replica twice per day and refresh our Data Platform (Snowflake) data accordingly. This explains the significant delay in data refreshment.

**Project Siphon - Real-time Solution:** We're working on Change Data Capture (CDC) on Postgres to stream data directly to endpoints like Snowflake and ClickHouse. This project is currently in POC phase with 10 tables and will expand beyond that scope.

#### Alternative Data Setup

To address these GitLab.com data availability limitations, we've implemented and validated an alternative setup using:

- **BigQuery** for data storage and querying with partitioned tables and 6-month retention
- **Grafana** for visualization and alerting with official BigQuery plugin
- **Ruby components** for data ingestion and programmatic API access
- **Direct data ingestion** for real-time data feeds (bypassing GitLab.com snapshot dependency)

**Proven Capabilities** (validated through CI cache analytics PoC):

- ✅ **Near-real-time data**: <5 minutes vs GitLab.com snapshot-dependent delay
- ✅ **Easy alerting**: Grafana dashboard with Slack alerts configured
- ✅ **Programmatic API access**: Ruby BigQuery client working
- ✅ **Data aggregation**: SQL analytics and time-series analysis functional
- ✅ **Cost monitoring**: Built-in BigQuery cost estimation and tracking

This setup enables faster iteration cycles and real-time monitoring capabilities by collecting data directly rather than waiting for GitLab.com snapshot availability.

#### Data Platform Decision Framework

Use this decision tree to determine the appropriate data platform for your use case:

```mermaid
flowchart TD
    A[Data Platform Decision] --> B{Need near-real-time data?}

    B -->|YES| C{Need alerting?}
    B -->|NO| D{Data already in Snowflake?}

    C -->|YES| E[BigQuery + Grafana]
    C -->|NO| F[BigQuery + Grafana]

    D -->|YES| G{Can accept GitLab.com snapshot delay?}
    D -->|NO| H{Can accept GitLab.com snapshot delay?}

    G -->|YES| I{Need alerting capabilities?}
    G -->|NO| J[BigQuery + Grafana]

    H -->|YES| K[Internal Events]
    H -->|NO| L[BigQuery + Grafana]

    I -->|YES| M[Grafana with Snowflake or BigQuery + Grafana]
    I -->|NO| N[Snowflake or Internal Events]

    style E fill:#e1f5fe
    style F fill:#e1f5fe
    style J fill:#e1f5fe
    style L fill:#e1f5fe
    style M fill:#fff3e0
    style N fill:#e8f5e8
    style K fill:#e8f5e8
```

**Legend:**

- 🔵 Blue: BigQuery + Grafana (proven solution)
- 🟡 Orange: Mixed approach (Snowflake + Grafana)
- 🟢 Green: Snowflake only (when requirements align)

#### Path to Consolidation

If the GitLab.com data availability constraints are addressed, we should consolidate to a single platform to align with company standards and reduce maintenance overhead.

**Current Improvement Initiatives:**

| Requirement Gap | Initiative | Status | Link |
|-----------------|------------|--------|------|
| **GitLab.com Data Latency** | 🚀 **Project Siphon** - Change Data Capture (CDC) on Postgres to stream data directly to Snowflake and ClickHouse | 🔄 In Progress (POC with 10 tables, expanding scope) | [Issue #156](https://gitlab.com/gitlab-org/quality/analytics/team/-/issues/156#note_2589955872) |
| **Custom Data Latency** | ⚡ Increase ingestion frequency for non-GitLab.com data sources | 💡 Possible (GCS streaming already supported) | [Issue #156](https://gitlab.com/gitlab-org/quality/analytics/team/-/issues/156#note_2589955872) |
| **Self-service Access** | 🔓 Enable Snowflake access by default for all GitLab team members | 📝 Proposed | [Issue #22919](https://gitlab.com/gitlab-data/analytics/-/issues/22919) |
| **Email/Slack Alerts** | 📊 Set up Snowflake as Grafana data source for alerting | 📝 Proposed | [GDK Issue #2795](https://gitlab.com/gitlab-org/gitlab-development-kit/-/issues/2795#note_2653886570) |
| **Programmatic API** | 🔑 Snowflake service accounts process | ✅ Available | [Handbook Process](https://internal.gitlab.com/handbook/enterprise-data/platform/snowflake/#snowflake-service-accounts-for-other-teams) |

#### When to Reassess

We should evaluate platform capabilities and reassess our data infrastructure decisions **once every quarter**, particularly monitoring the progress of Project Siphon's real-time data streaming capabilities.
