---
title: "AI Prompts"
description: "A library of useful prompts for Duo and other AI tools used by our team"
---

### Weekly Epic Summaries

Each week we have to generate a status report of what happened during the week across in cells infrastructure for tenant scale level reporting.  The following is an AI prompt that can be used to generate this status report

```markdown
Using this markdown template write a summary for cells infrastructure this week using the most recent epic updates in cells infrastructure. Include links.

2025-xx-xx Update for Grand Review
:issue-blocked: Help Needed / Blockers

None this week

:closed_book: To Be Closed

None this week

:star2: Highlights

None this week

```
### Issue Update

Each week we have to generate a status report for epics, this can be made more accurate by also updating child issues

```markdown
Can you provide a status update for this issue by looking at issue discussion and MR progress to give a very concise summary of last 7 days activity. Include links.
```

### Issue Readiness

```markdown
Evaluate this issue based on the following checklist and provide recommendations

### Core Requirements
- [ ] **Context**: Team/section identified with labels?
- [ ] **Problem**: Clear current vs desired state?
- [ ] **Action**: Next steps with checkboxes or clear options?
- [ ] **Links**: Parent epic/initiative referenced?
- [ ] **Specifics**: Exact component/table/index/config names provided where known?

### Discussion Issues Must Have
- [ ] **Questions**: Specific items needing input listed?
- [ ] **Stakeholders**: Tagged with reason for involvement?
- [ ] **Timeline**: Decision or action timeline indicated?

### Labels Present
- [ ] Category label (e.g., `Category:Cell`)
- [ ] Team/group label (e.g., `group::cells infrastructure`)
- [ ] Type label (e.g., `type::maintenance`)

### Communication
- [ ] Resources/documentation linked?

## Score
- **Ready**: 80%+ checked
- **Needs work**: 50-79% checked
- **Not ready**: <50% checked
```

### Issue Summary on close

```markdown
Provide a concise summary to put in issue description upon close, include reference to any threads where research, discussion or data was referenced, create a summary table where appropriate
```

### Manual Testing Plan Creation

This prompt helps create testing plans for merge requests. Usually requires refinement to specify the testing approach:

```markdown
Create a manual testing plan for this merge request so I can run it myself.
```

Example refinement for specific scenarios:

```markdown
Create a manual testing plan using grpcurl for the new protofiles that are added.
```

### Code Review and Explanation

During code reviews, use this prompt to understand changes:

```markdown
Why are the changes in file X needed? What are they doing?
```

Alternative prompt for more comprehensive analysis:

```markdown
explain what these changes are doing, why they are necessary, and what other possible alternatives to the current approach are.
```

### Documentation Updates

During merge requests, check if documentation needs updating:

```markdown
Should I update any documentation anywhere?
```