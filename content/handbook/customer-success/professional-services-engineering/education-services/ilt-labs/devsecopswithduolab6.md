---
title: "GitLab Duo Principles - Hands-On Lab: Duo Agentic Chat"
description: "This Hands-On Guide walks you through using GitLab Duo Agentic Chat to process complex topics."
---

## Objectives

The goal of this workshop is to give you a look into all of the features the GitLab AI team is delivering, called GitLab Duo Agent Platform. We put a big emphasis on trying to help all contributors throughout the entire Software Delivery Life Cycle (SDLC) and not just developers on their coding tasks.

**Note:** Most of these features in this workshop are in the [beta or experimental phase](https://docs.gitlab.com/ee/policy/experiment-beta-support.html#experiment), which means they may be prone to outages as the development team is actively working on enhancing them. Check out our [documentation here](https://docs.gitlab.com/user/gitlab_duo/feature_summary/#beta-and-experimental-features) to see each feature's Maturity level.

> Estimated time to complete: 20 minutes

## Task A. Create a Project

For this section of the course, we will use a template with prepopulated code to allow us to test out our security scanners.

1. Select the **New project** button.

1. Select the **Create from template** tile.

1. Select the **Instance** tab.

1. Select **Use template** next to the **Duo DAP Lab** template.

1. In the **Project name** field, enter `DAP Store`.

    > The project slug will automatically populate. You can change this to a shorter string if desired for your own project. Leave it at the default for this lab.

1. In the **Project URL** field, click the dropdown for the second half of the URL to make sure it's pointing to a **group name** (starts with `training-users/*`) and not a **username**. You should create this project inside a group, not directly in your user's namespace.

1. Notice that the **Visibility level** is set to **Private**.

    > Since the parent group above your group is private, all child groups and projects below will be private. You can learn more about project visibility levels in the [documentation](https://docs.gitlab.com/ee/user/public_access.html).

1. Click **Create project**.

## Task B: Create issues and Merge Requests via Duo Agentic Chat

Throughout this workshop, you will get AI-generated support from GitLab Duo Chat.

1. In the upper-right corner, select the `Add new Chat` of GitLab Duo Chat icon.

1. Select GitLab Duo. If you are already using the GitLab Duo agent, click **Current GitLab Duo Chat**.

1. During this workshop we will be taking advantage of our new Agentic AI features, so please enable **Agentic mode (Beta)** at the bottom of the chat modal.

1. Type `/reset` to clear the context.

1. Copy the below prompt into GitLab Duo agentic chat and send it. Next steps below the prompt blob

1. Copy and paste the following instructions into chat:

```prompt
Read the file `RunBooks/issues_and_mrs_lvl-101.json` and create GitLab issues and merge requests.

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

> Duo Chat will create issues, merge Request on existing branches for us, so that we have a project setup we can work with. It will be around 9 approvals you need to give, you are the HIL (human in the Loop). Then you will see as a closing statement a `Completion Report`

1. Once the Flow completes, view your issues and merge requests to see the tasks have been completed.

Let's explore how GitLab Duo Chat can act as an intelligent agent to help with various development tasks:

## Task C. Ask Duo Chat to analyze your current project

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

## Task D: Review the state of your project issues

1. Open `Plan > Issues` using the menu on the left. You get a list with existing issues.

1. In the upper-right corner, click the **Add New Chat** icon and select the **Planner** Agent. During this workshop we will be taking advantage of our new Agentic AI features, so make sure **Agentic mode** is still selected.

1. Prompt them with:

```prompt
Which issues are missing estimates, due dates or assignees?
```

Observe the results, which help you and your team to get a better grip on your project state.

### Step 3: Issue to MR Automation

Let's take one of our issues, and have GitLab Duo Create an MR for it.

1. Select one of your issues in the project. 

1. In the issue look for a button that says **Generate MR with Duo**, click this button.

1. A pop up with `Issue to merge request #XXXXX created` appears. Click the **View** link. If this popup is not show you can click through **Build > Pipelines** and click into the running pipeline to track its progress.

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

## Lab Guide Complete

You have completed this lab exercise. You can view the other [lab guides for this course](/handbook/customer-success/professional-services-engineering/education-services/ilt-labs/devsecopswithduo).

## Suggestions?

If you wish to make a change to the lab, please submit your changes via Merge Request.
