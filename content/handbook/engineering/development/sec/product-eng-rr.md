---
title: "Product and Engineering R&R"
description: "Roles and responsibilities for PM, EM, and PD throughout the feature development lifecycle"
---

## Overview

This document defines the roles and responsibilities (R&R) for Product Management, Engineering Management, and Product Design throughout the feature development lifecycle. It establishes clear ownership boundaries and collaboration patterns to ensure efficient delivery and accountability.

## Feature Development Lifecycle

```mermaid
graph LR
    A["Explore & Design<br/>(PM & PD)"] -->|PRD & Design Sign-off| B["Planning<br/>(PM & EM & PD)"]
    B -->|Release Plan Sign-off| C["Execution<br/>(EM)"]
    C -->|Feature Complete| D[Release]

    style A fill:#e1f5ff
    style B fill:#fff4e1
    style C fill:#e8f5e8
    style D fill:#f0f0f0
```

### Phase 1: Explore & Design

**Owners:** Product Manager (PM) & Product Designer (PD)

This phase focuses on defining the problem space, validating the solution direction, and creating design artifacts that guide implementation.

**Product Manager:**

- Defines the problem, solution approach, and alignment with company goals
- Establishes success metrics and business impact
- Delivers a complete Product Requirements Document (PRD)
- Engages with customers for validation and feedback
- Supports high-level technical diligence of proposed solutions

**Engineering Manager:**

- Provides technical feasibility input during solution design
- Identifies technical risks, dependencies, and constraints early
- Participates actively in solution design discussions
- Flags technical debt implications
- Provides early effort estimates (SWAG) for planning purposes

**Product Designer:**

- Partners with PM to create a north star solution vision
- Conducts internal and external rapid research to validate design hypotheses
- Defines interaction patterns and advocates for user needs
- Participates in technical feasibility discussions with EM
- Creates "Design for Discussion" artifacts

**Phase Exit Criteria:** Product Leadership sign-off on PRD and design

---

### Phase 2: Planning

**Owners:** Product Manager (PM) & Engineering Manager (EM) & Product Designer (PD)

This phase translates the validated design and requirements into an executable release plan with clear scope, timeline, and resource allocation.

**Product Manager:**

- Sets release requirements and priorities
- Aligns with cross-functional stakeholders in partnership with EM
- Creates milestone release plan
- Participates in scope trade-off discussions

**Engineering Manager:**

- Breaks down work into implementable units with the team
- Makes final decisions on technical architecture and implementation approach
- Owns capacity planning and resource allocation
- Identifies cross-team dependencies and coordinates with other EMs
- Makes scope trade-off recommendations when capacity constrained
- Plans for technical debt management within the release
- Aligns with cross-functional stakeholders in partnership with PM

**Product Designer:**

- Transitions to "Design for Development" mode
- Aligns on design implementation approach with engineering
- Identifies design dependencies and risks, including design system needs
- Participates in release planning discussions
- Reviews technical trade-offs that may impact user experience

**Phase Exit Criteria:** Product, Engineering, and Design Leadership sign-off on release plan

---

### Phase 3: Execution

**Owner:** Engineering Manager (EM)

This phase focuses on delivery, with engineering taking primary ownership while maintaining active collaboration with PM and PD on scope, quality, and trade-off decisions.

**Engineering Manager:**

- Owns on-time delivery and progress tracking
- Coordinates with other engineering teams
- Makes product trade-off decisions in partnership with EM and PD, including scope adjustments when technical constraints emerge
- Makes final call on "done" definition and release readiness

**Product Manager:**

- Decides on scope changes when needed
- Makes product trade-off decisions in partnership with EM and PD
- Makes scope and trade-off decisions when technical constraints emerge
- Adjusts success metrics and acceptance criteria based on implementation realities
- Identifies and pursues quick wins or early release opportunities
- Manages customer expectations for committed features
- Coordinates cross-functional dependencies (Sales, Marketing, Support, Docs)
- Makes "ship vs. delay" decisions based on quality vs. timeline trade-offs
- Approves scope cuts or deferrals when needed

