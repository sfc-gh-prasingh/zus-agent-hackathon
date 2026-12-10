# Governed Agent Hackathon

Starter assets for a Snowflake governed agent hackathon: read only, audited agent access to Snowflake, GitHub and Datadog.

## Ground rules

- **Read everything, change nothing.** Agents can read production sources. Writes are allowed only in `HACKATHON_SANDBOX` and your personal workspace.
- **Every agent request traces to a person.** Each person signs in as themselves.
- **No PHI on laptops.** Work in CoCo in Snowsight. Don't download results or paste them into local files. Use synthetic data for any code you commit.

## Chapters

| Folder | Chapter |
|---|---|
| [`deck/`](deck/) | The session slides (open the HTML file in a browser) |
| [`setup/`](setup/) | Admin scripts, run live in Chapter 1 (plus a short list to do beforehand) |
| [`chapter1/`](chapter1/) | Access Controls: the admin runs the setup live, before anything connects |
| [`chapter2/`](chapter2/) | Connect CoCo to Your Data: Snowflake, GitHub, Datadog |
| [`chapter3/`](chapter3/) | Query, Investigate and Build: questions across sources, an error investigation, write tests, a semantic view and an agent |
| [`chapter4/`](chapter4/) | Audit Trail: which person's agent ran what, read what, and was refused |
| [`chapter5/`](chapter5/) | Read Clinical Documents: CDA documents read in place from S3 (or a synthetic set), parsed in the warehouse, extraction logic |
| [`chapter6/`](chapter6/) | Code Review Before GitHub: CoCo prompts to build a PHI scan and approval gate for pull requests |

