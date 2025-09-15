---
owning-stage: "~group::release-and-deploy"
title: "Cells ADR 015: Ring definition for Protocells"
toc_hide: true
---

## Context

The definition of rings and responsibility for ownership over deployments to them has changed since the discussion in [Application Deployment with a Cellular Architecture](../infrastructure/deployments/#ring-deployment). This ADR is an attempt to clarify the rings that will exist for [Protocells](https://gitlab.com/groups/gitlab-com/gl-infra/-/epics/1616), which rings will house the cells containing the first few cohorts of users, and the ownership boundary for auto-deploy to Protocells.[^1]

## Decision

1. Ring 0 will contain only the QA cell
1. Ring 1 will contain one (or more) cells where we will import data for the first few cohorts of users
1. Changes will be deployed to Ring 0 in parallel with `gstg-cny`
1. Changes will be deployed to Ring 1 in parallel with `gprd`
1. Success of the QA job in Ring 0 will be a prerequisite for a package to be deployed to Ring 1
1. [Release managers](../../../../deployments-and-releases/_index.md#release-managers) will be responsible for ensuring the continuous deployment of changes in the GitLab and related codebases to Ring 0 and Ring 1 as part of the [Auto-deploy process](https://gitlab.com/gitlab-org/release/docs/-/blob/master/general/deploy/auto-deploy.md). Specifically, this includes changes to the tenant model fields `prerelease_version` and `gitlab_custom_helm_chart.version`
1. Failing QA in Ring 0 will not block deployments to any stage in the Legacy cell

Discussion related to the following topics is out of scope of this ADR:

1. Ability to roll-back deployments
1. Decoupling post-deployment migrations and configuration changes. While we intend to work on this before the initial rollout, there are some unknowns, so we will not introduce any dependence on this feature.
1. Ring 2 and beyond. We do not plan to create ring 2 during the initial rollout of Protocells
1. The design and implementation of QA jobs. The implementation of QA is being discussed separately in [this issue](https://gitlab.com/gitlab-com/gl-infra/delivery/-/issues/21521#note_2740966366). The outcome of that discussion may be documented in a later ADR.
1. Responsibility for configuration changes (such as Instrumentor version upgrades or changes to other fields in the tenant model) will also be discussed at a later point

## Consequences

[Protocells](https://gitlab.com/groups/gitlab-com/gl-infra/-/epics/1616) will co-exist with the legacy Cell during the initial roll-out and for the foreseeable future. So, we will continue to use the auto-deploy deployment pipeline to orchestrate deployments.

``` mermaid
flowchart LR
    subgraph Protocells
        subgraph R0[Ring 0]
            QA["QA Cell<br>
            Used only for running the QA job"]
        end
        R0 --- R1
        subgraph R1[Ring 1]
            C1["Cell 1<br>
            Contains user data"]
            C2["Cell 2<br>
            Contains user data"]
        end
    end
    subgraph Auto Deploy Pipeline
        Timer["Auto Deploy Schedule"]
        Timer --> Pipeline
        subgraph Pipeline
            Build["Build package<br>
            wait:cng and wait:omnibus"]
            Build --> gstg-cny
            Build --> R0 --> R0Completion["Deployment complete to Ring 0"] --> R0QACompletion["QA success in Ring 0"]
            R0QACompletion --> AwaitingPromotion
            gstg-cny --> gprd-cny --> AwaitingPromotion["Awaiting promotion<br/>
            Release manager will manually promote the package to gstg"]
            AwaitingPromotion -->|Release manager promotes the package| ManualPromotion
            ManualPromotion --> gstg
            ManualPromotion --> Delay["Delay - 30 minutes"]
            Delay --> gprd
            Delay --> R1 --> R1Completion["Deployment complete to Ring 1"] --> Success
            gprd --> Success
        end
    end

```

### Version Drift Between `gprd` and Ring 1

`gprd` and Ring 1 are both "production environments" of GitLab.com, as they will be serving user traffic. Blocking deployments to `gprd` due to a QA failure in Ring 0 does not seem appropriate to us because we are not yet confident about the reliability of deployments and QA in Ring 1. So, we will accept the consequence that there may be one-sided version drift between `gprd` and Ring 1: Ring 1 may lag several versions behind `gprd`. This can be due to a variety of reasons such as deployment failures in Ring 0 or Ring 1 or QA failure in Ring 0 or something else.

We will handle this version drift by monitoring it using a metric, and alerting release managers when this metric surpasses a threshold. It will be up to the release managers' discretion as to whether deployments to `gprd` should be paused in order to let Ring 1 to catch up. This decision would be influenced by various factors such as the criticality of deploying a package to to `gprd` and the impact of _not_ deliverying a package to users on Ring 1.

[^1]: This ADR is a result of the discussion that we had at https://gitlab.com/groups/gitlab-com/gl-infra/-/epics/1619#note_2660377621 and https://gitlab.com/gitlab-com/gl-infra/delivery/-/issues/21384#note_2663367292.
