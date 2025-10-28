---
# This is the title of your design document. Keep it short, simple, and descriptive. A
# good title can help communicate what the design document is and should be considered
# as part of any review.
title: Design doc title
status: proposed
creation-date: "2025-10-24"
authors: [ "@M_Alvarez" ]
coaches: [ "@username" ]
dris: [ "@product-manager", "@engineering-manager" ]
owning-stage: "~devops::developer experience"
participating-stages: []
# Hides this page in the left sidebar. Recommended so we don't pollute it.
toc_hide: true
---

<!--
- Remove comment blocks for sections you've filled in.
  When your document ready for review, all of these comment blocks should be
  removed.

- **Fill out this file as best you can.** At minimum, you should fill in the
  "Summary", and "Motivation" sections.  These can be brief and may be a copy
  of issue or epic descriptions if the initiative is already on Product's
  roadmap.
- **Create a MR for this document.** Assign it to an Architecture Evolution
  Coach (i.e. a Principal+ engineer).
- **Merge early and iterate.** Avoid getting hung up on specific details and
  instead aim to get the goals of the document clarified and merged quickly.
  The best way to do this is to just start with the high-level sections and fill
  out details incrementally in subsequent MRs.

When editing documents, aim for tightly-scoped, single-topic MRs to keep
discussions focused. If you disagree with what is already in a document, open a
new MR with suggested changes.

If there are new details that belong in the document, edit the document. Once
a feature has become "implemented", major changes should get new blueprints.

