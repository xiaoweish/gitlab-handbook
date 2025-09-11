---
title: AI Agent Tool Design and Architecture
status: proposed
creation-date: "2025-09-11"
authors: ["@tle", "@mwortschack", "@achueshev"]
coaches: []
dris: []
owning-stage: "~devops::ai-powered"
participating-stages: []
toc_hide: true
---

<!-- Design Documents often contain forward-looking statements -->
<!-- vale gitlab.FutureTense = NO -->

<!-- This renders the design document header on the detail page, so don't remove it-->

{{< engineering/design-document-header >}}

## Summary

This document outlines the architecture and design strategy for AI agent tools in GitLab's AI-powered
platform. We propose a **hybrid approach** that combines immediate framework standardization with a gradual
evolution toward tool consolidation to address performance and accuracy issues.

The proposed solution provides a foundation for rapid tool development through a declarative framework while
establishing clear patterns for tool consolidation and intelligent tool selection to address tool
proliferation challenges.

## Motivation

GitLab currently has [70+ tools](https://gitlab.com/gitlab-org/gitlab/-/issues/566382) implemented in the Duo
Agent Platform (DAP). They are divided in three broad categories:

1. Tools that interact with GitLab resources.
1. Tools that interact with client environment.
1. Tools for internal task and planning management.

While this approach has enabled rapid development, several critical issues have emerged:

### Current Problems

1. **Tool Proliferation Hurts Performance**: Too many tool definitions inflate the system prompt, leading to
   increased tokens, latency, cost, and degraded tool selection accuracy.
1. **Misaligned Tool Parameters**: Heavy reliance on internal IDs (numeric IDs, GIDs) instead of public-facing
   formats (fullPath + iid) reduces LLM reliability and user experience.
1. **Local vs. Remote Tool Ambiguity**: Flat toolset mixing executor (local) and GitLab (remote) tools causes
   models to pick incorrect context (e.g., reading remote files instead of local files).
1. **Inconsistent Implementation**: Lack of standardized patterns leads to duplicated effort and maintenance
   overhead.

### Goals

- Establish a standardized, declarative framework for tool development.
- Enable rapid migration and implementation of API-centric tools.
- Maintain granular tool approach while addressing performance concerns.
- Support multiple usage patterns (DAP and External usage).
- Leverage existing API infrastructure and observability.
- Create reusable patterns that reduce development and maintenance overhead.

### Non-Goals

- Immediate consolidation of existing tools (this will be addressed in future iterations).
- Complete redesign of existing DAP architecture.
- Implementation of GraphQL-based consolidated tools (reserved for future consideration).

## Current State

### External usage

External LLM agents that would want to interact with GitLab resources.

<details>

```mermaid
sequenceDiagram
  participant External
  box GitLab API
    participant Route
    participant API
    participant Tool
  end

  External->>Route: /api/v4/mcp_server<br>{ "method": "tools/call, "params": ... }<br>OAuth token
  alt API tools
    Route->>API: /get_issue
  else Custom tools
    Route->>Tool: /custom
  end
  Route-->>External: response
```

</details>

### Internal usage

Tools are defined in DAP and interacts with GitLab API.

<details>

```mermaid
sequenceDiagram
  participant Client
  box DAP
    participant Workflow
    participant Tool
  end
  participant GitLab API

  Note over Client, GitLab API: Authentication Setup Phase
  Client->>+GitLab API: request credentials<br>(Personal OAuth)
  GitLab API-->>-Client: OAuth token<br>with ai_workflows scope

  Note over Client, GitLab API: API Request Phase
  Client->>+Workflow: initialize
  Workflow->>+Tool: tool call
  Tool->>+GitLab API: /api/v4/<br>OAuth token
  GitLab API-->>-Tool: response
  Tool-->>-Workflow: response
  Workflow-->>-Client: response
```

</details>

## Proposal

We propose adopting a **granular, API-centric tool design** using a declarative framework that enables rapid
tool development while maintaining flexibility for future evolution.

### Core Principles

1. **API-First Approach**: Leverage existing API endpoints with 1:1 mapping to de-risk implementation and
   utilize existing observability.
1. **Declarative Framework**: Use configuration-driven tool generation to reduce boilerplate and ensure
   consistency.
1. **Granular Tools**: Maintain specific, focused tools that provide clear functionality.
1. **Standardized Parameters**: Use public-facing identifiers (`fullPath` + `iid`) to improve LLM reliability.
1. **Reusable Patterns**: Create common patterns that can be easily replicated across different API endpoints.

### Architecture Overview

TBA - Capture the existing design of MCP tool via API setting in a diagram

### Technical Implementation

TBA

### Usage Patterns

#### 1. Internal DAP Usage

TBA

#### 2. External Usage

TBA

##### Listing tools

```bash
curl -X POST https://gitlab.com/api/v4/mcp_server \
  -H "Authorization: Bearer $TOKEN" \
  -d '{
    "jsonrpc": 2.0,
    "method": "tools/list",
    "id": 1
  }'
```

##### Calling tools

```bash
curl -X POST https://gitlab.com/api/v4/mcp_server \
  -H "Authorization: Bearer $TOKEN" \
  -d '{
    "jsonrpc": 2.0,
    "method": "tools/call",
    "id": 1,
    "params": {
      "name":"get_issue",
      "arguments": {
        "id": 1000000,
        "issue_iid": 1
      }
    }
  }'
```

## Alternative Solutions

### Option 1: Tool Consolidation

**Approach**: Merge similar tools into consolidated endpoints (e.g., `fetch_gitlab_resource`)

**Pros**:

- Reduces total number of tools
- Simplifies tool selection for LLMs
- Unified interface for similar operations

**Cons**:

- Loss of granular control
- More complex parameter handling
- Harder to optimize for specific use cases
- **Decision**: Deferred to future iteration to focus on framework stability

### Option 2: GraphQL-Based Tools

**Approach**: Use GraphQL to create more flexible, consolidated tools

**Pros**:

- Flexible data fetching
- Reduced over-fetching
- Single endpoint for multiple resource types

**Cons**:

- Requires significant refactoring
- More complex implementation
- **Decision**: Reserved for future consideration after framework maturation

### Option 3: Sub-agent System

**Approach**: Route tasks to specialized agents with purpose-built toolsets

**Pros**:

- Clear separation of concerns
- Optimized toolsets per domain
- Reduced tool selection complexity

**Cons**:

- Additional system complexity
- Routing overhead
- **Decision**: May be implemented as a higher-level pattern using granular tools

## Implementation Plan

### Phase 1: Framework Foundation - Current Priority

**Focus**: Establish declarative framework and standardization.

- Extend existing declarative framework based on Igor's work ([MR](https://gitlab.com/gitlab-org/gitlab/-/merge_requests/201838)).
- Migrate 5-10 high-priority tools using the new framework.
- Collect usage metrics and performance data.

### Phase 2: Tool Migration

**Focus**: Systematic migration and begin addressing proliferation.

- Migrate existing DAP tools using declarative framework.
- Add comprehensive testing and documentation.
- Enhanced observability: API monitoring, tool-specific metrics, usage tracking.

### Phase 3: Tool Consolidation

**Focus**: Begin consolidating similar tools while maintaining functionality.

- Identify tool clusters for consolidation using usage data.
- Implement consolidated tools (e.g., get_issue/get_merge_request/get_epic → get_resource).
- Create hybrid tools that maintain granular APIs but share implementation.
- Begin deprecating redundant tools based on usage analysis.

### Phase 4: Intelligent Routing & Optimization

**Focus**: Advanced tool selection and performance optimization

- Implement context-aware tool selection algorithms.
- Add tool pre-filtering based on user intent analysis.
- Reduce effective tool count per request.

## Risks and Mitigations

TBA
