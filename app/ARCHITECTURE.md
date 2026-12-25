---
title: "Architecture: Skilled Transcriber app"
description: "How the Skilled Transcriber macOS app works as one system: one Swift package, the dependency direction between its targets, the dictation and meeting flows, the runtime subsystems and the build and test gate."
trigger_phrases:
  - "Skilled Transcriber architecture"
  - "swift package topology"
  - "dictation and meeting flow"
  - "build and test gate"
importance_tier: "important"
version: 1.0.0.0
---

# Architecture: Skilled Transcriber app

> How the Skilled Transcriber code works as one system, from the package targets to the flows that write a dictation row or a saved meeting.

---

## 1. OVERVIEW

Skilled Transcriber is a native macOS app for dictation and meeting transcription. Its code lives in the Swift package `native` at the root of the app folder. The process starts in `native/sources/native-app-shell/main.swift`, where the `TranscriberMain` enum calls `TranscriberAppEntry.run()`. That call in `native/sources/native-app/app-entry.swift` creates `NSApplication`, installs `AppDelegate` and enters `NSApplicationMain`. `AppDelegate.applicationDidFinishLaunching` resolves `RuntimePaths`, registers the bundled fonts, builds a `TranscriberController` and calls `start()` on it.

`native/Package.swift` declares four products. The library `TranscriberCore` builds the `TranscriberCore` target. The library `TranscriberAppCore` builds the `TranscriberApp` target, which holds the app itself. The executable `TranscriberApp` builds the thin shell target `TranscriberAppShell`. The executable `transcriber-cli` builds the `TranscriberCLI` target. `TranscriberController` owns the services. `AppState` holds the observable state that the windows read.

### Architecture diagram

```text
hotkey      menu bar      Shortcuts and Siri
                      │
                      ▼
┌────────────────────────────────────────────┐
│ TranscriberAppShell                       │
│ main.swift, app-intents/                   │
└────────────────────────────────────────────┘
                      ▼
┌────────────────────────────────────────────┐
│ TranscriberApp                            │
│ TranscriberController, views, speech engines    │
└────────────────────────────────────────────┘
                      ▼
┌────────────────────────────────────────────┐
│ TranscriberCore                                 │
│ DictationStore, meeting chat, search       │
└────────────────────────────────────────────┘
                      ▼
┌────────────────────────────────────────────┐
│ transcriber.db and the support folder      │
└────────────────────────────────────────────┘
```

---

## 2. PACKAGE TOPOLOGY

```text
app root
├── native/                          # package TranscriberNative
│   ├── sources/
│   │   ├── transcriber-core/                    # stores and records
│   │   ├── native-app/              # controller, views
│   │   ├── native-app-shell/        # entry, intents
│   │   ├── transcriber-cli/                     # TranscriberCLI
│   │   ├── transcriber-llm/                     # LLM wrapper
│   │   ├── gemma-audio-evaluation/         # audio encoder
│   │   ├── audio-graph-exception-bridge/   # audio guard
│   │   ├── local-vqe-bridge/               # C loader
│   │   └── cotypist-input-method/          # input method
│   ├── tests/                              # two test targets
│   └── local-vqe/                          # model folder
├── xcode/                           # xcodegen spec
├── design-system/                          # visual reference
├── scripts/                                # build and release
├── docs/                                   # documentation
├── assets/                                 # images and icons
├── database-schema.md                      # schema guide
└── README.md
```

### Onboarding flow

First run opens `OnboardingWindowController` at 800 by 560. `OnboardingView` composes the `TranscriberSetupSteps` rail, the seven views and the setup `TranscriberActionBar`, while `OnboardingFlow` orders the eight steps for the chosen use case and shares the Permissions and Meetings view. `OnboardingSetupState` holds the pure view state for the cards, download formatting, shortcut preview, permission rows, practice phases and finish quick reference. `OnboardingProgress` persists schema five progress and maps old saved steps, and `TranscriberController.completeOnboarding` writes the name, model, hotkey, use case and meeting start choice before opening the completion tab.

Allowed dependency direction. Every edge below is a `dependencies:` entry of the manifest:

```text
TranscriberAppShell       ──▶ TranscriberApp
TranscriberApp            ──▶ TranscriberCore
TranscriberApp            ──▶ TranscriberLLM
TranscriberApp            ──▶ GemmaAudioEvaluation
TranscriberApp            ──▶ AudioGraphExceptionBridge
TranscriberApp            ──▶ LocalVQEBridge
TranscriberCLI                  ──▶ TranscriberCore
TranscriberCLI                  ──▶ TranscriberApp
TranscriberTests                ──▶ TranscriberApp
TranscriberTests                ──▶ TranscriberCore
TranscriberTests                ──▶ TranscriberCLI
TranscriberTests                ──▶ TranscriberLLM
TranscriberTests                ──▶ GemmaAudioEvaluation
TranscriberTests                ──▶ AudioGraphExceptionBridge
TranscriberTests                ──▶ AudioGraphTestSupport
TranscriberTests                ──▶ HeadlessPresentationTestSupport
TranscriberTests                ──▶ LocalVQEBridge
GemmaAudioEvaluationTests  ──▶ GemmaAudioEvaluation
```

The direction is one way. `native/sources/native-app-shell` depends on `native/sources/native-app`. `native/sources/native-app` depends on `native/sources/transcriber-core`. `TranscriberCore` names no target of its own package, so the store layer cannot reach a view or a controller. `TranscriberCLI` sits beside the shell and also depends on the app target. The Markdown views of the design system live inside the app target under `native/sources/native-app/design-system/organisms` (`markdown-block.swift`, `markdown-response.swift` and `markdown-layout.swift`). The shared chat views `ChatHeaderBar`, `ChatMessageView` and `ChatComposerBar` live in `native/sources/native-app/chat-popover-chrome.swift` at the app-target root, so no view layer sits outside the package.

The app target also names products of remote packages, among them `MLX`, `MLXNN`, `MLXLLM`, `FluidAudio`, `WhisperKit`, `Sparkle`, `Tokenizers` and `Atomics`. The core target names one remote product, `ZIPFoundation`.

---

## 3. CANONICAL FLOWS

**Dictation, from the hotkey or the App Intent to the pasted text.**

