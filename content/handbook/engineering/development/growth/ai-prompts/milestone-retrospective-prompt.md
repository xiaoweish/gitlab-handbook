---
title: "Duo Automated Milestone Retrospective"
description: "Process for generating structured, concise milestone retrospectives directly from planning issues using Duo Agent."
---

Automated Milestone Retrospective
=================================

Manual retrospectives take 2-3 hours per milestone. Need to read through planning issues, comments,
identify blockers, and synthesize insights.

The Prompt
----------

```text
Scan the milestone planning issue and generate a short retrospective in 3 sections:

1. ✅ What Went Well
- List 3-4 positive highlights (e.g., shipped items, experiments completed, smooth collaboration)

2. ⚠️ What Slowed Us Down
- List 3-4 concrete frictions (e.g., cross-team dependencies, delayed reviews, rebase churn)

3. 🎯 Next Time
- Suggest 2-3 specific improvements tied to the frictions above. Avoid generic advice.

Keep it concise, milestone-specific, and ready to inject as a comment.
```

How to Use
----------

1. Open milestone planning issue
2. Paste prompt into GitLab Duo chat
3. Review generated retrospective
4. Post to issue or meeting notes

Impact
------

Improves future planning by identifying specific blockers like resource shifts and cross-team
dependencies with concrete solutions. Ensures consistent team learning with standardized
retrospectives that teams actually complete regularly.
