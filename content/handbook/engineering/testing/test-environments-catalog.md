---
title: "GitLab Test Environments Catalog"
---

This page provides a catalog of test environments available at GitLab for .com, Self-Managed, and Dedicated platforms.

## Overview

This catalog documents the various test environments used across GitLab, including their purpose, ownership, deployment model, and key characteristics. The information is organized to help developers and other stakeholders understand what environments are available and how to use them.

## Environment Catalog

### Staging-Canary

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Permanent | Active | GitLab.com | [staging.gitlab.com](https://staging.gitlab.com) | Infrastructure Team | [Infrastructure Environments](/handbook/engineering/infrastructure-platforms/environments/) | All engineers |

**Purpose:** Environment subset within Staging for capturing mixed deployment issues. Receives deployments before full Staging rollout.

**Key Features:**
- Shares most infrastructure with Staging
- Tests mixed version deployments where multiple component versions share services (e.g., database)

**Testing:**
- Runs two sets of blocking E2E smoke tests: one targeting Staging-Canary, one targeting Staging
- Both test sets must pass for deployment to succeed
- Runs full E2E environment-compatible tests

[More details about Staging-Canary](/handbook/engineering/infrastructure-platforms/environments/#staging-canary)

---

### Staging

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Permanent | Active | GitLab.com | [staging.gitlab.com](https://staging.gitlab.com) | Infrastructure Team | [Infrastructure Environments](/handbook/engineering/infrastructure-platforms/environments/) | All engineers |

**Purpose:** Pre-production testing for GitLab.com deployments. Same topology as Production with pseudonymized production database. Deployed frequently (at least every few hours) before production deployments.

**Key Features:**
- Mirrors production topology and configuration
- Includes Staging-Canary environment for gradual rollouts
- Pseudonymized database snapshot from production

**Testing:**
- Runs smoke E2E test suite at each deployment

**Access:** Use your GitLab.com credentials. For database/server access, create an [access request](https://gitlab.com/gitlab-com/team-member-epics/access-requests) with manager approval.

[More details about Staging](/handbook/engineering/infrastructure-platforms/environments/#staging)

---

### Staging-Ref

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Permanent | Active | Self-Managed | [staging-ref.gitlab.com](https://staging-ref.gitlab.com) | `group::release-and-deploy` | [Staging-Ref GET Config](https://gitlab.com/gitlab-org/quality/gitlab-environment-toolkit-configs/staging-ref) | All engineers |

**Purpose:** Pre-production sandbox environment for testing latest Staging Canary code with full admin access and control over data. Covers Engineering Department testing needs in a production-like environment.

**Key Features:**
- Deployed in parallel with Staging Canary using Deployer and GET
- Can be destroyed and rebuilt automatically
- Initial test data populated during deployment
- Separate local database (not production snapshot)

**Testing:**


**Access:** Log in with your Production account. For database/server access, create an [access request](https://gitlab.com/gitlab-com/team-member-epics/access-requests) with manager approval.

[More details about Staging Ref](/handbook/engineering/infrastructure-platforms/environments/#staging-ref)

---

### Production-Canary

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Permanent | Active | GitLab.com | [gitlab.com](https://gitlab.com) | Infrastructure Team | N/A |  |

**Purpose:** Gradual rollout testing before full production. Environment subset within Production for controlled rollouts. Receives deployments before main production stage to minimize impact of issues.

**Key Features:**
- Shares most infrastructure with Production
- Subset of community traffic automatically routed to canary
- See [canary stage documentation](/handbook/engineering/infrastructure-platforms/environments/canary-stage) for details on access and services covered

**Testing:**

[More details about Production-Canary](/handbook/engineering/infrastructure-platforms/environments/#production-canary)

---

### Production

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Permanent | Active | GitLab.com | [gitlab.com](https://gitlab.com) | Infrastructure Team | N/A | Public |

**Purpose:** Production environment for GitLab.com. Main SaaS platform serving the GitLab community. Full scale deployment with limited access.

**Key Features:**
- Two-stage deployment: Canary stage → Main stage
- Canary stage receives deployments first, serves limited community traffic
- Main stage serves remaining traffic for wider GitLab community
- Release candidate deployments

**Testing:**

[More details about Production](/handbook/engineering/infrastructure-platforms/environments/#production)

--

### .org (dev.gitlab.org)

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Permanent | Active | GitLab.com | [dev.gitlab.org](https://dev.gitlab.org) | Infrastructure Team | [Infrastructure Environments](/handbook/engineering/infrastructure-platforms/environments/) | Production and build team |

**Purpose:** Tools for GitLab.com infrastructure. Critical infrastructure hosting builds and repositories needed when GitLab.com is offline.


[More details about .org](/handbook/engineering/infrastructure-platforms/environments/#org)

---

### Ops (ops.gitlab.net)

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Permanent | Active | GitLab.com | [ops.gitlab.net](https://ops.gitlab.net) | Infrastructure Team | [Infrastructure Environments](/handbook/engineering/infrastructure-platforms/environments/) | SREs |

**Purpose:** GitLab.com operations infrastructure. Holds all infrastructure critical for managing GitLab.com.

**Key Features:**
- ElasticCloud proxy
- Internal monitoring infrastructure (dashboards.gitlab.net)
- Isolated GitLab deployment for operations-related repositories
- CI/CD jobs for critical operations tasks (backups, maintenance)
- Runners with production infrastructure access (e.g., GitLab chatops)
- Official EE releases deployment

[More details about Ops](/handbook/engineering/infrastructure-platforms/environments/#ops)

---

### Pre

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Permanent | Active | Self-Managed | [pre.gitlab.com](https://pre.gitlab.com) | Infrastructure Team | N/A | SREs |

**Purpose:** Validates release candidates for final self-managed releases and production patches. Also used by SREs for infrastructure change validation.

**Key Features:**
- Does not have full production HA topology or production database copy

**Testing:**

**Note:** Does not have full production HA topology or production database copy.

[More details about Pre](/handbook/engineering/infrastructure-platforms/environments/#pre)

---

### Release

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Permanent | Active | Self-Managed | [release.gitlab.net](https://release.gitlab.net) | Infrastructure Team | N/A | SREs |

**Purpose:** Self-managed release validation. Validates security releases, self-managed final monthly and patch versions.

**Key Features:**
- Does not have full production HA topology or production database copy

**Testing:**


[More details about Release](/handbook/engineering/infrastructure-platforms/environments/#release)

---

### Release Environments

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Ephemeral | N/A | Self-Managed | N/A (ephemeral) | `group::release-and-deploy` | [Release Environments](https://gitlab.com/gitlab-com/gl-infra/release-environments) | Contact `@release-and-deploy` |

**Purpose:** Validation for backports to maintained versions. Uses GitLab Environment Toolkit (GET) for stable branch testing.

**Key Features:**

- Validates changes to maintained stable branches
- Ensures backports work correctly across supported versions
- Ephemeral environments provisioned per validation

---

### Review Apps

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Ephemeral | N/A | GitLab.com | N/A (per MR) | Development Teams | [Infrastructure Environments](/handbook/engineering/infrastructure-platforms/environments/) | Auto-created per MR |

**Purpose:** Per-MR testing environments

Ephemeral app environments created dynamically for each branch push, automatically deleted when branch is deleted.

**Key Features:**

- Automatically provisioned on every commit to a new branch
- Single container with limited access
- Fixture database
- Available to review app owner
- Deleted automatically when branch is deleted

[More details about Review Apps](/handbook/engineering/infrastructure-platforms/environments/#review-apps)

---

### Dedicated Test Sandbox

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Permanent | Active | Dedicated | [dedicatedtestsandbox.gitlab-private.org](https://dedicatedtestsandbox.gitlab-private.org) | Support Team | [Dedicated Test Sandbox](https://dedicatedtestsandbox.gitlab-private.org/users/sign_in) | Support team |

**Purpose:** Support team testing and reproduction

Static dedicated sandbox for Support workflows. Enables Support team to test and reproduce customer issues on GitLab Dedicated.

[Support Handbook](/handbook/support/workflows/dedicated/#test-and-reproduction-on-gitlab-dedicated-instance)

---

### Dedicated Instrumentor Review Apps

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Ephemeral | N/A | Dedicated | N/A (ephemeral) | Dedicated SRE Team | [Instrumentor](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/instrumentor) | [Setup Guide](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/team/-/blob/main/engineering/sandbox-setup.md) |

**Purpose:** Dedicated SRE sandbox for verifying changes

Ephemeral environments for Dedicated infrastructure changes. Runs E2E suite as smoke test.

**Resources:**

- [Setup Guide](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/team/-/blob/main/engineering/sandbox-setup.md)
- [Testing Documentation](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/instrumentor/-/blob/main/docs/testing.md)

---

### Dedicated UAT

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Permanent | Active | Dedicated | N/A (internal) | Dedicated Team | [Switchboard UAT](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/sandbox/switchboard_uat) | Contact Dedicated team |

**Purpose:** User acceptance testing for Dedicated

Test environment for Dedicated automation and workflows.

---

### Reference Architecture Tester (RAT)

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Ephemeral | N/A | Self-Managed | N/A (ephemeral) | `group::build` (formerly Distribution) | [Reference Architecture Tester](https://gitlab.com/gitlab-org/distribution/reference-architecture-tester) | Automatic in CI |

**Purpose:** Multi-node deployment validation in Omnibus MRs

Provisions environment, runs full E2E suite, then destroys. Validates that Omnibus packages work correctly in multi-node configurations.

**Key Features:**

- Used in Omnibus MR pipelines
- Nightly FIPS testing
- Tests reference architecture deployments
- GCP project: `gitlab-build-4c16cc9e`

---

### FIPS Testing

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Ephemeral | N/A | Self-Managed | N/A (ephemeral) | No clear owner (unowned) | [RAT FIPS](https://gitlab.com/gitlab-org/distribution/reference-architecture-tester) / [Issue #4022](https://gitlab.com/gitlab-org/quality/quality-engineering/team-tasks/-/work_items/4022) | Scheduled pipelines |

**Purpose:** Validate GitLab software meets FIPS 140-2/140-3 cryptographic standards

Tests compliance requirements for U.S. Federal agencies and regulated industries. Infrastructure is created per pipeline run and destroyed after testing.

**Key Features:**

- Scheduled FIPS E2E pipelines at `#e2e-run-fips`
- RAT configurations: Ubuntu 20.04 FIPS, RHEL 8 FIPS
- Nightly FIPS Omnibus package builds
- Non-blocking, runs on nightly builds or manual EE pipeline triggers

**Current Status:** Testing infrastructure exists but is outdated/unowned. RAT FIPS testing is expensive for default-enabled use.

**Build Strategy:** Packages built with `USE_SYSTEM_SSL=true`, linking against system OpenSSL with golang-fips compiler.

---

### GitLab Sandbox Cloud

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Ephemeral | N/A | Multi-platform | `*.gitlabsandbox.cloud` | Support Team | [GitLab Sandbox Cloud](/handbook/company/infrastructure-standards/realms/sandbox/) | [Support Workflows](/handbook/support/workflows/test_env/) |

**Purpose:** Support engineer testing across cloud providers

Enables Support engineers to test across GCP, AWS, and Azure. Uses `gitlabsandbox.cloud` realm.

[Support Workflows](/handbook/support/workflows/test_env/)

---

### CustomersDot Staging

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Permanent | Active | SaaS Application | customers.staging.gitlab.com | GTM Systems Team | [CustomersDot](https://gitlab.com/gitlab-org/customers-gitlab-com) | [GTM Environments](/handbook/sales/field-operations/sales-systems/gtm-integrated-environments/) |

**Purpose:** GTM SaaS application testing

Staging environment for the customers portal. Connected with Zuora Central Sandbox.

[GTM Environments](/handbook/sales/field-operations/sales-systems/gtm-integrated-environments/)

---

### GDK (GitLab Development Kit)

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Local | N/A | Development | `localhost:3000` | Development Teams | [GDK](https://gitlab.com/gitlab-org/gitlab-development-kit) | [Installation Guide](https://gitlab.com/gitlab-org/gitlab-development-kit#installation) |

**Purpose:** Local development environment

Single-node development setup for local GitLab development.

**Important Note:** Does not fully replicate self-managed deployment (e.g., `gitlab.yml` is directly editable unlike Omnibus/Charts deployments).

---

### Test-on-CNG

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Ephemeral | N/A | Kubernetes (Cloud Native) | N/A (Ephemeral per MR) | DevEx - Test Governance | [CNG Orchestrator](https://gitlab.com/gitlab-org/gitlab/-/tree/master/qa/gems/gitlab-orchestrator) | Automatic in MR pipelines |

**Purpose:** Pre-merge E2E validation for Cloud Native GitLab

Tests MR changes against a [Cloud Native GitLab (CNG)](https://gitlab.com/gitlab-org/build/CNG) installation using E2E tests. Part of pre-merge validation lifecycle - must pass for code to merge.

**Key Features:**

- Triggered automatically in merge request pipelines (`e2e:test-on-cng` child pipeline)
- Deployment managed by [`orchestrator`](https://gitlab.com/gitlab-org/gitlab/-/tree/master/qa/gems/gitlab-orchestrator) CLI tool
- Blocking pipeline - test failures prevent merge
- Can be recreated locally using orchestrator CLI

---

### Test-on-GDK

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Ephemeral | N/A | Development | N/A (Ephemeral per MR) | DevEx - Test Governance | [GitLab Development Kit](https://gitlab.com/gitlab-org/gitlab-development-kit) | Automatic in MR pipelines |

**Purpose:** Fast E2E test feedback for engineers

Provides faster end-to-end test execution than Omnibus-based testing by running against [GitLab Development Kit](https://gitlab.com/gitlab-org/gitlab-development-kit) (GDK). GDK builds and installs faster than Omnibus GitLab.

**Key Features:**

- Triggered in merge request pipelines (`e2e:test-on-gdk` child pipeline)
- Faster feedback loop for engineers
- Catches GDK-specific bugs that developers using GDK encounter
- Benefits engineers who use GDK day-to-day

**Trade-offs:** May not catch production-specific bugs related to pre-compiled assets, official package configuration defaults, multi-server deployments, or other production environment preparation steps. Complements rather than replaces Omnibus testing.

---

### Test-on-Omnibus

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Ephemeral | N/A | Self-Managed (Docker) | N/A (Ephemeral per MR) | DevEx - Test Governance | [Omnibus GitLab](https://gitlab.com/gitlab-org/omnibus-gitlab) | Manual trigger in MRs |

**Purpose:** E2E validation against Omnibus installations

Tests against an [Omnibus](https://gitlab.com/gitlab-org/omnibus-gitlab) installation to validate production-like deployments. Linux package deployment managed by [`gitlab-qa`](https://gitlab.com/gitlab-org/gitlab-qa).

**Key Features:**

- Manual trigger via `e2e:test-on-omnibus-ee` job
- Not executed in MR pipelines by default
- Non-blocking - allowed to fail even when manually triggered
- Tests production-like packaging and configuration
- Self-managed environment running in Docker

**Note:** This pipeline is allowed to fail and will not block merge ability, even when manually triggered in an MR.

---

### Charts Review Apps

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Ephemeral | N/A | Kubernetes (Cloud Native) | N/A (ephemeral) | `group::build` | [GitLab Charts](https://gitlab.com/gitlab-org/charts/gitlab) | Automatic in CI |

**Purpose:** Helm chart validation

Validates GitLab Helm charts in cloud-native Kubernetes environments. Deployed to EKS and GKE clusters. Runs E2E and RSpec tests.

[Charts Development](https://docs.gitlab.com/charts/development/#review-apps)

---

### Operator Review Apps

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Ephemeral | N/A | OpenShift | N/A (ephemeral) | `group::build` | [GitLab Operator](https://gitlab.com/gitlab-org/cloud-native/gitlab-operator) | Automatic in CI |

**Purpose:** GitLab Operator validation on OpenShift

Only known environment for OpenShift testing. [Operator CI Documentation](https://gitlab.com/gitlab-org/cloud-native/gitlab-operator/-/blob/master/doc/developer/ci.md#openshift-ci-clusters)

**Limitations:** Does not cover Geo deployments

---

### Upgrade Tester

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Ephemeral | N/A | Self-Managed | N/A (disabled) | Quality Engineering (disabled) | [Upgrade Tester](https://gitlab.com/gitlab-org/quality/upgrade-tester) | Currently disabled |

**Purpose:** Multi-level upgrade path validation

Built for testing complex upgrade scenarios across multiple GitLab versions.

**Status:** Pipelines currently disabled

[Upgrade Path Testing](https://internal.gitlab.com/handbook/engineering/infrastructure/platforms/software-delivery/upgrade/upgrade-path-testing/#testing-pyramid-approach)

---

### Backup & Restore Testing

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Ephemeral | N/A | Self-Managed | N/A (ephemeral) | Geo Team (formerly Durability) | [Backup & Restore Testing](https://gitlab.com/gitlab-com/gl-infra/gitlab-restore/backup-and-restore-testing) | Contact `@geo-team` |

**Purpose:** Backup and restore validation

Automated testing for backup and restore functionality across different deployment scenarios.

---

### UX Cloud Sandbox

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Permanent | Active | Self-Managed | N/A (internal) | UX Team | [UX Research](/handbook/product/ux/ux-research/ux-cloud-sandbox/) | Contact UX team |

**Purpose:** UX research and testing

Maintained by UX team for user research studies and usability testing.

---

### Support GET Template

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Ephemeral | N/A | Self-Managed | N/A (template) | Support Team | [Support GET Template](https://gitlab.com/gitlab-com/infra-standards/project-templates/support-Gitlab-Environment-Toolkit-template) | [Template](https://gitlab.com/gitlab-com/infra-standards/project-templates/support-Gitlab-Environment-Toolkit-template) |

**Purpose:** Support team environment provisioning

Template project for Support team members to quickly create test environments using GitLab Environment Toolkit.

---

### Cells Test Environments

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Ephemeral | N/A | Multi-platform | N/A (ephemeral) | Cells Team | [Cells Testing](https://gitlab.com/gitlab-org/quality/quality-engineering/team-tasks/-/issues/3585) | Contact `@cells-team` |

**Purpose:** Cells architecture validation

Specialized environments for testing the Cells architecture implementation.

---

### Performance Test RFH Environments

| Type | Status | Platform | URL | Owner/DRI | Project | Access |
|------|--------|----------|-----|-----------|---------|--------|
| Ephemeral | N/A | Self-Managed | N/A (ephemeral) | DevEx - Performance Enablement | [Performance Test RFH](https://gitlab.com/gitlab-org/quality/gitlab-environment-toolkit-configs/performance-test-rfh) | Contact Quality Engineering |

**Purpose:** Ad-hoc performance testing

Framework for creating performance test environments with idempotent scripts for easy reset and reuse.

**Key Features:**

- Reference architecture configurations
- Easy environment recreation
- Performance benchmarking capabilities


---

*Last updated: 2025-11-28*
*Related Epic: [Understanding Test Environments](https://gitlab.com/groups/gitlab-org/quality/-/epics/262)*