1. `HotkeyMonitor` in `native/sources/native-app/hotkey-monitor.swift` turns a key press into a call of its `onStart` or `onStop` closure.
2. `TranscriberController` in `native/sources/native-app/controller.swift` assigns those closures to `handleStart()` and `handleStop()`.
3. `handleStart()` calls `beginRecording(mode:duckingEnabled:mediaPauseEnabled:captureInterval:)` on `DictationAudioSessionManager` in `native/sources/native-app/dictation-audio-session-manager.swift` and keeps the returned session id.
4. `handleStop()` calls `stop()` on the same manager. The session then reports the `stopped` case of `DictationAudioSessionEvent` with the recorded WAV file to `handleDictationAudioSessionEvent(_:)`, which calls `finishStandardDictationStop(wavURL:startedAt:hostedSession:)`.
5. `finishStandardDictationStop(wavURL:startedAt:hostedSession:)` runs `BufferedDictationFinalizer.transcribe(session:recordedSampleCount:drainTimeout:onDecision:reuse:nonStreaming:)` from `native/sources/native-app/buffered-dictation-finalizer.swift` and gets a `SpeechTranscriptionResult`.
6. The same method finishes in `completeDictationPaste(text:duration:appContext:startedAt:formattingRules:backend:bodhanMeasurement:transcriptionModel:latencyTrace:recoveredAfterFailure:)`, which calls `paste(text:appendDictationSentenceSpace:prepareTextForTarget:onTextPrepared:pasteboard:)` on `PasteController` in `native/sources/native-app/paste-controller.swift`. That function writes the clipboard, sends the paste shortcut and the text lands at the cursor.

The App Intent enters at the same controller. `StartDictationIntent` in `native/sources/native-app-shell/app-intents/start-dictation-intent.swift` calls `TranscriberShortcutsRuntime.waitForController(timeout:)`, then `startDictationForShortcuts()`. That method runs the admission guards and calls `handleToggleStart()`. `StopDictationIntent` reaches `stopDictationForShortcuts()`, which calls `handleToggleStop()`.

A streaming backend takes the second path. `StreamingDictationController` in `native/sources/native-app/streaming-dictation-controller.swift` starts with `start()`. Its partial text is typed at the cursor with `typeText(_:)` on `PasteController`. On stop, `handleStop()` calls `stop` on the streaming controller with a completion closure and `finishNemotronStreamingStop(finalText:startedAt:sessionID:)` closes the flow through `completeDictationPaste(...)`.

**A recorded meeting, from the start of the recording to the saved notes.**

1. `startMeetingRecording(...)` on `TranscriberController` checks the backend and writes the live row with `createLiveMeeting(...)` on `DictationStore` in `native/sources/transcriber-core/dictation-store.swift`.
2. `installMeetingCapture(id:title:calendarEventID:backend:templateSnapshot:)` builds the microphone recorder and a `MeetingSession` from `native/sources/native-app/meeting-session.swift`.
3. `MeetingSession.start()` begins capture. Rotated chunks go to `transcribeMeetingChunk(at:backend:...)` on `TranscriptionCoordinator` in `native/sources/native-app/transcription-runtime.swift`. `MeetingChunkCollector` keeps the in-flight tasks. Microphone audio first passes `MeetingNeuralAec`, which aligns host-time anchored reference frames and applies the delay estimate to the active processor. After transcription, `TranscriptReconciler` calls `MicrophoneBleedFilter` to drop microphone sentences that repeat the system route in a padded window, then `TranscriptFormatter` consolidates turns and caps each line at 600 characters and 90 seconds.
4. `stopMeetingRecording(forSystemSuspension:preservingCalendarSwitch:)` calls `MeetingSession.stop(template:onRecordingReady:)`. That method drains the collectors and calls `summarize(transcript:meetingTitle:config:template:...)` on `MeetingSummaryClient` in `native/sources/native-app/meeting-summary-client.swift`.
5. The notes come back in `formattedNotes` on `MeetingSessionResult`. `persistCompletedMeetingResultAndDispatchHook(_:existingMeetingID:preparedRecordingSave:)` saves them through `persistCompletedMeetingResult(...)`. That method calls `completeLiveMeeting(...)` on `DictationStore` for a live row and `insertMeeting(...)` for a new record.

**Stop and discard.** `discardMeetingWithConfirmation()` stops a live recording with `MeetingSession.discard()`, which never starts the pipeline above. A plain stop registers a `MeetingStopInFlight` whose `MeetingStopPhase` (`meeting-discard.swift`) stays discardable until the persist gate. `discardProcessingMeetingWithConfirmation(id:)` marks it discarded and cancels the stop task. `MeetingSession.stop` asks `shouldAbandonStop` before the retained audio is saved, before diarization, before the title and before the summary, and `passMeetingStopPersistGate` throws in the same main-actor turn as the save, so a discarded stop saves nothing, runs no hook and writes no export.
6. `persistCompletedMeetingResultAndDispatchHook(...)` then calls `dispatchCompletedMeetingHook(meetingID:completedAt:details:config:)` on the hook dispatcher. When `config.autoExportMarkdownEnabled` is set, it calls `exportIfConfigured(meeting:config:)` on `MeetingMarkdownAutoExporter` in `native/sources/native-app/meeting-markdown-auto-exporter.swift`.

**Call end, boundary and split.** While a recording runs, `MeetingDetectionService` in `native/sources/native-app/meeting-monitor.swift` reads the armed source through `MeetingEndSignalReader` in `native/sources/native-app/meeting-end-signals.swift` using only retained CoreAudio objects, the assertion reader, the sensor snapshot and the browser window room probe. `AudioAttributionService` starts a background seed scan when source liveness lacks a client of the source, keeps only clients of the source bundle, retries a skipped seed and logs only the source and counts with no other app names. The browser room probe reads the tab strip when the browser offers it, so a background meeting tab keeps the room present and an unproved room stays unknown. `MeetingCallEndPolicy` in `native/sources/native-app/meeting-call-end-policy.swift` classifies the source and returns a certain or likely end. A named corroborating signal is checked for every class and named in the log only when it held. A reliable rule holds its stop while the second signal is active, inside its grace or unreadable for one grace, then gives the quiet notice instead of waiting silently. A browser call without a tracked client ends only when the assertion is clear and the room is gone, each seen active first and held past the grace, while an unknown room gives the notice from the assertion alone. Camera off alone or a cleared assertion alone gives the notice and never stops anything at once. `MeetingAutoStopObserver` counts down once when Zoom, Teams or Webex keeps its assertion cleared with the network reachable and no running microphone client. Slack desktop keeps its tracked input release stop. `MeetingCallEndReportState` reports each kind of evidence once, re-arms on alive and reports again on a new kind of evidence or a fresh silence run after Keep recording. `TranscriberController.handleCallEndDecision` stops a certain reliable source at once through `stopMeetingRecording` with the post-stop Undo notice, shows the countdown notice for a certain corroborated or unreliable source, shows one quiet advisory notice that the call seems to have ended for uncertain evidence or a setting that is off, and every automatic stop path offers the same Undo notice. Switching the setting off cancels a running countdown and closes its notice at once, while switching it on judges the waiting end again. A running countdown cancels itself and its notice closes when the call is seen alive again. The setting is on by default for a new configuration while a stored false is left as stored. `MeetingSilenceAutoStopTracker` in `native/sources/native-app/meeting-silence-scanner.swift` is the silence safety net for unreliable sources and starts a fresh run after Keep recording. `MeetingCallBoundaryPolicy` in `native/sources/native-app/meeting-call-boundary-policy.swift` decides from the observed gap whether the next call merges or starts a new meeting, sharing the pending recording switch with the calendar switch so the finished meeting transcribes first. A second call that merges into one recording stays unmonitored for its own end because the reader stays armed to the first call. For a stored long recording, `MeetingSplitService` in `native/sources/native-app/meeting-split-service.swift` plans cuts from explicit clock times or `MeetingSilenceScanner`, refuses unsafe input with a fix sentence, keeps the original `.m4a` and records one backup and one undo record.

