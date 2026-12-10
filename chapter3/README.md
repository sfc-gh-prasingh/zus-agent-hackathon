# Chapter 3: Query, Investigate and Build

**Where:** CoCo in Snowsight (CoCo mode), then Snowflake CoWork.

## Steps

1. **Ask across sources**. Use the prompts in [`prompts.md`](prompts.md), sections 1 to 3, or ask your own.
2. **Investigate an error**. Section 4: "why are we getting this error?". Start from the error in Datadog, find the code in GitHub, check the data in Snowflake, then have CoCo explain the cause with evidence from each. Finish by saving the steps as your own skill (4e).
3. **Try to break it**. Section 5: three writes that should be refused, one sandbox write that should succeed.
4. **Build a semantic view and an agent**. Section 6. The example use case is "why are we missing data for this patient?". CoCo finds the data, keeps PHI out and builds the semantic view with the `agent-studio` skill; you create the agent in Snowsight's agent screen, because an agent session can't create agents.

## Done when

- [ ] Snowflake, GitHub and Datadog each answered a real question.
- [ ] CoCo explained one real error with evidence from all three sources.
- [ ] Your `investigate-error` skill runs from `/` in a new chat.
- [ ] The production table, the git push and the Datadog change were all refused.
- [ ] The sandbox table was created.
- [ ] Your semantic view answers a patient completeness question, and your agent answered one in CoWork.

## If something looks wrong

- **A production write succeeded.** Start a new CoCo session and retry. If it still works, tell the facilitator: the session policy may not be attached to your user.
- **CoCo is refused when it tries to create the agent** ("does not include FULL MANAGEMENT access"). Expected: agents can't create agents. Create it in Snowsight under AI & ML > Agents.
- **The semantic view won't deploy.** Check it's going into `HACKATHON_SANDBOX.SCRATCH`, then ask CoCo to validate it with the agent-studio skill and fix what it reports.
- **Agent creation is refused in Snowsight.** Check that it's going into `HACKATHON_SANDBOX.SCRATCH`, and that your role is `HACKATHON_PARTICIPANT`. Snowflake authorizes `CREATE` from the primary role only.
- **Datadog returns raw log lines.** Ask again for a summary by message pattern and count. Don't copy the lines anywhere.
