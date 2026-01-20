---
title: "Duo Chat"
status: draft
creation-date: "2025-01-19"
authors: ["@tbulva"]
coach: ["@dmishunov"]
approvers: []
owning-stage: "ai"
participating-stages: ["duo-chat"]
toc_hide: true
---

{{< engineering/design-document-header >}}

## Summary

This document describes the architecture of Duo Chat (agentic mode), the core conversational AI interface within the AI Panel. It covers data flow patterns, state management, real-time streaming, and the relationship between chat states and views.

---

## Current State Analysis

### Problems Identified

Based on codebase exploration, the current Duo Chat implementation uses **multiple inconsistent data flow mechanisms**:

| Mechanism | Where Used | Problems |
|-----------|------------|----------|
| **Props** | Component-to-component data passing | Prop drilling through deep component trees |
| **Custom events (`$emit`)** | Child-to-parent communication | Event chains hard to trace, no type safety |
| **Vuex store** | Legacy message state in `tanuki_bot/store` | Duplicates Apollo cache, should be deprecated |
| **Vue.observable** | `duoChatGlobalState` in super_sidebar | Global mutable state, hard to track changes |
| **Apollo cache** | GraphQL query results | Partially used, not leveraged as single source of truth |

**Key pain points:**
1. No defined or recommended pattern for data flow
2. State scattered across multiple sources
3. Difficult to debug and trace data changes
4. Vuex store duplicates data already in Apollo cache

### Critical Issue: Streaming Coupled to Component Lifecycle

**The Problem:**
The WebSocket connection for streaming responses is created and managed inside `duo_agentic_chat.vue`. This means:

```
Component mounts → WebSocket created → Streaming starts
                                              ↓
Component unmounts → closeSocket() called → Stream severed → Response lost
```

**When does unmount happen?**
- User navigates to a different GitLab page
- User resizes the window in a way that triggers Vue re-render
- User switches between tabs in the AI Panel (in some cases)
- Any action that causes the chat component to be destroyed

**Current code pattern (from tests):**
```javascript
// WebSocket is created per-message send
createWebSocket('/api/v4/ai/duo_workflows/ws', { onmessage: handleMessage })

// Socket is closed when component destroys
beforeDestroy() {
  closeSocket(this.socketManager);
}
```

**Impact:**
- Incomplete AI responses
- Poor user experience
- Lost context and data
- No way to resume or recover

---

## Topics to Define in Blueprint

### 1. Chat Events Architecture

**Questions to answer:**
- What events exist in the chat?
- How should events be categorized?
- What's the contract between chat components and the AI Panel?

**Current event categories (need validation):**

```
Panel-level events (bubble up to AI Panel):
├── close-panel
├── go-back
├── switch-to-active-tab
└── change-title

Chat-specific events (internal to chat):
├── Message lifecycle
│   ├── send-message
│   ├── message-received
│   └── message-error
├── Thread management
│   ├── new-chat
│   ├── select-thread
│   └── delete-thread
├── Streaming
│   ├── stream-start
│   ├── stream-chunk
│   └── stream-end
└── Agent/workflow events
    ├── workflow-start
    ├── workflow-step
    └── workflow-complete
```

**Questions for brainstorm:**
- [ ] Is this categorization accurate?
- [ ] What events are missing?
- [ ] Should we define an event contract/interface?

---

### 2. Chat States and Views

**Clarified Chat State Terminology:**

| State | Description | Characteristics |
|-------|-------------|-----------------|
| **New** | Empty chat | No messages, fresh thread, input focused |
| **Current** | Selected/active thread | Has messages, currently viewing, may be streaming |
| **Old** | Non-selected thread | Exists in history, not currently active |

**Current views from constants.js:**

```javascript
export const DUO_CHAT_VIEWS = {
  CHAT: 'chat',  // Viewing a thread (new, current, or old)
  LIST: 'list',  // Thread history list view
};
```

**State dimensions to consider:**

```
Thread Selection State:
├── NEW - No thread selected, empty chat ready for first message
├── CURRENT - Active thread being viewed/interacted with
└── OLD - Thread exists but not currently selected

Thread Lifecycle State:
├── EMPTY - No messages yet
├── ACTIVE - Has messages, possibly streaming
├── STREAMING - Currently receiving response
├── COMPLETE - Response finished
└── ERROR - Something went wrong

UI State:
├── isExpanded - Panel expanded/collapsed
├── isMaximized - Panel maximized
├── focusChatInput - Should focus input
└── chatMode - CLASSIC | AGENTIC

Thread Persistence:
├── Persisted threads - Saved in history
├── Deleted threads - Removed from history (not recoverable)
```

