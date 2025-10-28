---
title: Building a Cohesive Labkit Experience around Observability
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

This document outlines how we'd like the Labkit ecosystem to evolve in order to provide a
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

## Considerations

This design doc has been created with a bias towards the Go variant of Labkit, but what I'd like to highlight is
that how I'm proposing we evolve Labkit should be cohesive across Go, Ruby, Python, and whatever future runtimes
we choose to officially support as an organisation.

We'll want to try and ensure feature-parity across the variants of the library where it is pragmatic to do so.

## Goals

- Internal Engineers have a cohesive, cross-language set of APIs that are intuitive when it comes to instrumenting
their code.
- Concrete implementation details around our observability stack configuration is abstracted away from engineers to
reduce the cognitive load.
- We've distilled the components within Labkit down into a set of building blocks that can be pieced together in order
to build more complex functionality for our engineers.
- To reduce the need for custom observability implementations such as the ones present in Gitaly/internal/log.

The overarching goal of this doc is to provide a bit of a long-term roadmap for the Labkit ecosystem and ensure
we've key stakeholders are bought into said roadmap.

## Non-Goals

- This document is not intended to drive decisions within the Observability domain. However, the Observability
team will be key stakeholders when it comes to ensuring there is alignment in the roadmap.

## Proposal

I'm sure the above all sounds wonderful, but how do we go about delivering on these promises?

Ultimately, we're going to have to become somewhat more opinionated about the libraries and tooling that
we provide to our engineers, whilst still giving our engineers the ability to access these lower-level
constructs when needed.

What I'd like to do is to extract the core concepts of the current library out into specific components.
This will be important as it allows us to follow Clean Architecture principles and ensure we're not
tightly coupling constructs within our library together.

## The Reporter Interface

The first thing I'd like to introduce into the Labkit setup is the concept of a `Reporter`. This is
going to be the overarching abstraction over how we enable engineers to emit logs, metrics and traces and should
be easy and intuitive to understand.

This is going to be one of the fundamental building blocks when it comes to building out other
experiences such as instrumented gRPC and HTTP clients.

### Logging

The first problem we're looking to solve is the standardisation of logging and how that's handled
under the reporter construct.

I'd like to standardise on one best-in-class logging library and provide a helpful abstraction around
that library that will bake in GitLab specifics.

The logging package in question is `slog` - this package features an API that allows for context
propagation, so we'll be able to build tooling on top of this that will allow for successful
context propagation.

#### Why slog?

There's a few key reasons why we've opted for `slog` as the logging library of choice:

Design doc: https://go.dev/blog/slog

- It's part of the standard Go library, which means less dependency management and importantly
a smaller attack surface for our system.
- It's a low-to-no allocation log library that is designed for performance.
- It's likely to become the defacto ways for libraries to incorporate logging needs in the future.

#### Helper Methods

We'll likely need to provide a way for us to easily set values and create child loggers as well as
pass child logger instances through the request chain via the context.

It's possible we'll want some form of interface such as this:

> Note: none of this is set in stone, we'll be discussing concrete implementation details around how
we offer this in the follow-up MRs. This section exists to shine some light on how one might expect to
use the logger going forward.

```go
type Reporter interface {
  Logger(ctx context.Context) *slog.Logger
}
```

This will then mean engineers have a fairly straightforward means of retrieving the logger
whenever they need it:

```go
// fetch the logger - probably the most common usecase
// you can inline the Info call if you're doing one-off logs
log := s.reporter.Logger(ctx)
log.Info("howdy")
```

### Contextual Information Propagation

A primary concern of the Reporter construct will be how it enables the propagation of contextually
relevant information along the lifecycle of a request.

Contextual information propagation is going to be critical to ensuring that logs and traces are
enriched with enough information that our engineers are able to drill down into problems and
mitigate against them.

In order to prevent ourselves reinventing the wheel, we can lean on the concept of child loggers and
defining loggers that exist throughout the lifecycle of a request. These would be injected into the
context and retrieved at the point at which they're needed.

```go
import "gitlab.com/gitlab-org/labkit/fields"

// miiddleware will likely handle this, but it's a good indication as to
// an example of creating a child logger using the
// standard slog With syntax
childLogger := log.With(slog.String(fields.CorrelationID, "some-correlation-id"))
childLogger.InfoContext(ctx, "hello method hit")
childLogger.Info("hello")
// this call ensures we're persisting the same correlation-id
// in subsequent logs
ctx = s.reporter.WithLogger(ctx, childLogger)

// Update the context to have the new logger with fields
// that we want to live alongside the request
anotherLog := childLogger.With(slog.String("another", "value"))
ctx = s.reporter.WithLogger(ctx, anotherLog)

// syntactic sugar - an example of us making the experience of
// enriching logs with fields we want to continually emit
ctx = s.reporter.WithField(ctx, slog.Bool("enabled", true))
ctxlog := s.reporter.Logger(ctx)
ctxlog.InfoContext(ctx, "another thing happened", slog.String("key_1", "value"))
```

