---
title: "Tasks: Phase 119: remove-time-turner-and-vidshots"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "time turner removal tasks"
  - "remove time turner tasks"
  - "vidshot removal tasks"
  - "remove time turner and vidshots tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 119: remove-time-turner-and-vidshots

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`A` is `app/muesli-native`, `S` is `app/muesli-native/sources`, `C` is `app/muesli-native/sources/muesli-core`, `L` is `app/muesli-native/sources/muesli-cli`, `T` is `app/muesli-native/tests/muesli-tests`, `F` is `app/feature-catalog`, `P` is `app/manual-testing-playbook`, `D` is `app/design-system`, `PKT` is `specs/system/010-app-fork-improvements/119-remove-time-turner-and-vidshots`. The register is [`inventory.md`](./inventory.md).
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup and Base Counts

- [x] T001 Confirm the build clone is on the landed 117 and 118 head with a clean working tree, record the head in `PKT/scratch/base-sha`, and read the overlap files named in `plan.md` section 8 before editing. Verify: `git status --porcelain` prints nothing and `cat PKT/scratch/base-sha` prints a 40-character SHA.
- [x] T002 Reconcile `inventory.md` against the build head. Re-run the literal search over `app` and the extended type and folder union, add any new matching file with a delete, edit or keep row and one-line reason, and confirm the historical spec count stayed at 181 or list any new historical packet record as keep. Verify: the reconciliation script prints zero unclassified product files and reports the updated counts.
- [x] T003 Record the measured base gate count and suite count in `PKT/scratch/baseline.txt` from the last green build or run the focused baseline suite only if the build lane requires it. Record the expected gate delta from the 22 deleted suite types, the 18 deleted test files, the 3 deleted gated suites holding 47 test declarations, the mixed cases removed and the 6 or more added tests. Verify: `cat PKT/scratch/baseline.txt` names the base head, base test count, base suite count and expected delta.
- [x] T004 Record the shared boundary baseline before edits. Verify: `rg -n 'func requestRecording|func setMeetingPaused|func hasMedia|func hasRecording|ScreenContextCapture.captureVisibleScreen|DictationContextCapture.capture|MeetingRecordingWriter\(channels: 2\)' S README.md` prints the surviving call sites named in `plan.md` section 3.
- [x] T005 Confirm the retired data paths, tables and existing schema behavior to purge or remove. By operator decision of 2026-12-20 the first launch permanently deletes `~/Library/Application Support/Muesli/visual-memory/` and `~/Library/Application Support/Muesli/feedback-captures/` with everything in them using FileManager removeItem, never the Trash and never a copy or backup first, and drops every database table and index that only Time Turner or Vidshots used. Verify: `rg -n 'visual-memory|feedback-captures|FeedbackCaptureStore.migrate|time_turner_|recap_|feedback_capture' S A/scripts | head -40` names both paths, the migration call and the removed settings key literals, and the task list records the removed tables `vidshots`, `feedback_captures`, `time_turner_recaps`, `time_turner_recap_history_sources`, `time_turner_todos`, `time_turner_todo_links`, `time_turner_todo_refs`, `time_turner_todo_aliases` and `time_turner_todo_redirects`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

### A. Delete feature source, tests and commands

