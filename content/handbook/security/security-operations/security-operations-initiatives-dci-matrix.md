---
title: "Security Operations Initiatives - DCI Matrix"
description: "This matrix defines roles and responsibilities for Security Operations initiatives using GitLab's DCI (DRI-Consulted-Informed) framework. It clarifies decision-making authority and collaboration patterns across SecOps teams—including Security Logging, SIRT, Signals Engineering, Trust and Safety, and Red Team to ensure efficient delivery of security capabilities that support threat detection, incident response, offensive security testing, user safety, and compliance requirements."
---

## Security Logging Initiatives - DCI Matrix

### Purpose

This matrix defines roles and responsibilities for Security Operations initiatives using GitLab's DCI (DRI-Consulted-Informed) framework. It clarifies decision-making authority and collaboration patterns across SecOps teams—including Security Logging, SIRT, Signals Engineering, Trust and Safety, and Red Team to ensure efficient delivery of security capabilities that support threat detection, incident response, offensive security testing, user safety, and compliance requirements.

### How to Use This Matrix

- Identify the **DRI** for each initiative - they own the outcome and make final decisions
- **Consult** with teams marked "C" to gather input and ensure alignment
- **Inform** teams marked "I" to keep them updated on progress
- When multiple teams need coordination, the DRI is responsible for facilitating collaboration

| Activity/Deliverable | Security Logging Team | SIRT | Signals Engineering | GRC/Compliance | SecOps Leadership |
|---------------------|--------------------------|------|-------------------|--------------|---------------------|
| **SIEM Platform Management** | **DRI** | C | C | I | I |
| **Log Source Onboarding** | **DRI** | C | C | I | I |
| **Security Logging Standard** | **DRI** | C | C | C | I |
| **Platform Migration** | **DRI** | C | C | C | I |
| **Detection Rule Development** | C | C | **DRI** | I | I |
| **Detection Data Requirements** | C | C | **DRI** | I | I |
| **Alert Triage & Response** | I | **DRI** | C | I | I |
| **Incident Response Log Support** | C | **DRI** | I | I | I |
| **Compliance Audit Data Extraction** | **DRI** | I | I | C | I |
| **Logging Gap Identification** | C | **DRI** | **DRI** | C | I |
| **Logging Requirements Definition** | C | C | C | **DRI** | I |
| **SIEM Query Optimization** | **DRI** | C | C | I | I |
| **Log Data Retention Policy** | **DRI** | C | I | **DRI** | C |
| **Security Monitoring Workflows** | C | **DRI** | C | I | I |
| **Platform Training & Adoption** | **DRI** | C | C | I | I |
| **Detection Engineering Metrics** | C | I | **DRI** | I | C |
| **Threat Hunting Support** | C | **DRI** | C | I | I |

### Key Definitions (DCI Framework)

- **DRI (Directly Responsible Individual)**: Ultimately accountable for success/failure; makes final decisions
- **C (Consulted)**: Provides input/expertise; two-way communication
- **I (Informed)**: Kept updated on progress; one-way communication

### Key Collaboration Patterns

1. **Signals Engineering → SIRT Flow**: Signals Engineering creates detections that generate alerts consumed by SIRT for incident response
2. **Logging Gaps**: Both SIRT (from incident response) and Signals Engineering (from detection needs) identify gaps; Security Logging implements solutions
3. **GRC Compliance**: GRC defines compliance requirements; Security Logging executes and provides audit data
4. **Security Ops Leadership**: Provides strategic direction and approves significant changes
