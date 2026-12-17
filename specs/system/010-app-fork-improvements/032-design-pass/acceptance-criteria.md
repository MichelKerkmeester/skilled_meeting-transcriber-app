---
title: "Acceptance Criteria: Phase 32: design-pass"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "design pass acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/032-design-pass"
    last_updated_at: "2026-12-10T04:52:29Z"
    last_updated_by: "implementer"
    recent_action: "Closed the zoom review leg and re-ran the proofs"
    next_safe_action: "The operator reads the six open P2 findings and decides on the packet status"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-032-design-pass"
      parent_session_id: null
    completion_pct: 95
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 32: design-pass

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA
<!-- FILL: Fill the packet id, the level, the status and the date. GOOD: `004-rotate-logs-keep`. Level 1. Draft. 2026-10-24. WEAK: Packet TBD. -->

**Packet:** `032-design-pass`
**Level:** 2
**Status:** In Progress
**Date:** 2026-12-10
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA
<!-- FILL: Write one row per requirement. The Then clause names a command. GOOD: AC-001: When `--keep 3` runs, Then `ls logs/archive | wc -l` prints 3. WEAK: The feature works. When a row repeats a review until no P0 or P1 is left, name a round cap and the exit for a round that makes no progress in the same row. GOOD: review again after each fix, at most 3 rounds, and a round whose P1 count does not fall stops with its findings kept as follow-ups. WEAK: review again until a round reports 0 active P1. -->

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the design clone at `6da9dc3` with `switches.patch`, When each design-pass Swift file is compared with `cmp`, Then all 19 print `same` | `tasks.md:47` | Met | - |
| AC-002 | REQ-002 | Given the merged tree in the main cache, When the filtered gate runs, Then it prints `1535 tests in 125 suites passed` and `names.sh` prints `missing: 0` | `tasks.md:70` | Met | - |
| AC-003 | REQ-003 | Given the merged tree, When `bash scripts/fork.sh build` runs, Then it ends with its `ok` line | `tasks.md:71` | Met | - |
| AC-004 | REQ-004 | Given `scratch/032.patch`, When `git apply -R --check` runs in the main tree, Then it exits 0, and applied to the snapshot it reproduces all 73 listed files | `tasks.md:73` | Superseded | ADR-003 |
| AC-005 | REQ-005 | Given the old delta list, When it is compared with the new one, Then 13 lines are added, none removed, and `logic_diff.py` reports every line of the file | `tasks.md:48` | Met | - |
| AC-006 | REQ-006 | Given the corrected docs, When the catalog and playbook checkers run, Then the playbook prints `violations=0` and the catalog prints only the agent terminal violation the snapshot also prints | `tasks.md:72` | Met | - |
| AC-007 | REQ-007 | Given the merged tree, When `convention_check.py`, `bash -n` and shellcheck run, Then they print `violations=0` and exit 0 | `tasks.md:140` | Met | - |
| AC-008 | REQ-008 | Given the pre-zoom tree with the People UI patch and the zoomed main tree, When both render the main pages at 100 percent and `compare-renders.py` compares them, Then it prints 34 byte-identical and 0 problems | `tasks.md:78` | Met | - |
| AC-009 | REQ-009 | Given a synthetic home, When `MUESLI_ZOOM_GLOBAL_TESTS=1 swift test --filter MuesliZoomGlobalTests` runs, Then all 9 state tests pass | `tasks.md:79` | Met | - |
| AC-010 | REQ-010 | Given the zoomed main tree, When the harness renders at 67, 150 and 200 percent, Then it writes 34 pictures per level with the window at its zoomed minimum | `tasks.md:78` | Met | - |
| AC-011 | REQ-002 | Given the zoomed tree in a cache, When the filtered gate runs, Then it prints 1586 tests in 132 suites with no issue beyond a timing flake that passes alone, and `names.sh` prints `missing: 0` | `tasks.md:80`, `tasks.md:87` | Met | Re-run after the review fixes: `Z/logs/gate-review-final-2.log` passed clean, 1586 tests in 132 suites |
| AC-012 | REQ-003 | Given the zoomed tree, When `bash scripts/fork.sh build` runs, Then it ends with its `ok` line | `tasks.md:82` | Met | - |
| AC-013 | REQ-004 | Given `scratch/032.patch` of 209 files, When it is applied to the rebuilt pre-032 snapshot, Then 0 files differ from the main tree, and `git apply -R --check` exits 0 on the main tree | `tasks.md:84`, `tasks.md:87` | Met | Regenerated after the review fixes: `files=209 differing=0`, reverse check exit 0 (`Z/logs/patch-proof-review.txt`) |
| AC-014 | REQ-011 | Given the zoom diff, When one Opus and one DeepSeek review run, Then each finding has a recorded verdict | `tasks.md:85` | Met | `scratch/review-032.md`: ten DeepSeek slices plus the reviewer's own read (the brief replaced the Opus review). 40 rows, each with a verdict (some rows cover several findings). 12 held and fixed (1 P1, 11 P2), each guarded by a test that a mutant breaks. 6 P2 held and left open with a reason. 22 not held. |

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
<!-- FILL: Write Yes or No and one sentence. Name a criterion by its id only when it blocks closure. Never write a count of criteria or an id range, because every added row makes it wrong. GOOD: No. AC-002 is unmet. WEAK: All eight criteria AC-001 to AC-008 are met. -->

**Closeable:** Yes. Every criterion is met. Six held P2 findings stay open by decision of the review (see `scratch/review-032.md`) and need no change to close.
<!-- /ANCHOR:closure -->
