-- Step 2: privilege ceiling for agent sessions (Restricted Session Scope).
-- Applies only while an agent is active. A person's own SQL in a worksheet keeps their normal role.
-- Docs: https://docs.snowflake.com/en/user-guide/restricted-session-scope
--
-- What the scope allows while an agent is active:
--   * Everything in SNOWFLAKE$DATA_READ_WITH_AI: read data, discover objects (SHOW),
--     use agents, UDFs and Cortex Agent MCP servers. No writes, DDL, grants or stored procedures.
--   * Create and write non sensitive objects (tables, views, semantic views) in HACKATHON_SANDBOX.
--   * Write to the user's own personal database and workspace (so CoCo can save SQL files).
--   * Run functions that live in HACKATHON_SANDBOX, such as the temporary CDA parser in Chapter 5.
--     Functions can't write data the way owner's rights procedures can, and only sandbox functions are allowed.
-- Not allowed, even in the sandbox: creating Cortex Agents or permanent functions. Agents are sensitive objects and
-- need full account management, so an agent session can't create one. Attendees run the
-- agent themselves in Snowsight (AI & ML > Agents), which isn't an agent session.
-- Effective access is the intersection of this scope and the user's RBAC. It never adds privileges.
-- Tested end to end on a demo account (December 2026), including the Chapter 5 document reads.
-- Not included on purpose: AI functions such as AI_EXTRACT. A scope entry for AI functions
-- (use ai functions) is in preview; see 06.

USE ROLE ACCOUNTADMIN;

CREATE OR ALTER RESTRICTED SESSION SCOPE HACKATHON_SANDBOX.GOVERNANCE.AGENT_READ_SANDBOX_WRITE AS $$
extend: [SNOWFLAKE$DATA_READ_WITH_AI]
privilege_scopes:
  allowed_privileges:
    - privileges: [object management, data write]
      databases: [HACKATHON_SANDBOX]
    - privileges: [data write]
      databases: [USER$]
    - privileges: [write]
      object_types: [workspace]
      databases: [USER$]
    - privileges: [usage]
      object_types: [function]
      databases: [HACKATHON_SANDBOX]
role_scopes:
  # Every role listed here must exist in the account, or the statement fails.
  # (ORGADMIN only exists in an organization's admin account, so it isn't listed.)
  blocked_roles: [ACCOUNTADMIN, SECURITYADMIN, USERADMIN, SYSADMIN]
$$;

-- Stricter option: no sandbox writes at all. Swap the value below for:
--   AGENT_RESTRICTED_SESSION_SCOPE = 'SNOWFLAKE$DATA_READ_WITH_AI'

-- Before attaching: a user can have only one session policy. Check whether participants
-- already have one (for example idle timeout settings). If they do, copy those settings
-- into this policy so they aren't lost, because the UNSET below removes the old one.
SELECT *
FROM TABLE(HACKATHON_SANDBOX.INFORMATION_SCHEMA.POLICY_REFERENCES(
  REF_ENTITY_NAME => '<PARTICIPANT_USER_1>',
  REF_ENTITY_DOMAIN => 'user'));

CREATE SESSION POLICY IF NOT EXISTS HACKATHON_SANDBOX.GOVERNANCE.AGENT_POLICY
  AGENT_RESTRICTED_SESSION_SCOPE = 'HACKATHON_SANDBOX.GOVERNANCE.AGENT_READ_SANDBOX_WRITE'
  COMMENT = 'Governed agent hackathon: read only agents, sandbox writes';

-- Attach per participant. Test on one non admin user first, then the rest.
-- UNSET first so this script can be rerun (SET fails if the user already has a policy).
ALTER USER <PARTICIPANT_USER_1> UNSET SESSION POLICY;
ALTER USER <PARTICIPANT_USER_1> SET SESSION POLICY HACKATHON_SANDBOX.GOVERNANCE.AGENT_POLICY;
-- ALTER USER <PARTICIPANT_USER_2> UNSET SESSION POLICY;
-- ALTER USER <PARTICIPANT_USER_2> SET SESSION POLICY HACKATHON_SANDBOX.GOVERNANCE.AGENT_POLICY;

-- Verify from inside a CoCo session (as the participant):
--   SELECT SYS_CONTEXT('SNOWFLAKE$SESSION', 'ACTIVE_RESTRICTED_SESSION_SCOPES');
