---
title: On-Call Processes and Policies - Tier 2
---

Tier 2 Rotations refer to on-call rotations that respond to pages where a human makes a decision to page a team member for support.

## Subject Matter Experts On-Call (Tier 2 SME)

The Tier-2 SME On-Call program enhances incident response by establishing a second tier of specialized support. Subject Matter Experts (SMEs) provide domain-specific knowledge to help resolve complex incidents faster, improve MTTR (Mean Time To Recover), and increase ownership and accountability for service reliability.

This program was introduced at GitLab in 2025 with a target of providing 24x7 coverage for areas where specialised domain knowledge will improve incident response. In practise, many teams are not set up to provide this level of cover. As such, we began with a Pilot Program to understand these gaps and learn how to support these teams to achieve this level of cover.

## Active Tier 2 Rotations

1. Gitaly
2. AI Powered
3. DevOps

### Pilot Program

The Pilot Program aims to cover ordinary working hours with 24x5 coverage. The Pilot was viewed as an acceptable first iteration towards full coverage because 90% of S1 and S2 incidents take place during ordinary working hours.

For the purpose of this program, ordinary working hours means:

1. _As close as possible to the 8 hours that you would ordinarily work_
2. _Not public holidays or weekends_

As described on the main on-call page, rotation leaders can choose an 8-hour cycle that meets their needs. The recommendation is (UTC):

1. APAC 23:00 - 07:00
2. EMEA 07:00 - 15:00
3. AMER 15:00 - 23:00

If you have team members that don't natually align to these times, it is at the rotations leader's discretion for how to manage this situation. It is important to provide coverage, and to enable team members to contribute to on-call in a meaningful way. There will always be circumstances where we need to be flexible - and this flexibility goes both ways.

#### Public Holidays

It is very difficult for the rotation leader to know the public holidays for every team member in their rotation. It is the team member's responsibility to find coverage if they are scheduled for on-call on a public holiday.

If a team members would like to work on a public holiday, they may switch their public holiday to a different day in accordance with our [Public Holiday Policy](https://handbook.gitlab.com/handbook/people-group/time-off-and-absence/time-off-types/#overview-1). This is a voluntary action.

Exceptions:

1. The Netherlands - If a team member cannot take an assigned shift, they must notify their rotation leader and the rotation leader (not the team member) is reponsible for finding cover. (As agreed with the Works Council).
2. New Zealand - If a team member wants to volunteer for a pulic holiday shift, this requires manager approval because responding to pages on a public holiday requires compenstation. [Please see the New Zealand guide for full details](https://handbook.gitlab.com/handbook/total-rewards/benefits/general-and-entity-benefits/pty-benefits-australia/#on-call-engineering-only-1).

## How to determine if we need a specific set of Subject Matter Experts to form a Tier 2 rotation

1. Any new feature or service arriving through the Component Owner Model should have a 24x5 Tier 2 SME for at least the first six months.
2. Any feature or service that generates many incidents regardless of severity.
3. Any feature or service where frequent incidents would cause reputational damage.
4. Any feature or service where the mean time to recover from incidents is consistently high.

### Metrics that can be reviewed to assist in this decision

1. Trend analysis of incidents. This can be done by searching the [Production Incident tracker](https://gitlab.com/gitlab-com/gl-infra/production-engineering/-/issues?sort=created_date&state=opened&first_page_size=100) for the `~incident` label and narrowing your search by group.
   1. Look at how often incidents occur and see if there are any patterns.
   2. Consider incident severity.
2. Incident resolution time.

## How to create a Tier 2 rotation

### Identifying participants

Identify which team members will participate in the new rotation.

Tier 2 rotations are for subject matter experts. On average, they should know more about their subject matter than engineers outside of the group.

Consider providing training material to confirm that participants are subject matter experts.

### Defining a rotation pattern

The recommendation is to create three groups of team members: AMER, EMEA and APAC

For example, the Tier 1 EOC rotation uses the following times for shifts (all times UTC):

- EMEA 07:00 to 15:00
- AMER 15:00 to 23:00
- APAC 23:00 to 07:00

Rotations do not need to stick to these times and rotation leaders can be flexible with how the shifts are arranged. 3 shifts of equal length are recommended to make it easier to manage, but the rotation leader should consider the ordinary working hours of team members and incorporate this as far as possible.

Use the [team onboarding template](https://gitlab.com/gitlab-com/gl-infra/production-engineering/-/issues/new?description_template=onboarding-tier2-oncall) to set up the new rotation.

### Defining escalation paths

Define the escalation procedures for when an on-call team member doesn't respond to a page. These escalation paths will be encoded in Incident.io for each rotation. Some options are below:

Options include:

1. Setting the page to round-robin all team members after 15 minuntes
2. Creating an escalation schedule of a smaller group
3. Creating a shared escalation schedule consisting of rotation leaders

Escalations are rare, but it's still important to have a plan to respond to requests for help.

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
