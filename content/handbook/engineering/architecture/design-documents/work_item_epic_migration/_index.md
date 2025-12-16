---
title: WorkItem Epic Migration
status: implemented
creation-date: "2025-09-22"
authors: [ "@nicolasdular" ]
coaches: [ ]
dris: [ "@nicolasdular" ]
owning-stage: "~devops::plan"
participating-stages: []
toc_hide: true
---


{{< engineering/design-document-header >}}

## Summary

To unify issues and epics within one [work item framework](/development/work_items/), we migrated the existing epics into work items.
Issues are only on the project level and use the `issues` table. Epics, on the other hand, are on the group level and have their own tables for most features.
Since issues are the foundation of work items, we migrated all epics to the `issues` table and served them through the work item API.
This was accomplished with zero downtime for our users and no breaking changes to the existing APIs.

## Motivation

The work item framework aims to unify all work-tracking entities (issues, epics, incidents, requirements, test cases, etc.) into a single, flexible, and extensible system.

While epics shared some abstractions with `Issuable`, their distinct storage and API endpoints meant that any new features or improvements to work items would require parallel development and maintenance for both issues and epics. This created:

* **Increased Development Overhead:** Features had to be implemented twice, once for issues and once for epics, leading to duplicated effort and potential inconsistencies.
* **Inconsistent User Experience:** Users encountered different behaviors and limitations depending on whether they were interacting with an issue or an epic, even for conceptually similar operations.
* **Complex Data Model:** Maintaining two separate, yet related, data models for work-tracking entities added complexity to the database schema and application logic.
* **Limited Flexibility:** The rigid separation hindered the ability to easily introduce new work item types or to allow for more fluid transitions between different types (e.g., promoting an issue to an epic).

Migrating epics to the `issues` table and serving them through the work item API was a crucial step towards achieving the vision of a unified work item framework. This migration aimed to:

* **Reduce Technical Debt:** Consolidate data models and application logic, simplifying future development and maintenance.
* **Improve Feature Velocity:** Enable new work item features to be built once and apply to all relevant work item types, including epics.
* **Enhance User Experience:** Provide a more consistent and unified experience for users interacting with different work item types.
* **Lay Foundation for Future Expansion:** Pave the way for integrating other work-tracking entities and introducing new, custom work item types seamlessly.

### Goals

* Serve epics through the work item API
* Safe rollout with option to revert to legacy behavior if issues arise
* Zero downtime
* Data consistency
* No breaking changes to the APIs

## Design and implementation details

The migration was organized into 5 separate workstreams:

1. Work item and epic feature parity
2. Epic to work item syncing
3. Backfilling epic data to work items
4. Hybrid sync
5. Cleanup legacy epic code and remove bi-directional syncing

The feature parity and backfilling data from epics to work item tables was a straightforward process.
We therefore only focus on epic to work item syncing, hybrid syncing, and cleanup.

### Epic and work item syncing

Epic: https://gitlab.com/groups/gitlab-org/-/epics/12738

Before backfilling the `epics` to the `issues` table, we implemented a system that syncs epic data to work items.
This was not a 1:1 mapping as some features were implemented differently.

From the `epics` table:

