---
title: "GitLab Duo Principles - Hands-On Lab: GitLab Duo Agent Platform"
description: "This Hands-On Guide walks you through using GitLab Duo Agent Platform to process complex topics."
---

## Objectives

This lab showcases GitLab Duo Agent Platform, an AI-powered suite of tools designed to accelerate every stage of your software delivery. From planning and code review to security analysis and deployment, you'll discover how AI agents can amplify your team's productivity across the entire SDLC—not just for developers, but for planners, security engineers, and everyone in between.

> Estimated time to complete: 20 minutes

## Task A: Create issues and Merge Requests via Duo Agentic Chat

1. Select the **New project** button.

1. Select the **Create from template** tile.

1. Select the **Instance** tab.

1. Select **Use template** next to the **GitLab Swag Shop** template.

1. In the Project name field, enter **DAP Demo**.

1. Leave everything else as default and select **Create project**

    Throughout this workshop, you will get AI-generated support from GitLab Duo Chat.

1. In the upper-right corner, select the `Add new Chat` of GitLab Duo Chat icon.

1. Select GitLab Duo. If you are already using the GitLab Duo agent, click **Current GitLab Duo Chat**.

    **NOTE:** If you didn't get the option of choosing the agent, it is probably because you are not using Agentic chat. If this is the case, simply click on the `Agentic` slider just above the input field to activate Agentic chat. Then repeat the step above.

1. Type `/reset` to clear the context.

1. Copy and paste the following prompt into chat:

    ```prompt
    Read the file `issues_and_mrs_lvl-101.json` and create GitLab issues and merge requests.

    **RULES:**
    - Process items sequentially - finish one completely before starting the next
    - Once an issue is created, move on (do NOT recreate)
    - Skip labels entirely (not supported)

    **For each item in "issues" array:**

    1. **Create Issue** - use "title" and "description" fields
    2. **Create Branch** - use exact "source_branch" name, base from main
    3. **Create MR** - use "mr_title", "mr_description" + "Closes #<issue_iid>", target main
    4. **Add Note** - only if "add_note" is true, use "note_content"

    **Expected Result:**
    - 3 issues
    - 3 branches
    - 3 MRs (each linked to its issue)
    - 1 note on the third MR

    **After completion, report:**
    - Each issue IID and URL
    - Each MR IID, URL, and linked issue
    - Any errors encountered
    ```

    > These features are early access and prone to mistake. If you encounter an error /reset, or clicking **New GitLab Duo Chat** again can help

1. If you are asked to `Approve` an action Duo Chat wants to execute, please do so.

    > Duo Chat will create issues, merge Request on existing branches for us, so that we have a project setup we can work with. It will be around 9 approvals you need to give, you are the HITL (Human in the Loop). Then you will see as a closing statement a `Completion Report`

1. Once the Flow completes, view your issues and merge requests to see the tasks have been completed.

Let's explore how GitLab Duo Chat can act as an intelligent agent to help with various development tasks:

## Task B. Ask Duo Chat to analyze your current project

1. Using the right hand navigation options click the **Add New Chat** button, and select **GitLab Duo** as the agent we want to converse with.

1. In the new chat window ask the following prompt:

    ```prompt
    Analyze this project's structure and suggest improvements for maintainability and scalability
    ```

1. Follow up after you read the output with this prompt

    ```prompt
    Create an issue in this project based on your recommendations.
    ```

1. Approve the Tool usage and read the issue Duo has created.

1. Assign that issue to yourself.

1. Again click **Add New Chat** button, and select **GitLab Duo Chat**.

1. Prompt in the chatbox with (make sure Agentic mode is switched on).

    ```prompt
    Give me the Quick Wins for this project.
    ```

1. We see how AI understands the entire project context and prioritizes our work. Let us follow those recommendations of the agent, and continue working with our agent by typing in:

    ```prompt
    Give me the link to the item in Priority 1.
    ```

## Task C. Review the state of your project issues

1. Open `Plan > Issues` using the menu on the left. You get a list with existing issues.

1. In the upper-right corner, click the **Add New Chat** icon and select the **Planner** Agent. During this workshop we will be taking advantage of our new Agentic AI features, so make sure **Agentic mode** is still selected.

1. Prompt them with:

```prompt
Which issues are missing estimates, due dates or assignees?
```

Observe the results, which help you and your team to get a better grip on your project state.

## Task D. Issue to MR Automation

1. Still in the issues view (Plan > Issues), click the Add New Chat icon, in the upper-right corner and select the GitLab Duo Agent. Make sure Agentic mode is still selected.

    ```prompt
    Create issue: Implement dark mode for the swag shop. A toggle button (moon/sun icon) in the navbar switches between light and dark theme. Dark mode must change background colors, text colors, and card styles across all pages. Use CSS custom properties, localStorage persistence, and respect prefers-color-scheme. Follow KISS principle from AGENTS.md.
    ```

