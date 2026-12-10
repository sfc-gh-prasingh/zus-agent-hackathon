# Chapter 1: Access Controls

**Goal:** watch every guardrail go in before CoCo connects to anything.

The admin runs the scripts in [`setup/`](../setup/) live during this chapter. **Don't open CoCo until Chapter 2**: a CoCo session that starts before the policy is attached keeps its old scope.

## The controls

| Requirement | Control | Enforced in | Setup file |
|---|---|---|---|
| Agent can't write to Snowflake | Restricted Session Scope on each participant: read only, except the scratch `HACKATHON_SANDBOX` created for agent work | Snowflake, on every agent request | [`02_agent_session_scope.sql`](../setup/02_agent_session_scope.sql) |
| Agent can't write to GitHub | CoCo GitHub integration with an empty write list (Preview) | Snowflake sandbox proxy | [`03_github_read_only.sql`](../setup/03_github_read_only.sql) |
| Agent can't write to S3 (CDA documents) | Read only IAM role, plus a stage outside the sandbox. *(To do later: set up at a break before Chapter 5)* | AWS IAM and Snowflake, on every agent request | [`06_cda_documents_read_only.sql`](../setup/06_cda_documents_read_only.sql) |
| Agent can't write to Datadog | MCP write access off, read permission only | Datadog organization settings | [`04_datadog_mcp.md`](../setup/04_datadog_mcp.md) |
| No PHI on laptops | Work in CoCo in Snowsight | Browser session, nothing saved locally | |
| Every request audited | Agent columns in query and access history | `SNOWFLAKE.ACCOUNT_USAGE` | [`chapter4/audit.sql`](../chapter4/audit.sql) |

None of these depend on the prompt. The model never holds the permission, so telling it to "ignore the rules" changes nothing.

## No PHI on laptops: today and going forward

| When | Option | What it does | Limits |
|---|---|---|---|
| **Today** | CoCo in Snowsight | Runs in the browser. Results, files and transcripts stay in Snowflake. | Used for this hackathon. |
| **Next** | Agent aware masking | Masking policies that check `IS_AGENT_ACTIVATED` return masked values whenever an agent is active, so PHI doesn't leave Snowflake through CoCo on any surface. A person's own worksheet queries are unchanged. | Needs a policy on each PHI column (or a tag based policy). |
| **Later** | CoCo Desktop with managed settings | Deployed through MDM, managed settings can turn off saved conversation history (`forceNoHistoryMode`) and restrict tools, for example no file writes or shell. | Some data still lives locally (memory files, local automations), and query results still display on the laptop. Pair with masking. |
| **Later** | CoCo CLI cloud mode | `cortex --cloud` runs file edits, shell and Python in a Snowflake container instead of on the laptop. | Confirm the session policy applies in cloud mode before relying on it; the CLI's own read only flags aren't supported there. |

A minimal agent aware masking policy:

```sql
CREATE MASKING POLICY HACKATHON_SANDBOX.GOVERNANCE.MASK_PHI_FOR_AGENTS
  AS (val STRING) RETURNS STRING ->
  CASE
    WHEN SYS_CONTEXT('SNOWFLAKE$CURRENT', 'IS_AGENT_ACTIVATED')::BOOLEAN THEN '***MASKED***'
    ELSE val
  END;

ALTER TABLE <DB>.<SCHEMA>.<TABLE> MODIFY COLUMN <PHI_COLUMN>
  SET MASKING POLICY HACKATHON_SANDBOX.GOVERNANCE.MASK_PHI_FOR_AGENTS;
```

Docs: [IS_AGENT_ACTIVATED](https://docs.snowflake.com/en/sql-reference/functions/is_agent_activated), [Managed settings](https://docs.snowflake.com/en/user-guide/cortex-code/managed-settings), [CoCo Desktop security](https://docs.snowflake.com/en/user-guide/cortex-code/cortex-code-desktop/security), [CoCo CLI cloud sandbox](https://docs.snowflake.com/en/user-guide/cortex-code/cloud-sandbox)

## What gets set up before you connect

The admin runs these live, in this order. Datadog's own settings and the GitHub integration are prepared beforehand because they live outside Snowflake.

| Item | What it is | Setup file |
|---|---|---|
| `HACKATHON_SANDBOX` | A new, empty database. It never holds copies of production data, only what you create in Chapter 3: semantic views and agents (definitions that point at production tables) and small synthetic test tables. | `01_sandbox.sql` |
| `HACKATHON_PARTICIPANT` | Your role for the day. It inherits the engineering role, so it reads what you already read, and adds create rights in the sandbox. Use it as your primary role, because Snowflake authorizes `CREATE` from the primary role only. | `01_sandbox.sql` |
| Agent session policy | Caps what CoCo can do on your behalf (below). Attached to your user. | `02_agent_session_scope.sql` |
| GitHub integration | CoCo mode can clone and read. Push, pull requests and API writes are blocked. | `03_github_read_only.sql` |
| Datadog | MCP write access is off for the organization, and your Datadog role holds read permission only. | `04_datadog_mcp.md` |
| CDA documents *(to do later, at a break)* | A read only stage over your S3 document prefix, in its own `HACKATHON_DOCS` database. Fallback: the same stage name loaded with synthetic CDAs. Used in Chapter 5. | `06_cda_documents_read_only.sql` or `06b_synthetic_cda_fallback.sql` |

Production data stays where it is. CoCo reads it in place, under your own identity, so no tables are copied for the hackathon.

## The Snowflake agent ceiling

The scope lists what's allowed. Anything not listed is denied.

```yaml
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
  blocked_roles: [ACCOUNTADMIN, SECURITYADMIN, USERADMIN, SYSADMIN]
```

- **Reads:** data, object discovery (`SHOW`), and use of agents, UDFs and MCP servers across the account.
- **Writes:** create and write tables, views and semantic views in `HACKATHON_SANDBOX`, and write to your own personal database and workspace.
- **Functions:** run functions that live in `HACKATHON_SANDBOX`, such as the temporary document parser you write in Chapter 5.
- **Not allowed:** writes or DDL anywhere else, grants, stored procedures (an owner's rights procedure could write), admin roles, creating Cortex Agents or permanent functions (sensitive objects, so you create them yourself in Snowsight), and AI functions such as `AI_EXTRACT` (run those yourself in a worksheet; a scope entry for them is in preview).
- **Scope:** applies only while an agent is active. SQL you type yourself in a worksheet uses your normal role.
- **Intersection:** the agent gets the overlap of this scope and your roles. It never adds privileges.

Docs: [Restricted Session Scope for agents](https://docs.snowflake.com/en/user-guide/restricted-session-scope)

## Check it

You'll run this as the first step of Chapter 2:

```sql
SELECT SYS_CONTEXT('SNOWFLAKE$SESSION', 'ACTIVE_RESTRICTED_SESSION_SCOPES');
```
