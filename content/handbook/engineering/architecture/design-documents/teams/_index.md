---
# This is the title of your design document. Keep it short, simple, and descriptive. A
# good title can help communicate what the design document is and should be considered
# as part of any review.
title: Teams
status: proposed
creation-date: "2025-12-09"
authors: [ "@lohrc" ]
dris: [ "@lohrc" ]
owning-stage: "~devops::tenant scale"
participating-stages: []
# Hides this page in the left sidebar. Recommended so we don't pollute it.
toc_hide: true
---

## Summary

GitLab's current access control model conflates user management with project organization through the dual-purpose nature of groups. While the upcoming [Organizations](../organization/_index.md) will provide customer isolation and address some enterprise-scale challenges, it does not resolve the fundamental dual-purpose nature of groups within each Organization. This creates significant challenges for enterprise customers who need to separate organizational structure from resource management while maintaining security and compliance requirements within their customer boundaries.

This blueprint defines the architectural requirements for a Teams-based access control system that operates within Organization boundaries, separates user management from project organization, addresses critical customer pain points, and positions GitLab competitively in the enterprise DevOps market.

The Teams architecture introduces a distinct entity for managing users' access to groups and projects within Organizations, providing clearer mental models, better inheritance behavior, and reduced administrative overhead. This separation addresses [the #1 vulnerability in the OWASP Top 10 (Broken Access Control)](https://owasp.org/Top10/A01_2021-Broken_Access_Control/) while reducing the cognitive load for users of the current system.

## Motivation

### Current State Analysis

In GitLab, groups serve dual purposes that create inherent tension:

1. **Project organization**: Hierarchical structure for managing code, issues, and CI/CD resources
2. **User management**: Organizing people and controlling access to resources

While the upcoming Organizations feature will provide customer isolation and address some enterprise-scale challenges, it does not resolve the fundamental dual-purpose nature of groups within each Organization. Organizations will contain groups, but those groups will still face the same access management and organizational modeling challenges that exist today.

This dual nature creates several critical problems identified through customer research and competitive analysis. For detailed analysis of these problems, see:

- [ADR-001: Permission Model Complexity Analysis](./decisions/001-permission_model_complexity_analysis.md)
- [ADR-002: System Limits and Scale Thresholds](./decisions/002-system_limits_and_scale_thresholds.md)
- [ADR-003: Customer Pain Points and Research Findings](./decisions/003-customer_pain_points_research_findings.md)

**Permission management complexity**: GitLab's permission system has accumulated significant technical debt with [52+ settings modifying base RBAC behavior](https://docs.google.com/document/d/1mqoPpKJfpBSfn1U-B2vrEpOz5dMOPYj7tqOYvaAf9TA/edit?tab=t.0#heading=h.h4ftx8v2qsou) and [6 different permission systems operating simultaneously](https://docs.google.com/document/d/1ULYQ1oWAS9-E4v4KT_au3c1J0I0J1PUzn8N9EIubDtg/edit?usp=drive_link). This creates an environment where a single permission can be affected by multiple settings in contradictory ways, making it impossible for users to form a reliable mental model.

**Broken inheritance model**: The Planner role exemplifies fundamental architectural problems. It violates the core additive inheritance principle by having unique permissions not included in higher roles, causing users to lose permissions when moving down the hierarchy.

**Inconsistent sharing behavior**: Group sharing exhibits different inheritance patterns depending on the target. This inconsistency violates user mental models and creates security risks with no current workaround.

**Scale limitations**: Performance degrades predictably at specific thresholds: 1,500+ members per group causes system unresponsiveness, groups with 100+ children affect 6.4% of customers, and hierarchy depths beyond 8 levels cause database timeouts.

### Hierarchy Usage Patterns

