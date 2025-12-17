---
title: "Production Incident Review Process"
description: "Learn from production incidents to systematically identify and implement shift-left improvements"
---

## Overview

**Purpose**: Learn from production incidents caused by code changes to systematically identify and implement "shift-left" improvements that prevent similar issues from reaching customers.

**Scope**: S1/S2 incidents (prioritized), including S3/S4 as capacity allows. Focus on incidents that blocked customers or company operations.

**Cadence**: Twice per month (rotation every 2 weeks)

**Investigation Project**: [gitlab-org/quality/dx-incident-investigations](https://gitlab.com/gitlab-org/quality/dx-incident-investigations)

## Process Flow

### 1. Incident Selection (Start of 2-week cycle)

**Responsibility**: Rotating DX team 

**Selection criteria**:
- Use Incident.io's [code-related incidents filter](https://app.incident.io/gitlab/incidents?custom_field%5B01JYHCYERJPP3XFR1Y89XZYHQM%5D%5Bone_of%5D=01JYHCREENWE7FWJZ8WN9V249N)
- Prioritize S1/S2, include S3/S4 if time permits
- Pick 1-2 incidents with high learning potential (novel failure modes, significant customer impact, or patterns worth documenting)

### 2. Async Investigation (During 2-week cycle)

**Responsibility**: DRI from rotating team (team decides internally how to assign)

**Time budget**: 1-4 hours per incident. If investigation exceeds this significantly, escalate or narrow scope.

**Investigation location**: Create an issue in the [DX incident investigations project](https://gitlab.com/gitlab-org/quality/dx-incident-investigations) using the "Investigation" template.

**Investigation template**:

```markdown
## Links
- **Incident**: [link to Incident.io]
- **Root Cause MR**: [link]
- **Fix MR**: [link]
- **Corrective Action MRs**: [links to MRs that improve detection/prevention, if any]

## Defect Escape Analysis

### Why Did This Escape?

**Testing gaps**: What tests would have caught this?
- Unit tests? Integration? E2E? Load/performance? Security?

**Coverage analysis**: Was coverage measured? What was missing?

**Tooling gaps**: Could existing MR tooling have flagged this?
- Code coverage checks, complexity analysis, security scanners, etc.

**Process gaps**: Were there review/deployment process issues?
- Feature flag usage, canary deployment, monitoring

### Early Warning Signs

Were there signals we missed? 
- Logs, metrics, prior similar issues
- Could monitoring/alerting have caught this sooner?

## Shift-Left Opportunities

### Primary Prevention
What's the **minimum intervention** that could have prevented this?
- [ ] Specific test type (with example)
- [ ] Tooling improvement (with specific proposal)
- [ ] Process change (with specific proposal)
- [ ] Documentation/training need

### Secondary Prevention  
What could have reduced blast radius or detection time?
- Feature flag strategy
- Deployment improvements
- Monitoring enhancements

## Action Items
- [ ] Issue: [Specific, actionable improvement with link]
- [ ] Issue: [Another specific improvement]

## Knowledge Sharing
- Teams to notify: @mentions
- Relevant to: [product groups, stages, or wider audience]
```

### 3. Completion (End of 2-week cycle)

**Responsibility**: Same DRI

**Outputs**:
1. **Investigation issue** completed in DX project
2. **GitLab issues** created for actionable improvements  
3. **@mentions** to relevant teams and original MR authors

### 4. Knowledge Sharing (Ongoing)

**Async**:
- Post summary to DX Slack channel
- Mention relevant team DRIs in investigation issue
- Tag original MR authors for awareness

**Sync (optional)**:
- Consider presenting interesting findings at SaaS Availability Standup (coordinate with Paul Phillips)
- Explore integration with existing DX tech demo meetings for select high-impact reviews

## Rotation Schedule

**Current rotation (Dec 18 - Dec 31)**: Development Analytics

**Upcoming rotations**:
- Jan 1-14: Developer Tooling
- Jan 15-28: API
- Jan 29-Feb 11: Performance Enablement
- Feb 12-25: Test Governance
- Feb 26-Mar 11: Development Analytics (cycle repeats)

Teams manage internal DRI assignment according to their own processes.

## Success Metrics

**Process health**:
- Reviews completed per cycle (target: 1+ every 2 weeks)
- Action items created and shipped
- Time to complete investigation (tracking for process improvement)

**Impact** (aspirational, may not be measurable for all):
- Specific defect classes prevented by shipped improvements
- Reduction in similar incident patterns over time
- Lightweight error markers for new preventative checks (where feasible)

**Process effectiveness** (quarterly retrospective):
- Team feedback on value vs. effort
- Action item completion rate

## Future Expansion

**Near-term considerations** (not in initial scope):
- Expanding to more incidents as capacity allows
- Automating incident selection and preliminary analysis
- Creating tooling to help product teams self-serve these reviews
- Integration with defect escape rate (DER) tracking dashboards

**Long-term vision**: Shift from DX-led reviews to automated tooling that enables any development team to quickly understand "why this escaped" with minimal manual investigation.
