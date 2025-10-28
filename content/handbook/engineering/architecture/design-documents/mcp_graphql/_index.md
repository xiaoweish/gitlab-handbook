---
title: MCP GraphQL Integration
status: proposed
creation-date: "2025-10-27"
authors: [ "@ngala", "@himkp" ]
coaches: [ "@ntepluhina" ]
dris: [ "@armin.pasalic" ]
owning-stage: "~devops::plan"
participating-stages: []
# Hides this page in the left sidebar. Recommended so we don't pollute it.
toc_hide: true
---

## Summary

This design introduces a reusable pattern for creating Model Context Protocol
(MCP) tools that leverage GitLab's GraphQL API. The solution provides
a two-layer architecture: a reusable `McpToolBase` class that handles GraphQL
execution and error processing, and service wrappers extending `CustomService`
that handle authentication, authorization, and response formatting.
This pattern enables developers to create new GraphQL-powered MCP tools with
minimal boilerplate while maintaining consistent security and error handling
practices.

The implementation supports both single and multiple GraphQL mutations in a
single request, enabling atomic operations and reducing network overhead.
This pattern enables developers to create new GraphQL-powered MCP tools with
minimal boilerplate while maintaining consistent security and error handling
practices.

The implementation allows AI clients (like GitLab Duo Claude, Cursor) to
perform complex operations on GitLab resources through GraphQL mutations and
queries, while reusing existing GraphQL schema definitions and
authorization logic.

## Motivation

### Current State

GitLab's MCP implementation uses a route-based architecture with
`route_setting :mcp` that exposes REST API endpoints as MCP tools.
While effective for REST operations, this approach has limitations for GraphQL
integration:

- No built-in pattern for GraphQL-based MCP tools
- Developers must manually wire GraphQL execution
- Inconsistent error handling between REST and GraphQL tools
- No reusable abstraction for common GraphQL operations
- No support for atomic multi-operation requests

### Goals

1. **Reusability**: Create a base class that eliminates boilerplate for GraphQL-based MCP tools
1. **Consistency**: Maintain uniform error handling, authorization, and response formatting across all GraphQL tools
1. **Developer Experience**: Enable creation of new GraphQL MCP tools in under 50 lines of code
1. **Security**: Leverage existing `CustomService` authorization patterns (`auth_ability`, `auth_target`)
1. **Type Safety**: Use static GraphQL schema definitions to prevent runtime errors
1. **Maintainability**: Keep GraphQL operations separate from business logic for easier testing
1. **Atomicity**: Support multiple mutations in a single request for atomic operations

### Non-Goals

- Replacing the existing route-based MCP architecture
- Creating a GraphQL proxy or query builder
- Implementing automatic schema introspection for tool generation
- Supporting GraphQL subscriptions (real-time updates)
- Creating a generic GraphQL client library

## Proposal

Introduce a **two-layer architecture** for GraphQL-based MCP tools:

**Layer 1: GraphQL Tool Classes** (`Gitlab::Graphql::McpToolBase`)

- Define GraphQL operations (queries/mutations) as static constants
- Support single mutation or multiple mutations in one request
- Transform input parameters to GraphQL input format
- Execute operations against `GitlabSchema`
- Standardize result processing and error handling

**Layer 2: Service Wrappers** (`Mcp::Tools::*Service < CustomService`)

- Implement authentication and authorization using `CustomService` patterns
- Call Layer 1 GraphQL tools
- Format responses for MCP protocol
- Handle service-level errors and logging

### Architecture Diagram

```mermaid
graph TB
    A[AI Client<br/>Claude/Cursor] -->|MCP Request| B[GraphqlCreateIssueService<br/>CustomService]
    B -->|Validates Auth| C{Authorization<br/>Check}
    C -->|Authorized| E[CreateIssueTool<br/>McpToolBase]
    E -->|GraphQL Mutation| F[GitlabSchema.execute]
    F -->|Response| E
    E -->|Structured Result| B
    B -->|MCP Response| A

    style B fill:#e1f5fe
    style E fill:#fff9c4
    style F fill:#f3e5f5
```

### Data Flow

```plain
1. MCP Client Request
   ↓
2. Service.execute(params)
   ├─ Validate current_user exists
   ├─ Call authorize!(params)
   │  └─ Check Ability.allowed?(user, :create_issue, project)
   ├─ Call super (BaseService.execute)
   │  ├─ Validate arguments against input_schema
   │  └─ Call perform(arguments)
   ↓
3. Tool.execute
   ├─ Build GraphQL mutation with static schema
   ├─ Transform params → GraphQL input variables
   ├─ Execute GitlabSchema.execute(mutation, variables)
   └─ Process result (success/errors)
   ↓
4. Format response
   ├─ Success: Response.success(message, payload)
   └─ Error: Response.error(message)
   ↓
5. Return to MCP Client
```