- [x] T010 Delete the Time Turner app source files `S/muesli-native-app/time-turner-daily-schedule.swift`, `time-turner-day-snapshot.swift`, `time-turner-focus-presenter.swift`, `time-turner-icon.swift`, `time-turner-page.swift`, `time-turner-recap-history.swift`, `time-turner-recap-inputs.swift`, `time-turner-recap-search.swift`, `time-turner-recap-store.swift`, `time-turner-recap-task.swift`, `time-turner-recap-view.swift`, `time-turner-recap.swift`, `time-turner-settings-view.swift`, `time-turner-setup-card.swift`, `time-turner-task-reconciliation.swift`, `time-turner-todos-view.swift` and `time-turner-view.swift`. Verify: `ls S/muesli-native-app/time-turner-*` prints no such file and `rg -n 'TimeTurnerPage|TimeTurnerRecap|MemoryExplorerView|TimeTurnerSettingsView' S` prints no source line.
- [x] T011 Delete the Vidshots app source files `S/muesli-native-app/feedback-capture-*.swift`, `vidshot-icon.swift` and `D/molecules/vidshot-pill.swift`, the Vidshots core files `C/feedback-capture-*.swift`, the CLI files `L/time-turner-command.swift` and `L/captures-command.swift`, and the test files `T/captures-cli-tests.swift`, `T/feedback-capture-*.swift`, `T/feedback-window-zoom-tests.swift`, `T/time-turner-focus-zoom-tests.swift`, `T/time-turner-pause-state-tests.swift`, `T/time-turner-recap-source-tests.swift`, `T/time-turner-recap-tests.swift` and `T/visual-memory-store-tests.swift` after moving `meetingResumeDoesNotOverrideExplicitVideoPause` to `T/meeting-video-store-tests.swift`. Verify: the listed paths are absent and `ls T/feedback-capture-* T/time-turner-* T/visual-memory-store-tests.swift` prints no such file.
- [x] T012 Move the shared meeting video boundary before deleting `C/visual-memory-store.swift` and `S/muesli-native-app/visual-memory-controller.swift`. Define `MeetingVideoClip` in `C/meeting-video-store.swift` with the same Codable property names and defaults as `VisualMemoryItem` to decode existing `meeting_video_clips.body` rows and a single `meetingVideo` kind, move `ScreenRecordingPauseState` to `C/meeting-video-store.swift`, move `VisualMemoryCursor` to `C/global-search-index.swift` as `GlobalSearchHistoryCursor`, and rewrite the surviving half of `visual-memory-controller.swift` as `S/muesli-native-app/meeting-screen-recording-controller.swift` defining `MeetingScreenRecordingController`. Verify: `rg -n 'struct MeetingVideoClip|struct ScreenRecordingPauseState|struct GlobalSearchHistoryCursor|final class MeetingScreenRecordingController' C S` prints all four declarations and `ls S/muesli-native-app/visual-memory-controller.swift C/visual-memory-store.swift S/muesli-native-app/visual-memory-encoding.swift` prints no such file.
- [x] T013 Trim the shared audio, transcription and writer code. In `S/muesli-native-app/screen-video-recorder.swift` remove the `feedbackCapture` initializer flag, fragment interval and feedback audio branches while keeping meeting screen recording, AAC and VideoToolbox paths. In `S/muesli-native-app/meeting-video-audio.swift` remove `appendFeedbackMicrophone`, `discard(before:)` and `microphoneEndFrame`. In `S/muesli-native-app/meeting-recording-writer.swift` drop the `FeedbackCaptureAudioWriting` conformance and narration-only `setMicrophoneOrigin`, `appendMicrophone` and `finishMicrophone` methods while keeping `MeetingRecordingWriter(channels: 2)` and persistence. In `S/muesli-native-app/meeting-recording-transcriber.swift` remove the `quietCuts` parameter and branch and the `FeedbackCaptureTranscript.quietCut` call. In `S/muesli-native-app/transcription-runtime.swift` remove `CaptureInference` and the `transcribeFeedbackCapture` extension and `FeedbackCaptureTranscriptionJob` calls. In `T/meeting-recording-writer-tests.swift` remove only `incrementalNarration`. Verify: `rg -n 'feedbackCapture|FeedbackCaptureAudioWriting|FeedbackCaptureTranscript|transcribeFeedbackCapture|quietCuts' S/muesli-native-app/screen-video-recorder.swift S/muesli-native-app/meeting-video-audio.swift S/muesli-native-app/meeting-recording-writer.swift S/muesli-native-app/meeting-recording-transcriber.swift S/muesli-native-app/transcription-runtime.swift` prints no line that is not a surviving comment about no feedback path.
- [x] T014 Trim `S/muesli-native-app/meeting-screen-recording-controller.swift` to meeting screen recording only. Remove ambient Time Turner capture, `TimeTurnerPauseState`, ambient config, status, health, retention, compaction, history reads, `moments(on:)`, the `VisualMemoryStore` initialization, `timeTurnerExcludedApps` handling and ambient permission checks. Keep `requestRecording`, `beginClip`, `finishClip`, `stopRecording`, `discardSession`, `toggleScreenPause`, `setMeetingPaused`, `hasMedia`, `hasRecording`, `mediaURL`, `MeetingVideoStore`, `ScreenVideoRecorder`, `ScreenRecordingPauseState` and `recoverableDuration`. Update `S/muesli-native-app/meeting-media-view.swift`, `S/muesli-native-app/meeting-detail-view.swift`, `S/muesli-native-app/status-bar-controller.swift` and `S/muesli-native-app/muesli-controller.swift` to the renamed controller and property. Verify: `rg -n 'VisualMemoryStore|VisualMemoryEncoding|TimeTurnerPauseState|configureAmbient|ambientStatus|maintainAmbientHistory|captureMoment|compactAmbientIfNeeded|moments\(on:' S/muesli-native-app/meeting-screen-recording-controller.swift` prints no line and `rg -n 'MeetingScreenRecordingController|requestRecording|hasMedia|hasRecording' S/muesli-native-app/muesli-controller.swift S/muesli-native-app/meeting-media-view.swift S/muesli-native-app/meeting-detail-view.swift` prints the surviving meeting call sites.

### B. Clean app integration

