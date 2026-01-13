---
title: "Unified Artifact Registry ADR 006: High level API organization"
owning-stage: "~devops::package"
description: "Decision on the API endpoints organization for the registry"
toc_hide: true
---

## Context

The Unified Artifact Registry requires a comprehensive API design with the following constraints:

1. **Two API categories**: Management APIs to interact with registry concepts, and Artifact Management Client APIs that follow strict specifications to be used by specific clients.
1. **Follow the database data organization**: The API endpoints are organized by artifact format, matching the database schema (see [ADR-004](004_high_level_database_organization.md)) where repositories have format-specific tables and fields. This one-to-one mapping simplifies implementation by avoiding complex multi-format abstractions and enables format-specific optimizations.

All API endpoints will be mounted to a base URL and common prefix which, among other things, will contain other metadata on the API such as the version. These will be determined during implementation. The specifications in this document omit this base path for readability.

### API Classification

The API surface is divided into two distinct categories which have different rules:

1. **Management APIs**: REST and GraphQL APIs for CRUD operations on registry concepts (organizations, repositories, artifacts, policies, etc.)
   - Authentication: GitLab's standard REST/GraphQL authentication
   - Purpose: UI, automation scripts, administrative tools
   - Format: JSON responses with standard GitLab API patterns

2. **Artifact Management Client APIs**: Protocol-specific APIs implementing industry-standard specifications
   - Authentication: Protocol-specific (Bearer tokens for OCI, Basic auth for Maven, etc.)
   - Purpose: Native client compatibility (`docker`, `npm`, `mvn` commands)
   - Format: Protocol-specific responses (OCI Distribution Spec, Maven Repository Layout, NPM Registry API)

This is true for both repository types: local and virtual. Thus, in total, we have four sets of API endpoints.

### Formats dedicated API endpoints

Most routes are dedicated to a specific format, allowing higher flexibility in endpoints organization and customization of the returned structure.

### URL Structure Design

All Management API routes follow this principle: **routes will not go deeper than 2 conceptual levels**. This means that if the URL uses a uniquely identifiable concept ID (such as `:repository_id`, `:rule_id`, `:package_id` or `:image_id`), then that route is a standalone/top-level one rather than deeply nested route. This design choice aims to achieve the shortest possible URLs while maintaining good readability.

For example:

- Reading a list of container repositories: `GET /organizations/:organization_id/container/repositories` (under the parent route)
- Creating a new container repository: `POST /organizations/:organization_id/container/repositories` (under the parent route)
- Reading/updating/deleting a container repository: `GET/PUT/DELETE /container/repositories/:repository_id` (top-level route using the target concept identifier)

### Human-Friendly URLs

While this document uses resource identifiers (`:repository_id`), there have been requests to support human-friendly identifiers (repository and artifact names) that work across both UI and client protocols. This possibility is not detailed in this document.

## API Organization

### Management APIs

