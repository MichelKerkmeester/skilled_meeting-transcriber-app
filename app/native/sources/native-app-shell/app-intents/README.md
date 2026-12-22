---
title: "App Intents: Shortcuts Entry Points"
description: "This folder holds the App Intents that start and stop dictation and meeting recordings and read the latest dictation text or meeting notes."
trigger_phrases:
  - "app intents folder"
  - "Skilled Transcriber shortcuts"
  - "start meeting intent"
  - "last dictation intent"
version: 1.0.0.0
---

# App Intents: Shortcuts Entry Points

---

## 1. OVERVIEW

`app-intents/` holds the App Intents that expose Skilled Transcriber dictation and meeting actions to Shortcuts and Siri. Each intent is a struct that conforms to `AppIntent`. `TranscriberAppShortcuts` lists each intent with the phrases that invoke it. The package manifest builds the folder as part of the TranscriberAppShell executable target, which depends on `TranscriberApp`.

The start and stop intents set `openAppWhenRun` and call `TranscriberShortcutsRuntime.waitForController()` before they touch `TranscriberController`. The read intents skip the controller and open a `DictationStore` through `TranscriberShortcutsStore.open()`, so they return saved text even while Skilled Transcriber is closed.

---

## 2. KEY FILES

| File | Responsibility |
| --- | --- |
| `get-last-dictation-intent.swift` | Returns the `rawText` of the newest dictation or throws `TranscriberShortcutsError.noDictations`. |
| `get-last-meeting-intent.swift` | Reads the recent meetings, skips ones still recording or processing and returns the first non-empty notes or transcript. |
| `app-shortcuts.swift` | Defines `TranscriberAppShortcuts`, which pairs each intent with phrases, a short title and a system image. |
| `shortcuts-error.swift` | Defines `TranscriberShortcutsError` with the cases `noDictations`, `noMeetings` and `notRunning`, plus the localized string for each case. |
| `shortcuts-runtime.swift` | Waits on the main actor for `TranscriberController.current` and throws `TranscriberShortcutsError.notRunning` when the wait runs out. |
| `shortcuts-store.swift` | Opens a `DictationStore` at the database URL built from `AppIdentity.supportDirectoryURL` and runs `migrateIfNeeded()` before use. |
| `start-dictation-intent.swift` | Calls `startDictationForShortcuts()` after `waitForController()` and returns the result. |
| `start-meeting-intent.swift` | Declares a title parameter, calls `startMeetingRecordingForShortcuts` with it after `waitForController()` and returns the result. |
| `stop-dictation-intent.swift` | Calls `stopDictationForShortcuts()` after `waitForController()` and returns the result. |
| `stop-meeting-intent.swift` | Calls `stopMeetingRecordingForShortcuts()` after `waitForController()` and returns the result. |

---

## 3. RELATED

- [native-app-shell README](../README.md): the folder above.
- [ARCHITECTURE.md](../../../../ARCHITECTURE.md): the app architecture document.
- [maintenance README](../../../../maintenance/README.md): section 3 holds the test gate command.
