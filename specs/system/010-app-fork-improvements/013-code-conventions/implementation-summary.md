---
title: "Implementation Summary"
description: "Built on 2026-12-06. The conventions file, five conversion tools, four guard suites and the pilot are done. Committed as 5b973c9 with follow-up c5f9dd3, both pushed."
trigger_phrases:
  - "code conventions implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/013-code-conventions"
    last_updated_at: "2026-12-06T23:30:00Z"
    last_updated_by: "doc-repair"
    recent_action: "Committed phase 013 as 5b973c9 and the review triage fixes as c5f9dd3, both pushed"
    next_safe_action: "Nothing is left in this phase. Phase 014 is built and committed"
    packet_purpose: "Purpose: The conversion has written Swift rules, a checker that fails on any logic change, a tested naming tool, a recorded baseline and a pilot that shows the routes can do a slice and what a later upstream merge meets."
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-013-code-conventions"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 013-code-conventions |
| **Completed** | 2026-12-06. Committed as `5b973c9` with follow-up `c5f9dd3`, both pushed |
| **Level** | 2 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

The conversion now has its rules and its tools. No file of the app tree changed in this phase.

### Phase 13: code-conventions

The conversion has written Swift rules, a checker that fails on any logic change, a tested naming tool, a recorded baseline and a pilot that shows the routes can do a slice and what a later upstream update costs.

- `code-conventions.md` holds the Swift, Objective-C, shell and Python rules with 51 table rows.
- `logic_diff.py` compares two trees by tokens and prints every file whose logic differs. A fuzz over about 500 real files with one known mutation each found no missed mutation and no false alarm on nine seeds.
- `convention_check.py` counts 1,259 violations on the tree at `b3cfd6e`. 779 of them are missing headers.
- `apply_mechanical.py` adds headers, capitalizes comments and moves trailing comments. Over 791 real files a second run changes nothing and the logic comparison prints no file.
- `kebab_names.py` plans 712 renames with 0 collisions and 2 case-only renames.
- `plan_slices.py` cuts a file list into slices of at most 2,000 lines.
- Four guard suites joined the gate. It went from 771 tests in 37 suites to 906 tests in 43 suites.

### Files Changed

| File | Action | Purpose |
|------|--------|---------|
| `transcriber-app/fork/code-conventions.md` | Added | The rules every later phase follows |
| `transcriber-app/fork/conversion/` | Added | Five tools, five test files, `exclusions.txt`, `README.md` and `testdata/` |
| `transcriber-app/fork/README.md` | Changed | Two key file rows and the guard suite paragraph |
| `scripts/fork.sh` | Changed | Four suites added to `TEST_FILTERS` |
| `references/history-and-open-items.md` | Changed | One timeline line |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The orchestrator ran `/speckit:implement` in autonomous mode on 2026-12-06. Workers on the routes `go`, `vibe` and `codex` wrote each tool in a scratch git folder outside the repository. A second route read each tool and its findings went back as fix briefs. The orchestrator ran every check itself before a tool was copied into the fork layer. The pilot converted ten files in two slices in a work copy that was discarded afterwards.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Shell files get the header only | Capitalizing a trailing shell comment changes a line the shell logic rule compares byte for byte |
| A comment line that continues a sentence is not counted as lowercase | It cut the lowercase count from 1,233 to 122 and removed false reports |
| Five test files, one per tool | Each tool was built and reviewed alone. The docs named one file |
| `testdata/` sits next to the tools | Six tests read three shell samples and a file list. A test may not read outside its folder |
| The rename map was written to a scratch file | Phase 015 builds the real map from the tree it finds then |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Tool tests | `Ran 220 tests`, `OK` |
| Gate from the tree | `Test run with 906 tests in 43 suites passed`, `gate exit=0` |
| Build | `build exit=0`, the `ok` line names `fork settings, fork markers` |
| App tree untouched | `git status --short -- transcriber-app/native transcriber-app/scripts` prints 0 lines |
| Pilot | Two slices of five files, both `logic_changes=0` and `violations=0`, no retry |
| Merge spike | Mechanical layer over 190 upstream-changed files: 12 files conflict unconverted and 21 converted |
| Fan-out review | Part 07, two lineages of three iterations. Verdict FAIL on the review's coverage gate, P0 0, P1 4, P2 28. The four P1 are fixed. The gate stays failed and no further part ran |
| Review triage | 2026-12-06, each of the 28 P2 reproduced or refuted against the tools at `5b973c9`: 16 fixed, 4 duplicates, 2 already fixed, 1 false, 5 left. After the fixes: `Ran 235 tests`, `OK`. Checker totals over `transcriber-app` unchanged at `violations=1259`. Gate `Test run with 906 tests in 43 suites passed`. The table is under Known Limitations |
| Phase docs validate | See the validate task |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Committed and pushed.** The phase is commit `5b973c9` on `main`, and the review triage fixes are commit `c5f9dd3`. Both were pushed to `origin/main` on 2026-12-06. Nothing about the commit is open.
2. **`devin` ran out of its daily quota.** Its edit canary passed before that. It did no slice in the pilot.
3. **The checks cannot see meaning.** One pilot worker reworded a history comment so its meaning shifted. Both checks passed it. A later phase needs a reader for reworded comments.
4. **The full unfiltered test run cannot finish.** MLX cannot load its metallib in a test process. The filtered gate is the baseline.
5. **The violation count is lower than planned.** The plan expected above 2,000. The tree gives 1,259.
6. **The review's coverage gate failed and stays failed.** The review did not pass. Its 28 P2 findings were triaged on 2026-12-06 and no further review part ran. The fixes are a follow-up change to the tools, their tests, `code-conventions.md`, the tool README and `exclusions.txt`. They were committed as `c5f9dd3` and pushed.

