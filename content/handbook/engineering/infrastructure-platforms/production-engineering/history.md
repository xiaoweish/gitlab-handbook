---
title: "Production Engineering History"
description: "Historical context and organizational evolution of Production Engineering teams"
---

This page documents the organizational history and evolution of teams within Production Engineering, providing context for past decisions and team structures.

## Scalability Group (2019-2024)

The Scalability group was responsible for GitLab at scale, working on the highest priority scaling items related to our SaaS platforms. The team supported other Engineering teams by sharing data and techniques to improve scalability practices across the organization.

### Mission and Vision

The Scalability group enhanced the **availability**, **reliability**, and **performance** of GitLab's SaaS platforms by observing the application's capabilities to operate at scale.

The group analyzed application performance on GitLab's SaaS platforms, recognized bottlenecks in service availability, proposed (and developed) short-term improvements, and developed long-term plans that helped drive the decisions of other Engineering teams.

### Key Focus Areas

The Scalability group worked across several key themes:

1. **Critical Saturation Response** - Addressing urgent saturation alerts that could impact platform stability
1. **Horizontal Scalability** - Enabling elastic scaling to meet future demand while keeping costs linear
1. **Increasing Platform Capacity** - Delivering foundational project work in the GitLab application and infrastructure to support service capacity needs
1. **Scalability Advocacy and Facilitation** - Collaborating closely with other engineering teams to promote scalability best practices, including building tools to enable wider engagement in GitLab SaaS operations
1. **Eliminating Toil** - Making output more efficient by spending more time on engineering projects and less time on manual, repetitive, or automatable tasks

### Origins and Formation

The Scalability team became a reality during [the fourth organizational iteration in the Infrastructure department](https://gitlab.com/gitlab-com/www-gitlab-com/-/merge_requests/28542) on 2019-08-22, although it only became operational once [the first team member joined](https://gitlab.com/gitlab-com/www-gitlab-com/-/merge_requests/35882) on 2019-11-29.

The Scalability team had its origins connected to [the Delivery team](/handbook/engineering/infrastructure-platforms/gitlab-delivery/delivery/). The first two [backend engineers with Infrastructure specialisation](https://gitlab.com/gitlab-com/www-gitlab-com/-/merge_requests/18617) were part of the Delivery team, a specialization that previously did not fit into the organizational structure. They focused on reliability improvements for GitLab.com, often working [on features that had many scaling considerations](https://gitlab.com/gitlab-org/gitlab-foss/-/issues/62214). A key milestone was [Continuous Delivery on GitLab.com](https://gitlab.com/gitlab-com/gl-infra/delivery/-/issues/345).

Throughout July, August, and September 2019, GitLab.com experienced a higher than normal amount of customer-facing events. [Mirroring delays](https://gitlab.com/gitlab-com/gl-infra/production/-/issues/937), [slowdowns](https://gitlab.com/gitlab-com/gl-infra/production/-/issues/936), [vertical node scaling issues](https://gitlab.com/gitlab-com/gl-infra/production/-/issues/939) (to name a few) all contributed to a general need to improve stability. This placed higher expectations on the Infrastructure department and with the organization at the time, this was harder to meet. To accelerate the timelines, ["infradev" and "rapid action"](https://gitlab.com/gitlab-com/www-gitlab-com/-/merge_requests/25458/) processes were created as a connection point between Infrastructure and Development departments to help Product prioritize higher impact issues. This approach was starting to yield results, but the process was reactive, focused on resolving specific urgent needs.

[The background processing architectural proposal](https://gitlab.com/gitlab-com/gl-infra/infrastructure/-/issues/7219) clearly illustrated the need to stay ahead of the growing needs of the platform and approach the growth strategically as well as tactically. With a clear case and approvals in hand, [the team mission, vision, and goals were set](https://gitlab.com/gitlab-com/www-gitlab-com/-/merge_requests/29779) and the team buildout could commence. During this time, [a performance retrospective](https://gitlab.com/gitlab-com/gl-infra/scalability/-/issues/64) confirmed that the need for the team was real.

### Key Accomplishments

As the team took shape, [the background processing architectural changes](https://gitlab.com/groups/gitlab-com/gl-infra/-/epics/96) were the first changes delivered by the team with a large impact on GitLab.com, with [many more incremental changes](https://gitlab.com/groups/gitlab-com/gl-infra/-/epics/148#white_check_mark-completed-work) throughout 2020 that followed.

The team's impact was documented in annual overview issues:

1. [Year overview for 2020](https://gitlab.com/gitlab-com/gl-infra/scalability/-/issues/764)
1. [Year overview for 2021](https://gitlab.com/gitlab-com/gl-infra/scalability/-/issues/1473)
1. [Year overview for 2022](https://gitlab.com/gitlab-com/gl-infra/scalability/-/issues/2062)
1. [Year overview for 2023](https://gitlab.com/gitlab-com/gl-infra/scalability/-/issues/2665)

### Legacy

The Scalability group's work on horizontal scalability, platform capacity, and scalability advocacy continues to influence how Production Engineering teams approach scaling challenges. The foundational architectural work, particularly around background processing and observability, remains critical to GitLab.com's operations.

### Regarding Coding at Scale

Software development often happens on a single machine, with a single application version and almost no load.

This configuration is very different from what happens on GitLab.com and our customers' installations.

The problem _"at scale"_ comes from a different order of magnitude than the development and testing environments.
Things like the number of servers, the number of incoming requests, the number of rows on a table or
the number of application versions will make the difference between something that works on your computer and
something that works in production.

An extra challenge, almost unique to GitLab, is that we deploy from the main branch multiple times each day, but we have a monthly release cycle
and [zero downtime updates](https://docs.gitlab.com/ee/update/zero_downtime.html) is a requirement for both releases.

Overlooking the [compatibility with multiple versions of the application running at the same time](https://docs.gitlab.com/ee/development/multi_version_compatibility.html)
can induce a production incident.

You can find more detailed information in the links below. If this is not enough, please reach out to the
[delivery](/handbook/engineering/infrastructure-platforms/gitlab-delivery/delivery/) or
[scalability](/handbook/engineering/infrastructure/team/scalability/) team.

1. [Expand and Contract pattern](https://docs.gitlab.com/ee/development/multi_version_compatibility.html)
2. [Zero Downtime Updates](https://docs.gitlab.com/ee/update/zero_downtime.html)
3. [Sidekiq Compatibility across Updates](https://docs.gitlab.com/ee/development/sidekiq/compatibility_across_updates.html)
4. [Avoiding downtime in migrations](https://docs.gitlab.com/ee/development/database/avoiding_downtime_in_migrations.html)
5. [Uploads development documentation](https://docs.gitlab.com/ee/development/uploads/)
