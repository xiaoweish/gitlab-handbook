---
title: "Security Platforms & Architecture"
description: "Security Platforms & Architecture Team Charter"
---

Last Updated: February 2, 2026

## Mission Statement

The Security Platforms and Architecture (SPA) sub-department protects GitLab's platform and products by identifying, prioritizing, and mitigating security risks across the entire product lifecycle to enable GitLab to be the most secure software factory platform on the market. We work with GitLab engineers and product teams to anticipate and prevent the introduction of vulnerabilities during design and development, ensuring delivery of high quality software GitLab customers can trust. Composed of [Security Architecture](/handbook/security/product-security/security-platforms-architecture/security-architecture/), Application Security(**INSERT REVISED LINK**), and [Security Research](/handbook/security/product-security/security-platforms-architecture/security-research/), we focus on systemic product security risks and operational application security, working cross-functionally to mitigate them while maintaining Engineering's development velocity.

## Value Proposition

We provide security expertise and operational support throughout the software development lifecycle so that GitLab and our customers can create quality, secure software with high velocity. Our teams translate security expertise into public and internal thought leadership contributions that establish GitLab as a leader and trusted enabler for secure software development.

## Scope and Responsibilities

### Primary Areas of Ownership

- **Security Reviews**: We conduct security architecture reviews, threat modeling(**insert correct link**), design reviews(**insert correct link**), and final security reviews(**insert correct link**) prior to release. We also provide ongoing design guidance and consultation for projects of all sizes, with particular focus on large, complex, strategic, and high-impact initiatives.
- **Product Security Risk Register**: SPA is the DRI for organizing and presenting risks in the [PSRR](/handbook/security/product-security/security-platforms-architecture/risk-register/) and facilitating its operational cadences. We also lead comprehensive risk identification, assessment, and prioritization efforts and work cross-organizationally to create the strategies, roadmaps, and standards required to enhance GitLab's security posture, protect our customers, and address complex security challenges at scale.
- **Security Research**: We assess the GitLab ecosystem to identify previously unknown security risks and vulnerabilities.
- **Direct Product Contributions**: We contribute directly to the product's evolution by Designing secure architecture solutions and executing proofs-of-concept that accelerate engineering teams' delivery of security improvements.
- **[Security Interlock](/handbook/security/product-security/security-platforms-architecture/security-interlock/)**: SPA is the DRI for coordinating cross-divisional Customer 0 efforts of new features and internal dogfooding of existing features that align to risk reduction, ensuring the platform's security capabilities meet real-world security use cases.
- **Security Visions and Standards**: We develop and communicate security visions and standards to proactively enable teams to make sound security decisions and establish clear expectations for secure software delivery.
- **Product Security Metrics**: We design, implement metrics collection systems, and regularly present metrics that accurately measure both strategic and operational effectiveness across ProdSec teams.
- **Thought Leadership**: SPA translates our security expertise into public and internal thought leadership contributions that establish GitLab as a leader and trusted enabler for secure software development.
- **Peer Team Support**: SPA supports our peer teams across the organization and enables them to accomplish their security goals by providing automation, informal training, documentation, and mentorship.

### Interface Points

- **Product Security Risk Register:**
  - All Product Security teams contribute to the creation, updating, and treatment of risks in the PSRR.
  - We collaborate with the [Security Risk Team](/handbook/security/security-assurance/security-risk/), who owns and operates the broader [Risk Register](/handbook/security/security-assurance/security-risk/storm-program/).
- **Multi-layer Security Reviews**:
  - We partner with InfraSec when initiatives require both application-layer and infrastructure inputs
- **Security Interlock**:
  - All Product Security teams contribute real-world testing of GitLab features and provide feedback to improve product usability, functionality, and effectiveness.
  - SPA consolidates and delivers structured feedback to Security Product Managers and Engineering teams to drive feature enhancements that address actual security team workflows and requirements.
- **Security Team Escalations:** We respond to requests for support in areas including -
  - Vulnerability impact analysis and POC development [Requestor: Vuln Management]
  - [Technical Security Validation](/handbook/security/security-assurance/technical-security-validation/) of high-risk systems used by GitLab [Requestor: Security Risk]
- **Product/Engineering Collaboration:**
  - SPA influences GitLab's security and compliance roadmap, recognizing we are a canary for external enterprise-grade customer needs.
  - Compliance Framework Implementation and Operations: SPA partners with Security Compliance and Engineering Teams on the roadmap to obtain and maintain certifications to customer-required security frameworks.
  - Field Security: SPA supports and leverages Field Security to communicate security guidance and build customer trust.

### Out of Scope

- Security Architecture related to infrastructure/cloud/data security [DRI: InfraSec]
- Routine vendor third-party risk assessments [DRI: Security Risk]
- Vulnerability Management Operations [DRI: Vulnerability Management, AppSec, and Security Compliance]
- Incident Response Management [DRI: SecOps and PSIRT]

## Communication Channels

Routine communications with the SPA team happen through the following:

- Slack: Use #security_help or #security-discuss and tag `@security-platforms-architecture` or `@appsec-team`
- GitLab Tags for Issue/MR discussion: `@gitlab-com/gl-security/security-research`, `@gitlab-com/gl-security/product-security/security-architecture`, or `@gitlab-com/gl-security/product-security/appsec`

In the event of an emergency, GitLab Team Members should page the Security Incident Response Team in any channel using the command `/security`.

