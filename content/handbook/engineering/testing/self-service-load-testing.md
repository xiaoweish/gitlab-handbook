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
    start(Start)
    %% Preperation
    define_testing(Define Testing)
    choose_architecture(Choose Your Reference Architecture)
    identify_image(Identify Your Test Image)
    identify_success(Identify Your Success Criteria)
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
    iterate_test{results conclusive?}
    document_findings(Document Findings)
    cleanup(Cleanup)

    capture_results_base(Capture Results)
    capture_results_change(Capture Results)
    refine_test(Refine test design)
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
        compare_results --> iterate_test
        iterate_test --yes--> document_findings
        document_findings --> cleanup
    end
    %% connections
        start --> define_testing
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
        iterate_test --no--> refine_test
        refine_test --> define_testing



```
