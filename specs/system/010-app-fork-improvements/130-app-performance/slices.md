---
title: "Items: App performance"
description: "The sixteen items PF-01 to PF-16, the seven slices, the performance budget and the order of the build."
trigger_phrases:
  - "app performance items"
  - "performance budget slices"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_LEVEL: 2 -->
# Items: App performance

Paths are relative to `app/native/sources/`. Line numbers move, so find the symbol first. The figures of this file come from an optimised build made for the plan on 2026-12-22. The gate runs a debug build, and its stored values stand in the budget test.

## 1. ITEMS, BEST FIRST

Ranked by what the person feels against the risk of the change.

### PF-01 A paused recording costs nothing
High, S, low risk. **Sonnet 5.6.** From MT1. Lanes: untouched. Slice 1.

- **Cause:** a 0.1 s timer calls `tick()`, which writes `currentTime` also when nothing plays. `@Published` announces equal values, so the player, the waveform and the right column redraw.
- **Change:** in `MeetingPlaybackModel.tick()` return early when `player.isPlaying` and `isPlaying` are both false and `currentTime == player.currentTime`. Keep the branch for reaching the end.
- **Before and target:** 154 M and 35 to 49 ms per second. Target at most 20 M per second (prototype 14 M, 3 to 4 ms).
- **Test:** in `meeting-playback-model-tests.swift` load a short silent file, count `objectWillChange` over 20 ticks while paused and expect 0. Also test seek while paused, the end of the file and the rewind.
- **Files:** `native-app/meeting-playback-model.swift` and its test.

### PF-02 Equal data does not redraw
High, S, low risk. **Sonnet 5.6.** From MT3 and part of P1 and S1. Lanes: untouched. 128 adds `transcriptionModel` to `MeetingRecord`. Slice 3.

- **Cause:** Observation skips a write of an equal value only for `Equatable` types. `MeetingRecord`, `MeetingFolder`, `DictationStats`, `MeetingStats`, `DictationRecord` and `TimelineEntry` are not, so each refresh redraws once at once and once when the figures arrive.
- **Change:** make these types `Equatable` with the compiler's own comparison, so no field can be forgotten. Do not write a comparison by hand.
- **Before and target:** unchanged refresh 574 M until drawn and 929 M in all. Alone, PF-02 took the default view from 489 to 308 M. With PF-03 the target is at most 110 M and one drawing pass fewer.
- **Test:** with `withObservationTracking` on `meetingRows`, `folders`, `selectedMeetingRecord` and the three figures, a second `syncAppState()` without a change fires nothing. A changed title fires once.
- **Files:** `transcriber-core/storage-models.swift`, plus a test.

### PF-03 One database connection for the main thread's reads
High, M, medium risk. **Opus 5.6.** From MT2, P1, S1, P6. Lanes: untouched, but 122, 125 and 128 edit the same file. Slice 2.

- **Cause:** `openDatabase()` opens a new connection for each read. SQLite then parses 226 schema objects again. That is 1.3 ms of processor time each time against 0.01 ms on an open one (three rounds of 25).
- **Change:** `DictationStore` keeps one read-only connection for the main thread. The reads that `syncAppState()` and `meeting(id:)` use take it. Writes and background work keep their own connection as today.
- **Must hold:** close it before the library is moved, restored, deleted or replaced, and at quit. Never leave a transaction open on it. Open it again when the file at the path is a different one.
- **Before and target:** the refresh function 22 to 36 ms, target at most 10 ms. Alone, it took opening a folder from 1595 to 1187 M and an unchanged refresh from 489 to 284 M in the default view. My prototype shared the connection for writes too, so the safe version may gain a little less on note saves.
- **Test:** a debug counter of opened connections. One refresh opens none after the first, and opening a subfolder opens none. Also test a read after a write from another connection and after the file was replaced.
- **Files:** `transcriber-core/dictation-store.swift`, new `transcriber-core/performance-counters.swift`, `dictation-store-tests.swift`.

### PF-04 The list measures only columns it shows
High, S, low risk. **Sonnet 5.6.** From P2. Lanes: 124 and 125 edit the file, the call is unchanged in both. Slice 4.