## FY26 Metrics

SPA maintains metrics at many levels. The following are SPA-level strategic and operational metrics we intend to build and report on in FY26. These metrics are _in addition_ to Key Risk Indicators, project-level metrics, or sub-team specific metrics. For many of these, metrics instrumentation and reporting mechanisms are still forthcoming. The SPA team launched in FY26Q1. As the team matures, these metrics will evolve.

Note: These tables require horizontal scrolling to see completely.

### Strategic Metrics

The following are key metrics we will start tracking in FY26 to measure the SPA team's success delivering upon our charter, with E-Group as our intended audience. These reflect the reality that our ultimate success lies not in our individual activity, but requires working across teams and driving results that directly benefit our customers.

| **FY26 Key Metric** | **Why It Matters** | **How it's Calculated** | **Target Thresholds** | **Measurement Frequency** | **Reporting Mechanism** | **Additional Notes** |
| ------ | ------ | ------ | ------ | ------ | ------ | ------ |
| **Product Security Risk Mitigations Completed** | This metric demonstrates our effectiveness at driving cross-organizational solutions to systemic security risks that could impact GitLab's platform and customers | The count of merged MRs linked to risks in the [Product Security Risk Register](https://gitlab.com/gitlab-com/gl-security/security-assurance/security-risk-team/storm-risk-register/-/issues/?sort=created_date&state=opened&label_name%5B%5D=Department%3A%3AProduct%20Security&first_page_size=20) (Internal) | Baseline Required | Monthly | Monthly Product Security Risk Register Report (to be established) | This Monthly Product Security Risk Register Report will also detail other PSRR operational metrics like number of new risks documented, reviewed, assigned, prioritized, remediated, mitigated to an acceptable level, and closed. However, for purposes of executive-level metrics, we will focus on mitigations. After we have initial data, we will consider weighting these MRs, perhaps along risk severity levels. |
| **Customer Zero Feedback Delivered** | This metric tracks our effectiveness at partnering with product teams to validate that new security features meet real-world requirements and deliver value before they reach our customers | Manual count of C0 Issues completed and their outcomes | Baseline Required | End of Milestone | [FY26 Security Interlock Epic Comments](https://gitlab.com/groups/gitlab-com/gl-security/-/epics/350) (internal) | This metric is dependent upon submissions from Product and Engineering |
| **Percentage of product-applicable security processes effectively supported by GitLab features** | This metric measures our success in enabling Product Security teams to effectively secure GitLab using our own product features, demonstrating their real-world value for enterprise security teams and validating GitLab's All-in-One DevSecOps narrative | [TBD](https://gitlab.com/gitlab-com/gl-security/product-security/product-security-meta/-/issues/142) (Internal) | Baseline Required | TBD | TBD | The designation of 'product-applicable' accounts for the possible existence of GitLab-specific security processes that lack utility for GitLab customers. We will evaluate these as they are identified. |
| **Thought Leadership Contributions** | This metric tracks our active efforts to position GitLab as a security thought leader, influencing both internal practices and the industry | Count of public blog posts, conference talks, interviews, or other public works | Baseline Required | Quarterly | End-of-Quarter Readout Issue | |
| **Direct Security Feature Contributions** | This metric tracks our team's delivery of security features and improvements that enhance our security posture, reduce platform risk, and enable GitLab and its customers to create secure software | [The count of merged MRs by SPA with the label "ProdSec-SPA-Contribution" applied](https://gitlab.com/groups/gitlab-org/-/merge_requests/?sort=created_date&state=merged&label_name%5B%5D=ProdSec-SPA-Contribution) | Baseline Required | Quarterly | End-of-Quarter Readout Issue | This likely needs to mature and take into account MR weight/complexity. We will iterate over time after we start tracking. |

### Operational Metrics

| **FY26 Key Metric** | **Why It Matters** | **How it's Calculated** | **Target Thresholds** | **Measurement Frequency** | **Reporting Mechanism** | **Additional Notes** |
| ------ | ------ | ------ | ------ | ------ | ------ | ------ |
| **Security Research Identified Vulnerabilities** | This metric tracks our Security Research Team's effectiveness at proactively identifying vulnerabilities before they can impact GitLab or our customers | Count of bug::vulnerability identified by Security Research over time, weighted by severity ([sample GLQL](https://gitlab.com/gitlab-com/gl-security/security-research/sec-research/-/issues/250#note_2245509822)) | Baseline Required | Quarterly | End-of-Quarter Readout Issue | |
| **PSRR Operational Metrics: Number of new well-articulated risks documented, reviewed, assigned, prioritized, remediated, mitigated to an acceptable level, and closed** | These metrics provide comprehensive visibility into our Product Security Risk Register's effectiveness at identifying, processing, and resolving security risks throughout their lifecycle. | [TBD](https://gitlab.com/gitlab-com/gl-security/product-security/product-security-meta/-/issues/166) | Baseline Required (See Notes) | Monthly | Monthly Product Security Risk Register Report (to be established) | Early in FY26, we expect to see the number of newly documented risks rise and exceed the number of those prioritized, addressed, and closed. After this initial influx, we should see more balance among these metrics. |

## Review and Updates

This charter will be updated quarterly to ensure alignment with company and divisional priorities, the GitLab Security product roadmap, and critical risks in the StORM and Product Security Risk Registers.

Next scheduled review: March 1, 2026
