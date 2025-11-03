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

This proposal introduces a centralized Tool Registry repository to manage tool schemas for GitLab's AI agent platform. Currently, tool development lacks standardization, leading to inconsistent quality and poor LLM compatibility. The Tool Registry will serve as a single source of truth for all tool schemas, enforce quality standards through expert review, include automated routing evaluation, and generate versioned clients for multiple programming languages. This approach will enable scalable, high-quality tool development while maintaining backward compatibility and supporting both GitLab.com and self-managed deployments.

**Ideal State**: A centralized system where AI experts review and approve all tool schemas, automated tests validate routing performance, and versioned client packages are automatically generated for implementation across MCP servers, Duo Workflow Service (DWS), and Node Executor. The Registry will maintain multiple versions of each tool simultaneously, allowing services to adopt schema changes at their own pace while ensuring backward compatibility.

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

The Tool Registry is a centralized repository that hosts tool schemas (not implementations) with the following core features:

- **Schema-only repository**: Stores only tool definitions; implementations remain in relevant services
- **Expert review process**: AI experts committee reviews all schema changes
- **Integrated evaluation**: Day-one tool routing evaluation for schema changes
- **Tool versions support**: Support multiple versions of each tool simultaneously, allowing services to adopt schema changes at their own pace.
- **Multi-language support**: Generates versioned packages in Python, Ruby, and Node.js
- **Comprehensive documentation**: Guidelines for creating effective tools

### Key Benefits

**Centralized Management**
- Single repo for all tool schemas
- Simple to add tools (just a YAML file)
- Auto-generates interfaces for multiple languages/registries

**Enable Quality at Scale**
- Built-in routing evaluation for data-driven decisions
- Easy adoption of industry standards (e.g., Structured Output)
- Centralized guidelines and quality control

**Streamline Collaboration**
- Decouples schema design from implementation
- AI experts review all changes in one place
- Backend engineers focus on implementation (their expertise)

**Maintain Competitive Advantage**
- Flexibility to rapidly adopt industry evolution in tool design
- Version support for safe migrations and custom flow building
- Keep GitLab AI solution ahead of competitors


### Architecture

![Tool Registry Architecture](./tool-registry-architecture.png)

The tool Registry acts as a central hub that:
1. Stores all tool schemas with multiple version supports
2. Enforces quality through automated tests and expert review
3. Generates client packages with tool interfaces for runtime implementation in various languages
4. Validates routing performance continuously
5. Support customizable structure tool output schema

## Repository Structure

```
├── clients
│   ├── node
│   ├── python
│   │   ├── pyproject.toml
│   │   ├── README.md
│   │   ├── src
│   │   │   └── tool_registry
│   │   │       ├── __init__.py
│   │   │       ├── get_gitlab_issue
│   │   │       │   └── __init__.py
│   │   │       ├── read_file
│   │   │       │   ├── __init__.py
│   │   │       │   ├── v0_0_1.py
│   │   │       │   └── v0_0_2.py
│   │   │       └── schema.py
│   │   └── tests
│   │       ├── __init__.py
│   │       └── test_main.py
│   └── ruby
├── docs
│   ├── 01-introduction.md
│   ├── 02-tool-basics.md
│   ├── 03-defining-your-tool.md
│   ├── 04-implementation-guide.md
│   ├── 05-best-practices.md
│   └── 06-testing-and-debugging.md
├── eval
│   ├── configs
│   │   ├── get_gitlab_issue
│   │   │   └── v0_0_1.yaml
│   │   └── read_file
│   │       ├── v0_0_1.yaml
│   │       └── v0_0_2.yaml
│   └── main.py
├── generators
│   ├── gen_node.py
│   ├── gen_python.py
│   └── gen_ruby.py
├── pyproject.toml
├── README.md
├── tests
├── tools
│   ├── __init__.py
│   ├── schema.py
│   ├── specs
│   │   ├── get_gitlab_issue
│   │   │   └── v0_0_1.yaml
│   │   └── read_file
│   │       ├── v0_0_1.yaml
│   │       └── v0_0_2.yaml
│   └── tool_factory.py
└── uv.lock
```

### Schema Definitions

#### Tool Schema

As yaml is widely used in GitLab, tool-Registry will use yaml as the schema format and using python pydantic BaseModel for schema validation. Every tool yaml will be loaded as a `ToolSpec` instance for validation check.

