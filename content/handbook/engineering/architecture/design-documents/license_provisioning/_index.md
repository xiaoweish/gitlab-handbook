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

The current manual provisioning process creates several problems:

- **Development velocity:** Engineers lose autonomy and experience delays during environment setup, increasing Time to Development (TTD).
- **Review quality:** The high friction discourages reviewers from testing AI features locally. When reviewers cannot easily set up their environment to test changes, they rely more heavily on code review alone, which reduces the quality of shipped features.
- **Team load:** The Fulfillment team bears the operational burden of processing individual license requests, creating inefficiency for both requesters and provisioners.

This document proposes integrating Duo Enterprise license provisioning directly into the GitLab Development Kit (GDK) setup process. By enabling self-service license provisioning for internal development purposes, we can:

- **Increase development speed** by giving engineers immediate access to required licenses.
- **Improve code quality** by removing barriers to local testing for both developers and reviewers.
- **Reduce operational overhead** by eliminating the Fulfillment team bottleneck for internal development licenses.

This integration will serve as a long-term solution that improves developer experience.

### Goals

<!--
List the specific goals / opportunities of the document.

- What is it trying to achieve?
- How will we know that this has succeeded?
- What are other less tangible opportunities here?
-->

This proposal seeks to:

- **Streamline license provisioning** by replacing manual requests with automated or self-service license assignment.
- **Reduce Time to Development (TTD)** by eliminating delays in obtaining required licenses.
- **Improve shipped code quality** by enabling reviewers to test AI features locally.
- **Enhance developer experience** by removing setup friction and external team dependencies.
- **Reduce operational burden** on the Fulfillment team by automating internal license requests.
- **Integrate seamlessly with GDK** by embedding license provisioning into the standard setup workflow.

The ultimate outcome is a development environment where engineers can contribute to AI features immediately, without manual intervention or waiting periods.

A successful implementation will demonstrate:

- **DX survey improvement:** At least a 15-point increase in developer satisfaction scores for "local environment setup" within two quarters of deployment.
- **Eliminated manual requests:** Reduction of Fulfillment team license provisioning requests by 90% or more within the first month.
- **Faster onboarding:** Average TTD for AI feature development reduced from several days to under 1 hour for environment setup.
- **Higher code quality:** 25% reduction in production bugs for AI features within six months, attributed to increased local testing by reviewers.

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

During the setup of AI components in the GDK, developers will be prompted to provide their staging GitLab subscription ID, which the GDK will use to interact with the staging CustomersDot environment.
In the background, the GDK will automatically provision a Duo Enterprise license with a default number of seats, enabling developers to test AI features locally without manual license configuration.

The GDK will then:

- Validate the subscription ID against staging CustomersDot
- Automatically attach a Duo Enterprise license to the subscription
- Provision the default or a specified number of seats
- Configure the local GitLab instance to recognize and utilize these seats

This approach has the following advantages:

- Licensing process hidden from developers
- Reduction of manual steps for developers
- Easy reproduction

Some aspects of the proposal are still unclear and will need further clarification:

- How will authentication from GDK to CustomersDot work? Is the GitLab account of team members sufficient?
- What will be the behavior if CustomersDot is unavailable?
- What happens if the subscription already has a Duo Enterprise license attached?

Once complete, developers will have a configured local environment with a Duo Enterprise license enabled.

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

The CustomersDot platform has an API where subscriptions can be managed: https://gitlab.com/gitlab-org/customers-gitlab-com/-/blob/main/doc/api/openapi.yaml:
- It is recommended to use the GraphQL API instead: https://gitlab.com/gitlab-org/customers-gitlab-com/-/tree/main/doc/api
- The GDK could make use of this API by users providing their subscription id
- How would the Authentication work?

- The GDK could make use of this API by users providing their subscription id
  - This can be part of the current ai_services rake task

- Use the GitLab account of the respective GDK user to authenticate and retrieve a GitLab license.
- Store the license encrypted in the file system of the user.
- Add the license automatically when seeding or resetting data for GitLab.

CustomersDot API Integration
Based on the CustomersDot API documentation, the integration will utilize the GraphQL API (as recommended over the REST API) for subscription management operations:

## Alternative Solutions

<!--
It might be a good idea to include a list of alternative solutions or paths considered, although it is not required. Include pros and cons for
each alternative solution/path.

"Do nothing" and its pros and cons could be included in the list too.
-->

As an alternative, have a purchase flow on CustomersDot and document the purchase flow in the handbook.
The same as for [GitLab Enterprise Licenses](/handbook/support/internal-support/#gitlab-plan-or-license-for-team-members).

API endpoint: Staging CustomersDot GraphQL API

Have a single enterprise license shared across all engineers in the organisation

- Do we provide an option to submit an already existing license?
- How are licenses rotated?
- How are new licenses created?
- How do we store licenses for when data is reset?

Questions:

- Who owns the license?
- How is the access to a license granted?
- Is the license generated through the so far established path?
- How do we guarantee a smooth license rotation?
