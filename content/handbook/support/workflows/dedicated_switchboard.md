---
title: GitLab Dedicated Switchboard Troubleshooting
category: GitLab Dedicated
description: "GitLab Dedicated Support - Switchboard"
---

## Overview

Switchboard is a portal customers use to manage their GitLab Dedicated instance. Select GitLab team members have access to Switchboard.
Read more about what the goals of Switchboard are on the [Category Direction page](https://about.gitlab.com/direction/platforms/switchboard/).

## Accessing Switchboard

GitLab Support Engineers can access the [Switchboard](https://about.gitlab.com/direction/platforms/switchboard/) application by searching for **Switchboard (production)** in the [Okta](/handbook/security/corporate/end-user-services/okta/) homepage.

You can also access directly:

1. Navigate to https://console.gitlab-dedicated.com
1. Enter your GitLab email and click **Continue**
1. You should be signed in to Switchboard through Okta

During [onboarding](https://docs.gitlab.com/administration/dedicated/#onboarding-to-gitlab-dedicated-using-switchboard), GitLab Dedicated customers get access to Switchboard. Temporary credentials are sent to these customers through email. If these credentials expire, customers may open a Support ticket. Support Engineers should open a [request for help](https://gitlab.com/gitlab-com/request-for-help/-/issues/new?issuable_template=SupportRequestTemplate-Switchboard) with Switchboard.

### Customers with Dedicated Preprod deployments

GitLab Support Engineers can access [Switchboard for Preprod](https://console.gitlab-dedicated.systems/) deployments. Look for the **Switchboard Preprod Dedicated** tile in Okta.

### Password reset

External Switchboard users can reset their password independently using the Switchboard application.

### Multi-factor authentication (MFA) reset

Switchboard users cannot reset their MFA themselves.

To reset MFA, create a [request for help issue](https://gitlab.com/gitlab-com/request-for-help/-/issues/new?issuable_template=SupportRequestTemplate-Switchboard) for the Switchboard team.

## Accessing customer configuration

When launching Switchboard, you should default to the `/tenants` page with a list of tenant customers.
**Name**, **Identifier**, **Internal reference**, and **External URL** are listed in a table.
Click on **Manage** to view settings for that customer.

### Understanding Tenant Status Indicators

The Switchboard Overview page displays real-time status information about each GitLab Dedicated instance. Support engineers should understand these status indicators when troubleshooting:

#### Status States

**Normal**
- **What it means**: The GitLab instance is operating as expected with no known issues
- **When displayed**: No active Severity 1 or Severity 2 incidents affecting the instance
- **Support action**: Instance is healthy, investigate customer-specific issues

**Degraded Performance**
- **What it means**: GitLab services might be slow or unresponsive for some or all users
- **When displayed**: One or more active Severity 2 (S2) incidents affecting the instance
- **Support action**: Inform customer that SREs are actively investigating, coordinate with on-call team

**Service Disruption**
- **What it means**: GitLab services might be unavailable for users
- **When displayed**: One or more active Severity 1 (S1) incidents affecting the instance
- **Support action**: Escalate immediately, ensure incident is properly tracked

#### Maintenance Indicators

**Scheduled Maintenance**
- **What it means**: Instance is in a planned maintenance window
- **When displayed**: During scheduled maintenance windows
- **Support action**: Inform customer of expected brief disruptions, reference maintenance documentation

**Emergency Maintenance**
- **What it means**: Instance is undergoing critical, time-sensitive updates
- **When displayed**: During emergency maintenance procedures
- **Support action**: Coordinate with SRE team, keep customer informed of progress

#### Important Notes for Support

- Status indicators are **informational only** and not factored into SLA calculations
- Status updates may take 1-2 minutes to appear after incident state changes
- Severity 3 or 4 incidents aren't displayed (minimal customer impact)
- Incidents in non-impacting lifecycle stages won't appear
- If incident occurs during maintenance, both notices will be displayed

### Version information

Check the `Tenant Details` collapsible section.

### Maintenance schedule

Check the `Maintenance` collapsible section.

### Opensearch links

These are available to Support team members on the Tenant Overview page.

### Customer contacts

Check the `Customer Communication` section on the Tenant Overview page.

Customer CSM (formerly TAM) is also included in this section.

### AWS regions

Check the Tenant Overview page.

### View history

- Click the **Audit Logs** link at the top of the page.
- Filter for `Tenant`.
- Check the **Tenant#<tenant_id>** records to view changes.
