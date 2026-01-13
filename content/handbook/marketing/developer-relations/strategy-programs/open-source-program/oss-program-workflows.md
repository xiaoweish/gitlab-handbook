---
title: "GitLab for Open Source Program Workflows"
description: "Details on program-specific workflows related to the GitLab for Open Source Program"
---

## Overview

This page contains details regarding workflows specific to the [GitLab for Open Source Program](https://about.gitlab.com/solutions/open-source/).
Because the GitLab for Open Source Program is part of GitLab's [Strategy Programs](/handbook/marketing/developer-relations/strategy-programs/), team members verify applications by using the team's standard, seven-step application workflow.
See [the handbook page](/handbook/marketing/developer-relations/strategy-programs/program-resources/#automated-application-workflow) on that workflow for details that pertain to all GitLab community programs.

## Program application form

GitLab Customers Portal contains the application form to request a GitLab for Open Source license.
The workflow in this form is divided into two types of submission:

### An open source project is located on GitLab.com

Applicants select a namespace that contains the project and check the program agreement. After pressing the submit button, namespace verification starts to make sure that it meets basic program requirements:

* Each project inside the namespace includes an [OSI-approved open source license](https://opensource.org/licenses).
* Namespace includes at least 1 public project.
* Namespace includes at most 1 private project.

Once the check is passed, the customer receives an email with further instructions.
For more information about the check for an OSI-approved license [see GitLab Docs](https://docs.gitlab.com/ee/subscriptions/community_programs.html#gitlab-for-open-source).

### An open source project is located on a Self-managed instance

Applicants **must explain why they need a self-managed solution** instead of using GitLab.com. They must also provide basic information about their project and a publicly accessible link to the namespace. Applicants receive a response within five business days.

The form also includes the following statement, added with help from the GitLab Legal team:

> I certify that the project maintainers are not seeking to make profit from this project by, for example, selling services or higher tiers. Make sure your use case qualifies.

For reasons relating to trade controls, we are unable to accept applicants from Cuba, Iran, Syria, North Korea, Russia, Belarus, or Ukraine.

## Verifying applicants

Eligibility requirements for the GitLab for Open Source Program are listed in the [program's handbook page](/handbook/marketing/developer-relations/strategy-programs/open-source-program/).
The application form performs basic alignment checks for program applications.

Verification flow for projects located on GitLab.com (SaaS) is fully automated. However, the team still needs to process the [Verification phase](/handbook/marketing/developer-relations/strategy-programs/program-resources/#verification) for Self-managed applications manually.
The Self-managed workflow requires an application processing team until further automation is implemented.

If the namespace does not qualify for the program, the team will send the applicant a rejection email that follows [the team's correspondence template](https://gitlab.com/gitlab-com/marketing/developer-relations/strategy-programs/operations/-/tree/main/support-macros/opensource).
Applicants can then contact `opensource@gitlab.com` if they believe the rejection was sent in error, or if they have additional questions about eligibility.

## Verification limit

Any individual can apply and reapply through the GitLab Customers Portal form until verification succeeds. For the Self-managed use case, an applicant can send a request once per day.
This limit provides room for error and allows a single individual to apply for licenses on behalf of multiple open source projects.
It can be changed at any time.

## Support queue workflows

This section describes workflows for team members handling the Open Source Program support queue.

### Support queue overview

When program members encounter problems during the application or renewal process, they email `opensource@gitlab.com`. Each email automatically creates an issue in the [Open Source Program Support project](https://gitlab.com/gitlab-com/marketing/developer-relations/strategy-programs/open-source-program/open-source-program-support/-/issues/?sort=created_date&state=opened&first_page_size=100).

Team members use a [GLQL dashboard](https://gitlab.com/gitlab-com/marketing/developer-relations/meta/-/issues/61) to monitor and triage support tickets. The dashboard displays:

* New issues
* Reply detected (issues where the program member has replied)
* Missing label / ongoing issues
* Sales assisted issues

### Labels

The following labels are used in the Open Source Support project:

| Label | Description |
|-------|-------------|
| `OS Program Support::Intake` | New issues to triage (automatically removed when the Programs team replies) |
| `updated` | Issues where the program member has replied (automatically removed when the Programs team replies) |
| `OS Program Support::Sales` | Issues waiting on Sales team assistance |

### Comment templates

Active comment templates are located in the [Open Source Program Support project](https://gitlab.com/gitlab-com/marketing/developer-relations/strategy-programs/open-source-program/open-source-program-support/-/comment_templates). Older comment templates may still exist at the [Developer Relations group level](https://gitlab.com/groups/gitlab-com/marketing/developer-relations/-/comment_templates) but should be migrated to the project level.

### Verification flow

When handling a support request, always complete the following verification steps:

1. Check the customer using their email in [customers.gitlab.com/admin/customer](https://customers.gitlab.com/admin/customer):
   * First/last name
   * GitLab groups (to confirm the namespace they are referencing)
   * Zuora subscriptions (check subscription type, plan, end date, owned seats)
1. Request a link to the namespace if the customer has not provided one to confirm you are discussing the same namespace.

### Manual renewal workflow

When customers cannot complete the automated renewal process, they may require manual assistance. The automated process at [about.gitlab.com/solutions/open-source/join/](https://about.gitlab.com/solutions/open-source/join/) or [customers.gitlab.com/subscriptions/community_program/renew?product=oss](https://customers.gitlab.com/subscriptions/community_program/renew?product=oss) performs these checks:

1. All projects under the namespace are set to public (one private repository is allowed)
1. All projects have a license file with an OSI-approved or Creative Commons license

Note: Not all compliant licenses are recognized by the automation system. See [this issue](https://gitlab.com/gitlab-org/developer-relations/strategy-programs/team-task/-/issues/5) for the list of licenses that are or are not automated.

#### Handling more than one private repository

Ask the customer for their reasoning. Usually they have valid justification, but if it seems excessive, ask them to consider whether they can consolidate to one private repository.

#### Handling missing licenses

When you have the link to the customer namespace, check that all projects have appropriate licenses from:

* [OSI-approved licenses](https://opensource.org/licenses)
* [Creative Commons licenses](https://creativecommons.org/share-your-work/cclicenses/)

Requirements for valid licenses:

* A license file is added to the project
* The file contains the full text of the license
* There is only one license file in the root folder of the project

If licenses are missing or incorrect, ask customers to add or correct them. Emphasize that this is a mandatory requirement for OSS program compliance. If customers decline, stress that this is a legal concern and renewal codes cannot be provided without proper licensing.

#### Handling unrecognized licenses

If licenses are in place and compliant with the requirements above, but the system does not recognize them, verify manually and then send the customer a renewal code.

#### Self-managed renewals

All Self-managed requests are not automated and automatically create a support ticket. The verification process is the same as for SaaS, as the rules for Self-managed and SaaS types are identical.

### Providing renewal codes

When a customer has provided all needed information and their eligibility is confirmed:

1. Use the comment template called **NEW Open Source Approval Code & Duo Lead**
1. Obtain a renewal code from the [renewal codes spreadsheet](https://docs.google.com/spreadsheets/d/1kORpssdu28RS1GIeE5C-LVzrrKC1iLwEoC3x0_2OnwU/edit) (OSS only tab)
1. When using a code from the spreadsheet:
   * Mark "Yes" in the "Dispatched" column first, before copying the code
   * In the "Who?" column, provide information about the institution (name or link to their website)
   * In the "Support Ticket link" column, provide a link to the issue
   * Add notes if needed

### Adding more seats

This is a common request. Use the comment template called **Any program ask for additional seats**. The key points to communicate:

* Customers can add additional users to their namespace, even if it exceeds the registered seat count
* Automated messages about charges for additional seats can be safely ignored for program members
* At renewal time, customers should update the number of seats when completing the application form

### Upsell and add-on workflow

Each renewal code email suggests add-ons like Duo. When customers express interest:

1. Start a Slack thread in `#strategy-programs` with:
   * Short description of the opportunity
   * Customer contact information
   * Support issue link
   * SFDC link
1. Mention the Account Executive and Business Development Representative responsible for the customer account

### Escalation workflow

For non-standard cases or when uncertain how to proceed, reach out to the `#strategy-programs-confidential` Slack channel. Provide:

* What the case is about (brief summary)
* Link to support issue
* Link to customer in customer database
* Any additional relevant information (email, link to namespace, etc.)

### Handling unrelated inquiries

For requests not related to the program (events, funding requests, etc.), follow the escalation workflow described above.

For spam, add an internal comment noting it as spam and close the ticket.

### Handling forwarded requests

Sometimes GitLab Support forwards customer requests directly without including the customer in the thread. In these cases:

* Answer the question in the customer email if possible
* If the customer needs help with renewal, ask the person who forwarded the email to have the customer write directly to `opensource@gitlab.com`
