---
title: USAT+ Survey
description: GitLab's bi-yearly unified UX survey for tracking user experience health across key dimensions.
---

USAT+ is GitLab's research method for periodically measuring overall product perception and user experience health across key UX dimensions. Grounded in [GitLab's UX Quality Metrics Framework](https://docs.google.com/document/d/14EUaiiJaYV27NtkugeTs48u_tqsQvs2EHjXXTJxBQf0/edit?usp=sharing) (internal), USAT+ delivers an overarching view of user experience health across GitLab through a unified survey designed to run twice a year.

Before USAT+, GitLab used to run separate periodic surveys to measure overall product satisfaction ([USAT](https://handbook.gitlab.com/handbook/product/ux/performance-indicators/usat/)), usability ([SUS](https://handbook.gitlab.com/handbook/product/ux/performance-indicators/system-usability-scale/)), and navigation experience. USAT+ consolidates these into a single survey, reducing survey fatigue and operational overhead while expanding coverage to include additional UX indicators.

To effectively leverage USAT+, it's important to understand both its strengths and limitations.

### What USAT+ is for

**Capture the Pulse of User Experience**

- Provide quantitative metrics for overall UX health
- Support benchmarking against historical data and competitors

**Decode the User Experience Across Key Dimensions**

- Break down overall scores into granular UX dimensions to understand the UX landscape
- Support quantitative analysis of how different UX dimensions correlate and relate to user behavior and business outcomes

**Highlight Areas of Attention**

- Identify key UX aspects needing attention, providing context for focused investigation
- Guide prioritization of research initiatives based on dimensional patterns

### What USAT+ is NOT for

**Not a Solution Provider**

- USAT+ serves as a directional indicator rather than prescribing solutions
- USAT+ findings require additional focused investigation to determine appropriate solutions and provide specific design or product recommendations

**Not a Standalone Decision Tool**

- USAT+ should not be used as the only input for decisions
- USAT+ findings should be considered alongside and cannot substitute other data sources such as product analytics, support tickets, direct user feedback, usability testing, and in-depth user research

## Questions Included in USAT+

USAT+ is composed of standardized rating scales measuring the user experience, with open-text follow-up questions that provide context into the numbers and capture additional feedback. The survey is structured in two main sections.

**Section 1: Overall User Satisfaction (USAT)**

This section leads with a rating of overall satisfaction with the product (USAT), supplemented by two open-text follow-up questions designed to surface the reasoning behind satisfaction levels and identify improvement areas.

- "How satisfied are you with GitLab (the product)?" *(1 = Very dissatisfied; 2 = Dissatisfied; 3 = Neutral; 4 = Satisfied; 5 = Very satisfied)*
- "Why are you satisfied or dissatisfied with GitLab (the product)?" (free-text field)
- "How could your satisfaction be improved with GitLab (the product)?" (free-text field)

Note: There are two satisfaction survey efforts across GitLab. UX Research collects the USAT score as part of the USAT+ survey, while Customer Success conducts the All-Customer Satisfaction survey. See this [handbook section](https://handbook.gitlab.com/handbook/sales/field-operations/customer-success-operations/cs-ops-programs/nps-csat-scores/#what-are-the-differences-between-the-all-customer-csat-and-usat-surveys) for details on how these surveys differ.

**Section 2: Comprehensive User Experience Assessment**

This section contains 20 Likert-type questions measuring specific UX aspects. Questions are presented in randomized order to minimize response bias. Each question uses an agreement response scale *(1 = Strongly Disagree; 2 = Disagree; 3 = Neither agree nor disagree; 4 = Agree; 5 = Strongly Agree)* and is immediately followed by an optional free-text field allowing respondents to explain their rating: "Please tell us more about why you feel this way."

**[UMUX-Lite](https://measuringu.com/umux-lite/) (SUS-equivalent score)**

- "GitLab's capabilities meet my requirements."
- "GitLab is easy to use."

**Additional Questions**

- "It is easy to notice new features in GitLab."
- "I can easily locate what I'm looking for when navigating GitLab."
- "GitLab is easy to learn."
- "I was able to get going with GitLab without someone's assistance."
- "The GitLab interface is visually appealing."
- "I do not encounter accessibility issues in GitLab (related to vision, hearing, physical, speech, or cognitive needs)."
- "Different parts of GitLab work together smoothly."
- "GitLab works seamlessly with other tools."
- "GitLab enables me to work efficiently."
- "GitLab is available when I need to use it."
- "GitLab runs without significant wait times."
- "GitLab works without errors."
- "GitLab's interface elements respond as intended when I click on them."
- "I feel confident using GitLab."
- "The GitLab interface is visually overwhelming."*
- "There is too much inconsistency in GitLab."*
- "GitLab is unnecessarily complex."*
- "It takes too many steps to get to where I want in GitLab."*

*Negative-worded question scores are flipped during analysis (so a "1" becomes a "5," a "2" becomes a "4," etc.) to ensure all scores align in the same direction, where higher scores indicate better experience.*

For detailed definitions and interpretation of the metrics measured in USAT+, refer to the [UX Quality Metrics Framework](https://docs.google.com/document/d/14EUaiiJaYV27NtkugeTs48u_tqsQvs2EHjXXTJxBQf0/edit?usp=sharing).

## How USAT+ Works

### Collection Schedule

USAT+ is designed to be administered bi-yearly (twice per fiscal year).

The first collection launched in FY2026 Q1, building on the operational approach from the previous USAT survey while introducing changes including sweepstakes incentives, an expanded question set, and enhanced email templates. The originally planned FY2026 Q3 collection was skipped due to significant company and product changes.

The next collection is scheduled for FY2027 Q1, maintaining consistent methodology to establish a reliable baseline before future iterations.

### Target Participants and Recruitment Approach

USAT+ targets paid SaaS users (GitLab.com Premium and Ultimate tiers), with sampling designed to represent our active user base across different plan types and user tenures and maintain sufficient sample sizes for reliable segment analysis. USAT+ uses a targeted sampling approach to ensure representative data while managing survey fatigue. We aim for 384 total responses with plan type proportions matching our user population (±3%).

Survey invitations are sent to paid GitLab.com users across Premium and Ultimate plan types who haven't been contacted in the previous 12 months. Users are selected using Snowflake queries to ensure we're targeting active users with recent product experience.

To prevent survey fatigue, the UX Research team coordinates USAT+ timing with Research Operations and other teams across the organization conducting large-scale surveys, communicating the data collection schedule at least one month in advance.

Eligible users are invited via email waves of approximately 5,000 users each, scheduled Monday-Friday at 8-9am Eastern Time to maximize visibility. Responses are collected over a four-week window and incentivized through a sweepstakes.

### Data Collection Process

Survey invitations are distributed via email through Rally, while the survey itself is hosted on Qualtrics. Detailed operational workflows, recruiting processes, and deployment templates are documented in the USAT+ issue template, maintained by the UX Research team and available internally at GitLab UX Research Project on GitLab.

### Data Analysis

**Quantitative Analysis**

USAT+ delivers both:

- **Benchmarking scores**: We present USAT and SUS scores, comparing current results to historical trends and industry benchmarks. Both are integrated into the USAT+ question set, with USAT measuring overall satisfaction, and SUS (calculated via UMUX-Lite questions) assesses overall usability.
- **Detailed breakdowns**: We analyze ratings of each UX aspect covered in the survey, providing overall numbers to track health over time and breakdowns to identify specific areas of strength and concern.

**Qualitative Analysis**

We analyze open-ended responses at two levels:

- **Overall satisfaction feedback**: We code responses to the two main open-ended questions that follow the overall satisfaction rating in the first part of the survey ("Why are you satisfied or dissatisfied with GitLab?" and "How could your satisfaction be improved?"). These responses are coded into high-level themes that highlight recurring user pain points and feedback patterns, connect to specific stages and teams for actionable context, and are shared with product managers and designers for investigation and issue creation. Themes are standardized across all USAT+ collections to enable trend analysis over time.
- **Metric-specific insights**: Each of the 20 additional Likert-type questions includes an optional free-text field where respondents can explain their rating. We use these responses to provide additional context for specific metrics, highlighting key strengths and pain points that explain the "why" behind the scores. **Note**: These free-text fields are optional, and only a limited percentage of users provide detailed justifications. As such, these examples may not represent the full range of user perspectives. For in-depth insights into specific metrics, we recommend targeted outreach to participants who opted in to follow-up research.

**Data Quality and Cleaning**

To ensure data integrity, we implement quality checks including:

- Detection of potential bot or fraudulent responses
- Identification of inconsistencies between satisfaction ratings and open-ended feedback
- Review of response patterns (e.g., straight-lining, completion time)
- Validation of data processing and calculations through peer review

Any flagged responses are reviewed and removed from analysis as needed to maintain data quality.

### Reporting and Insights

Following each data collection, USAT+ results are shared with stakeholders. Reports include:

- Quantitative metrics and scores for overall and segmented user populations
- Trend analysis comparing to previous collections
- Themed verbatim feedback organized by stage and product area
- Directional recommendations for research focus areas

All reports and analysis documents are stored in the internal [UX Research Google Drive](https://drive.google.com/drive/folders/14p0VgkAJzA5QIyUl1Sggydxmrd74HQgP) (internal).

USAT scores in specific are also presented through two internal dashboards: [USAT Scores](https://10az.online.tableau.com/#/site/gitlab/views/DRAFT-UXKPIs/WIPDRAFTCSATScores?:iid=7) (internal), showing satisfaction breakdown) and [USAT Line Chart](https://10az.online.tableau.com/#/site/gitlab/views/DRAFT-UXKPIs/WIPDRAFTCSATLineChart?:iid=7) (internal), tracking trends over time. The survey data is connected to Tableau after each data collection, with UX Research coordinating updates with Product Data Insights.

**Respondent Outreach**

When completing the survey, respondents have the option to indicate whether they would be willing to participate in a follow-up interview for research purposes. After the analysis is complete, the UX Research team compiles a list of interested respondents and notifies relevant stakeholders (Product Managers, Designers, Customer Success Managers) about opportunities for follow-up discussions. This outreach process is tracked in a Respondent Outreach Issue in GitLab.

## Continuous Improvement

USAT+ is a new survey that was piloted in FY2026 Q1. As with any new research method, we're still refining both the survey itself and the operational processes through systematic learning and validation.

### Operational Refinement

After the first data collection, we observed an unexpected 16-percentage-point increase in satisfaction scores compared to historical USAT data. An investigation revealed that methodology changes (including the introduction of sweepstakes incentives, expanded question set, enhanced email templates, and survey structure modifications) likely contributed to this increase alongside potential product improvements.

Given this finding, we've decided to maintain consistent methodology across the next collection cycle (FY2027 Q1) to establish a reliable baseline. This allows us to distinguish genuine shifts in user satisfaction from methodological variations before making further refinements. This includes keeping survey structure and page layout, question wording and order, incentive strategy, email templates and timing, and response collection windows consistent.

In parallel, the UX Research team is actively standardizing and improving USAT+ operations through the USAT+ Process Refinement initiative. This work focuses on standardizing templates for survey administration, analysis, and reporting; enhancing data quality checks and AI/bot detection; optimizing sampling strategies and recruitment workflows; improving stakeholder coordination and insights delivery; and conducting accessibility audits and refining analysis scripts.

For detailed findings and plan, see the [FY2026 Q1 score investigation issue](https://gitlab.com/gitlab-org/ux-research/-/issues/3457) (internal) and [USAT+ Process Refinement and Standardization issue](https://gitlab.com/gitlab-org/ux-research/-/work_items/3469) (internal).

### Psychometric Validation

To explore the psychometric quality of USAT+ and validate whether the survey reflects our intended UX dimensions, we conducted an exploratory factor analysis on the FY2026 Q1 dataset. This analysis suggested the data could be explained by three main dimensions of user experience. While this could potentially support a more streamlined version of USAT+ in the future, we are keeping the full question set for at least one more round of data collection in order to maintain method stability. Future optimization efforts will build on this additional data.

For the full psychometric analysis and detailed question mappings, see the [USAT+ Factor Analysis Report](https://docs.google.com/document/d/1SOgLhtS-20GLWD5rv5y9iRhgzX70hnKh/edit?usp=sharing&ouid=102315570292206763138&rtpof=true&sd=true) (internal).

## Questions?

For questions about USAT+ methodology, administration, or results, reach out to the UX Research team in #ux-research. 

## Related Resources


### USAT+ Reports

- [FY26 Q1 Report](https://docs.google.com/presentation/d/1fA1GSxKmEMu42CBr5cD47uKPFCq7vIfQrKj2Eks0pOU/edit?usp=drive_link) - First USAT+ data collection


### Historical Survey Reports

- [FY25 Q3 USAT Report](https://docs.google.com/presentation/d/1zLtH5lc3GNx8dtzn8Q4y-fwXWyrccbdd0J263BEKkAE/edit?usp=drive_link)
- [FY25 Q2 USAT Report](https://docs.google.com/presentation/d/1Oy8uM-1tD7wOfzrdieJrC9tHB2S6LuLijbDyE3zBmVE/edit?usp=drive_link)
- [FY25 Q2 SUS Report](https://docs.google.com/presentation/d/1yrhtQFIAhfpDei1TZy3fr_KOtToezv2SayRVFkiXEYM/edit?usp=drive_link)
- [FY24 Q4 SUS Report](https://docs.google.com/presentation/d/1vhlgxitGWp-jX9FJ3BIwWwypBlrDNnhDP-EwL0ApUAM/edit?usp=drive_link)
- [FY24 Q2 SUS Report](https://docs.google.com/presentation/d/1Dkq2cueFHJIxQQkalk-aYM40Vh27OeWjfzmfdRmerO8/edit?usp=drive_link0)
- [FY24 Q1 SUS Report](https://docs.google.com/presentation/d/1o_m3h1be3pVYVROLgNbPZn6SYNtjRugLf_X1t-2Nmsg/edit?usp=drive_link)
- [FY23 Q4 SUS Report](https://docs.google.com/presentation/d/1fJnEgCl_M2jkTzn6Z-qx_bP-9t4_cAYPg8o3P9Lad7s/edit?usp=drive_link) 
- [FY23 Q3 SUS Report](https://docs.google.com/presentation/d/1Ib1Iz3fstGUA8TvjyuaSjTpuO1zjTawo4UZkdg_0YG4/edit?usp=drive_link) 
- [FY23 Q2 SUS Report](https://docs.google.com/presentation/d/13dARNmJMxizpOVh48rg3_0HARJLF-rvj-M8iWVk94OE/edit?usp=drive_link) 
- [FY23 Q1 SUS Report - SM](https://docs.google.com/presentation/d/13YsmwRYC--hJgIJNp7tGIwQbUw2kMDCgdZ6s9pB680k/edit?usp=drive_link); [FY23 Q1 SUS Report - SaaS](https://docs.google.com/presentation/d/1hlhyL5Ox30R9oTe3_huDwjG3X0WakFigvjiF3t81Gx4/edit?usp=drive_link) 
- [FY22 Q4 SUS Report](https://docs.google.com/presentation/d/1Op9-3pW3HcHfYb1A52dMMjLoqTDXg9V8ig13z2IBiFY/edit?usp=drive_link) 
- [FY22 Q3 SUS Report](https://docs.google.com/presentation/d/1VmpIyXPK8xoiSUbYrKEHkcCQ_L-T4MxcziQTmE4aPU4/edit?usp=drive_link) 
- [FY22 Q2 SUS Report](https://docs.google.com/presentation/d/1L8hisjJSwkuuwsAGNAcAM7SEXi81cqYRgHn0RTRS3lo/edit?usp=drive_link) 
- [FY22 Q1 SUS Report](https://docs.google.com/presentation/d/1crS0oQ91Tr895FEk0Qmm3KTe9F_T5y9CDuSIBtFA87M/edit?usp=sharing) 
- [FY21 Q4 SUS Report](https://docs.google.com/presentation/d/1xSWQI5c_nQw581PcVaUAK3YmInq85zczD51iAjdmZWA/edit?usp=drive_link) 
- [FY21 Q3 SUS Report](https://docs.google.com/presentation/d/1gl1fK13N8ARp5BNaaTFy0s9lnniIAnnJnxe1Ojf3PJw/edit?usp=drive_link)
- [FY25Q1 Navigation Survey Report](https://docs.google.com/presentation/d/1j_5f1i-rdpBNkzObRrdodr4QKnxwf83vMRf9v2iKM8g/edit?usp=sharing) 
- [FY24Q4 Navigation Survey Report](https://docs.google.com/presentation/d/1ONVvAfjcnqyEDJsRGX93_z629L9P2xIaljxziDK2K6w/edit?usp=drive_link)
- [FY24Q3 Navigation Survey Report](https://docs.google.com/presentation/d/1no5K09jvCpq6J-PavW3tRrfEVeznM0jz1kqmVxIPpTE/edit?usp=drive_link) 
- [FY24Q2 Navigation Survey Report](https://docs.google.com/presentation/d/1bR5T0tPqrjef0P8iC6pjpiXGq-dgSlJnVMgAaGx9hK8/edit?usp=drive_link) 
- [FY24Q1 Navigation Survey Report](https://docs.google.com/presentation/d/1xOrXJ6chrd3oTtQtBFnSjhxQJ3pl7O3WBujODV12jfc/edit?usp=drive_link)


### Related Handbook Pages

- [USAT Metric](https://handbook.gitlab.com/handbook/product/ux/performance-indicators/usat/)
- [System Usability Scale (SUS) Metric](https://handbook.gitlab.com/handbook/product/ux/performance-indicators/system-usability-scale/)
- [UX Quality Metrics Framework](https://docs.google.com/document/d/14EUaiiJaYV27NtkugeTs48u_tqsQvs2EHjXXTJxBQf0/edit?usp=sharing)
- [UX Department Performance Indicators](https://handbook.gitlab.com/handbook/product/ux/performance-indicators/)
