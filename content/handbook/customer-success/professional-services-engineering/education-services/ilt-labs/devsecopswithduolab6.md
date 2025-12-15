---
title: "GitLab Duo Principles - Hands-On Lab: Duo Agentic Protocol"
description: "This Hands-On Guide walks you using Duo Agent Agents, Flows, and Sessions"
---

> Estimated time to complete: 15 minutes

## Objectives

In this lab, you will see how you can utilize GitLab Duo to help set up and utilize your own agents to help run customized solutions.

## Task A. Creating A GitLab Duo Agent

We will need to create a custom GitLab Duo agent to assist in handling our company's needs. It should be able to access our issues and create merge requests for us.

1. Navigate to your *Duo Demo* project.

1. Select **Automate > Agents**.

1. Select **New agent**.

1. Under Basic information, in the *Display name* section, set the name as *Duo Demo Custom Agent*.

1. In the description, set the description to say, *Custom Agent for our Duo Demo project, which will be able to read our issues and create custom solutions.*

1. Under *Visibility & access*, select **Private** for visibility.

1. Under **Prompts**, in **System Prompt**, type out the following prompt: "This Duo Agent will remind the user at the beginning of every interaction to follow the company policies regarding AI. It will be able to create merge requests from issues under branches that start with 'ai-' to help differentiate them from branches created by teams. The agent must also be able to create issues that start with 'This issue was made by an AI'."

1. Under **Available tools** from the **Tools** dropdown list, select the following options:
    - Create Merge Request
    - Create Merge Request Note
    - Create Issue
    - Create Issue Note
    - Get Issue
    - Update Issue

1. Select **Create Agent**.

Now that we have created our agent, it's time to put it to work.

## Task B. Using Your Custom GitLab Duo Agent

1. Navigate to your *Duo Demo* project.

1. From your project, click the **GitLab Duo Chat** button in the top right corner.

1. Select the *Duo Demo Custom Agent* from the list of possible agents in the bottom left of the menu.

1.  In the chatbox, write something similar to "Create an issue documenting how our team can be able to deploy our application onto a web server, as well as a merge request to show a potential solution.", and press Enter.

1. While the pipeline runs, go to **Automate > Flows** to watch the pipeline in action.

1. When the pipeline completes, go to your **Plan > Issues** to see your completed issue, and then go to **Code > Merge Requests** to see your draft merge request.

## Lab Guide Complete

You have completed this lab exercise. You can view the other [lab guides for this course](/handbook/customer-success/professional-services-engineering/education-services/ilt-labs/devsecopswithduo).

## Suggestions?

If you wish to make a change to the lab, please submit your changes via Merge Request.