- **Cause:** `folderListView` measures the text of all rows by six columns on each redraw, also when there is no folder row and so no table header.
- **Change:** pass no measured widths when `context.entries.folders` is empty. Otherwise keep the widths until the rows, the zoom or the font change.
- **Before and target:** arrow key 428 M, target at most 340 (prototype 323). Setting change with the list open 364 M, target at most 270 (258). Meetings page 1663 to 1452 M.
- **Test:** a counter of `measuredListWidths` calls: 0 for ten arrow keys in All meetings, 1 in a place with folders. Compare one picture of a folder list at 100 and 150 percent.
- **Files:** `native-app/meetings-view.swift`, `native-app/meetings-list-layout.swift` and `meetings-folder-browser-tests.swift`.

### PF-05 Settings reads the permissions once
High on that page, S, low risk. **Sonnet 5.6.** From P3. Lanes: **123 already fixes the largest part**, because its page builds the values only while a search is typed. Only the search remains. Slice 5, after 123 has landed.

- **Cause:** the values of all settings are built in each redraw, and several ask macOS for permissions. One set of questions takes about 27 ms here (microphone 18 to 22, input monitoring 8).
- **Change:** in the search results pass one permission snapshot to `snapshot(config:source:permissions:)`. Read it when the page appears and when the app becomes active.
- **Before and target:** changing a setting waited 113 ms, target at most 20 ms (prototype 12). Opening Settings 184 ms, target at most 130 (121). Time per letter in the settings search is not measured. Take it first.
- **Test:** count permission reads with a stub: at most 1 for opening the page and typing eight letters. A permission granted while the app was in the background shows on return.
- **Files:** `native-app/settings-page.swift` and its test.

### PF-07 A finished meeting stays readable
High, S to M, medium risk. **Opus 5.6.** From B1. Lanes: 128 rewrites this function but still sets the status, so build on 128. Slice 3.

- **Cause:** after the first result is saved, the automatic second pass sets the stored status back to processing. The page then hides the summary and transcript that are already there. This part is read from code.
- **Change:** in `retranscribe` skip `updateMeetingStatusAndScheduleSyncThrowing(... .processing)` when `editGuard` is set. The status row for a running pass (`retranscriptionStatus(for:)`) already stands on every meeting page and shows the progress. Delete, resume and re-transcribe already check the running task.
- **Must hold:** a pass the person starts by hand keeps its progress page. When the person edits during the automatic pass, their edit wins and the pass ends quietly, not as a failure. That case becomes more common now. Check move, split and export for a rule that relied on the status.
- **Before and target:** first result 49.5 s after the end (22 meetings, 21 to 104 s), then hidden for up to another 96 s (19 meetings, 35 to 214 s). Target: hidden 0 s.
- **Test:** in `meeting-full-pass-policy-tests.swift` and a controller test: the status stays completed during an automatic pass, is processing during a manual one, and an edit during the pass is kept without an error.
- **Files:** `native-app/controller.swift` and tests.

### PF-06 A saved note updates one meeting
High, M, medium risk. **Opus 5.6.** From MT4, S2 and part of P1. Lanes: untouched. Build after PF-02 and PF-03. Slice 3.

- **Cause:** 0.45 s after the last key the note is saved and then the whole library is refreshed.
- **Change:** `updateMeetingNotes` and `updateMeetingManualNotes` read the one meeting back and replace it in `meetingRows` and `selectedMeetingRecord`. Then refresh the figures in the background. Title and transcript edits keep the refresh, because lists and counts depend on them.
- **Not now:** saving on a background worker. It adds risk to the order of saves and to quitting. Consider it only if a pause is still felt.
- **Before and target:** longest meeting 1039 M until drawn and 2479 M in all, 100 to 131 ms. Target at most 720 and 800 M (prototype 692 and 701 M, 82 to 95 ms).
- **Test:** after a note save the list, the open page and the store hold the same text, no other list is read, and the saved sign still appears. Existing tests for flush on leaving and on quit stay green.
- **Files:** `native-app/controller.swift` and tests.

### PF-08 Light avatars in the list
Medium, M, medium risk. **Opus 5.6.** From P4 and perhaps P7. Lanes: untouched. The design plan gives `person-card.swift` to its slice J. Slice 4.

- **Cause:** each face in each row is a button with its own state, hover, help tag, card and AppKit view.
- **Change:** draw the faces as one light view with one hover and one click area that finds the face by position. Mount the card and its anchor on hover or keyboard opening.
- **Must hold:** hover card, click to People, VoiceOver names and actions, the row's person key, and the switch to a count when room is short.
- **Before and target:** scrolling 600 points 309 M, target at most 215 (prototype with plain faces 185). Opening a folder a further 250 M less, going to Meetings a further 176 M less. The plain faces had no hover, so expect somewhat less.
- **Test:** the scroll step of the budget, plus tests for position to person, keyboard opening and accessibility actions.
- **Files:** `native-app/design-system/organisms/person-card.swift` and tests.

