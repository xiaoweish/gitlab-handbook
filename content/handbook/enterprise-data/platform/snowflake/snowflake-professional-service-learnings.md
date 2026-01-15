## Context

In FY2026-Q4, we enlisted the help of Snowflake Professional Services, with the goal of reducing Snwoflake spend.

From this engagmeent, we have received several learnings. In order for these learnings to be actioned, they need to be shared with the broader data team, and snowfalke users in general.

As such, the goal of this handbook page is to better socialize the learnings obtained.

## Current snowflake costs

\#todo: add some context on current costs by warehouse, stroage, compute, etc

## philosopy of absolute dollars
\#todo

## Snowflake Optimization Priorities
There are two broad categories:

### **Resource Management**
- Right-sizing warehouse compute resources to reduce wasted spend

### **Query Efficiency**
- Improving performance of our longest running models

## Examples

### **Resource Management**
- Right-sizing oversized DEV_* warehouses
- Adjusting auto-suspend and max cluster size configurations
- Improving warehouse access controls and usage education
- Reducing statement timeout limits for smaller warehouses

### **Query Efficiency**
- Adding clustering keys to large tables (e.g., `fct_behavior_structured_event`)
- Trying to make models incremental (e.g., `mart_event_valid`)
- Improving partition pruning to reduce full table scans, i.e `fct_behavior_structured_event`

## Current focus areas

### Resource management

#### focus area1: right-sizing oversized DEV_* WH

Running this query:

<details>
<summary>query</summary>

```sql
WITH query_data AS (
    SELECT
        qh.warehouse_name,
        lh.reported_client_type,
        qh.execution_time,
        qh.partitions_scanned
    FROM snowflake.account_usage.QUERY_HISTORY qh
    INNER JOIN snowflake.account_usage.sessions s
        ON qh.session_id = s.session_id
    INNER JOIN snowflake.account_usage.login_history lh
        ON s.login_event_id = lh.event_id
    WHERE qh.warehouse_name IN ('DEV_L', 'DEV_M', 'DEV_S', 'DEV_XL', 'DEV_XS')
      AND qh.start_time >= DATEADD('month', -2, CURRENT_TIMESTAMP())
      AND qh.execution_time > 0
      AND qh.query_type NOT IN ('SHOW', 'DESCRIBE', 'USE', 'ALTER_SESSION', 'GRANT', 'DELETE', 'DROP', 'ALTER_POLICY', 'CREATE_MASKING_POLICY', 'ALTER_TABLE_MODIFY_COLUMN', 'ALTER_AUTO_RECLUSTER')
      AND qh.query_text NOT ILIKE 'show objects%'
      AND qh.query_text NOT ILIKE 'show schemas%'
      AND qh.query_text NOT ILIKE 'create schema%'
      AND qh.query_text NOT ILIKE 'create or replace function%'
      AND qh.query_text NOT ILIKE 'show tables%'
      AND qh.query_text NOT ILIKE 'show databases%'
      AND qh.query_text NOT ILIKE 'describe table%'
      AND qh.query_text NOT ILIKE 'select current_%'
      AND qh.query_text NOT ILIKE 'select 1%'
      AND qh.query_text NOT ILIKE 'select type%'
      AND qh.query_text NOT ILIKE '%system$%'
      AND qh.query_text NOT LIKE 'PUT%'
      AND qh.query_text NOT LIKE 'COMMIT%'
      AND qh.query_text NOT LIKE 'begin%'
      AND qh.execution_status != 'FAIL'
),
aggregated AS (
    SELECT
        warehouse_name AS WAREHOUSE_NAME,
        reported_client_type AS REPORTED_CLIENT_TYPE,
        CASE
            WHEN execution_time < 5000 THEN '< 5 seconds'
            WHEN execution_time < 10000 THEN '5 - 10 seconds'
            WHEN execution_time < 30000 THEN '10 - 30 seconds'
            WHEN execution_time < 60000 THEN '30 seconds - 1 minute'
            WHEN execution_time < 300000 THEN '1 - 5 minutes'
            ELSE '> 5 minutes'
        END AS TIME_BUCKET,
        COUNT(*) AS QUERY_COUNT,
        ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(PARTITION BY warehouse_name, reported_client_type), 2) AS "query%",
        ROUND(AVG(execution_time) / 1000.0, 2) AS AVG_SECONDS,
        ROUND(AVG(partitions_scanned), 2) AS AVG_PARTITIONS_SCANNED
    FROM query_data
    GROUP BY
        warehouse_name,
        reported_client_type,
        CASE
            WHEN execution_time < 5000 THEN '< 5 seconds'
            WHEN execution_time < 10000 THEN '5 - 10 seconds'
            WHEN execution_time < 30000 THEN '10 - 30 seconds'
            WHEN execution_time < 60000 THEN '30 seconds - 1 minute'
            WHEN execution_time < 300000 THEN '1 - 5 minutes'
            ELSE '> 5 minutes'
        END
)
SELECT *
FROM aggregated
WHERE QUERY_COUNT > 300
  AND "query%" > 20
ORDER BY
    CASE WAREHOUSE_NAME
        WHEN 'DEV_XL' THEN 1
        WHEN 'DEV_L' THEN 2
        WHEN 'DEV_M' THEN 3
        WHEN 'DEV_S' THEN 4
        WHEN 'DEV_XS' THEN 5
    END,
    REPORTED_CLIENT_TYPE,
    CASE TIME_BUCKET
        WHEN '< 5 seconds' THEN 1
        WHEN '5 - 10 seconds' THEN 2
        WHEN '10 - 30 seconds' THEN 3
        WHEN '30 seconds - 1 minute' THEN 4
        WHEN '1 - 5 minutes' THEN 5
        WHEN '> 5 minutes' THEN 6
    END;
```

