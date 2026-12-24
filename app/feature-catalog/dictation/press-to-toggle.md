---
title: "Press to toggle"
description: "A key combination can be set to start dictation on one press and stop it on the next press."
trigger_phrases:
  - "press to toggle"
  - "toggle dictation"
  - "press once to record"
  - "dictation recording mode"
version: 1.0.0.0
---

# Press to toggle

## 1. OVERVIEW

A key combination can be set to start dictation on one press and stop it on the next press.

The user chooses the mode in the "Shortcuts" screen under "Recording mode" in the "Options" section.

---

## 2. HOW IT WORKS

`AppConfig` stores the mode in `dictationCombinationActivation`, which is `.pushToTalk` or `.toggle`. Toggle mode applies only when `dictationHotkey` is a key combination. With `.toggle`, a single key press calls `fireCombinationToggle`, which calls `onToggleStart`. The next press calls `onToggleStop`. The controller sets `combinationToggleRequiresHold` to false on the dictation monitor, so the press does not wait for a hold. Escape cancels a hands-free take.

The "Options" section of the "Shortcuts" screen shows a "Recording mode" menu backed by the `dictation_activation` setting, with the detail "Dictation: hold to talk, or press once to start and again to stop". Its choices are "Hold to talk" and "Press to toggle". The menu is disabled while push to talk is off, while a shortcut is being recorded and while a dictation session is active. The mode-dependent prompt is `dictationStartPrompt`, which the floating indicator shows while the pointer hovers over it, not a caption under "Dictation": "Hold <shortcut label> to dictate" in hold mode and "Press <shortcut label> to dictate" in toggle mode.

Selecting "Press to toggle" while the shortcut is a bare modifier starts a shortcut capture. `updateDictationCombinationActivation` rejects toggle mode without a combination, and the setting reports "Choose a modifier + key before enabling Press to toggle." Assigning a bare modifier shortcut later returns the mode to `.pushToTalk`.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/models.swift` | Shared | line 2213: dictationCombinationActivation stores the chosen mode and isDictationCombinationToggle requires a saved key combination |
| `native/sources/native-app/hotkey-monitor.swift` | Handler | Fires the toggle on the key press when the monitor does not require a hold |
| `native/sources/native-app/settings-definitions.swift` | Handler | Defines the "Dictation recording mode" setting with the "Hold to talk" and "Press to toggle" choices |
| `native/sources/native-app/shortcuts-view.swift` | Handler | Shows the "Recording mode" menu in the "Options" section with its detail line |
| `native/sources/native-app/controller.swift` | Handler | updateDictationCombinationActivation validates the mode and handleToggleStart and handleToggleStop run the session |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/models-tests.swift` | Automated test | Covers the immediate toggle gesture and the saved activation value |
| `native/tests/transcriber-tests/computer-use-settings-tests.swift` | Automated test | Covers the recording mode setting transaction and the reset to push to talk |

---

## 4. SOURCE METADATA

- Group: Dictation
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `dictation/press-to-toggle.md`
- Origin: upstream

Related references:
- [push-to-talk.md](push-to-talk.md) - Hold the shortcut to record
- [dictation-hotkey.md](dictation-hotkey.md) - The shortcut that runs dictation