```python
from __future__ import annotations

from enum import Enum
from typing import Any

from pydantic import BaseModel, ConfigDict, Field


class ToolHost(str, Enum):
    DWS = 'duo_workflow_service'
    GITLAB_MCP = 'gitlab_official_mcp'


class InputParameter(BaseModel):
    name: str
    description: str
    type: str
    required: bool
    default: Any | None = None


class InputSchema(BaseModel):
    parameters: list[InputParameter]


class ToolSpec(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    version: str
    name: str
    title: str
    description: str
    host: ToolHost
    input_schema: InputSchema = Field(alias='inputSchema')
```

An example tool schema is just a simple yaml file as follows.

```yaml
version: 0.0.2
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
```

## Tool Versioning Strategy

### Semantic Versioning

Tools will follow semantic versioning (MAJOR.MINOR.PATCH):

- **MAJOR**: Breaking changes to input/output schemas
- **MINOR**: Backward-compatible functionality additions
- **PATCH**: Backward-compatible bug fixes or documentation updates

### Version Management Approach

The Tool Registry will maintain multiple versions of tools simultaneously:

```
Tool: gitlab_issue_create
├── v1.0.0
├── v1.1.0
├── v2.0.0
└── v2.1.0
```

### Client Package Generation



## Process Workflows

### 1. Introducing a New Tool

**Developer Process:**

1. **Create Tool Schema**
   - Fork tool-registry repository
   - Create new folder with the tool name `your_tool_name` under `tools/specs`
   - Create new YAML file follows naming convention: `{MAJOR}_{MINOR}_{PATCH}.yaml`, e.g. `0_1_0.yaml`
   - Define clear tool schemas

1. **Add Routing Evaluation Config**
   - Create corresponding YAML file under `evals/configs/`
   - Define routing evaluation cases with example user prompts
   - Specify expected routing validation rules

1. **Local Test**
   - Pytest:
     - Schema validation
     - Sanity check
   - Routing evaluation

1. **Submit Merge Request and Review**
   - Automated tests will run:
     - Schema validation
     - Routing evaluation baseline
   - Request review from AI Tools Committee

1. **Approval and Merge**
   - Once approved, MR is merged
   - CI/CD automatically generates client packages
   - New version published to package registries

7. **Implementation**
   - Install updated client package in target service
   - Implement tool logic using generated types/classes
   - Tool automatically becomes available in agent platform

### 2. Minor Tool Updates (Non-Breaking)

**Use Cases**: Adding optional parameters, improving descriptions, adding examples

**Developer Process:**

1. **Update Schema**
   - Increment MINOR or PATCH version
   - Make changes to schema file
   - Ensure backward compatibility

2. **Update Tests**
   - Add new routing test cases if behavior changes
   - Update existing tests as needed

3. **Submit MR**
   - Automated tests verify:
     - No breaking changes detected
     - Routing performance not degraded
   - Expedited review process for minor changes

4. **Merge and Deploy**
   - Auto-generate and publish new package version
   - Services can upgrade at their convenience
   - Old versions remain functional

**Timeline**: 1-2 days for minor updates

### 3. Breaking Changes (Major Version Bump)

**Use Cases**: Removing parameters, changing parameter types, renaming tools

**Developer Process:**

1. **Deprecation Notice**
   - Add deprecation warning to current version
   - Document migration path in tool description
   - Set deprecation timeline (minimum 3 months)

2. **Create New Major Version**
   - Create new schema file with incremented MAJOR version
   - Update `evals/routing/` configuration
   - Document breaking changes in changelog

3. **Parallel Testing**
   - Both versions evaluated simultaneously
   - Ensure routing correctly handles version selection
   - Verify migration documentation is clear

4. **Extended Review**
   - AI Tools Committee performs thorough review
   - Impact assessment on existing integrations
   - Migration support planning

5. **Gradual Rollout**
   - New version marked as "beta" initially
   - Existing integrations continue using old version
   - Services migrate on their schedule
   - After deprecation period, old version removed

**Timeline**: 2-4 weeks for major changes, plus deprecation period

## Automated Testing and Evaluation

### Schema Validation Tests

Located in `tests/schemas/`, these tests verify:
- Schema conforms to meta-schema
- Required fields are present
- Versions follow semantic versioning
- No duplicate tool names within same version
- Host service is valid

### Routing Evaluation Tests

Located in `tests/routing/`, these tests:
- Run against predefined test queries
- Measure routing accuracy for each tool
- Compare performance against baseline
- Flag significant performance regressions
- Generate routing quality reports

**Example Routing Config (`evals/routing/gitlab_issue_create.yml`):**
```yaml
tool: gitlab_issue_create
version: 1.0.0
test_cases:
  - query: "Create an issue in project ABC titled 'Bug fix needed'"
    should_route: true
    confidence_threshold: 0.8
  
  - query: "Show me the latest issues"
    should_route: false
    reason: "This is a read operation, not create"
  
  - query: "File a bug report about the login page"
    should_route: true
    confidence_threshold: 0.7
```

