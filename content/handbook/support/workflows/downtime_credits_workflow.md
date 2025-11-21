---
title: Downtime Credits
category: GitLab.com
subcategory: Billing
description: "Workflow for processing customer requests for credits due to downtime"
---

## Flowchart

```mermaid
flowchart TD
    Start([Customer Submits Downtime Credit Request]) --> DuplicateCheck{Duplicate Request?}
    
    DuplicateCheck -->|Yes| Reject1[Reject: Use Rejected Macro<br/>Tag: credit_claim_rejected]
    DuplicateCheck -->|No| TimingCheck{Within 30-Day<br/>Window?}
    
    TimingCheck -->|No| Reject2[Reject: Use Rejected Macro<br/>Tag: credit_claim_rejected]
    TimingCheck -->|Current Month| OnHold[Set to On Hold<br/>Due Date: 1st of Next Month]
    TimingCheck -->|Yes| SubscriptionCheck{Ultimate Subscription<br/>After 2025-12-01?}
    
    OnHold --> ReturnValidation[Return to Validation<br/>on 1st of Next Month]
    ReturnValidation --> SubscriptionCheck
    
    SubscriptionCheck -->|No| Reject3[Reject: Use Rejected Macro<br/>Tag: credit_claim_rejected]
    SubscriptionCheck -->|Yes| MonitoringData[Retrieve Monitoring Data<br/>Create Spreadsheet Copy]
    
    MonitoringData --> DataAvailable{Data Available?}
    DataAvailable -->|No| EscalateEng1[Escalate to Engineering<br/>via RFH]
    DataAvailable -->|Yes| UptimeCheck{Monthly Uptime<br/>< 99.9%?}
    
    UptimeCheck -->|No| ImpactCheck{Customer Describes<br/>Specific Issues?<br/>or disputes outcome}
    ImpactCheck -->|Yes| EscalateEng2[Escalate to Engineering<br/>via RFH]
    ImpactCheck -->|No| Reject4[Reject: Use Rejected Macro<br/>Tag: credit_claim_rejected]
    
    UptimeCheck -->|Yes| Validated[Validation Passed<br/>Tag: credit_claim_validated]
    
    Validated --> NotifyCustomer[Send Claim Validated Macro]
    NotifyCustomer --> PassBilling[Pass to Billing<br/>Tag: credit_claim_with_billing<br/>Status: Open]
    
    PassBilling --> BillingCalc[Billing: Calculate Credit Amount<br/>Based on Subscription Fee]
    BillingCalc --> BillingNotify[Billing: Notify Customer<br/>Tag: credit_claim_billing_reviewed<br/>Status: On-hold]
    
    BillingNotify --> MonthlyBatch[Monthly Batch Processing<br/>First Week of Month]
    MonthlyBatch --> ApplyCredit{Credit Applied<br/>Successfully?}
    
    ApplyCredit -->|No| EscalateBilling[Escalate to<br/>Billing Manager]
    ApplyCredit -->|Yes| FinalConfirm[Send Credit Applied Confirmation<br/>Tag: credit_claim_completed]
    
    FinalConfirm --> Solved([Solve Ticket])
    
    Reject1 --> End([End])
    Reject2 --> End
    Reject3 --> End
    Reject4 --> End
    
    style Start fill:#e1f5e1
    style Solved fill:#e1f5e1
    style End fill:#ffe1e1
    style Reject1 fill:#ffe1e1
    style Reject2 fill:#ffe1e1
    style Reject3 fill:#ffe1e1
    style Reject4 fill:#ffe1e1
    style Validated fill:#fff4e1
    style PassBilling fill:#e1f0ff
    style BillingCalc fill:#e1f0ff
    style BillingNotify fill:#e1f0ff
    style MonthlyBatch fill:#e1f0ff
    style FinalConfirm fill:#e1f5e1
```

## Overview

