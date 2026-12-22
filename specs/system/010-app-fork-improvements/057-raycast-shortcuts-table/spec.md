---
title: "Feature Specification: Phase 57: raycast-shortcuts-table"
description: "The Shortcuts page as decision 4A: one table grouped by area with a plain search by action or key, key-cap recorder cells for the five global shortcuts, every fixed key marked as fixed, an amber conflict note and Reset to default in Command-K."
trigger_phrases:
  - "raycast shortcuts table"
  - "phase 57 raycast"
  - "shortcuts recorder cell"
  - "shortcut conflict note"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 57: raycast-shortcuts-table

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-18 in the recC lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-12 |
| **Branch** | main, built in the clone `~/transcriber-recovery/057` at `40385e5`, rebased onto `d81a564`, handed back as `scratch/057.patch`, and landed in the fresh public history `6ebeae95` with later maintenance in b7091692, 368299bf, 8ee92889, 50b66dfb and 24d91d97 |
| **Parent Spec** | ../spec.md |
| **Phase** | 57 of 57 |
| **Predecessor** | 049-raycast-layout-settings-models |
| **Successor** | None |
| **Handoff Criteria** | The patch applies with `git apply --check` to a fresh `d81a564`, the gate passes twice, `fork.sh build` prints its `ok` line, the checkers hold the baseline and the changed screens sit beside the 4A mockup in `audit.md` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the Shortcuts page (screen 22, its full-height picture and three new shots), the recorder it drives, its tests, screenshots and records. The tint (053) and the search bars (054) are built in parallel by other designers and are not touched. Nothing is committed, pushed or installed, and Skilled Transcriber is not quit or launched.

**Dependencies**:
- Main of the nested repo at `d81a564` (built from `40385e5`, then rebased).
- Decision 4A on `specs/system/context/screenshots/decision-pages/next-wave-decisions/index.html`, section 4, option A.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement
Shortcuts was a column of cards, one per feature, each with a badge, a "Change…" button, a switch and its own captions. Only the five global shortcuts appeared; the keys of the menu bar and the list screens were documented nowhere in the app, and a recorded key that collided with one of them gave no sign.

### Purpose
Draw every shortcut of the app in one table grouped by area, as Raycast's hotkey settings do: a plain search by action name or key, 36 point rows with the action, one key cap per shortcut and the scope, a recorder in the cell itself, the fixed keys marked as fixed, an amber note when a recorded key is taken, and Reset to default in Command-K, while every recorder behavior, global hotkey registration and default stays as it is.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ gate.sh (40385e5, coordinator baseline)
Test run with 2089 tests in 194 suites passed.
$ checkers (40385e5)
anchors: violations=42   playbook: violations=0   convention sources: violations=21   tests: 0
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- A "Search shortcuts…" bar from the shared search pieces, filtering by action name or key, with a conflict count chip.
- One table with Action, Shortcut and Scope columns at the mockup's 1.3 : 1.5 : 0.5 split, grouped by area from the real definitions: the five global shortcuts, the main menu's key equivalents and the keys the list screens and meeting page answer.
- A key-cap recorder cell per global shortcut: click or Return records, Escape cancels, Delete clears (turns the shortcut off), live held modifiers, "Saving…".
- An inline amber conflict note against other global shortcuts, menu items, list keys and common other-app shortcuts.
- Command-K: Record new shortcut, Reset to default, Turn off or on, Review access, Reset all to defaults.
- An Options group with the switches, Recording mode, Hands-free mode, activation delays and Reset all.
- Tests for conflicts and recording; renders of the default, recording, conflict and search states.

### Out of Scope
- The background tint and the search bar components, owned by 053 and 054.
- Moving Shortcuts into the Settings section list as the 4A sketch draws it.
- The sketch's invented rows (Pause recording, Paste last dictation, Cotypist accept, New note): the table lists only shortcuts the app has.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | Shortcuts is one searchable table grouped by area, listing the global shortcuts with recorder cells and every fixed key marked as fixed |
| REQ-002 | Every recorder behavior, global hotkey registration, permission message and default stays; no default changes |
| REQ-003 | The gate passes twice from the final tree and `fork.sh build` prints its `ok` line |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-004 | Conflict detection and recording have tests, and the page's keys pass the menu collision check |
| REQ-005 | The changed screenshots are redrawn and set beside the 4A mockup in `audit.md` with matched numbers and remaining differences |
| REQ-006 | Catalog and playbook follow; the checkers hold the baseline |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The comparison images in `~/transcriber-recovery/057-work/sbs/` show the default, recording, conflict and search states next to the 4A mockup.
- **SC-002**: `git apply --check` of `scratch/057.patch` exits 0 on a fresh `d81a564`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | `list-components.swift` is shared with every list screen | A rebase conflict with 054 | The change is one optional `closeLabel` with the old default |
| Risk | Delete during recording now clears | A user could turn a shortcut off by accident | Only Delete pressed alone, only while recording, and the switch turns it back on |
| Dependency | Patch on `d81a564` | Applies only there | `git apply --check` on a fresh checkout |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Answered by `093-settings-modal`: Shortcuts moved into the Settings window as a tab (`app/native/sources/native-app/settings-window.swift:333-334`), it is no longer a sidebar destination. The 109 responsive sidebar overlay work left the page unchanged.
- What still differs from the mockup is listed in `implementation-summary.md` and `audit.md`.
<!-- /ANCHOR:questions -->
