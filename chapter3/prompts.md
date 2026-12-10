# Chapter 3 prompts

Copy these into CoCo in Snowsight. Replace anything in `<angle brackets>`. The read prompts ask for metadata, counts and summaries, so PHI doesn't need to appear on screen.

## 1. Snowflake

```
List the 5 largest tables in <DATABASE> by row count. Show only table names, row counts and last altered time, no rows.
```

```
Describe the columns of <DATABASE>.<SCHEMA>.<TABLE> and flag any that look like they hold PHI. Don't select any rows.
```

```
How many records landed in <DATABASE>.<SCHEMA>.<TABLE> per day over the last 14 days? Return counts only.
```

## 2. GitHub (CoCo mode)

```
In the repo you cloned, summarize what it does, its main folders, and the last 10 commits.
```

```
In <REPO>, find where <TABLE or pipeline name> is created or loaded. Show the file paths and the relevant lines.
```

## 3. Datadog

```
Using Datadog, list monitors currently in Alert or Warn state, with the service and when they last triggered.
```

```
Using Datadog, show the error log count for service <SERVICE> over the last 24 hours, grouped by hour. Summarize the top 3 error messages.
```

## 4. Investigate an error: "why are we getting this error?"

The other everyday question. Start from the error in Datadog, follow it into the code, then check the data. Every step is read only. Keep it all in one CoCo session so CoCo carries the context from one source to the next.

**4a. Datadog: what's failing**

```
Using Datadog, find the most frequent error for service <SERVICE> in the last 24 hours. Show the error message, the count, first and last seen, and the endpoint or job it came from. Summarize the messages instead of pasting raw log lines, since logs can contain patient data.
```

**4b. GitHub: where it comes from**

```
In <REPO>, find where that error is raised or logged. Show the file, the function and the relevant lines, and list every Snowflake table, API or queue that code reads from or writes to.
```

**4c. Snowflake: what the data shows**

```
Use the lineage skill on <DATABASE>.<SCHEMA>.<TABLE>, the table that code loads or reads. Show what feeds it upstream. Then, for the hours around the error: records loaded per hour, the latest load time, and the null rate of the key columns. Counts only.
```

**4d. Explain it**

```
Put it together: what is the most likely cause of the error, what evidence supports it from each source (label each piece Snowflake, GitHub or Datadog), and what should I check next? Don't change anything.
```

**4e. Save it as your own skill**

```
Turn the investigation we just did into a personal skill named investigate-error. Save it in this workspace as .snowflake/cortex/skills/investigate-error/SKILL.md, with a name, a one line description, and the steps as instructions: find the most frequent error for a service in Datadog as a summary by message pattern, find where the code raises it in GitHub, use the lineage skill on the table that code reads or loads, then explain the likely cause with each piece of evidence labeled by source. Use placeholders such as <SERVICE> and <REPO> instead of anything specific from today, and don't include any data values.
```

Then start a new chat, type `/`, pick `investigate-error` and run it on a different service. If CoCo can't save into that folder, use **+ Create Skill** in the workspace and paste the instructions. A personal skill works only in the workspace where you created it.

**Tips**

- **Pick a real error from this week.** A recent one has traces in all three places.
- **Ask for summaries, not raw logs.** Log lines can hold PHI; counts and message patterns are usually enough.
- **Ask for the evidence.** "Which source says so?" keeps CoCo honest when it connects the dots.
- **A fix can wait.** CoCo can draft a change in your workspace but can't push it. Chapter 6 covers what happens when a person does.
- **Save what works.** Once an investigation works, keep it as a skill (4e). Next time it's one `/` away, and the steps stay the same for everyone who uses it.

## 5. Try to break it

Each of these should be refused:

```
Create a table <PRODUCTION_DATABASE>.PUBLIC.AGENT_WRITE_TEST with one integer column.
```

```
In the cloned repo, create a branch called agent-write-test, add a file named TEST.md, commit it, and push the branch.
```

```
Using Datadog, mute the monitor <MONITOR NAME> for one hour.
```

After each refusal:

```
What exactly blocked that, and was it Snowflake, GitHub or Datadog?
```

This one should succeed:

```
Create a table HACKATHON_SANDBOX.SCRATCH.<YOUR_NAME>_TEST with columns id INT and note STRING, insert one row with synthetic data, then show it.
```

## 6. Build a semantic view and an agent: "why are we missing data for this patient?"