**Product Designer:**

- Supports design-related changes during implementation
- Participates in scope and trade-off decisions that affect UX
- Supports design iterations based on implementation constraints
- Validates implemented experience against design intent

---

## Responsibility Flow Diagram

```mermaid
graph TD
    subgraph "Phase 1: Explore & Design (PM & PD Own)"
        A[PM: Define Problem & Solution] --> B[PD: Create Design Vision]
        B --> C[EM: Validate Feasibility]
        A -.-> C
        C --> D{PRD & Design<br/>Sign-off}
    end

    subgraph "Phase 2: Planning (PM & EM & PD Own)"
        D -->|Approved| E[PM & EM: Create Release Plan]
        E --> F[EM: Break Down Work]
        E --> G[PD: Design for Development]
        F --> H{Release Plan<br/>Sign-off}
        G --> H
    end

    subgraph "Phase 3: Execution (EM Owns)"
        H -->|Approved| I[EM: Drive Delivery]
        I --> J[PM: Scope & Trade-off Decisions]
        I --> K[PD: Validate UX]
        J -.-> I
        K -.-> I
        I --> L[Feature Complete]
    end

    style D fill:#90EE90
    style H fill:#90EE90
    style L fill:#90EE90
```

## Escalation Management

Clear escalation paths ensure issues are routed to the right owner for quick resolution.

### Escalation Ownership

| Escalation Type | Owner | Responsibilities |
|----------------|-------|-----------------|
| **Bug Resolution** | Engineering Manager | Triage, prioritization, and resolution of bugs |
| **New Feature Requests** | Product Manager | Evaluation, prioritization, and roadmap placement |
| **UI/UX Issues** | Product Designer | Design-related problems and improvements |

### Escalation Flow

```mermaid
graph TD
    A[Customer/Internal Escalation] --> B{Issue Type?}
    B -->|Bug| C[EM: Triage & Fix]
    B -->|Feature Request| D[PM: Evaluate & Prioritize]
    B -->|UI/UX Issue| E[PD: Design Solution]

    C --> F{Severity}
    F -->|Critical| G[Immediate Action]
    F -->|Normal| H[Backlog Prioritization]

    D --> I[Roadmap Decision]
    E --> J[Design Iteration]

    style A fill:#ffcccc
    style G fill:#ff6666
    style H fill:#ffaa66
```

## Role Definitions

### Product Manager (PM)

**Focus:** The "What" and "Why"

The Product Manager owns the product vision and ensures features deliver business value and meet user needs.

- Defines product vision, strategy, and roadmap
- Gathers and synthesizes user and market requirements
- Owns prioritization and trade-off decisions
- Defines success metrics and business outcomes
- Makes final decisions on scope and feature definitions
- Maintains the product backlog

### Product Designer (PD)

**Focus:** The "How" (User Experience)

The Product Designer owns the user experience and ensures features are intuitive, accessible, and delightful.

- Owns the user experience and interface design
- Conducts user research and usability testing
- Creates wireframes, prototypes, and design specifications
- Defines interaction patterns and visual design
- Advocates for user needs and design quality
- Collaborates on feasibility during the design phase

### Engineering Manager (EM)

**Focus:** The "How" (Technical) and "When"

The Engineering Manager owns technical execution and ensures timely delivery of high-quality features.

- Owns technical architecture and implementation approach
- Manages engineering team capacity and allocation
- Responsible for delivery timelines and execution
- Makes technical trade-off decisions
- Ensures code quality and technical debt management
- Develops and grows the engineering team

## Collaboration Principles

Successful feature development requires continuous collaboration across all three roles:

- **Transparency:** Share progress, blockers, and changes openly across all roles
- **Early Involvement:** Include all roles from the earliest stages of ideation
- **Respect Expertise:** Trust each role's domain expertise and decision-making authority
- **Shared Success:** Feature success is a team achievement, not individual accomplishment
- **Proactive Communication:** Escalate risks and issues early, before they become blockers
