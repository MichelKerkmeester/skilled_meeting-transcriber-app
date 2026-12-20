---
title: "Architecture: Muesli app"
description: "How the Muesli macOS app works as one system: two Swift packages, the dependency direction between their targets, the dictation and meeting flows, the runtime subsystems and the build and test gate."
trigger_phrases:
  - "muesli architecture"
  - "swift package topology"
  - "dictation and meeting flow"
  - "build and test gate"
importance_tier: "important"
version: 1.0.0.0
---

# Architecture: Muesli app

> How the Muesli code works as one system, from the package targets to the flows that write a dictation row or a saved meeting.

---

## 1. OVERVIEW

Muesli is a native macOS app for dictation and meeting transcription. Its code lives in two Swift packages at the root of the app folder: `muesli-native` and `ai-elements-swift`. The process starts in `muesli-native/sources/muesli-native-app-shell/main.swift`, where the `MuesliMain` enum calls `MuesliAppEntry.run()`. That call in `muesli-native/sources/muesli-native-app/app-entry.swift` creates `NSApplication`, installs `AppDelegate` and enters `NSApplicationMain`. `AppDelegate.applicationDidFinishLaunching` resolves `RuntimePaths`, registers the bundled fonts, builds a `MuesliController` and calls `start()` on it.

`muesli-native/Package.swift` declares four products. The library `MuesliCore` builds the `MuesliCore` target. The library `MuesliNativeAppCore` builds the `MuesliNativeApp` target, which holds the app itself. The executable `MuesliNativeApp` builds the thin shell target `MuesliNativeAppShell`. The executable `muesli-cli` builds the `MuesliCLI` target. `ai-elements-swift/Package.swift` declares one product, the library `AIElementsSwift`, which holds the chat views the app reuses. `MuesliController` owns the services. `AppState` holds the observable state that the windows read.

### Architecture diagram

```text
hotkey      menu bar      Shortcuts and Siri
                      │
                      ▼
┌────────────────────────────────────────────┐
│ MuesliNativeAppShell                       │
│ main.swift, app-intents/                   │
└────────────────────────────────────────────┘
                      ▼
┌────────────────────────────────────────────┐
│ MuesliNativeApp                            │
│ MuesliController, views, speech engines    │
└────────────────────────────────────────────┘
                      ▼
┌────────────────────────────────────────────┐
│ MuesliCore                                 │
│ DictationStore, meeting chat, search       │
└────────────────────────────────────────────┘
                      ▼
┌────────────────────────────────────────────┐
│ muesli.db and the support folder           │
└────────────────────────────────────────────┘
```

---

## 2. PACKAGE TOPOLOGY

```text
app root
├── muesli-native/                          # package MuesliNative
│   ├── sources/
│   │   ├── muesli-core/                    # stores and records
│   │   ├── muesli-native-app/              # controller, views
│   │   ├── muesli-native-app-shell/        # entry, intents
│   │   ├── muesli-cli/                     # MuesliCLI
│   │   ├── muesli-llm/                     # LLM wrapper
│   │   ├── gemma-audio-evaluation/         # audio encoder
│   │   ├── audio-graph-exception-bridge/   # audio guard
│   │   └── local-vqe-bridge/               # C loader
│   ├── tests/                              # two test targets
│   └── local-vqe/                          # model folder
├── ai-elements-swift/                      # chat components
├── cotypist-input-method/                  # input method
├── muesli-xcode/                           # xcodegen spec
├── design-system/                          # visual reference
├── scripts/                                # build and release
├── docs/                                   # documentation
├── assets/                                 # images and icons
├── database-schema.md                      # schema guide
└── README.md
```

### Onboarding flow

First run opens `OnboardingWindowController` at 800 by 560. `OnboardingView` composes the `MuesliSetupSteps` rail, the six views and the setup `MuesliActionBar`, while `OnboardingFlow` orders the seven steps for the chosen use case and shares the Permissions and Meetings view. `OnboardingSetupState` holds the pure view state for the cards, download formatting, shortcut preview, permission rows, practice phases and finish quick reference. `OnboardingProgress` persists schema five progress and maps old saved steps, and `MuesliController.completeOnboarding` writes the name, model, hotkey, use case and meeting start choice before opening the completion tab.

Allowed dependency direction. Every edge below is a `dependencies:` entry of one of the two manifests:

```text
MuesliNativeAppShell       ──▶ MuesliNativeApp
MuesliNativeApp            ──▶ MuesliCore
MuesliNativeApp            ──▶ MuesliLLM
MuesliNativeApp            ──▶ GemmaAudioEvaluation
MuesliNativeApp            ──▶ AudioGraphExceptionBridge
MuesliNativeApp            ──▶ LocalVQEBridge
MuesliNativeApp            ──▶ AIElementsSwift
MuesliCLI                  ──▶ MuesliCore
MuesliCLI                  ──▶ MuesliNativeApp
MuesliTests                ──▶ MuesliNativeApp
MuesliTests                ──▶ MuesliCore
MuesliTests                ──▶ MuesliCLI
MuesliTests                ──▶ MuesliLLM
MuesliTests                ──▶ GemmaAudioEvaluation
MuesliTests                ──▶ AudioGraphExceptionBridge
MuesliTests                ──▶ AudioGraphTestSupport
MuesliTests                ──▶ HeadlessPresentationTestSupport
MuesliTests                ──▶ LocalVQEBridge
GemmaAudioEvaluationTests  ──▶ GemmaAudioEvaluation
AIElementsSwiftTests       ──▶ AIElementsSwift
```

The direction is one way. `muesli-native/sources/muesli-native-app-shell` depends on `muesli-native/sources/muesli-native-app`. `muesli-native/sources/muesli-native-app` depends on `muesli-native/sources/muesli-core`. `MuesliCore` names no target of its own package, so the store layer cannot reach a view or a controller. `MuesliCLI` sits beside the shell and also depends on the app target. The app target reaches `AIElementsSwift` as a product of the package at `ai-elements-swift`. That package names no package dependency. Its test target depends on its own library. Nothing there imports the app.

