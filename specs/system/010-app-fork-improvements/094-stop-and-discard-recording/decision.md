---
title: "Decision: stop and discard"
description: "The design options for stopping and discarding a recording, with Option A approved: one Stop and discard action with Option-Command-period, one sheet with Cancel on Return and the destructive button last, discard first in the Delete group apart from Stop, and a discard for a plain Stop still processing."
trigger_phrases:
  - "stop and discard decision"
  - "discard recording option"
importance_tier: "normal"
contextType: "decision"
---
# Stop and discard: decision and build plan

> Design and plan only. No app source was changed. Line numbers were read on 2026-12-17 from `app/muesli-native/sources/muesli-native-app/` unless another root is named. The code map behind every reference is in the packet's local research notes (`research/research.md`, kept out of the published tree), and the mockups are in [`mockups/`](./mockups/index.html).

---

## 1. The request

The operator, verbatim: "also we want feature to discard meeting thats being recorded ... stop and discard". Then: "currently it processes always after stopping but sometimes you want to discard".

So the need is a stop that runs **no processing at all**: no final transcription, no speaker pass, no title, no summary call, no save of a finished meeting, no `meeting.completed` hook (which runs `scripts/file_new_meeting.py` and through it `scripts/export_notes.py`), no Markdown auto-export, no automatic full pass and no completion notification. Discard must skip that pipeline, never start it and cancel it later. A second need follows: someone who pressed plain Stop by mistake and is already processing should still be able to throw the meeting away.

### What already exists

The app already has a working live discard, inherited from upstream. It is not in the place the operator looks:

| Surface | Today | Source |
| --- | --- | --- |
| Meetings list actions panel (the screenshot) | **Missing** | `meetings-view.swift:1340-1384` builds the panel with no discard row |
| Today card footer | Stop only, by the 068 design | `today-card-action.swift:60-87` |
| Meeting page actions panel | "Discard recording…", last in the Recording group, no key | `meeting-detail-chrome.swift:213-214` |
| Meeting page header | An `xmark` icon button | `meeting-detail-view.swift:1855-1866` |
| App menu bar, Meeting menu | "Discard Recording…", no key | `app-delegate.swift:355-361` |
| Status bar menu | "Discard Meeting Recording...", at the bottom of the recording group | `status-bar-controller.swift:197` |
| Notch and floating pill | "Discard meeting…" button | `notch-indicator-controller.swift:880-881`, `floating-indicator-controller.swift:1918` |

All of them call `MuesliController.discardMeetingWithConfirmation()` (`muesli-controller.swift:10048`), which already skips the whole pipeline: it calls `MeetingSession.discard()` (`meeting-session.swift:850`) instead of `stop()`, so no transcript, summary, hook or export ever starts. Three defects stand in its way:

1. It is absent from the panel the operator uses and has no key.
2. Its alert puts the destructive button first (`muesli-controller.swift:10071-10073`), and the first `NSAlert` button answers Return. A stray Return discards. The 068 Stop warning was fixed for exactly this (`muesli-controller.swift:16370-16376`: Cancel takes Return, Stop needs Command-Backspace). Discard never got the same fix.
3. Once a plain Stop is confirmed there is no way back. The stop runs in an unretained `Task` (`muesli-controller.swift:10489`), and `canDeleteMeeting` refuses a meeting in `.processing` (`muesli-controller.swift:8598`). The operator waits for the full pipeline, including the summary call to the backend and the filing hook, and only then can use Delete meeting, which leaves the notes export behind.

---

## 2. Options

### Option A. Confirm first (recommended)

Mockup: [`mockups/option-a-confirm.html`](./mockups/option-a-confirm.html), rendered to `option-a-confirm.png`.

- **What the person sees.** A "Stop and discard…" row in coral directly under "Stop recording" in both actions panels, with **Option-Command-period**. The status bar and Meeting menu items take the same name and key. Every path opens one sheet that names the meeting, lists what is deleted and says nothing is processed. Cancel answers Return. "Stop and discard" needs Command-Backspace. When the person typed notes, a "Keep my written notes" checkbox appears, off by default. The 068 Stop warning gains a "Discard instead…" button. While a mistaken Stop is still processing, the same row and key read "Discard and stop processing…".
- **Gains.** It reuses the discard engine that exists and is tested. It matches the 068 Stop warning, the macOS convention for an irreversible delete and the AGENTS.md rule that deletion is an explicit act of the person. It needs no new storage, no holding folder and no timer. It is the smallest change that meets the request.
- **Costs.** One more sheet per discard. There is no recovery once confirmed, so the sheet copy carries the whole weight.

### Option B. Discard now, undo for 10 seconds

Mockup: [`mockups/option-b-undo.html`](./mockups/option-b-undo.html), rendered to `option-b-undo.png`.

- **What the person sees.** The same row and key, with no sheet. Capture stops at once, the card leaves Today, and the action bar shows "Discarded “Fixture standup”, 9 min. Nothing was processed." with Undo (Command-Z) and "Process it instead", for 10 seconds. The status bar menu shows "Undo Discard" for the same window.
- **Gains.** Fastest path, and a recovery for the person who regrets it within seconds.
- **Costs.** `MeetingSession.discard()` deletes every chunk at teardown (`meeting-session.swift:850-863`, `:866-901`), and the retained WAV writer exists only under some save policies, so an undo needs a third session path that stops capture, keeps the chunks and the live transcript checkpoints, and defers both the pipeline and the deletion. That is new engine work across `MeetingSession`, the recording writer and the recovery reference store, with a crash window in which audio sits in a holding folder that nothing owns. Undo also cannot resume a recording, only offer a stopped meeting, which the copy has to explain. Command-Z in the main window already belongs to text undo (`app-delegate.swift:314`). A toast is invisible when the main window is closed, which is common while recording.

### Option C, rejected: Trash instead of delete

Moving the audio to the macOS Trash was considered. The live audio is a set of chunk files plus a temporary WAV, not one meeting file, so the Trash would hold fragments a person cannot use, and nothing in the app could restore them. Rejected.

