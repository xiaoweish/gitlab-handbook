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

As our security compliance goals and requirements have evolved, so have our requirements and constraints related to our security control framework. Our GCF is a proprietary set of controls developed specifically for GitLab's unique infrastructure, business model, and security posture.

The GCF was developed through a comprehensive analysis process:

1. **Analyzed compliance requirements** from certifications and attestations we maintain and are pursuing (SOC 2, ISO 27001, ISO 42001, PCI DSS, FedRAMP, etc.)
2. **Compared against industry frameworks** such as NIST Cybersecurity Framework (CSF), NIST SP 800-53, and the Secure Controls Framework (SCF) to ensure alignment with industry best practices
3. **Created custom control domains and controls** tailored to GitLab's all-remote, cloud-native, and AI-powered DevSecOps environment

This approach allows us to maintain mappings to all compliance requirements while eliminating irrelevant controls and adding GitLab-specific controls where needed. The framework is designed to be customizable and scalable, enabling us to create new domains or controls as we pursue additional certifications and as our business evolves.

#### GCF Scope: Beyond External Certifications

The GCF manages controls beyond just external audit requirements. We take a risk-based approach that includes:

- Controls in-scope for external certifications (SOC 2, ISO, PCI DSS, etc.)
- Controls for mission-critical systems not in external audit scope
- Controls for systems handling sensitive data (RED/ORANGE classifications)
- Risk-driven controls identified through security assessments

Controls are classified by their driver (External, Red, Orange, Tier 1, Tier 2) and tested according to risk through our [Risk-Based Control Testing](/handbook/security/security-assurance/security-compliance/risk-based-control-testing.md) methodology. This ensures comprehensive security coverage across the entire organization, not just systems in-scope for external audits.

### GCF Data

The GitLab Control Framework is maintained in GAS (GRC Automation Solution). This centralized repository enables efficient control management, audit preparation, and continuous monitoring of GitLab's security posture.

#### GCF Control Domains

Through our analysis of industry frameworks and compliance requirements, we created custom control domains that organize controls into logical families aligned with GitLab's security program structure and operational model.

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

- Statement of the control implementation or activity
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
- Provides context on the practical implementation approach

**Owner**

- Individual(s) responsible for the control
- Ensures accountability for control design, operation, and remediation
- The control owner provides evidence and responds to audit requests

**Environment**

- Entity or product/service offering the control addresses
- Values: `Entity` (organization-wide), `GitLab.com` (multi-tenant SaaS), `GitLab Dedicated` (single-tenant)
- Defines control applicability across different deployment models

</details>

<details>
<summary><b>Control Characteristics</b></summary>

**Classification**

- Indicates why the control is in scope and what types of systems or requirements the control applies to
- Multiple classifications can be applied to a single control (e.g., a control may apply to both External certifications and Red systems)
- Helps prioritize control testing and resource allocation based on risk and compliance drivers
- Values:

| Value | Description |
|-------|-------------|
| `External` | Control is in-scope for external certifications and attestations |
| `Red` | Control applies to systems with access to sensitive data (RED data classification) |
| `Orange` | Control applies to systems with access to moderately sensitive data (ORANGE data classification) |
| `Tier 1` | Control applies to mission-critical systems |
| `Tier 2` | Control applies to business-critical systems |

**Frequency**

- How often the control is performed or operates
- Values: `Annual`, `Semi-Annual`, `Quarterly`, `Monthly`, `Weekly`, `Daily`, `Automated`, `Ad-hoc`
- Defines operational cadence and testing intervals

**Nature**

- Degree of automation in control execution
- Describes how the control operates in practice
- Values: 

| Value | Description |
|-------|-------------|
| `Manual` | Control is executed manually without automation |
| `Semi-Automated` | Control execution combines automated and manual activities |
| `Automated` | Control is executed automatically without manual intervention |

**Type**

- Classification of the control's security function
- Defines the control's role in the overall security program
- Values:

| Value | Description |
|-------|-------------|
| `Preventative` | Control prevents security event or policy violations from occurring |
| `Detective` | Control detects security event, policy violations, or anomalies after they occur |
| `Corrective` | Control corrects or remediates event identified through detective controls |
| `Recovery` | Control restores systems or data to normal operations after an event |
| `Administrative` | Control consists of policies, procedures, or management activities |
| `Compensating` | Control provides alternative protection when primary controls cannot be implemented |

**Category**

- Categorization by scope and implementation point
- Defines where the control is implemented within GitLab's architecture and organizational structure
- Values:

| Value | Description | Examples |
|-------|-------------|----------|
| `ELC - Administrative` | Organization-wide policies, procedures, and administrative controls | Security policies, risk assessment processes, training programs, governance frameworks |
| `ELC - Technical` | Enterprise-wide technical controls deployed across all systems | SIEM/centralized logging & monitoring, enterprise antivirus, endpoint security agents |
| `SaaS - Administrative` | Administrative controls specific to delivery of GitLab.com or GitLab Dedicated services | Customer data handling procedures, SLA management, incident communication to customers, service status notifications |
| `Technical - Asset` | Foundational IT general controls that apply across multiple systems and contexts | Access provisioning and deprovisioning, privileged access management, change management procedures, segregation of duties |
| `Technical - Infrastructure` | Controls for network, servers, and foundational infrastructure | Firewalls, load balancers, network segmentation, time synchronization |
| `Technical - Project/Repo` | Controls within code repositories and development projects | Branch protection rules, merge request approvals, code scanning |
| `Technical - SaaS` | Technical controls specific to delivery of GitLab.com or GitLab Dedicated services | Multi-tenancy isolation, platform availability monitoring, backup replication, customer data segregation, GitLab.com-specific security configurations |

**GitLab Platform**
- Indicates whether the control is implemented using GitLab the product
- Used to demonstrate which controls GitLab dogfoods using our own platform
- Values: Checkbox (Yes/No)
- Purpose: Enables identification of controls that leverage GitLab features, showcasing real-world usage for potential open-source adoption of the framework

**Level**

- Indicates the granularity and scope of the control within the organizational hierarchy
- Defines the control's position in the hierarchy from broad policy to specific implementation
- Values:

| Level     | Description | Example |
|-----------|-------------|---------------------|
| `Level 1` | Single common control applied across the entire organization | Administrative access requires approval and is granted based on least privilege |
| `Level 2` | Shared process that implements the control for entity-level operations or for a product offering (GitLab.com, Dedicated); all Level 2 controls are in-scope for external certifications | Admin access workflow for production infrastructure supporting GitLab.com |
| `Level 3` | Most granular implementation of the control for a specific asset or component (multiple Level 3 controls can exist for each Level 2) | Admin access to PostgreSQL database; Admin access to Redis cache; Admin access to Kubernetes cluster |

<details>
<summary><i>How Control Levels Work (click to expand)</i></summary>

The GCF uses a three-level hierarchy to enable scalable control management. This structure allows us to define a control once at Level 1, then implement it consistently across our service offerings through a shared process (Level 2) and specific assets (Level 3), rather than creating dozens of independent controls.

**Why This Matters:**
- **Without levels:** We would need separate controls for "MFA on GCP," "MFA on AWS," "MFA on Bastion Hosts," etc. - potentially hundreds of disconnected controls
- **With levels:** One Level 1 control (IAM-10: MFA Required) cascades to product-specific implementations (Level 2), which then cascade to asset-specific configurations (Level 3)

**Alignment with Audit Scope:**

This hierarchical structure aligns with how external audits are typically scoped:
- **Entity-level audits** focus on Level 1 controls - organization-wide policies, governance, and enterprise controls
- **Product offering audits** focus on Level 2 controls - controls specific to GitLab.com, GitLab Dedicated, or GitLab Dedicated for Government (FedRAMP)
- **Level 3 controls** provide the granular evidence and implementation details that support Level 2 assessments

This approach allows us to efficiently prepare for and support multiple audit types without duplicating control documentation or creating separate control frameworks for each product offering.

**Visualized Hierarchy:**

```mermaid
%%{init: { "fontFamily": "GitLab Sans" }}%%
graph TD
    accTitle: Visualization of control hierarchy - Admin Access ExampleBasic Mermaid diagram example
    accDescr: Flowchart showing how a Level 1 admin access control cascades to Level 2 product and entity-level processes, then to Level 3 asset-specific implementations.

  L1["Level 1: IAM-4<br/>Administrator access is granted based on<br/>job roles and responsibilities"];
  L2A["Level 2: IAM-4-GitLab.com<br/>Shared admin access process for systems supporting GitLab.com"];
  L2B["Level 2: IAM-4-Dedicated<br/>Shared admin access process for systems supporting Dedicated"];
  L2C["Level 2: IAM-4-Entity<br/>Shared admin access process for entity-level systems"];
  L3A1["Level 3: GCP Admin"];
  L3A2["Level 3: Google Workspace Admin"];
  L3B1["Level 3: AWS Accounts Admin"];
  L3B2["Level 3: Password Manager Admin"];
  L3C1["Level 3: Okta Admin"];
  L3C2["Level 3: SIEM Admin"];
  L3C3["Level 3: Antivirus Admin"];
  L3C4["Level 3: MDM Linux Devices Admin"];
  L3C5["Level 3: MDM macOS Devices Admin"];
  L1-->L2A;
  L1-->L2B;
  L1-->L2C;
  L2A-->L3A1;
  L2A-->L3A2;
  L2B-->L3B1;
  L2B-->L3B2;
  L2C-->L3C1;
  L2C-->L3C2;
  L2C-->L3C3;
  L2C-->L3C4;
  L2C-->L3C5;
```

