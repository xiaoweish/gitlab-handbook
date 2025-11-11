---
stage: none
group: Engineering Productivity
info: "See the Technical Writers assigned to Development Guidelines: https://handbook.gitlab.com/handbook/product/ux/technical-writing/#assignments-to-development-guidelines"
description: "Complete guide to quarantining and dequarantining flaky tests in GitLab."
---

# Test quarantine process

The quarantine process helps maintain pipeline stability by temporarily removing flaky or broken tests
from CI execution while preserving them for future fixing. Quarantine is intended to be a temporary state,
with the test either fixed or removed from the test suite.

## Prerequisites

Before you quarantine a test, you must have a test failure issue.

Test failure issues are created automatically when a test fails on a scheduled pipeline.
You can also create a test failure issue manually in the
[Test Failure Issues](https://gitlab.com/gitlab-org/quality/test-failure-issues/-/issues/new) project.

The issue must include:

- The correct `group::*` label (for example, `group::code_review`). For failure issues created due to
  a failing pipeline test, these labels are applied automatically by the labeller.
- A link to the failing pipeline or job.
- The stack trace and failure pattern.
- The `~"failure::flaky-test"` label.

The initial status of the issue is `Created`.

A Flaky Test Detection System checks Clickhouse and CI Alerts, and labels the test as status `Is Flaky?`
and assigns a flakiness level. The test is also reported to the Flaky Tests Overview Dashboard.

If the test is at Flaky level 1 or 2, the Labeller updates the status to `Flaky`.

At this point, a long-term quarantine merge request is created and assigned to an appropriate DRI
(Engineering Manager or code owner). The merge request can be merged so the test enters long-term quarantine,
or the test can be fixed, deleted, or moved down a level on the test pyramid (for example, from an
end-to-end spec to a frontend spec).

## Quarantine types

### Fast quarantine

Use fast quarantine when:

- A test failure is blocking critical development work and needs immediate quarantine.
- The root cause is known or easily identifiable.
- You can commit to providing an update within three days.

To use fast quarantine:

1. Follow the [fast quarantine automation](https://gitlab.com/gitlab-org/quality/engineering-productivity/fast-quarantine) process.
1. Create or update the test failure issue.
1. Add the correct labels and feature category.

Within three days, you must do one of the following:

- Fix the test and dequarantine it.
- Remove the test if it's unfixable.
- Convert the test to a lower level spec.
- Convert to long-term quarantine with an investigation plan.

WARNING:
If you don't take action within three days, the test enters long-term quarantine.

### Long-term quarantine

Use long-term quarantine when:

- The root cause is unknown and requires extensive investigation.
- You don't have immediate bandwidth available for this specific test.
- Investigation is expected to take longer than three days.

To use long-term quarantine:

1. Ensure the test has valid `feature_category` metadata.
1. Create a quarantine merge request with `quarantine: '<issue-url>'` metadata.
1. Add the `~"quarantine"` label to the merge request.
1. Link the merge request to the test failure issue.

The maximum duration for long-term quarantine is three months (three milestones or releases).
The owner or Engineering Manager is alerted by the Quarantine Notification System that the test
is to be deleted. The Quarantine Cleanup System then creates the deletion merge request.

In the future, a Self Healing Test System will attempt to fix quarantined tests.

#### Quarantine metadata types

When you quarantine a test, use one of the following quarantine types. If the reason for quarantine
is not listed, consider contributing to this list.

| Quarantine type | Description |
|-----------------|-------------|
| `:flaky` | This test fails intermittently. |
| `:bug` | This test is failing due to a bug in the application. |
| `:stale` | This test is outdated due to a feature change in the application and must be updated to fit the new changes. |
| `:broken` | This test is failing because of a change to the test code or framework. |
| `:waiting_on` | This test is quarantined temporarily due to an issue or merge request that is a prerequisite for this test to pass. |
| `:investigating` | This test is a `:flaky` test but it might be blocking other merge requests and should be quarantined while it's under investigation. |
| `:test_environment` | This test is failing due to problems with the test environment and will not be fixed within 24 hours. |
| `:dependency` | This test is failing due to an external dependency the test is reliant on, but is outside of GitLab's control. |

NOTE:
Be sure to attach an `issue` to the quarantine metadata. This issue is used for tracking the average age
of quarantined tests.

##### Examples

```ruby
it 'is flaky', quarantine: { issue: 'https://gitlab.com/gitlab-org/gitlab/issues/12345', type: :flaky }

it 'is due to a bug', quarantine: {
  issue: 'https://gitlab.com/gitlab-org/gitlab/issues/12345',
  type: :bug
}

context 'when these tests rely on another MR', quarantine: {
  type: :waiting_on,
  issue: 'https://gitlab.com/gitlab-org/gitlab/merge_requests/12345'
}
```

##### Nested contexts

You should apply the quarantine tag to the outermost `describe` or `context` block that has tags
relevant to the test being quarantined.

```ruby
# Good
RSpec.describe 'Plan', :smoke, quarantine: { issue: 'https://gitlab.com/gitlab-org/gitlab/issues/12345', type: :flaky } do
  describe 'Feature' do
    before(:context) do
      # This before(:context) block is only executed in smoke quarantine jobs
    end
  end
end

# Bad
RSpec.describe 'Plan', :smoke do
  describe 'Feature', quarantine: { issue: 'https://gitlab.com/gitlab-org/gitlab/issues/12345', type: :flaky } do
    before(:context) do
      # This before(:context) block could be mistakenly executed in quarantine jobs that don't have the smoke tag
    end
  end
end
```

## Quarantine lifecycle

### Timeline expectations

| Phase | Duration | Action required |
|-------|----------|-----------------|
| Fast quarantine | 3 days | Fix, remove, or convert to long-term |
| Long-term quarantine | 3 months maximum | Investigation and resolution |
| Deletion warning | 1 week | Final opportunity to resolve |
| Automatic deletion | After 3 months | Test permanently removed |

### Automated quarantine merge requests

The process creates automated quarantine merge requests for consistently failing flaky tests.

When you're assigned a quarantine merge request:

1. Review it within 48 hours.
1. Merge it or provide feedback within one week.
1. Create a follow-up issue for investigation or fix.
1. Update the issue with a timeline for resolution.

If you don't take action:

- The merge request is merged automatically after one week.
- The test enters long-term quarantine.
- The three-month deletion timeline begins.

## Dequarantine a test

### Prerequisites

Before you dequarantine a test, ensure that one of the following is true:

- The test passes consistently (more than 100 local runs), and the root cause is identified and fixed.
- The test is removed or replaced with better coverage.

You must also have a plan to monitor the test for one week after dequarantine, and commit to
re-quarantine immediately if failures occur.

### Dequarantine the test

To dequarantine a test:

1. Verify the fix locally by running the test multiple times without failure.
1. Create a merge request:
    1. Remove the `quarantine: 'issue-url'` metadata from the test.
    1. Add the `~"dequarantine"` label to the merge request.
    1. Link to the original quarantine issue.
    1. Include evidence of your verification.
1. After the merge request is merged, monitor the test for one week:
    1. Watch `#master-broken` for failures.
    1. Check test failure issues for new reports.
    1. Be prepared to re-quarantine immediately if needed.
1. After one week of stable runs, close the quarantine issue:
    1. Document the root cause and fix.
    1. Add the `~"quarantine::resolved"` label.

### If the test fails again

If a dequarantined test fails again:

1. Re-quarantine immediately using fast quarantine.
1. Update the original issue with new failure information.
1. Reassess whether the test should be:
    - Moved to a lower test level.
    - Removed entirely.
    - Subject to deeper investigation.

If a test is quarantined three or more times:

- The test is a candidate for permanent removal.
- Discuss with the Test Governance team in `#g_test_governance`.
- Consider alternative testing approaches.

## Ownership and accountability

### Who owns a quarantined test

Ownership is determined by `feature_category`. Each feature category maps to a specific engineering group,
which is responsible for all tests with their feature category.

### Ownership responsibilities

When your test is quarantined:

1. Acknowledge within 48 hours.
1. Investigate the root cause.
1. Provide a timeline for resolution.
1. Update the issue with progress weekly.
1. Resolve or remove within three months.

If you don't maintain ownership:

- The test is automatically deleted after three months.
- Your team's test health metrics might be impacted.
- Repeated issues might require Test Governance intervention.

## Automated cleanup process

### Three-month deletion timeline

- **Months 1-2**: Active quarantine period. Teams are expected to investigate and resolve.
  Weekly progress updates are encouraged.
- **Month 3**: Final warning period. One week advance notification is sent to test owners.
  A deletion merge request is created and assigned to the team. This is the last opportunity
  to resolve or justify an extension.
- **After 3 months**: Automatic deletion. The test is permanently removed from the codebase.
  The quarantine issue is closed with a deletion note. The team is notified of removal.

### Notification process

One week before deletion:

- Issue notification to active issue users.
- Comment on quarantine issue.
- Deletion merge request created for review.

The deletion merge request:

- Is assigned to the relevant Engineering Manager or code owners.
- Is tagged with mentions.
- Requires manual merge (not automatic).

## Special cases

### Environment-specific issues

For staging environment problems:

- Tests might be marked as `~"failure::investigating"` instead of quarantine.
- Infrastructure team involvement is required.
- Different SLA expectations apply.

## Tools and resources

### Fast quarantine tool

The [fast-quarantine](https://gitlab.com/gitlab-org/quality/engineering-productivity/fast-quarantine)
repository automates merge request creation for immediate quarantine.

## Get help

For process questions:

- `#g_test_governance` - Test Governance team
- `#quality-engineering` - General quality questions

For technical issues:

- `#development` - General development help
- `#master-broken` - Immediate pipeline issues

For ownership questions:

- Check the feature category mapping.
- Ask in relevant team channels.
- Escalate to `#g_test_governance`.

## Related topics

- [Feature categorization guide](../feature_categorization/index.md)
- [Test Failure Issues project](https://gitlab.com/gitlab-org/quality/test-failure-issues)
