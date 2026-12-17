---
title: "Implementation Summary"
description: "With calendar auto-record on, a detected call whose room matches a calendar event records without the prompt, late joins included, and Aside is read for meeting URLs; handed back as a patch."
trigger_phrases:
  - "auto record calendar calls implementation summary"
  - "muesli calendar call auto record"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/042-auto-record-calendar-calls"
    last_updated_at: "2026-12-11T17:00:00Z"
    last_updated_by: "claude-opus"
    recent_action: "Wrote scratch/042.patch (9 files), which applies to 250fa18"
    next_safe_action: "Operator merges the patch with the theme work, commits, builds and installs"
    blockers: []
    key_files:
      - "muesli-app/native/muesli-native/sources/muesli-native-app/scheduled-meeting-notification-policy.swift"
      - "muesli-app/native/muesli-native/sources/muesli-native-app/muesli-controller.swift"
      - "muesli-app/native/muesli-native/sources/muesli-native-app/meeting-candidate-resolver.swift"
    completion_pct: 100
    open_questions:
      - "Should a calendar-proximity call with no room URL also record when calendar auto-record is on?"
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
| **Spec Folder** | 042-auto-record-calendar-calls |
| **Status** | Complete |
| **Completed** | 2026-12-11 |
| **Level** | 2 |
| **Built from** | nested repo main `250fa18`, in the clone `~/muesli-recovery/042`, uncommitted |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

### Phase 42: auto-record-calendar-calls

With "Auto-record calendar meetings" on, a detected call whose room URL equals a calendar event's room starts recording without the prompt, on any platform. The match covers events that are running or start within five minutes, so a call that joins after the 600 second start window still records while its event runs. The calendar-start path now records a detected call in the event's room instead of asking. A call in another room, or with no room URL, still gets the 15 second prompt and the old suppression. Nothing starts while a recording runs, each detected session gets one automatic attempt, and a failed start shows the prompt.

Aside (`at.studio.AsideBrowser`) is a meeting browser: its helper audio is attributed to it and its active tab URL is read through ScriptingBridge, which its Chromium scripting suite supports with the same keys as Chrome. It also appears in the per-app mute list.

### Files Changed

| File | Action | Purpose |
|------|--------|---------|
| `scheduled-meeting-notification-policy.swift` | Modified | `recordDetectedCall` and `shouldAutoRecordDetectedCall` |
| `muesli-controller.swift` | Modified | Both auto-record paths use the policy |
| `meeting-detector.swift`, `meeting-candidate-resolver.swift`, `browser-meeting-activity-collector.swift`, `muesli-settings-options.swift` | Modified | Aside listed |
| `meeting-notification-controller-tests.swift`, `google-calendar-tests.swift`, `meeting-candidate-resolver-tests.swift` | Modified | Three new tests, one updated |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

Written by hand, tests first, in the clone. No workers. The red run built the three suites over the `250fa18` sources in a throwaway worktree.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Match by room URL only, through `matchingCalendarEvent(for:)` | The operator bound the match to it; proximity alone cannot tell this call from another one during the event |
| Start the calendar-path recording through `startRecordingFromDetectedMeeting` | Auto-stop follows the detected call, as when the prompt is accepted |
| No description line under the toggle | The row has none today, and the row sits in `settings-view.swift`, which the theme work changes |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Test first | `red-tests-first.log`: build errors, no member `shouldAutoRecordDetectedCall`, no member `recordDetectedCall`, extra argument `detectedCallMatchesEvent` |
| Gate, twice | `Test run with 1961 tests in 167 suites passed` both runs; baseline 1958 in 167; the 3 added tests sit in suites already in `TEST_FILTERS` |
| Build | `ok ... signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata` (staging only, `~/muesli-recovery/042-work/build.log`) |
| Patch | `scratch/042.patch`, 9 files modified, `git apply --check` on a fresh `250fa18` checkout exits 0 |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. Reading Aside's URL needs macOS Automation consent for Muesli to control Aside; without it the call stays URL-less and keeps the prompt.
2. A calendar-proximity call with no room URL still asks.
3. Not installed and not seen in the running app.
<!-- /ANCHOR:limitations -->