The canonical place for the latest set of instructions (and the likely source
of this file) is
[content/handbook/engineering/architecture/design-documents/_template.md](https://gitlab.com/gitlab-com/content-sites/handbook/-/blob/main/content/handbook/engineering/architecture/design-documents/_template.md).

-->

<!-- Design Documents often contain forward-looking statements -->
<!-- vale gitlab.FutureTense = NO -->

<!-- This renders the design document header on the detail page, so don't remove it-->
{{< engineering/design-document-header >}}

## Summary

When developing or reviewing AI features for the GitLab product, engineers require a Duo Enterprise license in their local development environment (GitLab Development Kit, or GDK).
As of October 27, 2025, these licenses can only be obtained through manual intervention by the Fulfillment team, creating a significant bottleneck in the development workflow.

There is no self-service provisioning flow available in CustomersDot (CDot), GitLab's customer portal, which means engineers must submit requests and wait for manual license assignment, which can take several hours.

This manual process exists because the Subscription Management team has identified
the integration of Duo Enterprise licenses into CustomersDot as blocked by the [larger initiative to unify purchase flows](https://gitlab.com/groups/gitlab-org/-/epics/12199).
The estimated timeline for adding Duo Enterprise licenses to CustomersDot is after FY27-Q1.

This document proposes a solution that integrates Duo Enterprise license provisioning into the GDK setup process, minimizing manual steps and enabling engineers to contribute immediately through development or code review.

## Motivation

<!--
This section is for explicitly listing the motivation, goals and non-goals of
this document. Describe why the change is important, all the opportunities,
and the benefits to users.

The motivation section can optionally provide links to issues that demonstrate
interest in a document within the wider GitLab community. Links to
documentation for competing products and services is also encouraged in cases
where they demonstrate clear gaps in the functionality GitLab provides.

For concrete proposals we recommend laying out goals and non-goals explicitly,
but this section may be framed in terms of problem statements, challenges, or
opportunities. The latter may be a more suitable framework in cases where the
problem is not well-defined or design details not yet established.
-->
- Current pain points
- Integration directly in the GDK to remove friction on setting up local environment
- Add conducted investigations

When developing or reviewing AI features for the GitLab product, engineers require a Duo Enterprise license in their local development environment (GitLab Development Kit, or GDK).
This license requirement creates a significant bottleneck in the development workflow due to the current manual provisioning process.

As of October 27, 2025, Duo Enterprise licenses can only be obtained through manual intervention by the Fulfillment team.
There is no self-service provisioning flow available in CustomersDot (CDot), GitLab's customer portal, which means engineers must submit requests and wait for manual license assignment, taking up to several hours.

This manual process exists as a temporary solution because the Subscription Management team has identified
the integration of Duo Enterprise licenses into CustomersDot as blocked by a [larger initiative to unify purchase flows](https://gitlab.com/groups/gitlab-org/-/epics/12199).
The estimated timeline for adding Duo Enterprise licenses to CustomersDot is after FY27-Q1.

## Problem Statement

The current manual provisioning process creates several problems:

**Development velocity:** Engineers lose autonomy and experience delays during environment setup, increasing Time to Development (TTD).

**Review quality:** The high friction discourages reviewers from testing AI features locally. When reviewers cannot easily set up their environment to test changes, they rely more heavily on code review alone, which reduces the quality of shipped features.

**Team load:** The Fulfillment team bears the operational burden of processing individual license requests, creating inefficiency for both requesters and provisioners.

## Proposed Solution

This document proposes integrating Duo Enterprise license provisioning directly into the GitLab Development Kit (GDK) setup process. By enabling self-service license provisioning for internal development purposes, we can:

- **Increase development speed** by giving engineers immediate access to required licenses
- **Improve code quality** by removing barriers to local testing for both developers and reviewers
- **Reduce operational overhead** by eliminating the Fulfillment team bottleneck for internal development licenses

This integration will serve as a long-term solution that improves developer experience independent of the CustomersDot purchase flow unification initiative.

When developing AI features for the GitLab product, the local development environment requires engineers to have a Duo Enterprise license.
As of 2025-10-27, these licenses can only be provisioned by the Fulfillment team because there is no purchase flow integrated in CustomersDot (also known as CDot).
The Subscription Management team mentioned the integration of Duo Enterprise Licenses into CustomersDot as blocked by the [bigger initiative](https://gitlab.com/groups/gitlab-org/-/epics/12199) to unify purchase flows.
Therefore, adding Duo Enterprise licenses to the customer platform is estimated to be addressed after FY27-Q1.
The temporary solution is, as mentioned, the Fulfillment team provisioning named licenses.
As a result, waiting for the Fulfillment team creates a bottleneck during the setup process and increases the TTD (Time to Development/Deployment).
This document aims to propose a way of removing this bottleneck as an important part in improving the developer experience for team members, not only developing, but also reviewing AI features.
The current high friction on AI feature reviews drastically reduces the quality of the reviews, as new features are not tested locally.
Reducing the friction of the local development environment setup by integrating Duo Enterprise licenses will enable engineers to ship faster and test more reliably.
This will: speed up the development cycle by giving engineers more autonomy, reduce the load on the Fulfillment team, and ensure a higher quality of shipped features.

### Goals

<!--
List the specific goals / opportunities of the document.

- What is it trying to achieve?
- How will we know that this has succeeded?
- What are other less tangible opportunities here?
-->

- streamline Duo Enterprise license provisioning
- reduce TTD (Time to Development/Deployment)
- increase shipped code quality
- reduce setup frustration for the engineers
- reduce workload from provisioning requests for the Fulfillment team
- (stretch) integrate the provisioning of licenses within the GDK

### Non-Goals

<!--
Listing non-goals helps to focus discussion and make progress. This section is
optional.

- What is out of scope for this document?
-->

- streamline the purchase flow for customers

## Proposal

<!--
This is where we get down to the specifics of what the proposal actually is,
but keep it simple!  This should have enough detail that reviewers can
understand exactly what you're proposing, but should not include things like
API designs or implementation. The "Design Details" section below is for the
real nitty-gritty.

You might want to consider including the pros and cons of the proposed solution so that they can be
compared with the pros and cons of alternatives.
-->

Start by just having a purchase flow on customers.staging.gitlab.com and documenting the purchase flow in the handbook.
The same as for [GitLab Enterprise Licenses](/handbook/support/internal-support/#gitlab-plan-or-license-for-team-members).

Automate the license provisioning process to be able to control it by using the GDK and hiding it from developers

Questions:

- Do we provide an option to submit an already existing license?
- How are licenses rotated?
- How are new licenses created?
- How do we store licenses for when data is reset?

## Design and implementation details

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
- Use the GitLab account of the respective GDK user to authenticate and retrieve a GitLab license.
- Store the license encrypted in the file system of the user.
- Add the license automatically when seeding or resetting data for GitLab.

## Alternative Solutions

<!--
It might be a good idea to include a list of alternative solutions or paths considered, although it is not required. Include pros and cons for
each alternative solution/path.

"Do nothing" and its pros and cons could be included in the list too.
-->

Have a single enterprise license shared across all engineers in the organisation

Questions:

- Who owns the license?
- How is the access to a license granted?
- Is the license generated through the so far established path?
- How do we guarantee a smooth license rotation?