---

### First launch after an earlier build

`TranscriberAppEntry.run()` calls `IdentityLaunch.settleLibrary` before `AppDelegate` exists, so no store, preference reader or credential reader can start first. `IdentityBootstrap.ensureReady` takes a lock and reads a journal in `~/Library/Application Support/Skilled Transcriber Migration/`. When an earlier build left a library under its former name, `IdentityMigration` builds a copy in a hidden folder on the same volume, checks it and moves it into place with one rename that never replaces anything.

- The copy reads the originals and never writes, renames or deletes one. Preferences, sign-ins and downloaded models are copied the same way, and a value the current build already holds wins. The sign-ins include one for each Microsoft calendar in the copied account list. A launch after a copy that an earlier build finished brings those over as well. When macOS keeps a sign-in closed, the app asks "Keep your sign-ins?" once for that sign-in. Without that permission it stays with the earlier build, and the person signs in again in Settings.
- The copy waits for a quiet library. It stops while the earlier app, its command or any other program holds a file below the earlier folder open. It notes the size, the time and the identity of every library file before the copy and compares them right before the rename. A change starts the copy again, up to three times, and then the launch stops and says so.
- `IdentityMigration` rebuilds a damaged search index in the copy from its content table and compares the row counts of ordinary tables only. A database that is damaged elsewhere stops the copy with a message.
- Preferences that hold a path inside the earlier folder get the path of the copy. A path elsewhere stays as it was.
- A model that could not be copied is tried again at the next launches, three times in all. It never stops the library.
- Every stop shows a notice with **Try again** or **Quit**. If the current library folder disappears later, the app asks before it copies the earlier one again, and moves what is left in that folder to `Skilled Transcriber Backups`. If the earlier version was used after the copy, the app says that its newer work is only there. It compares the content of that database first, so a restored home folder raises no such notice.
- Data of removed features does not travel. It is neither copied nor backed up.
- A stored choice of the retired LFM 2.5 cleanup model loads as **Skilled Transcriber Cleanup Lite** through `PostProcessorOption.retiredIDs`, and cleanup stays on or off as it was. `RetiredFeatureCleanup.removeRetiredModel` deletes the model's folder below `~/.cache/transcriber/models/` once, only when the install record inside names its repository. The earlier build's model folder is never changed, and its copy of this model stays there.
- `RetiredFeatureCleanup.removeBoard` deletes the files of the removed Board once: `board.json`, `board.corrupt.json` and the numbered copies, by exact name and only as regular files directly in the support folder. It removes the three `board.` preferences, keeps its own record `retiredBoardCleanup.v1` and stops when the support folder is a link. `IdentityMigration.isExcluded` keeps the same files out of a copy of the earlier library, so they cannot come back.
- A current folder without a person's data moves to `Skilled Transcriber Backups` under a dated name. A current folder with a table that holds a person's rows stops the copy, and the app asks which one to use.
- The command line and the Shortcuts actions never copy. They ask for the app to be opened first.
- A process outside a packaged app resolves its default folder to a temporary one, so a test run never reaches the library.

### Meeting page

The approved meeting page is composed in `native/sources/native-app/meeting-detail-view.swift` from the shared design system. `TranscriberPathBar` carries the trail, the 80 point header holds the title, metadata, folder chip and `TranscriberAvatarStack` with `TranscriberPersonCard`, the inset `TranscriberCard` player holds `MeetingRecordingPlayerView`, and `TranscriberUnderlineTabs` swaps Notes and Transcript. The notes surface is the always-editable notes block editor with `TranscriberNotesToolbar` and `NotesToolbarModel`, `TranscriberBlockHandle`, `TranscriberSelectionBubble`, `TranscriberActionPanel` block and slash menus, a single TextKit 2 text view over the lossless `NotesBlockDocument`, and `NotesEditorMetrics` for its board geometry. The grip uses `TranscriberDragHandCursorModifier` for an open hand on hover and a closed hand during its own drag, while the plus keeps the arrow. The transcript uses `TranscriberTranscriptTurn` speaker gutter turns with the shared search highlight and `TranscriberMatchCount.findPosition`, the right rail is `TranscriberContextRail` from `ContextRailModel`, the live row is `TranscriberRecordingBar` and the processing banner is `TranscriberNotice` with `ProgressStatusRow`. Shared sizes live in `MeetingPageMetrics` and derived rules in `meeting-page-models.swift`. The old meetings column is gone.

## 4. RUNTIME SUBSYSTEMS

**App lifecycle and controller.** `native/sources/native-app/app-entry.swift` holds `TranscriberAppEntry`. `native/sources/native-app/app-delegate.swift` holds `AppDelegate`. `TranscriberController` lives in `native/sources/native-app/controller.swift`. `AppState` lives in `native/sources/native-app/app-state.swift`. `RuntimePaths.resolve()` finds bundled or development resources. `ShutdownDeadline.run(seconds:)` bounds termination.

**Dictation.** `native/sources/native-app/hotkey-monitor.swift` reads the hotkey. `native/sources/native-app/dictation-audio-session-manager.swift` owns the recording session and reports `DictationAudioSessionEvent` values. `native/sources/native-app/buffered-dictation-finalizer.swift` turns the capture into text and `native/sources/native-app/paste-controller.swift` inserts it. `native/sources/native-app/streaming-dictation-controller.swift` covers the streaming backend. `native/sources/native-app/live-dictation-text-target.swift` inserts text straight into a running app.

