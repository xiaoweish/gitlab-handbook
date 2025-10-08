---
title: "AppSec process for SRF pilot"
---

## Purpose

This page outline the AppSec process for the [SRF](https://handbook.gitlab.com/handbook/security/product-security/security-review-framework/) pilot testing. SRF workflow automation is proposed in [issue](https://gitlab.com/gitlab-com/gl-security/product-security/product-security-engineering/product-security-engineering-team/-/issues/270) but since this automation is not inplace yet, manual intervention is required to drive the SRF workflow. Following the process flow shows the tasks that will be carried out by the proposed automation and these are the tasks that needs to be carried out manually by AppSec.

## SRF workflow for AppSec

From the AppSec prespective there are two main SRF workflows:
1. Security review triage
1. Security review execution

```mermaid
flowchart LR
    Start([Product Team Initiates<br/>Security Review]) --> Requested

    subgraph RequestToQueuePhase[" Security Review Triage & Assessment "]
        Requested[SecurityReview::Requested]
        InTriage[SecurityReview::In-Triage]

        Requested --> InTriage

        InTriage --> TriagePending

        subgraph InitialTriagePhase[" Initial Triage Phase "]
            TriagePending[InitialTriage:pending-answers]
            TriageAnswered[InitialTriage:answered]
            TriageCompleted[InitialTriage:Completed]

            TriagePending --> TriageAnswered
            TriageAnswered --> TriageCompleted
        end

        TriageCompleted --> RiskPending

        subgraph RiskAssessmentPhase[" Risk Assessment Phase "]
            RiskPending[RiskAssessment:pending-answers]
            RiskAnswered[RiskAssessment:answered]
            RiskCompleted[RiskAssessment:Completed]

            RiskPending --> RiskAnswered
            RiskAnswered --> RiskCompleted
        end

        RiskCompleted --> Queued[SecurityReview::Queued]
    end

    Queued --> InProgress

    subgraph SecurityReviewPhase[" Security Review Execution "]
        InProgress[SecurityReview::In-Progress]
        Completed[SecurityReview::Completed]

        InProgress --> Completed
    end

    Completed --> End([Security Review<br/>Complete])

    style Start fill:#e1f5e1
    style Requested fill:#cce5ff
    style InTriage fill:#fff3cd
    style Queued fill:#d1ecf1
    style InProgress fill:#ffeaa7
    style Completed fill:#d4edda
    style End fill:#e1f5e1
    style RequestToQueuePhase fill:#f0f8ff,stroke:#4a90e2,stroke-width:3px
    style InitialTriagePhase fill:#fff9e6,stroke:#f39c12,stroke-width:2px
    style RiskAssessmentPhase fill:#fff9e6,stroke:#f39c12,stroke-width:2px
    style SecurityReviewPhase fill:#e8f5e9,stroke:#4caf50,stroke-width:3px
```

### Security review triage

This workflow is centered around the product issue/epic for which the security review is requested. The workflow can be brokendown further into two stage:
Initial Triage Phase and Risk Assessment Phase.

#### Initial Triage phase

In this phase the aim is to decide whether the product feature should be primary reviwed by InfraSec or/and AppSec and following are the main steps.

1. Product team request a security review of a feature by adding label `SecurityReview::Requested`.
1. AppSec team add the [intial triage questions](../product-security/security-review-framework/#initial-triage-questions) in the requested issue and add the labels `initial-triage::pending-answers` and `SecurityReview::InitialTriage` to the issue and ping product team for adding Y/N resposnes.
1. The product team then adda response to intial triage questions and adds the label `initial-triage::answered`.
1. AppSec team then review the answers based and based on the [team routing logic](../product-security/security-review-framework/#team-routing-logic) decides whether to add AppSec or InfraSec risk assessment questions. Also, `initial-triage::completed` is added to the issue to indicate the completion of initial triage.

#### RiskAssessmentPhase phase

In this phase the target is to identify the security risk score of the feature and determine which type of review is required for the feature. The steps involved are

1. The AppSec team, based on the outcome of Initial triage phases select the [relevant risk dimension](../product-security/security-review-framework/#2-team-specific-risk-assessment-models) questions and add them to the feature issue/epic and ping the product team for answers. `risk-calculation::pending-answers` and `SecurityReview::RiskCalculation` labels are also added.
1. The product team then answers these questions and adds the label `risk-calculation::answered`.
1. The AppSec team review these answers and [calculates the Risk Score](../product-security/security-review-framework/#risk-score-calculation) and [Security Review Priority](../product-security/security-review-framework/#security-review-priority) for the review request.
1. The AppSec team then creates a security review epic in the ProdSec Ingestion group or project to track the security review of the product feature.
1. AppSec team adds


### State changes on the feature issues or epic

```mermaid
flowchart LR
    Start([Product Team Initiates<br/>Security Review]) --> Requested[SecurityReview::Requested]

    Requested --> InTriage[SecurityReview::In-Triage]

    InTriage --> Queued[SecurityReview::Queued]

    Queued --> InProgress[SecurityReview::In-Progress]

    InProgress --> Completed[SecurityReview::Completed]

    Completed --> End([Security Review<br/>Complete])

    style Start fill:#e1f5e1
    style Requested fill:#cce5ff
    style InTriage fill:#fff3cd
    style Queued fill:#d1ecf1
    style InProgress fill:#ffeaa7
    style Completed fill:#d4edda
    style End fill:#e1f5e1
```

### 1. Security Team Routing



During the pilot roll out the SRF will be tested with a selected list of product groups. There are two issue board one for tracking Security Review request of issues https://gitlab.com/groups/gitlab-org/-/boards/9761359 and another for epics https://gitlab.com/groups/gitlab-org/-/epic_boards/2080040

```mermaid
sequenceDiagram

        participant ProdSecQueue as Product Security Engagements Group
        participant Auto as Automation
        participant F as Feature Epic/Issue
        participant P as Product team


        P->>F: 1. Add label `SecurityReview:Requested`
        Auto->>F: 2. Comment Initial Triage Question
        Auto->>F: 3. Add label `initial-triage:pending-answers`, `SecurityReview:InitialTriage`
        P->>F: 4. Respond to Initial Triage Questions
        P->>F: 5. Add label `initial-triage:answered`
        Auto->>F: 6. Run Decision logic on Answers
        Auto->>F: 7. Add label `initial-triage:completed`
        Auto->>F: 8. Comment Risk Dimensions questionnaire
        Auto->>F: 9. Add label `risk-calculation:pending-answers`,`SecurityReview:RiskCalculation`
        P->>F: 10. Respond to Risk Dimensions questionnaire
        P->>F: 11. Add label `risk-calculation:answered`
        Auto->>F: 12. Run Decision logic on Answers
        Auto->>ProdSecQueue: 13. Create an Epic to track the Security Review
        Auto->>ProdSecQueue: 14. Create Child issue for each Activity
        Auto->>F: 15. Add label `SecurityReview:Queued`


```
## Label Guide
### Feature Issue/Epic Labels

|Labels|Category|Purpose|Added by|
|---|---|---|---|
|SecurityReview::Requested|SecurityReview status|Label to be added to feature issue or epic for requesting a security review|Review requestor|
|SecurityReview::In-Triage|SecurityReview status|Indicates that the feature issue or epic is being triaged to determine the feature risk level and type of security review|SRF|
|SecurityReview::Queued|SecurityReview status|Indicates that the feature risk level and type of security review is determined by SRF and is queued for security review|SRF|
|SecurityReview::In-Progress|SecurityReview status|Indicates that the feature is being reviewed by Security Team|Reviewer|
|SecurityReview::Completed|SecurityReview status|Indicates that the Security review is completed|Reviewer|
|InitialTriage:pending-answers|InitialTriage status|Initial triage questions are added to the feature issue or epic for response from product team|SRF|
|InitialTriage:answered|InitialTriage status|Initial triage questions are answered from product team and is queued for review by SRF|Review requestor|
|InitialTriage:Completed|InitialTriage status|Review of initial triage questions are completed and team routing logic is executed|SRF|
|AppSecReview:Triggered|InitialTriage outcome|Indicated AppSec review was triggered based on the review of initial triage questions|SRF|
|InfraSecReview:Triggered|InitialTriage outcome|Indicated InfraSec review was triggered based on the review of initial triage questions|SRF|
|RiskAssessment:pending-answers|RiskAssessment status|Risk assessment questions are added to the feature issue or epic for response from product team|SRF|
|RiskAssessment:answered|RiskAssessment status|Risk assessment questions are answered by the product team and is queued for review by SRF|Review requestor|
|RiskAssessment:Completed|RiskAssessment status|Review of risk assessment questions are completed and risk score is determined|SRF|
|RiskScore:Critical/High/Medium/Low|RiskAssessment outcome|Indicated the determined risk level of the feature|SRF|
|DataSecReview:Triggered|RiskAssessment outcome|Indicates Data Security review is triggered based on the RiskAssessment outcome|SRF|
|SPAReview:Triggered|RiskAssessment outcome|Indicates SPA Security review is triggered based on the RiskAssessment outcome|SRF|
|SPAReview:Queued|SPAReview status|Indicates feature is in queue for SPA Security review and a corresponding SPA Security review request is created|SRF|
|SPAReview:In-Progress|SPAReview status|Indicates SPA Security review is in progress|SPA reviewer|
|SPAReview:Completed|SPAReview status|Indicates that SPAReview Security review is in completed|SPAReview reviewer|
|DataSecReview:Queued|DataSecReview status|Indicates feature is in queue for Data Security review and a corresponding DataSec review request is created|SRF|
|DataSecReview:In-Progress|DataSecReview status|Indicates DataSecReview Security review is in progress|DataSecReview reviewer|
|DataSecReview:Completed|DataSecReview status|Indicates that DataSecReview Security review is in completed|DataSecReview reviewer|
|InfraSecReview:Queued|InfraSecReview status|Indicates feature is in queue for InfraSec Security review and a corresponding InfraSec review request is created|SRF|
|InfraSecReview:In-Progress|InfraSecReview status|Indicates InfraSecReview Security review is in progress|InfraSecReview reviewer|
|InfraSecReview:Completed|InfraSecReview status|Indicates that InfraSecReview Security review is in completed|InfraSecReview reviewer|
|AppSecReview:Queued|AppSecReview outcome|Indicates that the feature is in queue for AppSecReview Security review and a corresponding AppSecReview review request is created|SRF|
|AppSecReview:In-Progress|AppSecReview status|Indicates that InfraSecReview Security review is in progress|AppSec reviewer|
|AppSecReview:Completed|AppSecReview status|Indicates that AppSecReview Security review is in completed|AppSec reviewer|
|Process::ManualIntervention|Process Automation|When automation fails and manual intervention steps are required|Reviewer|
|Process::AutoCompleted|Process Automation|When triage/assessment phases complete fully through automation|Reviewer|
|SRFFeedback::Positive|Developer Experience|Direct positive satisfaction tracking from developers|Developer/Survey|
|SRFFeedback::Negative|Developer Experience|Direct negative feedback tracking from developers|Developer/Survey|
|PostReview::IncidentOccurred|Post-Review Tracking|Link security incidents to previously reviewed features|Security team|

### Issues Labels

|Labels|Category|Purpose|Added by|
|---|---|---|---|
|SDX-Design::Flaw|SDX-Design review outcome|Flag design flaw issues created from SDX-Design review|SDX-Design reviewer|
|SDX-Design::Recommendation|SDX-Design review outcome|Flag security recommendation issue created from SDX-Design review|SDX-Design reviewer|
|SDX-Code::Vulnerability|SDX-Code review outcome|Flag `bug::vulnerability` issues created from SDX-Code review of MRs|SDX-Code reviewer|
|SDX-Code::Recommendation|SDX-Code review outcome|Flag code recommendation issues created from SDX-Code review of MRs|SDX-Code reviewer|

### MR Labels

|Labels|Category|Purpose|Added by|
|---|---|---|---|
|SDX-Code::Issue-Identified|SDX-Code review outcome|To indicate that security vulnerability or recommendation was identified in the MR|SDX-Code reviewer|
|SDX:Code|SDX-Code review|Indicates that the MR is for a feature that is flagged by the SRF for SDX code review and code review is requested. AppSecWorkflow labels will be used to track the status of code review|SDX-Code reviewer|

### Security Review Epic Labels

|Labels|Category|Purpose|Added by|
|---|---|---|---|
|SLO::Breached|SLO Tracking|To directly flag when reviews exceed defined SLO timeframes|Automated system/SRF|
|SLO::AtRisk|SLO Tracking|Early warning when review is approaching SLO time limits|Automated system/SRF|
|SLO::Met|SLO Tracking|Positive confirmation that review completed within SLO|Automated system/SRF|

### Security Review Team-Specific Issue Labels

#### Security Review AppSec Review Issue

|Labels|Category|Purpose|Added by|
|---|---|---|---|
|AssignedTo::AppSec|Team Assignment|Clear ownership tracking for AppSec team assignments|SRF|

#### Security Review InfraSec Review Issue

|Labels|Category|Purpose|Added by|
|---|---|---|---|
|AssignedTo::InfraSec|Team Assignment|Clear ownership tracking for InfraSec team assignments|SRF|

#### Security Review DataSec Review Issue

|Labels|Category|Purpose|Added by|
|---|---|---|---|
|AssignedTo::DataSec|Team Assignment|Clear ownership tracking for DataSec team assignments|SRF|

#### Security Review SPA Review Issue

|Labels|Category|Purpose|Added by|
|---|---|---|---|
|AssignedTo::SPA|Team Assignment|Clear ownership tracking for SPA team assignments|SRF|