**State transitions:**

```
[Panel Opens]
    → NEW (empty chat)

[User sends first message]
    → CURRENT + STREAMING

[Response completes]
    → CURRENT + COMPLETE

[User clicks "New Chat"]
    → Previous becomes OLD
    → NEW (empty chat)

[User selects from history]
    → Selected becomes CURRENT
    → Previous becomes OLD

[User deletes thread]
    → Thread removed permanently
    → If was CURRENT → NEW
```

**Questions resolved:**
- ✅ "Current" = selected/active thread
- ✅ "Old" = any non-selected thread in history
- ✅ "New" = empty chat state
- ✅ Deleted chats are permanently removed (not recoverable)

---

### 3. Data Flow Proposal

**Recommended approach (aligned with AI Panel blueprint):**

```
┌─────────────────────────────────────────────────────────────┐
│                     Apollo Cache                             │
│         (Single Source of Truth for all data)               │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  Server Data:           Client-only State:                  │
│  ├── Messages           ├── chatState @client               │
│  ├── Threads            ├── uiState @client                 │
│  ├── Workflows          └── pendingMessages @client         │
│  └── Agents                                                 │
│                                                              │
└─────────────────────────────────────────────────────────────┘
         ▲                           │
         │                           ▼
┌────────┴─────────┐       ┌────────────────────┐
│  GraphQL Queries │       │  Cache Updates     │
│  & Mutations     │       │  (writeQuery)      │
└──────────────────┘       └────────────────────┘
         ▲                           │
         │                           ▼
┌─────────────────────────────────────────────────────────────┐
│                    Vue Components                            │
│                                                              │
│  Read: apollo: { messages: { query: ... } }                 │
│  Write: this.$apollo.provider.defaultClient.cache.writeQuery│
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

**Migration path from current state:**

1. **Phase 1**: Stop adding to Vuex, use Apollo for new features
2. **Phase 2**: Migrate message state from Vuex to Apollo
3. **Phase 3**: Migrate `duoChatGlobalState` observable to Apollo `@client`
4. **Phase 4**: Remove Vuex store entirely

**Questions for brainstorm:**
- [ ] Is this migration path realistic?
- [ ] What's blocking Apollo adoption today?
- [ ] How do we handle pending/optimistic messages?

---

### 4. Streaming Architecture - Decoupling from Component Lifecycle

**Current Problem (restated):**
The WebSocket/subscription is created inside `duo_agentic_chat.vue` component. When the component unmounts (navigation, resize, etc.), the stream is severed and the response is lost.

**Root Cause:**
```
┌─────────────────────────────────────────┐
│        duo_agentic_chat.vue             │
│  ┌─────────────────────────────────┐    │
│  │  WebSocket Connection           │    │  ← Lifecycle tied to component
│  │  - Created on message send      │    │
│  │  - Destroyed on beforeDestroy   │    │
│  └─────────────────────────────────┘    │
└─────────────────────────────────────────┘
```

**Proposed Solution: Stream Manager Service**

Move WebSocket management to a service layer that lives outside the component lifecycle:

```
┌─────────────────────────────────────────────────────────────┐
│                    Stream Manager Service                    │
│         (Singleton, lives at app initialization)            │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  Responsibilities:                                           │
│  ├── Manage WebSocket connections                           │
│  ├── Buffer incoming messages                               │
│  ├── Write to Apollo cache (regardless of UI state)         │
│  └── Handle reconnection/recovery                           │
│                                                              │
└─────────────────────────────────────────────────────────────┘
         ▲                           │
         │ Start/Stop                │ Cache updates
         │ streaming                 ▼
┌────────┴─────────┐       ┌────────────────────┐
│  Vue Components  │       │   Apollo Cache     │
│  (can mount/     │◄──────│   (persists data)  │
│   unmount freely)│       └────────────────────┘
└──────────────────┘
```

**Implementation approach:**

```javascript
// ee/app/assets/javascripts/ai/services/stream_manager.js

class StreamManager {
  constructor(apolloClient) {
    this.apolloClient = apolloClient;
    this.activeStreams = new Map(); // threadId -> WebSocket
  }

