---
title: "Duo Workflow ADR 005: Deprecate checkpoint field in favor of duo_messages"
owning-stage: "~devops::ai_powered"
toc_hide: true
---

## Context

When Duo Workflow was initially developed, the GraphQL API exposed raw checkpoint data from LangGraph directly to clients through a `checkpoint` field. This approach was taken as a shortcut to enable rapid iteration and get the feature working quickly. The checkpoint data is an internal LangGraph representation of workflow state stored as nested JSON structures.

Clients (Web UI, IDE extensions, CLI) consumed this raw checkpoint data to:

- Display chat history to users
- Show workflow status and progress
- Render tool calls and their results
- Present error states

The checkpoint field was available on both:

- `duoWorkflowWorkflows` query (for fetching complete workflow history)
- `duoWorkflowEvents` subscription (for streaming real-time updates)

## Problems

### Developer Experience

The raw checkpoint data created significant friction for frontend developers:

- **Complex nested JSON**: The checkpoint structure is deeply nested JSON-within-JSON, making it difficult to parse and navigate
- **Unclear schema**: No clear contract between backend and frontend about what fields exist or their types
- **90% irrelevant data**: Most checkpoint data is internal LangGraph state not needed by the UI
- **Maintenance burden**: Changes to LangGraph internals could break frontend code without warning

As noted in the [original issue](https://gitlab.com/gitlab-org/gitlab/-/work_items/535898#note_2447486353), this made it "very difficult for frontend developers to work with our APIs."

### Performance and Cost

The large payload sizes had measurable impact:

- **Massive data transfer**: A simple workflow like "Create a file called hello.sh that prints hello" transferred **3 MiB** of data via GraphQL subscriptions
- **Large individual checkpoints**: Individual checkpoint updates reached **150 KiB** in size
- **Cumulative effect**: Workflows checkpoint many times, and all checkpoints flow through the same websocket, potentially delaying UI updates
- **Egress costs**: Significant bandwidth costs for GitLab.com serving these large payloads to external clients
- **Database growth**: Raw checkpoint storage contributed to rapid growth of the `p_duo_workflows_checkpoints` table

### Architectural Coupling

Exposing internal implementation details created tight coupling:

- **LangGraph internals leaked**: Clients depended on LangGraph's internal state structure
- **No abstraction layer**: No clean separation between persistence layer and presentation layer
- **Difficult to evolve**: Changes to workflow state management required coordinated frontend updates
- **Multiple consumers**: Web UI, IDE extensions, and CLI all had to implement their own checkpoint parsing logic

## Decision

Introduce a new `duo_messages` GraphQL field that provides a clean, structured API for workflow chat history. The existing `checkpoint` field will be marked as deprecated but remain available in the API for backward compatibility and debugging purposes.

### The duo_messages Field

The `duo_messages` field exposes only the UI-relevant data from checkpoints with a well-defined schema:

```graphql
type DuoMessage {
  content: String
  message_type: DuoMessageTypes
  status: DuoStatus
  tool_info: ToolInfo
  timestamp: String
  correlation_id: String
  role: MessageRole
}
```

This field is available on both:

- `duoWorkflowWorkflows.duoMessages` - for fetching complete workflow history
- `duoWorkflowEvents.duoMessage` - for streaming individual message updates

### Implementation Approach

The implementation follows a phased approach:

1. **Backend**: Extract UI-relevant data from the `ui_chat_log` within checkpoints and expose via `duo_messages` field
2. **Deprecation**: Mark the `checkpoint` field as deprecated in GraphQL schema (but keep it available)
3. **Client migration**: Update Web UI, IDE extensions, and CLI to consume `duo_messages` instead of `checkpoint`
4. **Checkpoint retention**: Keep `checkpoint` field available for backward compatibility and debugging
5. **Future optimization**: Explore differential updates and streaming optimizations

### Data Source

The `duo_messages` field sources its data from the `ui_chat_log` that Duo Workflow Service already maintains separately from its internal LangGraph state. This separation was introduced specifically to provide a UI-ready representation of workflow progress.

## Pros

### Developer Experience

- **Clear schema**: Well-defined types with explicit fields make frontend development straightforward
- **Type safety**: GraphQL types provide compile-time validation and IDE autocomplete
- **Simplified parsing**: No need to navigate nested JSON structures
- **Stable contract**: Changes to LangGraph internals don't affect the API contract

### Performance

- **Reduced payload sizes**: Only UI-relevant data is transmitted, significantly reducing bandwidth
- **Faster updates**: Smaller payloads mean faster transmission and parsing
- **Lower egress costs**: Reduced data transfer saves on bandwidth costs
- **Improved responsiveness**: Less data to process means snappier UI updates

### Architecture

- **Clean separation**: Clear boundary between persistence layer (checkpoints) and presentation layer (duo_messages)
- **Flexibility**: Backend can optimize checkpoint storage without affecting clients
- **Reusability**: Single source of truth for UI data across all clients (Web, IDE, CLI)
- **Future-proof**: Enables future optimizations like differential updates without breaking changes

### Maintainability

- **Single implementation**: Checkpoint parsing logic lives in one place (backend) instead of duplicated across clients
- **Easier debugging**: Structured data makes it easier to trace issues
- **Better testing**: Well-defined schema enables comprehensive API testing

## Cons

### Migration Effort

- **Client updates required**: All clients (Web UI, IDE extensions, CLI) need to migrate from `checkpoint` to `duo_messages`
- **Backward compatibility**: Need to maintain both fields during transition period
- **Testing burden**: Must verify all clients work correctly with new field

### Implementation Complexity

- **Parsing logic**: Backend must parse checkpoint JSON to extract UI-relevant data
- **Schema evolution**: Need to carefully manage schema changes to avoid breaking clients
- **Performance overhead**: Additional processing to transform checkpoints into duo_messages

## Alternatives Considered

### Remove checkpoint field entirely

**Deferred** for future implementation because:

- Would break backward compatibility for any existing integrations
- Removes debugging capability during transition period
- Forces immediate migration for all clients without a graceful transition
- Current approach allows clients to migrate at their own pace while we validate duo_messages meets all needs
- Can be removed once all clients have migrated and we've confirmed no debugging use cases require it

### Client-side checkpoint parsing library

**Rejected** because:

- Doesn't solve payload size or performance issues
- Still couples clients to LangGraph internal structure
- Duplicates parsing logic across multiple languages (JavaScript, TypeScript, etc.)
- Doesn't provide a stable API contract

### Separate streaming API for incremental updates

**Deferred** for future iteration because:

- Can be built on top of duo_messages without breaking changes
- Requires more complex client-side state management
- Current approach provides immediate benefits while keeping this option open
- As noted in the decision, we can "iterate on the schema to create a much nicer to consume API for subscriptions"

## References

- [Original issue: Simplify DAP api to be able to request ui_chat_log](https://gitlab.com/gitlab-org/gitlab/-/work_items/535898)
- [Backend implementation MR](https://gitlab.com/gitlab-org/gitlab/-/merge_requests/214015)
- [Deprecation MR](https://gitlab.com/gitlab-org/gitlab/-/merge_requests/213959)
- [Related: Reduce Duo Workflow Service checkpoint payload sizes](https://gitlab.com/gitlab-org/gitlab/-/work_items/571913)
