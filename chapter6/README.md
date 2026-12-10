# Chapter 6: Code Review Before GitHub

**Goal:** use CoCo to build a gate that controls what reaches GitHub, whoever pushes it.

Chapters 1 and 2 stop the agent from pushing. Engineers still push code CoCo wrote, using their own Git credentials. Real values can slip into that code: a hard coded MRN in a `WHERE` clause, sample rows in a comment, a notebook saved with results, a test file built from real records.

## Where the controls live

The gate belongs on GitHub, because every route to the repo goes through a pull request.

| Control | Lives in | Status |
|---|---|---|
| Ruleset on `main`: pull request, approval, code owner review, required checks | GitHub | Enforced |
| PHI scan on the lines each pull request adds | GitHub Actions | Enforced |
| Privacy reviewer approval, only when the scan finds something | GitHub | Enforced (Environment with required reviewers, Enterprise Cloud) |
| Agent can't push | Snowflake | Enforced (Preview), Chapters 1 and 2 |
| Sensitive Data Guardrail: stops CoCo before it writes PHI into a file or command | Snowflake | **Private Preview**, not enabled on your account ([docs](https://docs.snowflake.com/en/LIMITEDACCESS/cortex-ai-guardrails-intent-driven-sensitive-data)) |
| Local commit hooks | Engineer's machine | Early warning only |

## Build it

Follow [`prompts.md`](prompts.md). CoCo:

1. Finds your identifier formats from value shapes, never the values.
2. Writes a scanner and proves it on made up values.
3. Checks the patterns against real data as match rates only.
4. Writes the GitHub workflow, CODEOWNERS, the Environment and ruleset settings, and optional push time controls.
5. Hands you the files. You open the pull request.

## What to know

- **GitHub Enterprise Cloud:** the approval is an Environment, `phi-review`, with the privacy reviewers team as required reviewers. Turn on Prevent self-review and don't let admins bypass it.
- **Merge time versus push time:** the pull request gate keeps PHI out of `main`, but the branch is already on GitHub when it runs. To stop it at push time, add a push ruleset that blocks data files and notebooks, and, if you have GitHub Secret Protection, custom patterns with push protection for your ID shapes.
- **Next step:** an organization ruleset can require this workflow from a central, locked repo across every repo in the organization.
- **Skipped means passing:** GitHub counts a skipped job as passing, which is what makes the approval step apply only when the scan finds something.
- **Protect the gate:** a pull request runs the workflow from its own branch, so keep the scanner and patterns under `.github/phi_gate/` and give `.github/` a security code owner.
- **Tested:** this design was dry run on real GitHub Actions. A pull request with made up identifiers was blocked with findings reported by location only, and a clean pull request passed.
