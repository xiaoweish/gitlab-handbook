---
# This is the title of your design document. Keep it short, simple, and descriptive. A
# good title can help communicate what the design document is and should be considered
# as part of any review.
title: Cloud-native development
status: proposed
creation-date: "yyyy-mm-dd"
authors: ["@gitlab.mschoenlaub", "@mgamea", "@kkloss"]
coaches: []
dris: []
owning-stage: "~devops::developer experience"
participating-stages: []
# Hides this page in the left sidebar. Recommended so we don't pollute it.
toc_hide: true
---

<!--
To get started with a document you can use this template to inform you about
what you may want to document in it at the beginning. This content will change
/ evolve as you move forward with the proposal.  You are not constrained by the
content in this template. If you have a good idea about what should be in your
document, you can ignore the template, but if you don't know yet what should
be in it, this template might be handy.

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

Just because a document is merged does not mean it is complete or approved.
Any document is a working document and subject to change at any time.

When editing documents, aim for tightly-scoped, single-topic MRs to keep
discussions focused. If you disagree with what is already in a document, open a
new MR with suggested changes.

If there are new details that belong in the document, edit the document. Once
a feature has become "implemented", major changes should get new blueprints.

The canonical place for the latest set of instructions (and the likely source
of this file) is
[content/handbook/engineering/architecture/design-documents/_template.md](https://gitlab.com/gitlab-com/content-sites/handbook/-/blob/main/content/handbook/engineering/architecture/design-documents/_template.md).

Document statuses you can use:

- "proposed"
- "accepted"
- "ongoing"
- "implemented"
- "postponed"
- "rejected"
-->

<!-- Design Documents often contain forward-looking statements -->
<!-- vale gitlab.FutureTense = NO -->

<!-- This renders the design document header on the detail page, so don't remove it-->

{{< engineering/design-document-header >}}

<!--
Don't add a h1 headline. It'll be added automatically from the title front matter attribute.

For long pages, consider creating a table of contents.
-->

> [!note]
> This is an early draft. The contents and intent of this design document
> might change fundamentally between iterations.

## Summary

Today, team members, customers, and community contributors (contributors)
use the GitLab Development Kit (GDK) to set up a GitLab development
instance on their local computers.

Since GDK was created in 2014, the GitLab application has grown massively
in features and complexity. Production environments can use modern
cloud-native tech to deploy GitLab in an isolated and reproducible way.
Development environments, however, are still configured.

By iterating towards adopting cloud-native standards in GDK, we solve
critical problems like stability, service ownership, and resource sharing
conflicts, ultimately making development more efficient and scalable.

This proposal aligns development environments with the company's strategy
regarding production environments.

<!--
This section is very important, because very often it is the only section that
will be read by team members. We sometimes call it an "Executive summary",
because executives usually don't have time to read entire documents like this.
Focus on writing this section in a way that anyone can understand what it says,
the audience here is everyone: executives, product managers, engineers, wider
community members.

A good summary is probably at least a paragraph in length.
-->

## Motivation

- TODO -

A recurring problem source with development at GitLab has been
platform-caused instabilities, such as missing or incomplete compilation
dependencies that are managed globally on the user's system.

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

### Goals

- Make development setups more stable through reproducibility.
- Allow GDK services to run in isolated environments.
- Enable remote development to benefit from cloud scalability.
- Align with company-wide strategy of moving to cloud-native tech in production environments <https://gitlab.com/gitlab-com/engineering-division/engineering/-/issues/76>.

(note from Mohga: isolate GDK and make it clear where GDK ends and where your component begins)

(note from Manuel: goal is that if possible existing workflows should be kept available. if people have special configs e.g. for editors, we maybe shouldn't break it?)

<!--
List the specific goals / opportunities of the document.

- What is it trying to achieve?
- How will we know that this has succeeded?
- What are other less tangible opportunities here?
-->

### Non-Goals

- Create parity with production environments.
- Create review environments with GDK.

<!--
Listing non-goals helps to focus discussion and make progress. This section is
optional.

- What is out of scope for this document?
-->

## Proposal

We propose a three-phase approach to future-proof development of the
GitLab application using GDK:

1. Modularization
2. Isolation
3. Production alignment

### Modularization

First, we modularize all GDK services into modular components and create
a defined interface that service-owners can use to define service
installation, configuration, and runtime metadata.

By building a **GDK Core** engine that orchestrates components, we
establish a clear border between the orchestration layer and component
definition. This ensures the scalability of this approach and allows
teams to own their components in development like they own them in
production.

| Category | GDK Core | GDK Components |
| -------- | -------- | -------------- |
| **Summary** | The core engine of GDK. It sets up the development environment and orchestrates all components. | Declarative definition of one or more services, such as Gitaly, Workhorse, or HTTP Router. |
| **Kubernetes analog** | `kubectl` command | YAML configurations |
| **Ownership** | Development Tooling team | The team that owns the component (such as `group::ai framework`). |

Thanks to this separation, we could attribute stability of GDK
installations to individual components, which would allow us to establish
error budgets like we are already using for production environments.

### Isolation

Second, we incrementally migrate services from running natively on the
machines of contributors to a cloud-native approach. A lot of complex
stability-related problems are caused by system-level dependencies being
installed incorrectly or resource (sharing) conflicts.

If a service misbehaves, right now a user might have to reinstall system
dependencies or change a system setting. By using an isolated environment
per service, all steps needed to restore it to original is to delete the
service instance and recreate it from the definition established in
the previous phase.

By using cloud-native tech, we're also aligning development environments
with production environments that already use one or more containers for
each individual service.

### Production alignment

Once all services have been containerized and run in isolated
environments, this creates an opportunity to even further align with
production environments. We could modify the [Cloud Native GitLab container images](https://gitlab.com/gitlab-org/build/CNG)
to use GDK to create production environments.

This point is contentious because across the software industry,
production environments are typically optimized for performance at scale
and stability. Development environments

Instead of full production parity, we propose a middle ground, where we
make a reasonable effort to not diverge from production too much without
a benefit for development, which still allows us to obsess over developer
experience.

For example, we've widely adopted Vite in development for its performance
benefits while production still uses Webpack. Instead of enforcing the
use of Webpack in development, we've determined that differences are
minimal. In case a developer needs to verify a change in an environment
that has production parity, we should optimize the validation using
CNG, such as by providing fast review apps through GDK.

<!--
This is where we get down to the specifics of what the proposal actually is,
but keep it simple!  This should have enough detail that reviewers can
understand exactly what you're proposing, but should not include things like
API designs or implementation. The "Design Details" section below is for the
real nitty-gritty.

You might want to consider including the pros and cons of the proposed solution so that they can be
compared with the pros and cons of alternatives.
-->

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

## Alternative Solutions

<!--
It might be a good idea to include a list of alternative solutions or paths considered, although it is not required. Include pros and cons for
each alternative solution/path.

"Do nothing" and its pros and cons could be included in the list too.
-->