  startStream(threadId, workflowId, options) {
    // Create WebSocket independent of component
    const socket = createWebSocket('/api/v4/ai/duo_workflows/ws', {
      onmessage: (event) => this.handleMessage(threadId, event),
      onclose: () => this.handleClose(threadId),
      onerror: (error) => this.handleError(threadId, error),
    });

    this.activeStreams.set(threadId, { socket, workflowId, status: 'streaming' });
  }

  handleMessage(threadId, event) {
    const message = parseMessage(event);

    // Write directly to Apollo cache - UI will react automatically
    this.apolloClient.cache.writeQuery({
      query: getThreadMessagesQuery,
      variables: { threadId },
      data: { /* updated messages */ },
    });
  }

  stopStream(threadId) {
    const stream = this.activeStreams.get(threadId);
    if (stream) {
      closeSocket(stream.socket);
      this.activeStreams.delete(threadId);
    }
  }

  // Called from component - safe because it's just reading cache
  getStreamStatus(threadId) {
    return this.activeStreams.get(threadId)?.status || 'idle';
  }
}

// Initialize once at app level (in init_duo_panel.js)
export const streamManager = new StreamManager(apolloProvider.defaultClient);
```

**Component usage:**

```vue
<!-- duo_agentic_chat.vue -->
<script>
import { streamManager } from '../services/stream_manager';

export default {
  methods: {
    async sendMessage(content) {
      // Start stream via service (not tied to component)
      streamManager.startStream(this.threadId, this.workflowId, {
        content,
        model: this.selectedModel,
      });
    },
  },

  // No need to clean up socket in beforeDestroy!
  // Stream continues even if component unmounts

  // Component just reads from Apollo cache
  apollo: {
    messages: {
      query: getThreadMessagesQuery,
      variables() {
        return { threadId: this.threadId };
      },
    },
  },
};
</script>
```

**Benefits:**
1. Stream continues even when component unmounts
2. Data is always written to Apollo cache (single source of truth)
3. Component can remount and immediately see current state
4. Clear separation of concerns
5. Easier to test (service can be mocked)

**Edge cases to handle:**

| Scenario | Behavior |
|----------|----------|
| User navigates away mid-stream | Stream continues, data saved to cache |
| User returns to chat | Component mounts, reads from cache, sees updated messages |
| User starts new chat while streaming | Previous stream continues in background |
| User explicitly cancels | Call `streamManager.stopStream(threadId)` |
| WebSocket disconnects | Service handles reconnection automatically |
| Multiple streams active | Service manages all, keyed by threadId |

**Migration path:**

1. Create `StreamManager` service class
2. Initialize service in `init_duo_panel.js` alongside Apollo provider
3. Update `duo_agentic_chat.vue` to use service instead of direct WebSocket
4. Remove `beforeDestroy` socket cleanup from component
5. Update tests to mock service instead of WebSocket directly

**Future Enhancement: SharedWorker**

For even greater resilience (surviving page navigation), a SharedWorker could be used:

| Approach | Survives Component Unmount | Survives Page Navigation | Complexity |
|----------|---------------------------|-------------------------|------------|
| **Main-thread Service** (current proposal) | ✅ Yes | ❌ No | Low |
| **SharedWorker** (future) | ✅ Yes | ✅ Yes (same origin) | Medium-High |

**SharedWorker benefits:**
- Single WebSocket connection shared across the tab
- Survives navigation within GitLab (same origin)
- Can continue streaming even during page transitions

**Important:** Each tab is its own entity. SharedWorker manages streams for its tab only - no cross-tab streaming.

**Decision:** Start with main-thread StreamManager service. SharedWorker is documented as a future enhancement, not a fallback. We build one way to communicate.

---

### 5. External Triggers

**Definition:**
External triggers are mechanisms that allow other parts of GitLab to interact with Duo Chat from outside the chat component itself. This is different from slash commands (which were only for classic chat).

**Example: Troubleshoot Button**
```
┌─────────────────────────────────────────────────────────────┐
│  Pipeline Page                                               │
│  ┌─────────────────────────────────────────────────────────┐ │
│  │  Job failed: test_unit                                  │ │
│  │  [Troubleshoot with Duo] ← External trigger button      │ │
│  └─────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│  Duo Chat Opens                                              │
│  - Reads agent selection from cookies/localStorage          │
│  - Reads model selection from cookies/localStorage          │
│  - Pre-populates context (job info, error logs)             │
│  - Automatically sends troubleshooting request              │
└─────────────────────────────────────────────────────────────┘
```

**Architectural implications:**

Because external triggers need to read chat configuration *before* the chat component mounts, certain state **must** be persisted in cookies/localStorage:

| State | Storage Location | Reason |
|-------|-----------------|--------|
| Agent selection | localStorage/cookies | External triggers need to read it |
| Model selection | localStorage/cookies | External triggers need to read it |
| Chat mode (classic/agentic) | localStorage/cookies | Determines which chat to open |
| Message history | Apollo cache | Only needed when chat is open |
| Streaming state | Apollo cache | Only needed when chat is open |

**Current implementation:**
- `duoChatGlobalState.commands` array is used to queue commands
- External code pushes to this array, chat component watches and processes

**Target architecture:**
```javascript
// External trigger (e.g., troubleshoot button)
import { triggerDuoChat } from 'ee/ai/external_triggers';

