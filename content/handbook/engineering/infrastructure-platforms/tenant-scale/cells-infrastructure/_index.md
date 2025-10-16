---
title: Cells Infrastructure Team
description: "Information about the Cells Infrastructure Team"
---

## About

The Cells Infrastructure team is responsible for developing key services and
components of the [Cells](/handbook/engineering/architecture/design-documents/cells/)
architecture. The team also collaborates closely with other infrastructure and
development teams on their contributions to Cells.

## Documentation Navigation

This page provides an overview of the Cells Infrastructure team. For specific workflows and processes, see:

- **[Decision-Making & Transparency Guidelines](process.md)** - How we make decisions and maintain transparency
- **[AI Prompts](ai-prompts.md)** - Library of AI prompts for common team workflows

### Team Members

{{< team-by-departments departments="Cells Infrastructure SRE,Cells Infrastructure BE" >}}

### Contact

To get in touch with us, it's best to create an issue
[issue](https://gitlab.com/gitlab-com/gl-infra/tenant-scale/cells-infrastructure/team/-/issues?sort=label_priority_desc&state=opened&first_page_size=50)

For general questions around protocells, feel free to use the Slack channel
(internal): [#f_protocells](https://gitlab.enterprise.slack.com/archives/C0609EXHX6F)

To contact the team use the Slack channel (internal):
[#g_cells_infrastructure](https://gitlab.enterprise.slack.com/archives/C07URAK4J59)

## How We Work

### Project Management

[Follows Tenant Scale project management guidance](../operating-system/project-management.md)with one exception: **uses issue status instead of workflow labels**

#### DRI & Supporting contributors

The [DRI](/handbook/people-group/directly-responsible-individuals/) of an epic
will be responsible for
[making decisions](/handbook/leadership/making-decisions/#making-decisions)
regarding technical direction of a project. Making a decision will involve
creating proposals and gathering feedback from peers and the Engineering
Manager. It also involves reaching out and collaborating with stakeholders
external to the team when applicable.

For detailed guidance on decision-making authority and transparency practices, see our [Decision-Making & Transparency Guidelines](process.md).

The DRI is also responsible for project management, which means keeping the epic
up to date with relevant issues, removing issues that are no longer relevant,
and writing weekly updates the automatically generated comment in the epic.

#### Issue Tracking

The Cells Infrastructure team adheres to these core principles:

1. **Assign only actively in-progress issues**. Issues that aren't being worked
   on should remain unassigned.
1. **Apply mandatory labels**. Every issue must include:
   - `group::cells infrastructure`
   - `devops::tenant scale`
   - `Category:Cell`
1. **Add service-specific labels as needed**. If an issue pertains to a
   particular service (e.g., the Topology Service), tag it accordingly—e.g.,
   `Service::Topology Service`.

The Cells Infrastructure team works across multiple GitLab projects such as
`gitlab-org/gitlab`, `gitlab-org/cells/http-router`,
`gitlab-org/cells/topology-service`, and
`gitlab-com/gl-infra/gitlab-dedicated/instrumentor`. By default, you should open
issues that will be owned by the team under the
[Cells Infrastructure Team Issue Tracker](https://gitlab.com/gitlab-com/gl-infra/tenant-scale/cells-infrastructure/team/-/issues)
and apply the `group::cells infrastructure` label. Move issues for the Cells
Infrastructure team from other projects to the team issue tracker when
appropriate.

For issues tracked in the team's issue tracker or other `gitlab-com/gl-infra`
projects, we use GitLab's built-in issue status feature to track an issue's
workflow status. Ensure that all issues that are in progress, ready, or need
triage have the relevant status applied. We use a
[workflow issue board](https://gitlab.com/gitlab-com/gl-infra/tenant-scale/cells-infrastructure/team/-/boards/9605325)
to track the workflow status of active issues.

Sometimes we'll need to track issues contained in the `gitlab-org` top-level
group. For these issues, we also use GitLab's built-in issue status feature. We
track these issues using a
[workflow issue board for gitlab-org](https://gitlab.com/groups/gitlab-org/-/boards/9762600).
If you need to make an issue in `gitlab-org` please mention @daveyleach by using
/cc @daveyleach.

#### Issue Descriptions

All issues need to include a description of the work, any identified
`action items` or `exit criteria`. When decisions are made regarding
implementation details that change the initial description, update the
description (and issue title if necessary) so that it always accurately reflects
what the issue is implementing or achieving. The issue should also be evaluated
by a peer as "Ready for development" to ensure enough context has been provided.
We also have a duo agent called *Cells-project-issue-creator* which can be used
when creating issues in
[cells infrastructure](https://gitlab.com/gitlab-com/gl-infra/tenant-scale/cells-infrastructure/team).

For help with issue creation and evaluation, see our [AI Prompts](ai-prompts.md) including the Issue Readiness and Issue Summary prompts.

#### Issue Status Reference

| Status | Description | When to Use |
|--------|-------------|-------------|
| **New** | Initial state for newly created issues | When first creating an issue |
| **Ready for development** | Issue is ready to be worked on | When all planning is complete issue has been reviewed by a peer and work can begin |
| **In dev** | Active development is in progress | When a developer is actively working on the issue or MR related to the issue |
| **In review** | Issues merge requests are under review | When all active MRs relating to the issue are awaiting peer review |
| **Blocked** | Work cannot proceed due to dependencies | When external dependencies or other issues prevent progress |
| **Complete** | Work is finished and verified | When the issue is fully implemented, tested, and meets exit criteria |
| **Won't do** | Issue is being closed without completion | When the issue is no longer applicable or deprioritized |
| **Duplicate** | Issue is a duplicate of another issue | When the issue is a duplicate of another issue |

### Development Workflow

As owners of the issues assigned to them, engineers are expected to keep the
status of their issues up to date. When an engineer starts working an issue,
they mark it with the "In Dev" status as the starting point and continue
updating the issue throughout development. As we're also required to update
epics for the grand review weekly on a Wednesday the owners of the issue are
also expected to provide any relevant updates to the issue they're working on if
they're not also the DRI of the epic it belongs to. You can use the duo prompt
for [Issue Update](ai-prompts.md)

The process primarily follows this diagram:

```mermaid
graph LR

  classDef statusNew fill:#6c757d,color:#fff;
  classDef statusReady fill:#adb5bd,color:#000;
  classDef statusActive fill:#428BCA,color:#fff;
  classDef statusComplete fill:#5cb85c,color:#fff;
  classDef statusWontDo fill:#d9534f,color:#fff;
  classDef statusBlocked fill:#d9534f,color:#fff;

  A(New):::statusNew
  B(Ready for development):::statusReady
  C(In dev):::statusActive
  D(In review):::statusActive
  E(Complete):::statusComplete
  F(Won't do):::statusWontDo
  G(Blocked):::statusBlocked

  A -- Ready to start --> B
  B -- Development starts --> C
  C -- Create MR/s --> D
  D -- Merged & verified --> E
  E --> H[Issue Closed]
  C -- Cannot proceed --> G
  B -- Cannot proceed --> G
  G -- Unblocked --> C
  A -- Not needed --> F
  F --> I[Issue Closed]
```

#### Code Reviews

Code reviews follow the standard guidelines outlined in this
[acceptance checklist](https://docs.gitlab.com/development/code_review/#acceptance-checklist)

#### Maintainers

To become a maintainer of a cells infrastructure owned project use the
maintainer template in
[cells infrastructure](https://gitlab.com/gitlab-com/gl-infra/tenant-scale/cells-infrastructure/team)

### Team Meetings

Each week the Cells Infrastructure meets for one hour on Tuesdays - alternating
between APAC/EMEA and AMER friendly time zones. The intent of this meeting is
to:

- Demos
- Review any technical decisions, blockers, etc. as a team to get feedback.
- Share information that the team should know
- Team discussions (process, roadmaps/upcoming work, company items, etc.)

For generating weekly status reports and epic summaries for these meetings, see the [AI Prompts](ai-prompts.md) for Weekly Epic Summaries.

### Geekbot/Status Updates

We use an integration with Slack, Geekbot, to provide updates on work in
progress. Each Monday and Thursday, Geekbot will ask team members for an update
and post via Slack.

### Manager Responsibilities

Each week the EM will review the issue boards. The intent of the review is to:

- Ensure that issues have the appropriate status set.
- Check on the status of in progress, blocked, and in review issues.
- Ensure that there are refined issues ready to be worked on. Refined issues are
  weighted, have sufficient context in the description, and have the **Ready for
  development** status indicating that it is ready to be worked on.
- Check that issues are aligned to our roadmap and status updates on relevant
  epics.

## Resources

- Slack (internal):
  [#g_cells_infrastructure](https://gitlab.enterprise.slack.com/archives/C07URAK4J59),
  [#g_cells_infrastructure_standup](https://gitlab.enterprise.slack.com/archives/C07UWPM2Y0P)
- [Cells Infrastructure Team Issue Tracker](https://gitlab.com/gitlab-com/gl-infra/tenant-scale/cells-infrastructure/team/-/issues)
- [Team Member Assigned Issues Board](https://gitlab.com/groups/gitlab-com/-/boards/8981056)
- [Issue Board gl-infra](https://gitlab.com/groups/gitlab-com/gl-infra/-/boards/9026689)
- [Issue Board gitlab-org](https://gitlab.com/groups/gitlab-org/-/boards/7739216)

## Related Documentation

### Team Process & Guidelines

- **[Decision-Making & Transparency Guidelines](process.md)** - Guide on how we make decisions, escalation paths, and documentation principles
- **[AI Prompts](ai-prompts.md)** - Collection of AI prompts for issue management, code reviews, testing, and status reporting

### External Resources

- [Tenant Scale project management guidance](../operating-system/project-management.md)
- [GitLab DRI Handbook](/handbook/people-group/directly-responsible-individuals/)
- [GitLab Decision Making Guidelines](/handbook/leadership/making-decisions/#making-decisions)
- [Code Review Acceptance Checklist](https://docs.gitlab.com/development/code_review/#acceptance-checklist)