The app target also names products of remote packages, among them `MLX`, `MLXNN`, `MLXLLM`, `FluidAudio`, `WhisperKit`, `Sparkle`, `Tokenizers` and `Atomics`. The core target names one remote product, `ZIPFoundation`.

---

## 3. CANONICAL FLOWS

**Dictation, from the hotkey or the App Intent to the pasted text.**

1. `HotkeyMonitor` in `muesli-native/sources/muesli-native-app/hotkey-monitor.swift` turns a key press into a call of its `onStart` or `onStop` closure.
2. `MuesliController` in `muesli-native/sources/muesli-native-app/muesli-controller.swift` assigns those closures to `handleStart()` and `handleStop()`.
3. `handleStart()` calls `beginRecording(mode:duckingEnabled:mediaPauseEnabled:captureInterval:)` on `DictationAudioSessionManager` in `muesli-native/sources/muesli-native-app/dictation-audio-session-manager.swift` and keeps the returned session id.
4. `handleStop()` calls `stop()` on the same manager. The session then reports the `stopped` case of `DictationAudioSessionEvent` with the recorded WAV file to `handleDictationAudioSessionEvent(_:)`, which calls `finishStandardDictationStop(wavURL:startedAt:hostedSession:)`.
5. `finishStandardDictationStop(wavURL:startedAt:hostedSession:)` runs `BufferedDictationFinalizer.transcribe(session:recordedSampleCount:drainTimeout:onDecision:reuse:nonStreaming:)` from `muesli-native/sources/muesli-native-app/buffered-dictation-finalizer.swift` and gets a `SpeechTranscriptionResult`.
6. The same method finishes in `completeDictationPaste(text:duration:appContext:startedAt:formattingRules:backend:bodhanMeasurement:transcriptionModel:latencyTrace:recoveredAfterFailure:)`, which calls `paste(text:appendDictationSentenceSpace:prepareTextForTarget:onTextPrepared:pasteboard:)` on `PasteController` in `muesli-native/sources/muesli-native-app/paste-controller.swift`. That function writes the clipboard, sends the paste shortcut and the text lands at the cursor.

The App Intent enters at the same controller. `StartDictationIntent` in `muesli-native/sources/muesli-native-app-shell/app-intents/start-dictation-intent.swift` calls `MuesliShortcutsRuntime.waitForController(timeout:)`, then `startDictationForShortcuts()`. That method runs the admission guards and calls `handleToggleStart()`. `StopDictationIntent` reaches `stopDictationForShortcuts()`, which calls `handleToggleStop()`.

A streaming backend takes the second path. `StreamingDictationController` in `muesli-native/sources/muesli-native-app/streaming-dictation-controller.swift` starts with `start()`. Its partial text is typed at the cursor with `typeText(_:)` on `PasteController`. On stop, `handleStop()` calls `stop` on the streaming controller with a completion closure and `finishNemotronStreamingStop(finalText:startedAt:sessionID:)` closes the flow through `completeDictationPaste(...)`.

**A recorded meeting, from the start of the recording to the saved notes.**

1. `startMeetingRecording(...)` on `MuesliController` checks the backend and writes the live row with `createLiveMeeting(...)` on `DictationStore` in `muesli-native/sources/muesli-core/dictation-store.swift`.
2. `installMeetingCapture(id:title:calendarEventID:backend:templateSnapshot:)` builds the microphone recorder and a `MeetingSession` from `muesli-native/sources/muesli-native-app/meeting-session.swift`.
3. `MeetingSession.start()` begins capture. Rotated chunks go to `transcribeMeetingChunk(at:backend:...)` on `TranscriptionCoordinator` in `muesli-native/sources/muesli-native-app/transcription-runtime.swift`. `MeetingChunkCollector` keeps the in-flight tasks. Microphone audio first passes `MeetingNeuralAec`, which aligns host-time anchored reference frames and applies the delay estimate to the active processor. After transcription, `TranscriptReconciler` calls `MicrophoneBleedFilter` to drop microphone sentences that repeat the system route in a padded window, then `TranscriptFormatter` consolidates turns and caps each line at 600 characters and 90 seconds.
4. `stopMeetingRecording(forSystemSuspension:preservingCalendarSwitch:)` calls `MeetingSession.stop(template:onRecordingReady:)`. That method drains the collectors and calls `summarize(transcript:meetingTitle:config:template:...)` on `MeetingSummaryClient` in `muesli-native/sources/muesli-native-app/meeting-summary-client.swift`.
5. The notes come back in `formattedNotes` on `MeetingSessionResult`. `persistCompletedMeetingResultAndDispatchHook(_:existingMeetingID:preparedRecordingSave:)` saves them through `persistCompletedMeetingResult(...)`. That method calls `completeLiveMeeting(...)` on `DictationStore` for a live row and `insertMeeting(...)` for a new record.

**Stop and discard.** `discardMeetingWithConfirmation()` stops a live recording with `MeetingSession.discard()`, which never starts the pipeline above. A plain stop registers a `MeetingStopInFlight` whose `MeetingStopPhase` (`meeting-discard.swift`) stays discardable until the persist gate. `discardProcessingMeetingWithConfirmation(id:)` marks it discarded and cancels the stop task. `MeetingSession.stop` asks `shouldAbandonStop` before the retained audio is saved, before diarization, before the title and before the summary, and `passMeetingStopPersistGate` throws in the same main-actor turn as the save, so a discarded stop saves nothing, runs no hook and writes no export.
6. `persistCompletedMeetingResultAndDispatchHook(...)` then calls `dispatchCompletedMeetingHook(meetingID:completedAt:details:config:)` on the hook dispatcher. When `config.autoExportMarkdownEnabled` is set, it calls `exportIfConfigured(meeting:config:)` on `MeetingMarkdownAutoExporter` in `muesli-native/sources/muesli-native-app/meeting-markdown-auto-exporter.swift`.

