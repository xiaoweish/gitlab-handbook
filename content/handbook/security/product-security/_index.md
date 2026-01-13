---
title: "Product Security"
description: "Product Security's mission is to set the standard for product security by fostering a culture of rapid innovation and secure product delivery. We are committed to leveraging the GitLab platform, embodying the pinnacle of internal usage ('dogfooding') practices."
---

## Purpose

This handbook section serves as the central resource for all Product Security documentation. It enables stakeholders to find security guidance, request services, and understand how Product Security operates.

## Scope

**In Scope:**

- Security guidance for GitLab product development
- Vulnerability management processes
- Security review and assessment services
- Risk management for product security

**Out of Scope:**

- [Security Operations](/handbook/security/security-operations/) (incident response, threat detection)
- [Security Assurance](/handbook/security/security-assurance/) (compliance, risk assessments)
- [Security Policies and Standards](/handbook/security/policies_and_standards/)

**DRI:** VP, Product Security

## Quick Links by Stakeholder Type

| I am... | I need to... | Go to... |
|---------|--------------|----------|
| **Engineering/Product** | Request a security review | [Security Reviews](for-engineering-and-product/self-service/security-review/) |
| **Engineering/Product** | Report a vulnerability | [Report a Vulnerability](for-engineering-and-product/self-service/report-vulnerability/) |
| **Engineering/Product** | Understand security SLAs | [SLA Framework](for-engineering-and-product/standards/sla-framework/) |
| **Engineering/Product** | Learn about threat modeling | [Threat Modeling](processes-procedures/workflows/security-reviews/threat-modeling/) |
| **Customer** | Learn how GitLab secures its product | [External Resources](external-resources/) |
| **Product Security Team Member** | Find team runbooks | [Teams](teams/) |
| **Anyone** | Understand a cross-team process | [Processes & Procedures](processes-procedures/) |

## Product Security Services Catalog

