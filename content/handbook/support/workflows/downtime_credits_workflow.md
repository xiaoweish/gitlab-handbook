---
title: Downtime Credits
category: GitLab.com
subcategory: Billing
description: "Workflow for processing customer requests for credits due to downtime"
---

## Flowchart

```mermaid
flowchart TD
    Start([Customer Submits<br/>Downtime Credit Request]) --> Step1[Step 1: Customer Submission<br/>via Zendesk Form]
    
    Step1 --> Step2[Step 2: Support Validation]
    
    Step2 --> Check1{Duplicate<br/>Check}
    Check1 -->|Duplicate Found| Refuse1[Refuse: Link to Original Ticket<br/>Tag: credit_claim_rejected<br/>Status: Solved]
    Check1 -->|Already Processed| Refuse2[Refuse: Credit Already Applied<br/>Tag: credit_claim_rejected<br/>Status: Solved]
    Check1 -->|No Duplicate| Check2{Timing<br/>Validation}
    
    Check2 -->|Current Month| Hold[Reply to Customer<br/>Set Type: Task<br/>Due Date: 1st of Next Month<br/>Status: On-hold]
    Hold --> WaitMonth[Wait Until Month Ends]
    WaitMonth --> Check2
    Check2 -->|Outside 30-Day Window| Refuse3[Refuse: Outside Window<br/>Tag: credit_claim_rejected<br/>Status: Solved]
    Check2 -->|Within Window| Check3{Subscription<br/>Eligibility<br/>Check}
    
    Check3 -->|Not Eligible| Refuse4[Refuse: Not Eligible<br/>New/Renewed Ultimate after 2025-12-01<br/>Tag: credit_claim_rejected<br/>Status: Solved]
    Check3 -->|Eligible| Check4[Monitoring Data<br/>Retrieval]
    
    Check4 -->|Data Missing| Escalate1[Escalate to Engineering<br/>via RFH]
    Escalate1 --> Check4
    Check4 -->|Data Available| Check5{Threshold<br/>Check}
    
    Check5 -->|Uptime ≥ 99.9%| Refuse5[Refuse: Above Threshold<br/>Tag: credit_claim_rejected<br/>Status: Solved]
    Check5 -->|Uptime < 99.9%| Validated[Claim Validated<br/>Tag: credit_claim_validated]
    
    Validated --> Step3[Step 3: Pass to Billing<br/>Notify Customer<br/>Add Internal Note<br/>Tag: credit_claim_with_billing<br/>Status: Open]
    
    Step3 --> Step4[Step 4: Billing - Credit Calculation]
    
    Step4 --> Retrieve[Retrieve Monthly<br/>Subscription Fee]
    Retrieve --> Calculate{Calculate<br/>Credit Amount}
    Calculate -->|99.5% - 99.9%| Credit5[5% of Monthly Fee]
    Calculate -->|< 99.5%| Credit10[10% of Monthly Fee]
    
    Credit5 --> Notify1[Notify Customer<br/>Add Internal Note<br/>Status: On-hold<br/>Tag: credit_claim_billing_reviewed]
    Credit10 --> Notify1
    
    Notify1 --> Step5[Step 5: Monthly Bulk Processing<br/>First Week of Month<br/>Billing Team]
    
    Step5 --> Batch[Batch Process Credits<br/>All tickets with credit_claim_billing_reviewed]
    Batch --> Apply[Apply Credits to Invoices]
    Apply --> Verify{Verify<br/>Application}
    
    Verify -->|Failed| Escalate2[Escalate to<br/>Billing Manager]
    Escalate2 --> Batch
    Verify -->|Success| Applied[Credits Applied<br/>Add Internal Note<br/>Credit applied on Date<br/>Invoice Number]
    
    Applied --> Step6[Step 6: Final Confirmation<br/>Billing Team]
    
    Step6 --> Confirm[Send Confirmation to Customer<br/>Tag: credit_claim_completed<br/>Status: Solved]
    
    Confirm --> End([Process Complete])
    
    Refuse1 --> End
    Refuse2 --> End
    Refuse3 --> End
    Refuse4 --> End
    Refuse5 --> End
    
    style Start fill:#e1f5ff
    style End fill:#e1f5ff
    style Refuse1 fill:#ffebee
    style Refuse2 fill:#ffebee
    style Refuse3 fill:#ffebee
    style Refuse4 fill:#ffebee
    style Refuse5 fill:#ffebee
    style Validated fill:#e8f5e9
    style Confirm fill:#e8f5e9
    style Step1 fill:#fff9c4
    style Step2 fill:#fff9c4
    style Step3 fill:#fff9c4
    style Step4 fill:#ffe0b2
    style Step5 fill:#ffe0b2
    style Step6 fill:#ffe0b2
    style Hold fill:#fff3e0
    style Escalate1 fill:#fff3e0
    style Escalate2 fill:#fff3e0
```

