---
title: "Cells: Hosted Runners"
owning-stage: "~devops::tenant scale"
group: Runner
creation-date: "2024-07-10"
authors: ["@rehab", "@sxuereb", "@tmaczukin"]
toc_hide: true
---

{{< engineering/design-document-header >}}

## Introduction

GitLab.com provides [Hosted Runners](https://docs.gitlab.com/ci/runners/hosted_runners/) that users can utilize to run their CI jobs.
We offer multiple types of hosted runners including [Linux](https://docs.gitlab.com/ci/runners/hosted_runners/linux/), [GPU](https://docs.gitlab.com/ci/runners/hosted_runners/gpu_enabled/), [macOS](https://docs.gitlab.com/ci/runners/hosted_runners/macos/),
and [Windows](https://docs.gitlab.com/ci/runners/hosted_runners/windows/).

We need to continue supporting these offerings for Cells in some capacity.

## Glossary

- **Runner Manager**: The GitLab Runner binary running on a host or container that picks up
  jobs and executes them in the targeted environment.
- **Runner Instance**: The environment where a specific user's job is executed.

## Requirements

| Requirement                            | Description                                                                                                                                                                                                               | Priority |
| -------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------- |
| Private Network Communication Only     | All communication between Runner Manager and Runner Instances must use private network connectivity to eliminate public internet egress costs                                                                             | high     |
| Automated Instance Runner Registration | [Instance Runners](https://docs.gitlab.com/ci/runners/runners_scope/#instance-runners) must be automatically registered and available immediately upon Cell provisioning through API or infrastructure-as-code automation | high     |
| Cell Resource Isolation                | Failures/Saturation in one Cell cannot affect the performance or availability of other Cells capacity                                                                                                                     | high     |
| Multi-AZ Deployment                    | Each Cell must span multiple availability zones within the same region to ensure high availability and fault tolerance                                                                                                    | high     |
| Horizontal Scalability                 | We can scale the number of Runner Managers and concurrent jobs horizontally                                                                                                                                               | high     |
| No Cloud Provider Limits               | When we hit cloud provider rate/quota limits we are still able to horizontally scale                                                                                                                                      | high     |
| Cell Identity                          | It's easy to identify which Runner Manager is used for a specific Cell                                                                                                                                                    | medium   |
| Multi Regional Deployment              | Each Cell must span all regions the Cell is available in for Disaster Recovery                                                                                                                                            | medium   |
| Single Cloud Provider per Cell         | Runner Manager & Runner Instance must be deployed within the same cloud provider to eliminate cross-cloud data transfer costs and reduce latency                                                                          | medium   |
| Hosted Runner Types parity             | What we currently offer in GitLab.com show also match what we have on Cells                                                                                                                                               | low      |
