---
title: "Glean End User Guide"
description: ""
---

## Glean End User Guide

Glean is GitLab's AI-powered enterprise search platform, used to find people, documents, issues, tickets, and conversations across our internal tools in one place.

This page is for all GitLab team members as a quick reference for why Glean exists, what it does, how to use it, and how to get help or request changes.

## Why Glean

GitLab's knowledge is spread across many systems (external and internal handbooks, GitLab.com, Highspot, Slack, StackOverflow for Teams, Zendesk, Salesforce, Snowflake, Google Workspace, Workday, Gong, etc.).

This creates a few consistent problems:

- **Fragmented knowledge** - important information exists, but it is hard to know where to look.
- **Time lost searching** - team members report spending multiple hours per week searching across tools instead of doing work.
- **Conflicting answers** - multiple "sources of truth" sometimes disagree, making it unclear which to trust.
- **Onboarding friction** - new team members in particular struggle to find the "right" doc, issue, or policy quickly.

Glean exists to make it fast and reliable to find what you need, so you spend more time acting on information and less time hunting for it.

## What Glean does

At a high level, Glean:

**Unifies search across tools**

- Connects to high-value systems (for example: GitLab handbooks, GitLab.com, Salesforce, Gmail, Google Drive, Slack, Highspot, Workday, Gong, Zendesk, and others over time).

**Uses AI to answer questions**

- Understands natural language queries and can summarize or combine results into a concise answer, with links back to the original sources.

**Respects existing permissions**

- You only see information you already have access to in the source system (for example, Gong, Google Drive, Salesforce). Glean does not create new access or bypass any security controls.

**Aligns to source retention**

- Indexed content follows the retention policies of the underlying tool (for example, Gong data is retained for ~365 days, and removed from Glean shortly after it is deleted in Gong).

**Is not a performance-monitoring tool**

- Glean is a search and knowledge discovery platform; it is not used to introduce new employee performance monitoring or evaluation signals.

## How to use Glean

### Access

**Web app**, either:

- Open Okta, search for the Glean tile, and launch the app.
- Go to https://app.glean.com and sign in with Okta

**Browser extension (recommended):**

- From the Glean web app, install the Chrome extension for quick access and in-page sidebar search.
- We would also recommend accepting the option to replace the "new tab" experience.
- However, this is optional and can be rolled back if you decide in future that you don't like it!

**Mobile app:**

