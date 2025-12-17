---
title: "GitLab Knowledge Graph Field Enablement Guide"
description: Comprehensive field guide for selling and positioning the GitLab Knowledge Graph, including availability, use cases, competitive positioning, and qualification criteria.
status: ongoing
creation-date: "2025-12-16"
authors: ["@mcorren", "@michaelangeloio"]
coaches: []
dris: ["@mcorren", "@michaelangeloio"]
owning-stage: "~devops::create"
participating-stages: []
---

{{< alert color="primary" >}}
**Now Available:** Public Beta (18.8) • Target GA: Q1 FY2027
{{< /alert >}}

<!-- ## Status
**Current Status:** Public Beta (18.8) | **GA Target:** Q1 FY2027 -->

### Planned Availability

| Quarter | Deployment Type |
|---------|----------------|
| Q1 | SaaS (GitLab.com) |
| Q2 | Self-Managed (requires Kubernetes cluster) & Dedicated |

---

## What is the Knowledge Graph?

The GitLab Knowledge Graph is an indexing engine that transforms your codebase and SDLC data (issues, MRs, pipelines, security findings) into a queryable graph database. AI agents can find definitions, trace dependencies, and understand impact across massive repositories in milliseconds without LSPs, runtime analysis, or complex tooling.

### The Problem We Solve

| Pain Point | How It Shows Up |
|------------|-----------------|
| **AI agents lack structural understanding** | They rely on grep, embeddings, and keyword search, which degrade as codebases scale |
| **Context retrieval is expensive** | Many agentic tool calls, long-running agents, high compute costs |
| **Cross-repo visibility is missing** | Developers can't trace dependencies across hundreds of repos |
| **New developer onboarding takes too long** | New engineers spend weeks understanding decade-old projects |

> **Key insight from customer conversations:**
>
> *"Our biggest issue is the cross-repo piece. I can kinda do this with Claude Code locally. The minute the code isn't local, we have a problem."*

---

## What's Available Today (18.8 Public Beta)

### Agentic Chat with Knowledge Graph

Available in **VS Code**, **JetBrains**, and **Duo CLI** with local code indexing and MCP connection.

**How beta users can use Knowledge Graph today:**

