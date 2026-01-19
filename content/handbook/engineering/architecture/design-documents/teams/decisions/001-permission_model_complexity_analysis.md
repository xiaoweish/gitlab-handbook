---
owning-stage: "~devops::tenant_scale"
title: 'Teams ADR-001: Permission Model Complexity Analysis'
status: accepted
creation-date: "2026-01-19"
authors: [ "@lohrc" ]
---

# ADR-001: Permission Model Complexity Analysis

## Context

GitLab's permission system has evolved over many years, accumulating complexity that creates significant challenges for users and administrators. This ADR documents the analysis of the current permission model's problems to substantiate the need for architectural change.

## Current State

### Multiple Overlapping Permission Systems

GitLab currently operates with at least 6 different permission systems simultaneously:

1. **Base RBAC Model**: Guest, Reporter, Developer, Maintainer, Owner, Admin
2. **Custom roles**: 40+ specific permissions that can be combined
3. **Settings-based overrides**: 52+ settings that modify base permissions
4. **Visibility system**: Private/Internal/Public at multiple levels
5. **Authentication/security layer**: 2FA, SAML, OAuth adding access barriers
6. **Approval/cap systems**: User caps, seat controls, role promotion approvals

### Permission Conflict Analysis

A single permission (such as "Create Project") can be affected by 5+ different settings, each modifying it in contradictory ways. Some settings expand permissions while others restrict them, creating an unpredictable system where users cannot form a mental model of what they are allowed to do.

**Permission Exception Matrix findings:**

- Settings can expand, restrict, block, or modify standard behavior with no consistent pattern
- No clear hierarchy or precedence rules exist
- A single user action can be blocked by up to 6 different settings at different levels
- Users have no visibility into which layer is causing a block

### The Planner Role Problem

The Planner role (access level 15) exemplifies fundamental architectural problems:

**Position in hierarchy:**

```
Guest (10) → Planner (15) → Reporter (20) → Developer (30) → Maintainer (40) → Owner (50)
```

**The inheritance violation:**

Planner has unique permissions like "delete issues" that are NOT included in Developer (30) or even Maintainer (40) roles. This violates the concentric permission model where higher access levels should be supersets of lower levels.

**Consequences:**

- Permission loss when moving down hierarchy: User with Planner at parent + Developer at child loses Planner-specific permissions
- Current workaround is assigning multiple roles at the same level (Planner + Developer), which is hacky and confusing
- Breaks the fundamental "permissions only grow" principle

**Root cause:**

The numbered access level system enforces that higher numbers must be supersets of lower numbers. But Planner proves this does not work for all organizational needs. As internal documentation states: "roles like Planner should not have been implemented as a default role before we refactor the logic to treat default roles as just buckets of permissions."

### Inconsistent Sharing Behavior

Group sharing exhibits fundamentally different inheritance patterns depending on target:

| Sharing Scenario | Members Included | Architectural Reason |
|------------------|------------------|---------------------|
| Group shared with Group | Direct members only | By design in membership inheritance |
| Group shared with Project | Direct + inherited members | Different code path |

This inconsistency:

- Violates user mental models
- Creates security risks through unexpected access
- Has no workaround (fundamental architectural constraint)
- Causes administrators to create redundant group structures

### Settings Consolidation Analysis

Current settings that modify permission behavior fall into several categories:

**Settings that should move to Organization level:**

- Default role for new members
- Allowed email domains
- IP restrictions
- 2FA requirements

**Settings that should become permission modifiers:**

- Planner as standalone role
- Security Manager role
- Custom role with specific base

**Settings that create conflicts:**

- Visibility settings + authentication layers
- RBAC + settings overrides + approval rules
- Custom roles + special roles (Planner)

## Decision

The permission model complexity substantiates the need for:

1. **Teams architecture** to separate user management from resource organization
2. **Permission modifier system** to handle roles that do not fit the hierarchical model
3. **Settings consolidation** to reduce the 52+ settings to approximately 15 core settings
4. **Clear inheritance patterns** that users can predict and audit

## Consequences

### Positive

- Users can form accurate mental models of permission behavior
- Administrators can predict inheritance outcomes
- Audit trails become meaningful when permission sources are clear
- Support burden decreases as complexity decreases

### Negative

- Migration effort required for existing Planner users
- Documentation and training updates needed
- Potential short-term confusion during transition

## Related Documents

- [Teams blueprint](../_index.md)
- [ADR-005: Permission Model Simplification](005-permission_model_simplification.md)
