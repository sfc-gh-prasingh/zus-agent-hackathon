# Answer key

Synthetic test data. Every patient, organization and identifier is made up.

| Patient | Planted scenario | What a good answer finds |
|---|---|---|
| SYN-0001 | Complete records from two sources | Nothing missing |
| SYN-0002 | Complete; Clinic B never sends results or vitals | The B document has no Results or Vital Signs section |
| SYN-0003 | **No medications section in any of 3 documents** | Missing meds. A free text clinic note (`notes/B_SYN-0003_20261122_note.txt`) mentions metformin, so the data exists, just not coded |
| SYN-0004 | Clinic B lists medications in the narrative only, no coded entries | Section present, 0 entries; a parser that counts entries flags it (the later A document codes them) |
| SYN-0005 | Medications section present, flagged `nullFlavor="NI"` (no information) in both documents | Section exists but carries no data |
| SYN-0006 | One structured CCD plus a discharge summary with an unstructured, base64 encoded body | The binary case: decode the body to read it |
| SYN-0007 | Only one document, from September, one source | Stale: nothing since 2026-09-15 |
| SYN-0008 | Results section present but empty in the A document | Present, no text, no entries |

By source:
- **Synthetic Clinic B** never sends Results or Vital Signs.
- **Synthetic HIE C** is the only source that sends Immunizations (once).

Counts: 16 XML documents, 1 text note, 8 patients, 3 sources.

Expected medication status per XML document (prompt 5): coded 9, narrative_only 1, no_info 2, empty 0, missing 4.
The 4 missing are SYN-0003 (3 documents) and the SYN-0006 discharge summary, whose base64 text lists lisinopril and atorvastatin.