1. Install via [1-line install](https://gitlab-org.gitlab.io/rust/knowledge-graph/getting-started/install/#quick-install) of Knowledge Graph
2. Install a [GitLab editor extension](https://gitlab-org.gitlab.io/rust/knowledge-graph/getting-started/ide-integration/#_top) and/or [Duo CLI](https://www.npmjs.com/package/@gitlab/duo-cli)
3. [Run an index](https://gitlab-org.gitlab.io/rust/knowledge-graph/getting-started/usage/#basic-indexing) on a local codebase
4. Prompt Duo with Knowledge Base: *"I'm a new developer. Using Knowledge Graph, help me understand this repository."*

### Local Code Indexing Features

- **One-line installation:** Runs as lightweight daemon (~10mb)
- **MCP connection:** Works in VS Code, JetBrains (via GitLab extensions) and Duo CLI
- **Fast indexing:** 50,000+ files in under 10 seconds
- **Multi-language support:** Ruby, Python, Java, Kotlin, TypeScript, Go, C/C++, C#, Rust

### MCP Tools for Agents

| Tool | What It Does |
|------|--------------|
| `list_projects` | Get all indexed projects (useful when agent doesn't know the absolute filesystem path) |
| `search_codebase_definitions` | Search for functions, classes, methods, constants by name (exact, partial, case-insensitive) |
| `index_project` | Create or rebuild the index for a project to reflect recent changes |
| `get_references` | Find all call sites for a definition across the entire codebase (ideal for impact analysis and safe refactoring) |
| `read_definitions` | Read full definition bodies for multiple symbols across files (optimized for token efficiency) |
| `get_definition` | Jump directly to a function/method definition from a specific line of code |
| `repo_map` | Generate a compact, token-efficient API map of directories and files with definitions (fits large repos in context window) |

---

## What's Coming: API Service

### Architecture

**For Self-Managed Customers:**
- Kubernetes cluster deployed alongside your GitLab instance
- Indexes all repos in your instance into a unified graph
- Per-branch indexing (main first, then feature branches)

### SDLC Integration

The graph will connect:

- Issues & Epics
- Merge Requests
- CI/CD Pipelines
- Security Findings (vulnerabilities)
- Deployments
- Code & Dependencies

**Example use case:** *"Find all log4j vulnerabilities and exactly where they're used across gitlab-org"* returns security reports plus all usage sites with exact line numbers.

### Security & Access Control

**Three layers of RBAC:**

1. **Namespace filtering:** Top-level namespaces indexed; queries filtered by traversal IDs
2. **Pre-filtering:** Every query filtered against user's group access (GitLab's trie structure)
3. **Redaction:** Response nodes validated against GitLab Rails before returning

**Key security principle:** Users only see what they have access to in GitLab. Full audit trail on all queries.

---

## Qualifying Questions

### Good Fit Indicators

Use these questions to identify prospects who will benefit most from the Knowledge Graph:

- [ ] Large monorepos (10k+ files)?
- [ ] Multiple repos with cross-dependencies?
- [ ] Using GitLab for code + CI/CD + security (bonus: + planning)?
- [ ] Building agentic developer workflows?
- [ ] Concerned about AI context quality at scale?

---

## Competitive Positioning

| Competitor Approach | GitLab Knowledge Graph Advantage |
|---------------------|-----------------------------------|
| **Cursor/IDE LSPs** | Requires local code and runtime analysis. GKG works across repos with no LSP needed |
| **Grep/embeddings** | String matching misses semantic relationships. GKG uses AST parsing |
| **Claude Code local** | Only works with local files. GKG scales to org-wide indexing |
| **Third-party RAG** | Stitched integrations. GKG is native to GitLab data model |

---

## Pricing (Draft)

**⚠️ Pricing model is in active discussion—check with product/finance before quoting.**

| Deployment | Model |
|------------|-------|
| **GitLab.com/Dedicated** | Usage-based (GitLab Credits) |
| **Self-Managed** | Per-seat/month (being finalized) |

**Requirements:**
- GitLab Duo Agent Platform (DAP) license + Ultimate (likely)

---

## Common Objections & Responses

### "We can just use grep/Claude Code"

**Response:** Works for small repos. Degrades at scale. Can't trace cross-repo dependencies or connect to SDLC data.

### "Why not just use an LSP?"

**Response:** LSPs require runtime analysis and local code. GKG runs on CI, works across repos, doesn't need language servers.

### "What about third-party MCP access (Claude Code, other IDEs)?"

**Response:** Decision pending. Current focus is DAP integration. Flag customer interest.

### "We need Jira/ServiceNow integration"

**Response:** On roadmap as read-only context ingestion. Gauge customer demand and flag to product.

### "Security concerns—where does data go?"

**Response:** Self-managed: runs entirely in your infrastructure. No third-party data sharing.

---

## Demo Talking Points

When demonstrating the Knowledge Graph, highlight:

- **Speed:** Index 13k-file repo in 8 seconds, 50k files in 10 seconds
- **Accuracy:** AST-based extraction vs. grep string matching
- **Tool efficiency:** 6 tool calls with GKG vs. 15+ with basic tools (same result)
- **Cross-repo vision:** Show the SDLC graph connecting vulnerabilities → pipelines → code
- **Agent grounding:** "The agent can reason over this data in ways you can't get with just a LSP"

---

## Frequently Asked Questions

### Product & Technical Basics

#### What languages does the Knowledge Graph support?

Ruby, Python, Java, Kotlin, TypeScript/JavaScript

We are learning which languages are top-priority to prioritize next.

#### Why is it only available for local codebases right now?

We built the code indexing engine first (shipped in 18.4 beta). The API service that enables remote/org-wide indexing is actively being built—target is a working version early 2025. The local version lets customers try the core technology today while we build the service layer.

#### When will it work on remote codebases?

Early 2025 is the target for a working API service version. This will allow indexing across all repos in a GitLab instance without needing local checkouts.

#### What's the difference between the local version and the API service?

| Aspect | Local (Available Now) | API Service (Coming) |
|--------|----------------------|----------------------|
| **Deployment** | Runs on your machine | For SM: Kubernetes cluster alongside GitLab instance. All deployments: org-wide |
| **Scope** | Indexes repos you have checked out | Indexes all repos org-wide |
| **Connection** | Connects via MCP to your IDE/CLI agent | Enables cross-repo queries, connects code to SDLC data |

---

### Deployment & Infrastructure

#### What will the deployment model look like for Self-Managed customers?

Customers deploy a lightweight Kubernetes cluster that sits alongside their GitLab instance. This cluster:

- Listens to the GitLab PostgreSQL database via Siphon (change data capture)
- Calls Gitaly to fetch and index code
- Stores the graph in ClickHouse (optimized for fast queries)
- Handles all indexing and query processing

The goal is turnkey deployment via Helm chart.

#### Do customers need to run Kubernetes?

Self-Managed customers will need Kubernetes for the API service (remote/org-wide indexing).

The local beta version just needs the binary installed on a developer's machine.

#### How fast is indexing? Will it slow down our instance?

Indexing is designed to be fast enough that incremental caching isn't needed:

| Repository Size | Indexing Time |
|----------------|---------------|
| 13,000 files | ~8 seconds |
| 50,000 files | ~10 seconds |
| <1,000 files | Tens to hundreds of milliseconds |

**Important:** The indexer runs in the separate Kubernetes cluster, not on your GitLab instance, so it will not degrade performance of your instance.

#### How does branching work?

- **Initially:** main branch only
- **Roadmap:** per-branch indexing where agents can specify which branch to query
- Each branch is stored as a column in the database (not a full copy)

---

### Pricing & Licensing

#### What will the pricing model be?

**Still being finalized**, but the direction is:

| Deployment | Pricing Model |
|------------|--------------|
| **GitLab.com/Dedicated** | Usage-based via GitLab Credits (Graph Compute Units) |
| **Self-Managed** | Likely per-seat/month add-on |

**Requirements:**
- Likely requires GitLab Duo Agent Platform (DAP) license
- Likely requires Ultimate tier

**⚠️ Do not quote pricing until finalized—check with product/finance.**

#### Is there a free trial?

The local beta is available now with beta/experimental features enabled. Admin just turns it on.

For the API service, trial model TBD.

---

### Technical Concepts (For Non-Engineers)

#### What is a "call graph"?

A map of which code calls which other code. If function A calls function B, that's an edge in the graph. GKG builds this automatically by analyzing the code structure.

#### What is AST?

Abstract Syntax Tree: a structured representation of code that understands what's a function, class, variable, etc. Unlike grep (text search), AST knows the difference between a function named "render" and a comment that mentions "render."

#### What is MCP?

Model Context Protocol: a standard way for AI agents to connect to external tools. GKG exposes its capabilities via MCP so any compatible agent can use it.

#### What is Siphon?

GitLab's change data capture system. It watches the PostgreSQL database and streams changes to downstream systems. Think of it as a camera recording every database change.

#### What is Gitaly?

GitLab's service that handles all Git operations (clone, pull, push). The Knowledge Graph indexer calls Gitaly to fetch code for indexing.

#### What is ClickHouse?

A database optimized for fast analytical queries. GKG stores the graph here because it handles the traversal queries well.

#### Why not just use grep?

Grep is text matching. It finds strings but can't:

- Distinguish between a function definition and a function call
- Trace actual dependencies (what code calls what)
- Understand if "User" in file A is the same "User" class imported in file B
- Build a structured API map of a codebase

GKG uses AST parsing to understand code semantically.

#### Why not just use an LSP (Language Server Protocol)?

LSPs are powerful but:

- Require the code to be local
- Need language-specific servers running
- Don't work in CI/CD pipelines
- Can't easily query across multiple repos

GKG builds a static index that works anywhere, on any repo, without runtime dependencies.

---

## Resources

- [Design Document](https://handbook.gitlab.com/handbook/engineering/architecture/design-documents/gitlab_knowledge_graph/)
- [Demo and Vision Assets](https://gitlab.com/gitlab-org/rust/knowledge-graph/-/work_items/263)

## Key Contacts

| Role | Contact |
|------|---------|
| **Engineering Lead/Technical Product Manager** | {{< member-by-name "Michael Angelo Rivera" >}} |
| **GTM Product Manager** | {{< member-by-name "Meg Corren" >}} |
