---
title: "Skilled Transcriber Native App Shell: Executable Entry and App Intents"
description: "Thin executable target that starts the Skilled Transcriber app and exposes its App Intents and Shortcuts."
trigger_phrases:
  - "app shell executable entry"
  - "app intents shortcuts"
  - "shortcuts dictation meeting intents"
version: 1.0.0.0
---

# Skilled Transcriber Native App Shell: Executable Entry and App Intents

---

## 1. OVERVIEW

`native-app-shell/` holds the executable entry point of the app and the App Intents that Shortcuts and Siri call. It carries no app state. Launch work is delegated to `TranscriberApp`, and the read intents open their own database connection.

The package manifest declares this folder as its own executable target that depends on `TranscriberApp` and compiles its sources as a library. That is why `main.swift` puts `@main` on an enum instead of using top level code.

---

## 2. DIRECTORY TREE

```text
native-app-shell/
+-- main.swift                       # @main enum, calls TranscriberAppEntry.run()
+-- app-intents/                     # App Intents and Shortcut phrases
|   +-- app-shortcuts.swift   # Registers the shortcuts
|   +-- shortcuts-runtime.swift  # Waits for the live TranscriberController
|   +-- shortcuts-store.swift # Opens the database for read intents
|   +-- shortcuts-error.swift # Intent error cases and messages
|   +-- start-dictation-intent.swift
|   +-- stop-dictation-intent.swift
|   +-- start-meeting-intent.swift
|   +-- stop-meeting-intent.swift
|   +-- get-last-dictation-intent.swift
|   `-- get-last-meeting-intent.swift
`-- README.md
```

---

## 3. KEY FILES

| File | Responsibility |
|---|---|
| `main.swift` | Holds `enum TranscriberMain`. Its `static func main()` calls `TranscriberAppEntry.run()`. |
| `app-intents/app-shortcuts.swift` | `struct TranscriberAppShortcuts` conforms to `AppShortcutsProvider` and lists each intent with its phrase, short title and system image name. |
| `app-intents/shortcuts-runtime.swift` | `enum TranscriberShortcutsRuntime` polls `TranscriberController.current` until it exists and throws `TranscriberShortcutsError.notRunning` when the timeout passes. |
| `app-intents/shortcuts-store.swift` | `enum TranscriberShortcutsStore` with `open()`. It builds a `DictationStore` at `AppIdentity.supportDirectoryURL` and calls `migrateIfNeeded()`. |
| `app-intents/shortcuts-error.swift` | `enum TranscriberShortcutsError` with `noDictations`, `noMeetings` and `notRunning`, plus their localized text. |
| `app-intents/start-dictation-intent.swift` | `StartDictationIntent` returns the result of `startDictationForShortcuts()`. |
| `app-intents/stop-dictation-intent.swift` | `StopDictationIntent` returns the result of `stopDictationForShortcuts()`. |
| `app-intents/start-meeting-intent.swift` | `StartMeetingIntent` takes a `meetingTitle` parameter and returns the result of `startMeetingRecordingForShortcuts`. |
| `app-intents/stop-meeting-intent.swift` | `StopMeetingIntent` returns the result of `stopMeetingRecordingForShortcuts()`. |
| `app-intents/get-last-dictation-intent.swift` | `GetLastDictationIntent` reads `recentDictations(limit: 1)` and returns `rawText`, or throws `noDictations`. |
| `app-intents/get-last-meeting-intent.swift` | `GetLastMeetingIntent` scans `recentMeetings(limit: 10)`, skips a meeting whose `status` is `recording` or `processing`, and returns `formattedNotes` then `rawTranscript`. It throws `noMeetings` when nothing is usable. |

---

## 4. BOUNDARIES AND FLOW

| Boundary | Rule |
|---|---|
| Imports | `AppIntents` in every intent file. `Foundation` in `app-intents/get-last-meeting-intent.swift` and `app-intents/shortcuts-runtime.swift`. `TranscriberApp` in `main.swift` and in the start, stop, runtime and store files. `TranscriberCore` in `app-intents/shortcuts-store.swift` only. |
| Exports | The target ships an executable. The intents stay internal to the module and reach the system through `TranscriberAppShortcuts`. |
| Ownership | Startup and Intent glue only. The intents drive `TranscriberController` from `TranscriberApp` or read through `DictationStore`. |

The intents split by job. The start and stop intents need the live app, so they set `openAppWhenRun` and wait for the controller. The read intents go straight to the database and work while the app is closed.

```text
Shortcuts or Siri
        |
        v
TranscriberAppShortcuts
        |
        +--> start and stop intents
        |            |
        |            v
        |    waitForController()
        |            |
        |            v
        |    TranscriberController, returns Bool
        |
        `--> get last dictation and meeting intents
                     |
                     v
             TranscriberShortcutsStore.open()
                     |
                     v
              DictationStore, returns String
              or TranscriberShortcutsError
```

---

## 5. ENTRYPOINTS

| Entrypoint | Type | Purpose |
|---|---|---|
| `TranscriberMain` | Enum | Process entry. `main()` hands control to `TranscriberAppEntry.run()`. |
| `TranscriberAppShortcuts` | Struct | Supplies `appShortcuts`, the shortcut list the system reads. |
| `StartDictationIntent` | Struct | Starts hands-free dictation. |
| `StopDictationIntent` | Struct | Stops dictation and inserts the transcript. |
| `StartMeetingIntent` | Struct | Starts a meeting recording with a `meetingTitle`. |
| `StopMeetingIntent` | Struct | Stops the running meeting recording. |
| `GetLastDictationIntent` | Struct | Returns the newest dictation text. |
| `GetLastMeetingIntent` | Struct | Returns notes or transcript from the newest finished meeting. |

---

## 6. VALIDATION

```bash
bash scripts/app.sh build
```

Run it from the root of the repository that holds `app/`. Its last output line starts with `ok`. Section 3 of the [maintenance README](../../../maintenance/README.md) holds the test gate command.

---

## 7. RELATED

- [`native` README](../../README.md)
- [`app-intents` README](app-intents/README.md)
- [`ARCHITECTURE.md`](../../../ARCHITECTURE.md)
- [maintenance README](../../../maintenance/README.md)
