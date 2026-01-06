---
title: "GitLab Security Compliance Controls"
controlled_document: true
tags:
  - security_policy
  - security_policy_caplscsi
---

{{< label name="Visibility: Audit" color="#E24329" >}}

Security controls are a way to state our company's position on a variety of security topics. It's not enough to simply say "We encrypt data" since our customers and teams will naturally want to know "what data do we encrypt?" and "how do we encrypt that data?". When all of our established security controls are operating effectively this creates a security program greater than the sum of its parts. It demonstrates to our stakeholders that GitLab has a mature and comprehensive security program that will provide assurance that data within GitLab is reasonably protected.

## GitLab Control Framework (GCF)

We have taken comprehensive approach to our immediate and future security compliance needs. Older and larger companies tend to treat each security compliance requirement individually which results in independent security compliance teams going out to internal teams with multiple overlapping requests. For example, at such a company you might have one database engineer that is asked to provide evidence of how a particular database is encrypted based on SOC2 requirements, then again for ISO requirements, then again for PCI requirements. 

To address this, we developed a common controls framework called the **GitLab Control Framework (GCF)**. This approach can be visualized as follows:

```mermaid
graph TD;
    SOC2_Requirement1-->Team1;
    SOC2_Requirement1-->Team2;
    SOC2_Requirement2-->Team1;
    SOC2_Requirement2-->Team2;
    PCI_Requirement1-->Team1;
    ISO_Requirement1-->Team2;
```

Given our efficiency value here at GitLab we wanted to created a set of security and AI controls that would address multiple underlying requirements with a single control allowing the Security Compliance team to make fewer requests to control owners and efficiently collect all evidence we would need for a variety of audits at once. This approach can be visualized as follows:

```mermaid
graph TD;
    SOC2_Requirement1-->Control1;
    PCI_Requirement1-->Control1;
    SOC2_Requirement2-->Control2;
    ISO_Requirement1-->Control2;
    Control1-->GCF;
    Control2-->GCF;
    GCF-->Team1;
    GCF-->Team2;
```

### GCF Methodology

As our security compliance goals and requirements have evolved so have our requirements and constraints related to our security control framework. Our GCF is a set of controls developed specifically for GitLab's unique infrastructure, business model, and security posture. The framework is based on the certifications and attestations we maintain and are pursuing, such as SOC 2, ISO 27001, PCI DSS, and FedRAMP.

The GCF has been developed by analyzing requirements across all our compliance obligations and comparing our approach against industry-recognized frameworks such as NIST Cybersecurity Framework (CSF), NIST SP 800-53, and the Secure Controls Framework (SCF). This ensures our controls align with industry best practices while remaining tailored to GitLab's all-remote, cloud-native, and AI-powered DevSecOps environment.

This proprietary approach allows us to maintain comprehensive mappings to all our compliance requirements while eliminating irrelevant controls and adding GitLab-specific controls where needed, providing a streamlined and relevant security control structure.

### GCF Data

The GitLab Control Framework is maintained in GAS. This centralized repository enables efficient control management, audit preparation, and continuous monitoring of GitLab's security posture.

As part of developing the GCF, we created custom control domains after analyzing industry-recognized frameworks such as NIST CSF, NIST SP 800-53, and the Secure Controls Framework (SCF). These domains organize controls into logical families that align with GitLab's security program structure and operational model.

#### GCF Control Domains

| Abbreviation | Domain | Description |
|--------------|--------|-------------|
| AAM | Audit & Accountability Management | Controls for logging, monitoring, and maintaining audit trails of system activities |
| AIM | Artificial Intelligence Management | Controls specific to AI system development, deployment, and governance |
| ASM | Asset Management | Controls for identifying, tracking, and managing organizational assets |
| BCA | Backups, Contingency, and Availability Management | Controls for business continuity, disaster recovery, and system availability |
| CHM | Change Management | Controls for managing changes to systems, applications, and infrastructure |
| CSR | Customer Security Relationship Management | Controls for customer communication, transparency, and security commitments |
| DPM | Data Protection Management | Controls for protecting data confidentiality, integrity, and privacy |
| EPM | Endpoint Management | Controls for securing end-user devices and workstations |
| GPM | Governance & Program Management | Controls for security governance, policies, and program oversight |
| IAM | Identity, Authentication, and Access Management | Controls for user identity, authentication mechanisms, and access control |
| INC | Incident Management | Controls for detecting, responding to, and recovering from security incidents |
| ISM | Infrastructure Security Management | Controls for network, server, and foundational infrastructure security |
| PSM | People Security Management | Controls for personnel security, training, and awareness |
| PAS | Product and Application Security Management | Controls for security capabilities built into the GitLab product that are dogfooded to secure GitLab's own development, such as branch protection code security scanning |
| SDL | Software Development & Acquisition Life Cycle Management | Controls for secure SDLC practices and third-party software acquisition |
| SRM | Security Risk Management | Controls for risk assessment, treatment, and management |
| TPR | Third Party Risk Management | Controls for managing security risks from vendors and suppliers |
| TVM | Threat & Vulnerability Management | Controls for identifying and remediating security vulnerabilities |

