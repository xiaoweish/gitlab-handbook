---
owning-stage: "~devops::tenant_scale"
title: 'Teams ADR-004: Hybrid vs Restructuring Approach'
status: accepted
creation-date: "2026-01-19"
authors: [ "@lohrc" ]
---

# ADR-004: Hybrid vs Restructuring Approach

## Context

During the design of the Teams architecture, significant discussion emerged about whether to pursue radical architectural restructuring (flattening GitLab's hierarchy entirely) versus a more incremental hybrid approach. This ADR documents the decision rationale.

## Options Considered

### Option 1: Enhance Current Group Model

**Approach:** Improve existing groups to better separate user management concerns through enhanced sharing options and visibility improvements.

**Pros:**
- Minimal disruption to existing customers and workflows
- Leverages existing user familiarity with group concepts
- Lower development and migration costs
- Maintains current API compatibility

**Cons:**
- Does not address fundamental dual-purpose nature of groups
- Inheritance inconsistencies would persist (architectural constraint)
- Limited ability to implement enterprise-scale requirements
- Does not provide clear separation for compliance frameworks
- Cannot fix the Planner role inheritance violation without deeper changes
- May not be sufficient to compete with evolved industry offerings

### Option 2: Complete Architectural Restructuring (Flat Structure)

**Approach:** Eliminate groups entirely within Organizations, implementing a flat structure with specialized systems for Access, Settings, Aggregation, Features, and Relationships.

**Pros:**
- Maximum architectural flexibility and clean separation of concerns
- Eliminate all inheritance complexity
- Align with theoretical ideals about system design
- Could provide ultimate solution to dual-purpose problems

**Cons:**
- **Engineering complexity**: Would require rewriting vast portions of permission-related code
- **Performance concerns**: Removing hierarchical inheritance could significantly impact permission lookup performance
- **Migration risk**: Enterprises have already built implementations around group hierarchies
- **Namespace collisions**: Flat structures reduce available naming cardinality significantly
- **Enterprise disruption**: Many organizations use group boundaries for SOX/GDPR compliance
- **API compatibility**: Would break thousands of existing integrations and CI/CD pipelines
- **One-way door**: Irreversible decision with significant risk if the approach proves problematic

### Option 3: Teams as Hybrid Solution (Recommended)

**Approach:** Implement Teams as a complementary layer within Organizations that provides access management and work coordination while preserving groups for organizational hierarchy.

**Pros:**
- **Two-way door decision**: Can gather customer feedback and evolve based on real usage data rather than theoretical models
- **Backwards compatibility**: Preserves existing workflows and integrations
- **Clear mental models**: Organizations = "Customer isolation", Groups = "Where work lives", Teams = "Who does the work"
- **Engineering feasibility**: Builds on existing architecture rather than requiring complete rewrite
- **Customer value**: Addresses immediate pain points while enabling future evolution
- **Industry validation**: Aligns with successful approaches taken by other major platforms

**Cons:**
- More complex than pure flat structure in some theoretical aspects
- Requires careful design to avoid adding confusion
- May not address every edge case in complex organizational structures

## Decision

**Selected: Option 3 - Teams as Hybrid Solution**

The hybrid approach is selected because:

1. **Risk management**: It represents a "two-way door" decision. If Teams prove problematic, we can adjust. A complete restructuring would be irreversible.

2. **Customer continuity**: 100,000+ organizations have built processes around the current model. A complete restructuring would create massive disruption.

3. **Industry validation**: Since 2023, major platforms have successfully implemented Teams as complementary layers rather than replacing existing organizational structures.

4. **Engineering pragmatism**: Building Teams alongside groups is achievable with current resources. Complete restructuring would require years and significant risk.

5. **Incremental value**: Teams can deliver customer value in Phase 1 while the complete vision evolves over 2-3 years.

## Architectural Principles

The hybrid approach establishes clear separation of concerns:

| Entity | Purpose | Examples |
|--------|---------|----------|
| Organization | Customer isolation boundary | Enterprise X's complete GitLab presence |
| Group | Where work lives (namespace, project organization) | /enterprise-x/platform/backend |
| Team | Who does the work (user management, access control) | "Backend Engineers", "Platform Team" |
| Project | Where code lives | /enterprise-x/platform/backend/api-service |

### Inheritance Model

**Groups**: Continue hierarchical namespace inheritance for settings and project organization.

**Teams**: Introduce controlled inheritance with explicit options:
- "This level only"
- "This level and below"
- "This level and immediate children"

**Break inheritance**: Child resources can explicitly break inherited Team access with clear audit trail.

## Migration Strategy

### Coexistence Period (2-3 years)

Both group-based and team-based user management will be supported:
- No customer is forced to migrate
- New Organizations can start with Teams-first approach
- Existing customers can adopt incrementally

### Automated Migration Tools

- One-click conversion of empty groups (14.2% of groups) to Teams
- Migration wizard for complex group structures
- Validation tools ensuring permission equivalence
- Rollback capability within 30 days

### Feature Flags

```
:teams_enabled           - Master switch for Teams functionality
:teams_modifier_system   - Permission modifier pattern
:teams_inheritance       - Controlled inheritance options
:teams_migration_tools   - Automated migration capabilities
```

## Consequences

### Positive

- Customers get immediate value from Teams without disrupting existing workflows
- Architecture can evolve based on real usage patterns
- Maintains all existing integrations and automations
- Clear path for customers who want to adopt Teams incrementally
- Reduces risk of catastrophic migration failures

### Negative

- Dual systems increase some complexity during transition
- Documentation must cover both approaches
- Some customers may never migrate, requiring long-term maintenance of both patterns

### Risks and Mitigations

| Risk | Mitigation |
|------|------------|
| Confusion between Groups and Teams | Clear documentation, UI guidance, naming conventions |
| Performance impact of dual systems | Separate permission resolution paths, caching |
| Extended maintenance burden | Feature flags to eventually deprecate legacy patterns |
| Incomplete migration | Incentives for Teams adoption, deprecation timeline |

## Related Documents

- [Teams blueprint](../_index.md)
- [ADR-001: Permission Model Complexity Analysis](001-permission_model_complexity_analysis.md)
