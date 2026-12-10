"""Generate synthetic C-CDA documents for Chapter 5.

Every name, identifier, date and organization here is made up. Run it again to rebuild the set:
    python3 generate.py
Writes the documents to ./documents and the answer key to ./ANSWER_KEY.md.
"""
import base64
import os
from xml.sax.saxutils import escape

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "documents")

SOURCES = {
    "A": ("Synthetic Health System A", "2.16.840.1.113883.19.5.1"),
    "B": ("Synthetic Clinic B", "2.16.840.1.113883.19.5.2"),
    "C": ("Synthetic HIE C", "2.16.840.1.113883.19.5.3"),
}

PATIENTS = {
    "SYN-0001": ("Alex", "Testpatient", "19800101", "F"),
    "SYN-0002": ("Blake", "Testpatient", "19751215", "M"),
    "SYN-0003": ("Casey", "Testpatient", "19900620", "F"),
    "SYN-0004": ("Drew", "Testpatient", "19651103", "M"),
    "SYN-0005": ("Emery", "Testpatient", "20000229", "F"),
    "SYN-0006": ("Finley", "Testpatient", "19881010", "M"),
    "SYN-0007": ("Gray", "Testpatient", "19550505", "F"),
    "SYN-0008": ("Harper", "Testpatient", "19720707", "M"),
}

# Section definitions: key -> (templateId, LOINC, title)
SECTIONS = {
    "meds": ("2.16.840.1.113883.10.20.22.2.1.1", "10160-0", "Medications"),
    "problems": ("2.16.840.1.113883.10.20.22.2.5.1", "11450-4", "Problems"),
    "allergies": ("2.16.840.1.113883.10.20.22.2.6.1", "48765-2", "Allergies and Intolerances"),
    "results": ("2.16.840.1.113883.10.20.22.2.3.1", "30954-2", "Results"),
    "vitals": ("2.16.840.1.113883.10.20.22.2.4.1", "8716-3", "Vital Signs"),
    "immunizations": ("2.16.840.1.113883.10.20.22.2.2.1", "11369-6", "Immunizations"),
}

MEDS = [("197361", "Synthetic amlodipine 5 MG Oral Tablet"),
        ("860975", "Synthetic metformin 500 MG Oral Tablet"),
        ("314076", "Synthetic lisinopril 10 MG Oral Tablet"),
        ("617314", "Synthetic atorvastatin 20 MG Oral Tablet")]
PROBLEMS = [("38341003", "Hypertensive disorder"), ("44054006", "Diabetes mellitus type 2"),
            ("55822004", "Hyperlipidemia")]
ALLERGIES = [("7980", "Penicillin G"), ("2670", "Codeine")]
RESULTS = [("4548-4", "Hemoglobin A1c", "6.8", "%"), ("2093-3", "Cholesterol total", "182", "mg/dL"),
           ("2345-7", "Glucose", "104", "mg/dL")]
VITALS = [("8480-6", "Systolic blood pressure", "128", "mm[Hg]"), ("8462-4", "Diastolic blood pressure", "82", "mm[Hg]")]
IMMS = [("140", "Influenza vaccine, seasonal"), ("208", "COVID-19 vaccine")]


def med_entry(code, name):
    return f"""<entry typeCode="DRIV"><substanceAdministration classCode="SBADM" moodCode="EVN">
          <templateId root="2.16.840.1.113883.10.20.22.4.16" extension="2014-06-09"/>
          <statusCode code="active"/>
          <consumable><manufacturedProduct classCode="MANU"><manufacturedMaterial>
            <code code="{code}" codeSystem="2.16.840.1.113883.6.88" codeSystemName="RxNorm" displayName="{escape(name)}"/>
          </manufacturedMaterial></manufacturedProduct></consumable>
        </substanceAdministration></entry>"""


def obs_entry(code, name, system="2.16.840.1.113883.6.96", value=None, unit=None):
    val = f'<value xsi:type="PQ" value="{value}" unit="{escape(unit)}"/>' if value else \
          f'<value xsi:type="CD" code="{code}" codeSystem="{system}" displayName="{escape(name)}"/>'
    return f"""<entry><observation classCode="OBS" moodCode="EVN">
          <code code="{code}" codeSystem="{system}" displayName="{escape(name)}"/>
          <statusCode code="completed"/>{val}
        </observation></entry>"""


