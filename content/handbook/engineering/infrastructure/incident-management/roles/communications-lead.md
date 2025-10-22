 ---
 title: Incident Roles - Communications Lead
 ---
 

## Role Assignment
 
 A separate Communications Lead is assigned based on need, and not automatically paged.
 Incident Leads may play this role by default

- **GitLab.com**: Communications Managers On Call (CMOC) performs the role
- **Dedicated**: GitLab Dedicated Communications Manager On Call (GDCMOC) performs the role

## Core Responsibilities

The Communications Lead is responsible for three main areas of communication:

### 1. Customer-Facing Communications
- Incident status updates
- Required customer actions
- Legal notices when applicable
- **Note**: Public RCAs are out of scope for this role, and are covered [through our RCA process](https://gitlab.com/gitlab-com/gl-infra/gitlab-dedicated/team/-/blob/main/runbooks/on-call.md?ref_type=heads#external-rcas)

### 2. Internal Communications
- Information about impacted customers
- Details of what information has been shared with customers
- Coordination with internal stakeholders

### 3. Status Page Management
- **GitLab.com**: Regular updates to [status.gitlab.com](https://status.gitlab.com/) via Status.io
- **Dedicated**: Updates to Switchboard Communications page

## Detailed Workflows

### Public Incident Communications Cadence

The Communications Lead must maintain regular update schedules:

#### GitLab.com
- Follow the [established frequency guidelines](/handbook/support/workflows/cmoc_workflows/#frequency-of-updates)
- Coordinate with Incident Manager for update content
- Use `/woodhouse incident post-statuspage` in Slack to create incidents on Status.io
- Manual updates follow [these instructions](/handbook/support/workflows/cmoc_workflows/#stage-2-manage)

#### Dedicated
- **S1/S2 incidents**: Updates every 60 minutes
- **Initial response**: Immediate status page message upon incident confirmation
- **Ongoing updates**: Automated canned messages every 60 minutes
- **Coordination**: 5-10 minute sync calls with Incident Manager to gather update information

### Status Page Management Process

1. **Incident Creation**
   - Create incident on appropriate status page immediately upon confirmation of customer impact
   - Coordinate with Incident Responder(s) and Incident Manager before making public communications
   - Avoid rushing communications before understanding full impact scope

2. **Regular Updates**
   - Maintain consistent update cadence based on severity
   - Focus on providing immediate notification and actionable information for customers
   - Detailed technical information can be provided in follow-up communications

3. **Resolution Communications**
   - Clearly communicate when incident is resolved
   - Provide any necessary follow-up actions for customers
   - Reference where customers can find additional information

### One-Time Customer Communications

For special communications like bug notices or external communications:

1. **Draft Process**
   - Draft customer-facing communications based on incident details
   - Focus on customer impact and required actions

2. **Approval Process**
   - Seek review and approval via the [Customer Communications Approval Process](https://internal.gitlab.com/handbook/legal-and-corporate-affairs/legal-and-compliance/comms-approval-process/)
   - Coordinate with Legal, Corporate Communications, and other stakeholders as needed

3. **Delivery and Follow-up**
   - Ensure delivery coordination with CS Ops, Marketing, and relevant teams
   - Notify field teams of sent communications
   - Track delivery and customer responses

### Internal Communications Management

1. **Question Collection**
   - Monitor incident channels for internal questions
   - Add questions as private comments on incident issues
   - Collect and organize frequently asked questions

2. **Information Sharing**
   - Create internal FAQ documents shared as private comments on public issues
   - **Dedicated**: Manage customer channel threads and direct questions to Communications issue
   - Coordinate with support teams to ensure consistent messaging

3. **Stakeholder Coordination**
   - Notify GitLab stakeholders (Customer Success, Community team, Support) of incident status
   - Provide regular updates on customer communications sent
   - Coordinate with field teams on customer-specific concerns

### Customer Call Management

There are times when there's an individual customer requesting synchronous communication during incidents. Depending on the specific circumstances, the Communications Lead (in consultation with customer support, account teams and SREs) will decide if synchronous communication is the best option to resolve the customer's concern.

#### When Customer Calls Are Needed
- **Dedicated**: When incidents are highly impactful, long lasting, or both calls may be a helpful avenue for giving customers what they need to keep their own stakeholders and leadership informed.
- **GitLab.com**: Evaluated case-by-case, typically if there's a significant impact on only a single customer.
- **Trigger**: When direct customer interaction would help resolve the incident or address customer concerns

#### Communications Lead Role in Customer Calls

The Communications Lead attends customer calls for *a pre-agreed time period** to:

1. **Share Information with the Customer**
   - Explain current incident status and mitigation efforts
   - Respond to previously collected customer questions
   - Provide clear, non-technical updates appropriate for customer audience

2. **Perform Information Gathering**
   - Collect new customer questions
   - Document customer-specific impacts or concerns
   - Identify any required customer actions that would help with the incident. For example, gathering logs, identifying specific projects or contacting individual users.

3. **Coordination**
   - Propagate call information within GitLab via the incident channel, internal FAQs or other means as appropriate to the situation
   - Ensure decisions and action items from calls are properly tracked

#### Incident Lead Participation

Incident Leads should be available to help with customer calls if the Communication Lead believes they would be helpful as a technical resource. This is to ensure that technical expertise is there as needed, while allowing incident responders the space required to solve the incident.

- **Dedicated**: Incident Lead prepared to attend time-limited customer calls (maximum 10 minutes) at Communications Lead's discretion
- **GitLab.com**: Coordinate with Incident Lead for technical expertise when needed

## Key Principles

### Communication Timing
- **Immediate notification**: Customers expect prompt notification of incidents affecting them
- **Regular updates**: Consistent cadence is more important than detailed technical information
- **Quality vs. Speed**: Focus on synchronous signals and timely updates; detailed analysis can follow

### Coordination Requirements
- **Always coordinate** with Incident Responder(s) and Incident Lead before public communications
- **Avoid premature communication** that could create inaccurate perception of reliability impacts
- **Remember**: GitLab often declares incidents early and may downgrade severity as impact becomes clearer

### Scope Boundaries
- **In Scope**: Status updates, customer actions, immediate incident communications
- **Out of Scope**: Public RCAs, detailed technical analysis, long-term architectural discussions
- **Escalation**: When communications needs exceed role scope, escalate to Infrastructure Leadership

## Resources

### Key Resources

- [CMOC Workflows](/handbook/support/workflows/cmoc_workflows/) - Support team guidance
- [Customer Communications Approval Process](https://internal.gitlab.com/handbook/legal-and-corporate-affairs/legal-and-compliance/comms-approval-process/) - For special communications
- [Infrastructure Leadership Escalation](/handbook/engineering/infrastructure/incident-management/#infrastructure-leadership-responsibilities) - For role delegation

### Getting Started

New Communications Leads should review the [support handbook section](/handbook/support/workflows/cmoc_workflows/) for detailed operational guidance and onboarding information.
