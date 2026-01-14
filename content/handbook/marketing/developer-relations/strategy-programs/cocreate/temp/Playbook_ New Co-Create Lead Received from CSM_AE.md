## Playbook: New Co-Create Lead Received from CSM/AE

This playbook covers the Program Manager's response workflow when an Account Team member (CSM, AE, or SA) surfaces a potential Co-Create opportunity. 

### Trigger

A CSM, AE, or SA reaches out (typically via Slack) with a customer interested in Co-Create.

### Initial Assessment (Same Day)

Review what information the Account Team has provided:

| Information | Action if Missing |
| ----- | ----- |
| Customer name | Ask immediately |
| Account tier (Premium/Ultimate) | Check SFDC or ask |
| Specific issues or feature areas | Note as TBD \- will explore in discovery |
| Customer contacts identified | Ask who from customer side is interested |
| Context (escalation, roadshow, proactive outreach) | Ask what prompted the interest |

**Tip**: Leads arrive in different states. Some come with specific GitLab issues already identified (like support escalations), others are exploratory. Both are valid starting points.

### Respond to Account Team

Reply within 1 business day with:

1. Acknowledgment and enthusiasm  
2. Any clarifying questions from assessment above  
3. Proposed next step (usually: "Let's schedule a quick sync" or "I'll create the tracking issue")

Example response:

"Thanks for bringing this forward\! \[Customer\] sounds like a great fit. Before I create the tracking issue, can you confirm they're on Ultimate and who from their side expressed interest? Happy to schedule a quick call to align on approach."

### Check for Timing Considerations

Before pushing forward, ask the Account Team:

* Is there an active escalation or sensitive situation with this customer?  
* Is there an existing regular call we could join vs. scheduling something new?  
* Any upcoming renewals or expansion conversations to be aware of?

**Why this matters**: Joining an existing customer call (like a CSM weekly sync) can be more effective than scheduling a separate meeting. If there's an active escalation, the Account Team may need to resolve that first.

### Create Tracking Issue

Once you have basic information confirmed, create the Initial Engagement issue in the [Co-Create Program project](https://gitlab.com/gitlab-org/developer-relations/strategy-programs/contributor/co-create-program):

1. Use the `Company Name - Initial Engagement` template  
2. Assign yourself and the CSM  
3. Add to the appropriate customer epic (create one under [Contributor epic](https://gitlab.com/groups/gitlab-org/developer-relations/strategy-programs/contributor/-/epics) if needed)  
4. Apply `Strategy Programs::Co-Create` label  
5. Tag the Account Team member in a comment with next steps

### Determine Path Forward

Based on information gathered, choose the appropriate next step:

| Scenario | Next Step |
| ----- | ----- |
| Customer has specific issues in mind | Verify issues exist, check with relevant PM for co-create suitability before discovery call |
| Customer interest is exploratory | Schedule discovery call to understand their goals; use [Co-Create Pitch Deck](https://docs.google.com/presentation/d/1B6DuuqPdBbFiwJuWhbJxBe-1nhw7rbVKPeUaRivJUr0) |
| Lead came from event/roadshow | Connect with GitLab attendee (often Technical Lead) for context before reaching out |
| Account Team wants alignment first | Schedule internal sync before customer contact |

### Schedule the Discovery Call

Coordinate with Account Team to schedule the discovery call. See Discovery Call Agenda for meeting structure.

**Attendees**:

* Program Manager (you)  
* CSM (required)  
* SA (if technical depth needed)  
* Customer: Engineering lead \+ manager ideally

**Don't create the dedicated Slack channel yet** \- wait until after discovery call confirms mutual fit.

### Update Tracking

After each interaction, update the Initial Engagement issue:

* Check off completed tasks  
* Add notes   
* Update status field as appropriate

### Common Scenarios

**"Customer is dealing with an escalation right now"** Acknowledge timing, offer to wait, and set a reminder to follow up in 2-3 weeks. Keep the tracking issue open with a note.

**"Customer wants a feature that isn't on our roadmap"** This is still worth exploring \- see Getting Product Approval for a Co-Create Issue playbook. The discovery call can help clarify if the contribution aligns with product direction.

**"Customer already submitted via the application form"** Check the form responses, merge information with what Account Team provided, and proceed to discovery call scheduling.

