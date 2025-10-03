---
title: On-Call Processes and Policies
---

{{% alert color="warning" %}}
If you're a GitLab team member working on an incident, please view the [Incident Management Handbook Pages](../_index.md)
{{% /alert %}}

## On-Call at GitLab

When production incidents occur, we must resolve them quickly and safely. To ensure that there are team-members available to respond to incidents, we maintain a set of on-call rotations.

This section of the handbook looks at how we do this and what the responsibilities are for team members involved.

The specifics of how incidents are managed are kept in the [Incident Management Handbook Pages](../_index.md).

## What is a rotation?

A rotation is a set of team members with specific knowledge and skills who are contactable to help resolve incidents.

A rotation has a leader who coordinates the rotation. They ensure that they have enough team members to provide the right level of coverage, they ensure that team members understand the requirements of the rotation, and they perform regular reviews of the rotation.

A rotation also has team members who respond to requests for help through a paging system.

A rotation has a tier and a coverage target.

## Tier and Coverage System

### Tiers

There are three tiers of rotations:

1. Tier 1 - where a team member is paged by a system (through automated alerting)
2. Tier 2 - where a team member is paged by a human (a human involved in an incident makes a specific decision to request more help)
3. Escalations - where leadership intervention is required or when a page is missed

### Coverage

There are several different levels of cover:

1. 24x7 - At any time there is always a named team member available to respond to a page. Tier 1 rotations are always 24x7.
2. 24x5 (full coverage) - At any time during the working week (M/T/W/T/F) there is always a named team member available to respond to a page.
3. 24x5 (partial coverage) - At most times during the working week (M/T/W/T/F) there is a named team member available to respond to a page. There are documented gaps in coverage.
4. Best Effort Rotation - Pages are sent to a group of team members instead of a named team member. There is no single team member with the responsibility of responding to the page at any given time.

It is important to note that team members participating in best effort rotations are not considered to be "on-call".

When someone is on-call, we are giving them a specific duty to perform. They will hold the pager and they are expected to respond in a timely fashion when it pages them. You are expected to set aside your current item and respond to the pager.

When on a best-effort rotation, there is no single team member with role responsibility for responding at any given time. You can choose to respond or not. We really hope you do, but there is no expectation that you will.

The distinction is important because there are legal and HR implications for on-call cover (which differs by level) but there are no legal or HR implications for best effort rotations.

#### Coverage Periods

The 24 hour period of one day is broken up into three periods of 8 hours each. We are standardizing on 8 hour coverage periods that happen 3 times per day for rotations that are not escalation rotations.

Team members are able to choose which of the three slots best matches their ordinary working hours and they are able to move between slots with three months notice.

The recommendation is (UTC):

1. APAC 23:00 - 07:00
2. EMEA 07:00 - 15:00
3. AMER 15:00 - 23:00

Rotation leaders may choose different 8-hour periods to suit their needs.

## Responsibilies for Rotation Leaders

1. Define and maintain:
   1. Escalation rules
   1. Onboarding materials to help team members join the rotation
   1. Documentation and runbooks.
1. Maintain your rotation at the agreed level of coverage paying careful consideration to timezones.
1. Prepare and publish a [holiday coverage plan](./holiday-coverage-planning.md) before the 4th Thursday in November each year.
   1. There are higher levels of PTO between American Thanksgiving and the end of the year than any other time of year, so we request special coverage plans.
1. Maintain an escalation path to handle unacknowledged pages.

## On-Call Responsibilities and Expectations for both Tier 1 and Tier 2

If you are on-call, you are expected to:

1. Regularly check your on-call schedule and know when you are on-call. You can use our incident management system to alert you before your on-call shifts start.
1. Check that your [notification preferences are set](https://app.incident.io/gitlab/user-preferences/on-call-notifications) and that you know how to acknowledge a page with these settings.
1. If you are assigned a shift that you cannot take due to external commitments, it is your responsibility to find cover. Use your team’s slack channel and notify your rotation leader that you are looking for cover. You can look for partial cover (a few hours), day cover, or full cover.
1. If a personal emergency happens during your shift, in your message to your manager that you will be away you should let them know that you are on-call for this rotation. The manager will take responsibility for finding you cover.
1. Acknowledge a page within 15 minutes and be at your place of work shortly thereafter to assist with incident resolution.
1. If you will be on extended leave, you need to contact your toation owner to adjust the on-call schedule.

**Exceptions to the above**

1. For team members in The Netherlands, if they cannot take an assigned shift, they must notify their rotation leader and the rotation leader (not the team member) is reponsible for finding cover. (As agreed with the Works Council).

## Practical aspects of being on-call

1. You don’t need to install anything specific on your phone. The paging system can be set to notify you by email, phonecall, sms or (if you choose to install the app) in-app notification.
1. You can take breaks during your shift. You need to ensure that you are able to acknowledge a page within 15 minutes and be back at your desk shortly thereafter.
