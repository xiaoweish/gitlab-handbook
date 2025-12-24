---
title: Self-Service Performance Testing for Upgrades
description: Guide for teams to independently run performance regression testing for technology upgrades
---

## Overview

This guide enables teams to run their own performance regression testing without requiring Performance Enablement support.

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

## Using This Guide in Your Work

This handbook page provides comprehensive implementation guidance for running performance tests. For a streamlined checklist version, see the [Performance Testing Work Item Template](./templates/performance-testing-work-item-template.md) that you can copy and customize for your specific upgrade testing.

### How to use these resources together:

1. **Read this handbook page** to understand the full process and implementation details
2. **Copy the work item template** to track your progress and results
3. **Reference specific sections** of this handbook as you work through each phase
4. **Document your findings** in the work item for team visibility

The handbook page provides the "why" and "how" details, while the work item template provides the "what" checklist for tracking progress.

## Quick Decision Tree

```mermaid
flowchart TD
    %% nodes
    define_testing(Define Testing)
    choose_architecture(Choose Your Reference Architecture)
    identify_image(Identify Your Test Image)
    prepare_baseline(Prepare for Baseline Testing)
    setup_gcp(Set Up Your GCP Project)
    prepare_get(Prepare GET Configuration)
    deploy_base_env(Deploy Baseline Environment)
    seed_data(Seed with Performance Data)
    verify_readiness(Verify Environment Readiness)
    run_baseline(Run Baseline Test)
    upgrade_environment(Upgrade Environment)
    run_test(Run Post-Change Test)
    compare_results(Compare Results)
    document_findings(Document Findings)
    cleanup(Cleanup)

    capture_results_base(Capture Results)
    capture_results_change(Capture Results)
    %% links

    %% subgraphs
    subgraph Preperation
        define_testing
        choose_architecture
        identify_image
        prepare_baseline
    end

    subgraph Environment Setup
        setup_gcp
        prepare_get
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
        identify_image --> prepare_baseline
        prepare_baseline --> setup_gcp
    %% Setup environment
        setup_gcp --> prepare_get
        prepare_get --> deploy_base_env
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



```

### Which Reference Architecture should I use?

