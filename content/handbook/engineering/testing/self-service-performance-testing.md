---
title: Self-Service Performance Testing for Upgrades
description: Guide for teams to independently run performance regression testing for technology upgrades
---

## Overview

This guide enables teams to run their own performance regression testing for upgrades (Rails, Ruby, PostgreSQL, etc.) without requiring Performance Enablement support. Based on learnings from [Rails 7.2](https://gitlab.com/gitlab-org/gitlab/-/issues/579847) and [Ruby 3.3](https://gitlab.com/gitlab-org/gitlab/-/issues/516194) testing.

## When to Use This Guide

- Testing major framework or language upgrades for performance regressions
- Validating performance before infrastructure changes
- When Performance Enablement bandwidth is limited
- Teams with GET and GPT experience

## Prerequisites

### Skills Required

- Experience deploying GitLab Environment Toolkit (GET) reference architectures
- Familiarity with GPT (GitLab Performance Tool) data loading
- Basic understanding of performance testing concepts
- Comfort with GCP, Terraform, and Ansible

### Access & Accounts

- Access to [GitLab Sandbox](https://gitlabsandbox.cloud/login) (available to most GitLab employees)
- GitLab.com account with token creation permissions
- GCP project within your sandbox account

## Quick Decision Tree

**Which test configuration should I use?**

→ Use `60s_200rps.json` - aligns with [Reference Architecture benchmarks](https://gitlab.com/gitlab-org/reference-architectures/-/wikis/Benchmarks/Latest/10k)

**When should I involve Performance Enablement?**

→ See [Escalation Criteria](#escalation-criteria)s

## Step-by-Step Process

### Phase 1: Preparation

#### 1.1 Define What You're Testing

Before you start building environments, be clear about your testing scope. You should already know why you're running this test (e.g., validating a Rails upgrade, testing a new feature's performance impact).

**Consider these dimensions:**

- **Component level**: Are you testing a framework upgrade (Rails, Ruby), a library update, or a new feature?
- **Feature level**: Are you testing a specific feature's performance (e.g., Duo Agents, Geo)?
- **Infrastructure level**: Are you testing a database upgrade (PostgreSQL), caching layer changes, or other infrastructure?

**If you're unsure about scope:**

Your team should understand what components you're testing since you built them. If you need help defining what performance tests to run or how to test a new component, [escalate to Performance Enablement](#escalation-criteria).

#### 1.2 Choose Your Reference Architecture

Decide which Reference Architecture size to use for your test environment.

**Default approach**: Use the [10k Reference Architecture](https://docs.gitlab.com/administration/reference_architectures/10k_users/) unless you have a specific reason not to. It provides a good balance and is well-documented.

**Choose a different size if:**

- **3k or smaller**: Testing components that don't require full HA setup (load balancers, multiple replicas)
- **25k or larger**: Testing components heavily used at scale or when you need production-like load
- **Geo or specialized features**: Use an architecture that includes those components (e.g., Geo setup for testing Geo performance)

#### 1.3 Identify Your Test Image

Determine where to get the image you want to test. The team responsible for the change should know where images are available.

**Common image sources:**

- **Nightly builds**: [packages.gitlab.com/gitlab](https://packages.gitlab.com/gitlab) - latest nightly builds
- **MR artifacts**: Check the MR pipeline for job artifacts containing the omnibus package
- **Master pipeline**: Latest successful builds from the master branch
- **Release candidates**: Pre-release builds for upcoming versions
- **Docker Hub**: [hub.docker.com/u/gitlab](https://hub.docker.com/u/gitlab) - published Docker images

**Document:**

- Image URL or location
- Any authentication requirements (tokens, credentials)
- Version/commit information for reference

#### 1.4 Check for Existing Baselines

A baseline is a performance test run against your environment *without* the change you're testing. You need a baseline to compare your results against.

**Baseline sources (in order of preference):**

1. **Reference Architecture benchmarks**: Check the [published benchmarks](https://gitlab.com/gitlab-org/reference-architectures/-/wikis/Benchmarks/Latest) for your chosen architecture
2. **Previous test runs**: If someone tested a similar change recently, their baseline might be relevant
3. **Run your own baseline**: If no existing baseline fits your needs, you'll run one as part of Phase 3

**Note**: The baseline should be as close as possible to your test version (same framework versions, same infrastructure) to isolate the impact of your specific change.

#### 1.5 Set Up Your GCP Project

Prepare your GCP environment for building test infrastructure.

**Steps:**

- Create or identify your sandbox GCP project (available through [GitLab Sandbox](https://gitlabsandbox.cloud/login))
- Enable required APIs (Compute Engine, Cloud Storage, etc.)
- Verify you have permissions to create VMs and networks
- Note your project ID for later configuration steps

#### 1.6 Prepare GET Configuration

Get your GitLab Environment Toolkit configuration ready.

**Steps:**

- Review the [GET quick start guide](https://gitlab.com/gitlab-org/gitlab-environment-toolkit/-/blob/main/docs/environment_quick_start_guide.md)
- Clone or reference the [Reference Architecture configs](https://gitlab.com/gitlab-org/gitlab-environment-toolkit/-/tree/main/docs/reference_architectures) for your chosen size
- Customize the configuration for:
  - Your GCP project ID
  - Your test image URL
  - Any custom variables or settings
- Document your configuration for reference

### Phase 2: Environment Setup (1-2 days)

#### 2.1 Deploy Baseline Environment

- Build 10k environment with current/baseline image
- Verify Ruby/framework versions match expectations
- Document environment details

#### 2.2 Seed with Performance Data

- Load horizontal data using GPT data loader
- Verify data loaded successfully
- Note any issues or customizations needed

#### 2.3 Provision Test VM

- Create test VM in same region/zone as 10k environment
- Minimize latency between test VM and environment

### Phase 3: Baseline Testing (1-2 days)

#### 3.1 Run Baseline Test

- Execute GPT with `60s_200rps.json` configuration
- Document baseline results
- Export server performance metrics from Grafana

#### 3.2 Upgrade Environment

- Apply upgrade (Rails version, Ruby version, etc.)
- Verify upgrade completed successfully
- Confirm new versions are running

#### 3.3 Run Post-Upgrade Test

- Execute same GPT configuration against upgraded environment
- Document post-upgrade results
- Export updated Grafana metrics

### Phase 4: Analysis & Results (1-2 days)

#### 4.1 Compare Results

- Compare baseline vs post-upgrade metrics
- Check against [published thresholds](https://gitlab.com/gitlab-org/reference-architectures/-/wikis/Benchmarks/Latest/10k)
- Identify any performance regressions

#### 4.2 Document Findings

- Create summary of results
- Note any concerning metrics
- Determine if escalation needed

#### 4.3 Cleanup

- Destroy test environments and VMs
- Verify GCP resources are cleaned up
- Document final costs

## Results Analysis Framework

### Baseline Comparison Method

1. **Establish baseline**: Run test against current/pre-change image
2. **Apply change**: Upgrade framework/language/component
3. **Compare metrics**: Run same test against upgraded environment
4. **Evaluate against thresholds**: Check results against [published Reference Architecture thresholds](https://gitlab.com/gitlab-org/reference-architectures/-/wikis/Benchmarks/Latest/10k)

### Interpreting Results

**Green (On Track)**

- Metrics within published thresholds
- No significant regressions vs baseline
- Performance stable or improved

**Yellow (Needs Attention)**

- Metrics slightly above thresholds
- Minor regressions vs baseline
- Investigate root cause, may need optimization

**Red (Escalate)**

- Metrics significantly above thresholds
- Major regressions vs baseline
- Escalate to Performance Enablement for deeper analysis

## Common Issues & Troubleshooting

### GET Environment Issues

**Problem**: Environment fails to deploy

**Solutions**:

- Verify all required APIs are enabled in GCP
- Check Terraform state for conflicts
- Review GET documentation for your configuration
- Escalate to Performance Enablement if unresolved

### Image Discovery

**Problem**: Can't find the right omnibus package

**Common sources**:

- Nightly builds: [GitLab nightly builds](https://packages.gitlab.com/gitlab/nightly)
- MR artifacts: Check the MR pipeline for job artifacts
- Master pipeline: Latest successful master builds
- Release candidates: Pre-release builds for upcoming versions

### Cost Management

**Tips**:

- Monitor GCP billing dashboard regularly
- Set up billing alerts
- Destroy environments immediately after testing
- Consider running tests sequentially rather than parallel if budget is tight

## Escalation Criteria

Contact Performance Enablement if:

- **GET setup issues**: Environment won't deploy after troubleshooting
- **Test framework changes**: Need to modify GPT for new components
- **Results interpretation**: Unclear if results indicate real regression
- **Unexpected metrics**: Results don't match expectations and you need expert analysis
- **Custom testing**: Need performance testing for components not in standard suite

**How to escalate**: Create an issue in [quality-engineering/team-tasks](https://gitlab.com/gitlab-org/quality/quality-engineering/team-tasks) with:

- Link to your test environment/results
- Description of the issue
- What you've already tried
- Expected vs actual results

## Related Resources

- [Performance Tools Selection Guide](https://handbook.gitlab.com/handbook/engineering/testing/performance-tools/)
- [Reference Architectures Documentation](https://docs.gitlab.com/administration/reference_architectures/)
- [GitLab Environment Toolkit (GET)](https://gitlab.com/gitlab-org/gitlab-environment-toolkit)
- [GitLab Performance Tool (GPT)](https://gitlab.com/gitlab-org/quality/performance)
- [Reference Architecture Benchmarks](https://gitlab.com/gitlab-org/reference-architectures/-/wikis/Benchmarks/Latest)
- [Upgrade Example: Rails 7.2 Testing](https://gitlab.com/gitlab-org/gitlab/-/issues/579847)
- [Upgrade Example: Ruby 3.3 Testing](https://gitlab.com/gitlab-org/gitlab/-/issues/516194)

## Questions or Feedback?

If you have questions about this guide or encounter issues not covered here, please:

1. Check the [troubleshooting section](#common-issues--troubleshooting)
2. Review related resources above
3. Create an issue in [quality-engineering/team-tasks](https://gitlab.com/gitlab-org/quality/quality-engineering/team-tasks) if you need Performance Enablement support
