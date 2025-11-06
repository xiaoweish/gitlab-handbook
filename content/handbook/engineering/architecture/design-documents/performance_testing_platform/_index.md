---
# This is the title of your design document. Keep it short, simple, and descriptive. A
# good title can help communicate what the design document is and should be considered
# as part of any review.
title: Performance Testing Platform
status: proposed
creation-date: "2025-10-28"
authors: [ "@bwilkerson13" ]
coaches: [ "@username" ]
dris: [ "@mkomor1" ]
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

Therefore, Performance Enablement will deliver a suite of industry standard performance tools and orchestrated workflows, tailored for use on GitLab components by GitLab Team Members, that can be integrated to all stages of development. 

With this platform, we will build a proactive, performance-minded engineering culture.

This document lays out the broad vision and requirements of the platform, with sub-documents to describe the tools that are needed as the building blocks of the platform.

## Motivation

[We know that "Performance Issues" are a significant contributing factor in the amount of Work Minutes spent on Incidents](https://gitlab.com/gitlab-org/quality/quality-engineering/team-tasks/-/issues/3954).

We also know that the current state of self-service for Performance Testing is not ideal. [Performance Enablement still receives Requests for Help (RFH) from teams](https://gitlab.com/groups/gitlab-org/quality/-/epics/201) to advise on, and participate in, performance testing. 

These teams usually have a plan, but need assistance in provisioning an environment, configuring the test tool, and sometimes executing or analyzing the data. Needing to engage the Performance Enablement team directly for significant guidance or direct work, represents a failure to provide adequate self-service options, and creates a bottleneck in forward progress.

### Goals

- To design an approachable, self-service platform for Performance Testing that allows Subject Matter Experts within GitLab to focus on testing and exercising their code, instead of selecting, learning, and configuring different performance testing tools, and how to implement them into their different workflows.

<!--
List the specific goals / opportunities of the document.

- What is it trying to achieve?
- How will we know that this has succeeded?
- What are other less tangible opportunities here?
-->

### Non-Goals

- We aren't looking to develop a novel tool from scratch. We want to make existing, industry-standard tools more accessible to GitLab Team Members at all stages of development.

## Proposal

Performance Enablement will create a **Performance Testing Platform**. This **Platform** will allow us to simplify complex performance testing workflows for GitLab Team Members, such as "how do I performance test in my local?" or "how do I stress test my component before GA?" by providing pre-made Paved Roads. Teams can use these Paved Roads as-is, lightly customized, or in novel circumstances, build their own workflow orchestration and contribute it back as a new Paved Road.

We will do this by encapsulating the tool-specific concerns of the current performance testing suite at GitLab, so that individual tools can act as interchangeable plugins within the wider workflow orchestration.

This will give us a foundation to build a platform abstraction around, which will become our Paved Roads.

We will grow the platform by incorporating new tools via this plugin approach, filling out the various task categories until we can orchestrate, end-to-end, entire complex performance testing tasks.

## Design and implementation details

### Definitions

- **Platform** - The umbrella project that Team Members will interact directly with in order to accomplish complex Performance Testing workflows. The Platform itself is responsible for helping to reduce the cognitive load of planning these complex tasks, identifying the correct tools, and orchestrating the configuration/execution of those tools to accomplish the overall goal. It is comprised of abstractions, which interact with many plugins to accomplish specific tasks.

- **Workflow** (Maybe a "Test Plan?") - A user's objective when performance testing, usually a compound of many Tasks that need to be accomplished with different Tools. This is the goal that a user has in mind when coming to the Platform looking for a solution. Examples: "I need to stress test my new component.", "I need to replicate a performance issue for deeper analysis.", "I need to provide scaling guidance for my component and how it fits into Reference Architectures."

- **Tasks** - A generic step within a bigger Workflow. 

- **Tools** - The specific tools that we use to accomplish a Task.


### Tasks

When we [analyzed areas of improvement for Performance Enablement Requests For Help (RFH)](https://gitlab.com/gitlab-org/quality/quality-engineering/team-tasks/-/issues/3801), we identified a pattern in what's requested by a team, and in the work required from Performance Enablement to execute the RFH.

There are five generic tasks involved in a Performance Testing-related RFH, with multiple options available for how we may satisfy each individual task:

```mermaid

timeline
title General Overview of a Performance-Related RFH, and Options For Fulfilling It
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
Report
  : Manual
  : Grafana charts
  : MR Comment
  : Slack Report
Analysis
  : Manual
  : Trend Analysis with Duo
```

The first step of an RFH is usually to help the requesting team narrow down those options into a Test Plan, and decide what Tools will be used to fulfill each Task in that Plan (or Workflow):

```mermaid

timeline
title Pre-GA DAP Stress Testing
Environment 
  : Provision an isolated lab environment with GitLab Environment Toolkit (GET)
Write/Run Tests
  : k6
Data Storage
  : Warehouse in Prometheus
Report 
  : Grafana charts
Analysis
  : Manual

```

### Tools are Plugins for the Platform

Encapsulate tool-specific concerns, provide additions such as libraries or pre-built configurations that ease the cognitive load for GitLab Team members to use it for testing GitLab.

### Flexible Levels of Control

Ideally, the Paved Roads in the platform suit the users' needs, and they are able to rely on simply using the defaults offered by those Paved Roads for a full workflow.

An example default may be:

```mermaid

timeline
title Pre-GA Stress Testing
Environment 
  : GET-provisioned 3k Reference Architecture lab environment
Write/Run Tests
  : k6 (using 60 RPS/3k Users traffic profile)
Data Storage
  : Output to file
Report 
  : Manual
Analysis
  : Manual

```

They would make no further selections, the platform would provision a 3k RA lab environment, run tests using the default 60 RPS profile, and output that data to a file that it would then return to the user. 

In some cases, users may want to make small customizations to those Paved Roads, but only from a high-level perspective -- perhaps they want to run a more intense traffic profile than the Paved Road's default, so they choose "100 RPS/5k Users" instead of the default "60 RPS/3k Users".

```mermaid

timeline
title Pre-GA Stress Testing
Environment 
  : GET-provisioned 3k Reference Architecture lab environment
Write/Run Tests
  : Use 100 RPS/5K Users traffic profile (override)
  : k6 (using 60 RPS/3k Users traffic profile)
Data Storage
  : Output to file
Analysis
  : Manual
Report 
  : Manual
  
```

The User makes that small selection and then the Platform uses its own definition of 100 RPS traffic in place of the usual 60 RPS profile to run tests.

In other circumstances however, users may have need for very specific and fine-grained control of a tool that bypasses the convenient abstractions of the platform. This may be Team Members who are developing new Paved Roads, or maybe developers trying to reproduce a performance bug under _very_ specific conditions that the default configurations do not meet.

These users should be able to provide a full, detailed, tool-specific override to the platform for a task, and the platform should pass it through. In this circumstance we can't guarantee that everything will work as expected, but that is the risk that an Advanced User is taking.

#### `k6` (Currently, GitLab Performance Tool)(GPT)

[The sub-document specifically for `k6`](./k6.md).

#### Browser Performance Testing

[Browser Performance Testing has design documents, but they have not yet been updated to reflect the way that it would fit into the larger Performance Platform.](https://handbook.gitlab.com/handbook/engineering/infrastructure-platforms/developer-experience/design-documents/browser_performance_testing/)

### A Schema to Define Workflow

We will probably need this at a Platform level to help define a full workflow, but it isn't something we want to design just yet. Once we get a couple of tools encapsulated, and are at a point where we could conceivably try to substitute one for another in a broader workflow, the basic needs of the schema should emerge.

TODO/Questions:

- Some of the tools that we would want to incorporate are not owned by this team (e.g. GET), discuss that fact. Complexities of GET and challenges with the cognitive load of environment provisioning are not unique to us, this is a topic where we may be a stakeholder to another project.

### Component Performance Testing (CPT)

[Component Performance Testing has design documents, but they have not yet been updated to reflect the way that it would fit into the larger Performance Platform.](https://handbook.gitlab.com/handbook/engineering/infrastructure-platforms/developer-experience/design-documents/component_performance_testing/)

Migrating them to this section is a possible future effort.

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
