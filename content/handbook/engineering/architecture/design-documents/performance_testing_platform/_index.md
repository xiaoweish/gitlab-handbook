---
# This is the title of your design document. Keep it short, simple, and descriptive. A
# good title can help communicate what the design document is and should be considered
# as part of any review.
title: Performance Testing Platform
status: proposed
creation-date: "2025-10-28"
authors: [ "@bwilkerson13" ]
coaches: [ "@username" ]
dris: [ "@product-manager", "@engineering-manager" ]
owning-stage: "~devops::developer experience"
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

Therefore, we will deliver a suite of industry standard performance tools and orchestrated workflows, tailored for use on GitLab components by GitLab Team Members, that can be integrated to all stages of development. With this platform, we will build a proactive, performance-minded engineering culture.

This document lays out the broad vision and requirements of the platform, with sub-documents to describe the tools that are needed as the building blocks of the platform.

## Motivation

https://gitlab.com/gitlab-org/quality/quality-engineering/team-tasks/-/issues/3954

### Goals

- To design performance tooling and a catalog of test orchestrations with a self-service approach, allowing Subject Matter Experts within GitLab to focus on testing and exercising their code, instead of selecting, learning, and configuring performance testing tools and how to implement them into their different workflows.

- That teams can develop and maintain their own tests and strategies for their components or code, and easily contribute that back to the wider team and community because of the shared platform. For example, if someone wants to stress test Gitaly for some reason, they should be able to pull tests maintained by the Gitaly team (the experts) and run those using the platform-maintained toolkits, orchestrated into pre-built common Paved Roads/workflows (run in GDK, run in MR, etc.) or into custom workflows that could one day become Paved Roads.
<!--
List the specific goals / opportunities of the document.

- What is it trying to achieve?
- How will we know that this has succeeded?
- What are other less tangible opportunities here?
-->

### Non-Goals

<!--
Listing non-goals helps to focus discussion and make progress. This section is
optional.

- What is out of scope for this document?
-->

## Proposal

Performance Enablement will focus on building toolkits with GitLab-specific additions to simplify use of the tool without limiting its flexibility, and then composing those building blocks into more complex workflows as Paved Roads.

For example, build tools distributed with libraries of helper functions for test writing that simplifies interacting with GitLab, or a collection of frequently used configurations that teams can use outright or as a foundation for customization. Then provide pre-configured Paved Roads for "GDK", "in an MR", etc. which can also be used outright or as a foundation for customization.

We should expect a full gradient of experience levels, from a novice to a power user, to be using this platform. It needs to provide enough structure and pre-built options to enable a novice to complete basic testing scenarios, without restricting an experienced power user from using the same tools as PE to compose and contribute their own workflows/Paved Roads.

## Design and implementation details

### `k6` (Currently, GitLab Performance Tool)(GPT)

[The sub-document specifically for `k6`](./k6.md).

### SiteSpeed

### Component Performance Testing (CPT)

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
