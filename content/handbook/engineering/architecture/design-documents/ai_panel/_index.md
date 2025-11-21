---
title: "Ai Sidepanel
status: ongoing
creation-date: "2025-11-21"
authors: [ "@fredericcaplette"]
coach: []
approvers: [ ]
owning-stage: ""
participating-stages: []
toc_hide: true
---

{{< engineering/design-document-header >}}

## Summary

The AI panel is a side panel component that provides a unified interface for various AI-powered features in GitLab. It serves as a container that dynamically loads different sub-applications while maintaining a consistent navigation and layout structure.

## Terminology

### AI panel

The main container component (`ai_panel.vue`) that manages the overall panel state, navigation, and content rendering.

### Navigation rail

The vertical navigation component (`navigation_rail.vue`) that provides tab-based navigation for the AI panel. It renders icon buttons for different AI features (chat, history, sessions, suggestions) and handles tab switching, keyboard shortcuts, and disabled states. The navigation rail adapts its layout responsively (vertical on desktop, horizontal on mobile) and communicates with the AI panel through events to maintain loose coupling.

## Motivation

As GitLab's AI capabilities expand, we need a flexible architecture that can accommodate multiple AI features (chat, agents, history, sessions) without tightly coupling the panel infrastructure to specific implementations and allow quick iterations and turn around.

We must also increase the team confidence to iterate fast by creating clear separation between apps to avoid one team's work unintentionally breaking someone else's work.

## Goals

- Provide a reusable panel container that remains agnostic about its sub-applications
- Enable dynamic content switching based on user navigation
- Maintain consistent panel behavior (open/close, maximize, navigation) across all AI features
- Support both classic and agentic chat modes without duplicating panel logic

## High-level architecture problems to solve

### Configuration Injection Pattern

The AI panel uses Vue's `provide/inject` mechanism to configure chat components at initialization time (`init_duo_panel.js`). The `chatConfiguration` object is created during mount and injected into the component tree, containing:

- Component references for both agentic and classic chat modes
- Titles for each mode
- Default props shared across all chat instances

This pattern enables the panel to remain agnostic about chat implementations while allowing the initialization layer to determine which components are available based on feature flags and user permissions.

### Vue Router Integration

The panel integrates with Vue Router to enable deep linking and navigation within AI features. The router is created at initialization (`createRouter`) and shared across the panel and its sub-applications, particularly for the agent sessions feature. This allows:

- Direct URL access to specific panel states (e.g., `/agent-sessions/`)
- Browser back/forward navigation within the panel
- Route-based component rendering without coupling the panel to specific routes

The `currentTabComponent.initialRoute` property acts as a bridge between tab-based navigation and router-based navigation, enabling the panel to delegate routing concerns to sub-applications.

### Component Agnosticism

The `ai_panel.vue` component is intentionally designed to be agnostic about the specific sub-applications it renders. This is achieved through:

**Dynamic component loading**: The panel uses a configuration-based approach where chat components are injected via `chatConfiguration` rather than being hardcoded. This allows different implementations (classic vs agentic) to be swapped without modifying the panel itself.

**Tab-based content mapping**: The `currentTabComponent` computed property maps tab identifiers to their respective components and props, acting as a routing layer that keeps the panel decoupled from specific feature implementations.

**Props passthrough pattern**: The panel accepts generic props (`userId`, `projectId`, `namespaceId`, etc.) and passes them down to child components via spread operators, ensuring it doesn't need to know about specific sub-app requirements.

**Event-driven communication**: The panel communicates with sub-applications through events (`close-panel`, `go-back`, `switch-to-active-tab`) that have been named as generic action as opposed to having events that are exclusively used for a single app (`close-chat`, `switch-to-chat-history`, etc). It is essential to keep the ai_panel layer only a UI element without business logic.

This architecture enables teams to develop and iterate on individual AI features independently while the panel provides consistent infrastructure for navigation, state management, and layout.

### Global state management

The Ai panel does not have a global state shared across all app. Given that each app is already using Graphql and Apollo, the only state management system allowed is `vue-apollo`. VueX, Pinia or Observables should be avoided.

#### Global state management proposal

The AI panel should leverage Apollo Client's cache as the single source of truth for shared state across all sub-applications. This approach maintains consistency with our existing GraphQL infrastructure while avoiding additional state management libraries.

**Shared Apollo Provider**

The `apolloProvider` is created once during initialization in `init_duo_panel.js` and injected into the Vue instance. This ensures all sub-applications (chat, agents, sessions) share the same Apollo Client instance and cache, enabling:

- Automatic cache updates propagating across all active sub-applications
- Consistent data fetching and caching behavior
- Reduced network requests through shared cache hits

**Client-only fields with local resolvers**

For UI state that needs to be shared across sub-applications (e.g., active agent selection, panel preferences, temporary flags), we can use Apollo's `@client` directive with local resolvers.

