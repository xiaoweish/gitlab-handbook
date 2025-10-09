---
title: "Editor Extensions: Multi-Platform Group"
description: We own and maintain code editor extensions for JetBrains, Visual Studio, Neovim & Eclipse IDEs, as well as contributing to the Language Server bringing GitLab's core features and AI capabilities directly into developer workflows.
---

## 🚀 Vision

We bring GitLab's core features and AI capabilities directly into developer workflows, unlocking productivity by making GitLab accessible in the tools developers use every day.

**Note:** Along with the [Editor Extensions: VS Code](/handbook/engineering/ai/editor-extensions-vscode/) team, we are responsible for all aspects of the product categories that fall under the [Editor Extensions group](/handbook/product/categories/#editor-extensions-group) of the [AI-Powered stage](/handbook/product/categories/#ai-powered-stage) of the [DevOps lifecycle](/handbook/product/categories/#devops-stages).

---

## 👨‍💻 Team Members

{{< team-by-manager-slug "aelhusseiny" >}}

---

## 🤝 Stable counterparts

Below are our [stable counterparts](/handbook/leadership/#stable-counterparts)

{{< group-by-slugs dashaadu mcorren sam_reiss matthewpetersen>}}

---

## 💬 Where to find us

### Slack

- Team:
  - [#g_editor-extensions](https://gitlab.slack.com/archives/C058YCHP17C) -
  - [#g_editor-extensions_social](https://gitlab.slack.com/archives/C062W19B8NR)
- Projects
  - Language Server: [#f_language_server](https://gitlab.slack.com/archives/C05B1PFHRPU)
  - JetBrains extension: [#f_jetbrains_plugin](https://gitlab.slack.com/archives/C02UY9XKABH)
  - Visual Studio extension: [#f_visual_studio_extension](https://gitlab.slack.com/archives/C0581SE363C)
  - Eclipse extension: [##f_eclipse_plugin](https://gitlab.enterprise.slack.com/archives/C07MKHCFGHG)
  - Neovim extension: [#f_neovim_plugin](https://gitlab.slack.com/archives/C05BF7L6PEX)

### Shared Calendar

Editor Extensions Shared Calendar (Calendar ID: c_673d889354d021f7fa9f20a003b5867185a9bf12989b5eaacbc8b537cc9ef27c@group.calendar.google.com)

---

## 💻 Scope

### Our team owns the following products

1. **GitLab Extension for JetBrains**
   1. [Repo](https://gitlab.com/gitlab-org/editor-extensions/gitlab-jetbrains-plugin)
   2. [Docs](https://docs.gitlab.com/editor_extensions/jetbrains_ide/)
   3. [Backlog](https://gitlab.com/groups/gitlab-org/-/issues/?label_name%5B%5D=Editor%20Extensions%3A%3AJetBrains)
   4. Slack Channel: [#f_jetbrains_plugin](https://gitlab.enterprise.slack.com/archives/C02UY9XKABH)
2. **GitLab Extension for Visual Studio**
   1. [Repo](https://gitlab.com/gitlab-org/editor-extensions/gitlab-visual-studio-extension)
   2. [Docs](https://docs.gitlab.com/editor_extensions/visual_studio/)
   3. [Backlog](https://gitlab.com/groups/gitlab-org/-/issues/?label_name%5B%5D=Editor%20Extensions%3A%3AVisual%20Studio)
   4. Slack Channel: [#f_visual_studio_extension](https://gitlab.enterprise.slack.com/archives/C0581SE363C)
3. **GitLab Extension for Eclipse**
   1. [Repo](https://gitlab.com/gitlab-org/editor-extensions/gitlab-eclipse-plugin)
   2. [Docs](https://docs.gitlab.com/editor_extensions/eclipse/)
   3. [Backlog](https://gitlab.com/groups/gitlab-org/-/issues/?label_name%5B%5D=Editor%20Extensions%3A%3AEclipse)
   4. Slack Channel: [#f_eclipse_plugin](https://gitlab.enterprise.slack.com/archives/C07MKHCFGHG)
4. **GitLab Extension for Neovim**
   1. [Repo](https://gitlab.com/gitlab-org/editor-extensions/gitlab.vim)
   2. [Docs](https://docs.gitlab.com/editor_extensions/neovim/)
   3. [Backlog](https://gitlab.com/groups/gitlab-org/-/issues/?label_name%5B%5D=Editor%20Extensions%3A%3ANeovim)
   4. Slack Channel: [#f_neovim_plugin](https://gitlab.enterprise.slack.com/archives/C05BF7L6PEX)

### As well as co-own with the Editor Extensions: VS Code group

1. **GitLab Language Server**
   1. [Repo](https://gitlab.com/gitlab-org/editor-extensions/gitlab-lsp)
   2. [Backlog](https://gitlab.com/groups/gitlab-org/-/issues/?label_name%5B%5D=Editor%20Extensions%3A%3ALanguage%20Server)
   3. Slack Channel: [#f_language_server](https://gitlab.enterprise.slack.com/archives/C05B1PFHRPU)

---

## 🏗️ How we work

Something about how we take this as an iterative approach

### Issues' state

We use the issue `Status` field to indicate state, following the [Product Development Flow](/handbook/product-development/how-we-work/product-development-flow/)

{{% details summary="Expand for more details"%}}
. To keep things simple, we focus on the main states below and optionally use others when appropriate.

- **New →** Not yet prioritized or refined.

- **Planning breakdown →** Needs team attention soon (within ~1–2 months); gather scope, risks/deps, acceptance criteria.

- **Ready for development →** Immediate priority; clear scope; should be picked up next and ideally completed within ~2 weeks.

- **In dev →** Assigned DRI(s), milestone set, work in progress.

- **In review →** Implementation complete; MR opened and under review/verification.

- **Blocked →** Cannot proceed due to a dependency or external constraint; comment the blocker and next check-in date.

- **Closed →** Done (or closed as duplicate/won't fix) with outcome noted.

**Note:** We chose `Planning breakdown` & `Ready for development` as these statues exist on both Issues and Tasks, letting us build one unified set of boards and embedded tables with a single status filter easily.

{{% /details %}}

### Issues Boards

- [By assignee](https://gitlab.com/groups/gitlab-org/-/boards/9154815?label_name[]=group%3A%3Aeditor%20extensions)
- [By Status](https://gitlab.com/groups/gitlab-org/-/boards/9651444?label_name%5B%5D=group%3A%3Aeditor%20extensions)

### Issues' refinement

- **Purpose:** Keep our backlog focused and up-to-date
  - We re-prioritize and adapt to the changing requirements
  - Create clarity about what customer support issues we need to implement
  - Give everyone a chance to surface and champion issues (new/urgent bugs, tech improvements or debt)
- **Format:** 3 stage process described in the "Flow" section below
- **Cadence:** Every 2 weeks

{{% details summary="Expand for more details"%}}

#### Rolling Backlog Issue

This [rolling issue](https://gitlab.com/gitlab-org/editor-extensions/meta/-/issues/248) is the output of this refinement process, it serves as a visible, prioritized, and team-reviewed top-of-backlog list for every scope we own.

**Note:** We also take into account most thumbed up issues to make sure we also capture community feedback.

---

#### How to Participate (for team members)

To contribute or push a issue forward:

- Add one of these labels:
  - [`group::editor extensions`](https://gitlab.com/gitlab-org/editor-extensions/meta/-/issues?label_name%5B%5D=group%3A%3Aeditor%20extensions)
  - [`Category:Editor Extensions`](https://gitlab.com/gitlab-org/editor-extensions/meta/-/issues?label=Category%3AEditor%20Extensions)
- Set the status to one of (see [Issues' state](#issues-state)):
  - `Planning breakdown`
  - `Ready for development`
- Comment as needed
  - Comment in the relevant issue itself or in the rolling backlog issue if your comment is more relevant there, for example more about order of issues than about a particular issue.
  - Tag EM + PM in your comment
  - Link to [references](https://docs.gitlab.com/user/markdown/#gitlab-specific-references) to specific GitLab resources to improve discoverability.
  - For example, comment why this issue is not longer needed, should not be prioritize now, is blocked by other work, is urgent or time-sensitive, is missing info, etc.

---

#### How to Participate (for non-team members)

If you want to bring an issue to the attention of the team, please create an issue, if no issue exist yet, then reach out on [#g_editor-extensions](https://gitlab.enterprise.slack.com/archives/C058YCHP17C)

---

#### Flow

1. **EM + PM async pre-pass**: Review the backlog, slack pings, re-order, de-duplicate, link and move issues as needed to prepare the initial draft update of the [Rolling Backlog Issue](#rolling-backlog-issue)

2. **Team async review (timebox ~30 min)**: Review the [Rolling Backlog Issue](#rolling-backlog-issue), include any issues you want to push forward, and validate the current priorities if they make sense, and comment as needed
   - EM will create a ticket to trigger this review and assign all engineers, please unassign yourself when you finish review
   - Feel free to move issues directly, just please comment your reasoning and tag EM + PM
   - Please bring your own tech improvement issue you want to include
   - Don't spend time deep investigating any issue at this point, just high level overview of the priorities is enough
3. **EM + PM Sync call:**  Read team comments, confirm ranking, make trade-offs, and pick target deliverables for the next two weeks. (and once every month use this output to create a milestone planning issue that can be subject to change with the next refinement)
   - Record and use zoom transcript so team can have transparency on the reasoning and arguments behind changing an issue priority or order, also consider adding those reasons directly in the issue when appropriate.

{{% /details %}}

### Planning

Following the issue refinement and getting our priorities in order, below is our planning process

{{% details summary="Expand for more details"%}}

#### Milestone Planning Issues

We use [Milestone Planning Issues](https://gitlab.com/gitlab-org/editor-extensions/meta/-/issues/?sort=created_date&state=all&label_name%5B%5D=Planning%20Issue)
to define our goals for the current/upcoming milestone.
The PM and EM are responsible for aligning on the goals.
The planning issues are [created automatically](https://gitlab.com/gitlab-org/editor-extensions/meta/-/tree/main#issue-creation-process) every month.

---

#### Estimates

We use three weights to give a rough estimate of the issue's complexity. The weight is made out of two parts:

- `1` - day or two of effort
- `2` - week of effort
- `3` - week and a half of effort

**Notes:**

1. Everything with a base weight above `3` should be a spike that will result in one or more issues with estimated weight.
2. These are estimates for someone familiar with the codebase/system, you can add extra weight `1` or `2` to the base weight if you are new to the team/codebase/system.

---

#### Flexibility & assigning deliverables

While the monthly milestone issue shape our product priority every month including both [Deliverable](https://gitlab.com/groups/gitlab-org/-/issues/?label_name%5B%5D=Deliverable) & [Stretch](https://gitlab.com/groups/gitlab-org/-/issues/?label_name%5B%5D=Stretch) requirements, due to the very dynamic environment of AI engineering, the quickly changing requirements, and the focus on quality and resolving user issues ASAP, we need to plan on shorter periods to be able to adopt as needed and re-focus our attention quickly.

For those reasons we assign [Deliverable](https://gitlab.com/groups/gitlab-org/-/issues/?label_name%5B%5D=Deliverable) to the issues we prioritize and expect to ship every 2 weeks:

- At the start of the milestone, following the [issue refinement process](#issues-refinement) then creating the [milestone planning issue](#milestone-planning-issues)
- Mid-milestone following the second [issue refinement process](#issues-refinement)

{{% /details %}}

### Difference between Milestone Planning Issue & Rolling Backlog Issue

- [Rolling backlog issue](#rolling-backlog-issue): a list of all prioritized issues, providing visibility into the top of our backlog, which can span several months of work.
- [Milestone planning issue](#milestone-planning-issues): a subset from the rolling backlog backlog, the issues we prioritized from the backlog to implement in the current milestone as [deliverable or stretch](#flexibility--assigning-deliverables)

### Team sync meetings

We have a sync meeting once per week. This is collaborative meeting between this team and the [Editor Extensions: VS Code](/handbook/engineering/ai/editor-extensions-vscode/) team

- Recordings are uploaded to the [Editor Extensions Category](https://www.youtube.com/playlist?list=PL05JrBw4t0KoC0pFfuNOAQjKxe4_ypFKc) playlist on GitLab Unfiltered.
- The timing of the call alternate every week between APAC/AMER & EMEA/AMER so everyone in both team in different timezones can join sync conveniently at least every other call, and everyone can contribute async as well every week
- [Weekly Sync Meeting Agenda](https://docs.google.com/document/d/1UJg-Prf5qGjiGImvaYl5HNjMcJddoeE4u33Ri6SxQ6g), agenda is open, everyone in the team is invited to bring relevant topics to align on

### Weekly async updates

Team members post weekly async updates on the in progress issues using the [Dev Check-in (editor-extensions)](https://gitlab.com/groups/gitlab-org/editor-extensions/-/comment_templates) comment template

### Issues' labels

| Label | Description |
|---|---|
| [`Editor Extensions::JetBrains`](https://gitlab.com/groups/gitlab-org/-/issues/?label_name%5B%5D=Editor%20Extensions%3A%3AJetBrains) | JetBrains IDE plugin features, and maintenance. |
| [`Editor Extensions::Visual Studio`](https://gitlab.com/groups/gitlab-org/-/issues/?label_name%5B%5D=Editor%20Extensions%3A%3AVisual%20Studio) | Visual Studio IDE plugin features, and maintenance. |
| [`Editor Extensions::Neovim`](https://gitlab.com/groups/gitlab-org/-/issues/?label_name%5B%5D=Editor%20Extensions%3A%3ANeovim) | Neovim IDE plugin features, and maintenance. |
| [`Editor Extensions::Eclipse`](https://gitlab.com/groups/gitlab-org/-/issues/?label_name%5B%5D=Editor%20Extensions%3A%3AEclipse) | Eclipse  IDE plugin features, and maintenance. |
| [`Editor Extensions::Language Server`](https://gitlab.com/groups/gitlab-org/-/issues/?label_name%5B%5D=Editor%20Extensions%3A%3ALanguage%20Server) | Shared LSP features, maintenance, and IDE-parity efforts. |
| [`Editor Extensions::All`](https://gitlab.com/groups/gitlab-org/-/issues/?label_name%5B%5D=Editor%20Extensions%3A%3AAll) | Cross-cutting items impacting multiple editor extensions. |
| [`Deliverable`](https://gitlab.com/groups/gitlab-org/-/issues/?label_name%5B%5D=Deliverable) | Committed items for the milestone / must-ship work. |

### Bug Hunt Challenge 🐞

- **Purpose:** Improve product stability, quality and reliability through proactive testing
  - Focus on finding and fixing issues before users do
  - Surface usability issues and UX inconsistencies early
  - Knowledge sharing about edge cases and real-world use

{{% details summary="Expand for more details"%}}

#### Who’s Involved

- Small rotating groups (2–3 people per session)
- Participants are listed in bug hunt issue created every by milestone by EM.
- Should include at least one engineer from an **Editor Extensions** group, and can also include engineers from related groups such as [Duo Chat](http://localhost:1313/handbook/engineering/ai/duo-chat/) or [Agent Foundations](http://localhost:1313/handbook/engineering/ai/agent-foundations/), as well as PMs and UX designers depending on the theme.

#### Cadence

- **Weekly** (2-hour working session)
- Runs until the end of milestone **18.6 (GA)**, after which we’ll evaluate its effectiveness and determine whether it is still needed or adjust the cadence.

#### Preparation

- One **session lead** each week (rotating)
  - Prepares test **scenarios** and ensures local setups are ready, if needed.
    - Optional: use one shared AI-use cases sheet to track and expand the list of user journeys and aspects we want to cover over time and pick untested subset every session
  - Defines the **theme** for that week (suggestion: Mix & match one of each of the columns below)

    | Functionality Focus | Quality Aspect | UX |
    |----------------------|----------------|----------------|
    | Chat (stack overflow on steroids) | Speed & latency | Ease of prompt |
    | Complex user flows (multi-step tasks) | Reliability with bulks of data | Follow up prompts to tweak output |
    | Code rewriting and refactoring | Reliability across sessions | Showing reasoning, progress & steps |
    | Bulk operations (multi-file, batch) | Consistency of output  for repeated prompts & also across sessions | Able to correct and interpolate despite spelling mistakes in prompt |
    | Bootstrapping from scratch | Distributed context | Recovery after interruption |
    | Git-related operations | Edge-case handling | Error recovery, clear fallback & user guidance |
    | Code generation (docs, tests, linting rules, pipelines |  |  |

  - Decides if a [competitive analysis](#competitive-analysis-optional) is relevant.

**Notes:**

- If this exercise proves useful, we can also extend it to include different setups as self-hosted, gitlab version compatibility, ...
- Consider how **different clients** play into each theme — for example:
  - Focusing only on one IDE (e.g., JetBrains) for a given session
  - Having each participant use a different IDE or environment (e.g., VS Code, Visual Studio, JetBrains, Web IDE, ...t)

#### During the Session

1. Review the week’s theme and target scenarios
2. Reproduce user flows, intentionally push limits "try to break it"
3. Capture observations and potential improvements
4. Discuss findings briefly at the end (10-15 minutes) & document them

#### Findings & Next Steps

- List all **bugs & improvements**
  - In the bug hunt issues summary section
  - Create issues and link them if needed
- Fill out a **short survey** (5 min.) to evaluate:
  - Usefulness of the exercise
  - Clarity of scenarios and effectiveness of the preparations
  - Suggestions for next round

#### Competitive Analysis (Optional)

Each rotation, participants may also explore **similar features in other tools** to compare usability, performance, or robustness.
Findings can be added to a shared **Competitive Insights** section in the scenario sheet or summarized in a single recurring issue.

- Should be decided by the session lead 1 week before the session at least.
- Make sure to verify we can use those tools from legal perspective, and if yes, if we can use them on our code or demo repos.
- Share with the session participants:
  - What tool to use and how to set up
  - Ask to use the tool during the full week before the session to get a proper sense of its features and how it compares

#### Output

- List of reported or improvements issues (bugs, UX improvements, suggested features, ...)

{{% /details %}}

---

## Useful Links

- **Planning**
  - <a href="https://gitlab.com/groups/gitlab-org/-/boards/9154815?label_name[]=group%3A%3Aeditor%20extensions" target="_blank">Issues Board By Assignee</a>
  - <a href="https://gitlab.com/groups/gitlab-org/-/boards/9651444?label_name%5B%5D=group%3A%3Aeditor%20extensions" target="_blank">Issues Board By Status</a>
  - <a href="https://gitlab.com/gitlab-org/editor-extensions/meta/-/issues/?sort=created_date&state=all&label_name%5B%5D=Planning%20Issue" target="_blank">Milestones Planning Issues</a>
- **Dashboard & Monitoring**
  - <a href="https://10az.online.tableau.com/#/site/gitlab/views/PDCodeSuggestions/IDEMetrics" target="_blank">Tableau code suggestions IDE metrics</a>
  - <a href="https://session-error-rates-dashboard-87d159.gitlab.io/" target="_blank">Agent Platform Session Error Rates</a>
  - <a href="https://dashboards.gitlab.net/dashboards/f/editor-extensions/?orgId=1" target="_blank">Grafana Dashboard</a>
  - <a href="https://10az.online.tableau.com/#/site/gitlab/views/DRAFTCentralizedGMAUDashboard/MetricReporting/48493d6c-cd11-45b9-bdc5-bf5242e0de0b/EditorExtensionsMAU?:iid=2" target="_blank">Tableau MAU</a>

- **Miscellaneous**
  - <a href="https://docs.google.com/document/d/1UJg-Prf5qGjiGImvaYl5HNjMcJddoeE4u33Ri6SxQ6g" target="_blank">Weekly Sync Meeting Agenda</a>
  - <a href="https://www.youtube.com/playlist?list=PL05JrBw4t0KoC0pFfuNOAQjKxe4_ypFKc" target="_blank">Editor Extensions playlist</a> on the GitLab Unfiltered YouTube channel