[Analysis of actual customer usage](https://docs.google.com/document/d/1ULYQ1oWAS9-E4v4KT_au3c1J0I0J1PUzn8N9EIubDtg/edit?usp=drive_link) informs system design constraints:

- The majority of customers use 5 or fewer hierarchy levels
- Almost none exceed 8 levels
- Median depth is just 2 levels
- Most groups have 25 or fewer direct children
- Roughly 15% of groups are empty, used purely for team member management

This data reveals that most customers naturally prefer shallow hierarchies. The roughly 15% of empty groups specifically indicates customers creating groups solely for user management, precisely the use case Teams will address with a purpose-built entity.

### Relationship to Organizations

The Teams architecture operates within the [Organization](../organization/_index.md) framework currently under development. While Organizations provide customer isolation and administrative boundaries, they do not solve the fundamental access management challenges within each customer's boundary.

Teams complement Organizations by providing the "who does the work" layer while Organizations provide the "customer isolation" layer, enabling cross-group collaboration within customer boundaries without breaking isolation between customers.

### Industry Context

Research across the DevOps landscape reveals that access management inefficiencies cost US companies approximately $61 billion annually, with 94% of applications showing some form of broken access control. Major platforms have implemented sophisticated approaches including team-based hierarchical models, organizational structure separation, and clear patterns between permanent and temporary access mechanisms.

Cross-platform research confirms architectural constraints are universal: hard limits at 5-10 levels of hierarchy depth, 1,000-5,000 entities per container, and 150-300 groups per principal for token-based systems.

## Goals

### Primary Goals

1. **Separate user management from project organization within Organizations**
   - Create a distinct Teams entity that represents organizational structure
   - Enable independent evolution of user hierarchies and project hierarchies
   - Support enterprise identity integration without impacting project structure
   - Provide clear conceptual separation that aligns with user mental models

2. **Improve permission inheritance and simplify the permission model**
   - Eliminate inconsistent sharing behavior between group-to-group and group-to-project scenarios
   - Make permission inheritance visible and auditable
   - Provide "break inheritance" capabilities with clear impact warnings
   - Reduce the 52+ permission-modifying settings to a manageable set
   - Address the Planner role inheritance violation through a permission modifier pattern

3. **Address enterprise scale requirements**
   - Support Organizations with 10,000+ users and thousands of projects
   - Design for performance thresholds: <1,000 members per team, <100 teams per hierarchy level, 5 or fewer hierarchy levels
   - Provide comprehensive audit trails for compliance (NIST 800-53, ISO 27001, SOX)
   - Enable bulk operations for administrative efficiency

4. **Enable cross-functional program management**
   - Support cross-functional work views across multiple groups/projects
   - Provide program-level dashboards for team work visibility
   - Enable resource planning and delivery tracking

### Secondary Goals

1. **Enable advanced access patterns** including just-in-time access, service account management, and temporary permission elevation
2. **Improve developer experience** through API-first design, workflow integration, and self-service access requests

### Non-Goals

1. **Replacement of groups**: Teams complement groups; groups continue providing namespace management and project organization
2. **Replacement of existing permission systems**: Teams provide organizational structure for applying existing permission models
3. **Immediate disruption of existing workflows**: Current functionality must remain fully supported with explicit migration paths
4. **Over-engineering organizational complexity**: Focus on common patterns rather than edge cases

## Proposal

### Architectural Approach

After evaluating alternatives (see [ADR-004: Hybrid vs Restructuring Approach](./decisions/004-hubrid_vs_restructuring_approach.md)), the recommended approach implements Teams as a complementary layer within Organizations:

- **Organizations** = Customer isolation boundary
- **Groups** = Where work lives (namespace management, project organization)
- **Teams** = Who does the work (user management, access control)

This hybrid approach:

- Maintains backwards compatibility while solving immediate problems
- Represents a "two-way door" decision enabling evolution based on real usage data
- Aligns with successful approaches taken by other major platforms

### Permission Model Simplification

The proposal introduces a three-layer permission model (see [ADR-005: Permission Model Simplification](./decisions/005-permission_model_simplification.md)):

**Layer 1: Core Base Roles** (simplified from 6 to 4)

- Current: Guest, Planner, Reporter, Developer, Maintainer, Owner
- Proposed: Viewer, Contributor, Maintainer, Owner

**Layer 2: Permission Modifiers**

Additive permission sets that augment base roles without breaking inheritance:

- Planner modifier: Planning permissions (issues, milestones, roadmaps)
- Security Manager modifier: Security scanning and policy permissions
- Auditor modifier: Compliance and audit trail access

**Layer 3: Teams with Proper Inheritance**

Teams become the mechanism for assigning users with base role + modifiers, providing consistent inheritance patterns.

### Integration with Existing Systems

**Roles**: Teams complement the existing roles system. Roles define what users can do; Teams define which users should have access and how that access is organized.

**Organizations**: Teams operate entirely within Organization boundaries, never crossing customer isolation. Organization owners have full administrative control over Teams.

**Groups and Projects**: Groups continue providing namespace management and settings inheritance. Teams provide the access management layer. Projects remain accessible through both Group hierarchy and Team membership.

## Success Criteria

### Quantitative Metrics

| Category | Metric | Target |
|----------|--------|--------|
| Performance | Permission resolution time | <2 seconds for 10,000+ users |
| Performance | Permission calculation (modifier users) | <50ms |
| Scale | Teams and projects supported | 1,000+ each without degradation |
| Efficiency | Time-to-grant-access | <5 minutes |
| Support | Inheritance-related tickets | 50% reduction |
| Simplification | Permission-modifying settings | Reduce from 52+ to ~15 |
| Compliance | Audit trail coverage | 100% of permission changes |

### Qualitative Metrics

- >80% of administrators correctly predict inheritance patterns in user research
- >70% developer satisfaction with access request experience
- Fortune 500 customers successfully implementing Teams architecture
- Sales team reporting Teams as competitive advantage

## Implementation Approach

### Phase 1: Foundation (Months 1-6)

- Implement permission modifier system
- Convert Planner to modifier pattern (fixing inheritance bug)
- Teams data model with modifier support
- Basic CRUD operations for Teams

### Phase 2: Coexistence and Migration (Months 7-12)

- Teams support base role + multiple modifiers
- Migration tool for Planner users to Teams
- Shadow permission system validates calculations
- Beta program with focus on Planner-using organizations

### Phase 3: Broad Migration (Months 13-24)

- Deprecate numbered access levels in new code
- All new features use role + modifier pattern
- Settings consolidation (52+ to ~15)
- GA release with full modifier support

### Phase 4: Completion (Months 25-36)

- 4 base roles + 8-10 standard modifiers
- No numbered access levels in permission checks
- Teams as primary mechanism for user management
- Groups purely for resource organization

## Foundation for Future Capabilities

The Teams and Organizations architecture establishes foundations for addressing broader enterprise challenges around metadata management, to be detailed in a future blueprint.

Customer research reveals organizations struggle with managing metadata (labels, milestones, templates, compliance frameworks) across large deployments. The architectural separation provided by Teams and Organizations enables:

- **Organizations as metadata boundaries**: Metadata policies defined at Organization level and inherited throughout the hierarchy
- **Teams as metadata ownership**: Natural ownership boundaries for metadata governance
- **Separation enables flexibility**: Metadata organized independently of organizational structure
- **Foundation for collections**: Team entity provides a model for groupings independent of physical hierarchy

## Dependencies

### Internal Dependencies

- Organization framework (isolation, user management, audit trails)
- Feature integration across all DevOps stages

### External Dependencies

- LDAP/SAML/OIDC integration for team membership
- Token size awareness (150-200 group limit constraints)

### Migration Requirements

- Automated conversion tools for group-based to team-based access
- One-click conversion for empty user management groups (roughly 15 of groups)
- 2-3 year coexistence period for gradual adoption
- Rollback capabilities throughout transition

## Risks and Mitigations

| Risk | Mitigation |
|------|------------|
| Performance degradation at scale | Design for documented thresholds; comprehensive caching; phased rollout with monitoring |
| Migration errors affecting access | Dual-write period comparing old/new calculations; extensive automated testing; rollback capabilities |
| Customer disruption | 2-3 year coexistence; opt-in adoption; comprehensive documentation and training |
| Security vulnerabilities | Security review of inheritance patterns; comprehensive audit logging; feature flags for gradual rollout |

## Open Questions

1. How should Teams spanning multiple groups handle different visibility levels?
1. Should Teams be flat or hierarchical?
1. How should roles assigned to Teams interact with roles assigned directly to users during the transition period?

## Related ADRs

- [ADR-001: Permission Model Complexity Analysis](decisions/001-permission_model_complexity_analysis.md)
- [ADR-002: System Limits and Scale Thresholds](decisions/002-system_limits_and_scale_thresholds.md)
- [ADR-003: Customer Pain Points and Research Findings](decisions/003-customer_pain_points_research_findings.md)
- [ADR-004: Hybrid vs Restructuring Approach](decisions/004-hubrid_vs_restructuring_approach.md)
- [ADR-005: Permission Model Simplification](decisions/005-permission_model_simplification.md)
