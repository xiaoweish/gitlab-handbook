---
title: Performance Testing Work Item Template
description: Streamlined checklist for teams to run performance tests for upgrades
---

# Performance Testing Work Item Template

Copy this template and customize it for your specific upgrade testing. Reference the [Self-Service Performance Testing for Upgrades](./self-service-performance-testing.md) handbook page for detailed implementation guidance.

## Phase 1: Preparation

- [ ] Define what you're testing and why
  - [ ] Document component/feature being tested
  - [ ] Document change being evaluated
  - [ ] Document expected impact areas
  - See: [1.1 Define What You're Testing](./self-service-performance-testing.md#11-define-what-youre-testing)

- [ ] Choose Reference Architecture
  - [ ] Decided on 10k (or document why different size)
  - See: [1.2 Choose Your Reference Architecture](./self-service-performance-testing.md#12-choose-your-reference-architecture)

- [ ] Identify test image
  - [ ] Obtained image URL from responsible team
  - [ ] Documented version/commit information
  - [ ] Documented any authentication requirements
  - See: [1.3 Identify Your Test Image](./self-service-performance-testing.md#13-identify-your-test-image)

- [ ] Prepare for baseline testing
  - [ ] Checked for existing baselines
  - [ ] Documented baseline strategy
  - See: [1.4 Prepare for Baseline Testing](./self-service-performance-testing.md#14-prepare-for-baseline-testing)

## Phase 2: Environment Setup

- [ ] Set up GCP project
  - [ ] Created/identified sandbox GCP project
  - [ ] Enabled required APIs
  - [ ] Verified permissions
  - [ ] Noted project ID
  - See: [2.1 Set Up Your GCP Project](./self-service-performance-testing.md#21-set-up-your-gcp-project)

- [ ] Prepare GET configuration
  - [ ] Cloned/referenced Reference Architecture configs
  - [ ] Updated environment.tf for GCP project
  - [ ] Configured custom image in vars.yaml
  - [ ] Created GitLab.com token
  - See: [2.2 Prepare GET Configuration](./self-service-performance-testing.md#22-prepare-get-configuration)

- [ ] Deploy baseline environment
  - [ ] Initialized Terraform
  - [ ] Planned deployment
  - [ ] Applied configuration
  - [ ] Verified all VMs running
  - [ ] Verified Ruby/Rails versions
  - See: [2.3 Deploy Baseline Environment](./self-service-performance-testing.md#23-deploy-baseline-environment)

- [ ] Seed with performance data
  - [ ] Provisioned test VM in same region/zone
  - [ ] Installed GPT on test VM
  - [ ] Loaded horizontal data
  - [ ] Loaded vertical large project data
  - See: [2.4 Seed with Performance Data](./self-service-performance-testing.md#24-seed-with-performance-data)

- [ ] Verify environment readiness
  - [ ] Verified rate limits disabled
  - [ ] Verified test VM connectivity
  - [ ] Documented environment details
  - See: [2.5 Verify Environment Readiness](./self-service-performance-testing.md#25-verify-environment-readiness)

## Phase 3: Baseline Testing

- [ ] Run baseline test
  - [ ] Executed GPT with 60s_200rps.json
  - [ ] Documented baseline results
  - [ ] Exported Grafana metrics
  - [ ] Saved results with clear naming
  - See: [3.1 Run Baseline Test](./self-service-performance-testing.md#31-run-baseline-test)

- [ ] Upgrade environment
  - [ ] Applied upgrade to environment
  - [ ] Verified upgrade completion
  - [ ] Confirmed new versions running
  - [ ] Waited for environment stability
  - See: [3.2 Upgrade Environment](./self-service-performance-testing.md#32-upgrade-environment)

- [ ] Run post-upgrade test
  - [ ] Executed same GPT configuration
  - [ ] Documented post-upgrade results
  - [ ] Exported Grafana metrics
  - [ ] Saved results with clear naming
  - See: [3.3 Run Post-Upgrade Test](./self-service-performance-testing.md#33-run-post-upgrade-test)

## Phase 4: Analysis & Results

- [ ] Compare results
  - [ ] Compared baseline vs post-upgrade metrics
  - [ ] Checked against Reference Architecture benchmarks
  - [ ] Identified performance regressions
  - [ ] Documented findings
  - See: [Results Analysis Framework](./self-service-performance-testing.md#results-analysis-framework)

- [ ] Determine escalation
  - [ ] Evaluated results against Green/Yellow/Red criteria
  - [ ] Decided if escalation needed
  - [ ] Documented decision rationale
  - See: [When to Escalate to Performance Enablement](./self-service-performance-testing.md#when-to-escalate-to-performance-enablement)

## Phase 5: Cleanup

- [ ] Destroy test environments
  - [ ] Destroyed 10k environment
  - [ ] Destroyed test VM
  - [ ] Verified GCP resources cleaned up
  - [ ] Documented final costs

## Results Summary

**Test Date**: [YYYY-MM-DD]

**What was tested**: [Component/feature and change being evaluated]

**Baseline Results**: [Summary of baseline metrics]

**Post-Upgrade Results**: [Summary of post-upgrade metrics]

**Key Findings**: [Summary of performance impact]

**Status**: [ ] Green (On Track) [ ] Yellow (Needs Attention) [ ] Red (Escalate)

**Next Steps**: [Any follow-up actions or escalations needed]

**Resources**:
- Baseline metrics file: [filename]
- Post-upgrade metrics file: [filename]
- Grafana dashboard link: [URL]
- Related issue: [Link to tracking issue]
