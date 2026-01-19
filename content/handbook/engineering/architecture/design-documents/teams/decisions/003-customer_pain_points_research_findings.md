---
owning-stage: "~devops::tenant_scale"
title: 'Teams ADR-003: Customer Pain Points and Research Findings'
status: accepted
creation-date: "2026-01-19"
authors: [ "@lohrc" ]
---

# ADR-003: Customer Pain Points and Research Findings

## Context

Customer research through interviews and support analysis reveals consistent patterns of pain points with GitLab's current access control model. This ADR documents these findings to substantiate the need for the Teams architecture.

## Research Methodology

Findings are based on:

- Customer interviews across enterprise deployments
- Support ticket analysis
- Internal GitLab employee interviews
- Analysis of existing feature requests and issues

## Key Pain Point Categories

### 1. Permission Management and Inheritance

**Synthesized findings:**

Customers consistently report that group inheritance and permission inheritance are confusing and difficult to predict. A common scenario involves project managers needing visibility into epics and issues at the group level, but granting guest access at the group level automatically propagates to all projects below - giving users access to repositories they should not see.

Security-conscious customers express significant concern about unintended code exposure. For companies whose core business depends on proprietary software, the risk of accidental access grants through inheritance is described as potentially catastrophic to their business.

**Specific issues identified:**

- Inheritance creates unexpected access levels with complex role interactions
- Confusion around how permissions propagate through groups and subgroups
- Cannot exclude inherited members from specific projects
- Submodule dependencies compound permission complexity
- No mechanism to grant planning visibility without granting code access

### 2. Organizational Structure Limitations

**Synthesized findings:**

Users report persistent confusion about the distinction between projects and groups from their first day using GitLab. The separation is not intuitive, and many users resort to checking URLs to understand their current context within the application.

Feature parity issues compound this confusion - capabilities available at the project level often differ from those at the group level, leading some users to describe the experience as working with "two separated platforms." Organizations with multiple top-level groups struggle to get unified enterprise-level visibility across their entire GitLab presence.

Customers who reorganize frequently (every 6-12 months is common) face repeated restructuring efforts because the group hierarchy conflates organizational structure with project organization.

**Specific issues identified:**

- Need for organizational modeling that does not impact project structure
- Frequent reorganizations require costly restructuring
- Difficulties representing matrix organizations or multiple reporting lines
- Two separate top-level groups prevent unified enterprise-level visibility
- Feature inconsistency between projects and groups creates confusion

### 3. Enterprise Scale Management

**Synthesized findings:**

Large enterprise deployments face significant challenges when organizational structure evolves organically without enforced standards. One representative example: an organization with 12,000 users, 180,000 projects, and 25,000 groups - with thousands of top-level groups created without consistent naming conventions or hierarchy.

These customers report that many GitLab features designed around hierarchical reporting become unusable because their structure does not match the assumptions built into the product. They cannot answer basic queries like "show me all Java projects in my area" and have had to build external tools for compliance scanning and cross-project reporting.

The administrative burden is substantial - teams of 15+ administrators manage instances with manual processes for permissions, compliance reporting, and user lifecycle management.

**Specific issues identified:**

- Cannot leverage built-in reporting and analytics features
- Manual correlation required between business applications and repositories
- No connection between asset management systems and code repositories
- External tools required for compliance scanning
- Frequent reorganizations make org-based structure impractical

### 4. Audit and Compliance Gaps

**Synthesized findings:**

Transparency and auditability emerge as primary concerns for enterprise customers. Administrators report difficulty tracking who has access to what, with ex-employees sometimes appearing in project member lists despite having access disabled at higher levels in the hierarchy.

Over-provisioning is common due to lack of granular roles. A frequently cited example: release managers who only need to trigger deployments must be granted developer-level access because no deployment-specific role exists. This violates the principle of least privilege and creates compliance concerns.

Cross-project visibility is limited - project maintainers operate in silos without visibility into permission structures of related projects, creating inconsistencies and potential security gaps.

**Specific issues identified:**

- Limited visibility into user activities across thousands of projects
- No automated tools for periodic access reviews
- Release managers require excessive access for deployment tasks
- Terminated employee cleanup is manual across all projects
- No centralized permission reporting for audits

### 5. Member Management System Fragmentation

Analysis of existing issues reveals systemic problems in the membership system:

**Visibility crisis:**

- Members overview cannot clearly show all members and their sources (direct invite, group inheritance, project sharing)
- Multiple invitation sources create confusion about which is active
- Nested group sharing creates invisible access - users from shared groups do not appear in project member lists
- Administrators cannot determine why a user has a particular role

**Permission calculation opacity:**

- Max-role calculation is unexplained to users
- No transparency about permission sources
- Users cannot understand if role comes from inheritance, direct invite, or sharing
- "Select a role" UI suggests choice when result is actually calculated

**Scalability failures:**

- 500 errors reported on member-heavy pages (1,500+ members)
- API calls fail for large namespaces
- N+1 query problems when checking guest access
- Members table contains duplicates creating data integrity issues

**Broken workflows:**

- Cannot change a member's role directly; must re-invite
- Request access withdrawal accidentally removes existing access
- Invited members do not appear in group search
- Pagination missing on groups list causing performance issues

## Patterns Across Research

### Work, Code, and People Are Organized Differently

Research reveals fundamental misalignment between how organizations work and how GitLab structures access:

**People organization:**

- Hierarchical org structures
- Matrix-like team membership (functional expertise plus project/cross-functional membership)
- Changes frequently with reorganizations

**Work organization:**

- Spread across multiple tools and communication channels
- Often hierarchical but also horizontal and flow-based
- Epics to stories to tasks do NOT map to groups to projects
- Process-oriented rather than container-oriented

**Code organization:**

- Less hierarchical except for permissions
- Repos and pipelines "owned" by teams, not always matching project structure
- Organic and evolving rather than strictly planned

### The Empty Groups Signal

~15~% of groups are empty (contain no projects), used purely for team member management. This directly validates the need for a separate Teams entity purpose-built for user management rather than overloading the Group concept.

### Security as Primary Driver

Multiple customers cited security concerns as their primary driver for access control improvements:

- Code exposure risk is existential for software companies
- Security concerns are the main barrier to SaaS migration for some customers
- IT departments maintain strict control over infrastructure due to compliance requirements
- Regulated industries require governance controls that current model cannot enforce

### Product-Centric vs Team-Centric Organization

Customers note that products and product groups are more stable than team structures, making them better anchors for organizational hierarchy. However, GitLab's current model ties user management to the same hierarchy as project organization, forcing a choice between optimizing for people or for code.

## Decision

Customer research substantiates the need for:

1. **Clear separation** between user management (Teams) and project organization (Groups)
2. **Visible inheritance** with audit trails showing exactly why access exists
3. **Break inheritance capability** for child resources to deviate from parent patterns
4. **Simplified permission model** reducing cognitive load
5. **Enterprise-scale management** tools for bulk operations and compliance
6. **Granular roles** for specific functions (deployment, planning) without over-provisioning

## Consequences

### Positive

- Architecture aligned with actual customer organizational patterns
- Addresses documented, repeated pain points
- Reduces support burden from inheritance confusion
- Enables compliance and audit requirements
- Provides foundation for enterprise-scale management

### Negative

- Transition period requires customer education
- Some existing workarounds will need updating
- Documentation must address both legacy and new patterns

## Related Documents

- [Teams blueprint](../_index.md)
- [ADR-001: Permission Model Complexity Analysis](001-permission_model_complexity_analysis.md)
