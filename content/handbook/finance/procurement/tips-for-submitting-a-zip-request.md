---
title: Tips for Submitting a Zip Request
---

If purchasing Home Office Equipment and/or Software for your individual work use that is <$5K USD, see [Other Services](/handbook/finance/procurement/#other-services) since a Zip Purchase Request is not required in these instances.

## Getting Started with Zip

1. Login to Zip via your [Okta home page](https://gitlab.okta.com/app/UserHome#).
1. If you need Zip access, [submit an access request here](https://gitlab.com/gitlab-com/team-member-epics/access-requests/-/issues/new?issuable_template=Individual_Bulk_Access_Request&_gl=1*bsfkbc*_ga*MzkwMDUyMjg5LjE2MzU3NzYxMDA.*_ga_ENFH3X7M5Y*MTY3NzYyMDEwMi4xMzkuMS4xNjc3NjIwOTc3LjAuMC4w).
1. Review Zip training materials:
   - [Zip End Users Guide](/handbook/business-technology/enterprise-applications/guides/zip-guide/) - Provides a step-by-step guide on how to submit different types of requests, how to review and approve requests for approver groups, how to check the status of your request, etc.

## Tips for Request Types

Depending on the commodity type of your request, please use the [applicable workflow](https://handbook.gitlab.com/handbook/finance/procurement/#how-to-start-the-procurement-process). Conditional questions will populate in the Zip request intake form to include the required approval groups in the workflow and provide them with the needed information to review your request. To help ensure your request is completed within the [SLAs](/handbook/finance/procurement/#review-steps-timeline-and-considerations), follow these tips:

### Description and Category

Provide a brief description of your purchase and be sure to select the correct category, subcategories, and type of purchase

- **New** purchase would be any vendor, product or service that is new.
- **Renewal** would be any renewals or add-ons with an existing vendor.
- **Software Trial** would be a $0 proof of concept (POC) of a new software. Please use the **Request Software, SaaS, or Hosting Services (includes Software Trials)** request type for these.

## Submitting a request for a Contingent Worker

At GitLab we have a [Contingent Worker Policy](/handbook/finance/procurement/contingent-worker-policy/) in place beginning March 2025. This policy has been designed to provide Team Members a high-level overview and guidelines on the different types of contingent workers available as well as how and when each should be used. After review you'll need to identify which type of contingent worker you are interested in hiring. There are three categories of contingent workers at GitLab, each explained in more detail in the [Contingent Worker Policy](/handbook/finance/procurement/contingent-worker-policy/):

- Agency/Staff Augmentation Workers
- Vendor Managed Services
- Independent Contractors
- Professional Services Partners

### How to Submit a Zip Request for a Contractor

1. Before submitting a Zip request for a Contingent Worker: 
   - Confirm you have internal approval from FP&A and your management to hire a contingent worker and that this role is (i) not currently being performed by a GitLab Employee or (ii) there is not an open headcount position for this role.
   - If the Contingent Worker requires access to Okta and/or core GitLab core applications, a GitLab laptop must be issued followed by a Zip approval from IT Ops validating laptop issuance.
   - If the Contingent Worker requires GitLab equipment (i.e. access to Orange or Red data), which will require a [Security Review](/handbook/finance/procurement/#4c-security-review-4-14-days), the Zip purchase requisition will need to be submitted 10 days in advance of the normal approval [timeline](/handbook/finance/procurement/#review-steps-timeline-and-considerations) to account for ordering and shipping of the equipment. [Certain locations](https://gitlab.com/gitlab-com/www-gitlab-com/-/merge_requests/127746#note_1497241068) will require IT Approval before providing the equipment. If you are unsure if the IC will require GitLab equipment, please reach out to the #it_help channel in slack.
      - Lead times start once the purchase requisition has been fully approved and the PO is released. Please account for this time and the [Zip approval times](/handbook/finance/procurement/#review-steps-timeline-and-considerations) to determine how far in advance your Zip Request needs to be submitted prior to the IC's start date.

1. Open Zip to submit your request for a contingent worker by selecting "+New Request" and then "Request Contingent Worker(s) or Consulting Services"

1. In the "General Information" section, you'll need to fill out the following information:
   - Who is the requester? * (most likely this is yourself)
   - Provide a Title for this request * (Best practice: "Vendor Name - FYXX Services Name/Description")
   - Which detailed category best describes your purchase? * (select either Staff augmentation, Consultancy Services, or Independent Contractor)
   - What type of purchase is this? * (select new, renewal, or extension)
   - Will a virtual card be used to pay this vendor? *
   - What is the vendor's name (look first to see if the vendor has been used previously at GitLab, if not you'll need to create a new vendor)
   - In which country is the contingent worker working from? *
   - Will you be onboarding multiple contingent workers for this engagement? *
   - Do you have the contact information and personal email address(es) of the requested onboardee(s)? * (this will be needed to track contingent workers in Workday, note: this information can come at a later date but not before everything is finalized)
   - Who is the Manager for the Contingent Worker? *
   - What is the Business Title for this Contingent Worker? *
   - What is the Contingent Worker's Non-GitLab email address? *
   - What is the Contingent Worker's Legal First Name? *
   - What is the Contingent Worker's Legal Last Name? *
   - What is the Contingent Worker's Preferred First Name? *
   - What is the Contingent Worker's Preferred Last Name? *
   - What is the Contingent Worker's Address *

1. In the "Spend Information" section, you'll need to fill out the following information:

   - What subsidiary is this purchase for? * (FP&A can help you answer this?)
   - What is the desired start and end date for this purchase/contract? * (Note: If this is a Staff Augmentation - the Start/End date should not be longer than 24 months)
   - How much budget will you need for this purchase? *
   - Line type (select "amount")
   - Coupa Subsidiary (this is typically your entity like GitLab Inc for US)
   - Coupa Department (this is typically the org you sit in)
   - Coupa GL Account (select 6017 Consulting Fees)
   - Do you have any of the below supporting documentation? * (MSA, SOW, etc)

1. In the "IT, Security, and Privacy Information" section, you'll need to fill out the following information:
   - What type of access will the vendor need to data and information? *
   - Access to GitLab resources via personal devices is not permitted. Is the contingent worker issued a vendor-managed laptop? *
   - Does this request involve the use of a web application, web portal, or software system? *

1. The Zip Request will be reviewed by the applicable stakeholders

1. Once the Zip Request is approved, open and complete the [Individual Contributor Onboarding Issue](https://gitlab.com/gitlab-com/temporary-service-providers/lifecycle/-/issues/new?issuable_template=orientation-issue)

- If you need to extend the contract term of an IC, submit a [Zip Change Request](/handbook/business-technology/enterprise-applications/guides/zip-guide/#how-to-do-a-request-change)

- If you need to cancel / terminate the Contractor's agreement earlier than the specified term, review the [Cancellation process](/handbook/finance/procurement/#6-cancellation) and reach out to the Procurement Team in the #procurement slack channel

*Contingent Workers that require Orange and Red Data access, that will be processed or stored outside GitLab's systems, are considered "Professional Services" and are subject to a full security review. Please see the [Security Third Party Risk Management Handbook](/handbook/security/security-assurance/security-risk/third-party-risk-management/) for more details.

## Submitting a request for New Software

1. Use the "Request Software, SaaS, or Hosting Services (includes Software Trials)" request type on the "+New Request" page
1. All new software purchases also need reviewed by [IT](/handbook/finance/procurement/#3b-it-review-2-days-if-purchasing-new-software-or-for-contractors)
1. New software vendors will need to complete the [IT Questionnaire tab](https://docs.google.com/spreadsheets/d/17-NdZF0SeOS_b59XE9lLg9cuCD9iKKlO/edit#gid=392482466).
   - IT requests this information to perform a comprehensive assessment of applications against GitLab technology requirements.
   - Please make a copy of this tab (if not filled out during a formal RFP), have the vendor complete, and attach in the documents section of your Zip Request for IT review.
1. If you have any questions regarding the IT Questionnaire, please contact the Enterprise Applications team in the #enterprise-apps slack channel.

## Other Tips for Submitting Requests

1. All other purchase categories that are not for software or contingent workers, pleas use the **Request Other Goods or Services** request type
1. Will a virtual card be used to pay this vendor?
   - This applies to instances where the supplier only accepts online credit card payments or for one-time vendor use such as events. More info on allowed uses [here](/handbook/business-technology/enterprise-applications/guides/coupa-virtual-cards/)
   - More information in the [Zip End Users Guide](/handbook/business-technology/enterprise-applications/guides/zip-guide/) on how to submit a request using for a virtual card
1. Vendor Name and Primary Contact
   - If an existing vendor or you are unsure, start typing the vendor name in Zip. If vendor exists, Zip will populate it in the dropdown. You can then select the existing Primary Vendor Contact or select 'Add new contact' and complete the contact information
   - If New Vendor:
      - Review the [Vendor Selection Process](/handbook/finance/procurement/#1-rfp-and-vendor-selection) and the [RFP guidelines](https://internal.gitlab.com/handbook/finance/procurement/) or reach out to your Procurement Category Manager if you have questions or need support
      - If this supplier is not already in our system, you will need to click the "add new" option once you type in the supplier name. Please be sure to fill in all details so that the Procurement team can complete the [New Vendor Onboarding step](/handbook/finance/procurement/#4-vendor-onboarding). While we use Zip internally now, Coupa will still be the tool used to pay our suppliers.
1. Spend Information
   - Provide all of the spend details including required budget amount, contract term, and line item details.
   - The Line Item Breakdown should match the line items on the Order Form/Contract and should be entered separately for each year of the contract if a multi-year term.
   - The sum of the Line Items must equal the amount entered for budget.
   - Check the boxes of the supporting documentation received. You will upload these in the Documents section at the end of the request process
1. IT & Security Information:
   - Complete the Data Information section. Depending on your selection(s), additional required questions will appear.
   - If any data will be shared, a Vendor Security Review will be completed. The vendor will receive an email communication from GitLab's Security Risk Team requesting information regarding their security protocols.
   - If any personal data will be shared or accessed, a Privacy Review may be required. The vendor will receive communication from Zip requesting information regarding their data privacy practices.
   - Be as specific as you can about the type of data the vendor and/or system will have access to, and specifics about how they will receive that data. Failure to complete this section accurately will delay the review and approval of your request.
   - If any personal data will be shared, the Vendor will need to sign our DPA and SCC's as directed by state and/or country statutory requirements.
   - **TIP:** To increase speed of approval, send your supplier contact GitLab's [DPA/SCCs](https://docs.google.com/document/d/1MXluQhBlLtRqD854SdsbjtLMnqVwCcqx/edit) for review right away. For the DPA, please inform the supplier contact that Schedule 1 and Schedule 3 must be completed by the supplier. Also alert them to the request from GitLab's Security Risk Team for security completion and Zip for privacy review completion. Let them know review and approval can't begin without these pieces.
1. Documents & Surveys:
   - For any software renewal/add-on that is based on usage (e.g. user quantities), a usage report is required for Procurement's review. This can be uploaded in the Documents section under 'Please attach any additional files for reference' at the end of the request process.
      - Based on the usage report, Procurement will review the request to increase, decrease, or hold quantities flat.
   - Upload any contracts and/or quotes you've received.
      - Draft contracts are okay. Make note of any terms and/or pricing still being finalized- this can be done in the Comments section once you submit your request.

## Zip Change Requests

If you have a PO with an existing supplier and the costs have increased, end date has changed, and/or the scope or terms and conditions need to be amended, a [Zip Change Request](/handbook/business-technology/enterprise-applications/guides/zip-guide/#how-to-do-a-request-change) can be submitted.

By submitting a Zip Change Request, the applicable approvers will be added to the Zip workflow for review, and the Procurement team will amend the PO in Coupa on your behalf. Note, changes to an existing PO also must be approved by Finance, Functional, and Executive (if applicable) team members in Coupa like a new Purchase Request.

## Once your Purchase Request is approved

1. Once the Purchase Request in Zip and Coupa is approved, a PO is generated, and GitLab has officially placed an order for your purchase! You may now begin work and/or obtaining the products/services.
1. The supplier will receive a copy of the PO order and number at the email address they supplied for Accounts Payable.
1. The supplier will receive communication from Coupa indicating how to make payment one of two ways:
   - Directly in their Coupa portal
   - Send invoice to ap@gitlab.com with PO number included on the invoice
   - Failure to follow these instructions will delay payment
   - Invoices uploaded to Coupa by a GitLab team member are not routed for payment.
1. If your request was new software, update the [tech stack](/handbook/business-technology/tech-stack-applications/#add-new-system-to-the-tech-stack) after the Zip Request is fully approved and the contract signed.