## Overview

This workflow details how Support processes customer requests for credits due to GitLab.com downtime. Credits are available to eligible customers when monthly uptime falls below 99.9%. See [this](https://gitlab.com/gitlab-com/content-sites/handbook/-/merge_requests/15942/) for a list of features and services covered by the SLA.

**Important:** This workflow applies only to **Ultimate GitLab.com or GitLab Dedicated customers**. Self-Managed customers are not eligible.

## Definitions

- **Monthly Uptime**: The percentage of time GitLab.com services were available during a calendar month, calculated from monitoring data.
- **Eligible Customer**: A customer with a new or renewed Ultimate subscription on GitLab.com or GitLab Dedicated (not Self-Managed). The subscription must have a start date of 2025-12-01 or later, or have an exception noted in their org notes.
- **Affected Month**: The calendar month during which downtime occurred.
- **Namespace**: The namespace on GitLab.com or Instance URL on GitLab Dedicated where the customer experienced downtime.
- **Credit Tiers**: Credits are calculated based on monthly uptime percentage. Refer to [the SLA handbook page](https://gitlab.com/gitlab-com/content-sites/handbook/-/merge_requests/15942/diffs#c01d3f1a95e516a85744800ee399622ba1e31df3_0_96) for the calculation of credits.

## Eligibility Requirements

A customer must meet **all** of the following conditions:

1. Has a **new or renewed Ultimate** subscription with a start date after 2025-12-01 on GitLab.com or GitLab Dedicated
1. Experienced downtime that resulted in **monthly uptime below 99.9%**
1. Submits claim **within 30 days** after the affected month ends.

    - Example: For downtime in November 2025, claims must be submitted between December 1, 2025 and December 31, 2025
    - Customers may submit claims **only after the affected month has ended**

1. Has not previously submitted a claim for the same month

## Processing Timeline

- **Customer submission window**: Within 30 days after affected month ends
- **Support validation**: Within 1 business day of submission
- **Billing calculation**: Within 3 business days of validation
- **Credit application**: Monthly batch processing (typically first week of following month)
- **Total timeline**: Intake to credit issuance within 60 days

## Workflow

### Step 1: Request Submission by Customer

Customers submit downtime credit requests via the **Downtime Credit Request** Zendesk form.

**Required Information:**

- Affected month (dropdown: last 6 completed months only)
- Namespace ID/Path or GitLab Dedicated instance URL
- Brief description of impact experienced
- Customer should attest they were impacted

**Note:** If a customer submits claims for multiple months, separate tickets should be created for each month.

### Step 2: Support Validation

Support validates the claim against monitoring data and eligibility requirements.

#### Validation Checklist

Complete the following checks in order:

1. **Duplicate Check**

    - Search for existing tickets: same customer + same month
    - If duplicate found: Link tickets, close new submission with reference to original ticket number: "We're already processing your claim for [Month] in ticket #[original]. Please refer to that ticket for updates."
    - If previously processed (already claimed and credited): {+ Refuse with explanation that credit was already applied +} : "A credit for [Month] was already applied to your account on [Date]."

1. **Timing Validation**

    - Confirm submission is within 30-day window after month end
    - If outside window: {+ Refuse claim +}
    - If they provided the current month:

        - Reply back explaining the claim can only be validated once the month ends
        - Set ticket type to `Task` with Due date of 1st of the next month
        - Set ticket to On hold
        - On the 1st of the next month, return back to the validation steps

1. **Subscription Eligibility Check**

    - Verify customer has a **new or renewed Ultimate** subscription with a start date after 2025-12-01 on GitLab.com or GitLab Dedicated, or has a documented exception in their org notes.
    - If not eligible: {+ Refuse claim +}

1. **Monitoring Data Retrieval**

    - Open the [calculation spreadsheet](https://docs.google.com/spreadsheets/d/1GNZOq3K9tIR6LzWGay_2WHCTabksAVBDV26S7FPb4Zs/)
    - Make a copy of the spreadsheet
    - Set the title of the spreadsheet to `Downtime credits-[CustomerName]-[Month]-[TicketNumber]`
    - Retrieve uptime percentage for the namespace or instance for the specified month. Watch [this video](https://gitlab.com/-/group/1112072/uploads/71eb8ae1b42cf6c38ca63d6feb52284b/video1277894444.mp4) for a demo.
    - If monitoring data is missing or incomplete: {- Escalate to Engineering via RFH -}

1. **Threshold Check**
    - Verify monthly uptime is less than 99.9%
    - If uptime is 99.9% or higher: {+ Refuse claim +}

#### Validation Outcomes

- **PASS**: All checks successful → Proceed to Step 3 (Pass to Billing)
- **FAIL**: Use the `Support::Downtime Credits::Rejected` macro providing the reason for rejection

1. Review the claim and identify the applicable refusal reason(s)
2. Edit the macro body to keep ONLY the relevant reason section(s)
3. Delete all other reason sections before sending
4. Ensure the closing paragraph remains intact

**Support::Billing::Downtime Credits::Refused Macro:**

- Add tag: `credit_claim_rejected`
- Set status: Solved

```text
Hello,

Thank you for submitting your downtime credit request for {{ticket.ticket_field_affected_month}}.

After reviewing your request, we're unable to approve this claim. Please see the applicable reason below:

---

Your claim was submitted outside the 30-day window. Claims must be submitted within 30 days after the affected month ends.

**Your submission details:**
- Affected month: {{ticket.ticket_field_affected_month}}
- Month end date: {{ticket.ticket_field_month_end_date}}
- Submission deadline: {{ticket.ticket_field_submission_deadline}}
- Your submission date: {{ticket.created_at}}

---

After reviewing our monitoring data, the monthly uptime did not meet the threshold required for credits.

**Monitoring data:**
- Affected month: {{ticket.ticket_field_affected_month}}
- Namespace: {{ticket.ticket_field_namespace}}
- Monthly uptime: {{ticket.ticket_field_uptime_percentage}}%
- Required threshold: Less than 99.9%

Credits are only available when monthly uptime falls below 99.9%. Your namespace achieved {{ticket.ticket_field_uptime_percentage}}% uptime during this period. If you experienced issues during this period that differ from our monitoring data, please reply with:
- Specific dates and times when you experienced downtime
- Description of the issues you encountered
- Any error messages or screenshots

Our Engineering team can review this additional information to determine if there were monitoring gaps.

---
The downtime credits program is available only for GitLab.com and GitLab Dedicated customers, who have a new or renewed subscription after 2025-12-01. Self-Managed customers are not covered by this program.

---
We've identified that you already have an existing claim for this month that is currently being processed. Please refer to ticket #{{ticket.ticket_field_original_ticket}} for updates on your claim. We're closing this ticket as a duplicate.

If you have questions or need to provide additional information, please reply to ticket #{{ticket.ticket_field_original_ticket}}.

---
Our records show that a credit for this month has already been processed and applied to your account.

**Previous credit:**
- Affected month: {{ticket.ticket_field_affected_month}}
- Credit amount: {{ticket.ticket_field_previous_credit_amount}}
- Applied on: {{ticket.ticket_field_credit_applied_date}}

---

If you believe this determination is incorrect, please reply to this ticket with additional information.

Best regards,
```

#### Edge Cases

**Monitoring data missing or incomplete:**

- Escalate to Engineering for data retrieval or determination
- Engineering provides authoritative uptime percentage

**Customer experience differs from monitoring data:**

- Engineering determines authoritative uptime percentage based on all available data
- Open an RFH with Infra to verify the data and communicate with the customer as needed

### Step 3: Pass to Billing

**Actions:**

1. Respond back to the customer informing them that their claim has been validated. See **Support::Downtime Credits::Claim Validated Macro:**
1. Use macro: `General::Forms::Incorrect form used`
1. Delete the contents of the incorrect form macro
1. Use `Support::Downtime Credits::Pass to Billing` macro that adds internal note with validation details and adds the tag `credit_claim_with_billing`:

   ```text
   Monthly Uptime: [X]%
   Namespace or Instance URL: [ID/Path/URL]
   Month: [YYYY-MM]
   Uptime Spreadsheet: [Link to copy of uptime spreadsheet, shared with GitLab]
   ```

1. Submit as Open

**Support::Downtime Credits::Claim Validated Macro:**

- Add tag: `credit_claim_validated`

```text
Hello,

Thank you for your downtime credit request. We've validated your claim for {{ticket.ticket_field_affected_month}}.

**Validated Details:**
- Affected month: {{ticket.ticket_field_affected_month}}
- Namespace: {{ticket.ticket_field_namespace}}
- Monthly uptime: {{ticket.ticket_field_uptime_percentage}}%

Your claim has been approved and forwarded to our Billing team for credit calculation and application.

**Next Steps:**
- Billing will calculate your credit amount based on your subscription fee
- Credits are applied monthly in batch processing
- Expected credit application: End of {{ticket.ticket_field_expected_application_month}}
- You'll receive confirmation once the credit is calculated and again when it's applied

This ticket will remain open until the credit is applied to your account. You don't need to take any action at this time.

If you have questions, please reply to this ticket.

Best regards,
```

### Step 4: Billing - Credit Calculation

**Note:** This step is performed by the Billing team.

#### Required Information (from Support handoff)

- {- Customer name/account -} TODO: Do we need the Salesforce or Zuora account detail or what does Billing need?
- Namespace ID or Instance URL
- Affected month (YYYY-MM)
- Monthly uptime percentage (validated by Support)

#### Billing Actions

1. Retrieve Monthly subscription fee for the affected namespace/instance/customer from Salesforce
1. Calculate Credit Amount:
1. **Notify Customer:** Use macro: `Amount Calculated` including credit amount, percentage applied, expected application date
1. **Update Ticket:**

    - Add internal note: `Credit Amount: $[X] | Calculation: [%] of $[subscription fee]`
    - Status: On-hold (waiting for monthly batch processing)

**Amount Calculated Response:**

- Add tag: `credit_claim_billing_reviewed`

```text
Hello,

Your downtime credit has been calculated based on your subscription and the validated uptime data.

**Credit Details:**
- Affected month: {{ticket.ticket_field_affected_month}}
- Namespace: {{ticket.ticket_field_namespace}}
- Monthly uptime: {{ticket.ticket_field_uptime_percentage}}%
- Monthly subscription fee: ${{ticket.ticket_field_subscription_fee}}
- Credit percentage: {{ticket.ticket_field_credit_percentage}}%
- **Credit amount: ${{ticket.ticket_field_credit_amount}}**

Your credit will be applied to your next invoice during our monthly batch processing.

**Expected Application:**
- Processing date: {{ticket.ticket_field_batch_processing_date}}
- You'll receive a confirmation email once the credit has been applied

Thank you for your patience. If you have questions about this calculation, please reply to this ticket.

Best regards,
```

#### Edge Cases

**Subscription fee unclear (upgrades/downgrades mid-month):**

- Use prorated amount or current tier at time of claim
- Document calculation method in internal note

**Customer disputes credit amount:**

- Verify uptime percentage with Support/Engineering
- Verify subscription fee in Salesforce
- Escalate to Billing Manager if needed

**Billing needs more information:**

- Use `General::Forms::Incorrect form used` macro to send back to Support
- Assign to Support with specific information request

### Step 5: Monthly Bulk Processing

**Note:** This step is performed by the Billing team on a monthly schedule.

#### Timing

- **Frequency**: Monthly (typically first week of each month)
- **Scope**: All tickets tagged `credit_claim_with_billing` that are on-hold

#### Billing Actions

1. Batch Process Credits
1. Verify Application of credits
1. Add internal note: `Credit applied on [Date] | Invoice: [Invoice #]` or any other information.

#### Edge Cases

**Credit application fails:**

- Escalate to Billing Manager
- Notify customer of delay with expected resolution timeline

**Customer account suspended or closed:**

- Escalate to Billing Manager for manual review
- Determine appropriate resolution (hold credit, refund, etc.)

#### Tracking

- Maintain log/spreadsheet of all credits applied per batch
- Reconciliation: Compare tickets processed vs. credits applied

### Step 6: Final Confirmation

**Note:** This step is performed by the Billing team after credits are applied.

#### Actions

1. Send Confirmation to Customer. See `Credit Applied`
1. Solve Ticket

**Sample Response:**

- Add tag: `credit_claim_completed`

```text
Hello,

Your downtime credit has been successfully applied to your account.

**Credit Summary:**
- Affected month: {{ticket.ticket_field_affected_month}}
- Namespace: {{ticket.ticket_field_namespace}}
- Credit amount: ${{ticket.ticket_field_credit_amount}}
- Applied to invoice: {{ticket.ticket_field_invoice_number}}
- Application date: {{ticket.ticket_field_credit_applied_date}}

You should see this credit reflected in your next billing statement or invoice.

Thank you for your patience throughout this process. If you have any questions about this credit or your billing, please feel free to reply back.

Best regards,
```

#### Edge Cases

**Customer replies after closure:**

- Reopen ticket if substantive question
- Route to Support if not a Billing question for response

**Customer disputes applied amount:**

- Escalate to Billing Manager for review
- Verify calculation and application details

## Frequently Asked Questions

**Q: Is this workflow intended to be used for incidents affecting CI/CD minutes usage?**
A: No, this workflow covers the features listed in https://gitlab.com/gitlab-com/content-sites/handbook/-/merge_requests/15942/diffs#c01d3f1a95e516a85744800ee399622ba1e31df3_0_14.

**Q: Can customers submit claims for the current month?**
A: No. Claims can only be submitted after the affected month has ended. Close the ticket and request customer to open a new ticket once the month ends, if needed.

**Q: What if a customer submits multiple months in one request?**
A: Create separate tickets for each month to ensure clean tracking. {- TODO: can we allow multiple months claim in one ticket? -}

**Q: How long does the entire process take?**
A: From submission to credit application, the process takes up to 60 days, with most of that time in monthly batch processing.

**Q: What if monitoring data shows different uptime than the customer experienced?**
A: Engineering's monitoring data is authoritative. We escalate to Engineering via RFH if there are discrepancies.

**Q: Can customers request a specific credit application method?**
A: Credits are applied to the next invoice by default. Alternative requests are handled case-by-case by Billing.

**Q: What happens if a customer's account is suspended when we try to apply the credit?**
A: This is escalated to the Billing Manager for manual review and resolution.

**Q: Are we allowed to [provide customers with the data](https://gitlab.com/gitlab-com/content-sites/handbook/-/merge_requests/15942#note_2760749119) + formula we're using to calculate the credits?**
A: Yes?

**Q: What if sales pushes to expedite the credit processing for a specific customer? Who do we escalate to?**
A: Escalate to Billing managers

**Q: If a customer disputes the credit amount or has any more questions about the data, Support is expected to 'explain' this data. Would we have some training on how this data is extracted?**
A: We should

**Q: Are there any costs of refreshing the spreadsheet?**
A: https://gitlab.com/gitlab-com/gl-infra/data/sla-analytics-pipeline/-/issues/27#note_2879084261
