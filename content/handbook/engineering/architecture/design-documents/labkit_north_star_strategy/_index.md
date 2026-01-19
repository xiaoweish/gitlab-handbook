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

This is where we feel Developer Experience can step in and help raise the bar internally and provide
a cohesive and expressive setup that caters for the vast majority of use-cases.

What we'd like to avoid is engineers driving forward with the creation of new functionality or
services that have fragmented or non-existant observability setups and remove the need for
duplicated efforts across all of these teams.

Defining a consistent set of standards can help us to build better solutions for our customers to also
better observe how the platforms they are operating and performing.

This will also directly help reduce the mean-time-to-recovery for incidents as it will reduce any
potential confusion in high-stress incident situations with discrepancies in field naming conventions.

### DX Survey Results

The [Aug 31, 2025 DX survey](https://app.getdx.com/snapshots/NDMzOA/drivers) provided a number of comments
from our engineers that this proposal looks to address. Below are a series of quotes taken from the
survey that we'd like folks to consider as they read through the rest of this proposal:

- 'Our logging lacks any standard of conventions.'
- 'consistency: Low consistency with logging.'
- 'There are many things we just don't log. Having a true observability layer would help a lot.'
- 'I find debugging production issues a bit challenging'
- 'I'd like to see a better logging and tracing for the AI features on production.'

## Goals

The overarching goal of this work is to provide a consistent set of libraries, across all of our supported runtimes,
that wrap critical platform functionality and reduce the cost for adoption.

Additionally, we'd like to solve the following:

- The establishment of a pattern that teams, willing to expose platform-level functionality, can adhere to in order to
expose said platform-level functionality to all engineers within the company.
- To reduce the scattered, fragmented logic of interacting with these core platform functions.
- To enable platform teams to iterate quicker, and roll out sweeping changes across the entirety of our system.
- To reduce the number and impact of incidents and improve upon how engineers investigate issues in production.
- To improve the developer experience of engineers looking to utilise these core platform functions through the
adoption of these libraries.

## What is LabKit?

LabKit should act as the abstraction layer that exposes all of the enabled platform capabilities
for your services. This could be things like, but not limited to:

- service discovery
- scaling
- logging
- tracing
- health checks
- feature gates
- rate limiting

LabKit should be the conduit through which infrastructure teams expose new
platform-level functionality.

### Consistency Across All Services

By opting for this approach, we are looking to ensure consistency around how our internal engineers
set up their services to interact with these platform offerings.

This approach should help reduce the time to adoption for each of these features alongside allowing us
to centralise any GitLab-specific complexity in a single place that can be owned by the respective
infrastructure teams managing these offerings.

### Looser Architectural Coupling

How thick or thin these abstractions are will be dependent on the underlying platform functionality
being exposed, but these abstractions will be critical.

There currently exists a tight-coupling between the various engineering teams and the current offering
of core platform features. This is something that LabKit should be directly focused on removing.

By enforcing all engineering teams to use these abstractions, we unlock the ability for the core
platform teams managing these underlying features to move far quicker and safer than would otherwise
be possible.

A hypothetical example of this could be "The Observability team wishes to standardise all logs across
all services on an OTEL format". In the current model, the onus would be on the observability team
making a series of complex, and potentially high-risk changes across all of our services.

With the new proposed model, they would have the freedom to deliver this change in a set of MRs across
the LabKit runtimes and then the underlying services would only have to bump their LabKit version in
order to be compliant with the new format.

### Improved Engineering Quality

All of the above factors directly play a role into improving the engineering quality going into,
not only existing, but all new services that make up the GitLab product.

We are empowering engineering teams to adopt industry-standard practices, in a timely fashion,
without them having to reinvent the wheel.

This approach also encourages more time spent reviewing and refining the abstractions held in LabKit
as the development of these abstractions is not directly tied to product delivery timelines.

We're not going to see engineers define a good-enough local abstractions for these core-platform
functions alongside their own product delivery timelines.

## The North Star

To sum up the above, LabKit will be a set of libraries (Ruby, Go, Python, etc...) that all
engineers must adopt when then need to interact with core platform and infrastructure features.

LabKit will abstract key platform capabilities exposed by infrastructure and platform teams.

These abstractions will be owned by the infrastructure and platform teams.

All new platform offerings must be delivered in conjunction with a corresponding LabKit package.

LabKit must be easy to plug-in and adopt in any system across GitLab.

LabKit should provide functional parity across the various runtimes where it makes sense to do so.

## LabKit Roadmap

The development roadmap for LabKit will be evaluated on a regular basis by the Development tooling
team and communicated via this page: [LabKit](../../../infrastructure-platforms/developer-experience/labkit.md)

## Requesting Fuctionality or Roadmap Additions

Engineers can request new functionality via the RFH process for the Development Tooling team. These
issues will be evaluated against our current roadmap and we'll work with the respective
underlying infrastructure platform teams in order to deliver on said requests.

All engineers must go through this consultation process to ensure that the development tooling
team is aware of ongoing work. This is going to be critical to avoiding any duplication of efforts.

## Alternative Solutions

**Do Nothing:** we've already determined through interviews with corresponding staff+ engineers across the company
and through the DX survey that the current setup is too fragmented and doesn't sufficiently address our debugging and
production investigation needs.

**A Less Opinionated Approach:** through conversations with senior leadership, we've determined that this is unfortunately
not an option. As a maturing engineering company, there has to be a certain level of standardisation defined so that
we can continue to scale quickly and deliver features in a timely fashion.

Fragmented setups and the lack of standardisation around observability has so far led us to a situation where, in some situations,
we have little to no true understanding as to how our systems are behaving in production.

Doing nothing also further proliferates bad anti-patterns, such as the propagation of feature flag state through the system.
A standardised setup exposed via LabKit could help to reduce the temptation to rely on these anti-patterns by providing
a smoother adoption experience. If we're able to provide easy and architecturally better solutions, our engineers are more
likely to do the right thing.

## Opportunity Cost

We'd like to highlight that a number of the comments referenced in the DX survey results section
were focused upon the AI features being delivered.

By adopting this proposal, we'll be setting up a system that will effectively act as a force multiplier for internal engineers
looking to deliver critical business value.

We'll be providing guardrails to ensure that these engineers who are under pressure to deliver quickly, will be
delivering high-quality software that will automatically meet some of our baseline feature readiness standards.