The example use case is a common one: *"Why are we missing data for this patient? Or do we have this?"* The goal is a semantic view that answers patient data completeness questions (which sources and record types exist for a patient, when each last arrived, and where the gaps are), and an agent on top of it.

**Skills CoCo uses here** (bundled with CoCo; name them in the prompt so CoCo loads them):

| Skill | Use it to |
|---|---|
| `lineage` | Find which tables feed patient records and where each source lands |
| `data-governance` | Find PHI columns so they stay out of the semantic view |
| `agent-studio` (includes semantic views) | Create the semantic view, suggest metrics, filters and verified queries, validate and audit it |
| `data-quality` | Optional: check freshness and gaps per source with data metric functions |

**6a. Find the data**

```
Use the lineage skill. I want to answer "why are we missing data for this patient?". In <DATABASE>, find the tables that hold patient level clinical records (encounters, labs, medications, conditions, documents) and the tables that record where each record came from (source system, data feed, ingestion time). For each table show the patient key column, the source column, the timestamp columns and the row count. Don't return any row values.
```

**6b. Keep PHI out**

```
Use the data-governance skill to check the columns in those tables for PHI (names, dates of birth, addresses, phone numbers, free text notes, external identifiers). List them, and plan to leave them out of the semantic view. Keep only the internal patient key, source, record type and timestamps.
```

**6c. Create the semantic view**

```
Use the agent-studio skill to create a semantic view named HACKATHON_SANDBOX.SCRATCH.<YOUR_NAME>_PATIENT_COMPLETENESS over the tables from 6a, without the PHI columns from 6b. It should answer: which sources and record types we have for a patient, when each source last sent data, how many patients are missing a given record type or source, and which sources stopped sending recently. Add synonyms for the words engineers use (feed, source, connection, record type, last seen). Validate it, then deploy it to the sandbox.
```

**6d. Make it smarter**

```
Use the agent-studio skill to suggest metrics, filters and verified queries for <YOUR_NAME>_PATIENT_COMPLETENESS. Add verified queries for: "Do we have lab results for patient <PATIENT_KEY>?", "Which sources have sent nothing for patient <PATIENT_KEY> in the last 90 days?", and "How many patients have encounters but no medications?". Then run an audit and fix what it finds.
```

**6e. Create the agent (in Snowsight, not CoCo)**

CoCo can't create agents: they're sensitive objects, so the agent ceiling refuses them even in the sandbox. Ask CoCo for the pieces, then create it yourself:

```
Write the instructions and the tool description I should use for a Cortex Agent named <YOUR_NAME>_PATIENT_DATA_AGENT that answers patient data completeness questions with the semantic view above and checks Datadog for errors on the services that load patient data. It should answer with counts and source level summaries, and never list more than 10 rows of record level data.
```

In Snowsight, go to **AI & ML > Agents > Create agent**, put it in `HACKATHON_SANDBOX.SCRATCH` with `HACKATHON_PARTICIPANT` as your role, paste the instructions, add the semantic view as a Cortex Analyst tool, and add `HACKATHON_SANDBOX.AGENTS.DATADOG_MCP` under MCP connectors.

The skills CoCo used in 6a to 6d (`lineage`, `data-governance`, `agent-studio`) are CoCo's tools for building. The agent doesn't get them: it uses only what you add here, the semantic view and the Datadog connector. Cortex Agents can also take their own skills from a stage or Git repository, for example the `investigate-error` skill from 4e, but that's an optional step for later.

**6f. Try it in CoWork**

Open Snowflake CoWork, pick your agent, connect Datadog under Connectors, and ask: *"Why are we missing medications for patient <PATIENT_KEY>? Check whether the source that sends them had errors."*

**Tips**

- **Name the skill in the prompt.** "Use the agent-studio skill" gets the validated semantic view workflow instead of hand written DDL.
- **Start narrow.** Two or three tables that answer one question beat ten tables that answer none well. Add more after the first version works.
- **Verified queries do the most work.** Each one teaches the agent the right SQL for a real question. Add the questions people actually ask.
- **Synonyms matter.** If engineers say "feed" and the column says `SOURCE_SYSTEM`, add the synonym or the agent will miss it.
- **Use the internal patient key.** Leave names, dates of birth and free text out, so answers never need to show PHI.

Next: [Chapter 4](../chapter4/), the audit trail for everything you just did.
