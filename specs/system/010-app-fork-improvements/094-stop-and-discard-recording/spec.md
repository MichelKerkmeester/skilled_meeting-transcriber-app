---
title: "Feature Specification: Phase 94: stop-and-discard-recording"
description: "Stop and discard, Step A of the approved decision: a live recording ends with no processing after one sheet where Return cancels, a stop still processing can be discarded before its notes are saved, and the five recording surfaces list their actions in one order with discard last and apart from Stop."
trigger_phrases:
  - "stop and discard"
  - "discard recording"
  - "discard and stop processing"
  - "phase 94"
  - "stop and discard step a"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 94: stop-and-discard-recording

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator request, Option A approved, Step A of round three |
| **Status** | Refined on branch `r094a` in the clone `~/muesli-recovery/land/r094a/src`, not pushed and not installed |
| **Created** | 2026-12-17 |
| **Branch** | `r094a`, started from `q094a` at `9cbcaefb` |
| **Parent** | `specs/system/010-app-fork-improvements` |
| **Design** | `decision.md` sections 4.3, 5.4 and 6.3 Step A, `research/research.md`, `mockups/`, `round-2/`, `round-3/` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### User Request

The operator asked: "also we want feature to discard meeting thats being recorded ... stop and discard", then "currently it processes always after stopping but sometimes you want to discard". On round two: "optimize sort order of dropdown items. Also this one doesnt look like it matches our design system". The operator approved Option A, then "Approve A then B (Recommended)", with Step A landing alone first.

### Problem Statement

Stop and discard lets people end a recording without processing it or cancel processing before notes are saved. The app had a working live discard, but the Meetings actions panel the operator uses had no discard row and no surface had a key. Its alert put the destructive button first, so a stray Return discarded. Once a plain Stop was confirmed, the meeting ran the full pipeline, the summary call to the backend and the filing hook included, before Delete meeting could remove it. Each surface named the action differently, the status bar menu put discard right under the recording rows, and a sixth "Discard meeting" menu in the participants view had no caller.

### Purpose

Give the operator one "Stop and discard" action, with Option-Command-period, on every recording surface, that processes nothing, behind one sheet where Return cancels. Let a mistaken Stop be discarded before its notes are saved, stopping before the summary is sent. List a meeting's actions in one order everywhere, with the destructive rows last and apart from Stop.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior

```text
$ git show 35f430ca:app/muesli-native/sources/muesli-native-app/muesli-controller.swift | grep -n 'alert.addButton(withTitle: "Discard")'
$ git show 35f430ca:app/muesli-native/sources/muesli-native-app/meetings-view.swift | grep -c '"discard"'
```

At the base the discard alert adds "Discard" before "Cancel", so the first button answers Return, and the Meetings panel has no `"discard"` action. REQ-001 and REQ-002 are met when the code commit lists `"discard"` first in the panel's Delete section and the sheet adds Cancel first.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope

- A "Stop and discard…" row with Option-Command-period, first in the Delete group of the Meetings panel, the meeting context menu and the meeting page panel. "Stop and Discard Recording…" behind a separator in the Meeting menu with the key, and alone after a separator in the status bar menu with no key.
- One confirmation sheet: Cancel on Return and Escape, "Stop and process instead", and "Stop and discard" last with Command-Delete. A "Keep my written notes as a note-only meeting" box, off, when the meeting holds notes.
- The 068 Stop warning gains "Discard instead…".
- A stop still processing shows "Discard and stop processing…" in the same slot until its notes are saved, with a session gate before the retained audio save, diarization, the title and the summary, and a persist gate in the same main-actor turn as the save.
- Detection stays quiet for the rest of the call after a discard.
- One name for discard on every surface, the notch and the floating pill included.
- The status bar recording block reordered: Keep Recording, Stop, Pause, the screen items, then discard alone.
- The dead "More recording actions" menu and its `compactDiscardAction` parameter removed.
- The design-system entry for stop and discard and the destructive group, with the reference named.
- Swift Testing coverage registered in the gate filters, docs and the affected renders.

### Out of Scope

- Step B: the app-wide menu pass, the Menu panel v2 component and the other 95 dropdowns.
- Converting the status bar menu to a custom panel. Step A only adds and reorders its rows.
- Option B, discard with undo.
- Pushing, installing or driving the app.

### Files Changed

