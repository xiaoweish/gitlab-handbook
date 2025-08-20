---
title: Organization Entitlement Overrides Management
description: "Workflow for GitLab Support managers to manage customer organization entitlement overrides in conjunction with Salesforce<>Zendesk sync"
---

## Organization Entitlement Overrides Management Workflow

Managing organization entitlement overrides is a critical process that allows Support managers to provide additional product access to customer organizations beyond their standard paid subscriptions. This workflow ensures proper authorization, documentation, and implementation of entitlement changes.

## Process Overview

### Initial Assessment and Authorization

#### Determining the Need for Override

Before implementing any entitlement override, managers must:

1. Verify the customer's current subscription level in Zendesk
2. Confirm the business justification for the override through one of these channels:
   - Direct customer escalation with business impact
   - Request from Sales or Customer Success teams
   - Internal support team recommendation for technical troubleshooting
3. Identify the specific entitlements needed and duration of the override

#### Getting Proper Authorization

**For temporary overrides (≤30 days):**

- Support Manager approval is sufficient
- Document the business justification in the related support ticket

**For extended overrides (>30 days):**

- Requires or Director approval
- Must include Sales/CS team acknowledgment

### Implementation Process

#### Step 1: Locate the Salesforce Account ID

1. Navigate to the customer's Salesforce account
2. Copy the 18-digit Salesforce Account ID from the URL or account details
3. Verify this matches the organization in Zendesk Global

#### Step 2: Create the Override Entry

1. Fork or create a new branch in the [organization-entitlement-overrides project](https://gitlab.com/gitlab-com/support/zendesk-global/organization-entitlement-overrides)
2. Edit the `overrides.yaml` file
3. Add a new array item with the required format:

```yaml
- salesforce_id: '001FEDCBA987654321'
  sub_dotcom_ultimate: true
  sub_ss_ase: true
```

**Important:** Remember that overrides are explicit - if you add `sub_ss_enterprise`, you must also add `sub_ss_ase` if both are needed.

**Note:** Syncronization to the corresponing Zendesk organization shoul take about 2 hours, if no update is made pelase reach out to support operations.

#### Step 3: Documentation and Review

Include in your merge request:

- **Business justification**: Why this override is necessary
- **Duration**: Expected timeframe for the override
- **Approval**: Reference to management approval
- **Related tickets**: Link to support tickets or escalations
- **Removal plan**: When and how the override will be removed

### Available Override Fields

| Field | Entitlement | Use Case |
|-------|-------------|----------|
| `sub_consumption_duo_enterprise` | GitLab Duo > Enterprise | AI-powered development features |
| `sub_consumption_duo_premium` | GitLab Duo > Premium | Basic AI assistance |
| `sub_consumption_eap` | Enterprise Agile Planning | Advanced project management |
| `sub_dotcom_premium` | GitLab.com > Premium | SaaS premium features |
| `sub_dotcom_ultimate` | GitLab.com > Ultimate | SaaS ultimate features |
| `sub_sm_premium` | Self-Managed > Premium | On-premise premium |
| `sub_sm_ultimate` | Self-Managed > Ultimate | On-premise ultimate |
| `sub_ss_ase` | Support Services > ASE | Application Security Engineer support |
| `sub_ss_growth` | Support Services > Success Advanced | Advanced customer success |
| `sub_ss_enterprise` | Support Services > Success Signature | Enterprise-level support |

### Review and Approval Process

#### Merge Request Requirements

All override merge requests must include:

- Clear title indicating the customer and change type
- Detailed description with business justification
- Manager approval comment
- Timeline for removal (if temporary)
- Link to related support documentation

### Managing Active Overrides

#### Monitoring and Review

Support managers should:

1. Maintain a quarterly review of active overrides
2. Remove expired or no longer needed overrides promptly
3. Update documentation when override purposes change
4. Coordinate with Sales/CS teams for permanent subscription changes

---

**Note:** This process complements but does not replace standard subscription management through Sales operations. Overrides should be temporary solutions while permanent subscription changes are processed through appropriate channels.
