# Team Decision-Making & Transparency Guidelines

Following GitLab's [transparency value](https://handbook.gitlab.com/handbook/values/#transparency), this guide defines how we make decisions and keep everyone informed.

## Decision Authority Framework

The DRI (Directly Responsible Individual) for an epic has primary decision-making authority within their scope. Use this matrix to determine when to escalate:

| Authority Level | Who Decides | When to Use |
|----------------|-------------|-------------|
| **No Escalation, No FYI** | DRI or assigned engineer | Easily reversible decisions within epic scope |
| **FYI Only** | DRI (notify team after) | Easily reversible decisions with learning value for the team |
| **Team Escalation** | DRI after team discussion | Not easily reversible and/or impacts beyond the epic |
| **Management Escalation** | Engineering Manager after team input | Strategic impact or unresolvable conflicts |

### Examples by Authority Level

**No Escalation, No FYI:**
- Technical implementation details within epic
- Issue triaging and prioritization
- Process improvements within epic
- Resource allocation for committed epic

**FYI Only:**
- Technical decisions that create breaking changes

**Team Escalation:**
- Epic scope or timeline changes
- Cross-epic dependencies
- Decisions with questions or uncertainty

**Management Escalation:**
- Strategic direction changes
- Resource allocation conflicts affecting other epics
- Timeline conflicts between epics that can't be resolved by DRI
- Cross-team blockers
- Escalations from other teams

## Documentation Principles

### 1. Say Why, Not Just What

Document the reasoning behind every decision. Include:
- What problem we're solving
- What alternatives we considered
- Why we chose this approach
- How it affects other teams
- How we'll measure success

**In practice**: Document decisions in GitLab issues with clear titles, proper labels, and links to related work.

### 2. Document Synchronous Decisions

Discussions happen in meetings, but decisions must be written down:
- Meeting summary and recording link
- Action items with owners
- The rationale (why we decided)

**In practice**: Create or update a GitLab issue after any meeting where decisions are made.

### 3. Keep Information Accessible

All decisions are searchable in GitLab. No barriers, no gatekeeping.

**In practice**:
- Use consistent labels and clear titles
- Link related issues and dependencies
- Update the [handbook](https://handbook.gitlab.com) when decisions establish new practices or architectural decisions

## Staying Informed (Pull Model)

You're empowered to seek out information rather than waiting to be told everything.

**How to stay informed**:
- Subscribe to labels for epics relevant to your work
- Search GitLab issues to find decisions and context
- Engage proactively when you have expertise or concerns

**When to engage across epics**:
- You have expertise that could help avoid problems
- You see potential integration issues
- A decision might impact your work
- You have questions about timeline or rationale

**How to engage**:
1. Comment on issues or contact the epic DRI
2. Raise concerns in team syncs if they affect timelines
3. Escalate to Management or Senior Tenant Scale staff for strategic issues

