---
title: Performance Testing Work Item Template
description: Streamlined checklist for teams to run performance regression testing
---

Copy this template and customize it for your specific performance testing. Reference the [Self-Service Performance Regression Testing](../self-service-perf-regression-testing.md) handbook page for detailed implementation guidance.

## Test Overview

**What are we testing?**: [Component/feature and change being evaluated]

**Why?**: [Expected impact areas and success criteria]

**Test Date**: [YYYY-MM-DD]

**Reference Architecture**: [X Large (10k users)](https://docs.gitlab.com/administration/reference_architectures/10k_users/) - [or document why different]

**Test Tool**: GitLab Performance Tool (GPT) - [or document if different]

**Test Configuration**: 60s_200rps.json - [or document if different]

---

## Test Preparation

- [ ] Identify test image
  - [ ] Obtained image URL from responsible team
  - [ ] Documented version/commit information
  - [ ] Documented any authentication requirements
  - See: [Identify Test Image](../self-service-perf-regression-testing.md#identify-test-image)

- [ ] Identify success criteria
  - [ ] Documented what success looks like
  - [ ] Identified key metrics to track
  - See: [Identify Success Criteria](../self-service-perf-regression-testing.md#identify-success-criteria)

---

## Environment Setup

- [ ] Prepare GET configuration
  - [ ] Cloned/referenced Reference Architecture configs
  - [ ] Updated `gitlab_deb_download_url` with test image
  - [ ] Configured authentication headers if needed
  - See: [Prepare GET Configuration](../self-service-perf-regression-testing.md#prepare-get-configuration)

- [ ] Setup test infrastructure
  - [ ] Provisioned test VM (n2-standard-2 or larger)
  - [ ] Installed GPT on test VM
  - [ ] Created environment config file for GPT
  - See: [Setup Test Infrastructure](../self-service-perf-regression-testing.md#setup-test-infrastructure)

- [ ] Deploy base environment
  - [ ] Ran `terraform apply`
  - [ ] Ran Ansible playbook
  - [ ] Verified all VMs running
  - [ ] Verified correct versions deployed
  - See: [Deploy Environment](../self-service-perf-regression-testing.md#deploy-environment)

- [ ] Seed with performance data
  - [ ] Ran GPT data generator
  - [ ] Verified data loading completed
  - [ ] Confirmed environment ready for testing
  - See: [Seed with Performance Data](../self-service-perf-regression-testing.md#seed-with-performance-data)

---

## Baseline Testing

- [ ] Run baseline test
  - [ ] Executed GPT with configured test
  - [ ] Captured test results
  - [ ] Exported Grafana metrics
  - [ ] Saved results as `baseline_metrics_YYYY-MM-DD.csv`
  - See: [Running a Performance Test](../self-service-perf-regression-testing.md#running-a-performance-test-template)

**Baseline Results Summary**:

- Test pass rate: [%]
- Response time (p95): [ms]
- Throughput (RPS): [requests/sec]
- Error rate: [%]
- Memory usage: [GB]
- CPU utilization: [%]

---

## Upgrade & Testing

- [ ] Upgrade environment
  - [ ] Applied upgrade to environment
  - [ ] Verified upgrade completion
  - [ ] Confirmed new versions running
  - [ ] Waited for environment stability
  - See: [Upgrade Environment](../self-service-perf-regression-testing.md#upgrade-environment)

- [ ] Run post-upgrade test
  - [ ] Executed same GPT configuration
  - [ ] Captured test results
  - [ ] Exported Grafana metrics
  - [ ] Saved results as `post-upgrade_metrics_YYYY-MM-DD.csv`
  - See: [Running a Performance Test](../self-service-perf-regression-testing.md#running-a-performance-test-template)

**Post-Upgrade Results Summary**:

- Test pass rate: [%]
- Response time (p95): [ms]
- Throughput (RPS): [requests/sec]
- Error rate: [%]
- Memory usage: [GB]
- CPU utilization: [%]

---

## Analysis & Results

- [ ] Compare results
  - [ ] Compared baseline vs post-upgrade metrics
  - [ ] Checked against [published thresholds](https://gitlab.com/gitlab-org/reference-architectures/-/wikis/Benchmarks/Latest/10k)
  - [ ] Identified any performance regressions
  - See: [Compare Results](../self-service-perf-regression-testing.md#compare-results)

**Comparison Summary**:

| Metric | Baseline | Post-Upgrade | Change | Status |
| ------ | -------- | ------------ | ------ | ------ |
| Response Time (p95) | [ms] | [ms] | [%] | [ ] Green [ ] Yellow [ ] Red |
| Throughput (RPS) | [rps] | [rps] | [%] | [ ] Green [ ] Yellow [ ] Red |
| Error Rate | [%] | [%] | [%] | [ ] Green [ ] Yellow [ ] Red |
| Memory Usage | [GB] | [GB] | [%] | [ ] Green [ ] Yellow [ ] Red |
| CPU Utilization | [%] | [%] | [%] | [ ] Green [ ] Yellow [ ] Red |

- [ ] Interpret results
  - [ ] Evaluated results against Green/Yellow/Red criteria
  - [ ] Documented key findings
  - See: [Interpreting Your Results](../self-service-perf-regression-testing.md#interpreting-your-results)

**Key Findings**: [Summary of performance impact and any concerning metrics]

---

## Decision & Escalation

**Overall Status**: [ ] Green (On Track) [ ] Yellow (Needs Attention) [ ] Red (Escalate)

**Escalation Needed?**: [ ] No [ ] Yes

If yes, see: [When to Escalate to Performance Enablement](../self-service-perf-regression-testing.md#when-to-escalate-to-performance-enablement)

**Decision Rationale**: [Explain the status and any next steps]

---

## Cleanup

- [ ] Destroy test environments
  - [ ] Ran Ansible uninstall playbook
  - [ ] Ran `terraform destroy`
  - [ ] Verified GCP resources cleaned up
  - [ ] Verified external IPs released
  - See: [Cleanup](../self-service-perf-regression-testing.md#cleanup)

---

## Resources

- Baseline metrics file: [filename]
- Post-upgrade metrics file: [filename]
- Grafana dashboard link: [URL]
- Related issue/MR: [Link]
- GET configuration: [Link to repo/branch]