## Design and Implementation Details

### Layer 1: GraphQL Tool Base Class

**File**: `lib/gitlab/graphql/mcp_tool_base.rb`

```ruby
module Gitlab
  module Graphql
    class McpToolBase
      attr_reader :current_user, :params

      def initialize(current_user:, params:)
        @current_user = current_user
        @params = params
      end

      # Subclasses must implement:
      # - graphql_operation: Returns GraphQL query/mutation string
      # - operation_name: Returns String (single) or Array (multiple)
      # - build_input_variables: Transforms params to GraphQL input

      def execute
        result = GitlabSchema.execute(
          graphql_operation,
          variables: build_variables,
          context: { current_user: current_user, is_sessionless_user: true }
        )
        process_result(result)
      end

      private

      def build_variables
        # Single operation: { input: {...} }
        # Multiple operations: { input1: {...}, input2: {...} }
        single_operation? ? { input: build_input_variables } : build_input_variables
      end

      def single_operation?
        operation_name.is_a?(String)
      end

      def process_result(result)
        # Returns: { success: bool, errors: array, data: hash }
        # For single: { success: true, data: { operation_name => {...} } }
        # For multiple: { success: true, data: { op1 => {...}, op2 => {...} } }
      end
    end
  end
end
```

**Key Design Decisions**:

- **Immutable operations**: GraphQL strings defined as constants prevent runtime modification
- **Standardized output**: Always returns `{ success:, errors:, data: }` hash
- **Flexible operation count**: Supports single or multiple operations via operation_name type
- **Context isolation**: Each tool instance is independent (no shared state)
- **Framework agnostic**: Works with any GraphQL operation type

### Layer 2: Service Wrapper Pattern

**File**: `app/services/mcp/tools/graphql_create_issue_service.rb`

```ruby
module Mcp
  module Tools
    class GraphqlCreateIssueService < CustomService
      def description
        'Create a new issue in a GitLab project using GraphQL mutation'
      end

      def input_schema
        {
          type: 'object',
          properties: {
            project_path: { type: 'string', description: 'Full project path or ID' },
            title: { type: 'string', description: 'Issue title' },
            description: { type: 'string', description: 'Issue description' }
          },
          required: ['project_path', 'title']
        }
      end

      def auth_ability
        :create_issue
      end

      def auth_target(params)
        find_project(params[:project_path])
      end

      protected

      override :perform
      def perform(arguments = {})
        result = graphql_tool(arguments).execute

        result[:success] ?
          Response.success(message: "Issue created", payload: format(result[:data])) :
          Response.error(result[:errors].join(', '))
      end

      private

      def graphql_tool(arguments)
        Gitlab::Graphql::Tools::CreateIssueTool.new(
          current_user: current_user,
          params: arguments
        )
      end
    end
  end
end
```

**Key Design Decisions**:

- **Inheritance from CustomService**: Reuses auth patterns
- **Tool definition**: Static metadata for MCP protocol discovery
- **Response formatting**: Separates GraphQL data from MCP response structure

### Single Mutation Tool Example

**File**: `lib/gitlab/graphql/tools/create_issue_tool.rb`

**Use Case**: Create a single issue with basic fields.

```ruby
module Gitlab
  module Graphql
    module Tools
      class CreateIssueTool < McpToolBase
        MUTATION = <<~GRAPHQL
          mutation($input: CreateIssueInput!) {
            createIssue(input: $input) {
              issue {
                id
                iid
                title
                description
                webUrl
                state
              }
              errors
            }
          }
        GRAPHQL

        def graphql_operation
          MUTATION
        end

        def operation_name
          'createIssue'  # String for single operation
        end

        def build_input_variables
          {
            projectPath: params[:project_path],
            title: params[:title],
            description: params[:description],
            confidential: params[:confidential]
          }.compact
        end
      end
    end
  end
end
```

### Multiple Mutations Tool Example

**File**: `lib/gitlab/graphql/tools/create_issue_with_labels_tool.rb`

**Use Case**: Create an issue and assign labels atomically - both operations succeed or both fail.

```ruby
module Gitlab
  module Graphql
    module Tools
      class CreateIssueWithLabelsTool < McpToolBase
        # GraphQL executes mutations sequentially in order
        MUTATION = <<~GRAPHQL
          mutation($issueInput: CreateIssueInput!, $labelsInput: UpdateIssueInput!) {
            createIssue(input: $issueInput) {
              issue {
                id
                iid
                title
                webUrl
              }
              errors
            }
            updateIssue(input: $labelsInput) {
              issue {
                id
                labels {
                  nodes {
                    id
                    title
                    color
                  }
                }
              }
              errors
            }
          }
        GRAPHQL

        def graphql_operation
          MUTATION
        end

        def operation_name
          ['createIssue', 'updateIssue']  # Array for multiple operations
        end

        def build_input_variables
          {
            issueInput: {
              projectPath: params[:project_path],
              title: params[:title],
              description: params[:description]
            }.compact,
            labelsInput: {
              projectPath: params[:project_path],
              iid: params[:issue_iid],
              labelIds: params[:label_ids]
            }.compact
          }
        end
      end
    end
  end
end
```