**Responsive dashboard sidebar.** `native/sources/native-app/dashboard-root-view.swift` holds `DashboardRootView`, `DashboardWindowLayout` and `DashboardContentLayout`. `DashboardSidebarPresentation` in `dashboard-sidebar-presentation.swift` owns the regular or compact mode, the remembered regular collapse choice and the compact overlay open state, following shadcn's `useSidebar` split of state from parts. `DashboardWindowLayout.usesCompactSidebar(width:)` compares the content width against `rem(760)`, the point where an inline 196 point sidebar would leave less than 560 points of detail. In regular mode `DashboardContentLayout` draws the inline 196 point column or the 68 point rail beside the detail. In compact mode it keeps the 68 point rail in place and draws `DashboardSidebarOverlay` in `native/sources/native-app/design-system/organisms/dashboard-sidebar-overlay.swift` above the detail: a 196 point raised panel at the leading edge with the floating shadow and a theme scrim, leaving the detail width unchanged. The reusable `TranscriberOverlayDismissLayer` in `native/sources/native-app/design-system/molecules/overlay-dismiss-layer.swift` closes the overlay on an outside click or tap and Escape. The overlay also closes on its close button, a chosen destination and the window growing past the breakpoint. The overlay opens with the keyboard on the selected row. The rail and the detail behind it are disabled and their key monitors suspended, so Tab stays in the panel, and focus returns to the rail toggle on close unless a destination was chosen. `AppState.sidebarKeyHolders` names the sidebars whose controls hold the keyboard, and `transcriberControlHoldsFocus` lets Space press a focused button of the page. `SidebarView` in `native/sources/native-app/design-system/organisms/sidebar-view.swift` draws the rows, the nested folder tree under Meetings, shortcuts and update badges in all three presentations. `SidebarOrder` in `sidebar-order.swift` keeps row tokens and `section:` tokens in `dashboard.sidebar.order.v1`, reads every section through `allSections` and numbers the shown destinations through `numberedDisplayOrder`. A section heading drags its whole block through the exported `com.skilled.transcriber.sidebar-section` type, while rows keep `com.skilled.transcriber.sidebar-tab` and folders and meetings keep `app.transcriber.local-filing`. The folder grip and section headings share `DragHandCursorOwner` through `TranscriberDragHandCursorModifier`. Their existing sessions request the closed hand at the drag boundaries and release it when the provider clears, while macOS owns the pointer during the system drag. Click-first rows keep the arrow. App carries Chat, Terminal and the model preparation card in the same saved order, and Settings stays at the foot. `RecentHistoryWindowController` owns the window's one `DashboardSidebarPresentation`, so the View menu's **Show Sidebar** or **Hide Sidebar** item and the window's own toggle buttons change the same state. `DashboardSidebarCommand` holds the Control-Command-S shortcut, the Show and Hide words, the animated toggle and the Command-K panel row, following shadcn's one `SIDEBAR_KEYBOARD_SHORTCUT` routed through `toggleSidebar`. The menu item owns the key, and the toggle tooltips and the panel row show it.

**Item actions and anchored context menus.** `native/sources/native-app/design-system/organisms/item-context-menu.swift` holds the secondary-click region and its one-monitor-per-window registry, the anchored placement rule, the one-menu coordinator and the presenter. Every surface with item actions attaches `.transcriberItemContextMenu` to its rows, cards and chips with only its own item sections, and `DashboardRootView` draws one presenter over the window below sheets. The presenter hands the request to the floating Menu panel host at the pointer, and the open item keeps a one point Mist outline. The shared `TranscriberActionPanel` in `native/sources/native-app/design-system/organisms/action-panel.swift` draws the section headers and serves both Command-K and the anchored menu.

**Custom menus and date fields.** `native/sources/native-app/design-system/organisms/menu-panel.swift` holds the Menu panel v2 model, placement, keyboard table, AppKit accessibility tree and floating host `TranscriberMenuPanelWindow`, plus `TranscriberPopUpButton`. Every dropdown, pop-up button, pull-down, scope chip, context menu, picker list, the status item panel and the date field and calendar (`date-field.swift`) are custom design-system controls driven through that host. `TranscriberMenuButton`, `TranscriberMenuTrigger` and `transcriberScopeChip()` are the triggers, `TranscriberFolderSections` is the one folder list builder and `TranscriberCustomPanelHost` puts the speaker picker, tag picker and template icon grid on the same floating surface. The only native dropdowns left are the menu bar menus in `app-delegate.swift`, the system text editing menu, the save and open panels, `NSAlert`, and the share and contact pickers. `NativeDropdownGuardTests` scans the app target and fails a new native dropdown outside that allowlist.

**Insights and charts.** `native/sources/native-app/insights-view.swift` holds the approved Insights page built on the shared design system: `TranscriberActionBar` for the page actions, `TranscriberStatStrip` for the period and lifetime totals, `TranscriberBarChart` for Daily activity, `TranscriberCalendarHeatmap` for Dictation streaks, `TranscriberListRow` meter rows for the app and meeting type breakdowns and `TranscriberNotice` for the first-dictation notice. `insights-layout.swift` holds `InsightsCard`, the pure order and row packing, the preference store and the undo session. `insights-card-editing.swift` holds the stable direct-child flow layout, the grips, Hide controls, drag state, Cards menu rows and the Command-Z monitor. The Cards trigger in the Overview row stays visible at every width, and the same rows join the Actions panel. Drag offset and pointer hover stay outside `InsightsCardsInputs`, while the layout, focus and drag target join it, so continuous pointer movement does not describe the cards again. `InsightsDragSession` records whether the grip or heading started the drag, and only that region keeps the closed hand until release or cancellation. `TranscriberChartMotion` and `TranscriberChartMetrics` in `native/sources/native-app/design-system/tokens/theme.swift` carry the bklit motion values and chart geometry and export to `tokens.json`. `TranscriberDateFormatting` in `date-formatting.swift` holds the shared month names, Monday-first column mapping and duration and day text. `insights-share-view.swift` renders the local 1200 by 630 aggregate Save image PNG with no share picker and replaces meeting template names with anonymous type ranks. `DictationStore.insightsSnapshot` counts one saved non-deleted dictation as one session excluding Quill and computer use across the overview, app breakdown and lifetime figures, derives meeting type usage from the applied template name with Unclassified fallback and reports the first-dictation destination and day.

