---
title: "Developer Experience"
description: "The Developer Experience section is focused on improving the developer experience to enable all teams to ship high-quality changes"
---

## Mission

Accelerate GitLab's engineering velocity while elevating quality standards by connecting teams, tools, and insights into a cohesive development ecosystem that works for everyone.

## Team Structure

[Infrastructure Platforms Department structure](/handbook/engineering/infrastructure-platforms/#organization-structure) is documented in our handbook.                                                                                                                   |

### Developer Experience group structure

```mermaid
graph TD
    DE[Developer Experience group]
    click DE "/handbook/engineering/infrastructure-platforms/developer-experience"

    DE --> DA[Development Analytics]
    click DA "/handbook/engineering/infrastructure-platforms/developer-experience/development-analytics"
    DE --> DT[Developer Tooling]
    click DT "/handbook/engineering/infrastructure-platforms/developer-experience/developer-tooling"
    DE --> FR[Feature Readiness]
    click FR "/handbook/engineering/infrastructure-platforms/developer-experience/feature-readiness"
    DE --> PE[Performance Enablement]
    click PE "/handbook/engineering/infrastructure-platforms/developer-experience/performance-enablement"
    DE --> TG[Test Governance]
    click TG "/handbook/engineering/infrastructure-platforms/developer-experience/test-governance"
```

## Team Members

### Management team

{{< team-by-manager-role role="Director, Test Platform" >}}

### Individual contributors

The following people are members of the [Development Analytics group](development-analytics):

{{< team-by-manager-slug "pjphillips" >}}

The following people are members of the [Developer Tooling group](developer-tooling):

{{< team-by-manager-slug "mgamea" >}}

The following people are members of the [Feature Readiness group](feature-readiness):

{{< team-by-manager-slug "ksvoboda" >}}

The following people are members of the [Performance Enablement group](performance-enablement):

{{< team-by-manager-slug "ksvoboda" >}}

The following people are members of the [Test Governance group](test-governance):

{{< team-by-manager-slug "amyphillips" >}}

## Project Management

All work is tracked in epics and issues. We follow the [The Infrastructure Platforms Project Management processes](/handbook/engineering/infrastructure/platforms/project-management/)

Every project should have a DRI assigned. We aim to have more than one person working on each project to allow for knowledge sharing.

## Developer Experience Demos

The DevEx section has internal sync demo calls scheduled for every other week. The goal of the demo calls is to build connections and share knowledge across the entire DevEx grup.

People who want to demo something should add their name to the demo agenda sheet. Demos do not need to be polished or prepared in advance.

Please ping in the [DevEx Slack channel](https://gitlab.enterprise.slack.com/archives/C07TWBRER7H) if you would like to be added to the invite.  

## Weights

When estimating work, we use Fibonacci Series for weights and limit the highest number to 8. The definitions are as below:

| Weight      | Description                                                                                                                                                                                |
|-------------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| 1 - Trivial | Simple and quick changes such as typo fixes, test tag updates, or trivial documentation additions                                                                                          |
| 2 - Small   | Straight forward changes with no underlying dependencies needed, such as new tests that use existing factories or page objects                                                             |
| 3 - Medium  | Well understood changes with a few dependencies. Few surprises can be expected, such as new tests that require new factories or page objects/components                                    |
| 5 - Large   | A task that will require some investigation and research, in addition to the above weights, such as tests that need framework level changes which can impact other parts of the test suite |
| 8 - X-large | A very large task that will require much investigation and research. Pushing initiative level                                                                                              |
| 13 or more  | Please break the work down further, we do not use weights higher than 8. |
