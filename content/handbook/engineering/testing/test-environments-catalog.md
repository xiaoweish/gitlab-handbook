# GitLab Test Environments Catalog

This page provides a catalog of test environments available at GitLab for .com, Self-Managed, and Dedicated platforms.

## Overview

This catalog documents the various test environments used across GitLab, including their purpose, ownership, deployment model, and key characteristics. The information is organized to help developers and other stakeholders understand what environments are available and how to use them.

## Environment Catalog

| Environment Name | Type | Platform | Project/Repository | Owner/DRI | Purpose | More Details |
|-----------------|------|----------|-------------------|-----------|---------|--------------|
| **GitLab.com Staging** | Live | GitLab.com | [Infrastructure Environments](https://handbook.gitlab.com/handbook/engineering/infrastructure/environments/) | Infrastructure Team | Pre-production testing for GitLab.com deployments | Part of the deployment pipeline: staging-canary → staging → canary → production |
| **GitLab.com Canary** | Live | GitLab.com | [Infrastructure Environments](https://handbook.gitlab.com/handbook/engineering/infrastructure/environments/) | Infrastructure Team | Gradual rollout testing before full production | Receives deployments before full production rollout |
| **GitLab.com Production** | Live | GitLab.com | [Infrastructure Environments](https://handbook.gitlab.com/handbook/engineering/infrastructure/environments/) | Infrastructure Team | Production environment for GitLab.com | Main SaaS platform |
| **Staging Ref** | Live | Self-Managed | [Staging-Ref GET Config](https://gitlab.com/gitlab-org/quality/gitlab-environment-toolkit-configs/staging-ref) | `group::release-and-deploy` | Geo testing and validation | [Handbook](https://handbook.gitlab.com/handbook/engineering/infrastructure/environments/staging-ref/). Shared environment, discussion about deprecation in favor of Release Environments. Rebuild process documented. |
| **Release Environments** | Ephemeral | Self-Managed | [Release Environments](https://gitlab.com/gitlab-com/gl-infra/release-environments) | `group::release-and-deploy` | Validation for backports to maintained versions | Critical validation infrastructure for GitLab's release processes, uses GET for stable branch testing |
| **Review Apps** | Ephemeral | GitLab.com | [Infrastructure Environments](https://handbook.gitlab.com/handbook/engineering/infrastructure/environments/) | Development Teams | Per-MR testing environments | Automatically created for merge requests |
| **Dedicated Test Sandbox** | Live | Dedicated | [Dedicated Test Sandbox](https://dedicatedtestsandbox.gitlab-private.org/users/sign_in) | Support Team | Support team testing and reproduction | Static dedicated sandbox for Support workflows. [Support Handbook](https://handbook.gitlab.com/handbook/support/workflows/dedicated/#test-and-reproduction-on-gitlab-dedicated-instance) |
| **Dedicated Instrumentor Review Apps** | Ephemeral | Dedicated | [Instrumentor](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/instrumentor) | Dedicated SRE Team | Dedicated SRE sandbox for verifying changes | [Setup Guide](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/team/-/blob/main/engineering/sandbox-setup.md). Runs E2E suite as smoke test. [Testing Docs](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/instrumentor/-/blob/main/docs/testing.md) |
| **Dedicated UAT** | Live | Dedicated | [Switchboard UAT](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/sandbox/switchboard_uat) | Dedicated Team | User acceptance testing for Dedicated | Test environment for Dedicated automation |
| **Reference Architecture Tester (RAT)** | Ephemeral | Self-Managed | [Reference Architecture Tester](https://gitlab.com/gitlab-org/distribution/reference-architecture-tester) | `group::build` (formerly Distribution) | Multi-node deployment validation in Omnibus MRs | Provisions environment, runs full E2E suite, then destroys. Used in Omnibus MR pipelines and nightly FIPS testing. GCP project: `gitlab-build-4c16cc9e` |
| **GitLab Sandbox Cloud** | Ephemeral | Multi-platform | [GitLab Sandbox Cloud](https://handbook.gitlab.com/handbook/company/infrastructure-standards/realms/sandbox/) | Support Team | Support engineer testing across cloud providers | GCP, AWS, Azure testing. [Support Workflows](https://handbook.gitlab.com/handbook/support/workflows/test_env/). Uses gitlabsandbox.cloud realm |
| **CustomersDot Staging** | Live | SaaS Application | [CustomersDot](https://gitlab.com/gitlab-org/customers-gitlab-com) | GTM Systems Team | GTM SaaS application testing | Connected with Zuora Central Sandbox. [GTM Environments](https://handbook.gitlab.com/handbook/sales/field-operations/sales-systems/gtm-integrated-environments/) |
| **GDK (GitLab Development Kit)** | Local | Development | [GDK](https://gitlab.com/gitlab-org/gitlab-development-kit) | Development Teams | Local development environment | Single-node development setup. Note: Does not fully replicate self-managed (e.g., gitlab.yml is directly editable unlike Omnibus/Charts) |
| **Charts Review Apps** | Ephemeral | Kubernetes (Cloud Native) | [GitLab Charts](https://gitlab.com/gitlab-org/charts/gitlab) | `group::build` | Helm chart validation | Deployed to EKS and GKE clusters. Runs E2E and RSpec tests. [Charts Development](https://docs.gitlab.com/charts/development/#review-apps) |
| **Operator Review Apps** | Ephemeral | OpenShift | [GitLab Operator](https://gitlab.com/gitlab-org/cloud-native/gitlab-operator) | `group::build` | GitLab Operator validation on OpenShift | Only known environment for OpenShift testing. [Operator CI](https://gitlab.com/gitlab-org/cloud-native/gitlab-operator/-/blob/master/doc/developer/ci.md#openshift-ci-clusters). Does not cover Geo deployments. |
| **Upgrade Tester** | Ephemeral | Self-Managed | [Upgrade Tester](https://gitlab.com/gitlab-org/quality/upgrade-tester) | Quality Engineering (disabled) | Multi-level upgrade path validation | Built for upgrade testing validation. Pipelines currently disabled. [Upgrade Path Testing](https://internal.gitlab.com/handbook/engineering/infrastructure/platforms/software-delivery/upgrade/upgrade-path-testing/#testing-pyramid-approach) |
| **Backup & Restore Testing** | Ephemeral | Self-Managed | [Backup & Restore Testing](https://gitlab.com/gitlab-com/gl-infra/gitlab-restore/backup-and-restore-testing) | Geo Team (formerly Durability) | Backup and restore validation | Automated backup/restore testing |
| **UX Cloud Sandbox** | Live | Self-Managed | [UX Research](https://handbook.gitlab.com/handbook/product/ux/ux-research/ux-cloud-sandbox/) | UX Team | UX research and testing | Maintained by UX team for user research |
| **Support GET Template** | Ephemeral | Self-Managed | [Support GET Template](https://gitlab.com/gitlab-com/infra-standards/project-templates/support-Gitlab-Environment-Toolkit-template) | Support Team | Support team environment provisioning | Template for Support team to create test environments |
| **Cells Test Environments** | Ephemeral | Multi-platform | [Cells Testing](https://gitlab.com/gitlab-org/quality/quality-engineering/team-tasks/-/issues/3585) | Cells Team | Cells architecture validation | Environments for testing Cells architecture |
| **Performance Test RFH Environments** | Ephemeral | Self-Managed | [Performance Test RFH](https://gitlab.com/gitlab-org/quality/gitlab-environment-toolkit-configs/performance-test-rfh) | Quality Engineering | Ad-hoc performance testing | Framework for creating performance test environments. Idempotent scripts for easy reset/reuse |

## Deployment Paths

### GitLab.com Deployment Path
```
staging-canary → staging → canary → production
```
- Automated tests run at each stage
- Managed by Delivery's Release Managers

### Dedicated Deployment Path
```
Instrumentor Review Apps → UAT → Pre-Prod → Production Tenants
```
- E2E suite runs as smoke tests at each stage
- Cannot run tests in production tenants (customer data protection)

### Self-Managed Release Path
```
Development → Release Environments → Stable Branch Release
```
- Release environments validate backports to maintained versions
- Uses GET for environment provisioning

## Key Findings & Gaps

### Current Challenges

1. **Dedicated/Self-Managed Awareness Gap**
   - Developers primarily focus on GitLab.com
   - Architectural differences (Geo, FIPS, multi-node) discovered late
   - Self-managed constraints not obvious early in development

2. **FIPS Testing Gap**
   - Limited FIPS-enabled testing environments
   - Pipeline is not maintained
   - [Issue #579848](https://gitlab.com/gitlab-org/gitlab/-/issues/579848)

3. **Operational Validation Gap**
   - Limited automated testing for admin operations (backup/restore, disaster recovery, upgrades)
   - Product teams need to manually validate operational functionality

4. **Environment Ownership Complexity**
   - Shared environments (like Staging Ref) have unclear ownership
   - Maintenance burden on teams that don't actively use the environment

### Opportunities

**Docker Compose for Multi-Node Testing**
- Developers are individually creating Docker Compose configurations for local multi-node testing (e.g., PostgreSQL HA clusters)
- More efficient alternative to RAT (Reference Architecture Tester) for local validation
- Opportunity to centralize and share these compose files across teams
- Could be integrated into Omnibus for automated multi-node testing in MRs
- Would enable developers to test multi-node configurations locally without provisioning full cloud environments

## Environment Access & Setup

### For Developers
- To be populated

## Related Resources

- [Infrastructure Environments Handbook](https://handbook.gitlab.com/handbook/engineering/infrastructure/environments/)
- [End-to-End Testing Guide](https://docs.gitlab.com/development/testing_guide/end_to_end/)
- [Staging Monitoring](https://handbook.gitlab.com/handbook/engineering/monitoring/staging-monitoring/)
- [GitLab Environment Toolkit (GET)](https://gitlab.com/gitlab-org/gitlab-environment-toolkit)
- [Browser Performance Testing](https://handbook.gitlab.com/handbook/engineering/infrastructure-platforms/developer-experience/performance-enablement/browser-performance-testing/)

---

*Last updated: 2025-11-28*
*Related Epic: [Understanding Test Environments](https://gitlab.com/groups/gitlab-org/quality/-/epics/262)*