- [x] T020 Trim `S/muesli-native-app/models.swift`, `S/muesli-native-app/app-state.swift`, `S/muesli-native-app/feature-text-model-selection.swift` and `S/muesli-native-app/config-store.swift`. Remove `feedbackCaptureBackend`, `feedbackCaptureDefault`, all Time Turner, recap and Vidshot `AppConfig` fields, coding keys, decoders, `timeTurnerRetentionPolicy`, `timeTurnerGenerationConfig`, the `DashboardTab.timeTurner` and `.vidshots` cases and all Time Turner and Vidshot state. Add the raw removed-key check to `ConfigStore.load()` so a config carrying `time_turner_*`, `recap_*` or `feedback_capture*` keys writes the sanitized trimmed config on a successful launch while preserving unrelated keys and credential behavior. Match removed prefixes so source text avoids the vidshot key literal. Verify: `rg -n 'timeTurner|enableFeedbackCapture|feedbackCaptureHotkey|feedbackCaptureDrawModifier|recapInclude|recapSchedule|recapModelSelection|timeTurnerRetentionPolicy|feedbackCaptureBackend' S/muesli-native-app/models.swift S/muesli-native-app/app-state.swift S/muesli-native-app/feature-text-model-selection.swift` prints no line and `rg -n 'removed.*[Ff]eature|time_turner|recap_|feedback_capture' S/muesli-native-app/config-store.swift` prints the migration check.
- [x] T021 Clean `S/muesli-native-app/muesli-controller.swift`. Add the one-time first-launch purge in `S/muesli-core/retired-feature-cleanup.swift`: it reads both retired data folder names, the removed database table names and the removed config key prefixes from one small encoded table with a comment giving the durable why, deletes both folders with FileManager removeItem and never the Trash or a copy or backup first, drops the removed tables and indexes idempotently, records in UserDefaults that it ran, logs what it removed, touches no other path or table and never fails the launch. Call it once from launch, removed from the startup path only after it runs. Remove `storedFeedbackCapture`, the `feedbackCapture` factory, `feedbackCaptureOwnsMicrophone`, `feedbackCaptureIsActive`, the feedback audio ownership cases, Vidshot hotkey, conflict, update, repair, menu, toggle, finish and Draw modifier helpers, `pendingVidshotNotifications`, `refreshVidshotTimeline`, `scheduledRecapModel`, `recapClock`, `recapClockConfig`, `configureRecapClock`, `checkDailyRecap`, todo reminders, `timeTurnerRecapDatabaseURL`, the `.timeTurner` and `.vidshots` cases in `openSidebarDestination`, `showMeetingChatSource(fromTimeTurner:)` plumbing, `.timeTurnerPermissions` restore, the startup `visual-memory` catalog check, the feedback teardown in `startMeetingCapture` and `cancelMeetingRetranscriptionsForShutdown`, the `.vidshot` cleanup line and the ambient configure call. Keep the meeting screen recording calls through `MeetingScreenRecordingController`. Verify: `rg -n 'storedFeedbackCapture|feedbackCapture|Vidshot|vidshot|TimeTurner|timeTurner|recapClock|RecapModel|configureAmbient|time-turner|vidshots' S/muesli-native-app/muesli-controller.swift` prints no removed identifier and `rg -n 'requestRecording|toggleMeetingScreenPause|stopRecording|discardSession|hasMedia|hasRecording' S/muesli-native-app/muesli-controller.swift` prints the surviving meeting calls.
- [x] T022 Clean sidebar, navigation and page routing in `S/muesli-native-app/sidebar-order.swift`, `S/muesli-native-app/design-system/organisms/sidebar-view.swift`, `S/muesli-native-app/dashboard-root-view.swift`, `S/muesli-native-app/meetings-list-layout.swift`, `S/muesli-native-app/meetings-view.swift` and `S/muesli-native-app/dictation-row-view.swift`. Remove Time Turner and Vidshots from defaults, `SidebarSection.of`, labels, icons, selection branches and routes while keeping `.insights` from 117 and the 117 folder tree, Settings page and Insights route. Remove the Time Turner back-label branch, the `.vidshots` activity scope and the Time Turner and Vidshots action-bar special case. Remove `TimelineRowActionButton`. Verify: `rg -n 'timeTurner|TimeTurner|vidshots|Vidshots|TimelineRowActionButton|meetingSourceReturnsToTimeTurner' S/muesli-native-app/sidebar-order.swift S/muesli-native-app/design-system/organisms/sidebar-view.swift S/muesli-native-app/dashboard-root-view.swift S/muesli-native-app/meetings-list-layout.swift S/muesli-native-app/meetings-view.swift S/muesli-native-app/dictation-row-view.swift` prints no line and `rg -n 'insights' S/muesli-native-app/sidebar-order.swift` prints the surviving Capture entry.
- [x] T023 Clean settings in `S/muesli-native-app/settings-view.swift`, `S/muesli-native-app/settings-section-list.swift`, `S/muesli-native-app/muesli-settings-definitions.swift`, `S/muesli-native-app/muesli-settings-options.swift` and `S/muesli-native-app/design-system/molecules/muesli-stats-line.swift`. Remove the Vidshot Experimental section and `TimeTurnerSettingsView` call, Vidshot and Time Turner search groups and rows, all Time Turner, recap and Vidshot definitions and the `configureRecapClock` call, Vidshot start and modifier copy, and reword permission explanations and `MuesliPrivacyLogic` explanation and announcement to name surviving users and Cotypist only. Keep `SettingsExperimentalCopy.readinessTitle`, `alternativeSetupTitle`, `quillPrerequisite`, `cotypistPrerequisite`, the Computer Use, Quill and Cotypist sections, and the 117 search route. Verify: `rg -n 'Vidshot|Time Turner|time_turner|feedback_capture|recap_|TimeTurnerRecapInput|startTitle|modifierDisclosure' S/muesli-native-app/settings-view.swift S/muesli-native-app/settings-section-list.swift S/muesli-native-app/muesli-settings-definitions.swift S/muesli-native-app/muesli-settings-options.swift S/muesli-native-app/design-system/molecules/muesli-stats-line.swift` prints no removed copy and `rg -n 'Cotypist' S/muesli-native-app/design-system/molecules/muesli-stats-line.swift` prints the reworded privacy line.
- [x] T024 Clean shortcuts and hotkeys in `S/muesli-native-app/shortcut-assignment.swift`, `shortcut-hotkey-policy.swift`, `shortcuts-table-layout.swift`, `shortcuts-view.swift`, `hotkey-monitor.swift` and `hotkey-shortcut-recorder.swift`. Remove the `.feedbackCapture` assignment case, setting ID, label, key path, update dispatch, switch titles, enable paths, default, table order, conflict validation, recording target, help, reset logic, `FeedbackCaptureHotkeyState`, release-toggle fields, `synchronizeFeedbackCapture`, `handleFeedbackToggle` branches and the recorder special case. Keep dictation, computer use, Quill and meeting recording global shortcuts. Verify: `rg -n 'feedbackCapture|FeedbackCapture|Vidshot' S/muesli-native-app/shortcut-assignment.swift S/muesli-native-app/shortcut-hotkey-policy.swift S/muesli-native-app/shortcuts-table-layout.swift S/muesli-native-app/shortcuts-view.swift S/muesli-native-app/hotkey-monitor.swift S/muesli-native-app/hotkey-shortcut-recorder.swift` prints no line.
- [x] T025 Clean menus, tour, badges, analytics and permission recovery in `S/muesli-native-app/status-bar-controller.swift`, `status-panel-menu.swift`, `feature-tour.swift`, `feature-tour-view.swift`, `new-feature-badge.swift`, `product-analytics.swift`, `permission-restart-recovery.swift`, `interaction-permission-monitor.swift`, `S/muesli-native-app/design-system/tokens/muesli-theme.swift`, `S/muesli-native-app/design-system/tokens/muesli-palette.swift` and `D/tokens/tokens.json`. Remove the Vidshot menu bar item, Time Turner sections, ambient indicator callbacks and helper functions, `timeTurnerSections`, `vidshotTitle`, `vidshot`, Time Turner and Vidshot tour steps, targets, icons and routes, `.timeTurner` and `.vidshots` badge cases, `time_turner` and `recap` analytics cases, `.timeTurnerPermissions`, `missingForScreenHistory`, the five `feedbackCapture*` theme roles, three feedback palette constants and their token export rows. Keep Computer Use, Quill, Cotypist, dictation, meeting recording, models, status panel content and shared permission prompts. Verify: `rg -n 'timeTurner|TimeTurner|vidshots|Vidshot|feedbackCaptureBackdrop|feedbackCaptureInk|feedbackCaptureClick|feedbackBackdrop|feedbackClickBlue|feedbackInkRed|missingForScreenHistory' S/muesli-native-app/status-bar-controller.swift S/muesli-native-app/status-panel-menu.swift S/muesli-native-app/feature-tour.swift S/muesli-native-app/feature-tour-view.swift S/muesli-native-app/new-feature-badge.swift S/muesli-native-app/product-analytics.swift S/muesli-native-app/permission-restart-recovery.swift S/muesli-native-app/interaction-permission-monitor.swift S/muesli-native-app/design-system/tokens/muesli-theme.swift S/muesli-native-app/design-system/tokens/muesli-palette.swift D/tokens/tokens.json` prints no line.
- [x] T026 Clean floating and notch indicators and the activity feed in `S/muesli-native-app/floating-indicator-controller.swift`, `notch-indicator-controller.swift`, `activity-feed-view.swift`, `activity-list-layout.swift`, `activity-list-components.swift`, `local-storage-usage-view.swift`, `S/muesli-native-core/local-storage-usage.swift`, `S/muesli-native-core/storage-models.swift` and `S/muesli-native-app/chat-history-sql.swift`. Remove feedbackCapture panel presentation and `FeedbackCapturePillState` methods, the Vidshots page, `VidshotsPageLogic`, `TimelineVidshotRow`, vidshot activity kind, rows, actions and copy, the `feedbackCaptures` storage category and Vidshot icon branch, `TimelineEntry.vidshot` and the `screens`, `recaps` and `vidshots` SQL table names, descriptions, projections and validation. Keep remaining activity kinds, remaining storage categories and remaining library SQL tables. Verify: `rg -n 'FeedbackCapture|feedbackCapture|vidshot|Vidshot' S/muesli-native-app/floating-indicator-controller.swift S/muesli-native-app/notch-indicator-controller.swift S/muesli-native-app/activity-feed-view.swift S/muesli-native-app/activity-list-layout.swift S/muesli-native-app/activity-list-components.swift S/muesli-native-app/local-storage-usage-view.swift S/muesli-native-core/local-storage-usage.swift S/muesli-native-core/storage-models.swift S/muesli-native-app/chat-history-sql.swift` prints no line.
- [x] T027 Clean search, chat and chat history in `S/muesli-native-core/global-search-index.swift`, `global-search-service.swift`, `S/muesli-native-app/global-search-worker.swift`, `global-search-panel.swift`, `global-search-layout.swift`, `chat-library-tools.swift`, `meeting-chat-coordinator.swift`, `meeting-recording-transcriber.swift` shared reader, `S/muesli-native-core/dictation-store.swift`, `meeting-chat-history-dependencies.swift`, `S/muesli-native-core/muesli-history-kind.swift`, `muesli-history-reader.swift`, `muesli-history-access.swift` and `muesli-history-skill.swift`. Remove `.screenHistory`, `.recap` and `.vidshot` search kinds, source definitions, exclusions, counts-title case, screen reads, recap validation, capture, recap and vidshot decode cases, labels, icons, open actions, the Text only screen tag, screen, recap and vidshot chat tables and branches, the `TimeTurnerRecapError` catch, the `FeedbackCaptureStore.migrate` call, vidshots timeline and search branches, vidshots and recap dependency rules, `.vidshots` history kind and query case, `recapRevision`, `settingID`, screen root and captures fields and screen, time-turner and vidshots instructions. Keep shared search, remaining kinds, `MuesliHistoryTask` for Chat skills and the renamed history cursor. Verify: `rg -n 'screenHistory|recaps|vidshots|vidshot|\\.recap\\b|VisualMemory|TimeTurner|FeedbackCapture|time-turner|time_turner_recaps' S/muesli-native-core/global-search-index.swift S/muesli-native-core/global-search-service.swift S/muesli-native-app/global-search-worker.swift S/muesli-native-app/global-search-panel.swift S/muesli-native-app/global-search-layout.swift S/muesli-native-app/chat-library-tools.swift S/muesli-native-app/meeting-chat-coordinator.swift S/muesli-native-core/dictation-store.swift S/muesli-native-core/meeting-chat-history-dependencies.swift S/muesli-native-core/muesli-history-kind.swift S/muesli-native-core/muesli-history-reader.swift S/muesli-native-core/muesli-history-access.swift S/muesli-native-core/muesli-history-skill.swift` prints no removed kind literal.
- [x] T028 Clean CLI and UI destinations in `L/muesli-cli.swift`, `L/history-command.swift`, `L/ui-command.swift`, `C/ui-inspection.swift`, `S/muesli-native-app/ui-inspection-server.swift` and the CLI, core and app READMEs. Remove `TimeTurnerCommand` and `CapturesCommand` from subcommands, spec entries and routing, screen root sampling and removed history options and help, `time-turner` and `vidshots` navigation choices, `UIInspectionScreen.timeTurner`, `.vidshots` and the `timeturner` alias, and the removed destination mappings. Keep remaining history sources, skills commands, UI inspection destinations and 117 Settings inspection. Verify: `rg -n 'time-turner|timeturner|captures|TimeTurner|captures-command|time-turner-command|ui navigate <time-turner' L S/muesli-native-core/ui-inspection.swift S/muesli-native-app/ui-inspection-server.swift` prints no removed command or destination.

