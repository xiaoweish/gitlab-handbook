---
title: 'Sections'
description: 'Documentation on Zendesk sections'
date: 2025-12-23
aliases:
- '/handbook/security/customer-support-operations/docs/zendesk/help-center-sections/'
- '/handbook/security/customer-support-operations/workflows/zendesk/help-center-sections/'
---

This guide covers how to create, edit, and manage Zendesk sections at GitLab. Administrators should review the [Administrator tasks](#administrator-tasks) section.

{{% alert title="Technical Details" color="primary" %}}

- Deployment type: `Ad-hoc`
  - **Note:** Sections are currently managed manually in Zendesk (no sync repo yet)

{{% /alert %}}

## Understanding sections

### What are sections

As per [Zendesk](https://support.zendesk.com/hc/en-us/articles/4408845897370-Organizing-knowledge-base-content-in-categories-and-sections#topic_ysj_wtt_zz):

> Sections contain related articles.

Essentially, they are items used to subdivide categories into related groups.

The knowledge center uses a three-level structure:

- **Categories** (top level) - Organize major topic areas, documented on [categories page](/handbook/security/customer-support-operations/zendesk/knowledge-center/categories)
- **Sections** (middle level) - Subdivide categories into related groups, documented on this page
- **Articles** (content level) - Individual help articles, documented on [articles page](/handbook/security/customer-support-operations/zendesk/knowledge-center/articles)

### How we manage sections

We currently manage all sections within Zendesk itself.

**Note:** Section management via sync repos (similar to categories) is planned for future implementation in FY27.

## Current sections in use

- Zendesk Global
  - Under the [About GitLab Support](https://support.gitlab.com/hc/en-us/categories/19831379587100-About-GitLab-Support) category:
    - [Support Pages](https://support.gitlab.com/hc/en-us/sections/360004459140)
  - Under the [Knowledge articles](https://support.gitlab.com/hc/en-us/categories/360002276159-Knowledge-Articles) category:
    - [CI/CD Pipeline & Runner](https://support.gitlab.com/hc/en-us/sections/19926474845852-CI-CD-Pipeline-Runner)
    - [Migrations](https://support.gitlab.com/hc/en-us/sections/19926477110044-Migrations)
    - [Support Pages](https://support.gitlab.com/hc/en-us/sections/360004459140-Support-Pages)
    - [How-To](https://support.gitlab.com/hc/en-us/sections/19926486239772-How-To)
    - [Administrative](https://support.gitlab.com/hc/en-us/sections/19926471791772-Administrative)
    - [Licensing & Subscription](https://support.gitlab.com/hc/en-us/sections/19926470769820-Licensing-Subscription)
    - [Troubleshooting](https://support.gitlab.com/hc/en-us/sections/19926475879196-Troubleshooting)
    - [Errors](https://support.gitlab.com/hc/en-us/sections/19926502520220-Errors)
    - [Performance](https://support.gitlab.com/hc/en-us/sections/19926476335644-Performance)
    - [Upgrades](https://support.gitlab.com/hc/en-us/sections/19926489354268-Upgrades)
    - [Security](https://support.gitlab.com/hc/en-us/sections/19926473238940-Security)
    - [Kubernetes](https://support.gitlab.com/hc/en-us/sections/19926440992668-Kubernetes)
    - [Other Articles](https://support.gitlab.com/hc/en-us/sections/15215649512604-Other-Articles)
    - [Templates](https://support.gitlab.com/hc/en-us/sections/20197250020508-Templates)
- Zendesk US Government
  - Under the [About GitLab Support](https://federal-support.gitlab.com/hc/en-us/categories/37060125978004-About-GitLab-Support)
    - [Support Pages](https://federal-support.gitlab.com/hc/en-us/sections/10593044624020)
  - Under the [Knowledge articles](https://support.gitlab.com/hc/en-us/categories/360002276159-Knowledge-Articles)
    - [Upgrades](https://federal-support.gitlab.com/hc/en-us/sections/37233572862356-Upgrades)
    - [Support Pages](https://federal-support.gitlab.com/hc/en-us/sections/10593044624020-Support-Pages)
    - [CI/CD Pipeline & Runner](https://federal-support.gitlab.com/hc/en-us/sections/37233605456788-CI-CD-Pipeline-Runner)
    - [Errors](https://federal-support.gitlab.com/hc/en-us/sections/37233604397460-Errors)
    - [Migrations](https://federal-support.gitlab.com/hc/en-us/sections/37233603216404-Migrations)
    - [Security](https://federal-support.gitlab.com/hc/en-us/sections/37233602184980-Security)
    - [Performance](https://federal-support.gitlab.com/hc/en-us/sections/37233547873812-Performance)
    - [Troubleshooting](https://federal-support.gitlab.com/hc/en-us/sections/37233516064532-Troubleshooting)
    - [How-To](https://federal-support.gitlab.com/hc/en-us/sections/37233538834324-How-To)
    - [Administrative](https://federal-support.gitlab.com/hc/en-us/sections/37233537790740-Administrative)
    - [Kubernetes](https://federal-support.gitlab.com/hc/en-us/sections/37233537044372-Kubernetes)
    - [Licensing & Subscription](https://federal-support.gitlab.com/hc/en-us/sections/37233526841364-Licensing-Subscription)
    - [All Other Articles](https://federal-support.gitlab.com/hc/en-us/sections/29015014994068-All-Other-Articles)
    - [Templates](https://federal-support.gitlab.com/hc/en-us/sections/37233549693332-Templates)

## Creating a section as a non-admin

For the creation of a section, please create a [Feature Request issue](https://gitlab.com/gitlab-com/gl-security/corp/cust-support-ops/issue-tracker/-/issues/new?description_template=Feature) (as it will require manual intervention by the Customer Support Operations team).

## Editing a section as a non-admin

For the modification of a section, please create a [Feature Request issue](https://gitlab.com/gitlab-com/gl-security/corp/cust-support-ops/issue-tracker/-/issues/new?description_template=Feature) (as it will require manual intervention by the Customer Support Operations team).

## Deleting a section as a non-admin

To request the deactivation of a section, please create a [Feature Request issue](https://gitlab.com/gitlab-com/gl-security/corp/cust-support-ops/issue-tracker/-/issues/new?description_template=Feature) (as it will require manual intervention by the Customer Support Operations team).

## Administrator tasks

{{% alert title="Note" color="primary" %}}

- All sections in this section require `Administrator` level access to Zendesk.

{{% /alert %}}

### Viewing sections in Zendesk

To see the current sections in Zendesk:

1. Navigate to the knowledge center dashboard for the Zendesk instance
   - For the primary brand:
     - [Zendesk Global (production)](https://gitlab.zendesk.com/knowledge/lists/default/1/1?brand_id=3252896)
     - [Zendesk Global (sandbox)](https://gitlab1707170878.zendesk.com/knowledge/lists/default/1/1?brand_id=12510498177436)
     - [Zendesk US Government (production)](https://gitlab-federal-support.zendesk.com/knowledge/lists/default/1/1?brand_id=360002482351)
     - [Zendesk US Government (sandbox)](https://gitlabfederalsupport1585318082.zendesk.com/knowledge/lists/default/1/1?brand_id=360003799392)
   - For the internal brand:
     - [Zendesk Global (production)](https://gitlab.zendesk.com/knowledge/lists/default/1/1?brand_id=22781249167132)
     - [Zendesk Global (sandbox)](https://gitlab1707170878.zendesk.com/knowledge/lists/default/1/1?brand_id=22687153149724)
     - [Zendesk US Government (production)](https://gitlab-federal-support.zendesk.com/knowledge/lists/default/1/1?brand_id=41824350085780)
     - [Zendesk US Government (sandbox)](https://gitlabfederalsupport1585318082.zendesk.com/knowledge/lists/default/1/1?brand_id=41389709130900)
1. Click the `Arrange content` icon on the left side
   - For the primary brand:
     - [Zendesk Global (production)](https://gitlab.zendesk.com/knowledge/arrange/?brand_id=3252896)
     - [Zendesk Global (sandbox)](https://gitlab1707170878.zendesk.com/knowledge/arrange/?brand_id=12510498177436)
     - [Zendesk US Government (production)](https://gitlab-federal-support.zendesk.com/knowledge/arrange/?brand_id=360002482351)
     - [Zendesk US Government (sandbox)](https://gitlabfederalsupport1585318082.zendesk.com/knowledge/arrange/?brand_id=360003799392)
   - For the internal brand:
     - [Zendesk Global (production)](https://gitlab.zendesk.com/knowledge/lists/arrange/?brand_id=22781249167132)
     - [Zendesk Global (sandbox)](https://gitlab1707170878.zendesk.com/knowledge/lists/arrange/?brand_id=22687153149724)
     - [Zendesk US Government (production)](https://gitlab-federal-support.zendesk.com/knowledge/lists/arrange/?brand_id=41824350085780)
     - [Zendesk US Government (sandbox)](https://gitlabfederalsupport1585318082.zendesk.com/knowledge/lists/arrange/?brand_id=41389709130900)
1. Click the name of the category the sections are within

### Creating a section

{{% alert title="Warning" color="warning" %}}

- This should only be done if there is a corresponding request issue (Feature Request, Administrative, Bug, etc.). If one does not exist, you should first create one (and let it go through the standard process before working it).
- **SEO Impact:** Sections affect URL structure, search indexing, and article discoverability. Changing section names or structure can break existing links and impact search engine rankings.
- Exercise caution if you make changes to sections.

{{% /alert %}}

To create a section:

1. [Access the knowledge center](../knowledge-center/#accessing-the-knowledge-center)
1. Click `Add` at the top-right of the page
1. Click `Section`
1. Set the `Source language` (it should currently always be `American English`)
1. Set the `Order articles by` (it should currently always be `Manually`)
1. Set the `Order subsections by` (it should currently always be `Manually`)
1. Set the `Hierarchy` (this is where your new section will live)
1. Set the `Template` (it should currently always be `Default`)
1. Enter the section name
1. Enter a section description (optional)
1. Click `Add` at the top-right of the page

### Editing a section

{{% alert title="Warning" color="warning" %}}

- This should only be done if there is a corresponding request issue (Feature Request, Administrative, Bug, etc.). If one does not exist, you should first create one (and let it go through the standard process before working it).
- **SEO Impact:** Sections affect URL structure, search indexing, and article discoverability. Changing section names or structure can break existing links and impact search engine rankings.
- Exercise caution if you make changes to sections.

{{% /alert %}}

To edit a section:

1. [Navigate to the sections view](#viewing-sections-in-zendesk)
1. Click the three vertical dots to the right of the section in question
1. Click `Edit section`
1. Make the changes you wish to make
1. Click `Update` at the top-right of the page

### Moving sections to a new location

{{% alert title="Warning" color="warning" %}}

- This should only be done if there is a corresponding request issue (Feature Request, Administrative, Bug, etc.). If one does not exist, you should first create one (and let it go through the standard process before working it).
- **SEO Impact:** Sections affect URL structure, search indexing, and article discoverability. Changing section location or structure can break existing links and impact search engine rankings.
- Exercise caution if you make changes to sections.

{{% /alert %}}

To move a section to a different location:

1. [Navigate to the sections view](#viewing-sections-in-zendesk)
1. Click the three vertical dots to the right of the section in question
1. Click `Move to`
1. Select the location you want to move the section to
1. Click `Move`

### Deleting a section

{{% alert title="Danger" color="danger" %}}

- This should only be done if there is a corresponding request issue (Feature Request, Administrative, Bug, etc.). If one does not exist, you should first create one (and let it go through the standard process before working it).
- When you delete a section, all the articles contained in the section (including any translations) are archived.
- Exercise extreme caution in doing this.

{{% /alert %}}

To delete a section:

1. [Navigate to the sections view](#viewing-sections-in-zendesk)
1. Click the three vertical dots to the right of the section in question
1. Click `Edit section`
1. Click `Delete section` at the left-side of the page
1. Click `OK` to confirm the change

## Common issues and troubleshooting

This is a living section that will have items added to it as needed.
