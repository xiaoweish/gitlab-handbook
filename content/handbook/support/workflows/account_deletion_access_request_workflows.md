---
title: Account Deletion & Data Access Requests - Workflows
category: GitLab.com
subcategory: Legal
description: "How to perform the processing of Account Deletion and Data Access requests"
controlled_document: true
---

{{< label name="Visibility: Audit" color="#E24329" >}}

## Purpose

This document contains instructions on how to process each type of data subject request, including account deletion and data access. It is split into two stages; **Submission Handling** and **Request Processing**, to be followed in that order. **All requests must be fulfilled within the legally permitted time frame according to the jurisdiction of the data subject.**

## Procedure

### **Stage 1:** Submission Handling

We are only able to process privacy requests if they are submitted through the [Privacy Center](https://privacy.gitlab.com/). If a request is received via any other method, we will close it and direct the user to open a request through the Make a Privacy Request button on the Privacy Center. The Privacy Center is powered by Transcend and references to "the system" are references to the Transcend platform where privacy requests are ingested and processed.

When a user submits a request through the Privacy Center, the system automatically creates a new request, *even when no GitLab account exists*. All communication with the user will take place within the privacy request.

<details>
<summary markdown="span">To send a message to the data subject within the privacy request</summary>

- Click on the specific request from the Incoming Request view
- Navigate to the Messages tab
- Click on the blue Email icon on the left
- Select the desired template from the Template dropdown box at the top
- Make any adjustments to the text of the email as necessary
- Click the Send button
</details>


The purpose of this stage is to instruct you on how to close out requests which are not submitted through the Privacy Center

#### Zendesk Submissions

When a request is received through Zendesk as a support ticket, do one the following:

- If the ticket is regarding an **Account Deletion** request, apply the [Support::SaaS::Gitlab.com::Account Deletion Instructions - GitLab.com](https://gitlab.com/gitlab-com/support/zendesk-global/macros/-/blob/master/active/Support/SaaS/GitLab.com/Account%20Deletion%20Instructions-%20GitLab.com.md?ref_type=heads) macro, and mark the ticket as solved.

- If the ticket is regarding a **Data Access** request, apply the [General::Personal Data Access Request Instructions](https://gitlab.com/search?search=6147154241180&nav_source=navbar&project_id=17008590&group_id=15990755&search_code=true&repository_ref=master) macro, and mark the ticket as solved.

- If the ticket is regarding a **Data Portability** request, further clarify with the user. A portability request applies only when the user wants to migrate from GitLab to another platform; in which case GitLab provides instructions for self-service via the Project Import and Export functionality; the destination platform will typically provide the migration documentation a user needs to migrate or port from one platform to another. 

- If the ticket is regarding a **Data Export** request, this should be treated as an Access Request and you would apply the [General::Personal Data Access Request Instructions](https://gitlab.com/search?search=6147154241180&nav_source=navbar&project_id=17008590&group_id=15990755&search_code=true&repository_ref=master) macro and mark the ticket as solved.

- If the ticket is regarding a combination of multiple request types, use a variation of the relevant macros above, and mark the ticket as solved.

#### Direct Email Submissions

If a request to the [Personal Account Requests Service Desk](https://gitlab.com/gitlab-com/gdpr-request/-/issues/service_desk) is submitted directly via email, add the `account-deletion::invalid` label, add a comment to the issue with the snippet below, then close the issue.

<details>
  <summary markdown="span">Request Closed - Request Submitted Directly</summary>

  <p>Greetings,</p>

  <p>It looks like you've emailed this request in to us directly. In order for us to assist you please submit this request via the Make a Privacy Request button on the [GitLab Privacy Center](https://privacy.gitlab.com/). Doing so will allow us to process your request more quickly and efficiently. This request will now be closed. 
  Thank you!</p>

  <p>Regards,</p>
</details>


### **Stage 2:** Request Processing

Find the appropriate workflow below to process privacy requests, based on the request type.  

- [Deletion Requests](#deletion-requests)
- [Data Access Requests](#data-access-requests)
- [Data Portability Requests]_(coming soon)_

As a reminder, before processing a request you should make sure that you have already [Streamlined Your Workflow](/handbook/support/workflows/personal_data_access_account_deletion#streamlining-your-workflow) to make requests easier to process.

#### **Deletion Requests**

The following are the types of requests that a user can submit. Click the link for each to jump to the associated workflow for processing that request.

- [Deletion by an individual user](#individual-user-deletion) (deletes the GitLab.com account, Zendesk, Customer Portal and all marketing system personal data)
- [Deletion by an enterprise user](#enterprise-user-deletion) (deletes the GitLab.com account, Zendesk, Customer Portal and all marketing system personal data; subject to Enterprise Account Owner authorization)
- [Customer Portal Account Deletion](#customer-portal-deletion) (deletes personal data in customers.gitlab.com only)
- [Deletion for a Deceased User](#deletion-for-deceased-account-owner) (deletes the GitLab.com account, Zendesk, Customer Portal and all marketing system personal data; must be submitted by an authorized agent)
- [Marketing Deletion](#marketing-deletion) (deletes marketing and sales-related personal data only)

Currently, only deletions by an individual user or an enterprise user are validated with automated checks upon submission. Marketing deletions will automatically be processed. A deletion request for a deceased user will undergo additional verification steps due to legal requirements related to proof of authority to act.

##### **Individual User Deletion**

This workflow applies to deletion requests where the data subject identifies themself as an individual user. The following form field entries are verified using built-in automated checks:

- Email address (must exist)
- Username (must exist) 
- Username and email must match for the same account
- Account is not an [Enterprise User](https://docs.gitlab.com/user/enterprise_user/).

After submission, the automated checks will return a risk rating if a GitLab account is found. The risk rating is used to determine whether additional verification is needed to delete the user account. Support Engineers can review the method by which the risk rating is calculated in the Support Workflow pages (_internal only_). If the automated checks do not find a user account, the user will be notified via email message generated from the system.

###### **Step 0:** Check for duplicate requests

Check for existing requests from the user by navigating to the Incoming Request view and search using the core identifier. Should an existing request _of the same type_ be listed, determine the progress of the original request by clicking into the request itself and reviewing the Status tab. Where an existing request is still moving through the `compiling` or `deleting` stage, close the subsequent duplicate request by sending the `Duplicate Request` message to the user.

PLEASE NOTE: There are 2 separate tasks assigned to Support Engineers for deletion requests.

`Support Engineer (GitLab Deletion)` serves to determine whether a GitLab user account _can be deleted_ and if so to perform the deletion. _Currently the step-by-step actions are also visible in the email delivering the task._

`Support Engineer (Zendesk/cDot Deletion)` serves to determine whether a customer portal account and/or Zendesk account exist for the user. No deletion takes place within this task, however, it serves as a trigger for subsequent tasks to be assigned to console engineers to perform the Zendsk deletion and to Support Readiness to delete the customer portal account.

###### **Step 1:** Review Risk Rating, Confirm Account Type and Send Additional Verification Questions

1.1. - Is the account an Enterprise User

On the Details tab of the request, if the Data Subject type is `Enterprise User` **AND** the automated checks also indicate that the account is for an Enterprise User, STOP and follow the Enterprise User Deletion workflow below.

1.2 - Review Risk Rating

When a risk rating of medium or high is generated by the automated checks, the user should be sent either the `Medium Risk GitLab Account Verification Question` message or the `High Risk GitLab Account Verification Question` message ONLY IF the user has any private projects. If there are no private projects, you do not send the additional verification questions. Users hae 7 calendar days to respond to those questions. The `Support Engineer (GitLab Deletion)` task should remain open during this time.

###### No Response

If the user fails to respond within 7 calendar days, mark the task as an `Exception` and add a note that the user failed to respond to verification.


###### **Step 2:** Blocked or Banned Accounts

If the user account is not blocked or banned, skip this section.

If the user is blocked due to a user deleting their own account, send the `Blocked Account Deletion Request` message, then mark the `Support Engineer (GitLab Deletion)` task as Complete.

If the account is blocked or banned and additional verification questions are needed, once passing responses are validated, proceed to follow the [reinstating a blocked account](https://handbook.gitlab.com/handbook/support/workflows/reinstating-blocked-accounts/#blocked-accounts) workflow. Generally a Trust and Safety issue will be required for evaluation. The `Support Engineer (GitLab Deletion)` task will need to remain open until a determination is made. You should add a note to the task to indicate that a security review has been requested. Send the `Security Review Requested` message to the data subject. 

If the account is unblocked or unbanned, send the `Security Review Complete` message to the data subject, then follow the rest of the process as normal.

If the account remains blocked or banned, send the `Security Review Denied` message to the data subject, then mark the `Support Engineer (GitLab Deletion)` task as an Exception under Step 3.

###### **Step 3:** Proceed with Deletion

Unless the condition in Step 3.1 exists, perform the steps in 3.2 to delete the GitLab account.

3.1 - **Account Already Deleted**

It is possible that the user may have deleted their GitLab account after submitting the request. In such cases it will not be possible to perform further account verification or progress the request. Send the `Account Already Deleted` message to the data subject and mark the `Support Engineer (GitLab Deletion)` task completed.

3.2 - **GitLab Account Deletion**
- Delete any groups that are blocking deletion - such as groups where the user is the sole owner. There is a 30 day delay for [group deletion](https://docs.gitlab.com/user/gitlab_com/#delayed-group-deletion) on GitLab.com, so after deleting the group go to Advanced Settings and select `Delete group immediately` to complete the deletion.
- Initiate user deletion with `Delete user and contributions`. Note that this will not delete projects that the user has joined and the user is not the sole owner of. However it will delete any personal projects the user created.
- Verify the user has been fully deleted, as deletion can be delayed.
- Add or edit an existing .csv to perform the deletion in the GitLab Data Platfrom, following only the [Deleting Data](https://gitlab.com/gitlab-data/runbooks/-/blob/main/gdpr_deletions/gdpr_deletions.md?ref_type=heads#deleting-data) section of the [runbook](https://gitlab.com/gitlab-data/runbooks/-/blob/main/gdpr_deletions/gdpr_deletions.md?ref_type=heads#deleting-data).
- Upload the latest version of the .csv to the GDPR folder.

3.3 - In the `Support Engineer (GitLab Deletion)` task:

- Mark as `Complete` when all of the user account deletion steps are completed.
- Mark as an `Exception` if the user fails additional verification questions or the account cannot be unblocked or unbanned in order to be deleted. Add a note to the tasks to indicate why it is marked as an exception.

###### **Step 4:** Check Zendesk and Customers Portal for account

- If an account is located in both systems, mark the `Support Engineer (Zendesk/cDot Deletion)` task as Complete.
- If an account is not located in either system, mark the `Support Engineer (Zendesk/cDot Deletion)` task as Not Found.
- If an account is found in only one of the systems, mark the `Support Engineer (Zendesk/cDot Deletion)` task as an Exception and add a note to indicate in which system an accoun was found.

Support Engineers do not perform the deletion of Zendesk or Customers Portal accounts. After the `Support Engineer (Zendesk/cDot Deletion)` task is resolved, a separate task will be trigger for a Console Engineer to delete the customers portal account and/or a Support Readiness Specialist to delete the Zendesk account.

The system will automatically send the user a message to inform them that their request has been fulfilled once all tasks are completed.

##### Enterprise User Deletion

This workflow applies to deletion requests where the data subject identifies themself as an enterprise user. The following form entries are verified using built-in automated checks:

- Email address (must exist)
- Username (must exist) 
- Username and email must match for the same account
- Account is an Enterprise User

GitLab is not the Controller of enterprise users, therefore, an [Enterprise User](https://docs.gitlab.com/user/enterprise_user/) account cannot be deleted without the permission of the enterprise account owner. However, upon submission, the automated checks will run and return a risk rating if an account is found and confirms the account is an enterprise user. There may be instances where the request is submitted as an `Enterprise User` data subject type, but the automated cheks verifiy the account is NOT an enterprise user; in which case the request should be treated as though it was submitted by an individual user. The risk rating is used to determine whether additional verification is needed to delete the user account. Support Engineers can review the method by which the risk rating and risk score is calculdate in the Support Workflows _(internal only)_.

If the automated checks do not find a user account, the user will be norified via email message generated from the system.

###### **Step 1:** Obtain Permission

When a deletion request is for an enterprise user, send the `Enterprise User` message to the data subject. The data subject has 7 days to respond back and indicate if they want us to attempt to contact the organization system administrator.

* If the data subject does not respond within 7 days AND the organization administrator has not provided written instructions to delete the account through a Support Ticket, send the `No Enterprise Admin Permission-Deletion` message and mark the task as an Exception.
* If the data subject asks for us to attempt to contact the organization administrator to obtain permission to delete the account, this should be done utilizing the {need the workflow}. Give the administrator 10 days to respond.
   * If permission is granted, add a note to the `Support Engineer (GitLab Deletion)` task with a link to the Support Ticket, then proceed to delete the enterprise user account as below.
   * If permission is not granted, add a note to the `Support Engineer (GitLab Deletion)` task with a link to the Support Ticket to document no permission was received, then mark the task as an Exception.

###### **Step 2:** Proceed with Deletion

Unless the condition in Step 2.1 exists, perform the steps in 2.2 to delete the Gitlab account:

2.1 - **Account already deleted**

It is possible that the user may have deleted the account after submitting the request, or the enterprise admin was able to delete it. In such cases, it will not be possible to perform further account verificiation. Send the `Account Already Deleted` message, and mark the `Support Engineer (GitLab Deletion)` task complete.

2.2 - **GitLab Account Deletion

- Delete any groups that are blocking deletion - such as groups where the user is the sole owner. There is a 30 day delay for [group deletion](https://docs.gitlab.com/user/gitlab_com/#delayed-group-deletion) on GitLab.com, so after deleting the group go to Advanced Settings and select `Delete group immediately` to complete the deletion.
- Initiate user deletion with `Delete user and contributions`. Note that this will not delete projects that the user has joined and the user is not the sole owner of. However it will delete any personal projects the user created.
- Verify the user has been fully deleted, as deletion can be delayed.
- Add or edit an existing .csv to perform the deletion in the GitLab Data Platfrom, following only the [Deleting Data](https://gitlab.com/gitlab-data/runbooks/-/blob/main/gdpr_deletions/gdpr_deletions.md?ref_type=heads#deleting-data) section of the [runbook](https://gitlab.com/gitlab-data/runbooks/-/blob/main/gdpr_deletions/gdpr_deletions.md?ref_type=heads#deleting-data).
- Upload the latest version of the .csv to the GDPR folder.

###### **Step 3:** Check Zendesk and Customers Portal for account

- If an account is located in both systems, mark the `Support Engineer (Zendesk/cDot Deletion)` task as Complete.
- If an account is not located in either system, mark the `Support Engineer (Zendesk/cDot Deletion)` task as Not Found.
- If an account is found in only one of the systems, mark the `Support Engineer (Zendesk/cDot Deletion)` task as an Exception and add a note to indicate in which system an accoun was found.

Support Engineers do not perform the deletion of Zendesk or Customers Portal accounts. After the `Support Engineer (Zendesk/cDot Deletion)` task is resolved, a separate task will be trigger for a Console Engineer to delete the customers portal account and/or a Support Readiness Specialist to delete the Zendesk account.

The system will automatically send the user a message to inform them that their request has been fulfilled once all tasks are completed.

##### Marketing Deletion

Support Enginers have no tasks in marketing deletion requests. 

##### **Portal Account Deletion**

This workflow applies to deletion requests where the data subject identifies themself as the owner of a customers portal account (customers.gitlab.com). After submission the automated checks will return a risk score if a portal account is found. The risk score is used to determine whether additional verification is needed to delete the portal account.

When a risk score of medium or high is generated, the user should be sent the `Medium Risk cDot Verification Question` message ONLY IF the customer portal account has an active subscription. If there is not an active subscription, then you do not send the additional verification question. Users have 7 calendar days to respond. The `Support Engineer (Deletion)` task should remain open during this time.

If the automated checks do not find a portal account, the user will be notified via email message generated from the system. No action is required from Support. 

#### Deceased Account Owner Deletion

This workflow applies to deletion requests submitted by an authorized agent or a Designated Account Successor.

NOTE: In 18.6 GitLab released a feature that allows GitLab.com users to designate an account successor and an account manager. In the event a deletion request is submitted by a designated Account Manager, this workflow does not apply; the account manager would be granted full access to the account and they should be instructed to self-serve for a deletion request.










#### **Data Access Requests**

Users can request the following to obtain information about their data. Use this workflow for requests to access full details about what data we have on the user.

- Data Access Request (provide all data from all systems GitLab has related to the user)
- General Questions (any other inquiries related to the users data)

Use the following workflows based on the type of request submitted.

1. [ ] Support Engineer: Ensure the user has replied from the same email on the request issue. If the user fails to respond within 7 calendar days, close the issue using the following snippet, and apply the `Account Verification Failed` `data-access-request::denied` and `denied-reason::no_response` labels to the issue:

<details>
  <summary markdown="span">Request Closed - No  Response to Verify Email</summary>

  <p>Greetings,</p>

  <p>We have not heard back from you, which is required in order to validate your email address before we process your request. We will now close this request. If you still wish to proceed please feel free to submit a new request via our [Personal Data Request Form](https://support.gitlab.io/personal-data-request/).</p>

  <p>Regards,</p>
</details>

1. Review the requested data by the user. If the requested data is out of scope, apply the `data-access-request::denied` label to the issue:

<details>
  <summary markdown="span">Request Closed - Out of Scope</summary>

  <p>Greetings,</p>

  <p>You've opened a Data Access Request which is used specifically to obtain a copy of any personal data GitLab holds on you. In the course of filing this request, you've asked for data beyond the scope of what can be provided.</p>

  <p>Usage and other out-of-scope account data can be obtained by logging into your GitLab.com account and cannot be provided through a Data Access Request. If you have specific questions about this kind of data, please review your options for support at https://about.gitlab.com/support.</p>

  <p>Regarding this request, we can:</p>

  <ul>
  <li>continue the process and provide a report of all in-scope personal data.</li>
  <li>close this request with no further action.</li>
  </ul>

  <p>Please let us know how you would like to proceed. </p>

  <p>Regards,</p>

</details>

1. In the [Personal Account Requests Service Desk](https://gitlab.com/gitlab-com/gdpr-request/-/issues/new), create a new confidential issue using the [personal_data_access_request](https://gitlab.com/gitlab-com/gdpr-request/-/issues/new?issuable_template=personal_data_access_request) template, populating the title with the email address of the original request.
1. **Follow the instructions in the top of the template**, then complete each step in the issue that begins with `Support Engineer:` in order.

#### **Data Export Requests (Right to Portability)**

Use this workflow for data export request submissions. Note that we can only action on this if the request is for personal namespace projects, or projects in groups where the user is the *only* member. This workflow cannot be completed if the request indicates the user's country is Cuba, Iran, North Korea, Syria, Russia, Belaru or the Crimea, Donetsk or Luhanks regions of Ukraine as these are embargoed countries and we are not permitted under Trade Compliance laws to engage with individuals in those locations. You can visit the [#privacy-team_help](https://gitlab.slack.com/archives/C04357HVCJD) Slack channel if you have any questions.

1. The user will receive an auto-response directing them to [the project export steps for self-serve](https://docs.gitlab.com/user/project/settings/import_export/#export-a-project-and-its-data). Keep this issue opened for 7 days and close after that time if there are no further updates. Apply the `Export Request::self-serve` label.
1. If the user is located in an embargoed country they will receive an auto-response informing them that GitLab is unable to fulfill their request and the Issue will be auto-closed
1. If the user runs into any issues using the self-serve steps, they can reply to the auto-response with more details about the error they are receiving. If they reply *after* the issue has been closed, re-open the issue.
1. Before we continue to assist, we must validate their identity. Manually send the customer the [Verification Challenge questions](https://internal.gitlab.com/handbook/support/#account-verification-challenge-questions) through the issue. Users have a total of **7 calendar days** to respond to the challenge questions.
1. Follow the same steps we use for account deletion requests to validate their account:
    - [Await challenges](/handbook/support/workflows/account_deletion_access_request_workflows#step-1-await-challenges)
    - [Evaluate answers](/handbook/support/workflows/account_deletion_access_request_workflows#step-2-evaluate)
1. Only if the user passes account validation, start the process to get them project exports.
   1. If the user cannot sign in, export project using [the UI](https://docs.gitlab.com/user/project/settings/import_export/#export-a-project-and-its-data) or [the API](https://docs.gitlab.com/api/project_import_export/#schedule-an-export).
   1. If there are errors, follow [the project exports workflow](/handbook/support/workflows/exporting_projects). You can also search ZenDesk for examples of past project export tickets from *paid* customers for additional troubleshooting help and ideas.
1. Upload the project exports to a new folder in the "Personal Data Requests" shared drive. Share the request specific folder with the user and let them know they should download the files within 7 days.
1. After 7 days, unshare the request related folder and ask them to confirm they have the files.
1. Once their issue is resolved, close the issue and apply the `Export Request::complied` label.

**Important Note:** Because we can not deny free users from support to export their data if they run into a problem, we will need to assist them through the issue (not ZenDesk).

#### **General Questions**

Use this workflow for general question submissions.

1. If the question is something Support can answer, respond to the user's inquiry.
1. If needed, engage a Support Manager or the Privacy team for guidance and messaging. You can visit the [#privacy-team_help](https://gitlab.slack.com/archives/C04357HVCJD) Slack channel to ask for help.
1. Close the issue once the users question(s) have been answered.

## Exceptions

While processing a request, certain scenarios may arise that necessitate the escalation of the request to the Privacy team. The most common of these scenarios can be found in the [Privacy Escalation Meta Issue](https://gitlab.com/gitlab-com/gdpr-request/-/blob/master/.gitlab/issue_templates/Privacy%20Escalation%20Meta%20Issue.md) template. If a request needs to be escalated to the Privacy team, do the following:

1. Create a new related issue using the [Privacy Escalation Meta Issue](https://gitlab.com/gitlab-com/gdpr-request/-/blob/master/.gitlab/issue_templates/Privacy%20Escalation%20Meta%20Issue.md) template.

If you're ever unsure if a particular scenario requires escalating, reach out to the Privacy team via the `#privacy-team_help` Slack channel.

## Forum User Deletion

A user can additionally request that their GitLab forum account be deleted if the request comes from the Personal Data Request form. We can only delete users from the GitLab forum and have no control over the Discourse platform. To delete a forum user:

1. Ask the user for their user profile link, their forum username, and email address. The email address they are submitting from must match that of the username and they must have responded at least once.
1. Tag one of the [forum admins](https://forum.gitlab.com/about) in an internal comment on the issue and ask them to delete the user and relevant posts.
1. Comment back that the user has been removed.
1. Apply the label `~deletion request::complied` to the issue.

## References

- [Account Deletion & Data Access Requests - Introduction](/handbook/support/workflows/personal_data_access_account_deletion/)
