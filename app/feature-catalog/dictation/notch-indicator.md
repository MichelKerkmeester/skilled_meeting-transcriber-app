---
title: "Notch recording indicator"
description: "The notch surface shows dictation and meeting activity around the camera notch and reports outcomes beside it."
trigger_phrases:
  - "notch recording indicator"
  - "notch indicator"
  - "activity around the camera notch"
  - "recording indicator style notch"
version: 1.1.0.0
---

# Notch recording indicator

## 1. OVERVIEW

The notch surface shows dictation and meeting activity around the camera notch and reports outcomes beside it.

The user meets it on a display with a camera housing after choosing the Notch style for the recording indicator.

---

## 2. HOW IT WORKS

The live instruction panel draws through `NotchLiveInstructionView` with `NotchInstructionLogic` in `design-system/organisms/notch-instruction.swift`. The working state shows the textSecondary spinner, the latest safe operation summary and a pinned Cancel. The review state leads with the amber Review needed line, gives Review in app the sole primary action with its arrow glyph and groups Dismiss and Review in app on one baseline. A held Space from the former Cancel position cannot dismiss the result and focus moves to Review in app. The Settings preview labels its state trigger Preview state and opens the four states in the action panel with the current state checked, keeps the sample-only caption visible and shrinks the stage on a short display before losing the caption or Done.


`NotchIndicatorController` owns presentation only. Recording and meeting state stay in the controller that drives it, and `show` receives that state as `title`, `detail`, `recording`, `paused`, `meeting`, `handsFree`, `active`, `icon` and `accent`, plus the instruction, status and notice parameters. `resolve` in `NotchIndicatorGeometry` builds the wings from the left and right auxiliary top areas and needs matching top edges and a cutout narrower than half the screen. `presentation` places a bar at the screen top when no camera housing resolves. `rightWingWidth` shortens the right wing to leave room for the menu bar.

`NotchStatus` selects the kind of message: loading, warning, success or cursor. `NotchOutcome` maps a result to the titles "Done", "Needs input" and "Failed", and `duration` keeps "Needs input" open while "Done" and "Failed" dismiss themselves. `NotchToolResult` bounds each computer use summary to 180 characters. `amplitude` in `NotchWaveformLevel` turns the recorded level into a bar height. `NotchActivityVisibility` keeps the panel alive while the activity is active or still dismissing.

While a meeting records, the notch draws the recording island through `RecordingIslandView`. Close, the running recorded time, nine solid waveform bars, pause and stop sit in fixed slots with one 12 point gap between what each of them draws and the same at each end, so the label never crowds the close button and the pill never changes width while the level moves. The bars read the meeting level on the full indicator scale, never fall below a 3 point minimum and ripple out from the centre, so a quiet room still reads as live instead of as a dotted line, and Reduce Motion holds them as a standing shape. Paused holds the bar slot as one flat line and shows Paused in amber with the standing recorded-time clock beside it. The label is one line, so the floating capsule keeps air above and below it. A notice, such as a dictation that could not be pasted, replaces the label. `labelWidth(notice:floating:)` widens the pill to the left until the sentence reads in full, up to 400 points, so the waveform, pause and stop keep their place and an open panel below does not move. Beside a camera housing the notice also gets a second line that names the meeting. The classic pill grows with its notice through `meetingFeedbackSize`. A dragged one returns to its place afterwards, even beside a screen edge. Beside a camera housing the left wing carries close, the label and the waveform while pause and stop stay inside the 78 point right clearance. Without a housing the island floats as one capsule 3 points below the screen edge, inside the menu bar height.

Settings lists "Recording indicator style" and writes the `notch` case of `RecordingIndicatorStyle`, which sets `indicatorAnchor` to notch and calls `refreshIndicatorVisibility`. `refreshNotchFeedbackPlacement` in the floating controller hands a message back to the floating pill when the current display loses its housing. When the meeting transcript is enabled during a recording, hovering the notch opens the transcript and leaving it closes the transcript after a short delay.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/notch-indicator-controller.swift` | Handler | line 237: NotchIndicatorController owns the notch panel, its geometry, its statuses and its outcomes; line 139: recordingIsland sizes the meeting island beside a housing or as a floating capsule |
| `native/sources/native-app/recording-island.swift` | Handler | line 18: RecordingIslandLayout holds the island's even slots, wing widths and bar frames; line 121: RecordingIslandView draws close, the recorded time, the live waveform, pause and stop |
| `native/sources/native-app/floating-indicator-controller.swift` | Handler | Feeds the notch surface from the dictation state and takes messages back through `refreshNotchFeedbackPlacement` |
| `native/sources/native-app/settings-definitions.swift` | Handler | The `indicator_style` definition selects the notch presentation |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/notch-indicator-tests.swift` | Automated test | Checks geometry resolution, the recording island wings, floating capsule, notice width and bar frames, the classic notice pill, notch notices and pointer behavior for `NotchIndicatorController` |

---

## 4. SOURCE METADATA

- Group: Dictation
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `dictation/notch-indicator.md`
- Origin: upstream

Related references:
- [floating-indicator.md](floating-indicator.md) - Floating recording indicator
- [indicator-style.md](indicator-style.md) - Recording indicator style