**Call end, boundary and split.** While a recording runs, `MeetingDetectionService` in `muesli-native/sources/muesli-native-app/meeting-monitor.swift` reads the armed source through `MeetingEndSignalReader` in `muesli-native/sources/muesli-native-app/meeting-end-signals.swift` using only retained CoreAudio objects, the assertion reader, the sensor snapshot and the browser window room probe. `MeetingCallEndPolicy` in `muesli-native/sources/muesli-native-app/meeting-call-end-policy.swift` classifies the source and returns the end reason; `MuesliController.handleCallEndDecision` stops a reliable source at once through `stopMeetingRecording` with the post-stop Undo notice, or shows the countdown notice with Keep recording and Stop now. `MeetingSilenceAutoStopTracker` in `muesli-native/sources/muesli-native-app/meeting-silence-scanner.swift` is the silence safety net for unreliable sources. `MeetingCallBoundaryPolicy` in `muesli-native/sources/muesli-native-app/meeting-call-boundary-policy.swift` decides from the observed gap whether the next call merges or starts a new meeting, sharing the pending recording switch with the calendar switch so the finished meeting transcribes first. For a stored long recording, `MeetingSplitService` in `muesli-native/sources/muesli-native-app/meeting-split-service.swift` plans cuts from explicit clock times or `MeetingSilenceScanner`, refuses unsafe input with a fix sentence, keeps the original `.m4a` and records one backup and one undo record.

---

### Meeting page

The approved meeting page is composed in `muesli-native/sources/muesli-native-app/meeting-detail-view.swift` from the shared design system. `MuesliPathBar` carries the trail, the 104 point header holds the title, metadata, folder chip and `MuesliAvatarStack` with `MuesliPersonCard`, the inset `MuesliCard` player holds `MuesliRecordingPlayerView`, and `MuesliUnderlineTabs` swaps Notes and Transcript. The notes surface is the always-editable notes block editor with `MuesliNotesToolbar` and `NotesToolbarModel`, `MuesliBlockHandle`, `MuesliSelectionBubble`, `MuesliActionPanel` block and slash menus, a single TextKit 2 text view over the lossless `NotesBlockDocument`, and `NotesEditorMetrics` for its board geometry. The transcript uses `MuesliTranscriptTurn` speaker gutter turns with the shared search highlight and `MuesliMatchCount.findPosition`, the right rail is `MuesliContextRail` from `ContextRailModel`, the live row is `MuesliRecordingBar` and the processing banner is `MuesliNotice` with `ProgressStatusRow`. Shared sizes live in `MeetingPageMetrics` and derived rules in `meeting-page-models.swift`. The old meetings column is gone.

## 4. RUNTIME SUBSYSTEMS

**App lifecycle and controller.** `muesli-native/sources/muesli-native-app/app-entry.swift` holds `MuesliAppEntry`. `muesli-native/sources/muesli-native-app/app-delegate.swift` holds `AppDelegate`. `MuesliController` lives in `muesli-native/sources/muesli-native-app/muesli-controller.swift`. `AppState` lives in `muesli-native/sources/muesli-native-app/app-state.swift`. `RuntimePaths.resolve()` finds bundled or development resources. `ShutdownDeadline.run(seconds:)` bounds termination.

**Dictation.** `muesli-native/sources/muesli-native-app/hotkey-monitor.swift` reads the hotkey. `muesli-native/sources/muesli-native-app/dictation-audio-session-manager.swift` owns the recording session and reports `DictationAudioSessionEvent` values. `muesli-native/sources/muesli-native-app/buffered-dictation-finalizer.swift` turns the capture into text and `muesli-native/sources/muesli-native-app/paste-controller.swift` inserts it. `muesli-native/sources/muesli-native-app/streaming-dictation-controller.swift` covers the streaming backend. `muesli-native/sources/muesli-native-app/live-dictation-text-target.swift` inserts text straight into a running app.

**Responsive dashboard sidebar.** `muesli-native/sources/muesli-native-app/dashboard-root-view.swift` holds `DashboardRootView`, `DashboardWindowLayout` and `DashboardContentLayout`. `DashboardSidebarPresentation` in `dashboard-sidebar-presentation.swift` owns the regular or compact mode, the remembered regular collapse choice and the compact overlay open state, following shadcn's `useSidebar` split of state from parts. `DashboardWindowLayout.usesCompactSidebar(width:)` compares the content width against `rem(760)`, the point where an inline 196 point sidebar would leave less than 560 points of detail. In regular mode `DashboardContentLayout` draws the inline 196 point column or the 68 point rail beside the detail. In compact mode it keeps the 68 point rail in place and draws `DashboardSidebarOverlay` in `design-system/organisms/dashboard-sidebar-overlay.swift` above the detail: a 196 point raised panel at the leading edge with the floating shadow and a theme scrim, leaving the detail width unchanged. The reusable `MuesliOverlayDismissLayer` in `design-system/molecules/muesli-overlay-dismiss-layer.swift` closes the overlay on an outside click or tap and Escape. The overlay also closes on its collapse button, a chosen destination and the window growing past the breakpoint. Focus moves into the overlay on open and returns to the rail toggle on close. `SidebarView` in `design-system/organisms/sidebar-view.swift` draws the rows, the nested folder tree under Meetings, shortcuts and update badges in all three presentations. `RecentHistoryWindowController` owns the window's one `DashboardSidebarPresentation`, so the View menu's **Show Sidebar** or **Hide Sidebar** item and the window's own toggle buttons change the same state. `DashboardSidebarCommand` holds the Control-Command-S shortcut, the Show and Hide words, the animated toggle and the Command-K panel row, following shadcn's one `SIDEBAR_KEYBOARD_SHORTCUT` routed through `toggleSidebar`. The menu item owns the key, and the toggle tooltips and the panel row show it.

**Item actions and anchored context menus.** `muesli-native/sources/muesli-native-app/design-system/organisms/muesli-item-context-menu.swift` holds the secondary-click region and its one-monitor-per-window registry, the anchored placement rule, the one-menu coordinator and the presenter. Every surface with item actions attaches `.muesliItemContextMenu` to its rows, cards and chips with only its own item sections, and `DashboardRootView` draws one presenter over the window below sheets. The presenter hands the request to the floating Menu panel host at the pointer, and the open item keeps a one point Mist outline. The shared `MuesliActionPanel` in `muesli-list-components.swift` draws the section headers and serves both Command-K and the anchored menu.

