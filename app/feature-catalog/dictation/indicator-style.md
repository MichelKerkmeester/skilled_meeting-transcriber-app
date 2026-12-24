---
title: "Recording indicator style"
description: "The recording indicator style chooses between the classic floating pill, the minimal style and the notch surface."
trigger_phrases:
  - "recording indicator style"
  - "classic floating pill"
  - "minimal indicator"
  - "indicator style notch"
version: 1.0.0.0
---

# Recording indicator style

## 1. OVERVIEW

The recording indicator style chooses between the classic floating pill, the minimal style and the notch surface.

The user meets it in Settings as the "Recording indicator style" row, and each style carries a preview of the indicator at rest and while recording.

---

## 2. HOW IT WORKS

`RecordingIndicatorStyle` has three cases: `classic`, `minimal` and `notch`. `title` reads the row title from `RecordingIndicatorStyleLogic`, so the cards read "Classic", "Minimal" and "Notch". `RecordingIndicatorStyleLogic` owns the row models, descriptions "A compact floating capsule.", "A quiet bar until you start recording." and "Activity around your camera notch." and the preview pairs. Classic and Minimal keep both previews even where they match while recording.

`recordingIndicatorStyle` on `AppConfig` reads the saved pair and returns notch when `indicatorAnchor` is notch, minimal when `indicatorHoverStyle` is shortcutPill, and classic otherwise. `selectRecordingIndicatorStyle` writes the pair back. Choosing notch stores the previous floating anchor in `savedFloatingIndicatorAnchor`, and leaving notch restores that anchor or falls back to top center.

`RecordingIndicatorStylePicker` draws the Recording indicator title, one shared Style, At rest and Recording header row and three full-width radio rows of 166 points with a 12 point radius. Each row holds a radio, the style name, its description and two inert 150 by 124 point dark preview fields with crisp white and recording role controls. The selected row carries the 2 point defaultAccent inset border and keyboard focus draws a separate 2 point accentText ring outside the row. Settings lists "Recording indicator style" with the choices "Classic floating pill", "Minimal" and "Notch" and reads the current style. The "Floating indicator position" row is unavailable while the style is notch, with the message "Switch to a floating indicator before changing its position."

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/design-system/organisms/recording-indicator-picker.swift` | Component | line 52: RecordingIndicatorStyle names the three styles, their labels and their descriptions |
| `native/sources/native-app/recording-indicator-style-picker.swift` | Shared | `recordingIndicatorStyle` and `selectRecordingIndicatorStyle` map the saved anchor and hover pair to the three styles and keep `savedFloatingIndicatorAnchor` |
| `native/sources/native-app/models.swift` | Shared | Stores `indicatorAnchor`, `indicatorHoverStyle` and `savedFloatingIndicatorAnchor` |
| `native/sources/native-app/settings-definitions.swift` | Handler | The `indicator_style` and `indicator_position` definitions save the choice and refresh visibility |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/recording-indicator-style-tests.swift` | Automated test | Renders `RecordingIndicatorStylePicker` and checks `selectRecordingIndicatorStyle` round trips and the legacy style mapping |

---

## 4. SOURCE METADATA

- Group: Dictation
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `dictation/indicator-style.md`
- Origin: upstream

Related references:
- [floating-indicator.md](floating-indicator.md) - Floating recording indicator
- [notch-indicator.md](notch-indicator.md) - Notch recording indicator
