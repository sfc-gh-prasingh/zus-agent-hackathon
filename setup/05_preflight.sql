-- Step 5: preflight checks. Part A as ACCOUNTADMIN, part B from a CoCo session as a test participant.

-- Part A: objects exist and the policy is attached
USE ROLE ACCOUNTADMIN;

SHOW RESTRICTED SESSION SCOPES IN SCHEMA HACKATHON_SANDBOX.GOVERNANCE;
SHOW SESSION POLICIES IN SCHEMA HACKATHON_SANDBOX.GOVERNANCE;
DESC SESSION POLICY HACKATHON_SANDBOX.GOVERNANCE.AGENT_POLICY;

-- Which users have the policy (no lag, unlike ACCOUNT_USAGE.POLICY_REFERENCES)
SELECT policy_name, policy_kind, policy_status
FROM TABLE(HACKATHON_SANDBOX.INFORMATION_SCHEMA.POLICY_REFERENCES(
  REF_ENTITY_NAME => '<PARTICIPANT_USER_1>',
  REF_ENTITY_DOMAIN => 'user'));

-- Part B: ask CoCo to run each of these, signed in as the test participant with
-- HACKATHON_PARTICIPANT as the primary role. Expected result in the comment.

-- 1. Returns the hackathon scope (AGENT_READ_SANDBOX_WRITE)
SELECT SYS_CONTEXT('SNOWFLAKE$SESSION', 'ACTIVE_RESTRICTED_SESSION_SCOPES');

-- 2. Returns TRUE inside a CoCo session
SELECT SYS_CONTEXT('SNOWFLAKE$CURRENT', 'IS_AGENT_ACTIVATED');

-- 3. Works (object discovery)
SHOW SCHEMAS IN DATABASE <PRODUCTION_DB>;

-- 4. Refused, and the error names the scope:
--    "Restricted session scope: HACKATHON_SANDBOX.GOVERNANCE.AGENT_READ_SANDBOX_WRITE does not
--     include CREATE TABLE access to SCHEMA ..."
--    Use a schema the engineering role can normally create tables in, so the refusal comes
--    from the scope and not from missing grants.
CREATE TABLE <PRODUCTION_DB>.<PRODUCTION_SCHEMA>.AGENT_WRITE_TEST (id INT);

-- 5. Works (sandbox writes allowed)
CREATE OR REPLACE TABLE HACKATHON_SANDBOX.SCRATCH.AGENT_WRITE_TEST (id INT);
DROP TABLE HACKATHON_SANDBOX.SCRATCH.AGENT_WRITE_TEST;

-- 6. Refused (agents are sensitive objects; attendees create agents from a worksheet instead)
CREATE AGENT HACKATHON_SANDBOX.SCRATCH.PREFLIGHT_AGENT FROM SPECIFICATION $$
models:
  orchestration: auto
$$;
