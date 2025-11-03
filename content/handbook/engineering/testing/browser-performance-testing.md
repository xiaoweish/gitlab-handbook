---
title: "Browser Performance Testing"
description: "GitLab's browser performance testing capabilities using multiple sitespeed.io implementations for comprehensive frontend performance measurement"
---

GitLab provides comprehensive browser performance testing capabilities through three complementary sitespeed.io implementations, each designed for different use cases and maintained by the [Performance Enablement team](../infrastructure-platforms/developer-experience/performance-enablement/_index.md).

## Overview

GitLab's browser performance testing ecosystem consists of three distinct implementations:

1. **Sitespeed.io Online** - Web-based tool for ad-hoc performance testing
2. **GitLab Browser Performance Tool (GBPT)** - Automated testing wrapper for CI/CD pipelines
3. **Sitespeed Measurement Setup** - Continuous monitoring with Grafana dashboards

Each implementation serves specific testing scenarios and provides complementary insights into web page performance across GitLab environments.

## Implementation Details

### 1. Sitespeed.io Online (Runway)

A web-based performance testing tool deployed on GitLab's Runway platform, providing an easy-to-use interface for manual performance testing.

**Access:** https://sitespeed.runway.gitlab.net/
**Repository:** https://gitlab.com/gitlab-org/quality/sitespeed-runway/

**Key Features:**
- Web UI for creating and viewing tests
- API for automated testing
- Cloud Run deployment with VM-based test execution
- Secure Docker-in-Docker functionality using Sysbox runtime

**Best for:**
- Ad-hoc performance testing
- Quick performance checks
- Teams needing immediate results without CI/CD setup

**Architecture:**
- Web UI/API Server on Cloud Run
- Redis for message passing
- PostgreSQL for test metadata
- Google Cloud Storage for results
- VM-based testrunner with Sysbox runtime

### 2. GitLab Browser Performance Tool (GBPT)

A [SiteSpeed](https://www.sitespeed.io/) wrapper focused on comprehensive frontend performance measurement within CI/CD pipelines.

**Repository:** https://gitlab.com/gitlab-org/quality/performance-sitespeed

**Key Features:**
- URL generation tool for systematic testing
- Custom SiteSpeed plugin for enhanced reporting
- Integrated budget thresholds
- Automated wiki and Slack reporting

**Best for:**
- Automated CI/CD performance testing
- Comprehensive environment testing
- Performance regression detection
- Detailed performance analysis and reporting

**Measured Metrics:**
- **FCP** - First Contentful Paint
- **LCP** - Largest Contentful Paint (target: 2500ms)
- **TBT** - Total Blocking Time (target: 300ms)
- **SI** - Speed Index
- **LVC** - Last Visual Change
- **TFR SIZE** - Transfer Size
- **SCORE** - Coach Performance Score

### 3. Sitespeed Measurement Setup

Continuous monitoring solution that provides ongoing performance visibility through Grafana dashboards.

**Key Features:**
- Continuous performance monitoring
- Grafana dashboard integration
- Configurable URL testing sets

**Best for:**
- Continuous performance monitoring
- Historical performance trending
- Production environment monitoring
- Performance alerting and observability

**Monitoring Capabilities:**
- Desktop and mobile performance metrics
- Integration with existing monitoring infrastructure
- Historical performance data retention

## Testing Process

### Test Environments

Performance testing runs against multiple environments:

- **Production (.com)** - Continuous monitoring setup
- **1k Reference Architecture** - Maintained by [GitLab Delivery: Framework](../infrastructure-platforms/gitlab-delivery/framework/_index.md)
- **Staging Environment** - Daily automated testing
- **Custom Environments** - Configurable through environment files

### Results and Analysis

Test results are available through multiple channels:

- **Sitespeed Online:** Direct web interface results
- **GBPT Wiki:** [Performance results and benchmarks](https://gitlab.com/gitlab-org/quality/performance-sitespeed/-/wikis)
- **Grafana Dashboards:** Real-time and historical performance metrics
- **Slack Notifications:** `#gitlab-browser-performance-testing` channel

## Getting Started

### For Ad-hoc Testing
Use Sitespeed.io Online at https://sitespeed.runway.gitlab.net/ with credentials from 1Password.

### For CI/CD Integration
Implement GBPT following the [documentation](https://gitlab.com/gitlab-org/quality/performance-sitespeed/).

### For Continuous Monitoring
Implement continous monitoring against any gitlab url following the [documentation](https://gitlab.com/gitlab-org/frontend/sitespeed-measurement-setup).

## Support and Maintenance

All three implementations are maintained by the **Performance Enablement** team. For support:

- **Slack:** [#g_performance_enablement](https://gitlab.enterprise.slack.com/archives/C081476PPAM)
- **GitLab:** Mention @gl-dx/performance-enablement in issues