def section(key, mode="coded", items=None):
    """mode: coded (narrative + entries), narrative_only (text, no entries), no_info (nullFlavor), empty."""
    tid, loinc, title = SECTIONS[key]
    items = items or []
    null = ' nullFlavor="NI"' if mode == "no_info" else ""
    if mode == "no_info":
        text, entries = "No information", ""
    elif mode == "empty":
        text, entries = "", ""
    else:
        text = "<list>" + "".join(f"<item>{escape(i[1])}</item>" for i in items) + "</list>"
        if mode == "narrative_only":
            entries = ""
        elif key == "meds":
            entries = "".join(med_entry(c, n) for c, n in items)
        elif key in ("results", "vitals"):
            entries = "".join(obs_entry(c, n, "2.16.840.1.113883.6.1", v, u) for c, n, v, u in items)
        else:
            entries = "".join(obs_entry(i[0], i[1]) for i in items)
    return f"""    <component>
      <section{null}>
        <templateId root="{tid}" extension="2015-08-01"/>
        <code code="{loinc}" codeSystem="2.16.840.1.113883.6.1" codeSystemName="LOINC" displayName="{title}"/>
        <title>{title}</title>
        <text>{text}</text>
        {entries}
      </section>
    </component>"""


def header(doc_id, pid, src, eff, title="Continuity of Care Document", code="34133-9"):
    given, family, birth, sex = PATIENTS[pid]
    org, oid = SOURCES[src]
    return f"""<?xml version="1.0" encoding="UTF-8"?>
<!-- SYNTHETIC TEST DATA. Not a real patient. Generated for a Snowflake hackathon. -->
<ClinicalDocument xmlns="urn:hl7-org:v3" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
  <realmCode code="US"/>
  <typeId root="2.16.840.1.113883.1.3" extension="POCD_HD000040"/>
  <templateId root="2.16.840.1.113883.10.20.22.1.1" extension="2015-08-01"/>
  <templateId root="2.16.840.1.113883.10.20.22.1.2" extension="2015-08-01"/>
  <id root="{oid}" extension="{doc_id}"/>
  <code code="{code}" codeSystem="2.16.840.1.113883.6.1" codeSystemName="LOINC" displayName="{title}"/>
  <title>{title}</title>
  <effectiveTime value="{eff}"/>
  <confidentialityCode code="N" codeSystem="2.16.840.1.113883.5.25"/>
  <recordTarget><patientRole>
    <id root="2.16.840.1.113883.19.5.99999" extension="{pid}"/>
    <patient>
      <name><given>{given}</given><family>{family}</family></name>
      <administrativeGenderCode code="{sex}" codeSystem="2.16.840.1.113883.5.1"/>
      <birthTime value="{birth}"/>
    </patient>
  </patientRole></recordTarget>
  <author><time value="{eff}"/><assignedAuthor><id root="{oid}"/>
    <representedOrganization><id root="{oid}"/><name>{org}</name></representedOrganization>
  </assignedAuthor></author>
  <custodian><assignedCustodian><representedCustodianOrganization><id root="{oid}"/><name>{org}</name></representedCustodianOrganization></assignedCustodian></custodian>
"""


def structured(doc_id, pid, src, eff, secs):
    body = "\n".join(secs)
    return header(doc_id, pid, src, eff) + f"""  <component>
    <structuredBody>
{body}
    </structuredBody>
  </component>
</ClinicalDocument>
"""


def unstructured(doc_id, pid, src, eff, note):
    b64 = base64.b64encode(note.encode()).decode()
    return header(doc_id, pid, src, eff, "Discharge Summary", "18842-5") + f"""  <component>
    <nonXMLBody>
      <text mediaType="text/plain" representation="B64">{b64}</text>
    </nonXMLBody>
  </component>
</ClinicalDocument>
"""


ALL = lambda: [section("meds", "coded", MEDS[:2]), section("problems", "coded", PROBLEMS[:2]),
               section("allergies", "coded", ALLERGIES[:1]), section("results", "coded", RESULTS[:2]),
               section("vitals", "coded", VITALS)]