**Design system contract.** The Swift theme in `native/sources/native-app/design-system/tokens/` is the source of every token. `design-system/tokens/tokens.json` is its export for design tools, and `DesignTokenExportTests` fails when the two differ. `design-system/components.json` names every shared `Transcriber` component in two tiers: a single configurable component, or a behaviour model with a data-driven Root and named slots. `DesignSystemManifestTests` enforces its types, enum axes and doc anchors against the code and the docs, and fails on a shared view it does not name. Every changeable glyph is a Phosphor SwiftUI vector generated in `native/sources/native-app/design-system/atoms/phosphor-icon.swift` by `design-system/scripts/generate_icons.py` over the pinned `design-system/assets/icons/phosphor` subset. `TranscriberIcon` and `TranscriberStoredIcon` in `native/sources/native-app/design-system/atoms/icon.swift` draw literal and stored names with the glyph tokens and the read-time SF translation table in `native/sources/native-app/glyph-translation.swift`, and `UIPolishConventionTests` bans a new system-symbol call outside the allowlist. `TranscriberFocusModality` and `TranscriberFocusModalityLogic` in `native/sources/native-app/design-system/tokens/focus-modality.swift` track pointer and keyboard focus input so shared button styles, tabs, switches, sliders and custom controls draw their focus ring only after keyboard navigation, start in pointer modality, ignore typing in text fields and text editors, arm keyboard focus when Tab leaves either editor and clear the ring on a mouse click. The canonical app style reference is `design-system/DESIGN.md`, reachable from `DESIGN.md` at the app root and linked from `app/README.md`. One shared search highlight lives in `native/sources/native-app/design-system/molecules/search-highlight.swift` as `TranscriberSearchHighlight` over the single `searchHighlight` theme role, and `TranscriberMatchCount` in `native/sources/native-app/design-system/molecules/search-bar.swift` owns the one match count wording. Every component in `design-system/components.json` has one folder under `design-system/components/<name>/` with its README, relative symlinks to its real Swift source in a design-system tier folder and its dedicated gallery PNG, checked by `DesignSystemCatalogTests`.

**Meetings.** `native/sources/native-app/meeting-session.swift` holds `MeetingSession` and `MeetingChunkCollector`. `native/sources/native-app/meeting-capture-lifecycle.swift` orders start and stop against the audio device. `MeetingSummaryClient` lives in `native/sources/native-app/meeting-summary-client.swift`. `native/sources/native-app/meeting-exporter.swift` and `native/sources/native-app/meeting-markdown-auto-exporter.swift` write files. `MeetingHookRunner` lives in `native/sources/native-app/meeting-hook-runner.swift`. `native/sources/native-app/microphone-bleed-filter.swift` holds the pure bleed filter, `sentence-timeline.swift` the shared sentence splitter, and `meeting-transcript-repair.swift` the guarded repair service behind `transcriber-cli meetings repair-transcript` and the meeting page Repair transcript item. The Meetings page is one merged browser across All meetings, Unfiled and the folder tree, with no Date or Folder switch. Its views live in `native/sources/native-app/design-system/organisms/meetings-folder-browser.swift` (`FolderTile`, `FolderSummaryDetail`, `FolderBrowserListRowView`, `FolderBrowserColumnRow` and `TranscriberBrowserColumns`), over the pure `FolderSummaryLogic`, `FolderBrowserLogic` and `MeetingsFolderBrowserMemory` in `meetings-list-layout.swift` and the shared `TranscriberTileGrid`, `TranscriberSlider` and `TranscriberSortChip`. The one header row is `TranscriberPathBar`, defined in `native/sources/native-app/design-system/organisms/path-bar.swift` and used from `native/sources/native-app/meetings-view.swift`. `FolderBrowserLogic.defaultView(width:zoom:)` picks Columns or List from the content width, and `MeetingsFolderBrowserMemory` keeps a picked view, the sort and the icon size per place and migrated the stored views once. The people parts (`TranscriberAvatarStack`, `TranscriberPersonTrigger`, `TranscriberPersonCard`) live in `native/sources/native-app/design-system/organisms/person-card.swift`: `browserParticipants` in `native/sources/transcriber-core/speaker-identity-store.swift` reads each meeting's people through the People page's identity union, the card rides the Menu panel host, and Open in People and Rename speaker route through `AppState.peopleDestination` to the People page's own rename. The sidebar keeps one Meetings row and lists the nested, collapsible folder tree under it, with folder clicks through `openFolderBrowser`, the selected folder highlight, folder reorder and meeting drops. `MeetingEndSignalReader` in `meeting-end-signals.swift`, `MeetingCallEndPolicy` in `meeting-call-end-policy.swift`, `MeetingCallBoundaryPolicy` in `meeting-call-boundary-policy.swift`, `MeetingSilenceScanner` and `MeetingSilenceAutoStopTracker` in `meeting-silence-scanner.swift`, `MeetingSplitService` in `meeting-split-service.swift` and `MeetingSignalProbe` in `meeting-signal-probe.swift` cover per-source call ends, boundaries, the silence net, diagnostics and stored-recording repair.

**Transcription.** `native/sources/native-app/transcription-runtime.swift` holds the `TranscriptionCoordinator` actor. It builds buffered dictation sessions, finalizes dictation transcripts and transcribes meeting chunks. `native/sources/gemma-audio-evaluation` holds the native audio encoder that the app target links.

**Storage.** `native/sources/transcriber-core/dictation-store.swift` holds `DictationStore`, which creates the SQLite schema and reads and writes dictations, meetings and folders. `native/sources/transcriber-core/storage-models.swift` holds the records. `native/sources/transcriber-core/paths.swift` builds the support folder and database URLs. `database-schema.md` is the written schema guide.

**Meeting chat and retrieval.** `native/sources/transcriber-core/meeting-chat-store.swift` holds `MeetingChatStore`, `native/sources/transcriber-core/meeting-chat-retrieval.swift` holds the passage search and `native/sources/transcriber-core/meeting-chat-sql.swift` holds the chat tables and triggers. `native/sources/native-app/meeting-chat-coordinator.swift` drives a chat turn in the app. The floating panel and the separate non-modal chat window draw the shared `ChatHeaderBar`, `ChatMessageView` and `ChatComposerBar` from `native/sources/native-app/chat-popover-chrome.swift`, with their numbers and `TranscriberChatLayout` tokens in `chat-popover-metrics.swift`. The chat window layout docks the 300 point settings inspector only when 268 points of history, 420 points of reading and the inspector fit together at 988 points and wider, and overlays it over the reading area behind `chatScrim` below that width while history hides temporarily. `ChatWindowController` in `chat-window-controller.swift` opens the one chat window from the sidebar Chat item and Command-J, with the history sidebar in the same frame, a root window drag strip behind its content so it drags from any non-interactive point, and the retired Chat page no longer has a destination. Each chat keeps its own `MeetingChatSettings` in its session row. `ChatRequestOverlay` in `chat-model-catalog.swift` builds every chat request from those settings over the `chat_default` config value over the meeting summary settings, so a chat never moves a summary, and `defaultForNewChats` defines the exact values Use for new chats persists. `ChatModelPickerSections` in `chat-model-picker.swift` builds the model picker on the shared Menu panel with the shared `TranscriberModelPickerHeader` pinned current model header from `native/sources/native-app/design-system/molecules/model-picker-header.swift`, and `ChatSettingsInspector` in `chat-settings-inspector.swift` supplies the form and actions to the shared non-modal `TranscriberSidePanel`. A missing field inherits its default. Empty instructions and the creativity value `provider` explicitly override inherited values. `ChatSkillsMenu` in `chat-skills-menu.swift` groups the skills by source, ranks slash matches, keeps the `chat_hidden_skill_ids` and `chat_skill_order` config values and feeds the sparkle's Menu panel and the `/` TranscriberActionPanel, and `ChatSkillsManagerView` in `chat-skills-manager-view.swift` is the Manage skills sheet. `AgentTerminalScreen` and `AgentTerminalContentNotice` in `agent-terminal-screen.swift` and `agent-terminal-start-policy.swift` draw the Terminal and private-mode faces. The skill's `sk-cli--skilled-transcriber/references/app/meeting-chat-architecture.md` is the written reference.

