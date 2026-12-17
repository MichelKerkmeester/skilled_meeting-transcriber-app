---
title: "Acceptance Criteria: Phase 58: muesli-cli-ui-inspection"
description: "The criteria the ui command group satisfies before it closes, each with evidence observed in the clone at d81a564."
trigger_phrases:
  - "muesli cli ui inspection acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 58: muesli-cli-ui-inspection

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/058-muesli-cli-ui-inspection
**Level:** 2
**Status:** In Progress
**Date:** 2026-12-12
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given UI inspection on, When a `ui` command runs, Then the app answers in process over the notice channel | `UIInspectionTests`: server on reads the tree of its window, navigates by screen name, the client reads the written reply; no port is opened in the code | Met | - |
| AC-002 | REQ-002 | Given the gate off, When any request arrives, Then no window is touched and `ui_inspection_disabled` comes back | `serverOff` test; the mutant that ignored the gate failed 5 expectations (`W/mut1.log`) | Met | - |
| AC-003 | REQ-003 | Given the final tree, When the gate and build run, Then both pass | gate 1 `Test run with 2115 tests in 195 suites failed after 376.669 seconds with 19 issues.` in 7 load-flake suites, all passing alone in `loop/gate1-flakes.log` (190 tests in 7 suites passed); gate 2 `Test run with 2115 tests in 195 suites failed after 98.263 seconds with 7 issues.` in 3 load-flake suites, all passing alone in `loop/gate2-flakes.log` (72 tests in 3 suites passed); `W/build.log`: `ok    .../muesli-fork-recovery-058/stage/Muesli.app: signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata` | Met | - |
| AC-004 | REQ-004 | Given the new code, When the tests run, Then parsing, gating and the tree and focus encoding are covered | `UIInspectionTests`, 16 tests | Met | - |
| AC-005 | REQ-005 | Given a snapshot, When it is written, Then only the given path is used, a warning prints and an existing file is kept without `--force` | `snapshot` and `cliRequests` tests; the warning in `UISnapshotCommand.run` | Met | - |
| AC-006 | REQ-006 | Given the records, When the checkers run, Then they hold the baseline | anchors 41 with the same findings as the base, playbook 0 (270 scenarios), convention 0; sk-doc playbook validator PASS for both playbooks | Met | - |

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
`decision-record.md`. A waiver naming an ADR that is not there fails validation.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes, for the hand-back. Review and landing on main stay with the coordinator.
<!-- /ANCHOR:closure -->