**Custom menus and date fields.** `muesli-native/sources/muesli-native-app/muesli-menu-panel.swift` holds the Menu panel v2 model, placement, keyboard table, AppKit accessibility tree and floating host `MuesliMenuPanelWindow`, plus `MuesliPopUpButton`. Every dropdown, pop-up button, pull-down, scope chip, context menu, picker list, the status item panel and the date field and calendar (`muesli-date-field.swift`) are custom design-system controls driven through that host. `MuesliMenuButton`, `MuesliMenuTrigger` and `muesliScopeChip()` are the triggers, `MuesliFolderSections` is the one folder list builder and `MuesliCustomPanelHost` puts the speaker picker, tag picker and template icon grid on the same floating surface. The only native dropdowns left are the menu bar menus in `app-delegate.swift`, the system text editing menu, the save and open panels, `NSAlert`, and the share and contact pickers. `NativeDropdownGuardTests` scans the app target and fails a new native dropdown outside that allowlist.

**Insights and charts.** `muesli-native/sources/muesli-native-app/insights-view.swift` holds the approved Insights page built on the shared design system: `MuesliPaneHeader` in its breadcrumb form with the origin list then Insights, `MuesliStatStrip` for the period and lifetime totals, `MuesliBarChart` for Daily activity, `MuesliCalendarHeatmap` for Dictation streaks, `MuesliListRow` meter rows for the app and meeting type breakdowns, `MuesliNotice` for the first-dictation notice and `MuesliActionBar` for the privacy line and shortcuts. `MuesliChartMotion` and `MuesliChartMetrics` in `design-system/tokens/muesli-theme.swift` carry the bklit motion values and chart geometry and export to `tokens.json`. `MuesliDateFormatting` in `muesli-date-formatting.swift` holds the shared month names, Monday-first column mapping and duration and day text. `insights-share-view.swift` renders the local 1200 by 630 aggregate Save image PNG with no share picker and replaces meeting template names with anonymous type ranks. `DictationStore.insightsSnapshot` counts one saved non-deleted dictation as one session excluding Quill and computer use across the overview, app breakdown and lifetime figures, derives meeting type usage from the applied template name with Unclassified fallback and reports the first-dictation destination and day.

**Design system contract.** The Swift theme in `muesli-native/sources/muesli-native-app/design-system/tokens/` is the source of every token. `design-system/tokens/tokens.json` is its export for design tools, and `DesignTokenExportTests` fails when the two differ. `design-system/components.json` names every shared `Muesli` component in two tiers: a single configurable component, or a behaviour model with a data-driven Root and named slots. `DesignSystemManifestTests` enforces its types, enum axes and doc anchors against the code and the docs, and fails on a shared view it does not name. Every changeable glyph is a Phosphor SwiftUI vector generated in `ai-elements-swift` (`ai-icon.swift` from `scripts/generate_icons.py` over the pinned `upstream/phosphor` subset). `MuesliIcon` and `MuesliStoredIcon` in `design-system/atoms/muesli-icon.swift` draw literal and stored names with the glyph tokens and the read-time SF translation table in `muesli-glyph-translation.swift`, and `UIPolishConventionTests` bans a new system-symbol call outside the allowlist. The canonical app style reference is `design-system/DESIGN.md`, reachable from `DESIGN.md` at the app root and linked from `app/README.md`. One shared search highlight lives in `design-system/molecules/muesli-search-highlight.swift` as `MuesliSearchHighlight` over the single `searchHighlight` theme role, and `MuesliMatchCount` in `design-system/molecules/muesli-search-bar.swift` owns the one match count wording. Every component in `design-system/components.json` has one folder under `design-system/components/<name>/` with its README, relative symlinks to its real Swift source in a design-system tier folder and its dedicated gallery PNG, checked by `DesignSystemCatalogTests`.

**Meetings.** `muesli-native/sources/muesli-native-app/meeting-session.swift` holds `MeetingSession` and `MeetingChunkCollector`. `muesli-native/sources/muesli-native-app/meeting-capture-lifecycle.swift` orders start and stop against the audio device. `MeetingSummaryClient` lives in `muesli-native/sources/muesli-native-app/meeting-summary-client.swift`. `muesli-native/sources/muesli-native-app/meeting-exporter.swift` and `muesli-native/sources/muesli-native-app/meeting-markdown-auto-exporter.swift` write files. `MeetingHookRunner` lives in `muesli-native/sources/muesli-native-app/meeting-hook-runner.swift`. `muesli-native/sources/muesli-native-app/microphone-bleed-filter.swift` holds the pure bleed filter, `sentence-timeline.swift` the shared sentence splitter, and `meeting-transcript-repair.swift` the guarded repair service behind `muesli-cli meetings repair-transcript` and the meeting page Repair transcript item. The Meetings page is one merged browser across All meetings, Unfiled and the folder tree, with no Date or Folder switch. Its views live in `design-system/organisms/meetings-folder-browser.swift` (`FolderTile`, `FolderSummaryDetail`, `MuesliPathBar` for the one header row, `FolderBrowserListRowView`, `FolderBrowserColumnRow` and `MuesliBrowserColumns`), over the pure `FolderSummaryLogic`, `FolderBrowserLogic` and `MeetingsFolderBrowserMemory` in `meetings-list-layout.swift` and the shared `MuesliTileGrid`, `MuesliSlider` and `MuesliSortChip`. `FolderBrowserLogic.defaultView(width:zoom:)` picks Columns or List from the content width, and `MeetingsFolderBrowserMemory` keeps a picked view, the sort and the icon size per place and migrated the stored views once. The people parts (`MuesliAvatarStack`, `MuesliPersonTrigger`, `MuesliPersonCard`) live in `design-system/organisms/muesli-person-card.swift`: `browserParticipants` in `speaker-identity-store.swift` reads each meeting's people through the People page's identity union, the card rides the Menu panel host, and Open in People and Rename speaker route through `AppState.peopleDestination` to the People page's own rename. The sidebar keeps one Meetings row and lists the nested, collapsible folder tree under it, with folder clicks through `openFolderBrowser`, the selected folder highlight, folder reorder and meeting drops. `MeetingEndSignalReader` in `meeting-end-signals.swift`, `MeetingCallEndPolicy` in `meeting-call-end-policy.swift`, `MeetingCallBoundaryPolicy` in `meeting-call-boundary-policy.swift`, `MeetingSilenceScanner` and `MeetingSilenceAutoStopTracker` in `meeting-silence-scanner.swift`, `MeetingSplitService` in `meeting-split-service.swift` and `MeetingSignalProbe` in `meeting-signal-probe.swift` cover per-source call ends, boundaries, the silence net, diagnostics and stored-recording repair.

