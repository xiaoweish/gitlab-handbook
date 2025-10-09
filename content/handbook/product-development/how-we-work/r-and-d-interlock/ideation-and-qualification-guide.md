---
title: "R&D Interlock Ideation and Qualification Guide"
---

## Overview

This guide helps individual Engineering Managers (EMs) and Product Managers (PMs) systematically ideate and evaluate potential R&D Interlock items. The R&D Interlock process is designed for high-priority initiatives that require cross-functional alignment and significant resource commitment. This guide provides a self-service approach to generate ideas and assess whether they meet the criteria for interlock.

## When to Use This Guide

Use this guide:

- During quarterly planning preparation
- When you need to identify high-impact initiatives
- To evaluate if existing ideas qualify for interlock
- To prepare proposals before engaging cross-functional partners

## Part 1: Self-Service Ideation Process

### Step 1: Quick Data Scan

As an individual contributor, focus on data sources you can access independently:

#### For Engineering Managers

**Internal Signals**

- Review your team's on-call incidents from last quarter
- Check your team's technical debt backlog
- Look at performance dashboards for your services
- Review security scan results for your components
- Note recurring questions in engineering retrospectives

**Quick Wins to Look For**

- Performance improvements that would reduce infrastructure costs
- Security fixes that would prevent compliance issues
- Architectural changes that would unblock multiple teams
- Automation that would save significant engineering time

#### For Product Managers

**Customer Signals**

- Sort your product's issues by 👍 reactions
- Review recent support tickets tagged to your area
- Check win/loss notes mentioning your features
- Look at usage analytics for feature adoption gaps
- Review competitor feature announcements

**Quick Wins to Look For**

- Features repeatedly requested by multiple customers
- Gaps causing customer churn or preventing upgrades
- Workflow improvements that would reduce support tickets
- Competitive disadvantages in RFPs

### Step 2: Individual Ideation Techniques

#### The "Top 5" Exercise  

1. **List Your Top 5**
   - EMs: Top 5 technical problems slowing your team
   - PMs: Top 5 customer problems in your area

2. **For Each Problem, Answer**:
   - Who is impacted? (users, teams, systems)
   - How often does this occur?
   - What's the cost of NOT solving it?
   - What would "fixed" look like?

3. **Estimate Size**:
   - Could one engineer fix this in a quarter?
   - Would it need multiple engineers?
   - Are there dependencies on other teams?

#### The "What If" Generator  

Complete these prompts for your area:

- What if we could reduce [metric] by 50%?
- What if [recurring problem] never happened again?
- What if customers never complained about [issue]?
- What if engineers never had to [manual task]?
- What if we were best-in-class at [capability]?

#### The "Dependency Mapper" 

Think about your biggest pain points:

1. What do you wait on from other teams?
2. What do other teams wait on from you?
3. What shared components cause the most issues?
4. Where do handoffs break down?

*These often make good interlock candidates as they require cross-team coordination.*

### Step 3: Quick Initiative Sketching

For each potential idea, create a lightweight proposal using this template:

```markdown
## Initiative: [Name]

**Problem**: In one sentence, what's broken?

**Impact**: Who cares and why?
- Internal impact: [teams affected]
- External impact: [customers affected]
- Business impact: [metrics/money]

**Solution Sketch**: What would we build?
- Key capability 1
- Key capability 2
- Key capability 3

**Sizing Guess**:
- [ ] Small (< 1 FTE quarter) - probably not interlock
- [ ] Medium (1-2 FTE quarters) - potential interlock
- [ ] Large (3+ FTE quarters) - likely interlock

**Dependencies**:
- Need from other teams:
- Need from my team:

**Confidence**: How sure am I this would work?
- [ ] High (done similar before)
- [ ] Medium (new but feasible)
- [ ] Low (needs investigation)
```

## Part 2: Self-Evaluation Framework

### Quick Interlock Test

Run through this 5-minute evaluation for each initiative:

#### 1. The Size Test

```markdown
Is this ≥ 1 FTE quarter of work?
├─ Yes → Continue to test 2
└─ No → Can I combine with related work?
    ├─ Yes → Combine and re-evaluate
    └─ No → Not an interlock item
```