triggerDuoChat({
  action: 'troubleshoot',
  context: {
    jobId: '12345',
    errorLog: '...',
  },
  // Agent and model are read from localStorage automatically
});
```

---

### 6. Agent and Model Selection

**Current State:**

| Selection | UI Location | State Storage | Problem |
|-----------|-------------|---------------|---------|
| Agent | Navigation rail | Vuex | Coupled to `new_chat_button.vue`, not reusable |
| Model | Input box area | localStorage | Separate from agent selection |

**Agent Selection Issues:**
- Code lives in `ee/app/assets/javascripts/ai/components/new_chat_button.vue`
- Tightly coupled to the button component
- Cannot reuse selector elsewhere
- State in Vuex (which we want to migrate away from)

**Persistence Behavior:**
Both agent and model selection are **sticky** - they persist until the user explicitly changes them. This is not per-thread or per-session.

**Why localStorage/cookies required:**
External triggers (like troubleshoot button) need to read these values *before* the chat component mounts. Apollo cache isn't available at that point.

**Target Architecture:**

```
┌─────────────────────────────────────────────────────────────┐
│                    Selection State                           │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  localStorage (for external triggers):                      │
│  ├── selectedAgentId                                        │
│  └── selectedModelId                                        │
│                                                              │
│  Apollo Cache (for reactive UI):                            │
│  ├── chatSettings @client                                   │
│  │   ├── agentId (synced from localStorage)                │
│  │   └── modelId (synced from localStorage)                │
│  └── availableAgents (from server)                         │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

**Agent Selector Component:**
Should be extracted from `new_chat_button.vue` into a standalone, reusable component:

```
ee/app/assets/javascripts/ai/components/
├── agent_selector.vue          # Standalone, reusable
├── model_selector.vue          # Standalone, reusable
└── new_chat_button.vue         # Uses agent_selector internally
```

---

### 7. Thread Management

**Thread lifecycle with StreamManager:**

```
[New Chat] → [First Message Sent] → [Active Thread] → [Closed/Historical]
                     │
                     ├── [Streaming Response]
                     │
                     └── [User Navigates Away] → Stream continues via StreamManager
                                                       │
                                                       ▼
                                               [User Returns] → See completed/ongoing response
```

**Thread identification:**
- **New thread**: `activeThread === null && messages.length === 0`
- **Current thread**: `activeThread !== null` (the selected one)
- **Old threads**: All threads in history that are not `activeThread`

---

### 8. Component Architecture

**Current key components:**

```
ee/app/assets/javascripts/ai/
├── duo_agentic_chat/
│   ├── components/
│   │   ├── duo_agentic_chat.vue    # Main agentic chat container
│   │   └── app.vue                  # Layout app
│   ├── utils/
│   │   ├── apollo_utils.js          # Apollo helpers
│   │   ├── thread_utils.js          # Thread management
│   │   ├── workflow_socket_utils.js # WebSocket handling
│   │   ├── messages_utils.js        # Message processing
│   │   └── chat_thread_snapshot.js  # State snapshots
│   └── routes.js                    # Vue Router routes
├── tanuki_bot/
│   ├── components/
│   │   ├── duo_chat.vue             # Classic chat
│   │   └── tanuki_bot_subscriptions.vue  # GraphQL subscriptions
│   └── store/                       # Legacy Vuex (to be removed)
│       ├── actions.js
│       └── mutations.js
└── components/
    └── ai_panel/                    # AI Panel infrastructure
```

---

### 9. UI/UX Engineering Considerations

