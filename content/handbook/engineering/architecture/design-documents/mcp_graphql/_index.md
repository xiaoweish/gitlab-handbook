---
title: MCP GraphQL Integration
status: ongoing
creation-date: "2025-10-27"
authors: [ "@ngala" ]
coaches: [ "@ntepluhina", "@igor.drozdov" ]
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
execution and error processing, and service wrappers extending `GraphqlService`
that handle validation and response formatting.

The implementation supports both single and multiple GraphQL mutations in a
single request, reducing network overhead.
This pattern enables developers to create new GraphQL-powered MCP tools with
minimal boilerplate while maintaining consistent security and error handling
practices.

The implementation allows AI clients (like Duo agent platform, Claude, Cursor)
to perform complex operations on GitLab resources through GraphQL mutations and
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
1. **Consistency**: Maintain uniform error handling, and response formatting across all GraphQL tools
1. **Developer Experience**: Enable creation of new GraphQL MCP tools in under 50 lines of code
1. **Security**: Leverage existing GraphQL authorization
1. **Type Safety**: Use static GraphQL schema definitions to prevent runtime errors
1. **Maintainability**: Keep GraphQL operations separate from business logic for easier testing
1. **Atomicity**: Support multiple mutations in a single request

### Non-Goals

- Replacing the existing route-based MCP architecture
- Creating a GraphQL proxy or query builder
- Implementing automatic schema introspection for tool generation
- Supporting GraphQL subscriptions (real-time updates)
- Creating a generic GraphQL client library
- Parallel mutation execution (GraphQL executes mutations sequentially)

## Proposal

Introduce a **two-layer architecture** for GraphQL-based MCP tools:

**Layer 1: GraphQL Tool Classes** (`Gitlab::Graphql::Mcp::McpToolBase`)

- Define GraphQL operations (queries/mutations) as static constants
- Support single mutation or multiple mutations in one request
- Transform input parameters to GraphQL input format
- Execute operations against `GitlabSchema`
- Standardize result processing and error handling

**Layer 2: Service Wrappers** (`Mcp::Tools::*Service < GraphqlService`)

- Extend `GraphqlService` which provides user validation and GraphQL tool execution
- Implement version-specific logic using `Versionable` concern
- Define tool metadata (description, input schema) per version
- Call Layer 1 GraphQL tools via `execute_graphql_tool`
- Format responses for MCP protocol
- Handle service-level errors and logging

### Architecture Diagram

```mermaid
graph TB
    A[AI Client<br/>Claude/Cursor] -->|MCP Request| B[GraphqlCreateIssueService<br/>GraphqlService]
    B -->|params| E[CreateIssueTool<br/>McpToolBase]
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
   ├─ Call super (BaseService.execute)
   │  ├─ Validate arguments against input_schema
   │  └─ Call perform(arguments)
   ↓
3. perform method calls execute_graphql_tool(arguments)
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

**File**: `lib/gitlab/graphql/mcp/mcp_tool_base.rb`

```ruby
module Gitlab
  module Graphql
    module Mcp
      class McpToolBase
        attr_reader :current_user, :params

        def initialize(current_user:, params:)
          @current_user = current_user
          @params = params
        end

        # Override in subclasses to define the GraphQL mutation/query
        def graphql_operation
          raise NotImplementedError, "#{self.class.name}#graphql_operation must be implemented"
        end

        # Override in subclasses to specify the operation name (e.g. 'createIssue', 'project')
        def operation_name
          raise NotImplementedError, "#{self.class.name}#operation_name must be implemented"
        end

        # Override in subclasses to build GraphQL variables
        # For mutations: typically returns { input: { projectPath: ..., title: ... } }
        # For queries: typically returns { projectPath: ..., iid: ... }
        def build_variables
          raise NotImplementedError, "#{self.class.name}#build_variables must be implemented"
        end

        # Main execution method - stays in base class, not meant to be overridden
        def execute
          result = GitlabSchema.execute(
            graphql_operation,
            variables: build_variables,
            context: execution_context
          )

          process_result(result)
        end

        private

        def execution_context
          {
            current_user: current_user,
            is_sessionless_user: false
          }
        end

        def process_result(result)
          # Handle GraphQL-level errors (syntax, validation, etc.)
          if result['errors']
            error_messages = extract_error_messages(result['errors'])
            return ::Mcp::Tools::Response.error(error_messages.join(', '))
          end

          # Extract operation data
          operation_data = result.dig('data', operation_name)

          return ::Mcp::Tools::Response.error("Operation returned no data") if operation_data.nil?

          # Check for operation-specific errors
          operation_errors = operation_data['errors']
          if operation_errors&.any?
            error_messages = extract_error_messages(operation_errors)
            return ::Mcp::Tools::Response.error(error_messages.join(', '))
          end

          # Success - format as MCP response
          formatted_content = [{ type: 'text', text: Gitlab::Json.dump(operation_data) }]
          ::Mcp::Tools::Response.success(formatted_content, operation_data)
        end

        # Helper to extract error messages from various formats
        def extract_error_messages(errors)
          errors.map do |error|
            if error.is_a?(String)
              error
            elsif error.is_a?(Hash)
              error['message'] || error.to_s
            else
              error.to_s
            end
          end
        end
      end
    end
  end
