---
owning-stage: "~devops::developer experience"
title: 'ADR 001: Refactor GPT or Build New k6 Toolkit From Scratch'
toc_hide: true
---

## Context

GitLab already has a tailored `k6` implementation, known as [GitLab Performance Tool (GPT)](https://gitlab.com/gitlab-org/quality/performance/). It is an established project, used by multiple teams internal and external to GitLab. However, the current GPT design no longer fits well with the Performance Platform concept (it's too monolithic, and too rigid), so there is a need for a different approach to incorporating `k6` into performance testing workflows at GitLab.

The question here is whether it is a greater benefit to refactor GPT to get it where we need it to be, or to begin with a new project and transition GPT users to that.

### Refactor GPT

**Pros**

- Quicker delivery of iterative value, because we have existing users and don't have to wait for tool adoption.

**Cons**

- Complexity of navigating sweeping changes, while preserving functionality of an established user base.

### New Project

**Pros**

- No risk of breaking existing users with new changes.

**Cons**

- Still need to provide a transition plan for old GPT users if it's going to be replaced, so we are only deferring, not avoiding that item.
- Greenfield development loses the accumulated lessons and bug-fixes from old code.
- Not delivering iterative value unless the new project receives immediate uptake.

## Decision

Refactor GPT.

The major risk in that approach vs. a new approach is in potentially breaking existing users as we evolve the code base. But even if we were to take the greenfield approach, we would have to figure out a transition plan for existing GPT users, and it's likely to be a more complicated undertaking if the projects have time to diverge significantly.

We will take on the risk now and mitigate it with unit tests and proper refactoring techniques.

## Consequences

We will take an initial productivity hit in the first couple weeks of the quarter from paying down technical debt instead of starting fresh. In order to mitigate the risk of breaking customers, we need a robust suite of unit tests, and some structural changes that will improve the architecture of the project without explicitly adding a feature set.

## Alternatives

No alternatives to this decision, it is a binary choice.