---

## 3. Recommendation

**Option A.** It is the request's exact meaning (stop with no processing), it reuses the engine that already skips the pipeline, it closes the Return-key hazard and it adds the mistaken-Stop rescue through two small gates in the existing stop task. Option B's undo is real value, but it costs a new session path and a holding folder to protect against a mistake that two confirmations (the Stop warning with "Discard instead…" and the discard sheet) already guard. If the operator later wants it, B can be added on top of A without undoing any of A.

---

## 4. Build plan for Option A

### 4.1 Shortcut

**Option-Command-period**, `MuesliShortcut(".", [.command, .option])`.

- It pairs with Stop (Command-period) and reads as "Stop, with a modifier".
- Collision check, run with `rg` over `sources/`: the only period binding in the app is `MeetingsBottomEdge.stopShortcut` (`meetings-list-layout.swift:343`) and the Meeting menu item (`app-delegate.swift:351`). No list, page, chat or people key uses period. The global meeting hotkey default is Command-Shift-R (`models.swift:2113-2117`).
- Not verified: whether a macOS system service or an input source claims Option-Command-period on the operator's Mac. The manual pass in 4.7 checks it.
- The key belongs to the Meeting menu, like Stop, so the panels draw it with `shortcutIsMenuOwned: true` and the key works from every window.

### 4.2 State transitions

```text
Live discard
  recording ──(⌥⌘. / panel row / menu / "Discard instead…")──▶ confirm sheet
      confirm sheet ──Cancel / Esc / Return──▶ recording (nothing changed)
      confirm sheet ──Stop and discard (⌘⌫)──▶ discarding
  discarding: session.discard() tears capture down, deletes chunk and temp files,
              screen clips are deleted, the row is tombstoned (or kept as note-only)
  discarding ──▶ gone (Today and Meetings no longer list it)

Mistaken Stop
  recording ──Stop (⌘.) confirmed──▶ processing(stage)
  processing(stoppingCapture | transcribingAudio | diarizingSpeakers | generatingTitle | summarizingNotes)
      ──Discard and stop processing (⌥⌘.) + confirm──▶ discardRequested
  discardRequested ──next gate──▶ discarding ──▶ gone
  processing ──persist gate passed──▶ committed: discard is no longer offered,
              the row becomes Delete meeting… once status is .completed or .failed
```

A new pure value type holds this so it can be tested without the app:

```swift
enum MeetingStopPhase: Equatable {
    case processing(MeetingProcessingStage)
    case discardRequested
    case committed
}
```

### 4.3 Files and functions

> Round two (section 5) changes the order and copy in items 2, 3, 4, 5, 7 and 8 below. Where they differ, section 5.4 wins.

