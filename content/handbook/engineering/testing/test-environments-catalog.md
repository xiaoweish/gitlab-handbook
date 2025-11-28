# GitLab Test Environments Catalog

This page provides a catalog of test environments available at GitLab for .com, Self-Managed, and Dedicated platforms.

## Overview

This catalog documents the various test environments used across GitLab, including their purpose, ownership, deployment model, and key characteristics. The information is organized to help developers and other stakeholders understand what environments are available and how to use them.

## Environment Catalog

### GitLab.com Staging

| Type | Platform | Owner/DRI | Project |
|------|----------|-----------|---------|
| Permanent | GitLab.com | Infrastructure Team | [Infrastructure Environments](https://handbook.gitlab.com/handbook/engineering/infrastructure/environments/) |

**Purpose:** Pre-production testing for GitLab.com deployments

Part of the deployment pipeline: staging-canary → staging → canary → production.

**Access:** Available to all engineers

---

### GitLab.com Canary

| Type | Platform | Owner/DRI | Project |
|------|----------|-----------|---------|
| Permanent | GitLab.com | Infrastructure Team | [Infrastructure Environments](https://handbook.gitlab.com/handbook/engineering/infrastructure/environments/) |

**Purpose:** Gradual rollout testing before full production

Receives deployments before full production rollout, serving as the final validation stage.

**Access:** Subset of production traffic automatically routed to canary

---

### GitLab.com Production

| Type | Platform | Owner/DRI | Project |
|------|----------|-----------|---------|
| Permanent | GitLab.com | Infrastructure Team | [Infrastructure Environments](https://handbook.gitlab.com/handbook/engineering/infrastructure/environments/) |

**Purpose:** Production environment for GitLab.com

Main SaaS platform serving the GitLab community.

**Access:** Public at [gitlab.com](https://gitlab.com)

---

### Staging Ref

| Type | Platform | Owner/DRI | Project |
|------|----------|-----------|---------|
| Permanent | Self-Managed | `group::release-and-deploy` | [Staging-Ref GET Config](https://gitlab.com/gitlab-org/quality/gitlab-environment-toolkit-configs/staging-ref) |

**Purpose:** Geo testing and validation

Shared environment for Geo-specific testing. [Documentation](https://handbook.gitlab.com/handbook/engineering/infrastructure/environments/staging-ref/)

**Status:** Discussion ongoing about deprecation in favor of Release Environments. Rebuild process documented.

**Access:** Available to all engineers

---

### Release Environments

| Type | Platform | Owner/DRI | Project |
|------|----------|-----------|---------|
| Ephemeral | Self-Managed | `group::release-and-deploy` | [Release Environments](https://gitlab.com/gitlab-com/gl-infra/release-environments) |

**Purpose:** Validation for backports to maintained versions

Critical validation infrastructure for GitLab's release processes. Uses GitLab Environment Toolkit (GET) for stable branch testing.

**Key Features:**
- Validates changes to maintained stable branches
- Ensures backports work correctly across supported versions
- Ephemeral environments provisioned per validation

**Access:** Contact `group::release-and-deploy` team

---

### Review Apps

| Type | Platform | Owner/DRI | Project |
|------|----------|-----------|---------|
| Ephemeral | GitLab.com | Development Teams | [Infrastructure Environments](https://handbook.gitlab.com/handbook/engineering/infrastructure/environments/) |

**Purpose:** Per-MR testing environments

Automatically created for merge requests to enable testing changes before merging.

**Key Features:**
- Automatically provisioned for each MR
- Destroyed when branch is deleted
- Single container with fixture data

**Access:** Available to all contributors with open MRs

---

### Dedicated Test Sandbox

| Type | Platform | Owner/DRI | Project |
|------|----------|-----------|---------|
| Permanent | Dedicated | Support Team | [Dedicated Test Sandbox](https://dedicatedtestsandbox.gitlab-private.org/users/sign_in) |

**Purpose:** Support team testing and reproduction

Static dedicated sandbox for Support workflows. Enables Support team to test and reproduce customer issues on GitLab Dedicated.

[Support Handbook](https://handbook.gitlab.com/handbook/support/workflows/dedicated/#test-and-reproduction-on-gitlab-dedicated-instance)

**Access:** Support team members

---

### Dedicated Instrumentor Review Apps

| Type | Platform | Owner/DRI | Project |
|------|----------|-----------|---------|
| Ephemeral | Dedicated | Dedicated SRE Team | [Instrumentor](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/instrumentor) |

**Purpose:** Dedicated SRE sandbox for verifying changes

Ephemeral environments for Dedicated infrastructure changes. Runs E2E suite as smoke test.

**Resources:**
- [Setup Guide](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/team/-/blob/main/engineering/sandbox-setup.md)
- [Testing Documentation](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/instrumentor/-/blob/main/docs/testing.md)

**Access:** Dedicated SRE team members

---

### Dedicated UAT

| Type | Platform | Owner/DRI | Project |
|------|----------|-----------|---------|
| Permanent | Dedicated | Dedicated Team | [Switchboard UAT](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/sandbox/switchboard_uat) |

**Purpose:** User acceptance testing for Dedicated

Test environment for Dedicated automation and workflows.

**Access:** Dedicated team members

---

### Reference Architecture Tester (RAT)

| Type | Platform | Owner/DRI | Project |
|------|----------|-----------|---------|
| Ephemeral | Self-Managed | `group::build` (formerly Distribution) | [Reference Architecture Tester](https://gitlab.com/gitlab-org/distribution/reference-architecture-tester) |

**Purpose:** Multi-node deployment validation in Omnibus MRs

Provisions environment, runs full E2E suite, then destroys. Validates that Omnibus packages work correctly in multi-node configurations.

**Key Features:**
- Used in Omnibus MR pipelines
- Nightly FIPS testing
- Tests reference architecture deployments
- GCP project: `gitlab-build-4c16cc9e`

**Access:** Automatically runs in Omnibus CI pipelines

---

### GitLab Sandbox Cloud

| Type | Platform | Owner/DRI | Project |
|------|----------|-----------|---------|
| Ephemeral | Multi-platform | Support Team | [GitLab Sandbox Cloud](https://handbook.gitlab.com/handbook/company/infrastructure-standards/realms/sandbox/) |

**Purpose:** Support engineer testing across cloud providers

Enables Support engineers to test across GCP, AWS, and Azure. Uses `gitlabsandbox.cloud` realm.

[Support Workflows](https://handbook.gitlab.com/handbook/support/workflows/test_env/)

**Access:** Support engineers

---

### CustomersDot Staging

| Type | Platform | Owner/DRI | Project |
|------|----------|-----------|---------|
| Permanent | SaaS Application | GTM Systems Team | [CustomersDot](https://gitlab.com/gitlab-org/customers-gitlab-com) |

**Purpose:** GTM SaaS application testing

Staging environment for the customers portal. Connected with Zuora Central Sandbox.

[GTM Environments](https://handbook.gitlab.com/handbook/sales/field-operations/sales-systems/gtm-integrated-environments/)

**Access:** GTM Systems team and approved testers

---

### GDK (GitLab Development Kit)

| Type | Platform | Owner/DRI | Project |
|------|----------|-----------|---------|
| Local | Development | Development Teams | [GDK](https://gitlab.com/gitlab-org/gitlab-development-kit) |

**Purpose:** Local development environment

Single-node development setup for local GitLab development.

**Important Note:** Does not fully replicate self-managed deployment (e.g., `gitlab.yml` is directly editable unlike Omnibus/Charts deployments).

**Access:** Open source, available to all developers

---

### Charts Review Apps

| Type | Platform | Owner/DRI | Project |
|------|----------|-----------|---------|
| Ephemeral | Kubernetes (Cloud Native) | `group::build` | [GitLab Charts](https://gitlab.com/gitlab-org/charts/gitlab) |

**Purpose:** Helm chart validation

Validates GitLab Helm charts in cloud-native Kubernetes environments. Deployed to EKS and GKE clusters. Runs E2E and RSpec tests.

[Charts Development](https://docs.gitlab.com/charts/development/#review-apps)

**Access:** Automatically runs in Charts CI pipelines

---

### Operator Review Apps

| Type | Platform | Owner/DRI | Project |
|------|----------|-----------|---------|
| Ephemeral | OpenShift | `group::build` | [GitLab Operator](https://gitlab.com/gitlab-org/cloud-native/gitlab-operator) |

**Purpose:** GitLab Operator validation on OpenShift

Only known environment for OpenShift testing. [Operator CI Documentation](https://gitlab.com/gitlab-org/cloud-native/gitlab-operator/-/blob/master/doc/developer/ci.md#openshift-ci-clusters)

**Limitations:** Does not cover Geo deployments

**Access:** Automatically runs in Operator CI pipelines

---

### Upgrade Tester

| Type | Platform | Owner/DRI | Project |
|------|----------|-----------|---------|
| Ephemeral | Self-Managed | Quality Engineering (disabled) | [Upgrade Tester](https://gitlab.com/gitlab-org/quality/upgrade-tester) |

**Purpose:** Multi-level upgrade path validation

Built for testing complex upgrade scenarios across multiple GitLab versions.

**Status:** Pipelines currently disabled

[Upgrade Path Testing](https://internal.gitlab.com/handbook/engineering/infrastructure/platforms/software-delivery/upgrade/upgrade-path-testing/#testing-pyramid-approach)

---

### Backup & Restore Testing

| Type | Platform | Owner/DRI | Project |
|------|----------|-----------|---------|
| Ephemeral | Self-Managed | Geo Team (formerly Durability) | [Backup & Restore Testing](https://gitlab.com/gitlab-com/gl-infra/gitlab-restore/backup-and-restore-testing) |

**Purpose:** Backup and restore validation

Automated testing for backup and restore functionality across different deployment scenarios.

**Access:** Contact Geo team

---

### UX Cloud Sandbox

| Type | Platform | Owner/DRI | Project |
|------|----------|-----------|---------|
| Permanent | Self-Managed | UX Team | [UX Research](https://handbook.gitlab.com/handbook/product/ux/ux-research/ux-cloud-sandbox/) |

**Purpose:** UX research and testing

Maintained by UX team for user research studies and usability testing.

**Access:** UX team and research participants

---

### Support GET Template

| Type | Platform | Owner/DRI | Project |
|------|----------|-----------|---------|
| Ephemeral | Self-Managed | Support Team | [Support GET Template](https://gitlab.com/gitlab-com/infra-standards/project-templates/support-Gitlab-Environment-Toolkit-template) |

**Purpose:** Support team environment provisioning

Template project for Support team members to quickly create test environments using GitLab Environment Toolkit.

**Access:** Support team members

---

### Cells Test Environments

| Type | Platform | Owner/DRI | Project |
|------|----------|-----------|---------|
| Ephemeral | Multi-platform | Cells Team | [Cells Testing](https://gitlab.com/gitlab-org/quality/quality-engineering/team-tasks/-/issues/3585) |

**Purpose:** Cells architecture validation

Specialized environments for testing the Cells architecture implementation.

**Access:** Cells team members

---

### Performance Test RFH Environments

| Type | Platform | Owner/DRI | Project |
|------|----------|-----------|---------|
| Ephemeral | Self-Managed | Quality Engineering | [Performance Test RFH](https://gitlab.com/gitlab-org/quality/gitlab-environment-toolkit-configs/performance-test-rfh) |

**Purpose:** Ad-hoc performance testing

Framework for creating performance test environments with idempotent scripts for easy reset and reuse.

**Key Features:**
- Reference architecture configurations
- Easy environment recreation
- Performance benchmarking capabilities

**Access:** Quality Engineering team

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