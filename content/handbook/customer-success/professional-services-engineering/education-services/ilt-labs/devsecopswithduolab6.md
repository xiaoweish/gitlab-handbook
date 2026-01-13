---
title: "GitLab Duo Principles - Hands-On Lab: GitLab Duo Agent Platform"
description: "This Hands-On Guide walks you through using GitLab Duo Agent Platform to process complex topics."
---

## Objectives

This lab showcases GitLab Duo Agent Platform, an AI-powered suite of tools designed to accelerate every stage of your software delivery. From planning and code review to security analysis and deployment, you'll discover how AI agents can amplify your team's productivity across the entire SDLC—not just for developers, but for planners, security engineers, and everyone in between.

> Estimated time to complete: 20 minutes

## Task A. Set Up Instructions

For this lab, we are going to use a predefined instruction file to assist the Duo Agentic Chat in creating our issues and MR.

1. Go to your repository.

1. Select **+ > New file**.

1. Copy and paste the code snippet below, and name the file **issues_and_mrs.json**

```json
{
  "issues": [
    {
      "title": "Add product search functionality to improve user experience",
      "source_branch": "demo-101-product-search",
      "description": "## Objective\nCustomers have requested the ability to search and filter products on the swag shop to find items more quickly.\n\n## Requirements\n- Add search bar to products page\n- Filter by product category (shirts, stickers, accessories)\n- Filter by price range\n- Real-time search results\n\n## Design Notes\n- Search bar should be prominent at top of products page\n- Filters should be sidebar on desktop, collapsible on mobile\n- Maintain current product card styling\n\n## Acceptance Criteria\n- [ ] Search bar implemented and functional\n- [ ] Category filters working\n- [ ] Price range filter working\n- [ ] Search results update without page reload\n- [ ] Mobile responsive design\n- [ ] Unit tests for search logic",
      "mr_title": "feat: implement product search and filtering",
      "mr_description": "This MR implements the complete product search and filtering functionality as specified in the related issue.\n\n## Changes\n- Created search bar component at top of products page\n- Added category filter sidebar (shirts, stickers, accessories)\n- Implemented price range slider filter\n- Real-time search results using JavaScript\n- Mobile-responsive layout with collapsible filters\n\n## Testing\n- Unit tests for search logic\n- Integration tests for filter combinations\n- E2E tests for user search workflows\n- Mobile responsive testing on iOS and Android\n\n## Preview\nPreview app deployed - test the search functionality in the Review App\n\n## Notes\nMinor styling issue identified: Product name contrast is too low on dark backgrounds when search results are displayed. This will be addressed in a follow-up fix.",
      "labels": [
        "enhancement",
        "frontend",
        "user-experience"
      ],
      "add_note": false
    },
    {
      "title": "CI Pipeline failing due to updated Flake8 configuration",
      "source_branch": "demo-101-flake8-fix",
      "description": "## Problem\nThe main pipeline is showing flake8 linting failures after we updated our coding standards. This is blocking MRs from merging and deployments to staging.\n\n## Symptoms\n- Pipeline job `flake8` failing on all branches\n- Error: 'E501 line too long (92 > 88 characters)'\n- Multiple files affected: app.py, db.py, freezer.py\n\n## Impact\n- **HIGH PRIORITY**: Blocking MR !3 which has critical bug fix\n- 3 team members waiting to merge dependent work\n- Staging deployment delayed by 2 days\n\n## Root Cause\nUpdated `.flake8` configuration to enforce stricter line length (88 chars) but existing code exceeds limit in multiple places.\n\n## Proposed Solution\n1. Update .flake8 to set max-line-length = 100 (more reasonable)\n2. OR: Fix line length violations in affected files\n3. OR: Add inline `# noqa` comments for unavoidable long lines\n\n## Files Affected\n- `app.py` (15 violations)\n- `db.py` (8 violations)\n- `freezer.py` (3 violations)\n\n## Success Criteria\n- [ ] Flake8 job passes on all branches\n- [ ] No new line length violations introduced\n- [ ] Blocked MRs can merge\n- [ ] Documentation updated if standards changed",
      "mr_title": "fix: adjust Flake8 line length to resolve pipeline failures",
      "mr_description": "This MR fixes the failing Flake8 linting job by adjusting the max-line-length configuration to a more reasonable value.\n\n## Problem\nThe pipeline has been failing on all branches due to overly strict line length enforcement (88 characters). This is blocking multiple MRs and delaying staging deployments.\n\n## Solution\nUpdated `.flake8` configuration to set max-line-length = 100, which is more reasonable for our codebase while still maintaining code quality standards.\n\n## Changes\n- Updated `.flake8` configuration file\n- Set max-line-length = 100\n- Maintained all other linting rules\n- Updated CONTRIBUTING.md to document the new standard\n\n## Impact\n- Flake8 job now passes on all branches\n- Blocked MRs can now merge\n- Staging deployments can proceed\n- No code changes required - only configuration update\n\n## Testing\n- Verified flake8 job passes locally\n- Tested against app.py, db.py, and freezer.py\n- Confirmed no new violations introduced\n- Pipeline validation successful\n\n## Notes\nThis is a **high priority** fix that unblocks the team. The 100-character limit is consistent with PEP 8 recommendations and Black formatter defaults.",
      "labels": [
        "bug",
        "ci-cd",
        "priority::high",
        "blocked"
      ],
      "add_note": false
    },
    {
      "title": "Improve text contrast on product cards for better readability",
      "source_branch": "demo-101-contrast-fix",
      "description": "## Objective\nSeveral users have reported difficulty reading product names and prices on product cards, especially on certain backgrounds. We need to improve text contrast to meet WCAG AA accessibility standards and implement a comprehensive color system for future maintainability.\n\n## Problem Areas\n- Product name text has insufficient contrast on light backgrounds\n- Price text is difficult to read in certain lighting conditions\n- Category badges have low contrast ratios\n- Inconsistent color usage throughout stylesheet (generic keywords like 'orange', 'red')\n- No centralized color system for theming or dark mode\n- Missing automated accessibility testing\n\n## Impact\n- Affects user experience for 15-20% of customers\n- Accessibility compliance issue (WCAG AA requirement)\n- Customer feedback mentions 'hard to read' in 8 recent reviews\n- Technical debt: difficult to maintain consistent colors\n- Unable to implement dark mode without major refactor\n\n## Proposed Solution\n1. Implement CSS custom properties (design tokens) for entire color system\n2. Increase text color contrast ratios to meet WCAG AA (4.5:1 for normal text)\n3. Update all color references to use CSS variables\n4. Add comprehensive WCAG documentation in CSS comments\n5. Create automated accessibility test suite\n6. Document accessibility guidelines and contrast ratios\n7. Test with accessibility tools (WAVE, axe DevTools)\n\n## Technical Approach\n- Define 40+ CSS custom properties for colors, backgrounds, borders\n- Refactor all hardcoded colors to use variables\n- Add inline documentation of contrast ratios\n- Create pytest test suite for accessibility validation\n- Establish foundation for future dark mode implementation\n\n## Design Considerations\n- Maintain current brand colors where possible\n- Ensure consistency across all UI elements\n- Prepare for theming and dark mode\n- Test on various screen brightness levels\n- Follow industry best practices for design systems\n\n## Acceptance Criteria\n- [ ] All text meets WCAG AA contrast ratios (4.5:1 minimum)\n- [ ] CSS custom properties system implemented\n- [ ] No generic color keywords in stylesheet\n- [ ] Product names easily readable on all backgrounds\n- [ ] Price text clearly visible\n- [ ] Category badges have sufficient contrast\n- [ ] Automated accessibility tests added\n- [ ] Documentation created (docs/ACCESSIBILITY.md)\n- [ ] Verified with accessibility testing tools\n- [ ] No negative impact on visual design\n- [ ] Foundation for dark mode in place",
      "mr_title": "fix: improve text contrast on product cards for WCAG compliance",
      "mr_description": "This MR implements a comprehensive accessibility refactor, establishing a professional design token system and exceeding WCAG AA standards throughout the application.\n\n## Changes Summary\n\n**4 files changed, 396 insertions, 57 deletions**\n\n### 1. CSS Custom Properties System (static/css/style.css)\n- Implemented 40+ CSS custom properties (design tokens)\n- Complete color system: primary, text, background, semantic colors\n- Refactored all 42 color references to use variables\n- Added detailed WCAG AA compliance documentation\n- Documented contrast ratios inline (13.5:1, 7.2:1, 4.8:1)\n\n### 2. Automated Accessibility Tests (tests/test_accessibility.py)\n- Created comprehensive test suite with 8 tests\n- Validates CSS custom properties implementation\n- Checks for elimination of generic color keywords\n- Verifies WCAG documentation completeness\n- Tests contrast ratio documentation\n- Validates product page rendering\n\n### 3. Accessibility Documentation (docs/ACCESSIBILITY.md)\n- Complete accessibility guidelines (162 lines)\n- Detailed contrast ratio tables\n- CSS custom properties usage guide\n- Dark mode implementation roadmap\n- Testing procedures and best practices\n- Resource links for WCAG compliance\n\n### 4. Test Configuration (pytest.ini)\n- Added 'accessibility' test marker\n- Fixed formatting in markers section\n\n## Technical Implementation\n\n### Color System Architecture\nEstablished a comprehensive design token system:\n- Primary colors with hover states\n- Text colors (primary, secondary, muted) - all WCAG AA compliant\n- Background colors for body, cards, and hero sections\n- Semantic colors (success, danger, warning, info)\n- UI element colors (borders, shadows)\n- Footer-specific color palette\n\n### WCAG AA Compliance\nAll text elements now exceed minimum requirements:\n\n| Element | Contrast Ratio | Standard | Status |\n|---------|---------------|----------|--------|\n| Product Title | 13.5:1 | AAA | Exceeds |\n| Category Text | 7.2:1 | AA | Exceeds |\n| Price Text | 4.8:1 | AA | Meets |\n\n### Code Quality\n- Eliminated all generic color keywords ('orange', 'red')\n- Consistent color usage across 500+ lines of CSS\n- Inline documentation for maintainability\n- Foundation for theming and dark mode\n\n## Accessibility Testing\n\n### Automated Tests\n- All 8 accessibility tests passing\n- CSS variables validation\n- Generic keyword detection\n- WCAG documentation verification\n\n### Manual Testing\n- WAVE accessibility tool: 0 contrast errors\n- axe DevTools: All contrast checks passing\n- Tested on multiple screen brightness levels\n- Cross-browser testing: Chrome, Firefox, Safari\n- Mobile responsive validation: iOS and Android\n\n## Visual Impact\n- Product cards maintain current aesthetic\n- Text is now clearly readable without eye strain\n- Brand colors preserved with adjusted luminance\n- No breaking changes to UI layout or behavior\n\n## Future Benefits\n\n### Dark Mode Ready\nWith CSS custom properties in place, dark mode can be implemented in 2-3 hours:\n```css\n@media (prefers-color-scheme: dark) {\n  :root { /* override variables */ }\n}\n```\n\n### Maintainability\n- Single source of truth for colors\n- Easy brand color updates\n- Consistent theming across application\n- Reduced technical debt\n\n## Testing Instructions\n\nRun accessibility tests:\n```bash\npytest -m accessibility -v\n```\n\nView documentation:\n```bash\ncat docs/ACCESSIBILITY.md\n```\n\n## Impact\n- Resolves accessibility issues affecting 15-20% of users\n- Exceeds WCAG AA requirements across all elements\n- Establishes professional engineering practices\n- Prepares foundation for future theming\n\n## Preview\nBefore/after screenshots available in the Review App\n\nReview the comprehensive changes in `static/css/style.css` to see the complete design token system implementation.",
      "labels": [
        "bug",
        "accessibility",
        "frontend",
        "user-experience"
      ],
      "add_note": true,
      "note_content": "Excellent work on this comprehensive accessibility refactor! The CSS custom properties system is exactly what we needed.\n\nI'm particularly impressed by the design token architecture - there is a **massive Quick Win** we discovered during review! With all the CSS variables already implemented, we could add **dark mode support in just 2-3 hours** by overriding the variable values in a `@media (prefers-color-scheme: dark)` block.\n**QUick Win:** Dark Mode\nThe foundation is perfect:\n- All 40+ color variables are already defined\n- Every color reference uses variables\n- WCAG ratios are documented\n- Zero refactoring needed\n\nDark mode benefits:\n- Further improve accessibility for users with light sensitivity\n- Reduce eye strain in low-light environments\n- Align with modern UX expectations\n- Leverage the design system we just built\n\nThis MR demonstrates professional engineering practices: comprehensive testing, documentation, and forward-thinking architecture. The 396 lines of changes provide excellent discussion points for code review.\n\nShould we create a follow-up issue for dark mode? It's literally just defining alternate color values now.\n\nCC: @frontend-team @accessibility-champion"
    }
  ],
  "global_assignee": "@me",
  "trigger_main_pipeline": true,
  "create_demo_tag": false,
  "demo_tag_name": "demo-v1.0.0",
  "demo_tag_message": "Demo tag for GitLab Duo Platform showcase"
}
```

1. Commit the changes.

## Task B: Create issues and Merge Requests via Duo Agentic Chat

Throughout this workshop, you will get AI-generated support from GitLab Duo Chat.

1. In the upper-right corner, select the `Add new Chat` of GitLab Duo Chat icon.

1. Select GitLab Duo. If you are already using the GitLab Duo agent, click **Current GitLab Duo Chat**.

1. During this workshop we will be taking advantage of our new Agentic AI features, so please enable **Agentic mode (Beta)** at the bottom of the chat modal.

1. Type `/reset` to clear the context.

1. Copy the below prompt into GitLab Duo agentic chat and send it. Next steps below the prompt blob

1. Copy and paste the following instructions into chat:

```prompt
Read the file `issues_and_mrs.json` and create GitLab issues and merge requests.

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

## Task D. Review the state of your project issues

1. Open `Plan > Issues` using the menu on the left. You get a list with existing issues.

1. In the upper-right corner, click the **Add New Chat** icon and select the **Planner** Agent. During this workshop we will be taking advantage of our new Agentic AI features, so make sure **Agentic mode** is still selected.

1. Prompt them with:

```prompt
Which issues are missing estimates, due dates or assignees?
```

Observe the results, which help you and your team to get a better grip on your project state.

## Task E. Issue to MR Automation

1. Still in the issues view (Plan > Issues), click the Add New Chat icon, in the upper-right corner and select the GitLab Duo Agent. Make sure Agentic mode is still selected.

```prompt
Create issue: Implement dark mode for the swag shop. A toggle button (moon/sun icon) in the navbar switches between light and dark theme. Dark mode must change background colors, text colors, and card styles across all pages. Use CSS custom properties, localStorage persistence, and respect prefers-color-scheme. Follow KISS principle from AGENTS.md.
```

1. You'll get a prompting response from Duo asking to create a work item / issue, click Approve.

1. Duo will then create the issue which we will open and review. You may need to refresh your Issues view to see the new issue.

1. Assign yourself to the issue.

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

## Task F. Automated Code Review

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