end
```

**Key Design Decisions**:

- **Immutable operations**: GraphQL strings defined as constants prevent runtime modification
- **MCP Response format**: Returns `Mcp::Tools::Response` objects (success or error)
- **Flexible operation support**: Supports both mutations and queries
- **Context isolation**: Each tool instance is independent (no shared state)
- **Framework agnostic**: Works with any GraphQL operation type
- **Error extraction**: Handles both GraphQL-level and operation-level errors

### Layer 2: GraphqlService Base Class

**File**: `app/services/mcp/tools/graphql_service.rb`

**Purpose**: Provides a specialized base service for GraphQL-based MCP tools with user validation, versioning support, and GraphQL tool execution.

```ruby
module Mcp
  module Tools
    class GraphqlService < BaseService
      include Mcp::Tools::Concerns::Versionable
      extend Gitlab::Utils::Override

      def initialize(name:, version: nil)
        super(name: name)
        initialize_version(version)
      end

      override :set_cred
      def set_cred(current_user:)
        @current_user = current_user
      end

      override :execute
      def execute(request: nil, params: nil)
        return Response.error("#{self.class.name}: current_user is not set") unless current_user.present?

        super
      end

      protected

      # Subclasses should override this to return their GraphQL tool class
      def graphql_tool_class
        raise NotImplementedError, "#{self.class.name}#graphql_tool_class must be implemented"
      end

      # Default implementation - can be overridden in subclasses
      def perform_default(_arguments = {})
          raise NoMethodError, "No implementation found for version #{version}"
      end

      private

      def execute_graphql_tool(arguments)
        tool = graphql_tool_class.new(
          current_user: current_user,
          params: arguments
        )

        tool.execute
      end
    end
  end
end
```

**Key Features**:

- **Extends BaseService**: Inherits MCP protocol support and validation
- **Versionable**: Supports multiple versions with `register_version`
- **User validation**: Ensures `current_user` is set before execution
- **GraphQL tool integration**: Provides `execute_graphql_tool` helper to instantiate and execute GraphQL tools
- **Template pattern**: Subclasses define `graphql_tool_class` and version-specific `perform_X_Y_Z` methods

### Service Wrapper Pattern

**File**: `app/services/mcp/tools/graphql_create_issue_service.rb`

**Purpose**: Provides input validation, MCP protocol compliance, and version
management. Authorization is delegated to GraphQL layer.

```ruby
module Mcp
  module Tools
    class GraphqlCreateIssueService < GraphqlService
      # Register version 0.1.0 with metadata
      register_version '0.1.0', {
        description: 'Create a new issue in a GitLab project using GraphQL mutation',
        input_schema: {
          type: 'object',
          properties: {
            project_path: { type: 'string', description: 'Full project path or ID' },
            title: { type: 'string', description: 'Issue title' },
            description: { type: 'string', description: 'Issue description' }
          },
          required: ['project_path', 'title']
        }
      }

      protected

      # Specify which GraphQL tool class to use
      def graphql_tool_class
        Gitlab::Graphql::Mcp::Tools::CreateIssueTool
      end

      # Version 0.1.0 implementation
      def perform_0_1_0(arguments = {})
        execute_graphql_tool(arguments)
      end

      # Fallback to 0.1.0 behavior for any unimplemented versions
      override :perform_default
      def perform_default(arguments = {})
        perform_0_1_0(arguments)
      end
    end
  end
