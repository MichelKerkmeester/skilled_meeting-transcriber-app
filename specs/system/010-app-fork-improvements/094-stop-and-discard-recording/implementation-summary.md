---
title: "Implementation Summary"
description: "Stop and discard built as Step A of Option A: one discard action with Option-Command-period and one name on every recording surface, one sheet with Cancel on Return and the destructive button last, a discard for a plain Stop still processing through four session gates and a persist gate, discard first in the Delete group and apart from Stop, and the dead participants menu removed. Landed locally on branch q094a as 8b517794 with the screenshots in 901de001. Not pushed or installed, manual and VoiceOver checks deferred to the operator."
trigger_phrases:
  - "stop and discard implementation summary"
  - "phase 94 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/094-stop-and-discard-recording"
    last_updated_at: "2026-12-17T22:00:00Z"
    last_updated_by: "q094a-session"
    recent_action: "Built, gated and recorded Stop and discard on branch q094a"
    next_safe_action: "Operator reviews q094a, installs when idle, ticks scratch/manual.md"
    blockers:
      - "Manual and VoiceOver rows need the installed app on a throwaway recording"
    key_files:
      - "app/muesli-native/sources/muesli-native-app/meeting-discard.swift"
      - "app/muesli-native/sources/muesli-native-app/muesli-controller.swift"
      - "app/muesli-native/sources/muesli-native-app/meeting-session.swift"
      - "app/muesli-native/tests/muesli-tests/meeting-discard-tests.swift"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "q094a-2026-12-17"
      parent_session_id: null
    completion_pct: 90
    open_questions:
      - "Keep Return on Cancel although macOS 26 fills it with the system accent?"
      - "Keep the keep notes box unticked, so the default deletes the draft?"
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
| **Branch** | `q094a` in `~/muesli-recovery/land/q094a/src`, from `35f430ca` |
| **Commits** | `8b517794` code and docs, `901de001` screenshots, then this record |
| **State** | Local only. Not pushed, not installed |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:baseline -->
## Baseline

At `35f430ca` the 093 gates passed with 3012 tests in 264 suites. The checkers read catalog 277 entries and 1020 anchors with the one known agent-terminal finding, playbook 277 and 0, convention 0 and README images PASS.
<!-- /ANCHOR:baseline -->

---

<!-- ANCHOR:what-built -->
## What Was Built

- **One action, one name.** "Stop and discard…" with Option-Command-period leads the Delete group of the Meetings panel, the meeting context menu and the meeting page panel. The Meeting menu sets "Stop and Discard Recording…" behind a separator with the key, never as an Option alternate. The status bar menu leads with Stop and puts discard alone after a separator. The notch, the pill and the page header button say "Stop and discard…".
- **One sheet.** Cancel first on Return and Escape, "Stop and process instead", and "Stop and discard" last with Command-Delete. An unticked "Keep my written notes as a note-only meeting" box when the meeting holds notes. A guard stops two presses from stacking sheets.
- **The Stop warning** gains "Discard instead…", which opens the discard sheet once the warning has closed.
- **Discard after a plain Stop.** A stop in flight per meeting keeps a `MeetingStopPhase`. Until the persist gate, the same slot reads "Discard and stop processing…". The session asks before the retained audio is saved, before diarization, the title and the summary. The persist gate runs in the save's main-actor turn. A discarded stop records no incident, deletes its saved recording, recovery reference, waveform and screen clips, and skips the completion notice and the full pass.
- **Detection** stays quiet for the rest of the calendar event, two minutes at least.
- **The dead menu.** The participants view's "More recording actions" menu and its parameter are gone.
- **Design system.** A README section, an HTML Stop and Discard entry, the status bar table rows and a mapping row, after Untitled UI's destructive modal, Radix's AlertDialog and React Aria's Dialog. No new color role and no raw color.
### Recording confirmation refinement

