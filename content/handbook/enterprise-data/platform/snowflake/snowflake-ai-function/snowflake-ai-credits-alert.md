# Realistic Monitoring & Response Framework for Cortex AI Credits
Core Challenge: No Preventive Controls
Since Snowflake doesn't offer native quota allocation for Cortex functions, we must build a reactive monitoring and response system that detects and responds to threshold violations after they occur.
1. Real-Time Monitoring Infrastructure
Create a monitoring system that tracks usage as close to real-time as possible:
sql-- Create dedicated monitoring schema
CREATE SCHEMA IF NOT EXISTS CORTEX_MONITORING;
USE SCHEMA CORTEX_MONITORING;

``` 
-- User threshold configuration table
CREATE OR REPLACE TABLE USER_THRESHOLDS (
    user_name VARCHAR(255) PRIMARY KEY,
    daily_soft_limit NUMBER(10,2),  -- Warning threshold
    daily_hard_limit NUMBER(10,2),  -- Critical threshold
    monthly_budget NUMBER(10,2),
    notification_email VARCHAR(255),
    manager_email VARCHAR(255),
    department VARCHAR(100),
    action_taken BOOLEAN DEFAULT FALSE,
    last_action_timestamp TIMESTAMP
);

``` 

```
-- Real-time usage monitoring view (with 1-2 hour lag from ACCOUNT_USAGE)
CREATE OR REPLACE VIEW CURRENT_USAGE_MONITOR AS
WITH usage_data AS (
    SELECT 
        DATE(START_TIME) as usage_date,
        USER_NAME,
        SUM(TOKEN_CREDITS) as daily_credits,
        COUNT(*) as request_count,
        MAX(START_TIME) as last_activity
    FROM SNOWFLAKE.ACCOUNT_USAGE.CORTEX_FUNCTIONS_USAGE_HISTORY
    WHERE START_TIME >= CURRENT_DATE()
    GROUP BY 1, 2
)
SELECT 
    u.*,
    t.daily_soft_limit,
    t.daily_hard_limit,
    ROUND((u.daily_credits / NULLIF(t.daily_soft_limit, 0)) * 100, 2) as soft_limit_pct,
    ROUND((u.daily_credits / NULLIF(t.daily_hard_limit, 0)) * 100, 2) as hard_limit_pct,
    CASE 
        WHEN u.daily_credits > t.daily_hard_limit THEN 'CRITICAL'
        WHEN u.daily_credits > t.daily_soft_limit THEN 'WARNING'
        ELSE 'NORMAL'
    END as threshold_status,
    t.notification_email,
    t.manager_email,
    t.department
FROM usage_data u
JOIN USER_THRESHOLDS t ON u.USER_NAME = t.user_name;
```

