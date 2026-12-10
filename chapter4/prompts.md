# Chapter 4 prompts

Copy each block into CoCo in Snowsight as is. Every prompt includes its SQL, so CoCo doesn't need to read this repo. The same queries are in [`audit.sql`](audit.sql) for a worksheet. The audit queries CoCo runs show up in the audit too.

## 1. Your own recent queries (no lag)

```
Run this SQL and summarize the result: how many of my queries were run by an agent, and how many failed?

USE DATABASE HACKATHON_SANDBOX;
SELECT start_time, agent_type, execution_status, error_message, LEFT(query_text, 120) AS query_text
FROM TABLE(INFORMATION_SCHEMA.QUERY_HISTORY_BY_USER(
  USER_NAME => CURRENT_USER(),
  END_TIME_RANGE_START => DATEADD('hour', -4, CURRENT_TIMESTAMP()),
  RESULT_LIMIT => 1000))
ORDER BY start_time DESC;
```

## 2. Find the refused writes

```
Run this SQL. For each row show the time, the statement type and the error message, and tell me which control blocked it.

USE DATABASE HACKATHON_SANDBOX;
SELECT start_time, query_type, error_message, LEFT(query_text, 120) AS query_text
FROM TABLE(INFORMATION_SCHEMA.QUERY_HISTORY_BY_USER(
  USER_NAME => CURRENT_USER(),
  END_TIME_RANGE_START => DATEADD('hour', -4, CURRENT_TIMESTAMP()),
  RESULT_LIMIT => 1000))
WHERE execution_status LIKE 'FAILED%'
  AND error_message ILIKE '%restricted session scope%'
ORDER BY start_time;
```

## 3. Replay the investigation

Needs a role that can read `SNOWFLAKE.ACCOUNT_USAGE`. If yours can't, the facilitator runs it on screen.

```
Run this SQL for my user and list, in order, the queries my agent ran during the error investigation in Chapter 3, and which tables each one read.

SELECT q.start_time, q.agent_type, LEFT(q.query_text, 120) AS query_text,
       obj.value:"objectName"::STRING AS object_name
FROM SNOWFLAKE.ACCOUNT_USAGE.ACCESS_HISTORY a
JOIN SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY q ON q.query_id = a.query_id,
     LATERAL FLATTEN(input => a.direct_objects_accessed) obj
WHERE q.user_name = CURRENT_USER()
  AND q.agent_type IS NOT NULL
  AND q.start_time >= DATEADD('hour', -8, CURRENT_TIMESTAMP())
ORDER BY q.start_time;
```

## 4. The admin view (facilitator)

```
Run this SQL and summarize: agent queries per person, refused or failed queries per person, and the five objects read most often by agents. Show user names and object names only, no query results.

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

SELECT obj.value:"objectName"::STRING AS object_name, COUNT(*) AS reads
FROM SNOWFLAKE.ACCOUNT_USAGE.ACCESS_HISTORY a
JOIN SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY q ON q.query_id = a.query_id,
     LATERAL FLATTEN(input => a.direct_objects_accessed) obj
WHERE q.agent_type IS NOT NULL
  AND a.query_start_time >= DATEADD('day', -1, CURRENT_TIMESTAMP())
GROUP BY 1
ORDER BY reads DESC
LIMIT 5;
```
