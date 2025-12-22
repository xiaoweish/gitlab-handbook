---
title: Self-Service Performance Testing for Upgrades
description: Guide for teams to independently run performance regression testing for technology upgrades
---

## Overview

This guide enables teams to run their own performance regression testing for upgrades (Rails, Ruby, PostgreSQL, etc.) without requiring Performance Enablement support.

**Who this is for**: Teams who understand what they're testing and why. If you need help defining what to test or how to test a new component, [escalate to Performance Enablement](#when-to-escalate-to-performance-enablement).

Based on learnings from [Rails 7.2](https://gitlab.com/gitlab-org/gitlab/-/issues/579847) and [Ruby 3.3](https://gitlab.com/gitlab-org/gitlab/-/issues/516194) upgrade testing.

## When to Use This Guide

- Testing major upgrades for performance regressions
- Validating performance before infrastructure changes

## Prerequisites

Before starting, ensure you have:

### Skills & Experience

- **GET experience**: You've deployed a reference architecture before (or can follow the [GET quick start guide](https://gitlab.com/gitlab-org/gitlab-environment-toolkit/-/blob/main/docs/environment_quick_start_guide.md))
- **GPT experience**: You've loaded data and run tests with the [GitLab Performance Tool](https://gitlab.com/gitlab-org/quality/performance) (or can follow the [GPT quick start guide](https://gitlab.com/gitlab-org/quality/performance/-/blob/main/docs/quick_start.md))
- **Understanding of the change**: You know what component/feature is being tested and why

### Access & Accounts

- Access to [GitLab Sandbox](https://gitlabsandbox.cloud/login) (available to most GitLab employees)
- GitLab.com account with token creation permissions
- GCP/AWS accounts within your sandbox account

**Not sure if you're ready?** Review the GET and GPT quick start guides above. If you get stuck, [escalate to Performance Enablement](#when-to-escalate-to-performance-enablement).

## Quick Decision Tree

**Which Reference Architecture should I use?**
→ Use 10k unless you have a specific reason not to (see [1.2 Choose Your Reference Architecture](#12-choose-your-reference-architecture))

**Which test configuration should I use?**
→ Use `60s_200rps.json` - aligns with [Reference Architecture benchmarks](https://gitlab.com/gitlab-org/reference-architectures/-/wikis/Benchmarks/Latest/10k)

**Where do I get the test image?**
→ Coordinate with the team responsible for the change (see [1.3 Identify Your Test Image](#13-identify-your-test-image))

**Do I need an existing baseline?**
→ No, you'll run your own in Phase 3 (see [1.4 Prepare for Baseline Testing](#14-prepare-for-baseline-testing))

**When should I involve Performance Enablement?**
→ See [When to Escalate to Performance Enablement](#when-to-escalate-to-performance-enablement)

## Step-by-Step Process

### Phase 1: Preparation

#### 1.1 Define What You're Testing

Your team should already understand what you're testing and why. Document it in an issue:

- What component/feature is being tested
- What change is being evaluated (e.g., Rails 7.2 upgrade, Ruby 3.3 upgrade)
- Expected impact areas (API response times, throughput, memory usage)

**If you're unsure about scope**: [Escalate to Performance Enablement](#when-to-escalate-to-performance-enablement) before proceeding.

#### 1.2 Choose Your Reference Architecture

**Use the [10k Reference Architecture](https://docs.gitlab.com/administration/reference_architectures/10k_users/)** unless you have a specific reason not to.

The 10k architecture provides:

- Good balance between complexity and resource usage
- Well-documented and tested
- Aligns with published performance benchmarks
- Sufficient HA components for realistic testing

**Use a different size only if:**

- **Testing a component that doesn't need HA** → Use 3k
- **Testing at production scale** → Use 25k or larger
- **Testing Geo or specialized features** → Use appropriate architecture (e.g., Geo setup)

**If unsure**: Default to 10k.

#### 1.3 Identify Your Test Image

**Coordinate with the team responsible for the change to obtain the image URL.** They'll have the most up-to-date version and can provide any authentication requirements or special considerations.

**Common image sources** (for reference):

- **MR artifacts**: Check the MR pipeline for job artifacts
- **Nightly builds**: [packages.gitlab.com/gitlab](https://packages.gitlab.com/gitlab)
- **Master pipeline**: Latest successful builds
- **Release candidates**: Pre-release builds for upcoming versions
- **Docker Hub**: [hub.docker.com/u/gitlab](https://hub.docker.com/u/gitlab)

**Document:**

- Image URL or location
- Version/commit information
- Any authentication requirements

#### 1.4 Prepare for Baseline Testing

You'll run a baseline test in Phase 3 (before applying the upgrade). This establishes your comparison point.

**What is a baseline?** A baseline is a performance test run against your environment *without* the change you're testing. You compare your post-upgrade results against this baseline.

**Optional**: If an existing baseline is available that matches your environment exactly, you can use it instead. Check:

- [Published Reference Architecture benchmarks](https://gitlab.com/gitlab-org/reference-architectures/-/wikis/Benchmarks/Latest)
- Previous test runs from your team

**Important**: Your baseline must be as close as possible to your test version (same framework versions, same infrastructure) to isolate the impact of the change being tested.

### Phase 2: Environment Setup (1-2 days)

#### 2.1 Set Up Your GCP Project

Prepare your GCP environment for building test infrastructure.

**Steps:**

- Create or identify your sandbox GCP project (available through [GitLab Sandbox](https://gitlabsandbox.cloud/login))
- Enable required APIs (Compute Engine, Cloud Storage, etc.)
- Verify you have permissions to create VMs and networks
- Note your project ID for later configuration steps

#### 2.2 Prepare GET Configuration

Get your GitLab Environment Toolkit configuration ready.

**Steps:**

- Review the [GET quick start guide](https://gitlab.com/gitlab-org/gitlab-environment-toolkit/-/blob/main/docs/environment_quick_start_guide.md)
- Clone or reference the [Reference Architecture configs](https://gitlab.com/gitlab-org/gitlab-environment-toolkit/-/tree/main/docs/reference_architectures) for your chosen size
- Customize the configuration for:
  - Your GCP project ID
  - Your test image URL
  - Any custom variables or settings
- Document your configuration for reference

#### 2.3 Deploy Baseline Environment

- Build 10k environment with current/baseline image
- Verify Ruby/framework versions match expectations
- Document environment details

#### 2.4 Seed with Performance Data

- Load horizontal data using GPT data loader
- Verify data loaded successfully
- Note any issues or customizations needed

#### 2.5 Provision Test VM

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
- No significant regressions vs baseline (< 5% difference)
- Performance stable or improved

**Yellow (Needs Attention)**

- Metrics slightly above thresholds (5-10% over)
- Minor regressions vs baseline (5-10% slower)
- Investigate root cause, may need optimization

**Red (Escalate)**

- Metrics significantly above thresholds (> 10% over)
- Major regressions vs baseline (> 10% slower)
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

## When to Escalate to Performance Enablement

Contact Performance Enablement if:

- **GET setup issues**: Environment won't deploy after checking [GET quick start guide](https://gitlab.com/gitlab-org/gitlab-environment-toolkit/-/blob/main/docs/environment_quick_start_guide.md) and [troubleshooting section](#common-issues--troubleshooting)
- **Test framework changes**: Need to modify GPT for new components or test scenarios
- **Results interpretation**: Results don't match expectations and you need expert analysis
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