On `r094a`, `c368f51f` shares the warning header, notes accessory and buttons
through `MuesliRecordingConfirmation`. Cancel takes initial focus even when notes
are present. Both discard variants warn that unchecked notes will be deleted.
A live response only acts on the session that prompted it. The two warnings
cannot queue behind one another. The Stop warning hands off after closing.

The reference run at `c368f51f` drew 207 images. Commit `f3ae171b` updates the
live sheet and the processing panel. The processing fixture uses the same
filter as the live examples to show the entire row, default, pending operator.

### Review refinement

On `o094a`, `94f5ce84` changes docs only. The design-system README gains a
Usage rules heading, so the order, row, sheet, slot and Stop warning rules no
longer read as part of the Part API. The mapping row names
`MuesliRecordingConfirmation` as the one component behind the Stop warning and
both discard sheets, with its Untitled UI reference. No code or render changed.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How Was Delivered

The code reuses the existing discard engine and puts the new rules in pure values in `meeting-discard.swift`, so 21 tests in four new suites pin them, the session gates included on a real `MeetingSession`. The whole set of 207 renders was drawn once at the code commit. The work ran in the main session only. No DeepSeek or Vibe worker was used.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Cancel keeps Return although macOS 26 fills it with the system accent. Default, pending operator | A probe showed `bezelColor` on an `NSAlert` button reads back nil, so AppKit ignores it. The brief's default keeps Return on Cancel |
| The keep notes box starts unticked, so the default deletes the draft. Default, pending operator | `decision.md` 4.1 and 4.4 specify it. The base kept the notes by default, so this changes behaviour the operator should confirm |
| The status bar menu shows "Discard and Stop Processing…" after a plain Stop. Default, pending operator | Round two names it for the Meeting menu only, but the operator asked for the same slot after Stop |
| The processing sheet's destructive button reads "Discard and stop processing". Default, pending operator | It matches its row |
| The live and Today panel renders are filtered by "stop" | The panel's height cap hides the Delete group below Recording and Organize |
| `StandardMenuShortcutTests` stays out of `TEST_FILTERS` | Its attached-sheet test fails headless in this harness on an unchanged line. The Meeting menu check runs in `MeetingDiscardOrderTests` |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

The refinement build at `c368f51f` passed the staged app checks. Both gates
passed 3034 tests in 268 suites with zero failures. The new sheet test covers
Cancel focus and the notes warning in both modes. All 207 renders were linked
and none were blank. The installed app and VoiceOver checks remain manual.

The review build at `94f5ce84` in `muesli-fork-o094a` passed the staged app
checks with build exit 0. Both gates passed 3034 tests in 268 suites with zero
failures. The 207 committed renders still pass `check_set.py`.

The following table records the original build.

| Check | Result |
|-------|--------|
| Full gate on the working tree before the commit | 3033 tests in 268 suites passed, exit 0 |
| Build | `scratch/build.log` at `901de001`: the staged app passed signature, settings and marker checks, build exit 0. Not installed |
| Gate 1 | `scratch/gate1.log` at `901de001`: 3033 tests in 268 suites passed, gate exit 0 |
| Gate 2 | `scratch/gate2.log` at `901de001`: 3033 tests in 268 suites passed, gate exit 0 |
| Checkers at HEAD | Catalog 277 entries, 1037 anchors and the one known finding. Playbook 277 and 0. Convention 0. README images PASS |
| Renders | 207 pictures in one run at `8b517794`. `check_set.py` with plain python3: 207 linked, 207 on the contact sheet, 0 blank, PASS |
| done-check | See below |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

- The controller seam test of decision 4.6 item 7 is not written. The persist gate and the session gates are covered by pure and session tests, and the seam would need a live capture in the controller.
- Whether `MeetingSummaryClient.summarize` stops early on task cancellation was not read. The summary gate makes the common case safe.
- A discard landing while the summary request is already in flight cannot recall it. The sheet says processing stops before notes are saved.
- The manual and VoiceOver rows wait for an install on a throwaway recording.
<!-- /ANCHOR:limitations -->