| File | Change |
|------|--------|
| `app/muesli-native/sources/muesli-native-app/muesli-recording-confirmation.swift` | Shared AppKit warning, notes accessory, initial focus and action keys |
| `app/muesli-native/sources/muesli-native-app/meeting-discard.swift` | New: `MeetingDiscardCopy`, `MeetingDiscardSheet`, `MeetingDiscardAnswer`, `MeetingStopPhase`, `MeetingsMeetingActionLayout` |
| `app/muesli-native/sources/muesli-native-app/muesli-controller.swift` | The discard sheet, the processing discard, the stop in flight, the persist gate, the cleanup after a processing discard, the Stop warning's third button, the detection quiet period |
| `app/muesli-native/sources/muesli-native-app/meeting-session.swift` | `shouldAbandonStop` and four gates in `stop` |
| `app/muesli-native/sources/muesli-native-app/meetings-view.swift` | `meetingSections` in the shared order with the discard rows |
| `app/muesli-native/sources/muesli-native-app/meeting-detail-chrome.swift`, `meeting-detail-view.swift` | Discard first in the Delete group, the processing variant, the header button's name |
| `app/muesli-native/sources/muesli-native-app/app-delegate.swift` | The Meeting menu separator, title, key and processing route |
| `app/muesli-native/sources/muesli-native-app/status-bar-controller.swift` | `StatusBarRecordingRow` and the reordered recording block |
| `app/muesli-native/sources/muesli-native-app/today-card-action.swift` | The Stop warning's discard answer |
| `app/muesli-native/sources/muesli-native-app/meetings-list-layout.swift`, `app-state.swift`, `meeting-monitor.swift` | The discard key, the discardable set, the quiet period |
| `notch-indicator-controller.swift`, `floating-indicator-controller.swift` | Help and accessibility text |
| `app/muesli-native/sources/muesli-native-app/meeting-participants-view.swift` | The dead menu removed |
| `app/muesli-native/tests/muesli-tests/meeting-discard-tests.swift` | New suites `MeetingDiscardSheetTests`, `MeetingStopPhaseTests`, `MeetingDiscardOrderTests`, `MeetingStopAbandonGateTests` |
| Existing tests | The Meeting menu, the discard resolution, the Stop warning buttons, the meeting page order |
| `app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift` | Three page renders and two sheet renders |
| `scripts/fork.sh` | The four suites in `TEST_FILTERS` |
| `app/design-system/` | The Stop and Discard entry, the status bar table and a mapping row |
| `app/feature-catalog/`, `app/manual-testing-playbook/`, `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md`, `app/fork/features.tsv`, `README.md` | Docs aligned with stop and discard |
| `app/assets/screenshots/` | The new and changed renders |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

| ID | Requirement |
|----|-------------|
| REQ-001 | A live recording can be stopped and discarded from the Meetings panel, the context menu, the meeting page panel, the Meeting menu, the status bar menu, the notch and the pill, and Option-Command-period runs it from every window |
| REQ-002 | One sheet asks first. Cancel answers Return and Escape, "Stop and process instead" stops with processing, and "Stop and discard" comes last with Command-Delete |
| REQ-003 | A discarded live recording processes nothing: no transcript, summary, notes export, hook, full pass or completion notice |
| REQ-004 | A stop still processing can be discarded until its notes are saved, under the same slot and key as "Discard and stop processing…", and the summary is never sent once the discard is asked before its gate |
| REQ-005 | Every surface lists a meeting's actions in one order with Stop first in Recording and discard first in Delete, a separator and at least two rows below Stop, never an Option alternate of Stop |
| REQ-006 | One name for discard everywhere: sentence case in the panels, title case in the native menus |
| REQ-007 | The Stop warning offers "Discard instead…", which opens the discard sheet once the warning has closed |
| REQ-008 | Written notes can be kept as a note-only meeting through an unticked box |
| REQ-009 | After a discard, detection stays quiet for the rest of the call |
| REQ-010 | The dead "More recording actions" menu is removed, and no new native dropdown is added |
| REQ-011 | The design system documents the action, its order and the sheet with tokens only and the reference named |
| REQ-012 | The build prints `ok`, two gate runs pass at or above 2928 tests, the checkers keep their baselines and `check_set.py` passes |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- The operator can throw away a live recording from the panel they use, with one key, and a stray Return never discards.
- A mistaken Stop can be discarded before the summary is sent.
- `scripts/done-check.sh` fails only on the manual and VoiceOver rows.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS AND DEPENDENCIES

| Risk | Mitigation |
|------|------------|
| A discard lands between the persist check and the save | The check and the save run in one main-actor turn, `passMeetingStopPersistGate` |
| A summary already sent cannot be recalled | The summary gate runs before the call, and the sheet says processing stops before notes are saved, not that nothing was sent |
| AppKit fills Cancel with the system accent | Probed: a bezel colour on an alert button reads back nil, so Cancel keeps Return, the brief's default |
| Option-Command-period is claimed by a system service on the operator's Mac | Checked in the manual pass |
| A processing discard is interrupted by quitting | The stale-live recovery marks the row deletable on the next launch, and nothing deletes automatically |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:design -->
## 7. DESIGN

The approved design is `decision.md` Option A, amended by round two (section 5.4) and placed as Step A by round three (section 6.3). The order and copy come from `round-2/01-order-map.png` and `round-3/ordering.md`. The sheet follows Untitled UI's destructive modal, Radix's AlertDialog for Cancel taking focus and Escape, and React Aria's Dialog for its accessible name, translated to AppKit's `NSAlert`. The panels keep the Menu panel's tokens.
<!-- /ANCHOR:design -->

---

<!-- ANCHOR:questions -->
## 8. OPEN QUESTIONS AND DEFAULTS

1. Cancel keeps Return although macOS 26 fills it with the system accent. Default, pending operator.
2. The keep notes box starts unticked, so the default deletes the draft, as `decision.md` sections 4.1 and 4.4 specify. The base kept the notes by default. Default, pending operator.
3. The status bar menu shows "Discard and Stop Processing…" after a plain Stop, which round two names for the Meeting menu only. Default, pending operator.
4. The processing sheet's destructive button reads "Discard and stop processing", matching its row. Default, pending operator.
<!-- /ANCHOR:questions -->
