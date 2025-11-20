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

We have tried to take a comprehensive approach to our immediate and future security compliance needs. Older and larger companies tend to treat each security compliance requirement individually which results in independent security compliance teams going out to internal teams with multiple overlapping requests. For example, at such a company you might have one database engineer that is asked to provide evidence of how a particular database is encrypted based on SOC2 requirements, then again for ISO requirements, then again for PCI requirements. This approach can be visualized as follows:

```mermaid
graph TD;
    SOC2_Requirement1-->Team1;
    SOC2_Requirement1-->Team2;
    SOC2_Requirement2-->Team1;
    SOC2_Requirement2-->Team2;
    PCI_Requirement1-->Team1;
    ISO_Requirement1-->Team2;
```

Given our efficiency value here at GitLab we wanted to create a set of security controls that would address multiple underlying requirements with a single security control which would allow us to make fewer requests of our internal teams and efficiently collect all evidence we would need for a variety of audits at once. This approach can be visualized as follows:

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

As our security compliance goals and requirements have evolved so have our requirements and constraints related to our security control framework. Our GCF is currently based on NIST SP 800-53 and is in the process of being iterated into a custom proprietary framework that aligns to GitLab's needs and security posture. This transformation is necessary due to the fact that not all NIST 800-53 controls map directly to the requirements and standards we maintain.

The custom framework will maintain mappings to all our compliance requirements (SOC2, ISO, PCI, etc.) while eliminating irrelevant controls and adding GitLab-specific controls where needed. This new framework is scheduled to be implemented starting in Q3 FY26, providing us with a more streamlined and relevant security control structure.

## Security Control Lifecycle

The lifecycle of our security controls can be found at [this handbook page](/handbook/security/security-assurance/security-compliance/security-control-lifecycle/). As part of the security control lifecycle, GCF security controls are monitored or tested based on risk or as required by regulation.

GCF security controls are assessed at the entity, shared process, or system level depending upon the nature of the control.

[Risk-based Control Testing](/handbook/security/security-assurance/security-compliance/risk-based-control-testing.md) is our methodology for determining the appropriate frequency and depth of control testing based on the criticality and risk profile of a system. This approach allows us to allocate testing resources more efficiently and expand testing beyond what's in-scope for external audits by focusing more on higher risk systems while maintaining appropriate coverage across all systems. Controls associated with systems are evaluated based upon the system's [critical system tiering](/handbook/security/security-assurance/security-risk/storm-program/critical-systems/).

## Control Ownership

Control Owner - Ensures that the design of the control and the control activities operate effectively and is responsible for remediation of any control activities that are required to bring that control into a state of audit-readiness.
Process Owner - Supports the operation of the control and carries out the process designed by the control owner. The process owner is most likely to be interviewed by an auditor to determine whether or not the process is operating as intended.

## Security Assurance System Intake