**Transcription.** `muesli-native/sources/muesli-native-app/transcription-runtime.swift` holds the `TranscriptionCoordinator` actor. It builds buffered dictation sessions, finalizes dictation transcripts and transcribes meeting chunks. `muesli-native/sources/gemma-audio-evaluation` holds the native audio encoder that the app target links.

**Storage.** `muesli-native/sources/muesli-core/dictation-store.swift` holds `DictationStore`, which creates the SQLite schema and reads and writes dictations, meetings and folders. `muesli-native/sources/muesli-core/storage-models.swift` holds the records. `muesli-native/sources/muesli-core/muesli-paths.swift` builds the support folder and database URLs. `database-schema.md` is the written schema guide.

**Meeting chat and retrieval.** `muesli-native/sources/muesli-core/meeting-chat-store.swift` holds `MeetingChatStore`, `muesli-native/sources/muesli-core/meeting-chat-retrieval.swift` holds the passage search and `muesli-native/sources/muesli-core/meeting-chat-sql.swift` holds the chat tables and triggers. `muesli-native/sources/muesli-native-app/meeting-chat-coordinator.swift` drives a chat turn in the app. The floating panel and the separate non-modal chat window draw the shared `ChatHeaderBar`, `ChatMessageView` and `ChatComposerBar` from `muesli-native/sources/muesli-native-app/chat-popover-chrome.swift`, with their numbers and `MuesliChatLayout` tokens in `chat-popover-metrics.swift`. The chat window layout docks the 300 point settings inspector only when 268 points of history, 420 points of reading and the inspector fit together at 988 points and wider, and overlays it over the reading area behind `chatScrim` below that width while history hides temporarily. `ChatWindowController` in `chat-window-controller.swift` opens the one chat window from the sidebar Chat item and Command-J, with the history sidebar in the same frame, a root window drag strip behind its content so it drags from any non-interactive point, and the retired Chat page no longer has a destination. Each chat keeps its own `MeetingChatSettings` in its session row. `ChatRequestOverlay` in `chat-model-catalog.swift` builds every chat request from those settings over the `chat_default` config value over the meeting summary settings, so a chat never moves a summary, and `defaultForNewChats` defines the exact values Use for new chats persists. `ChatModelPickerSections` in `chat-model-picker.swift` builds the model picker on the shared Menu panel with the shared `MuesliModelPickerHeader` pinned current model header from `design-system/molecules/muesli-model-picker-header.swift`, and `ChatSettingsInspector` in `chat-settings-inspector.swift` supplies the form and actions to the shared non-modal `MuesliSidePanel`. A missing field inherits its default. Empty instructions and the creativity value `provider` explicitly override inherited values. `ChatSkillsMenu` in `chat-skills-menu.swift` groups the skills by source, ranks slash matches, keeps the `chat_hidden_skill_ids` and `chat_skill_order` config values and feeds the sparkle's Menu panel and the `/` MuesliActionPanel, and `ChatSkillsManagerView` in `chat-skills-manager-view.swift` is the Manage skills sheet. `AgentTerminalScreen` and `AgentTerminalContentNotice` in `agent-terminal-screen.swift` and `agent-terminal-start-policy.swift` draw the Terminal and private-mode faces. The skill's `references/app/meeting-chat-architecture.md` is the written reference.

**Global search.** `muesli-native/sources/muesli-core/global-search-index.swift` defines `GlobalSearchQuery` and `GlobalSearchKind`. `muesli-native/sources/muesli-core/global-search-service.swift` merges the hits. `muesli-native/sources/muesli-native-app/global-search-worker.swift` and `muesli-native/sources/muesli-native-app/global-search-panel.swift` run and show the search. The panel reads All history until the first search completes, groups Search filters child pages for Search in, Date range and Filter by app, bounds the action panel at short heights and uses the shared search highlight and `MuesliMatchCount` in titles, excerpts and results. `Meeting templates` and the sheets for Granola import, speaker assignment, older meeting review, cleanup presets, new contact and device pairing share the same design-system rows, fields and footers.

**Model downloads and model state.** `muesli-native/sources/muesli-core/model-download-coordinator.swift` reports `ModelDownloadPhase` and installs downloaded files. `muesli-native/sources/muesli-core/managed-asr-model-downloads.swift` and `muesli-native/sources/muesli-core/hugging-face-model-manifest-resolver.swift` plan an ASR download. `muesli-native/sources/muesli-native-app/models-view.swift` renders the state.

