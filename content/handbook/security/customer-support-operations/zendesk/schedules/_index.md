---
title: 'Schedules'
description: 'Documentation on Zendesk schedules'
date: 2025-12-26
aliases:
- '/handbook/security/customer-support-operations/docs/zendesk/schedules/'
- '/handbook/security/customer-support-operations/workflows/zendesk/schedules/'
---

This guide covers how to create, edit, and manage Zendesk schedules at GitLab. Administrators should review the [Administrator tasks](#administrator-tasks) section.

{{% alert title="Technical Details" color="primary" %}}

- Deployment type: `Ad-hoc`
  - **Note:** Schedules are currently managed manually in Zendesk (no sync repo yet)

{{% /alert %}}

## Understanding schedules

### What are schedules

Schedules in Zendesk are like schedules in most other things: windows of time. We use these to determine business hours and various regional working hours. This is a critical component for how Zendesk SLA policies work (as it details the window of time in which an SLA policy runs).

Within Zendesk, these have the ability to use a specific timezone and allow for the setting of holidays, both of which are vital components of how schedules work.

### Using a schedule in Zendesk

Schedules are used to determine business hours for SLA calculations and time-based automations. Common uses include:

- SLA policies (measuring FRT, NRT during business hours only)
- Business hours triggers (actions that fire only during working hours)
- Automations with time conditions

Schedules are typically applied at the ticket level through SLA policies or referenced in trigger/automation conditions.

### Holidays

A holiday in a schedule is a set date where the "timers" do not run.

We do not currently use this feature in Zendesk (as decided by our legal team). The use of this feature will require legal approval as it has an impact on contractual requirements.

### How we manage schedules

We currently manage all schedules within Zendesk itself.

### Current schedules in use

{{% alert title="Note" color="danger" %}}

This should be the single source of truth for the schedules used. Never make changes outside of approved workflows.

Always be cautious of changes. Many of these can have significant downstream impacts.

{{% /alert %}}

- Zendesk Global
  - Business Hours
    - Timezone: Pacific Time (US & Canada)
    - Weekly schedule:
      - Sunday: 1500-2400
      - Monday: 0000-2400
      - Tuesday: 0000-2400
      - Wednesday: 0000-2400
      - Thursday: 0000-2400
      - Friday: 0000-1700
      - Saturday: Closed
    - Holidays: none
  - 24x7 Support
    - Timezone: Pacific Time (US & Canada)
    - Weekly schedule:
      - Sunday: 0000-2400
      - Monday: 0000-2400
      - Tuesday: 0000-2400
      - Wednesday: 0000-2400
      - Thursday: 0000-2400
      - Friday: 0000-2400
      - Saturday: 0000-2400
    - Holidays: none
  - AMER
    - Timezone: Pacific Time (US & Canada)
    - Weekly schedule:
      - Sunday: Closed
      - Monday: 0500-1700
      - Tuesday: 0500-1700
      - Wednesday: 0500-1700
      - Thursday: 0500-1700
      - Friday: 0500-1700
      - Saturday: Closed
    - Holidays: none
  - APAC
    - Timezone: Brisbane
    - Weekly schedule:
      - Sunday: Closed
      - Monday: 0900-2100
      - Tuesday: 0900-2100
      - Wednesday: 0900-2100
      - Thursday: 0900-2100
      - Friday: 0900-2100
      - Saturday: Closed
    - Holidays: none
  - EMEA
    - Timezone: Amsterdam
    - Weekly schedule:
      - Sunday: Closed
      - Monday: 0800-1800
      - Tuesday: 0800-1800
      - Wednesday: 0800-1800
      - Thursday: 0800-1800
      - Friday: 0800-1800
      - Saturday: Closed
    - Holidays: none
- Zendesk US Government
  - Standard Business Hours
    - Timezone: Pacific Time (US & Canada)
    - Weekly schedule:
      - Sunday: Closed
      - Monday: 0500-1700
      - Tuesday: 0500-1700
      - Wednesday: 0500-1700
      - Thursday: 0500-1700
      - Friday: 0500-1700
      - Saturday: Closed
    - Holidays: none
  - Standard Emergency Hours
    - Timezone: Pacific Time (US & Canada)
    - Weekly schedule:
      - Sunday: 0500-1700
      - Monday: 0500-1700
      - Tuesday: 0500-1700
      - Wednesday: 0500-1700
      - Thursday: 0500-1700
      - Friday: 0500-1700
      - Saturday: 0500-1700
    - Holidays: none
  - 24x7 Business Hours
    - Timezone: Pacific Time (US & Canada)
    - Weekly schedule:
      - Sunday: 0000-2400
      - Monday: 0000-2400
      - Tuesday: 0000-2400
      - Wednesday: 0000-2400
      - Thursday: 0000-2400
      - Friday: 0000-2400
      - Saturday: 0000-2400
    - Holidays: none

## Creating schedules as a non-admin

For the creation of a schedule, please create a [Feature Request issue](https://gitlab.com/gitlab-com/gl-security/corp/cust-support-ops/issue-tracker/-/issues/new?description_template=Feature) (as it will require manual intervention by the Customer Support Operations team).

## Editing schedules as a non-admin

For the modification of a schedule, please create a [Feature Request issue](https://gitlab.com/gitlab-com/gl-security/corp/cust-support-ops/issue-tracker/-/issues/new?description_template=Feature) (as it will require manual intervention by the Customer Support Operations team).

## Deleting schedules as a non-admin

For the deletion of a schedule, please create a [Feature Request issue](https://gitlab.com/gitlab-com/gl-security/corp/cust-support-ops/issue-tracker/-/issues/new?description_template=Feature) (as it will require manual intervention by the Customer Support Operations team).

## Administrator tasks

{{% alert title="Note" color="primary" %}}

- All sections in this section require `Administrator` level access to Zendesk.

{{% /alert %}}

### Viewing schedules in Zendesk

1. Navigate to the admin dashboard for the Zendesk instance
   - [Zendesk Global (production)](https://gitlab.zendesk.com/admin/home)
   - [Zendesk Global (sandbox)](https://gitlab1707170878.zendesk.com/admin/home)
   - [Zendesk US Government (production)](https://gitlab-federal-support.zendesk.com/admin/home)
   - [Zendesk US Government (sandbox)](https://gitlabfederalsupport1585318082.zendesk.com/admin/home)
1. Go to `Objects and rules > Business rules > Schedules`
   - [Zendesk Global](https://gitlab.zendesk.com/admin/objects-rules/rules/schedules)
   - [Zendesk Global (sandbox)](https://gitlab1707170878.zendesk.com/admin/objects-rules/rules/schedules)
   - [Zendesk US Government](https://gitlab-federal-support.zendesk.com/admin/objects-rules/rules/schedules)
   - [Zendesk US Government (sandbox)](https://gitlabfederalsupport1585318082.zendesk.com/admin/objects-rules/rules/schedules)

You can click on the schedule's name if you need to see the actual schedule's timeslots or holiday settings.

### Creating a schedule

{{% alert title="Warning" color="warning" %}}

- This should only be done if there is a corresponding request issue (Feature Request, Administrative, Bug, etc.). If one does not exist, you should first create one (and let it go through the standard process before working it).
- Remember just creating a schedule doesn't mean it will be used.

{{% /alert %}}

To create a schedule in Zendesk:

1. Navigate to the admin dashboard for the Zendesk instance
   - [Zendesk Global (production)](https://gitlab.zendesk.com/admin/home)
   - [Zendesk Global (sandbox)](https://gitlab1707170878.zendesk.com/admin/home)
   - [Zendesk US Government (production)](https://gitlab-federal-support.zendesk.com/admin/home)
   - [Zendesk US Government (sandbox)](https://gitlabfederalsupport1585318082.zendesk.com/admin/home)
1. Go to `Objects and rules > Business rules > Schedules`
   - [Zendesk Global](https://gitlab.zendesk.com/admin/objects-rules/rules/schedules)
   - [Zendesk Global (sandbox)](https://gitlab1707170878.zendesk.com/admin/objects-rules/rules/schedules)
   - [Zendesk US Government](https://gitlab-federal-support.zendesk.com/admin/objects-rules/rules/schedules)
   - [Zendesk US Government (sandbox)](https://gitlabfederalsupport1585318082.zendesk.com/admin/objects-rules/rules/schedules)
1. Click the `Add schedule` button
1. Enter a name for the new schedule
1. Select the timezone for the new schedule to use
1. Add the weekly schedule timeslots for the schedule
   - You can drag/drop already existing made boxes to move them around
   - You can click the bottom or top edge of an already existing box to modify the time range it covers
   - You can click in an area without any box to create one
1. Enter any holidays for the schedule (optional)
1. Click the `Save` button at the bottom-right of the page

### Editing a schedule

{{% alert title="Warning" color="warning" %}}

- This should only be done if there is a corresponding request issue (Feature Request, Administrative, Bug, etc.). If one does not exist, you should first create one (and let it go through the standard process before working it).
- This can have many severe downstream impacts on tickets and their SLAs. Exercise caution when doing this.

{{% /alert %}}

To modify a schedule in Zendesk:

1. Navigate to the admin dashboard for the Zendesk instance
   - [Zendesk Global (production)](https://gitlab.zendesk.com/admin/home)
   - [Zendesk Global (sandbox)](https://gitlab1707170878.zendesk.com/admin/home)
   - [Zendesk US Government (production)](https://gitlab-federal-support.zendesk.com/admin/home)
   - [Zendesk US Government (sandbox)](https://gitlabfederalsupport1585318082.zendesk.com/admin/home)
1. Go to `Objects and rules > Business rules > Schedules`
   - [Zendesk Global](https://gitlab.zendesk.com/admin/objects-rules/rules/schedules)
   - [Zendesk Global (sandbox)](https://gitlab1707170878.zendesk.com/admin/objects-rules/rules/schedules)
   - [Zendesk US Government](https://gitlab-federal-support.zendesk.com/admin/objects-rules/rules/schedules)
   - [Zendesk US Government (sandbox)](https://gitlabfederalsupport1585318082.zendesk.com/admin/objects-rules/rules/schedules)
1. Click the name of the schedule you wish to modify
1. Make the changes you need to make
1. Click the `Save` button at the bottom-right of the page

### Deleting a schedule

{{% alert title="Warning" color="warning" %}}

- This should only be done if there is a corresponding request issue (Feature Request, Administrative, Bug, etc.). If one does not exist, you should first create one (and let it go through the standard process before working it).
- This can have many severe downstream impacts on tickets and their SLAs. Exercise caution when doing this.

{{% /alert %}}

To delete a schedule in Zendesk:

1. Navigate to the admin dashboard for the Zendesk instance
   - [Zendesk Global (production)](https://gitlab.zendesk.com/admin/home)
   - [Zendesk Global (sandbox)](https://gitlab1707170878.zendesk.com/admin/home)
   - [Zendesk US Government (production)](https://gitlab-federal-support.zendesk.com/admin/home)
   - [Zendesk US Government (sandbox)](https://gitlabfederalsupport1585318082.zendesk.com/admin/home)
1. Go to `Objects and rules > Business rules > Schedules`
   - [Zendesk Global](https://gitlab.zendesk.com/admin/objects-rules/rules/schedules)
   - [Zendesk Global (sandbox)](https://gitlab1707170878.zendesk.com/admin/objects-rules/rules/schedules)
   - [Zendesk US Government](https://gitlab-federal-support.zendesk.com/admin/objects-rules/rules/schedules)
   - [Zendesk US Government (sandbox)](https://gitlabfederalsupport1585318082.zendesk.com/admin/objects-rules/rules/schedules)
1. Click the three vertical dots to the right of the schedule's name
1. Click `Delete`
1. Click `Delete` to confirm the deletion

## Common issues and troubleshooting

This is a living section that will have items added to it as needed.
