---
title: "Acceptance Criteria: Phase 15: file-names"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "file names acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/015-file-names"
    last_updated_at: "2026-12-07T12:00:00Z"
    last_updated_by: "doc-repair"
    recent_action: "Reworded AC-003, AC-004 and AC-008 by the rulings of 2026-12-07 and closed all rows"
    next_safe_action: "Nothing is left in this phase. Phase 016 may start"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-015-file-names"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions:
      - "Reworded rows: Accept all four, 2026-12-07"
      - "Fan-out review: Accept the proof, no review, 2026-12-07"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 15: file-names

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/015-file-names
**Level:** 2
**Status:** Built, committed as `37f1289` and `737fbfe`, both pushed
**Date:** 2026-12-07
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

`gate`, `gate_list` and `slice_check` are the functions in the `tasks.md` notation block. `$S`, `$T`, `$C`, `$A`, `$W` and `$K` are the variables defined there.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given commit 1 of this phase, When its changes are listed at full similarity, Then all 712 are pure renames | `git show -M100% --name-status --format= "$(tail -n 1 specs/system/010-app-fork-improvements/015-file-names/scratch/commit.txt)~1" \| grep -c '^R100'` prints 712 and the same command with `grep -vc '^R100'` prints 0. `scratch/commit.txt` holds the full id of the second commit, `737fbfe`, on one line, and its parent is the first, `37f1289`. Observed 2026-12-07: 712 and 0. The count is 712, not the planned 710, by the operator's answer of 2026-12-07 `Accept all four` | Met | - |
| AC-002 | REQ-002 | Given the tree after the phase, When the base names of its Swift files are read, Then only the two kept names hold a capital or an underscore | `git ls-files 'transcriber-app/*.swift' \| sed 's#.*/##' \| grep -vxE 'main\.swift\|Package\.swift' \| grep -c '[A-Z_]'` prints 0. Observed 2026-12-07 at `737fbfe`: 0 | Met | - |
| AC-003 | REQ-003 | Given both commits and the rename map with every path prefixed by `transcriber-app/`, When `logic_diff.py` compares the code folders before and after, Then it lists exactly two files: the workflow `transcriber-app/native/AIElementsSwift/.github/workflows/swift.yml`, which the tool compares byte for byte, and `ForkQueryPlanTests.swift`, whose file name built from two strings follows the rename | `python3 -I "$K/logic_diff.py" --repo "$PWD" --base 37f1289~1 --head 737fbfe --path transcriber-app/native --path transcriber-app/scripts --renames <(python3 -I -c 'import json,sys; m=json.load(open(sys.argv[1])); print(json.dumps({"transcriber-app/"+k: "transcriber-app/"+v for k, v in m.items()}))' "$K/renames.json")` prints those two paths and then `logic_changes=2 files_checked=722`. Observed 2026-12-07 on the pushed commits: exactly that output. The row was reworded from `logic_changes=0` and the hand edit of the built name was kept, by the operator's answer of 2026-12-07 `Accept all four` | Met | - |
| AC-004 | REQ-004 | Given the tree after the phase, When every old base name is searched, Then each hit sits in a file that holds old names by design, and `dangling` adds only the two names explained below to its baseline | `python3 -I "$K/kebab_names.py" refs "$K/renames.json" . \| grep -vc 'fork/patches/\|history-and-open-items.md'` prints 1511, and its count per file equals `scratch/old-names-left.txt`: the keys of `renames.json`, the fixture `testdata/swift-files.txt`, the upstream paths of `fork-delta.txt`, tool tests and rule examples, and six files where the base name `LLM.swift` means the outside library. `python3 -I "$K/kebab_names.py" dangling transcriber-app` prints the list of `scratch/dangling-after.txt`, ending with `dangling=105`. Against the baseline 103, the two new names are `CustomWordMatcher.swift`, a fixture of `test_apply_mechanical.py`, and `LLM.swift`, the outside library in a test title. Observed 2026-12-07 at `737fbfe`: 1511 lines in the same 14 files with the same counts, and `dangling=105` with a list equal to the file. The row was reworded from a count of 0, by the operator's answer of 2026-12-07 `Accept all four` | Met | - |
| AC-005 | REQ-005 | Given the tree after the phase, When the whole list, the build and the delta check run, Then all three pass | `gate "$(gate_list)"` prints `gate exit=0`, the last line of `bash scripts/fork.sh build` starts with `ok` and `delta_check \| tail -n 1` starts with `delta=same`. Observed: the last line of `$C/gate-last.log`, written 2026-12-07 at 06:58 from a build copy that holds `iphone-bridge-card.swift`, reads `Test run with 906 tests in 43 suites passed`. `delta_check \| tail -n 1` printed `delta=same files=54` on 2026-12-07 at `737fbfe`. The build log on file, of 2026-12-06, ends with `ok ... fork settings, fork markers`. That run predates the names `iphone-bridge-card.swift`, `iphone-bridge-links.swift` and `qol-tests.swift`, and no log of a later build is on file. The staged app was rewritten on 2026-12-07 at 06:51 without a kept log. `TEST_FILTERS` gained five suite names and lost `CustomWordMatcherTests`, by the operator's answer of 2026-12-07 `Accept all four` | Met | - |
| AC-006 | REQ-006 | Given the rename map and the manifest, When both are checked, Then the map holds 712 entries without a collision and the opt-in test list resolves | Before the moves, `kebab_names.py check` ends with `renames=712 collisions=0 case-only=2`, and the loop over the eleven names of the `sources:` list prints no `missing` line. Observed 2026-12-06: `renames=712 collisions=0 case-only=2`. Observed 2026-12-07 at `737fbfe`: `renames.json` holds 712 entries and no two of its new names match without case, `git ls-files \| tr '[:upper:]' '[:lower:]' \| sort \| uniq -d \| wc -l` prints 0, and the eleven names all exist. The count is 712, by the operator's answer of 2026-12-07 `Accept all four` | Met | - |
| AC-007 | REQ-007 | Given the index of this repository, When the two case-only renames are looked up, Then only the lowercase names are tracked | `git ls-files \| grep -c '/models.swift$\|/llm.swift$'` prints 2 and `git ls-files \| grep -c '/Models.swift$\|/LLM.swift$'` prints 0. Observed 2026-12-07 at `737fbfe`: 2 and 0 | Met | - |
| AC-008 | REQ-008 | Given the operator's answer of 2026-12-07 `Accept the proof, no review`, When the evidence of this phase is read, Then the proof record stands in place of the fan-out review, and the review is recorded as not run | `../decision-record.md` holds Q025 with the answer `Accept the proof, no review`, and `scratch/proof.txt` holds the proof that answer accepts: the two commits rehearsed with 712 lines `R100`, the logic comparison, the old-name search, the gate and the edge cases. Observed 2026-12-07: both hold. The fan-out review with two lineages of three iterations did not run, and no review part was written for this phase | Met | - |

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

**Closeable:** Yes. Every row above is Met on 2026-12-07. The commit task, T025, is done: commits `37f1289` and `737fbfe`, both pushed to `origin/main`.

AC-001, AC-002 and AC-007 were run on the pushed commits. AC-003 and AC-004 were reworded to what is measured, and AC-008 to the proof in place of the review. The operator ruled on 2026-12-07 with `Accept all four` and `Accept the proof, no review`, recorded as Q026 and Q025 in `../decision-record.md`. No row is waived. The fan-out review did not run. No build log after the three brand-word names changed is on file, as the AC-005 row says. The staged app was rewritten on 2026-12-07 at 06:51, and its `ok` line was not kept. The operator answered questions Q1 to Q8 and N1 to N5 of `../spec.md` on 2026-12-06 and gave the go-ahead to build this phase that day.
<!-- /ANCHOR:closure -->
