---
title: "Multi-Platform Gateway"
status: ongoing
creation-date: "2025-12-09"
authors: ["@donnaalexandra"]
coach: ["@andrewn"]
approvers: ["@andrewn"]
owning-stage: "~devops::platforms"
participating-stages: ["~devops::gitlab delivery", "~devops::sec"]
toc_hide: true
---

<!-- This renders the design document header on the detail page, so don't remove it-->

{{< engineering/design-document-header >}}

## Summary

Establish a standardized gateway layer for GitLab.com
that aligns with architectural directions for Dedicated, Cells, and [Cloud-Native Self-Managed installations](../selfmanaged_segmentation/).

This initiative provides production-scale dogfooding of the [Packaged Envoy Gateway solution](https://gitlab.com/gitlab-org/charts/gitlab/-/blob/master/doc/architecture/decisions.md?ref_type=heads#bundling-envoy-gateway)
proposed by Delivery::Operate as a solution to handle the [NGINX Ingress Retirement](#nginx-retirement),
while delivering a platform to support the unified authentication and routing layer required for the [New Auth Stack](../new_auth_stack/).

See [Gateway API and Self-Managed Considerations](#gateway-api-and-self-managed-considerations) for further detail on understood implications of using a bundled Gateway solution.

> [!important] Key Value
>
> Reduce architectural divergence and operational complexity, whilst supporting critical cross-functional initiatives such as Auth Architecture.

## Business Objectives

1. **Architectural Alignment**: Converge on a single gateway pattern across GitLab.com, Dedicated, Cells, and Self-Managed to reduce maintenance burden and knowledge silos, enabling innovation across multiple platforms.
1. **Auth Simplification**: Support the Auth team’s efforts to provide a unified Authentication/ Authorization layer, by enabling them with a platform they can build on.
1. **Production Validation**: Dogfood Delivery::Operate team’s gateway solutions at GitLab.com scale, identifying issues before customer deployments (rolled out through non-prod environments first, of course).
1. **Cells Readiness**: Establish routing infrastructure that supports Cells Architecture.
1. **Operational Excellence**: Reduce incident response and maintenance complexity by having consistent gateway behavior across all deployment types.

## Motivation

### Faster Feature Delivery and Strategic Initiative Enablement

A standardized gateway simplifies our platform offerings by supporting a single ingress configuration that underpins GitLab.com, Dedicated, Cells, and Self-Managed. This reduces duplicate efforts across the organization, and unblocks critical cross-platform initiatives like Auth Architecture, whilst supporting the Cells rollout. This offers a centralized mechanism for cross-platform innovation.

### Reduced Operational Costs and Complexity

Consolidating on a single gateway pattern for ingress eliminates the need for specialized expertise in HAProxy, NGINX and multiple load balancers. This reduces operational costs (see [internal issue](https://gitlab.com/gitlab-com/gl-infra/production-engineering/-/issues/28064) for analysis) and complexity associated with managing these systems, and enabling faster incident response across supported platforms through unified runbooks and observability.

### Improved Reliability and Customer Experience

Dogfooding the gateway solution offered by the [Cloud Native GitLab Helm Chart](https://gitlab.com/gitlab-org/charts/gitlab) provides an opportunity to validate gateway resilience at scale, ensuring that we deliver a reliable, performant, and secure ingress layer to our Self-Managed customers.

## Current State

**Gateway Architecture Across Platforms:**

- **GitLab.com**: Traffic flows through Cloudflare (WAF/DDoS/CDN) and HTTP Router Worker, then to the GCP Load Balancer, through HAProxy VMs (Main, CI, Pages, Registry), and finally to NGINX Ingress in GKE (Google Kubernetes Engine).
- **Cells**: Traffic flows through Cloudflare HTTP Router Worker to cloud-provisioned load balancers, then to NGINX Ingress in Kubernetes clusters.
- **Dedicated**: Traffic flows through Cloudflare to cloud-provisioned load balancers, then to NGINX Ingress in Kubernetes clusters.
- **Self-Managed**: The GitLab Helm Chart currently supports three proxy offerings (NGINX Ingress, Traefik, and HAProxy) in customer-managed Kubernetes clusters, though customers can always bring their own proxy configuration.

**Key Challenges:**

- Multiple ingress technologies require different expertise and operational procedures.
- Separate runbooks, monitoring dashboards, and incident response processes for each platform.
- Proxy-level features must be implemented and maintained separately across platforms, potentially slowing feature releases and time-to-market.
- Architectural divergence creates knowledge silos and limits cross-platform collaboration.

```mermaid
graph TB
   subgraph GitLabCom["GitLab.com"]
       direction TB
       Internet1[Internet Traffic]

       subgraph CF1["Cloudflare"]
           CF_WAF1[WAF/DDoS/CDN]
           CF_Worker1[HTTP Router Worker]
       end

   subgraph Cells["Cells (Cell 1, Cell N...)"]
       direction TB

       CF_Worker1 -.->|Protocell Traffic| CellsNLB

       subgraph CellsAWS["Cloud Provider"]
           CellsNLB[Load Balancer<br/>K8s-provisioned]

           subgraph CellsEKS["Kubernetes Cluster"]
               CellsNGINX[NGINX Ingress]

               CellsApps[Application Services]
           end
       end

       CellsNLB --> CellsNGINX
       CellsNGINX --> CellsApps
   end

       subgraph GCP1["Google Cloud Platform"]
           GCPLB1[GCP Load Balancer]

           subgraph HAProxy1["HAProxy VMs"]
               HAP_Main1[HAProxy Main]
               HAP_CI1[HAProxy CI]
               HAP_Pages1[HAProxy Pages]
               HAP_Registry1[HAProxy Registry]
           end

           subgraph GKE1["Google Kubernetes Engine"]
               NGINX_Main1[NGINX Ingress]
               Apps1[Application Services]
           end
       end

       Internet1 --> CF_WAF1
       Internet1 -.->|Pages & Registry<br/>Bypass Cloudflare| GCPLB1
       CF_WAF1 --> CF_Worker1
       CF_Worker1 -->|Legacy Cell| GCPLB1
       GCPLB1 --> HAP_Main1
       GCPLB1 --> HAP_CI1
       GCPLB1 --> HAP_Pages1
       GCPLB1 --> HAP_Registry1
       HAP_Main1 --> NGINX_Main1
       HAP_CI1 --> NGINX_Main1
       HAP_Pages1 --> NGINX_Main1
       HAP_Registry1 --> NGINX_Main1
       NGINX_Main1 --> Apps1
   end

   subgraph Dedicated
       direction TB
       Internet2[Internet Traffic]

       CF2[Cloudflare]

       subgraph AWS["Cloud Provider"]
           NLB[Load Balancer<br/>K8s-provisioned]

           subgraph EKS["Kubernetes Cluster"]
               NGINX_Ded[NGINX Ingress]
               Apps2[Application Services]
           end
       end

       Internet2 --> CF2
       CF2 --> NLB
       NLB --> NGINX_Ded
       NGINX_Ded --> Apps2
   end

   classDef legacy fill:#ff6b6b,stroke:#c92a2a,color:#000
   classDef deprecating fill:#ff922b,stroke:#fd7e14,color:#000
   classDef cloud fill:#74c0fc,stroke:#1971c2,color:#000

   class HAP_Main1,HAP_CI1,HAP_Pages1,HAP_Registry1 legacy
   class NGINX_Main1,NGINX_Ded,CellsNGINX deprecating
   class CF_WAF1,CF_Worker1,GCPLB1,CF2,NLB,CellsNLB cloud

```

## Goals

## Implementation Phases

### Phase 1: GitLab.com Pilot and Auth Unblocking (FY27 Q1)

- **Objective**: Deploy and validate Envoy Gateway in non-production GitLab.com environments, ensuring it is production ready and can support the Auth Architecture initiative.
- **Key Activities**:
  - Deploy Packaged Envoy Gateway to pre-production and staging environments.
  - Test the Envoy Gateway offering from Delivery::Operate team at scale.
  - Develop and implement observability (metrics, logging, tracing) for the new gateway.
  - Conduct performance and reliability testing.
  - Collaborate with Auth Architecture team to enable unified authentication/authorization flows.
  - Gather feedback and iterate on configuration and operational procedures.
- **Success Metrics**:
  - Envoy Gateway successfully validated in non-production environments.
  - Comprehensive observability and monitoring in place.
  - Auth Architecture team unblocked and able to build on the gateway platform.
  - Operational runbooks and documentation created.
  - Graceful degradation validation - confirm Envoy Gateway won't send traffic to failing backends.

### Phase 2: GitLab.com Production Rollout (FY27 Q2)

- **Objective**: Roll out Envoy Gateway to GitLab.com production, fully replacing NGINX Ingress [which is being retired in March 2026](#nginx-retirement).
- **Key Activities**:
  - Migrate traffic segments progressively to the Envoy Gateway.
  - Work with the Auth team to integrate unified authentication/authorization flows into production.
  - Decommission NGINX Ingress instances on GitLab.com.
  - Refine operational procedures and incident response for the gateway.
- **Success Metrics**:
  - NGINX Ingress fully retired from GitLab.com production.
  - All traffic routed through Envoy Gateway.
  - Auth integration validated in production.
  - Reduced operational overhead compared to previous NGINX Ingress.

```mermaid
graph TB
    subgraph GitLabCom["GitLab.com"]
        direction TB
        Internet1[Internet Traffic]

        subgraph CF1["Cloudflare"]
            CF_WAF1[WAF/DDoS/CDN]
            CF_Worker1[HTTP Router Worker]
        end

        subgraph GCP1["Google Cloud Platform"]
            GCPLB1[GCP Load Balancer]

            subgraph HAProxy1["HAProxy VMs"]
                HAP_Main1[HAProxy Main]
                HAP_CI1[HAProxy CI]
                HAP_Pages1[HAProxy Pages]
                HAP_Registry1[HAProxy Registry]
            end

            subgraph GKE1["Google Kubernetes Engine"]
                ENVOY_Main1[Envoy Gateway]

                Apps1[Application Services]
            end
        end

        subgraph Cells["Cells (Cell 1, Cell N...)"]
            subgraph CellsAWS["Cloud Provider"]
                CellsNLB[Load Balancer<br/>K8s-provisioned]

                subgraph CellsEKS["Kubernetes Cluster"]
                    CellsENVOY[Envoy Gateway]

                    CellsApps[Application Services]
                end
            end
        end

        Internet1 --> CF_WAF1
        Internet1 -.->|Pages & Registry<br/>Bypass Cloudflare| GCPLB1
        CF_WAF1 --> CF_Worker1
        CF_Worker1 -->|Legacy Cell| GCPLB1
        CF_Worker1 -.->|Protocell Traffic| CellsNLB
        GCPLB1 --> HAP_Main1
        GCPLB1 --> HAP_CI1
        GCPLB1 --> HAP_Pages1
        GCPLB1 --> HAP_Registry1
        HAP_Main1 --> ENVOY_Main1
        HAP_CI1 --> ENVOY_Main1
        HAP_Pages1 --> ENVOY_Main1
        HAP_Registry1 --> ENVOY_Main1
        ENVOY_Main1 --> Apps1
        CellsNLB --> CellsENVOY
        CellsENVOY --> CellsApps
    end

    subgraph Dedicated
        direction TB
        Internet2[Internet Traffic]

        CF2[Cloudflare]

        subgraph AWS["Cloud Provider"]
            NLB[Load Balancer<br/>K8s-provisioned]

            subgraph EKS["Kubernetes Cluster"]
                ENVOY_Ded[Envoy Gateway]

                Apps2[Application Services]
            end
        end

        Internet2 --> CF2
        CF2 --> NLB
        NLB --> ENVOY_Ded
        ENVOY_Ded --> Apps2
    end

    classDef legacy fill:#ff6b6b,stroke:#c92a2a,color:#000
    classDef modern fill:#51cf66,stroke:#2f9e44,color:#000
    classDef cloud fill:#74c0fc,stroke:#1971c2,color:#000

    class HAP_Main1,HAP_CI1,HAP_Pages1,HAP_Registry1 legacy
    class ENVOY_Main1,ENVOY_Ded,CellsENVOY modern
    class CF_WAF1,CF_Worker1,GCPLB1,CF2,NLB,CellsNLB cloud

```

### Phase 3: HAProxy Deprecation (FY27 Q3)

- **Objective**: Deprecate and remove HAProxy VMs from GitLab.com infrastructure using a strangler pattern.
- **Key Activities**:
  - Gradually migrate HAProxy-specific functionality to Envoy Gateway using a strangler pattern.
  - Route increasing portions of traffic through Envoy Gateway while maintaining HAProxy as a fallback.
  - Decommission HAProxy VMs (Main, CI, Pages, Registry) incrementally as traffic migration completes.
  - Simplify the GitLab.com ingress stack.
  - Update operational procedures and runbooks.
- **Success Metrics**:
  - HAProxy fully deprecated and removed from GitLab.com.
  - Simplified, unified gateway architecture in place.
  - No performance or reliability regressions during migration.
  - Smooth transition with minimal customer impact.

```mermaid
graph TB
    subgraph GitLabCom["GitLab.com"]
        direction TB
        Internet1[Internet Traffic]

        subgraph CF1["Cloudflare"]
            CF_WAF1[WAF/DDoS/CDN]
            CF_Worker1[HTTP Router Worker]
        end

        subgraph GCP1["Google Cloud Platform"]
            GCPLB1[GCP Load Balancer]

            subgraph HAProxy1["HAProxy VMs"]
                HAP_Main1[HAProxy Main]
                HAP_CI1[HAProxy CI]
            end

            subgraph GKE1["Google Kubernetes Engine"]
                ENVOY_Main1[Envoy Gateway]

                Apps1[Application Services]
            end
        end

        subgraph Cells["Cells (Cell 1, Cell N...)"]
            subgraph CellsAWS["Cloud Provider"]
                CellsNLB[Load Balancer<br/>K8s-provisioned]

                subgraph CellsEKS["Kubernetes Cluster"]
                    CellsENVOY[Envoy Gateway]

                    CellsApps[Application Services]
                end
            end
        end

        Internet1 --> CF_WAF1
        Internet1 -.->|Pages & Registry<br/>Bypass Cloudflare| GCPLB1
        CF_WAF1 --> CF_Worker1
        CF_Worker1 -->|Legacy Cell| GCPLB1
        CF_Worker1 -.->|Protocell Traffic| CellsNLB
        GCPLB1 -->|Main Traffic| HAP_Main1
        GCPLB1 -->|CI Traffic| HAP_CI1
        GCPLB1 -->|Pages Traffic| ENVOY_Main1
        GCPLB1 -->|Registry Traffic| ENVOY_Main1
        HAP_Main1 --> ENVOY_Main1
        HAP_CI1 --> ENVOY_Main1
        ENVOY_Main1 --> Apps1
        CellsNLB --> CellsENVOY
        CellsENVOY --> CellsApps
    end

    subgraph Dedicated
        direction TB
        Internet2[Internet Traffic]

        CF2[Cloudflare]

        subgraph AWS["Cloud Provider"]
            NLB[Load Balancer<br/>K8s-provisioned]

            subgraph EKS["Kubernetes Cluster"]
                ENVOY_Ded[Envoy Gateway]

                Apps2[Application Services]
            end
        end

        Internet2 --> CF2
        CF2 --> NLB
        NLB --> ENVOY_Ded
        ENVOY_Ded --> Apps2
    end

    classDef legacy fill:#ff6b6b,stroke:#c92a2a,color:#000
    classDef strangling fill:#ffa94d,stroke:#fd7e14,color:#000
    classDef modern fill:#51cf66,stroke:#2f9e44,color:#000
    classDef cloud fill:#74c0fc,stroke:#1971c2,color:#000

    class HAP_Main1,HAP_CI1 legacy
    class ENVOY_Main1,ENVOY_Ded,CellsENVOY modern
    class CF_WAF1,CF_Worker1,GCPLB1,CF2,NLB,CellsNLB cloud
```

### Goal State

- **Unified Platform Foundation**: Envoy Gateway being utilized across GitLab.com, Cells, Dedicated, and Self-Managed provides a consistent, cloud-native ingress layer that simplifies operations and enables cross-platform innovation.
- **Operational Excellence**: Eliminates legacy infrastructure (HAProxy, Chef), reduces configuration complexity, enables autoscaling, and provides superior observability for faster incident response and troubleshooting.
- **Faster Feature Delivery**: Gateway-level features are implemented once and deployed everywhere, unblocking strategic initiatives like Auth Architecture and enabling rapid iteration on security and performance improvements.

```mermaid
graph TB
   subgraph GitLabCom["GitLab.com - Final State"]
       direction TB
       Internet1[Internet Traffic]

       subgraph CF1["Cloudflare"]
           CF_WAF1[WAF/DDoS/CDN]
           CF_Worker1[HTTP Router Worker]
       end

       subgraph GCP1["Google Cloud Platform"]
           GCPLB1[GCP Load Balancer]

           subgraph GKE1["Google Kubernetes Engine"]
               ENVOY_Main1[Envoy Gateway]

               Apps1[Application Services]
           end
       end

       subgraph Cells["Cells (Cell 1, Cell N...)"]
           subgraph CellsAWS["Cloud Provider"]
               CellsNLB[Load Balancer<br/>K8s-provisioned]

               subgraph CellsEKS["Kubernetes Cluster"]
                   CellsENVOY[Envoy Gateway]

                   CellsApps[Application Services]
               end
           end
       end

       Internet1 --> CF_WAF1
       Internet1 -.->|Pages & Registry<br/>Bypass Cloudflare| GCPLB1
       CF_WAF1 --> CF_Worker1
       CF_Worker1 -->|Legacy Cell| GCPLB1
       CF_Worker1 -.->|Protocell Traffic| CellsNLB
       GCPLB1 --> ENVOY_Main1
       ENVOY_Main1 --> Apps1
       CellsNLB --> CellsENVOY
       CellsENVOY --> CellsApps
   end

   subgraph Dedicated
       direction TB
       Internet2[Internet Traffic]

       CF2[Cloudflare]

       subgraph AWS["Cloud Provider"]
           NLB[Load Balancer<br/>K8s-provisioned]

           subgraph EKS["Kubernetes Cluster"]
               ENVOY_Ded[Envoy Gateway]

               Apps2[Application Services]
           end
       end

       Internet2 --> CF2
       CF2 --> NLB
       NLB --> ENVOY_Ded
       ENVOY_Ded --> Apps2
   end

   classDef modern fill:#51cf66,stroke:#2f9e44,color:#000
   classDef cloud fill:#74c0fc,stroke:#1971c2,color:#000

   class ENVOY_Main1,ENVOY_Ded,CellsENVOY modern
   class CF_WAF1,CF_Worker1,GCPLB1,CF2,NLB,CellsNLB cloud

```

## Dependent Projects

- **Simplified Rate Limiting**: Unblock and implement [simplified rate limiting configuration](../rate_limiting_simplification/) across all platforms through the unified gateway. With authentication handled at the gateway layer, we have the opportunity to implement more sophisticated rate limiting strategies that differentiate between authenticated and unauthenticated traffic, allowing us to protect the GitLab application by rate limiting authenticated traffic further up the stack. This enables fine-grained control over resource consumption and reduces the risk of platform abuse impacting availability.
- **Opinionated Platform Approach**: Establish an opinionated platform approach that makes rolling out new components easy and consistent, reducing operational burden and accelerating feature delivery.
- **Advanced Features**: Explore and implement advanced gateway features (e.g., advanced routing functionality, request and response filtering, weighted routing for improved canary deployments, etc).

## Considerations

### HAProxy Deprecation - why is this being considered?

HAProxy is a critical piece of legacy infrastructure that presents several operational and strategic challenges:

**Infrastructure and Maintenance:**

- **Chef-managed configuration**: [HAProxy](https://gitlab.com/gitlab-cookbooks/gitlab-haproxy) relies on [Chef](https://gitlab.com/gitlab-com/gl-infra/chef-repo) for configuration management, which is legacy infrastructure that is not well maintained. Removing HAProxy eliminates a critical dependency on Chef, reducing technical debt.
- **Slow configuration rollouts**: HAProxy configuration changes can take between 2-6 hours to rollout across 89 nodes, depending on urgency. All changes require 2 MRs, with variable approval time on each review, and either manual Chef runs or relying on automatic Chef runs every 30-60 minutes to apply changes out across all nodes. This slow feedback loop limits our ability to respond quickly to operational needs.
- **Manual scaling**: HAProxy does not autoscale, requiring manual MRs, reviews, and rollouts to adjust capacity. This often means we are over-provisioned and waste infrastructure resources, which ultimately build up costs overtime in the order of magnitude of hundreds of thousands of dollars per year (for more detail [see this internal analysis](https://gitlab.com/gitlab-com/gl-infra/production-engineering/-/issues/28064)).
- **Gameday and Disaster Recovery**: HAProxy requires [quarterly SRE-led gamedays](https://runbooks.gitlab-static.net/disaster-recovery/recovery-measurements/#haproxytraffic-routing-zonal-outage-dr-process-time) to practice failover scenarios. Envoy Gateway's Kubernetes-native autoscaling and automatic traffic rerouting reduce the need for manual disaster recovery exercises.

**Operational and Reliability Challenges:**

- **Platform inconsistency**: HAProxy is only used on GitLab.com, creating routing logic inconsistencies with Dedicated, Cells, and Self-Managed deployments. This divergence increases operational complexity and limits knowledge transfer across teams.
- **Incident source**: HAProxy is often the cause of unexpected behavior and incidents ([120 incidents reference HAProxy](https://gitlab.com/gitlab-com/gl-infra/production/-/issues/?sort=updated_desc&state=all&label_name%5B%5D=incident&search=haproxy&first_page_size=100) in some way at the time of writing this document). Notable examples include [unexpected un-draining of Canary](https://app.incident.io/gitlab/incidents/4457) as a primary traffic source, which [can cause cascading failures](https://app.incident.io/gitlab/incidents/4485) and customer impact.
- **Limited observability**: HAProxy has limited observability capabilities. While [some metrics](https://dashboards.gitlab.net/goto/ff6lqokvqvnr4e?orgId=1) and [logs exist](https://runbooks.gitlab-static.net/frontend/haproxy-logging/), they are not useful for investigation. Logs are output to GCS buckets and are difficult to parse, making incident response and troubleshooting time-consuming.

**Strategic Alignment:**

Deprecating HAProxy aligns with the strategic goal of establishing a single unified base that underpins all platforms. By removing this GitLab.com-specific component, we enable architectural convergence and create a foundation for innovation across multiple platforms. This unified approach reduces maintenance burden, enables faster feature delivery, and allows teams to innovate on a consistent platform rather than managing platform-specific solutions.

### Auth Architecture Requirements

The New Auth Stack requires Envoy Proxy as the L7 Ingress Firewall at both L2 (Cell/Deployment Unit) and L1 (Regional Request Plane) layers, acting as the policy enforcement point that delegates authorization decisions to the Secure Token Service (STS). **This design document focuses primarily on the L2 (Cell/Deployment Unit) layer deployment.**

The Auth Architecture team formally adopted Envoy (via [ADR-005](https://gitlab.com/gitlab-org/architecture/auth-architecture/design-doc/-/blob/main/decisions/005_adopt_envoy.md?ref_type=heads)) for its filter-based architecture, dynamic xDS configuration, and native external authorization support. [Early sandbox experience](https://gitlab.com/groups/gitlab-org/-/epics/19363#note_2905765147) confirms zero-downtime updates, strong observability, and is suitable for their requirements.

Adopting Envoy as the unified gateway enables consistent auth enforcement across all platforms and unblocks the New Auth Stack initiative.

The following diagram is intended to illustrate the goal state for regional and cell level Envoy deployments required for New Auth. More detail on this can be found in [CY/CP AuthN/Z Architecture Redesign](https://gitlab.com/groups/gitlab-org/-/epics/18488) (Internal only).

```mermaid
graph TB
   subgraph GitLabCom["GitLab.com - Final State"]
       direction TB
       Internet1[Internet Traffic]

       subgraph CF1["Cloudflare"]
           CF_WAF1[WAF/DDoS/CDN]
           CF_Worker1[HTTP Router Worker]
       end

       subgraph L1["L1: Regional Request Plane"]
           L1_ENVOY[Envoy Gateway]
       end

       subgraph GCP1["Google Cloud Platform"]
           GCPLB1[GCP Load Balancer]

           subgraph GKE1["Google Kubernetes Engine"]
               ENVOY_Main1[Envoy Gateway]

               Apps1[Application Services]
           end
       end

       subgraph Cells["Cells (Cell 1, Cell N...)"]
           subgraph CellsAWS["Cloud Provider"]
               CellsNLB[Load Balancer K8s-provisioned]

               subgraph CellsEKS["Kubernetes Cluster"]
                   CellsENVOY[Envoy Gateway]

                   CellsApps[Application Services]
               end
           end
       end

       Internet1 --> CF_WAF1
       Internet1 -.->|Pages & Registry<br/>Bypass Cloudflare| L1_ENVOY
       CF_WAF1 --> CF_Worker1
       CF_Worker1 --> L1_ENVOY
       L1_ENVOY -->|Legacy Cell| GCPLB1
       L1_ENVOY -.->|Protocell Traffic| CellsNLB
       GCPLB1 --> ENVOY_Main1
       ENVOY_Main1 --> Apps1
       CellsNLB --> CellsENVOY
       CellsENVOY --> CellsApps
   end

   subgraph Dedicated
       direction TB
       Internet2[Internet Traffic]

       CF2[Cloudflare]

       subgraph AWS["Cloud Provider"]
           NLB[Load Balancer K8s-provisioned]

           subgraph EKS["Kubernetes Cluster"]
               ENVOY_Ded[Envoy Gateway]

               Apps2[Application Services]
           end
       end

       Internet2 --> CF2
       CF2 --> NLB
       NLB --> ENVOY_Ded
       ENVOY_Ded --> Apps2
   end

   classDef modern fill:#51cf66,stroke:#2f9e44,color:#000
   classDef cloud fill:#74c0fc,stroke:#1971c2,color:#000
   classDef plane fill:#fab005,stroke:#f08c00,color:#000

   class ENVOY_Main1,ENVOY_Ded,CellsENVOY,L1_ENVOY modern
   class CF_WAF1,CF_Worker1,GCPLB1,CF2,NLB,CellsNLB cloud
```

### NGINX Retirement

[NGINX Ingress is being retired in March 2026](https://kubernetes.io/blog/2025/11/11/ingress-nginx-retirement/), however it is currently used across all GitLab platforms (GitLab.com, Cells, and Dedicated). The Delivery::Operate team has committed to [shipping Envoy Gateway as the replacement](https://gitlab.com/gitlab-org/charts/gitlab/-/merge_requests/4666) in the GitLab Helm Chart, with ongoing discussions for what this means for [Dedicated](https://gitlab.com/gitlab-com/gl-infra/software-delivery/operate/team-tasks/-/work_items/15). This initiative aligns with and supports those retirement efforts by ensuring a path to production validation for replacing NGINX Ingress with Envoy Gateway for GitLab.com.

### Premature Network Terminations

Some customer jobs have been stuck running indefinitely after the upgrade of GKE clusters to Google Dataplane V2 in August 2025 [introduced a significant problem](https://gitlab.com/gitlab-com/gl-infra/production/-/issues/20469) due to API and Git transfers being prematurely terminated. When readiness probes fail (caused by Puma workers being overloaded with slow requests), Cilium terminates in-flight connections before NGINX has a chance to send responses. This is particularly problematic for CI runners, where GitLab thinks a job is running but the runner never receives the HTTP response because the network connection was terminated.

While a partial solution was implemented by moving `/api/jobs/v4/requests` to a separate `ci-jobs-api` deployment, the root cause remains: readiness probes fail when Puma workers are overloaded. Envoy Gateway provides a more robust solution through:

- **Better load balancing**: Envoy Gateway can implement intelligent load balancing that directs traffic to available workers rather than relying on simple readiness probes
- **Connection management**: Superior handling of long-lived connections and graceful connection draining
- **Load shedding**: Built-in mechanisms to shed load before connections are terminated
- **Observability**: Better visibility into connection health and termination events

Adopting Envoy Gateway would [help address this architectural issue](https://gitlab.com/groups/gitlab-com/gl-infra/-/epics/1773) and prevent premature connection terminations across all platforms.

The root cause requires addressing in multiple ways:

- **Optimization**: Speed up commonly-used endpoints through better caching or smarter implementations
- **Rate-limiting**: Limit some of these calls to prevent overload
- **Load-shedding**: Implement mechanisms to shed load before connections are terminated
- **Intelligent load balancing**: Direct traffic to free threads/workers rather than using simple round-robin
- **Cilium improvements**: Verify that upstream patches resolve the connection termination issue

### Gateway API and Self-Managed Considerations

Bundling Envoy Gateway intentionally diverges from the [Gateway API](https://gateway-api.sigs.k8s.io/) intended persona separation, where infrastructure providers (not applications) would install controllers and cluster operators would provision Gateways separately from application deployments.

For GitLab.com (and Dedicated), bundling Envoy Gateway is justified because:

- Many cloud providers' Gateway implementations do not support TCPRoutes, which are required to expose GitLab for SSH traffic.
- It provides FIPS-compliant customers (including Dedicated for Government) a path to migrate from the bundled NGINX Ingress.
- It streamlines adoption across GitLab-managed infrastructure and simplifies the transition from existing bundled Ingress controllers.
- It enables adoption of Envoy, which other GitLab functionalities (including Auth Architecture) depend on.

For Self-Managed deployments, [the direction is to provide customers with the choice to select their own Gateway API controller](https://gitlab.com/gitlab-org/charts/gitlab/-/merge_requests/4666) provided it meets the requirements (primarily TCPRoute support). Customers with special or unusual configuration requirements for their Gateways should be able to manage and configure the Gateway themselves. This aligns with Gateway API's intended persona separation and respects the operational autonomy of Self-Managed customers.

### IPv6 Support

GitLab.com currently lacks [comprehensive IPv6 support](https://gitlab.com/groups/gitlab-com/gl-infra/-/epics/1656). Adopting Envoy Gateway would essentially provide this functionality for free, as Envoy Gateway has native IPv6 support, enabling GitLab.com to serve IPv6 traffic and improve accessibility for users and organizations operating in IPv6-first environments. This has been a highly requested feature for [registry.gitlab.com](https://gitlab.com/gitlab-com/gl-infra/production-engineering/-/issues/18058), providing additional incentive to proceed with this solution.

## Alternative Solutions

### Custom Rollout of Envoy Gateway for GitLab.com

Deploying Envoy Gateway to GitLab.com as an isolated custom offering without aligning with the broader Cloud Native GitLab Helm Chart, might work initially. However, this approach risks creating divergence between platforms and introducing configuration, observability, and operational maintenance challenges as we attempt to align the gateway over time. See [cost of divergence analysis](https://gitlab.com/gitlab-com/gl-infra/production-engineering/-/issues/28064) (Internal only) for further detail.

### Alternative Proxy Options

While other proxy solutions exist (Istio, Kong, etc.), we are not pursuing them at this time. The [Auth Architecture team has already standardized on Envoy Proxy](https://gitlab.com/gitlab-org/architecture/auth-architecture/design-doc/-/merge_requests/39) as the foundation for the unified authentication and authorization layer. Additionally, the Delivery::Operate team has committed to shipping [Envoy Gateway with the Cloud Native GitLab Helm Chart](https://gitlab.com/gitlab-org/charts/gitlab/-/merge_requests/4666). Given these strategic decisions and the alignment they provide, further investigation into alternative proxies would introduce unnecessary divergence and delay critical initiatives without providing additional value.

Envoy does solve the problem at a reasonable level of inspection, but this approach trades speed of delivery over a more comprehensive analysis of all available proxy options. We are accepting this trade-off to unblock the Auth Architecture initiative and align with existing strategic commitments.