**Key Points for Multiple Mutations**:

- GraphQL executes mutations **sequentially** in the order defined (guarantees order)
- Each mutation can depend on previous results (though IDs must be known)
- `operation_name` returns an **Array** when multiple operations exist
- All mutations must succeed for the overall operation to succeed
- Use when operations are logically coupled (atomic transaction)
- Failure in any mutation stops execution and rolls back all changes

### When to Use Multiple Mutations

**✅ Use Multiple Mutations When**:

- **Atomic operations**: All must succeed or all must fail (e.g., create issue + assign milestone)
- **Logically coupled**: Operations form a single business transaction
- **Sequential dependency**: Operation 2 needs data from operation 1
- **Performance critical**: Single network round-trip saves latency
- **Examples**: Create issue with labels, update MR and assign reviewers, close issue and add comment

**❌ Use Single Mutations When**:

- **Independent operations**: No relationship between operations
- **Partial success acceptable**: Some operations can fail while others succeed
- **Simple error handling**: Easier to debug and retry individual operations
- **Idempotent retries**: Operations can be safely retried independently
- **Examples**: Just create an issue, update a single field, close one issue

**Important Characteristics**:

- GraphQL mutations execute **sequentially** in the order defined
- Mutations run within the same request context
- Database transaction boundaries depend on individual mutation implementations
- Query complexity increases with each additional mutation
- Maximum recommended: 2-5 mutations per request for maintainability

### Security Model

**Authorization Flow**:

1. `CustomService.execute` validates `current_user` presence
1. `authorize!(params)` calls `auth_target(params)`
1. `Ability.allowed?(current_user, auth_ability, target)` checks permission
1. Raises `Gitlab::Access::AccessDeniedError` if unauthorized
1. GraphQL execution happens only after authorization passes
1. GraphQL mutations and queries enforce authorization through the existing permission system

**GraphQL Context**:

- `current_user`: Set on every GraphQL execution
- `is_sessionless_user: true`: Marks as API/MCP request
- Context is consistent across all mutations in a multi-mutation request

### Error Handling Strategy

**Three Error Levels**:

1. **Service-level errors** (CustomService):
   - Missing `current_user`
   - Authorization failures
   - Project not found
   - Returns: `Response.error(message)`
2. **GraphQL-level errors** (syntax, validation):
   - Invalid GraphQL syntax
   - Type mismatches
   - Returns: `{ success: false, errors: [...] }`
3. **Mutation-level errors** (business logic):
   - Validation failures (e.g., empty title)
   - State conflicts
   - Returns: `{ success: false, errors: mutation.errors }`

**Error Propagation**:

```plain
GitlabSchema.execute → McpToolBase.process_result →
Service.execute → Response.error → MCP Client
```

**Multiple Mutation Error Handling**:

- **Sequential execution**: Mutations execute in order; failure stops subsequent mutations
- **All-or-nothing**: If any mutation fails, the entire operation is marked as failed
- **Error aggregation**: Errors from all mutations are collected and returned together
- **Partial data**: `result[:data]` may contain results from successful mutations before failure
- **Example**: If `createIssue` succeeds but `updateIssue` fails:
  - Overall result: `{ success: false }`
  - Errors include: `["updateIssue: Title can't be blank"]`
  - Data includes: Both `createIssue` and `updateIssue` results
  - Rollback behavior depends on mutation implementation (typically automatic)

### Creating New Tools - Step-by-Step Guide

**Step 1: Define GraphQL Operation**

*For Single Mutation:*

```ruby
# lib/gitlab/graphql/tools/your_tool.rb
module Gitlab::Graphql::Tools
  class YourTool < McpToolBase
    MUTATION = <<~GRAPHQL
      mutation($input: YourInput!) {
        yourMutation(input: $input) {
          result { id, title }
          errors
        }
      }
    GRAPHQL

    def graphql_operation; MUTATION; end
    def operation_name; 'yourMutation'; end  # String
    def build_input_variables
      { projectPath: params[:project_path], title: params[:title] }
    end
  end
end
```

*For Multiple Mutations (Atomic Operation):*

