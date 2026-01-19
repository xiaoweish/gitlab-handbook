---
owning-stage: "~devops::tenant_scale"
title: 'Teams ADR-005: Permission Model Simplification'
status: accepted
creation-date: "2026-01-19"
authors: [ "@lohrc" ]
---

# ADR-005: Permission Model Simplification

## Context

GitLab's permission system has accumulated 52+ settings that modify base RBAC behavior, creating unpredictable interactions. The Planner role specifically violates the additive inheritance model, causing permission loss when users move down the hierarchy. This ADR proposes a three-layer permission model to address these issues.

## Problem Statement

### Current Permission Model

```
Guest (10) → Planner (15) → Reporter (20) → Developer (30) → Maintainer (40) → Owner (50)
```

The numbered access level system enforces that higher numbers must be supersets of lower numbers. But this breaks with Planner:

- Planner (15) has "delete issues" permission
- Developer (30) does NOT have "delete issues" permission
- User with Planner at parent + Developer at child loses issue deletion capability

This violates the fundamental principle that permissions should only grow as access level increases.

### Current Workarounds

Users and administrators employ problematic workarounds:

- Assigning multiple roles at the same level (Planner + Developer)
- Creating custom roles to combine needed permissions
- Avoiding Planner entirely due to inheritance confusion
- Manually tracking which users need permission re-grants after role changes

## Proposed Solution

### Three-Layer Permission Model

**Layer 1: Core Base Roles (simplified from 6 to 4)**

| Current Role | New Role | Migration Path |
|--------------|----------|----------------|
| Guest | Viewer | Direct mapping |
| Planner | Viewer + Planner modifier | Convert to modifier pattern |
| Reporter | Viewer | Consolidate read-only roles |
| Developer | Contributor | Direct mapping |
| Maintainer | Maintainer | No change |
| Owner | Owner | No change |

**Rationale for consolidation:**
- Guest and Reporter have overlapping read permissions with minor differences
- Planner's unique permissions do not fit the hierarchical model
- 4 roles provide clearer mental model while covering all use cases

**Layer 2: Permission Modifiers**

Permission modifiers are additive permission sets that augment base roles without breaking inheritance:

```yaml
permission_modifiers:
  planner:
    description: "Planning and coordination permissions"
    permissions:
      - create_issue
      - update_issue  
      - delete_issue
      - manage_labels
      - manage_milestones
      - view_roadmaps
    compatible_with: [viewer, contributor, maintainer]
    
  security_manager:
    description: "Security-specific permissions"
    permissions:
      - manage_security_policies
      - view_vulnerabilities
      - dismiss_vulnerabilities
      - manage_compliance_frameworks
    compatible_with: [viewer, contributor, maintainer]
    
  auditor:
    description: "Audit and compliance read access"
    permissions:
      - read_audit_events
      - export_audit_reports
      - view_all_resources
    compatible_with: [viewer]
```

**Key principle**: Modifiers are always additive. A user's effective permissions = base role permissions + all modifier permissions. Modifiers never remove permissions.

**Layer 3: Teams with Proper Inheritance**

Teams become the mechanism for assigning users with base role + modifiers:

```ruby
class TeamMembership
  belongs_to :team
  belongs_to :user
  
  # Base role (required)
  enum base_role: {
    viewer: 0,
    contributor: 1, 
    maintainer: 2,
    owner: 3
  }
  
  # Permission modifiers (optional, multiple allowed)
  has_many :permission_modifiers
  
  def effective_permissions
    base_role_permissions + permission_modifiers.flat_map(&:permissions)
  end
end
```

### Fixed Inheritance Behavior

**Current broken behavior:**

```
Parent Group: User has Planner (15)
└── Child Project: User assigned Developer (30)
    Result: User gets Developer only (loses Planner permissions) ❌
```

**Fixed behavior with modifiers:**

```
Parent Group: User has Viewer + Planner modifier
└── Child Project: User assigned Contributor
    Result: User gets Contributor + Planner modifier (union of permissions) ✓
```