### C. Tests, filters, CI and scripts

- [x] T030 Delete the 18 feature-only test files and 22 suite types listed in `inventory.md`, after moving `meetingResumeDoesNotOverrideExplicitVideoPause` into `T/meeting-video-store-tests.swift` as `meetingResumeDoesNotOverrideExplicitVideoPause` against `ScreenRecordingPauseState`. Verify: `for f in T/captures-cli-tests.swift T/feedback-capture-context-tests.swift T/feedback-capture-events-tests.swift T/feedback-capture-finalizer-tests.swift T/feedback-capture-ink-export-tests.swift T/feedback-capture-ink-tests.swift T/feedback-capture-input-tests.swift T/feedback-capture-lifecycle-tests.swift T/feedback-capture-pill-tests.swift T/feedback-capture-renderer-tests.swift T/feedback-capture-store-tests.swift T/feedback-capture-transcript-tests.swift T/feedback-window-zoom-tests.swift T/time-turner-focus-zoom-tests.swift T/time-turner-pause-state-tests.swift T/time-turner-recap-source-tests.swift T/time-turner-recap-tests.swift T/visual-memory-store-tests.swift; do test ! -e "$f" || exit 1; done` exits 0.
- [x] T031 Edit the 41 mixed test files listed in `inventory.md` to remove Time Turner and Vidshot cases, fixtures, strings, source-file lists and expectations while keeping surviving coverage. Update `T/models-tests.swift` and `T/computer-use-settings-tests.swift` for surviving config, permission copy and shortcut policy. Update `T/design-review-experimental-tests.swift`, `T/floating-surfaces-tests.swift`, `T/feature-tour-tests.swift`, `T/global-search-*-tests.swift`, `T/meetings-activity-tests.swift`, `T/meetings-area-design-tests.swift`, `T/muesli-task-runner-tests.swift`, `T/muesli-history-skill-tests.swift`, `T/settings-review-tests.swift`, `T/settings-section-list-tests.swift`, `T/shortcuts-table-tests.swift`, `T/status-panel-menu-tests.swift`, `T/ui-inspection-tests.swift`, `T/ui-polish-convention-tests.swift`, `T/zoom-sheet-fit-tests.swift`, `T/window-appearance-tests.swift`, `T/design-system-convention-tests.swift`, `T/design-system-molecule-tests.swift`, `T/item-context-menu-convention-tests.swift`, `T/native-dropdown-guard-tests.swift`, `T/paste-shortcut-tests.swift`, `T/buffered-microphone-capture-tests.swift`, `T/interactive-audio-session-ownership-tests.swift`, `T/hotkey-shortcut-recorder-tests.swift`, `T/interaction-permission-monitor-tests.swift`, `T/local-storage-usage-tests.swift`, `T/muesli-zoom-state-global-tests.swift`, `T/permission-restart-recovery-tests.swift`, `T/responsive-sidebar-tests.swift`, `T/meetings-navigation-tests.swift`, `T/meeting-video-store-tests.swift`, `T/sidebar-layout-tests.swift`, `T/people-sidebar-order-tests.swift`, `T/meeting-templates-page-tests.swift`, `T/README.md` and the other test files named in `inventory.md`. Verify: `rg -n 'timeTurner|TimeTurner|vidshots|Vidshot|FeedbackCapture|VisualMemoryItem|VisualMemoryController' T` prints no line outside the config migration key fragments and renamed shared types, and `rg -n 'MeetingVideoClip|MeetingScreenRecordingController|GlobalSearchHistoryCursor' T` prints the updated references.
- [x] T032 Add migration and regression tests. In `T/config-store-tests.swift` or the existing config suite add `removedTimeTurnerAndVidshotKeysDropOnLoad` proving removed snake-case keys drop and unrelated keys, credentials, templates and selections survive. In `T/sidebar-layout-tests.swift` or `T/window-appearance-tests.swift` add `savedSidebarOrderDropsRemovedRowsAndKeepsEveryOtherEntry` proving a saved order containing removed ids plus `.insights`, `.meetings`, `.people`, `.dictionary` and `.meetingChat` drops only the removed ids and keeps every other entry in relative order. Add `T/retired-feature-cleanup-tests.swift` with `RetiredFeatureCleanupTests` registered in `scripts/fork.sh` `TEST_FILTERS`, proving on a temporary support directory and a temporary database that both data folders and every removed table and index are gone, a sibling folder, meeting data and unrelated tables survive, the run is recorded and logged, and a second run is a no-op. In `T/meeting-video-store-tests.swift` keep the moved `ScreenRecordingPauseState` test and `T/meetings-navigation-tests.swift` proves meeting video storage works without any Time Turner catalog. Where a test fixture needs a removed key, compose the snake_case key from fragments so source text does not contain the vidshot key literal. Verify: the named test functions exist, run in the focused config, sidebar, purge and meeting video tests, and pass.
- [x] T033 Update test registration and CI scripts: `scripts/fork.sh` removes `FeedbackCapturePillTests`, `FeedbackCaptureTranscriptTests` and `TimeTurnerFocusZoomTests` from `TEST_FILTERS`, adds `RetiredFeatureCleanupTests`, while keeping surviving and 117/118 filters. `app/scripts/run_ci_test_shard.sh` removes the 22 deleted suite filters. `app/scripts/test_ci_test_shards.sh` removes deleted FeedbackCapture loop entries and updates its serial-shard comment. `app/scripts/diagnose_core_crash.py` replaces the vidshot group with a non-empty surviving core-suite grouping and removes Vidshot interaction text. `app/scripts/test_diagnose_core_crash.py` updates the fake crash suite and expected diagnostic group names. `app/scripts/test_packaged_cli.sh` removes the deleted `test_time_turner_cli.py` call. `app/scripts/test_time_turner_cli.py` is deleted. `app/scripts/test_meeting_video_encoding.py` drops feedbackCapture probes and the deleted feedback-capture-audio-writing.swift source inclusion while keeping meeting AAC, delayed finalization, first frame and meeting drain probes passing. `app/scripts/build_native_app.sh` rewords `NSMicrophoneUsageDescription` and `NSScreenCaptureUsageDescription` to drop Vidshot narration and selected Vidshot recordings while keeping the keys for dictation, meetings and meeting screen recording. Verify: `bash app/scripts/test_ci_test_shards.sh` passes its suite assignment checks and `python3 app/scripts/test_diagnose_core_crash.py` passes and `rg -n 'FeedbackCapture(Transcript|Pill)?Tests|TimeTurnerFocusZoomTests|CapturesCLITests|test_time_turner_cli|vidshot' scripts/fork.sh app/scripts` prints no deleted suite or command reference beyond historical comments.
- [x] T034 Update the guard-suite notes and test scripts docs: `local-skills/local-skilled-transcriber/references/testing/gate.md` and `app/fork/README.md` change the guard suite count from four to the three surviving suites, `app/scripts/README.md` removes `test_time_turner_cli.py` and describes trimmed scripts, and `T/README.md` removes deleted suite rows and updates shared video store wording. Keep `scripts/status.sh` edited only for the removed Time Turner settings check. Verify: `rg -n 'FeedbackCaptureTranscriptTests|test_time_turner_cli|time_turner_enabled|Time Turner' local-skills/local-skilled-transcriber/references/testing/gate.md app/scripts/README.md T/README.md scripts/status.sh` prints no removed reference and `bash -n scripts/status.sh scripts/fork.sh app/scripts/build_native_app.sh app/scripts/test_packaged_cli.sh` exits 0.

