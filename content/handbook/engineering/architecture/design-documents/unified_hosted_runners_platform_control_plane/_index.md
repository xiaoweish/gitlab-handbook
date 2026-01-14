---
title: Unified Hosted Runners Platform Control Plane
status: proposed
creation-date: "2025-12-17"
authors: [ "@tmaczukin" ]
coaches: [ ]
dris: [ "@tmaczukin" ]
owning-stage: "~team::Runners Platform"
toc_hide: true
---

<!-- vale gitlab.FutureTense = NO -->

{{< engineering/design-document-header >}}

## Summary

This work is a subset of the broader
[Unified Hosted Runners Platform](https://gitlab.com/groups/gitlab-com/gl-infra/-/epics/1611)
initiative, specifically part of
[Block 0: Design and Foundation](https://gitlab.com/groups/gitlab-com/gl-infra/ci-runners/-/work_items/2).

This document proposes the design of the Control Plane for the new Unified
Hosted Runners Platform. When implemented, the Control Plane will become the
single source of truth about the platform configuration and state.

## Glossary

| Term                        | Description                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |
|-----------------------------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| shard                       | A specific configuration of a hosted runner. It may be a specific offering (like our `saas-linux-small-amd64` runners for GitLab.com) or a configuration dedicated for a specific customer (like the GitLab Dedicated Runners).<br/>A shard is a totally independent entity and covers the definition of the cloud infrastructure that powers the runners, configuration of the runner managers (with all their runner workers) and references Runner Authentication Tokens from their workers.                                                                                                                                                                                                                                                                    |
| shard replica               | It's a physical deployment of the shard - so the group of cloud resources configured to host a runner manager and job execution environment required by its workers.<br/>Usually a single runner manager is not enough to handle expected load. And even for the smallest workloads, we need High Availability capable setup to meet our SLAs. THerefore, each shard has at least two replicas (each one being configured in exactly same way, but all being totally independent from each other). The Control Plane configuration defines the number of replicas for each of the shards and their provisioning is fully automated.<br/>A separated automation that updates replicas count up or down depending on saturation analysis may be added in the future. |
| runner manager              | It's a cloud instance or a Kubernetes Pod with the GitLab Runner process. It's provisioned within the shard replica and it uses the provided `config.toml` that defines its configuration.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| GitLab Runner process       | GitLab Runner process is the hearth of GitLab CI/CD jobs execution. This is the thing that requests CI/CD jobs from GitLab, manages their execution and reports the results back. A single GitLab Runner process may define one or more runner workers, each being connected to a specific GitLab instance with a specific Runner Authentication Token.                                                                                                                                                                                                                                                                                                                                                                                                            |
| runner worker               | Runner worker (represented in `config.toml` file by the `[[runners]]` section) is a dedicated part of the GitLab Runner process responsible for handling a single job execution configuration for a given registered runner entity.<br/>A runner worker is configured to talk with only a single GitLab URL using a single Runner Authentication token which reflects a specific registered runner entity at that GitLab Instance. This worker has also a single, specific configuration of how the jobs should be executed (e.g., through a `Docker Autoscaler` executor configured to autoscale a dedicated ephemeral Linux instance and run the job within Docker containers on that instance).                                                                 |
| `config.toml`               | It's a text file in TOML format, provisioned on the runner manager (on the VM or within the container in K8S Pod) that contains all details about the GitLab Runner process and its workers configurations.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |
| registered runner entity    | It's the "runner" as seen by the GitLab user. Technically, it's an entity of the `ci_runners` table in GitLab's database. It can be created as an `instance`, `group` or `project` type, defining the base access level for this runner. Users then may use some features of GitLab CI/CD to chose on what runners they want to run jobs.<br/>>Registered runner entity contains few configuration details that are stored in GitLab's database and are needed for job scheduling purpose. A registered runner entity is created through UI or API and the creation ends with printing (this one time only!) the Runner Authentication Token that uniquely represents this runner in the API calls.                                                                |
| Runner Authentication Token | A token representing the specific, unique registered runner entity on a given GitLab instance. It's used to authenticate runner requests through API.<br/>**It's a highly sensitive secret**, as whoever holds it can "impersonate" the given registered runner entity, getting access to all projects that opted-in to use this runner.<br/>It should be handled with special care, stored in secure locations and never shared with third parties (including the users of GitLab Dedicated for whom a dedicated, independent runner is provisioned).                                                                                                                                                                                                             |

## Motivation

Last year
[we did a deep dive](https://gitlab.com/gitlab-com/gl-infra/ci-runners/hosted-runners-mgmt/-/blob/master/docs/design/summary.md)
into the history and state of the existing Runners Platform, listing all pain
points that make day-to-day maintenance complicated and hard and that limits
our capabilities in scaling the platform beyond today's needs.

Next [we've formed the initial design](https://gitlab.com/gitlab-com/gl-infra/ci-runners/hosted-runners-mgmt/-/blob/master/docs/design/README.md)
of the new platform version, which today we call Unified Hosted Runners
Platform,
as it aims to unify all Hosted Runners offerings that GitLab provides today
(GitLab.com Linux, Windows and MacOS runners; Dedicated Runners).

With this design we've defined several requirements that the Unified Hosted
Runners Platform needs to fulfill. Few of these requirements form the idea
of the Control Plane we're proposing with this document.

For easier access, let's list these requirements here as well.

### Abstracted configuration

Configuration of the Unified Hosted Runners Platform should be defined in an
abstracted way that doesn't enforce any specific provisioning implementation.

Whether we will decide to go fully with Kubernetes, use a mixed Kubernetes and
Fleeting approach or go just with the Fleeting approach - the way how we
describe platform configuration should not change.

Whether we will want to manage runner registrations through Terraform, some
custom APIs integration or a mix of several methods - the way how we describe
platform configuration should not change.

Configuration defined in the Control Plane should describe the expected state
of the platform. Further automations - within the Control Plane or external,
triggered by the Control Plane - should then use this description to plan
and execute provisioning steps that will adjust the real state of the platform
to the described one.

While the Control Plane, as everything, will evolve in time, abstracted way of
configuring the platform should allow us to decouple configuration from the
provisioning methods. Allowing us to adjust the mechanics of maintaining the
platform with no or minimal impact on the configuration structure and syntax,
making it easier for everyone to learn and follow the expected state definition.

#### Multi-tenancy

The abstracted way of configuration should support multi tenancy (different
configurations for different customers; several workers within a single
shard, etc.) out of the box.

#### Reduction of code repetition

It should also support modularity and provide a way to reduce code and
configuration repetition - even with the independent configurations for
separate tenants, only some details will be unique and a lot of the
configuration can and should be extracted to a common place.

#### Support for automation

Configuration of the platform will be stored in form of text files in a
dedicated repository. But we should structure it in a way, that automatic
updates to its content will be possible.

Such automation will be needed in cases like GitLab Cells, when each newly
created Cell may want to require a specific runner configuration to become
available for it, or for Dedicated users, who already do request Dedicated
Hosted Runners through a specific UI platform and, at least initially, we
will want to preserve this user experience even though provisioning of the
runners will be replaced by the Unified Hosted Runners Platform.

#### Support for self-servicing of parts of the configuration

There are aspects of the platform configuration that are in interest of other
teams. For example, our FinOps team is interested in having specific labels
added to resources created by the platform in the clouds we use. Or we may
have a specific runner configuration that is provided for a specific team
at GitLab, and the team may be interested in having control over some details
of the configuration.

The way how we will define the Control Plane configuration should allow us to
extract such things to separate files/directories which we can next cover
with specific [Code Owners](https://docs.gitlab.com/user/project/codeowners/)
rules, allowing these teams to manage the configuration they are interested
in.

This will reduce delays and amount of requests that the Runners Platform
engineers need to handle, while clearly separating what can be
self-serviced and what is crucial for the platform enough, to get people
with required domain knowledge involved into the review process.

### One project to rule them all

Today configuration of the Hosted Runners Platform (or rather platforms, as
we manage few of them and they are totally separated) is divided into several
places.

For the Control Plane of the Unified Hosted Runners Platform we will create
a single project with a Git repository where the abstracted configuration
will be stored and maintained.

This will allow us to maintain the platform using the GitOps approach, following
the Merge Request Reviews process well established at GitLab and using
GitLab CI/CD to trigger provisioning automations (even if those will be
managed through their dedicated projects).

Change management process will then look as follows:

1. A change in configuration is introduced by opening a Merge Request
   and pushing commits that re-shape the expected state of the platform.

1. A standard review -> update -> approve -> merge process is used to get the
   changes merged to the main branch of the repository.

   The review/merge process should be integrated with
   [change-lock](https://gitlab.com/gitlab-com/gl-infra/change-lock)
   to prevent deployments during freeze periods.
   See [PCL guide](https://gitlab-org.gitlab.io/release/docs/release_manager/pcl-guide/).

1. Once the change is merged, the main branch of the Control Plane repository
   defines the expected state of the platform. GitLab CI/CD Pipeline is
   triggered from the merge commit, which next triggers the needed provisioning
   steps.

### Fully automated provisioning

As noted in the
[One project to rule them all requirement](#one-project-to-rule-them-all),
merging the Control Plane configuration change should be the only manual step
in the configuration change process.

The merge commit should start a Gitlab CI/CD Pipeline that will drive the
automated provisioning process. Further, nested steps of this process may
require manual action (like starting a manual job in a different pipeline),
but ideally we should avoid them if possible.

The GitLab CI/CD Pipeline and further automations should be designed in a way,
that re-running an old job pointing old Control Plane repository SHA should
either fail as soon as it discovers that it's not the newest SHA or should
always use the newest SHA to define the expected platform state, no matter
from what SHA the pipeline is executed.

**In no circumstances a re-run of an old job, especially when made by mistake,
should cause unexpected and unwanted reverts in the platform state!**

If a revert of a buggy configuration is needed, it should be always driven by
a dedicated Merge Request, that reverts past change and is merged **as a new
state at the top of the main branch**, to always have the (current state
of the main branch representing the expected state of the platform.

### Shards and runner registrations management

A shard is a specific configuration of a runner, forming a specific offering or
provided for a specific tenant.

For the shard to be available, it needs to have at least one runner worker
that is connected with a specific GitLab instance through a Runner
Authentication Token. And to get the token, we first need to go through
a process called Runner Registration.

Control Plane will be responsible for managing all of that. In it, we will
describe shards configurations, definitions of runner registrations and
will connect both sides with workers defined in a given shard using a given
Runner Authentication Token.

We should always manage a single token for a given usage, for example:

- a `linux-small-amd64` offering for GitLab.com, that's available for all
  GitLab.com users, should be registered as **a single `instance_type` runner**
  on GitLab.com.
- a `gitlab-org` configuration that's part of the `private` offering
  for our own engineering should be registered as **a single
  `group_type` runner** in the `gitlab-org` group and separately as
  **a single `instance_type` runner**  on dev.gitlab.org.

If for any reason - providing High Availability or reaching saturation limits -
the shard will need to be scaled horizontally, all replicas should use the same
tokens for their respective workers.

Control Plane's configuration should contain all details about the Registered
Runner and should be directly responsible for managing the registrations.
It should be done in a way, that the Control Plane would frequently compare the
defined registrations with the state in their respective GitLab endpoints and
should provision updates if anything was manually changed on the GitLab side.

**Control Plane will be the only place allowed to define runner configuration -
both on the GitLab (Registered Runner entities) and GitLab Runner (`config.toml`
files) sides!**

As the Runner Authentication Tokens are powerful secrets - giving their holders
power to "impersonate" the given runner and therefore access to all projects
that opted into using these runners, Control Plane must make sure that they are
properly secured.

Once received in the registration process, these tokens should be stored in
our Vault instance. The secret path should be next presented in the
configuration rendered from the abstracted configuration and the provisioning
mechanism that will render a given `config.toml` file should be responsible for
reading the given token from Vault and placing it into the configuration file.

Adding support for using Vault for tokens directly in GitLab Runner is out of
the scope of this design, but it's something we should initiate to improve
the security even more in the future.

## Proposal

The Control Plane for the Unified Hosted Runners Platform is hosted
as a project located at
https://ops.gitlab.net/gitlab-com/gl-infra/ci-runners/hosted-runners-mgmt/.
There will be a read-only mirror of this project at
https://gitlab.com/gitlab-com/gl-infra/ci-runners/hosted-runners-mgmt/.

Because the project describes details about infrastructure configuration
and - in case of Dedicated Runners - linking to specific customers, access to
the project is limited to only GitLab team members, by setting the
project access level to `private`.

We will use [Code Owners](https://docs.gitlab.com/user/project/codeowners/) to
further limit access by defining who can make merge decisions.

The project is built from five parts:

1. JSONNET libraries, providing re-usable modules (at different levels of
   abstraction) which are used to build the final configuration.

1. JSONNET files defining shard configurations, runner registrations
   and linking between both parts.

1. GitLab CI/CD configuration rendering the JSONNET code into JSON files,
   that is the Single Source of Truth of the platform state.

1. GitLab CI/CD configuration that is responsible for automating the
   runner registration.

1. GitLab CI/CD configuration that is responsible for triggering the
   further provisioning steps in dedicated projects.

### Not in the scope of this proposal

The sole purpose of the Control Plane is to abstract the configuration platform
and separate it from the provisioning details.

Therefore, we will not describe how provisioning is implemented apart from the
runner registrations, which is directly in Control Plane's responsibility.

Our design will end with defining steps that allow us to trigger further
provisioning automation, forming a sort of interface between the Control Plane
and the rest of the platform mechanisms.

The way how we will use the generated JSON files to manage creation of
cloud projects, configuring them and deploying resources in them to provision
needed shard replicas and make the platform working is not in scope of this
design document and will be covered with further designs.

## Design and implementation details

### Why JSON?

We want the configuration rendered by the Control Plane to be abstracted and
disconnected from any specific provisioning configuration.

From the Control Plane perspective, we don't know and are not interested in what
technology will be used to provision specific parts of the shard replicas, what
processes will be used to run that provisioning nor what programing languages
will be used to build all of that.

What we do want to achieve is to have a clear, detailed description of all
shards of our platform, that represents the expected reality. This description
should be available in a form that's easy to be read, parsed and used by
any of the programing languages we use at GitLab and/or directly by tools
we will use for provisioning. It should also make it easy to migrate from one
provisioning method to another, with the platform description still kept in the
same form.

There are several, popular formats that could be used for that, and from them
JSON seems to be the best choice:

1. It's a well-known format, basically the industry standard for configurations.

1. It is supported by almost every programing language, definitely by those
   we use at GitLab (Ruby, Go), so writing provisioning tooling will be
   easy and can depend on the language SDK.

1. It's a well-structured format, supporting primitive types (bool, string,
   integer, float, `null`) and complex types (arrays, hashes), which means we
   can describe the platform configuration not worrying that some values will
   be messed when parsing because in some place the string was improperly casted
   to the type we want.

Representing the platform configuration in JSON format gives us both reliability
and flexibility we expect from the `Abstracted configuration` provided by the
Control Plane.

### Why JSONNET?

While JSON fits our needs for the abstracted configuration representation,
big, complex JSON files are not easy to maintain. They quickly become huge,
deeply nested and lack of support for comments doesn't provide a way to
give additional context for engineers maintaining that configuration.

To make the provisioning steps easier and to reduce mistakes, we should also
aim to provide the full shard description separately for each of the shards. And
that means the platform configuration files will have a lot of repetitions.

That's not only hard to maintain, but it also goes directly against the
[reduction of code repetition](#reduction-of-code-repetition) requirement we
defined above.

But we can solve all these problems by using [JSONNET](https://jsonnet.org/).

JSONNET is a programing language, which is built on top of JSON. It allows
to define functions and composable objects, which brings in the required
modularity capabilities.

It's also a technology we already us in GitLab's infrastructure and all our
SREs - especially the on-call engineers - are familiar with and know how to
use it.

Usage of JSONNET allows us to prepare libraries and modules which are
blocks - on a low, mid and high level of abstraction - that next we can
compose into the final configuration files, hopefully making them very
simple and easy to use. But those who need to go deeper, are able to
take that dive to understand more about how the configuration is shaped.

JSONNET sources are rendered into JSON files by the GitLab CI/CD Pipeline
started from the merge commit. **We need to make sure that the job that
renders and stores the JSON files always uses the newest version of the main
branch, ignoring the SHA assigned to the job**.

### Schema definition

Platform configuration structure is the most important part of the interface
defined between the Control Plane and the provisioning mechanism. Therefore,
it's defined as part of this design.

This definition is made in a form of a JSON Schema file, which should be used
to validate rendered JSON files before they are uploaded to the store.

<!-- TODO: FIND A GOOD PLACE FOR THE SCHEMA FILE TO BE STORED AT -->

### Project structure

<!-- TODO: TO BE DESCRIBED -->

`platform.jsonnet` as the entrypoint? Should we render each shard to an
independent file?

### Control Plane execution flow

```mermaid
sequenceDiagram
  autonumber
  actor ENG as Engineer
  participant CP as Control Plane
  participant CICD as GitLab CI/CD Pipeline
  participant STOREmas Generic Package Registry
  participant GL_1 as GitLab Instance
  participant VAULT as vault.gitlab.net
  participant PROVISONER_1 as Provisioner 1 (e.g., Terraform for cloud setup)
  participant PROVISONER_2 as Provisioner 2 (e.g., ArgoCD for runner manager deployment)

  ENG ->> CP: merges change to main branch
  CP ->> CICD: starts a merge pipeline

  critical Job 1: generating platform JSON file
    CICD -->> CICD: render JSON files
    CICD -->> CICD: validate JSON files
    CICD ->> STORE: stores JSON files as new version in the registry
  end

  loop Job 2: runner registrations provisioning
    CICD ->> STORE: request latest platform JSON file from the registry
    STORE -->> CICD: JSON file
    CICD ->> GL_1: API call to create/update runner
    GL_1 -->> CICD: runner token (only on initial creation)
    CICD ->> VAULT: store token at a well-known location
  end

  CICD ->> PROVISIONER_1: Trigger provision process
  activate PROVISIONER_1
  PROVISIONER_1 ->> STORE: Request latest platform JSON file from the registry
  STORE -->> PROVISIONER_1: JSON file
  PROVISIONER_1 -->> PROVISIONER_1: Does its magic
  deactivate PROVISIONER_1

  CICD ->> PROVISIONER_2: Trigger provision process
  activate PROVISIONER_2
  PROVISIONER_2 ->> STORE: Request latest platform JSON file from the registry
  STORE -->> PROVISIONER_2: JSON file
  loop does its magic
    PROVISIONER_2 ->> VAULT: read token
    VAULT -->> PROVISIONER_2: sends token
  end
  deactivate PROVISIONER_2
```

#### Platform configuration rendering

<!-- TODO: TO BE DESCRIBED -->

#### Platform configuration publishing

<!-- TODO: TO BE DESCRIBED -->

#### Runner Registration process

<!-- TODO: TO BE DESCRIBED -->

#### Provisioning trigger

<!-- TODO: TO BE DESCRIBED -->

### External integrations

<!-- TODO: TO BE DESCRIBED -->

#### Runner requesting API service

<!-- TODO: TO BE DESCRIBED -->

#### Integration with Cells (intermediate)

<!-- TODO: TO BE DESCRIBED -->

#### Integration with GitLab Dedicated

<!-- TODO: TO BE DESCRIBED -->