#### GCF Control Fields

The GCF tracks the following fields for each control to provide context, enable efficient management, and support audit activities:

<details>
<summary><b>Core Control Information</b></summary>

**Control ID**
- Unique identifier for the control
- Format: `[Domain Abbreviation]-[Number]-[Variant]` (e.g., AAM-1-Entity, IAAM-5-Gitlab.com)
- Enables consistent tracking and referencing across systems

**Control Name**
- High-level summary demonstrating the essence of the control
- Provides at-a-glance understanding of the control's purpose
- Examples: "Audit Logging Policy", "Multi-Factor Authentication", "AI System Verification and Validation"

**Description**
- Detailed statement of the control implementation or activity
- Defines what the control does and the security objective it achieves
- Written in clear, actionable language without vendor-specific references

**Domain**
- Control family or category that organizes related controls
- Examples: Audit & Accountability Management, Identity Authentication and Access Management, Artificial Intelligence Management
- Helps navigate and understand control relationships

</details>

<details>
<summary><b>Control Implementation Details</b></summary>

**Status**
- Current state of the control
- Values: `In Existence` or `Gap`
- Indicates whether the control is operational or represents a control deficiency that requires remediation

**Implementation Details**
- Specific details about how the control is implemented in GitLab's environment
- May include system-specific configurations, responsible teams, or operational procedures
- Provides context for auditors and control owners on the practical implementation approach

**Owner**
- Individual, team, or role responsible for the control
- Ensures accountability for control design, operation, and remediation
- The control owner provides evidence and responds to audit requests

**Environment**
- Entity or service offering the control addresses
- Values: Entity (organization-wide), GitLab.com (multi-tenant SaaS), GitLab Dedicated (single-tenant)
- Defines control applicability across different deployment models

**Classification**
- Original source or methodology used to design the control
- Examples: Hyperproof (tool-generated), NIST-based, Custom
- Provides lineage and design rationale

**Test Plan**
- Procedures used to test whether the control is operating effectively
- Defines what an auditor or tester should inspect, review, or verify
- Provides step-by-step testing guidance

**Source**
- System, tool, or location where control evidence originates
- Examples: GitLab Handbook, AWS Inspector, Okta, Terraform configurations
- Identifies where to collect proof of control operation

**Testing Automation**
- Level of automation in control testing activities
- Values: Manual, Partially Automated, Fully Automated
- Indicates efficiency and consistency of testing approach

**Evidence Automation**
- Level of automation in evidence collection
- Values: Manual, Partially Automated, Fully Automated
- Tracks automation maturity for continuous monitoring



</details>

<details>
<summary><b>Control Ownership and Operations</b></summary>

**Owner**
- Individual, team, or role responsible for the control
- Ensures accountability for control design, operation, and remediation
- The control owner provides evidence and responds to audit requests

**Environment**
- Entity or service offering the control addresses
- Values: Entity (organization-wide), GitLab.com (multi-tenant SaaS), GitLab Dedicated (single-tenant)
- Defines control applicability across different deployment models

**Classification**
- Original source or methodology used to design the control
- Examples: Hyperproof (tool-generated), NIST-based, Custom
- Provides lineage and design rationale

</details>

<details>
<summary><b>Control Characteristics</b></summary>

**Frequency**
- How often the control is performed or operates
- Values: Continuous, Daily, Monthly, Quarterly, Annually, Event-driven
- Defines operational cadence and testing intervals

**Nature**
- Degree of automation in control execution
- Values: Manual, Semi-Automated, Automated
- Indicates operational efficiency and consistency

**Type**
- Classification of the control's security function
- Values: Preventative, Detective, Corrective, Recovery, Administrative, Compensating
- Defines how the control reduces risk

**Level**
- Categorization by scope and implementation point
- Values: ELC - Administrative, ELC - Technical, SaaS - Administrative, Technical - Asset, Technical - Infrastructure, Technical - Project/Repo, Technical - SaaS
- See "GCF Control Categories" section above for detailed definitions

**Category**
- Specific control classification within the level
- Provides additional context for control positioning
- Used for reporting and filtering

**GitLab Platform**
- Specific platform or component where the control is implemented
- Examples: GitLab.com, GitLab Dedicated, Endpoints, AI Gateway
- Enables platform-specific control filtering

**Assessment Frequency**
- How often the control should be assessed or tested
- Determined by risk, regulatory requirements, and control criticality
- Aligns with continuous monitoring and audit schedules

</details>

### Using GCF Control Fields

The comprehensive field structure enables powerful filtering and searching capabilities:

