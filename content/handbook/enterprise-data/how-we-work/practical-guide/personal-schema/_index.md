---
title: "Using Your Personal Schema For Tableau Development"
description: "This handbook page describes how the personal schema can use to simplify the creation of report tables for Tableau."
---

## Getting Started

If you would like to skip the explaination of what a personal schema is and why is is beneficial, you can skip down to [setup](/handbook/enterprise-data/how-we-work/practical-guide/personal-schema/setup).

## What Is A Personal Schema

Your personal schema is just a personal version of the PROD database that you can query in Tableau and Snowflake. Only you have access to it, and you can use it as a sandbox of sorts where you can freely create, drop, and refresh tables. Your personal schema uses your username, so in the example of the name Jane Doe your username might be `JDOE`. Jane Doe's personal schema can be found at `JDOE_PROD`. The table `prod.restricted_safe_common_mart_sales.mart_crm_opportunity`, when built into Jane's schema, would be found at `JDOE_PROD.restricted_safe_common_mart_sales.mart_crm_opportunity`.

## Why Use the Personal Schema Instead of GitLab UI in the MR?

The How We Work Guide already has great documentation on how to create and work on MRs from the GitLab UI, and you can do all of this without needing to run any terminal commands! If you can build and test MR databases, what can your personal schema be useful for? Additionally- why shouldn't you just keep your Tableau workbooks pointed to custom SQL which you have complete control over?

Installing DBT and VS Code, learning new workflows using dbt, and working from a report-table-first (not custom SQL) perspective may seem excessive, and thus far has been largely overlooked by analysts at GitLab. However, in this section of the guide we will explain why using your personal schema for report table development may be the fastest and easiest way once you know how to do it.

When you are testing new report tables, you have three options:

1. Test everything in SQL/ Tableau custom SQL, and just copy it all into a MR when everything settles and you are ready to create a report table (if ever!). This option does not let you test your report table itself, so you are limited to ensuring you copy and paste the exact same SQL into the MR.

2. Use the MR database to build the report table in Snowflake and connect to it in Tableau as outlined in [this section](https://handbook.gitlab.com/handbook/enterprise-data/how-we-work/practical-guide/top-ci-jobs/) of the guide via building changes. This is a great option for when you want to create / update your tables in your data source, and then see how those changes appear within worksheets and dashboards. If you are already using a report table in your data source and just want to update it, using the MR database helps you avoid the friction of switching between report tables and custom SQL, which can be very time consuming.

There are two main drawbacks to this method. 1- it can take a while to build your changes when you are using the standard CI/CD pipelines. 2- When your MR gets merged, if your workbook is still pointed to your MR database it will break your workbook and you may not ever be able to access the data source again. This is because when Tableau tries to initialize your data source and it looks for a database that does not exist it creates a large error. The practical implication of this is that while you can test changes to your tables / the creation of new tables in Tableau, you cannot save any of that work to keep going once the MR is merged and the table becomes widely available in Snowflake. Option #3 will solve both of these pain points.

3. Use your personal schema to develop report tables. These tables will not be dropped when the MR gets merged, so you can wait until the table is available in Snowflake and then switch your workbook over to the new table at your leisure.

This approach is the most flexible and efficent - you can build your changes more quickly when you run tables locally, especaially if you are making changes to multiple tables in your MR but only working on one table at a time. For the Tableau developer who has only used custom SQL before it is especially appealing to be able to update Snowflake tables and see the downstream effects on report tables that rely on that upstream table. 

## Setup

Setting up DBT and VS Code

## Development

Development covers creating a new branch and creating a MR for your changes, getting into the correct virtual environment within your terminal to run dbt commands, how to build changes to your MR, how to test your changes, and how to commit your changes.

### Creating a New Branch and MR

How to set up a new branch and create a MR from VS Code

## Things to Know About Snowflake and Personal Schemas

1. Your table will not get dropped automatically (except perhaps if it is inactive), but it will not refresh unless you build changes.
1. Good Snowflake hygiene for using your personal schema includes dropping your workspace tables.

### Dropping Tables in Your Workspace Schema

You can use this set of commands to identify and drop tables in your personal schema. Copy and paste this entire code block - it helps to keep this on a saved worksheet. Then, select this entire code block and run them all at the same time (not one by one)

```SQL

--- Clean Schema ---

SET username = CURRENT_USER();
SET prep_db = (SELECT $username || '_PREP');
SET prod_db = (SELECT $username || '_PROD');
SET prep_information_schema = (SELECT $username || '_PREP.INFORMATION_SCHEMA.SCHEMATA');
SET prod_information_schema = (SELECT $username || '_PROD.INFORMATION_SCHEMA.SCHEMATA');
USE ROLE identifier($username);
USE WAREHOUSE dev_xs;

SELECT
  'DROP SCHEMA ' || $prep_db || '.' || schema_name || ';' AS drop_command
FROM identifier($prep_information_schema)
WHERE schema_name NOT IN ('PUBLIC','INFORMATION_SCHEMA')
UNION ALL
SELECT
  'DROP SCHEMA ' || $prod_db || '.' || schema_name || ';' AS drop_command
FROM identifier($prod_information_schema)
WHERE schema_name NOT IN ('PUBLIC','INFORMATION_SCHEMA')
;


```

You will get an output with 1 or more rows of data that looks something like `DROP SCHEMA JDOE_PREP.PREPARATION;`. Copy the full output and paste this into your worksheet, highlight it, and run all of them. You now have a fresh and clean personal schema to build tables back into.


## Workspace, or Common?

When you are building new report tables to be used in Tableau, you may be familiar with putting tables into a workspace instead of common in order to get them merged more quickly and with less oversight. The need for speed when reporting to the business is understandable - it can sometimes take some time to get tables ready for common, but your dashboard is needed tomorrow.

The data team is actively working to encourage business teams to contribute to the data team project and enterprise dimensional warehouse, and would like to help business teams migrate off of custom SQL in Tableau and onto report tables due to the many benefits that provides to the dashboard developer and dashboard. We are reviewing our policies and procedures for getting tables into common to make it as easy as possible for functional team members. Given this, we encourage you to try to get tables into common from the start where possible.

[Here](https://handbook.gitlab.com/handbook/enterprise-data/platform/edw/#workspace ) is some more documentation on our philosophy towards utilizing the workspace vs. common, as well as instructions on how to smoothly move tables from the workspace into common in the event that a workspace table is needed.