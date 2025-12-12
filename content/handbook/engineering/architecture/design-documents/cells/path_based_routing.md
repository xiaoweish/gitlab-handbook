---
stage: core platform
group: Tenant Scale
title: 'Cells: Path-based Routing'
status: accepted
toc_hide: true
---

# Path-based Routing

## Background Context

The Cells architecture shards the single GitLab instance serving under `gitlab.com` into multiple independent GitLab instances serving under the same domain. [The HTTP Router](../http_routing_service.md) is responsible for routing incoming HTTP requests to the correct cells.

[Topology Service](../topology_service.md) contains the routing table storing the routing records. These routing records are also known as claims. The HTTP router needs to identify the target resource of the request in order look up the correct routing records from Topology Service to identify the correct destination cell. The target identifier, or the routing key, can live in different places depending on the request, including the request body, headers or the URL path.

## Scope

Path-based routing focuses exclusively on routing requests based on information in the URL path. For example, routing `gitlab.com/groups/<group-path>` is within scope as the routing key is in the URL path.

HTTP traffic that doesn't contain the routing key in the URL path is out of scope. For example:
- The [GitLab Agent for Kubernetes](https://docs.gitlab.com/user/clusters/agent) uses web sockets to communicate with the server side component in GitLab. This is out of scope as the routing key is not in the URL.
- The [GraphQL API](https://docs.gitlab.com/api/graphql) has a global endpoint at `https://gitlab.com/api/graphql`. This is out of scope as the routing key would be a resource identifier within the query.
  - TODO: Discuss global endpoints, possible breaking changes to some of them.

These endpoints will be handled under different projects.

## Approach

HTTP Router already implements logic for processing URL path matching logic for implementing the [`/-/http_router/version` routing rule](https://gitlab.com/gitlab-org/cells/http-router/-/blob/eaad1fa68e8fbf768a0a3d1a92a1ddb891fa36af/config/ruleset/session_token.json#L2-10). The remaining work is to:

- Identify all paths we need to support. These can be in Rails, or other services such as Workhorse.
- Define exhaustive rules that cover all routable paths.
- Come up with a testing strategy.

### Routes

#### Rails

Rails defines a significant amount of routes. We'll programmatically extract the list of routes defined in Rails, and define rules that cover them.

We can get a list of all unique Rails (non-API) routes by running `rails routes -E | grep URI | awk '{print $3}' | sed 's/(.:format)//g' | grep -E '(:|\*)' | sort --unique`. A subset of the output looks like:

```
/admin/users/:user_id/impersonation_tokens/:id/rotate
/admin/users/:user_id/keys/:id
/dashboard/todos/:id
/embed/*path
/explore/ai-catalog(/*vueroute)
/explore/catalog/*full_path
/explore/projects/topics/:topic_name
/groups/*group_id/-/achievements
/groups/*group_id/-/achievements/:id/edit

```

At the time of writing, this produces 1796 routes to handle. We can further filter this list down to paths that contain path variables with `grep -E '(:|\*)'`. This leaves us with 1296 routes to handle. In practice, there's lots of duplication between the routes. For example, 678 routes begin with `/*namespace_id/:project_id/...`.

```
/*namespace_id/:project_id
/*namespace_id/:project_id/-/:noteable_type/:noteable_id/discussions/:id
/*namespace_id/:project_id/-/:noteable_type/:noteable_id/discussions/:id/resolve
/*namespace_id/:project_id/-/alert_management
/*namespace_id/:project_id/-/alert_management/:id
/*namespace_id/:project_id/-/alert_management/:id/details(/*page)
...
```

As the paths are hierarchical, we'll define routing rules covering only the top-level resources in the URL. This relies on the assumption that all resources that are related to each other exist in the same Organization. Organization is the logical state container, and all state related to an organization always exists on the same cell. The first routable key in this example is `namespace_id`. Since the resource identified by `project_id` is a child resource of the namespace, we know it must live in the same Organization as the namespace, and therefore on the same cell. We can cover all of these paths by matching on the top level namespace's path.

The API routes are not included in the `rails routes` output but can be listed with `bundle exec rake grape:routes`. The handling of the API routes can follow the same approach as other routes. Currently we have 1122 API endpoints but this includes duplicate routes with different HTTP verbs as well. The verb doesn't matter in the routing context, so the actual number of routes to handle is smaller. Below is an example output of the command.

```
PUT /api/:version/projects/:id/wikis/:slug(.:format) - Update a wiki page
DELETE /api/:version/projects/:id/wikis/:slug(.:format) - Delete a wiki page
POST /api/:version/projects/:id/wikis/attachments(.:format) - Upload an attachment to the wiki repository
GET /api/:version/swagger_doc(.:format) - Swagger compatible API description
GET /api/:version/swagger_doc/:name(.:format) - Swagger compatible API description for specific API
```

##### Workhorse

TODO:

- Git routes
- LFS?
- Others?

##### Others?

TODO:

### Rules

Below is an example of a path-based routing rule:

```json
  {
    "id": "01_group_path",
    "match": {
      "type": "path",
      "regex_value": "^/groups/(?<group_path>[^/]+)"
    },
    "action": "classify",
    "classify": {
      "type": "GROUP_PATH",
      "value": "${group_path}"
    }
  },
```

The rule above extracts the group path from the URL, looks up the destination cell from `GROUP_PATH` bucket, and proxies the request there. Notable characteristics of the rule processing:

- The rule covers anything under the `/groups/<group-path>` prefix. The routing is based on the top-level resource only.
- The rule matches anything up to the first forward slash. There's no need to validate the format of the routing key, just route based on it.
- The extracted values should be URL decoded before sending them to Topology Service. This ensures any non-ASCII characters in URLs work as expected.

`*namespace` variable in some paths, such as `/*namespace_id/:project_id` deserves a special mention. The namespace can contain a forward slash if it does not refer to top-level group. For example, `gitlab.com/gitlab-org/cells`. Routing based on the first segment is fine as the child group would be within the same organization. This means we only need claims the paths of top-level namespaces.

#### REST API

The REST API can generally be routed using similar rules as described above. As a special case, it accepts both IDs and paths as resource identifiers. For example:

- https://gitlab.com/api/v4/projects/2009901
- https://gitlab.com/api/v4/projects/gitlab-org%2Fgitaly

The router must identify whether this routing key refers to a value in the `PROJECT_ID` or the `GROUP_PATH` bucket. If the value is only numbers, it can be inferred as a `PROJECT_ID`, and otherwise assumed to be a `GROUP_PATH`. If it is a group path, the value should be URL decoded, and the top-level resource `gitlab-org` extracted for classification.

### Testing Strategy

- TODO: Extract a list of routes from rails, check rules for coverage?
- TODO: Plug HTTP router in front of existing test suites?
