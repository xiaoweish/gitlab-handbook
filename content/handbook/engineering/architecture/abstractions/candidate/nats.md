---
title: "NATS - Message Bus"
---

## Status

**Candidate** - Under consideration for approval

## Owner

[To be assigned]

## Description

NATS is a high-performance message bus for high-throughput event streaming and real-time communication between distributed systems.

## Why This Should Be a Key Abstraction

NATS is being considered as the standard message bus for GitLab because it provides:

1. **High Throughput**: Handles millions of messages per second
2. **Low Latency**: Optimized for real-time event streaming
3. **Cloud Native**: Well-suited for distributed architectures

## Use Cases

Use NATS for:

- Very high throughput event streaming
- Real-time data processing pipelines
- Event-driven architectures requiring low latency

## Do Not Use For

**Do not use NATS for:**

- Self-Managed First (SMF) or Self-Managed Available (SMA) features
- Core GitLab functionality that must work in all deployment environments
- Standard background processing that Sidekiq can handle

## Decision Guidelines

### When to Use NATS vs Sidekiq

**Use NATS when:**

- Very high throughput is required (beyond Sidekiq's capacity). Sidekiq handles hundreds of millions of jobs per day. You might be at this point if you are exceeding 1B messages per day.
- Real-time event streaming is critical
- You need very low-latency message delivery. Our urgent Sidekiq shards maintain a 95th percentile queueing latency of <10ms

**Use Sidekiq when:**

- Building SMF (Self-Managed First) or SMA (Self-Managed Available) features
- Standard background processing requirements are sufficient
- Feature is part of core GitLab functionality
- You need compatibility across all GitLab deployment types

## Integration Considerations

### Self-Managed Limitations

NATS is not suitable for self-managed foundational (core) features because:

- Not all self-managed instances may have NATS deployed
- Adds operational complexity for customers

### Best Practices

- Thoroughly evaluate throughput requirements before choosing NATS
- Document the rationale for choosing NATS in architectural decision records
- Ensure monitoring and observability are in place before deployment

## Related Key Abstractions

- [**Sidekiq**](sidekiq/) - Alternative for standard background processing
- **PostgreSQL** - May be used alongside NATS for persistent data storage
- **Redis** - Used by Sidekiq; may complement NATS for caching

## Questions or Issues

For questions about using NATS or promoting it to graduated status:

1. Discuss throughput and latency requirements with your team
2. Consult with the Infrastructure and Architecture teams
3. Present your use case to the Architecture Board through the [Architecture Workflow](/handbook/engineering/architecture/workflow/)
