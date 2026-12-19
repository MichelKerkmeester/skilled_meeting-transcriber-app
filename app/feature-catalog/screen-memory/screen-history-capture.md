---
title: "Screen history capture"
description: "Time Turner checks the focused window at the chosen interval and saves a capture with its recognized text when the screen changes."
trigger_phrases:
  - "screen history capture"
  - "time turner capture"
  - "pause screen history"
  - "check screen every"
version: 1.0.0.0
---

# Screen history capture

## 1. OVERVIEW

Time Turner checks the focused window at the chosen interval and saves a capture with its recognized text when the screen changes.

You meet it in the Time Turner screen, where the History tab shows the captures for a day. The Time Turner menu in the menu bar offers the pause controls.

---

## 2. HOW IT WORKS

### Capture

`VisualMemoryController` runs the ambient loop while `time_turner_enabled` is on. Turning the setting on requires Screen Recording and Accessibility. On each pass the controller reads the frontmost app and its focused window. It captures that window with `SCScreenshotManager` and sends the image to `VisualMemoryEncoding`. That type runs OCR, encodes a HEIC image and builds a fingerprint. The wait between passes comes from `timeTurnerInterval`. The menu sets the interval in seconds.

### Skips and pauses

An unchanged screen is not stored again. The controller compares the new fingerprint and text with the last saved values and also checks that the same app still fronts the same window. It skips a capture when the app is excluded, when the window title holds a private browsing marker or when the focused field is a secure text field.

Capture pauses when the Mac sleeps, when the screen locks, when the user is idle, when a meeting screen recording runs or when free disk space runs low. `toggleAmbientPause` pauses and resumes capture on demand. The Time Turner controls show `ambientStatus`. The Time Turner menu offers "Pause Capture" or "Resume Capture".

### Settings

The "Check screen every" menu in Time Turner settings chooses the interval. "Pause on inactivity" pauses capture after a minute without keyboard or mouse input.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `muesli-native/sources/muesli-native-app/visual-memory-controller.swift` | Handler | line 26: VisualMemoryController captures the focused window, applies the pause gates and updates the catalog |
| `muesli-native/sources/muesli-native-app/visual-memory-encoding.swift` | Shared | line 12: VisualMemoryEncoding runs OCR, encodes HEIC data and builds a fingerprint |
| `muesli-native/sources/muesli-core/visual-memory-store.swift` | Shared | line 49: VisualMemoryStore keeps the capture catalog and media files |
| `muesli-native/sources/muesli-native-app/time-turner-view.swift` | Handler | line 121: TimeTurnerControls shows the capture status and the pause control |
| `muesli-native/sources/muesli-native-app/time-turner-page.swift` | Handler | line 62: TimeTurnerPage shows the History tab and the selected day |
| `muesli-native/sources/muesli-native-app/time-turner-settings-view.swift` | Handler | line 14: TimeTurnerSettingsView holds the interval and inactivity controls |
| `muesli-native/sources/muesli-native-app/muesli-settings-definitions.swift` | Shared | registers the "Check screen every" setting and the inactivity pause toggle |
| `muesli-native/sources/muesli-native-app/models.swift` | Shared | line 2328: timeTurnerInterval stores the interval value |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `muesli-native/tests/muesli-tests/time-turner-pause-state-tests.swift` | Automated test | Checks TimeTurnerPauseState across wake, lock and manual pause |
| `muesli-native/tests/muesli-tests/visual-memory-store-tests.swift` | Automated test | Covers VisualMemoryStore storage and VisualMemoryEncoding compaction |
| `muesli-native/tests/muesli-tests/time-turner-recap-tests.swift` | Automated test | Runs VisualMemoryController with capture off and checks retention |

---

## 4. SOURCE METADATA

- Group: Screen memory
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `screen-memory/screen-history-capture.md`
- Origin: upstream

Related references:
- [time-turner.md](time-turner.md) - Time Turner screen history
- [time-turner-settings.md](time-turner-settings.md) - Time Turner settings
