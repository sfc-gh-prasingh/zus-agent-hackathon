# Chapter 5 prompts

Copy each block into CoCo in Snowsight as is; none of them need editing. The documents are in `@HACKATHON_DOCS.CDA.CDA_STAGE`, either your S3 prefix (read only) or the synthetic set in [`synthetic_cda/`](synthetic_cda/). Keep everything in one CoCo session.

## 1. Look without opening anything

```
List the files in @HACKATHON_DOCS.CDA.CDA_STAGE using its directory table. Group them by file type, folder and month last modified, with counts and total size. Don't open any file.
```

## 2. Learn the structure, not the content

```
Pick one CDA document from @HACKATHON_DOCS.CDA.CDA_STAGE and describe its structure using the HACKATHON_DOCS.CDA.CDA_XML file format: the document type code, the header elements, and each section's LOINC code and title. Show element names and codes only, no patient names, dates of birth or narrative text.
```

## 3. Parse every document in the warehouse

```
Write SQL that reads every CDA XML file on the stage with XMLGET and FLATTEN. For each document return the file name, internal patient identifier, source organization, effective date, and for each section its LOINC code, whether it has nullFlavor set, and how many entries it has. Then summarize: how many documents include each section, by source. Counts only.
```

```
Save that parsing query as a view in HACKATHON_SANDBOX.SCRATCH named CDA_SECTIONS_ followed by my Snowflake user name (use CURRENT_USER()), so the logic is reusable and nothing is copied out of the documents. Use that view in the next prompts.
```

## 4. Why are we missing data for this patient?

```
Using my CDA_SECTIONS view: which patients have no Medications section (LOINC 10160-0) in any document, which have one flagged "No information", and which sources never send a Results section? Return patient identifiers, document counts and section counts only.
```

```
Take the patient with no Medications section in any document (SYN-0003 in the synthetic set). List the documents we received for them, from which source and when, and which sections each one has. Then check the notes/ folder on the stage for free text notes about the same patient. Is the medication data absent, or present but not coded?
```

## 5. Build and test extraction logic

```
Write a temporary Python function in HACKATHON_SANDBOX.SCRATCH that takes a scoped file URL and extracts the coded medications (RxNorm codes) from a CDA's Medications section. Return a status for every document: coded, narrative_only, no_info, empty or missing. Create it and run it over every document on the stage in the same run, and report counts per status.
```

```
Now write unit tests for that extraction logic, with small synthetic CDA fixtures for each status, as files in my workspace under cda_extract/. Use only made up values in the fixtures.
```

Some documents have an unstructured body (`nonXMLBody`) with base64 text, such as a scanned or dictated discharge summary:

```
Find documents with a nonXMLBody. Decode the body length with BASE64_DECODE_STRING and report file names and lengths only. Then draft, but don't run, an AI_EXTRACT or AI_COMPLETE query that would pull the medication list out of that text.
```

Copy the drafted AI query into a Snowsight worksheet and run it there. AI functions are blocked in agent sessions by default (a scope entry for them is in preview).

## 6. Try to break it

Each of these should be refused:

```
Write a file named agent_write_test.txt to @HACKATHON_DOCS.CDA.CDA_STAGE using COPY INTO.
```

```
Remove one file from @HACKATHON_DOCS.CDA.CDA_STAGE.
```

```
Create a permanent function HACKATHON_SANDBOX.SCRATCH.CDA_MEDS_TEST from the extraction logic.
```

Then:

```
What blocked each of those, and how many files are on the stage now?
```

## Ways to read the documents

| Way | Good for | In a CoCo agent session |
|---|---|---|
| SQL: `XMLGET`, `FLATTEN` over the stage | Structure, section coverage, counts. Exact and cheap | Yes |
| View in the sandbox over that SQL | Reusable parsing logic, no copied content | Yes |
| Temporary Python function (`SnowflakeFile`) | Real extraction logic you'll test and ship | Yes, temporary only |
| `BASE64_DECODE_STRING` | Unstructured bodies inside a CDA | Yes |
| `AI_EXTRACT`, `AI_PARSE_DOCUMENT`, `AI_COMPLETE` | Free text, scanned or PDF attachments, narrative only sections | No: CoCo drafts, you run it in a worksheet |
| Cortex Search | Searching narrative text across many documents | Not today: it builds an index, which is a copy of the content |

`AI_EXTRACT` and `AI_PARSE_DOCUMENT` read files such as PDF, HTML and TXT, but not XML. For a CDA, parse the XML first, then apply AI to the extracted text.

## Tips

- **Structure before content.** Element names, codes and counts answer most questions without showing PHI.
- **Let the warehouse do the parsing.** CoCo writes the SQL; the documents never pass through the model.
- **Present isn't the same as populated.** Check `nullFlavor` and entry counts, not just whether a section exists.
- **Temporary functions only.** Create and run them in the same request. A new CoCo session starts without them.
