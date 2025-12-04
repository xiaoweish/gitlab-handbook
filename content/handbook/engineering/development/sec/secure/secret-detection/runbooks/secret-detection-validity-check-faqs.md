---
title: "Secret Detection Validity Checks: General FAQs"
---

### When to use this runbook?

Use this runbook to understand Validity Checks feature, answer common questions, and troubleshoot
basic configuration issues. For detailed troubleshooting, see the
[troubleshooting guide](./validity-checks-troubleshooting.md).

### What is Validity Checks?

Validity Checks verifies token status by calling partner APIs (AWS, GCP, Postman etc.) and checking
GitLab token database. Status: **Active**, **Inactive**, or **Unknown**.

## Feature availability

| Offering | Tier | Status |
|----------|------|--------|
| GitLab.com | Ultimate | GA |
| GitLab Dedicated | Ultimate | GA |
| GitLab Self-Managed | Ultimate | GA |

## How it works

**GitLab tokens**: Checked immediately via database query during report ingestion.

**Partner tokens**: Verified asynchronously via Sidekiq worker with rate limiting.
Tokens show "Checking..." until verification completes (< 1 min typical).

## Enabling the feature

1. Navigate to **Secure > Security configuration > Secret detection**.
2. Toggle **Secret validity checks** to enabled.

## Status meanings

| Status | Meaning |
|--------|---------|
| Active | Token is valid |
| Inactive | Token revoked/expired |
| Unknown | Verification failed |

## Manual refresh

Click **Verify token status** button on vulnerability details page to refresh status on-demand.


## Token privacy

Token strings are sent to partner APIs for validation:

- AWS, GCP, Postman etc.: Tokens sent to partner endpoints
- GitLab: Tokens never leave GitLab (database only)

## Disabling the feature

**Project-level**: Maintainer+ can toggle in **Security configuration**.

## Where to find status

- Vulnerability details page: Under "Validity" badge
- Security dashboard: Filter by token status
- Vulnerability API: Included in response

## Common questions

**Q: Does it impact performance?**

A: No. Runs asynchronously. GitLab tokens: < 100ms. Partner tokens: 500ms–5s.

**Q: How often are tokens checked?**

A: Once per scan automatically. Manually on-demand via button.

**Q: Why is my token "Unknown"?**

A: Partner API down, rate limited, invalid token format, or unexpected response. See
[troubleshooting](./validity-checks-troubleshooting.md).

## Report issues

File issues in [#g_ast-secret-detection](https://gitlab.slack.com/archives/C03T9RP81G2) Slack
or [GitLab tracker](https://gitlab.com/gitlab-org/gitlab/-/issues?label_name=group%3A%3Asecret%20detection).

## Related documentation

- [User guide](https://docs.gitlab.com/ee/user/application_security/secret_detection/validity_checks.html)
- [Admin guide](https://docs.gitlab.com/ee/administration/credentials/validity_checks.html)
- [Monitoring guide](./validity-checks-monitoring.md)
- [Troubleshooting](./validity-checks-troubleshooting.md)
- [Architecture design](https://handbook.gitlab.com/handbook/engineering/architecture/design-documents/secret_detection_validity_checks/)