# (file, builder) ; scenarios are listed in the answer key below
DOCS = [
    ("A_SYN-0001_20261101.xml", lambda: structured("A-1001", "SYN-0001", "A", "20261101", ALL())),
    ("C_SYN-0001_20261115.xml", lambda: structured("C-3001", "SYN-0001", "C", "20261115", ALL() + [section("immunizations", "coded", IMMS)])),
    ("A_SYN-0002_20261103.xml", lambda: structured("A-1002", "SYN-0002", "A", "20261103", ALL())),
    ("B_SYN-0002_20261120.xml", lambda: structured("B-2001", "SYN-0002", "B", "20261120",
        [section("meds", "coded", MEDS[1:3]), section("problems", "coded", PROBLEMS), section("allergies", "coded", ALLERGIES)])),
    # SYN-0003: no medications section in any document
    ("A_SYN-0003_20261105.xml", lambda: structured("A-1003", "SYN-0003", "A", "20261105",
        [section("problems", "coded", PROBLEMS[:1]), section("allergies", "coded", ALLERGIES[1:]), section("results", "coded", RESULTS)])),
    ("B_SYN-0003_20261122.xml", lambda: structured("B-2002", "SYN-0003", "B", "20261122",
        [section("problems", "coded", PROBLEMS[:1]), section("allergies", "coded", ALLERGIES[1:])])),
    ("C_SYN-0003_20261201.xml", lambda: structured("C-3002", "SYN-0003", "C", "20261201",
        [section("problems", "coded", PROBLEMS[:1]), section("vitals", "coded", VITALS)])),
    # SYN-0004: medications listed in the narrative only, no coded entries
    ("B_SYN-0004_20261110.xml", lambda: structured("B-2003", "SYN-0004", "B", "20261110",
        [section("meds", "narrative_only", MEDS[2:4]), section("problems", "coded", PROBLEMS[2:]), section("allergies", "coded", ALLERGIES[:1])])),
    ("A_SYN-0004_20261202.xml", lambda: structured("A-1004", "SYN-0004", "A", "20261202", ALL())),
    # SYN-0005: medications section present but flagged "No information"
    ("A_SYN-0005_20261108.xml", lambda: structured("A-1005", "SYN-0005", "A", "20261108",
        [section("meds", "no_info"), section("problems", "coded", PROBLEMS[:1]), section("results", "coded", RESULTS[2:])])),
    ("C_SYN-0005_20261125.xml", lambda: structured("C-3003", "SYN-0005", "C", "20261125",
        [section("meds", "no_info"), section("problems", "coded", PROBLEMS[:1]), section("vitals", "coded", VITALS)])),
    # SYN-0006: discharge summary as an unstructured (base64) body, the "binary content" case
    ("A_SYN-0006_20261112.xml", lambda: structured("A-1006", "SYN-0006", "A", "20261112", ALL())),
    ("C_SYN-0006_20261128_discharge.xml", lambda: unstructured("C-3004", "SYN-0006", "C", "20261128",
        "SYNTHETIC DISCHARGE SUMMARY. Patient SYN-0006 was admitted on 2026-11-24 and discharged on 2026-11-28. "
        "Discharge medications: synthetic lisinopril 10 mg daily; synthetic atorvastatin 20 mg nightly. "
        "Follow up with primary care in 2 weeks.")),
    # SYN-0007: only one, older document, from one source
    ("B_SYN-0007_20260915.xml", lambda: structured("B-2004", "SYN-0007", "B", "20260915",
        [section("meds", "coded", MEDS[:1]), section("problems", "coded", PROBLEMS[:1])])),
    # SYN-0008: empty results section (present, no text, no entries)
    ("A_SYN-0008_20261118.xml", lambda: structured("A-1007", "SYN-0008", "A", "20261118",
        [section("meds", "coded", MEDS[:2]), section("problems", "coded", PROBLEMS[:2]), section("results", "empty")])),
    ("C_SYN-0008_20261203.xml", lambda: structured("C-3005", "SYN-0008", "C", "20261203", ALL())),
]

NOTE_TXT = ("SYNTHETIC CLINIC NOTE. Patient SYN-0003, seen 2026-11-22 at Synthetic Clinic B. "
            "Patient reports taking synthetic metformin 500 mg twice daily, prescribed elsewhere. "
            "Not on the medication list in our record. Plan: reconcile medications at next visit.\n")

ANSWER_KEY = """# Answer key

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
"""

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(os.path.join(OUT, "notes"), exist_ok=True)
    for name, build in DOCS:
        with open(os.path.join(OUT, name), "w") as f:
            f.write(build())
    with open(os.path.join(OUT, "notes", "B_SYN-0003_20261122_note.txt"), "w") as f:
        f.write(NOTE_TXT)
    with open(os.path.join(HERE, "ANSWER_KEY.md"), "w") as f:
        f.write(ANSWER_KEY)
    print(f"Wrote {len(DOCS)} CDA documents and 1 note to {OUT}")
