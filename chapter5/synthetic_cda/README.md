# Synthetic CDA documents

16 synthetic C-CDA documents and 1 free text note for Chapter 5. Every patient, organization and identifier is made up, so these files can live in git and on laptops.

- `documents/`: the files to upload (see [`setup/06b_synthetic_cda_fallback.sql`](../../setup/06b_synthetic_cda_fallback.sql)).
- `generate.py`: rebuilds the set (`python3 generate.py`). Edit it to plant other scenarios.
- `ANSWER_KEY.md`: the planted scenarios and the results to expect.

The set covers 8 patients from 3 sources, with missing sections, sections flagged "No information", narrative only sections, an empty section, a stale patient, and a discharge summary with an unstructured (base64) body.
