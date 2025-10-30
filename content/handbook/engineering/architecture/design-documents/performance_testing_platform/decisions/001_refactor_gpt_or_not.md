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

+ Retain existing user base, recognition, and proliferation of existing project.

**Cons**

+ Potential complexity of navigating sweeping changes, while preserving functionality of an established user base.

### New Project


## Decision


## Consequences

## Alternatives
