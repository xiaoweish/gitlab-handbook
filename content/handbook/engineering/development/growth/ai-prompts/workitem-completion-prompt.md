---
title: "Duo Automated Issue Completion Tracker"
description: "Process for using Duo Agent to track progress of issues and epics by analyzing linked merge requests, highlighting completed criteria, in-progress items, and current blockers."
---

Issue / Epic Completion Tracker
===============================

For bigger issues where multiple MRs are needed to implement the scope it might sometimes be hard to:

- Track the progress across MRs against the acceptance criteria of the issue
- Get a quick status overview without manually checking each MR
- Identify current blockers across MRs

Solution
--------

Duo could be could identify which acceptance criteria of an issue are currently fulfilled, based on the linked MRs. It could also give info about current blockers of the linked ongoing MRs.
A similar prompt could also be used on epics to get a snapshot of how far all issues in the epic are and whether there are blockers.

Prompt
------

Analyze this issue and its linked MRs to provide a completion status report.
Output format:

```text
## Completion Status
✅ [Completed acceptance criteria]
🚧 [In progress acceptance criteria with MR links]
❌ [Not started acceptance criteria]

## Current Blockers
[Blockers from linked MRs that need attention]

## Next Steps
[What needs to happen to move forward]
```
