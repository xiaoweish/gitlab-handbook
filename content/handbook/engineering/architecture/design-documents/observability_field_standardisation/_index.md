---
# This is the title of your design document. Keep it short, simple, and descriptive. A
# good title can help communicate what the design document is and should be considered
# as part of any review.
title: Field Standardisation in Observability
status: ongoing
creation-date: "2025-10-15"
coaches: []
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

This document outlines our approach to introducing standardisation in our observability
setup when it comes to field names used across services.

## Terminology/Glossary

- MTTR - Mean Time To Recovery - the mean time it takes for us to recover to a healthy state once we've identified an issue.

## Motivation

One of the challenges that has cropped up regularly in discussions with
staff from different sections has been one around field names, specifically the lack of
consistency in how our field names are defined.

One service defines a field name X to represent information pertinent
to a request being handled, whilst another service defines the field name of X_ID or Y.

This leads to developers spending time building separate queries that are bespoke to different
parts of our system which then have to be married up to each other.

This then manifests itself in an increase in the MTTR for incidents, which, in turn, results in less happy customers.

This also represents one of the biggest problem areas identified by the DX survey in August, and whilst this doesn't directly tackle
all of the problems identified by engineers in that survey, it should tackle one of the biggest.

### Goals

- Define a simple pattern that helps to improve consistency between all runtimes and services being developed internally
- Provide automated enforcement of usage for previously defined fields

#### Secondary Goals

- To reduce the field mappings in our observability stack and thus make working in the Kibana UI a nicer developer experience
- To help reduce or entirely remove dynamic field names which in turn should further reduce the number of incidents that
the dedicated team are pulled into
- To provide a pattern that the observability team can lean on when building out an explicit field schema

#### What Does This Unlock?

The Observability team have plans to provide tracing. The proposed design should help to bring consistency across both
logging setups and any tracing implementations that are delivered.

### Non-Goals

We're explicitly not defining the standard schema as part of this work, that ownership will lie in the hands of the
observability team.

## Proposal

The solution here is standardisation. The organisation has previously not put enough value on enforcing a consistent setup when it comes to common tasks such as logging, and this is one such example of this.

I'd like to start introducing consistency and standardisation across all of the "big 3" language runtimes we tend to use: Go, Ruby, and Python.

We're going to be doing this through LabKit. There will be new packages defined called Fields - This will be an SSOT for all the standard field names we use.

As adoption of these fields grows in time, so too will the consistency in our logging systems, and we'll see a lovely improvement in the way that we marry up log lines emitted from distinct services.

## Design and implementation details

The ask here is that developers will start to develop the habit of using these new Fields packages when instrumenting their code.

If the field name doesn't exist and they're emitting a value that multiple domains care about,
then they should endeavour to add that field name to the 3 LabKit libraries so that others can take advantage of it in the future.

This does incur additional overhead; however, the cost of longer MTTR in incidents,
as well as additional toil and overhead when performing business-as-usual tasks, should outweigh this overhead.

We should also see the overhead reduce over time as the schema becomes more established.

### Labkit

We've already published the Ruby and Go LabKit changes:

- https://gitlab.com/gitlab-org/ruby/gems/labkit-ruby/-/blob/master/lib/labkit/fields.rb?ref_type=heads
- https://gitlab.com/gitlab-org/labkit/-/tree/master/fields?ref_type=heads

These are explicitly separated out from any existing log packages as they're intended to be used across logging, metrics, and tracing.

## Alternative Solutions

We've yet to uncover many alternative solutions to this, however, if one should exist then I'd encourage folks to highlight it.

Do nothing - we continue to allow fields to be a chaotic free-for-all with entirely subjective and subtly distinct field names.

This approach will likely increase field heterogeneity and subsequently makes any future standardisation efforts harder to accomplish.