#### 2. The Track Test

```markdown
Is this primarily engineering-driven or product-driven?
├─ Engineering (E-track) → Internal improvements, no customer visibility
└─ Product (P-track) → Customer-facing features, external visibility
```

#### 3. The Dependency Test

```markdown
Count your dependencies:
- Teams needed: ___
- Shared components touched: ___
- External approvals required: ___

Total > 2 → Strong interlock candidate
Total = 1-2 → Possible interlock candidate
Total = 0 → Regular development work
```

#### 4. The Priority Test

Score each (0-3 points):

- Investment theme alignment: ___
- Customer/Business impact: ___
- Risk if we don't do it: ___

Total ≥ 6 points → Proceed with interlock

#### 5. The Confidence Test

```markdown
My confidence we can deliver this:
□ 100% → P1/E1 candidate
□ 80% → P2/E2 candidate
□ 50% → P3/E3 candidate
□ <50% → Needs more investigation
```

### Red Flags - When NOT to Interlock

Don't pursue interlock if your initiative is:

- A collection of small fixes or improvements
- Something your team can do independently
- Exploratory work without clear outcomes
- Regular feature development
- Primarily bug fixes

## Part 3: From Idea to Interlock Proposal

### Before Creating the Epic

1. **Quick Validation** (Do at least one):
   - Chat with one customer about the problem
   - Get a gut-check from an engineer on feasibility
   - Run the idea by your peer PM/EM
   - Check if similar work is already planned

2. **Partner Check**:
   - For E-track: Does the PM agree this is important?
   - For P-track: Does the EM agree this is feasible?

### Creating Your GitLab Issue for Tracking

Use this template to track your ideation and evaluation:

```markdown
## Interlock Ideation Tracker

### My Focus Area
- Team/Stage/Group: 
- Investment Theme Alignment:

### Ideation Progress
- [ ] Completed data scan
- [ ] Generated initial idea list
- [ ] Sketched top 3-5 initiatives
- [ ] Self-evaluated each initiative
- [ ] Identified 1-2 strong interlock candidates

### Initiative 1: [Name]
- Size: ___ FTE quarters
- Track: P/E
- Dependencies: ___
- Priority Score: ___/9
- Confidence: ___%
- [ ] Passes interlock criteria

### Initiative 2: [Name]
[Repeat structure]

### Next Steps
- [ ] Quick validation completed
- [ ] Partner check completed
- [ ] Ready to create interlock epic

/label ~"interlock-ideation"
/assign @me
```

### Moving Forward

Once you have a validated idea:

1. **Create the Epic** using `interlock_template`
2. **Start Small** - Add just enough detail to start the conversation
3. **Engage Partners** - Mention your EM/PM counterpart early
4. **Iterate** - The epic will evolve through the alignment process

## Quick Reference Card

### For EMs - Where to Find Ideas

- On-call incidents
- Performance bottlenecks
- Technical debt backlog
- Security vulnerabilities
- Team velocity blockers

### For PMs - Where to Find Ideas

- Top customer requests
- Support ticket themes
- Competitive gaps
- Usage analytics drops
- Win/loss feedback

### Signs of a Good Interlock Candidate

✅ Requires multiple teams  
✅ ≥1 FTE quarter of work  
✅ Aligns with investment themes  
✅ Clear problem with measurable impact  
✅ High confidence in delivery

### Signs It's NOT an Interlock

❌ Can be done by one team independently  
❌ Collection of small improvements  
❌ Exploratory/research work  
❌ Regular feature development  
❌ No clear success criteria

## Getting Help

- Have questions? Post in `#r-and-d-planning-leads`
- Need a thought partner? Ask your peer PM/EM
- Want examples? Check the [R&D Interlock Dashboard](https://gitlab.com/groups/gitlab-org/-/wikis/CXO-Operational-Dashboards/R&D-Interlock-Dashboard)

---

Remember: You don't need a perfect proposal to start. The interlock process is designed to refine and improve ideas through collaboration. Start with your best guess and let the process help you improve it.
