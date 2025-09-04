---
title: "Duo Automated Edge Case Discovery"
description: "Process for using Duo Agent to analyze issues and surface hidden edge cases, outliers, and bottlenecks for faster resolution."
---

Edge Case discovery
===================

Sometimes we discover implementation questions and edge cases only during development, causing:

- Mid-development blockers requiring PM/designer input
- Development delays while waiting for clarification
- Potential rework when requirements change after implementation begins

Potential solution
------------------

Even though that can probably not be prevented completely, Duo could probably help by analyzing the issue description in the epic context to proactively identify:

- Edge cases not covered in requirements
- Implementation questions to ask PM/design before coding
- Cross-feature dependencies that might be affected
- Missing acceptance criteria

Prompt
------

```text
Analyze this issue in the context of its epic and identify
- Implementation questions to ask PM/design before coding
- Edge cases not covered in requirements
- Cross-feature dependencies that might be affected
- Missing acceptance criteria

Output format:
## Critical Questions for PM/Design
[Questions that could block implementation]

## Edge Cases to Consider
[Scenarios not covered in requirements]

## Cross-Feature Dependencies
[Other features that might be affected]

## Missing acceptance criteria
[Technical questions about approach or constraints]

Focus on questions that would typically only surface during coding. Be concise and actionable.
```