→ Use 10k unless you have a specific reason not to (see [1.2 Choose Your Reference Architecture](#12-choose-your-reference-architecture))

### Which test configuration should I use?

→ Use `60s_200rps.json` - aligns with [Reference Architecture benchmarks](https://gitlab.com/gitlab-org/reference-architectures/-/wikis/Benchmarks/Latest/10k)

### Where do I get the test image?

→ Coordinate with the team responsible for the change (see [1.3 Identify Your Test Image](#13-identify-your-test-image))

### Do I need an existing baseline?

→ No, you'll run your own in Phase 3 (see [1.4 Prepare for Baseline Testing](#14-prepare-for-baseline-testing))

### When should I involve Performance Enablement?

→ See [When to Escalate to Performance Enablement](#when-to-escalate-to-performance-enablement)

## Step-by-Step Process

### Phase 1: Preparation

#### 1.1 Define What You're Testing

Your team should already understand what you're testing and why.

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

### Phase 2: Environment Setup

#### 2.1 Set Up Your GCP Project

Prepare your GCP environment for building test infrastructure.

**Steps:**

1. Create or identify your sandbox GCP project
   - Access [GitLab Sandbox](https://gitlabsandbox.cloud/login)
   - Create new project or use existing sandbox project
   - Note your project ID (format: `project-name-12345`)

2. Enable required APIs

   ```bash
   gcloud services enable compute.googleapis.com
   gcloud services enable storage-api.googleapis.com
   gcloud services enable cloudresourcemanager.googleapis.com
   ```

3. Verify permissions
   - Compute Instance Admin role
   - Service Account User role
   - Storage Admin role

4. Set up authentication
   - Create service account (if needed)
   - Download credentials JSON
   - Set GOOGLE_APPLICATION_CREDENTIALS environment variable:

    ```bash
    export GOOGLE_APPLICATION_CREDENTIALS=/path/to/credentials.json
    ```

**Success Criteria:**

- Can list existing VMs: `gcloud compute instances list --project=YOUR_PROJECT_ID`
- Can create test VMs: `gcloud compute instances create test-vm --project=YOUR_PROJECT_ID`
- All required APIs are enabled

#### 2.2 Prepare GET Configuration

Get your GitLab Environment Toolkit configuration ready.

**Steps:**

1. Clone or reference the Reference Architecture configs

   ```bash
   git clone https://gitlab.com/gitlab-org/gitlab-environment-toolkit.git
   cd docs/reference_architectures/10k
   ```

2. Copy the 10k configuration to your working directory

   ```bash
   cp -r 10k ~/my-test-environment/
   cd ~/my-test-environment/
   ```

3. Update environment.tf for your GCP project

   ```hcl
   variable "gcp_project_id" {
     default = "YOUR_PROJECT_ID"
   }

   variable "gcp_region" {
     default = "us-central1"
   }

   # If testing Jammy packages, add:
   variable "machine_image" {
     default = "ubuntu-2204-lts"
   }
   ```

4. Configure custom image in vars.yaml

   ```yaml
   # For custom omnibus packages from MR artifacts
   gitlab_deb_download_url: "{{ lookup('env','GITLAB_UBUNTU_IMAGE') | default('https://gitlab.com/api/v4/projects/14588374/jobs/YOUR_JOB_ID/artifacts/pkg/ubuntu-jammy/gitlab.deb', true)}}"
   gitlab_deb_download_url_headers: { 'PRIVATE-TOKEN': "{{ lookup('env','PRIVATE_PROD_TOKEN')}}" }
   ```

5. Create GitLab.com token for package downloads
   - Go to https://gitlab.com/-/user_settings/personal_access_tokens
   - Create token with `api` scope
   - Export as environment variable: `export PRIVATE_PROD_TOKEN=your_token`

##### Success Criteria

- Configuration files are valid YAML/HCL
- All required variables are set
- Token is accessible via environment variable
- Can reference GET documentation for any custom configurations

**Note on GET Config Evolution**: Rather than maintaining copies of GET configurations in your test environment, consider linking to the [stock GET reference configs](https://gitlab.com/gitlab-org/gitlab-environment-toolkit/-/tree/main/docs/reference_architectures) and tracking GET evolution through their official repository. This ensures you're always using the latest best practices.

#### 2.3 Deploy Baseline Environment

Deploy your baseline environment with the current/pre-change image.

**Steps:**

1. Initialize Terraform

   ```bash
   terraform init
   ```

2. Plan the deployment

   ```bash
   terraform plan -out=tfplan
   ```

3. Apply the configuration

   ```bash
   terraform apply tfplan
   ```

   Expected output: Terraform will create VMs, networks, and load balancers. Deployment typically takes 30-45 minutes.

4. Wait for deployment to complete
   - Monitor Terraform output for any errors
   - Check GCP console for VM creation progress

5. Verify deployment

   ```bash
   # Check all VMs are running
   gcloud compute instances list --project=YOUR_PROJECT_ID

   # SSH to Rails node and verify versions
   gcloud compute ssh rails-1 --project=YOUR_PROJECT_ID --zone=us-central1-a
   ruby --version
   rails --version

   # Check GitLab is running
   sudo gitlab-ctl status
   ```

##### Success Criteria

- All VMs are in RUNNING state
- Ruby/Rails versions match expectations
- Can SSH to all nodes
- GitLab is accessible via load balancer
- All services show as running in `gitlab-ctl status`

#### 2.4 Seed with Performance Data

Load test data using GPT data loader.

**Steps:**

1. Provision test VM in same region/zone as 10k environment

   ```bash
   gcloud compute instances create perf-test-vm \
     --project=YOUR_PROJECT_ID \
     --zone=us-central1-a \
     --machine-type=n1-standard-4 \
     --image-family=ubuntu-2004-lts \
     --image-project=ubuntu-os-cloud
   ```

2. SSH to test VM and install GPT

   ```bash
   gcloud compute ssh perf-test-vm --project=YOUR_PROJECT_ID --zone=us-central1-a

   # Follow GPT quick start guide
   git clone https://gitlab.com/gitlab-org/quality/performance.git
   cd performance
   ```

3. Load horizontal data
   - Follow [GPT environment prep documentation](https://gitlab.com/gitlab-org/quality/performance/-/blob/main/docs/environment_prep.md)
   - This creates users, groups, and projects at scale

4. Load vertical large project data
   - Follow [GPT environment prep documentation](https://gitlab.com/gitlab-org/quality/performance/-/blob/main/docs/environment_prep.md)
   - This creates a large project with many issues, merge requests, and commits

##### Success Criteria

- Data loading completes without errors
- Can verify data in GitLab UI (users, projects, groups created)
- No timeout or connection errors
- Data loading time documented for reference

#### 2.5 Verify Environment Readiness

Ensure environment is ready for baseline testing.

**Steps:**

1. Verify rate limits are disabled
   - Check custom post-configure task is applied
   - Reference: [Custom POST Configure Task](https://gitlab.com/gitlab-org/quality/gitlab-environment-toolkit-configs/quality/-/blob/main/custom_task_files/gitlab_tasks/post_configure.yml)
   - This task disables rate limits required for performance testing

2. Verify test VM connectivity

   ```bash
   # From test VM, verify connectivity to environment
   curl -I https://YOUR_LOAD_BALANCER_IP
   ```

   Expected output: HTTP 200 response

3. Document environment details
   - Load balancer IP
   - Ruby/Rails versions
   - Data loading completion time
   - Any custom configurations applied
   - Terraform state file location (for cleanup later)

##### Success Criteria

- Rate limits are disabled
- Test VM can reach environment (HTTP 200 response)
- All environment details documented
- Ready to proceed to Phase 3 (Baseline Testing)

### Phase 3: Baseline Testing

#### 3.1 Run Baseline Test

Execute GPT against your baseline environment to establish comparison metrics.

**Steps:**

1. SSH to test VM

   ```bash
   gcloud compute ssh perf-test-vm --project=YOUR_PROJECT_ID --zone=us-central1-a
   ```

2. Navigate to GPT directory

   ```bash
   cd ~/performance
   ```

3. Run baseline test with 60s_200rps configuration

   ```bash
   # Use screen to prevent interruption from unstable connections
   screen -S baseline-test

   # Run GPT with 60s_200rps configuration
   # (Specific command depends on GPT version - see GPT documentation)
   # Example:
   k6 run -e ENVIRONMENT_URL=https://YOUR_LOAD_BALANCER_IP \
     -e RESULTS_OUTPUT_DIR=./results/baseline \
     scripts/60s_200rps.json

   # Detach from screen: Ctrl+A then D
   ```

4. Monitor test execution

   ```bash
   # Reattach to screen
   screen -r baseline-test

   # Test typically runs for 60+ seconds
   # Monitor for errors or connection issues
   ```

5. Document baseline results
   - Test completion time
   - Any errors or warnings
   - Output file location
   - Timestamp of test run

6. Export Grafana metrics
   - Access Grafana dashboard for your environment
   - Select time range matching test execution
   - Export metrics for comparison (CSV or JSON format)
   - Save with clear naming: `baseline_metrics_YYYY-MM-DD.csv`

**Why 60s_200rps.json?**
This configuration aligns with [Reference Architecture benchmarks](https://gitlab.com/gitlab-org/reference-architectures/-/wikis/Benchmarks/Latest/10k) for the 10k environment, enabling direct comparison with published baselines.

##### Success Criteria

- Test completes without fatal errors
- Results file is generated
- Metrics are collected in Grafana
- No connection timeouts
- Baseline metrics exported and saved

#### 3.2 Upgrade Environment

Apply the upgrade to your environment.

**Steps:**

1. Determine upgrade procedure
   - For Rails upgrade: Follow Rails upgrade guide
   - For Ruby upgrade: Update ruby version in omnibus config
   - For PostgreSQL upgrade: Follow PostgreSQL upgrade procedure
   - Coordinate with team responsible for change

2. Apply upgrade to environment

   ```bash
   # Example for custom image deployment
   # Update vars.yaml with new image URL
   # Then redeploy:
   terraform apply

   # Or for in-place upgrades:
   # SSH to Rails node and apply upgrade
   gcloud compute ssh rails-1 --project=YOUR_PROJECT_ID --zone=us-central1-a
   # Follow upgrade procedure
   ```

3. Verify upgrade completion

   ```bash
   # SSH to Rails node
   gcloud compute ssh rails-1 --project=YOUR_PROJECT_ID --zone=us-central1-a

   # Verify new versions
   ruby --version
   rails --version

   # Check GitLab is running
   sudo gitlab-ctl status
   ```

4. Wait for environment stability
   - Allow 5-10 minutes for services to stabilize
   - Monitor logs for errors
   - Verify all services are running

##### Success Criteria

- New versions are confirmed running
- All GitLab services are healthy
- No errors in logs
- Environment is accessible
- Ready to proceed to Phase 3.3 (Run Post-Upgrade Test)

#### 3.3 Run Post-Upgrade Test

Execute the same test configuration against your upgraded environment.

**Steps:**

1. SSH to test VM

   ```bash
   gcloud compute ssh perf-test-vm --project=YOUR_PROJECT_ID --zone=us-central1-a
   ```

2. Run post-upgrade test

   ```bash
   screen -S post-upgrade-test

   k6 run -e ENVIRONMENT_URL=https://YOUR_LOAD_BALANCER_IP \
     -e RESULTS_OUTPUT_DIR=./results/post-upgrade \
     scripts/60s_200rps.json

   # Detach: Ctrl+A then D
   ```

3. Document post-upgrade results
   - Test completion time
   - Any errors or warnings
   - Output file location
   - Timestamp of test run

4. Export Grafana metrics
   - Access Grafana dashboard
   - Select time range matching test execution
   - Export metrics for comparison (CSV or JSON format)
   - Save with clear naming: `post-upgrade_metrics_YYYY-MM-DD.csv`

5. Compare baseline vs post-upgrade
   - Review both result files
   - Compare key metrics (response times, throughput, error rates)
   - Note any significant differences
   - Proceed to Phase 4 (Analysis & Results)

##### Success Criteria

- Test completes without fatal errors
- Results file is generated
- Grafana metrics are exported
- Both baseline and post-upgrade results are available for comparison
- Ready to proceed to Phase 4 (Analysis & Results)

### Phase 4: Analysis & Results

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

### Identifying Relevant Metrics

Not all metrics are relevant to every change. Focus on metrics related to your specific upgrade:

#### For Rails/Ruby upgrades

- API response times (p50, p95, p99)
- Throughput (requests per second)
- Error rates
- Memory usage
- CPU utilization

#### For database upgrades

- Query execution time
- Database connection pool usage
- Disk I/O metrics
- Memory usage

#### For infrastructure changes

- Network latency
- Disk throughput
- CPU utilization
- Memory usage

### Baseline Comparison Method

1. **Establish baseline**: Run test against current/pre-change image
2. **Apply change**: Upgrade framework/language/component
3. **Compare metrics**: Run same test against upgraded environment
4. **Evaluate against thresholds**: Check results against [published Reference Architecture thresholds](https://gitlab.com/gitlab-org/reference-architectures/-/wikis/Benchmarks/Latest/10k)

### Interpreting Results

#### Green (On Track)

- Metrics within published thresholds
- No significant regressions vs baseline (< 5% difference)
- Performance stable or improved
- **Action**: Document results and close testing

#### Yellow (Needs Attention)

- Metrics slightly above thresholds (5-10% over)
- Minor regressions vs baseline (5-10% slower)
- Investigate root cause, may need optimization
- **Action**: Investigate cause, consider optimization, may need deeper analysis

#### Red (Escalate)

- Metrics significantly above thresholds (> 10% over)
- Major regressions vs baseline (> 10% slower)
- Escalate to Performance Enablement for deeper analysis
- **Action**: [Escalate to Performance Enablement](#when-to-escalate-to-performance-enablement)

### Example Metric Comparison

When comparing baseline vs post-upgrade results:

```text
Metric                  Baseline    Post-Upgrade    Change      Status
API Response Time (p95) 250ms       260ms           +4%         Green
Throughput (RPS)        195         192             -1.5%       Green
Error Rate              0.1%        0.15%           +0.05%      Green
Memory Usage            4.2GB       4.5GB           +7%         Yellow
CPU Utilization         65%         68%             +4.6%       Green
```

In this example, memory usage shows a minor increase (Yellow), but other metrics are within acceptable ranges (Green). This would warrant investigation into the memory increase, but doesn't necessarily block the upgrade.

### Real-World Example: Rails 7.2 Testing

The Rails 7.2 upgrade testing ([#579847](https://gitlab.com/gitlab-org/gitlab/-/issues/579847)) demonstrates the complete workflow:

**Setup**:

- Deployed 10k environment with Rails 7.2 omnibus package
- Used custom image from MR artifacts
- Configured Jammy (Ubuntu 22.04) for package compatibility
- Seeded with horizontal and vertical performance data

**Baseline Testing**:

- Ran 60s_200rps.json configuration against baseline environment
- Exported Grafana metrics for comparison
- Documented all results with timestamps

**Upgrade & Testing**:

- Applied Rails 7.2 upgrade to environment
- Verified new version running
- Ran same 60s_200rps.json configuration
- Exported post-upgrade Grafana metrics

**Results**:

- Compared baseline vs post-upgrade metrics
- Checked against Reference Architecture benchmarks
- Identified any performance regressions
- Documented findings in issue

**Key Learnings**:

- Use `screen` command to prevent test interruption from unstable connections
- Ensure rate limits are disabled before testing
- Test VM should be in same region/zone as environment to minimize latency
- Export Grafana metrics with clear timestamps for accurate comparison

See the full issue for detailed results and analysis: [#579847](https://gitlab.com/gitlab-org/gitlab/-/issues/579847)

### Real-World Example: Ruby 3.3 Testing

The Ruby 3.3 upgrade testing ([#516194](https://gitlab.com/gitlab-org/gitlab/-/issues/516194)) demonstrates baseline comparison methodology:

**Setup**:

- Deployed 10k environment with Ruby 3.3 omnibus package
- Created parallel environment with Ruby 3.2 for direct comparison
- Seeded both environments with identical performance data

**Baseline Testing**:

- Ran 60s_200rps.json configuration against both environments
- Exported Grafana metrics from each
- Documented all results with timestamps

**Results Comparison**:

- Compared Ruby 3.3 vs Ruby 3.2 metrics directly
- Checked against Reference Architecture benchmarks
- Identified endpoints with performance differences
- Documented findings in [comparison spreadsheet](https://docs.google.com/spreadsheets/d/1L9orxqEgvZv2AHO9EAIOVepr1K6UjV5EYP0eZKg8s80/edit?usp=sharing)

**Key Findings**:

- Overall test score slightly better for Ruby 3.3 (88.81% vs 88.75%)
- Only a few endpoints showed degraded performance (api_v4_users, web_user, api_v4_groups_group, web_project_file_rendered)
- Memory utilization slightly higher for Ruby 3.3 but showed similar patterns
- Conclusion: Ruby 3.3 maintains acceptable performance levels

**Key Learnings**:

- Creating a parallel environment with the previous version enables direct comparison
- Spreadsheet-based results tracking helps identify specific endpoints with issues
- Memory usage patterns are as important as response times
- Document findings in a way that helps future decision-making

**Resources**:

- Full issue with detailed results: [#516194](https://gitlab.com/gitlab-org/gitlab/-/issues/516194)
- Results comparison spreadsheet: [Ruby 3.3 vs 3.2 Comparison](https://docs.google.com/spreadsheets/d/1L9orxqEgvZv2AHO9EAIOVepr1K6UjV5EYP0eZKg8s80/edit?usp=sharing)
- Runbook for future iterations: [Performance Environment Setup Runbook](https://gitlab.com/gitlab-org/quality/perf-toolkit/-/tree/main/docs/runbooks/performance_environment_setup)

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