</details>



| WAREHOUSE_NAME | REPORTED_CLIENT_TYPE | TIME_BUCKET | QUERY_COUNT | query% | AVG_SECONDS | AVG_PARTITIONS_SCANNED |
|----------------|----------------------|-------------|-------------|--------|-------------|------------------------|
| DEV_XL | PYTHON_DRIVER | \< 5 seconds | 15233 | 86.2 | 0.52 | 88.59 |
| DEV_XL | SNOWFLAKE_UI | \< 5 seconds | 2167 | 83.22 | 0.57 | 533.67 |
| DEV_XL | SQL_ALCHEMY | \< 5 seconds | 919 | 100 | 0.01 | 0.03 |
| DEV_L | JAVASCRIPT_DRIVER | \< 5 seconds | 428 | 89.92 | 0.92 | 304.15 |
| DEV_L | ODBC_DRIVER | \< 5 seconds | 9813 | 80.99 | 0.69 | 396.6 |
| DEV_L | PYTHON_DRIVER | \< 5 seconds | 2862 | 90.14 | 0.49 | 49.76 |
| DEV_L | PYTHON_SNOWPARK | \< 5 seconds | 428 | 91.45 | 0.41 | 95.6 |
| DEV_L | SNOWFLAKE_UI | \< 5 seconds | 6282 | 81.06 | 0.83 | 886.9 |
| DEV_M | SNOWFLAKE_UI | \< 5 seconds | 778 | 72.78 | 1.17 | 358.15 |
| DEV_S | ODBC_DRIVER | \< 5 seconds | 1119 | 95.89 | 0.82 | 237.72 |
| DEV_S | PYTHON_SNOWPARK | \< 5 seconds | 2601 | 89.6 | 0.57 | 170.2 |
| DEV_S | SNOWFLAKE_UI | \< 5 seconds | 567 | 89.57 | 0.28 | 48.09 |
| DEV_XS | GO_DRIVER | \< 5 seconds | 12587 | 99.86 | 0.09 | 0.29 |
| DEV_XS | JAVASCRIPT_DRIVER | \< 5 seconds | 1468 | 88.81 | 0.81 | 184.22 |
| DEV_XS | JDBC_DRIVER | \< 5 seconds | 3189 | 90.19 | 0.74 | 116.73 |
| DEV_XS | ODBC_DRIVER | \< 5 seconds | 14674 | 83.22 | 0.73 | 141.12 |
| DEV_XS | PYTHON_DRIVER | \< 5 seconds | 13925 | 95.03 | 0.26 | 3.46 |
| DEV_XS | PYTHON_SNOWPARK | \< 5 seconds | 926 | 95.86 | 0.32 | 32.72 |
| DEV_XS | SNOWFLAKE_UI | \< 5 seconds | 49522 | 82.79 | 0.33 | 57.48 |


It shows that the majority of queries across all DEV warehouses are returning in less than 5 seconds, suggesting under-utilization.

It's possible that we are actually utilizing the WH in a good way if we are utilizing the warehouse threads, so we need to check that's not the case by checking warehouse utilization:
#\TODO

To better combat this, we will:
1. socialize this handbook page: https://gitlab.com/gitlab-com/content-sites/handbook/-/merge_requests/17885
2. Begin monitoring on the user level



#### focus area2: warehouse access paradigm

`#todo


#### focus area3: query optimization

The team needs to spend time, not just one or two people, but every X period where the team is dedicating time to performance tuning models, there are just too many models running for too long.

If we truly care about cost, then staff hours need to be allocated to this