1. You'll get a prompting response from Duo asking to create a work item / issue, click Approve.

1. Duo will then create the issue which we will open and review. You may need to refresh your Issues view to see the new issue.

1. Assign yourself to the issue.

1. Select one of your issues in the project. 

1. In the issue look for a button that says **Generate MR with Duo**, click this button.

1. A pop up with `Issue to merge request #XXXXX created` appears. Click the **View** link. If this popup is not shown you can click through **Build > Pipelines** and click into the running pipeline to track its progress.

1. Follow the activities that are being executed. It might take some time before you see activities popping up.

1. This process will take a few minutes (usually 5-10 minutes) to finish. Perfect time to grab a coffee while Duo does the heavy lifting!

1. You can monitor the progress in the Session bar. In the right bar of the new GitLab UI click the button `GitLab Duo Sessions`. Your Issue to MR and all other flows are listed there and can be monitored regardless where you are.

1. Back in Duo Chat, feel free to ask Duo any of the following prompts while we wait as well:

- **Testing Strategy**: Ask about testing approaches:

```prompt
Recommend a comprehensive testing strategy for this application, including unit, integration, and end-to-end tests
```

- **Performance Analysis**: Get performance insights:

```prompt
Analyze this Python application for potential performance bottlenecks and suggest optimizations. Output suggestions in chat.
```

- **Deployment**: Get deployment advice:

```prompt
What would be the best deployment strategy for this Python application? Include considerations for scaling and monitoring.
```

- **Code Migration**: Ask about modernization:

```prompt
How can I modernize this Python application to use current best practices and frameworks?
```

1. Once the session has finished (check status at `Automate > Sessions`), navigate to `Code > Merge Requests` and locate the merge request that Duo just created.

1. Open the Merge Request and evaluate the changes. Check the overview, commits, pipelines and changes tab to learn more about this new feature.

1. Wait until the MR pipeline, visible under the pipelines tab in the MR, completes.

## Task E. Automated Code Review

Remember, our Daily Compass had stated: `Code Reviews needed`, you can also review their answer in the chat history of GitLab Duo Chat. In the right bar of the new GitLab UI click the button `GitLab Duo Chat history`. Go to `Give me the Quick Wins for this project` and you are back in this conversation to review.

1. Go to `Code > Merge Requests` and open the Merge Request about the implementation of product search and filtering.

1. Before we merge, let's ensure this meets our quality standards. First Assign the MR to yourself, then let's apply GitLab Duo as a reviewer.

1. Go to `Reviewer > Edit` at right side of the screen and add "GitLab Duo" as a reviewer.

1. After adding GitLab Duo as a reviewer, the review process will commence. This will take a few minutes. In the meantime let's review the instructions we've set for reviewing code.

1. Navigate to `Code > Repository` and review the file `.gitlab/duo/mr-review-instructions.yaml` and review the file.

1. Back to `Code > Merge Requests` and open the Merge Request is about improving text contrast on product cards for WCAG compliance.

1. First Assign the MR to yourself, then let's apply GitLab Duo as a reviewer as before.

1. Navigate to `Manage > Activity` and see what **GitLab Duo** has been up to.

1. Use the direct link in the activity to go to the MR where **GitLab Duo** has commented on and review its output.

1. [Interact freely with GitLab Duo in those reviews](https://docs.gitlab.com/user/project/merge_requests/duo_in_merge_requests/#interact-with-gitlab-duo-in-reviews). You can mention `@GitLabDuo` in the comments to interact with **GitLab Duo** on your merge requests. You can ask follow-up questions on its review comments, or ask questions on any discussion thread in your merge request. You can also apply the suggestions and merge the changes.

## Optional: Further Practice

1. Feel free to try out more of what Duo can do for you. For example with a prompt to create an issue like this or anything that you want:

```prompt
Create an issue with implementation plan for adding a product carousel to the swag shop.

Requirements:
- Horizontal carousel for product articles with prev/next navigation and touch support
- Show product image, title, price, and CTA button per item
- Responsive, accessible (ARIA, keyboard nav)
- Use existing tech stack, minimal dependencies

Issue should include:
- User story
- Acceptance criteria
- Technical implementation plan broken into subtasks
- Estimated effort per task
- Testing requirements
```

## Lab Guide Complete

You have completed this lab exercise. You can view the other [lab guides for this course](/handbook/customer-success/professional-services-engineering/education-services/ilt-labs/devsecopswithduo).

## Suggestions?

If you wish to make a change to the lab, please submit your changes via Merge Request.