### D. Docs, catalog, playbook, design system, changelog and renders

- [x] T040 Delete the 19 app feature catalog entries under `F/screen-memory/` and the Time Turner and captures command-line entries, delete the 19 matching app playbook scenarios under `P/screen-memory/` and the Time Turner and captures command-line scenarios, edit the remaining matched feature catalog and playbook files to remove Time Turner and Vidshot mentions, links, rows and stale source anchors, renumber MUE ids contiguously across `F`, `P` and `P/manual-testing-playbook.md` closing the gaps left by ids 147 to 158 and 191 to 197, and re-point every shifted catalog anchor after the source edits. Verify: `python3 -I app/fork/conversion/check_catalog_anchors.py --catalog app/feature-catalog --root app` prints `violations=0` with 19 fewer entries and `python3 -I app/fork/conversion/check_playbook_scenarios.py --playbook app/manual-testing-playbook --catalog app/feature-catalog` prints `violations=0` with 19 fewer scenarios.
- [x] T041 Edit the app docs and source READMEs in `inventory.md`: `app/ARCHITECTURE.md`, `app/database-schema.md`, `app/fork/README.md`, `app/muesli-native/README.md`, the CLI, core, app and tests README files and the source READMEs listed in the register. Remove Time Turner and Vidshot architecture, schema, command, module and suite rows, keep shared helper documentation, note that the first-launch purge permanently deletes both retired data folders and the removed tables and indexes, and update the database schema sections for shared meeting video and stability. Verify: `git grep -inE 'time[ _-]?turner|vidshot' -- app/ARCHITECTURE.md app/database-schema.md app/fork/README.md app/muesli-native/README.md app/muesli-native/sources app/muesli-native/tests/muesli-tests/README.md` prints no line.
- [x] T042 Edit the root skill docs and scripts named in `inventory.md`. Update `AGENTS.md`, `SKILL.md`, `ROUTER.md`, `README.md`, the four root feature catalog files, the root playbook files except deleting `manual-testing-playbook/safety/time-turner-request.md`, `ROUTER.md` routing JSON, the eight `references/**` files, `local-skills/local-skilled-transcriber/references/testing/gate.md`, `scripts/status.sh` and `scripts/fork.sh`. Remove Time Turner and Vidshot wording, the SAFE-002 scenario and its links, the captures command rows and the removed settings keys from status. Keep released `changelog/v0.1.2.0.md` and historical `specs/**` untouched. Verify: `git grep -inE 'time[ _-]?turner|vidshot' -- AGENTS.md SKILL.md ROUTER.md README.md feature-catalog manual-testing-playbook references local-skills scripts` prints no line.
- [x] T043 Edit the design-system docs, manifest and component folder in `D`. Delete `D/components/vidshot-pill/README.md` and its two tracked symlinks, delete `D/components/vidshot-pill` references from `D/components.json`, edit `D/README.md`, `D/DESIGN.md`, `D/muesli-design-system.html`, `D/styles/mapping.md`, `D/components/list-row/README.md`, `D/components/pane-header/README.md` and `D/components/stats-line/README.md` to remove Time Turner and Vidshot entries, specimens, rules and links, and update `components.json` and the HTML component index for the surviving Sidebar, List row, Pane header and Stats line entries. Verify: `git grep -inE 'time[ _-]?turner|vidshot' -- app/design-system` prints no line and `rg -n 'Vidshot pill|vidshot-pill' app/design-system` prints no line.
- [x] T044 Edit the pending app changelog `app/changelog/v0.1.1.0.md`. Remove every Time Turner and Vidshot note from it and add one removal note saying both features were removed, that their data in `~/Library/Application Support/Muesli/visual-memory/` and `~/Library/Application Support/Muesli/feedback-captures/` is permanently deleted on first launch with no backup, and that their settings keys are dropped. Keep released `app/changelog/v0.1.0.0.md` untouched. Verify: `git grep -inE 'time[ _-]?turner|vidshot' -- app/changelog/v0.1.1.0.md` prints only the removal note lines and `git grep -inE 'time[ _-]?turner|vidshot' -- app/changelog/v0.1.0.0.md` still prints the released history lines.
- [x] T045 Update the render harness in `T/screenshot-reference-render-tests.swift` and the manifest and indexes. Remove the page cases for `24-time-turner` and `25-vidshots`, the surface cases for `53-feedback-pill-recording`, `54-feedback-pill-ready` and `55-feedback-pill-failed`, the `22c-shortcuts-conflict` case and its seeded shortcut fixture, the `vidshot-pill` gallery and the `FeedbackCapturePillView` fixtures, retarget the notice blocker sample away from Vidshot copy and remove the removed `timeTurner` and `vidshots` style and label expectations. Delete `app/assets/screenshots/screens/dark/24-time-turner.png`, `25-vidshots.png`, `53-feedback-pill-recording.png`, `54-feedback-pill-ready.png`, `55-feedback-pill-failed.png`, `22c-shortcuts-conflict.png` and `app/assets/screenshots/components/dark/vidshot-pill.png`, remove their rows from `app/assets/screenshots/manifest.tsv`, both index files and both contact sheets, then run the full fixture render set under the shared render pool with fixture data only. Verify: `python3 app/scripts/check_set.py app/assets/screenshots` prints `RESULT: PASS` with every remaining picture linked and no blank, `python3 -I app/fork/conversion/check_readme_images.py --root .` prints `RESULT: PASS`, and the render log shows the full picture count and exit 0.
- [x] T046 Repoint catalog anchors after all source, test and doc edits, including files touched by 117 and 118 after rebase. Verify: `python3 -I app/fork/conversion/check_catalog_anchors.py --catalog app/feature-catalog --root app` prints `violations=0` and `git grep -inE 'time[ _-]?turner|vidshot' -- app/feature-catalog app/manual-testing-playbook app/design-system app/assets app/changelog/v0.1.1.0.md` prints only the pending changelog removal note.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T050 Run the zero-term sweep over tracked product files. Scope the sweep to tracked product paths, excluding the pending changelog removal note and this packet, with `git grep -inE 'time[ _-]?turner|vidshot|feedback[ _-]?capture|visual[ _-]?memory|screen[ _-]?history'` and the extended type-name sweep `git grep -nE 'TimeTurner|VisualMemory|FeedbackCapture|Vidshot|screenHistory|feedbackCaptures'` over product source, tests, scripts, catalog, playbook, design system and root skill docs. Treat historical `specs/**` and released `app/changelog/v0.1.0.0.md` and `changelog/v0.1.2.0.md` as excluded records. Verify: the zero-term sweep over tracked product files outside the changelog removal note and this packet prints no line, and the type-name sweep prints no removed type in product source beyond renamed shared types.
- [x] T051 Run the focused surviving suites and record the counts. Run config, sidebar, shortcut, settings, meeting video store, meeting recording, dictation, computer use, Cotypist typing suggestions, Quill, chat, global search, history skills, activity, UI inspection, model config and CLI suites. Verify: every focused run exits 0 with zero failures, especially the dictation, computer use and typing suggestion suites, and `MeetingVideoStoreTests`, `MeetingRecordingWriterTests`, `MeetingRecordingTranscriberTests`, `ConfigStoreTests`, `SidebarSectionTests`, `SidebarShortcutTests`, `AppConfigTests`, `MuesliCLITests` and `GlobalSearchTests` appear as passed.
- [x] T052 Run the build and two equal gate runs per `build-template.md`, using the heavy-step semaphore and the provided lane build and gate commands, with `head=` recorded at the top of each log. Compare base and final counts to the expected delta from `PKT/scratch/baseline.txt`. Verify: the build log holds the fork `ok` line and `build exit=0`, both gate logs show zero failures, equal test counts and suite counts at or above the measured post-removal floor, and both end `gate exit=0`.
- [x] T053 Run the four checkers and the strict validator, record evidence in `implementation-summary.md` and ensure `git status` is clean. Verify: `check_catalog_anchors.py` prints `violations=0`, `check_playbook_scenarios.py` prints `violations=0`, `convention_check.py app` prints `violations=0`, `check_readme_images.py --root .` prints `RESULT: PASS`, `bash /Users/michelkerkmeester/MEGA/Development/Skilled/.skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh "<packet>" --strict` prints `RESULT: PASSED`, and `git status --porcelain` prints nothing.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks are marked `[x]` with a Verify result and evidence
- [x] No `[B]` blocked tasks remain
- [x] The inventory register accounts for every matched tracked file with delete, edit or keep and a one-line reason
- [x] Zero-term and type-name sweeps are clean outside the allowed historical records, pending changelog removal note and this packet
- [x] Config migration tests prove removed keys drop and unrelated keys survive, sidebar order migration proves every other saved entry is kept, and dictation, computer use and typing suggestion suites pass
- [x] Build, two equal gate runs, fixture render with `check_set.py` PASS, four checkers and strict validation pass
- [x] Manual checks in the running app remain listed as operator items and are never ticked by the planning or build lane
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Inventory**: See `inventory.md`
- **Acceptance Criteria**: See `acceptance-criteria.md`
- **Implementation Summary**: See `implementation-summary.md`
- **Checklist**: See `checklist.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |

A blocked task names its blocker and does not mark `[x]` until its Verify command passes or the operator defers the row. The planning lane marks no build task `[x]`.
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Requirements documented in `spec.md` and `plan.md`, with the complete inventory in `inventory.md`
- [x] CHK-002 [P0] 117 and 118 overlap files named in `plan.md` section 8
- [x] CHK-003 [P1] Base head 67286003 recorded and the expected test delta stated
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Shared helper boundary table carries a proving call site for every kept helper
- [x] CHK-011 [P1] No plan step adds a native dropdown, raw token value, network call, push, reset --hard or branch
- [x] CHK-012 [P0] Build lane convention checker reports `violations=0` after source and doc edits
- [x] CHK-013 [P1] Code comments explain the durable why and name no packet, task or finding id
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Expected test count change states the 22 deleted suites, 18 deleted test files, 3 deleted gated suites holding 47 test declarations and the added migration tests
- [x] CHK-021 [P0] Config migration tests prove removed settings keys drop and unrelated settings, credentials and selections survive
- [x] CHK-022 [P0] Sidebar order migration test proves every other saved entry, including `.insights`, keeps its place
- [x] CHK-023 [P0] Dictation, computer use and typing suggestion suites pass
- [x] CHK-024 [P0] Meeting screen recording, meeting video store, writer, transcriber and channel suites pass
- [x] CHK-025 [P0] Both gate runs pass with zero failures, equal counts and the recorded expected delta
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:fix-completeness -->
## FIX ADDENDUM: FIX COMPLETENESS

- [x] CHK-FIX-001 [P0] Each inventory row names one disposition and the failure class it prevents: stale feature code, shared helper loss, data loss or key loss, stale search or history kind, doc or anchor drift, render drift or lane overlap
- [x] CHK-FIX-002 [P0] Same-class producers searched for literal terms, extended type names and folder names across every tracked file
- [x] CHK-FIX-003 [P0] Consumers inventoried for changed shared types, settings keys, sidebar ids, shortcut assignment, CLI commands, UI destinations, history kinds and search kinds
- [x] CHK-FIX-004 [P0] Zero-term and type-name sweeps executed after the final edit
- [x] CHK-FIX-005 [P1] Matrix axes covered: new install, existing install with old files and tables, locked vault, old saved sidebar order, removed shortcut value, old search rows and unknown future keys
- [x] CHK-FIX-006 [P1] The 117 and 118 landed overlap files were read before editing and their behavior preserved
- [x] CHK-FIX-007 [P1] Evidence is pinned to the build base and final commits in the build summary
<!-- /ANCHOR:fix-completeness -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secrets, real names, meeting titles or email addresses in the packet or fixtures
- [x] CHK-031 [P0] Per the operator decision of 2026-12-20 the first-launch purge permanently deletes only `visual-memory/` and `feedback-captures/` with FileManager removeItem, never the Trash and never a copy or backup first, drops only the removed tables and indexes named in the encoded table, logs only what it removed, never touches another path or table and never fails the launch
- [x] CHK-032 [P0] Entitlements keep their required keys and usage strings are only reworded for surviving users
- [x] CHK-033 [P0] Build lane confirms no network, push, install, app drive or content upload in its commands
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] `spec.md`, `plan.md`, `tasks.md`, `inventory.md` and `acceptance-criteria.md` agree on requirements, inventory counts, shared boundary, data handling and overlap
- [x] CHK-041 [P1] Catalog, playbook, design system, architecture, schema, READMEs, root skill docs and pending changelog updated and checkers at baseline
- [x] CHK-042 [P2] Build lane records manual checks in the running app as operator items
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Packet docs sit only in `specs/system/010-app-fork-improvements/119-remove-time-turner-and-vidshots`
- [x] CHK-051 [P1] Planning scratch and temporary files stay in `PKT/scratch` or outside the tracked tree
- [x] CHK-052 [P1] Build lane ends with a clean working tree and no temporary output tracked
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 18 | 18/18 |
| P1 Items | 11 | 11/11 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-20

Counts cover the priority-tagged CHK rows in this file. The build lane ticked every row on 2026-12-20 with its own evidence: the build log, both gate logs, the checker outputs and the sweeps named in `implementation-summary.md`. The operator manual checks stay operator items under AC-016 and are not ticked here.
<!-- /ANCHOR:summary -->

---

Phase 4 task identifiers T050 to T053 are the verification gate rows. They run after the implementation order T010 to T046 and gate packet closure.