**Settings.** `muesli-native/sources/muesli-native-app/muesli-setting.swift` defines `MuesliSetting` with its `Choice` and `Snapshot` types. `muesli-native/sources/muesli-native-app/muesli-settings-definitions.swift` declares the catalog that the settings screen and the voice tools share. `muesli-native/sources/muesli-native-app/muesli-setting-control.swift` renders one setting with the label reason and inline recovery action slots and the shared pop-up language contract and `muesli-native/sources/muesli-native-app/settings-view.swift` holds the panes. `SettingsPageView` in `settings-page.swift` hosts the panes, Models, Shortcuts and About as one regular page of the main window with its own in-page section navigation through `MuesliToolbarTabs` from `muesli-toolbar-tabs.swift`. `AppState.settingsSectionHistory` backs the selected section and its back and forward stacks, and every caller opens the page through `MuesliController.openSettings(_:anchor:source:)`, which selects the section and its anchor in the main window. `page-history-routing.swift` holds the pure `PageHistoryEvent`, `PageHistoryPage` and `PageHistoryRouter` used by one app-level monitor in the controller for mouse buttons 3 and 4 and the trackpad swipe gesture. Settings and shortcut search draw matches through the shared search highlight `MuesliSearchHighlight`. The Shortcuts filtered count uses `MuesliMatchCount` through the shared search bar, while the settings header total, source group headings and Shortcuts footer count result records. `settings-section-list.swift` groups results by source tab with its path and count and resolves the top hit from the same `MuesliSetting` definition. `shortcuts-table-layout.swift` owns each row availability, recovery and conflict state. `models-list-layout.swift` derives every shared model use, the removal guard and the download, update and language presentation. `about-view.swift` and `about-acknowledgements.swift` draw the version block that opens the existing updater and the notices sheet with its pinned Done, current section name and jump menu. `MuesliUpdateBadge` in `design-system/atoms/muesli-update-badge.swift` is the compact sidebar update capsule, and `MuesliModelUseList` in `design-system/molecules/muesli-model-use-list.swift` lists every feature sharing one model download.

**Computer use.** `muesli-native/sources/muesli-native-app/computer-use-executor.swift` defines `ComputerUseExecutionResult` with its `Status` cases. `muesli-native/sources/muesli-native-app/computer-use-planner-runtime.swift`, `muesli-native/sources/muesli-native-app/computer-use-tool-registry.swift` and `muesli-native/sources/muesli-native-app/computer-use-settings.swift` carry the planner, the tool list and the settings surface.

**Quill and Cotypist.** `muesli-native/sources/muesli-native-app/quill-assistant.swift` defines `QuillAssistantAction` and `QuillAssistantError`. `muesli-native/sources/muesli-native-app/quil-transformation.swift` applies the instruction to the selected text. `muesli-native/sources/muesli-native-app/cotypist-service.swift` defines `CotypistService`, which answers the input method over a Unix socket. `cotypist-input-method/` holds the helper that shows the suggestion.

**iCloud sync.** `muesli-native/sources/muesli-native-app/muesli-icloud-sync-engine.swift` defines `ICloudSyncKindCounts` and moves sync rows through CloudKit. `muesli-native/sources/muesli-native-app/muesli-ck-sync-engine.swift` and `muesli-native/sources/muesli-native-app/dashboard-icloud-sync-button.swift` complete the path.

**Audio bridges and LocalVQE.** `muesli-native/sources/audio-graph-exception-bridge` wraps `AVAudioEngine` input calls and reports an `NSError` instead of an exception. `muesli-native/sources/local-vqe-bridge/LocalVQEBridge.c` loads the LocalVQE library with `dlopen` and `dlsym`. `muesli-native/sources/muesli-native-app/local-vqe-processor.swift` calls it.

---

## 5. HOOK AND PLUGIN INTEGRATION

**The meeting hook.** After a meeting is saved, `persistCompletedMeetingResultAndDispatchHook(_:existingMeetingID:preparedRecordingSave:)` calls `dispatchCompletedMeetingHook(meetingID:completedAt:details:config:)`. `MeetingHookRunner` in `muesli-native/sources/muesli-native-app/meeting-hook-runner.swift` implements `MeetingHookDispatching`. It returns at once unless `config.meetingHookEnabled` is set and `config.meetingHookPath` names an absolute path to an executable file. It encodes a `MeetingHookEvent` with `event` set to `meeting.completed` and writes the JSON to the hook on stdin. The wait is `max(config.meetingHookTimeoutSeconds, 1)` seconds.

The hook runs on a detached utility task, so the save does not wait for it. On a timeout the runner sends `SIGTERM` to the hook process group and then `SIGKILL`. It writes a line that starts with `timed out:` to the hook log in the support folder. A nonzero exit or a signal writes a `failed:` line in the same log. A missing or non-executable path writes `launch failed:`. A payload that cannot be encoded writes `encoding failed:`.

**The command line tool.** The `MuesliCLI` target builds the `muesli-cli` executable from `muesli-native/sources/muesli-cli`. `muesli-native/sources/muesli-cli/muesli-cli.swift` holds `CLIContext`, which resolves the database from `--db-path`, `--support-dir` or the support folder. Commands print a `SuccessEnvelope` through `emitSuccess` or a `FailureEnvelope` through `emitFailure`. `CLIError` maps `invalidInput`, `notFound`, `databaseUnavailable` and `databaseError` to exit codes 4, 3, 5 and 6. `MeetingsRepairTranscriptCommand` adds `meetings repair-transcript` with dry-run, filter and recording modes, threshold, force, backup and compare-and-swap guards. A missing database throws `databaseUnavailable` with a `fix` string. `withMigration` attaches a migration warning as that fix when a store read fails afterwards. `meetings signals` reads the call-end diagnostic probe and prints no meeting content, and `meetings split` runs `MeetingSplitService` with a dry run by default and `--apply` to write. The `ui` commands of `ui-command.swift` are the one group that talks to the running app: they post a distributed notice that `UIInspectionServer` in `muesli-native/sources/muesli-native-app/ui-inspection-server.swift` answers, when UI inspection was switched on at launch, by drawing, reading or driving its own windows and writing a reply file in a private temporary folder.

**App Intents.** The intents live in `muesli-native/sources/muesli-native-app-shell/app-intents/`. `MuesliAppShortcuts` in `muesli-native/sources/muesli-native-app-shell/app-intents/muesli-app-shortcuts.swift` declares the phrases for `StartDictationIntent`, `StopDictationIntent`, `StartMeetingIntent`, `StopMeetingIntent`, `GetLastDictationIntent` and `GetLastMeetingIntent`. The start and stop intents set `openAppWhenRun`, then call `MuesliShortcutsRuntime.waitForController(timeout:)`. That function polls `MuesliController.current` until its timeout passes. It then throws `MuesliShortcutsError.notRunning`. The read intents skip the controller and open a `DictationStore` through `MuesliShortcutsStore.open()` in `muesli-native/sources/muesli-native-app-shell/app-intents/muesli-shortcuts-store.swift`, so they answer while the app is closed.