**How It Works:**
- **Level 1 (1 control):** Organizational policy - defines WHAT must be done
  - Example: IAM-10 - "MFA is required organization-wide"
  
- **Level 2 (Few controls):** Product/environment implementation - defines HOW it's done per offering
  - Example: IAM-10-GitLab.com - "MFA for all GitLab.com infrastructure"
  - Example: IAM-10-Dedicated - "MFA for all Dedicated infrastructure"
  - Note: All entity-level controls (ELC) are Level 2 controls
  
- **Level 3 (Many controls):** Asset-specific configuration - WHERE it's actually enforced
  - Example: IAM-10-GitLab.com-GCP - "MFA configuration on GCP resources"
  - Example: IAM-10-GitLab.com-Bastion - "MFA configuration on bastion hosts"
  - This is the most granular level where controls are tested and evidence is collected

**Key Insight:** Level 3 is where implementation happens. This granular approach enables precise testing, clear ownership, and efficient audit evidence collection while maintaining traceability to organizational policy.

</details>

</details>

<details>
<summary><b>Control Testing Details</b></summary>

**Test Plan**

- Procedures used to test whether the control is operating effectively
- Defines how the control should be inspected, reviewed, or verified
- Provides step-by-step testing guidance

**Source**

- System, tool, or location where control evidence originates
- Examples: GitLab Handbook, AWS Inspector, Okta,
- Identifies where to collect proof of control operation

**Testing Automation**

- Level of automation in control testing activities
- Indicates automation maturity for automated continuous control monitoring (manual effort involved with testing)
- Values:

| Value | Description |
|-------|-------------|
| `Manual` | Control testing is performed manually without automation tools |
| `Semi-Automated` | Some aspects of control testing are automated while others require manual effort |
| `Fully Automated` | Control testing is completely automated with no manual intervention required |


**Evidence Automation**

- Level of automation in evidence collection
- Indicates automation maturity for audit evidence collection
- Values:

| Value | Description |
|-------|-------------|
| `Manual` | Evidence collection is performed manually without automation tools |
| `Semi-Automated` | Some aspects of evidence collection are automated while others require manual effort |
| `Fully Automated` | Evidence collection is completely automated with no manual intervention required |

**Assessment Frequency**
- How often the control should be assessed or tested
- Determined by risk, regulatory requirements, and control criticality
- Establishes continuous monitoring schedule based on control risk
- Values:

| Value | Description | Typical Use Case |
|-------|-------------|------------------|
| `3 Years` | Control assessed every three years | Low-risk controls such as policy-level controls or controls with minimal change |
| `2 Years` | Control assessed every two years | Moderate-risk controls or controls with infrequent changes |
| `Annually` | Control assessed once per year | Standard frequency for most controls |
| `Quarterly` | Control assessed every quarter | High-risk controls or controls supporting critical systems |
| `Ad-hoc` | Control assessed on an as-needed basis | Event-driven controls or controls tested in response to incidents or changes |

</details>

### Using GCF Control Fields

The comprehensive field structure enables filtering and searching capabilities:

- **By Domain**: Find all controls in a specific security area (e.g., all Identity & Access Management controls)
- **By Environment**: Filter controls applicable to specific offerings (Entity, GitLab.com, Dedicated)
- **By Owner**: Identify all controls owned by a specific team
- **By Level/Category**: Find all entity-level controls or infrastructure-specific controls
- **By Automation Status**: Identify opportunities for automation improvements
- **By Assessment Frequency**: Plan testing schedules and resource allocation

## Security Control Lifecycle

The lifecycle of our security controls can be found at [this handbook page](/handbook/security/security-assurance/security-compliance/security-control-lifecycle/). As part of the security control lifecycle, GCF security controls are monitored or tested based on risk or as required by regulation.

GCF security controls are assessed at the entity, shared process, or system level depending upon the nature of the control.

[Risk-based Control Testing](/handbook/security/security-assurance/security-compliance/risk-based-control-testing.md) is our methodology for determining the appropriate frequency and depth of control testing based on the criticality and risk profile of a system. This approach allows us to allocate testing resources more efficiently and expand testing beyond what's in-scope for external audits by focusing more on higher risk systems while maintaining appropriate coverage across all systems. Controls associated with systems are evaluated based upon the system's [critical system tiering](/handbook/security/security-assurance/security-risk/storm-program/critical-systems/).

## Control Ownership

**Control Owner** 
- Accountable for the overall control and the risk it mitigates
- Responsible for remediation of any control deficiencies or findings to bring the control into a state of audit-readiness
- May delegate control execution to stewards or responsible parties, but retains ultimate accountability
- Approves control design changes and major operational adjustments
- Responsible for audit findings 

**Process Owner**
- Subject matter expert who understands how the control operates in practice
- Works with the compliance team to provide evidence and explain control implementation
- May provide technical details, system access, or operational context for testing
- Often the person who actually performs or oversees the control activity

**Note:** The control owner and process owner may be the same individual.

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
