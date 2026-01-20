---
title: "Tutorial: Add observability metrics to a CI-based analyzer"
---

Observability metrics help you understand how CI-based security analyzers perform in production.
Metrics like scan duration, exit codes, and findings count flow through the security report
artifact to GitLab's internal event tracking system.

This tutorial walks you through adding observability metrics to a CI-based analyzer.
You implement the decentralized events pattern, where each analyzer defines its own
event structure independently.

For a concrete implementation example, see
[Secret Detection metrics](/handbook/engineering/development/sec/secure/secret-detection/metrics/#ci-based-analyzer-observability-metrics).

To add observability metrics:

1. [Upgrade dependencies](#upgrade-dependencies)
1. [Define the event struct](#define-the-event-struct)
1. [Create the analyzer and analysis types](#create-the-analyzer-and-analysis-types)
1. [Collect metrics during the scan](#collect-metrics-during-the-scan)
1. [Serialize metrics to the report](#serialize-metrics-to-the-report)
1. [Register the internal event](#register-the-internal-event)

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

The report package uses `[]any` for the `Events` field. This allows analyzers to define
custom event structs without modifying the shared report package.

## Upgrade dependencies

The observability feature requires report package v7 or later and command package v5 or later.

Update `go.mod` with the required package versions and run `go mod tidy`.

## Define the event struct

Create an `observability.go` file to define your event structure.
The event name must match an internal event registered in the GitLab monolith.

Use `omitempty` for optional fields. The `event`, `time_s`, and `exit_code` fields are required.

## Create the analyzer and analysis types

The command package v5 introduces the `command.Analyzer` and `command.Analysis` interfaces.
These interfaces let you carry state between the scan and serialization phases without
using global variables.

Your implementation must satisfy these interfaces, but you have flexibility in how you
structure the internal types and what data you collect.

## Collect metrics during the scan

During the scan phase, capture data points relevant to your analyzer. Consider collecting:

- Scan duration
- Exit code from the underlying tool
- Resource usage like bytes scanned or files processed
- Findings count
- Error messages on failure

Store these values in your metrics struct so they persist to the serialization phase.

## Serialize metrics to the report

During the serialization phase, add your collected metrics to the security report.

Populate your event struct from the metrics you collected, then assign it to the
report's observability section. The `Events` field accepts `[]any`, so you can
use your custom struct directly.

## Register the internal event

Before your observability metrics are processed, you must register the event in the GitLab
monolith. Work with the Analytics Instrumentation team to:

- Create an event definition file.
- Add the event to the backend allow list. Only allowed events are processed.

For more information about creating internal events, see
[Quick start for internal event tracking](https://docs.gitlab.com/ee/development/internal_analytics/internal_event_instrumentation/quick_start.html).

After deployment:

1. Check Sentry for exceptions related to your event.
1. Query Snowflake to verify events are being recorded.
1. Request a dashboard from the Analytics Instrumentation team.
