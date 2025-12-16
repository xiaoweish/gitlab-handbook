---
title: LabKit North Star Strategy
status: proposed
creation-date: "2025-10-24"
coaches: [ "@andrewn" ]
authors: [ "@e_forbes" ]
dris: [ "@swiskow", "@amyphillips" ]
owning-stage: "~devops::developer experience"
participating-stages: []
# Hides this page in the left sidebar. Recommended so we don't pollute it.
toc_hide: true
---

<!-- This renders the design document header on the detail page, so don't remove it-->
{{< engineering/design-document-header >}}

## Summary

This document outlines how we'd like the LabKit ecosystem to evolve in order to provide a
more cohesive, standardised, and fully-featured experience when it comes to instrumenting systems.

## Motivation

Our observability setup has already been determined to be lacking from our engineer's perspective
based on the results of the DX Surveys published in FY2025, Q3.

This is due to a myriad of reasons, one of the key ones being the fact that engineers lack an easy-to-adopt
observability setup that ties into the underlying GitLab observability infrastructure seamlessly.

This is where I feel Developer Experience can step in and help raise the bar internally and provide
a cohesive and expressive setup that caters for the vast majority of use-cases.

With the recent developments around the Chocolate Cookie Architecture and discussions around how we're going
to facilitate more services being built on top of our Runway offering, this higher level strategy
doc feels fairly urgent and important.

What I'd like to avoid is engineers driving forward with the creation of new services that have fragmented
or non-existant observability setups and remove the need for duplicated efforts across all of these
teams.

Defining a consistent set of standards can help us to build better solutions for our customers to also
better observe how the platforms they are operating and performing.

## Goals

- Internal Engineers have a cohesive, cross-language set of APIs that are intuitive when it comes to instrumenting
their code.
- Concrete implementation details around our observability stack configuration is abstracted away from engineers to
reduce the cognitive load.
- We've distilled the components within Labkit down into a set of building blocks that can be pieced together in order
to build more complex functionality for our engineers.
- To reduce the need for custom observability implementations such as the ones present in Gitaly/internal/log.

The overarching goal of this doc is to provide a long-term roadmap for the Labkit ecosystem and ensure
we have key stakeholders are bought into said roadmap.

## What is LabKit?

LabKit should act as the abstraction layer that exposes all of the enabled platform capabilities
for your services. Whether that be things like service discovery, scaling, logging, health checks,
or something else. LabKit should be the conduit through which infrastructure teams expose new
platform-level functionality.

How thick or thin these abstractions are will be dependent on the underlying platform functionality
being exposed, but these abstractions will be critical.

By opting for this approach, we are looking to ensure consistency around how our internal engineers
set up there services to interact with these platform offerings.

This approach should help reduce the time to adoption for each of these features alongside allowing us
to centralise any GitLab-specific complexity in a single place that can be owned by the respective
infrastructure teams managing these offerings.

### Initial Focus

The initial focus for the development tooling team will be to wrap around the existing platform
capabilities such as logging, metrics, and potentially tracing.

We'll be looking to define a common set of packages that engineers must adopt going forward should
they wish to interact with these systems.

You can follow the ongoing development efforts here: [LabKit](../../../infrastructure-platforms/developer-experience/labkit.md)

## Collaboration with the Runway Team

One prime example of a team offering platform capabilities for your code is that of the Runway team.

They are focused on building out a PaaS that reduces the time it takes for engineers to deliver services
in production.

Going forward, we'd like to ensure that engineers are going to use the packages provided in LabKit
that abstract away some of the complexities of running and operating your systems on Runway.

## Alternative Solutions

**Do Nothing:** we've already determined through interviews with corresponding staff+ engineers across the company
and through the DX survey that the current setup is too fragmented and doesn't sufficiently address our debugging and
production investigation needs.

**A Less Opinionated Approach:** through conversations with senior leadership, we've determined that this is unfortunately
not an option. As a maturing engineering company, there has to be a certain level of standardisation defined so that
we can continue to scale quicly and deliver features in a timely fashion.

Fragmented setups and the lack of standardisation around observability has so far led us to a situation where, in some situations,
we have little to no true understanding as to how our systems are behaving in production.

## Opportunity Cost

Given that this is a fairly sweeping proposal that impacts the vast majority of engineers at GitLab, one of the key questions
we need to ask ourselves before we roll this out is "what is the cost if we get this wrong?".

By adopting this proposal, we'll be setting up a system that will effectively act as a force multiplier for internal engineers
looking to deliver critical business value.

