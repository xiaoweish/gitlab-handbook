---
title: "GitLab Releases"
---

Looking for product release information? See [release posts](https://about.gitlab.com/releases/categories/releases/), [releases page](https://gitlab.com/gitlab-org/gitlab/-/releases), [What's new](https://docs.gitlab.com/ee/administration/whats-new.html), [changelog](https://gitlab.com/gitlab-org/gitlab/blob/master/CHANGELOG.md), or [feature and deprecations overview](https://gitlab-com.gitlab.io/cs-tools/gitlab-cs-tools/what-is-new-since/).

## Overview

GitLab has three different release types:

1. **[Monthly release](/handbook/engineering/releases/monthly-releases/)**: A GitLab version (XX.YY.0) that [is published on the 3rd Thursday of every month](/handbook/engineering/releases/monthly-releases/#monthly-release-schedule), containing new features, bug fixes and performance improvements from many successful [deployments on GitLab.com](/handbook/engineering/deployments-and-releases/deployments/). From this monthly release, [patch releases](/handbook/engineering/releases/patch-releases/) are created as needed.
1. **[Patch release](/handbook/engineering/releases/patch-releases/)**: Patches addressing bug and vulnerabilities per the [GitLab Maintenance policy](https://docs.gitlab.com/policy/maintenance/).
1. **[Internal release](/handbook/engineering/releases/internal-releases/)**: Private releases reserved for delivering high-severity fixes to GitLab single-tenant SaaS instances like GitLab Dedicated within [remediation SLAs](/handbook/security/product-security/vulnerability-management/sla/).

Below are more details about what needs to be done to produce each type of release and rough time frames for each step.

## Monthly Release

Monthly releases are the primary delivery mechanism for new features and improvements to GitLab. They follow a predictable schedule aligned with the third week of each month.

### Schedule and Key Dates

**Release Cycle Timeline:**

- **Initial RC (Tuesday, 1 week before tag day)**: Release candidate creation begins
- **Final RC (Tuesday, 1 week before tag day)**: Final release candidate is prepared
- **Tag Day (Third Wednesday of month)**: Official version tag is created (e.g., 18.8.0)
- **Release Day (Third Thursday of month)**: Public release announcement and package publication

**Example: Release 18.8**

- Initial RC: Tuesday, January 13
- Final RC: Tuesday, January 13
- Tag Day: Wednesday, January 14
- Release Day: Thursday, January 15

### Release Preparation Phase (1-2 weeks before tag day)

#### Post-Deploy Migrations Execution

**Duration:** 30-60 minutes  
**Why we do this:** Post-deploy migrations(PDM) must run after the code is deployed but before the application fully starts serving traffic. This ensures database schema changes are applied safely without blocking user requests. These migrations are designed to be non-blocking and can run in the background.  We need to make sure all PDMs to be in the release have been run on GitLab.com.

**What happens:**

- All pending post-deploy migrations are executed on production
- Migrations are tracked and logged for audit purposes
- Failed migrations are investigated and resolved before proceeding
- Example: The last PDM run before the 18.8 Release executed 40+ post-deploy migrations including table drops, column removals, and index cleanup

#### Initial RC Pipeline Verification

**Duration:** 120 minutes (automatic, after RC is tagged)  
**Why we do this:** The RC pipeline verification ensures that the release candidate builds successfully across all platforms and that the deployment to preprod environment works correctly. This catches build issues of those final packages and containerse early before the final release.

**What happens:**

- RC pipelines are verified for all components (GitLab, Omnibus, CNG images)
- Deployment to preprod environment is tested
- If verification fails, the issue is investigated and the (or subsequent RCs) are created

### Tag Day Phase (Third Wednesday)

#### Stable Branch Verification

**Duration:** 15-30 minutes  
**Why we do this:** Ensures the stable branch is in a good state and all mirrors are synchronized. This prevents issues where different components are out of sync during the release.

**What happens:**
- `monthly_release_tag_day:ensure_stable_branches_green` job verifies branch status
- Mirror status is checked to ensure all repositories are synchronized
- Any issues are resolved before proceeding to tagging

#### Version Tagging

**Duration:** 5-10 minutes (actual tagging), then 90 minutes for package building  
**Why we do this:** Creating the official version tag triggers the build of all release packages (Omnibus, Docker images, Helm charts). This is the point of no return for the release.

**What happens:**
- `monthly_release_tag_day:start_tag` job creates the final Major.Minor.0 tag
- Omnibus packages begin building immediately
- CNG images (CE, EE, UBI, FIPS) are built in parallel
- Helm chart is prepared for publication

#### Omnibus Packages Tagging

**Duration:** 90 minutes (automatic, after main tag)  
**Why we do this:** Omnibus packages are the self-managed installation format. The 90-minute delay allows time for the main GitLab tag to propagate through the system and for initial builds to complete.

**What happens:**
- `monthly_release_tag_day:check_omnibus_packages_tagging` job monitors package creation
- Packages are built for all supported platforms
- If tagging fails, the job can be rerun

#### CNG Image Verification

**Duration:** 30-45 minutes  
**Why we do this:** Container images are built for Kubernetes deployments. Verifying they build successfully ensures users can deploy GitLab via Helm charts without issues.

**What happens:**
- CE, EE, UBI, and FIPS images are verified as built
- Images are tagged with version numbers
- Images are pushed to registries 

#### Release.gitlab.net Deployment

**Duration:** 20-30 minutes  
**Why we do this:** Release.gitlab.net is the public demonstration environment for self-managed releases. Deploying the new version here allows customers to test the release before upgrading their own instances.

**What happens:**
- `monthly_release_tag_day:verify_release_deploy` job deploys to release.gitlab.net
- Slack notification confirms successful deployment
- Environment is ready for customer testing

#### GitLab QA Update Scenario

**Duration:** 30-60 minutes  
**Why we do this:** The update scenario tests the upgrade path from the previous version to the new version. This ensures customers can upgrade safely without data loss or breaking changes.

**What happens:**
- `monthly_release:update_paths` stage runs automated QA tests
- Tests verify upgrade compatibility
- Slack notification confirms QA success

### Release Day Phase (Third Thursday)

#### Pre-Release Validation

**Duration:** 30-45 minutes  
**Why we do this:** Final checks ensure all packages are available and the release is ready for public announcement. This is the last opportunity to catch any issues.

**What happens:**
- All packages are verified as publicly available
- GitLab.com is confirmed running the new version
- Release information dashboard is updated
- Status is confirmed as "closed" for the active release version

#### Release Publication

**Duration:** 10 minutes (announcement), then 5-10 minutes for package availability  
**Why we do this:** Publishing at a specific time (13:00 UTC) ensures coordinated communication with marketing, customers, and the community. The 10-minute delay between announcement and package publication allows time for messaging to be distributed.

**What happens:**
- `monthly_release_release_day:start` job sends announcement
- 10-minute delay for communication distribution
- `monthly_release_release_day:publish` job publishes packages
- Release post is merged and goes live
- Blog post is published at ~15:00 UTC

#### Post-Release Verification

**Duration:** 15-30 minutes  
**Why we do this:** Confirms that all packages are available in public repositories and that the release is complete. This provides confidence to customers that they can download and install the new version.

**What happens:**
- CNG images are verified as published
- Helm chart is verified as published
- Release verification pipeline completes
- Slack notification confirms successful release

#### Release Finalization

**Duration:** 5-10 minutes  
**Why we do this:** Finalizes all release tasks and updates tracking systems. This marks the release as officially complete.

**What happens:**
- `monthly_release_finalize:start` job completes final tasks
- Release tracking is updated
- Release cycle is marked as complete

## Patch Release

Patch releases deliver bug fixes and security updates to currently supported versions of GitLab. They follow a predictable schedule to meet SLO/SLA requirements.

### Types of Patch Releases

#### Planned Patches

**Schedule:** Twice monthly on Wednesdays (week before and week after monthly release)  
**Duration:** 2-4 hours total process  
**Why we do this:** Planned patches ensure regular delivery of bug fixes and security updates on a predictable schedule. This allows customers to plan their updates and reduces the risk of critical issues accumulating.

**Content:**
- Bug fixes for the current and previous versions
- Security fixes for all maintained versions
- Performance improvements
- Typically 5-20 commits per patch

**Process:**
1. **Preparation (2 days before):** Release manager triggers ChatOps command on Monday
2. **Build and Test (2-3 hours):** Packages are built and tested
3. **Publication (30 minutes):** Packages are published to repositories
4. **Verification (30 minutes):** Packages are verified as available

#### Unplanned Patches

**Schedule:** As needed for critical vulnerabilities - very rare as most critical SLAs are met by planned patches 
**Duration:** 1-2 hours (expedited process)  
**Why we do this:** Critical vulnerabilities require immediate patching to protect customers from exploitation. Unplanned patches bypass the normal schedule to address urgent security issues.

**Triggers:**
- S1 (Critical) severity vulnerabilities
- Active exploitation in the wild
- Zero-day vulnerabilities

**Process:**
1. **Triage (15-30 minutes):** Security team confirms criticality
2. **Fix Preparation (30-60 minutes):** Fix is prepared and tested
3. **Build (30-45 minutes):** Packages are built
4. **Publication (15-30 minutes):** Packages are published
5. **Communication (ongoing):** Customers are notified via security advisory

### Patch Release SLO/SLA Compliance

**Release SLO:** Bug fixes should be released within 2 weeks  
**Bug Remediation SLO:** Critical bugs should be fixed within 1 week  
**Vulnerability Remediation SLA:** High-severity vulnerabilities should be fixed within 30 days  

Planned patch releases are scheduled to meet these SLOs/SLAs without requiring emergency releases.

## Internal Release

Internal releases are used for security fixes and internal testing before public release. They follow the same process as monthly releases but with restricted distribution.

### Purpose

**Security Coordination:** Internal releases allow security fixes to be prepared and tested before public disclosure. This ensures:
- Fixes are thoroughly tested before release
- Coordinated disclosure with security researchers
- Time for customers to prepare for security updates
- Compliance with responsible disclosure practices

**Internal Testing:** Internal releases provide a staging environment for:
- Testing major changes before public release
- Validating infrastructure changes
- Coordinating with dedicated/self-managed teams

### Timeline

**Typical Internal Release Schedule:**
- Created 1-2 weeks before public monthly release
- Deployed to internal environments for testing
- Issues are identified and fixed
- Fixes are merged back to main branch
- Public release proceeds with validated fixes

**Example: Release 18.8**
- Internal releases were created and tested
- Issues were identified and resolved
- Public release proceeded on schedule

## Release Coordination

### Key Teams Involved

**Release Team:** Manages the overall release process and coordinates all activities  
**Infrastructure Team:** Manages deployments and environment updates  
**Security Team:** Coordinates security fixes and vulnerability disclosures  
**Product Team:** Ensures feature readiness and quality standards  
**Marketing Team:** Manages release post and public communication  

### Communication Channels

- **#f_upcoming_release:** Primary Slack channel for release coordination
- **Release Dashboard:** Real-time status of release progress
- **Release Issue:** Detailed tracking of all release tasks
- **Blog Post:** Public announcement of features and changes

## Release Maintenance Policy

GitLab maintains the following versions:
- **Current version:** Latest monthly release (e.g., 18.8)
- **Previous 2 versions:** Receive bug and security fixes (e.g., 18.7, 18.6)
- **Older versions:** Security fixes only for critical vulnerabilities

Patch releases are created for all maintained versions to ensure customers can stay current with security updates.

## Terminology

* **[Maintenance policy](https://docs.gitlab.com/policy/maintenance/)**: Describes in detail the release pace of our major, minor and patch releases for self-managed users. The major release yearly cadence was defined [after an all stakeholder discussion](https://gitlab.com/gitlab-com/Product/issues/50).
* **Upcoming version**: [New GitLab release](/handbook/engineering/releases/monthly-releases/#monthly-release-schedule) (XX.YY.0) being developed.
* **Maintained versions**: GitLab versions covered by the [maintenance policy](https://docs.gitlab.com/policy/maintenance/#maintained-versions)
* **[Backports](/handbook/engineering/releases/backports/)**: Bug or security fixes from a recent version applied to an older version.
* **[Stable branches](/handbook/engineering/releases/stable_branches/)**: Source of the GitLab release packages delivered to GitLab customers.
* **[Auto-deploy](/handbook/engineering/deployments-and-releases/deployments/)**: GitLab process to deploy application changes to GitLab.com
* **[Release managers](https://about.gitlab.com/community/release-managers/)**: DRI's to deliver GitLab releases and performing deployments to GitLab.com

## Resources

### Monthly release

* [When do I need to have my MR merged in order for it to be included into the monthly release](/handbook/engineering/releases/monthly-releases#when-do-i-need-to-have-my-mr-merged-in-order-for-it-to-be-included-in-the-monthly-release)
* [How can I determine if my merge request will make it into the monthly release](/handbook/engineering/releases/monthly-releases#how-can-i-determine-if-my-merge-request-will-make-it-into-the-monthly-release)

### Patch release

If you're a GitLab engineer looking:

* To include a bug fix in a patch release, please follow the steps on the [patch release runbook for GitLab engineers](https://gitlab.com/gitlab-org/release/docs/-/blob/master/general/patch/engineers.md).
* To include a security fix in a patch release, please follow the steps on the [security runbook for GitLab engineers](https://gitlab.com/gitlab-org/release/docs/-/blob/master/general/security/engineer.md).

### Internal release

* If you're a GitLab engineer looking to fix a high-severity via an internal release, please follow the steps on the
[internal release runbook for GitLab engineers](https://gitlab.com/gitlab-org/release/docs/-/blob/master/general/internal-releases/engineers.md?ref_type=heads).

### Links

* [Release Manager schedule](https://about.gitlab.com/community/release-managers/)
* [How to reach the Release and Deploy team?](/handbook/engineering/infrastructure-platforms/gitlab-delivery/delivery/#reaching-our-team)