---

## 6. ENFORCEMENT AND VERIFICATION

**Test targets.** `muesli-native/Package.swift` declares `MuesliTests` at `muesli-native/tests/muesli-tests` and `GemmaAudioEvaluationTests` at `muesli-native/tests/gemma-audio-evaluation-tests`. It also builds `AudioGraphTestSupport` from `muesli-native/tests/audio-graph-test-support` and `HeadlessPresentationTestSupport` from `muesli-native/tests/headless-presentation-test-support` as plain targets. The second keeps every window a test orders in off the real screen. `ai-elements-swift/Package.swift` declares `AIElementsSwiftTests` at `ai-elements-swift/tests/ai-elements-swift-tests`.

**The build gate.** Run `bash scripts/fork.sh build` from the repository that holds the app folder, using the fork build script `scripts/fork.sh`, one level above the app folder. Its `cmd_build` function copies the tree to a build folder without `fork/` and builds the LocalVQE runtime when it is missing. It then runs `scripts/build_native_app.sh release` with `MUESLI_USE_XCODE_BUILD=1`, `MUESLI_SKIP_SIGN=1`, `MUESLI_REQUIRE_LOCALVQE=1` and an empty `MUESLI_SPARKLE_FEED_URL`. The app is therefore compiled by xcodebuild from the project that `xcodegen` makes out of `muesli-xcode/project.yml`, and `muesli-cli` is still built by SwiftPM. A settings file leaves out the app shell READMEs and the MLX `.metal` files. After the build it unregisters Xcode's intermediate app from Launch Services. At the end `verify_app` checks the deep code signature, the bundle identifier, an empty `SUFeedURL`, a complete LocalVQE runtime, every setting name from the settings list in the binary, every marker of the marker map in the staged app bundle and the Shortcuts metadata with its six actions. It then prints one line that starts with `ok`.

**The suite list.** `TEST_FILTERS` in `scripts/fork.sh` names the suites that the gate runs. The function `run_tests` joins the names with `|` and passes them as `--filter` to `swift test` with an explicit `--package-path` and `--scratch-path`. No command of `scripts/fork.sh` calls that function now. The gate command to run by hand stands in section 3 of [fork/README.md](fork/README.md).

The list stands in `scripts/fork.sh` alone and is not repeated here. A change that adds a suite adds its name there.

**The checkers.** `fork/conversion/` holds `convention_check.py`, `check_catalog_anchors.py`, `check_playbook_scenarios.py` and `check_readme_images.py`. Every checker runs with `python3 -I` from the repository root. `convention_check.py` ends with `violations=<n>`. `fork/conversion/README.md` describes the rest.

---

## 7. DECISION RECORDS

The numbers in this table are local to it. No other file carries them.

| ADR | Subject | Status |
|---|---|---|
| ADR-001 | The app folder is the source and is edited directly. `scripts/fork.sh` builds from it with `status`, `build` and `install`; upstream Muesli is an ideas reference only. | Accepted |
| ADR-002 | A conversion changes comments, header lines and file names only. The token check is the gate. | Accepted |
| ADR-003 | Every source file opens with the three-line `MODULE` header. License and provenance lines stay directly below it, byte-identical. | Accepted |
| ADR-004 | Every Swift file takes a kebab-case name. `main.swift` and `Package.swift` keep their names. Type names do not change. | Accepted |
| ADR-005 | A file past 500 lines is not split. A split moves `private` and `fileprivate` members, which changes an interface. | Accepted |
| ADR-006 | No formatter runs and no line length rule applies. | Accepted |
| ADR-007 | A long file takes numbered `// MARK: - N. LABEL` dividers around the order it already has. No declaration moves. | Accepted |
| ADR-008 | A comment states why, sits on the line before the code, carries no issue number or PR number and describes current behavior. | Accepted |
| ADR-009 | The build signs with `scripts/MuesliLocalOnly.entitlements` and an empty `SUFeedURL`. The staged app carries no iCloud or APNs entitlement and no update feed. | Accepted |
| ADR-010 | The build runs with `MUESLI_USE_XCODE_BUILD=0`. The Xcode project is not on the build path, so the build ships without Shortcuts metadata. | Superseded by ADR-012 |
| ADR-011 | A test run passes the `TEST_FILTERS` list to `swift test` as its `--filter` value. | Accepted |
| ADR-012 | The build runs with `MUESLI_USE_XCODE_BUILD=1`, so the app bundle holds Shortcuts metadata, and the build fails without it. The app shell READMEs and the MLX `.metal` files are left out of the Xcode build. | Accepted |

---

## 8. RELATED

