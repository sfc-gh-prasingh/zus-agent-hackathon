-- Chapter 4 audit: which user's agent did what.
-- Run as a role with access to the SNOWFLAKE database (for example the admin role),
-- or ask the facilitator to run it. Account usage views aren't real time; query 5 has no lag.

-- 1. Queries an agent ran, with the person behind each one
SELECT user_name,
       agent_type,
       role_name,
       start_time,
       execution_status,
       error_message,
       LEFT(query_text, 120) AS query_text
FROM SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY
WHERE agent_type IS NOT NULL
  AND start_time >= DATEADD('day', -1, CURRENT_TIMESTAMP())
ORDER BY start_time DESC
LIMIT 200;

-- 2. Refused writes: agent queries that failed, grouped by person
SELECT user_name,
       error_message,
       COUNT(*) AS attempts
FROM SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY
WHERE agent_type IS NOT NULL
  AND execution_status = 'FAIL'
  AND start_time >= DATEADD('day', -1, CURRENT_TIMESTAMP())
GROUP BY 1, 2
ORDER BY attempts DESC;

-- 3. Objects each agent request read
--    Joins to query history so it works whether or not ACCESS_HISTORY.AGENTS_INFO
--    is available in your account yet. If it is, add a.agents_info to the SELECT.
SELECT q.user_name,
       a.query_start_time,
       obj.value:"objectName"::STRING   AS object_name,
       obj.value:"objectDomain"::STRING AS object_type
FROM SNOWFLAKE.ACCOUNT_USAGE.ACCESS_HISTORY a
JOIN SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY q
  ON q.query_id = a.query_id
, LATERAL FLATTEN(input => a.direct_objects_accessed) obj
WHERE q.agent_type IS NOT NULL
  AND a.query_start_time >= DATEADD('day', -1, CURRENT_TIMESTAMP())
ORDER BY a.query_start_time DESC
LIMIT 200;

-- 4. Per person summary
SELECT user_name,
       COUNT(*) AS agent_queries,
       COUNT_IF(execution_status = 'FAIL') AS refused_or_failed,
       MIN(start_time) AS first_query,
       MAX(start_time) AS last_query
FROM SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY
WHERE agent_type IS NOT NULL
  AND start_time >= DATEADD('day', -1, CURRENT_TIMESTAMP())
GROUP BY 1
ORDER BY agent_queries DESC;

-- 5. Near real time, your own recent queries (includes agent_type, no lag).
--    Run this yourself in a worksheet. INFORMATION_SCHEMA needs a database in context.
USE DATABASE HACKATHON_SANDBOX;
SELECT start_time, agent_type, execution_status, error_message, LEFT(query_text, 120) AS query_text
FROM TABLE(INFORMATION_SCHEMA.QUERY_HISTORY_BY_USER(
  USER_NAME => CURRENT_USER(),
  END_TIME_RANGE_START => DATEADD('hour', -4, CURRENT_TIMESTAMP()),
  RESULT_LIMIT => 1000))
ORDER BY start_time DESC;