| Service | Description | How to Request | Team |
|---------|-------------|----------------|------|
| Application Security Review | Design and code security assessment for features | [AppSec Review Template](https://gitlab.com/gitlab-com/gl-security/product-security/appsec/appsec-reviews/-/issues/new?issuable_template=AppSec%20Review) | Application Security |
| Infrastructure Security Review | Cloud and infrastructure security assessment | [InfraSec Review Template](https://gitlab.com/gitlab-com/gl-security/product-security/product-security-engagements/product-security-requests/-/issues/new?description_template=infrasec-security-review) | Infrastructure Security |
| Threat Modeling | PASTA-based threat analysis for features | [Threat Model Template](https://gitlab.com/gitlab-com/gl-security/product-security/appsec/threat-models/-/issues/new?issuable_template=Threat%20Model) | Application Security |
| Vulnerability Triage | Assessment of reported vulnerabilities | [HackerOne](https://hackerone.com/gitlab) or GitLab Issue | PSIRT |
| Production Readiness Review | Security review for production deployments | [Production Readiness Template](https://gitlab.com/gitlab-com/gl-security/product-security/product-security-engagements/product-security-requests/-/issues/new?description_template=infrasec-production-readiness) | Infrastructure Security |
| Customer Zero Validation | Security feature validation before release | [Customer Zero Request](security-platforms-architecture/security-interlock/request-customer-zero-validation/) | Security Platforms & Architecture |

## What is Product Security at GitLab?

At GitLab, product security encompasses a broad range of cybersecurity disciplines that enable product and engineering teams to design, develop, deploy, maintain, and refine GitLab's technologies securely. This goes beyond the conventional confines of security, covering everything from protecting developer workstations to ensuring the integrity of our production environments.

Aligned with GitLab's overarching information security strategy and its three-year plan, the Product Security Department (PSD) within the Security Division is responsible for crafting and directing a comprehensive vision to bolster the cybersecurity posture of the GitLab platform.

### The Product Security Mission

Our mission is to set the standard for product security by fostering a culture of rapid innovation and secure product delivery. We are committed to leveraging the GitLab platform, embodying the pinnacle of internal usage ('dogfooding') practices. By maintaining close collaboration with product teams and contributing significant security features and capabilities to the GitLab codebase, we aim to enhance our operations and be a vital driver of the broader GitLab vision.

### Multi-Year Product Security Mission

Our comprehensive, [multi-year product security mission](https://internal.gitlab.com/handbook/security/product_security/product_security_strategy/) can be found in our internal handbook.

## Teams and Responsibilities

| Team | Primary Responsibilities | How to Contact |
|------|-------------------------|----------------|
| [Application Security](teams/security-platforms-architecture/application-security/) | Security reviews, threat modeling, secure development guidance, stable counterparts | `@gitlab-com/gl-security/product-security/appsec` on GitLab, `#security_help` on Slack |
| [PSIRT](teams/vulnerability-management-org/psirt/) | Coordinated vulnerability disclosure, security releases, incident response for product vulnerabilities | `@gitlab-com/gl-security/product-security/psirt-group` on GitLab, `@psirt-team` on Slack |
| [Infrastructure Security](teams/infrastructure-security/) | Cloud security, infrastructure reviews, deployment security, Teleport | `@gitlab-com/gl-security/product-security/infrastructure-security` on GitLab, `#security-infrasec` on Slack |
| [Vulnerability Management](teams/vulnerability-management-org/vulnerability-management-team/) | Vulnerability tracking, SLA management, VulnMapper automation | `#g_security_vulnmgmt` on Slack |
| [Product Security Engineering](teams/vulnerability-management-org/product-security-engineering/) | Security automation, tooling development | `#g_security_vulnmgmt` on Slack |
| [Security Platforms & Architecture](teams/security-platforms-architecture/) | Risk register, security research, architecture reviews, Customer Zero | `@security-platforms-architecture` on Slack |
| [Security Research](teams/security-platforms-architecture/security-research/) | Proactive vulnerability research, exploit development | `@gitlab-com/gl-security/security-research` on GitLab |
| [Security Architecture](teams/security-platforms-architecture/security-architecture/) | Application-layer architecture consultations, security standards | `@gitlab-com/gl-security/product-security/security-architecture` on GitLab |
| [Data Security](teams/data-security/) | Data classification compliance, secrets management, data security investigations | `@gitlab-com/gl-security/product-security/data-security` on GitLab, `#security-datasec` on Slack |

## How We Work Together

Success in product security is not confined to PSD or even the Security Division. It requires a concerted effort across the entire GitLab ecosystem. Collaboration is crucial, involving not just our security counterparts but the broader organization.

### Guiding Principles

- **Business Enablement**: PSD's role is to facilitate GitLab in achieving its business goals by ensuring product teams can operate both efficiently and securely, bolstering customer trust, and utilizing transparency as a strategic advantage.
- **Empathy and Accessibility:** Recognizing that the optimal security solution may not always align with business or customer needs, PSD prioritizes understanding and empathizing with these unique perspectives.
- **Pragmatism Over Perfection:** Addressing current challenges quickly and effectively is preferred over waiting for a perfect solution. PSD focuses on delivering incremental, tangible value through rapid, short-cycle initiatives.
- **Design for Rapid Iteration:** Our strategy and roadmaps are crafted to quickly identify and learn from suboptimal decisions by engaging with customers and stakeholders early and maintaining a tight feedback loop.
- **Data-Driven Decision Making:** Data drives our objectives, priorities, and actions, reducing the risk of failure or scope creep.
- **Scalability and Repetition:** PSD emphasizes scalable, repeatable processes over bespoke solutions, ensuring we can meet growing demands without proportional increases in resources.
- **Decentralization and Empowerment**: Acknowledging that product and engineering teams possess deep, specialized knowledge of their domains, PSD advocates for these teams to take ownership of security tasks like secure code reviews and threat modeling.
- **Integration with Reliability, Quality, Infrastructure, and Platform Engineering:** PSD's mission to mitigate product security flaws is inherently tied to improving overall product quality and reliability.

## Product Security Risk Register

Our Product Security Risk Register process details can be consulted on [this dedicated page](product-security-risk-management/risk-register/).

## Handbook Content Update Guidelines

All Product Security handbook content must follow these standards:

### Required Elements for Every Page

1. **Purpose statement**: Why does this page exist?
2. **Scope statement**: What does this cover and what is explicitly excluded?
3. **DRI identified**: Who owns this page?
4. **Actionable content**: What should the reader do with this information?
5. **Related pages linked**: Links to associated content (not duplicated content)

### Writing Standards

- **Be specific**: "Submit an issue in the security-review project" not "Contact the team"
- **Be explicit about who must do what**: "The Application Security Engineer adds the label" not "A label needs to be added"
- **State outcomes**: What happens after the reader takes action
- **Goal before method**: State what success looks like, then explain how to get there

### Anti-Patterns to Avoid

- **Never** copy process documentation to multiple locations
- **Never** create team-specific versions of department-wide processes
- **Never** document cross-team processes in team-specific pages
- **Never** create pages without clear ownership

For the complete guidelines, see the [Product Security Handbook Writing Guidelines](https://gitlab.com/gitlab-com/content-sites/handbook/-/blob/main/PRODUCT_SECURITY_HANDBOOK_GUIDELINES.md).

## Label Standardization

For information on Product Security label standards, see [Label Standards](processes-procedures/label-standards/).
