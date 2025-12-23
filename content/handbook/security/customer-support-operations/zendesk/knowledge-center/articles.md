---
title: 'Articles'
description: 'Documentation on Zendesk articles'
date: 2025-12-23
aliases:
- '/handbook/security/customer-support-operations/docs/zendesk/articles/'
- '/handbook/security/customer-support-operations/workflows/zendesk/articles/'
---

{{% alert title="Technical Details" color="primary" %}}

- Deployment type: `Ad-hoc`

{{% /alert %}}

Customer Support Operations does not manage article creation or editing. As such, please see [Global Knowledge Base](/handbook/support/knowledge-base/)

## Understanding articles

### What are articles

Articles are knowledge base items within the Zendesk knowledge center that contain information. The information within can vary greatly, but generally speaking it can be troubleshooting information, in-depth setup guides, etc.

Currently, they are primarily created and managed by the Customer Support team.

The knowledge center uses a three-level structure:

- **Categories** (top level) - Organize major topic areas, documented on [this](../categories/) page
- **Sections** (middle level) - Subdivide categories into related groups, documented on [this](../sections/) page
- **Articles** (content level) - Individual help articles, documented on this page

### What are placements

Placements are settings on an article that determine which sections it belongs to. Being in multiple placements results in the same article being cloned (thus creating a duplicate).

### Requesting the deletion of a placement from an article

To request the deletion of a placement from an article, please create a [Feature Request issue](https://gitlab.com/gitlab-com/gl-security/corp/cust-support-ops/issue-tracker/-/issues/new?description_template=Feature) (as it will require manual intervention by the Customer Support Operations team).

## Administrator tasks

{{% alert title="Note" color="primary" %}}

- All sections in this section require `Administrator` level access to Zendesk.

{{% /alert %}}

### Moving articles to a new location

{{% alert title="Warning" color="warning" %}}

- This should only be done if there is a corresponding request issue (Feature Request, Administrative, Bug, etc.). If one does not exist, you should first create one (and let it go through the standard process before working it).
- **SEO Impact:** Categories affect URL structure, search indexing, and article discoverability. Changing article location or structure can break existing links and impact search engine rankings.
- Exercise caution if you make changes to articles.

{{% /alert %}}

To move an article to a different location:

1. [Access the category containing the sections](#viewing-sections-in-zendesk)
1. Click the name of the section the article is currently under
1. Locate the article in question and click the three vertical dots to the right of the article
1. Click `Move to`
1. Select the location you want to move the article to
1. Click `Move`

### Deleting a placement from an article

{{% alert title="Danger" color="danger" %}}

- This is a permanent action. It cannot be undone. Exercise caution.
- This should only be done if there is a corresponding request issue (Feature Request). If one does not exist, you should first create one (and let it go through the standard process before working it).

{{% /alert %}}

Very rarely, we will be requested to delete a placement from an article. This is done by:

1. [Accessing the knowledge center](../knowledge-center/#accessing-the-knowledge-center)
1. Locate the article in question and click on the title (to open the editor)
1. Locate the placement to delete in the `Placements` panel on the right-hand side of the editor
1. Click the three vertical dots
1. Click `Delete`
1. Click `Delete placement` to confirm the deletion

## Common issues and troubleshooting

This is a living section that will have items added to it as needed.