- [README.md](README.md): the app overview and feature list.
- [database-schema.md](database-schema.md): the SQLite schema and the serialization rules.
- `references/app/meeting-chat-architecture.md` (in the skill): providers, tool contracts, memory budgets and source validation for meeting chat.
- [muesli-native/README.md](muesli-native/README.md): package targets, entrypoints and boundaries.
- [muesli-native/sources/muesli-native-app/README.md](muesli-native/sources/muesli-native-app/README.md): the app target and its key files.
- [muesli-native/sources/muesli-core/README.md](muesli-native/sources/muesli-core/README.md): the stores, the retrieval path and the model support.
- [muesli-native/sources/muesli-cli/README.md](muesli-native/sources/muesli-cli/README.md): the commands of `muesli-cli`.
- [ai-elements-swift/README.md](ai-elements-swift/README.md): the chat component package.
- [scripts/README.md](scripts/README.md): the app's build, packaging and release scripts.
- [fork/README.md](fork/README.md): the fork layer, the build command and the test gate command.
- [code-conventions.md](../references/code-conventions.md): the written code conventions behind the decision records.
- [fork/conversion/README.md](fork/conversion/README.md): the surviving source and documentation checkers.
- [muesli-native/sources/muesli-native-app-shell/README.md](muesli-native/sources/muesli-native-app-shell/README.md): the executable entry and the intents.
- [muesli-native/sources/muesli-native-app-shell/app-intents/README.md](muesli-native/sources/muesli-native-app-shell/app-intents/README.md): each App Intent and its job.
- [muesli-native/tests/muesli-tests/README.md](muesli-native/tests/muesli-tests/README.md): the app test suites by area.
- [cotypist-input-method/README.md](cotypist-input-method/README.md): the input method helper and its socket.
- [muesli-native/sources/audio-graph-exception-bridge/README.md](muesli-native/sources/audio-graph-exception-bridge/README.md): the Objective-C boundary around the audio engine calls.
- [muesli-native/sources/local-vqe-bridge/README.md](muesli-native/sources/local-vqe-bridge/README.md): the C boundary to the LocalVQE library.
- [muesli-native/tests/audio-graph-test-support/README.md](muesli-native/tests/audio-graph-test-support/README.md): the fault-injecting audio engine for tests.
- [muesli-native/tests/headless-presentation-test-support/README.md](muesli-native/tests/headless-presentation-test-support/README.md): the guard that keeps test windows off the real screen.
- [muesli-native/tests/gemma-audio-evaluation-tests/README.md](muesli-native/tests/gemma-audio-evaluation-tests/README.md): the tests of the audio evaluation target.
- [ai-elements-swift/sources/ai-elements-swift/README.md](ai-elements-swift/sources/ai-elements-swift/README.md): the source files of the chat components.
- [ai-elements-swift/tests/ai-elements-swift-tests/README.md](ai-elements-swift/tests/ai-elements-swift-tests/README.md): the tests of the chat component package.
- [ai-elements-swift/scripts/README.md](ai-elements-swift/scripts/README.md): the scripts that maintain the icon source.
- [scripts/fixtures/README.md](scripts/fixtures/README.md): the termination probe program.
- [scripts/indic_mel_parity/README.md](scripts/indic_mel_parity/README.md): the mel spectrogram comparison scripts.

## Library pages and shared search highlight

The People, Dictations, Dictionary and Templates pages follow the approved library boards and consume the one shared design-system search highlight. `PeopleTable` and `PeopleListLogic` own the unnamed voice row with its meeting title line, the single Rename verb, editing context and compact unnamed split. `ActivityListLogic` and `ActivityPanelLogic` own the labelled period filter, occurrence counts in a fixed trailing column, time and source panel header and paste destination naming. `DictionaryListLogic`, `DictionaryTable` and `DictionaryBrowser` own the Match explanation and alignment, reserved check gutter, count-labelled bulk actions and the tags count panel. `MeetingTemplatesPageLogic` owns the validation line mapping and Remove line repair, reading sample notes preview, header Edit and Preview modes, narrow header and starter copy. `MuesliLineNumberedEditor` and `MuesliSampleNotesPreview` are shared design-system components with component folders, manifests, galleries and tests.

**Floating surfaces.** The call notices, the Meeting now overlay, the notch instruction and preview, the recording indicator style picker, the Quill answer panel and the Vidshot pill share one component per surface under the design system. `MuesliCallNotice` with `MuesliCallNoticeLogic` in `design-system/organisms/muesli-call-notice.swift` hosts the countdown, Undo and advisory cards inside `MeetingNotificationController`, which keeps the panel host, frame clamping, hover pause, auto-dismiss and focus return. `MeetingNowOverlay` with `MeetingNowLogic` and `MeetingNowMetrics` in `design-system/organisms/meeting-now-overlay.swift` composes the named `MeetingCaptureModeSwitch` in `design-system/molecules/muesli-capture-mode-switch.swift`. `NotchLiveInstructionView` and `NotchInstructionLogic` in `design-system/organisms/notch-instruction.swift` draw the live instruction panel and its review and preview rules. `RecordingIndicatorStylePicker` with its row model, row and previews in `design-system/organisms/muesli-recording-indicator-picker.swift` draws the three style rows. `QuillAssistantView` with `QuillAssistantContent`, `QuillAssistantFooter` and `QuillAssistantLayout` in `design-system/organisms/quill-answer-panel.swift` draws the answer surface. `FeedbackCapturePillView` with `FeedbackCapturePillLogic` and `FeedbackCapturePillState` in `design-system/molecules/vidshot-pill.swift` draws the Vidshot feedback pill. `FloatingSurfacesTests` in `app/muesli-native/tests/muesli-tests/floating-surfaces-tests.swift` covers the copy, sizing, focus and no-highlight rules. The component manifest, README and HTML catalogue carry the seven entries and component folders.

## Sidebar, Empty States and Compact Rail

The sidebar update capsule is `MuesliUpdateBadge` in `design-system/atoms/muesli-update-badge.swift`, sized from `SidebarUpdateRowLogic` in `sidebar-order.swift` so the Settings row keeps its whole label and the badge drops to its indicator first. `MuesliKeyCap` adds the raised prompt size for the Dictations gesture and `MuesliNotice` adds the raised blocker card for blocked pages. `MuesliCreationActions` in `design-system/molecules/muesli-creation-actions.swift` owns the New meeting Command-N and Import audio pair consumed by the empty Meetings and People pages. `MuesliActionPanelState.overlay(root:panel:)` in `design-system/organisms/muesli-action-panel.swift` builds the shared Command-K overlay from each page's root sections, and `toggle()` flips the panel for the action bar and shortcut. `TimeTurnerPageLogic`, `VidshotsPageLogic`, `DictationsEmptyStateLogic`, `PeopleEmptyStateLogic`, `MeetingsEmptyLibraryLogic` and `MeetingsCompactRailLogic` hold the pure state behind the screens. The empty People route checks applied speaker names against the transcript labels so it opens only a meeting whose speakers still need names, the compact rail thresholds scale by the live zoom factor like `DashboardWindowLayout.usesCompactSidebar`, and `DesignReviewExperimentalTests` covers them. Renders live under `app/assets/screenshots/`.
