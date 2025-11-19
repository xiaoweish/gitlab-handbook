---
title: Test Quarantine - Quick Reference
description: What to do when you encounter a test failure or quarantine MR
---

## What is quarantine?

Quarantine temporarily removes flaky or broken tests from CI execution while preserving them for fixing. It's not about getting a green pipeline—it's about reducing noise so new failures aren't missed. Quarantine is always temporary: tests must be fixed, removed, or moved to a lower test level.

This process is part of [Phase 1 of the quarantine improvement initiative](https://gitlab.com/groups/gitlab-org/quality/-/epics/259).

## When should I quarantine a test?

### Quarantine when

- Bug in test code (`~"failure::broken-test"`), and a fix won't be ready for review within 24 hours
- Stale test (`~"failure::stale-test"`), and a fix won't be ready for review within 24 hours
- Test is blocking critical work and you've ruled out bugs as the cause

### Don't quarantine when

- Test failure is environment-related (`~"failure::test-environment"`), and neither the application code nor test code are the cause
- A merge request to fix the failure will be ready for review within 24 hours
- A flaky smoke test—instead, remove the `:smoke` tag to prevent it running with the `smoke` suite, but allow it to run elsewhere while investigating

NOTE:
The 24-hour threshold is a guideline. Use your judgment and ask in `#s_developer_experience` if unsure.

## Fast quarantine (3-day resolution)

Use fast quarantine when you need to quarantine immediately and can commit to resolving within 3 days.

**Steps**:

1. Use the [fast quarantine automation](https://gitlab.com/gitlab-org/quality/engineering-productivity/fast-quarantine) tool
1. Create or update the test failure issue in the [Test Failure Issues](https://gitlab.com/gitlab-org/quality/test-failure-issues) project
1. Add appropriate labels and feature category

**Within 3 days, you must**:

- Fix the test and dequarantine it, OR
- Remove the test if unfixable, OR
- Convert to a lower-level spec, OR
- Convert to long-term quarantine with an investigation plan

WARNING:
If no action is taken within 3 days, the test automatically enters long-term quarantine.

## Long-term quarantine (up to 3 months)

Use long-term quarantine when the root cause is unknown or investigation will take longer than 3 days.

**Steps**:

1. Ensure the test has valid `feature_category` metadata
1. Create a quarantine merge request:
    - Add `quarantine: '<issue-url>'` metadata to the test
    - Use the [Quarantine End-to-End Test](https://gitlab.com/gitlab-org/gitlab/-/blob/master/.gitlab/merge_request_templates/Quarantine%20End%20to%20End%20Test.md) template
    - Add labels: `~"Quality"`, `~"QA"`, `~"type::bug"`
    - Link to (but don't close) the failure issue
1. Ask in `#quality` for review and merge

**Maximum duration**: 3 months. After 3 months, tests are deleted via a manual process.

**Example quarantine metadata**:

```ruby
it 'is flaky', quarantine: {
  issue: 'https://gitlab.com/gitlab-org/quality/test-failure-issues/-/issues/12345',
  type: :flaky
}
```

Common quarantine types: :flaky, :bug, :stale, :broken, :waiting_on, :investigating, :test_environment, :dependency

For detailed quarantine metadata types and examples, see the detailed quarantine process.

## I was assigned a quarantine MR—what do I do?

When you're assigned an automated quarantine merge request:

1. **Review within 48 hours**
2. **Decide the best approach**:
    * **Fix immediately**: If the root cause is clear and fixable within 2 weeks
    * **Delete the test**: If it's low-value or redundant
    * **Convert to lower level**: If it can be tested more reliably at unit/integration level
    * **Quarantine**: If investigation will take longer than 2 weeks
3. **Take action within 2 weeks**:
    * Merge the MR (test enters quarantine), OR
    * Fix the test and close the MR, OR
    * Provide feedback on why it shouldn't be quarantined

**If no action is taken**:

* The MR is approved by the Pipeline DRI after 2 weeks
* The test enters long-term quarantine
* The 3-month deletion countdown begins

**Your responsibilities after merging**:

* Investigate the root cause
* Update the issue with progress weekly
* Resolve or remove within 3 months

See the detailed quarantine process for complete ownership responsibilities.

## Dequarantining a test

Before dequarantining:

* Verify the test passes consistently
* Ensure the root cause is identified and fixed
* Commit to monitoring for 1 week after dequarantine

**Steps**:

1. Create a merge request:
    * Remove the quarantine: 'issue-url' metadata
    * Use the [Quarantine End-to-End Test](https://gitlab.com/gitlab-org/gitlab/-/blob/master/.gitlab/merge_request_templates/Quarantine%20End%20to%20End%20Test.md) template
    * Add the `~dequarantine` label
    * Include evidence of verification
2. After merge, monitor for 1 week:
    * Watch `#master-broken` for failures
    * Check test failure issues
    * Re-quarantine immediately if it fails again
3. After 1 week of stable runs, close the quarantine issue

WARNING: If a test is quarantined 3+ times, it's a candidate for permanent removal. Discuss with `#g_test_governance`.

## Quarantine reporting

To maintain visibility and accountability:

* **Weekly summaries**: Sent to engineering teams with current quarantine status and encouragement to resolve tests
* **Monthly rollups**: Provided to senior management on test health metrics
* **Team dashboards**: Available to track your team's quarantined tests by feature category

These reports help ensure quarantine remains a temporary state, not a backlog.

## Need more information?

* **Detailed process**: [Test Quarantine - Detailed Process](test-governance/detailed-quarantine-process.md)
* **Process questions**: `#g_test_governance` - Test Governance team
* **General questions**: `#s_developer_experience` - Developer Experience team
* **Technical help**: `#development` - General development help
* **Urgent issues**: `#master-broken` - Immediate pipeline issues
* **Full context**: [Quarantine improvement initiative epic](https://gitlab.com/groups/gitlab-org/quality/-/epics/259)
