---
stage: core platform
group: Tenant Scale
title: 'Cells: Path-based Routing'
status: accepted
toc_hide: true
---

# Path-based Routing

## Background Context

The Cells architecture shards the single GitLab instance serving under `gitlab.com` into multiple independent GitLab instances serving under the same domain. We call an independent GitLab instance a cell. [The HTTP Router](../http_routing_service.md) is responsible for routing incoming HTTP requests to the correct cells.

[Topology Service](../topology_service.md) contains the routing table storing the routing records. These routing records are also known as claims. The HTTP router needs to identify the target resource of the request in order look up the correct routing records from Topology Service to identify the correct destination cell. The target identifier, or the routing key, can live in different places depending on the request, including the request body, headers or the URL path.

## Scope

Path-based routing focuses exclusively on routing requests based on information in the URL path. For example, routing `gitlab.com/groups/<group-path>` is within scope as the routing key is in the URL path.

HTTP traffic that doesn't contain the routing key in the URL path is out of scope. For example:
- The [GitLab Agent for Kubernetes](https://docs.gitlab.com/user/clusters/agent) uses web sockets to communicate with the server side component in GitLab. This is out of scope as the routing key is not in the URL.
- The [GraphQL API](https://docs.gitlab.com/api/graphql) has a global endpoint at `https://gitlab.com/api/graphql`. This is out of scope as the routing key would be a resource identifier within the query.
  - TODO: Discuss global endpoints, possible breaking changes to some of them. For example, the endpoint can be changed to `https://gitlab.com/api/graphql/o/organization-name` or `https://gitlab.com/o/organization-name/api/graphql`

These endpoints will be handled under different projects.

## Routes

TODO: Add path coverage table.

TODO: Come up with a testing strategy to make sure we covered all paths.
- Extract a list of routes from rails, check rules for coverage?
- Plug HTTP router in front of existing test suites?

### `/-/http_router/version`

HTTP Router already implements logic for processing URL path matching logic for implementing the [`/-/http_router/version` routing rule](https://gitlab.com/gitlab-org/cells/http-router/-/blob/eaad1fa68e8fbf768a0a3d1a92a1ddb891fa36af/config/ruleset/session_token.json#L2-10).

### Rails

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

#### REST API

The REST API can generally be routed using similar rules as described above. As a special case, it accepts both IDs and paths as resource identifiers. For example:

- https://gitlab.com/api/v4/projects/2009901
- https://gitlab.com/api/v4/projects/gitlab-org%2Fgitaly

The router must identify whether this routing key refers to a value in the `PROJECT_ID` or the `GROUP_PATH` bucket. If the value is only numbers, it can be inferred as a `PROJECT_ID`, and otherwise assumed to be a `GROUP_PATH`. If it is a group path, the value should be URL decoded, and the top-level resource `gitlab-org` extracted for classification.

### Workhorse

TODO:

- Git routes
- LFS?
- Others?

## Assumptions

### We can move top-level groups between organizations

### A user belongs to an organization

### Assumptions about claiming behavior

When we create an organization, we create an ORGANIZATION_ID claim and a PATH claim.
When we create a top-level group, we create a GROUP_ID claim and a PATH claim.
When we create a user, we create a USER_ID claim and a PATH claim.
When we create a non top-level group, we only create a GROUP_ID claim.
When we create a project, we only create a PROJECT_ID claim.

#### Example

Let's say we created:
- An organization o1 in cell-1
- A group g1 under o1
- A group g2 under g1
- A project p1 under g1
- An organization o2 in cell-2
- An user u1 in o2

Here's what the `claims` table should look like:
| bucket_type     | bucket_value | subject_type | cell_id |
|-----------------|--------------|--------------|---------|
| ORGANIZATION_ID | <o1.id>      | ORGANIZATION | 1       |
| PATH            | <o1.path>    | ORGANIZATION | 1       |
| GROUP_ID        | <g1.id>      | GROUP        | 1       |
| PATH            | <g1.path>    | GROUP        | 1       |
| GROUP_ID        | <g2.id>      | GROUP        | 1       |
| PROJECT_ID      | <p1.id>      | PROJECT      | 1       |
| ORGANIZATION_ID | <o2.id>      | ORGANIZATION | 2       |
| PATH            | <o2.path>    | ORGANIZATION | 2       |
| USER_ID         | <u1.id>      | USER         | 2       |
| PATH            | <u1.path>    | USER         | 2       |

Notice how we didn't create a PATH claim for g2 and p1.

## Routing Rules

```json
[
  {
    "id": "o_prefix",
    "action": "classify",
    "classify": {
      "type": "PATH",
      "value": "${organization_path}"
    },
    "match": {
      "type": "path",
      "regex_value": "^/o/(?<organization_path>[^/]+)"
    }
  },
  {
    "id": "groups_prefix",
    "action": "classify",
    "classify": {
      "type": "PATH",
      "value": "${group_path}"
    },
    "match": {
      "type": "path",
      "regex_value": "^/groups/(?<group_path>[^/]+)"
    }
  },
  {
    "id": "api_groups",
    "action": "classify",
    "classify": {
      "type": "GROUP",
      "value": "${group_id}"
    },
    "match": {
      "type": "path",
      "regex_value": "^/api/v4/groups?/(?<group_id>[^/]+)",
      "excluded": {
        "group_id": ["import"]
      }
    }
  },
  {
    "id": "api_projects",
    "action": "classify",
    "classify": {
      "type": "PROJECT",
      "value": "${project_id}"
    },
    "match": {
      "type": "path",
      "regex_value": "^/api/v4/projects/(?<project_id>[^/]+)",
      "excluded": {
        "project_id": [
          "import",
          "import-relation",
          "remote-import",
          "remote-import-s3",
          "user",
        ]
      }
    }
  },
  {
    "id": "api_users",
    "action": "classify",
    "classify": {
      "type": "USER",
      "value": "${user_id}"
    },
    "match": {
      "type": "path",
      "regex_value": "^/api/v4/users/(?<user_id>[^/]+)"
    }
  },
  {
    "id": "no_reserved_prefix",
    "action": "classify",
    "classify": {
      "type": "PATH",
      "value": "${top_level_path}"
    },
    "match": {
      "type": "path",
      "regex_value": "^/(?<top_level_path>[^/]+)",
      "excluded": {
        "top_level_path": [
          "-",
          ".well-known",
          "404.html",
          "422.html",
          "500.html",
          "502.html",
          "503.html",
          "admin",
          "api",
          "apple-touch-icon.png",
          "assets",
          "dashboard",
          "deploy.html",
          "explore",
          "favicon.ico",
          "favicon.png",
          "groups",
          "health_check",
          "help",
          "import",
          "jwt",
          "login",
          "o",
          "oauth",
          "profile",
          "projects",
          "public",
          "robots.txt",
          "s",
          "search",
          "sitemap",
          "sitemap.xml",
          "sitemap.xml.gz",
          "slash-command-logo.png",
          "snippets",
          "unsubscribes",
          "uploads",
          "users",
          "v2"
        ]
      }
    }
  }
]
```
TODO: Update the explanation of the above rules

The rule above extracts the group path from the URL, looks up the destination cell from `GROUP_PATH` bucket, and proxies the request there. Notable characteristics of the rule processing:

- The rule covers anything under the `/groups/<group-path>` prefix. The routing is based on the top-level resource only.
- The rule matches anything up to the first forward slash. There's no need to validate the format of the routing key, just route based on it.
- The extracted values should be URL decoded before sending them to Topology Service. This ensures any non-ASCII characters in URLs work as expected.

`*namespace` variable in some paths, such as `/*namespace_id/:project_id` deserves a special mention. The namespace can contain a forward slash if it does not refer to top-level group. For example, `gitlab.com/gitlab-org/cells`. Routing based on the first segment is fine as the child group would be within the same organization. This means we only need claims the paths of top-level namespaces.

## Topology Service

When Topology Service receives a classify request of type:
- `PATH`, the value is the top level path. It will search for a `PATH` claim with the matching value.
- `GROUP`, `PROJECT`, or `USER`, the value is the resource id. It will search for a resource claim with the matching value.

## Example of workflows

Let's take the same [example](#example) from above.

### Example 1

#### User sends this request to Router

```shell
curl -X GET \
router.com/o/<o1.path>/<g1.path>/<p1.path>/-/tree/main
```

#### Router matches the request with a rule

The request gets matched with rule `o_prefix`.

#### Router sends this request to Topology Service

```shell
curl -X POST \
     -H "Content-Type: application/json" \
     -d '{"type":"PATH","value":<o1.path>}' \
     topology.com/v1/classify
```

#### Topology Service queries `claims` table.

Topology Service searches claim table for row with bucket_type=PATH and bucket_value=<o1.path>

### Example 2

#### User sends this request to Router

```shell
curl -X GET \
router.com/groups/<g1.path>/<g2.path>/-/work_items
```

#### Router matches the request with a rule

The request gets matched with rule `groups_prefix`.

#### Router sends this request to Topology Service

```shell
curl -X POST \
     -H "Content-Type: application/json" \
     -d '{"type":"PATH","value":<g1.path>}' \
     topology.com/v1/classify
```

#### Topology Service queries `claims` table.

Topology Service searches claim table for row with bucket_type=PATH and bucket_value=<g1.path>

### Example 3

#### User sends this request to Router

```shell
curl -X GET \
router.com/api/v4/groups/<g1.id>/-/debian_distributions
```

#### Router matches the request with a rule

The request gets matched with rule `api_groups`.

#### Router sends this request to Topology Service

```shell
curl -X POST \
     -H "Content-Type: application/json" \
     -d '{"type":"GROUP","value":<g1.id>}' \
     topology.com/v1/classify
```

#### Topology Service queries `claims` table.

Topology Service searches claim table for row with bucket_type=GROUP and bucket_value=<g1.id>

### Example 4

#### User sends this request to Router

```shell
curl -X GET \
router.com/api/v4/users/<u1.id>/-/starred_projects
```

#### Router matches the request with a rule

The request gets matched with rule `api_projects`.

#### Router sends this request to Topology Service

```shell
curl -X POST \
     -H "Content-Type: application/json" \
     -d '{"type":"PROJECT","value":<p1.id>}' \
     topology.com/v1/classify
```

#### Topology Service queries `claims` table.

Topology Service searches claim table for row with bucket_type=PROJECT and bucket_value=<p1.id>

### Example 5

#### User sends this request to Router

```shell
curl -X GET \
router.com/api/v4/users/<u1.id>/-/starred_projects
```

#### Router matches the request with a rule

The request gets matched with rule `api_users`.

#### Router sends this request to Topology Service

```shell
curl -X POST \
     -H "Content-Type: application/json" \
     -d '{"type":"USER","value":<u1.id>}' \
     topology.com/v1/classify
```

#### Topology Service queries `claims` table.

Topology Service searches claim table for row with bucket_type=USER and bucket_value=<u1.id>

### Example 6

#### User sends this request to Router

```shell
curl -X GET \
router.com/<g1.path>/<p1.path>/-/tree/main
```

#### Router matches the request with a rule

The request gets matched with rule `no_reserved_prefix`.

#### Router sends this request to Topology Service

```shell
curl -X POST \
     -H "Content-Type: application/json" \
     -d '{"type":"PATH","value":<g1.path>}' \
     topology.com/v1/classify
```

#### Topology Service queries `claims` table.

Topology Service searches claim table for row with bucket_type=PATH and bucket_value=<g1.path>

### Example 7

#### User sends this request to Router

```shell
curl -X GET \
router.com/<u1.path>
```

#### Router matches the request with a rule

The request gets matched with rule `no_reserved_prefix`.

#### Router sends this request to Topology Service

```shell
curl -X POST \
     -H "Content-Type: application/json" \
     -d '{"type":"PATH","value":<u1.path>}' \
     topology.com/v1/classify
```

#### Topology Service queries `claims` table.

Topology Service searches claim table for row with bucket_type=PATH and bucket_value=<u1.path>
