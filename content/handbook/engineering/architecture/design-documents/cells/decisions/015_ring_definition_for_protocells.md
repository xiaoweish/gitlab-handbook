---
owning-stage: "~group::release-and-deploy"
title: "Cells ADR 015: Ring definition for Protocells"
toc_hide: true
---

## Context

The definition of rings and responsibility for ownership over deployments to them has changed since the discussion in [Application Deployment with a Cellular Architecture]. This ADR is an attempt to clarify the rings that will exist for [Protocells], which rings will house the cells containing the first few cohorts of users, and the ownership boundary for auto-deploy to Protocells.[^1]

## Decision

1. Ring 0 will contain only the QA cell
1. Ring 1 will contain one (or more) cells where we will import data for the first few cohorts of users
1. Changes will be deployed to Ring 0 in parallel with `gstg-cny`
1. Changes will be deployed to Ring 1 in parallel with `gprd`
1. Successful QA in Ring 0 will be a new prerequisite for packages to proceed to the main stage (`gstg` and `gprd`) of the Legacy cell
1. Release managers will be responsible for ensuring the continuous deployment of changes in the GitLab and other related codebases ([Auto-deploy process]). This includes changes to the tenant model fields `prerelease_version` and `gitlab_custom_helm_chart.version`

Discussion related to the following topics is out of scope of this ADR:

1. The ability to roll-back deployments and decoupling post-deployment migrations and configuration changes is out of scope at the moment. While we intend to work on this before the initial rollout, there are some unknowns, so we will not introduce any dependence on these features.
1. Responsibility for configuration changes (such as Instrumentor version upgrades or changes to other fields in the tenant model) will also be discussed at a later point
1. Ring 2 is out of scope, because we do not plan to create ring 2 or add any cells to it during the initial rollout of Protocells

## Consequences

[Protocells] will co-exist with the legacy Cell during the initial roll-out, so we will continue to use the auto-deploy deployment pipeline to orchestrate deployments. This pipeline is essentially identical to what was suggested in the [[Co-existence of the legacy infrastructure and Cells] section of the [original deployments blueprint], barring some minor changes.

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

[Application Deployment with a Cellular Architecture]: https://handbook.gitlab.com/handbook/engineering/architecture/design-documents/cells/infrastructure/deployments/#ring-deployment
[original deployments blueprint]: https://handbook.gitlab.com/handbook/engineering/architecture/design-documents/cells/infrastructure/deployments/#ring-deployment
[Auto-deploy process]: https://gitlab.com/gitlab-org/release/docs/-/blob/master/general/deploy/auto-deploy.md
[Protocells]: https://gitlab.com/groups/gitlab-com/gl-infra/-/epics/1616
[Co-existence of the legacy infrastructure and Cells]: https://handbook.gitlab.com/handbook/engineering/architecture/design-documents/cells/infrastructure/deployments/#co-existence-of-the-legacy-infrastructure-and-cells

[^1]: This ADR is a result of the discussion that we had at https://gitlab.com/groups/gitlab-com/gl-infra/-/epics/1619#note_2660377621 and https://gitlab.com/gitlab-com/gl-infra/delivery/-/issues/21384#note_2663367292.
