---
title: "Shortcuts app actions"
description: "The app intents give the Shortcuts app and Siri actions that start and stop dictation or a meeting recording and read back the last dictation or the last meeting notes."
trigger_phrases:
  - "shortcuts app actions"
  - "start dictation shortcut"
  - "stop meeting recording shortcut"
  - "get last dictation"
  - "app intents"
version: 1.0.0.0
---

# Shortcuts app actions

## 1. OVERVIEW

The app intents give the Shortcuts app and Siri actions that start and stop dictation or a meeting recording and read back the last dictation or the last meeting notes.

A user adds the actions to a shortcut or runs them with Siri. The read actions also work while Skilled Transcriber is closed.

---

## 2. HOW IT WORKS

### The actions

`TranscriberAppShortcuts` declares the actions the Shortcuts app lists for Skilled Transcriber: "Start Dictation", "Stop Dictation", "Start Meeting Recording", "Stop Meeting Recording", "Get Last Dictation" and "Get Last Meeting Notes". Each action carries a spoken phrase built on `applicationName`, such as "Start dictation in Skilled Transcriber", and a system image for the Shortcuts app. In this fork `scripts/app.sh build` builds the app through xcodebuild, so the app carries the App Intents metadata file, which the build script names as what lets the Shortcuts app, Siri and Spotlight find the actions.

### Capture actions

The dictation and meeting actions set `openAppWhenRun` to true so the system opens Skilled Transcriber before the action runs. They call `waitForController` from `TranscriberShortcutsRuntime`, which polls `TranscriberController.current` until the controller exists and throws `TranscriberShortcutsError.notRunning` when it does not. "Start Dictation" then calls `startDictationForShortcuts`, which returns false while another dictation or a meeting transition is in progress, or before onboarding is complete. "Stop Dictation" calls `stopDictationForShortcuts`. "Start Meeting Recording" takes a "Title" parameter, which defaults to "Meeting", and calls `startMeetingRecordingForShortcuts`. "Stop Meeting Recording" calls `stopMeetingRecordingForShortcuts`, which also cancels a preparation that has not started recording yet. Every capture action returns a Boolean to the shortcut.

### Read actions

"Get Last Dictation" and "Get Last Meeting Notes" open the app database through `TranscriberShortcutsStore.open`, which resolves the support folder of the running app and opens `transcriber.db` for reading. The dictation action returns the text of the newest dictation. The meeting action walks the recent meetings, skips the ones that still record or process and returns the formatted notes, or the transcript when no notes exist. A missing record raises `noDictations` or `noMeetings` from `TranscriberShortcutsError`, and each case carries the message the Shortcuts app shows.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app-shell/app-intents/app-shortcuts.swift` | Handler | line 8: TranscriberAppShortcuts lists the actions with their titles and spoken phrases |
| `native/sources/native-app-shell/app-intents/start-dictation-intent.swift` | Handler | Starts hands-free dictation through the running app |
| `native/sources/native-app-shell/app-intents/stop-dictation-intent.swift` | Handler | Stops an active dictation and pastes the transcript |
| `native/sources/native-app-shell/app-intents/start-meeting-intent.swift` | Handler | Starts a meeting recording and takes the title parameter |
| `native/sources/native-app-shell/app-intents/stop-meeting-intent.swift` | Handler | Stops the meeting recording |
| `native/sources/native-app-shell/app-intents/get-last-dictation-intent.swift` | Handler | Returns the text of the newest dictation |
| `native/sources/native-app-shell/app-intents/get-last-meeting-intent.swift` | Handler | Returns the notes or the transcript of the newest finished meeting |
| `native/sources/native-app-shell/app-intents/shortcuts-runtime.swift` | Shared | Waits for the app controller after a cold launch |
| `native/sources/native-app-shell/app-intents/shortcuts-store.swift` | Shared | Opens the app database without the app controller |
| `native/sources/native-app-shell/app-intents/shortcuts-error.swift` | Shared | Carries the messages for an empty history and a missing app |
| `native/sources/native-app/controller.swift` | Handler | Provides the capture entry points and their admission checks |

### Validation And Tests

No test file names the symbols of this feature.

---

## 4. SOURCE METADATA

- Group: App shell
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `app-shell/app-intents.md`
- Origin: upstream

Related references:
- [shortcuts-screen.md](shortcuts-screen.md) - The Shortcuts screen
- [menu-bar-menu.md](menu-bar-menu.md) - The menu bar menu
