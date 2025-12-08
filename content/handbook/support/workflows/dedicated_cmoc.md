---
title: How to Perform GitLab Dedicated CMOC Duties
category: On-call
description: "Describes the role and responsibilities for the GitLab Dedicated CMOC rotation in Support Engineering"
---

## Introduction

The GitLab Dedicated Communications Manager on Call (GDCMOC) is an async role with the purpose of contact outreach from GitLab to a GitLab Dedicated customer. There is no expectation on the GDCMOC to be performing troubleshooting responsibilities. It involves communicating with team members in slack or GitLab issues, and then relaying the information to the customer in a Zendesk ticket to keep them up to date. GDCMOCs do not need to dedicate all their focus to monitoring the relevant threads/issues, but they should regularly check communication threads for updates that need to be communicated to customers.

The GDCMOC rotation currently uses the GitLab.com CMOC rotation to determine who is oncall. This means that when you go oncall as a GitLab.com CMOC, you will also be the GDCMOC. This may change at a later date if it's determined we need to split this out to its own rotation.

## Engaging the GDCMOC

The GDCMOC can be paged via Slack or directly via PagerDuty.

- **Slack**: Using the `/pd trigger` command in Slack, select `Incident Management - GDCMOC` in the **Impacted Service** modal. Fill in the **Title** and click the **Add Details** button. Add a description with a link to the issue or Slack channel where you need the GDCMOC's attention, then click **Create**.
- **PagerDuty**: From the [Incident Management - GDCMOC](https://gitlab.pagerduty.com/service-directory/P8WVAI0) page, click **New Incident**. Fill in the **Title**, add a desscription with a link to the issue or Slack channel where you need the GDCMOC's attention, and click **Create Incident**.

The **Description** field is optional, however it is the only way to inform the on-call support engineer about what is required or where they are needed, so please ensure it is filled in.

There is additional information about engaging the GDCMOC in the [on-call runbook](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/team/-/blob/main/runbooks/on-call.md#paging-the-gdcmoc) for the GitLab Dedicated team.

## Acknowledging a GitLab Dedicated Contact Request

If an urgent contact request is needed, you will be paged via PagerDuty. Start by marking the PagerDuty alert as **acknowledged**. This can be done through the mobile app, web interface or PagerDuty App in the #support_gitlab-dedicated Slack channel.

The description in the PagerDuty alert should contain details about an issue, or a slack thread you need to follow. Follow any communication threads, and let the Dedicated Incident team know you are available to assist. You should be provided with the details of the request. If you're unsure, check [the GitLab Dedicated incidents issue tracker](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/incident-management/-/issues/?label_name%5B%5D=Incident%3A%3AActive) or ask in the `#g_dedicated-team` slack channel.

## Communicating with the customer during an incident

During a Dedicated incident the [Communications](/handbook/engineering/infrastructure/incident-management/roles/communications-lead/) Lead is responsible for alerting the impacted customer(s) of an active incident and sending regular incident updates every 60 minutes.

The Communications Lead is required to use Switchboard to broadcast one-way communication with the customer during the incident.
If the customer reaches out to GitLab using Zendesk and/or two-way communication is necessary, Zendesk will continue to be used for these two-way communications.
This two-way communication is a separate workflow and does not negate the need for the Communications Lead to send regular incident updates using Switchboard.
Switchboard does not attempt to replace Zendesk or provide a solution for two-way communication with the customer.
Switchboard provides one way broadcast communication to keep the customer informed during an incident.

### Broadcasting communications to external customers during an incident

1. Find the `Switchboard (production)` tile in Okta and login to Switchboard.
1. Select `Customer notifications` from the top-right drop down menu where you see your email address displayed.
1. Click `+ New notification`
1. Select the impacted tenant(s)
1. Select the relevant template:
    1. `Incident investigation start` is used at the beginning of the incident. It is the most generic template available
    1. `Incident investigation update` is the first update to show we are working on the incident and share information
    1. `Incident escalated response` is used to show we are giving the incident maximum priority
    1. `Incident mitigation in progress` is used to show we are actively working on mitigating the incident
    1. `Incident resolved` is sent when the incident is fixed or mitigated
1. If known select a focus area and / or affected components
1. If you wish to include customer reported impact, check the box and include this text.
   - This freetext box should only be used for customer reported impact.
   - The goal is to confirm with the customer that we are aligned by sharing the details of the impact that they have shared with us.
1. Preview the notification to ensure it is as expected
1. Click Send
1. Notifications are sent to all users included in the Operational Email Addresses list and Switchboard Users with notifications enabled
1. To view the notification and recipients navigate to the `Customer notifications` page and click on the relevant notification
1. The Communication Lead is required to send Switchboard notifications to impacted customers every 60 minutes during an active incident.
1. After sending the initial notification to the customer, mark the PagerDuty alert as **resolved**. The alert's purpose is specifically to engage the Communications Lead to start communication.

### Closing the incident communication

The Switchboard notification scope is specifically for customer communication about a particular incident or maintenance. Once the communication about the incident/maintenance is complete (For example, maintenance is finished or the incident is resolved), you should:

1. Send a final update to the customer using the `Incident resolved` Switchboard notification template.

### Two-way communications with external customers during an incident

As mentioned above Zendesk will continue to support two-way communication with customers.
When a customer reaches out using Zendesk replies will be sent using Zendesk.

#### Locating customer email addresses in Switchboard

1. Find the `Switchboard (production)` tile in Okta and login to Switchboard.
1. You should see the `Tenants` page when logged in. Find the relevant tenant and click `Manage`.
1. Expand the `Cloud Account Config` section, and look for the `Primary Region`. This should tell us which region the customer is based in. See the [AWS docs](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/using-regions-availability-zones.html#concepts-available-regions) if you're unsure of the AWS region code. Make a note of the region.
1. Search for the `Contact information` section, and expand it. You should see values for `Operational email addresses` and `Customer Success Manager CSM`.

#### Communicating with a customer using Zendesk

1. Follow the instructions [here](/handbook/support/workflows/sending_notices/#manually-create-a-zendesk-ticket) to create a Zendesk ticket for the outbound request.
    1. For the **subject** of the ticket, use the following template: `GitLab Dedicated Notice: <description>`.
    1. Apply the macro General::Outbound Contact Request
    1. For the ticket **requestor**, use the first operational email address listed.
    1. **CC** the other operational email addresses and the Customer CSM.
    1. Set the **Preferred Region for Support** to the region similar to where the tenants' `Primary Region` is located.
    1. Add a `dedicated_contacted_request` **tag** to the ticket.
    1. Set the "Support Resolution Codes" to **Incident**.
1. Assign the ticket to yourself.

## Keep the customer informed

- Follow any issues or slack threads for any updates to the incident. If there's anything worth sharing with the customer (such as "we found a possible lead" or "We are currently digging into the sidekiq logs"), do so using a Switchboard notification or the Zendesk ticket depending which form of communication was used. If you're unsure of anything, ask the GitLab Dedicated Engineer OnCall or Incident Manager for clarification.
- Work with the customer to set expectations about the frequency of updates, especially if you are the Communications Lead within the same region as the customer. They will likely expect more updates during their regional business hours.
  - If we proceed with lower frequency updates, the important thing is that we communicate our expected update frequency to them. For example, we can let the customer know that during their regional business hours, we will provide an update every 1-2 hours, and during their non-regional hours we will update them if there is anything substantial to share.
- Keep in mind the [information that we **should not** share with the customer](/handbook/support/workflows/dedicated/#sharing-internal-logs-data--graphs)
- If you'd like a second pair of eyes to review messages before sending them out to customers,
  refer to the table below to find an appropriate DRI.
  - Approval of message content is required for security-related communications.
  - Approval is optional for all other communication.

| Communication type                       | Who reviews content?   | Who approves content? |
|------------------------------------------|------------------------|-----------------------|
| Non-security out-of-band maintenance     | SRE                    | Optional              |
| Security-related out-of-band maintenance | SIRT                   | SIRT                  |
| Incident communication                   | SRE / Incident manager | Optional              |
| Other urgent communication               | It depends             | Optional              |
 
## Closing the Outreach Zendesk Ticket

If two-way communication was required, the outreach ticket's scope is specifically for customer communication about a particular incident or maintenance. Once the communication about the incident/maintenance is complete (For example, maintenance is finished or the incident is resolved), you should:

1. Send a final update to the customer confirming the completion.
1. Close the outreach ticket.
1. Add a brief internal note summarizing the communication timeline (optional).

Note: If the customer responds with follow-up questions after closure, create a new ticket to handle those inquiries separately from the original outreach communication.
## Guidelines

- You do not need to focus all of your attention on looking for updates. As a guideline, check the issues, slack threads, and customer ticket for any updates every 30 minutes if you are the GDCMOC in the same region as the customer.
- Consider sending the customer a summary so far if it's been multiple hours since the last substantial update. For example: "To summarise so far, we initially looked into A and B, now we're investigating C", or "We found something in the logs to indicate the problem may be with X. I will share further details if the team finds anything substantial."

## Concurrent incidents

Support Engineers are not expected to manage multiple incidents. If a concurrent GitLab.com incident or GitLab Dedicated contact request comes in, engage with the [Support Manager oncall](/handbook/support/workflows/support_manager-on-call/) to help find cover for the new incident.

You can ping the Support Manager oncall in slack with `@support-manager-oncall`.

## Handover

Follow the [End of Shift Handover Procedure](/handbook/support/workflows/cmoc_workflows/#end-of-shift-handover-procedure) from the CMOC workflows. Make the ingress GDCMOC aware of any issues, slack threads or tickets they should CC themselves on. Assign the Zendesk ticket used for communication to the next CMOC.

## Emergency maintenance

A security vulnerability fix might result in emergency maintenance for GitLab Dedicated
environments.

NOTE:
"Emergency maintenance" refers exclusively to security-related maintenance. Maintenance that
happens outside of the weekly scheduled maintenance window should be referred to as "out-of-band
maintenance"

In such cases, the GitLab Dedicated CMOC will be called upon to send initial notification to
customers using the `Support::Dedicated::Emergency Maintenance - Security` macro. The following information should be provided:

- The list of customers to contact.
- The date and approximate time (in UTC) that emergency maintenance was carried out.
- Whether the customer's GitLab Dedicated environment was impacted and details if any.
- A brief summary that can be used in the subject line of the ticket/message.