| Finding | Verdict | Reason in one line |
|---------|---------|--------------------|
| R1-P2-001 | Left | A comment between spaced tokens compares equal. Between tight tokens it differs, as Swift reads it. The docs now say so |
| GO-R2-P2-006 | Fixed | `apply_mechanical.py` exits 2 before any write on a path outside `--repo`. `kebab_names.py rewrite` has no root and is left, the README says so |
| R1-P2-005 | Duplicate | Of GO-R2-P2-006 |
| R2-P2-004 | Left | Both manifests of the tree carry the tools-version line, the conventions require it and a test holds the checker to it |
| GO-R1-P2-005 | Fixed | A slash after a postfix `!` or `?` on an operand is read as division. `try!` and `as?` still stop the scan |
| GO-R1-P2-004 | Fixed | A trailing comment that starts with a directive keeps its line and the checker does not count it |
| GO-R1-P2-002 | Fixed | A span that may be a bare regex literal is one token, compared byte for byte |
| GO-R1-P2-001 | Left | The gap between two tokens is compared on purpose. The docs now say so |
| R1-P2-004 | Duplicate | Of GO-R1-P2-004 |
| R2-P2-002 | False | The tool README named the `fork/` skip at `5b973c9` |
| R2-P2-006 | Fixed | `check` counts an untracked file at a new name and `apply` refuses before the first move |
| R2-P2-005 | Fixed | `rewrite` keeps every line ending |
| GO-R2-P2-007 | Duplicate | Of R2-P2-005 for the line endings. The plain write is left: the files are tracked |
| R3-P2-005 | Fixed | The docs name the last line per mode. A test holds folder mode to it |
| GO-R3-P2-001 | Fixed | The README exit table says what the tools return. NFR-R01 of `spec.md` now says the same, by the operator's answer of 2026-12-06 |
| GO-R2-P2-004 | Left | Membership is the contract of `verify`. The docs now say the other columns are not checked |
| R3-P2-002 | Already fixed | The P1 fix scoped the shell comment rules. The divider part is fixed with R3-P2-003 |
| R1-P2-002 | Fixed | The token rule in the conventions file and the README matches the tool |
| R3-P2-001 | Fixed | Four counts now equal the checker's totals, and the renames read 712 |
| GO-R3-P2-002 | Fixed | The header of `exclusions.txt`, the conventions file and the README name the same tools |
| R3-P2-004 | Fixed | The conventions file names the `fork/` skip |
| R2-P2-003 | Fixed | The checker accepts an encoding line on line 2 below a comment, as the mechanical tool writes it |
| R3-P2-003 | Fixed | The conventions file says no tool writes or checks a divider |
| GO-R2-P2-005 | Fixed | `slices` and `verify` exit 2 on a file list that holds no path |
| GO-R3-P2-003 | Already fixed | Scope and shell tests came with the P1 fixes. A test for the renamed excluded paths was added |
| GO-R3-P2-004 | Fixed | Three differences between the tools are closed and a test runs the checker over what the mechanical tool wrote. One shared lexer is left |
| R1-P2-003 | Left | A number is compared by its spelling on purpose. The docs now say so |
| GO-R1-P2-003 | Duplicate | Of R1-P2-003 |

NFR-R01 says a file the lexer cannot read ends the run with exit 2. `logic_diff.py` lists such a file as a logic change, names the reason on stderr and exits 1, and a test holds it to that. The file is never counted as unchanged. The operator answered on 2026-12-06 that the requirement changes, and `spec.md` now states what the tool does.
7. **Counts in phases 015 to 020 still follow the planning numbers.** `scratch/counts.txt` wins where they differ.
<!-- /ANCHOR:limitations -->

---
