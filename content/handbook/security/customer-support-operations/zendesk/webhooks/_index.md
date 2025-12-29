---
title: 'Webhooks'
description: 'Documentation on Zendesk webhooks'
date: 2025-12-29
aliases:
- '/handbook/security/customer-support-operations/docs/zendesk/webhooks/'
- '/handbook/security/customer-support-operations/workflows/zendesk/webhooks/'
---

This guide covers how to create, edit, and manage Zendesk webhooks at GitLab. Administrators should review the [Administrator tasks](#administrator-tasks) section.

{{% alert title="Technical Details" color="primary" %}}

- Deployment type: `Ad-hoc`
  - **Note:** Webhooks are currently managed manually in Zendesk (no sync repo yet)

{{% /alert %}}

## Understanding webhooks

### What are webhooks

As per [Zendesk](https://support.zendesk.com/hc/en-us/articles/4408839108378-Creating-webhooks-to-interact-with-third-party-systems):

> A webhook sends an HTTP request to a specified URL in response to an event, such as a trigger or automation firing in Zendesk Support. Web developers typically use webhooks to invoke behavior in another system.

Simplified, it is an HTTP request made to another system. These can be used for things such as GitLab issue creation, alerting Slack, etc.

### Using a webhook in Zendesk

Webhooks are used exclusively by other items in Zendesk (usually Zendesk events, automations, and triggers). As such, you do not "directly" use them. You instead "indirectly" use them when the triggering object runs.

### How we manage webhooks

We currently manage all webhooks within Zendesk itself.

## Creating webhooks as a non-admin

For the creation of a webhook, please create a [Feature Request issue](https://gitlab.com/gitlab-com/gl-security/corp/cust-support-ops/issue-tracker/-/issues/new?description_template=Feature) (as it will require manual intervention by the Customer Support Operations team).

## Editing webhooks as a non-admin

For the modification of a webhook, please create a [Feature Request issue](https://gitlab.com/gitlab-com/gl-security/corp/cust-support-ops/issue-tracker/-/issues/new?description_template=Feature) (as it will require manual intervention by the Customer Support Operations team).

## Deleting webhooks as a non-admin

For the deletion of a webhook, please create a [Feature Request issue](https://gitlab.com/gitlab-com/gl-security/corp/cust-support-ops/issue-tracker/-/issues/new?description_template=Feature) (as it will require manual intervention by the Customer Support Operations team).

## Administrator tasks

{{% alert title="Note" color="primary" %}}

- All sections in this section require `Administrator` level access to Zendesk.

{{% /alert %}}

### Viewing webhooks in Zendesk

1. Navigate to the admin dashboard for the Zendesk instance
   - [Zendesk Global (production)](https://gitlab.zendesk.com/admin/home)
   - [Zendesk Global (sandbox)](https://gitlab1707170878.zendesk.com/admin/home)
   - [Zendesk US Government (production)](https://gitlab-federal-support.zendesk.com/admin/home)
   - [Zendesk US Government (sandbox)](https://gitlabfederalsupport1585318082.zendesk.com/admin/home)
1. Go to `Apps and integrations > Webhooks > Webhooks`
   - [Zendesk Global](https://gitlab.zendesk.com/admin/apps-integrations/webhooks/webhooks)
   - [Zendesk Global (sandbox)](https://gitlab1707170878.zendesk.com/admin/apps-integrations/webhooks/webhooks)
   - [Zendesk US Government](https://gitlab-federal-support.zendesk.com/admin/apps-integrations/webhooks/webhooks)
   - [Zendesk US Government (sandbox)](https://gitlabfederalsupport1585318082.zendesk.com/admin/apps-integrations/webhooks/webhooks)

You can click on the webhook's name for more information.

### Viewing logs for a webhook

To view the logs for a webhook:

1. Go to the [webhooks page](#viewing-webhooks-in-zendesk)
1. Click on the name of the webhook you wish to view the logs for
1. Click on the `Activity` tab

From there, you can click the Invocation ID of an event to see more details.

### Testing a webhook

To test a webhook:

1. Go to the [webhooks page](#viewing-webhooks-in-zendesk)
1. Click on the name of the webhook you wish to view the logs for
1. Click the `Actions` link at the top-right of the page
1. Click `Test Webhook`
1. Enter the payload information (what exactly you use will vary based off the webhook itself)
1. Click the `Send test` button

### Creating a webhook

{{% alert title="Warning" color="warning" %}}

- This should only be done if there is a corresponding request issue (Feature Request, Administrative, Bug, etc.). If one does not exist, you should first create one (and let it go through the standard process before working it).
- Remember just creating a webhook doesn't mean it will be used.

{{% /alert %}}

To create a webhook in Zendesk:

1. Go to the [webhooks page](#viewing-webhooks-in-zendesk)
1. Click the `Create webhook` button at the top-right of the page
1. Select the type of webhook
   - Events: Based off Zendesk events, such as user creation, organization modification, etc.
   - Trigger or automation: Run via trigger or automation
1. Click `Next` (at the bottom-right of the page)
1. If making an `Events` type webhook:
   1. Select the event types to use
   1. Click `Next` (at the bottom-right of the page)
1. Enter the name of the webhook
1. Enter a description for the webhook (optional)
1. Enter an endpoint URL (i.e. where a payload is sent)
1. Select the request method
1. Select the request format
1. Enter the type of authentication to use
1. Enter any additonal headers needed (up to 5)
1. While optional, you will have the opportunity to test the webhook you are creating. You should do this to ensure it is going to work properly.
   - Clicking the button will bring up the test prompt. See [Testing a webhook](#testing-a-webhook) for more information.
1. Click `Create webhook` button at the bottom-right of the page

### Editing a webhook

{{% alert title="Warning" color="warning" %}}

- This should only be done if there is a corresponding request issue (Feature Request, Administrative, Bug, etc.). If one does not exist, you should first create one (and let it go through the standard process before working it).
- This can have many severe downstream impacts on objects using webhooks. Exercise caution when doing this.

{{% /alert %}}

To modify a webhook in Zendesk:

1. Go to the [webhooks page](#viewing-webhooks-in-zendesk)
1. Click on the name of the webhook you wish to view the logs for
1. Click the `Actions` link at the top-right of the page
1. Click `Edit`
1. Make the changes you need to make
1. While optional, you will have the opportunity to test the webhook you are modifying. You should do this to ensure it is going to work properly.
   - Clicking the button will bring up the test prompt. See [Testing a webhook](#testing-a-webhook) for more information.
1. Click the `Update` button at the bottom-right of the page

### Deactivating a webhook

{{% alert title="Warning" color="warning" %}}

- This should only be done if there is a corresponding request issue (Feature Request, Administrative, Bug, etc.). If one does not exist, you should first create one (and let it go through the standard process before working it).
- This can have many severe downstream impacts on objects using webhooks. Exercise caution when doing this.

{{% /alert %}}

To deactivate a webhook in Zendesk:

1. Go to the [webhooks page](#viewing-webhooks-in-zendesk)
1. Click on the name of the webhook you wish to view the logs for
1. Click the `Actions` link at the top-right of the page
1. Click `Deactivate`
1. Click `Deactivate webhook` to confirm the deactivation

### Deleting a webhook

{{% alert title="Warning" color="warning" %}}

- This should only be done if there is a corresponding request issue (Feature Request, Administrative, Bug, etc.). If one does not exist, you should first create one (and let it go through the standard process before working it).

{{% /alert %}}

To delete a webhook in Zendesk:

1. Go to the [webhooks page](#viewing-webhooks-in-zendesk)
1. Click on the name of the webhook you wish to view the logs for
1. Click the `Actions` link at the top-right of the page
1. Click `Delete`
1. Click `Delete webhook` to confirm the deletion

## Common issues and troubleshooting

This is a living section that will have items added to it as needed.
