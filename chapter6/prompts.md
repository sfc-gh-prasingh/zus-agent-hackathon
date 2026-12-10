# Chapter 6 prompts: build the PHI gate with CoCo

Run these in CoCo mode in Snowsight, with `HACKATHON_PARTICIPANT` as your role. CoCo builds everything in a `phi_gate` folder in your workspace. Nothing is pushed: you review the files and open the pull request yourself.

CoCo never needs a real identifier. It learns your ID formats from the **shape** of the values (every digit becomes `9`, every letter becomes `A`, so `MRN00A12345` becomes `AAA99A99999`) and checks accuracy as match rates only.

Replace `<DATABASE>` before you start. This assumes GitHub Enterprise Cloud, so the approval uses an Environment with required reviewers.

## 1. Find the identifier formats

```
In <DATABASE>, find columns that likely hold patient or member identifiers: names containing MRN, MEMBER_ID, PATIENT_ID, UPID, SUBSCRIBER or PERSON_ID. Don't return any values from those columns. For each column, run a query that replaces every digit with 9 and every letter with A (REGEXP_REPLACE twice), then show the top 5 shapes with their length, row count and percent of rows. Show me only column names, shapes, lengths, counts and percents.
```

## 2. Write the scanner and prove it works

```
In a phi_gate folder in my workspace, write a Python script phi_scan.py and a patterns file phi_patterns.json.

The script scans only the lines a git diff adds (compare a base ref to HEAD, or staged changes with --staged). For each added line it checks every pattern and prints file, line number and pattern name. It must never print the matched value, so CI logs never hold PHI. It also flags data files (csv, parquet, xlsx and similar) and Jupyter notebooks saved with outputs. Exit 0 with no findings, 1 with findings, 2 on errors. Add a --count-only option that prints only the number of findings and always exits 0 unless there's an error, for use in CI.

Put one named pattern per identifier shape from the last step in phi_patterns.json, plus SSN, date of birth and phone number. Prefer patterns that need a label next to the value or an exact shape, so ordinary numbers don't match.

Then prove it: in a scratch git repo in the sandbox, add a file with made up values that fit each shape (never copy a real value) and run the script. Every pattern should report a finding, and none of the made up values should appear in the output. Also add a file with only aggregate SQL and confirm zero findings.
```

## 3. Check the patterns against real data (match rates only)

```
For each identifier pattern, check it in Snowflake without returning any values. On its column, run COUNT_IF(REGEXP_LIKE(column, '<pattern>')) / COUNT(*) for coverage. Run the same check, wrapped as '.*<pattern>.*', on 3 or 4 free text columns that shouldn't hold identifiers, to estimate false positives. Translate the Python regex for Snowflake (drop \b and lookarounds; REGEXP_LIKE matches the whole value). Show pattern, coverage percent and false positive percent. Tighten anything under 99 percent coverage or over 1 percent false positives, and rerun step 2's test.
```

## 4. Write the GitHub side

```
We're on GitHub Enterprise Cloud. In the phi_gate folder, write:

1. A GitHub Actions workflow that runs on every pull request with two jobs. "phi-scan" runs .github/phi_gate/phi_scan.py against the pull request's base commit, prints only the findings (file, line, pattern name), and sets the findings count as a job output. It succeeds whether or not it finds anything and fails only on a scanner error. "phi-approval" needs phi-scan, runs only when the count is above zero, and uses an Environment named phi-review, so the merge waits until someone on our privacy reviewers team approves. A clean pull request skips phi-approval, which GitHub counts as passing.
2. A CODEOWNERS file that requires security review for anything under .github/, including .github/phi_gate/ where the scanner and patterns live, so a pull request can't switch the scan off. Add privacy review for fixtures and notebooks.
3. A short SETUP.md covering: where each file goes (workflow in .github/workflows/, scanner and patterns in .github/phi_gate/); the phi-review Environment (privacy reviewers team as required reviewers, Prevent self-review on, admins can't bypass, deployment branches unrestricted so pull request runs can use it); the ruleset for main (pull request required, approvals, code owner review, phi-scan and phi-approval as required checks, no force push); and two optional push time controls: a push ruleset that blocks data files and notebooks (*.csv, *.parquet, *.xlsx, *.ipynb), and secret scanning custom patterns with push protection for our ID shapes if we have GitHub Secret Protection.
```

## 5. Review and hand off

```
List every file in phi_gate with a one line description, and show the final phi_patterns.json. Don't commit or push anything.
```

Copy the files into a branch of the target repo (the workflow into `.github/workflows/`, the scanner and patterns into `.github/phi_gate/`) and open a pull request. The new check runs on that pull request, and the `.github/` code owner means security reviews the gate before it goes live. Then open one pull request with the made up values from step 2 to watch it block, and one clean one to watch it pass.

## Notes

- Shapes, lengths, counts and match rates aren't PHI. If CoCo starts selecting raw identifier values, stop it and repeat "shapes only".
- CoCo can't push (Chapter 1), so a person always opens the pull request.
- The pull request gate keeps PHI out of `main`; by the time it runs, the branch is already on GitHub. The push ruleset and Secret Protection options in SETUP.md stop it at push time.
- After the hackathon, an organization ruleset can require this workflow from a central, locked repo across every repo in the organization, so no single repo's pull request can change the scanner.