#### 9.1 Chat Input Component

**Current State:**
- Uses `gl-form-textarea` from duo-ui
- Fixed height (~3 lines)
- Difficult to use with larger prompts
- Handles multiline but doesn't resize

**Current implementation:**
```vue
<gl-form-textarea
  v-model="prompt"
  :character-count-limit="maxPromptLength"
  :textarea-classes="['!gl-h-full', ...]"
  @keydown.enter.exact.native.prevent
  @keyup.native="onInputKeyup"
>
```

**Target Features:**

| Feature | Priority | Description |
|---------|----------|-------------|
| Expand/Collapse toggle | P1 | Simple button to enlarge input, click again to shrink |
| Auto-resize | P2 | Grow with content automatically |
| User-draggable handle | P3 | Manual resize via drag |
| Max height with scroll | P2 | Cap height, enable scrolling |
| Keyboard shortcuts | P1 | Shift+Enter for newline, Enter to send |

**Proposed UX Flow:**
```
Default state: ~3 lines
    │
    ▼ [Click expand button]
Expanded state: ~10 lines or half panel height
    │
    ▼ [Click collapse button]
Back to default
```

**File attachments:** Not currently supported. On roadmap for future.

#### 9.2 Navigation Rail Integration

Building on the AI Panel blueprint, the navigation rail contains both navigation items and configuration controls:

```
┌─────────────────────────────────────────────────────────────┐
│  Navigation Rail          │   Chat Content                  │
│  ┌─────────────────────┐  │                                 │
│  │ [+] New Chat        │  │                                 │
│  │ [◉] Current Chat    │  │                                 │
│  │ [☰] History         │  │                                 │
│  ├─────────────────────┤  │                                 │
│  │ Agent: [Selector ▼] │  │   Messages...                   │
│  │                     │  │                                 │
│  │ [Future items...]   │  │                                 │
│  │ - Voice input?      │  │                                 │
│  │ - Context picker?   │  │                                 │
│  │ - Settings?         │  │                                 │
│  └─────────────────────┘  │                                 │
│                           ├─────────────────────────────────┤
│                           │  Input Box                      │
│                           │  ┌───────────────────────────┐  │
│                           │  │ Model: [Selector ▼]       │  │
│                           │  │ [Expand] [Send]           │  │
│                           │  └───────────────────────────┘  │
└───────────────────────────┴─────────────────────────────────┘
```

**Key architectural points:**
- Agent selector is in the navigation rail (affects all threads)
- Model selector is in the input box area (more contextual to the conversation)
- Expect more interactive elements to be added to the rail over time
- Clear separation: navigation (tabs) vs configuration (dropdowns/settings)

#### 9.3 duo-ui → shadcn Web Components Transition

**Current State:**
- All chat components are in the `duo-ui` npm library
- Imported as one monolithic component: `duo-agentic-chat`
- Monolith has no granular access to sub-components
- Can import sub-components separately, but chat as a whole is one unit

**Problem:**
The duo-ui npm library is slowing down development:
- Changes require library updates and npm publish cycle
- No ability to modify components in-place
- Tight coupling between all chat sub-components

**Solution: shadcn-based components**

shadcn provides a different pattern:
- Components are copied into your codebase (not installed as dependency)
- Modifiable inside the monolith
- Still reusable as a library pattern
- Mounted using web components for interoperability

**Transition approach:**

```
Current:
┌─────────────────────────────────────────┐
│  duo-ui (npm)                           │
│  └── duo-agentic-chat (monolithic)      │
│      ├── message-list                   │
│      ├── message-bubble                 │
│      ├── input-box                      │
│      └── ...                            │
└─────────────────────────────────────────┘

Target:
┌─────────────────────────────────────────┐
│  GitLab Monolith                        │
│  └── ee/app/assets/javascripts/ai/      │
│      └── components/chat/               │
│          ├── message_list.vue           │  ← shadcn-based, modifiable
│          ├── message_bubble.vue         │
│          ├── chat_input.vue             │
│          └── ...                        │
│                                         │
│  Mounted as web components:             │
│  <duo-chat-message-list />              │
│  <duo-chat-input />                     │
└─────────────────────────────────────────┘
```

**Benefits:**
- Direct control over components
- Faster iteration
- No npm publish cycle
- Still maintains component library patterns
- Web components allow use in different contexts

---

## Summary of Decisions Made

