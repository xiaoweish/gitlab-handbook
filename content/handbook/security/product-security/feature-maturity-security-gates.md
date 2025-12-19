---
title: "Feature Maturity Security Gates"
description: "Operational implementation guide for feature maturity security requirements"
---

## Overview

This page defines the operational security requirements and processes for features transitioning between maturity stages. These requirements operationalize the customer-facing [Development Stages Support Policy](https://docs.gitlab.com/policy/development_stages_support/).

**Document Relationship:**

- **Customer-facing policy** (docs.gitlab.com): What customers can expect from features at each maturity stage
- **This handbook page**: How GitLab teams evaluate, implement, and enforce those expectations

## Core Evaluation Framework

### The Incident Response Test

The primary evaluation tool for maturity readiness and true-blocking state is the **Incident Response Test**:

> **"If this feature were already at the target maturity level and this risk manifested, would we declare an incident and push an urgent fix?"**

**Application:**
- **If YES** → Blocking risk requiring resolution or exception approval
- **If NO** → Known limitation managed through standard prioritization

This test operationalizes "production-ready" using GitLab's existing incident severity framework rather than creating new evaluation criteria.

### Severity Mapping to Maturity Gates

| Incident Severity | Would Trigger Urgent Response? | Maturity Gate Impact |
|-------------------|--------------------------------|----------------------|
| **S1** (System down, data breach, critical security) | Yes - page on-call, emergency patch | **Blocking for Beta and GA** |
| **S2** (Major functionality broken, high-severity vuln) | Yes - urgent fix required | **Blocking for GA**, may accept for Beta with documented mitigation |
| **S3** (Workaround exists, moderate impact) | No - standard backlog | **Not blocking**, document as known limitation |
| **S4** (Minor bug, edge case) | No - low priority | **Not blocking**, standard backlog |

**Key principle:** If you would drop everything to patch it post-GA, fix it before GA or document why you're creating future incident work.

## Stage-Specific Requirements

### Experimental → Beta Transition

**Philosophy:** Experimental features prove concepts; Beta features build toward production readiness.

**Required for Beta (must have documented plans):**

#### 1. Security Release Process Plan

**What it is:** Documented approach for handling vulnerability disclosure without premature public exposure.

**Must include:**

- Where vulnerabilities will be tracked when identified
- Coordinated disclosure timeline and procedures
- Internal notification and escalation paths
- Adaption of [security patch development process](https://gitlab-org.gitlab.io/release/docs/general/security/engineer/) to the feature development process
- Customer communication approach

**Validation:** Product Security departmental review of documented plan

**Why this matters:** Even Beta features need a path to secure patching. The plan doesn't need to be operational yet, but teams must think through "how would we handle a security issue?" before broader deployment.

**Exception authority:** VP-level, Product Security, Product Management, and Engineering

**Common gap:** Teams focus on feature functionality without considering vulnerability response. This requirement forces proactive planning.

#### 2. Audit Logging Plan

**What it is:** Documented design for capturing security-relevant events.

**Must include:**

- Which events will be logged (authentication, authorization, data access, configuration changes)
- Log format and structure (JSON, structured logging standards)
- Retention requirements (minimum 90 days for SaaS, configurable for self-managed)
- Access mechanisms for security teams (API, query interface, SIEM integration)
- Integration points, if any, with existing audit infrastructure

**Validation:** Security Operations team review of documented plan

**Why this matters:** Audit logging is foundational for security operations and compliance. Planning it before GA prevents architectural retrofits.

**Exception authority:** VP-level, Security Operations, Product Management, and Engineering

**Does NOT require:**

- Polished UI for log viewing
- Advanced analytics or AI-powered detection
- Complete implementation (that's for GA)

**What "plan" means:** Architecture diagrams, event taxonomy, data flow documentation. Enough detail that engineering can implement without re-architecting.

#### 3. Risk Posture Requirements

**Tenant isolation (multi-tenant platforms only):**

- Users opting into Experimental features must not create risk for other tenants
- Data access scoped to tenant boundaries
- Resource consumption isolated
- Security vulnerabilities contained within tenant scope

**Explicit opt-in:**

- Features must be disabled by default
- Require deliberate enablement action (feature flag, admin setting, user preference)
- Cannot auto-enable across product updates

**Why this matters:** Prevents experimentation from becoming unintended production deployment.

### Beta → GA Transition

**Philosophy:** Beta features are functionally complete but hardening; GA features are production-ready at scale.

**Required for GA (must be operational):**

#### 1. Completed Security Review

**What it is:** Full security assessment per [Security Review Framework](https://handbook.gitlab.com/handbook/security/product-security/security-review-framework/).

**Scope determination (feature-dependent):**

| Feature Characteristics | Required Reviews |
|------------------------|------------------|
| Customer-facing UI/API changes | AppSec review |
| Infrastructure/platform changes | Infrastructure Security review |
| Novel architecture or data flows | Security Platforms & Architecture review |
| Requires infrastructure changes for deployment | Production Readiness Review |
| Authentication/authorization changes | AppSec + Security Platforms & Architecture |
| AI/ML with customer data | AppSec + AI Security review (when available) |
| External integrations | AppSec + third-party risk assessment |

**"Completed" means:**

- All applicable reviews conducted based on feature characteristics
- Identified risks documented with remediation plans or acceptance
- No open S1/S2 findings without E-Group risk acceptance
- Security team sign-off on readiness

**Partially complete reviews:**

- Require E-Group approval with documented justification
- Must document what's incomplete and why
- Must include compensating controls and remediation timeline

**Exception authority:** VP and E-Group

**Timeline expectations:**

- **Standard review:** Request 2-3 milestones before target GA date
- **Expedited review:** 1 milestone (requires VP approval and alignment with business justification)
- **Architecture consultation:** Engage during design phase (no timeline pressure)

#### 2. Operational Security Release Process

**What it is:** Proven capability to handle vulnerability remediation without public disclosure.

**Validation criteria:**

- Integration with vulnerability management system (HackerOne, internal tracking)
- Coordinated disclosure procedures documented and tested
- Security advisory publication workflow established
- Ability to patch without shipping to public repository first

**Operational means:**

- Must have successfully executed the process OR
- Demonstrated equivalent capability through dry-run exercise

**Exception authority:** E-Group with compensating controls

**Why this matters:** GA features receive production SLAs. We must be able to protect customers from zero-day disclosure.

#### 3. Operational Audit Logging

**What it is:** Deployed capability to capture and access security-relevant events.

**Validation criteria:**
- Security teams (internal and customer) can query logs programmatically
- Captures authentication, authorization, and data access events (as applicable to feature)
- Retention meets compliance requirements (minimum 90 days for SaaS, configurable for self-managed)
- Available to customer security teams (for self-managed/Dedicated deployments)

**Does NOT require:**
- Polished UI experience for log viewing
- Advanced analytics or dashboards
- AI-powered anomaly detection

**"Programmatic access" means:**
- API endpoints for log retrieval
- Integration with SIEM/log aggregation systems
- Queryable data structure (not just raw text dumps)

**Exception authority:** VP and E-Group with compensating controls

**Why this matters:** Enables security incident response and meets compliance audit requirements. Must be functional before GA commitment.

#### 4. Vulnerability Management Compliance

**What it is:** No open S1/S2 vulnerabilities at GA launch without documented E-Group risk acceptance.

**Validation:** AppSec team confirmation of clean vulnerability posture

**SLA adherence:** GA features follow standard [vulnerability remediation SLOs](https://handbook.gitlab.com/handbook/security/product-security/vulnerability-management/)

**Exception authority:** E-Group documented risk acceptance

**Application of Incident Response Test:**
- Would you hotfix this urgently if discovered post-GA?
  - **If YES** → Resolve before GA or document E-Group risk acceptance
  - **If NO** → May proceed as documented known limitation

### Limited Availability Requirements

**Key principle:** Limited Availability features are **production-ready** with the same security requirements as GA features.

**Security requirements:** Identical to GA (operational security release process, audit logging, security review, vulnerability management)

**Difference from GA:** Scale, platform availability, or pricing—**not security posture**

**Common LA scenarios:**
- Single-platform initial deployment (e.g., SaaS-only, then expand to self-managed)
- Capacity-gated rollout (validating infrastructure scaling)
- Controlled customer set (enterprise-only initial deployment, early access program)
- Pricing validation (offered at discount before standard GA pricing)

**Why this distinction matters:** LA is a **go-to-market decision**, not a security maturity level. Customers using LA features expect production security.

## Multi-Tenant Platform Requirements

Features deployed to GitLab.com, Cells, or other multi-tenant platforms have additional requirements beyond single-tenant deployments.

### Tenant Isolation Mandate

**Principle:** User opt-in to a feature must not create risk for other tenants.

**Requirements:**

- **Data access:** Scoped to tenant boundaries, enforced at query/API level
- **Resource consumption:** Isolated compute, storage, and network resources
- **Security vulnerabilities:** Contained within tenant scope (no cross-tenant exploitation vectors)
- **Background processing:** Sidekiq jobs, async workers maintain tenant context

**Validation approach:**

- Architecture and threat modeling review confirms isolation boundaries
- Testing demonstrates cross-tenant access prevention
- Resource limits prevent noisy neighbor scenarios
- Penetration testing validates isolation under adversarial conditions

**Exception path:**

If architectural constraints prevent tenant isolation:

1. **Option A:** Feature requires controlled rollout environment

   - Deploy to dedicated instances (self-managed, Dedicated)
   - Validate isolation design before multi-tenant deployment

2. **Option B:** Feature matures to Beta/GA with isolation design complete

   - Architecture refactored to support tenant isolation
   - Re-review before multi-tenant deployment

3. **Option C:** Compensating controls with E-Group approval

   - Enhanced monitoring for cross-tenant access attempts
   - Restricted deployment (limited user set, heightened alerting)
   - Time-bound with committed remediation timeline

**Why this is non-negotiable for multi-tenant SaaS:** Tenant isolation is foundational for FedRAMP, SOC2, PCI-DSS, and customer trust. Features that cannot maintain isolation represent systemic risk to all customers.

## Customer Zero (Internal Testing) Requirements

### Risk-Based Approach

GitLab team members testing features internally ("Customer Zero") follow risk-based controls rather than blanket restrictions.

#### Low Blast Radius (Engineering Sandbox)

**Scope:** Features used by R&D for development validation

**Characteristics:**

- Used within engineering teams for testing/validation _exclusively_
- Non-production or synthetic test data
- Failure impacts development velocity, not business operations

**Requirements:**

- Standard Experimental controls
- Documented awareness of known limitations
- No additional approval needed

**Examples:**

- New CI/CD runner feature tested in isolated test projects
- Experimental IDE integration used by development team
- New API endpoint tested with synthetic data

#### Business-Critical Workflows

**Scope:** Features touching company-wide processes beyond engineering

**Characteristics:**

- Used by non-engineering teams for business operations
- Affects access control, authentication, HR, compliance, finance
- Failure impacts company operations or security posture

**Requirements:**

- Documented risk acceptance from Engineering and Security leadership (VP-level)
- Risk assessment covering blast radius and failure modes
- Monitoring and rollback plans
- Incident response procedures

**Examples:**

- New authentication method deployed for all GitLab team members
- Experimental access control feature used for contractor offboarding
- Beta feature touching broader access control mechanics or PTO workflows

**Evaluation question:**  
*"If this experimental feature fails, does it impact company operations beyond engineering teams?"*
- **If NO** → Engineering sandbox treatment
- **If YES** → Business-critical treatment with leadership approval

**Why this distinction:** GitLab-the-company uses GitLab-the-tool for mission-critical processes (access management, onboarding/offboarding, compliance workflows). A buggy experimental feature affecting the platform doesn't just slow down R&D—it can create cascading impact across the entire company or compromise security controls.

## Exception Process

### When to Request Exception

**Standard path is always preferred.** Request exception when:

- **Timeline critical for customer commitment** (revenue impact, contractual obligation)
- **Architectural constraints** require phased implementation
- **Business urgency** outweighs standard risk posture (competitive threat, market opportunity)
- **Partial readiness** with strong compensating controls

**When NOT to request exception:**

- Feature can wait for next release cycle
- Gaps are easily closable with reasonable effort
- Risk is high and compensating controls are weak

### Documentation Requirements

All exceptions must document using the [TODO: exception request template](link):

#### 1. Risk Description

- **Specific gaps** from standard requirements
- **Potential impact** if risk manifests (data breach, availability impact, customer trust damage)
- **Likelihood assessment** (rare/possible/likely based on similar features)

#### 2. Business Justification

- **Customer/revenue impact** (specific contract value, customer names if sensitive)
- **Competitive/market implications** (losing deal to competitor, missing market window)
- **Why standard timeline cannot be met** (what specific constraint prevents compliance)

#### 3. Compensating Controls

- **Mitigations** to reduce risk exposure (limited rollout, enhanced monitoring, additional testing)
- **Detection capabilities** (how will we know if something goes wrong)
- **Rollback/remediation plans** (how quickly can we revert or fix)

#### 4. Remediation Timeline

- **Specific milestone/version** commitment (not "future release")
- **Owner accountability** (named DRI for gap closure)
- **Tracking mechanism** (link to tracking issue, risk register entry)

### Approval Authority

| Transition | Standard Path | Exception Scenario | Approval Authority |
|------------|---------------|--------------------|--------------------|
| **Experimental → Beta** (gaps in planning) | Product/Engineering decision | Missing security release or audit logging plan | VPs of Product Security, Engineering, and Product Management |
| **Beta → GA** (incomplete security review) | All applicable reviews complete | Partially complete review due to timeline | CEO + CTO + CISO |
| **Beta → GA** (open S1/S2 vulnerabilities) | No S1/S2 findings | Known critical vulnerability with mitigation | CEO + CTO + CISO |
| **Customer Zero** (business-critical workflows) | Engineering sandbox testing only | Feature affects company-wide operations | VPs of Corporate Security, Engineering, and Product Management |
| **Tenant isolation** (architectural constraints) | Full isolation maintained | Cannot isolate due to architectural design | VPs of Product Security, Engineering, and Product Management |

**Escalation path:**

1. Feature team submits exception request with template
2. Appropriate approver reviews within 2 business days
3. If approved: Document in [TODO: Security Risk Register](link), track remediation
4. If denied: Provide clear rationale and alternative paths forward

### Exception Tracking

All approved exceptions tracked in [TODO: Security Risk Register](https://gitlab.com/gitlab-com/gl-security/security-assurance/security-risk-team/storm-riskregister) with:

- **Unique risk ID** for reference
- **Approval documentation** (who approved, when, business justification)
- **Remediation tracking** (milestone commitment, current status)
- **Periodic review** (regular check on progress toward gap closure)

**Review process:**
- Product Security leadership reviews open exceptions
- Identify patterns (are same gaps recurring across teams?)
- Assess remediation compliance (% of exceptions closed on timeline)
- Adjust process or requirements if systematic friction identified

## Operational Guidance

### For Product Managers

#### Planning Checklist

When planning a new feature, consider security requirements early:

- [ ] **Identify target maturity stage** for initial release (Experimental/Beta/GA)
- [ ] **Review security requirements** for target stage (reference this page)
- [ ] **Engage Security teams early** (AppSec, InfraSec) during design phase
- [ ] **Plan security capability development** in parallel with feature work (not afterthought)
- [ ] **Budget time for security review** before GA (minimum 2-3 sprints)
- [ ] **Document known limitations** clearly for Beta features
- [ ] **Consider compliance implications** if feature enabled by default or touches regulated data

#### When to Escalate

Involve Product Security leadership when:

- **Timeline pressures** threaten security gate compliance
- **Architectural constraints** prevent tenant isolation
- **Customer urgency** requires exception consideration
- **Unclear requirements** need interpretation for your specific feature
- **Capacity concerns** (Security review request not getting traction)

**How to escalate:** Tag @juliedavila in issue or Slack #security channel with context.

### For Engineering Teams

#### Development Best Practices

Build security capabilities from the start:

- [ ] **Default-disabled feature flags** for all pre-GA features
- [ ] **Tenant-scoped data access patterns** (filter by tenant_id at query level where feasible)
- [ ] **Audit logging instrumentation** from day one (easier than retrofitting)
- [ ] **Security release considerations** in architecture (can we patch without public exposure?)
- [ ] **Documentation of known security limitations** (honest about Beta constraints)
- [ ] **Automated testing** of tenant isolation and access controls

#### Red Flags Requiring Early Security Engagement

Engage Security team **during design phase** (before implementation) if feature includes:

- Authentication or authorization changes
- Cryptographic operations (encryption, signing, hashing beyond standard libraries)
- External API integrations (third-party services, webhooks)
- AI/ML model deployment with customer data
- Data export/import functionality (bulk data movement)
- Cross-tenant data access or aggregation
- WebSocket or real-time communication channels
- File upload/processing (especially PDFs, images, archives)

**Why early engagement matters:** Architectural security issues are expensive to fix post-implementation. Design-phase consultation prevents costly refactoring.

### For Security Teams

#### Review Prioritization

Security reviews are **risk-prioritized**, not comprehensive coverage of every feature. Use risk scoring to determine review urgency and depth.

**High Priority (review before Beta or early in Beta):**

- Authentication/authorization changes
- Multi-tenant data access patterns
- External integrations (especially with customer data flow)
- Cryptographic operations
- AI/ML features processing customer data
- Features enabled by default on any platform

**Standard Priority (review before GA):**

- New API endpoints
- UI-only changes with backend integration
- Feature flag additions to existing functionality
- Infrastructure changes following Production Readiness Review

**Low Priority (may defer or provide guidance without formal review):**

- Documentation changes
- UI-only cosmetic updates (no backend changes)
- Internal tooling (non-customer-facing, no customer data)

#### Capacity Management

**Reality check:** Security teams cannot review every feature before every GA release. Prioritization is essential.

**Requesting reviews:**

Use [TODO: Security Review Request template](link) with:

- Feature description and architecture (diagrams helpful)
- Target maturity stage and GA timeline
- Known security considerations or concerns
- Business justification for timeline (why this date)
- Deployment scope (SaaS only? All platforms? Customer segments?)

**Timeline expectations:**

- **Standard review:** 2-3 sprints before target GA
- **Expedited review:** 1 sprint (requires VP approval with justification)
- **Architecture consultation:** Engage during design (no timeline constraint)

**When capacity cannot support timeline:**

- **Risk-based deferral:** Lower-priority features wait for capacity
- **Scope reduction:** Review critical components only (e.g., auth flow but not full feature)
- **Exception process:** E-Group approval for GA without complete review (with compensating controls)

**Being transparent:** Telling Product/Engineering "we can't review everything" is better than creating false expectations. Risk-based prioritization is a feature, not a bug.

## Compliance Considerations

### Features Enabled by Default

Features enabled by default on any platform require **compliance impact assessment** if they:

1. **Process regulated data types** (e.g PCI cardholder data, HIPAA PHI, FedRAMP CUI)
2. **Change control posture** (new authentication methods, authorization models, audit capabilities)
3. **Affect compliance evidence** (modify audit logs, change access controls, impact attestation)

**Assessment includes:**

- **FedRAMP Significant Change** evaluation (does this trigger re-authorization?)
- **PCI DSS control impact** (does this affect cardholder data environment?)
- **SOC 2 control mapping** updates (do control descriptions need revision?)
- **Customer compliance documentation** needs (what do customers need to know for their audits?)

**Governance:**

Compliance assessments are **non-blocking** but may influence:

- **Default-on vs. opt-in decision** (default-on requires more scrutiny)
- **Platform availability** (e.g., "not available on Dedicated for Government until X")
- **Configuration requirements** (e.g., "must enable audit logging to meet FedRAMP")
- **Documentation and communication** (security release notes, customer advisory)

**Engagement:** Contact Security Compliance team via [TODO compliance request process](link) when feature is enabled by default or touches compliance controls.

**Timeline:** Request compliance review alongside security review (not after) to avoid last-minute surprises.

## Metrics & Accountability

### Tracked Metrics

Product Security plans quarterly tracking to assess process health (to be implemented):

1. **Exception rate:** % of features requiring exception approval
   - **Healthy range:** <15% (exceptions are exceptions, not the norm)
   - **Red flag:** >25% (indicates requirements misalignment with reality)

2. **Time-to-review:** Days from review request to completion
   - **Target:** <15 business days for standard review
   - **Monitor:** Identify capacity bottlenecks

3. **GA blocker rate:** % of features blocked at GA gate for security
   - **Monitor:** Indicates whether early engagement is working
   - **Root cause analysis:** Why were gaps identified late?

4. **Remediation compliance:** % of exceptions closed on committed timeline
   - **Target:** >80% closed within committed timeframe
   - **Follow-up:** Understand barriers to timely closure

### Quarterly Review Process

VP Product Security facilitates quarterly asyn review with Product and Engineering leadership:

**Review agenda:**

- **Exception trends:** Are we making tradeoffs consistently? Pattern analysis across teams.
- **Capacity vs. demand:** Do we need process changes or staffing adjustments?
- **Blocker root causes:** Why are features reaching GA unprepared? Early engagement gaps?
- **Process friction points:** Where do teams get stuck? Requirements unclear? Tooling gaps?
- **Success stories:** What teams are doing this well? Share learnings.

**Outcomes:**

- Process refinements (adjust requirements if causing systematic friction)
- Capacity planning (hiring, tooling investment, automation opportunities)
- Training needs (do teams understand requirements?)
- Escalation of systemic issues to E-Group

## FAQ

### General Questions

**Q: Can we GA without audit logging for features that don't access customer data?**

A: Audit logging requirements are **feature-dependent**. UI-only features with no data access, authentication, or authorization changes may not need audit logging. Features that authenticate users, authorize actions, or process data require it. Consult AppSec for scoping based on your specific feature.

**Q: What if we need to GA urgently for a customer commitment?**

A: Follow the exception process with E-Group approval. Document:

- Customer/revenue impact (contract value, strategic importance)
- Specific gaps from requirements
- Compensating controls (enhanced monitoring, limited rollout, customer-specific deployment)
- Remediation timeline (when will gaps close)

Urgent doesn't mean "skip security"—it means "document the tradeoff with appropriate approval and mitigation."

**Q: Do internal tools follow these requirements?**

A: **Customer-facing features:** Yes, full requirements apply regardless of audience.

**Internal tooling** (e.g., developer productivity tools, internal dashboards): Risk-appropriate controls. May not need full audit logging or security release processes if isolated from customer data and production systems. Consult Product Security for scoping.

**Rule of thumb:** If it touches customer data, production systems, or business-critical workflows (like access management), treat it like a customer-facing feature.

### Security Review Questions

**Q: How do I know which security teams need to review my feature?**

A: Use the [Security Review Framework](https://handbook.gitlab.com/handbook/security/product-security/security-review-framework/) decision tree. Generally:
- **Customer-facing features:** AppSec review
- **Infrastructure changes:** Infrastructure Security review
- **Novel architecture:** Security Platforms & Architecture review
- **Multiple characteristics:** Consult Product Security to scope review

When in doubt, ask in Slack on [#security-discuss](https://gitlab.enterprise.slack.com/archives/C248YCNCW).

**Q: What if Security team capacity cannot support my timeline?**

A: Options (in order of preference):

1. **Adjust timeline:** Delay GA to accommodate review (preserves quality)
2. **Risk-based scoping:** Review critical components only (e.g., auth flow, not full feature)
3. **Exception process:** E-Group approval with compensating controls (last resort)

Early engagement (2-3 sprints before GA) reduces capacity conflicts. Late requests are harder to accommodate.

**Q: Can I start the security review before Beta?**

A: Yes! **Architecture consultation during design phase is encouraged and doesn't require formal review request.** Engage Security team early via:

- Tagging in feature design issue
- Posting in #security-discuss Slack channel

Early engagement prevents late-stage architectural changes.

### Exception Process Questions

**Q: How long does exception approval take?**

A: **Target:** 2 business days for decision from appropriate approver (VP or E-Group).

**Actual:** Varies based on complexity and completeness of request along with any existing scheduling constraints. Well-documented exceptions with clear business justification and mitigation get faster approval.

**Tip:** Use the exception request template—complete documentation accelerates approval.

**Q: Can exceptions be renewed/extended?**

A: Exceptions are **time-bound**. If committed remediation timeline cannot be met:

- Document why (what changed, what blocked progress)
- Request extension with updated timeline
- Requires re-approval from original approving authority

**Red flag:** Repeatedly extended exceptions without progress indicate systemic issue requiring process change, not continued exception.

**Q: What happens if we ship without exception approval?**

A: **This is a policy violation.** Outcomes:

- Immediate escalation to VPs of Security, Engineering, Product Management, and E-Group
- Retrospective to understand failure mode
- Potential rollback or emergency patching
- Process improvements to prevent recurrence

**Bottom line:** Don't ship against policy without approval. If you're in a situation where you feel you must, escalate to your VP immediately—we'll find a path forward.

### Open Source & Community Questions

**Q: How do open-source contributions bypass our maturity stages?**

A: They don't. Community contributions follow our [merge request security review process](link). Security team has visibility before code merges.

**Pre-GA maturity staging is a deployment control**, not a code acceptance control:

- Contributions can merge to codebase
- Features remain behind feature flags (disabled by default)
- Maturity stage controls when/how features are enabled

**Example:** Community contributes experimental AI feature → merges to codebase behind feature flag → follows Experimental → Beta → GA path for enablement.

**Q: Can Beta features be default-on for self-managed instances?**

A: **No.** Beta features must be opt-in across all platforms (SaaS, self-managed, Dedicated).

Self-managed administrators can choose to enable Beta features for their instance, but it must require **explicit action** (feature flag, configuration change). Cannot be on by default.

**Why:** Self-managed instances need the same "informed consent" as SaaS users. Administrators must consciously decide to enable pre-GA features.

## Related Resources

### Internal Documentation
- [Security Review Framework](https://handbook.gitlab.com/handbook/security/product-security/security-review-framework/) - Defines review types and engagement model
- [Vulnerability Management SLAs](https://handbook.gitlab.com/handbook/security/product-security/vulnerability-management/) - Response timelines for security issues
- [Production Readiness Review](link) - Infrastructure deployment readiness
- [Security Risk Register](link) - Exception tracking and risk management
- [Feature Flag Guidelines](link) - How to implement opt-in controls

### External Documentation
- [Customer-Facing Policy](https://docs.gitlab.com/policy/development_stages_support/) - What customers see
- [Support Statement](https://about.gitlab.com/support/statement-of-support/) - Support levels by maturity stage

### Request Templates (TODO)
- [Security Review Request](link)
- [Exception Request Template](link)
- [Compliance Impact Assessment](link)

### Communication Channels
- **Slack:** #security-discuss (general questions)
- **Escalation:** Your VP

## Document Maintenance

**Quarterly review process:**
- VP Product Security reviews metrics and process effectiveness
- Stakeholder feedback incorporated (Product, Engineering, Security teams)
- Requirements adjusted if causing systematic friction without commensurate risk reduction
- Changes communicated via Slack and other official company mediums

**Feedback welcomed:**
- Open an issue

*This handbook page operationalizes the customer-facing [Development Stages Support Policy](https://docs.gitlab.com/policy/development_stages_support/). When in doubt, favor clarity over formality—contact Product Security for guidance.*
