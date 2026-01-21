---
title: "Unified Artifact Registry ADR 004: High level database organization"
owning-stage: "~devops::package"
description: "Data tables organization for the registry"
toc_hide: true
---

<!-- Design Documents often contain forward-looking statements -->
<!-- vale gitlab.FutureTense = NO -->

## Context

The Unified Artifact Registry needs a database organization that takes into account:

- **Different access patterns**: Artifact management clients will use their own protocol which is highly different from one format to another.
- **Scalability**: Artifacts storage can quickly go into millions of rows stored.
- **Performance**: Given the two previous points, we still want to maintain fast execution times on read queries which will be the vast majority of the operations.
- **Previous pitfalls**: The current container and package registry data organization is showing some cracks ([example](https://gitlab.com/groups/gitlab-org/-/work_items/16000), [example](https://gitlab.com/groups/gitlab-org/-/epics/9415)) that we will avoid here.

Before diving into the decisions, a few notes on the following schemas. These are mainly for improving the readability given the amount of tables to present.

- This document describes the core tables of the feature. Additional tables will be required for sub-features and are not described here. For example, see [Cleanup tasks](#cleanup-tasks) for background on auxiliary tables needed for blob storage cleanup.
- Table names have been shortened for readability. They will share a common prefix that is not shown here (for example, `artifacts_registry_container_repositories`).
- Throughout this document, `groups` refers to **top-level groups only**. See [ADR-000](000_top_level_groups_as_anchor_point.md) for why the registry anchors to top-level groups rather than Organizations.
- Several common columns, such as primary keys or timestamps, are omitted for clarity.
- All tables will include a `group_id` column as the [Cells sharding key](https://docs.gitlab.com/ee/development/database/multiple_databases/#guidelines-on-choosing-a-sharding-key). This technical constraint for data partitioning is omitted from most table definitions below for clarity. Only the `registries` root table has a logical foreign key to `groups`; all other artifact registry tables reference `registries` through `registry_id`. The `blob_storage_*` tables are an exception and use `group_id` directly for two reasons: (1) deduplication must be enforced at the top-level group scope, requiring `group_id` to check for existing blobs before creating new ones, and (2) the blob storage feature is designed to be reusable outside the Unified Artifact Registry.

## Decisions

We have three areas of data:

- Registry-level tables. The `registries` table is the root entity anchoring the feature to a top-level group. Related tables handle [lifecycle policies settings, rules and access rules](#lifecycle-policies-and-access-rules).
- Artifact format level repositories tables. Here we have the dedicated tables for each format: [Container](#container-repositories), [Maven](#maven-repositories) and [NPM](#node-npm-repositories).
- [Blob storage level tables](#blob-storage). Handles the actual storage metadata.

### Lifecycle Policies and Access Rules

```mermaid
erDiagram
    groups ||--|| registries : "has one"
    registries ||--|| lifecycle_policies : "has one"
    lifecycle_policies ||--o{ lifecycle_rules : "has many"

    groups {
    }

    registries {
        bigint group_id FK "NOT NULL, UNIQUE"
        boolean enabled "NOT NULL, DEFAULT true"
    }

    lifecycle_policies {
        bigint registry_id FK "NOT NULL"
        boolean enabled "NOT NULL"
        boolean soft_delete "NOT NULL, DEFAULT false, true = items can be restored, false = permanent delete"
    }

    lifecycle_rules {
        bigint lifecycle_policies_id FK "NOT NULL"
        string rule_type "NOT NULL, keep_last_downloaded_at, keep_last_n, keep_regex"
        jsonb rule_configuration "NOT NULL"
    }
```

- **groups**: Represents the top-level group that owns and manages all artifact repositories. Defined in GitLab's core schema.
- **registries**: The root table for the Unified Artifact Registry, anchored to a top-level group. The `group_id` has a unique constraint ensuring one registry per top-level group. All other registry tables reference this table through `registry_id`. The `enabled` flag allows disabling the entire registry for a top-level group. Other simple registry-wide settings will live here.
- **lifecycle_policies**: Defines lifecycle management configuration at the registry level, serving as the default policy for all repositories. When enabled, associated lifecycle rules are applied registry-wide. These policies can be [overridden](#repository-level-overrides) by repository-level policies. For example, this contains if a delete is a soft (data still available) or a hard one (data physically removed).
- **lifecycle_rules**: Specifies individual retention and cleanup rules that govern specific artifacts lifecycle behavior at the registry level. These rules apply to all repositories unless [overridden](#repository-level-overrides) at the repository level. The number of lifecycle rules per policy record will be limited to prevent performance degradation during rule evaluation. This is used for users to specify, for example, how long certain artifacts are kept around (for example, Maven snapshots files could be kept for 1 month only).

```mermaid
erDiagram
    registries ||--o{ container_access_rules : "has many"
    registries ||--o{ maven_access_rules : "has many"
    registries ||--o{ npm_access_rules : "has many"

    registries {
    }

    container_access_rules {
        bigint registry_id FK "NOT NULL"
        string action "NOT NULL, publish, download, destroy, overwrite"
        string minimum_access_level "NOT NULL, anonymous, guest, reporter, developer, maintainer, owner"
        string pattern "NOT NULL, regex pattern"
        string target_field "NOT NULL, image or tag"
    }

    maven_access_rules {
        bigint registry_id FK "NOT NULL"
        string action "NOT NULL, publish, download, destroy, overwrite"
        string minimum_access_level "NOT NULL, anonymous, guest, reporter, developer, maintainer, owner"
        string pattern "NOT NULL, regex pattern"
        string target_field "NOT NULL, group_id, artifact_id or version"
    }

    npm_access_rules {
        bigint registry_id FK "NOT NULL"
        string action "NOT NULL, publish, download, destroy, overwrite"
        string minimum_access_level "NOT NULL, anonymous, guest, reporter, developer, maintainer, owner"
        string pattern "NOT NULL, regex pattern"
        string target_field "NOT NULL, package_name, scope or version"
    }
```

- **container_access_rules, maven_access_rules, npm_access_rules**: Defines fine-grained access control policies for operations (publish, download, destroy, overwrite) at the registry level for each artifact type. These rules serve as the default policy for all repositories unless [overridden](#repository-level-overrides) at the repository level. These dictate the backend behavior for the main registry operations done by dependencies management clients.

#### Query examples

- Getting the policy for a given top-level group

  ```sql
  SELECT lp.*
  FROM lifecycle_policies lp
  JOIN registries r ON lp.registry_id = r.id
  WHERE r.group_id = 123;
  ```

- Getting the policy of a given artifact repository

  ```sql
  SELECT *
  FROM container_repository_lifecycle_policies
  WHERE container_repository_lifecycle_policies.container_repository_id = 123;
  ```

- Updating a given policy

  ```sql
  UPDATE lifecycle_policies
  SET soft_delete = false
  WHERE registry_id = (SELECT id FROM registries WHERE group_id = 123);
  ```

- Creating a new lifecycle rule

  ```sql
  INSERT INTO lifecycle_rules (lifecycle_policies_id, rule_type, rule_configuration)
  VALUES (123, 'keep_last_n', '{"count": 10}'::jsonb);
  ```

- Updating a lifecycle rule

  ```sql
  UPDATE lifecycle_rules
  SET rule_configuration = '{"count": 20}'::jsonb
  WHERE id = 123;
  ```

- Destroying a lifecycle rule

  ```sql
  DELETE FROM lifecycle_rules WHERE id = 123;
  ```

- Creating a new access rule

  ```sql
  INSERT INTO container_access_rules (registry_id, action, minimum_access_level, pattern, target_field)
  VALUES ((SELECT id FROM registries WHERE group_id = 123), 'download', 'developer', '^myapp-.*', 'image');
  ```

- Updating an access rule

  ```sql
  UPDATE container_access_rules
  SET minimum_access_level = 'maintainer', pattern = '^myapp-prod-.*'
  WHERE id = 123;
  ```

- Destroying an access rule

  ```sql
  DELETE FROM container_access_rules
  WHERE id = 123;
  ```

#### Repository level overrides

Each repository type ([container](#container-repositories), [maven](#maven-repositories) and [npm](#node-npm-repositories)) will have similarly named tables to provide overrides to the registry-level values. This creates a priority system: Registry (lowest) -> Repository (highest).

```mermaid
erDiagram
    artifact_type_repository ||--|| artifact_type_repository_lifecycle_policies : "has one"
    artifact_type_repository ||--o{ artifact_type_repository_lifecycle_rules : "has many"
    artifact_type_repository ||--o{ artifact_type_repository_access_rules : "has many"

    artifact_type_repository_lifecycle_policies {
        bigint artifact_type_repository_id FK "NOT NULL"
        boolean enabled "NOT NULL"
        boolean soft_delete "NOT NULL, DEFAULT false, true = items can be restored, false = permanent delete"
    }

    artifact_type_repository_lifecycle_rules {
        bigint artifact_type_repository_lifecycle_policies_id FK "NOT NULL"
        string rule_type "NOT NULL, keep_last_downloaded_at, keep_last_n, keep_regex"
        jsonb rule_configuration "NOT NULL"
    }

    artifact_type_repository_access_rules {
        bigint artifact_type_repository_id FK "NOT NULL"
        string action "NOT NULL, publish, download, destroy, overwrite"
        string minimum_access_level "NOT NULL, anonymous, guest, reporter, developer, maintainer, owner"
        string pattern "NOT NULL, regex pattern"
        string target_field "NOT NULL, image or tag"
    }
```

```mermaid
erDiagram
    artifact_type_virtual_repository ||--|| artifact_type_virtual_repository_lifecycle_policies : "has one"
    artifact_type_virtual_repository ||--o{ artifact_type_virtual_repository_lifecycle_rules : "has many"
    artifact_type_virtual_repository ||--o{ artifact_type_virtual_repository_access_rules : "has many"

    artifact_type_virtual_repository_lifecycle_policies {
        bigint artifact_type_virtual_repository_id FK "NOT NULL"
        boolean enabled "NOT NULL"
        boolean soft_delete "NOT NULL, DEFAULT false, true = items can be restored, false = permanent delete"
    }

    artifact_type_virtual_repository_lifecycle_rules {
        bigint artifact_type_virtual_repository_lifecycle_policies_id FK "NOT NULL"
        string rule_type "NOT NULL, keep_last_downloaded_at, keep_last_n, keep_regex"
        jsonb rule_configuration "NOT NULL"
    }

    artifact_type_virtual_repository_access_rules {
        bigint artifact_type_virtual_repository_id FK "NOT NULL"
        string action "NOT NULL, publish, download, destroy, overwrite"
        string minimum_access_level "NOT NULL, anonymous, guest, reporter, developer, maintainer, owner"
        string pattern "NOT NULL, regex pattern"
        string target_field "NOT NULL, image or tag"
    }
```

(`artifact_type` needs to be replaced by `container`, `maven` and `npm` since we have overrides table in each artifact format.)

These tables act in a way as [cascading settings](https://docs.gitlab.com/development/cascading_settings/). Their descriptions are exactly the same as the similarly named tables on the [registry level](#lifecycle-policies-and-access-rules).

### Container Repositories

The challenge in this part is to adhere to the [OCI Distribution Spec v1.1](https://github.com/opencontainers/distribution-spec/blob/main/spec.md).

<!--TODO This link will not live for long since it's an artifact output-->
The approach was heavily inspired by the [GitLab Container Registry schema](https://gitlab.com/gitlab-org/container-registry/-/jobs/12449560500/artifacts/file/db-DAG.png).

```mermaid
erDiagram
    container_repositories ||--o{ container_images : "has many"
    container_images ||--o{ container_blobs : "has many"
    container_images ||--o{ container_manifests : "has many"
    container_images ||--o{ container_manifest_children : "has many"
    container_images ||--o{ container_tags : "has many"
    container_tags ||--|| container_manifests : "has one"
    container_blobs ||--|| blob_storage_attachments : "has one"
    container_manifests ||--o{ container_blobs : "has many"
    container_manifest_relationships ||--|| container_manifests : "has one (parent_id)"
    container_manifest_relationships ||--|| container_manifests : "has one (child_id)"

    container_repositories {
        string name "NOT NULL"
        string visibility "NOT NULL, public, private, internal"
    }

    container_images {
        bigint container_repository_id FK "NOT NULL"
        string name "NOT NULL"
        timestamp soft_deleted_at "nullable"
    }

    container_blobs {
        bigint container_image_id FK "NOT NULL"
        string digest "NOT NULL"
        string media_type "NOT NULL"
        bigint blob_storage_attachment_id FK "NOT NULL"
        timestamp soft_deleted_at "nullable"
    }

    container_manifests {
        bigint container_image_id FK "NOT NULL"
        string digest "NOT NULL"
        string media_type "NOT NULL"
        bigint blob_storage_attachment_id FK "NOT NULL"
        timestamp soft_deleted_at "nullable"
    }

    container_manifest_relationships {
        bigint container_image_id FK "NOT NULL"
        bigint parent_container_manifest_id FK "NOT NULL"
        bigint child_container_manifest_id FK "NOT NULL"
    }

    container_tags {
        bigint container_image_id FK "NOT NULL"
        bigint container_manifest_id FK "NOT NULL"
        string name "NOT NULL"
    }
```

- **container_repositories**: The container of multiple images. Each repository can host multiple images with independent versioning.
- **container_images**: Represents a named container image within a repository (for example, `myapp`, `backend`). The `soft_deleted_at` timestamp records when the image was soft deleted, enabling restoration if needed.
- **container_blobs**: Stores individual content-addressable layers and configuration objects that comprise container images. The `soft_deleted_at` timestamp records when the image was soft deleted, enabling restoration if needed.
- **container_manifests**: Represents the image manifest that describes the configuration and layers for a specific image version. The `soft_deleted_at` timestamp records when the image was soft deleted, enabling restoration if needed.
- **container_manifest_relationships**: Handles Docker manifest lists and OCI indexes (such as for multi-architecture images) where a parent manifest can reference multiple other manifests.
- **container_tags**: Provides human-readable names (for example, `latest`, `v1.2.3`) that point to specific manifests.
- **blob_storage_attachments**: See [Blob storage](#blob-storage) section for details.

The `container_blobs` table does not directly store the container registry physical blobs as other container registry architectures might do. The difference here is that the blob storage is handled in the [blob storage](#blob-storage) tables (along with deduplication and garbage collection). Thus, at the `container_*` level, we simply need to store a reference to a `blob_storage_attachments` record and that's it.

#### Query examples

- Get image by name

  ```sql
  SELECT *
  FROM container_images
  WHERE container_repository_id = 123 AND name = 'myapp/backend';
  ```

- Get blob by digest for a repository id

  ```sql
  SELECT cb.*
  FROM container_blobs cb
  JOIN container_images ci ON cb.container_image_id = ci.id
  WHERE ci.container_repository_id = 123 AND cb.digest = 'sha256:abcd1234...';
  ```

- Get manifest by digest for a repository id

  ```sql
  SELECT cm.*
  FROM container_manifests cm
  JOIN container_images ci ON cm.container_image_id = ci.id
  WHERE ci.container_repository_id = 123 AND cm.digest = 'sha256:efgh5678...';
  ```

### Virtual Container Repositories

```mermaid
erDiagram
    container_virtual_repositories ||--o{ container_virtual_repository_upstreams : "has many"
    container_virtual_repository_upstreams ||--o| container_virtual_remote_upstreams : "has one (optional)"
    container_virtual_repository_upstreams ||--o| container_virtual_local_upstreams : "has one (optional)"
    container_virtual_remote_upstreams ||--o{ container_virtual_remote_cache_entries : "has many"
    container_virtual_local_upstreams ||--o{ container_virtual_local_cache_entries : "has many"
    container_virtual_remote_cache_entries ||--|| blob_storage_attachments : "has one"
    container_virtual_local_cache_entries ||--|| blob_storage_attachments : "has one"

    container_virtual_repositories {
        string name "NOT NULL"
        string visibility "NOT NULL, public, private, internal"
    }

    container_virtual_repository_upstreams {
        bigint container_virtual_repository_id FK "NOT NULL"
        bigint container_virtual_remote_upstream_id FK "nullable, mutually exclusive"
        bigint container_virtual_local_upstream_id FK "nullable, mutually exclusive"
        int position "NOT NULL"
    }

    container_virtual_remote_upstreams {
        string name "NOT NULL"
        string url "NOT NULL"
        string username
        string password
    }

    container_virtual_local_upstreams {
        string name "NOT NULL"
        bigint container_repository_id FK "NOT NULL"
    }

    container_virtual_remote_cache_entries {
        bigint container_virtual_remote_upstream_id FK "NOT NULL"
        bigint blob_storage_attachment_id FK "NOT NULL"
        string relative_path "NOT NULL"
    }

    container_virtual_local_cache_entries {
        bigint container_virtual_local_upstream_id FK "NOT NULL"
        bigint blob_storage_attachment_id FK "NOT NULL"
        string relative_path "NOT NULL"
    }
```

- **container_virtual_repositories**: The virtual repository for container images.
- **container_virtual_repository_upstreams**: The table that joins virtual repositories and upstreams. Each virtual repository has an ordered list of upstreams. Each entry references either a remote upstream or a local upstream (mutually exclusive).
- **container_virtual_remote_upstreams**: Represents a remote upstream registry. Includes URL and credentials to access the external registry.
- **container_virtual_local_upstreams**: Represents a local upstream that references an existing container repository within the same registry.
- **container_virtual_remote_cache_entries**: Represents a cached copy of a file pulled from a remote upstream. Creates a new blob storage attachment.
- **container_virtual_local_cache_entries**: Represents a reference to an artifact from a local upstream. Creates a new blob storage attachment to track this additional use of the existing blob.
- **blob_storage_attachments**: See [Blob storage](#blob-storage) section for details.

#### Query examples

- Create a virtual repository

  ```sql
  INSERT INTO container_virtual_repositories (name, visibility)
  VALUES ('my-virtual-repo', 'private');
  ```

- Create a remote upstream

  ```sql
  INSERT INTO container_virtual_remote_upstreams (name, url, username, password)
  VALUES ('docker-hub', 'https://registry.hub.docker.com', 'myuser', 'mypassword');
  ```

- Create a local upstream

  ```sql
  INSERT INTO container_virtual_local_upstreams (name, container_repository_id)
  VALUES ('internal-repo', 456);
  ```

- Associate a virtual repository with a remote upstream

  ```sql
  INSERT INTO container_virtual_repository_upstreams (container_virtual_repository_id, container_virtual_remote_upstream_id, position)
  VALUES (123, 789, 1);
  ```

- Associate a virtual repository with a local upstream

  ```sql
  INSERT INTO container_virtual_repository_upstreams (container_virtual_repository_id, container_virtual_local_upstream_id, position)
  VALUES (123, 101, 2);
  ```

- Check if a remote cache entry has a given relative path

  ```sql
  SELECT 1 AS one
  FROM container_virtual_remote_cache_entries
  WHERE container_virtual_remote_upstream_id = 789 AND relative_path = 'library/nginx/latest'
  LIMIT 1;
  ```

- Check if a local cache entry has a given relative path

  ```sql
  SELECT 1 AS one
  FROM container_virtual_local_cache_entries
  WHERE container_virtual_local_upstream_id = 101 AND relative_path = 'library/nginx/latest'
  LIMIT 1;
  ```

### Maven Repositories

Maven packages represent a collection of files (`.jar`, `.pom`, `maven-metadata.xml`). Downloading a single Maven package can thus represent between 4 and 15 API requests.

```mermaid
erDiagram
    maven_repositories ||--o{ maven_packages : "has many"
    maven_packages ||--o{ maven_versions : "has many"
    maven_versions ||--o{ maven_files : "has many"
    maven_files ||--|| blob_storage_attachments : "has one"

    maven_repositories {
        string name "NOT NULL"
        string visibility "NOT NULL, public, private, internal"
    }

    maven_packages {
        bigint maven_repository_id FK "NOT NULL"
        string group_id "NOT NULL"
        string artifact_id "NOT NULL"
    }

    maven_versions {
        bigint maven_package_id FK "NOT NULL"
        string version "NOT NULL"
    }

    maven_files {
        bigint maven_version_id FK "NOT NULL"
        bigint blob_storage_attachment_id FK "NOT NULL"
        timestamp soft_deleted_at "nullable"
    }
```

- **maven_repositories**: The container of multiple packages. Each repository can host multiple packages identified by group ID and artifact ID.
- **maven_packages**: Represents a Maven package identified by [its group ID and artifact ID](https://maven.apache.org/pom.html#Maven_Coordinates) (for example, `com.example:myapp`).
- **maven_versions**: Stores individual [versions](https://maven.apache.org/pom.html#Maven_Coordinates) of a Maven package (for example, `1.0.0`, `2.1.3-SNAPSHOT`).
- **maven_files**: Represents individual files within a Maven version. Usually JAR, POM, sources, Javadoc, and checksums files. It can also be auxiliary files used by the registry to improve performance bottlenecks (for example, metadata files).
- **blob_storage_attachments**: See [Blob storage](#blob-storage) section for details.

In the Maven client world, digests (`sha1`, `md5`) [have an important role to play](https://maven.apache.org/resolver/about-checksums.html). We will need them for each file stored. It would be more efficient to store them at the [blob storage blobs table](#blob-storage) since they depend on the file content.

We are not storing the package name, in this case, the group ID and artifact ID, and the version in the same table. The reason is that the UI will access this data by package name. Imagine a tree-like UI where the package name is a folder and opening that one, you have one subfolder for each version. This first request will need to list the folders, package names. Opening a folder will trigger a request to list all subfolders, package versions. Thus, we have two dedicated tables (`maven_packages` and `maven_versions`) to ease this access pattern.

#### Query examples

- Get package version for a given repository id and package name.

  ```sql
  SELECT mv.*
  FROM maven_versions mv
  JOIN maven_packages mp ON mv.maven_package_id = mp.id
  WHERE mp.maven_repository_id = 123 AND mp.group_id = 'com.example' AND mp.artifact_id = 'myapp' AND mv.version = '1.0.0';
  ```

- Get a file given a version id and filename.

  ```sql
  SELECT mf.*
  FROM maven_files mf
  WHERE mf.maven_version_id = 456 AND mf.file_name = 'myapp-1.0.0.jar';
  ```

### Maven Virtual Repositories

```mermaid
erDiagram
    maven_virtual_repositories ||--o{ maven_virtual_repository_upstreams : "has many"
    maven_virtual_repository_upstreams ||--o| maven_virtual_remote_upstreams : "has one (optional)"
    maven_virtual_repository_upstreams ||--o| maven_virtual_local_upstreams : "has one (optional)"
    maven_virtual_remote_upstreams ||--o{ maven_virtual_remote_cache_entries : "has many"
    maven_virtual_local_upstreams ||--o{ maven_virtual_local_cache_entries : "has many"
    maven_virtual_remote_cache_entries ||--|| blob_storage_attachments : "has one"
    maven_virtual_local_cache_entries ||--|| blob_storage_attachments : "has one"

    maven_virtual_repositories {
        string name "NOT NULL"
        string visibility "NOT NULL, public, private, internal"
    }

    maven_virtual_repository_upstreams {
        bigint maven_virtual_repository_id FK "NOT NULL"
        bigint maven_virtual_remote_upstream_id FK "nullable, mutually exclusive"
        bigint maven_virtual_local_upstream_id FK "nullable, mutually exclusive"
        int position "NOT NULL"
    }

    maven_virtual_remote_upstreams {
        string name "NOT NULL"
        string url "NOT NULL"
        string username
        string password
    }

    maven_virtual_local_upstreams {
        string name "NOT NULL"
        bigint maven_repository_id FK "NOT NULL"
    }

    maven_virtual_remote_cache_entries {
        bigint maven_virtual_remote_upstream_id FK "NOT NULL"
        bigint blob_storage_attachment_id FK "NOT NULL"
        string relative_path "NOT NULL"
    }

    maven_virtual_local_cache_entries {
        bigint maven_virtual_local_upstream_id FK "NOT NULL"
        bigint blob_storage_attachment_id FK "NOT NULL"
        string relative_path "NOT NULL"
    }
```

- **maven_virtual_repositories**: The virtual repository for Maven packages.
- **maven_virtual_repository_upstreams**: The table that joins virtual repositories and upstreams. Each virtual repository has an ordered list of upstreams. Each entry references either a remote upstream or a local upstream (mutually exclusive).
- **maven_virtual_remote_upstreams**: Represents a remote upstream Maven repository. Includes URL and credentials to access the external repository.
- **maven_virtual_local_upstreams**: Represents a local upstream that references an existing Maven repository within the same registry.
- **maven_virtual_remote_cache_entries**: Represents a cached copy of a file pulled from a remote upstream. Creates a new blob storage attachment.
- **maven_virtual_local_cache_entries**: Represents a reference to an artifact from a local upstream. Creates a new blob storage attachment to track this additional use of the existing blob.
- **blob_storage_attachments**: See [Blob storage](#blob-storage) section for details.

#### Query examples

- Create a virtual repository

  ```sql
  INSERT INTO maven_virtual_repositories (name, visibility)
  VALUES ('my-virtual-repo', 'private');
  ```

- Create a remote upstream

  ```sql
  INSERT INTO maven_virtual_remote_upstreams (name, url, username, password)
  VALUES ('central', 'https://repo.maven.apache.org/maven2', 'myuser', 'mypassword');
  ```

- Create a local upstream

  ```sql
  INSERT INTO maven_virtual_local_upstreams (name, maven_repository_id)
  VALUES ('internal-repo', 456);
  ```

- Associate a virtual repository with a remote upstream

  ```sql
  INSERT INTO maven_virtual_repository_upstreams (maven_virtual_repository_id, maven_virtual_remote_upstream_id, position)
  VALUES (123, 789, 1);
  ```

- Associate a virtual repository with a local upstream

  ```sql
  INSERT INTO maven_virtual_repository_upstreams (maven_virtual_repository_id, maven_virtual_local_upstream_id, position)
  VALUES (123, 101, 2);
  ```

- Check if a remote cache entry has a given relative path

  ```sql
  SELECT 1 AS one
  FROM maven_virtual_remote_cache_entries
  WHERE maven_virtual_remote_upstream_id = 789 AND relative_path = 'com/example/myapp/1.0.0/myapp-1.0.0.jar'
  LIMIT 1;
  ```

- Check if a local cache entry has a given relative path

  ```sql
  SELECT 1 AS one
  FROM maven_virtual_local_cache_entries
  WHERE maven_virtual_local_upstream_id = 101 AND relative_path = 'com/example/myapp/1.0.0/myapp-1.0.0.jar'
  LIMIT 1;
  ```

### Node (NPM) Repositories

Node packages are basically `.tar.gz` files where each version is a single archive. However, node clients have a richer feature set, for example, the use of distribution tags that we need to handle.

```mermaid
erDiagram
    npm_repositories ||--o{ npm_packages : "has many"
    npm_packages ||--o{ npm_versions : "has many"
    npm_packages ||--o{ npm_tags : "has many"
    npm_versions ||--o{ npm_files : "has many"
    npm_tags ||--|| npm_versions : "has one"
    npm_files ||--|| blob_storage_attachments : "has one"

    npm_repositories {
        string name "NOT NULL"
        string visibility "NOT NULL, public, private, internal"
    }

    npm_packages {
        bigint npm_repository_id FK "NOT NULL"
        string name "NOT NULL"
        string scope "nullable"
    }

    npm_versions {
        bigint npm_package_id FK "NOT NULL"
        string version "NOT NULL"
        jsonb package_json "NOT NULL"
    }

    npm_tags {
        bigint npm_package_id FK "NOT NULL"
        bigint npm_version_id FK "NOT NULL"
        string name "NOT NULL"
    }

    npm_files {
        bigint npm_version_id FK "NOT NULL"
        string file_name "NOT NULL"
        bigint blob_storage_attachment_id FK "NOT NULL"
        timestamp soft_deleted_at "nullable"
    }
```

- **npm_repositories**: The container of multiple packages. Each repository can host multiple packages with optional scopes.
- **npm_packages**: Represents an npm package identified by its name and optional scope (for example, `@myorg/mypackage`).
- **npm_versions**: Stores individual versions of an npm package with embedded package.json metadata.
- **npm_tags**: Provides [NPM distribution tags](https://docs.npmjs.com/cli/v11/commands/npm-dist-tag) (for example, `latest`, `next`, `beta`) that point to specific package versions.
- **npm_files**: Represents the files for an npm package version. These are mainly tarball archives. It can also be auxiliary files used by the registry to improve performance bottlenecks (for example, metadata files).
- **blob_storage_attachments**: See [Blob storage](#blob-storage) section for details.

Similar to [Maven](#maven-repositories), package names and versions are stored in two different tables for the exact same reason.

#### Query examples

- Get all versions given a repository id and package name

  ```sql
  SELECT nv.*
  FROM npm_versions nv
  JOIN npm_packages np ON nv.npm_package_id = np.id
  WHERE np.npm_repository_id = 123 AND np.name = '@myorg/mypackage';
  ```

- Get a file given a version id and a filename

  ```sql
  SELECT nf.*
  FROM npm_files nf
  WHERE nf.npm_version_id = 456 AND nf.file_name = 'mypackage-1.0.0.tgz';
  ```

### Node (NPM) Virtual Repositories

```mermaid
erDiagram
    npm_virtual_repositories ||--o{ npm_virtual_repository_upstreams : "has many"
    npm_virtual_repository_upstreams ||--o| npm_virtual_remote_upstreams : "has one (optional)"
    npm_virtual_repository_upstreams ||--o| npm_virtual_local_upstreams : "has one (optional)"
    npm_virtual_remote_upstreams ||--o{ npm_virtual_remote_cache_entries : "has many"
    npm_virtual_local_upstreams ||--o{ npm_virtual_local_cache_entries : "has many"
    npm_virtual_remote_cache_entries ||--|| blob_storage_attachments : "has one"
    npm_virtual_local_cache_entries ||--|| blob_storage_attachments : "has one"

    npm_virtual_repositories {
        string name "NOT NULL"
        string visibility "NOT NULL, public, private, internal"
    }

    npm_virtual_repository_upstreams {
        bigint npm_virtual_repository_id FK "NOT NULL"
        bigint npm_virtual_remote_upstream_id FK "nullable, mutually exclusive"
        bigint npm_virtual_local_upstream_id FK "nullable, mutually exclusive"
        int position "NOT NULL"
    }

    npm_virtual_remote_upstreams {
        string name "NOT NULL"
        string url "NOT NULL"
        string username
        string password
    }

    npm_virtual_local_upstreams {
        string name "NOT NULL"
        bigint npm_repository_id FK "NOT NULL"
    }

    npm_virtual_remote_cache_entries {
        bigint npm_virtual_remote_upstream_id FK "NOT NULL"
        bigint blob_storage_attachment_id FK "NOT NULL"
        string relative_path "NOT NULL"
    }

    npm_virtual_local_cache_entries {
        bigint npm_virtual_local_upstream_id FK "NOT NULL"
        bigint blob_storage_attachment_id FK "NOT NULL"
        string relative_path "NOT NULL"
    }
```

- **npm_virtual_repositories**: The virtual repository for npm packages.
- **npm_virtual_repository_upstreams**: The table that joins virtual repositories and upstreams. Each virtual repository has an ordered list of upstreams. Each entry references either a remote upstream or a local upstream (mutually exclusive).
- **npm_virtual_remote_upstreams**: Represents a remote upstream npm registry. Includes URL and credentials to access the external registry.
- **npm_virtual_local_upstreams**: Represents a local upstream that references an existing npm repository within the same registry.
- **npm_virtual_remote_cache_entries**: Represents a cached copy of a file pulled from a remote upstream. Creates a new blob storage attachment.
- **npm_virtual_local_cache_entries**: Represents a reference to an artifact from a local upstream. Creates a new blob storage attachment to track this additional use of the existing blob.
- **blob_storage_attachments**: See [Blob storage](#blob-storage) section for details.

#### Query examples

- Create a virtual repository

  ```sql
  INSERT INTO npm_virtual_repositories (name, visibility)
  VALUES ('my-virtual-repo', 'private');
  ```

- Create a remote upstream

  ```sql
  INSERT INTO npm_virtual_remote_upstreams (name, url, username, password)
  VALUES ('npm-registry', 'https://registry.npmjs.org', 'myuser', 'mypassword');
  ```

- Create a local upstream

  ```sql
  INSERT INTO npm_virtual_local_upstreams (name, npm_repository_id)
  VALUES ('internal-repo', 456);
  ```

- Associate a virtual repository with a remote upstream

  ```sql
  INSERT INTO npm_virtual_repository_upstreams (npm_virtual_repository_id, npm_virtual_remote_upstream_id, position)
  VALUES (123, 789, 1);
  ```

- Associate a virtual repository with a local upstream

  ```sql
  INSERT INTO npm_virtual_repository_upstreams (npm_virtual_repository_id, npm_virtual_local_upstream_id, position)
  VALUES (123, 101, 2);
  ```

- Check if a remote cache entry has a given relative path

  ```sql
  SELECT 1 AS one
  FROM npm_virtual_remote_cache_entries
  WHERE npm_virtual_remote_upstream_id = 789 AND relative_path = '@myorg/mypackage/1.0.0/mypackage-1.0.0.tgz'
  LIMIT 1;
  ```

- Check if a local cache entry has a given relative path

  ```sql
  SELECT 1 AS one
  FROM npm_virtual_local_cache_entries
  WHERE npm_virtual_local_upstream_id = 101 AND relative_path = '@myorg/mypackage/1.0.0/mypackage-1.0.0.tgz'
  LIMIT 1;
  ```

### Blob storage

The blob storage data organization has been done under the following assumptions:

- We don't need to handle one-to-many associations to blobs. This is handled by the blob storage clients area. Thus, we only need one-to-one association.
- We need to track how many blob storage clients use a single blob (deduplication) for proper [cleanup handling](#cleanup-tasks).
- Additionally, we might want to track the different origins of each usage for a single blob.

The schema we're presenting here only takes into account the storage side of the data. There might be auxiliary tables required for additional aspects such as metrics, [cleanup](#cleanup-tasks) or [2 phase uploads](003_content_addressable_storage.md#two-phase-upload-strategy-under-evaluation) that are not described here as these parts are still under evaluation.

```mermaid
erDiagram
    blob_storage_attachments ||--|| blob_storage_blobs : "has one"

    blob_storage_attachments {
        bigint group_id FK "NOT NULL"
        bigint blob_storage_id FK "NOT NULL"
    }

    blob_storage_blobs {
        bigint group_id FK "NOT NULL"
        string object_storage_key "NOT NULL"
        bigint attachment_counts
        string sha256 "UNIQUE with group_id"
        string sha1 "UNIQUE with group_id"
        string content_type
        string size
    }
```

- **blob_storage_attachments**: Tracks the usage of a given blob. Each client (Container, NPM or Maven repositories tables) needs to create a record here every time they want to use (create or re-use) a blob record. Each usage _needs_ to have a single record here. For example, two Maven packages having the exact same file should each reference a different attachment record which in turn references the same blob record. The `group_id` column is required for Cells sharding.
- **blob_storage_blobs**: This table lists all file contents (as blobs) that are present on object storage. The object storage key is entirely stored on a dedicated column and not computed every time a blob is used. The `group_id` column scopes deduplication to a top-level group, with unique constraints on `[group_id, sha256]` and `[group_id, sha1]` ensuring blobs are deduplicated within each top-level group.

The blob storage tables use `group_id` directly rather than `registry_id` because the blob storage feature is designed to be reusable outside the Unified Artifact Registry. This allows other features to leverage the same deduplication and storage infrastructure.

### Cleanup tasks

To understand the above approach, it is important to understand the challenges of the blob storage part when it comes to cleanup.

On one side, we can have one or many attachments that are deleted as part of parent objects being destroyed (a package being destroyed or a cleanup policy being executed and removing hundreds of files).

On the other side, we can't simply remove records from the blobs table as they reference a file on object storage. As such, we need a cleanup task that will take the blob record, remove it, and also remove the file on object storage. This can't be done by the database. We need a callback that will be implemented as a background process.

Before handling a blob for destruction, the backend needs to make sure that it's not used anymore by any part (due to deduplication). That's where the attachments table fills a crucial role: it records the usage of a given blob. The cleanup task can simply ask if a `blob_id` is used in the attachments table. If that's a no, then the blob is clear to be removed.

Even though we have `attachment_counts` on the `blob_storage_blobs` table, it's important to not rely on it for the cleanup part. In the past, updating counter introduced [a challenging situation where concurrent updates can fail due to resource contention](https://gitlab.com/gitlab-org/gitlab/-/issues/24469). This problem has been solved by using delayed counters where their value is updated with a delay. As such, they don't necessarily reflect the immediate situation which is not ideal for the cleanup tasks. That is why we need accurate usage tracking and the `blob_storage_attachments` table provides that.

This approach also unlocks a very clear situation for engineers working on each blob storage client: there is nothing to do to delete physical files. It is enough to simply use the database foreign key cascade delete to remove the `blob_storage_attachments` record. From that point, everything else is taken care of by the blob storage part.

This blueprint establishes the high-level database primitives (attachment tracking, blob storage organization) that can enable cleanup processes, but the specific implementation details (triggers, background job logic, performance analysis) are left for later detailed specification work.

### Storage usage calculation

The blob storage schema is designed to make registry-level storage usage calculations and attribution both accurate and efficient:

- Blobs and attachments are scoped to a registry, and deduplication happens **within** a top-level group only (see [ADR-002](002_top_level_group_scoped_storage_deduplication.md)).
- `blob_storage_blobs` has **one row per unique stored blob per registry**: each physical object in object storage is represented once per registry.
- Physical blobs and `blob_storage_blobs` records are cleaned up asynchronously when they lose all attachments (through the [cleanup process](#cleanup-tasks)), so `blob_storage_blobs` only references blobs that are still in use (or pending async deletion). As a result, storage usage queries do not need to filter by attachment counts.

Thus, calculating storage usage for a given registry is a matter of summing the size of its blobs listed in `blob_storage_blobs`.

A separate ADR will describe storage usage calculation and attribution in more detail. This ADR focuses on the database primitives that facilitate those calculations and the rationale behind them.

### Query examples

- Getting a blob given an attachment id

  ```sql
  SELECT bsb.*
  FROM blob_storage_blobs bsb
  JOIN blob_storage_attachments bsa ON bsb.id = bsa.blob_storage_id
  WHERE bsa.group_id = 123 AND bsa.id = 789;
  ```

- Checking for a blob existence by sha256 within a top-level group

  ```sql
  SELECT 1 AS one
  FROM blob_storage_blobs
  WHERE group_id = 123 AND sha256 = 'abcd1234efgh5678...'
  LIMIT 1;
  ```

- Checking for a blob existence by sha1 within a top-level group

  ```sql
  SELECT 1 AS one
  FROM blob_storage_blobs
  WHERE group_id = 123 AND sha1 = 'abcd1234...'
  LIMIT 1;
  ```

- Checking for attachment existence given a blob id

  ```sql
  SELECT 1 AS one
  FROM blob_storage_attachments
  WHERE group_id = 123 AND blob_storage_id = 789
  LIMIT 1;
  ```

## Consequences

### Positive

1. **Data organization tailored to each artifact format**: Using dedicated tables for each artifact format allows us maximum flexibility on the tables organization. We can have any number of additional columns that the format protocol requires. Additional auxiliary tables are not required since we're already using dedicated tables.

2. **Each format data tables will have the related usage pattern**: Each format dedicated tables will receive the usage pattern from the Rest and GraphQL APIs and the related artifact management clients. This provides isolation from the usage patterns of the other formats.

3. **Format related data performance isolation**: A performance bottleneck on a specific artifact format table will not have immediate impact in other formats.

4. **Transparent object storage cleanup**: Since the [object storage cleanup tasks](#cleanup-tasks) is centralized into the [blob storage](#blob-storage) domain, the parent domain (in this case, each format specific domain) doesn't need to handle this part. Additionally, this cleanup is not impacted by how the delete operation happened (single element destruction, bulk destruction, background cleanup policy executing a destruction on a selected set of elements).

5. **Blob storage isolation provides re-usability**: Blob storage tables are not tied to the Unified Artifact Management feature that we describe here. As such, this part can be re-used for file uploads needs in other areas.

6. **Efficient storage accounting**: Registry-scoped deduplication and deduplicated blob records per registry make storage usage queries simple and efficient.

### Negative

1. **Mixed artifact formats data access is more challenging**: Accessing data that mixes the artifact types is more challenging. For example, a page listing all the repositories of all artifact formats under a given registry leads to joining data from multiple tables. This join will not scale well as we add support for more artifact formats. Specialized views may be needed to efficiently support these workflows.

2. **Centralized tables for blob storage**: This brings two downsides. First, we will have a very large amount of rows in these tables. Careful table design is required to handle this situation. Second, an issue with these tables (like a table wide lock) will potentially impact all artifact types.

3. **Per-repository storage attribution requires joins**: Accurate storage usage attribution at the repository level is derived through joins from format-specific tables through `blob_storage_attachments` to `blob_storage_blobs`. This keeps blob storage generic and deduplicated, but adds some complexity compared to denormalized per-repository counters.

4. **Registry root table requires additional joins**: The `registries` table serves as an abstraction layer between the top-level group and the artifact registry tables. Since queries typically enter the system with a `group_id`, accessing registry-level data (lifecycle policies, access rules) requires joining through the `registries` table or using subqueries to resolve the `registry_id` first.

## Alternatives

### Centralize common data

A different approach here could be to store all the common data of the artifact format areas in common and centralized tables.

This would immensely help with the mixed artifact formats data access as it can answer those queries without joining multiple sources together.

This approach has already been used in the [Package Registry feature](https://docs.gitlab.com/user/packages/package_registry/) and at the time of this writing, those common tables have a high amount of rows as expected but also a high number of specialized indexes. Each of these indexes will support an access pattern specific to an artifact format. The amount of indexes being quite high that today, adding a new index, for example if a new format support is added to Package Registry feature, will have more scrutiny and even pushbacks.

Additionally, each artifact format has specific data that needs to be stored (for example, a normalized package name). This specific data can't be stored in common tables since it would create columns used by some rows only. This leads to the creation of several auxiliary tables. Those auxiliary tables will increase the amount of joins required for the access patterns of a given artifact type.

## References

- [ADR-002: Organization-Scoped Storage Deduplication](002_top_level_group_scoped_storage_deduplication.md) - Detailed decision on deduplication scope (organization vs instance-wide)
- [Package Registry common tables decomposition](https://gitlab.com/groups/gitlab-org/-/work_items/16000) - Details the issues faced when storing common artifact related data in central tables.