This workflow details how Support processes customer requests for credits due to GitLab.com downtime. Credits are available to eligible customers when monthly uptime falls below 99.9%. See [this](https://gitlab.com/gitlab-com/content-sites/handbook/-/merge_requests/15942/) for a list of features and services covered by the SLA. The SLA explicitly covers failing requests (5xx errors), but certain outages may not be captured:

  - Application bugs that make covered features unusable without generating 5xx errors
  - Sidekiq outages preventing job processing
  - Other infrastructure issues affecting user experience without failing requests

If customer describes such issues, open an RFH with the Observability team (for GitLab.com) or Environment Automation team (for GitLab Dedicated) to investigate further.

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

Search for existing tickets from the same customer for the same month.

    - **Duplicate request found**: Close the new ticket using `Support::Downtime Credits::Rejected` macro. Reference the original ticket number and explain it's a duplicate.
    - **Credit already applied**: Close using `Support::Downtime Credits::Rejected` macro. Explain the credit was previously processed.
 
1. **Timing Validation**

    - Confirm submission is within 30-day window after month end
    - If outside window: Use the `Support::Downtime Credits::Rejected` macro providing the reason for rejection
    - If they provided the current month:

        - Reply back explaining the claim can only be validated once the month ends
        - Set ticket type to `Task` with Due date of 1st of the next month
        - Set ticket to On hold
        - On the 1st of the next month, return back to the validation steps

1. **Subscription Eligibility Check**

    - Verify customer has a **new or renewed Ultimate** subscription with a start date after 2025-12-01 on GitLab.com or GitLab Dedicated, or has a documented exception in their org notes.
    - If not eligible: Use the `Support::Downtime Credits::Rejected` macro providing the reason for rejection

1. **Monitoring Data Retrieval**

    - Open the [calculation spreadsheet](https://docs.google.com/spreadsheets/d/1GNZOq3K9tIR6LzWGay_2WHCTabksAVBDV26S7FPb4Zs/)
    - Make a copy of the spreadsheet
    - Set the title of the spreadsheet to `Downtime credits-[CustomerName]-[Month]-[TicketNumber]`
    - Retrieve uptime percentage for the namespace or instance for the specified month. Watch [this video](https://gitlab.com/-/group/1112072/uploads/71eb8ae1b42cf6c38ca63d6feb52284b/video1277894444.mp4) for a demo.
    - If monitoring data is missing or incomplete: {- Escalate to Engineering via RFH -}
    - If customer disputes the validation outcome: {- Escalate to Engineering via RFH -}

1. **Threshold Check**

    - Verify monthly uptime is less than 99.9%
    - If uptime is 99.9% or higher: Review customer's description of impact

        - If customer describes specific issues that may not be captured by monitoring (e.g., Sidekiq job processing failures, application bugs causing unusable features without 5xx errors), escalate to Engineering via RFH before refusing
        - If no such issues described: Use the `Support::Downtime Credits::Rejected` macro providing the reason for rejection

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

Credits are only available when monthly uptime falls below 99.9%. Your namespace achieved {{ticket.ticket_field_uptime_percentage}}% uptime during this period. 

**If you experienced issues that may not be captured by our standard monitoring**, please reply with:
- Specific dates and times when you experienced issues
- Description of the issues you encountered (e.g., features that were unusable, jobs that failed to process)
- Any error messages or screenshots
- Whether the issues involved application bugs or infrastructure problems beyond failing requests

Our Engineering team can review this additional information to determine if there were outages not captured by our monitoring systems.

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
A: Create separate tickets for each month to ensure clean tracking. We do not process multiple months in one ticket for audit reasons.

**Q: How long does the entire process take?**
A: From submission to credit application, the process takes up to 60 days, with most of that time in monthly batch processing.

**Q: What if monitoring data shows different uptime than the customer experienced?**
A: Engineering's monitoring data is authoritative. We escalate to Engineering via RFH if there are discrepancies.

**Q: What if the customer experienced downtime but the monitoring data shows uptime above 99.9%?**
A: Our SLA explicitly covers failing requests (5xx errors). However, some outages may not be captured by standard monitoring, such as application bugs making features unusable or Sidekiq job processing failures. If the customer experienced such issues, request them to provide specific details. We'll escalate to Engineering to investigate whether there were outages not captured by the monitoring systems.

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
