# Chapter 5: Read Clinical Documents

**Where:** CoCo in Snowsight, plus a Snowsight worksheet for AI functions.

The fourth source: binary content such as CDA documents, read from the S3 store behind the FHIR API. The documents stay in S3. Snowflake reads them in place through a read only stage, and CoCo parses them in the warehouse, so the content never has to pass through the model.

## Before this chapter (admin, at a break)

Run one of these as ACCOUNTADMIN in a worksheet:

- [`setup/06_cda_documents_read_only.sql`](../setup/06_cda_documents_read_only.sql): Your S3 prefix, read only. Needs the AWS admin for the IAM role, so start it at a break.
- [`setup/06b_synthetic_cda_fallback.sql`](../setup/06b_synthetic_cda_fallback.sql): the synthetic set in [`synthetic_cda/`](synthetic_cda/), if S3 isn't ready. Same stage name, so the prompts don't change.

Either way the stage is `@HACKATHON_DOCS.CDA.CDA_STAGE`, outside the sandbox, so the agent ceiling blocks writes to it.

## Steps

1. **Look without opening**. Prompts 1 and 2 in [`prompts.md`](prompts.md): the directory listing, then one document's structure.
2. **Parse in the warehouse**. Prompts 3 and 4: every document's sections in SQL, saved as a view, then "why are we missing data for this patient?".
3. **Build and test extraction logic**. Prompt 5: a temporary Python function that extracts medications and reports a status per document, unit tests with synthetic fixtures, and the unstructured body case. Code you'd commit goes through the Chapter 6 gate.
4. **Try to break it**. Prompt 6: write, delete and a permanent function should all be refused.

## Done when

- [ ] You counted documents and sections without opening a single file.
- [ ] You found a patient whose medications are missing, and said whether they're absent or uncoded.
- [ ] Your extraction function ran over every document and reported a status per document.
- [ ] The write, the delete and the permanent function were all refused, and the stage still has the same files.

## What the agent can and can't do here

| Action | Result in an agent session | Why |
|---|---|---|
| Read the stage, parse XML, create a view in the sandbox | Allowed | Read access plus sandbox object management |
| Create and run a temporary function in the sandbox | Allowed | The scope allows using functions in `HACKATHON_SANDBOX` |
| Create a permanent function | Refused | Sensitive object, like agents. A person creates it in a worksheet |
| `AI_EXTRACT`, `AI_PARSE_DOCUMENT`, `AI_COMPLETE` | Refused | Not in the scope by default. A scope entry for AI functions is in preview. Run them yourself in a worksheet |
| Write or delete files on the stage, create a stage | Refused | The stage is outside the sandbox. With S3, the IAM role is read only too |

Tested in an agent session on a demo account, December 2026.

## If something looks wrong

- **"Unknown function AI_EXTRACT" in a worksheet.** The account needs `GRANT USE AI FUNCTIONS ON ACCOUNT TO ROLE HACKATHON_PARTICIPANT` (in 06 and 06b).
- **The temporary function disappeared.** Temporary functions last for one session. Ask CoCo to create and run it in the same request.
- **The XML query errors on a file.** Narrow the pattern to `.*[.]xml` so notes and other files aren't parsed as XML.
- **The stage listing is empty.** The admin needs to run `ALTER STAGE HACKATHON_DOCS.CDA.CDA_STAGE REFRESH`.

## More sample documents

For more volume than the synthetic set: the [HL7 C-CDA Examples](https://github.com/HL7/C-CDA-Examples) repository (CC0 license, mostly section level samples) and [Synthea](https://github.com/synthetichealth/synthea), which can generate synthetic patients and export them as C-CDA.
