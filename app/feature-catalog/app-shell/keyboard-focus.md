---
title: "Keyboard focus rings"
description: "The shared focus modality shows a focus ring only after keyboard navigation moved focus and clears every stuck ring on a pointer press."
trigger_phrases:
  - "keyboard focus ring"
  - "focus ring after mouse click"
  - "focus modality"
  - "stuck focus ring"
version: 1.0.0.0
---

# Keyboard focus rings

## 1. OVERVIEW

The shared focus modality shows a focus ring only after keyboard navigation moved focus and clears every stuck ring on a pointer press.

A person meets it on every custom control: buttons, icon buttons, player controls, the floating glass button, switches, sliders, menu triggers, tags, sidebar rows, underline tabs, toolbar tabs, recording indicator rows and the notch instruction controls.

---

## 2. HOW IT WORKS

One app-level local event monitor in `TranscriberFocusModality` records whether the last focus movement came from the pointer or the keyboard. A mouse down sets the pointer modality and a keyboard focus key sets keyboard modality. The focus keys are Tab, Return, Space, keypad Enter, the arrows, Home, End, Page Up and Page Down, so typing letters and Command shortcuts leave the modality alone. A launch starts in pointer modality and typing in a text field or editor keeps it there: the monitor ignores typing keys sent to a field editor or text editor, while Tab leaving either editor still arms keyboard focus for the next control. The observable value lives in `TranscriberFocusModality.shared`, installed by `AppDelegate.applicationDidFinishLaunching` before any window opens.

`TranscriberFocusModalityLogic.showsFocusRing` is the single rule every custom ring reads. Forced gallery focus still draws its ring. A real focus draws the ring only when the modality is keyboard. A pointer press therefore hides the ring on every focused control at once, and focus leaving still clears it. Disabled controls never draw it.

The shared button chrome behind `TranscriberButtonStyle` and `TranscriberIconButtonStyle`, the player button, the floating glass button, the switch track, the sidebar row and header styles, the popup trigger, the time link, the removable tag, the recording indicator row, the notch instruction buttons, the slider thumb, the dictionary match cell, the sidebar shortcut hint and the Privacy explanation all read the shared rule. The underline and toolbar tab styles each draw their ring in a per-button chrome, and one row draws one ring: the tab button that holds focus takes it, otherwise the selected tab takes it while the row alone holds focus. The arrow keys leave from the focused tab and carry its focus along. macOS gives single tabs focus only while its Keyboard navigation setting is on. The text fields, search bars, inline text cells and the focusable tab containers keep their system focus effect disabled where their own custom focus chrome owns the look.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/design-system/tokens/focus-modality.swift` | Shared | line 18: TranscriberFocusModalityLogic holds the focus ring rule, the responder roles and the keyboard focus keys |
| `native/sources/native-app/design-system/tokens/focus-modality.swift` | Shared | line 74: TranscriberFocusModality observes the local pointer and keyboard event monitor |
| `native/sources/native-app/design-system/tokens/focus-modality.swift` | Shared | line 166: transcriberTabButtonFocus binds a tab button to its row's focus state |
| `native/sources/native-app/app-delegate.swift` | Handler | line 39: TranscriberFocusModality installs the focus modality monitor at launch |
| `native/sources/native-app/design-system/atoms/button-style.swift` | Shared | line 225: showsFocus gates the shared button ring on keyboard navigation |
| `native/sources/native-app/design-system/atoms/screen-control-styles.swift` | Shared | line 160: TranscriberUnderlineTabButtonStyle routes each tab through its own focus chrome |
| `native/sources/native-app/design-system/molecules/underline-tabs.swift` | Shared | line 341: TranscriberUnderlineTabButtonStyle rings the focused tab button or the selected tab while the row holds focus |
| `native/sources/native-app/design-system/molecules/toolbar-tabs.swift` | Shared | line 387: TranscriberToolbarTabButtonStyle rings the focused tab button or the open tab while the row holds focus |
| `native/sources/native-app/design-system/molecules/toolbar-tabs.swift` | Shared | line 387: TranscriberToolbarTabButtonStyle gates the toolbar tab ring on keyboard navigation |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/design-system-atom-tests.swift` | Automated test | Checks the focus ring rule, event and responder transitions, typing in a field editor and text editor, rendered button, switch, slider, glass, notch, tag and privacy chrome under pointer and keyboard modality, and real focus walking whole underline and toolbar tab rows |
| `native/tests/transcriber-tests/meetings-area-design-tests.swift` | Automated test | Checks the Privacy explanation wording and pure hover or keyboard focus rule |

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/keyboard-focus.md`
- Origin: fork-changed (mode-style-references)

Related references:
- [theme.md](theme.md) - The theme tokens and the shared focus ring metrics
- [shortcuts-screen.md](shortcuts-screen.md) - The keyboard shortcuts of the app