### PF-09 Dictation is not refused after a meeting
Medium to high for someone who dictates, M, medium to high risk. **Opus 5.6.** From B2, known from code only. Lanes: 128 adds passes that wait and start again when the app is idle (`keepFinalPassForLater`), which this needs. Slice 3, after PF-07 and after 128.

- **Cause:** the automatic pass uses the stage `transcribingAudio`, which blocks dictation. `handlePrepare` then returns without a message.
- **Change, first step:** when the key is refused for this reason, say so in the indicator.
- **Change, second step:** a dictation start stores the automatic pass for later and cancels it, as a new meeting already does. Dictation waits until the pass has let go of the models.
- **Before and target:** refused for a part of the 96 s in PF-07, not measured. Target: the key always answers, with recording or with a reason.
- **Test:** a controller test with a stub pass: the key starts dictation, the pass waits and runs again once. Two users of a model at the same time must be impossible.
- **Files:** `native-app/controller.swift`, `native-app/meeting-model-controller.swift` (from 128) and tests.

### PF-10 No refresh twice in a row
Low after PF-02 and PF-03, S, low risk. **Sonnet 5.6.** From MT6 and B3. Lanes: untouched. Slice 3.

- **Cause:** `historyWindowController?.reload()` is itself a refresh, and the caller runs another one directly before or after it. There are 13 such pairs in `controller.swift`, four of them in the second pass.
- **Change:** delete the second call of each pair. Where the window may not exist, use the form that already stands at `controller.swift:15298`: `reload()` when there is a window, otherwise `syncAppState()`. Do not merge calls per event loop turn yet, since callers read the state directly afterwards.
- **Before and target:** two refreshes 105 ms, with PF-02 and PF-03 17 ms. Target: one refresh for one action.
- **Test:** a counter of refreshes: delete meeting, new folder and one finished pass run the expected number.
- **Files:** `native-app/controller.swift`, `native-app/recent-history-window-controller.swift`.

### PF-11 Saving a setting does less
Medium, M, medium risk. **Sonnet 5.6.** From MT5. Lanes: 122 and 123 edit `settings-view.swift`, cause untouched. Slices 3 and 5.

- **Cause:** each saved setting scans the model folders twice, once more for the menu bar, and runs a full refresh through `updateBackendLabel()`. 13 text fields save on every key.
- **Change in slice 3:** remove the refresh from `updateBackendLabel()`, because the lines after it already publish what changed. Read the downloaded models once per save and pass the list on.
- **Change in slice 5:** the address and identifier fields save on Return and on leaving the field, as the key fields do.
- **Before and target:** 85 to 93 ms until drawn (first report, three runs), of which about 40 ms is the refresh and 10 to 11 ms the settings write with real models. Target at most 45 ms. The cost per key is from code only, so measure it first.
- **Test:** eight letters in an address field save once. A model downloaded or deleted outside the app still shows after return to the app.
- **Files:** slice 3 `native-app/controller.swift`, `native-app/recent-history-window-controller.swift`, `native-app/status-bar-controller.swift`. Slice 5 `native-app/settings-view.swift`.

### PF-12 Insights shows the last figures at once
Medium, M, medium risk. **Opus 5.6.** From S3. Lanes: 125 edits the Insights types, cause untouched. K-04 of the design plan changes the loading look. Slice 2.

- **Cause:** before Insights shows anything it analyses each meeting whose `updated_at` changed, also after a move or a status change that left the text alone.
- **Change:** return the cached figures first and refresh behind them with a small sign that figures are being updated. Compare a hash of the text instead of `updated_at`. Do not add parallel analysis. It does not help.
- **Before and target:** 17 to 39 s for 207 changed meetings on a busy machine, about 7 s of word analysis on a calmer one, 0.06 to 0.24 s when current. Target: figures within 0.3 s in every case, except on the very first run.
- **Test:** in `insights-tests.swift`: with 50 meetings marked as changed the first answer comes from the cache and the second is right. A move changes no hash.
- **Files:** `transcriber-core/dictation-store.swift`, new `native-app/insights-snapshot-loader.swift`, `native-app/insights-view.swift`, `native-app/dashboard-root-view.swift`.

