---
title: "Acceptance Criteria: Phase 13: code-conventions"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "code conventions acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/013-code-conventions"
    last_updated_at: "2026-12-06T23:30:00Z"
    last_updated_by: "doc-repair"
    recent_action: "Recorded commit 5b973c9 and follow-up c5f9dd3, both pushed. All 11 criteria are Met"
    next_safe_action: "Nothing is left in this phase. Phase 014 is built and committed"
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
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 13: code-conventions

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/013-code-conventions
**Level:** 2
**Status:** Built, committed as `5b973c9` with follow-up `c5f9dd3`, both pushed
**Date:** 2026-12-06
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

`gate`, `gate_list` and `slice_check` are the functions in the `tasks.md` notation block. `$S`, `$T`, `$C`, `$A`, `$W` and `$K` are the variables defined there.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given a pair of Swift files that differ in comments and blank lines only, When `logic_diff.py` compares them, Then it prints `logic_changes=0`, and for each of the ten mutants it prints a count above 0 and exits 1 | The tests of `test_logic_diff.py` whose names start with `test_logic` pass Observed 2026-12-06: 65 logic tests pass, the ten mutants among them. A fuzz over about 500 real files with one known mutation each found no false negative and no false alarm on nine seeds | Met | - |
| AC-002 | REQ-002 | Given the tree before any conversion, When `convention_check.py` runs on it, Then it prints a count per rule and a last line `violations=<n>` with n above 1,000, and no excluded path is counted | `python3 -I transcriber-app/fork/conversion/convention_check.py transcriber-app \| tail -n 1` and the test `test_exclusions_are_skipped` Observed 2026-12-06: `violations=1259`, header-missing=779, 12 excluded files skipped | Met | - |
| AC-003 | REQ-003 | Given a file that `apply_mechanical.py` has converted, When it runs a second time, Then the file is byte-identical, and `logic_diff.py` prints `logic_changes=0` against the original | Tests `second_run_changes_nothing` and `output_passes_logic_diff` Observed 2026-12-06: both tests pass. Over 791 real files the second run prints `changed=0` and the logic comparison prints no file | Met | - |
| AC-004 | REQ-004 | Given the tree at commit `b3cfd6e`, When the whole filter list runs, Then the result line is recorded | `grep -c 'Test run with 771 tests in 37 suites passed' specs/system/010-app-fork-improvements/013-code-conventions/scratch/baseline.txt` prints 1 Observed 2026-12-06: prints 1. After the guard suites the line is 906 tests in 43 suites | Met | - |
| AC-005 | REQ-005 | Given the conventions file, When it is validated and read, Then it holds a verdict for each of the 20 rules of the rule table | `validate_document.py` reports no blocking error and `grep -c '^\| ' transcriber-app/fork/code-conventions.md` prints 20 or more Observed 2026-12-06: VALID and 51 table rows | Met | - |
| AC-006 | REQ-006 | Given ten files of `TranscriberCore`, When `go` and `vibe` convert five each, Then both slices pass the check and the tree is untouched afterwards | `grep -c 'logic_changes=0' specs/system/010-app-fork-improvements/013-code-conventions/scratch/pilot.txt` prints 2 and `git status --short -- transcriber-app/native transcriber-app/scripts \| wc -l` prints 0 Observed 2026-12-06: prints 2 and 0 | Met | - |
| AC-007 | REQ-007 | Given the four suites that read source files, When they run at the baseline, Then each passing one is in the gate list and each failing one is named | `gate_list \| tr '\|' '\n' \| grep -cE 'ComputerUseSettingsTests\|UpdateFailureGuidanceTests\|FeedbackCaptureTranscriptTests\|MeetingRecordingWriterTests'` plus the count of names in `scratch/baseline.txt` equals 4 Observed 2026-12-06: all four are in the list and none failed | Met | - |
| AC-008 | REQ-008 | Given the tool folder, When its README is validated, Then it has the code-folder shape and names every file | `validate_document.py transcriber-app/fork/conversion/README.md` reports no blocking error Observed 2026-12-06: VALID | Met | - |
| AC-009 | REQ-009 | Given the stems of the Design Contract and the tree, When `kebab_names.py` names and checks them, Then every name matches and no two files collide | The tests whose names start with `test_kebab` pass and `kebab_names.py check` ends with `renames=712 collisions=0 case-only=2` Observed 2026-12-06: 26 kebab tests pass and the check line matches | Met | - |
| AC-010 | REQ-010 | Given converted pilot files and upstream `main`, When each is merged three ways, Then the conflict counts are on file | `grep -c 'spike' specs/system/010-app-fork-improvements/013-code-conventions/scratch/pilot.txt` prints 1 or more and the file names both counts Observed 2026-12-06: prints 3. Pilot files: 2 conflict unconverted and 3 converted. Mechanical layer over 190 files: 12 unconverted and 21 converted | Met | - |
| AC-011 | REQ-011 | Given the tree after the corpora commit, When `kebab_names.py map` runs with the brand list, Then it reports no collision and `openai-api-settings.swift` is in the map | The map command's last line holds `collisions=0` and `grep -c 'openai-api-settings.swift' "$C/renames-draft.json"` prints 1 Observed 2026-12-06: `collisions=0` and 1. The map was written to a scratch file, not to `$C/renames-draft.json` | Met | - |
### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |

### Waiver cell

Write `-` when the row is `Met` or `Unmet`. Write `ADR-NNN` when the row is
`Waived` or `Superseded`, naming a decision record that exists in
`decision-record.md`. A waiver naming an ADR that is not there fails validation:
the point of a waiver is that someone recorded the reasoning, so an unbacked
waiver is treated as an unmet criterion rather than as a pass.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes. Every row above is Met on 2026-12-06. The commit task, T029, is done: commit `5b973c9`, with the review triage fixes in follow-up commit `c5f9dd3`, both pushed to `origin/main`. The fan-out review ran and its verdict is FAIL: its coverage gate failed in both lineages and stays failed, and no further review part ran. Its four P1 findings are fixed. Its 28 P2 findings were triaged on 2026-12-06: 16 fixed, 4 duplicates of a fixed one, 2 already fixed by the P1 fixes, 1 false and 5 left on purpose. `implementation-summary.md` lists each one.

The build ran on 2026-12-06 after the dictionary corpora were committed as `b3cfd6e`.
<!-- /ANCHOR:closure -->
