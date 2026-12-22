---
title: "Acceptance Criteria: Phase 26: conversion-install"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "conversion install acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/026-conversion-install"
    last_updated_at: "2026-12-18T20:00:00Z"
    last_updated_by: "recb-lane"
    recent_action: "Closed the 026 records in the recB lane on 2026-12-18"
    next_safe_action: "Operator runs install point E, the user check and the 46-scenario sample"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-026-conversion-install"
      parent_session_id: null
    completion_pct: 80
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 26: conversion-install

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/026-conversion-install
**Level:** 2
**Status:** Closed on 2026-12-18 in the recB lane, install point E, the user check and the 46-scenario sample deferred to the operator
**Date:** 2026-12-09
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

`gate`, `gate_list` and `slice_check` are the functions in the `tasks.md` notation block. `$S`, `$T`, `$C`, `$A`, `$W` and `$K` are the variables defined there.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the last generated commit and `HEAD`, When `logic_diff.py` compares them with the rename map, Then it names only the two manifests | The command of the whole-app task, recorded in `specs/system/010-app-fork-improvements/026-conversion-install/scratch/whole-app.txt`, names two files and both end in `Package.swift` | Superseded | ADR-001 |
| AC-002 | REQ-002 | Given the whole tree, When the delta check and the convention check run, Then both are clean | `delta_check \| tail -n 1` starts with `delta=same` and `python3 -I "$K/convention_check.py" transcriber-app \| tail -n 1` prints `violations=0` . Observed 2026-12-09: `delta=same files=56` and `violations=0` | Met | - |
| AC-003 | REQ-003 | Given the tree, When the whole list, the build and the full suite run, Then the first two pass and the full suite fails no test that passed at the baseline | `gate "$(gate_list)"` prints `gate exit=0`, the build's last line starts with `ok` and the delta list in `scratch/whole-app.txt` is empty . Observed 2026-12-09: `gate exit=0` with 906 tests, the build's `ok` line, and an empty list. The baseline holds no passed test, so `scratch/whole-app.txt` also holds an identical per-test comparison with `b3cfd6e` | Met | - |
| AC-004 | REQ-004 | Given upstream `main` and a copy of the tree, When the tool merges and three conflicts are fixed, Then the counts, the kinds and the minutes are on file | `grep -c '^merged=' specs/system/010-app-fork-improvements/026-conversion-install/scratch/repin-drill.txt` prints 1 and the file holds three timed fixes . Observed 2026-12-09: prints 1, and the file holds three timed fixes | Met | - |
| AC-005 | REQ-005 | Given this repository after the drill, When its status and three fork-layer files are checked, Then nothing changed | `git status --short -- transcriber-app scripts/fork.sh \| wc -l` prints 0 before the README edit and the `git diff --quiet` of the Design Contract exits 0 . Observed 2026-12-09: 0 status lines and `git diff --quiet` exit 0 before the README edit | Met | - |
| AC-006 | REQ-006 | Given the fork README, When section 4 is read, Then it states the measured cost by kind | `grep -c 'measured' transcriber-app/fork/README.md` prints 1 or more . Observed 2026-12-09: prints 2 | Met | - |
| AC-007 | REQ-007 | Given the operator's install, When its output is saved, Then the undo line and the user check are on file | `grep -c 'To undo:' specs/system/010-app-fork-improvements/026-conversion-install/scratch/install-E.txt` prints 1 and `scratch/user-check.txt` exists | Deferred to the operator | Install point E, the undo line and the user check are the operator's manual steps in the installed app and stay unticked. Later installs happened through the normal flow (history open item 17, 2026-12-11), but none is recorded as point E with its To undo: line |
| AC-008 | REQ-008 | Given the review part of this phase, When its summary is read, Then it lists two lineages with three iterations each and a verdict | `review-report.md` of the new part in `specs/system/013-phase-reviews/review/` names a verdict and the merged counts . Observed 2026-12-09: part `013-phase-reviews-pt-21`, two lineages of three iterations, `review-report.md` names FAIL on the coverage gate, P0 0, P1 0, P2 4 | Met | - |
| AC-009 | REQ-009 | Given the installed app and the meeting agent, When the operator runs the 46 sampled scenarios, Then each is `PASS` or a `SKIP` with a named blocker | `grep -c ' FAIL ' scratch/sample-run.txt` prints 0 and `wc -l < scratch/sample-run.txt` prints 46 | Deferred to the operator | The 46 sampled scenarios are the operator's manual run in the installed app and with the meeting agent and stay unticked |
| AC-010 | REQ-001 | Given the last generated commit and `HEAD`, When `logic_diff.py` compares the two `transcriber-app` trees with the rename map, Then it names the two manifests and, besides them, only differences each traced to an approved change | `specs/system/010-app-fork-improvements/026-conversion-install/scratch/whole-app.txt` lists every line with its reason. Observed 2026-12-09 | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Deferred to the operator` | Parked behind an operator decision or a manual check in the running app. Not claimed done. |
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

**Closeable:** Yes, with two rows deferred to the operator. Records closed on 2026-12-18 in the recB lane.

AC-007 and AC-009 are Deferred to the operator: install point E, the user check and the 46 sampled scenarios are manual steps in the installed app and are never ticked here. The commit is no longer open: it landed as bd92744 on 2026-12-09 under the operator's overnight instruction (T022), and the 2026-12-17 fresh-history rewrite (108) orphaned that id while the content survives in the tree. Every other row is Met on 2026-12-09, or Superseded by ADR-001 of `decision-record.md`. The tools behind REQ-001, REQ-002, REQ-004 and REQ-005 were retired on purpose by 076-retire-upstream-repin on 2026-12-14, after this packet's proofs were recorded.
<!-- /ANCHOR:closure -->
