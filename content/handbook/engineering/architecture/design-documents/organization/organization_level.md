---
title: Organization Level
status: ongoing
creation-date: "2025-10-03"
authors: [ "@alexpooley" ]
coach:
approvers: [ "@alexpooley" ]
owning-stage: "~devops::tenant scale"
toc_hide: true
---

Organization Level refers to the set of data and functionality available directly from an association with an
Organization.

Typically customers will own an Organization and therefore have full access to the Organization Level. A key distinction
needs to be made for the Default Organization on GitLab.com. Unlike every other Organization, the SaaS Default
Organization is owned by GitLab and therefore customers do not have ownership level access at the Organization Level.

## Feature Development

The intention of Organization Level feature development is to eventually allow Organization Level to behave as a single
universal top level container across all GitLab platforms.

Today there is an important caveat where features developed for the Organization Level will reach all platforms, but
within the SaaS Default Organization our customers operate from a top-level group and will not be able to access
Organization owner features.

For example, a feature such as `Group Creation` will function fine at the Organization Level because it's accessible to
all users. However, a feature like `User Deletion` will not reach SaaS Default Organization members because only GitLab
has ownership rights to the Default Organization. Note that other SaaS Organizations will still receive this
functionality because those Organizations will be owned by the customer.

The SaaS Default Organization will eventually be [deprecated](decisions/008_deprecate_saas_default_organization.md)
and replaced with many other smaller Organizations. For now, the top-level group is still the only universal way to
reach all "ownership" level functionality.

## Moving Instance Level

Most of Instance Level will move to Organization Level. For a Self Managed or Dedicated installation with a single
Organization (the typical case) there will be negligible difference as our intention is to maintain a backwards
compatible user experience.

Moving Instance Level features down to Organization Level will bring features to SaaS Organizations, other than the
Default Organization. In some cases this may allows feature development to target all three platforms at the same time.

### Moving Admin Area Sections

The Admin area will be split between Instance Level and Organization Level. Most settings and functionality will move
down from Instance Level to Organization Level.

We will be migrating Admin Area sections to Organization Level. We will also place restrictions on adding Instance Level
items to the Admin Area to prevent misalignment as Instance Level Admin additions will be the exception.

Further information on the Admin Area plan is available in [006: Administration and
Settings](decisions/006_administration_and_settings.md).
