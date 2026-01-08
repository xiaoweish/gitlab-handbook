---
title: "GitLab Duo Principles - Hands-On Lab: Duo Agentic Chat"
description: "This Hands-On Guide walks you through using GitLab Duo Agentic Chat to process complex topics."
---

## Objectives

The goal of this workshop is to give you a look into all of the features the GitLab AI team is delivering, called GitLab Duo Agent Platform. We put a big emphasis on trying to help all contributors throughout the entire Software Delivery Life Cycle (SDLC) and not just developers on their coding tasks.

**PLEASE NOTE:** Most of these features in this workshop are in the [beta or experimental phase](https://docs.gitlab.com/ee/policy/experiment-beta-support.html#experiment), which means they may be prone to outages as the development team is actively working on enhancing them. Check out our [documentation here](https://docs.gitlab.com/user/gitlab_duo/feature_summary/#beta-and-experimental-features) to see each feature's Maturity level.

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

### Task B: Create issues and Merge Requests via Duo Agentic Chat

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

### Prep Step 4: Get the Daily Compass Agent

1. Navigate to the [Daily Compass](https://gitlab.com/explore/ai-catalog/agents/345/) in the [AI Catalog](https://docs.gitlab.com/user/duo_agent_platform/ai_catalog/) and review the agent we plan to add to our project
1. Navigate back to your workshop project view, then click through `Automate > Agents` (using the navigation menu on the left).
1. Click **Enable agent from group**, then on the resulting dropdown select _Compass Agent_.
1. If you want to delete an agent from a project (we don't need to do that now), simply click the three dots / more menu and select remove.
1. The _Security Analyst Agent_ and our other [Foundational agents](https://docs.gitlab.com/user/duo_agent_platform/agents/foundational_agents/) are natively available

## :checkered_flag: Get Started - Plan our work

### Step 1. Open GitLab Duo Chat

#### Exercise: Explore Agentic Capabilities in GitLab UI 🤖

Let's explore how GitLab Duo Chat can act as an intelligent agent to help with various development tasks:

#### 1. **Project Analysis**: Ask Duo Chat to analyze your current project

1. Using the right hand navigation options click the **Add New Chat** button, and select **GitLab Duo** as the agent we want to converse with
1. Next in the new chat window ask the following prompt:

```prompt
Analyze this project's structure and suggest improvements for maintainability and scalability
```

For easier reading, click the double arrow icon in the top right to expand the chat agent dialogue.

- Follow up after you read the output with this prompt

```prompt
Create an issue in this project based on your recommendations.
```

- Approve the Tool usage and read the issue Duo has created.
- Assign that issue to yourself, we will come back later to this

#### 2. **Quick Wins**: Duo Chat Task Analysis

1. Again click **Add New Chat** button
1. On the resulting dropdown select custom **Daily Compass** agent to get daily priorities. The other three shown Agents with the tanuki badge, we will come later to.
1. Prompt in the chatbox with (make sure Agentic mode is switched on)

```prompt
Give me the Quick Wins for this project
```

We see how AI understands the entire project context and prioritizes our work. Let us follow those recommendations of the agent, and continue working with our agent.

```prompt
Give me the link to the item in Priority 1.
```

and follow the given link to the MR with the broken pipeline. The chat window will come with you with the context of your conversation. Forward to [Step 1 of fixing the pipeline](#-ai-in-your-cicd-pipeline--fix-the-failed-pipeline-).

## 🔥 AI in your CI/CD Pipeline : Fix the failed pipeline 🥤

A pipeline that is part of a Merge Request has failed. We're going to fix it using Duo Agent Platform.

1. Open the Pipelines tab in the Merge Request you are in.
1. Evaluate the failed pipeline, and verify that the test stage has failed.
1. Now use the **Fix pipeline with Duo** button to fix the pipeline. The button is represented as a Tanuki logo and is located next to the pipeline refresh button.
1. You will see a Pop up "Fix pipeline/v1 #XXXXXX created" - please note there is a known bug where an error popup may show. If this happens use the left hand navigation to click through **Automate > Sessions** to see your active flow and skip to step 8.
1. Click the **View** link and follow the steps Duo is taking.
1. Click the **Details** tab and then the **Job ID** - the agent has started a workload pipeline that is resolving the pipeline issue.
1. Now go back to the original Agent Session (or choose `Automate > Sessions` from the menu on the left and select the Fix pipeline session).
1. Wait until the session has finished, scroll all the way to the bottom and read the Agent reasoning part.
1. Based on its analysis Duo provides some recommendations how to solve the failed pipeline, the recommendations are also added to the original Merge Request.
1. Follow the recommendations to fix the pipeline from Duo by reviewing the MR (`Code > Merge Request`) it created and merging it to the target branch.

Let us move to the second `Quick Win opportunity: Dark mode implementation`. Prompt your daily Compass:

```prompt
I've finished with Priority 1. What was the second Quick Win opportunity, please?
```

> **Important**: if you swaped chats in the last section, click **GitLab Duo Chat History** and click back into your _quick wins_ chat

We will use this information as guidance to complete the next section.

## :crescent_moon: Implement Dark Mode

The next step in this lab is to add a new feature to the app: we're going to implement a Dark Mode capability for improved readability.

### Step 1: Review the state of your project issues

1. Open `Plan > Issues` using the menu on the left. You get a list with existing issues.
1. In the upper-right corner, click the **Add New Chat** icon and select the **Planner** Agent. During this workshop we will be taking advantage of our new Agentic AI features, so make sure **Agentic mode** is still selected.
1. Prompt them with:

```prompt
Which issues are missing estimates, due dates or assignees?
```

Observe the results, which help you and your team to get a better grip on your project state.

### Step 3: Issue to MR Automation

Now we have a new issue available explaining what has to be done to build "Dark mode" for our application.

1. In the issue look for a button that says **Generate MR with Duo**, click this button.
1. A pop up with `Issue to merge request #XXXXX created` appears. Click the **View** link. If this popup is not show you can click through **Build > Pipelines** and click into the running pipeline to track its progress.
1. Follow the activities that are being executed. It might take some time before you see activities popping up.
1. Duo is now writing the "Dark mode" implementation for us, it's creating a Merge Request, listing directories, reading files, writing the actual code and doing everything else that is required to implement this new feature.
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

### Step 4: Access the app and use Dark Mode (optional)

Let's see the result of what Duo has created for us.  
Open the review app that's linked to your Merge Request and verify the dark mode feature is available. You should see a moon at the top right of the Swag Shop.  

This concludes the implementation of the Dark Mode feature. We will not merge the MR to the main branch.

## :gear: Automated Code Review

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
1. [Interact freely with GitLab Duo in those reviews](https://docs.gitlab.com/user/project/merge_requests/duo_in_merge_requests/#interact-with-gitlab-duo-in-reviews). You can mention `@GitLabDuo` in the comments to interact with **GitLab Duo** on your merge requests. You can ask follow-up questions on its review comments, or ask questions on any discussion thread in your merge request. And of course you can apply its suggestions and merge!

#### Exercise: Post-Merge Monitoring  📈

Next use Duo Chat for ongoing monitoring guidance:

**Monitoring**: Ask about monitoring the changes:

```prompt
What monitoring should I add for these security fixes?
```

**Performance Monitoring**: Get performance monitoring advice:

```prompt
How do I monitor performance after fixing the SQL queries?
```

## :map: Playtime

Feel free to try out more of what Duo can do for you. For example with a prompt to create an issue like this or anything that you want:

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
