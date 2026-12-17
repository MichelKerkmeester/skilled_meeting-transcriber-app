---
title: "Acceptance Criteria: Phase 57: raycast-shortcuts-table"
description: "The criteria the Shortcuts table step satisfies before it closes, each with evidence observed in the clone at d81a564."
trigger_phrases:
  - "raycast shortcuts table acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 57: raycast-shortcuts-table

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/057-raycast-shortcuts-table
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
| AC-001 | REQ-001 | Given Shortcuts, When it opens, Then one searchable table grouped by area lists the global shortcuts with recorder cells and every fixed key marked Fixed | Renders 22, 22b, 22c, 22d and 22-full in `~/muesli-recovery/057-work/after-r/`; `ShortcutsTableTests` checks every menu key and global shortcut is a row, the areas and the search | Met | - |
| AC-002 | REQ-002 | Given a global shortcut, When a person records, cancels, resets or turns it off, Then the same recorder, verified setter and monitors run as before and no default changes | The cell calls the same `startRecording` and `commitShortcut`; Reset to default saves through `applySetting`; the switches are `MuesliSettingControl`; `ComputerUseSettings` and `HotkeyShortcutRecorderTests` pass | Met | - |
| AC-003 | REQ-003 | Given the final tree, When the gate and build run, Then both pass | `loop/gate1.log`: 2109 tests in 195 suites, failing only in Dictionary CLI write and Dictionary external change, which pass in `loop/gate1-flakes.log` (57 tests in 2 suites); `loop/gate2.log`: 2109 tests in 195 suites passed; `build.log`: the `ok` line | Met | - |
| AC-004 | REQ-004 | Given conflict detection and recording, When the tests run, Then they cover them and the page keys avoid the menu | `ShortcutsTableTests` (10 tests): menu, global, list key and Spotlight conflicts, none while off, Delete to clear, held modifiers; the list-key collision check against the main menu | Met | - |
| AC-005 | REQ-005 | Given the change, When the shots are redrawn, Then they are copied and set beside the mockup | Five pictures copied; four comparison images in `~/muesli-recovery/057-work/sbs/` listed in `audit.md`; the d81a564 redraw matches byte for byte | Met | - |
| AC-006 | REQ-006 | Given the records, When the checkers run, Then they hold the baseline | anchors 42, playbook 0, convention 21 and 0 | Met | - |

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

**Closeable:** Yes, for the hand-back. The design review and landing on main stay with the coordinator.
<!-- /ANCHOR:closure -->
