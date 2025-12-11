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

### Phase 1: Preparation (1-2 days)

#### 1.1 Identify Your Test Image

- Determine which component/version you're testing
- Locate the omnibus package (nightly builds, MR artifacts, etc.)
- Document the image URL and any authentication requirements

#### 1.2 Set Up GCP Project

- Create or identify your sandbox GCP project
- Enable required APIs (Compute, Cloud Storage, etc.)
- Set up billing alerts for cost monitoring

#### 1.3 Prepare GET Configuration

- Clone or reference the [10k reference architecture configs](https://gitlab.com/gitlab-com/gl-infra/software-delivery/operate/get-environments/ra-test-environments/-/tree/main/configs/reference_architectures/10k)
- Customize for your test image and GCP project
- Document any custom variables or configurations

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
