---
title: "Development Tooling team"
description: "The Development Tooling team’s vision is to create tools that enable GitLab team members and the wider community to contribute to GitLab efficiently, without the friction and manual toil that often come with working on large, complex software projects like GitLab."
---

## Mission

- Build state-of-the-art developer tools that are efficient and reliable, empowering developers to keep their development environments up-to-date painlessly.
- Enable contributors to contribute effeciently and rapidly to our tools and products.
- Measure what matters: improvements in developer experience, efficiency, and toil reduction, using both quantitative and qualitative metrics.

## Vision

Our vision is to create tools that enable GitLab team members and the wider community to contribute to GitLab rapidly, efficiently and reliably.

## Areas of responsibilities

```mermaid
flowchart LR
    DT[Development Tooling] --> DevEnv[Development Environements]
    DevEnv --> GDK[GitLab Development Kit]
    click GDK "https://gitlab.com/gitlab-org/gitlab-development-kit"

    DT --> ObservabilityTooling[Observability Tooling]
    ObservabilityTooling --> labkit[LabKit]
    
    DT --> DeliveryTooling[Delivery Tooling]
    DeliveryTooling --> featuregates[Feature Gates]

    DT --> CanonicalTooling[gitlab-org/gitlab tooling]
    CanonicalTooling --> StaticAnalysis[Static Analysis]

    DT --> AuxTooling[Auxiliary tooling<br><small>Useful tools for GitLab.com.</small>]
    AuxTooling --> civiz[Pipeline Visualizer]
    AuxTooling --> subparticle[Subparticle]

    click civiz "https://gitlab.com/gitlab-org/quality/engineering-productivity/pipeline-visualizer"
    click subparticle "https://gitlab.com/gitlab-org/quality/engineering-productivity/subparticle"
```

## Roadmap

As part of continous roadmapping, we'll review our roadmap quarterly, updating it as we validate or refine our approach and reflect new priorities.

### Now

**Focus:** Improve Development Environements' DX and lay foundation of FY'27 (FY26Q4)

- Improve GitLab engineering teams' onboarding experience for Development Environments
- Improve observability and monitoring capabilities for Development Environments
- FY'27 planning and groundwork:
  - Build architectural concept for modular containerised Development environments
  - Curate technical requirements, PoC and tooling of Feature Gates system for improved rollout health on SaaS
  - Provision logging standardisation mechanisms in LabKit for improved prodcution debugging

### Next

**Focus:** Build foundations for improved feature stability (FY27Q1/Q2)

- Enable engineering teams to self-serve their components' integration in Development Environments
- Improve prodcution debugging with standardised logging & metrics using LabKit
- Complete technical solutioning of Feature Gates system for improved rollout health on SaaS

### Later

**Focus:** Build foundations for improved feature stability (FY27Q3+)

- Build production-aligned Development Environments to improve team's confidence in shipped-changes 
- Provision tracing capabilities within LabKit to improve prodcution debugging and incident resolution
- Build Feature Gates system to improve rollout health on SaaS

### Keeping The Lights On (KTLO)

In addition to planned work, our team will also be responsible for ongoing maintenance and support that impacts shared tooling functionality and infrastructure, such as dependency upgrades, security vulnerabilities, critical bug fixes, etc.

## Working with us

### Meet the Team

{{< team-by-manager-slug "mgamea" >}}

### Communication

| Description            | Link                                                                                                                                         |
| ---------------------- | -------------------------------------------------------------------------------------------------------------------------------------------- |
| **GitLab Team Handle** | [`@gl-dx/development-tooling`](https://gitlab.com/gl-dx/development-tooling)                                                                     |
| **Slack Channel**      | [`#g_development_tooling`](https://gitlab.enterprise.slack.com/archives/C07UW7F3FL2)                                                           |
| **Team Issue Board**   | [Team Issue Board](https://gitlab.com/groups/gitlab-org/-/boards/8974136?label_name%5B%5D=group%3A%3Adevelopment+tooling&iteration_id=Current) |
| **Issue Tracker**      | [`gitlab-org/dx/tooling/team`](https://gitlab.com/gitlab-org/quality/tooling/team/-/issues/)                                                 |

## How we work

We're geographically distributed across AMER, APAC & EMEA regions and work asynchronously by default.

### Meetings

We meet synchronously once a week. For more information on sync meeting to plan our iterations, align on priorities and discuss any ongoing topics.

### Project Management

We follow project management process for [Infrastructure Platforms department](/handbook/engineering/infrastructure/platforms/project-management/).

For more information on current projects, refer to [parent epic](https://gitlab.com/groups/gitlab-org/quality/-/epics/114).