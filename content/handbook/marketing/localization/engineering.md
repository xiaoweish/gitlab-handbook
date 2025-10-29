---
title: Localization Engineering
description: Technical details of GitLab's localization infrastructure and engineering processes.
---

Technical overview of GitLab's localization infrastructure and engineering processes across documentation and product interfaces. Includes translation environments, branch management, development workflows, and preview systems for internationalized content.

## Iteration Process

We start our iteration on a Tuesday. We release throughout the iteration. Iterations are 2 weeks long.

See our [Localization engineering iterations here](https://gitlab.com/groups/gitlab-com/localization/-/cadences/).

### Labels and Workflow Boards

We use issue boards to track issue progress throughout an iteration. Issue boards should be viewed at the highest group level for visibility into all nested projects in a group.

The Localization team uses the following issue labels for distinguishing which part of the org the work belongs to and distinguishing between specialities:

| Organization          | Title       |
| ----------    | -----------|
| [Documentation - docs.gitlab.com](https://gitlab.com/gitlab-com/localization/docs-site-localization/-/issues/?sort=created_date&state=opened&label_name%5B%5D=L10n-docs&first_page_size=100) | `~"L10n-docs"`     |
| [Marketing - about.gitlab.com](https://gitlab.com/dashboard/issues?sort=created_date&state=opened&label_name[]=L10n-mktg) | `~"L10n-mktg"`     |
| [Localization engineering work](https://gitlab.com/gitlab-com/localization/docs-site-localization/-/issues?label_name=L10n%3A%3Aengineering) | `~"l10n::engineering"` |

The Localization team uses the following scope labels to categorize documentation engineering work.

| What & Current Issues          | Title       |
| ----------    | -----------|
| [Documentation engineering work to be triaged](https://gitlab.com/gitlab-com/localization/docs-site-localization/-/issues/?sort=created_date&state=opened&label_name%5B%5D=L10n-docs-engineering%3A%3Atriage&first_page_size=100)| `~"l10n-docs-engineering::triage"`   |
| [Documentation engineering work required for launch](https://gitlab.com/gitlab-com/localization/docs-site-localization/-/issues/?sort=created_date&state=opened&label_name%5B%5D=L10n-docs-engineering%3A%3Alaunch-required&first_page_size=100)| `~"l10n-docs-engineering::launch-required"` |
| [Documentation engineering work post launch](https://gitlab.com/gitlab-com/localization/docs-site-localization/-/issues/?sort=relative_position&state=opened&label_name%5B%5D=L10n-docs-engineering%3A%3Apost-launch&first_page_size=100)| `~"l10n-docs-engineering::post-launch"`  |

#### Iteration Board #9140637

Board: https://gitlab.com/groups/gitlab-com/localization/-/boards/9140637

Displays all issues with ~"L10n::engineering" label assigned to current [Localization engineering iterations](https://gitlab.com/groups/gitlab-com/localization/-/cadences/)

#### Docs Engineering (Stream) Boards #7828627

Board: https://gitlab.com/groups/gitlab-com/localization/-/boards/7828627

Tracks all documentation-related engineering tasks in the Localization project. This board displays all issues with both ~"L10n-docs" and ~"L10n::engineering" labels.

## Internationalized Documentation - docs.gitlab.com

The GitLab docs site is beeing enabled for internationalization, with initial support for Japanese translations.
https://docs.gitlab.com/ja-jp/

### Translation content sources

Translated content for https://docs.gitlab.com is pulled from separate `/doc-locale/` directories in the following repositories:

* [GitLab](https://gitlab.com/gitlab-org/gitlab/-/tree/master/doc-locale/)
* [Operator](https://gitlab.com/gitlab-org/cloud-native/gitlab-operator/)
* [Omnibus](https://gitlab.com/gitlab-org/omnibus-gitlab/-/tree/master/doc-locale/)
* [Runner] (https://gitlab.com/gitlab-org/gitlab-runner/-/tree/main/docs-locale)
* [Charts](https://gitlab.com/gitlab-org/charts/gitlab/-/tree/master/doc-locale/)

### Translation environments

We maintain two separate environments that contain all projects used to compile docs.gitlab.com. These contain forks of the upstream projects.

**Production environment**: [localization/tech-docs-forked-projects/prod/](https://gitlab.com/gitlab-com/localization/tech-docs-forked-projects/prod/)

**Test environment**: [localization/tech-docs-forked-projects/test/](https://gitlab.com/gitlab-com/localization/tech-docs-forked-projects/test/)

Each project within these environments maintains the following branch structure:

1. **main** Used exclusively for pulling upstream changes into our fork. Do not contribute to this branch.
2. **main-translation** Used for delivering translations from our Translation Management System (TMS). Do not contribute to this branch.

### Translation Preview

Our [production fork](https://gitlab.com/gitlab-com/localization/tech-docs-forked-projects/prod/gitlab-docs) of the [docs-gitlab-com](https://gitlab.com/gitlab-org/technical-writing/docs-gitlab-com) project includes a dedicated branch for internationalization development:

`main-development` – Our i18n feature development environment that:

* Builds localized documentation routes
* Enables review apps using translations from production forks' `main-translation` branches
* Allows the team to review translations before upstream deployment

The setup is documented in this merge request: [https://gitlab.com/gitlab-com/localization/tech-docs-forked-projects/prod/gitlab-docs/-/merge_requests/31](https://gitlab.com/gitlab-com/localization/tech-docs-forked-projects/prod/gitlab-docs/-/merge_requests/31)

The review app provides a comprehensive testing environment that:

* Consolidates translated content from all five documentation repositories (GitLab, Operator, Omnibus, Runner, Charts)
* Maintains production-identical build pipelines
* Leverages Hugo's built-in i18n features
* Enables pre-production review of internationalized documentation and feature development

**Note**: The preview doesn't automatically sync with `main-translation` fork updates. To incorporate the latest translation changes, manually trigger a new pipeline.

### Enabling i18n in Production

The i18n features are now deployed to production. To toggle the translated site:

1. Edit `config/_default/hugo.yaml`
2. Change the language setting:

```yaml
languages.ja-jp.disabled: false
```

This single configuration change activates/deactivates the entire translated documentation site.

### Redirect Behavior in Internationalized Documentation

A redirect automatically sends users from one URL to another when content has been moved, renamed, or reorganized. For our globalized documentation site, redirects are critical because they ensure users can access content regardless of language while maintaining a consistent experience across all locales.

When users access Japanese URLs, they're automatically redirected to the target page using an English content fallback mechanism to fill in missing translations. The redirect happens seamlessly without any notification to the user.

#### How Redirects Work

When a redirect exists in `/doc/old_path/` pointing to `/new_path/`:

* Japanese users accessing `/doc-locale/ja-jp/old_path/` will be redirected to `/doc-locale/ja-jp/new_path/`
* They'll see translated content if it exists, or English fallback if it doesn't

#### Testing in QA Environment

You can see this behavior in our [upstream QA environment](https://gitlab.com/gitlab-org/technical-writing/docs-gitlab-com/-/merge_requests/1371):

* **Original URL:** `https://docs.gitlab.com/review-mr-1371/ja-jp/user/duo_workflow/risks`
* **Redirects to:** `https://docs.gitlab.com/review-mr-1371/ja-jp/user/duo_agent_platform/flows/software_development/`

This works even though the `/duo-workflow` directory doesn't exist in the Japanese locale folder (`/doc-locale/ja-jp/user`) on master. The system uses the redirect defined in the English documentation at `/doc/user/duo_workflow/risks.md`.

#### Important Edge Case

If a Japanese file already exists at the redirect source (e.g., `/doc-locale/ja-jp/old_path/_index.md`), it takes precedence—users see that content instead of being redirected. In this case:

* English side: redirects users to the new page
* Japanese side: shows the old page content

English redirects only come into play on the Japanese site if there is no Japanese file at all (English fallback).

#### Post-Launch Considerations

For continuous localization post-launch, we'll need to either:

1. Create matching redirect files in Japanese locales when content moves
2. Remove outdated Japanese files to let English redirects take effect

We can defer handling redirects until launch since we don't have users bookmarking links yet, but we'll need a process ready for when we go live.

#### Monthly Maintenance - Redirects

The Redirects component in `argo_translation.yml` contains a list of all the Redirects files. Each project using Argo for translation has this file at its root. This allows the GitLab Localization team to distinguish those files in Argo when deciding which ones to translate in the Asset Dashboard. The list of Redirects changes, so this list of files must be updated routinely as defined in the monthly maintenance issue template.

## Review workflow

The process of reviewing merge requests by the Localization Engineering team aligns with the GitLab [Code Review Guidelines](https://docs.gitlab.com/development/code_review/).

Localization Engineering team reviews each other's merge requests and [Translation MRs](https://gitlab.com/gitlab-com/localization/argo-gitlab-integration/-/blob/main/doc/en-US/merge_requests.md?ref_type=heads#translation-mr). Translation MRs are created by [@gitlab-argo-bot](https://gitlab.com/gitlab-argo-bot) when translations are complete in Argo for the Marketing website and GitLab product documentation.

Localization Engineering helps review MRs that are authored in Decap CMS by the Localization Content Managers who own and maintain [Blog](https://about.gitlab.com/blog/) in multiple languages. Blog update MRs from Decap are typically content-only changes that help with deployment agility and can use lightweight review processes. Content Managers may request a review from a Localization Engineer or a [Digital Experience (DEX)](/handbook/marketing/digital-experience/) engineer for complex changes, code, or troubleshooting.

### Review of GitLab product documentation Translation MRs

[Work in progress guidelines](https://gitlab.com/gitlab-com/localization/docs-site-localization/-/blob/main/translation_mr_review_workflow.md)

### Syncing product documentation forks with upstream projects

We have automated the content syncing between upstream [product documentation projects](#translation-content-sources) and [downstream forks](https://gitlab.com/gitlab-com/localization/tech-docs-forked-projects/prod) using the project: [Automate tech docs fork](https://gitlab.com/gitlab-com/localization/pipeline-sync-test/automate-tech-docs-fork). Here's how the process works:

* The sync between `master`/`main` branch from [upstream projects](#translation-content-sources) and [downstream forks](https://gitlab.com/gitlab-com/localization/tech-docs-forked-projects/prod) using the project: [Automate tech docs fork](https://gitlab.com/gitlab-com/localization/pipeline-sync-test/automate-tech-docs-fork) are completed using [project mirroring](https://docs.gitlab.com/user/project/repository/mirror/).
* At the top of each hour, a [pipeline sync](https://gitlab.com/gitlab-com/localization/pipeline-sync-test/automate-tech-docs-fork/-/pipelines) merges the changes from master/main branch of the [downstream forks](https://gitlab.com/gitlab-com/localization/tech-docs-forked-projects/prod) to its `main-translation` branch.

#### `#Localization-alerts` Slack channel

We've created a public [#localization-alerts](https://gitlab.enterprise.slack.com/archives/C095BS4NLE4) channel where users can subscribe to receive up-to-date information about failures for this [pipeline sync](https://gitlab.com/gitlab-com/localization/pipeline-sync-test/automate-tech-docs-fork/-/pipelines). Since this pipeline runs every hour, the channel is designed to only receive failure reports.

## Localization engineering by partnership with Spartan Software

The Localization team partners with [Spartan Software, Inc.](https://gitlab.com/gitlab-com/localization/localization-team/-/issues/41) to develop and maintain the [localization request management system](https://gitlab.com/groups/gitlab-com/localization/-/epics/35) and a suite of microservices and integrations. Spartan Software engineers and architects provide specialized expertise in language technology platforms and integrations.

The suite of various integrations, components and microservcies is referred to by the overarching term of **Argo**. See high level architecture [here](https://gitlab.com/groups/gitlab-com/localization/-/epics/35#note_1963781412), and the GitLab-specific architecture [here](https://gitlab.com/groups/gitlab-com/localization/-/epics/35#note_2526391642).

### Engineering labels and workflow related to Argo

We use the following scoped labels to track Argo engineering work performed by Spartan Software:

| Label | Purpose | Usage |
| ------ | ------------ | ------ |
| `Argo-Engineering` | Core Argo enhancements requiring engineering work from Spartan Software | Applied to all Argo development work |
| `Argo-Engineering::Complete` | Enhancement completed and deployed to production | Applied when Spartan delivers finished work |
| `Argo-Engineering::In Progress` | Active development work being performed by Spartan | Applied when development starts on an enhancement |
| `Argo-Engineering::Ready for Deployment` | Development complete, enhancement ready for review and deployment | Applied when Spartan completes development and testing |

### Argo system components

Argo serves as GitLab's centralized localization technology and management infrastructure, encompassing:

* **Request Management System**: centralized intake and tracking of localization requests across all GitLab content types, both manual or automatic via integrations
* **Translation Management System integrations**: automated connections between GitLab systems and commercial TMS platforms (Phrase, TranslationOS, Contentful, etc.)
* **[Argo GitLab Agent](https://gitlab.com/gitlab-com/localization/argo-gitlab-agent)**: a purpose-built microservice / component of the Argo ecosystenm for specialized localization-related tasks, such as translatable file pre- / post-processing, etc.
* **[Argo-GitLab Integration](https://gitlab.com/gitlab-com/localization/argo-gitlab-integration) aka [GitLab Translation Service](/handbook/engineering/architecture/design-documents/gitlab_translation_service/)**: direct integrations with GitLab projects, merge request workflows, and CI/CD pipelines

### Argo engineering board

The [Argo Development board](https://gitlab.com/groups/gitlab-com/localization/-/boards/9354744?label_name[]=Argo-Engineering) board displays all issues with `Argo-Engineering` labels and provides visibility into:

* Current development work in progress by Spartan Software
* Completed enhancements ready for deployment by using relevant [milestones](https://gitlab.com/groups/gitlab-com/localization/-/milestones)
* Planned Argo system improvements and integrations

### Communication channels

`#spartan-software`: Direct Slack communication channel with Spartan Software engineering team

Technical coordination occurs through GitLab issues tagged with appropriate Argo-Engineering labels

This partnership enables the Localization team to maintain sophisticated translation infrastructure while focusing internal engineering team on core localizability, feature development and enhancements for marketing website, GitLab product documentation, and GitLab product.
