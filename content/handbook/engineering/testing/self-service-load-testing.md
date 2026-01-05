---
title: Self-Service Load Testing
description: Guide for teams to independently run performance load testing
---

## Overview

This guide enables teams to run their own performance load testing without requiring Performance Enablement support.

**Who this is for**: Teams who understand what they're testing and why. If you need help defining what to test or how to test a new component, [escalate to Performance Enablement](#when-to-escalate-to-performance-enablement).

This is based on learnings from [Rails 7.2](https://gitlab.com/gitlab-org/gitlab/-/issues/579847) and [Ruby 3.3](https://gitlab.com/gitlab-org/gitlab/-/issues/516194) upgrade testing.

## When to Use This Guide

- Validating performance under load
- Testing major upgrades for performance regressions
- Validating performance before infrastructure changes

## Prerequisites

Before starting, ensure you have:

### Skills & Experience

- **GitLab Environment Toolkit (GET) experience**: You've deployed a reference architecture before (or can follow the [GET quick start guide](https://gitlab.com/gitlab-org/gitlab-environment-toolkit/-/blob/main/docs/environment_quick_start_guide.md))
- **GitLab Performance Tool (GPT) experience**: You've loaded data and run tests with [GPT](https://gitlab.com/gitlab-org/quality/performance) (or can follow the [GPT quick start guide](https://gitlab.com/gitlab-org/quality/performance/-/blob/main/docs/quick_start.md))
- **Understanding of the change**: You know what component/feature is being tested and why

### Access & Accounts

- Access to [GitLab Sandbox](https://gitlabsandbox.cloud/login) (available to most GitLab employees)
- GitLab.com account with pull access to pre-release images
- GCP/AWS accounts within your sandbox account

**Not sure if you're ready?** Review the GET and GPT quick start guides above. If you get stuck, [escalate to Performance Enablement](#when-to-escalate-to-performance-enablement).

## Using This Guide in Your Work

This handbook page provides comprehensive implementation guidance for running performance tests. For a streamlined checklist version, see the [Performance Testing Work Item Template](./templates/performance-testing-work-item-template.md) that you can copy and customize for your specific upgrade testing.

### How to use these resources together

1. **Read this handbook page** to understand the full process and implementation details
2. **Copy the work item template** to track your progress and results
3. **Reference specific sections** of this handbook as you work through each phase
4. **Document your findings** in the work item for team visibility

The handbook page provides the "why" and "how" details, while the work item template provides the "what" checklist for tracking progress.

## Quick Decision Tree

```mermaid
flowchart TD
    %% nodes
    %% Preperation
    define_testing(Define Testing)
    choose_architecture(Choose Reference Architecture)
    identify_image(Identify Test Image)
    identify_success(Identify Success Criteria)
    prepare_get(Prepare GET Configuration)
    setup_gcp(Set Up Your GCP Project)

    %% Stand up Environment

    deploy_base_env(Deploy Baseline Environment)
    seed_data(Seed with Performance Data)
    verify_readiness(Verify Environment Readiness)
    run_baseline(Run Baseline Test)
    upgrade_environment(Upgrade Environment)
    run_test(Run Post-Change Test)
    compare_results(Compare Results)
    %% iterate_test{results conclusive?}
    document_findings(Document Findings)
    cleanup(Cleanup)

    capture_results_base(Capture Results)
    capture_results_change(Capture Results)
    %% refine_test(Refine test design)
    %% links

    %% subgraphs
    subgraph Preperation
        define_testing
        choose_architecture
        identify_image
        identify_success
        prepare_get
        setup_gcp
    end

    subgraph Stand up Environment

        deploy_base_env
        seed_data
        verify_readiness
    end

    subgraph Baseline Testing
        run_baseline
        capture_results_base
    end

    subgraph Change Testing
        upgrade_environment
        run_test
        capture_results_change
    end

    subgraph Analysis and Results
        capture_results_change --> compare_results
        compare_results --> document_findings
        document_findings --> cleanup
    end
    %% connections
    %% Preperation
        define_testing --> choose_architecture
        choose_architecture --> identify_image
        identify_image --> identify_success
        identify_success --> prepare_get
        prepare_get --> setup_gcp
        setup_gcp --> deploy_base_env

     %% Stand up Environment
       deploy_base_env --> seed_data
        seed_data --> verify_readiness
        verify_readiness --> run_baseline
        verify_readiness --> upgrade_environment
    %% Change testing
        upgrade_environment <--> deploy_base_env
        upgrade_environment --> run_test
        run_test --> capture_results_change
    %% Baseline testing
        run_baseline --> capture_results_base
        capture_results_base --> upgrade_environment
        %% iterate_test --no--> define_testing

    %% Links
    click define_testing "#Define-Testing"
    click choose_architecture "#Choose-Reference-Architecture"
    click identify_image "#Identify-Test-Image"
    click identify_success "#Identify-Success-Criteria"

```

## Preperation

### Define Testing

Your team should already understand what you're testing and why.

- What component/feature is being tested
- What change is being evaluated (e.g., Rails 7.2 upgrade, Ruby 3.3 upgrade)
- Expected impact areas (API response times, throughput, memory usage)

**If you're unsure about scope**: [Escalate to Performance Enablement](#when-to-escalate-to-performance-enablement) before proceeding.

---

### Choose Reference Architecture

**Use the [X Large](https://docs.gitlab.com/administration/reference_architectures/10k_users/) Reference Architecture** unless you have a specific reason not to.

The X Large architecture provides:

- Good balance between complexity and resource usage
- Well-documented and tested
- Aligns with published performance benchmarks
- Sufficient HA components for realistic testing

**Use a different size only if:**

- **Testing a component that doesn't need HA** → Use [Medium](https://docs.gitlab.com/administration/reference_architectures/3k_users/)
- **Testing at production scale** → Use [2X Large](https://docs.gitlab.com/administration/reference_architectures/25k_users/) or larger
- **Testing Geo or specialized features** → Use appropriate architecture (e.g., Geo setup)

You can use the [Reference Architecture sizing guide](https://docs.gitlab.com/administration/reference_architectures/#deciding-which-architecture-to-start-with) to help deciding on architecture. There are a couple of repos containing sample GET configs:

- [Reference Architecture Test Environments](https://gitlab.com/gitlab-com/gl-infra/software-delivery/operate/get-environments/ra-test-environments)
- [GitLab Environment Toolkit Test Configs](https://gitlab.com/gitlab-org/quality/gitlab-environment-toolkit-configs)

**If unsure which to use**: Default to [X Large](https://docs.gitlab.com/administration/reference_architectures/10k_users/) Reference Architecture.

---

### Identify Test Image

**Coordinate with the team responsible for the change to obtain the image URL.** They'll have the most up-to-date version and can provide any authentication requirements or special considerations.

**Common image sources** (for reference):

- **MR/Branch artifacts**: Job artifact on the [MR/Branch pipeline](#capturing-an-image-url-from-a-branch-pipeline)
- **Nightly builds**: [packages.gitlab.com/gitlab](https://packages.gitlab.com/gitlab)
- **Master pipeline**: [Latest successful builds](#capturing-an-image-url-from-a-master-pipeline)
- **Release candidates**: Pre-release builds for upcoming versions
- **Docker Hub**: [hub.docker.com/u/gitlab](https://hub.docker.com/u/gitlab)

**Document:**

- Image URL or location
- Version/commit information
- Any authentication requirements

---

### Identify Success Criteria

---

## Stand up Environment

## Baseline Testing

## Change Testing

## Analysis and Results

---

## Capturing an image URL from a Master pipeline

In this example, I am grabbing from a test run in [e2e-run-master](https://gitlab.enterprise.slack.com/archives/CNV2N29DM)

![e2e-run-master slack channel](./images/slack.png)

Click on the `Pipeline` link.

![Pipeline view](./images/pipeline.png)

Expand the `GitLab` Upstream and find the `build-images` job:

![build-images stage](./images/build-images.png)

On the `build-gdk-image` job it shows the URL that was built:

![image url](./images/master-url.png)

the url is in:
`Built image 'registry.gitlab.com/gitlab-org/gitlab/gitlab-qa-gdk:2fe86491afa3db4d9b48c06302e295f038863c11'`

## Capturing an image URL from a branch pipeline

This example pulls an image from the [rails-next](https://gitlab.com/gitlab-org/gitlab/-/pipelines?page=1&scope=all&status=success&ref=rails-next) pipeline

![Rails Next Pipeline](./images/Rails-next-pipeline.png)

Expand the downstream pipelines

![Downstream pipelines](./images/downstream-job.png)

Open the `trigger-omnibus` job, this will open another pipeline that builds the images

![omnibus pipeline](./images/ubuntu-branch.png)

Choose the appropriate job in the `package` stage for your architecture (I used `Ubuntu-24.04-branch`) and view it's artifacts

![artifacts](./images/artifacts.png)

In this case I needed to navigate a couple of folders, `pkg` > `ubuntu-noble`.

Copy the URL for the  `*.deb` file and save it to be used as the `GITLAB_UBUNTU_IMAGE` environment variable for GET.

In this case the URL was:

```text
https://gitlab.com/gitlab-org/build/omnibus-gitlab-mirror/-/jobs/12607844542/artifacts/file/pkg/ubuntu-noble/gitlab-ee_18.7.0+rfbranch.2245624022.06bed6be-0_amd64.deb
```

**Note:** ⚠️ Job artifacts expire and are deleted within a day or two, so you will probably need to re-capture the image URL if you need to rebuild your test environment.