**Global search.** `native/sources/transcriber-core/global-search-index.swift` defines `GlobalSearchQuery` and `GlobalSearchKind`. `native/sources/transcriber-core/global-search-service.swift` merges the hits. `native/sources/native-app/global-search-worker.swift` and `native/sources/native-app/global-search-panel.swift` run and show the search. The panel reads All history until the first search completes, groups Search filters child pages for Search in, Date range and Filter by app, bounds the action panel at short heights and uses the shared search highlight and `TranscriberMatchCount` in titles, excerpts and results. `Meeting templates` and the sheets for Granola import, speaker assignment, older meeting review, cleanup presets, new contact and device pairing share the same design-system rows, fields and footers.

**Model downloads and model state.** `native/sources/transcriber-core/model-download-coordinator.swift` reports `ModelDownloadPhase` and installs downloaded files. `native/sources/transcriber-core/managed-asr-model-downloads.swift` and `native/sources/transcriber-core/hugging-face-model-manifest-resolver.swift` plan an ASR download. `native/sources/native-app/models-view.swift` renders the state.

**Settings.** `native/sources/native-app/setting.swift` defines `TranscriberSetting` with its `Choice` and `Snapshot` types. `native/sources/native-app/settings-definitions.swift` declares the catalog that the settings screen and the voice tools share. `native/sources/native-app/design-system/organisms/setting-control.swift` renders one setting with the label reason and inline recovery action slots and the shared pop-up language contract and `native/sources/native-app/settings-view.swift` holds the panes. `SettingsPageView` in `settings-page.swift` hosts the panes, Models, Shortcuts and About as one regular page of the main window with its own in-page section navigation through `TranscriberToolbarTabs` from `native/sources/native-app/design-system/molecules/toolbar-tabs.swift`. `AppState.settingsSectionHistory` backs the selected section and its back and forward stacks, and every caller opens the page through `TranscriberController.openSettings(_:anchor:source:)`, which selects the section and its anchor in the main window. `page-history-routing.swift` holds the pure `PageHistoryEvent`, `PageHistoryPage` and `PageHistoryRouter` used by one app-level monitor in the controller for mouse buttons 3 and 4 and the trackpad swipe gesture. Settings and shortcut search draw matches through the shared search highlight `TranscriberSearchHighlight`. The Shortcuts filtered count uses `TranscriberMatchCount` through the shared search bar, while the settings header total, source group headings and the action bar of Shortcuts count result records. `settings-section-list.swift` groups results by source tab with its path and count and resolves the top hit from the same `TranscriberSetting` definition. `shortcuts-table-layout.swift` owns each row availability, recovery and conflict state. `models-list-layout.swift` derives every shared model use, the removal guard and the download, update and language presentation. `about-view.swift` and `about-acknowledgements.swift` draw the version block that opens the existing updater and the notices sheet with its pinned Done, current section name and jump menu. `TranscriberUpdateBadge` in `native/sources/native-app/design-system/atoms/update-badge.swift` is the compact sidebar update capsule, and `TranscriberModelUseList` in `native/sources/native-app/design-system/molecules/model-use-list.swift` lists every feature sharing one model download.

**Computer use.** `native/sources/native-app/computer-use-executor.swift` defines `ComputerUseExecutionResult` with its `Status` cases. `native/sources/native-app/computer-use-planner-runtime.swift`, `native/sources/native-app/computer-use-tool-registry.swift` and `native/sources/native-app/computer-use-settings.swift` carry the planner, the tool list and the settings surface.

**Quill and Cotypist.** `native/sources/native-app/quill-assistant.swift` defines `QuillAssistantAction` and `QuillAssistantError`. `native/sources/native-app/quil-transformation.swift` applies the instruction to the selected text. `native/sources/native-app/cotypist-service.swift` defines `CotypistService`, which answers the input method over a Unix socket. `native/sources/cotypist-input-method/` holds the helper that shows the suggestion.

**iCloud sync.** `native/sources/native-app/icloud-sync-engine.swift` names no container, so sync cannot start and nothing leaves this Mac. The engine code in `native/sources/native-app/ck-sync-engine.swift` and the button in `native/sources/native-app/dashboard-icloud-sync-button.swift` stay in the tree.

**Audio bridges and LocalVQE.** `native/sources/audio-graph-exception-bridge` wraps `AVAudioEngine` input calls and reports an `NSError` instead of an exception. `native/sources/local-vqe-bridge/LocalVQEBridge.c` loads the LocalVQE library with `dlopen` and `dlsym`. `native/sources/native-app/local-vqe-processor.swift` calls it.

---

## 5. HOOK AND PLUGIN INTEGRATION

**The meeting hook.** After a meeting is saved, `persistCompletedMeetingResultAndDispatchHook(_:existingMeetingID:preparedRecordingSave:)` calls `dispatchCompletedMeetingHook(meetingID:completedAt:details:config:)`. `MeetingHookRunner` in `native/sources/native-app/meeting-hook-runner.swift` implements `MeetingHookDispatching`. It returns at once unless `config.meetingHookEnabled` is set and `config.meetingHookPath` names an absolute path to an executable file. It encodes a `MeetingHookEvent` with `event` set to `meeting.completed` and writes the JSON to the hook on stdin. The wait is `max(config.meetingHookTimeoutSeconds, 1)` seconds.

The hook runs on a detached utility task, so the save does not wait for it. On a timeout the runner sends `SIGTERM` to the hook process group and then `SIGKILL`. It writes a line that starts with `timed out:` to the hook log in the support folder. A nonzero exit or a signal writes a `failed:` line in the same log. A missing or non-executable path writes `launch failed:`. A payload that cannot be encoded writes `encoding failed:`.

