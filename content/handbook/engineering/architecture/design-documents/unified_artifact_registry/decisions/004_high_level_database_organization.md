---
title: "Unified Artifact Registry ADR 004: High level database organization"
owning-stage: "~devops::package"
description: "Data tables organization for the registry"
toc_hide: true
---

<!-- Design Documents often contain forward-looking statements -->
<!-- vale gitlab.FutureTense = NO -->

<!--TODO-->
<!--Statistics data where? db or elswhere?-->
<!--View of mixed type repositories, how to implement?-->

## Context

The Unified Artifact Registry needs a database organization that takes into account:

- **Different access patterns**: Artifact management clients will use their own protocol which is highly different from a format to another.
- **Scalability**: Artifacts storage can quickly go into thousands of rows stored.
- **Performance**: Given the two previous points, we still want to maintain fast execution times on read queries which will be the vast majority of the operations.
- **Previous pitfalls**: The current container and package registry data organization is showing some cracks that we will avoid here.

Before diving in the decisions, a few notes on the following schemas. These are mainly for improving the readability given the amount of tables to present.

* Table names have been shortened for readability. They will probably share a common prefix that is not shown here (`artifacts_registry_container_repositories` vs `artifacts_registry_maven_repositories`).
* The presentation have been broken in 5 different areas. They are all connected together.
* Several common columns, such as primary keys or timestamps are ommitted.

## Decisions

We have three areas of data:

