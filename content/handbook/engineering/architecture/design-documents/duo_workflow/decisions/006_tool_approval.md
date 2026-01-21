---
title: "DAP - Tool Approval Memory"
status: proposed
creation-date: "2026-01-20"
authors: [ "@dbernardi" ]
coach:
approvers: [ ]
owning-stage: "~devops::ai_powered"
participating-stages: []
toc_hide: true
---

{{< engineering/design-document-header >}}

## Summary

Tool Approval Memory enables GitLab Duo agents to remember user approvals across multiple tool invocations within a [session in Agentic Chat](https://docs.gitlab.com/user/duo_agent_platform/sessions/). This reduces approval fatigue while maintaining security through granular approval levels and secure-by-default patterns.

### Goals

1. **Reduce Approval Fatigue**: Approve tools once per session instead of every invocation
2. **Maintain Security**: Secure-by-default with explicit opt-in for safe tools
3. **Architectural Consistency**: Align with existing MCP tool approval patterns
4. **Backwards Compatibility**: Work with any backend version without migrations

## Motivation

### Problem

Users must approve dangerous tools on every invocation, even when repeating the exact same operation within a workflow:

```text
User: "Install dependencies, run tests, then install again if tests fail"
Agent: "I need approval for shell_command npm install" [USER PROMPT]
User: [Approves]
Agent: [Tests fail]
Agent: "I need approval for shell_command npm install" [USER PROMPT AGAIN]
User: [Must approve the same command again]
```

Similarly, safe read-only operations require repeated approval even though they pose no security risk:

```text
Agent: "I need approval to read config.json" [USER PROMPT]
User: [Approves]
Agent: "I need approval to read package.json" [USER PROMPT]
Agent: "I need approval to read README.md" [USER PROMPT]
```

This repetitive approval degrades UX and discourages agent use.

### Current State

- Backend has tool-level approval infrastructure (`preapproved_tools`)
- MCP tools have session-based approval on client
- Native tools lack any approval memory

## Architecture

### Core Design: Client-Side State with Backend Validation

The solution splits responsibilities between client and backend:

```text
┌─────────────────────────────────────────────────────────┐
│                     Client Layer                        │
│                                                         │
│  ┌────────────────────────────────────────────────┐     │
│  │   Approval Store (YAML Persistence)            │     │
│  │   - Stores: Map<Workflow, Map<Tool, Args[]>>   │     │  
│  │   - Checks: isApproved(workflow, tool, args)   │     │
│  │   - Location: .gitlab/duo/tool-approvals/      │     │
│  └────────────────────────────────────────────────┘     │
│                         ↕                               │
│  ┌────────────────────────────────────────────────┐     │
│  │   Agent Execution                              │     │
│  │   1. Check approval (client-side)              │     │
│  │   2. If approved: Execute                      │     │ 
│  │   3. If not: Prompt user                       │     │
│  │   4. Send state to backend (audit)             │     │
│  └────────────────────────────────────────────────┘     │
│                                                         │
└──────────────────────┬──────────────────────────────────┘
                       │
                       │ gRPC: preapproved_tools[]
                       │       tool_name, tool_args_json
                       ↓
┌─────────────────────────────────────────────────────────┐
│                    Backend Layer                        │
│                                                         │
│  ┌────────────────────────────────────────────────┐     │
│  │   Approval Level System (Allowlist)            │     │
│  │   - TOOL_LEVEL: Approve once for all args      │     │
│  │   - CALL_LEVEL: Approve per unique args        │     │ 
│  │   - Default: CALL_LEVEL (secure)               │     │
│  └────────────────────────────────────────────────┘     │
│                         ↕                               │
│  ┌────────────────────────────────────────────────┐     │
│  │   Validation & Audit                           │     │
│  │   - Parse approval arrays                      │     │
│  │   - Validate tool execution                    │     │
│  │   - Log for audit trail                        │     │
│  └────────────────────────────────────────────────┘     │
│                                                         │
└─────────────────────────────────────────────────────────┘
```

### Key Design Decisions

#### 1. Client-Side State Management

**Decision**: Client stores and checks approvals locally; backend receives state for validation/audit.

**Rationale**:

- Matches existing MCP tool pattern (consistency)
- Zero-latency approval checks (no round-trip)
- Works with any backend version (backwards compatible)
- Client has better session lifecycle context

**Trade-offs**:

- State not shared across clients (acceptable for single-user approval model)
- Cannot enforce server-side (acceptable - users approve for their own environment)

#### 2. Tool + Arguments Granularity

**Decision**: Each unique `(tool_name, arguments)` combination requires separate approval.

**Rationale**:

- More secure: `shell_command("npm install")` ≠ `shell_command("rm -rf /")`
- Explicit user consent for each dangerous operation
- Prevents approval privilege escalation

**Trade-offs**:

- More approval prompts than tool-only (security > convenience)
- Complex argument matching logic (mitigated by deep equality)

#### 3. Secure-by-Default (Allowlist Pattern)

**Current Problem**: Blocklist

```python
DANGEROUS_TOOLS = {"run_command", "edit_file"}
# New tools default to SAFE ❌
```

**Solution**: Allowlist with secure default

```python
class Tool:
    approval_level = CALL_LEVEL  # Dangerous by default ✓
    
class ReadOnlyTool(Tool):
    approval_level = TOOL_LEVEL  # Explicitly mark safe ✓
```

**Rationale**:

- New tools fail-secure (dangerous unless proven safe)
- Prevents accidental security vulnerabilities
- Forces developers to consider tool safety
- De facto industry standard in other AI tools (Cursor, Claude Code, etc.)

#### 4. YAML Persistence

**Decision**: Store approvals as human-readable YAML files.

**Format**:

```yaml
workflowId: abc123-def456
approvals:
  - toolName: shell_command
    approvedCalls:
      - args: {command: "npm install"}
        approvedAt: "2026-01-20T12:34:56Z"
      - args: {command: "npm test"}
        approvedAt: "2026-01-20T12:35:10Z"
```

**Rationale**:

- Human-readable and manually editable
- Users can revoke approvals by deleting entries
- Simple to implement and debug
- Future-proof for hierarchical resolution

### Approval Flow

```text
Agent proposes tool
       ↓
Client checks: isApproved(workflow, tool, args)?
       ↓
    ┌──────┴──────┐
   Yes           No
    │             │
    │         Show dialog
    │             │
    │      ┌──────┴──────┐
    │   Approve      Reject
    │      │             │
    │      │          Cancel
    │      ↓
    │   For session?
    │      │
    │   ┌──┴──┐
    │  Yes   No
    │   │     │
    │   │  Execute once
    │   │  (don't store)
    │   │
    │   ↓
    │ Store in YAML
    │ Persist to disk
    │
    └───┴──→ Execute tool
                ↓
         Send to backend:
         - preapproved_tools[]
         - tool_name, tool_args
         - remember_approval flag
```

## Design Details

### Approval Levels

Two approval granularities:

| Level | Behavior | Example |
|-------|----------|---------|
| **TOOL_LEVEL** | Approve tool once, all args allowed | `read_file` - Safe to read any file |
| **CALL_LEVEL** | Approve per unique args | `shell_command` - Each command requires approval |

**Default**: `CALL_LEVEL` (secure by default)

**Safe tools explicitly opt-in**:

- File reading: `read_file`, `grep`, `find_files`
- GitLab queries: `get_merge_request`, `list_issues`
- All search tools: `issue_search`, `blob_search`

### Client-Backend Protocol

**Mixed Array Encoding**: Single field holds both granularities

```javascript
// Client constructs
preapproved_tools: [
  "read_file",              // Tool-level (plain string)
  "grep",                   // Tool-level (plain string)
  '{"name":"shell_command","args":{"command":"npm install"}}'  // Call-level (JSON)
]
```

**Backend parses**:

```python
for item in preapproved_tools:
    try:
        parsed = json.loads(item)
        if has_name_and_args(parsed):
            # Call-level approval
            preapproved_tool_calls.append(parsed)
        else:
            preapproved_tools_list.append(item)
    except JSONDecodeError:
        # Tool-level approval
        preapproved_tools_list.append(item)
```

**Validation**:

```python
def is_approved(tool_name, args, preapproved_tools, preapproved_tool_calls):
    tool = get_tool(tool_name)
    
    if tool.approval_level == CALL_LEVEL:
        # Dangerous - require exact match
        return (tool_name, args) in preapproved_tool_calls
    else:
        # Safe - only check name
        return tool_name in preapproved_tools
```

### Security Model

#### Threat Model

| Threat | Mitigation |
|--------|------------|
| Malicious tool execution | CALL_LEVEL approval required for dangerous tools |
| Privilege escalation | Secure-by-default (new tools are CALL_LEVEL) |
| Approval bypass | Client enforces before execution; backend validates |
| YAML tampering | Single-user model (user can only harm themselves) |
| Forgotten approval_level | Defaults to CALL_LEVEL (fail-secure) |

#### Trust Model

This is a **single-user approval system**: Users approve tools for their own agent to execute in their own environment. Backend enforcement is unnecessary for this trust model - the user trusts their own decisions.

## Implementation

### Core Components

**Backend Components**:

- Approval level system with secure-by-default enumeration
- Mixed array parser for protobuf field (plain strings + JSON)
- Validation logic using tool-specific approval attributes
- Tool annotations marking safe vs dangerous operations

**Client Components**:

- YAML-backed approval store with argument matching
- Approval controller coordinating store and UI
- Agent execution loop integration
- UI components for approval dialogs

**Integration Points**:

- gRPC protocol for approval state transmission
- Deep equality checking for argument matching
- Session lifecycle management
- YAML persistence and loading

### Testing Strategy

**Unit Tests**:

- Approval level defaults to CALL_LEVEL
- Safe tools only check name
- Dangerous tools require exact args
- YAML persistence and loading
- Argument deep equality matching

**Integration Tests**:

- Safe tool: Approve once, works for all args
- Dangerous tool: Each unique args requires approval
- Backwards compatibility with older backends
- Approval check latency <1ms

**Rollout**:

- Internal dogfooding (engineering team)
- Gradual rollout (10% → 100%)
- Feature flag for opt-out: `duo_workflows_tool_approval_memory_enabled`

## Alternative Approaches

### Database-Backed Storage

Store approvals in workflow database table.

**Rejected**: Requires Rails migration, breaks backwards compatibility, adds database round-trip latency.

### Two-Field Protobuf

Separate `preapproved_tools` and `preapproved_tool_calls` fields.

**Rejected**: Mixed array is simpler, uses existing field, no protobuf version bump needed.

### Backend-Only Enforcement

Backend stores and enforces all approvals.

**Rejected**: Slower (round-trip for every check), breaks with version mismatches, unnecessary for single-user model.

## Future Enhancements

### Pattern-Based Approvals

Allow wildcard approvals:

```yaml
patterns:
  - tool: shell_command
    pattern: "npm *"  # Approve all npm commands
```

### Hierarchical Resolution

Check multiple YAML files in priority order:

1. Session-level (`.gitlab/.tool-approvals/<session>.yaml`)
2. Workspace-level (`.gitlab/tool-approvals.yaml`)
3. Project-level (from GitLab API)
4. Group-level (from GitLab API)

### Team Approval Policies

Project administrators set default approval policies for teams.

## Monitoring

**Key Metrics**: It will be an extermely important fast-follow to ensure that user adoption of this feature is tracked. This will help guage the level of engineering effort required for future iterations.

**Rollback Plan**: Feature flag to `false` - falls back to per-call approval without data loss.

## Conclusion

Tool Approval Memory reduces friction in agent workflows while maintaining security through:

1. **Client-side state management** for zero-latency checks and backwards compatibility
2. **Secure-by-default approval levels** preventing accidental vulnerabilities
3. **Granular tool+args approvals** ensuring explicit user consent
4. **Human-readable YAML persistence** enabling manual approval management

This architecture aligns with existing MCP tool patterns, requires no database migrations, and works seamlessly across GitLab versions.