In future iterations, HTTP and gRPC middleware methods built on-top of this Reporter construct
would ensure that all of these logs have the contextual information an engineer needs without
the engineering having to worry about these things.

#### Examples of Enrichment

> Note: this syntax isn't fixed, but more of an example of how engineers will be able to perform
context enrichment going forward. We'll have to work to ensure we are meeting the allocation
requirements outlined above.

Engineers will have the ability to either permanently enrich the context as the request progresses,
or do one-off emissions based on their needs:

```go
// subsequent log emissions that use ths context will then be enriched
// with `some: vital information`
log.InfoContext(ctx, "howdy!", slog.String("some", "vital information"))
```

## Metrics

Metrics will be handled in much the same way as logs. The Reporter implementation will handle
the complexities around setting up the prometheus client in a GitLab-specific way.

It's important to note that the logging work will be the primary focus and that work on metrics
and tracing will only commence after we've achieved a high enough adoption of the logging setup.

## Tracing

Whilst the infrastructure for tracing isn't yet in place, it's worth highlighting how it fits into
this holistic picture I'm trying to paint.

Once again, the client that developers will need to instrument will be available under this
`Reporter` struct and it'll be instantiated in a consistent way.

## Future Enhancements

I've somewhat eluded to what some of the future enhancements I'd like to make already. The key ones being:

**Standardised HTTP metrics:** Ideally, I'd like for an engineer to be able to spin up a new service and
as long as they have the middleware setup with the reporter, they'll be able to understand how their
application is operating in production through the use of selectors in a Grafana dashboard.

**Standardised gRPC metrics:** The same as above, if something new is spun up and released into production,
I want to see metrics start flowing immediately.

**Centralised API Health Dashboards:** Once we have rolled this out holistically, we'll be able to surface the
health of our services in a clear and consistent way. This will aide our debugging and investigation efforts as
we try to understand what API endpoints are returning 500s, or what APIs have regressed after a release.

This standardisation will hopefully address a key problem that has been highlighted with the Chocolate Cookie
Architecture in which we are pushing more operational concerns onto the customer. If we intend to do this, we
must endeavour to ensure that they are able to observe the health of these servers in a way that is congruent
with their own observability stacks.

## Collaboration with the Runway Team

This work is very much intended to be a first step, but in time, I intend for us to build more complex and
comprehensive setups that tie-in directly with the planned work of the Runway team.

One such immediate fast-follow topic is around profiling and how we can unlock the ability for engineers to
profile their systems.

Another is how we can intertwine well structured environment variables into things like our client constructors to
ensure we have consistency on that front.

## Non-Observability Future Enhancements

There's a significant effort going into the improving our rate limiting setup within the company. One potential future
enhancement of this work is to tie in the observability aspect with consistent HTTP middleware and server constructs that
would be able to emit metrics and or logs whenever these rate limits are being exceeded.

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

I'm hoping that, by adopting a composable architectural style where the Reporter is broken down into 3 sub-components that
are independently implemented, if we decide that the Reporter abstraction is not something we wish to maintain, then we have
the option to rethink how we present these core constructs.

Provided we follow a clean architectural pattern when developing out further composite features, our ability to backtrack on
this proposed Reporter abstraction is kept intact.

The other thing that's worth bearing in mind is this abstraction isn't a significant investment, it should remain a lightweight
aggregator of functionality.

## Rollout and Culture Shifting

The implementation of this pattern is a fairly minimal effort in comparison with the work that comes after.

The key challenge with this proposal isn't in the implementation, but rather, how can we shift the culture within
GitLab to consistently lean on Labkit for all of these core features within a system.

### Phase 1 - Initial Validation

There's a Scottish poem from Robert Burns that goes:

```
The best laid schemes o’ Mice an’ Men
          Gang aft agley,
An’ lea’e us nought but grief an’ pain,
          For promis’d joy!
```

If you ask me about this in a call, I'm happy to give you an authentic Scottish re-enactment, however, this
equates to `the best laid plans of mice and men often go astray`.

The initial phase of this project will be trying to validate that these plans that I've laid out are fit
for purpose with some initial implementations landing in production.

### Phase 2 - Backend Maintainer Upskilling

Once validation has taken place, and we're confident that this bet is good, we'll be focusing on pushing
a strong message across our engineering org to ensure that:

1. All internal engineers are aware of Labkit and understand its' positioning
2. Maintainers in particular are encouraging the adoption of Labkit and pushing for consistency
and standardisation.

There will likely be a period of time where additional engineering effort is put into migrating particularly
bulky sections of our code, but the emphasis will be more towards internal developers being responsible for
upholding this consistency.

### Phase 3 - BAU and further enhancements

At this point, we'll have validated that this works and the goal will be to start capturing additional
functional requirements from development teams and figuring out how we can continue to build value within
Labkit.
