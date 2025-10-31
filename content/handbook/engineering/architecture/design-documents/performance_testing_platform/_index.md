---
# This is the title of your design document. Keep it short, simple, and descriptive. A
# good title can help communicate what the design document is and should be considered
# as part of any review.
title: Performance Testing Platform
status: proposed
creation-date: "2025-10-28"
authors: [ "@bwilkerson13" ]
coaches: [ "@username" ]
dris: [ "@product-manager", "@engineering-manager" ]
owning-stage: "~devops::developer experience"
group: Performance Enablement
participating-stages: []
# Hides this page in the left sidebar. Recommended so we don't pollute it.
toc_hide: true
---

<!-- Design Documents often contain forward-looking statements -->
<!-- vale gitlab.FutureTense = NO -->

<!-- This renders the design document header on the detail page, so don't remove it-->
{{< design-document-header >}}

## Summary

Performance is both a prominant contributing factor to customer dissatisfaction, a significant contributing factor to the most time-consuming incidents at GitLab. We have tools and testing, but they often come too late in the release process to proactively identfy issues.

Therefore, we will deliver a suite of industry standard performance tools and orchestrated workflows, tailored for use on GitLab components by GitLab Team Members, that can be integrated to all stages of development. With this platform, we will build a proactive, performance-minded engineering culture.

This document lays out the broad vision and requirements of the platform, with sub-documents to describe the tools that are needed as the building blocks of the platform.

## Motivation

[We know that "Performance Issues" are a contributing factor the amount of Work Minutes spent on Incidents](https://gitlab.com/gitlab-org/quality/quality-engineering/team-tasks/-/issues/3954).

We also know that the current state of self-service for Performance Testing is not ideal. [Performance Enablement still receives Requests for Help (RFH) from teams](https://gitlab.com/groups/gitlab-org/quality/-/epics/201) to advise on and participate in performance testing. 

These teams usually have an idea of what they need to do, and a plan, but need assistance in provisioning an environment, configuring the test tool, and sometimes executing or analyzing the data. Needing to engage the team directly for guidance or direct work, represents a failure to provide adequate self-service options, and creates a bottleneck in forward progress.

### Goals

- To design performance tooling and a catalog of test orchestrations with a self-service approach, allowing Subject Matter Experts within GitLab to focus on testing and exercising their code, instead of selecting, learning, and configuring performance testing tools and how to implement them into their different workflows.

<!--
List the specific goals / opportunities of the document.

- What is it trying to achieve?
- How will we know that this has succeeded?
- What are other less tangible opportunities here?
-->

### Non-Goals

- We aren't looking to develop a new tool from scratch. We want to make existing, industry-standard tools more accessible to GitLab Team Members at all stages of development.

## Proposal

Performance Enablement will create a **Performance Testing Platform**. This is the culmination of our work, the destination we're iterating towards. The **Platform** will allow us to simplify complex performance testing tasks for GitLab Team Members, like "how do I performance test in my local?" or "how do I stress test my component before GA?"

When we [analyzed areas of improvement for Performance Enablement Requests For Help (RFH)](https://gitlab.com/gitlab-org/quality/quality-engineering/team-tasks/-/issues/3801), we identified some key repeated themes in the requests and the work required from Performance Enablement to execute the RFH. 

The following is non-exhaustive:

```mermaid

timeline
title The Options Available For Performance Testing
Environment 
  : Provision an isolated lab environment with GitLab Environment Toolkit (GET)
  : Provide the connection information for an existing GitLab Dedicated environment
  : Provide the connection information for GitLab.com
  : GDK
Write/Run Tests 
  : `sh` scripts
  : k6
  : Sitespeed
Data Storage 
  : Warehouse in Clickhouse
  : Warehouse in Prometheus
  : Output to file
Analysis
  : Manual
  : Trend Analysis with Duo
Report
  : Manual
  : Grafana charts
  : MR Comment
  : Slack Report
```

Developers intuit the need for each individual category, but often need additional assistance with the implementation of one or more of them. Most commonly:

- Provisioning and configuring a lab environment to prepare it for testing.
- Assistance with, or offloading of, the cognitive load of selecting, configuring, and writing tests for a specific test tool to accomplish the team's use case ("stress testing", "replicate a performance issue for deeper analysis", "benchmarking").

Both of these categories require interfacing with complex and specialized tools, and while documentation is provided, that approach proves to be an inadequate layer of abstraction to mitigate the cognitive load.

We must provide them more active and effective abstraction in the form of tooling, without constraining their ability to bypass that abstraction when necessary.

We will accomplish this with well-encapsulated components, which can be orchestrated together to solve these complex tasks. Performance Enablement can maintain common orchestrations as Paved Roads, but the composability of the components will also allow teams to easily and quickly self-service via lightly customizing those Paved Roads, or contributing their own.

## Design and implementation details

Things should be easy to add to each of these categories. A user of the Platform should be able to orchestrate a workflow using any combination from these categories.

For example:

```mermaid

timeline
title Pre-GA Stress Testing
Environment 
  : Provision an isolated lab environment with GitLab Environment Toolkit (GET)
Write/Run Tests
  : k6
Data Storage
  : Warehouse in Prometheus
Analysis
  : Manual
Report 
  : Manual
```

TODO/Questions:
- Some of the tools that we would want to incorporate are not owned by this team (e.g. GET), discuss that fact. Complexities of GET and challenges with the cognitive load of environment provisioning are not unique to us, this is a topic where we may be a stakeholder to another project.
- Leveraging a model at the platform level (like how Dedicated has the tenant model) and the ability to translate generic model level needs into implementations by the tool. (ex: GPT accepts a Platform Test Model from the Platform that requests ".com level traffic", translates that into a k6-specific configuration that is curated and maintained to reflect current .com level traffic. User could also copy that profile and modify it and use that, or build their own entirely from scratch and provide it.)

### `k6` (Currently, GitLab Performance Tool)(GPT)

[The sub-document specifically for `k6`](./k6.md).

### SiteSpeed

### Component Performance Testing (CPT)


<!--
This section should contain enough information that the specifics of your
change are understandable. This may include API specs (though not always
required) or even code snippets. If there's any ambiguity about HOW your
proposal will be implemented, this is the place to discuss them.

If you are not sure how many implementation details you should include in the
document, the rule of thumb here is to provide enough context for people to
understand the proposal. As you move forward with the implementation, you may
need to add more implementation details to the document, as those may become
valuable context for important technical decisions made along the way. A
document is also a register of such technical decisions. If a technical
decision requires additional context before it can be made, you probably should
document this context in a document. If it is a small technical decision that
can be made in a merge request by an author and a maintainer, you probably do
not need to document it here. The impact a technical decision will have is
another helpful information - if a technical decision is very impactful,
documenting it, along with associated implementation details, is advisable.

If it's helpful to include workflow diagrams or any other related images.
Diagrams authored in GitLab flavored markdown are preferred. In cases where
that is not feasible, images should be placed under `images/` in the same
directory as the `index.md` for the proposal.
-->

## Alternative Solutions

<!--
It might be a good idea to include a list of alternative solutions or paths considered, although it is not required. Include pros and cons for
each alternative solution/path.

"Do nothing" and its pros and cons could be included in the list too.
-->
