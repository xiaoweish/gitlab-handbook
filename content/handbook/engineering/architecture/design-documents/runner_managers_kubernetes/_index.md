---
title: Runner Managers on Kubernetes
status: proposed
creation-date: "2025-12-01"
authors: [ "@igorwwwwwwwwwwwwwwwwwwww" ]
coaches: []
dris: [ "@kkyrala" ]
owning-stage: "~team::Runners Platform"
participating-stages: ["~devops::verify"]
toc_hide: true
---

<!-- vale gitlab.FutureTense = NO -->

{{< engineering/design-document-header >}}

## Summary

We propose migrating GitLab.com hosted runner managers from Chef-managed VMs to Kubernetes-managed deployments. Our current infrastructure requires manual, multi-step deployments that take hours of engineering time and limit us to updating runner managers roughly once per month. This operational burden has significant strategic costs: we cannot iterate quickly on infrastructure improvements, we must push back on teams requesting custom runner configurations, and the team spends substantial time on deployment toil instead of higher-value work.

This migration eliminates the deployment bottleneck by enabling daily deployments. More importantly, it unlocks our ability to scale runner infrastructure to meet team needs: by consolidating configuration management and reducing per-shard complexity, we lay the foundation for custom runner configurations and eventual shard automation.

The migration is low-risk: it's a lift-and-shift that keeps the same executor architecture, runs both systems in parallel, and can roll back anytime. This unlocks faster iteration on CI/CD infrastructure for all of GitLab.

## Motivation

Our current runner manager infrastructure is Chef-managed VMs in a blue/green deployment model. This consumes roughly **2 engineer-days per month** in deployment toil.

**Pain points:**

