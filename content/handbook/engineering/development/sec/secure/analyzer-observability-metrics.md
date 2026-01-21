---
title: "Tutorial: Add observability metrics to a CI-based analyzer"
---

Observability metrics help you understand how CI-based security analyzers perform in production.
Metrics like scan duration, exit codes, and findings count flow through the security report
artifact to GitLab's internal event tracking system.

This tutorial walks you through adding observability metrics to a CI-based analyzer.
You implement the decentralized events pattern, where each analyzer defines its own
event structure independently.

For an implementation example, see
[Secret Detection metrics](/handbook/engineering/development/sec/secure/secret-detection/metrics/#ci-based-analyzer-observability-metrics).

## Architecture

```mermaid
flowchart LR
    A[CI Analyzer] --> B[Security Report]
    B --> C[Post-analyzer]
    C --> D[Internal Event Tracking]
    D --> E[Snowflake]
```

1. The CI analyzer collects metrics during the scan and writes them to the security report artifact.
1. The post-analyzer processes the report and extracts observability events.
1. Allowed events are sent to the internal event tracking system.
1. Events are stored in Snowflake for analysis and dashboards.

## Design considerations

The observability system uses a decentralized events pattern. Each analyzer defines its own
event structure rather than using a shared registry.

This design provides:

- **Independent development**: Add or modify metrics without coordinating releases
  across repositories.
- **Version tolerance**: Older post-analyzers skip unknown events gracefully instead of failing.
- **Faster iteration**: Test new metrics locally without infrastructure updates.
- **Decentralized ownership**: Each analyzer team owns their event definitions.

The trade-offs are:

- No single location lists all possible events. Use the monolith event definitions as the
  source of truth.
- New events aren't processed until the post-analyzer and backend are updated.

## Prerequisites

The observability feature requires:

- Report package v7 or later
- Command package v5 or later

## Define the event struct

The event name must match an internal event registered in the GitLab monolith.

## Collect metrics during the scan

During the scan phase, capture data points relevant to your analyzer.

## Serialize metrics to the report

During the serialization phase, add your collected metrics to the security report.
Populate your event struct from the metrics you collected, then assign it to the
report's observability section. The `Events` field accepts `[]any`, so you can
use your custom struct directly.

## Register the internal event

Before your observability metrics are processed, you must register the event in the GitLab
monolith. Work with the Analytics Instrumentation team to create an event definition file
and add the event to the backend allow list.

For more information, see
[Quick start for internal event tracking](https://docs.gitlab.com/ee/development/internal_analytics/internal_event_instrumentation/quick_start.html).