### PF-13 The chat index is ready before the first question
Medium, S, low to medium risk. **Sonnet 5.6.** From S4. Lanes: untouched. Slice 2.

- **Cause:** the index is built inside the first search, for up to 200 meetings in one write transaction. `warmIndex()` exists and nothing calls it. In the library copy 197 meetings wait.
- **Change:** first commit after each meeting, so other writes never wait behind it. Then call `warmIndex()` at low priority when chat is opened, not at app start. Stop it while a recording runs and respect private mode.
- **Before and target:** 6.0 to 6.8 s once (four runs), afterwards 2 ms. Target: under 0.1 s in the first search when chat has been open for ten seconds.
- **Test:** in `meeting-chat-retrieval-tests.swift`: a write from a second connection succeeds between two meetings, and a cancelled run continues where it stopped.
- **Files:** `transcriber-core/meeting-chat-retrieval.swift`, `native-app/meeting-chat-coordinator.swift`.

### PF-14 Find out where the start goes
Medium, S for the measurement, low risk. **Sonnet 5.6.** From S5. Lanes: untouched. Slice 3.

- **Cause:** not known well enough. One start took 2.63 s from the last notice to the window: 1.15 s without a log line, 0.59 s for the login item.
- **Change:** add signposts around the controller's parts, the login item, recovery, sounds and window building. Ask the login item status once instead of twice. Decide on moving work behind the first frame only after three normal starts have been measured by the operator's own use.
- **Before and target:** 2.63 s, one start. Target after the second step: window within 1 s.
- **Test:** a stub login manager is asked once. Recovery still ends before a recording can start.
- **Files:** `native-app/controller.swift`, `native-app/app-delegate.swift`, `native-app/launch-at-login-manager.swift`.

### PF-15 The transcript is built after the notes
Low to medium, S, low risk. **Sonnet 5.6.** From P8. Lanes: 120 and 128 edit the file, cause untouched. Slice 6.

- **Cause:** opening a meeting builds the whole transcript behind the notes.
- **Change:** mount it after the first drawing or on the first visit of the tab, then keep it.
- **Before and target:** opening a meeting about 1520 M, the longest 1790 to 1815 M. Target at most 1300 and 1600 (first prototype 1242 and 1545). The work in total stays the same.
- **Test:** a search hit, a citation and the find key open the transcript at the right line on a page that never showed it.
- **Files:** `native-app/meeting-detail-view.swift`.

### PF-16 Later, only if it is still felt
- **Skip the refresh on navigation.** Saves about 94 M, 7 to 9 ms, after PF-02 and PF-03. First prove that no caller needs the refresh for settings or recording state.
- **Split the list page (P5).** Move the selection into the row and read single settings instead of the whole config. An arrow key still costs about 320 M after PF-04. M, medium risk, Opus 5.6.
- **Live transcript (MT8, B4).** 3 to 7 ms for each caption, up to four a second for each side. Give it to C-02 of the design plan, which rewrites that pane, and use `cachedTurns` or `LiveTranscriptPresentationModel` there.
- **Low, off the main thread or a few milliseconds:** rows beyond 200, the search trigger (S6), the chat source list (S8), speaker naming at stop (B5) and a time limit for slow browsers (B6). Packet 126 edited the browser file and did not add the limit.

## 2. SLICES AND ORDER

State on 2026-12-22: `plan.md` section 4 says which items are written. The order below is that of the plan.

No file belongs to two slices. Tests follow their slice.

| Slice | Items in order | Files | Builder |
| --- | --- | --- | --- |
| 0 Measure | Budget of section 6 | new `transcriber-tests/performance-budget-tests.swift`, new `transcriber-core/performance-counters.swift`, `scripts/gate-config.sh` | Sonnet 5.6 |
| 1 Playback | PF-01 | `meeting-playback-model.swift` | Sonnet 5.6 |
| 2 Store | PF-03, PF-13, PF-12 | `dictation-store.swift`, `meeting-chat-retrieval.swift`, `meeting-chat-coordinator.swift`, `insights-view.swift`, `dashboard-root-view.swift`, new `insights-snapshot-loader.swift` | Opus 5.6, PF-13 Sonnet 5.6 |
| 3 State | PF-02, PF-10, PF-07, PF-06, PF-11 (first half), PF-14, PF-09 | `storage-models.swift`, `controller.swift`, `recent-history-window-controller.swift`, `status-bar-controller.swift`, `app-delegate.swift`, `launch-at-login-manager.swift`, `meeting-model-controller.swift` | Sonnet 5.6 for PF-02, 10, 11, 14. Opus 5.6 for PF-06, 07, 09 |
| 4 List | PF-04, PF-08 | `meetings-view.swift`, `meetings-list-layout.swift`, `person-card.swift` | Sonnet 5.6 for PF-04, Opus 5.6 for PF-08 |
| 5 Settings | PF-05, PF-11 (second half) | `settings-page.swift`, `settings-view.swift` | Sonnet 5.6 |
| 6 Meeting page | PF-15 | `meeting-detail-view.swift` | Sonnet 5.6 |

