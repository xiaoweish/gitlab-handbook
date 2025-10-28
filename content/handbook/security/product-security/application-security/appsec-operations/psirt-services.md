---
title: "Product Security Incident Response Team (PSIRT) Services Overview"
description: Product Security Incident Response Team (PSIRT) Services Overview
---
<!-- markdownlint-disable MD052 -->
Last updated: Oct 28, 2025

## Product Security Incident Response Team (PSIRT)

The Product Security Incident Response Team (PSIRT) analyzes and validates reports of vulnerabilities in GitLab products and services, and works with GitLab engineers and product teams to remediate and mitigate security vulnerabilities to protect customers. The PSIRT also manages GitLab's [Coordinated Vulnerability Disclosure program](https://about.gitlab.com/security/disclosure/).

The PSIRT's responsibility includes the fifth and final Secure Developer Experience (SDX) pillar. SDX is a developer UX centered approach to traditional DevSecOps practices.

- **SDX: Maintain**: establishment of an incident response plan, managing [Coordinated Vulnerability Disclosure](https://about.gitlab.com/security/disclosure/), [bug bounty program administration](https://hackerone.com/gitlab?type=team), and critical product security incident response [release](https://about.gitlab.com/releases/categories/releases/) and post-release operations.

## Mission Statement

The PSIRT identifies, assesses, and responds to security vulnerabilities in GitLab's GA (Generally Available) features in production, where customers have production commitments affected. We provide [Coordinated Vulnerability Disclosure](https://about.gitlab.com/security/disclosure/), security releases, and incident response for externally reported vulnerabilities.  Through risk-based analysis of business and technical impact, PSIRT enables Engineering to correctly prioritize security fixes in relation to feature development so that things get fixed while preserving development velocity except when security risks are significant. PSIRT contributes during security incidents by supporting as DRIs for coordinating engineering fixes, patch development, and customer communications around vulnerabilities.

## Value Proposition

We provide vulnerability lifecycle management (triage, coordination, disclosure, and remediation) for production features so that Engineering teams can respond to security issues with appropriate urgency aligned to actual risk while maintaining coordinated disclosure practices, customer trust, and compliance requirements.

## Scope and Responsibilities

### Primary Areas of Ownership

**GA features in production:** PSIRT is DRI for investigating and communicating the impact of vulnerabilities in GitLab software and services when customers could have production commitments affected by the vulnerability. 

* **Vulnerability Management / Tech Debt:** We handle (Coordinated Vulnerability Disclosure) external reports for vulnerabilities within the native code of GitLab software and services received via our bug bounty program as well as publicly known exploitable open source vulnerabilities that are reported via HackerOne or are in the press (Heartbleed, Log4J, etc.). 

* **Security Response:** We triage and technically assess critical and exploitable vulnerabilities in GA features in production and in the in the supply chain (e.g., Log4J), determine company and customer risk, communicate and work with Engineering during remediation.  

* **Security Release:**  We coordinate external communications regarding vulnerabilities affecting GitLab features with defined release processes during regular patch releases. 

* **Reactive Variants:** We complete reactive searches for variants of disclosed vulnerabilities in released versions to ensure that software remediations are complete and not easily bypassed

### Interface Points

Our accountability is to triage and technically assesses critical and exploitable vulnerabilities, determine company and customer risk, and coordinate external communications regarding these issues. PSIRT has several partners across the company including:

* **Security Team Interlock**  
  * **AppSec team**  
    * Escalation for specialized product knowledge during incident response  
    * Variant hunting insights sharing  
    * Knowledge sharing for pre-GA → post-GA transition  
  * **VM (Vulnerability Management) Team**  
    * Workflow alignment on vulnerability routing  
    * Cross-domain vulnerability ownership coordination  
  * **SPA team**  
    * PSIRT seeks assistance from SPA for exploitability POC development

* **Security Team Escalations:** We respond to requests for support in areas including \-  
  * Vulnerability management when a 3rd party vulnerability identified by Vulnerability Management is being actively exploited, is high profile, or requires a response to multiple customers \[Requestor: Vulnerability Management\]  
  * Incident support by acting as  DRIs for coordinating engineering fixes, patch development, and customer communications around vulnerabilities and by providing POC/IOC development (supported when required by SPA) to use in threat detection \[Requestor: SecOps\]  
  * Researcher communication for reported vulnerabilities in pre-release software while AppSec manages analysis and fixes  
  * Knowledge sharing for pre-GA → post-GA transition \[AppSec\]

* **Product/Engineering Collaboration:**    
  * Direct routing of vulnerability reports to Development Responsible Individuals (DRIs) and assistance with vulnerability reproduction  
  * Coordination on fix validation and security releases


* **Comms/PR Collaboration:**    
  * Collaboration for security vulnerability messaging

### Out of Scope

* Pre-GA feature security (owned by AppSec)   
* Vulnerability Management tooling development or implementation (owned by Vulnerability Management)   
* Incident Command and Incident Communication (owned by SIRT)  
* Customer Escalations regarding product vulnerabilities (owned by Field Security)  
* Compliance violation enforcement/remediation \- Security Assurance?

## Operating Model

### Core Processes

[**Root Cause Analysis for Critical Vulnerabilities**](/handbook/security/root-cause-analysis)

[**Application Security Engineer Handling priority::1/severity::1 Issues**](/handbook/security/product-security/application-security/runbooks/handling-s1p1/)

[**Application Security Engineer Working With SIRT**](/handbook/security/product-security/application-security/runbooks/working-with-sirt/)

[**CVSS Calculation**](/handbook/security/product-security/application-security/runbooks/cvss-calculation/)

[**General process for the application security team in patch releases**](/handbook/security/product-security/application-security/runbooks/security-engineer/)

[**PSIRT Case Lifecycle**](/handbook/security/product-security/application-security/runbooks/psirt-case-lifecycle/)

[**HackerOne Process**](/handbook/security/product-security/application-security/runbooks/hackerone-process/)

[**Handling unintended vulnerability disclosures**](/handbook/security/product-security/application-security/runbooks/unintended-vuln-disclosure/)

[**How to handle upstream security patches**](/handbook/security/product-security/application-security/runbooks/upstream-security-patches/)

Learn how to identify or remediate security issues using real examples with GitLab's [**Reproducible Vulnerabilities**](/handbook/security/product-security/application-security/reproducible-vulnerabilities/).

Learn how GitLab is implementing [**Reproducible Builds**](/handbook/security/product-security/application-security/reproducible-builds/) for our build processes.

### Engagement Models

The team has one fortnightly team sync.

Team decisions should be discussed in the project issue tracker; currently PSIRT uses the AppSec issue tracker. 

### Communication Channels

Routine communications with the PSIRT team happen through the following 

* GitLab: Mention @gitlab-com/gl-security/product-security/appsec/psirt-group   
* Slack: Use \#security-help  or \#security-discuss and mention @psirt-team 

For critical product vulnerabilities that are being actively exploited or have public exposure (press, customers, 0-day by researcher), engage the Security Engineer on-call by using /security in Slack; SecOps will engage PSIRT to collaborate on the incident. 

## Success Metrics

### Strategic Metrics

PSIRT is building our operational business health metrics in FY26. For many of these, metrics instrumentation and reporting mechanisms are still forthcoming. As the team matures, these metrics will evolve and be shared on this page.

### Current Roles

PSIRT consists of Security Engineers and Security Analysts. 

Security Engineers are responsible for: 

* Technical assessment of critical and high security vulnerabilities reported through bug bounty program  
* Support for engineering teams in reproducing, triaging, and addressing security vulnerabilities in GA features  
* Fix and issue validation for security vulnerabilities in GA features  
* Support for the preparation of security releases  
* Validation of vulnerability assessments for medium and low severity vulnerabilities 

Security Analysts are responsible for:

* Vulnerability intake including bug bounty initial risk assessment and monitoring of internal and external vulnerability requests  
* PSIRT-owned vulnerability management including management of researchers, communication, release communications  
* Incident management support including coordination with engineering and customer communication   
* Operations Management of runbooks, workflows and metrics

## Content Review and Updates

This page will be reviewed quarterly to ensure alignment with company and divisional priorities, the GitLab Security product roadmap, and relevant business and operational changes. Updates may occur more frequently as business operations evolve.

*Next scheduled review: November 30, 2025*
