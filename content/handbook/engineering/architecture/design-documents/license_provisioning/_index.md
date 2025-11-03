---
# This is the title of your design document. Keep it short, simple, and descriptive. A
# good title can help communicate what the design document is and should be considered
# as part of any review.
title: Design doc title
status: proposed
creation-date: "2025-10-24"
authors: [ "@M_Alvarez" ]
coaches: [ "@username" ]
dris: [ "@product-manager", "@engineering-manager" ]
owning-stage: "~devops::developer experience"
participating-stages: []
# Hides this page in the left sidebar. Recommended so we don't pollute it.
toc_hide: true
---

<!-- Design Documents often contain forward-looking statements -->
<!-- vale gitlab.FutureTense = NO -->

<!-- This renders the design document header on the detail page, so don't remove it-->
{{< engineering/design-document-header >}}

## Summary

When developing or reviewing AI features for the GitLab product, engineers require a Duo Enterprise license in their local development environment (GitLab Development Kit, or GDK).
As of October 27, 2025, these licenses can only be obtained through manual intervention by the Fulfillment team, creating a significant bottleneck in the development workflow.

There is no self-service provisioning flow available in CustomersDot (CDot), GitLab's customer portal, which means engineers must submit requests and wait for manual license assignment, which can take several hours.

This manual process exists because the Subscription Management team has identified
the integration of Duo Enterprise licenses into CustomersDot as blocked by the [larger initiative to unify purchase flows](https://gitlab.com/groups/gitlab-org/-/epics/12199).
The estimated timeline for adding Duo Enterprise licenses to CustomersDot is after FY27-Q1.

This document proposes a solution that integrates Duo Enterprise license provisioning into the GDK setup process, minimizing manual steps and enabling engineers to contribute immediately through development or code review.

## Motivation

The current manual provisioning process creates several problems:

- **Development velocity:** Engineers lose autonomy and experience delays during environment setup, increasing Time to Development (TTD).
- **Review quality:** The high friction discourages reviewers from testing AI features locally. When reviewers cannot easily set up their environments to test changes, they rely more on code review alone, increasing the likelihood of missed defects.
- **Team load:** The Fulfillment team bears the operational burden of processing individual license requests, creating inefficiency for both requesters and provisioners.

This document proposes integrating Duo Enterprise license provisioning directly into the GitLab Development Kit (GDK) setup process. By enabling self-service license provisioning for internal development purposes, we can:

- **Increase development speed** by giving engineers immediate access to required licenses.
- **Reduce the likelihood** of missing defects by simplifying the testing of AI features locally.
- **Reduce operational overhead** by eliminating the Fulfillment team bottleneck for internal development licenses.

This integration will serve as a long-term solution that improves developer experience.

### Goals

- Create an automated self-service process to provision Duo Enterprise licenses for team members.
- Reduce time to set up AI features in GDK for review and development.
- Reduce operational burden on the Fulfillment team.

The ultimate outcome is a development environment where engineers can contribute to AI features immediately, without manual intervention or waiting periods.

We expect that this proposal will eliminate the need for routine manual provisioning by the Fulfillment team as soon as the self-service process is available to team members.
DX survey results in developer satisfaction scores for AI feature setup will improve by at least 10 points.
Further, we expect a significant drop in the provisioning time for Duo Enterprise licenses: from hours to a few minutes on average.
This will also lead to more manual testing of AI feature changes, reducing the number of defects reaching production by 25% within six months.

### Non-Goals

- Streamline the purchase flow for customers

## Proposal

During the setup of AI components in GDK, developers will be prompted to provide their staging GitLab subscription ID, which GDK will use to interact with the staging CustomersDot environment.
In the background, GDK will automatically provision a Duo Enterprise license with a default number of seats, enabling developers to test AI features locally without manual license configuration.

GDK will then:

- Validate the subscription ID against staging CustomersDot.
- Automatically attach a Duo Enterprise license to the subscription.
- Provision the default or a specified number of seats.
- Assign the previously purchased seats to the root user.

This approach has the following advantages:

- Licensing process hidden from developers.
- Reduction of manual steps for developers.
- Easy reproduction.

This approach has the following disadvantages:

- New dependency with the CustomersDot platform.

Some aspects of the proposal are still unclear and will need further clarification:

- How will authentication from GDK to CustomersDot work? Is the GitLab account of team members sufficient?
  - As per the Fulfillment Provision team, only the GitLab account of team members won't suffice.
  To authenticate team members, we could make use of OAuth by redirecting users to the browser where they can use their GitLab account. Similar to the flow of setting up `gclod`.
- What will be the behavior if CustomersDot is unavailable?
- What happens if the subscription already has a Duo Enterprise license attached?

To successfully measure the impact of this proposal, track the time of the steps performed by GDK.

Once complete, developers will have a configured local environment with a Duo Enterprise license enabled.

## Design and implementation details

The following steps describe the flow when installing a fresh GDK instance:

1. Use the GitLab account of the user to authenticate against the CustomersDot platform and create a new subscription while using default values for the number of seats.
1. This can be done using the [REST API](https://gitlab.com/gitlab-org/customers-gitlab-com/-/blob/main/doc/api/openapi.yaml) or as [recommended](https://gitlab.com/gitlab-org/customers-gitlab-com/-/tree/main/doc/api), the GraphQL API:

  ```shell
    curl --location --request PUT 'https://customers.staging.gitlab.com/subscriptions' \
    --header 'X-Customer-Email: updateme@email.com' \
    --header 'X-Customer-Token: updateMeTokenHere' \
    --header 'Content-Type: application/json' \
    --header 'Accept: application/json'
  ```

1. Store the new subscription in an encrypted file like `.gitlab_license`, which is ignored in `.gitignore`.
1. When seeding the database, use the new subscription and add it to the local GitLab instance.
1. This makes sure that users automatically have a GitLab Enterprise license when setting up their GDK.

```mermaid
graph TD
    accTitle: Fresh install flow
    accDescr: Flowchart showing the steps involved to provide staging GitLab Enterprise licenses when installing GDK.

  A[GDK install/update] -- `.gitlab_license` present? --> DONE;
  A[GDK install/update] -- `.gitlab_license` missing? --> B[Authenticate to CustomersDot];
  B[Authenticate to CustomersDot] -- Subscription present? --> C[Create and populate `.gitlab_license`;]
  C[Create and populate `.gitlab_license'] -- cloud license? --> D[Check the license on the local instance];
  D[Check the license on the local instance] -- license active? --> DONE;
  D[Check the license on the local instance] -- license not active? --> E[Activate the license on the local instance];
  C[Create and populate `.gitlab_license`] -- legacy license? --> F[Create a new license];
  E[Activate the license on the local instance] --> DONE;
  B[Authenticate to CustomersDot] -- Subscription missing? --> F[Create a new license];
  F[Create a new license] --> G[Populate `.gitlab_license` & activate the license on the local instance];
  G[Populate `.gitlab_license` & activate the license on the local instance] --> DONE;
```

When setting up the local AI development environment:

1. Use the subscription ID and the GitLab account of the user to add Duo Enterprise to the previously created subscription. This can happen inside the `lib/tasks/setup_ai_services.rake` task.
1. While adding the Duo Enterprise license, use default values for the number of seats.
1. Once the Duo Enterprise license is set, activate the Duo Agent Platform and potentially other settings needed for local AI development.

```mermaid
graph TD
    accTitle: Duo Enterprise provision flow
    accDescr: Flowchart showing the steps involved to provision staging Duo Enterprise licenses when setting up local AI development with GDK.

  A[setup_ai_services.rake] -- `.gitlab_license` present? --> B[Authenticate to CustomersDot];
  A[setup_ai_services.rake] -- `.gitlab_license` missing? --> C[Follow install/update approach];
  C[Follow install/update approach] -- restart --> A[setup_ai_services.rake];
  B[Authenticate to CustomersDot] -- Duo Enterprise not assigned? --> D[Assign Duo Enterprise to current subscription];
  B[Authenticate to CustomersDot] -- Duo Enterprise assigned? --> E[Activate Duo Agent Platform in current instance];
  D[Assign Duo Enterprise to current subscription] --> E[Activate Duo Agent Platform in current instance];
```

To make sure that users already using GDK also get a GitLab Enterprise license:

1. Add the creation of a subscription through the CustomersDot platform when updating GDK and as a separate task.
1. If there is no license `.gitlab_license` available, connect to the CustomersDot platform and create a new one as described before.
1. Because there is a database already existing, the license needs to be added retrospectively.
1. If there is a license already in place, check if it is a cloud license `License.first.cloud?`.
1. If the present license is not a cloud license, we need to create a new one and swap them.
1. If the present license is a cloud license, but not present in `.gitlab_license`, we need to extract it or prompt the user with a warning to extract it.

Once users have their GitLab Enterprise license set up, they can follow the steps to configure local AI services and get a Duo Enterprise license automatically provided as described before.

## Alternative Solutions

### Purchase Flow on CustomersDot

The easiest alternative will be possible once there is a purchase flow on CustomersDot.
Engineers can follow manual steps to add a Duo Enterprise license to their GitLab Enterprise license.
A similar approach is already documented in the handbook for obtaining [GitLab Enterprise Licenses](/handbook/support/internal-support/#gitlab-plan-or-license-for-team-members).
This requires the least work to implement, but still involves a significant amount of manual steps for engineers.

### Share a single GitLab Enterprise license

Have a single GitLab Enterprise license that is shared across all engineers in the organization using a password vault.

With the password vault in place, there are several options to implement:

- Engineers can manually copy the GitLab Enterprise license and add it to their local GDK instance.
- Create a small Auth service hosting the GitLab Enterprise license that can be reached by GDK.
- Use the 1Password CLI tool in GDK to retrieve the GitLab Enterprise license from the vault.

Once the GitLab Enterprise license is available in GDK, follow the steps defined in the main proposal to rotate or directly activate local GitLab Enterprise licenses.

Some aspects of this alternative proposal are still unclear and will need further clarification:

- Who will own the license?
- How will the license be generated? Is the established path going to be used for that?
  - To start with, we can use the established manual path to store the license in a vault.
- How do we guarantee a smooth license rotation?
- Are there concerns with sharing a single license between multiple users?
  - As per the Fulfillment Provision team, sharing a single license should work. We only need to consider that changes to that license will impact all the instances using it.
- Are the seats of cloud subscriptions used for Duo Enterprise licenses shared between instances?
