# Chapter 4: Audit Trail

**Where:** CoCo in Snowsight, a Snowsight worksheet, and the facilitator's screen.

Everything you did in Chapter 3 left a trail: the questions, the investigation, the refused writes and what you built. This chapter answers the question behind the audit requirement: for any agent request, which person was behind it, what did it run, and what did it read?

## Steps

1. **Your own last hour**. Prompt 1 in [`prompts.md`](prompts.md), or run query 5 in [`audit.sql`](audit.sql) in a worksheet. No lag, and it works with your own role.
2. **Replay your investigation**. Prompts 2 and 3: find the refused writes, then the queries CoCo ran during the Chapter 3 investigation.
3. **The admin view**. The facilitator runs queries 1 to 4 in [`audit.sql`](audit.sql) on screen: every agent query by person, refused writes, objects read and a per person summary.

## Done when

- [ ] Your user name shows up next to your agent's queries.
- [ ] You found your refused production write and the error that stopped it.
- [ ] You can list the tables your agent read during the investigation.

## What the trail covers

| Question | Where it's answered |
|---|---|
| Whose agent ran this query? | `QUERY_HISTORY`: `user_name` and `agent_type` |
| What did it read? | `ACCESS_HISTORY`, joined on `query_id` |
| What was refused? | `QUERY_HISTORY` rows with `execution_status = 'FAIL'` |
| What did I just do? | `INFORMATION_SCHEMA.QUERY_HISTORY_BY_USER`, no lag |
| What happened in GitHub and Datadog? | Their own audit logs. Snowflake records the Snowflake side only. |

## If something looks wrong

- **The account usage queries are empty.** These views lag: query history and access history aren't real time. Use query 5 meanwhile.
- **You can't read `SNOWFLAKE.ACCOUNT_USAGE`.** Expected for most roles. The facilitator runs those queries on screen.
