# Step 4: Datadog through MCP, read only

Read only is enforced in two places: Datadog (what the user's token can do) and Snowflake (which tools the agent can see).

## Datadog side (Datadog admin, before the session)

1. **Turn off MCP write access for the organization.** In Datadog organization settings, turn off the MCP write access setting. Write tools then aren't offered to any MCP client.
2. **Give participants read permission only.** Participants' Datadog roles hold `mcp_read` and not `mcp_write`.
3. **Note the site.** The MCP host is `mcp.<DATADOG_SITE>`, for example `mcp.us5.datadoghq.com`. Use the site you sign in at.

Check the Datadog docs for the current location of these settings: <https://docs.datadoghq.com/bits_ai/mcp_server/>

## Snowflake side: Cortex AI Gateway Tools (Preview, live in Chapter 1)

This route makes Datadog appear as a tool in CoCo, including CoCo in Snowsight.

1. In Snowsight, go to **AI Gateway > MCP & Tools**.
2. Enable the **Datadog** server and enter the host `mcp.<DATADOG_SITE>`.
3. Enable only the servers participants should see for the hackathon.
4. On the server's **Access** tab, allow only read tools (logs, metrics, monitors, traces, dashboards, incidents).
5. Grant participants access to Tools servers:

```sql
USE ROLE ACCOUNTADMIN;
GRANT DATABASE ROLE SNOWFLAKE$OPS.MCP$USER TO ROLE HACKATHON_PARTICIPANT;
```

6. Each participant completes the Datadog sign in the first time CoCo asks, in Chapter 2.

Docs: <https://docs.snowflake.com/en/user-guide/snowflake-cortex/cortex-ai-gateway/tools>

## Check with the session scope

The agent session scope in step 2 extends `SNOWFLAKE$DATA_READ_WITH_AI`, which covers MCP server usage. Confirm in preflight that Datadog tools still work inside a CoCo session with the policy applied. If they don't, add this entry to the scope's `allowed_privileges`:

```yaml
    - privileges: [usage]
      object_types: [mcp server]
      account: [all]
```

## Cortex Agents and CoWork

The agent participants build in Chapter 3 reaches Datadog through an external MCP server instead. See [`04b_datadog_for_agents.sql`](04b_datadog_for_agents.sql).