- Download the [Glean app](https://www.glean.com/download-glean) from the iOS App Store or Google Play Store.
- Sign in with Okta to search GitLab information on-the-go.

### When to use Search vs Assistant

**Use Search** when you know roughly what you're looking for:

- Examples: AMER swag process, GitLab for Slack app docs, a specific customer or project name.

**Use Assistant / Chat** when you want a synthesized answer:

- Examples: "How do I request a new internal SaaS license?", "Where is the process for internal hiring?"

{{% alert color="info" %}}
**Learn More:**

For detailed walkthroughs of Glean's core features:

- Check Glean's [Search Video Overview](https://www.loom.com/share/7e46955f169041d7b22dcfb0bcc89352) for how to use search functionality
- Check Glean's [Assistant (Chat) Video Overview](https://www.loom.com/share/c6ff87293baf4ba5b1a35f10db691cbc?sid=e50a46cb-2723-4f64-851c-05570983b145) for how to use chat functionality
{{% /alert %}}

## Good practices

- Start with a short, specific query (include product, customer, or system names).
- Use filters (source, type, owner, etc.) to narrow results where needed.
- When Assistant gives an answer, open the cited sources before using content in:
  - Customer-facing materials.
  - Legal, security, or policy decisions.

{{% alert color="info" %}}
**Need inspiration for what to ask?**

Check [Glean's Own Chat Prompting Guide](https://docs.google.com/document/d/1YGd8k-8DLS2oaUF6TgdxnVpBXIywUJsEwRUwGe2kpyE/edit?tab=t.0) (created by Glean) for example questions and use cases.
{{% /alert %}}

### Using Fast Mode vs Thinking Mode

Glean Chat offers two modes for different needs:

**Fast Mode (Default - Your Go-To for Nearly Everything):**

- Best for: Document search, Q&A, analysis, summarisation, writing assistance, research
- Speed: Near instant responses (2-5 seconds)
- When to use: Your default choice for virtually all tasks
- Examples: "Talk me through the expense policy", "Draft an executive summary of the Acme Corp account", "Summarise the key decisions from this meeting", "Draft a response to this customer"

**Thinking Mode (Specialised Tool for Complex Reasoning):**

- Best for: Multi-step analysis requiring deep reasoning, highly complex problem-solving
- Speed: Slower responses (10-30 seconds)
- When to use: Only when you need extended reasoning chains or if Fast mode's answer lacks depth
- Examples: "Compare our Q3 and Q4 sales approaches and recommend changes with trade-offs", "Analyse this quarter's data and create a strategic plan with dependencies"
- Cost: Uses significantly more computing resources

{{% alert color="warning" %}}
Start with Fast mode - it handles sophisticated tasks brilliantly. Only switch to Thinking mode if you need deeper reasoning or if Fast mode's answer isn't sufficient.
{{% /alert %}}

## Ownership

Primary ownership of Glean sits with the AI Engineering team, within Enterprise Technology & AI (ETA):

- Vision, roadmap, and prioritization.
- Internal enablement and usage patterns.
- Day-to-day administration

## Community & discussion

For day-to-day questions and community tips:

Join [**#glean-community**](https://gitlab.enterprise.slack.com/archives/C0A897TSKNG) on Slack for:

- "How do I…?" questions.
- Sharing useful queries, patterns, and examples.
- Non-urgent feedback or suggestions.

For obvious bugs or outages:

- Post in [**#glean-community**](https://gitlab.enterprise.slack.com/archives/C0A897TSKNG) with a short description and (where possible) a screenshot and URL.
- Tag `@glean-admin` team in the slack message

## Requesting new data connectors

If you need Glean to index a new system (or make a major change to an existing connector), please request it in *[**#glean-community**](https://gitlab.enterprise.slack.com/archives/C0A897TSKNG) so Enterprise Applications and AI Engineering can review security, privacy, and licensing.

**To request a new data connector:**

1. Post your request in [**#glean-community**](https://gitlab.enterprise.slack.com/archives/C0A897TSKNG)
2. Include:
   - System name and business owner
   - Data classification (public, internal, restricted/red)
   - Who needs it and typical use cases
   - Any timelines or dependencies (for example, specific customers or projects)

The owning teams will review, prioritize, and respond.

### Share Your Best Practices

Found a great way to use Glean? Help other team member by sharing your use case!

**How to share:**

1. In [**#glean-community**](https://gitlab.enterprise.slack.com/archives/C0A897TSKNG), insert the command `/glean` in the text box
2. Select "Glean - Share Glean Use Case"
3. Fill out the quick form (2-3 minutes)
4. Submit!

Your examples may help others discover new and interesting ways to use Glean.

## Frequently Asked Questions (FAQ)

**Can people see what I'm searching**

- No, your search history is private.

**Will my private data or documents be searchable by others?**

- No, your private information remains private. Glean mirrors the permissions in our connected applications. For example, some Slack channels are private; only members of a private channel will see conversations shared in that channel.

**Can I verify where Glean is getting its answers?**

- Yes! Glean's answers reference the source materials within our content so you can always check that it is referencing the latest and greatest.

**My colleague and I asked Glean the same question, but we got different answers: why?**

- Glean searches and generates a response based on the specific documents and resources that each person can access, what that person interacts with the most, and more, so answers can vary because the user's context can vary.

**I noticed that Glean has some results from my browser history. How did it get that?**

- When you install the browser extension, Glean will use your history to make it easy to navigate to recent documents in enterprise apps that do not have full support, no-code apps and general collaboration. This is based on your browser history and this data is personal to you so it is not stored anywhere else.
