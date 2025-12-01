---
# This is the title of your design document. Keep it short, simple, and descriptive. A
# good title can help communicate what the design document is and should be considered
# as part of any review.
title: Runner Managers on Kubernetes
status: proposed
creation-date: "2025-12-01"
authors: [ "@igorwwwwwwwwwwwwwwwwwwww" ]
coaches: []
dris: [ "@kkyrala" ]
owning-stage: "~team::Runners Platform"
participating-stages: ["~devops::verify"]
# Hides this page in the left sidebar. Recommended so we don't pollute it.
toc_hide: true
---

<!--
Before you start:

- Copy this file to a sub-directory and call it `_index.md` for it to appear in
  the design documents list.
- Remove comment blocks for sections you've filled in.
  When your document ready for review, all of these comment blocks should be
  removed.

To get started with a document you can use this template to inform you about
what you may want to document in it at the beginning. This content will change
/ evolve as you move forward with the proposal.  You are not constrained by the
content in this template. If you have a good idea about what should be in your
document, you can ignore the template, but if you don't know yet what should
be in it, this template might be handy.

- **Fill out this file as best you can.** At minimum, you should fill in the
  "Summary", and "Motivation" sections.  These can be brief and may be a copy
  of issue or epic descriptions if the initiative is already on Product's
  roadmap.
- **Create a MR for this document.** Assign it to an Architecture Evolution
  Coach (i.e. a Principal+ engineer).
- **Merge early and iterate.** Avoid getting hung up on specific details and
  instead aim to get the goals of the document clarified and merged quickly.
  The best way to do this is to just start with the high-level sections and fill
  out details incrementally in subsequent MRs.

Just because a document is merged does not mean it is complete or approved.
Any document is a working document and subject to change at any time.

When editing documents, aim for tightly-scoped, single-topic MRs to keep
discussions focused. If you disagree with what is already in a document, open a
new MR with suggested changes.

If there are new details that belong in the document, edit the document. Once
a feature has become "implemented", major changes should get new blueprints.

