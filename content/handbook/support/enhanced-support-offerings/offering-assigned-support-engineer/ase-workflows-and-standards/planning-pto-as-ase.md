---
title: Planning PTO as ASE
description: Planning PTO for Assigned Support Engineers
---

## ASE PTO planning

As defined in the ASE contract, our customers expect to have a named engineer covering
for their ASE when the ASE is unavailable. This means that when an ASE
plans to take some time off, appropriate coverage needs to be identified. This
workflow describes the recommended process an ASE must follow to arrange
coverage for planned time off (PTO).

### Planning PTO

At least two weeks in advance of your time off, find people to cover for you
during the full length of that time.

If another ASE is able to cover for you, they should be your first choice. Next,
consider SEs who have expressed an interest in the ASE role. Finally, consider
any other SEs who you believe would be a good fit.

Once you have found suitable backups, create an issue in the
[Assigned Support Engineer project](https://gitlab.com/gitlab-com/support/assigned-support-engineers/-/issues).
Tag your manager and your backups in the issue. State clearly the dates you
will be out.

### The week before PTO

- Review the accounts and open tickets with your backups
- Inform the customers and account teams of your upcoming absence and your
  coverage plan
- Help the SEs who will be monitoring your accounts to configure the
  [Zendesk notifications app](/handbook/security/customer-support-operations/docs/zendesk/apps#notifications-app)
  to notify them upon the arrival of new tickets.
- Use the [Delegate Tasks feature of `Time Off by Deel` in Slack](https://help.letsdeel.com/hc/en-gb/articles/11901927070737-How-To-Request-Time-Off-With-Deel-Plugin#h_01GNY1Q325CCDEMASHZCMMY4RS)
  to indicate who is covering for each of your accounts

### Returning from PTO

When you return, meet with your backups to review the work they did on your
behalf. And notify your customers and account teams of your return.

Add any lessons learned from this process to the issue that you created in the
[Assigned Support Engineer project](https://gitlab.com/gitlab-com/support/assigned-support-engineers/-/issues),
and then close the issue. Consider improving this Handbook page, too.

## The PTO regional coverage pod pilot (AMER)

Following discussion in
[RFC - Discuss options for PTO planning workflow update](https://gitlab.com/gitlab-com/support/assigned-support-engineers/-/issues/92#two-option-2-regional-coverage-pod-clustered-pool),
starting **2025-11-15**, ASEs will run a pilot program to test out a new format for handling PTO
coverage using regional coverage pods. Pods will be composed of 3 ASEs aligned by region who will
work to cover each other during planned PTO.

When a single ASE is on PTO, the remaining two ASEs will cover **only high-priority accounts**. On
average, covering ASEs should expect to spend around 8 hours each week on coverage duties.
