-- Step 4b: Datadog as an external MCP server, for the agent participants build in Chapter 3.
-- CoCo in Snowsight reaches Datadog through Cortex AI Gateway Tools instead (04_datadog_mcp.md).
-- Docs: https://docs.snowflake.com/en/user-guide/snowflake-cortex/cortex-agents-mcp-connectors
-- Create these objects BEFORE the session policy is attached to the user who creates them,
-- because the agent session scope blocks DDL outside HACKATHON_SANDBOX.

USE ROLE ACCOUNTADMIN;

-- OR REPLACE isn't supported for external_mcp API integrations.
CREATE API INTEGRATION IF NOT EXISTS DATADOG_MCP_INTEGRATION
  API_PROVIDER = external_mcp
  API_ALLOWED_PREFIXES = ('https://mcp.<DATADOG_SITE>')
  API_USER_AUTHENTICATION = (
    TYPE = OAUTH_DYNAMIC_CLIENT
    OAUTH_RESOURCE_URL = 'https://mcp.<DATADOG_SITE>/v1/mcp'
  )
  ENABLED = TRUE;

CREATE SCHEMA IF NOT EXISTS HACKATHON_SANDBOX.AGENTS;

CREATE OR REPLACE EXTERNAL MCP SERVER HACKATHON_SANDBOX.AGENTS.DATADOG_MCP
  WITH DISPLAY_NAME = 'Datadog (read only)'
  URL = 'https://mcp.<DATADOG_SITE>/v1/mcp'
  API_INTEGRATION = DATADOG_MCP_INTEGRATION;

GRANT USAGE ON INTEGRATION DATADOG_MCP_INTEGRATION TO ROLE HACKATHON_PARTICIPANT;
GRANT USAGE ON SCHEMA HACKATHON_SANDBOX.AGENTS TO ROLE HACKATHON_PARTICIPANT;
GRANT USAGE ON EXTERNAL MCP SERVER HACKATHON_SANDBOX.AGENTS.DATADOG_MCP TO ROLE HACKATHON_PARTICIPANT;

-- Access to an MCP server doesn't automatically grant access to its tools. Check the
-- MCP Connectors docs for tool level permissions and grant only Datadog read tools.

-- Participants attach it to their agent in Snowsight (AI & ML > Agents > MCP Connectors).
-- In an agent spec it looks like:
--   mcp_servers:
--     - server_spec:
--         name: "HACKATHON_SANDBOX.AGENTS.DATADOG_MCP"
