---
title: "GitLab Security Essentials - Hands-On Lab: Addressing Vulnerabilities"
description: "This Hands-On Guide walks you through how to triage and respond vulnerabilities in your application"
---

> Estimated time to complete: 15 minutes

In the last lab, you introduced the SAST and Secret Detection scanners into your project. In this lab, we will explore methods to triage and resolve vulnerabilities.

## Task A. Vulnerability Triage Process

1. Navigate to your Security Labs project.

1. In the left sidebar, select **Secure > Vulnerability Report**. To start your triage process, it is recommended to sort your vulnerabilities by severity, focusing on vulnerabilities that have not yet been triaged. This is the default setting.

1. In the security report, select **Severity** to change the sort order. Ensure that the arrow is pointing down so that severity is sorted from highest to lowest.

1. Select the vulnerability **Active debug code**. 

1. Review the vulnerability. You will see that the finding is valid, as the `main.py`'s HTTP debug code is set to 'True'.

1. In the top right corner, click **Edit Vulnerability**, and then choose **Change status**. Set the status to **Confirmed**, and click **Change status**.

1. Scroll down to the bottom of the page, and select **Create issue**.

1. You will see that the issue automatically populates the vulnerability title and details. Review the issue details, then select **Create issue**.

1. Return to **Secure > Vulnerability Report**.

1. Select the first instance of the vulnerability **Improper neutralization of special elements used in a SQL command ('SQL Injection')**.

1. Select the **Code flow** tab.

1. Review the code flow to see how the vulnerability occurs. In the top right corner, click **Edit Vulnerability**, and then choose **Change status**. Set the status to **Confirmed**, and click **Change status**.

1. Select the **Details** tab.

1. Scroll down to the bottom of the page, and select **Create issue**.

1. Review the issue and select **Create issue**.

At this point, we've created two issues to address as security issues in our application. Let's review the process for fixing these vulnerabilities.

## Task B. Fixing Vulnerabilities

1. Navigate to **Plan > Issues**.

1. Select the issue titled **Investigate vulnerability: Active debug code**.

1. Select the code location: `main.py:14`.

1. Select **Edit > Open in Web IDE**.

1. Select the `main.py` file.

1. Delete the line of code to now read:

    ```python
    app.run(debug=False)
    ```

1. In the left sidebar, select the **Source Control** icon.

1. Type an appropriate commit message (e.g. 'Turned off debug mode'), and click **Create a new branch and commit**.

1. Press **Enter** to take the default branch name.

1. Select **Create MR** in the bottom right of the screen.

1. Select **Create merge request** at the bottom of the page.

1. Wait for the pipeline in the merge request to complete, and refresh the page. Click on **View all pipeline findings**.

1. Review the findings. You should no longer see the **Active debug code** vulnerability in the security list.

1. Return to the MR, and select **Merge** to merge the security updates.

## Lab Guide Complete

You have completed this lab exercise. You can view the other [lab guides for this course](/handbook/customer-success/professional-services-engineering/education-services/ilt-labs/gitlabsecurityessentials).

## Suggestions?

If you wish to make a change to the lab, please submit your changes via Merge Request.