```ruby
# lib/gitlab/graphql/tools/your_multi_tool.rb
module Gitlab::Graphql::Tools
  class YourMultiTool < McpToolBase
    MUTATION = <<~GRAPHQL
      mutation($input1: FirstInput!, $input2: SecondInput!) {
        firstMutation(input: $input1) {
          result { id }
          errors
        }
        secondMutation(input: $input2) {
          result { id }
          errors
        }
      }
    GRAPHQL

    def graphql_operation; MUTATION; end
    def operation_name; ['firstMutation', 'secondMutation']; end  # Array
    def build_input_variables
      {
        input1: { projectPath: params[:project_path], title: params[:title] },
        input2: { id: params[:id], state: 'CLOSED' }
      }
    end
  end
end
```

**Step 2: Create Service Wrapper**

```ruby
# app/services/mcp/tools/your_service.rb
module Mcp::Tools
  class YourService < CustomService
    def description
      'Description of what this tool does (include if atomic for multiple mutations)'
    end

    def input_schema
      {
        type: 'object',
        properties: {
          project_path: { type: 'string', description: '...' },
          title: { type: 'string', description: '...' }
        },
        required: ['project_path', 'title']
      }
    end

    def auth_ability; :your_permission; end
    def auth_target(params); find_project(params[:project_path]); end

    protected

    override :perform
    def perform(arguments = {})
      result = YourTool.new(current_user: current_user, params: arguments).execute

      # For multiple mutations, result[:data] contains all operation results
      # Access via: result[:data]['firstMutation'], result[:data]['secondMutation']

      result[:success] ?
        Response.success(message: "Success", payload: format(result[:data])) :
        Response.error(result[:errors].join(', '))
    rescue StandardError => e
      Gitlab::ErrorTracking.track_exception(e)
      Response.error("Failed: #{e.message}")
    end
  end
end
```

**Step 3: Add Tests**

- Unit tests for GraphQL tool (single or multiple)
- Integration tests for service

## Alternative Solutions

### Alternative 1: Direct GraphQL Execution in Services

**Approach**: Execute GraphQL directly in service classes without abstraction layer.

```ruby
class GraphqlCreateIssueService < CustomService
  def execute(params:)
    result = GitlabSchema.execute(MUTATION, variables: params, context: {...})
    # Handle result inline
  end
end
```

**Pros**:

- Fewer abstraction layers
- All logic in one file

**Cons**:

- **Code duplication**: Error handling repeated in every service
- **No reusability**: GraphQL operations can't be used elsewhere
- **Testing complexity**: Must test GraphQL execution in every service test
- **Inconsistent patterns**: Each developer implements differently

**Decision**: Rejected due to maintainability concerns.

### Alternative 2: GraphQL Proxy Service

**Approach**: Generic service that accepts arbitrary GraphQL queries from MCP clients.

```ruby
class GraphqlProxyService < CustomService
  def execute(params:)
    query = params[:query]
    GitlabSchema.execute(query, variables: params[:variables], context: {...})
  end
end
```

**Pros**:

- Maximum flexibility for clients
- No need to create new tools

**Cons**:

- **Security risk**: Clients could execute unauthorized queries
- **No schema validation**: Can't enforce required fields
- **Authorization complexity**: Can't determine `auth_target` dynamically
- **Performance concerns**: No query complexity limits
- **No discoverability**: MCP clients can't know what operations are available

**Decision**: Rejected due to security and authorization concerns.

### Alternative 3: Auto-Generated Tools from GraphQL Schema

**Approach**: Automatically generate MCP tools by introspecting GraphQL schema.

**Pros**:

- No manual tool creation
- Always in sync with schema

**Cons**:

- **Complex authorization mapping**: Can't automatically determine auth rules
- **Generic descriptions**: Auto-generated docs less useful than hand-written
- **Over-exposure**: Would expose all mutations, not just approved ones
- **Parameter complexity**: Hard to simplify complex nested inputs
- **Maintenance burden**: Schema changes break all tools simultaneously

**Decision**: Rejected. Manual tool creation provides better control and documentation.

## Performance Considerations

**Query Complexity**: GraphQL tools inherit GitLab's query complexity limits (200 by default).

**Caching**: Use `strong_memoize` for tool instances; GraphQL resolver-level caching applies automatically.

**Batch Loading**: GraphQL's built-in batch loading prevents N+1 queries for nested fields.

**Monitoring**: All GraphQL executions logged via existing `GraphqlLogger`.

## Success Metrics

- **Adoption**: Number of GraphQL-based MCP tools created
- **Developer velocity**: Time to create new tool
- **Code reuse**: Lines of code saved vs. alternative approaches
- **Performance**: P95 latency for GraphQL tool execution

## Future Enhancements

- **Tool composition**: Chain multiple tools in workflows
- **GraphQL subscriptions**: Real-time updates via MCP