### CI/CD Pipeline

On every merge request:
1. Validate all schemas against meta-schema
2. Run routing evaluation tests
3. Generate client packages for all languages
4. Run integration tests with generated packages
5. Publish performance comparison report

## Deployment Strategy for Self-Managed

### Key Considerations

Self-managed GitLab instances have unique requirements:
- May be air-gapped or have limited internet access
- Need predictable, tested versions
- Require clear upgrade paths
- Must maintain security and stability

### Bundling Strategy

**With GitLab Releases:**
- Tool schemas bundled as part of GitLab omnibus package
- Client packages pre-installed with relevant services
- No additional deployment required
- Version tied to GitLab version (e.g., GitLab 17.5 includes tool-schemas 2025.03.0)

**Version Pinning:**
```ruby
# In GitLab Rails Gemfile.lock
gitlab-tool-schemas (2025.03.0)
```

### Update Mechanism

1. **Regular Updates**: Tool schemas updated with GitLab minor/patch releases
2. **Security Updates**: Critical fixes backported to supported versions
3. **Major Changes**: Only in major GitLab versions to avoid surprises

### Safety Guarantees

- **No External Service Dependencies**: All tool schemas embedded locally
- **Backward Compatibility**: Old tool versions maintained within supported GitLab versions
- **Tested Combinations**: Each GitLab release tested with specific tool-schema version
- **Offline Operation**: No runtime dependencies on external registries

### Migration Path for Self-Managed

When GitLab updates tool schemas:
1. New GitLab version includes updated tool-schemas package
2. Existing tools continue working (backward compatibility)
3. New tools/versions become available automatically
4. Admin can review changes in release notes
5. No manual intervention required

**Example Upgrade Flow:**
```
GitLab 17.4 → GitLab 17.5
└── tool-schemas 2025.02.0 → tool-schemas 2025.03.0
    ├── gitlab_issue_create v1.0.0 → v1.1.0 (backward compatible)
    ├── gitlab_mr_create v2.0.0 (new tool added)
    └── gitlab_project_search v1.0.0 (unchanged)
```

## AI Tools Committee

### Composition

- 3-5 AI/ML engineers with LLM expertise
- 1-2 representatives from MCP server team
- 1 representative from DWS team
- Rotating members to prevent bottlenecks

### Responsibilities

- Review all new tool schemas
- Evaluate changes to existing tools
- Maintain tool design guidelines
- Approve breaking changes
- Monitor routing performance trends
- Curate best practices documentation

### Review SLA

- New tools: 3 business days for initial review
- Minor updates: 1 business day
- Breaking changes: 5 business days
- Critical fixes: Same day

## Risk Assessment

### Technical Risks

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| **Schema Changes Break Implementations** | High | Medium | - Strict semantic versioning<br>- Automated compatibility tests<br>- Deprecation periods |
| **Routing Performance Regression** | Medium | Medium | - Mandatory routing evaluation<br>- Performance baselines<br>- Automated alerts |
| **Client Generation Failures** | Medium | Low | - Comprehensive generator tests<br>- Manual testing in CI<br>- Rollback capability |
| **Version Conflicts Across Services** | Medium | Medium | - Clear version pinning strategy<br>- Compatibility matrix<br>- Integration tests |
| **Bottleneck in Review Process** | Medium | Medium | - Dedicated committee<br>- Clear SLAs<br>- Automated preliminary checks |

### Organizational Risks

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| **Low Adoption by Developers** | High | Medium | - Comprehensive documentation<br>- Training sessions<br>- Clear value proposition |
| **Committee Availability** | Medium | Medium | - Multiple committee members<br>- Rotating responsibilities<br>- Escalation path |
| **Resistance to Process Overhead** | Medium | Medium | - Streamlined workflows<br>- Automation where possible<br>- Show quality improvements |
| **Knowledge Silos** | Medium | Low | - Documentation<br>- Onboarding materials<br>- Regular knowledge sharing |

### Self-Managed Deployment Risks

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| **Version Mismatch Issues** | High | Low | - Bundle with GitLab releases<br>- Tested combinations<br>- Clear upgrade docs |
| **Offline Environment Challenges** | Medium | Low | - No external dependencies<br>- Embedded schemas<br>- Local package registry |
| **Breaking Changes in Updates** | High | Low | - Strict backward compatibility<br>- Only in major versions<br>- Migration guides |

## Open Questions

### Language-Specific Considerations