| Topic | Decision |
|-------|----------|
| Chat state terminology | **New** (empty), **Current** (selected), **Old** (non-selected) |
| Deleted chats | Permanently removed, not recoverable |
| Data flow standard | Apollo cache as single source of truth |
| Streaming architecture | Main-thread StreamManager service (SharedWorker as future enhancement) |
| Agent/Model persistence | localStorage/cookies (required for external triggers) |
| External triggers | Separate from slash commands, work with agentic chat |
| Input box | Expand/collapse toggle first, then auto-resize |
| duo-ui transition | Move to shadcn-based components mounted as web components |

---

## Open Questions for Discussion

### Resolved ✅

1. ~~**Chat state naming**: What should we call the different chat states?~~
   - **Decision**: New (empty), Current (selected/active), Old (non-selected in history)

2. ~~**History vs deleted chats**: Are these different concerns?~~
   - **Decision**: Yes - Old chats are in history, Deleted chats are permanently removed

3. ~~**Streaming during navigation**: What happens to streams?~~
   - **Decision**: StreamManager service continues streaming, SharedWorker is future enhancement

4. ~~**Data flow priority**: Apollo cache confirmed as SSOT~~

5. ~~**Agent/Model state persistence**: Where should selection state live?~~
   - **Decision**: localStorage/cookies for external trigger access, synced to Apollo cache for reactive UI

6. ~~**External triggers vs slash commands**: Are they the same?~~
   - **Decision**: No - External triggers are for agentic chat, slash commands were classic-only

7. ~~**Input box resize**: How should it work?~~
   - **Decision**: Start with expand/collapse toggle, then auto-resize, draggable handle, max height

8. ~~**duo-ui transition**: What's the target?~~
   - **Decision**: shadcn-based components in monolith, mounted as web components

### Still Open 🔶

1. **Event standardization**: Should we define a formal event contract/interface?
   - Panel-level events vs chat-specific events
   - Event naming conventions
   - TypeScript interfaces for event payloads?

2. **Classic vs Agentic consolidation**: Long-term vision?
   - Will classic chat be deprecated?
   - Should they share a StreamManager?
   - Shared component library?

3. **Error handling in StreamManager**: How should errors be handled?
   - Retry logic for WebSocket disconnects?
   - User notification patterns?
   - Partial response preservation?

4. **Agent selector extraction**: Implementation details?
   - When to extract from `new_chat_button.vue`?
   - What props/events interface?

5. **shadcn migration timeline**: When and how?
   - Which components first?
   - How to handle parallel existence?

---

## Next Steps

### Immediate (This document)
- [ ] Review and finalize open questions
- [ ] Identify any missing architectural concerns
- [ ] Review with team for feedback

### Blueprint Document Structure (Draft)
Once brainstorming is complete, the formal blueprint should include:

1. **Summary** - What is Duo Chat, why does it exist
2. **Terminology** - New/Current/Old states, views, modes
3. **Motivation** - Problems being solved, user impact
4. **Goals** - What we're trying to achieve

5. **Architecture**
   - Component hierarchy
   - State management (Apollo cache + localStorage for external triggers)
   - Event system
   - StreamManager service (with SharedWorker future path)

6. **Data Flow**
   - Apollo cache as SSOT
   - Props passthrough pattern
   - localStorage for external trigger access

7. **External Triggers**
   - How external code interacts with chat
   - Required state in localStorage
   - Trigger interface

8. **Agent and Model Selection**
   - UI locations (rail vs input box)
   - State persistence strategy
   - Component extraction plan

9. **Streaming Architecture**
   - StreamManager service design
   - WebSocket lifecycle decoupled from components
   - SharedWorker as future enhancement
   - Error handling and recovery

10. **UI/UX Engineering**
    - Input box resize behavior
    - Navigation rail integration
    - Future interactive elements

11. **duo-ui → shadcn Transition**
    - Why the change
    - Web component mounting strategy
    - Component-by-component approach

### Related Documents
- [AI Panel Blueprint](link-to-ai-panel-blueprint) - Parent architecture
- This document focuses on Duo Chat specifically within the panel context

---

## References

- [AI Panel Blueprint](link-to-ai-panel-blueprint)
- [Issue: TBD - Link to related issues]
- [Codebase: ee/app/assets/javascripts/ai/duo_agentic_chat](https://gitlab.com/gitlab-org/gitlab/-/tree/master/ee/app/assets/javascripts/ai/duo_agentic_chat)