Management APIs use GitLab [Rest API authentication](https://docs.gitlab.com/api/rest/authentication/).

**Note:** `:format` represents artifact format (`container`, `maven`, or `npm`).

#### Organization level APIs

- `GET /organizations/:organization_id/repositories` - List all repositories in an organization (mixed types)
- `GET /organizations/:organization_id/:format/repositories` - List all repositories of a specific format in an organization
- `GET /organizations/:organization_id/:format/virtual/repositories` - List all virtual repositories of a specific format in an organization

- `GET /organizations/:organization_id/statistics` - Get storage and download statistics for the organization level

- `GET /organizations/:organization_id/lifecycle_policy` - Get the lifecycle policy for the organization level
- `PUT /organizations/:organization_id/lifecycle_policy` - Update the lifecycle policy for the organization level

- `GET /organizations/:organization_id/lifecycle_policy/rules` - Get the lifecycle policy rules for the organization level
- `POST /organizations/:organization_id/lifecycle_policy/rules` - Create a lifecycle policy rule for the organization level
- `PUT /organizations/lifecycle_rules/:rule_id` - Update a lifecycle policy rule for the organization level
- `DELETE /organizations/lifecycle_rules/:rule_id` - Delete a lifecycle policy rule for the organization level

- `GET /organizations/:organization_id/access_rules` - List access control rules for the given organization
- `POST /organizations/:organization_id/access_rules` - Create an access control rule for the given organization
- `PUT /organizations/access_rules/:rule_id` - Update an access control rule for the given organization
- `DELETE /organizations/access_rules/:rule_id` - Delete an access control rule for the organization level

#### Repositories level General APIs

In this section, `:repository_type` can be either `repositories` (for local repositories) or `virtual/repositories` (for virtual repositories).

**Repository Management:**

- `POST /organizations/:organization_id/:format/:repository_type` - Create a repository

- `GET /:format/:repository_type/:repository_id` - Get repository details
- `PUT /:format/:repository_type/:repository_id` - Update a repository
- `DELETE /:format/:repository_type/:repository_id` - Delete a repository

- `GET /:format/:repository_type/:repository_id/statistics` - Get repository storage and download statistics

**Virtual Repository Management:**

- `GET /organizations/:organization_id/:format/virtual/upstreams` - List all virtual upstreams for an organization
- `GET /:format/virtual/repositories/:repository_id/upstreams` - List upstreams for the given virtual repository
- `POST /:format/virtual/repositories/:repository_id/upstreams` - Add an upstream to a virtual repository
- `GET /:format/virtual/upstreams/:upstream_id` - Get virtual upstream details
- `GET /:format/virtual/upstreams/:upstream_id/statistics` - Get virtual upstream storage and download statistics
- `PATCH /:format/virtual/upstreams/:upstream_id` - Update a virtual upstream
- `DELETE /:format/virtual/upstreams/:upstream_id` - Delete a virtual upstream

- `POST /:format/virtual/repository_upstreams` - Associate an existing virtual upstream with a virtual repository
- `DELETE /:format/virtual/repository_upstreams/:id` - Disassociate an upstream from a virtual repository
- `GET /:format/virtual/upstreams/:id/cache_entries` - List remote cache entries for the given virtual upstream
- `DELETE /:format/virtual/upstreams/:id/cache_entries/:cache_entry_id` - Delete a specific remote cache entry
- `DELETE /:format/virtual/upstreams/:id/cache` - Delete all remote cache entries for a given virtual upstream

**Repository/Virtual Repository - Lifecycle Policies:**

- `GET /:format/:repository_type/:repository_id/lifecycle_policy` - Get the lifecycle policy for the repository
- `PUT /:format/:repository_type/:repository_id/lifecycle_policy` - Update the lifecycle policy for the repository

- `GET /:format/:repository_type/:repository_id/lifecycle_policy/rules` - Get the lifecycle policy rules for the repository
- `POST /:format/:repository_type/:repository_id/lifecycle_policy/rules` - Create a lifecycle policy rule for the repository
- `PUT /:format/lifecycle_rules/:rule_id` - Update a lifecycle policy rule
- `DELETE /:format/lifecycle_rules/:rule_id` - Delete a lifecycle policy rule

**Repository/Virtual Repository - Access Control:**

- `GET /:format/:repository_type/:repository_id/access_rules` - List access control rules for the repository
- `POST /:format/:repository_type/:repository_id/access_rules` - Create an access control rule for the repository
- `PUT /:format/access_rules/:rule_id` - Update an access control rule
- `DELETE /:format/access_rules/:rule_id` - Delete an access control rule

#### Repositories level Format specific APIs

**Containers-specific - Images:**

For container repositories, artifacts are called "images":

- `GET /container/repositories/:repository_id/images` - List images in a container repository
- `GET /container/images/:image_id` - Get image details, including the list of manifests and the list of blobs
- `GET /container/images/:image_id/statistics` - Get image storage, usage and download statistics
- `DELETE /container/images/:image_id` - Delete an image (soft or hard delete)
- `DELETE /container/images` - Delete images in bulk
- `PUT /container/images/:image_id/quarantine` - Quarantine the given image

**Container-specific - Image Tags:**

- `GET /container/images/:image_id/tag/:tag/statistics` - Get tag storage, usage and download statistics
- `DELETE /container/images/:image_id/tag/:tag` - Delete an image tag
- `DELETE /container/images/:image_id/tags` - Delete a set of image tags

**Maven/NPM-specific - Packages:**

- `GET /:format/repositories/:repository_id/packages` - List packages in a repository
- `GET /:format/packages/:package_id` - Get package details
- `GET /:format/packages/:package_id/statistics` - Get package storage, usage and download statistics
- `DELETE /:format/packages/:package_id` - Delete a package (soft or hard delete)
- `DELETE /:format/packages` - Delete packages in bulk
- `PUT /:format/packages/:package_id/quarantine` - Quarantine the given package
- `GET /:format/packages/:package_id/versions` - List versions for the given package

**Maven/NPM-specific - Package Versions:**

- `GET /:format/versions/:version_id` - Get version details
- `GET /:format/versions/:version_id/statistics` - Get package version storage, usage and download statistics
- `DELETE /:format/versions/:version_id` - Delete a version (soft or hard delete)
- `DELETE /:format/versions` - Delete versions in bulk
- `GET /:format/versions/:version_id/files` - List files for the given version

**NPM-specific - Distribution Tags:**

- `GET /npm/packages/:package_id/tags` - List tags for the given package
- `GET /npm/tags/:tag_id` - Get tag details
- `GET /npm/tags/:tag_id/statistics` - Get tag storage, usage and download statistics
- `DELETE /npm/tags/:tag_id` - Delete a tag

**Maven/NPM-specific - Package Files:**

- `GET /:format/files/:file_id` - Get file details
- `GET /:format/files/:file_id/download` - Download a file
- `DELETE /:format/files/:file_id` - Delete a file (soft or hard delete)

### Artifact Management Client APIs

#### Container

Implements [OCI Distribution Spec v1.1](https://github.com/opencontainers/distribution-spec/blob/main/spec.md). Authentication: [Bearer token](https://docs.docker.com/reference/api/registry/auth/).

- `GET /v2/` - Check API version and registry implementation
- `GET /v2/_catalog` - List repositories in registry (scope limited to organization)
- `GET /v2/:name/manifests/:reference` - Get manifest (reference can be tag or digest)
- `HEAD /v2/:name/manifests/:reference` - Check manifest existence
- `PUT /v2/:name/manifests/:reference` - Upload manifest
- `DELETE /v2/:name/manifests/:reference` - Delete manifest (by digest or tag reference)
- `DELETE /v2/:name/manifests/:tag` - Delete a specific tag
- `GET /v2/:name/blobs/:digest` - Download blob
- `HEAD /v2/:name/blobs/:digest` - Check blob existence
- `DELETE /v2/:name/blobs/:digest` - Delete blob
- `POST /v2/:name/blobs/uploads/` - Initiate blob upload
- `PATCH /v2/:name/blobs/uploads/:uuid` - Upload blob chunk
- `PUT /v2/:name/blobs/uploads/:uuid?digest=:digest` - Complete blob upload
- `DELETE /v2/:name/blobs/uploads/:uuid` - Cancel blob upload
- `POST /v2/:name/blobs/uploads/?digest=:digest` - Upload complete blob in single request
- `GET /v2/:name/tags/list` - List all tags in repository
- `GET /v2/:name/tags/list?n=100&last=tag_name` - Paginated tag listing
- `GET /v2/:name/referrers/:digest` - List artifacts/attestations referencing a manifest
- `GET /v2/:name/referrers/:digest?artifactType=<type>` - Filter referrers by artifact type

Parameter `:name` can have two formats:

- `repositories/:repository_id/:image_name` to interact with objects from a container repository.
- `virtual/repositories/:repository_id/:image_name` to interact with objects from a container virtual repository.

#### Maven

Implements [Maven Repository Layout](https://maven.apache.org/repositories/layout.html). Authentication: Basic auth or custom HTTP headers.

- `GET /maven/:repository_id/*path/:file_name` - Download a package file from a maven repository
- `PUT /maven/:repository_id/*path/:file_name` - Upload a package file to a maven repository

- `GET /maven/virtual/:repository_id/*path/:file_name` - Download a package file from a maven virtual repository

#### NPM

Implements [NPM Registry API](https://github.com/npm/registry/blob/main/docs/REGISTRY-API.md). Authentication: Bearer token.

For NPM repositories:

- `GET /npm/:repository_id/:package_name` - Get package metadata
- `PUT /npm/:repository_id/:package_name` - Publish a package
- `GET /npm/:repository_id/:package_name/-/:file_name` - Download a package file
- `GET /npm/:repository_id/-/v1/dist-tags/:package_name` - List dist-tags for a package
- `POST /npm/:repository_id/-/v1/dist-tags/:package_name/:tag` - Create or update a dist-tag
- `DELETE /npm/:repository_id/-/v1/dist-tags/:package_name/:tag` - Delete a dist-tag
- `GET /npm/:repository_id/-/v1/security/audits/quick` - Quick security audit
- `POST /npm/:repository_id/-/npm/v1/security/advisories/bulk` - Bulk security advisories

For NPM virtual repositories:

- `GET /npm/virtual/:repository_id/:package_name` - Get package metadata
- `GET /npm/virtual/:repository_id/:package_name/-/:file_name` - Download a package file
- `GET /npm/virtual/:repository_id/-/v1/dist-tags/:package_name` - List dist-tags for a package
- `GET /npm/virtual/:repository_id/-/v1/security/audits/quick` - Quick security audit

## Consequences

### Positive

- **Clear separation of concerns**: Management APIs and Client APIs have distinct purposes, authentication mechanisms, and target audiences, reducing confusion and enabling independent evolution
- **Consistent URL patterns**: The 2-level depth rule ensures predictable, learnable URL structures across all artifact types
- **Shorter, more readable URLs**: Top-level routes for identifiable resources avoid deeply nested paths like `/organizations/:org_id/repositories/:repo_id/packages/:package_id`
- **Future extensibility**: The design pattern easily accommodates additional package formats (PyPI, NuGet, Helm, etc.) without architectural changes. Management and Client APIs can evolve independently based on their respective requirements

### Negative

- **Dual authentication systems**: Maintaining two authentication approaches (GitLab standard + protocol-specific) increases implementation and testing complexity
- **Human-friendly URLs**: The 2-level depth rule has a heavy restriction of using identifiers. Human-friendly URLs could challenge this design choice which means that they will require a different URL structure.