| Epic |  Work Item Table | Comment |
|--------|--------|--|
| id | -  | We added an `issue_id` column to the `epics` table to find the legacy epic's work item. This means that every epic gets a work item ID. |
| iid | `issues` | Since issues are not stored in groups, we kept the same `iid` on the `issues` table to be unique in combination with the `namespace_id`. |
| cached_markdown_version | - | This is auto-generated when the new work item is created. |
| assignee_id | -| We never enabled assignees for epics as a feature. |
| parent_id | `work_item_parent_links` | We synced this together with `relative_position` on the `work_item_parent_links` table using the `work_item_parent_id` column. |
| relative_position | - | We synced this together with `parent_id` on the `work_item_parent_links` table using the `relative_position` column. |
| title_html | `issues` | Directly synced |
| description_html | `issues` | Directly synced |
| external_key | `issues` | Synced, but later removed as `external_key` was never used. |
| color | `work_item_colors` | Migrated to the `work_item_colors` table  |
| group_id | `issues` | Field is called `namespace_id` at issues table |
| title | `issues` | Directly synced |
| description | `issues` | Directly synced |
| author_id | `issues` | Directly synced |
| updated_by_id | `issues` | Directly synced |
| last_edited_by_id | `issues` | Directly synced |
| last_edited_at | `issues` | Directly synced |
| created_at | `issues` | Directly synced |
| updated_at | `issues` | Directly synced |
| closed_by_id | `issues` | Directly synced |
| closed_at | `issues` | Directly synced |
| state_id | `issues` | Directly synced |
| confidential | `issues` | Directly synced |
| lock_version | - | Not necessary to sync. See [the issue](https://gitlab.com/gitlab-org/gitlab/-/issues/439716) for more information. |
| total_opened_issue_weight | - | No need to sync - only used to store cached counts not yet implemented |
| total_closed_issue_weight | - | No need to sync - only used to store cached counts not yet implemented |
| total_opened_issue_count | - | No need to sync - only used to store cached counts not yet implemented |
| total_closed_issue_count | - | No need to sync - only used to store cached counts not yet implemented |
| start_date_sourcing_epic_id | `work_item_dates_sources`| Synced to `work_item_dates_sources.start_date_sourcing_work_item_id` |
| due_date_sourcing_epic_id | `work_item_dates_sources`| Synced to `work_item_dates_sources.due_date_sourcing_work_item_id` |
| start_date | `work_item_dates_sources`| Synced to `work_item_dates_sources.start_date` |
| end_date | `work_item_dates_sources`| Synced to `work_item_dates_sources.due_date` |
| start_date_sourcing_milestone_id | `work_item_dates_sources`| Synced to `work_item_dates_sources.start_date_sourcing_milestone_id` |
| due_date_sourcing_milestone_id | `work_item_dates_sources`| Synced to `work_item_dates_sources.due_date_sourcing_milestone_id` |
| start_date_fixed | `work_item_dates_sources`| Synced to `work_items.start_date_fixed` and `work_item_dates_sources.start_date_fixed` |
| due_date_fixed | `work_item_dates_sources`| Synced to `work_items.due_date_fixed` and `work_item_dates_sources.due_date_fixed` |
| start_date_is_fixed | `work_item_dates_sources`| Synced to `work_item_dates_sources.start_date_is_fixed` |
| due_date_is_fixed | `work_item_dates_sources`| Synced to `work_item_dates_sources.due_date_is_fixed` |

In addition to the epics table, we also added foreign keys to sync the following tables:

* `related_epic_links` to `issue_links`
  * `related_epic_link.issue_link_id` FK to ensure that every `related_epic_link` has an `issue_link` record
* `epic_issues` to `work_item_parent_links`
  * `epic_issues.work_item_parent_link_id` FK to ensure that every `epic_issue` record has a `work_item_parent_link` record.

#### Bi-directional syncing

If we had synced (and backfilled) all data from epics to work items and had used the work item frontend, we would have run into the following downsides:

1. All APIs (including the epic REST API) would need to be rewritten to use the new work item data instead of the epic data. This would be a large effort before users could benefit from the new frontend.
2. With just syncing epic data to work item data, we would write only to the work item tables after the rollout. This would mean that a rollback in the case of a bug to the legacy experience would not be possible.

This was the reason why we decided to bi-directionally sync epics and work items.
We synced all the attributes from the `issues` table where the `work_item_type` is `Epic` back to the correlating `epics` record. We also synced every `issue_links` and `work_item_parent_links` table back to the corresponding epic tables (`related_epic_links` and `epic_issues`/`epics.parent_id`).

This allowed us to roll out and roll back whenever needed without touching any existing epic APIs. The syncing was implemented in the epic and work item services within transactions to guarantee data consistency.

```mermaid
flowchart BT
    REST["Public<br/>REST API"]
    GraphQL["Public<br/>GraphQL API"]
    Internal["Internal<br/>API"]

    subgraph Data["Data Layer"]
        Epic["Epic"]
        WorkItem["Work item"]
        Epic <-->|sync| WorkItem
    end

    REST -->|read/write| Epic
    REST -->|read/write| WorkItem
    GraphQL -->|read/write| Epic
    GraphQL -->|read/write| WorkItem
    Internal -->|read/write| WorkItem
```

#### Hybrid sync

Some features were implemented for epics and issues under the Issuable abstraction. They also used the same tables underneath:

* `resource_label_events`
* `sent_notifications`
* `resource_state_events`
* `description_versions`
* `award_emoji`
* `events`
* `subscriptions`
* `notes`
* `label_links`

Since the tables and logic were already shared, we avoided a backfill and syncing from epics to work items. Since we could relate every epic with its work item (and vice versa),
we used UNION queries for these associations. For example:

```sql
CREATE TABLE notes (
    note text,
    noteable_type character varying, -- Either 'Epic', 'Issue', 'MergeRequest' ...
    project_id bigint,
    noteable_id bigint, -- Either the `epics.id`, `issues.id`, `merge_requests.id`
    namespace_id bigint,
    --- reduced the amount of columns for improved readability.
);
```

To read from both tables, we introduced `UnifiedAssociations` concerns to override the fetching of the associated models in Active Record.
So the `has_many :notes` for a work item or epic would look something like this in an SQL query, assuming the `issues.id` is `12345` and the `epics.id` is `6789`:

```sql
SELECT "notes".* FROM (
  (SELECT "notes".* FROM "notes" WHERE "notes"."noteable_id" = 12345 AND "notes"."noteable_type" = 'Issue')
  UNION
  (SELECT "notes".* FROM "notes" WHERE "notes"."noteable_id" = 6789 AND "notes"."noteable_type" = 'Epic')
)
```

This approach allowed us to roll out all the features from the tables above without syncing or a backfill (initially).
Once we only write to these tables with the `type = 'Issue'`, we can backfill all the data (migrating the `_id` and `type` from 'Epic' to 'Issue'). Then we can start reading only data for a given work item and no longer need to perform the UNION query.

### Cleanup legacy epic code and remove bi-directional syncing

After syncing and backfilling, we were able to use the work item API in the frontend. However, we still have the epic REST and GraphQL APIs to support. We can't remove the REST API, but we're able to deprecate and remove the GraphQL API with major releases.

The goal is to remove the bi-directional sync and start reading and writing only from and to the work item tables. The `epics`, `related_epic_links`, and `epic_issues` tables should eventually only be a reference to their correlating work item table.

The plan is to:

1. Build adapters to write through work items first (work items become the source of truth)
2. Switch epic APIs over to read from work items
3. Remove syncing from work items to epics
4. Delete epic data, but keep IDs for API references

#### Adapters

The syncing from work items to epics already works in the services. We can therefore start using only the work item services while still reading from the epic. To reduce the risk of breaking something, the approach was to keep all the internal epic service APIs but just transform the parameters and call the work item services underneath.

```ruby
# Epic API
post ':id/(-/)epics/:epic_iid/epics' do
  # Before
  ::Epics::CreateService.new(
    group: user_group, current_user: current_user, params: create_params
  ).execute

  # After
  ::WorkItems::LegacyEpics::CreateService.new(
    group: user_group, current_user: current_user, params: create_params
  ).execute
end
```

```ruby
# Epic to work item adapter

module WorkItems
  module LegacyEpics
    class CreateService
      # Keep all parameters the same
      def initialize(group:, perform_spam_check: true, current_user: nil, params: {})
        @transformed_params = transform_params
      end

      def execute
        # We could feature-flag this and use the old service when the feature flag is disabled
        result = ::WorkItems::CreateService.new(transformed_params).execute
        transform_result(result)
      end
    end
  end
end
```

This had two advantages:

1. We were able to feature-flag the rollout and can safely roll back to use the old service.
2. We were able to reuse all legacy epic tests and check if they still pass with the work item service underneath.

#### The final architecture

Eventually, we can start reading only from the work item and present the data as an epic to the APIs.
The `epics` table will only contain the `id` for reference purposes and only link to its correlating work item via the `issue_id`.
We need to keep creating these `id`s on the `epics` table until we remove the REST API v4. After that, we can completely delete the `epics` table and all its references.

```mermaid
flowchart BT
    subgraph APIs["APIs"]
        REST["Public<br/>REST API"]
        GraphQL["Public<br/>GraphQL API"]
    end

    subgraph Presenter["Legacy epic to work item"]
        EpicPresenter["Work item as epic presenter"]
        LegacyServices["LegacyEpics::[Service]<br/>(transforms params)"]
    end

    WorkItemServices["Work item services"]

    subgraph Data["Data Layer"]
        Epic["Epic (id, issue_id)"]
        WorkItem["Work item"]
    end

    WorkItemServices -->|sync| Epic
    WorkItemServices -->|write| WorkItem

    REST -->|read| EpicPresenter
    GraphQL -->|read| EpicPresenter
    REST -->|write| LegacyServices
    GraphQL -->|write| LegacyServices
    LegacyServices -->|write| WorkItemServices
    EpicPresenter -->|read| WorkItemFinder
    WorkItemFinder -->|read| WorkItem
```
