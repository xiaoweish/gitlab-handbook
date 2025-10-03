---
title: "ASE inventory"
description: "A reference to assist ASEs in gathering important information about customer configurations."
---

## Overview

Understanding the way a customer is using GitLab is critical to providing quality support as an ASE.
Each ASE can gather this information as they see fit, and this page serves as a reference and
starting point.

Gathering the information could be approached in several ways, like:

- A sync call to "interview" the customer
- A web form (be sure to consider data classifications!)
- A collaborative markdown doc in the customer collaboration project
- Any combination of the above

Generally, it's helpful to keep the inventory somewhere that any GitLab team-member can access it.
This facilitates quick knowledge transfer for emergencies, ASE transitions, and more!

## Inventory

When inventorying a customer, there are many general items that apply to all customers, as well as
offering-specific items. Feel free to use this as a starting point, and prefill anything you already
know, or discard any items you know aren't relevant.

Please add any items that are missing from the list that you have found helpful.

### General

- User access
  - Access method (basic auth, SSO, LDAP)
  - SSO Identity Provider (like Entra ID, Okta, other)

### GitLab.com

- Runners
  - GitLab hosted or self-hosted
  - Review average minute consumption, note highest users of minutes
  - Versions (if self-hosted)

### GitLab Self-Managed

- Runners
  - Types of runners
  - Versions

### GitLab Dedicated

- Runners
  - [GitLab-hosted runners](https://docs.gitlab.com/ci/runners/hosted_runners/), self-hosted runners,
    or a combination
  - Versions (if self hosted)