The canonical place for the latest set of instructions (and the likely source
of this file) is
[content/handbook/engineering/architecture/design-documents/_template.md](https://gitlab.com/gitlab-com/content-sites/handbook/-/blob/main/content/handbook/engineering/architecture/design-documents/_template.md).

Document statuses you can use:

- "proposed"
- "accepted"
- "ongoing"
- "implemented"
- "postponed"
- "rejected"

-->

<!-- Design Documents often contain forward-looking statements -->
<!-- vale gitlab.FutureTense = NO -->

<!-- This renders the design document header on the detail page, so don't remove it-->
{{< engineering/design-document-header >}}

<!--
Don't add a h1 headline. It'll be added automatically from the title front matter attribute.

For long pages, consider creating a table of contents.
-->

## Summary

We propose migrating GitLab runner managers from Chef-managed VMs to Kubernetes-managed deployments. Our current infrastructure requires manual, multi-step deployments that take hours of engineering time and limit us to updating runner managers every 1-2 weeks. This operational burden has significant strategic costs: we cannot iterate quickly on infrastructure improvements, we must push back on teams requesting custom runner configurations, and the team spends substantial time on deployment toil instead of higher-value work.

This migration eliminates the deployment bottleneck by enabling daily deployments instead of 1-2 week cycles. More importantly, it unlocks our ability to scale runner infrastructure to meet team needs: by consolidating configuration management and reducing per-shard deployment complexity, we lay the foundation for supporting custom runner configurations and eventually automating shard creation. This shift allows the Runners Platform team to be more responsive to internal customers and move from reactive maintenance to proactive infrastructure improvements.

The migration is low-risk: it's a lift-and-shift that keeps the same executor architecture, runs both systems in parallel, and can roll back anytime. This unlocks faster iteration on CI/CD infrastructure for all of GitLab.

## Motivation

Our current runner manager infrastructure is Chef-managed VMs operating in a blue/green deployment model. This approach has become a significant operational burden for the Runners Platform team:

- **Slow deployment cycles**: Bumping runner manager versions requires a manual, multi-step process that takes significant time and effort
- **High operational toil**: Each deployment requires creating a change management issue, manually draining runners via ChatOps, and coordinating the blue/green switch
- **Blue/Green complexity**: Managing two parallel fleets is operationally complex, and determining which fleet is currently active is not always clear
- **Infrequent updates**: The operational overhead limits us to updating runner managers only every 1-2 weeks, preventing faster iteration and bug fixes
- **Split configuration management**: Runner manager VMs are provisioned via Terraform in [config-mgmt](https://ops.gitlab.net/gitlab-com/gl-infra/config-mgmt) while the runner process, version, and configuration are managed separately via Chef in [chef-repo](https://gitlab.com/gitlab-com/gl-infra/chef-repo), creating a fragmented and hard-to-reason-about system
- **Chef maintenance burden**: Chef-based configuration management requires specialized knowledge and adds friction to configuration changes
- **Limited ability to accommodate custom configurations**: The toil of managing multiple runner manager configurations and the ongoing deployment overhead per shard forces the team to push back on requests for custom runner configurations, limiting our ability to serve team-specific needs

### Goals

- **Enable continuous deployment**: Deploy runner manager updates daily (or more frequently) with minimal manual intervention
- **Eliminate blue/green complexity**: Use Kubernetes native deployment strategies and rollback mechanisms
- **Reduce operational toil**: Remove manual runner draining, change management tickets, and ChatOps coordination from the deployment process
- **Leverage existing infrastructure**: Utilize ArgoCD and the official GitLab Runner Helm chart (with Docker Machine support)
- **Automate version management**: Enable automated version bumping and deployment through tools like Renovate
- **Improve deployment visibility**: Provide clear, declarative configuration through GitOps workflows
- **Maintain or improve reliability**: Ensure the new system meets or exceeds current uptime and performance standards
- **Enable future automation**: By consolidating configuration in ArgoCD and reducing per-shard deployment complexity, lay the foundation for future automation of shard creation and management, reducing barriers to supporting custom runner configurations for teams

**Success metrics:**

- Runner manager deployments take less than 30 minutes of human time (down from several hours)
- Version updates happen at least weekly (ideally daily)
- Rollbacks can be executed in under 5 minutes
- Zero manual runner draining required for standard deployments

### Non-Goals

- **Changing the executor architecture**: This proposal maintains the current Docker Machine-based executor model; we are not migrating to a different autoscaling solution. The separate evaluation of Kubernetes-based executors (Kata/Firecracker/gVisor) is out of scope for this design document
- **Modifying runner functionality**: No changes to how runners execute jobs or interact with GitLab
- **Infrastructure provider changes**: This is about deployment methodology, not about changing cloud providers or regions
- **Immediate Chef deprecation**: While this reduces our Chef footprint, it does not address Chef usage elsewhere in our infrastructure
- **Automating shard creation**: Creating new shards still requires manual provisioning of GCP projects, quotas, and runner manager tokens

## Proposal

We propose a **lift-and-shift migration** of GitLab runner managers from Chef-managed VMs to Kubernetes-managed deployments. This approach maintains the existing Docker Machine executor architecture while modernizing the deployment and configuration management layer.

**Context:** The Runners Platform team is already trialing Kubernetes-based runner managers as part of a separate evaluation of running CI/CD workloads directly on Kubernetes (using Kata/Firecracker/gVisor isolation). This proposal leverages learnings from that trial but focuses specifically on migrating our production Docker Machine-based runner managers to Kubernetes, independent of executor architecture changes.

### High-Level Approach

We will deploy runner managers to a new Kubernetes cluster using the official GitLab Runner Helm chart with Docker Machine support. The runner managers will continue to spawn Docker Machine VMs in existing shard-specific GCP projects, maintaining the current network topology and executor architecture.

**Limited Network Scope:** Because runner job VMs continue to run in the same networks as before, we only need to validate network connectivity between runner managers (in Kubernetes) and runner executors (Docker Machine VMs). This significantly limits the scope and risk compared to changing the executor architecture, as the job execution environment and its network connectivity to GitLab remain unchanged.

Configuration and deployment will be managed through ArgoCD with GitOps workflows, eliminating the current split between Terraform (VM provisioning) and Chef (configuration management). This consolidation enables automated version updates via Renovate and removes the need for manual blue/green coordination.

**Migration Strategy:**

The migration will follow a gradual rollout approach:
- Run Chef-managed VMs and Kubernetes deployments side-by-side
- Control traffic distribution through replica counts and concurrency settings
- Gradually shift load to Kubernetes-based managers
- Validate configuration parity throughout the migration
- Decommission Chef-managed VMs once migration is complete

This is a [two-way-door decision](https://handbook.gitlab.com/handbook/values/#make-two-way-door-decisions): we can roll back to Chef-managed VMs at any point during the migration if critical issues arise. The side-by-side approach ensures we maintain operational capacity throughout the transition.

### Risks

- **Network connectivity**: Runner managers in Kubernetes must maintain proper network access to existing Docker Machine subnets
- **Performance and scaling**: Kubernetes deployments may exhibit different behavior under high load; validation required
- **Configuration parity**: Maintaining exact parity between old and new systems during migration is critical to avoid job failures or capacity issues
- **Single cluster blast radius**: All runner managers in one GKE cluster means cluster-wide issues (control plane problems, node pool failures) could affect multiple shards simultaneously, unlike the current distributed VM architecture
- **Kubernetes operational complexity**: Pod-specific failure modes (OOMKills, image pull failures, evictions) require Kubernetes-specific troubleshooting expertise

## Design and implementation details

### Architecture Overview

The following diagrams illustrate the current state, migration phase, and target state of the runner manager infrastructure.

#### Current State (Before)

```mermaid
graph TB
    subgraph "Configuration Management"
        TF[Terraform<br/>config-mgmt<br/>VM Provisioning]
        Chef[Chef<br/>chef-repo<br/>Config + Version]
    end
    
    subgraph "gitlab-ci-155816 Project"
        subgraph "Blue Fleet"
            VM1B[Runner Manager VM]
            VM2B[Runner Manager VM]
        end
        subgraph "Green Fleet"
            VM1G[Runner Manager VM]
            VM2G[Runner Manager VM]
        end
    end
    
    subgraph "Shard Projects (e.g. gitlab-r-saas-l-p-amd64-1)"
        DM1[Docker Machine VMs]
        DM2[Docker Machine VMs]
    end
    
    TF -->|Provisions| VM1B
    TF -->|Provisions| VM2B
    TF -->|Provisions| VM1G
    TF -->|Provisions| VM2G
    
    Chef -->|Configures| VM1B
    Chef -->|Configures| VM2B
    Chef -->|Configures| VM1G
    Chef -->|Configures| VM2G
    
    VM1B -->|Spawns| DM1
    VM2B -->|Spawns| DM1
    VM1G -->|Spawns| DM2
    VM2G -->|Spawns| DM2
    
    style TF fill:#ff9999
    style Chef fill:#ff9999
```

**Current Pain Points:**
- Split configuration between Terraform and Chef
- Manual blue/green coordination
- Slow deployment cycle (1-2 weeks)
- High operational toil

#### During Migration

```mermaid
graph TB
    subgraph "Old System"
        subgraph "Configuration Management"
            TF[Terraform<br/>config-mgmt]
            Chef[Chef<br/>chef-repo]
        end
        
        subgraph "Chef-Managed VMs"
            VM1[Runner Manager VM]
            VM2[Runner Manager VM]
        end
    end
    
    subgraph "New System"
        ArgoCD[ArgoCD<br/>argocd/apps<br/>Config + Version]
        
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
        Renovate[Renovate<br/>Auto-updates]
        ArgoCD[ArgoCD<br/>argocd/apps<br/>Config + Version]
        Vault[Vault<br/>Secrets]
    end
    
    subgraph "gitlab-ci-155816 Project"
        subgraph "GKE Cluster: runner-managers"
            K8S1[Runner Manager Pod<br/>env:prod, shard:private]
            K8S2[Runner Manager Pod<br/>env:prod, shard:small]
            K8S3[Runner Manager Pod<br/>env:staging, shard:private]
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
    
    Renovate -->|Creates MRs| ArgoCD
    ArgoCD -->|Deploys| K8S1
    ArgoCD -->|Deploys| K8S2
    ArgoCD -->|Deploys| K8S3
    Vault -->|Secrets| K8S1
    Vault -->|Secrets| K8S2
    Vault -->|Secrets| K8S3
    
    K8S1 -->|Spawns| DM1
    K8S2 -->|Spawns| DM2
    K8S3 -->|Spawns| DM1
    
    style ArgoCD fill:#99ff99
    style Renovate fill:#99ff99
    style Vault fill:#99ff99
```

### Infrastructure

**GKE Cluster:**
- Name: `runner-managers`
- GCP Project: `gitlab-ci-155816` (existing project)
- Network access to existing Docker Machine subnets

**Cost Impact:**
Runner manager infrastructure costs are negligible compared to the Docker Machine job VMs, which represent the bulk of our CI/CD infrastructure spending. The migration from VMs to GKE is expected to be cost-neutral or result in minor cost variations that are insignificant relative to overall runner fleet costs.

**Deployment Structure:**
- One runner manager deployment per `(environment, shard, project)` tuple
- Shards may contain multiple projects for horizontal scaling
- Docker Machine executors continue to provision VMs in shard-specific GCP projects:
  - `gitlab-r-saas-l-p-amd64-1` for private runners
  - `gitlab-r-saas-l-s-amd64-1` for amd64-small shard
  - Network configuration in shared `gitlab-ci-155816` project

### Configuration Management

**ArgoCD Application:**
- Single application managed in [argocd/apps](https://gitlab.com/gitlab-com/gl-infra/argocd/apps)
- Separate configuration per `(environment, shard)`
- Uses official [GitLab Runner Helm chart](https://docs.gitlab.com/runner/install/kubernetes.html) with Docker Machine support

**Automated Updates:**
- Renovate monitors runner versions and creates merge requests in argocd/apps repository
- Merging Renovate MRs triggers ArgoCD to deploy changes
- No custom runner images required; Helm chart includes Docker Machine support

**Open Question - Pre-release Image Tracking:**
We tag GitLab Runner releases infrequently, but we want to deploy pre-release images more frequently (ideally daily). We need to configure Renovate to track and propose updates for pre-release images rather than only stable releases.

### Secrets Management

**Migration from Chef to Vault:**
- Integrate with ArgoCD's existing Vault synchronization capabilities
- Runner tokens manually managed in Vault (runner token automation not yet available)
- Reduced token count: one per `(environment, shard)` instead of one per host

### Production Change Lock (PCL)

**Integration Requirements:**
- Integrate with [change-lock](https://gitlab.com/gitlab-com/gl-infra/change-lock) system
- Automated checks to prevent deployments during change freeze periods
- Maintain compliance with [PCL guidelines](https://gitlab-org.gitlab.io/release/docs/release_manager/pcl-guide/)

### Monitoring and Observability

**Prometheus/Mimir:**
- Configure metrics collection for the new Kubernetes cluster
- Ensure runner manager and Docker Machine metrics are exposed

**Dashboard Updates:**
- Update CI dashboards in [runbooks](https://gitlab.com/gitlab-com/runbooks)
- Support both old (Chef-managed VMs) and new (Kubernetes) manager fleets during migration
- Ensure visibility into runner capacity, job queue depth, and performance metrics

### Migration Execution

**Initial Deployment:**
- Create GKE cluster `runner-managers` in `gitlab-ci-155816`
- Deploy first runner manager with minimal capacity (low replica count)
- Validate network connectivity to Docker Machine subnets
- Verify monitoring and alerting

**Gradual Rollout:**
- Deploy additional runner managers per `(environment, shard)`
- Increase replica counts and concurrency settings gradually
- Monitor for configuration drift and performance differences
- Validate job execution parity with Chef-managed fleet
- Shift majority of load to Kubernetes-based managers while maintaining Chef-managed VMs as backup capacity

**Decommissioning:**
- Remove Chef-managed VMs once Kubernetes migration is validated
- Clean up Terraform configuration in [config-mgmt](https://ops.gitlab.net/gitlab-com/gl-infra/config-mgmt)
- Archive Chef configuration in [chef-repo](https://gitlab.com/gitlab-com/gl-infra/chef-repo)

## Alternative Solutions

### Do Nothing (Keep Current Chef + Terraform Setup)

**Pros:**
- No migration effort or risk
- Team already familiar with current tooling
- Existing runbooks and procedures remain valid

**Cons:**
- Operational toil remains high (manual draining, change management, blue/green coordination)
- Slow deployment cycles continue (1-2 weeks per update)
- Configuration remains split across Terraform and Chef repositories
- No path to continuous deployment or automation
- Chef expertise requirement continues to be a barrier

**Decision:** Rejected. The operational burden is unsustainable and prevents the team from iterating quickly on runner infrastructure improvements.

### Improve Automation in Current VM-Based System

Instead of migrating to Kubernetes, invest in automating the existing Chef + Terraform workflow with better tooling (e.g., Ansible, Puppet, or improved Chef automation).

**Pros:**
- Lower migration risk (stay with known system)
- Could potentially automate some manual steps (draining, blue/green switches)
- No need to validate Kubernetes performance characteristics

**Cons:**
- Still requires maintaining two separate systems (Terraform for VMs, configuration management for runner config)
- Blue/green complexity remains fundamental to the architecture
- Limited ecosystem support for Chef automation compared to Kubernetes/GitOps tooling
- Does not align with GitLab's broader infrastructure direction (ArgoCD, Kubernetes)
- Would require significant custom tooling development
- Renovate integration would still require custom implementation

**Decision:** Rejected. While this reduces migration risk, it does not address the fundamental architectural problems (split configuration, blue/green complexity) and goes against our infrastructure direction. The investment in custom automation would be better spent on migrating to a modern, well-supported platform.