**Question**: How should we handle language-specific features in generated clients?

**Options**:
1. Lowest common denominator approach (features available in all languages only)
2. Language-specific extensions with feature flags
3. Separate schema extensions for language-specific features

**Recommendation**: Start with option 1, evaluate need for extensions based on developer feedback.

---

**Question**: Should we generate type definitions (TypeScript, Python type hints, etc.) separately from runtime validation?

**Considerations**:
- Type definitions improve IDE support
- Adds complexity to generators
- May need language-specific configuration

---

### Evaluation Framework

**Question**: What metrics should we use to evaluate routing performance?

**Proposed Metrics**:
- Routing accuracy (correct tool selected)
- Confidence scores
- Latency impact
- False positive/negative rates

**Question**: Should routing evaluation be blocking or advisory in CI?

**Recommendation**: Start as advisory, move to blocking once baselines are stable.

---

### Schema Evolution

**Question**: Should we support schema transformations/migrations automatically?

**Use Case**: Renaming a parameter from `project_path` to `project_id`

**Options**:
1. Breaking change only (force major version)
2. Support both with transformation layer
3. Automatic parameter aliasing in specific cases

---

**Question**: How do we handle tools that need to be deprecated but are heavily used?

**Considerations**:
- Extended deprecation periods (12+ months)
- Migration tooling
- Usage analytics to understand impact

---

### Multi-Tenancy and Customization

**Question**: Should GitLab.com and self-managed be able to have different tool Registrys?

**Considerations**:
- Self-managed may need custom tools
- Security/compliance requirements may differ
- How to maintain core compatibility?

**Recommendation**: Single canonical Registry, with extension mechanism for custom tools (future work).

---

### Performance and Scale

**Question**: How many tool versions should we maintain simultaneously?

**Current Proposal**: Last 3 major versions per tool, all minor versions within those majors

**Question**: What's the maximum acceptable tool count before routing becomes problematic?

**Action Required**: Benchmark routing performance with varying tool Registry sizes

---

## Success Metrics

To evaluate the success of the Tool Registry implementation:

### Quality Metrics
- **Tool Routing Accuracy**: >90% correct tool selection on evaluation set
- **Schema Validation Pass Rate**: 100% of schemas pass validation before merge
- **Breaking Change Incidents**: <1 per quarter after stabilization

### Adoption Metrics
- **New Tool Creation Rate**: Track tools added per month
- **Schema Update Frequency**: Monitor iteration velocity
- **Developer Satisfaction**: Quarterly survey of tool developers (target: >4/5)

### Process Metrics
- **Review Turnaround Time**: <3 days median for new tools
- **CI Pipeline Success Rate**: >95% of MRs pass automated tests
- **Documentation Completeness**: 100% of tools have usage examples

### Impact Metrics
- **Reduced Tool Design Issues**: 80% reduction in tool-related bugs
- **Time to Production**: Measure tool development cycle time
- **Agent Performance**: Improved task completion rates using new tools

## Implementation Roadmap

### Phase 1: Foundation (Weeks 1-4)
- Set up tool-Registry repository structure
- Implement meta-schema and validation tests
- Create initial documentation framework
- Form AI Tools Committee

### Phase 2: Core Functionality (Weeks 5-8)
- Build client generators for Python, Ruby, Node.js
- Implement routing evaluation framework
- Set up CI/CD pipeline
- Migrate 5-10 existing tools as pilots

### Phase 3: Integration (Weeks 9-12)
- Integrate with GitLab Rails (MCP server)
- Integrate with AI Gateway
- Integrate with DWS
- Publish initial client packages

### Phase 4: Scaling (Weeks 13-16)
- Migrate remaining existing tools
- Onboard development teams
- Refine processes based on feedback
- Establish ongoing maintenance rhythm

### Phase 5: Self-Managed Support (Weeks 17-20)
- Bundle tool schemas with GitLab release
- Test upgrade scenarios
- Create self-managed documentation
- Validate offline operation

## Conclusion

The Tool Registry represents a strategic investment in the quality and scalability of GitLab's AI agent platform. By centralizing tool schemas, enforcing quality standards, and providing automated testing and generation capabilities, we can ensure that tools are consistently well-designed for LLM consumption while maintaining flexibility for implementation teams.

The proposed architecture balances control (through expert review and automated testing) with developer velocity (through automation and clear processes). For self-managed deployments, the bundled approach ensures predictability and safety without introducing new operational complexity.

Success will require commitment from multiple teams, clear communication of benefits, and ongoing iteration based on developer feedback. The phased implementation approach allows us to validate assumptions early and adjust course as needed.