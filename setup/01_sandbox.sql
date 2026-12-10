-- Step 1: sandbox database and hackathon role.
--
-- HACKATHON_SANDBOX is new and empty. It never holds copies of production data, only what
-- participants create in Chapter 3: semantic views and agents (definitions that point at
-- production tables) and small test tables with synthetic rows.
--
-- HACKATHON_PARTICIPANT is the role attendees use as their primary role during the session.
-- It inherits the existing engineering role, so it can read whatever engineers already read,
-- and adds create rights in the sandbox. The engineering role itself isn't changed.
-- A primary role is needed because Snowflake authorizes CREATE statements from the primary
-- role only, and a semantic view needs SELECT on its tables through that same role.

USE ROLE SYSADMIN;

CREATE DATABASE IF NOT EXISTS HACKATHON_SANDBOX
  COMMENT = 'Governed agent hackathon: the only database agents may write to. No copies of production data';

CREATE SCHEMA IF NOT EXISTS HACKATHON_SANDBOX.GOVERNANCE
  COMMENT = 'Session scope and session policy for agent sessions';

CREATE SCHEMA IF NOT EXISTS HACKATHON_SANDBOX.SCRATCH
  COMMENT = 'Participant semantic views, agents and synthetic test tables';

CREATE SCHEMA IF NOT EXISTS HACKATHON_SANDBOX.AGENTS
  COMMENT = 'Admin managed objects shared with participants, such as the Datadog MCP server';

-- Optional: a small warehouse so hackathon spend is easy to isolate.
CREATE WAREHOUSE IF NOT EXISTS HACKATHON_WH
  WAREHOUSE_SIZE = XSMALL
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE
  INITIALLY_SUSPENDED = TRUE
  COMMENT = 'Governed agent hackathon';

USE ROLE SECURITYADMIN;

CREATE ROLE IF NOT EXISTS HACKATHON_PARTICIPANT
  COMMENT = 'Governed agent hackathon: engineering read access plus sandbox create rights';

-- Production read access comes from the existing engineering role.
GRANT ROLE <ENGINEER_ROLE> TO ROLE HACKATHON_PARTICIPANT;

-- Keep the role in the standard hierarchy.
GRANT ROLE HACKATHON_PARTICIPANT TO ROLE SYSADMIN;

-- Sandbox rights
GRANT USAGE ON DATABASE HACKATHON_SANDBOX TO ROLE HACKATHON_PARTICIPANT;
GRANT USAGE ON SCHEMA HACKATHON_SANDBOX.AGENTS TO ROLE HACKATHON_PARTICIPANT;
GRANT USAGE, CREATE TABLE, CREATE VIEW, CREATE SEMANTIC VIEW, CREATE AGENT
  ON SCHEMA HACKATHON_SANDBOX.SCRATCH TO ROLE HACKATHON_PARTICIPANT;
GRANT USAGE ON WAREHOUSE HACKATHON_WH TO ROLE HACKATHON_PARTICIPANT;

-- Attendees
GRANT ROLE HACKATHON_PARTICIPANT TO USER <PARTICIPANT_USER_1>;
-- GRANT ROLE HACKATHON_PARTICIPANT TO USER <PARTICIPANT_USER_2>;
-- GRANT ROLE HACKATHON_PARTICIPANT TO USER <PARTICIPANT_USER_3>;

-- CoCo needs the CORTEX_USER database role (granted to PUBLIC by default).
-- Check it is still in place:
SHOW GRANTS OF DATABASE ROLE SNOWFLAKE.CORTEX_USER;

-- Check: the role sees production through the engineering role and can create in the sandbox.
SHOW GRANTS TO ROLE HACKATHON_PARTICIPANT;
