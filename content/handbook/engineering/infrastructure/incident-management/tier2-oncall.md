---
title: Tier 2 On-Call
---

The Tier-2 SME On-Call program enhances incident response by establishing a second tier of specialized support. Subject Matter Experts (SMEs) provide domain-specific knowledge to help resolve complex incidents faster, improve MTTR (Mean Time To Recover), and increase ownership and accountability for service reliability.

## Pilot Program (24x5 Coverage)

Tier 2 was introduced at GitLab in 2025. The target for the program is to provide 24/7/365 coverage but in practise many teams are not set up for this coverage.

The Pilot Program aims to onboard subject matter experts to cover ordinary working hours. Also referred to as 27x5 coverage. 90% of S1 and S2 incidents take place during ordinary working hours, so the Pilot was viewed as an acceptable first iteration towards full coverage.

The Pilot Program was cleared with Legal, HR, and the German, Dutch and French Works Councils.

Before promoting a rotation on the Pilot Program to 24x7 coverage, sign-off is required. If you are considering promoting your rotation, please ask in the Slack channel named [#tier2-sme-rollout](https://gitlab.enterprise.slack.com/archives/C089VUTQLV6) for more details.

## Onboarding

To initiate onboarding of a new Tier 2 team, follow the guidelines in [Tier 2 Oncall Onboarding](/handbook/engineering/infrastructure/incident-management/tier2-oncall-onboarding)

## Slack Channels

There is currently a single Slack channel for all on-call related discussions. This channel is used for trading shifts and arranging coverage, as well as questions and escalations. When onboarding, new engineers and schedule owners should join or be added to `#on-call-general`. 

We will be monitoring the traffic level in this channel during the pilot program and if there is too much traffic, we may split it into smaller channels focused on individual teams.

## Expectations for rotation owners

- Maintain a 24/7/365 rotation with reliable coverage across time zones (24x5 for pilot rotations)
  - Pay special attention to low coverage periods like end-of-year holidays
- Maintain an escalation path to handle unacknowledged pages
- Help define and maintain:
  - Escalation rules for your domain
  - Onboarding material to help team members join this rotation
  - Documentation and runbooks
- Rotation owners must be in the escalation path for their rotations
- Start arranging [holiday on-call coverage](#how-does-coverage-work-during-holiday-seasons) in October
- Publish the final holiday plan before the 4th Thursday in November (US Thanksgiving holiday)

## Expectations for rotation members

- Complete all mandatory onboarding training materials
- Assist with complex, domain-specific incidents that Tier-1 cannot resolve independently
- Acknowledge pages within 15 minutes
- If you feel that you are allocated too many shifts, it is your responsibility to raise this with the rotation owner
- If you will be out of office for any reason (leave, holidays, etc.), you must arrange coverage for your on-call shifts.
- If you will be on extended leave, you need to contact your rotation owner to adjust the on-call schedule

### Practical aspects of being on-call

- You don't need to install anything specific on your phone. The paging system can be set to notify you by email, phonecall, sms or in-app notification.
- You can take breaks during your shift. You need to ensure that you are able to acknowledge a page within 15 minutes and be back at your desk shortly thereafter.
- If you are assigned a shift an you can no longer take it, it is your responsibility to find cover. Use your team's slack channel and notify your rotation leader that you are looking for cover.
- If a personal emergency happens during your shift, in your message to your manager that you will be away you should let them know that you are on-call for this rotation. The manager will take responsibility for finding you cover.

## How can teams participate in Tier 2 when they don't have enough team members?

If your team is too small to sustain an on-call rotation, we can use a Best Effort Rotation in it's place.

Best Effort Rotations are normally used when urgent response is not required. However, this is the most reasonable alternative to help when we have a small team.

With a Best Effort Rotation:

1. There is no set on-call rotation (team members are not on-call).
2. When there is an escalation to this group, every team member in that region is paged.
3. If you are paged, there is an expectation that you will make your best effort to respond to the page.
4. Conversely, Tier 1 rotations will make their best effort to only escalate in dire circumstances.
5. Unanswered pages revert back to Tier 1. 

If you want to use a Best Effort Rotation, you need to [create an issue for tracking](https://gitlab.com/gitlab-com/gl-infra/production-engineering/-/issues/new?description_template=onboarding-best-effort-rotation). Please include:

1. The participants for this rotation
2. The location of the participants
3. Why you are choosing a Best Effort Rotation
4. How you are preparing to elevate your rotation to 24x5 and what timeframe you expect for this

## When does Tier 2 get paged?

### Tier 1 EOC or IM requests

#### Escalation Criteria

The Tier-1 Engineer On-Call (EOC) will perform initial triage and use available documentation before escalating to Tier-2 SMEs. Pages may also be initiated by the Incident Manager (IM) supporting the incident.

##### Before Escalating to Tier-2

Tier-1 must:

1. Follow all recommendations in runbooks and playbooks for the affected area
2. Document attempted solutions and outcomes in the incident issue

###### Resource Locations

- [Runbooks](https://gitlab.com/gitlab-com/runbooks/-/tree/master/docs)
- [Playbooks](https://internal.gitlab.com/handbook/engineering/tier2-oncall/playbooks/)

#### By Severity Level

- **S1/S2 Incidents**: When the Tier-1 team cannot resolve them independently using runbooks, documentation or other sources. Due to their critical nature, Tier-2 SMEs should expect to be paged for these incidents when domain-specific expertise is needed.

- **S3/S4 Incidents**: These typically do not require escalation to Tier-2 SMEs during weekends. However, Tier-1 may escalate S3/S4 incidents in specific circumstances:
  - When the customer impact is unclear and requires domain expertise to assess
  - When there's uncertainty about whether the issue might develop into a higher severity incident
  - When multiple lower-severity incidents combined create a potentially broader impact

- If Tier-1 needs help determining whether errors or unusual behavior in a service will affect customers, they may consult with Tier-2 SMEs

## How does coverage work during holiday seasons?

Holiday coverage for Tier 2 rotations requires advance planning to ensure continuous support during periods when team members may be taking time off. Each rotation owner is responsible for coordinating holiday coverage within their team.

### Planning Timeline

- Holiday coverage planning must begin in **October**
- Final holiday coverage plans must be published **before the 4th Thursday in November** (US Thanksgiving holiday)

### Coverage Options

Teams are responsible for arranging their own coverage. This can be done through several suggested approaches:

- **Extended shifts**: Team members volunteer for longer coverage periods
- **Trades and Overrides**: Team members who are not scheduled can provide coverage for primary on-call engineers
- **Cross-team support**: Coordination with related teams that have overlapping expertise
- **Splitting the shift**: Have several team members each cover a smaller time period
- **Deny Leave**: If an easy solution can't be found, managers can deny leave requests to ensure coverage
- **Reduced scope**: For teams who can't arrange 24/7 coverage, start a conversation with the Network and Incident Management team to explore other options early

### Communication Requirements

- Rotation owners must communicate holiday plans to the [Networking and Incident Management](/handbook/engineering/infrastructure-platforms/production-engineering/networking-and-incident-management/) (NIM) team by [opening an issue in the Production Engineering tracker](https://gitlab.com/gitlab-com/gl-infra/production-engineering/-/issues/new?description_template=request-networking-and-incident-management)
- Any changes to normal escalation procedures during holidays must be documented
- Holiday coverage information should be shared in the relevant team channels and with stakeholders

### Escalation During Holidays

If Tier 2 coverage is unavailable during holiday periods, incidents will escalate according to standard procedures to the Engineer on Call (EOC) and Incident Manager on Call (IMOC) rotations, which maintain continuous coverage.

Teams should prioritize volunteer-based holiday coverage and avoid mandating coverage that conflicts with approved time off policies.
