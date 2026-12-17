---
title: "Implementation Plan: Phase 94: stop-and-discard-recording"
description: "How Step A of stop and discard is built: pure values for the names, the sheet, the stop phase and the panel order, a controller sheet and processing discard over the existing discard engine, four session gates and a persist gate, the five surfaces reordered, and the dead menu removed."
trigger_phrases:
  - "stop and discard plan"
  - "phase 94 plan"
  - "discard recording plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 94: stop-and-discard-recording

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Swift 6, SwiftUI and AppKit, Swift Testing |
| **Package** | `app/muesli-native`, target `MuesliNativeApp` |
| **Gate** | `scripts/fork.sh` `TEST_FILTERS`, run by `~/muesli-recovery/q061-work/bin/gate.sh` |
| **Clone** | `~/muesli-recovery/land/q094a/src`, branch `q094a` from `35f430ca` |

### Overview

The live discard engine, `MeetingSession.discard()`, already skips the whole pipeline, so Step A reuses it. New pure values in `meeting-discard.swift` hold the one name, the sheet and its answers, the stop phase and the Meetings panel order, so tests pin them without a recording. The controller builds one sheet for every path, keeps a stop in flight per meeting so a discard can land before the save, and cleans up what a processing stop had made. The five surfaces take the round-two order.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] 093 passed its gates, per `~/muesli-recovery/builds/q093-summary.md`: 3012 tests in 264 suites twice
- [x] Option A of `decision.md` approved, and Step A placed first by "Approve A then B (Recommended)"
- [x] The operator's dropdown and component-reference rules read, and the c107 reference read for 094
- [x] The default for a blue default button named in the brief: keep Return on Cancel

### Definition of Done
- [x] `bash scripts/fork.sh build` prints its `ok` line on the final app tree
- [x] Two gate runs pass with zero failures at or above 2928 tests, the new suites running
- [x] Checkers keep their baselines and `check_set.py` passes on the full screenshot set
- [x] `scripts/done-check.sh` fails only on the manual and VoiceOver rows
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

```text
panel row / menu item / notch / pill / Stop warning "Discard instead…"
   -> discardMeetingWithConfirmation()            (live)
   -> discardProcessingMeetingWithConfirmation()  (after a plain Stop, before the save)
        -> presentDiscardSheet(MeetingDiscardSheet) -> discardAlert(for:) -> NSAlert
             Cancel (Return, Escape) | Stop and process instead | Stop and discard (Command-Delete)
live:       discardMeetingRecording -> MeetingSession.discard() -> resolve row -> quiet detection
processing: MeetingStopPhase.requestDiscard() + task.cancel()
              -> MeetingSession.stop gates: recording ready, diarization, title, summary
              -> passMeetingStopPersistGate (same main-actor turn as the save)
              -> resolveProcessingMeetingAfterDiscard: recording, clips, row
```

`AppState.discardableStopMeetingIDs` tells the views which processing meetings still take a discard. `StatusBarRecordingRow` and `MeetingsMeetingActionLayout` hold the order the menus and panels draw.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

1. Pure values: names, sheet, answers, stop phase, panel order.
2. Controller: the sheet, the guard, the Escape monitor, the Stop warning's third button, the processing discard, the persist gate, the cleanup and the quiet period.
3. Session gates in `MeetingSession.stop`.
4. Surfaces: Meetings panel and context menu, meeting page, Meeting menu, status bar, notch and pill, header button, and the dead menu removed.
5. Tests, gate filters, renders, design system and docs.
6. Build, two gates, done-check, commits.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

- `MeetingDiscardSheetTests`: titles, button order and keys, answers, the keep notes box, the resolution and the Stop warning's third button.
- `MeetingStopPhaseTests`: discard request, progress, the persist gate, refusal after the save and the quiet period.
- `MeetingDiscardOrderTests`: the Meetings panel, the meeting page, the Meeting menu, the status bar rows, one name and one shortcut row.
- `MeetingStopAbandonGateTests`: a real `MeetingSession` on the contract producer, which throws before the recording is ready, throws at the summary gate with no summary request, and asks four times and sends one summary when nobody discards.
- Updated: the Meeting menu check, the discard resolution, the Stop warning buttons and the live meeting page order.
- The controller seam test of decision 4.6 item 7 is not written. The persist gate's refusal is covered by the pure phase and the session gates, and the seam would need a live capture in the controller.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

093's head `35f430ca`. Step B starts after Step A lands and reuses `StatusBarRecordingRow` for its status panel order test.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Nothing is pushed. Drop the branch `q094a`, or revert its commits, to return to `35f430ca`. No data migration runs, and no stored setting changes.
<!-- /ANCHOR:rollback -->