- **By Domain**: Find all controls in a specific security area (e.g., all Identity & Access Management controls)
- **By Environment**: Filter controls applicable to specific offerings (Entity, GitLab.com, Dedicated)
- **By Owner**: Identify all controls owned by a specific team
- **By Level/Category**: Find all entity-level controls or infrastructure-specific controls
- **By Automation Status**: Identify opportunities for automation improvements
- **By Assessment Frequency**: Plan testing schedules and resource allocation

This structured approach enables efficient control monitoring, audit preparation, and continuous improvement of GitLab's security posture.
## Security Control Lifecycle

The lifecycle of our security controls can be found at [this handbook page](/handbook/security/security-assurance/security-compliance/security-control-lifecycle/). As part of the security control lifecycle, GCF security controls are monitored or tested based on risk or as required by regulation.

GCF security controls are assessed at the entity, shared process, or system level depending upon the nature of the control.

[Risk-based Control Testing](/handbook/security/security-assurance/security-compliance/risk-based-control-testing.md) is our methodology for determining the appropriate frequency and depth of control testing based on the criticality and risk profile of a system. This approach allows us to allocate testing resources more efficiently and expand testing beyond what's in-scope for external audits by focusing more on higher risk systems while maintaining appropriate coverage across all systems. Controls associated with systems are evaluated based upon the system's [critical system tiering](/handbook/security/security-assurance/security-risk/storm-program/critical-systems/).

## Control Ownership

Control Owner - Ensures that the design of the control and the control activities operate effectively and is responsible for remediation of any control activities that are required to bring that control into a state of audit-readiness.
Process Owner - Supports the operation of the control and carries out the process designed by the control owner. The process owner is most likely to be interviewed by an auditor to determine whether or not the process is operating as intended.

## Security System Intake

To assess newly acquired/developed systems that enable security controls OR are/may be in scope for compliance programs for potential inclusion into our [GitLab Control Framework (GCF)](/handbook/security/security-assurance/security-compliance/sec-controls/#gitlab-control-framework-gcf) and compliance programs  (e.g., [Security Compliance Program](/handbook/security/security-assurance/#i-classfab-fa-gitlab-fa-fw-stylefont-size85em-aria-hiddentruei-core-competencies) and [SOX Program](https://internal.gitlab.com/handbook/internal-audit/sarbanes-oxley/)).

### 1. System identification

Our goal is to identify systems that enable security controls (e.g., access management system) OR systems that are (or may be) subject to regulatory (e.g., SOX) or compliance requirements (SOC2, PCI) as early as possible. As we develop new features/systems and engage with third parties for services, we assess the use of the system and whether or not it meets the criteria described above. Existing systems can also be ingested into the Security Compliance Intake process. Examples of these could include systems whose functionality has expanded to support security controls or instances where our understanding of a security control has improved resulting in the identification of a previously uncredited supporting system.

If the system meets the criteria, we open up a new [Security Compliance Intake Issue](https://gitlab.com/gitlab-com/gl-security/security-assurance/security-compliance-commercial-and-dedicated/security-compliance-intake/-/issues/new?issue[title]=System%20Intake:%20%5BSystem%20Name%20FY2%23%20Q%23%5D&issuable_template=intakeform).

### 2. Creating Security Compliance Intake Issue

[Security Compliance Intake Issue](https://gitlab.com/gitlab-com/gl-security/security-assurance/security-compliance-commercial-and-dedicated/security-compliance-intake/-/issues/new?issue[title]=System%20Intake:%20%5BSystem%20Name%20FY2%23%20Q%23%5D&issuable_template=intakeform) asks the author to include details related to the system including:

- System overview
- Implemented security controls or impacted regulatory or compliance program
- Link to TPRM reviews or Production Readiness reviews
- [Critical System Tier](/handbook/security/security-assurance/security-risk/storm-program/critical-systems/) (CST)
- Key Contact Details
- Deployment model and implementation status
- Data classification
- Regulatory scope (supported by Security Compliance and [Internal Audit](https://internal.gitlab.com/handbook/internal-audit/))
The author of the issue completes as much of the issue as they can and assigns it to the Security Risk team for completion/triage (if the issue is not originally created by the Security Risk team).

### 3. Security Compliance workflow

Once the Security Compliance Intake issue is populated, Security Risk assigns the issue to the Security Compliance team to complete the following tasks to incorporate the system into our Security Compliance Program:

- Determine impact (if any) to compliance control environment (for example, determining if applicable to the PCI environment and need for inspecting PCI AoC and Responsibility Matrix documentation)
- Notify stakeholders and system owners of upcoming testing requirements
- Incorporate testing requirements (driven by CST and regulatory/compliance requirements) and recommendations into the fiscal year audit schedule
- Determine when [user access reviews](/handbook/security/security-assurance/security-compliance/access-reviews/) for the new system need to start and communicate to compliance teams

## References

<a href="../security-compliance/" class="btn bg-primary text-white btn-lg">Return to the Security Compliance</a>
