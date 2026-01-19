---
title: "Tool Registry"
status: ongoing
creation-date: "2025-10-13"
authors: ["@junminghuang"]
coaches: ["@achueshev"]
dris: []
owning-stage: "~devops::ai-powered"
participating-stages: []
toc_hide: true
---

{{< engineering/design-document-header >}}

## Summary

This proposal introduces a centralized Tool Registry for managing tool schemas in GitLab's AI agent platform. Currently, tool development lacks standardization, resulting in inconsistent quality and poor LLM compatibility.

The Tool Registry will serve as the single source of truth for all tool schemas, enabling high-quality tool development at scale through:

- **Quality enforcement**: Automated schema validation tests, routing performance evaluations, and AI expert review for all changes
- **Flexible architecture**: Decoupled schema design from implementation, allowing integration across different repositories
- **Version management**: Native support for multiple tool versions, enabling agentic solutions to adopt new versions at their own pace without breaking changes

## Current State and Limitations

### Existing Tool Schema Management

Currently, GitLab has a basic tool schema management approach where:

- Tools are created ad-hoc as needs arise
- Tool schemas are scattered across different repositories (MCP server, DWS, Executor)
- Tools often have a 1-to-1 relationship with API endpoints without LLM-specific considerations
- No centralized review process for tool quality
- No standardized guidelines for creating LLM-friendly tools

### Migration in Progress

We are actively moving tools into different services, particularly the GitLab MCP Server. This migration is happening without a unified framework, creating additional challenges.

### Key Problems

1. **Lack of Expertise**: Not every engineer has knowledge or intuition about designing tools that work well with LLMs and MCP, despite being capable of implementing the underlying tool execution logic

2. **Quality Inconsistency**: Without guidelines or review processes, tool quality varies significantly, leading to suboptimal LLM performance

3. **No Evaluation Framework**: Changes to tool schemas cannot be tested for their impact on routing performance before deployment

4. **Versioning Challenges**: No systematic approach to managing tool versions, making breaking changes risky

5. **Documentation Gap**: Limited guidance for developers on best practices for tool creation

6. **Implementation Fragmentation**: Tool implementations are spread across multiple services without clear ownership or discoverability

