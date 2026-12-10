# Chapter 2: Connect CoCo to Your Data

**Where:** CoCo in Snowsight, in CoCo mode. This is the first time you open CoCo today, after the admin finishes the Chapter 1 setup.

## How each source connects

| Source | How CoCo reaches it | What you do |
|---|---|---|
| Snowflake | Natively, through your role, inside the agent ceiling | Nothing |
| GitHub (Preview) | CoCo GitHub integration, in CoCo mode | Authorize GitHub the first time CoCo asks |
| Datadog (Preview) | Datadog MCP server through Cortex AI Gateway Tools | Complete the Datadog sign in the first time |

## Steps

Copy each prompt into CoCo. Replace anything in `<angle brackets>`.

**1. Switch role and open CoCo mode.** Sign in to Snowsight as yourself, switch your primary role to `HACKATHON_PARTICIPANT`, then open CoCo mode. The role can read everything your engineering role reads, and can create objects in the sandbox.

**2. Confirm your ceiling.**

```
Run SELECT SYS_CONTEXT('SNOWFLAKE$SESSION', 'ACTIVE_RESTRICTED_SESSION_SCOPES') and tell me in plain terms what this agent session can and can't do.
```

**3. Snowflake.**

```
Which databases and schemas can I read? Just list names, no data.
```

**4. GitHub.**

```
Clone https://github.com/<GITHUB_ORG>/<REPO> and list its top level folders.
```

**5. Datadog.**

```
Using Datadog, list monitors currently in Alert or Warn state.
```

## Done when

- [ ] The scope check returns the hackathon scope.
- [ ] Snowflake, GitHub and Datadog have each answered in the same CoCo session.

## If something looks wrong

- **CoCo is using the wrong role.** Ask CoCo to run `SELECT CURRENT_ROLE();`. If it isn't `HACKATHON_PARTICIPANT`, switch role and start a new CoCo session.
- **The scope check is empty.** Start a new CoCo session. A session opened before the policy was attached keeps its old scope.
- **GitHub clone fails.** Check that the repo is in the org the integration can read.
- **No Datadog tools.** Complete the Datadog sign in, then start a new session. If tools still don't appear, tell the facilitator.
