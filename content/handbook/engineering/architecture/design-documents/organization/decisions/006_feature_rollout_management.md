---
owning-stage: "~devops::tenant scale"
title: 'Organizations ADR 006: Feature Rollout Management'
status: accepted
creation-date: "2025-10-01"
authors: [ "@alexpooley" ]
---

## Context

ProtoCells will take time to achieve full feature-parity with the current feature set available on GitLb.com (an issue that affects all platforms).
During this time we will be migrating users from the Legacy Cell and allowing users to sign up directly to the ProtoCell.
This means users will be active on an incomplete system.
We need a way to:

1. **Control feature rollout** so users don't access unsupported features
2. **Block controller/API access** to unavailable features
3. **Block database writes** to tables for unsupported features
4. **Handle exceptions** for partial feature support
5. **Make it transparent** and easy for GitLab Team Members to understand and maintain

## Decision

**Feature Category-based gating** using [GitLab feature categories](https://gitlab.com/gitlab-com/www-gitlab-com/blob/master/data/features.yml).

### Key Insight

GitLab already requires **every endpoint and worker** to declare a `feature_category`:

- Rails controllers
- API endpoints
- Sidekiq workers
- Database tables (in YAML dictionary)
- Background migrations

### Single Source of Truth

We will maintain an Organizations Feature Category YAML that defines which features categories are enabled and in which part of the code (Rails/API/Sidekiq/etc).

All access is denied by default, and GitLab Team Members will need to manually allow functionality.

The format of the YAML is like so:

```yaml
# config/organization_feature_categories.yml
---
# Simple allowlist - these work completely on protocells
fully_supported:
  - source_code_management
  - code_review_workflow
  - continuous_integration

# Partial exceptions - everything else blocked by default
exceptions:
  # Need specific pieces of blocked categories
  team_planning:
    reason: "Issues work, but boards/milestones don't"
    allow_tables:
        - issues
        - issue_assignees
    allow_controllers:
        - IssuesController#show
        - IssuesController#index
        - API::Issues#index
        - API::Issues#show
    allow_graphql_fields:
        - Query.project.issues
        - Query.project.issue
        - Mutation.issueCreate
        - Mutation.issueUpdate
    allow_workers:
        - Issues::CreateWorker
        - Issues::UpdateWorker
        - Issues::CloseWorker
    allow_background_migrations:
        - BackfillIssueAssignees

  # Need table but not the feature
  user_profile:
    reason: "Need users table for auth only"
    allow_tables:
      - users
      - emails
    allow_controllers: []  # No UI/API access

# Core infrastructure - always allowed
infrastructure:
  tables:
    - ar_internal_metadata
    - schema_migrations
    - application_settings
  controllers:
    - ApplicationController
    - HealthController
    - API::Base
```

### Guarding features

The YAML can then be used by a small guard at each endpoint. For example...

**1. Rails Controllers and REST API**

```ruby
# before_action in ApplicationController and API::Base
def check_feature_category_gate
  category = self.class.feature_category_for_action(action_name)

  unless OrganizationFeatureCategories.config.allowed?(category)
    render_blocked(category)
  end
end
```

**2. Database Write Level**

```ruby
# ActiveRecord hook
before_create :check_table_feature_gate

def check_table_feature_gate
  categories = DatabaseDictionary.categories_for_table(self.class.table_name)

  unless OrganizationFeatureCategories.config.table_writable?(table_name, categories)
    raise WriteBlockedError
  end
end
```
```
```

## Consequences

There will be additional burden on GitLab Team Members to enable their features.

Some tooling may need to be created to ease the burden and help manage the process of migrating features to be fully supported.

## Alternatives

## Implementation Notes

