---
# This is the title of your design document. Keep it short, simple, and descriptive. A
# good title can help communicate what the design document is and should be considered
# as part of any review.
title: Cloud-native development
status: proposed
creation-date: "yyyy-mm-dd"
authors: ["@gitlab.mschoenlaub", "@kkloss"]
coaches: [@splattael]
dris: [@mgamea]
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

GDK was created as a side-project in 2014, meant to reduce the manual
labor involved with configuring GitLab development instances. Since then,
the GitLab application has grown massively in features in complexity.
Production environments have kept up and employ modern, cloud-native tech
to deploy GitLab in an isolated and reproducible way.

However, development environments have not kept up because GDK has been
a side-project maintained by volunteers until the formation of the
Development Tooling team in 2024. This significant under-investment in
development environments now poses scalability and stability risks when
the GitLab application keeps scaling in complexity at the current rate.

To address this, we have improved stability reactively during Q2 but this
doesn't prevent or delegate future instabilities in development
environments. Therefore, we still see a major opportunity to iterate
towards adopting cloud-native standards in GDK. This would solve critical
problems like service ownership, stability, and resource sharing
conflicts, ultimately making development more efficient and scalable.

This proposal also aligns development environments with the company's
strategy regarding production environments.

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

A recurring problem source with development at GitLab has been
platform-caused instabilities, such as missing or incomplete compilation
dependencies that are managed globally on the user's system. Furthermore,
a lot of services are compiled from source and run without any form of
isolation, causing resource sharing conflicts and making

Following our efforts to improve stability during Q2—where we've seen a
reduction of affected GDK-using team members by 60%, down to only 20% of
team encountering at least one GDK update error on a weekly basis.
Despite that, 20% of GDK-using team members still encounter an error on a
weekly basis.

Likewise, stability is still wholly owned by the Development Tooling
group, even though GDK is orchestrating components owned by multiple other
teams. Due to architectural constraints in GDK, we cannot attribute
instabilities to certain components or component owners. This causes
reactive work for the Development Tooling group to remediate
instabilities, even though they are not experts in these components.

Both the architectural contraints and this lack of ownership already
causes teams to not engage with us to improve long-standing challanges,
such as the strenuous state of setting up the AI components in GDK.

- DX survey about Dev Environments.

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

- Establish clear component ownership and stability attribution.
- Make development setups more stable through reproducibility.
- Allow GDK services to run in isolated environments.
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
- Allow GDK to manage a Kubernetes cluster for development.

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

Each phase is discussed in its own sub-blueprint. We are including a
high-level, minimally technical summary of each sub-blueprint in this
blueprint.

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

Design and implementation details are discussed separately in each
sub-blueprint.

## Alternative Solutions

### Do nothing

Retaining the status quo or only eliminating minor technical debt, such
as the component instructions being defined in boilerplate-ridden
Makefiles, increases the risk for the maintenance cost of managing
development environments, ultimately causing more instability and
engineering hours wasted.

Today, product engineering teams are already hesitant to own their
components in GDK, as was recently demonstrated by the strenuous state of
setting up the AI components in GDK, which prompted a [reactive effort](https://gitlab.com/groups/gitlab-org/quality/tooling/-/epics/86)
to remdiate this.

- **Pros**: immediate reduced investment in development environements, freeing resources for other development initiatives, such as Feature Gates and LabKit.
- **Cons**: long-term increased cost of GDK maintenance and engineering inefficiency.

### Adopt CNG Helm charts and images for development

We've considered using the CNG Helm charts and container images for
development. A key problem with these images is that they are
fundamentally optimized for production usage by customers. Overcoming
this design challenge would require us to add development libraries to
these images and development-related settings to the Helm charts, which
will notably complicate the CNG image project. Further, doing so could
encourage customers to run unsupported setups or risk security
vulnerabilities from development libraries and settings impacting
production environments.

Using CNG (or UBI) images for development might still be feasible for the
production mode suggested in the second or third sub-blueprint. That
would represent a compromise that.

- **Pros**: a single source of truth for environment setups.
- **Cons**: split ownership of CNG between distribution and development tooling, potential security risk to customer installations, and highly complex development setups.

### Develop directly using CNG or Omnibus instances

To facilitate the largest possible production parity, we could force
development development environments to run solely on a production
instance powered by CNG or Omnibus. This would, however, have a huge
negative impact on the velocity of engineers because developer experience
features like hot moudule/class reload or incremental compilation of
frontend assets and Go services aren't available in production.

Engineering time is among the most expensive time across the whole SDLC,
so we should optimize for developer experience and find other, cheaper
safeguards that prevent defects from escaping into production.

- **Pros**: a single source of truth for environemnt setups and most optimal production parity.
- **Cons**: inefficient development due to physical limitations of production environments.
