---
title: "Cells and Organizations"

description: "This is the handbook page for the Cells project. Cells is a top-priority architectural transformation with the goal of providing additional scalability for GitLab.com. This handbook page contains the project information such as the project plan, roadmap, workstreams, DRIs, stakeholders, and communication channels. It also has links to important documentation such as the Cells design blueprints."
---

## Intro

Cells is a new architecture for our software as a service platform. This architecture is horizontally scalable, resilient, and provides a more consistent user experience. It may also provide additional features in the future, such as data residency control (regions) and federated features.

For more information about the goals of Cells, see [goals](/handbook/engineering/architecture/design-documents/cells/goals.md).

### Protocells

Protocells are the first production cells that we will launch as part of the new Cells architecture. With Protocells, our focus is to iterate more efficiently towards adoption of Cells and Organizations in production. We have the following goals with the Protocells approach:

- De-risk migrations using a cohort based approach that begins with dormant users then expands to active users.
- Begin the process of increasing database headroom earlier than previously planned via the cohort-based migration approach.
- Introduce the technical foundations and MVP feature set to begin adoption of the Organizations feature.
- Gain experience operating Cells and migrating Organizations in an iterative manner.

With Protocells, we are replacing the previous Cells 1.0, Cells 1.5, and Cells 2.0 iteration plans.

## Requirements and Architecture

Cells overall architecture [design document](/handbook/engineering/architecture/design-documents/cells/).

A key component of Cells is [isolated Organizations](/handbook/engineering/architecture/design-documents/organization/).

## Roadmap, and DRIs

### Roadmap

* [Protocells](https://gitlab.com/groups/gitlab-com/gl-infra/-/epics/1616)

### DRIs and Stakeholders

| Stakeholder | Role | Responsibility |
| ----------  | ---  | -------------- |
| [Sabrina Farmer](https://gitlab.com/sabrinafarmer) | CTO | Executive Sponsor |
| [Darrell Roarty](https://gitlab.com/droarty2) | Senior Technical Program Manager | Program Management DRI |
| [Gerardo Lopez-Fernandez](https://gitlab.com/glopezfernandez) | Engineering Director | Tenant Scale Engineering DRI |
| [Mark Wood](https://gitlab.com/mjwood) |  Group Product Manager | Tenant Scale Product DRI |

## Communication

### Slack Channels

* [#f_protocells (internal only)](https://gitlab.enterprise.slack.com/archives/C0609EXHX6F): Regular communication

### Meetings

- [Group Tenant Scale weekly standup (internal only)](https://docs.google.com/document/d/18V5rTAcD7mU8UfTRmhXbMLXFBZE39AuzTf2X1IAlk-0)

### Status updates

Status updates are automatically rolled up in the
[Protocell epic](https://gitlab.com/groups/gitlab-com/gl-infra/tenant-scale/cells-infrastructure/-/epics/1#hourglass-work-in-progress).

## Additional Information

### Group Tenant Scale Offsite

Group Tenant Scale held an offsite in Madrid between 2025-06-24 and 2025-06-26.
This offsite's major decision is to launch Protocells as soon as possible.

1. [Agenda, sessions, and Decisions (internal only)](https://docs.google.com/document/d/17j_0FNMhdSM4GACIcm9AznVqW27E1-Q7fLwO3B-ogZk/)

### Cells Fast Boot 2024

We held a Cells Fast Boot in Dublin, Ireland, between 2024-04-23 and 2024-04-24. The Cells 1.0 iteration plan that came out of this fast boot has been superceded by the Protocells plan. However, this fast boot established key technical decisions and implementation plans for much of the Cells architecture such as ring-based deployments, routing, application readiness, and the topology service. View the [Main agenda (internal only)](https://docs.google.com/document/d/1m5w8sVG5kCvZF0mg7h7HnKzVGREhTuH6e1FRhRlMjns/edit?usp=sharing) for links to discussion topics and related resources. 
