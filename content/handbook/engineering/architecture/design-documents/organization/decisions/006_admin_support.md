---
owning-stage: "~devops::runtime"
title: 'Organizations ADR 006: Admin Support'
status: draft
creation-date: "2025-09-24"
authors: [ "@mandrewsgl" ]
---

## Context

GitLab provides [Admin (Black) Accounts](https://handbook.gitlab.com/handbook/security/corporate/end-user-services/access-requests/#admin-black-accounts) which give escalated privileges
to block users, debug issues, and impersonate users.

When we provision a Cell, we need to give admin account access to that GitLab instance.

For Cells 1.0, the Admin accounts will be separate to start off with, so admins will require an account for each Cell.
This does not scale in the longer term, but we will iterate on the admin area.

An administrator for SaaS should have blanket access to *all* Organizations, in the same way that admins of the Legacy Cell
have full control over all top-level groups.

## Decision

For Protocells, we will give certain GitLab Team Members (eg. Support staff) access to customer Organizations by creating
an account on each Cell, which will give them administrative access to every Organization stored there.

## Consequences

The tradeoff of this decision is that we must find ways to replicate Admin users across Cells/clusters and manage login
complexities to ensure Support staff do not need to register multiple unique accounts for each Cell, or spend time
manually looking up customer/Cell relationships to understand where to log in.

## Alternatives

One alternative is changing the policy of [one user belongs to one Organization](/handbook/engineering/architecture/design-documents/organization/faq/#can-a-user-belong-to-multiple-organizations)
to allow for admin accounts to span multiple/all Organizations. This would require a fundamental rearchitecting of our
user/authentication model, however, and introduce significant complexity at a late stage in the project.

We may choose to revisit this topic in future as we understand better whether sharing users between Organizations becomes
more desirable, but as it stands we are committing to the one-user model.