Reference: Issues identified in [gitlab-org/modelops/applied-ml/code-suggestions/ai-assist#1328](https://gitlab.com/gitlab-org/modelops/applied-ml/code-suggestions/ai-assist/-/issues/1328)

## Proposed Solution

### Overview

The Tool Registry is a centralized solution that hosts tool schemas (not implementations) with the following core features:

- **Schema-only storage**: Stores only tool definitions; implementations remain in relevant services
- **Expert review process**: AI experts committee reviews all schema changes
- **Integrated evaluation**: Required routing evaluation tests for all schema changes to validate agent performance
- **Tool versions support**: Support multiple versions of each tool simultaneously, allowing services to adopt schema changes at their own pace
- **Multi-language integration**: Provides integration options for Python, Ruby, and Node.js services (specific approach under evaluation)
- **Comprehensive documentation**: Guidelines for creating effective tools

### Key Benefits

**Quality at Scale**

- Built-in routing evaluation and automated testing for data-driven schema decisions
- Centralized guidelines and expert review ensure consistent quality
- Easy adoption of industry standards (Structured Output and so on)

**Efficient Collaboration**

- Single source of truth for all tool schemas eliminates fragmentation
- Schema and implementation decoupling enables parallel development and faster iteration
- Streamlined tool addition with automated interface generation

**Strategic Flexibility**

- Rapid adoption of industry evolution in tool design
- Version support enables safe migrations and experimentation
- Maintains GitLab's competitive edge in AI tooling

### Schema Definitions

#### Tool Schema

As YAML is widely used in GitLab, tool-registry will use YAML as the schema format and using python `pydantic` BaseModel for schema validation.

An example tool schema is just a simple YAML file as follows.

```yaml
version: 0.1
title: Read File
name: read_file
description: A tool to read the partial content of a given file path based on the offset and limit setting
host: duo_workflow_service
inputSchema:
  parameters:
    - name: file_path
      description: The path of the file
      type: string
      required: true
    - name: offset
      description: number of byte to skip read
      type: integer
      required: false
      default: 1
    - name: limit
      description: max number of byte to read
      type: integer
      required: false
      default: 2000
outputSchema:
  parameters:
    - name: result
      description: The tool execution result
      type: string
      required: true
    - name: metadata
      description: The metadata to describe the tool result
      type: object
      required: false
      default: 1
    - name: instruction
      description: Instructuion to guide llm better use the tool
      type: string
      required: false
```

## Tool Versioning Strategy

As tool schemas are included in agent LLM calls, schema changes can unexpectedly affect routing performance. To mitigate this, the registry supports multiple tool versions, allowing agentic solutions to migrate at their own pace without breaking changes.

### Version Change Policy

Tool versions follow a simple incremental model (v1, v2, v3...) with clear criteria for when to bump versions.

**Requires New Version:**

- Schema changes that cause routing evaluation to fail with existing configurations
- Changes to tool name, description, or purpose
- Adding, removing, or renaming input/output parameters
- Modifying parameter types, constraints, or requirements (for example, optional → required)

**When a new version is created, a new routing config must be provided** to establish the baseline for that version.

**No Version Bump Required:**

- Fixing typos or grammar in descriptions without changing semantic meaning
- Adding clarifying comments or internal documentation
- Reformatting schema structure without changing content
- Updates to non-functional metadata (author, tags, etc.)

**Consideration of Semantic Versioning:**
While semantic versioning (MAJOR.MINOR.PATCH) is widely adopted in software development, it is not suitable for tool schemas because:

- Semantic versioning relies on package managers to handle dependency resolution and upgrades
- Tool schemas lack this infrastructure - agentic solutions explicitly select versions
- The key concern is routing performance impact, not backward compatibility in the traditional sense
- A "minor" change in semantic terms could significantly impact routing, while a "major" structural change might not

Therefore, we adopt a simpler, evaluation-driven approach.

### Version Management Approach

**Evaluation as Regression Testing:**
When a new tool is created, routing evaluation configurations are required and validated. These configurations serve as a regression test suite for all future schema changes:

1. **Baseline establishment**: Routing configurations are validated at tool creation with known user prompts and expected parameter values
2. **Change validation**: All schema modifications must pass routing evaluation with existing configurations
3. **Version decision**: If schema changes cause routing evaluation to fail with existing configurations, a new version is mandatory along with new routing configurations

This approach ensures that validated routing behavior remains intact unless explicitly versioned, providing confidence that agentic solutions won't break unexpectedly.

**Migration Support:**

- Multiple versions coexist in the registry
- Agentic solutions explicitly specify tool versions in their configurations
- Deprecation timeline communicated clearly (for example, 6-month notice)

### Tool Implementation Integration

Three architectural options are under consideration for integrating the Tool Registry with implementation hosts:

#### Option 1: Standalone Repository with Package Generation

**Approach:** Dedicated repository hosts tool schemas and generates versioned packages (Python, Ruby, Node.js) for consumption by implementation services.

**Pros:**

- Centralized schema management with single source of truth
- Flexible to add support for new languages/clients
- No service deployment required for schema changes
- Clear separation of concerns

**Cons:**

- Requires coordinated MRs across repositories when adding new tools
- Package dependencies have historically been problematic at GitLab
- Additional repository adds maintenance overhead
- Version synchronization complexity between registry and consumers

#### Option 2: Distributed Schemas with Per-Repo Generation

**Approach:** Tool schemas live alongside implementations in respective service repositories, each generating its own validation and evaluation packages.

**Pros:**

- Co-located schemas and implementations simplify development workflow
- Single MR for tool creation (schema + implementation)
- No additional repository needed

**Cons:**

- Schemas scattered across multiple repositories reduce discoverability
- High risk of tool duplication without centralized oversight
- Pipeline setup required for every repository containing tools
- Difficult to enforce consistent quality standards
- No single source of truth for available tools

#### Option 3: Centralized Schema Storage with Consumer-Side Conversion (Recommended)

**Approach:** Tool schemas (YAML) hosted in AI Gateway repository (Duo Workflow Service). Implementation hosts fetch schemas and convert them to language-specific implementations locally.

**Pros:**

- Centralized schema management without introducing a new repository
- Eliminates package dependency issues
- Implementation hosts control conversion logic, leveraging their language expertise
- Natural fit with implementation details and best practices per service
- Clear ownership: AI Gateway owns schemas, services own implementations
- Simpler versioning model (fetch specific schema versions as needed)

**Cons:**

- Each implementation host must build schema-to-implementation conversion
- Initial setup overhead for conversion tooling

### Recommendation

**Option 3 is the preferred approach** because it balances centralization benefits with practical implementation concerns:

1. **Avoids historical pain points**: No package dependencies that have failed in past attempts
2. **Leverages expertise**: Implementation teams have full control over conversion logic suited to their language and architecture
3. **Scales efficiently**: Adding new implementation hosts doesn't require registry changes
4. **Maintains quality**: Centralized schema review and routing evaluation remain intact
5. **Minimizes overhead**: No new repository, single MR for most changes

The conversion tooling investment by each implementation host is offset by the flexibility and control they gain, making this a sustainable long-term solution.

## Tool Development Process

### 1. Introducing a New Tool

**Prerequisites:**

- Clear understanding of the tool's purpose and use cases
- Defined input/output parameters

**Steps:**

1. **Create Tool Schema**
   - Add new YAML schema file in AI Gateway repository
   - Include tool name, description, parameters, and usage examples
   - Follow schema guidelines and best practices documentation

2. **Create Routing Config**
   - Define routing evaluation configurations with representative user prompts
   - Specify expected parameter values for each test case
   - Ensure comprehensive coverage of tool use cases

3. **Run Routing Evaluation**
   - Execute automated routing evaluation with the new configurations
   - Verify correct tool selection and parameter extraction
   - Iterate on `schema/configs` until evaluation passes

4. **Submit for Review**
   - Create MR with schema and routing configurations
   - AI experts committee reviews for quality and consistency
   - Address feedback and update schema as needed

5. **Implement Tool Logic**
   - Implementation host fetches approved schema from AI Gateway
   - Convert schema to language-specific implementation
   - Implement actual tool execution logic in service repository

6. **Deploy**
   - Schema becomes available in Tool Registry (v1)
   - Implementation deployed in respective service
   - Tool ready for use by agentic solutions

### 2. Updating a Tool Schema

**Steps:**

1. **Modify Schema**
   - Update tool schema YAML in AI Gateway repository
   - Document the changes and rationale

2. **Run Routing Evaluation**
   - Execute routing evaluation with **existing configurations** (unchanged)
   - Check if evaluation still passes with the modified schema

3. **Determine Versioning**
   - **If evaluation passes:** No version bump required
     - Update schema in place
     - Skip to step 5
   - **If evaluation fails:** New version required
     - Proceed to step 4

4. **Create New Version** (if required)
   - Increment version number (for example, v1 → v2)
   - Create new routing configurations for the new version
   - Run routing evaluation with new configurations to establish baseline

5. **Submit for Review**
   - Create MR with schema changes (and new routing configurations if versioned)
   - AI experts committee reviews changes
   - Address feedback as needed

6. **Update Implementation** (if needed)
   - Implementation host fetches updated schema
   - Update conversion logic or tool implementation if necessary
   - Deploy updated implementation

7. **Deploy**
   - New/updated schema available in Tool Registry
   - For new versions: both versions coexist, agentic solutions can migrate at their own pace
   - For in-place updates: changes immediately available to all consumers

**Migration Path for New Versions:**

- Old version remains available with deprecation timeline (for example, 6 months)
- Agentic solutions update their configuration to use new version when ready
- Implementation hosts support both versions during migration period

## Automated Testing and Evaluation

### Tool Schema and Routing Config Validation Tests

**Schema Validation:**

- Validates YAML syntax and structure
- Ensures required fields are present (tool name, description, parameters)
- Verifies parameter definitions include correct types and constraints
- Checks for naming consistency and adherence to schema guidelines

**Routing Config Validation:**

- Validates routing config YAML structure
- Ensures each config entry has required fields (`user_prompt`, `input_rules`)
- Verifies `input_rules` reference valid parameters from the tool schema
- Checks operator validity (equals, contains, etc.)
- Confirms value types match parameter definitions

These validation tests run automatically on every MR to catch structural issues before routing evaluation.

### Routing Evaluation Tests

Routing evaluation validates that the LLM can correctly select tools and extract parameters based on natural language prompts.

**Test Structure:**

Each tool requires routing configurations with test cases that specify:

- `user_prompt`: Natural language query a user might ask
- `input_rules`: Expected parameter values the LLM should extract

**Example Routing Config:**

```yaml
tool_name: gitlab_blob_search
configs:
  - user_prompt: |
      Find all spec files for the UserController in remote repos under project 520
    input_rules:
      - arg_name: id
        operator: equals
        value: "520"
      - arg_name: search
        operator: contains
        value: UserController filename:spec
  - user_prompt: |
      Find all the python files that contains 'redis' in the develop branch of project 77
    input_rules:
      - arg_name: id
        operator: equals
        value: "77"
      - arg_name: search
        operator: equals
        value: redis extension:py
      - arg_name: search_type
        operator: equals
        value: projects
      - arg_name: ref
        operator: equals
        value: develop
```

**Evaluation Process:**

1. **Tool Selection Validation**
   - LLM receives `user_prompt` and available tool schemas
   - Evaluation verifies correct tool is selected

2. **Parameter Extraction Validation**
   - LLM extracts parameters from `user_prompt` based on tool schema
   - Each `input_rule` is validated using specified operator:
     - `equals`: Extracted value must exactly match expected value
     - `contains`: Extracted value must contain expected substring
     - Other operators as needed (for example, `greater_than`, `matches_regex`)

3. **Pass/Fail Criteria**
   - Test passes if correct tool is selected AND all `input_rules` are satisfied
   - Test fails if wrong tool selected OR any `input_rule` validation fails

**When Tests Run:**

- **New tool creation**: All routing configurations must pass before schema approval
- **Schema updates**: Existing routing configurations run as regression tests
  - If all pass: Schema update approved without version bump
  - If any fail: New version required with new routing configurations
- **Continuous validation**: Periodic re-evaluation to detect LLM behavior drift

**Benefits:**

- **Data-driven versioning**: Objective criteria for when to bump versions
- **Regression protection**: Ensures schema changes don't break existing functionality
- **Quality assurance**: Validates LLM can effectively use tools before deployment
- **Documentation**: Routing configurations serve as executable examples of tool usage

## Conclusion

The Tool Registry represents a strategic investment in the quality and scalability of GitLab's AI agent platform. By centralizing tool schemas, enforcing quality standards, and providing automated testing and evaluation capabilities, we can ensure that tools are consistently well-designed for LLM consumption while maintaining flexibility for implementation teams.