**Live discard (the operator's main request)**

1. `meetings-list-layout.swift:336-351`: add `static let discardShortcut = MuesliShortcut(".", [.command, .option])` beside `stopShortcut`, with a comment that the Meeting menu owns it.
2. `meetings-view.swift` `meetingActions(_:)` (`:1340-1384`): after the `"stop"` action at `:1362-1364`, append
   `MuesliAction(id: "discard", title: "Stop and discard…", symbol: "xmark.bin", shortcut: MeetingsBottomEdge.discardShortcut, role: .destructive, isEnabled: appState.isMeetingRecording, shortcutIsMenuOwned: true) { controller.discardMeetingWithConfirmation() }`.
   For a meeting whose status is `.processing` and whose stop is still before the persist gate, append the same row titled "Discard and stop processing…" calling `controller.discardProcessingMeetingWithConfirmation(id:)`.
3. `meeting-detail-chrome.swift`: add `static let discard = MeetingsBottomEdge.discardShortcut` to `MeetingDetailShortcuts` (`:15-35`). In `recordingItems` (`:185-215`), move the `.discardRecording` item from the end to directly after `.stopRecording`, retitle it "Stop and discard…", give it `shortcut: MeetingDetailShortcuts.discard` and `shortcutIsMenuOwned: true`. Add the processing variant for `state.status == .processing`.
4. `app-delegate.swift:355-361`: retitle the Meeting menu item "Stop and Discard Recording…", set `keyEquivalent: "."` and `keyEquivalentModifierMask = [.command, .option]`. `validateMenuItem` (`:172-176`) and `meetingCommandsEnabled` (`:220-224`) already gate it on recording and on no open sheet. Extend the enable rule so the item is also enabled while a stop is before its persist gate, routing to the processing discard.
5. `status-bar-controller.swift:187-197`: move the discard item to sit right after "Stop Meeting Recording" and retitle it "Stop and Discard Recording…". Status bar items cannot show the key reliably, so the key stays in the app menu only.
6. `notch-indicator-controller.swift:880-881`, `:970-971` and `floating-indicator-controller.swift:1918`: change the help and accessibility text to "Stop and discard…". No behavior change.
7. `muesli-controller.swift` `discardMeetingWithConfirmation()` (`:10048-10076`):
   - Message: `Stop and discard “<title>”?`. Informative text: "Recording stops now and nothing is processed: no transcript, no summary, no notes export, no filing hook. The audio and live transcript are deleted. This cannot be undone."
   - Buttons in this order: "Cancel" (Return), "Stop and discard" (`hasDestructiveAction`, Command-Backspace, `keyEquivalent = "\u{8}"` with `.command`), then "Stop and process instead". This mirrors `stopRecordingAlert(for:)` (`:16365-16378`), and the response mapping in `discardResolution(for:deleteManualNotes:)` (`:10155-10161`) moves from `.alertFirstButtonReturn` to `.alertSecondButtonReturn`, with `.alertThirdButtonReturn` calling `stopMeetingRecording()`.
   - Keep the manual-notes accessory (`makeDiscardMeetingAccessoryView`, `:10078-10101`) and relabel its checkbox "Keep my written notes as a note-only meeting", with the meaning inverted so the box is off and the default deletes the draft, as today.
   - Add an `isPresentingDiscardWarning` guard like `isPresentingStopRecordingWarning` (`:16353`), because the panel path does not pass `meetingCommandsEnabled` and two quick presses could stack sheets.
   - Add the Escape monitor `beginStopRecordingAlert` installs (`:16385-16392`) so Escape cancels on this sheet too.
8. `today-card-action.swift` section 3 (`:140-170`): add `case discard` to `StopRecordingConfirmation`, `static let discardTitle = "Discard instead…"` to `StopRecordingWarning`, and a `discardMeetingRecording` closure to `StopRecordingWarningPresenter` that runs on `.discard`. In `muesli-controller.swift` `stopRecordingAlert(for:)` add the third button, and in `stopWarningConfirmation(for:)` (`:16380-16382`) map `.alertThirdButtonReturn` to `.discard`. `beginStopRecordingAlert` (`:16393-16401`) presents the discard sheet on the next main-actor turn, after the Stop sheet has ended, so the two never stack.
9. `finishDiscardMeetingRecording()` (`:10199-10208`): today it calls `meetingMonitor.resumeAfterCooldown()`, which re-arms detection after 15 seconds (`meeting-monitor.swift:488-491`) while the call is still running. When the discarded capture came from a detected call or a calendar event, call `meetingMonitor.suppress(for:)` (`meeting-monitor.swift:102`) for the rest of the event, as `joinOnly(meetingURL:endDate:)` does (`muesli-controller.swift:10014-10016`), or the 120 second default when no end is known. The calendar key in `autoRecordedCalendarEventIDs` and `autoRecordAttemptedSuppressionID` already stop an automatic second start for the same event or detected session (`muesli-controller.swift:5206`, `:12216`). The suppression stops the "Record this meeting?" prompt from coming back seconds after a deliberate discard.

**Mistaken-Stop discard (processing already started)**

10. `muesli-controller.swift` `stopMeetingRecording(...)` (`:10439-10643`): keep the stop task and its phase per meeting.
    - Add `private var meetingStopsInFlight: [Int64: MeetingStopInFlight]`, where `MeetingStopInFlight` holds the `Task`, the `processingID` and a `MeetingStopPhase`.
    - Store the task created at `:10489` under `liveMeetingID`, phase `.processing(.stoppingCapture)`. The `onProgress` closure at `:10466-10476` also updates the phase stage.
    - Before the persist step at `:10565`, inside the same `MainActor.run` that persists, check the phase: if `.discardRequested`, throw `MeetingLifecycleError.discardedDuringProcessing` instead of persisting. Otherwise set `.committed` and persist. Because the check and the commit run in one main-actor turn, a discard can never land between them.
    - In the final `MainActor.run` (`:10614-10641`), remove the entry.
11. `meeting-session.swift`: add `var shouldAbandonStop: (() async -> Bool)?` beside `summaryLeftToCaller` (`:328`). In `stop(template:onRecordingReady:)` (`:903`), check it and throw `MeetingLifecycleError.discardedDuringProcessing` at four gates: before `onRecordingReady` (`:988`, so the retained audio is never saved), before diarization (`:1086`), before title generation (`:1180`), and before the summary call (`:1208-1226`). The summary gate is the one that matters most: it is the only step that sends meeting content to the outside backend. On a throw, the session's existing `defer` blocks already delete the streaming mic file and the diarization temp file.
12. New `muesli-controller.swift` entry `discardProcessingMeetingWithConfirmation(id:)`: the same sheet as 7, titled "Discard “<title>” and stop processing?", saying "Processing stops before notes are saved. The audio and transcript are deleted." On confirm, set the phase to `.discardRequested` and also `task.cancel()`, so any `Task.isCancelled` check in the summary client stops early. If the phase is already `.committed`, show nothing and let the row turn into Delete meeting.
13. Catch branch of the stop task (`:10589-10612`): when the error is `.discardedDuringProcessing`, do not record a diagnostic incident and do not show an error alert. Call a new `resolveProcessingMeetingAfterDiscard(id:earlyRecordingPath:resolution:)` instead of `resolveLiveMeetingAfterStopFailure` (`:10307`). It:
    - deletes the early saved recording if `onRecordingReady` already ran (`earlyRecordingSave?.path`), its recovery reference (`MeetingRecordingRecoveryReference.url(for:)`, used at `:10577`) and its waveform cache (through `deleteSavedMeetingRecording(at:)`, `:11310`).
    - deletes the screen clips through `visualMemory.discardSession(_:)` (`visual-memory-controller.swift:435`), because `visualMemory.stopRecording()` at `:10504` already ran.
    - restores a resumed meeting through `restoreResumedMeetingIfNeeded(id:)` (`:10258`) before anything else, so discarding a resume never deletes the earlier meeting.
    - then either tombstones the row with `deleteMeetingDraftAndScheduleSync(id:)` (`:10334`) or keeps written notes as `.noteOnly` with `keepManualNotesAfterDiscard(id:)` (`:10246`), as the live discard does.
    The success-only tail (`enqueueOrShowMeetingCompletionNotification` at `:10631` and `startAutomaticFullPassIfEnabled` at `:10636`) is skipped for a discarded stop. `cleanupTemporaryMeetingAudioFiles` still runs when a result exists.
14. `canDeleteMeeting(_:)` (`:8591-8603`) stays as is: Delete meeting stays off during processing, because the processing discard owns that window.

### 4.4 Data removed

| Data | Live discard | Processing discard | Mechanism |
| --- | --- | --- | --- |
| Mic and system chunk files, temp WAV | Deleted | Deleted by the session's teardown and `defer` blocks | `meeting-session.swift:850-863`, `:866-901`, `meeting-recording-writer.swift:231-241` |
| Saved recording file | Never written | Deleted if `onRecordingReady` already saved it, with its recovery reference and waveform cache | Item 13 |
| Screen clips | Deleted | Deleted | `visual-memory-controller.swift:435-444` |
| Meeting row | Tombstoned: content blanked, `deleted_at` set, `sync_dirty = 1` so iCloud sync carries the delete | Same | `dictation-store.swift:3965-4010` |
| Resume snapshot, live transcript checkpoints, participants, speaker rows | Deleted in the same transaction | Same | `dictation-store.swift:3971-3974` |
| Written notes | Deleted unless the person ticks Keep, then kept as a note-only meeting | Same | `:10235-10256` |
| Summary, notes export, filing hook, full pass | Never started | Never started when discarded before the persist gate | Section 1 |

Nothing goes to the macOS Trash. This matches Delete meeting today, which removes the file with `FileManager.removeItem` (`:11310-11323`) and has no undo.

### 4.5 Failure handling

- **The sheet cannot find a window.** `presentConfirmationAlert` (`:10107-10136`) already shows the main window and retries 20 times, then beeps. The discard must never run without the sheet, so the `onUnavailable` path clears `isPresentingDiscardWarning` and does nothing else.
- **Capture teardown times out.** `discard()` reports `result.timedOut` through `onCaptureShutdownTimedOut` (`meeting-session.swift:860`). The chunk files left by a driver that retires late are already covered by the session's teardown, and the row is still tombstoned. Log it, as today.
- **The tombstone write fails.** `deleteMeetingDraftAndScheduleSync` logs and continues (`:10334-10341`). Change it for the discard path to return a result and, on failure, set the row to `.failed` with no transcript, so the meeting shows up in the list where the person can use Delete meeting instead of leaving a `.recording` row behind. Show one alert: "The recording was stopped and its audio deleted, but the meeting could not be removed from the list. Delete it from Meetings."
- **The saved recording cannot be deleted (processing discard).** Delete the file first, then the row, the order `deleteMeeting` uses (`:8512-8517`). If the file delete fails, keep the row as `.failed` with its `saved_recording_path`, so nothing is orphaned, and show the path in one alert.
- **Discard lands after the persist gate.** The phase is `.committed`, the processing row disappears and Delete meeting appears once the status settles. The sheet is never shown for a stop that can no longer be discarded.
- **The summary call is already in flight.** The gate before the summary cannot recall content already sent. `task.cancel()` asks the client to stop, and the persist gate throws away whatever comes back. The processing sheet says "Processing stops before notes are saved", not that nothing was sent. Whether `MeetingSummaryClient.summarize` honors cancellation is not verified, see the open item in 4.8.
- **The app quits mid-discard.** `discardMeetingStateForTermination` (`:8717`) already covers a live discard at quit. For a processing discard, a quit leaves a `.processing` row and possibly a recovery reference. The existing stale-live recovery (`staleLiveMeetingRecoveryFailures`) marks it deletable on next launch, so the person can delete it by hand. No automatic deletion runs at launch, by the AGENTS.md rule that only the person deletes.

### 4.6 Tests to add

All in `app/muesli-native/tests/muesli-tests/`, Swift Testing, pure values where possible.

1. `meetings-list-layout-tests.swift`
   - The live meeting actions include `"discard"` directly after `"stop"`, destructive, menu-owned, with `MeetingsBottomEdge.discardShortcut`.
   - A processing meeting before its persist gate shows "Discard and stop processing…", and a completed meeting shows no discard row.
   - `StopRecordingWarningPresenter` calls the discard closure once on `.discard`, the stop closure on `.confirm`, and nothing on `.cancel`.
2. `meeting-detail-chrome-tests.swift`: `MeetingDetailActionLogic.ids` for a live state puts `.discardRecording` right after `.stopRecording`, and the item carries `MeetingDetailShortcuts.discard`.
3. `standard-menu-shortcut-tests.swift`
   - The Meeting menu has "Stop and Discard Recording…" with key `.` and modifiers `[.command, .option]`, action `discardMeeting(_:)` (update the existing check at `:87-88`).
   - The discard alert maps Return to cancel and the second button to discard (`discardResolution`), and the third to stop and process.
   - `stopWarningConfirmation(for: .alertThirdButtonReturn) == .discard`.
4. `shortcuts-table-tests.swift`: no two entries across menu keys and `screenShortcuts` share a shortcut, and the discard key is listed once.
5. New `meeting-stop-phase-tests.swift`
   - `.processing` moves to `.discardRequested` on a request, and to `.committed` at the gate.
   - A discard request after `.committed` is refused.
   - The persist gate throws for `.discardRequested`.
6. Session gates, in the existing session test harness (`testingStartCapture`, `meeting-session.swift:765`): with `shouldAbandonStop` returning true, `stop()` throws `.discardedDuringProcessing`, never calls `onRecordingReady`, never calls the summary client (inject a spy), and leaves no temp files.
7. Controller seam test, by the pattern of `speaker-stop-save-failure-tests.swift`: a stop discarded before persist does not call `persistCompletedMeetingResultAndDispatchHook`, does not dispatch the hook, does not export, does not start the full pass and does not enqueue a completion notification.
8. `feedback-capture-lifecycle-tests.swift` already proves a discard is journaled before microphone teardown (`:918`). Keep it green.

### 4.7 Manual pass, after the operator's live meeting is over

Never during a recording the operator cares about. On a throwaway recording:

1. Start, press Option-Command-period in Meetings, confirm Return cancels, then Command-Backspace discards. The card leaves Today and nothing appears in Meetings.
2. Repeat from the meeting page, the status bar menu and the notch.
3. Start, press Command-period, choose "Discard instead…". Same result.
4. Start, Stop and confirm, then during "Transcribing" press Option-Command-period and confirm. No notes appear, the hook log in `meeting-notes/` shows no run, no export file appears.
5. With written notes, tick Keep and confirm the meeting stays as note-only with no audio.
6. On a calendar auto-recorded event, discard and check that no "Record this meeting?" prompt returns while the event runs.
7. Check that Option-Command-period is not taken by a system service on this Mac.

### 4.8 Open items

- Whether `MeetingSummaryClient.summarize` (`meeting-summary-client.swift:290`) stops its backend process on task cancellation was not read. Item 11's gate makes the common case safe, and this decides only whether a summary already in flight stops early.
- Whether the shortcuts table (`shortcuts-table-layout.swift`) picks up the new Meeting menu key on its own or needs a row was not confirmed. Test 4 settles it.
- Option B stays available as a later addition if the operator wants an undo.

---

## 5. Round two: sort order and design system

The operator, verbatim, on round one's frame 4: "optimize sort order of dropdown items. Also this one doesnt look like it matches our design system". The frames are in [`round-2/`](./round-2/index.html), each rendered to PNG next to its HTML by `round-2/build/render.sh`.

### 5.1 One order on every surface

Every surface keeps the groups it has, in this order, and drops the ones it lacks. Frame: `round-2/01-order-map.png`.

1. **Go to the meeting.** Open, copy, show notes or transcript, ask.
2. **Recording, common first.** Stop, then Pause, then capture mode, Mark this moment and Record screen. Stop ends every recording, so it leads. Keep Recording leads only while the call-end countdown runs.
3. **Notes and organize.** Change template, Rename, Move to folder, Edit people.
4. **Destructive, last and apart.** Stop and discard first, then Delete meeting (off while live). A separator and at least two rows sit between Stop and Discard on every list surface.

Rules and their HIG basis (Human Interface Guidelines, Menus):

- Group related items and separate the groups with separators.
- List frequently used items first.
- Put destructive items at the end, apart from frequent ones, so a slip from Stop lands on Pause or a separator and never on Discard.
- Never make Discard an Option alternate (`isAlternate`) of Stop. An alternate draws in Stop's exact slot while Option is held, which is the slip this order prevents.
- Titles of items that open a confirmation end in an ellipsis.
- Native menus use title case, the app's panels sentence case. "Keep recording" in the status menu becomes "Keep Recording".

### 5.2 Native or custom: the finding

- **The status bar menu is a native `NSMenu`.** `status-bar-controller.swift:48` holds `private let menu = NSMenu()`, `rebuildMenu()` (`:171`) fills it with plain `NSMenuItem`s, and `build()` sets `statusItem.menu = menu` (`:127`). There is no custom panel. It is dark because `applyAppThemeAppearance()` (`muesli-controller.swift:2441-2448`) sets `NSApp.appearance` to `.darkAqua`.
- **The app Meeting menu is a native `NSMenu`** in the main menu (`app-delegate.swift:346-364`).
- **Both confirmation sheets are native `NSAlert`s** (`discardMeetingWithConfirmation`, `muesli-controller.swift:10048`, and `stopRecordingAlert(for:)`, `:16365`). The app's own reference render of the Stop warning (`app/assets/screenshots/components/dark/today-card-stop-warning.png`) shows the AppKit layout.
- **The notch and the floating pill are custom panels** (SwiftUI in `notch-indicator-controller.swift`, AppKit in `floating-indicator-controller.swift`). Neither has a menu: each is a pair of icon buttons, with Discard (x) on the left and Stop on the right.
- **The two actions panels are custom SwiftUI** (`MuesliActionPanel`, `muesli-list-components.swift:809`) and already draw in design-system tokens.

What round one got wrong in its frame 4: it drew one menu that mixed the status bar menu and the Meeting menu, showed key equivalents the status menu does not have, and drew the confirmation sheet with custom buttons and key caps that `NSAlert` never draws. The blue highlight is real, but it is the person's system accent colour, not the app's. The app has no accent colour asset (no `NSAccentColorName`, no `.xcassets`), and a Mist accent would fail contrast under the white text macOS draws on a highlighted row.

### 5.3 Why the status bar menu stays native

A custom panel is the only way to draw its hover highlight in design-system colours. It would have to rebuild five submenus (Recent Dictations, Dictation Model, Cleanup Model, Meetings Backend, Time Turner), menu keyboard navigation, type-to-select, VoiceOver and the menu-tracking behaviour of a status item, for one colour on one row. The design system itself keeps native menus native: "Native switches, pickers and menus keep system rendering" (`app/design-system/README.md`, Control feedback). So the status menu takes only what the app controls: titles, order, separators. No key equivalents (the keys belong to the Meeting menu) and no images (no other item in it has one). Frames: `round-2/02-status-bar-menu.png`, `round-2/03-meeting-menu.png`.

The in-app panels use the tokens from `app/design-system/styles/mapping.md`: raised `#181513`, 12 point corner, `#2F3031` edge, Inter 13 medium rows at 32 points, the `#26221F` selection plate, key caps on `#201C19`, coral `#FF6363` for destructive ink. No system blue appears in any of them. Frames: `round-2/04-meetings-actions-panel.png`, `round-2/05-meeting-page-panel.png`, `round-2/07-notch-and-pill.png`.

The sheets stay `NSAlert`, so they match the 068 Stop warning and keep the window-less presentation path (`presentConfirmationAlert`). The one place system blue would appear is the default button: Cancel answers Return, so AppKit fills it with the accent. The plan sets that button's `bezelColor` to `surfacePrimary` with no accent. Frame: `round-2/06-sheets.png`.

### 5.4 Revised build plan items

These replace the matching parts of 4.3.

1. **Meetings actions panel** (`meetings-view.swift` `meetingActions(_:)` and its callers at `:1223`, `:1232`, `:1303`): return sections instead of one flat list. The first keeps the meeting title (Open, Copy). Then "Recording" (Stop, Pause, capture mode, in that order, so Stop moves above Pause), "Organize" (Rename, Move) and "Delete" (Stop and discard… with `MeetingsBottomEdge.discardShortcut`, then Delete meeting…). The processing variant puts "Discard and stop processing…" in the same slot. `MuesliActionPanelLogic.filtered` already drops empty sections.
2. **Meeting page panel** (`meeting-detail-chrome.swift`): remove `.discardRecording` from `recordingItems` (`:213-214`) and insert it as the first item of the `danger` group in `groups(_:)` (`:154-158`), retitled "Stop and discard…", symbol `xmark.bin`, key `MeetingDetailShortcuts.discard`, `shortcutIsMenuOwned: true`. Add the processing variant there too. The Recording group order (Stop first) is unchanged.
3. **App Meeting menu** (`app-delegate.swift:355-361`): add `meetingMenu.addItem(.separator())` before the discard item, title "Stop and Discard Recording…", key `.` with `[.command, .option]`. Never set `isAlternate`. While a stop is before its persist gate, retitle it "Discard and Stop Processing…".
4. **Status bar menu** (`status-bar-controller.swift:178-198`): add a separator after "Open …", then in this order: Keep Recording (countdown only, retitled from "Keep recording"), Stop Meeting Recording, Pause Meeting Recording, the screen items, then a separator, then "Stop and Discard Recording…" alone, then the existing separator. No key equivalent and no image.
5. **Discard sheet** (`discardMeetingWithConfirmation`): buttons in the order Cancel (Return), "Stop and process instead", "Stop and discard" (destructive, Command-Backspace), so the destructive button is last. `discardResolution` maps `.alertThirdButtonReturn` to discard and `.alertSecondButtonReturn` to stop and process. Set Cancel's `bezelColor` to `MuesliTheme` `surfacePrimary` as an `NSColor`. Keep the app icon.
6. **068 Stop warning** (`stopRecordingAlert(for:)`): add "Discard instead…" as the third button, plain, after Stop recording. Apply the same `bezelColor` to Cancel.
7. **Notch and pill**: help and accessibility text only, "Stop and discard…". Layout unchanged, because Discard and Stop already sit on opposite ends.

Tests change with it: `meetings-list-layout-tests.swift` asserts the section ids and that "discard" is the first action of the Delete section, `meeting-detail-chrome-tests.swift` asserts `.discardRecording` is first in the `danger` group, `standard-menu-shortcut-tests.swift` asserts a separator before the discard item and `isAlternate == false`, and the discard alert test asserts the new button order. A status menu test asserts the order of the recording block titles and the separator before the discard item.

### 5.5 Not verified, checked in the manual pass

- Whether AppKit honours `bezelColor` on an `NSAlert` default button on macOS 26 without the accent fill coming back while the sheet is key. The offscreen reference render draws Cancel gray, which does not settle it. If it does not, the fallback is to give Return to no button and Escape to Cancel. That needs the operator's yes, because it reverses the 068 rule that Return cancels.
- How the stacked alert buttons place a third button on macOS 26. The frames follow the 068 render, with buttons in the order added.

---

## 6. Round three: every dropdown in the app

The operator, verbatim: "regarding 094 optimsie zort order for all dropdowns in app dont know if you didnt already ,als omake sure all use proper design system component and are concistent". Round two covered only the five recording surfaces, so round three covers the rest. The files are in [`round-3/`](./round-3/index.html):

- [`round-3/inventory.md`](./round-3/inventory.md) lists 100 dropdown surfaces with file, line, kind, current order and keys.
- [`round-3/ordering.md`](./round-3/ordering.md) holds rules R1 to R14 and the proposed order for every item.
- [`round-3/design-system-menu.md`](./round-3/design-system-menu.md) holds the component decision, the Menu panel spec and 15 inconsistencies.
- The frames are rendered to PNG by `round-3/build/render.sh`.

### 6.1 What was found

| Kind | Count |
| --- | --- |
| AppKit menus (main menu, status menu, notification chevron) | 7 |
| Native pop-up buttons (hosts) | 4 |
| SwiftUI menus, AppKit-drawn | 35 |
| SwiftUI pickers in menu style | 14 |
| `MuesliActionPanel`, Command-K | 11 |
| `MuesliActionPanel`, anchored context menus | 21 |
| Other custom popover pickers | 8 |

Three findings change earlier rounds:

1. "Discard meeting" also sits in a "More recording actions" menu (`meeting-participants-view.swift:128-153`), but no caller supplies its action, so it is dead code.
2. The narrow meeting layout has its own native "More actions" and "Export" menus (`meeting-detail-view.swift:1559`, `:1596`). They repeat the Command-K panel in another order and in title case, and they have no discard row.
3. Three folder pickers do one job three ways.

### 6.2 Decisions

1. **Ordering.** Round two's six rules stay. Eight new rules extend them.
   - R6 is sharpened: casing follows the surface, so menu bar menus use title case and everything inside a window uses sentence case.
   - R7: order inside a group follows the list's nature, and only peer sets with no intrinsic order go A to Z.
   - R8: the neutral choice leads.
   - R9: management rows close a list.
   - R10: section headers come through the real API.
   - R11: one chosen mark per renderer.
   - R12: unavailable rows stay visible and dimmed (HIG Menus).
   - R13: one object gets the same verbs and the same order everywhere.
   - R14: a key is shown only where it works.
   - R5 gains one clause: a row that opens a page shows a chevron and no ellipsis.
2. **Component.** `MuesliActionPanel` becomes the design system's one custom menu, named Menu panel.
   - It gets a written spec and a list variant without the filter field.
   - The folder popovers, `AIModelSelector` rows and the speaker and tag popover rows take its row spec.
   - The narrow header menus are replaced by the Command-K panel.
3. **Native stays native.** No concrete reason was found to replace any AppKit or SwiftUI menu.
   - The app controls titles, order, separators, section headers, state marks, keys, images and enabled state.
   - It cannot control the highlight colour, which is the person's system accent. It also cannot control row metrics, material or shadow.
   - Inter is not forced onto native menus through `NSMenu.font`, because the system would still draw keys and checkmarks in SF.
4. **Design-system docs.**
   - A Menus subsection goes into `README.md` and a Menu panel entry into `muesli-design-system.html`.
   - The shadow row of `styles/mapping.md` is corrected.
   - The stale Status Bar Menu table in the HTML is rewritten.

### 6.3 Revised build plan

Two build steps. Step A is the discard work and lands first, alone. Step B is the app-wide pass and starts only after A is merged, so a menu regression in B can never block the discard fix.

**Step A. Stop and discard (094 proper).** Section 4.3, as amended by 5.4, plus two items from round three:

1. Remove the dead "More recording actions" menu and its `compactDiscardAction` parameter (`meeting-participants-view.swift:25`, `:47`, `:52`, `:128-153`), so no unreachable discard path is left.
2. The status bar recording block follows 5.4 item 4. Round three adds nothing else to it.

Step A's tests are those of 4.6 and 5.4, unchanged.

**Step B. App-wide menu pass.** It lands as small commits in this order, each with its tests:

1. **AppKit menus.**
   - N1: add About and Services, and move Settings into its own group.
   - N6: Vidshot moves up beside Start Meeting Recording, "Meetings Backend" becomes "Meeting Summary Backend", and "Quit" gains the app name.
   - N6a: Record Meeting, separator, Hide from Today.
   - N6c and N6e: `state = .on` replaces the `"✓ "` prefix, peers go A to Z and a Configure row closes the list.
   - N6d and N6f: Turn Off moves last and apart.
   - N7: "Record as" becomes a `sectionHeader`.
   - A status menu test asserts the order of the titles.
2. **Chosen marks.** C3, C4, C8, M1, M4 and M9 move to `Picker` or `Toggle` inside their `Menu`. The menus that swap icons (C1, C5) keep their icons and gain the system mark.
3. **Copy pass.** It covers casing and ellipsis on every row listed in `design-system-menu.md` section 3 items 4 to 6, and one name per object (item 6). A test scans `MuesliAction` titles: no `...`, no title case in a window, and no `…` on a row with `children`.
4. **Order pass.** The per-item orders of `ordering.md` 2.3 and 2.4 for chips, inline menus, panels and context menus. Context menus pass `meetingActions` and the other row builders unchanged, so R13 holds by construction. Existing order tests in `meetings-list-layout-tests.swift` and `meeting-detail-chrome-tests.swift` are updated.
5. **One folder picker.**
   - Add a `muesliMenuButton(sections:)` modifier that opens the anchored Menu panel on a primary click through `MuesliContextMenuCoordinator.open`.
   - Q1, Q2 and the P1 and P2 folder pages all build their list from one `folderSections` function.
   - Add the list variant (no filter field, width fits content) to `MuesliActionPanel`.
   - Panel rows change: chosen check in `accentText`, and the submenu chevron beside the key cap.
6. **Narrow meeting header.** Remove M23 to M26 from `compactQuickNotesHeader` and show the Actions ⌘K button. Verify at the narrow width on the manual pass.
7. **Settings definitions.** A test over `muesliSettingDefinitions` checks that every choice list leads with Off, Automatic or All when it has one, and that scales ascend.
8. **Design-system docs** (section 6.2 item 4) and a fresh `action-panel.png` reference render.

Packet 095 (Phosphor icons) owns every icon. Step B leaves symbols as they are and keeps the icon slot, so 095 can land before or after it.

### 6.4 Not verified

- How AppKit draws a SwiftUI `Picker` inside a `Menu` beside rows with label icons on macOS 26, and whether the icons keep their column. The frames assume the system checkmark column of an `NSMenu`.
- Whether `NSApp.servicesMenu` needs more wiring than assigning the menu in a non-document app.
- The order of `MeetingSummaryBackendOption.selectable` and of the Cotypist running-apps list was not read in full. The proposed A to Z order holds either way.
- The status bar frames are drawn, not captured. They follow round two's native drawing.

## Operator decision

Approved on 2026-12-17 through the review artifact: "Approve A then B (Recommended)". Step A, the discard work, lands alone after the 088 to 093 chain. Step B, the app-wide menu pass with the Menu panel component, runs after 087 and 095 so it does not fight their menu and icon changes.

## 7. Round four: custom menus everywhere

The operator overruled round three's "native menus stay native" (6.2 item 3), verbatim: "regarding dropdowns, make sure we dont use any native swift components anywhere and only use our custom design system components". Step A is unchanged and still lands first, alone. Step B is rescoped below. The files are in [`round-4/`](./round-4/index.html):

- [`round-4/menu-panel-v2.md`](./round-4/menu-panel-v2.md): the exceptions and the Menu panel v2 spec, a proposed design-system update.
- [`round-4/conversion-map.md`](./round-4/conversion-map.md): every inventory row, its replacement, its round-three order and its commit.
- Frames rendered to PNG by `round-4/build/render.sh`: the status bar panel with its pages, a pop-up button closed and open, a context menu on a meeting row, pickers with radio groups and the v2 component sheet.

### 7.1 What stays native

1. **The menu bar's own menus: App, Edit, View, Meeting and Window** (N1 to N5). The system draws and tracks the menu bar. Round three's order and copy fixes for them still land.
2. The text context menu on selectable and editable text. The system fills it per selection (spelling, Writing Tools, Look Up, Services), and the app already yields to it on purpose.
3. Controls inside the save and open panels and `NSAlert`, which belong to the system.
4. The share picker and the contact picker, whose rows come from the system.
5. Date fields and the graphical calendar. **Proposed exception, the operator to confirm**: they are entry controls, not lists, and a custom one would rebuild locale calendars and VoiceOver's date grid.
6. The Dock menu, which the app does not use.

### 7.2 What converts

| Kind | Converted | Removed | Stays native | Already custom |
| --- | --- | --- | --- | --- |
| Menu bar menus | 0 | 0 | 5 | 0 |
| Status bar menu | 1 | 0 | 0 | 0 |
| `NSMenu` from a button | 1 | 0 | 0 | 0 |
| `NSPopUpButton` hosts | 3 | 1 | 0 | 0 |
| SwiftUI `Menu` chips | 9 | 0 | 0 | 0 |
| SwiftUI `Menu` inline | 21 | 5 | 0 | 0 |
| `Picker` in menu style | 14 | 0 | 0 | 0 |
| Command-K and context panels | 0 | 0 | 0 | 32 |
| Pickers in a native popover | 8 | 0 | 0 | 0 |
| **Total of 100** | **57** | **6** | **5** | **32** |

Round four also found two choice lists the inventory missed: the compact chat history popover (`meeting-chat-view.swift:309`) and the recap sources popover (`time-turner-recap-view.swift:190`). Both convert.

### 7.3 Spec additions (Menu panel v2)

1. **Submenus are drill-in pages**, not cascades. The panel already has pages, `back()` and a page title, and every Command-K panel uses them. One window keeps one focus and one VoiceOver list and never flips at the right screen edge. A row that opens a page shows its current value, so drill-in costs a click but not the state.
2. **Type-to-select** on every list without a field, with a one-second prefix. A context menu reveals its filter field on the first typed character.
3. **Full keyboard**: arrows with wrap, ⌥ arrows, Home, End, Page keys, → and ← for pages, Escape and ⌘. back or close, Tab ignored.
4. **VoiceOver menu roles** through an AppKit accessibility bridge on the host, because SwiftUI has no menu role: menu, menu item with mark character, pop-up button, menu button, the menu opened and closed notifications, and `showMenu` on every item with a context menu.
5. **A mark column** in front of the icon slot for radio groups, checkbox rows and mixed state, so a chosen row keeps its icon.
6. **Two triggers**: `MuesliPopUpButton`, which shows the current value and opens with the chosen row over it, and `MuesliMenuButton`, the pull-down.
7. **Context menus open at the pointer** and outline their item.
8. **One floating host**, `MuesliMenuPanelWindow`: a borderless, non-activating child `NSPanel` at the pop-up menu level, so a menu can extend past its window as a native one does.
9. **The status bar panel**: `statusItem.menu` goes. The button opens the host on the clicked item's screen, joins every space including full-screen ones, takes the keyboard without activating the app, and closes on a second click, Escape, any outside click, a leaf row, a space or screen change and sleep. It uses sentence case, since it is now the app's own surface.

### 7.4 Step B, rescoped

Step B starts after Step A is merged and after 087, 091, 092, 093 and 095 land. It replaces 6.3's Step B. Each commit carries its own tests.

1. **B1 Menu panel v2 core.** Mark column, radio and checkbox groups, back row, value on a row, type-to-select, the keyboard table, the accessibility bridge, and the floating host. Round three's row changes (Mist check, chevron beside the key). A **guard test** that scans `sources/` for `NSMenu(`, `NSPopUpButton`, `Menu {`, `Menu(`, `.pickerStyle(.menu)`, `.popover(` used for a choice list and `statusItem.menu`, with an allowlist of today's offenders by file. Each later commit removes its entries, so the list only shrinks, and a new native dropdown from any packet fails the build.
2. **B2 Triggers.** `MuesliPopUpButton`, `MuesliMenuButton` and the `muesliMenuButton(sections:)` modifier.
3. **B3 Context menus.** X1 to X21 move to the floating host and open at the pointer.
4. **B4 Status bar panel.** N6 and its pages, with the round-three order. Step A's recording block carries over unchanged.
5. **B5 Menu bar fixes.** N1 About and Services, the other round-three N1 to N5 items. These stay native.
6. **B6 Notification card chevron** (N7).
7. **B7 Settings pop-ups** (U1 to U3) and the settings definition order test from 6.3 item 7.
8. **B8 Export format.** U4 removed: the format is chosen on the Export page before the save panel opens.
9. **B9 Scope chips** (C1 to C8).
10. **B10 Inline menus** (M1 to M22 without M17), including the hosts 091 and 092 deliver if they use `.popover`.
11. **B11 Pickers** (K1 to K14).
12. **B12 Popover pickers.** Q1 to Q8, Z1 and Z2, with one `folderSections` builder for every folder list.
13. **B13 Narrow meeting header.** M23 to M26 removed in favour of the Command-K button.
14. **B14 Command-K copy and order pass** (P1 to P11, round three's copy and order commits).
15. **B15 Design-system docs.** README Menus subsection and the README:359 sentence, component entries, the status panel table, the shadow ledger row, reference renders. The guard test's allowlist is empty by now, except for the menu bar.

### 7.5 Risks and the tests that guard them

| Risk | Guard |
| --- | --- |
| VoiceOver no longer hears a menu: SwiftUI rows read as buttons | B1 accessibility test: walk the host's accessibility tree and assert the roles, mark characters and child counts. Manual VoiceOver pass on the status panel, a pop-up and a context menu |
| Keyboard gaps: a key `NSMenu` handled is lost | B1 logic tests over `MuesliActionPanelLogic` for every row of the keyboard table, including wrap, disabled skip and page back. Type-to-select tests for prefix, diacritics, wrap and the one-second reset |
| Settings pop-ups pick the wrong value, the old label collision | B7 test for every `muesliSettingDefinitions` choice list: the sections equal the choices in order, the disabled custom value comes first, and selection maps by index, never by title |
| A settings pop-up is cut off in 093's smaller window | The floating host is not clipped. B2 placement tests: chosen row over the trigger, clamping to the screen's visible frame, scrolling when the list is taller than the screen |
| The status panel stays open or opens on the wrong display | B4 tests with injected events for each close trigger. Manual pass on two displays and a full-screen space, because headless tests cannot drive the menu bar |
| The status panel steals activation from the front app | Manual check that the front app keeps its menu bar while the panel is open |
| Context menus break text editing | B3 test that a secondary click on an `NSTextView` or `NSTextField` still reaches the system menu |
| Recording actions move in the status panel | Step A's status order test runs unchanged against the new sections |
| A parallel packet adds a native dropdown | The B1 guard test |

### 7.6 Not verified

- How VoiceOver announces an `NSAccessibilityElement` menu that lives in a non-activating panel. The roles follow AppKit's documented menu attributes, but they have not been heard.
- How the status panel behaves when the menu bar auto-hides in a full-screen space while the panel is open. The plan closes it.
- Whether the app runs sandboxed, which decides if the save panel is out of process. U4 is removed either way.
- The frames are drawn, not captured.

Round four, approved on 2026-12-17: Step B as rescoped in section 7 ("Approve (Recommended)"). Date fields and the graphical calendar: the operator chose "Make them custom", so the proposed exception E5 is dropped and Step B adds a custom date field and calendar component to the Menu panel family.