First, configure the Apollo Client with type definitions and resolvers in `init_duo_panel.js`:

```javascript
import { gql } from '@apollo/client/core';

const typeDefs = gql`
  extend type Query {
    aiPanelState: AiPanelState!
  }

  type AiPanelState {
    selectedAgent: Agent
    userPreferences: PanelPreferences
  }
`;

const resolvers = {
  Query: {
    aiPanelState: () => ({
      __typename: 'AiPanelState',
    }),
  },
};

const apolloProvider = new VueApollo({
  defaultClient: createDefaultClient({
    typeDefs,
    resolvers,
  }),
});

// Initialize cache with default values
apolloProvider.defaultClient.cache.writeQuery({
  query: gql`
    query GetAiPanelState {
      aiPanelState @client {
        selectedAgent
        userPreferences
      }
    }
  `,
  data: {
    aiPanelState: {
      __typename: 'AiPanelState',
      selectedAgent: null,
      userPreferences: null,
    },
  },
});
```

Sub-applications can then read and write this shared state using Vue Apollo's component options:

```vue
<script>
import gql from 'graphql-tag';

export default {
  name: 'AgentSelector',
  apollo: {
    aiPanelState: {
      query: gql`
        query GetAiPanelState {
          aiPanelState @client {
            selectedAgent
          }
        }
      `,
    },
  },
  computed: {
    selectedAgent() {
      return this.aiPanelState?.selectedAgent;
    },
  },
  methods: {
    selectAgent(agent) {
      this.$apollo.provider.defaultClient.cache.writeQuery({
        query: gql`
          query GetAiPanelState {
            aiPanelState @client {
              selectedAgent
            }
          }
        `,
        data: {
          aiPanelState: {
            __typename: 'AiPanelState',
            selectedAgent: agent,
          },
        },
      });
    },
  },
};
</script>

<template>
  <div>
    <p v-if="selectedAgent">Selected: {{ selectedAgent.name }}</p>
    <button @click="selectAgent(newAgent)">Select Agent</button>
  </div>
</template>
```

This pattern provides:

- Type-safe state management through GraphQL schema
- Reactive updates across all components watching the same cache fields
- Familiar GraphQL patterns for developers already using Apollo
- No additional state management dependencies
- Clear separation between server data and client-only UI state

### Permissions

The AI panel architecture separates permission concerns across three layers: Rails backend, panel infrastructure, and individual sub-applications.

**Rails layer (Backend)**

The Rails backend is responsible for:

- Determining whether the AI panel should be rendered at all (via layout/view logic)
- Providing initial configuration through data attributes on the `#duo-chat-panel` element
- Setting the `chatDisabledReason` prop when chat features are disabled at the namespace/project level
- Controlling feature availability through props like `agenticAvailable` and `agenticUnavailableMessage`

The backend passes permission-related data to the frontend through the element's dataset:

```javascript
const {
  chatDisabledReason,
  agenticAvailable,
  agenticUnavailableMessage,
  // ... other config
} = el.dataset;
```

**AI panel layer (Infrastructure)**

The panel infrastructure handles permission enforcement at the UI level:

- The `navigation_rail.vue` component receives `chatDisabledReason` and applies disabled states to navigation buttons
- When `isChatDisabled` is true, the panel prevents tab switching and displays tooltips explaining why features are unavailable
- The panel does not make permission decisions itself; it only enforces states provided by the backend

**Sub-application layer (Feature-specific)**

Individual sub-applications (Duo Chat, Agentic Chat, Sessions) are responsible for:

- Checking their own feature-specific permissions
- Handling graceful degradation when features are partially available
- Displaying appropriate error messages or fallback UI

For example, the `chatConfiguration` in `init_duo_panel.js` determines which chat component to load:

```javascript
const chatConfiguration = {
  agenticComponent: parseBoolean(agenticAvailable)
    ? DuoAgenticChat
    : agenticUnavailableMessage || __('Chat is not available.'),
  classicComponent: DuoChat,
  // ...
};
```

This layered approach ensures:

- Permission logic remains in the backend where it can be properly enforced
- The panel infrastructure stays agnostic and reusable
- Sub-applications can implement feature-specific permission handling
- Clear separation of concerns prevents permission checks from being duplicated across layers

### Context Passing

The AI panel receives page context from the Rails backend and passes it to sub-applications, enabling context-aware AI features. Currently, this context is primarily consumed by Duo Chat for providing relevant assistance based on the user's current page.

**Context data flow**

Context flows from Rails → Panel initialization → AI Panel component → Sub-applications:

1. **Rails backend** sets context data attributes on the `#duo-chat-panel` element:

```ruby
# Example: Rails view rendering the panel element
<div id="duo-chat-panel"
     data-user-id="<%= current_user.id %>"
     data-project-id="<%= @project.id %>"
     data-namespace-id="<%= @project.namespace.id %>"
     data-root-namespace-id="<%= @project.root_namespace.id %>"
     data-resource-id="<%= @resource.id %>"
     data-metadata="<%= @metadata.to_json %>">
</div>
```

1. **Panel initialization** (`init_duo_panel.js`) extracts context from the dataset:

```javascript
const {
  userId,
  projectId,
  namespaceId,
  rootNamespaceId,
  resourceId,
  metadata,
  // ...
} = el.dataset;
```

1. **AI Panel component** receives context as props and passes them to sub-applications via the props passthrough pattern:

```javascript
// In ai_panel.vue currentTabComponent computed property
return {
  component: this.currentChatComponent,
  props: {
    mode: chatMode,
    ...this.chatConfiguration.defaultProps  // Contains context props
  },
};
```

1. **Sub-applications** receive context through props defined in `chatConfiguration.defaultProps`:

```javascript
const chatConfiguration = {
  defaultProps: {
    isEmbedded: true,
    userId,
    projectId,
    namespaceId,
    rootNamespaceId,
    resourceId,
    metadata,
    // ...
  },
};
```

**Dynamic context updates**

Some context values are updated dynamically at runtime. For example, `resourceId` is overridden with the active work item ID when available:

```javascript
render(createElement) {
  const latestActiveWorkItemId = activeWorkItemIds.value[activeWorkItemIds.value.length - 1];
  return createElement(AIPanel, {
    props: {
      resourceId: latestActiveWorkItemId ?? resourceId,
      // ...
    },
  });
}
```

**Context consumption**

Currently, **Duo Chat** is the primary consumer of this context, using it to:

- Provide project-specific suggestions and assistance
- Understand the user's current workspace (project, namespace)
- Access resource-specific information (e.g., current issue, merge request)
- Tailor responses based on metadata about the current page

Other sub-applications (Sessions, History) may not require or use all context props, but they receive them through the passthrough pattern, allowing them to access context if needed in the future without requiring changes to the panel infrastructure.

**Benefits of this approach**

- Context is provided once at initialization and flows naturally through the component tree
- The panel remains agnostic about which context props are meaningful to which sub-applications
- New context properties can be added without modifying the panel component
- Sub-applications can selectively use only the context they need

#### Problems

The current context passing implementation has several significant limitations that impact the AI panel's ability to provide context-aware assistance across GitLab:

**Limited page coverage**

Context passing currently works reliably only on work item pages. The panel and its sub-applications lack context awareness on:

- Repository pages (no context or `resourceId` passed, though `projectId` is available during workflow creation)
- Job pages (often guesses the wrong project)
- Pipeline pages
- Most other GitLab pages beyond work items

This creates an inconsistent user experience where AI features work well in some areas but fail to understand the user's context in others.

**Static context in SPAs**

The current implementation is controller-based, meaning context is set once during page load through Rails data attributes. This creates problems for Single Page Applications (SPAs):

- Context doesn't update as users navigate within an SPA
- The panel remains unaware of route changes and state transitions
- Dynamic content changes (e.g., switching between merge requests in a list view) don't trigger context updates

**Inconsistent implementation patterns**

Different pages use different mechanisms to provide context:

- Some pages use `Gitlab::ApplicationContext.push(ai_resource_id)` in Rails controllers
- Older pages use the HAML `provide` mechanism (predates Project Studio)
- Work items use dynamic `resourceId` updates via `activeWorkItemIds` observable
- No standardized approach exists for new pages

**Missing context for key features**

The lack of comprehensive context prevents several important use cases:

- **Onboarding flows**: Cannot determine if user is on a group page without Duo enabled vs. a project with Duo
- **Suggestions tab**: Cannot provide relevant suggestions based on current page context (currently not implemented)
- **Duo Chat accuracy**: Limited ability to provide accurate responses outside of work item contexts
- **Future AI features**: Any new panel features requiring page context face the same limitations

**Ownership and coordination challenges**

- Each team is responsible for providing context for their pages
- No clear ownership of the overall context strategy
- Project Studio team can assist with implementation but doesn't own the "content" of the AI panel
- This has been a long-standing problem (years) without a coordinated solution

**Proposed solutions**

Two main approaches are being considered (see [issue #573737](https://gitlab.com/gitlab-org/gitlab/-/issues/573737)):

**Option 1: Vue-level data passing** - Each Vue app explicitly passes context to the AI panel via a `setAiPanelContext()` function. This provides explicit control but requires manual work for every page.

**Option 2: AI panel infers context** - The panel automatically gathers context from Rails instance variables (`@group`, `@project`), current URL routing, and `current_user`, with optional manual overrides. This reduces manual work but requires careful implementation to avoid fragile URL parsing.
