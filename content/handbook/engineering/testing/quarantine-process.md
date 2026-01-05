---
title: Test Quarantine Process
description: How to quarantine and dequarantine tests at GitLab
---

The test quarantine process helps maintain pipeline stability by temporarily removing flaky or broken tests from CI execution while preserving them to be fixed at a later date. Quarantine is intended to be a temporary state, with the test either fixed or removed from the test suite.

**Quarantine is always temporary**: Tests must be fixed, removed, or moved to a lower test level within 3 months.

## Quick navigation

| I need to... | Go to section |
|--------------|---------------|
| ⏸️ Quarantine a failing test | [How to quarantine](#how-to-quarantine) |
| ✅ Dequarantine a fixed test | [How to dequarantine](#how-to-dequarantine) |
| 🎯 Review a quarantine MR I was assigned | [Assigned a quarantine MR](#assigned-a-quarantine-merge-request) |
| 📊 Understand ownership & timelines | [Ownership and timelines](#ownership-and-timelines) |
| 🔍 Learn how tests are detected | [Automated systems](#automated-systems) |
| 📖 Reference metadata types | [Quarantine metadata reference](#quarantine-metadata-reference) |

---

## Prerequisites

Before a test can be quarantined, it must have a relevant issue:

**Automatic creation:**
- Test failure issues are created automatically when a test fails on a scheduled pipeline
- The pipeline job retries failed tests
- If the test fails again, a test failure issue is either updated (if it exists) or created
- If environment issues are found on an end-to-end test pipeline, a test environment issue is raised instead

**Manual creation:**
You can also create a test failure issue manually in the [Test Failure Issues](https://gitlab.com/gitlab-org/quality/test-failure-issues/-/issues/new) project.

**Issue requirements:**
- The correct `group::*` label (e.g., `group::code_review`) - For failure issues created due to a failing pipeline test, these labels are applied automatically by the labeler
- A link to the failing pipeline or job
- The stack trace and failure pattern
- The `~"failure::flaky-test"` label

---

## How to quarantine

Choose the right quarantine type based on urgency and your ability to fix the test.

NOTE:
The quarantine classification process is part of Phase 1 and uses ClickHouse data to identify truly flaky tests, reducing false-positive quarantines.

### Fast quarantine

**Use when:**
- Test is blocking critical work (deployments, important MRs)
- Root cause is known or easily identifiable
- You can commit to a 3-day turnaround

**Process:**

1. Use the [fast-quarantine automation tool](https://gitlab.com/gitlab-org/quality/engineering-productivity/fast-quarantine)
2. Ensure test has a failure issue in [Test Failure Issues](https://gitlab.com/gitlab-org/quality/test-failure-issues/)
3. The tool creates the quarantine MR automatically

**Within 3 days**, you must do one of:
- ✅ Fix and dequarantine
- 🗑️ Remove the test
- ⬇️ Convert to lower level spec
- ⏸️ Convert to long-term quarantine with investigation plan

⚠️ **If no action within 3 days**: Test automatically converts to long-term quarantine.

### Long-term quarantine

**Use when:**
- Root cause is unknown and requires investigation
- You don't have immediate bandwidth
- Investigation is expected to take longer than 3 days

**Process:**

1. Ensure the test has valid `feature_category` metadata:
```ruby
   RSpec.describe 'Feature', feature_category: :code_review do
```

2. Create a quarantine MR that adds quarantine metadata to the test:
```ruby
   it 'does something', quarantine: {
     issue: 'https://gitlab.com/gitlab-org/quality/test-failure-issues/-/issues/12345',
     type: :flaky
   } do
```

3. Add `~"quarantine"` label to the MR

4. Link the MR to the test failure issue

5. Assign to the appropriate owner (based on feature_category)

**Timeline:** 3 months maximum, then automatic deletion (requires Pipeline DRI approval).

---

## How to dequarantine

### Before you dequarantine

Ensure:
- ✅ Test passes consistently (100+ local runs recommended)
- ✅ Root cause is identified and fixed
- ✅ Fix is deployed to relevant environments
- ✅ You can monitor for 1 week after dequarantine
- ✅ You'll re-quarantine immediately if it fails again

### Steps to dequarantine

**1. Verify the fix locally**

Run the test multiple times without failure:
```bash
# Example: Run 100 times
for i in {1..100}; do bundle exec rspec spec/features/your_spec.rb || break; done
```

**2. Create a merge request**
- Remove the `quarantine:` metadata from the test
- Link to the original quarantine issue
- Include verification evidence (screenshots, CI runs, local test results)
- Example MR title: "Dequarantine: Fix flaky test in code review workflow"

**3. Monitor for 1 week after merge**
- Watch [`#master-broken`](https://gitlab.slack.com/archives/C02PF508L) for failures
- Check [Test Failure Issues](https://gitlab.com/gitlab-org/quality/test-failure-issues/-/issues) for new reports
- Set a calendar reminder to check daily
- Be prepared to re-quarantine immediately if needed

**4. After 1 week of stable runs**
- Close the quarantine issue
- Document the root cause and fix in a final comment
- Add `~"quarantine::resolved"` label

### If the test fails again

**Immediate action required:**

1. Re-quarantine immediately using [fast quarantine](#fast-quarantine)
2. Update the original issue with new failure information
3. Reassess whether the test should be:
    - Moved to a lower test level (integration → unit)
    - Removed entirely
    - Subject to deeper investigation with fresh eyes

⚠️ **Tests quarantined 3+ times**: Strong candidates for permanent removal. Discuss in [`#g_test_governance`](https://gitlab.slack.com/archives/C07U9PVAY4N).

---

## Assigned a quarantine merge request

Quarantine merge requests are created automatically by our [automated flaky test detection system](#automated-systems). These MRs are assigned to the appropriate DRI (Engineering Manager or code owner) based on the test's `feature_category` metadata.

The DRI should review the merge request and decide whether to:
- Merge it (test enters long-term quarantine)
- Fix the test immediately
- Delete the test as low-value
- Move it down a level on the test pyramid (for example, from an end-to-end spec to a frontend spec)

### Timeline: 2 weeks to take action

### What to do

**1. Review within 48 hours**
- Understand why the test is failing
- Check the linked test failure issue
- Review failure patterns in the [Flaky Tests dashboard](https://dashboards.devex.gitlab.net/d/ddjwrqc/flaky-tests-overview)

**2. Decide the best approach**:

| Option | When to choose | What happens |
|--------|----------------|--------------|
| ✅ **Fix immediately** | Root cause is clear, fixable within 2 weeks | Close the MR, fix the test |
| 🗑️ **Delete the test** | Low-value, redundant, or repeatedly unfixable | Close the MR, delete the test |
| ⬇️ **Convert to lower level** | Can be tested more reliably at unit/integration | Close the MR, rewrite as lower-level test |
| ⏸️ **Quarantine** | Investigation takes longer than 2 weeks | Merge the MR, test enters quarantine |

**3. Take action within 2 weeks**:
- Merge the MR (test enters long-term quarantine), OR
- Fix the test and close the MR, OR
- Provide feedback on why it shouldn't be quarantined

### If no action is taken

- Pipeline DRI approves the MR after 2 weeks
- Test enters long-term quarantine
- **3-month deletion countdown begins**
- You receive weekly reminders
- Test is automatically deleted after 3 months (requires Pipeline DRI approval)

### Your responsibilities after merging

1. **Acknowledge within 48 hours** - Comment on the issue confirming you've seen it
2. **Investigate the root cause** - Spend time understanding why the test fails
3. **Update the issue weekly** - Even if it's "still investigating"
4. **Resolve within 3 months** - Fix, remove, or convert to lower-level test
5. **Respond to deletion warnings** - You get 1 week notice before deletion

---

## Ownership and timelines

### Who owns a quarantined test

**Ownership is determined by `feature_category` metadata.**

Each feature category maps to a specific engineering group. If the test has `feature_category: :code_review`, the Code Review group owns it.

To find the owner:
1. Check the test's `feature_category` metadata
2. Look up the group in [product categories](/handbook/product/categories/)
3. Find the Engineering Manager for that group

### Timeline expectations

| Phase | Duration | What happens | Your action |
|-------|----------|--------------|-------------|
| **Fast quarantine** | 3 days | Test needs immediate action | Fix, remove, or convert to long-term |
| **Long-term quarantine** | Up to 3 months | Investigation and resolution period | Investigate weekly, provide updates |
| **Month 3 warning** | 1 week | Deletion MR created | Final chance to resolve or justify extension |
| **Automatic deletion** | After 3 months | Test permanently removed | Pipeline DRI approves deletion MR |

### Notifications you'll receive

Throughout the quarantine lifecycle:

- **Weekly reminders** - While test is in quarantine, encouraging progress
- **1 week before deletion** - Final warning with link to deletion MR
- **At deletion** - Confirmation that test has been removed

### Your responsibilities

When your test is quarantined:

1. **Acknowledge within 48 hours** - Comment on the issue
2. **Investigate the root cause** - Don't just quarantine and forget
3. **Provide a timeline for resolution** - Even if it's "investigating"
4. **Update the issue with progress weekly** - Show it's not abandoned
5. **Resolve or remove within 3 months** - This is a hard deadline

### What happens if you don't act

- Test is automatically deleted after 3 months (requires Pipeline DRI approval)
- Your team's test health metrics are impacted
- Repeated issues may require Test Governance intervention
- The test's coverage is lost unless it's rewritten

---

## Automated systems

### How tests are identified for quarantine

Tests enter quarantine through two primary methods:

**1. Automated flaky test detection**

Our [ci-alerts system](flaky-tests/_index.md#automated-reporting-of-top-flaky-test-files) analyzes test execution data to identify the most impactful flaky tests:

- Test failures are pushed to ClickHouse from CI jobs
- Weekly analysis identifies top flaky test files
- Quarantine MRs are created automatically
- MRs are assigned to Engineering Managers based on `feature_category`

**Data visualizations:**
- [Flaky Tests Overview dashboard](https://dashboards.devex.gitlab.net/d/ddjwrqc/flaky-tests-overview) - Overall metrics
- [Single Test File Failure Overview](https://dashboards.devex.gitlab.net/d/63bbf393-7426-403b-a4ec-1ej4280efb6b/single-test-file-failure-overview) - Per-file details

**2. Manual identification during pipeline triage**

Pipeline DRIs or team members identify repeated failures:

- Test fails in scheduled pipelines or master branch
- Failure issue created in [Test Failure Issues](https://gitlab.com/gitlab-org/quality/test-failure-issues/) project
- Pipeline DRI decides to quarantine based on [triage guidelines](pipeline-triage.md)
- Manual quarantine MR is created

### Test failure tracking systems

GitLab uses two complementary systems:

**System 1: Test Failure Issues**
- **Data source:** GitLab issues
- **How it works:** Parses RSpec JSON reports from CI, creates/updates failure issues
- **Manages:** Labels (flakiness, group/category)
- **Closes:** After 30 days of inactivity (automated)
- **Code:** https://gitlab.com/gitlab-org/ruby/gems/gitlab_quality-test_tooling

**System 2: Top Flaky Tests (ClickHouse)**
- **Data source:** ClickHouse test execution metrics
- **How it works:** RSpec formatter pushes failures to ClickHouse, ci-alerts analyzes data
- **Powers:** [Automated Flaky Test Reporting](flaky-tests/_index.md#automated-reporting-of-top-flaky-test-files)
- **Creates:** [Top flaky test issues](https://gitlab.com/gitlab-org/quality/test-failure-issues/-/issues?label_name%5B%5D=automation%3Atop-flaky-test-file) assigned to EMs
- **Code:** https://gitlab.com/gitlab-org/quality/analytics/ci-alerts

For more details, see [Flaky Tests: Automated Reporting](flaky-tests/_index.md#automated-reporting-of-top-flaky-test-files).

### Automated cleanup process

**Three-month deletion timeline:**

- **Months 1-2: Active quarantine**
    - Teams investigate and resolve
    - Weekly progress updates encouraged
    - Issue stays open and labeled

- **Month 3: Final warning**
    - One week advance notification sent
    - Deletion MR created and assigned
    - Last opportunity to resolve or justify extension

- **After 3 months: Deletion**
    - Test permanently removed (requires Pipeline DRI approval)
    - Quarantine issue closed with deletion note
    - Team notified of removal

**The deletion MR:**
- Assigned to relevant Engineering Manager or code owners
- Tagged with mentions for visibility
- **Requires manual approval by Pipeline DRI** (semi-automatic, not fully automatic)
- Provides final opportunity to resolve or justify extension

### Quarantine reporting

To maintain visibility and accountability:

- **Weekly summaries** - Sent to engineering teams with current quarantine status
- **Monthly rollups** - Provided to senior leadership on test health metrics
- **Team dashboards** - Track your team's quarantined tests by feature category

These reports help ensure quarantine remains a temporary state, not a permanent backlog.

---

## Quarantine metadata reference

### Metadata types

When you quarantine a test, specify the reason using a `type:` in the metadata:

| Type | When to use | Example scenario |
|------|-------------|------------------|
| `:flaky` | Test fails intermittently | Passes locally, fails in CI randomly |
| `:bug` | Failing due to application bug | Feature is broken, test correctly detects it |
| `:stale` | Outdated due to feature change | UI changed, test needs updating |
| `:broken` | Failing due to test code/framework | Test framework updated, test broken |
| `:waiting_on` | Blocked by another issue/MR | Needs prerequisite change to pass |
| `:investigating` | Flaky but blocking work | Not sure why it fails, needs quarantine now |
| `:test_environment` | Test environment issues | Infrastructure problem, won't fix in 24h |
| `:dependency` | External dependency failure | Third-party service outage |

NOTE:
Be sure to attach an `issue` to the quarantine metadata. This issue is used for tracking the average age of quarantined tests.

### Metadata examples

**Basic flaky test:**
```ruby
it 'handles user input', quarantine: {
  issue: 'https://gitlab.com/gitlab-org/quality/test-failure-issues/-/issues/12345',
  type: :flaky
} do
  # test code
end
```

**Bug in application:**
```ruby
it 'processes webhook correctly', quarantine: {
  issue: 'https://gitlab.com/gitlab-org/quality/test-failure-issues/-/issues/12345',
  type: :bug
} do
  # test code
end
```

**Waiting on another MR:**
```ruby
context 'when new API is available', quarantine: {
  issue: 'https://gitlab.com/gitlab-org/gitlab/-/merge_requests/12345',
  type: :waiting_on
} do
  # tests that depend on MR
end
```

**Multiple tests in a context:**
```ruby
context 'repository operations', quarantine: {
  issue: 'https://gitlab.com/gitlab-org/quality/test-failure-issues/-/issues/12345',
  type: :flaky
} do
  it 'clones repository' do
    # test code
  end

  it 'pushes changes' do
    # test code
  end
end
```

### Applying quarantine to nested contexts

**Apply quarantine to the outermost block that has relevant tags:**

✅ **Good:**
```ruby
RSpec.describe 'Plan', :smoke, quarantine: {
  issue: 'https://gitlab.com/gitlab-org/quality/test-failure-issues/-/issues/12345',
  type: :flaky
} do
  describe 'Feature' do
    before(:context) do
      # This before(:context) block is only executed in smoke quarantine jobs
    end
  end
end
```

❌ **Bad:**
```ruby
RSpec.describe 'Plan', :smoke do
  describe 'Feature', quarantine: {
    issue: 'https://gitlab.com/gitlab-org/quality/test-failure-issues/-/issues/12345',
    type: :flaky
  } do
    before(:context) do
      # This before(:context) block could be mistakenly executed in
      # quarantine jobs that don't have the smoke tag
    end
  end
end
```

**Why this matters:** Quarantine metadata placement affects which setup/teardown blocks run in quarantine jobs.

---

## Special cases

### Environment-specific failures

For staging or production environment problems:

- Tests may be marked `~"failure::investigating"` instead of quarantine
- Infrastructure team involvement required
- Different SLA expectations apply
- Post in [`#infrastructure-lounge`](https://gitlab.slack.com/archives/CB3LSMEJV) if environment-related

### Backport scenarios

Support for fast quarantine in backports is planned for future phases.

Currently, to quarantine in a backport:

1. Use standard long-term quarantine process
2. Coordinate with Release Managers in [`#releases`](https://gitlab.slack.com/archives/C0XM5UU6B)
3. Document backport context in the quarantine issue
4. Consider if the test should be quarantined in master too

### Security releases

For security release pipelines:

1. Work with Release Managers immediately
2. Consider temporary quarantine if blocking release
3. Fix takes priority over investigation
4. Document in [`#releases`](https://gitlab.slack.com/archives/C0XM5UU6B) and security channels

### Non-E2E tests

The quarantine process primarily applies to E2E tests, but principles apply to other test types:

- RSpec unit/integration tests use same metadata
- Frontend tests may have different quarantine mechanisms
- Check with the relevant testing team in [`#development`](https://gitlab.slack.com/archives/C02PF508L)

---

## Tools and resources

### Tools

**Fast quarantine automation:**
- Repository: https://gitlab.com/gitlab-org/quality/engineering-productivity/fast-quarantine
- Use for: Immediate quarantine when test is blocking work

**Test failure issue tracker:**
- Project: https://gitlab.com/gitlab-org/quality/test-failure-issues/
- Purpose: Centralized tracking of all test failures

### Dashboards

**Flaky test metrics:**
- [Flaky Tests Overview](https://dashboards.devex.gitlab.net/d/ddjwrqc/flaky-tests-overview) - Overall metrics
- [Single Test File Failure Overview](https://dashboards.devex.gitlab.net/d/63bbf393-7426-403b-a4ec-1ej4280efb6b/single-test-file-failure-overview) - Per-file analysis
- [Test Suite Overview](https://dashboards.devex.gitlab.net/d/b0d9a2c8-57ca-4b20-bece-b938d0b552ce/test-suite-overview) - Suite health

### Related handbook pages

- [Pipeline Triage](pipeline-triage.md) - How to triage test failures
- [Flaky Tests](flaky-tests/_index.md) - Understanding and handling flaky tests
- [On-Call Rotation](oncall-rotation.md) - Pipeline DRI responsibilities

### Related documentation

- [Unhealthy Tests (docs.gitlab.com)](https://docs.gitlab.com/ee/development/testing_guide/unhealthy_tests.html) - For contributors
- [Debugging E2E Tests](https://docs.gitlab.com/development/testing_guide/end_to_end/debugging_end_to_end_test_failures/) - Troubleshooting guide

---

## Glossary

**Test Failure Issue**
: An issue raised when a test fails in a pipeline, tracked in the [Test Failure Issues project](https://gitlab.com/gitlab-org/quality/test-failure-issues/). Can be manually created or automatically generated.

**Quarantine merge request**
: An MR that adds quarantine metadata to a test so it's ignored in test pipeline executions. Includes the failure type and links to the Test Failure Issue.

**Flaky test**
: An unreliable test that occasionally fails but passes if you retry it enough times. See [Flaky Tests handbook page](flaky-tests/_index.md).

**Feature category**
: Metadata that maps tests to specific engineering groups for ownership. Example: `feature_category: :code_review`

**Pipeline DRI**
: Directly Responsible Individual for pipeline triage on a rotating schedule. See [On-Call Rotation](oncall-rotation.md).

**Fast quarantine**
: Immediate quarantine with 3-day resolution commitment, used when blocking critical work.

**Long-term quarantine**
: Quarantine for extended investigation, maximum 3 months before automatic deletion.

**Dequarantine**
: Process of removing a test from quarantine after fixing the underlying issue.

**Top flaky test**
: A test identified by automated analysis as having high failure rate and impact, automatically assigned to Engineering Managers.

---

## Get help

### Process questions

**Test Governance team:**
- Slack: [`#g_test_governance`](https://gitlab.slack.com/archives/C07U9PVAY4N)
- Handbook: [Test Governance Group](../infrastructure-platforms/developer-experience/test-governance)

**Developer Experience team:**
- Slack: [`#s_developer_experience`](https://gitlab.slack.com/archives/C3JJET4Q6)
- Handbook: [Developer Experience Stage](../infrastructure-platforms/developer-experience)

### Technical help

**General development:**
- Slack: [`#development`](https://gitlab.slack.com/archives/C02PF508L)

**Urgent pipeline issues:**
- Slack: [`#master-broken`](https://gitlab.slack.com/archives/C02PF508L)

**Infrastructure issues:**
- Slack: [`#infrastructure-lounge`](https://gitlab.slack.com/archives/CB3LSMEJV)

### Determining ownership of a test

1. Check the test's `feature_category` metadata
2. Look up the owning group in [product categories](/handbook/product/categories/)
3. Ask in the relevant team channel
4. Escalate to [`#g_test_governance`](https://gitlab.slack.com/archives/C07U9PVAY4N) if unclear

---

**Related epic:** [Quarantine improvement initiative](https://gitlab.com/groups/gitlab-org/quality/-/epics/259)
