---
owning-stage: "~devops::verify"
title: 'CI Functions ADR 003: Runner as Customer 0'
toc_hide: true
---

## Context

[CI Functions](../index.md) is an experimental GitLab product that needs substantial usage data before advancing to Beta status.

**The challenge:** We need evidence-based decisions, but customers typically wait for Beta or GA releases before adoption. This creates a chicken-and-egg problem:
- We need usage to validate our architectural decisions
- Customers need stability guarantees before committing to usage
- We can't make informed decisions without real-world evidence

## Decision

GitLab Runner will serve as the first customer ("Customer 0") for CI Functions, allowing the architecture to be validated
before external adoption. The Runner's existing build stages will be converted to use the new CI Functions framework,
ensuring backward compatibility and seamless operation.

See [GitLab Issue 19901](https://gitlab.com/groups/gitlab-org/-/work_items/19901) for details.