end
```

**Key Design Decisions**:

- **Inheritance from GraphqlService**: Provides user validation and GraphQL tool execution infrastructure
- **Version registration**: Uses register_version to define tool metadata per version
- **Version-specific methods**: Implement perform_0_1_0, perform_0_2_0, etc. for different versions
- **GraphQL tool class**: Override `graphql_tool_class` to specify which tool to use
- **Simplified perform methods**: Just call `execute_graphql_tool(arguments)` which handles tool instantiation and execution
- **Response handling**: Tool execution returns MCP Response directly

### Single Mutation Tool Example

**File**: `lib/gitlab/graphql/mcp/tools/create_issue_tool.rb`

**Use Case**: Create a single issue with basic fields.

```ruby
module Gitlab
  module Graphql
    module Mcp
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
            'createIssue'
          end

          def build_variables
            {
              input: {
                projectPath: params[:project_path],
                title: params[:title],
                description: params[:description],
                confidential: params[:confidential]
              }.compact
            }
          end
        end
      end
    end
  end
end
```

### Multiple Mutations Tool Example

**File**: `lib/gitlab/graphql/mcp/tools/create_and_update_issues_tool.rb`

**Use Case**: Perform multiple independent mutations in a single request where
all input parameters are known upfront.

**Important Limitation**: You cannot pass output from one mutation as input to
another mutation in the same GraphQL request. All variables must be provided
upfront.

```ruby
module Gitlab
  module Graphql
    module Mcp
      module Tools
        class CreateAndUpdateIssuesTool < McpToolBase
          # GraphQL executes mutations sequentially in order
          # Both mutations must have all required inputs provided upfront
          MUTATION = <<~GRAPHQL
            mutation($createInput: CreateIssueInput!, $updateInput: UpdateIssueInput!) {
              createIssue(input: $createInput) {
                issue {
                  id
                  iid
                  title
                  webUrl
                }
                errors
              }
              updateIssue(input: $updateInput) {
                issue {
                  id
                  iid
                  title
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
          ['createIssue', 'updateIssue']  # Array for multiple operations
          end

          def build_variables
            {
              createInput: {
                projectPath: params[:create_project_path],
                title: params[:create_title],
                description: params[:create_description],
                labelIds: params[:create_label_ids]
              }.compact,
              # Second mutation: Update an EXISTING issue (IID must be known)
              updateInput: {
                projectPath: params[:update_project_path],
                iid: params[:update_issue_iid],  # Must provide existing issue IID
                title: params[:update_title],
                state: params[:update_state]
              }.compact
            }
          end
        end
      end
    end
  end
end
```

**Key Points for Multiple Mutations**:

- GraphQL executes mutations **sequentially** in the order defined
- Critical Limitation: You cannot use output from mutation 1 as input to mutation 2 in the same request. It can be addressed in future iteration
- All input variables must be known before the GraphQL request is made
- `operation_name` returns an **Array** when multiple operations exist
- Mutations continue executing even if one fails (due to nullable fields)
- Use multiple mutations only when operations are independent but logically related
- Failure in one mutation does NOT automatically rollback others

### Security Model

**Authorization Flow**:

1. MCP client calls `service.execute(request:, params:)`
1. `GraphqlService.execute` validates current_user presence
1. `BaseService.execute` calls `perform(arguments)`
1. `perform` method calls `execute_graphql_tool(arguments)`
1. GraphQL tool executes mutation/query
1. GraphQL enforces authorization via `authorize` directive in mutations/resolvers

**GraphQL Context**:

- `current_user`: Set on every GraphQL execution
- `is_sessionless_user: false`: Marks as API/MCP request
- Context is consistent across all mutations in a multi-mutation request

### Error Handling Strategy

**Three Error Levels**:

1. **Service-level errors** (GraphqlService):
   - Missing `current_user`
   - Returns: `Response.error(message)`
2. **GraphQL-level errors** (syntax, validation):
   - Invalid GraphQL syntax
   - Type mismatches
   - Returns: `Response.error(joined_messages)`
3. **Mutation-level errors** (business logic):
   - Validation failures (e.g., empty title)
   - State conflicts
   - Returns: `Response.error(joined_messages)`

**Error Propagation**:

```plain
GitlabSchema.execute → McpToolBase.process_result →
GraphqlService.execute_graphql_tool → Response.error → MCP Client
```

**Multiple Mutation Error Handling**:

- **Failure**: If any mutation fails, the entire operation is marked as failed
- **Error aggregation**: Errors from all mutations are collected and returned together
- **Example**: If `createIssue` succeeds but `updateIssue` fails:
  - Overall result: `Response.error(...)`
  - Errors include: `"updateIssue: Title can't be blank"`

### Creating New Tools - Step-by-Step Guide

**Step 1: Define GraphQL Tool Class**

```ruby
# lib/gitlab/graphql/mcp/tools/your_tool.rb
module Gitlab
  module Graphql
    module Mcp
      module Tools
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
    end
  end
end
```

**Step 2: Create Service Wrapper**

```ruby
# app/services/mcp/tools/your_service.rb
module Mcp
  module Tools
    class YourService < GraphqlService
      # Register version with metadata
      register_version '0.1.0', {
        description: 'Description of what this tool does',
        input_schema: {
          type: 'object',
          properties: {
            project_path: { type: 'string', description: '...' },
            title: { type: 'string', description: '...' }
          },
          required: ['project_path', 'title']
        }
      }

      protected

      # Specify the GraphQL tool class to use
      def graphql_tool_class
        Gitlab::Graphql::Mcp::Tools::YourTool
      end

      # Version 0.1.0 implementation
      def perform_0_1_0(arguments = {})
        execute_graphql_tool(arguments)
      end

      # Fallback to 0.1.0 behavior for any unimplemented versions
      override :perform_default
      def perform_default(arguments = {})
        perform_0_1_0(arguments)
      end
    end
  end
end
```

**Step 3: Add Tests**

- Unit tests for GraphQL tool
- Integration tests for service

## Alternative Solutions

### Alternative 1: Direct GraphQL Execution in Services

**Approach**: Execute GraphQL directly in service classes without abstraction layer.

```ruby
class GraphqlCreateIssueService < GraphqlService
  def perform_0_1_0(params)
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
class GraphqlProxyService < GraphqlService
  def perform_0_1_0(params)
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
- **Performance concerns**: No query complexity limits
- **No discoverability**: MCP clients can't know what operations are available

**Decision**: Rejected due to security and authorization concerns.

### Alternative 3: Auto-Generated Tools from GraphQL Schema

**Approach**: Automatically generate MCP tools by introspecting GraphQL schema.

**Pros**:

- No manual tool creation
- Always in sync with schema

**Cons**:

- **Generic descriptions**: Auto-generated docs less useful than hand-written
- **Over-exposure**: Would expose all mutations, not just approved ones
- **Parameter complexity**: Hard to simplify complex nested inputs
- **Maintenance burden**: Schema changes break all tools simultaneously

**Decision**: We will consider this in the next iteration.
Manual tool creation provides better control and documentation.

## Performance Considerations

**Query Complexity**: GraphQL tools inherit GitLab's query complexity limits (200 by default).

**Caching**: GraphQL resolver-level caching applies automatically.

**Batch Loading**: GraphQL's built-in batch loading prevents N+1 queries for nested fields.

**Monitoring**: All GraphQL executions logged via existing `GraphqlLogger`.

## Success Metrics

- **Adoption**: Number of GraphQL-based MCP tools created
- **Developer velocity**: Time to create new tool
- **Code reuse**: Lines of code saved vs. alternative approaches

## Future Enhancements

- **Dependent mutations**: Execute multiple graphQL calls to support dependent mutations
- **Tool composition**: Group similar tools together. For example, create a single tool for resource creation and specify the resource type as a parameter (issue, epic, MR, or vulnerability).
- **Auto-Generated Tools**: Automatically generate MCP tools by introspecting GraphQL schema
