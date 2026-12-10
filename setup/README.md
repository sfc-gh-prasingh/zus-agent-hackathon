# Setup: run live in Chapter 1

The admin runs these scripts on screen during Chapter 1, so the room sees every guardrail go in before anything connects. Attendees don't open CoCo until Chapter 2: a CoCo session that's already running keeps the scope it started with.

## Before the session

These are in other systems or need lead time, so they can't be done live.

- [ ] **Datadog (Datadog admin):** turn off MCP write access for the organization, and give participants a Datadog role with `mcp_read` only. See [`04_datadog_mcp.md`](04_datadog_mcp.md), Datadog side.
- [ ] **GitHub:** the CoCo GitHub integration exists with an empty write list (done). Pick a repo that's safe to read for Chapter 2.
- [ ] **Chapter 6 (GitHub Enterprise Cloud):** pick a test repo for the gate pull requests, create a privacy reviewers team, and in the test repo create an Environment named `phi-review` with that team as required reviewers (Prevent self-review on, no admin bypass). Check whether your organization has GitHub Secret Protection, for the optional push time patterns. CoCo writes the gate files live; nothing to copy in advance.
- [ ] **Chapter 5 (AWS admin, can wait for a break):** create the read only IAM policy and role for the CDA prefix (see the top of [`06_cda_documents_read_only.sql`](06_cda_documents_read_only.sql)). If it isn't ready, use the synthetic fallback in `06b`.
- [ ] **Placeholders:** collect the values below and fill them into the scripts.
- [ ] **Optional rehearsal:** run steps 1 to 5 on one test user, work through the checklist below, then roll back. The live run is then a repeat.

| Placeholder | Meaning |
|---|---|
| `<ENGINEER_ROLE>` | Existing role that gives engineers their production read access. `HACKATHON_PARTICIPANT` inherits it |
| `<PARTICIPANT_USER_n>` | Each participant's Snowflake user name |
| `<PRODUCTION_DB>`, `<PRODUCTION_SCHEMA>` | A production database and a schema the engineering role can normally create tables in (for the refusal test) |
| `<GITHUB_ORG>` | GitHub organization the agent may read |
| `<DATADOG_SITE>` | Datadog site, for example `us5.datadoghq.com` |
| `<CDA_BUCKET>`, `<CDA_PREFIX>` | S3 bucket and prefix holding CDA documents (Chapter 5) |
| `<CDA_IAM_ROLE_ARN>` | The read only IAM role for that prefix (Chapter 5) |

## Live in Chapter 1

Run in order as ACCOUNTADMIN in a Snowsight worksheet, not through CoCo.

| Step | File | What the room sees |
|---|---|---|
| 1 | [`01_sandbox.sql`](01_sandbox.sql) | The empty sandbox database and the `HACKATHON_PARTICIPANT` role, granted to every attendee |
| 2 | [`02_agent_session_scope.sql`](02_agent_session_scope.sql) | The agent ceiling, attached to every attendee |
| 3 | [`03_github_read_only.sql`](03_github_read_only.sql) | The GitHub integration's write list is empty |
| 4 | [`04_datadog_mcp.md`](04_datadog_mcp.md), Snowflake side | Datadog enabled in AI Gateway Tools with read tools only |
| 4b | [`04b_datadog_for_agents.sql`](04b_datadog_for_agents.sql) | The Datadog connection the Chapter 3 agent uses |
| 5 | [`05_preflight.sql`](05_preflight.sql), part A | The policy is attached and active |
| 6 *(to do later, at a break before Chapter 5)* | [`06_cda_documents_read_only.sql`](06_cda_documents_read_only.sql), or the fallback [`06b_synthetic_cda_fallback.sql`](06b_synthetic_cda_fallback.sql) | A read only stage over the CDA documents, outside the sandbox |

Part B of the preflight happens naturally in Chapter 2, when each attendee checks their own scope.

## Rehearsal checklist

Use this the morning of with one test participant (not an admin), signed in with `HACKATHON_PARTICIPANT` as the primary role. Roll back afterward so the live run starts clean.

- [ ] In CoCo, `SELECT SYS_CONTEXT('SNOWFLAKE$SESSION', 'ACTIVE_RESTRICTED_SESSION_SCOPES');` returns the hackathon scope.
- [ ] CoCo can read a production table and run `SHOW` commands.
- [ ] CoCo is refused when it tries to create a table in a production database.
- [ ] CoCo **can** create a table in `HACKATHON_SANDBOX.SCRATCH`.
- [ ] In CoCo mode, CoCo can clone a repo in `<GITHUB_ORG>`. A push to a new branch fails.
- [ ] CoCo can list Datadog monitors. A request to mute or edit a monitor fails or has no tool to call.
- [ ] CoCo can create a semantic view in `HACKATHON_SANDBOX.SCRATCH`, and is refused when it tries to create an agent.
- [ ] In CoCo in Snowsight, type `/` and check that `agent-studio`, `lineage`, `data-governance` and `data-quality` are listed (the Chapter 3, section 6 prompts name them).
- [ ] Under the session scope, CoCo can save a personal skill into the workspace's `.snowflake/cortex/skills/` folder (Chapter 3, prompt 4e). If it can't, attendees use **+ Create Skill** instead.
- [ ] Creating an agent in Snowsight (AI & ML > Agents) in `HACKATHON_SANDBOX.SCRATCH` works as `HACKATHON_PARTICIPANT`, with the semantic view and the Datadog MCP connector attached.
- [ ] The test agent answers in CoWork, including a Datadog question after connecting Datadog.
- [ ] After step 6: CoCo can count files on `@HACKATHON_DOCS.CDA.CDA_STAGE` and parse one with `XMLGET`. A `COPY INTO` the stage and a `REMOVE` are refused.
- [ ] CoCo can create and run a temporary function in `HACKATHON_SANDBOX.SCRATCH` in one request, and is refused a permanent one.
- [ ] `AI_EXTRACT` works in a worksheet as `HACKATHON_PARTICIPANT`.
- [ ] `chapter4/audit.sql` returns rows for the test user (in the dry run they appeared quickly).

## Rollback

Use after the rehearsal, and after the hackathon.

```sql
USE ROLE ACCOUNTADMIN;
ALTER USER <PARTICIPANT_USER_1> UNSET SESSION POLICY;
-- Repeat for each participant.

-- Datadog objects for agents
DROP EXTERNAL MCP SERVER IF EXISTS HACKATHON_SANDBOX.AGENTS.DATADOG_MCP;
DROP API INTEGRATION IF EXISTS DATADOG_MCP_INTEGRATION;

-- Chapter 5 documents (06 or 06b)
DROP DATABASE IF EXISTS HACKATHON_DOCS;
DROP STORAGE INTEGRATION IF EXISTS CDA_DOCS_READ_ONLY;  -- 06 only; then delete the IAM role in AWS
REVOKE USE AI FUNCTIONS ON ACCOUNT FROM ROLE HACKATHON_PARTICIPANT;

-- Removes the policy, scope, semantic views, agents and test tables in one step.
DROP DATABASE HACKATHON_SANDBOX;
DROP ROLE HACKATHON_PARTICIPANT;
DROP WAREHOUSE HACKATHON_WH;
```

To keep agent work after the hackathon, skip the `DROP DATABASE` and keep `HACKATHON_SANDBOX` as the standard place for agent objects.