### Settings Consolidation

The 52+ permission-modifying settings should be consolidated:

**Move to Organization level:**

- Default role for new members
- Allowed email domains
- IP restrictions
- 2FA requirements

**Convert to permission modifiers:**

- Planner as standalone role
- Security Manager role
- Custom roles with specific bases

**Consolidate overlapping systems:**

| Current (Multiple Systems) | Simplified (Single System) |
|---------------------------|---------------------------|
| RBAC + Settings overrides + Approval rules | Base roles + Modifiers + Organization policies |
| Visibility settings + Authentication layers | Organization boundaries only |
| Custom roles + Special roles (Planner) | Modifiers that extend base roles |

**Target**: Reduce from 52+ settings to approximately 15 core settings.

## Implementation Approach

### Phase 1: Foundation (Months 1-6)

1. Implement permission modifier system
2. Convert Planner to modifier pattern
3. Deploy compatibility layer maintaining existing behavior
4. Implement union logic for inheritance

**Critical milestone**: Planner inheritance bug fixed in production by month 6.

### Phase 2: Coexistence (Months 7-12)

1. Deploy modifier system for Security Manager role
2. Begin consolidating Reporter into Viewer
3. Shadow permission system validates modifier-based calculations
4. Beta program with Planner-using organizations

### Phase 3: Broad Migration (Months 13-24)

1. Deprecate numbered access levels in new code
2. All new features use role + modifier pattern
3. Settings consolidation to ~15 core settings
4. GA release with full modifier support

### Phase 4: Completion (Months 25-36)

1. 4 base roles + 8-10 standard modifiers
2. No numbered access levels in permission checks
3. Teams as sole mechanism for user management
4. Groups purely for resource organization

## Migration Strategy for Existing Planner Users

### Automated Migration

```ruby
class PlannerMigration
  def migrate!
    Member.where(access_level: PLANNER_ACCESS_LEVEL).find_each do |member|
      base_role = analyze_actual_usage(member)
      
      TeamMembership.create!(
        user: member.user,
        team: find_or_create_team(member.source),
        base_role: base_role,
        permission_modifiers: ['planner']
      )
      
      member.update!(migration_status: 'migrated_to_team')
    end
  end
  
  private
  
  def analyze_actual_usage(member)
    if user_has_committed_code?(member.user)
      :contributor
    else
      :viewer
    end
  end
end
```

## Rollback Plan

1. **Feature flags for each change:**
   - `:planner_modifier` - Controls Planner conversion
   - `:permission_modifiers` - Controls entire modifier system
   - `:simplified_roles` - Controls 6 to 4 role consolidation

2. **Dual-write period:**
   - Write to both old and new permission systems
   - Compare results in background jobs
   - Alert on mismatches before switching reads

3. **Gradual rollout:**
   - Start with internal dogfooding
   - Then beta customers not using Planner
   - Then customers using Planner
   - Finally GA

## Decision

Implement the three-layer permission model with:

1. 4 core base roles (Viewer, Contributor, Maintainer, Owner)
2. Permission modifiers for capabilities that do not fit hierarchy (Planner, Security Manager, Auditor)
3. Teams as the mechanism for assigning role + modifier combinations

## Consequences

### Positive

- Fixes Planner inheritance bug affecting unknown number of users
- Establishes pattern preventing future inheritance violations
- Simplifies mental model from 6 roles to 4 roles + modifiers
- Reduces support burden from permission confusion
- Provides template for Security Manager and future roles

### Negative

- Migration effort for existing Planner users (automated)
- Documentation updates required
- Transition period complexity

### Investment

Estimated 2-3 engineer-months to fix Planner via modifier pattern, with ongoing investment for full simplification over 2-3 years.

## Related Documents

- [Teams blueprint](../_index.md)
- [ADR-001: Permission Model Complexity Analysis](001-permission_model_complexity_analysis.md)
- [ADR-004: Hybrid vs Restructuring Approach](004-hubrid_vs_restructuring_approach.md)
