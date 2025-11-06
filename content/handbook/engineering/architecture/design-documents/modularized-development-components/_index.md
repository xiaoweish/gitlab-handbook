---
# This is the title of your design document. Keep it short, simple, and descriptive. A
# good title can help communicate what the design document is and should be considered
# as part of any review.
title: Modularized development components
status: proposed
creation-date: "2025-11-05"
authors: [ "@kkloss" ]
coaches: [ "@username" ]
dris: [ "@mgamea" ]
owning-stage: "~devops::developer experience"
participating-stages: []
# Hides this page in the left sidebar. Recommended so we don't pollute it.
toc_hide: true
---

<!--
Before you start:

- Copy this file to a sub-directory and call it `_index.md` for it to appear in
  the design documents list.
- Remove comment blocks for sections you've filled in.
  When your document ready for review, all of these comment blocks should be
  removed.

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
> This is a sub-blueprint for [Cloud-native development](.) (link pending until first MR is merged).

## Glossary

| Term | Meaning |
| ---- | ------ |
| GDK | The [GitLab Development Kit](https://gitlab.com/gitlab-org/gitlab-development-kit/), the development tool to set up local GitLab instances. |
| Component | A component is a top-level project, such as Postgres, Gitaly, or Workhorse. It can have multiple services and is associated with zero or one repositories. |
| Service | The runtime blueprint of a component, such as the Rails web service and Sidekiq background jobs for the Rails component. |
| Runtime | The service process managed by GDK. We usually refer to a runtime as a running service. |
| GDK Core | The proposed core framework of GDK. A development orchestrator, similar to `kubectl` for Kubernetes. |
| (the) interface | The proposed declarative component interface, primarily consisting of a component definition file per component. |

## Summary

The current architectural design of the GitLab Development Kit (GDK)
poses significant scalability and ownership concerns that risk an
increasing maintenance cost for the GDK maintainers, stability concerns,
and adopting modern, cloud-native technologies in development.

By moving to a declarative, self-service model, we also align development
environment setups with the company-wide [Component Ownership Model](https://handbook.gitlab.com/handbook/engineering/infrastructure/production/component-ownership-model/).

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

We use the GitLab Development Kit (GDK) to set up GitLab development
instances for local development and reviews. It orchestrates required and
optional services, manages service configuration, and assists in
troubleshooting.

Its architectural design has changed a lot since its creation in 2014 but
it hasn't kept up with the scaling needs of GitLab development. Today,
GDK already manages 40+ components, with more being added each year (7
added in 2024), especially as soon as GDK supports Runway services.

Adding a component to GDK requires changing core code in GDK in at least
six places across three different programming languages, such as
component configuration, its repository, installation and update
instructions, runtime metadata, or config file templates. Additionally,
there is no test framework for ensuring that component services are
working correctly.

This architectural debt also leaves the GDK maintainers (the Development
Tooling team) with the responsibility for service-caused instabilities,
while making it hard to collaborate without a clearly defined interface.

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

- Create a decoupled, declarative interface to register GDK components.
- Separate GDK components from GDK core code.
- Establish clear component ownership (and stability!) attribution.
- Ease the integration of future components into GDK with the declarative interface and documentation.

<!--
List the specific goals / opportunities of the document.

- What is it trying to achieve?
- How will we know that this has succeeded?
- What are other less tangible opportunities here?
-->

### Non-Goals

- Improve stability of components.
- Physically isolate component services.

<!--
Listing non-goals helps to focus discussion and make progress. This section is
optional.

- What is out of scope for this document?
-->

## Proposal

We propose modularizing the current GDK architecture by migrating Ruby
and Procfile service definitions, Makefiles, component configuration,
configuration file templates, and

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

```rb
# /components/gitaly/GDK.rb
GDK.component do
  needs :gitlab
  owner 'group::gitaly'
  repository 'http://gitlab.com/gitlab-org/gitaly.git'

  templates do |tasks, config|
    tasks.add_template(name: 'gitaly/gitaly.config.toml', erb_extra_args: { node: config.gitaly })
    # ...
  end

  config do
    bool(:skip_compile) { config.__supports_precompiled_binaries }
    bool(:skip_setup) { false }
    path(:dir) { config.gdk_root.join('gitaly') }
    bool(:enabled) { !config.praefect? || storage_count > 1 }
    path(:address) { config.gdk_root.join('gitaly.socket') }
    # ...
  end

  services do |config|
    service :gitaly, runtime: :docker do
      enabled { config.gitaly? }

      command do
        %(support/exec-cd gitaly #{config.gitaly.__gitaly_build_bin_path} serve #{config.gitaly.config_file})
      end

      env do
        {
          EXAMPLE_VARIABLE: "true"
        }
      end
    end

    config.gitaly.cluster_count.times do |i|
      service "gitaly-#{i}" do
        # ...
      end
    end
  end
end
```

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