**Order.** Start when 120 to 128 have landed, because all nine lanes edit `controller.swift` and 123 rewrites the Settings page. Slice 0 goes first and hands the counters file to slice 2. Then slices 1 to 5 can run side by side. PF-06 needs PF-02 and PF-03. PF-01 touches a file that no lane edits, so it can land any time.

**Design packet 129.** It owns some of these files in its stage 2: `meetings-view.swift` (B), `person-card.swift` (J), `settings-page.swift` and `settings-view.swift` (G), `meeting-detail-view.swift` (C), `insights-view.swift` (K). Land slices 4 to 6 and PF-12 before stage 2 starts, or hand those items to the named owners. No item in 129 repairs any of these causes. B-04 removes the compact row and B-14 the figures line, which may change the numbers. Run the budget again after 129.

**Checks for every slice.** Before and after numbers from the budget in the same session, three rounds taking turns. The gate is green twice. Changed pages are looked at in pictures at 100 and 150 percent. Nothing is pushed.

## 3. PERFORMANCE BUDGET

A small suite, `PerformanceBudgetTests`, on an invented library: 210 meetings, 11 folders with four subfolders, one transcript of 100,000 characters, a silent recording, zoom 150, window 2160 by 1269, never shown.

**Three kinds of check, because milliseconds are useless on a busy machine:**

1. **Counts** fail the gate. They are exact on every machine.
2. **Instructions** (`proc_pid_rusage`, `ri_instructions`) warn at 10 percent and fail at 20 percent above the stored value. The numbers below are from an optimised build. The gate runs a debug build, so its own values are recorded once when slice 0 lands.
3. **Milliseconds** are printed, never judged.

| Step | Now | Budget after the first six | Goal later | Count in the gate |
| --- | --- | --- | --- | --- |
| Go to Meetings | 1663 M, 158 to 208 ms | 1300 M | 1000 M, 100 ms | at most 1 refresh, 0 new connections |
| Open a folder | 1586 M, 132 to 186 ms | 1200 M | 850 M, 100 ms | 0 new connections, subfolder too |
| Back to the list | 1703 M, 173 to 249 ms | 1350 M | 1050 M | at most 1 refresh |
| Open a middle meeting | 1520 M, 199 to 254 ms | no worse | 1300 M | transcript not built before the first drawing (PF-15) |
| Open the longest meeting | 1815 M, 238 to 303 ms | no worse | 1600 M | the same |
| Letter in the list search | 264 M, 32 to 45 ms | no worse | 150 M, 16 ms | 0 database reads |
| Letter in global search | 16 ms (first report) | no worse | 16 ms | search never on the main thread |
| Arrow key in the list | 428 M, 43 to 62 ms | 340 M | 200 M, 16 ms | 0 width measurements |
| Unchanged refresh | 574 M, 50 to 55 ms | 110 M | 0 | 0 redraws of the page |
| At rest, list | 13 M and 2.4 to 2.7 ms per second | 20 M per second | the same | 0 writes to the page state in 3 s |
| At rest, paused recording | 154 M and 35 to 47 ms per second | 20 M per second | the same | 0 announcements in 20 ticks |
| Memory growth | not measured | at most 20 MB after opening and closing 50 meetings | the same | `phys_footprint` before and after |

**Installed app, by hand after each install, from outside:**
- Processor at rest: `ps -o time=` 30 s apart, three times, with no recording. Now 0.02 to 0.03 s, about 0.1 percent of one core. Budget 0.1 s.
- Memory at rest: `footprint <pid>`. Now 206 MB shortly after the start and 266 MB after two hours. Budget 300 MB, and at most 20 MB of growth in an hour without use.

The memory growth limit is a proposal. Slice 0 measures it first and then sets the number.
