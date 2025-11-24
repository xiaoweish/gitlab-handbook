---
owning-stage: "~devops::tenant scale"
title: 'Organizations ADR 008: Deprecate the SaaS Default Organization'
status: accepted
creation-date: "2025-10-03"
authors: [ "@alexpooley" ]
---

## Context

The Organization entity is a hard boundary around data. It is analogous to the Instance Level on a Self Managed or
Dedicated instance.

When Organizations were introduced to the code base we wrapped all existing data and functionality with a single
Organization called the Default Organization. This allowed all platforms to operate undisturbed. However, this meant we
were not able to fully align all platforms along the Organization entity because SaaS users were placed under a shared
Organization. This did partly rectify SaaS in that any new users created under their own Organization will be properly
aligned.

This misalignment with the SaaS Default Organization is not a desirable end state. It will mean that we still do not have
a true common denominator between all platforms. For example, if the Plan team wants to add Custom Work Items to the
Organization level they will not reach SaaS users on the Default Organization. The only option would be to target
top-level groups which is no better than before Organizations.

## Decision

Looking long term, we will need to deprecate the SaaS Default Organization.

The immediate plan is already looking to promote cohorts of top-level groups out of the Default Organization and into
their own Organizations. There is also the intention of allowing new users to register into their own Organizations.
These acts alone will not lead to the end of the Default Organization. Inevitably there will be a vast collection of
abandoned data, uncontactable users, ambiguous data relationships, etc that will prohibit a straight forward
decommission of the SaaS Default Organization.

A deprecation plan for the SaaS Default Organization will be created. It will require the following pre-conditions be
met before deprecation can occur:

Public Organizations
: We will require the ability to have public Organizations alongside our existing private Organizations. Without public
Organizations it is not possible to replicate public behavior.

Default Organization Feature Parity
: Existing features needs to be integrated into Organizations. This includes isolation context awareness, data
isolation, etc. Without close feature equivalence we can not offer a genuine off ramp.

Organization Connect
: Organizations operate independently of each other. Organization Connect will allow users to cross to other
Organizations. This will facilitate the homogeneous user pool within the existing Default Organization.

The intended end state would be the replacement of the SaaS Default Organization with many Organizations.

## Consequences

The nature of the user agreements and user data will fundamentally change. There are implications across the board to
consider including legal, engineering, design, and so on. This process needs to be handled deliberately to ensure we
reap the full intended benefits of the Organizations effort.

There will likely be a phased approach to the deprecation. We expect many customers will want to move to an Organization
when available. Eventually we may need to be forceful with a subset of users. We will likely have to reach out to all
users through multiple communication efforts to migrate them out of the Default Organization. It's important to note
that most of this effort aligns with our mandate of moving data off the Legacy Cell.

## Alternatives

The alternative is to continue indefinitely with a Default Organization. This would forever create significant drag
across the board.