**The command line tool.** The `TranscriberCLI` target builds the `transcriber-cli` executable from `native/sources/transcriber-cli`. `native/sources/transcriber-cli/cli.swift` holds `CLIContext`, which resolves the database from `--db-path`, `--support-dir` or the support folder. Commands print a `SuccessEnvelope` through `emitSuccess` or a `FailureEnvelope` through `emitFailure`. `CLIError` maps `invalidInput`, `notFound`, `databaseUnavailable` and `databaseError` to exit codes 4, 3, 5 and 6. `MeetingsRepairTranscriptCommand` adds `meetings repair-transcript` with dry-run, filter and recording modes, threshold, force, backup and compare-and-swap guards. A missing database throws `databaseUnavailable` with a `fix` string. `withMigration` attaches a migration warning as that fix when a store read fails afterwards. `meetings signals` reads the call-end diagnostic probe and prints no meeting content, and `meetings split` runs `MeetingSplitService` with a dry run by default and `--apply` to write. The `ui` commands of `ui-command.swift` are the one group that talks to the running app: they post a distributed notice that `UIInspectionServer` in `native/sources/native-app/ui-inspection-server.swift` answers, when UI inspection was switched on at launch, by drawing, reading or driving its own windows and writing a reply file in a private temporary folder.

**App Intents.** The intents live in `native/sources/native-app-shell/app-intents/`. `TranscriberAppShortcuts` in `native/sources/native-app-shell/app-intents/app-shortcuts.swift` declares the phrases for `StartDictationIntent`, `StopDictationIntent`, `StartMeetingIntent`, `StopMeetingIntent`, `GetLastDictationIntent` and `GetLastMeetingIntent`. The start and stop intents set `openAppWhenRun`, then call `TranscriberShortcutsRuntime.waitForController(timeout:)`. That function polls `TranscriberController.current` until its timeout passes. It then throws `TranscriberShortcutsError.notRunning`. The read intents skip the controller and open a `DictationStore` through `TranscriberShortcutsStore.open()` in `native/sources/native-app-shell/app-intents/shortcuts-store.swift`, so they answer while the app is closed.

---

## 6. ENFORCEMENT AND VERIFICATION

**Test targets.** `native/Package.swift` declares `TranscriberTests` at `native/tests/transcriber-tests` and `GemmaAudioEvaluationTests` at `native/tests/gemma-audio-evaluation-tests`. It also builds `AudioGraphTestSupport` from `native/tests/audio-graph-test-support` and `HeadlessPresentationTestSupport` from `native/tests/headless-presentation-test-support` as plain targets. The second keeps every window a test orders in off the real screen.

**The build gate.** Run `bash scripts/app.sh build` from the repository that holds the app folder, using the build wrapper `scripts/app.sh`, one level above the app folder. Its `cmd_build` function copies the tree to a build folder without `maintenance/` and builds the LocalVQE runtime when it is missing. It then runs `scripts/build_native_app.sh release` with `TRANSCRIBER_USE_XCODE_BUILD=1`, `TRANSCRIBER_SKIP_SIGN=1`, `TRANSCRIBER_REQUIRE_LOCALVQE=1` and an empty `TRANSCRIBER_SPARKLE_FEED_URL`. The app is therefore compiled by xcodebuild from the project that `xcodegen` makes out of `xcode/project.yml`, and `transcriber-cli` is still built by SwiftPM. A settings file leaves out the app shell READMEs and the MLX `.metal` files. After the build it unregisters Xcode's intermediate app from Launch Services. At the end `verify_app` checks the deep code signature, the bundle identifier, an empty `SUFeedURL`, a complete LocalVQE runtime, every setting name from the settings list in the binary, every marker of the marker map in the staged app bundle and the Shortcuts metadata with its six actions. It then prints one line that starts with `ok`.

**The suite list.** `GATE_TEST_FILTERS` in `scripts/gate-config.sh` names the suites that the gate runs. The function `run_tests` joins the names with `|` and passes them as `--filter` to `swift test` with an explicit `--package-path` and `--scratch-path`. No command of `scripts/app.sh` calls that function now. The gate command to run by hand stands in section 3 of [maintenance/README.md](maintenance/README.md).

The list stands in `scripts/gate-config.sh` alone and is not repeated here. A change that adds a suite adds its name there.

**The checkers.** `scripts/checks/` holds `convention_check.py`, `check_catalog_anchors.py`, `check_playbook_scenarios.py`, `check_readme_images.py` and `check_notice_lines.py`, plus the shell checker `check_notes_page.sh`. Every Python checker runs with `python3 -I` from the repository root. `convention_check.py` ends with `violations=<n>`. `scripts/checks/README.md` describes the rest.

---

## 7. DECISION RECORDS

The numbers in this table are local to it. No other file carries them.

| ADR | Subject | Status |
|---|---|---|
| ADR-001 | The app folder is the source and is edited directly. `scripts/app.sh` builds from it with `status`, `build` and `install`; the upstream project is an ideas reference only. | Accepted |
| ADR-002 | A conversion changes comments, header lines and file names only. The token check is the gate. | Accepted |
| ADR-003 | Every source file opens with the three-line `MODULE` header. License and provenance lines stay directly below it, byte-identical. | Accepted |
| ADR-004 | Every Swift file takes a kebab-case name. `main.swift` and `Package.swift` keep their names. Type names do not change. | Accepted |
| ADR-005 | A file past 500 lines is not split. A split moves `private` and `fileprivate` members, which changes an interface. | Accepted |
| ADR-006 | No formatter runs and no line length rule applies. | Accepted |
| ADR-007 | A long file takes numbered `// MARK: - N. LABEL` dividers around the order it already has. No declaration moves. | Accepted |
| ADR-008 | A comment states why, sits on the line before the code, carries no issue number or PR number and describes current behavior. | Accepted |
| ADR-009 | The build signs with `scripts/LocalOnly.entitlements` and an empty `SUFeedURL`. The staged app carries no iCloud or APNs entitlement and no update feed. | Accepted |
| ADR-010 | The build runs with `TRANSCRIBER_USE_XCODE_BUILD=0`. The Xcode project is not on the build path, so the build ships without Shortcuts metadata. | Superseded by ADR-012 |
| ADR-011 | A test run passes the `GATE_TEST_FILTERS` list to `swift test` as its `--filter` value. | Accepted |
| ADR-012 | The build runs with `TRANSCRIBER_USE_XCODE_BUILD=1`, so the app bundle holds Shortcuts metadata, and the build fails without it. The app shell READMEs and the MLX `.metal` files are left out of the Xcode build. | Accepted |

