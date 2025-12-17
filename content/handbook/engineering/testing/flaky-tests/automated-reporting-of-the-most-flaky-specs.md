---
title: "Automated Reporting of Top Flaky Test Files"
---

## Overview

GitLab automatically identifies and reports the most impactful flaky test files that block CI/CD pipelines. The [ci-alerts automation](https://gitlab.com/gitlab-org/quality/analytics/ci-alerts) creates issues for test files causing repeated pipeline failures, which are then triaged and assigned to Engineering Managers for resolution.

**View all top flaky test file issues:** [automation:top-flaky-test-file label](https://gitlab.com/gitlab-org/quality/test-failure-issues/-/issues/?label_name%5B%5D=automation%3Atop-flaky-test-file)

## How It Works

The ci-alerts system analyzes test failure data from ClickHouse to identify test files with the highest impact on pipeline stability. It classifies test files into three categories:

1. **Flaky**: Failures spread over 3+ days, still actively failing (≤3 days since last failure)
2. **Master-broken**: High-volume incidents (≥30 in 12h with 40%+ concentration OR 60+ absolute)
3. **Unclear**: Don't meet classification criteria

For detailed information about the classification algorithm and configuration, see the [ci-alerts flaky tests reporting documentation](https://gitlab.com/gitlab-org/quality/analytics/ci-alerts/-/blob/main/doc/flaky_tests_reporting.md).

## Triage Process

Issues created by the automation are triaged by the Development Analytics team and dispatched to the responsible Engineering Managers. The complete triage workflow is documented in the [ci-alerts TRIAGE.md](https://gitlab.com/gitlab-org/quality/analytics/ci-alerts/-/blob/main/TRIAGE.md).

**Key steps:**

1. Initial triage to verify genuine flakiness
2. Dispatch to responsible product group with EM mention
3. 14-day follow-up with quarantine option if no action taken

## For Engineering Managers

If you've been assigned a top flaky test file issue:

1. **Review the issue description** - Contains impact metrics, Grafana dashboard link, and recommended actions
2. **Assess the situation** - Use the Grafana dashboard to understand failure patterns
3. **Take action within 14 days:**
   - Fix the root cause, or
   - Merge the provided quarantine MR to unblock pipelines while investigating, or
   - Request more time if actively working on a fix

For guidance on quarantining tests, see the [quarantine handbook guide](/handbook/engineering/testing/pipeline-triage/#quarantining-tests).

## What About the Test Health Issues?

You may have noticed older flaky test issues with `flakiness::*` labels (e.g., `flakiness::1`, `flakiness::2`). These are from a previous reporting system that **runs in parallel** with the top flaky test file automation.

**Key differences:**

| Old System (`flakiness::*` labels) | New System (`automation:top-flaky-test-file`) |
|---|---|
| Only shows failures on master branch | Includes both MRs and master |
| Only shows tests that failed then succeeded in the same job (via retry) | Shows tests that actually blocked pipelines |
| Doesn't impact pipeline stability | Directly measures pipeline blocking impact |

**The old system has significant shortcomings** - it misses the tests that actually block engineers from shipping features and fixes.

**Recommendation:** Prioritize issues with the `automation:top-flaky-test-file` label, as these represent tests actively blocking engineers from shipping features and fixes.

The two systems will eventually be merged into a unified reporting mechanism.

## Technical Details

For developers and automation maintainers:

- **Source code:** [gitlab-org/quality/analytics/ci-alerts](https://gitlab.com/gitlab-org/quality/analytics/ci-alerts)
- **Classification algorithm:** [doc/flaky_tests_reporting.md](https://gitlab.com/gitlab-org/quality/analytics/ci-alerts/-/blob/main/doc/flaky_tests_reporting.md)
- **Triage workflow:** [TRIAGE.md](https://gitlab.com/gitlab-org/quality/analytics/ci-alerts/-/blob/main/TRIAGE.md)
- **Schedule:** Runs weekly on Sundays at 10:00 UTC

## Getting Help

For questions or support:

- **Slack:** [#g_development_analytics](https://gitlab.enterprise.slack.com/archives/C064M4D2V37)
- **Issues:** [ci-alerts issue tracker](https://gitlab.com/gitlab-org/quality/analytics/ci-alerts/-/issues)

---

## Legacy: Automated Reporting of the Most Flaky Specs

The following section documents the older spec-level (not file-level) flaky test reporting system, which is still operational but being phased out in favor of the file-level approach documented above.

### Overview

This system identifies, tracks, and reports most flaky specs for [gitlab-org/gitlab](https://gitlab.com/gitlab-org/gitlab) & [gitlab-org/gitlab-foss](https://gitlab.com/gitlab-org/gitlab-foss) projects. The system runs weekly to detect the most problematic flaky specs and creates issues for investigation by development teams.

### Schedule

- **Frequency**: Weekly on Sundays at 10:00 UTC
- **Pipeline Schedule**: [`create-update-issues-for-top-flaky-tests` (internal)](https://gitlab.com/gitlab-org/quality/analytics/ci-alerts/-/pipeline_schedules)

### Process Overview

#### 1. Update Most Flaky Specs Job (`update-most-flaky-specs`)

This job maintains existing flaky spec issues by:

- Searching for open issues with the `automation:top-flaky-spec` label in [gitlab-org/quality/test-failure-issues (internal)](https://gitlab.com/gitlab-org/quality/test-failure-issues) project
- Querying Snowflake for new failures since each issue was created
- Adding comments with details about new failures to existing issues

#### 2. Report Most Flaky Specs Job (`report-most-flaky-specs`)

This job identifies new flaky specs by:

- Querying Snowflake for RSpec specs failure data for:
  - `gitlab-org/gitlab`
  - `gitlab-org/gitlab-foss`
- Filtering out failures related to:
  - Master broken incidents
  - Valid failures
- Identifying the **top 10 most flaky specs** based on pipeline impact
- Creating issues only for specs that don't already have existing issues

> **Note**: The filtering logic is not 100% accurate due to the difficulty of reliably identifying all master broken incidents related failures and valid failures. Manual review is required as described below in [Manual Follow-Up Steps](#manual-follow-up-steps).

### Issue Creation Details

Each automatically created issue includes:

**Labels**:

- `automation:top-flaky-spec`
- `automation:bot-authored`
- `backlog::prospective`
- `type::maintenance`

**Content**:

- Comprehensive description with test-specific details
- List of failures for up to 10 tests within a spec from the past week
- Debugging guidance and data collection instructions
- Validation steps for confirming when flakiness is fixed

### Manual Follow-Up Steps

After issues are automatically created:

1. **Review**: A development analytics engineer reviews all generated issues
2. **Validation**: Confirms that issues highlight actual flaky specs (not false positives)
3. **Tracking**: Adds `flaky-test-reviewed` label to mark the issue as reviewed
4. **Assignment**: Assigns validated issues to the appropriate stage groups for investigation and resolution

### Triage using GitLab Duo Agent

The `ci-alerts` project now includes a [duo chat template (internal)](https://gitlab.com/gitlab-org/quality/analytics/ci-alerts/-/blob/main/templates/flaky-test-triage-report-template.md) to triage and generate a structured report for flaky specs. Follow the steps below to triage an issue created for a flaky specs using duo:

[Video (internal)](https://drive.google.com/file/d/1YQtxCrZNlPXnyxzlZoJTDkc0IbPT0qd0/view?usp=sharing)

#### Locally in Code editor

Open the [`ci-alerts`](https://gitlab.com/gitlab-org/quality/analytics/ci-alerts) project locally and ask duo agentic chat the following questions

1. _**"Triage this flaky test issue <issue_url> using `flaky-test-triage-report-template.md`"**_ to generate the report.
2. If satisfied with the report details, prompt duo agent "Post as a comment" to post the report as a comment on the issue.

#### On browser

Open the [duo chat template](https://gitlab.com/gitlab-org/quality/analytics/ci-alerts/-/blob/main/templates/flaky-test-triage-report-template.md) on the browser, select the required duo agentic chat model (claude/chatgpt) and ask the same questions as above.

### Links

- [Reviewed open issues for the most flaky specs (internal)](https://gitlab.com/gitlab-org/quality/test-failure-issues/-/issues?sort=created_date&state=opened&label_name%5B%5D=automation%3Atop-flaky-spec&label_name%5B%5D=flaky-test-reviewed)
- [All open issues for the most flaky specs (internal)](https://gitlab.com/gitlab-org/quality/test-failure-issues/-/issues?sort=created_date&state=opened&label_name%5B%5D=automation%3Atop-flaky-spec)

### Legacy Links (Used to report failures per test, not per spec)

- [Reviewed open issues for the most flaky tests (internal)](https://gitlab.com/gitlab-org/quality/test-failure-issues/-/issues?sort=created_date&state=opened&label_name%5B%5D=automation%3Atop-flaky-test&label_name%5B%5D=flaky-test-reviewed)
- [All open issues for the most flaky tests (internal)](https://gitlab.com/gitlab-org/quality/test-failure-issues/-/issues?sort=created_date&state=opened&label_name%5B%5D=automation%3Atop-flaky-test)

### Data Source

All test failure data is sourced from **Snowflake** queries that analyze historical pipeline failures and identify patterns indicating flaky behavior.

---

_This process is maintained by the Development Analytics team. For questions or issues with the automation, please contact the team in #g_development_analytics or create an issue in [ci-alerts (internal)](https://gitlab.com/gitlab-org/quality/analytics/ci-alerts) project._