- organization levels. These will mostly handle the [lifecycle policies settings, rules and access rules](#lifecycle-policies-and-access-rules).
- artifact format repositories. Here we have the dedicated tables for each format: [Container](#container-repositories), [Maven](#maven-repositories) and [NPM](#node-npm-repositories).
- [blob storage](#blob-storage). Handles the actual data storage.

### Lifecycle Policies and Access Rules

```mermaid
erDiagram
    Organizations ||--|| OrganizationLifecyclePolicies : "has one"
    OrganizationLifecyclePolicies ||--o{ OrganizationLifecycleRules : "has many"
    Organizations ||--o{ OrganizationContainerAccessRules : "has many"
    Organizations ||--o{ OrganizationMavenAccessRules : "has many"
    Organizations ||--o{ OrganizationNPMAccessRules : "has many"

    Organizations {
    }

    OrganizationLifecyclePolicies {
        bigint organization_id FK "NOT NULL"
        boolean enabled "NOT NULL"
        boolean soft_delete "NOT NULL, DEFAULT false, true = items can be restored, false = permanent delete"
    }

    OrganizationLifecycleRules {
        bigint organization_lifecycle_policies_id FK "NOT NULL"
        string rule_type "NOT NULL, keep_last_downloaded_at, keep_last_n, keep_regex"
        jsonb rule_configuration "NOT NULL"
    }

    OrganizationContainerAccessRules {
        bigint organization_id FK "NOT NULL"
        string action "NOT NULL, publish, download, destroy, overwrite"
        string minimum_access_level "NOT NULL, anonymous, guest, reporter, developer, maintainer, owner"
        string pattern "NOT NULL, regex pattern"
        string target_field "NOT NULL, image or tag"
    }

    OrganizationMavenAccessRules {
        bigint organization_id FK "NOT NULL"
        string action "NOT NULL, publish, download, destroy, overwrite"
        string minimum_access_level "NOT NULL, anonymous, guest, reporter, developer, maintainer, owner"
        string pattern "NOT NULL, regex pattern"
        string target_field "NOT NULL, group_id, artifact_id or version"
    }

    OrganizationNPMAccessRules {
        bigint organization_id FK "NOT NULL"
        string action "NOT NULL, publish, download, destroy, overwrite"
        string minimum_access_level "NOT NULL, anonymous, guest, reporter, developer, maintainer, owner"
        string pattern "NOT NULL, regex pattern"
        string target_field "NOT NULL, package_name, scope or version"
    }
```

- **Organizations**: Represents the top-level organizational entity that owns and manages all artifact repositories. Defined in GitLab's core schema.
- **OrganizationLifecyclePolicies**: Defines lifecycle management configuration at the organization level, serving as the default policy for all repositories. When enabled, associated lifecycle rules are applied organization-wide. These policies can be [overridden](#repository-level-overrides) by repository-level policies. For example, this contains if a delete is a soft (data still available) or a hard one (data physically removed).
- **OrganizationLifecycleRules**: Specifies individual retention and cleanup rules that govern specific artifacts lifecycle behavior at the organization level. These rules apply to all repositories unless [overridden](#repository-level-overrides) at the repository level. The number of lifecycle rules per policy record will be limited to prevent performance degradation during rule evaluation. This is used for users to specify, for example, how long certain artifacts are kept around (for example, Maven snapshots files could be kept for a 1 month only).
- **OrganizationContainerAccessRules, OrganizationMavenAccessRules, OrganizationNPMAccessRules**: Defines fine-grained access control policies for operations (publish, download, destroy, overwrite) at the organization level for each artifact type. These rules serve as the default policy for all repositories unless [overridden](#repository-level-overrides) at the repository level. . These dictate the backend behavior for the main registry operations done by dependencies management clients.

#### Repository level overrides

Each repository type ([container](#container-repositories), [maven](#maven-repositories) and [npm](#node-npm-repositories)) will have similarly named table to provide overrides to the organization level values. This creates a priority system: Organization (lowest) -> Repository (highest).

```mermaid
erDiagram
    ArtifactTypeRepository ||--|| ArtifactTypeRepositoryLifecyclePolicies : "has one"
    ArtifactTypeRepository ||--o{ ArtifactTypeRepositoryLifecycleRules : "has many"
    ArtifactTypeRepository ||--o{ ArtifactTypeRepositoryAccessRules : "has many"

    ArtifactTypeRepositoryLifecyclePolicies {
        bigint ArtifactType_repository_id FK "NOT NULL"
        boolean enabled "NOT NULL"
        boolean soft_delete "NOT NULL, DEFAULT false, true = items can be restored, false = permanent delete"
    }

    ArtifactTypeRepositoryLifecycleRules {
        bigint ArtifactType_repository_lifecycle_policies_id FK "NOT NULL"
        string rule_type "NOT NULL, keep_last_downloaded_at, keep_last_n, keep_regex"
        jsonb rule_configuration "NOT NULL"
    }

    ArtifactTypeRepositoryAccessRules {
        bigint ArtifactType_repository_id FK "NOT NULL"
        string action "NOT NULL, publish, download, destroy, overwrite"
        string minimum_access_level "NOT NULL, anonymous, guest, reporter, developer, maintainer, owner"
        string pattern "NOT NULL, regex pattern"
        string target_field "NOT NULL, image or tag"
    }
```

(`ArtifactType` needs to be replaced by `Container`, `Maven` and `Npm` since we have overiddes table in each artifact format.)

These tables act in a way as [cascading settings](https://docs.gitlab.com/development/cascading_settings/). Their descriptions are exactly the same as the similarly named tables on the [organization level](#lifecycle-policies-and-access-rules).

### Container Repositories

The challenge in this part is to adhere to the [OCI Distribution Spec v1.1](https://github.com/opencontainers/distribution-spec/blob/main/spec.md).

<!--TODO This link will not live for long since its an artifact output-->
The approach was heavily inspired by the [GitLab Container Registry schema](https://gitlab.com/gitlab-org/container-registry/-/jobs/12449560500/artifacts/file/db-DAG.png).

```mermaid
erDiagram
    ContainerRepositories ||--o{ ContainerImages : "has many"
    ContainerImages ||--o{ ContainerBlobs : "has many"
    ContainerImages ||--o{ ContainerManifests : "has many"
    ContainerImages ||--o{ ContainerManifestChildren : "has many"
    ContainerImages ||--o{ ContainerTags : "has many"
    ContainerTags ||--|| ContainerManifests : "has one"
    ContainerBlobs ||--|| BlobStorageAttachments : "has one"
    ContainerManifests ||--|| BlobStorageAttachments : "has one"
    ContainerManifestChildren ||--|| ContainerManifests : "has one (parent_id)"
    ContainerManifestChildren ||--|| ContainerManifests : "has one (child_id_id)"

    ContainerRepositories {
        bigint organization_id FK "NOT NULL"
        string name "NOT NULL"
        string visibility "NOT NULL, public, private, internal"
    }

    ContainerImages {
        bigint container_repository_id FK "NOT NULL"
        string name "NOT NULL"
        string path "NOT NULL"
    }

    ContainerBlobs {
        bigint container_image_id FK "NOT NULL"
        string digest "NOT NULL"
        string media_type "NOT NULL"
        bigint blob_storage_attachment_id FK "NOT NULL"
        boolean soft_deleted "NOT NULL"
    }

    ContainerManifests {
        bigint container_image_id FK "NOT NULL"
        string digest "NOT NULL"
        string media_type "NOT NULL"
        bigint blob_storage_attachment_id FK "NOT NULL"
        boolean soft_deleted "NOT NULL"
    }

    ContainerManifestChildren {
        bigint container_image_id FK "NOT NULL"
        bigint parent_container_manifest_id FK "NOT NULL"
        bigint child_container_manifest_id FK "NOT NULL"
    }

    ContainerTags {
        bigint container_image_id FK "NOT NULL"
        bigint container_manifest_id FK "NOT NULL"
        string name "NOT NULL"
    }
```

- **ContainerRepositories**: The container of multiple images. Each repository can host multiple images with independent versioning.
- **ContainerImages**: Represents a named container image within a repository (e.g., `myapp`, `backend`). The `deleted_at` timestamp records when the image was soft deleted, enabling restoration if needed.
- **ContainerBlobs**: Stores individual content-addressable layers and configuration objects that comprise container images.
- **ContainerManifests**: Represents the image manifest that describes the configuration and layers for a specific image version.
- **ContainerManifestChildren**: Handles the multi arch manifests situation where a parent manifest can reference multiple children manifests.
- **ContainerTags**: Provides human-readable names (e.g., `latest`, `v1.2.3`) that point to specific manifests.
- **BlobStorageAttachments**: See [Blob storage](#blob-storage) section for details.

The `ContainerBlob` table is not working the container registry physical blobs as it might do in other container registry architectures. The difference here is that the blob storage is handled, well in the [blob storage](#blob-storage) tables (along with deduplication and garbage collection). Thus, at the `ContainerX` level, we simply need to store a reference to a `BlobStorageAttachments` record and that's it.

### Maven Repositories

Maven packages represent a collection of files (`.jar`, `.pom`, `maven-metadata.xml`). Downloading a single Maven package can thus represent between 4 and 15 API requests.

```mermaid
erDiagram
    MavenRepositories ||--o{ MavenPackages : "has many"
    MavenPackages ||--o{ MavenVersions : "has many"
    MavenVersions ||--o{ MavenFiles : "has many"
    MavenFiles ||--|| BlobStorageAttachments : "has one"

    MavenRepositories {
        bigint organization_id FK "NOT NULL"
        string name "NOT NULL"
        string visibility "NOT NULL, public, private, internal"
    }

    MavenPackages {
        bigint maven_repository_id FK "NOT NULL"
        string group_id "NOT NULL"
        string artifact_id "NOT NULL"
    }

    MavenVersions {
        bigint maven_package_id FK "NOT NULL"
        string version "NOT NULL"
    }

    MavenFiles {
        bigint maven_version_id FK "NOT NULL"
        bigint blob_storage_attachment_id FK "NOT NULL"
        boolean soft_deleted "NOT NULL"
    }
```

- **MavenRepositories**: The container of multiple packages. Each repository can host multiple packages identified by group ID and artifact ID.
- **MavenPackages**: Represents a Maven package identified by [its group ID and artifact ID](https://maven.apache.org/pom.html#Maven_Coordinates) (e.g., `com.example:myapp`).
- **MavenVersions**: Stores individual [versions](https://maven.apache.org/pom.html#Maven_Coordinates) of a Maven package (e.g., `1.0.0`, `2.1.3-SNAPSHOT`).
- **MavenFiles**: Represents individual files within a Maven version. Usually JAR, POM, sources, javadoc and checksums files. It can also be auxiliary files used by the registry to improve performance bottlenecks (for example, metadata files).
- **BlobStorageAttachments**: See [Blob storage](#blob-storage) section for details.

In Maven clients world, digests (`sha1`, `md5`) [have an important role to play](https://maven.apache.org/resolver/about-checksums.html). We will need them for each file stored. It would be more efficient to store them at the [blob storage blobs table](#blob-storage) since they depend on the file content.

We are not storing the package name, in this case, the group ID and artifact ID, and the version in the same table. The reason is that the UI will access this data by package name. Imagine a tree like UI where the package name is a folder and opening that one, you have one subfolder for each version. This first request will need to list the folders, package names. Opening a folder will trigger a request to list all subfolders, package versions. Thus, we have two dedicated tables (`MavenPackages` and `MavenVersions`) to ease this access pattern.

### Node (NPM) Repositories

Node packages are basically `.tar.gz` files where each version is a single archive. However, node clients have a richer feature set, for example, the use of distribution tags that we need to handle.

```mermaid
erDiagram
    NpmRepositories ||--o{ NpmPackages : "has many"
    NpmPackages ||--o{ NpmVersions : "has many"
    NpmPackages ||--o{ NpmTags : "has many"
    NpmVersions ||--o{ NpmFiles : "has many"
    NpmTags ||--|| NpmVersions : "has one"
    NpmFiles ||--|| BlobStorageAttachments : "has one"

    NpmRepositories {
        bigint organization_id FK "NOT NULL"
        string name "NOT NULL"
        string visibility "NOT NULL, public, private, internal"
    }

    NpmPackages {
        bigint npm_repository_id FK "NOT NULL"
        string name "NOT NULL"
        string scope "nullable"
    }

    NpmVersions {
        bigint npm_package_id FK "NOT NULL"
        string version "NOT NULL"
        jsonb package_json "NOT NULL"
    }

    NpmTags {
        bigint npm_package_id FK "NOT NULL"
        bigint npm_version_id FK "NOT NULL"
        string name "NOT NULL"
    }

    NpmFiles {
        bigint npm_version_id FK "NOT NULL"
        string file_name "NOT NULL"
        bigint blob_storage_attachment_id FK "NOT NULL"
        boolean soft_deleted "NOT NULL"
    }
```

- **NpmRepositories**: The container of multiple packages. Each repository can host multiple packages with optional scopes.
- **NpmPackages**: Represents an npm package identified by its name and optional scope (e.g., `@myorg/mypackage`).
- **NpmVersions**: Stores individual versions of an npm package with embedded package.json metadata.
- **NpmTags**: Provides [NPM distribution tags](https://docs.npmjs.com/cli/v11/commands/npm-dist-tag) (e.g., `latest`, `next`, `beta`) that point to specific package versions.
- **NpmFiles**: Represents the files for an npm package version. It's mainly tarball archives. It can also be auxiliary files used by the registry to improve performance bottlenecks (for example, metadata files).
- **BlobStorageAttachments**: See [Blob storage](#blob-storage) section for details.

Similar to [Maven](#maven-repositories), package names and version are stored in two different tables for the exact same reason.

### Blob storage

The blob storage data organization has been done under the following assumptions:

* we don't need to handle one-to-many associations to blobs. This is handled by the blob storage clients area. Thus, we only need one-to-one association.
* we need to track how many blob storage clients use a single blob (deduplication) for proper [cleanup handling](#cleanup-tasks).
* additionaly, we might want to track the different origins of each usage for a single blob.

With the above in mind, we can actually use a really simple approach based on two core tables:

```mermaid
erDiagram
    BlobStorageAttachments ||--|| BlobStorageBlobs : "has one"

    BlobStorageAttachments {
        bigint organization_id FK "NOT NULL"
        bigint blob_storage_id FK "NOT NULL"
    }

    BlobStorageBlobs {
      bigint organization_id FK "NOT NULL"
        string object_storage_key "NOT NULL"
        bigint attachment_counts
        string sha256
        string sha1
        string content_type
        string size
    }
```


- **BlobStorageAttachments**: Tracks the usage of a given blob. Each client (Container, NPM or Maven repositories tables) needs to create a record here everytime they want to use (create or re-use) a blob record. Each usage _needs_ to have a single record here. For example, two Maven packages having the exact same file should each reference a different attachment record which in turn references the same blob record.
- **BlobStorageBlobs**: This table lists all file contents (as blobs) that are present on object storage. The object storage key is entirely stored on a dedicated column and not computed every time a blob is used.

### Cleanup tasks

To understand the above approach, it is important to understand the challenges of the blob storage part when it comes to cleanup.

On one side, we can have one or many attachments that are deleted as part of parent objects being destroyed (a package being destroyed or a cleanup policy being executed and removing hundreds of files).

On the other side, we can't simply remove records from the blobs table as they reference a file on object storage. As such, we need a cleanup task that will take the blob record remove it and also remove the file on object storage. This can't be done by the database. We need a database callback that will be implemented as a background process.

Before handling a blob for destruction, the backend needs to make sure that it's not used anymore by any part (due to deduplication). That's where the attachments table fills a crucial role. The cleanup task can simply ask of a `blob_id` is used in the attachments table. If that's a no, then the blob is clear to be removed.

This approach also unlocks a very clear situation for engineers working on each blob storage client: there is nothing to do to delete physical files. It is enough to simply use the database foreign key cascade delete to remove the `BlobStorageAttachments` record.