2. Graduated Response Actions
Since we can't prevent usage, implement escalating responses:
```sql
CREATE OR REPLACE PROCEDURE RESPOND_TO_THRESHOLD_BREACH()
RETURNS TABLE (user_name VARCHAR, action_taken VARCHAR, details VARCHAR)
LANGUAGE SQL
AS
$$
DECLARE
    res RESULTSET;
BEGIN
    -- Create temporary table for actions
    CREATE OR REPLACE TEMPORARY TABLE action_log (
        user_name VARCHAR,
        action_taken VARCHAR,
        details VARCHAR
    );
    
    -- Process each violation
    FOR violation IN (
        SELECT * FROM CURRENT_USAGE_MONITOR 
        WHERE threshold_status IN ('WARNING', 'CRITICAL')
    ) DO
        
        -- WARNING LEVEL ACTIONS (Soft Limit Exceeded)
        IF (violation.threshold_status = 'WARNING') THEN
            
            -- Action 1: Send warning email to user
            CALL SYSTEM$SEND_EMAIL(
                'cortex_notifications',
                violation.notification_email,
                'Cortex AI Usage Warning - 80% of Daily Limit',
                'You have used ' || violation.daily_credits || ' credits today (' || 
                violation.soft_limit_pct || '% of your limit). Please moderate usage.'
            );
            
            INSERT INTO action_log VALUES (
                violation.user_name, 
                'WARNING_EMAIL_SENT', 
                'Notified at ' || violation.soft_limit_pct || '% usage'
            );
            
        -- CRITICAL LEVEL ACTIONS (Hard Limit Exceeded)
        ELSIF (violation.threshold_status = 'CRITICAL') THEN
            
            -- Action 2: Revoke Cortex access
            EXECUTE IMMEDIATE 'REVOKE DATABASE ROLE SNOWFLAKE.CORTEX_USER FROM USER ' || violation.user_name;
            
            -- Action 3: Notify user and manager
            CALL SYSTEM$SEND_EMAIL(
                'cortex_notifications',
                violation.notification_email || ',' || violation.manager_email,
                'CRITICAL: Cortex AI Access Suspended',
                'User ' || violation.user_name || ' has exceeded daily limit with ' || 
                violation.daily_credits || ' credits. Access has been revoked until tomorrow.'
            );
            
            -- Action 4: Create incident ticket (via webhook)
            EXECUTE IMMEDIATE 'CALL CREATE_INCIDENT_TICKET(?, ?, ?)' 
                USING (violation.user_name, violation.daily_credits, violation.department);
            
            INSERT INTO action_log VALUES (
                violation.user_name, 
                'ACCESS_REVOKED', 
                'Exceeded limit by ' || (violation.hard_limit_pct - 100) || '%'
            );
            
            -- Update action taken flag
            UPDATE USER_THRESHOLDS 
            SET action_taken = TRUE, 
                last_action_timestamp = CURRENT_TIMESTAMP()
            WHERE user_name = violation.user_name;
            
        END IF;
    END FOR;
    
    res := (SELECT * FROM action_log);
    RETURN TABLE(res);
END;
$$;
3. Automated Monitoring Task
Run frequent checks since we can't prevent usage:
sql-- Create monitoring task that runs every 15 minutes
CREATE OR REPLACE TASK CORTEX_MONITOR_TASK
    WAREHOUSE = ADMIN_WH
    SCHEDULE = 'USING CRON */15 * * * *'  -- Every 15 minutes
AS
CALL RESPOND_TO_THRESHOLD_BREACH();

-- Create daily reset task
CREATE OR REPLACE TASK DAILY_ACCESS_RESET
    WAREHOUSE = ADMIN_WH
    SCHEDULE = 'USING CRON 0 0 * * *'  -- Midnight daily
AS
BEGIN
    -- Re-grant access to users whose access was revoked
    FOR user_rec IN (
        SELECT user_name 
        FROM USER_THRESHOLDS 
        WHERE action_taken = TRUE
    ) DO
        EXECUTE IMMEDIATE 'GRANT DATABASE ROLE SNOWFLAKE.CORTEX_USER TO USER ' || user_rec.user_name;
    END FOR;
    
    -- Reset action flags
    UPDATE USER_THRESHOLDS SET action_taken = FALSE;
    
    -- Log daily summary
    INSERT INTO CORTEX_USAGE_HISTORY
    SELECT 
        CURRENT_DATE() - 1 as usage_date,
        user_name,
        department,
        SUM(daily_credits) as total_credits,
        COUNT(*) as days_over_limit
    FROM CURRENT_USAGE_MONITOR
    GROUP BY user_name, department;
END;

ALTER TASK CORTEX_MONITOR_TASK RESUME;
ALTER TASK DAILY_ACCESS_RESET RESUME;
4. Action Matrix by Threshold Level
Threshold% of LimitImmediate ActionsFollow-up ActionsOwnerLevel 150%• Dashboard alert<br>• Update forecast• NoneSystem (Automated)Level 275%• Email to user<br>• Slack notification• Review usage patternUser + SystemLevel 390%• Email to user & manager<br>• Warning banner in UI• Schedule review meetingManagerLevel 4100%• Revoke CORTEX_USER role<br>• Email to user, manager, admin<br>• Create incident ticket• Root cause analysis<br>• Training if neededAdmin + ManagerLevel 5120%• Maintain revoked access<br>• Escalate to department head<br>• Finance notification• Budget review<br>• Process improvementDepartment Head
5. Organizational Process Controls
Since technical prevention isn't possible, implement strong process controls:
sql-- Create approval workflow table
CREATE OR REPLACE TABLE CORTEX_ACCESS_REQUESTS (
    request_id NUMBER AUTOINCREMENT,
    user_name VARCHAR(255),
    requested_by VARCHAR(255),
    manager_approval VARCHAR(255),
    daily_limit_requested NUMBER(10,2),
    business_justification TEXT,
    project_code VARCHAR(50),
    request_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP(),
    approval_status VARCHAR(20) DEFAULT 'PENDING',
    approved_by VARCHAR(255),
    approval_date TIMESTAMP
);

-- Approval procedure
CREATE OR REPLACE PROCEDURE APPROVE_CORTEX_ACCESS(
    REQUEST_ID NUMBER,
    APPROVER VARCHAR,
    APPROVED BOOLEAN,
    COMMENTS TEXT
)
RETURNS STRING
LANGUAGE SQL
AS
$$
BEGIN
    IF (APPROVED) THEN
        -- Update request
        UPDATE CORTEX_ACCESS_REQUESTS
        SET approval_status = 'APPROVED',
            approved_by = APPROVER,
            approval_date = CURRENT_TIMESTAMP()
        WHERE request_id = REQUEST_ID;
        
        -- Get request details
        LET user_name VARCHAR;
        LET daily_limit NUMBER;
        SELECT user_name, daily_limit_requested 
        INTO :user_name, :daily_limit
        FROM CORTEX_ACCESS_REQUESTS 
        WHERE request_id = REQUEST_ID;
        
        -- Grant access
        EXECUTE IMMEDIATE 'GRANT DATABASE ROLE SNOWFLAKE.CORTEX_USER TO USER ' || user_name;
        
        -- Set limits
        MERGE INTO USER_THRESHOLDS t
        USING (SELECT :user_name as user_name, :daily_limit as limit) s
        ON t.user_name = s.user_name
        WHEN MATCHED THEN UPDATE SET daily_hard_limit = s.limit
        WHEN NOT MATCHED THEN INSERT (user_name, daily_hard_limit) VALUES (s.user_name, s.limit);
        
        RETURN 'Access approved for ' || user_name;
    ELSE
        UPDATE CORTEX_ACCESS_REQUESTS
        SET approval_status = 'REJECTED',
            approved_by = APPROVER,
            approval_date = CURRENT_TIMESTAMP()
        WHERE request_id = REQUEST_ID;
        
        RETURN 'Access request rejected';
    END IF;
END;
$$;
6. Notification Integration
Set up multi-channel notifications:
sql-- Email integration
CREATE NOTIFICATION INTEGRATION cortex_notifications
    TYPE = EMAIL
    ENABLED = TRUE;

-- Slack webhook for real-time alerts
CREATE OR REPLACE PROCEDURE SEND_SLACK_ALERT(MESSAGE TEXT)
RETURNS STRING
LANGUAGE PYTHON
RUNTIME_VERSION = '3.8'
PACKAGES = ('requests')
HANDLER = 'send_alert'
AS
$$
import requests
import json

def send_alert(session, message):
    webhook_url = "https://hooks.slack.com/services/YOUR/WEBHOOK/URL"
    payload = {
        "text": f"🚨 Cortex AI Alert: {message}",
        "username": "Cortex Monitor",
        "icon_emoji": ":robot_face:"
    }
    
    response = requests.post(webhook_url, json=payload)
    return f"Alert sent: {response.status_code}"
$$;
7. Ownership Matrix (RACI)
ActivityResponsibleAccountableConsultedInformedSet Initial ThresholdsPlatform AdminIT ManagerFinance, UsersAll UsersMonitor Daily UsageAutomated SystemPlatform Admin-ManagersRespond to WarningsUserManagerPlatform Admin-Revoke Access (Critical)Automated SystemPlatform AdminManagerUser, FinanceApprove ReinstatementManagerDepartment HeadPlatform AdminFinanceMonthly ReviewPlatform AdminIT ManagerFinanceAll StakeholdersBudget AllocationFinanceCFODepartment HeadsAll Managers
8. Emergency Response Playbook
When thresholds are breached:
sql-- Emergency response procedure
CREATE OR REPLACE PROCEDURE EMERGENCY_CORTEX_SHUTDOWN()
RETURNS STRING
LANGUAGE SQL
EXECUTE AS OWNER
AS
$$
DECLARE
    affected_users INTEGER := 0;
BEGIN
    -- 1. Revoke all Cortex access immediately
    FOR user_rec IN (SELECT GRANTEE_NAME FROM SNOWFLAKE.ACCOUNT_USAGE.GRANTS_TO_USERS 
                     WHERE ROLE = 'SNOWFLAKE.CORTEX_USER') DO
        EXECUTE IMMEDIATE 'REVOKE DATABASE ROLE SNOWFLAKE.CORTEX_USER FROM USER ' || user_rec.GRANTEE_NAME;
        affected_users := affected_users + 1;
    END FOR;
    
    -- 2. Send emergency notifications
    CALL SYSTEM$SEND_EMAIL(
        'cortex_notifications',
        'all-admins@company.com',
        'EMERGENCY: Cortex AI Access Suspended',
        'All Cortex access has been suspended due to budget emergency. Affected users: ' || affected_users
    );
    
    -- 3. Log incident
    INSERT INTO INCIDENT_LOG (incident_type, description, affected_count)
    VALUES ('EMERGENCY_SHUTDOWN', 'Cortex access suspended', affected_users);
    
    RETURN 'Emergency shutdown complete. Affected users: ' || affected_users;
END;
$$;