- **Manual deployment process**: Change management issues, ChatOps draining, blue/green coordination
- **Split configuration**: VMs provisioned with Terraform ([config-mgmt](https://ops.gitlab.net/gitlab-com/gl-infra/config-mgmt)), configured with Chef ([chef-repo](https://gitlab.com/gitlab-com/gl-infra/chef-repo)) — fragmented and hard to reason about
- **Limited custom configurations**: Deployment overhead forces us to push back on teams requesting custom runner setups

### Goals

- **Daily deployments** with minimal manual intervention (down from ~2 engineer-days per deployment)
- **Consolidated configuration** in ArgoCD, eliminating the Terraform/Chef split
- **Automated version updates** with Renovate
- **Foundation for future automation**: shard creation, custom configurations, maybe autoscaling

### Non-Goals

- **Changing executor architecture**: We keep Docker Machine for now; the separate Kata/Firecracker/gVisor evaluation is out of scope
- **Modifying runner functionality**: No changes to how runners execute jobs or interact with GitLab
- **Immediate Chef deprecation**: While this reduces our Chef footprint, it does not address Chef usage elsewhere in GitLab.com infrastructure
- **Automating shard creation**: GCP projects, quotas, and runner tokens still require manual provisioning

## Proposal

A **lift-and-shift migration** of runner managers from Chef-managed VMs to Kubernetes. We keep Docker Machine executors unchanged — only the runner manager deployment changes.

### Relation to Unified Runners Platform v5

This work is a subset of the broader [Unified Runners Platform v5](https://gitlab.com/groups/gitlab-com/gl-infra/-/epics/1611) initiative, specifically part of [Block 0: Design and Foundation](https://gitlab.com/groups/gitlab-com/gl-infra/ci-runners/-/work_items/2). This establishes the foundation for deploying runners going forward. We are extracting it into its own scope to ship value quickly rather than waiting for the full v5 rollout.

**Why incremental?** Decoupling runner manager deployment from executor changes lets us deliver immediate value while limiting risk. A combined migration would increase complexity and delay benefits.

**Why this is low-risk:**

- Ephemeral Job VMs stay in the same networks; we only validate runner manager to executor connectivity
- Run both runner manager architectures side-by-side during migration; control traffic using replica counts and concurrency settings
- [Two-way-door decision](/handbook/values/#make-two-way-door-decisions): roll back to Chef VMs anytime if issues arise

**What changes:**

- Deploy runner managers using ArgoCD + GitLab Runner Helm chart (with Docker Machine support)
- Automated version updates with Renovate (merge MR → deploy)
- No more manual blue/green coordination

**Future executor migration:** [Docker Machine is deprecated](https://docs.gitlab.com/runner/executors/docker_machine/) and scheduled for removal in GitLab 20.0 (May 2027). This migration simplifies a future move away from Docker Machine, whether to [docker-autoscaler](https://docs.gitlab.com/runner/executors/docker_autoscaler/) or a [Kubernetes-based executor](https://gitlab.com/groups/gitlab-com/gl-infra/ci-runners/-/epics/6).

### Risks

- **Network connectivity**: Runner managers in Kubernetes must maintain proper network access to existing Docker Machine subnets
- **Performance and scaling**: Kubernetes deployments may exhibit different behavior under high load; validation required
- **Configuration parity**: Exact parity between old and new systems during migration is critical. Post migration the old system will be allowed to gather dust, and then eventually deleted from config.
- **Single cluster blast radius**: Cluster-wide issues could affect multiple shards. Mitigated by multi-AZ cluster
- **Kubernetes operational complexity**: Pod-specific failure modes (out-of-memory kills, image pull failures, evictions) require Kubernetes-specific troubleshooting expertise
- **Pod ephemeral storage**: If a pod dies, in-progress jobs are abandoned (not transferable). Orphaned VMs cleaned up by [ci-project-cleaner](https://ops.gitlab.net/gitlab-com/gl-infra/ci-project-cleaner/)

## Design and implementation details

### Architecture Overview

The following diagrams illustrate the current state, migration phase, and target state of the runner manager infrastructure.

#### Current State (Before)

```mermaid
graph TB
    subgraph "Configuration Management"
        TF[Terraform]
        Chef[Chef]
        ChatOps[ChatOps]
    end

    subgraph "gitlab-ci-155816 Project"
        subgraph "Blue Fleet"
            VM1B[Runner Manager VM]
        end
        subgraph "Green Fleet"
            VM1G[Runner Manager VM]
        end
    end

    subgraph "Shard Projects (e.g. gitlab-r-saas-l-p-amd64-1)"
        DM1[Docker Machine VMs]
    end

    TF -->|Provisions| VM1B
    TF -->|Provisions| VM1G

    Chef -->|Configures| VM1B
    Chef -->|Configures| VM1G

    ChatOps -->|Deploys| VM1B
    ChatOps -->|Deploys| VM1G

    VM1B -->|Spawns| DM1
    VM1G -->|Spawns| DM1

    style TF fill:#ff9999
    style Chef fill:#ff9999
    style ChatOps fill:#ff9999
```

#### During Migration

Note: Old system continues to use ChatOps for deployment. New system uses Terraform to provision the GKE cluster, ArgoCD for deployments.

```mermaid
graph TB
    subgraph "Old System"
        subgraph "Configuration Management"
            TF[Terraform]
            Chef[Chef]
        end

        subgraph "Chef-Managed VMs"
            VM1[Runner Manager VM]
            VM2[Runner Manager VM]
        end
    end

    subgraph "New System"
        ArgoCD[ArgoCD]

        subgraph "GKE Cluster: runner-managers"
            K8S1[Runner Manager Pod]
            K8S2[Runner Manager Pod]
        end
    end

    subgraph "Shard Projects (e.g. gitlab-r-saas-l-p-amd64-1)"
        DM1[Docker Machine VMs]
        DM2[Docker Machine VMs]
    end

    TF -->|Provisions| VM1
    TF -->|Provisions| VM2
    Chef -->|Configures| VM1
    Chef -->|Configures| VM2

    ArgoCD -->|Deploys| K8S1
    ArgoCD -->|Deploys| K8S2

    VM1 -->|Spawns| DM1
    VM2 -->|Spawns| DM1
    K8S1 -->|Spawns| DM2
    K8S2 -->|Spawns| DM2

    style TF fill:#ff9999
    style Chef fill:#ff9999
    style ArgoCD fill:#99ff99
```

#### Target State (After)

```mermaid
graph TB
    subgraph "Configuration Management"
        TF[Terraform]
        Renovate[Renovate]
        ArgoCD[ArgoCD]
    end

    subgraph "gitlab-ci-155816 Project"
        subgraph GKE["GKE Cluster: runner-managers"]
            K8S1[Pod: env:gprd, shard:private]
            K8S2[Pod: env:gprd, shard:small]
            K8S3[Pod: env:gstg, shard:private]
        end
    end

    subgraph "Shard Projects"
        subgraph "gitlab-r-saas-l-p-amd64-1"
            DM1[Docker Machine VMs]
        end
        subgraph "gitlab-r-saas-l-s-amd64-1"
            DM2[Docker Machine VMs]
        end
    end

    TF -.->|Provisions| GKE

    Renovate -->|Creates MRs| ArgoCD
    ArgoCD -->|Deploys| K8S1
    ArgoCD -->|Deploys| K8S2
    ArgoCD -->|Deploys| K8S3

    K8S1 -->|Spawns| DM1
    K8S2 -->|Spawns| DM2
    K8S3 -->|Spawns| DM1

    style ArgoCD fill:#99ff99
    style Renovate fill:#99ff99
```

### Infrastructure

**GKE Cluster:**

- Name: `runner-managers`
- GCP Project: `gitlab-ci-155816` (existing project)
- Network access to existing Docker Machine subnets

**Cost Impact:**
GKE adds a flat ~$80/month cluster management fee, but this is negligible compared to the Docker Machine job VMs which represent the bulk of our CI/CD infrastructure spending. We expect better resource utilization with Kubernetes, and the architecture enables future autoscaling of runner managers.

**Deployment Structure:**

- One runner manager deployment per `(environment, shard, project)` tuple
- Shards may contain multiple projects for horizontal scaling
- Docker Machine executors continue to provision VMs in shard-specific GCP projects:
  - `gitlab-r-saas-l-p-amd64-1` for private runners
  - `gitlab-r-saas-l-s-amd64-1` for amd64-small shard
  - Network configuration in shared `gitlab-ci-155816` project

### Configuration Management

- Single ArgoCD application in [argocd/apps](https://gitlab.com/gitlab-com/gl-infra/argocd/apps), separate config per `(environment, shard)`
- Uses official [GitLab Runner Helm chart](https://docs.gitlab.com/runner/install/kubernetes.html) with Docker Machine support
- Renovate creates MRs for version updates; human review and merge triggers deploy (fully automated deploys may come later as we gain confidence)
- Tune Kubernetes termination grace period (must exceed job timeouts) and `maxUnavailable`/`maxSurge` settings to balance deploy speed with job completion

### Rolling Deploys and Graceful Shutdown

Unlike the [legacy rolling deployment approach](https://gitlab.com/gitlab-org/ci-cd/runner-tools/grit/-/blob/main/docs/designs/rolling-deployments/README.md), Kubernetes handles [rolling deploys natively](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#rolling-update-deployment) using `maxSurge`/`maxUnavailable` settings.

**Graceful shutdown timing:**

The current VM-based deployment uses a 2-hour systemd timeout (`TimeoutStopSec=2h`, configured in [cookbook-wrapper-gitlab-runner](https://ops.gitlab.net/gitlab-cookbooks/cookbook-wrapper-gitlab-runner)) for graceful shutdown.

**Recommendation:** Set `terminationGracePeriodSeconds` to the shard's max job timeout plus 5 minutes for cleanup overhead. For private gitlab-org small, this means **14700s** (4h 5m); for most other shards, **11100s** (3h 5m).

**Idle VM cleanup adds shutdown time:** Runner managers sequentially remove idle VMs on stop. High-capacity shards (e.g., 600 idle VMs on small-amd64) could add 20-30 minutes to shutdown. Consider setting `remove_machines_on_stop: false` and relying on ci-project-cleaner for orphan cleanup.

**Configuration:**

- **Shutdown signal**: Must be `SIGQUIT` for graceful runner shutdown (already set in Helm chart defaults)
- **Termination grace period**: Set per-shard based on maximum job timeout (see timing above)
- **maxSurge**: Set to 100% to mirror current blue/green behavior — new pods come up before old pods drain. This avoids capacity reduction during deploys
- **maxUnavailable**: Set to 0 during rollout to maintain capacity
- **Monitoring**: Terminating pods may drop out of the Service during long shutdown phases. Use `PodMonitor` instead of `ServiceMonitor`, or set `publishNotReadyAddresses` on the Service to keep them discoverable by Prometheus

**ArgoCD and long-running deploys:** ArgoCD does not block new syncs while pods are terminating — rapid successive deploys may cause resource pressure (multiple pod generations running). Renovate's MR-based workflow provides a natural gate.

### Secrets Management

- Runner tokens already in Vault; provision fresh tokens for new runners
- One token per `(environment, shard)` instead of one per host

### GCP Authentication

Runner managers need GCP credentials to provision Docker Machine VMs. Currently, Chef-managed VMs use a shared, long-lived service account key file on disk (`/etc/gitlab-runner/service-account.json`, using `runners-cache@gitlab-ci-155816.iam.gserviceaccount.com`).

For Kubernetes, we use [Workload Identity](https://cloud.google.com/kubernetes-engine/docs/how-to/workload-identity) to map Kubernetes ServiceAccounts to GCP service accounts. This eliminates long-lived keys and allows pods to authenticate to GCP APIs using short-lived, automatically rotated credentials.

### Production Change Lock (PCL)

Integrate with [change-lock](https://gitlab.com/gitlab-com/gl-infra/change-lock) to prevent deployments during freeze periods. See [PCL guide](https://gitlab-org.gitlab.io/release/docs/release_manager/pcl-guide/).

### GKE Node Upgrades

GKE node upgrades evict pods, which is problematic with termination grace periods of 4+ hours. Use [blue/green node pool upgrades](https://cloud.google.com/kubernetes-engine/docs/concepts/node-pool-upgrade-strategies#blue-green-upgrade-strategy) with soak time >= termination grace period. Configure [PodDisruptionBudgets](https://kubernetes.io/docs/tasks/run-application/configure-pdb/) to control eviction rate. Blue/green upgrades can run beyond the maintenance window, be cancelled/resumed/rolled back, and respect PDBs and termination grace periods.

Unlike our current blue/green VM deployments, GKE blue/green node pool upgrades are fully automated and transparent to the application — no manual coordination required.

### Monitoring and Observability

- Configure Prometheus/Mimir for the new cluster
- Enable JSON logging and ship logs to Elasticsearch
- Update CI dashboards in [runbooks](https://gitlab.com/gitlab-com/runbooks) to support both fleets during migration
- Consider adding process-exporter to monitor docker-machine processes (not currently in place for VM-based runner managers, not a blocker)

### Migration Execution

1. Create GKE cluster, deploy first runner manager with minimal capacity, validate connectivity, monitoring, and deploys
2. Gradually deploy additional shards, increase capacity, validate parity with Chef-managed fleet
3. Decommission Chef-managed VMs; clean up [config-mgmt](https://ops.gitlab.net/gitlab-com/gl-infra/config-mgmt) and [chef-repo](https://gitlab.com/gitlab-com/gl-infra/chef-repo)

### Rollback Procedures

**During migration:** Reduce Kubernetes replica count to 0, increase Chef-managed VM capacity. Runner managers are stateless.

**After full migration:**

- **Version/config rollback:** Revert the MR in Git; ArgoCD syncs the previous state automatically
- **Emergency (return to Chef VMs):** Scale down Kubernetes deployments to 0, re-enable Chef-managed VMs. This path remains viable as long as Chef configuration is maintained

### Process Updates

Internal processes that need to be updated or replaced:

- Update or replace [ChatOps runner commands](https://gitlab.com/gitlab-com/gl-infra/ci-runners/deployer)
- Update [CI runbooks](https://runbooks.gitlab.com/ci-runners/)
- Update [deployment process](https://gitlab.com/gitlab-org/ci-cd/shared-runners/infrastructure/-/work_items/303) (see also [runner-rollout-gen](https://gitlab.com/dbickford/runner-rollout-gen))
- Update [gameday template](https://gitlab.com/gitlab-com/gl-infra/production/-/blob/master/.gitlab/issue_templates/gameday_cirunners_zonal.md)

Note: [ci-project-cleaner](https://ops.gitlab.net/gitlab-com/gl-infra/ci-project-cleaner/) for stale VM cleanup remains unchanged.

### Open Questions

- Configure Renovate to track pre-release images for daily deployments. Nightly releases are currently pushed to [packagecloud](https://packages.gitlab.com/runner/unstable) ([migrating to Pulp](https://gitlab.com/groups/gitlab-org/-/epics/20018)), and nightly image tags per commit are available in the [container registry](https://gitlab.com/gitlab-org/gitlab-runner/container_registry/29383).
- Runner manager pod sizing: Current VMs vary significantly — private and shared-gitlab-org shards use `n2d-standard-4`, while the bulk of the fleet uses `c2-standard-30`. Need to determine appropriate resource requests/limits per shard.
- Validate Kubernetes deployment compatibility with the docker-machine executor.
- Validate observability integration with current metrics.
- Migration order: Determine which shard to migrate first. Consider starting with a low-risk shard (e.g., `tamland`) for initial validation.
- Scope: macOS and Windows shards use different executors (instance/fleeting and custom/autoscaler). macOS runs on AWS bare metal via fleeting and requires VPN connectivity to the GKE cluster, adding complexity around network wiring and potential IP conflicts. Determine whether they are in scope for this migration or handled separately.

### Current Shard Configuration

| Shard | Executor | Instance Type | Concurrent | Limit | IdleCount | Runner Count | Job Timeout |
|-------|----------|---------------|------------|-------|-----------|--------------|-------------|
| saas-linux-small-amd64 | docker+machine | c2-standard-30 | 1200 | 1300 | 600 | 12 | 3h |
| saas-linux-medium-amd64 | docker+machine | c2-standard-30 | 1200 | 1300 | 200 | 10 | 3h |
| saas-linux-large-amd64 | docker+machine | c2-standard-30 | 1200 | 1300 | 125 | 10 | 3h |
| saas-linux-xlarge-amd64 | docker+machine | c2-standard-30 | 375 | 1200 | 5 | 10 | 3h |
| saas-linux-2xlarge-amd64 | docker+machine | c2-standard-30 | 187 | 1200 | 2 | 10 | 3h |
| saas-linux-small-arm64 | docker+machine | c2-standard-30 | 220 | 220 | 40 | 6 | 3h |
| saas-linux-medium-arm64 | docker+machine | c2-standard-30 | 375 | 1200 | 15 | 6 | 3h |
| saas-linux-large-arm64 | docker+machine | c2-standard-30 | 375 | 1200 | 15 | 6 | 3h |
| saas-linux-medium-amd64-gpu-standard | docker+machine | c2-standard-30 | 1200 | 1300 | 25 | 6 | 3h |
| private (gitlab-org, small) | docker+machine | n2d-standard-4 | 1980 | 1125 | 10 | 16 | 4h |
| private (gitlab-org, medium) | docker+machine | n2d-standard-4 | 1980 | 625 | 10 | 16 | 3h |
| private (gitlab-org, large) | docker+machine | n2d-standard-4 | 1980 | 100 | 10 | 16 | 3h |
| private (gitlab-com) | docker+machine | n2d-standard-4 | 1980 | 150 | 10 | 16 | 2h |
| shared-gitlab-org | docker+machine | n2d-standard-4 | 1200 | 900 | 15 | 12 | 1.5h |
| tamland | docker | n2d-standard-4 | 20 | 10 | - | 1 | - |
| saas-macos-medium-m1 | instance (fleeting) | c2-standard-30 | 40 | 40 | - | 4 | 3h |
| saas-macos-large-m2pro | instance (fleeting) | c2-standard-30 | 12 | 40 | - | 4 | 3h |
| saas-windows-medium-amd64 | custom (autoscaler) | n1-standard-4 | 100 | 100 | - | 2 | 2h |

- **Executor**: Runner executor type (docker+machine, instance, custom)
- **Concurrent** (gitlab-runner): Max simultaneous jobs per runner manager
- **Limit** (gitlab-runner): Max jobs per runner (within a manager); private shard has multiple runners with different limits
- **IdleCount** (docker-machine): Pre-warmed idle VMs; high values impact shutdown time
- **Runner Count**: Current fleet size (for reference)
- **Job Timeout**: Maximum job duration configured in GitLab

## Alternative Solutions

### Do Nothing

Keep current Chef + Terraform setup.

**Pros:** No migration effort, team familiar with tooling, existing runbooks remain valid.

**Cons:** Operational toil remains (~2 engineer-days/deployment), no path to daily deployments.

**Decision:** Rejected.

### Improve Automation in Current VM-Based System

Automate the existing Chef + Terraform workflow instead of migrating.

**Pros:** Lower migration risk, no need to validate Kubernetes behavior.

**Cons:** Still maintains split config (Terraform + Chef), blue/green complexity remains, goes against infrastructure direction (ArgoCD, Kubernetes), custom automation requires significant investment.

**Decision:** Rejected. Doesn't address fundamental problems; investment better spent on migration.

### Use GRIT (GitLab Runner Infrastructure Toolkit)

Use [GRIT](https://docs.gitlab.com/runner/grit/) to manage runner infrastructure with Terraform modules.

**Pros:** Purpose-built for GitLab Runner, supports multiple cloud providers, standardized approach.

**Cons:** Still experimental status, Terraform-based (doesn't align with ArgoCD/GitOps direction), would require significant work to support our Docker Machine configuration, doesn't solve the deployment toil problem.

**Decision:** Rejected. GRIT is better suited for new deployments than migrating existing infrastructure, and doesn't address our core goal of GitOps-based continuous deployment.
