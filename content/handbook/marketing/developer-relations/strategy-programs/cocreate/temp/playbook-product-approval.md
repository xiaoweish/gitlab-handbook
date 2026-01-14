# Playbook: Getting Product Approval for a Co-Create Issue

This playbook covers the process for securing Product Manager approval when a customer wants to work on an issue that isn't already on the curated Co-Create list.

---

## When to Use This Playbook

| Scenario | Action |
|----------|--------|
| Customer wants to work on an issue with the `~co-create` label | **No approval needed** - proceed directly to qualification |
| Customer wants to work on an issue without `~co-create` label | **Use this playbook** |
| Customer has a feature idea not yet captured as an issue | Create the issue first, then **use this playbook** |
| Account team nominates an issue for the curated list | **Use this playbook** |

---

## Prerequisites Before Contacting PM

Gather this information before reaching out:

| Information | Why It Matters |
|-------------|----------------|
| **GitLab issue link** | PM needs to review the specific issue |
| **Customer name and tier** | Demonstrates strategic value |
| **Customer's use case** | Helps PM understand the business need |
| **Customer's timeline** | Affects prioritization discussion |
| **Technical team readiness** | Shows customer commitment |

**Tip**: If the customer doesn't have a specific issue, search [GitLab Issues](https://gitlab.com/gitlab-org/gitlab/-/issues) first. There may already be an issue that matches their need.

---

## Step 1: Identify the Right Product Manager