---

## 8. LIBRARY PAGES AND SHARED SEARCH HIGHLIGHT

The People, Dictations, Dictionary and Templates pages follow the approved library boards and consume the one shared design-system search highlight. `PeopleTable` and `PeopleListLogic` own the unnamed voice row with its meeting title line, the single Rename verb, editing context and compact unnamed split. `ActivityListLogic` and `ActivityPanelLogic` own the labelled period filter, occurrence counts in a fixed trailing column, time and source panel header and paste destination naming. `DictionaryListLogic`, `DictionaryTable` and `DictionaryBrowser` own the Match explanation and alignment, reserved check gutter, count-labelled bulk actions and the tags count panel. `MeetingTemplatesPageLogic` owns the validation line mapping and Remove line repair, reading sample notes result, the columns of the one-page document, narrow header and starter copy. `TranscriberLineNumberedEditor` and `TranscriberSampleNotesPreview` are shared design-system components with component folders, manifests, galleries and tests.

**Floating surfaces.** The call notices, the Meeting now overlay, the notch instruction and preview, the recording indicator style picker and the Quill answer panel share one component per surface under the design system. `TranscriberCallNotice` with `TranscriberCallNoticeLogic` in `native/sources/native-app/design-system/organisms/call-notice.swift` hosts the countdown, Undo and advisory cards inside `MeetingNotificationController`, which keeps the panel host, frame clamping, hover pause, auto-dismiss and focus return. `MeetingNowOverlay` with `MeetingNowLogic` and `MeetingNowMetrics` in `native/sources/native-app/design-system/organisms/meeting-now-overlay.swift` composes the named `MeetingCaptureModeSwitch` in `native/sources/native-app/design-system/molecules/capture-mode-switch.swift`. `NotchLiveInstructionView` and `NotchInstructionLogic` in `native/sources/native-app/design-system/organisms/notch-instruction.swift` draw the live instruction panel and its review and preview rules. `RecordingIndicatorStylePicker` with its row model, row and previews in `native/sources/native-app/design-system/organisms/recording-indicator-picker.swift` draws the three style rows. `QuillAssistantView` with `QuillAssistantContent`, `QuillAssistantFooter` and `QuillAssistantLayout` in `native/sources/native-app/design-system/organisms/quill-answer-panel.swift` draws the answer surface. `FloatingSurfacesTests` in `app/native/tests/transcriber-tests/floating-surfaces-tests.swift` covers the copy, sizing, focus and no-highlight rules. The component manifest, README and HTML catalogue carry the six entries and component folders.

---

## 9. SIDEBAR, EMPTY STATES AND COMPACT RAIL

The sidebar update capsule is `TranscriberUpdateBadge` in `native/sources/native-app/design-system/atoms/update-badge.swift`, sized from `SidebarUpdateRowLogic` in `sidebar-order.swift` so the Settings row keeps its whole label and the badge drops to its indicator first. `TranscriberKeyCap` adds the raised prompt size for the Dictations gesture and `TranscriberNotice` adds the raised blocker card for blocked pages. `TranscriberCreationActions` in `native/sources/native-app/design-system/molecules/creation-actions.swift` owns the Start meeting Command-N and Import audio pair consumed by the empty Meetings and People pages. `TranscriberActionPanelState.overlay(root:panel:)` in `native/sources/native-app/design-system/organisms/action-panel.swift` builds the shared Command-K overlay from each page's root sections, and `toggle()` flips the panel for the action bar and shortcut. `DictationsEmptyStateLogic`, `PeopleEmptyStateLogic`, `MeetingsEmptyLibraryLogic` and `MeetingsCompactRailLogic` hold the pure state behind the screens. The empty People route checks applied speaker names against the transcript labels so it opens only a meeting whose speakers still need names, the compact rail thresholds scale by the live zoom factor like `DashboardWindowLayout.usesCompactSidebar`, and `DesignReviewExperimentalTests` covers them. Renders live under `app/assets/screenshots/`.

---

## 10. RELATED

- [README.md](README.md): the app overview and feature list.
- [database-schema.md](database-schema.md): the SQLite schema and the serialization rules.
- `sk-cli--skilled-transcriber/references/app/meeting-chat-architecture.md` (in the skill): providers, tool contracts, memory budgets and source validation for meeting chat.
- [native/README.md](native/README.md): package targets, entrypoints and boundaries.
- [native/sources/native-app/README.md](native/sources/native-app/README.md): the app target and its key files.
- [native/sources/transcriber-core/README.md](native/sources/transcriber-core/README.md): the stores, the retrieval path and the model support.
- [native/sources/transcriber-cli/README.md](native/sources/transcriber-cli/README.md): the commands of `transcriber-cli`.
- [scripts/README.md](./scripts/README.md): the app's build, packaging and release scripts.
- [maintenance/README.md](maintenance/README.md): the maintenance files, the build command and the test gate command.
- [code-conventions.md](../sk-cli--skilled-transcriber/references/code-conventions.md): the written code conventions behind the decision records.
- [../scripts/checks/README.md](../scripts/checks/README.md): the source and documentation checkers.
- [native/sources/native-app-shell/README.md](native/sources/native-app-shell/README.md): the executable entry and the intents.
- [native/sources/native-app-shell/app-intents/README.md](native/sources/native-app-shell/app-intents/README.md): each App Intent and its job.
- [native/tests/transcriber-tests/README.md](native/tests/transcriber-tests/README.md): the app test suites by area.
- [native/sources/cotypist-input-method/README.md](native/sources/cotypist-input-method/README.md): the input method helper and its socket.
- [native/sources/audio-graph-exception-bridge/README.md](native/sources/audio-graph-exception-bridge/README.md): the Objective-C boundary around the audio engine calls.
- [native/sources/local-vqe-bridge/README.md](native/sources/local-vqe-bridge/README.md): the C boundary to the LocalVQE library.
- [native/tests/audio-graph-test-support/README.md](native/tests/audio-graph-test-support/README.md): the fault-injecting audio engine for tests.
- [native/tests/headless-presentation-test-support/README.md](native/tests/headless-presentation-test-support/README.md): the guard that keeps test windows off the real screen.
- [native/tests/gemma-audio-evaluation-tests/README.md](native/tests/gemma-audio-evaluation-tests/README.md): the tests of the audio evaluation target.
- [scripts/fixtures/README.md](scripts/fixtures/README.md): the termination probe program.
- [scripts/indic_mel_parity/README.md](scripts/indic_mel_parity/README.md): the mel spectrogram comparison scripts.
