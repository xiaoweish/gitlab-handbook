---
owning-stage: "~devops::tenant_scale"
title: 'Teams ADR-002: System Limits and Scale Thresholds'
status: accepted
creation-date: "2026-01-19"
authors: [ "@lohrc" ]
---

# ADR-002: System Limits and Scale Thresholds

## Context

Enterprise customers encounter performance degradation at specific scale thresholds. Understanding these limits is essential for designing the Teams architecture with appropriate constraints and guidance.

## GitLab Performance Thresholds

### Observed Scale Thresholds

| Scale Level | Observed Behavior | Technical Impact |
|-------------|-------------------|------------------|
| 1,000+ projects per group | Performance issues begin | Dashboard loading degrades |
| 1,500+ members per group | Instance becomes unresponsive with 500 errors | PostgreSQL max_user_connections exhausted |
| 2,000+ members per group | Significant performance degradation | Database connection pool failures |
| Groups with 100+ children | <7% of users affected | Navigation and permission calculation slowdowns |
| Hierarchy depth 8+ levels | <1% of users, severe issues | Database query timeouts, statement timeout errors |
| 25,000+ groups in organization | Dashboard and todo loading extremely slow | AuthorizedProjectsWorker SLO violations |

### API Rate Limits

| Endpoint | Limit | Impact |
|----------|-------|--------|
| DELETE /groups/:id/members | 60 requests/minute per group | Bulk removal operations throttled |
| GET /groups/:id/members/all | 200 requests/minute | Large group enumeration limited |
| API pagination | 50,000 record offset limit | Keyset pagination required beyond this |
| Member invitations (Free) | 20 per day | Growth limitations |
| Member invitations (Premium/Ultimate) | 50 per day | Still constraining for large onboarding |

### Error Messages at Scale

Users report these specific errors when hitting thresholds:
- "429 Too Many Requests" - rate limit exceeded
- "Error: User already has more than 'max_user_connections' active connections" - large group membership operations
- "500 Internal Server Error" - operations timing out with large groups
- "statement timeout error" - database query timeout for large hierarchies
- "Attempting to access IP restricted group" - misconfigured IP restrictions returning 404

## Hierarchy Usage Analysis

See [this internal document](https://docs.google.com/document/d/1ULYQ1oWAS9-E4v4KT_au3c1J0I0J1PUzn8N9EIubDtg/edit?tab=t.0#heading=h.k38xsvkpvwp).

## Industry Benchmarks

### Cross-Platform Architectural Constraints

Research across major DevOps and identity platforms reveals consistent patterns:

| Constraint Type | Typical Range | Architectural Reason |
|-----------------|---------------|---------------------|
| Hierarchy depth | 5-10 levels | Policy evaluation latency |
| Entities per container | 1,000-5,000 | Database query performance |
| Groups per principal (token) | 150-300 | Token size constraints |
| API requests | 500-1,000/minute | Rate limiting for stability |

### Platform-Specific Limits

**Identity Providers:**
- SAML tokens: 150 groups before overage claim
- JWT/OIDC tokens: 200 groups before overage claim
- Kerberos PAC: ~1,015 SIDs before login fails

**DevOps Platforms:**
- Teams per organization: 1,500-5,000 typical limits
- Area path depth: 14 levels maximum (5-10 recommended)
- Projects per organization: 1,000 (performance degrades at 300)
- Repository size: 4-250 GB depending on platform

**Cloud Infrastructure:**
- OU nesting depth: 5 levels (AWS)
- Folder nesting: 10 levels (GCP)
- Principals per policy: 250-1,500

### Critical Insight

Enterprise architects should design systems assuming they will hit practical performance thresholds at 20-30% of documented hard limits. The most impactful limits are often undocumented performance degradation points rather than hard caps.

## Decision

Based on this analysis, the Teams architecture should:

1. **Recommend group/project hierarchy depth of 5 or fewer levels** (aligns with majority of customer usage)
2. **Design for <1,000 members per team** (below 1,500 threshold causing errors)
3. **Limit direct children to <100 per parent** (beyond this affects some users with known issues)
4. **Support token size constraints** (design for 150-200 group awareness)
5. **Provide proactive warnings** before hitting thresholds rather than errors after

## Consequences

### Positive
- Teams architecture designed within proven performance boundaries
- Clear guidance for customers on recommended limits
- Proactive dashboard warnings prevent hitting hard limits
- Migration path to GitLab Dedicated for customers needing higher limits

### Negative
- Customers with needs beyond recommended limits require workarounds
- Some enterprise patterns may need restructuring

## Related Documents

- [Teams blueprint](../_index.md)
- [Internal research documentation on system limits](https://drive.google.com/file/d/1Gd8WPffzAipuGhJvbRMPOZgG8g8ClZL7/view?usp=drive_link)
