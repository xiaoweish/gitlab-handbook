---
title: "PSIRT Scope and Intersections with Security Teams"
description: PSIRT scope
---

## PSIRT Scope

PSIRT manages and responds to security vulnerabilities identified in GitLab's in-market products and services, and in some cases in experimental and beta features. PSIRT's first priority is critical or high severity issues caused by code defects or design flaws in our products or services that we have confirmed POC exploitability of, followed by lower severity issues that have been reported to GitLab via our bug bounty program and may present brand risk should they be publicly disclosed prior to remediation.

The term “GitLab products/services” in the table below should be understood to be inclusive of all [GitLab platform offerings](https://docs.gitlab.com/subscriptions/choosing_subscription/#choose-an-offering), along with components necessary for operation of GitLab features including, but not limited to, LSP, AI Gateway, runners, etc.  PSIRT is also responsible for some non-product technology such as [customers.gitlab.com](http://customers.gitlab.com) as a secondary priority.

“Report” in this context is limited to the domain of PSIRT (i.e., not Vuln Management output). These reports primarily come from the following sources:

- HackerOne
- Internal research
- Customers
- Public/News
- Internal Security Research
- Security tooling with demonstrable exploitation

## PSIRT Case Types

While important to remediate promptly, critical and high severity vuln *reports* should not trigger an immediate SIRT/PSIRT incident until risk to customers has been validated.  We want to ensure GitLab's emergency response resources are used judiciously and not deplete the reserves of engineering or security teams unnecessarily.

- Vulnerability Investigations
  - The majority of cases are expected to be handled by PSIRT/ProdSec without SecOps involvement.
  - Joint investigation edge cases are documented in the table below.  
- All Heightened Watch and Incident Cases have PSIRT and SecOps engagement.

| Vulnerability Investigation | Criteria | Investigation process |
| :---- | :---- | :---- |
|  | PSIRT (only):<br>- All Low and Medium vulnerability submissions received through H1; these are currently automatically filed for development<br>- High vulnerability submissions that align to the [Incident Severity table](/handbook/engineering/infrastructure/incident-management/#severities)<br>- Report of high or critical vulnerability in GitLab products/services with no IOC<br>- Report of vulnerability that \*could\* allow account takeover, if root cause is the software, with no indication of active account takeover<br>- Responsibly disclosed report of subdomain takeover<br>- Report of most vulnerabilities in **source code** or **GitLab products/services** with no KEV Report of vuln in an in-scope domain <br>- Any report that isn’t defined in this table | Refer to [PSIRT Case Lifecycle](/handbook/security/product-security/psirt/runbooks/psirt-case-lifecycle/) and [HackerOne Process](/handbook/security/product-security/psirt/runbooks/hackerone-process/) runbooks  |
|  | PSIRT / SIRT Joint Investigation:<br>- Report of misconfiguration/flaw in production infrastructure<br>- Credentials exposed **by the operation of the software**<br>- Subdomain takeover by malicious or unknown actor | Process to be defined with SIRT when they have an investigation process  |
| **Heightened Watch** | **Criteria**More urgency than Investigation, but not a full blown Incident. May be upgraded to **Incident** if threat landscape changes (public POC, or IOCs). | **Heightened watch process** |
|  | - Private disclosure (H1, etc) of critical vulnerability with no public POC or SecOps confirmed IOC’s<br>- Internal identification of critical vulnerability with no public POC or SecOps confirmed IOC’s<br>- Tooling or public identification of a third party / supply chain critical vulnerability on KEV (log4j scenario) | Process to be defined with SIRT<br>PSIRT needs the SecOps Signals Intelligence team to have or build detections \-  if we have no detections we may need to go straight to incident due to lack of visibility.  Once Detections are established, if no IOCs are identified we may revert case to Heightened Watch. |
| **Incident** | **Criteria** | **Incident process** |
|  | - Report of high/critical vulnerability in any feature or GitLab product with active IOC or public disclosure<br>- Critical or High severity GitLab vulnerability that researcher posts online without reporting to H1<br>- In Dedicated, any report of cross-tenant activity (data leakage, access)<br>- Report that specific user data, especially PII, of a customer is actively being exposed by a flaw in any feature or GitLab product<br>- Any report of a GitLab 0-day (exploit, not just vuln) in the press<br>- Any direct press inquiry implicating GitLab in a supply chain 0-day<br>- Any confirmed critical severity supply chain attack where GitLab is exploitable | Refer to [Handling priority::1/severity::1 Issues](/handbook/security/product-security/psirt/runbooks/handling-s1p1/) and [Working with SIRT](/handbook/security/product-security/psirt/runbooks/working-with-sirt/).<br>PSIRT needs the SIRT team to handle Incident Command still, due to staff capacity limitations, however several of our new processes may help make this lighter-weight for SIRT. |

## Intersections with SIRT

### SIRT Scope

PSIRT may receive reports of issues that fall wholly within SIRT scope and will hand these off to the SecOps organization. Any reports that are not caused by a code defect or design flaw for engineering teams to remediate do not require PSIRT involvement other than HackerOne finder management and will be handed off to SIRT to handle according to their internal processes. These include:

- Leaked credentials/tokens or credentials/tokens exposed in a commit, repository, etc
- Report of leak of user data NOT caused by product (e.g., credentials of employee stolen by phishing and used to access user data)
- Report of misconfiguration/flaw in corporate infrastructure
- Security MR pushed to public prior to release

### Workflows in incident phases for SIRT and PSIRT

| Incident phase | SIRT | PSIRT |
| :---- | :---- | :---- |
| Identification | - Determine whether the reported security or privacy event is in actuality security or a privacy event<br>- Determine the incident severity and priority<br>- Monitor for exploitation using indicators provided by PSIRT | - Advise on the severity of product-related incidents by calculating CVSS scores<br>- Help identify key indicators and what to look for in logs by reproducing the vulnerability<br>- Provide technical details such as endpoints, parameters, or specific conditions used in the exploitation of the vulnerability<br>- Clarify the technical scope and impact of product vulnerabilities |
| Containment | - Prevent the spread of unauthorized or malicious use of the affected system or data<br>- Mitigates the root cause of the incident to prevent further damage or exposure<br>- Determine if it is safe to continue operations with the affected system | - Advise on remediation efforts, such as creating WAF rules or temporary mitigations<br>- Recommend disabling specific functionality to limit risk exposure<br>- Provide guidance on the effectiveness and potential side effects of proposed containment measures |
| Eradication | Remove the attackers’ access to the environment or the targeted system<br>- Strengthen the controls surrounding the affected system | - Advise on permanent fixes and patches<br>- Review proposed code changes for security effectiveness<br>- Provide technical validation that the root cause has been addressed |
| Report | Oversee restoration of any system operations, if required<br>- Implement additional monitoring controls<br>- Update the incident record with any relevant details | - Draft technical vulnerability descriptions for inclusion in incident communications<br>- Provide vulnerability summaries and technical details to the communications team for review and external disclosure<br>- Support SIRT in documenting the technical aspects of product-related incidents |

### Exit criteria from incident to PSIRT monitoring of engineering work

In some incidents, it may be appropriate to end the incident after the danger has passed but engineering work continues to implement a permenent solution. PSIRT is responsible for working with engineering as they release the fix and communicating to customers via the release process. These situations include: 

- critical vulnerabilities with active exploitation that we think can be mitigated through infrastructure stopgaps
- critical vulnerabilities with active exploitation that can be mitigated by changing a setting in the software temporarily

Before ending an incident and turning it over to PSIRT for fix validation and release communications, the following criteria must be met: 

- a short term mitigation that prevents exploitation on .com has been rolled out
- active exploitation is mitigated and there are no reports of active exploitation from customers
- there is additional long tail engineering work to roll out a permanent fix 

## Intersections with Vulnerability Management 

To be defined: handoffs to Vuln Mgmt for third party supply chain vulns that are not high/critical or have confirmed POC

## Intersections with Infrastructure 

To be defined: handoffs to Infrastructure for infrastructure-related vulnerabilities and configurations