To assess newly acquired/developed systems that enable security controls OR are/may be in scope for compliance programs for potential inclusion into our [GitLab Control Framework (GCF)](/handbook/security/security-assurance/security-compliance/sec-controls/#gitlab-control-framework-gcf) and compliance programs  (e.g., [Security Compliance Program](https://handbook.gitlab.com/handbook/security/security-assurance/security-compliance/certifications/) and [SOX Program](https://internal.gitlab.com/handbook/internal-audit/)), Security Assurance teams work together through the following process.

### Security Assurance System Intake Process Overview

```mermaid
graph TD
   subgraph Intake[Intake]
    Start1[Zip Request]
    Start2[Tech Stack Update]
    Start3[Tagged in PRR]
   end
  
   subgraph Assessment
     subgraph SecRisk[Security Risk]
       TPRM[TPRM Assessment]
       TBU[???]
       PotentialCertImpact{Potential External Certification Impact?}
       End1[No additional<br/> procedures needed]
       Tag[Tag Security Compliance]
    end
    subgraph SecComp1[Security Compliance]
     Review[Review Issue]
     ConfirmedImpact{Conirmed External<br/>Cert Impact?}
     HighRisk{High Risk<br/>Implementation or<br/>Significant Change?}
     end
    end    

   subgraph AddProc[Additional Procedures]
    subgraph SecComp2[Security Compliance]
       Scope[Scope and<br/>Walkthrough/Test<br/>Controls]      
     end
   end   

   subgraph Decision[Decision Making <br/>and Documentation]
     subgraph SecComp3[Security Compliance]
       Document1[Document Rationale<br/>in Issue]
       GAS[Document in GAS]
       Update[Update CCM Schedule/Issues<br/>and External Certification<br/>Technical Scope Wiki]
     end
   end  
    
    Start1 --> TPRM
    Start2 --> TBU
    Start3 --> Review
    TPRM --> PotentialCertImpact
    TBU --> PotentialCertImpact
    PotentialCertImpact -->|No| End1
    PotentialCertImpact -->|Yes| Tag
    Tag --> Review[Review Issue]
    Review --> ConfirmedImpact
    ConfirmedImpact -->|No| HighRisk
    ConfirmedImpact -->|Yes| Scope
    HighRisk -->|No| Document1
    HighRisk -->|Yes| Scope
    Scope --> GAS
    GAS --> Update

style Intake fill:#E5E4E2  
style Start1 fill:#fc6d26   
style Start2 fill:#fc6d26   
style Start3 fill:#fc6d26   
style Assessment fill:#E5E4E2   
style SecRisk fill:#e1ddee   
style TPRM fill:#fc6d26   
style TBU fill:#fc6d26   
style PotentialCertImpact fill:#fca326   
style End1 fill:#fc6d26   
style Tag fill:#fc6d26   
style SecComp1 fill:#bbb1d8
style SecComp2 fill:#bbb1d8   
style SecComp3 fill:#bbb1d8   
style Review fill:#fc6d26   
style ConfirmedImpact fill:#fca326   
style HighRisk fill:#fca326   
style AddProc fill:#E5E4E2     
style Scope fill:#fc6d26        
style Decision fill:#E5E4E2   
style Document1 fill:#fc6d26   
style GAS fill:#fc6d26   
style Update fill:#fc6d26   

```

### 1. System identification

Our goal is to identify systems that enable security controls (e.g., access management system) OR systems that are (or may be) subject to regulatory (e.g., SOX) or compliance requirements (SOC2, PCI) as early as possible. As we develop new features/systems and engage with third parties for services, we assess the use of the system and whether or not it meets the criteria described above. Existing systems can also be ingested into the Security Assurance System Intake process. Examples of these could include systems whose functionality has expanded to support security controls or instances where our understanding of a security control has improved resulting in the identification of a previously uncredited supporting system.

Identification of systems typically happens in one of the following ways:
1) Zip Alerts: Systems that are newly procured that will access red or orange data go through Zip, which triggers the [TPRM Assessment process](https://handbook.gitlab.com/handbook/security/security-assurance/security-risk/third-party-risk-management/#what-triggers-a-tprm-assessment). 
2) Changes to the [tech stack](https://gitlab.com/gitlab-com/www-gitlab-com/-/blob/master/data/tech_stack.yml): As part of the [Production Readiness Review](https://handbook.gitlab.com/handbook/engineering/infrastructure/production/readiness/) process, newly developed systems are added to the tech stack.
3) Directly tagged in a Production Readiness Review MR 

### 2. System Assessment

Based on the intake method, Security Compliance or Security Risk will review the information provided. If the new or changing system will potentially impact an external certification, Security Compliance will assess the system for inclusion in the [External Audit 'Technical Scope'](https://gitlab.com/groups/gitlab-com/gl-security/security-assurance/security-compliance/-/wikis/External-Audit-'Technical-Scope').


A [Security Compliance Intake Issue](https://gitlab.com/gitlab-com/gl-security/security-assurance/security-compliance-commercial-and-dedicated/security-compliance-intake/-/issues/new?issue[title]=System%20Intake:%20%5BSystem%20Name%20FY2%23%20Q%23%5D&issuable_template=intakeform) may be used to document our assessment and decision, but it is not mandatory.

If Security Complianace determines the system should be in scope, they will perform the following tasks: 
- Determine impact (if any) to compliance control environment (for example, determining if applicable to the PCI environment and need for inspecting PCI AoC and Responsibility Matrix documentation)
- Notify stakeholders and system owners of upcoming testing requirements
- Incorporate testing requirements (driven by CST and regulatory/compliance requirements) and recommendations into the fiscal year audit schedule
- Determine when [user access reviews](/handbook/security/security-assurance/security-compliance/access-reviews/) for the new system need to start and communicate to compliance teams

### 3. Security Compliance Additional Procedures

Once the Security Compliance performs the assessment for inclusion in external certification scope, the team may elect to perform walkthroughs or testing of these controls. 

Additionally, if the system poses a high risk to the environment (regardless of scoping), the team may also perform additional control testing. The Production Readiness Assessment Template (template being developed) may be used to document this testing. 

### 4. Documentation

Security Compliance makes documentation updates as follows: 
- GAS - results for any control testing performed are documented in GAS Assessments
- [External Audit 'Technical Scope'](https://gitlab.com/groups/gitlab-com/gl-security/security-assurance/security-compliance/-/wikis/External-Audit-'Technical-Scope') - changes to the scope are reflected in this wiki page
- Continuous Control Monitoring (CCM) Testing Issues/Schedule - needed updates to the CCM based on scoping changes are made to ensure future testing is performed 


## References

<a href="../security-compliance/" class="btn bg-primary text-white btn-lg">Return to the Security Compliance Team page</a>