Use the [GitLab Product Categories page](https://handbook.gitlab.com/handbook/product/categories/) to find the PM responsible for the relevant area.

**Quick lookup process:**
1. Identify the GitLab feature area (e.g., "Package Registry", "CI/CD Pipelines", "Security Scanning")
2. Navigate to the [Product Categories](https://handbook.gitlab.com/handbook/product/categories/) page
3. Find the Stage → Group → Category that matches
4. Note the PM listed for that category

**If unclear which PM owns it:**
- Check the issue labels for stage/group hints (e.g., `~devops::package`, `~group::pipeline authoring`)
- Ask in `#product` Slack channel
- Reach out to Contributor Success team for guidance

---

## Step 2: Assess Issue Readiness

Before contacting the PM, quickly assess the issue's current state:

### Ready for Co-Create
- ✅ Clear problem statement
- ✅ Defined scope/acceptance criteria
- ✅ Assigned milestone (not just Backlog)
- ✅ Weight estimated
- ✅ No open technical debates

### Likely Needs Work First
- ⚠️ Issue is in "problem validation" or "solution validation" phase
- ⚠️ Multiple competing technical approaches being discussed
- ⚠️ No milestone assigned
- ⚠️ Recent significant scope changes
- ⚠️ Blocked by other issues

**If the issue isn't ready**: Consider whether the customer can wait, or discuss with the PM what would be needed to get the issue Co-Create ready.

---

## Step 3: Loop in the PM

### Where to Have the Conversation

Bring the PM into the existing conversation rather than starting a separate thread:

| Situation | Channel |
|-----------|---------|
| Customer-specific channel already exists | `#cocreate-initiative-[customer]` - tag the PM there |
| No customer channel yet | `#cocreate-initiative` - start the conversation there |

This keeps context visible to the account team and avoids fragmented conversations.

### What to Include When Tagging the PM

- Link to the issue
- Brief context on the customer's use case
- Why the customer wants to work on this specific issue
- Any timeline considerations

### What PMs Evaluate

When you reach out, the PM will assess:

| Criterion | What They're Looking For |
|-----------|-------------------------|
| **Roadmap alignment** | Does this fit with planned direction? |
| **Maintenance burden** | Can Engineering support this long-term? |
| **Scope appropriateness** | Is this achievable in a Co-Create engagement? |
| **Community benefit** | Will this help more than just this customer? |
| **Technical readiness** | Is the issue well-defined enough to start? |

---

## Step 4: Handle the Response

### PM Says "Yes"
1. Thank them and confirm they'll add the `~co-create` label (or ask if you should)
2. Ask if there's anything specific to note for the on-site engineer
3. Update your tracking issue with PM approval date and any notes
4. Proceed with customer qualification

### PM Says "Yes, but needs work first"

Common scenarios and responses:

| PM Says | Your Response |
|---------|---------------|
| "Issue needs clearer scope" | Ask: "Would you be able to refine the scope, or should we schedule a call with the customer to clarify requirements?" |
| "Needs technical design first" | Ask: "What's the timeline for that? Should we pause or can the customer help with the design?" |
| "Need to check with Engineering" | Ask: "Should I reach out to the EM, or will you loop them in?" |

**Key question to ask**: "What would need to happen for this to be Co-Create ready, and what's a realistic timeline?"

### PM Says "Not aligned with roadmap"

This doesn't always mean "no" - probe further:

1. **Ask for specifics**: "Can you help me understand why? Is it the approach, the timing, or the feature itself?"

2. **Explore alternatives**: "Is there a related issue that would address a similar need and fit better?"

3. **Check for flexibility**: "If the customer is willing to adjust the approach, would that change things?"

**If it's a firm no:**
- Thank the PM for their time
- Return to the Account Team with the feedback
- Help identify alternative contribution opportunities for the customer

### PM Says "This issue is too early"

Issues in "problem validation" or without clear technical direction aren't ready for Co-Create.

**Questions to ask:**
- What milestone do you expect this to be ready for development?
- Is there anything the customer's use case could help clarify?
- Are there any related issues that might work in the meantime?

**Decision point**: If the timeline is 3+ months, recommend the customer consider a different contribution opportunity while waiting.

### PM is Unresponsive (>3 business days)

1. **Send a polite follow-up** in the same channel

2. **Try alternative channels**:
   - Tag them in the GitLab issue
   - Ask in their team's Slack channel
   - Reach out to their Engineering Manager

3. **Escalate if needed** (see escalation section below)

---

## Step 5: Escalation Path

Use escalation sparingly and only when:
- PM is unresponsive after multiple attempts (5+ business days)
- PM declines but reasoning seems inconsistent with GitLab's open source values
- Customer opportunity is time-sensitive and strategic

### Escalation Steps

1. **First**: Reach out to the relevant Engineering Manager for the group
2. **Second**: Contact the Group Product Manager (PM's manager)
3. **Third**: Raise in `#cocreate-initiative` for Contributor Success leadership guidance

### When NOT to Escalate

- PM gave a reasonable "no" based on product direction
- Issue genuinely isn't ready for contribution
- Timeline just doesn't work out
- There's a better alternative issue available

---

## Step 6: Document the Outcome

Update your tracking issue with the PM's response and any relevant context from the conversation. This ensures the account team and anyone picking up the engagement later has visibility into what was discussed and decided.

---

## Quick Reference: Common Scenarios

| Situation | Likely Path |
|-----------|-------------|
| Customer found a `~Seeking community contributions` issue | Usually straightforward - confirm with PM and proceed |
| Customer wants to fix a bug they reported | Good fit - PM typically receptive |
| Customer wants a feature that benefits only them | May not align - explore if scope can be broadened |
| Issue has active MR from GitLab engineer | Likely conflict - find alternative |
| Issue is in a security-critical area | Extra scrutiny required - may need Staff+ engineer review |
| Issue requires architectural changes | Complex - PM will likely need Engineering input |

---

## Related Resources

- [GitLab Product Categories](https://handbook.gitlab.com/handbook/product/categories/) - Find the right PM
- [Curated Co-Create Issues](https://cocreate.gitlab.com/?label=co-create) - Pre-approved issues
- [Co-Create Assessment Criteria](link-to-handbook-section) - What makes an issue suitable
- [First Playbook: New Lead from CSM/AE](https://docs.google.com/document/d/1KztoNkTcb3fFF9HbUcpEr0kqOex99NvHhs8s38IYOd4/edit) - Lead handling process
