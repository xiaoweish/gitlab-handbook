---
title: "AppSec process for SRF pilot"
---

## Purpose

This page outline the AppSec process for the [SRF](https://handbook.gitlab.com/handbook/security/product-security/security-review-framework/) pilot testing. SRF workflow automation is proposed in [issue](https://gitlab.com/gitlab-com/gl-security/product-security/product-security-engineering/product-security-engineering-team/-/issues/270) but since this automation is not inplace, manual intervention is required to drive the SRF workflow. Following the process flow which shows the tasks of the proposed automation and these are the tasks that needs to be carried out manually by AppSec.

```mermaid
sequenceDiagram

        participant S as Product Security Engagements Group
        participant A as Automation
        participant F as Feature Epic/Issue
        participant P as Product team


        P->>F: 1. Add label `SecurityReview:Requested`
        A->>F: 2. Comment Initial Triage Question
        A->>F: 3. Add label `initial-triage:pending-answers`, `SecurityReview:InitialTriage`
        P->>F: 4. Respond to Initial Triage Questions
        P->>F: 5. Add label `initial-triage:answered`
        A->>F: 6. Run Decision logic on Answers
        A->>F: 7. Add label `initial-triage:completed`
        A->>F: 8. Comment Risk Dimensions questionnaire
        A->>F: 9. Add label `risk-calculation:pending-answers`,`SecurityReview:RiskCalculation`
        P->>F: 10. Respond to Risk Dimensions questionnaire
        P->>F: 11. Add label `risk-calculation:answered`
        A->>F: 12. Run Decision logic on Answers
        A->>S: 13. Create an Epic to track the Security Review
        A->>S: 14. Create Child issue for each Activity
        A->>F: 15. Add label `SecurityReview:Queued`

```

## Pilot process

There are two issue board one for tracking Security Review request one for issues https://gitlab.com/groups/gitlab-org/-/boards/9761359 and another for epics https://gitlab.com/groups/gitlab-org/-/epic_boards/2080040

