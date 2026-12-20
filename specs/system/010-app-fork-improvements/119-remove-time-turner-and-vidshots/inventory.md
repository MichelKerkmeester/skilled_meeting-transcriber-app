---
title: "Inventory: Remove Time Turner and Vidshots"
description: "Complete file and symbol inventory for packet 119 at head 67286003: every tracked file that names Time Turner or Vidshots or their type and folder names, marked delete, edit or keep with the shared-code boundary, user data handling and lane overlap."
trigger_phrases:
  - "time turner and vidshots inventory"
  - "remove time turner inventory"
  - "vidshot removal inventory"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: inventory-core | v1.0 -->
# Inventory: Remove Time Turner and Vidshots

<!-- SPECKIT_LEVEL: 2 -->

This inventory is the working register for packet 119. It was read from the integration head `6728600391cdcdb789e7dc04a81991a834a1176f` on 2026-12-20. Every product file marked delete, edit or keep below is accounted for, and the historical packet records under `specs/system/**` are listed as keep at the end.

## 1. METHOD AND COUNTS

Two searches ran over `git ls-files` at the planning head:

- Literal terms, case-insensitive: `time[ _-]?turner|vidshots?`. This matches the operator terms `time turner`, `timeturner`, `time-turner`, `time_turner` identifiers and `vidshot`. `git grep -ilE 'time[ _-]?turner|vidshots?'` matched 418 tracked files: 122 Swift and 296 other files. Under `app/` alone it matched 226 files: 121 Swift and 105 other files, exactly the scale the brief names. A Python walk of `git ls-files` that also follows the three tracked design-system symlinks reports 421 files (125 Swift).
- Extended type and folder names: `TimeTurner`, `VisualMemory`, `FeedbackCapture`, `Vidshot`, `ScreenHistory`, `ScreenMemory` plus the two literal terms. The union holds 479 tracked files: 298 product files outside `specs/` and 181 historical spec files whose text mentions a removed type or term.

The product set is split into the areas below. It holds 298 text files from the union plus 7 tracked render PNGs whose file names match Time Turner, Vidshots or vidshot-pill, for 305 product rows at the planning head. The build lane reconciliation below adds thirteen product rows and sixteen historical rows, and the table includes them. Files that carry no search term but must change for a complete removal appear in section 2. The 119 packet itself and its own inventory text are the only expected new matches after the work.

| Area | Delete | Edit | Keep | Total |
|------|--------|------|------|-------|
| App Swift sources (muesli-native-app) | 29 | 52 | 1 | 82 |
| App Swift sources (muesli-core) | 7 | 14 | 0 | 21 |
| App Swift sources (muesli-cli) | 2 | 4 | 0 | 6 |
| App tests | 18 | 43 | 0 | 61 |
| App docs (architecture, schema, fork, package) | 0 | 4 | 0 | 4 |
| App design system | 2 | 9 | 2 | 13 |
| App feature catalog | 19 | 25 | 0 | 44 |
| App manual testing playbook | 19 | 18 | 0 | 37 |
| App screenshots, indexes and manifest | 7 | 5 | 0 | 12 |
| App changelog | 0 | 1 | 1 | 2 |
| App scripts, build and CI | 1 | 9 | 0 | 10 |
| Root skill docs and scripts | 1 | 24 | 1 | 26 |
| Historical spec packets (specs/**) | 0 | 0 | 197 | 197 |
| **Total** | **105** | **208** | **202** | **515** |

Reconciled at the build head `aa4664405a5e56ec73efa0e392e1b26592af32dd` on 2026-12-20. The build lane re-ran the searches with the land-check regex `time[ _-]?turner|vidshot|feedback[ _-]?capture|visual[ _-]?memory|screen[ _-]?history`, which is broader than the planning union because it also matches the spaced forms. The literal search matched 437 tracked files, 229 of them under `app/`. The extended union matched 496 tracked files: 299 product files outside `specs/` and 197 historical spec files. 305 product files outside `specs/` and the changelogs matched the land-check regex, and thirteen of them had no row in this register because the planning union did not match their spaced forms or the review fix wave added the match after the planning read. All thirteen are added below as EDIT rows and were edited clean in the build commits, and the area counts above include them.

## 2. RELATED FILES NAMED BY THE PLAN

These tracked files do not match the search terms in their own text but the shared boundary or token cleanup edits, keeps or uses them:

| File | Action | Reason |
|------|--------|--------|
| `app/muesli-native/sources/muesli-native-app/meeting-video-audio.swift` | EDIT | Remove feedback-only appendFeedbackMicrophone, discard(before:) and microphoneEndFrame paths, keep MeetingVideoAudioBuffer meeting mixing. |
| `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-palette.swift` | EDIT | Remove the three feedback annotation palette hexes and their export list entries used only by the deleted Vidshots renderer. |
| `app/design-system/tokens/tokens.json` | EDIT | Remove feedbackBackdrop, feedbackClickBlue and feedbackInkRed tokens after removing their palette constants. |
| `app/muesli-native/tests/muesli-tests/design-token-export-tests.swift` | EDIT | Remove the three feedback token export assertions. |
| `app/muesli-native/tests/muesli-tests/meeting-recording-writer-tests.swift` | EDIT | Remove only the incrementalNarration narration test, keep meeting stop, WAV publication and AEC writer tests. |
| `app/muesli-native/sources/muesli-native-app/screen-context-capture.swift` | KEEP | Shared dictation, Cotypist and meeting context OCR and accessibility capture stays, proof call sites in plan.md. |
| `app/muesli-native/sources/muesli-native-app/cotypist-service.swift` | KEEP | Typing suggestions use DictationContextCapture.capture at lines 313 and 331, untouched. |

## App Swift sources (muesli-native-app)

| File | Action | Reason and symbols |
|------|--------|---------------------|
| `app/muesli-native/sources/muesli-native-app/recording-pause-button.swift` | EDIT | Reword the shared recording control doc comment that named ambient screen history, keep the meeting pause button. |
| `app/muesli-native/sources/muesli-native-app/README.md` | EDIT | Update the module reference: remove Time Turner and Vidshot pages, stores, pill and test rows, rename the shared meeting recording controller. |
| `app/muesli-native/sources/muesli-native-app/activity-feed-view.swift` | EDIT | Remove VidshotsPage, VidshotsPageLogic, TimelineVidshotRow and vidshot row actions, keep ActivityFeedView for meetings, dictations, Cotypist and Quill. |
| `app/muesli-native/sources/muesli-native-app/activity-list-components.swift` | EDIT | Remove .vidshot row actions, copy and delete branches, keep dictation, meeting, Cotypist and Quill rows. |
| `app/muesli-native/sources/muesli-native-app/activity-list-layout.swift` | EDIT | Remove .vidshot kind, row builder, action labels and delete confirmation, keep remaining activity kinds and stats. |
| `app/muesli-native/sources/muesli-native-app/app-state.swift` | EDIT | Remove DashboardTab .timeTurner/.vidshots cases and every Time Turner/Vidshot selection, request and navigation property, keep n117 settings page state. |
| `app/muesli-native/sources/muesli-native-app/chat-history-sql.swift` | EDIT | Remove screens, recaps and vidshots from table lists, descriptions, projections and source validation, keep remaining library tables. |
| `app/muesli-native/sources/muesli-native-app/chat-library-tools.swift` | EDIT | Remove screenHistory, recap and vidshot candidates, handles and evidence, keep other library tools and the renamed shared history cursor. |
| `app/muesli-native/sources/muesli-native-app/dashboard-root-view.swift` | EDIT | Remove .timeTurner and .vidshots switch cases and the bar notice special case, keep n117 Settings page and Insights routes. |
| `app/muesli-native/sources/muesli-native-app/design-system/molecules/muesli-stats-line.swift` | EDIT | Reword MuesliPrivacyLogic explanation and announcement to name Cotypist only, keep shared stats line and privacy control. |
| `app/muesli-native/sources/muesli-native-app/design-system/molecules/vidshot-pill.swift` | DELETE | Delete the Vidshot pill component (FeedbackCapturePillView, FeedbackCapturePillLogic, FeedbackCapturePillState, FeedbackCapturePillMetrics). |
| `app/muesli-native/sources/muesli-native-app/design-system/organisms/sidebar-view.swift` | EDIT | Remove Time Turner/Vidshot row branches, icons and selection handling, preserve the n117 folder tree, Insights row and Settings row. |
| `app/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-theme.swift` | EDIT | Remove the five feedbackCapture* color roles used only by the deleted Vidshots renderer, keep shared roles. |
| `app/muesli-native/sources/muesli-native-app/dictation-row-view.swift` | EDIT | Remove TimelineRowActionButton used only by TimelineVidshotRow, keep dictation rows. |
| `app/muesli-native/sources/muesli-native-app/feature-text-model-selection.swift` | EDIT | Remove AppConfig.timeTurnerGenerationConfig, keep shared text model selection. |
| `app/muesli-native/sources/muesli-native-app/feature-tour-view.swift` | EDIT | Remove timeTurner and vidshot icon branches, keep remaining tour stops. |
| `app/muesli-native/sources/muesli-native-app/feature-tour.swift` | EDIT | Remove Time Turner and Vidshot steps, targets, icons and navigation routes, keep remaining steps. |
| `app/muesli-native/sources/muesli-native-app/feedback-capture-audio-writing.swift` | DELETE | Delete the Vidshot narration audio protocol, MeetingRecordingWriter drops its conformance. |
| `app/muesli-native/sources/muesli-native-app/feedback-capture-controller.swift` | DELETE | Delete the Vidshots capture, annotation and retry controller (FeedbackCaptureController, FeedbackCaptureAttempt, FeedbackCaptureAdmission). |
| `app/muesli-native/sources/muesli-native-app/feedback-capture-finalizer.swift` | DELETE | Delete the Vidshots finalizer, transcription job and delivery (FeedbackCaptureFinalizer, FeedbackCaptureTranscriptionJob, FeedbackCaptureDelivery). |
| `app/muesli-native/sources/muesli-native-app/feedback-capture-ink-overlay.swift` | DELETE | Delete the Vidshots draw overlay (FeedbackCaptureInkOverlay). |
| `app/muesli-native/sources/muesli-native-app/feedback-capture-input-monitor.swift` | DELETE | Delete the Vidshots input monitor and event journal (FeedbackCaptureInputMonitor). |
| `app/muesli-native/sources/muesli-native-app/feedback-capture-picker.swift` | DELETE | Delete the Vidshots window/region picker (FeedbackCapturePicker, FeedbackCaptureSelectionGeometry). |
| `app/muesli-native/sources/muesli-native-app/feedback-capture-renderer.swift` | DELETE | Delete the Vidshots frame, contact sheet and zoom renderer (FeedbackCaptureRenderer). |
| `app/muesli-native/sources/muesli-native-app/feedback-capture-view.swift` | DELETE | Delete the Vidshots detail view (FeedbackCaptureView). |
| `app/muesli-native/sources/muesli-native-app/feedback-capture-window-controller.swift` | DELETE | Delete the Vidshots window controller (FeedbackCaptureWindowController). |
| `app/muesli-native/sources/muesli-native-app/floating-indicator-controller.swift` | EDIT | Remove feedbackCapture panel presentation and FeedbackCapturePillState methods, keep dictation, meeting and Quill indicator states. |
| `app/muesli-native/sources/muesli-native-app/gemma-native-audio-models.swift` | EDIT | Rename the NSError domain "FeedbackCapture" to a neutral Gemma audio domain, keep VAD load behavior. |
| `app/muesli-native/sources/muesli-native-app/global-search-layout.swift` | EDIT | Remove the screenHistory Text only tag branch, keep row layout for remaining kinds. |
| `app/muesli-native/sources/muesli-native-app/global-search-panel.swift` | EDIT | Remove screenHistory/recap/vidshot labels, icons and open actions, keep remaining search kinds and navigation. |
| `app/muesli-native/sources/muesli-native-app/global-search-worker.swift` | EDIT | Remove screenStore, recap validation and capture/recap/vidshot decode cases, keep typed search worker for remaining kinds. |
| `app/muesli-native/sources/muesli-native-app/hotkey-monitor.swift` | EDIT | Remove FeedbackCaptureHotkeyState, release-toggle fields, synchronizeFeedbackCapture and handleFeedbackToggle branches, keep dictation and meeting toggle handling. |
| `app/muesli-native/sources/muesli-native-app/hotkey-shortcut-recorder.swift` | EDIT | Remove the target == .feedbackCapture special case, keep the recorder for surviving shortcuts. |
| `app/muesli-native/sources/muesli-native-app/interaction-permission-monitor.swift` | EDIT | Remove missingForScreenHistory only, keep shared snapshot, permission prompts and FeaturePermission.screenRecording used by meeting screen recording. |
| `app/muesli-native/sources/muesli-native-app/local-storage-usage-view.swift` | EDIT | Remove the feedbackCaptures category row and VidshotIcon branch, keep remaining storage categories. |
| `app/muesli-native/sources/muesli-native-app/meeting-chat-coordinator.swift` | EDIT | Remove the TimeTurnerRecapError catch, keep chat skill errors and chat flow. |
| `app/muesli-native/sources/muesli-native-app/meeting-detail-view.swift` | KEEP | Keeps controller.visualMemory only for meeting screen recording, no edit needed beyond the shared property rename, behavior unchanged. |
| `app/muesli-native/sources/muesli-native-app/meeting-media-view.swift` | EDIT | Update VisualMemoryController/VisualMemoryItem/controller.visualMemory references to the renamed meeting screen recording types, behavior unchanged. |
| `app/muesli-native/sources/muesli-native-app/meeting-recording-transcriber.swift` | EDIT | Remove quietCuts parameter and FeedbackCaptureTranscript.quietCut call, keep RecordingAudioWindowReader for meeting transcription. |
| `app/muesli-native/sources/muesli-native-app/meeting-recording-writer.swift` | EDIT | Drop FeedbackCaptureAudioWriting conformance and narration-only microphone methods, keep meeting recording writer paths. |
| `app/muesli-native/sources/muesli-native-app/meetings-list-layout.swift` | EDIT | Remove the .vidshots activity scope, labels/icons and the Time Turner/Vidshots action-bar special case, keep remaining scopes. |
| `app/muesli-native/sources/muesli-native-app/meetings-view.swift` | EDIT | Remove the meetingSourceReturnsToTimeTurner back label branch, keep meetings navigation and the n118 page header. |
| `app/muesli-native/sources/muesli-native-app/models.swift` | EDIT | Remove feedbackCaptureBackend, feedbackCapture/timeTurner/recap AppConfig fields, coding keys, decoders and timeTurnerRetentionPolicy, keep shared config and surviving hotkeys. |
| `app/muesli-native/sources/muesli-native-app/muesli-controller.swift` | EDIT | Remove storedFeedbackCapture, Vidshot hotkey/menu/notification/shutdown code, ambient Time Turner config, recap clock and reminders, .timeTurner/.vidshots routes and permission restore, keep meeting screen recording. |
| `app/muesli-native/sources/muesli-native-app/muesli-settings-definitions.swift` | EDIT | Remove Time Turner, recap and Vidshot setting definitions and the configureRecapClock call, keep shared and remaining settings. |
| `app/muesli-native/sources/muesli-native-app/muesli-settings-options.swift` | EDIT | Remove Vidshot start/modifier copy and reword microphone and Screen Recording permission explanations, keep Experimental readiness and prerequisite copy. |
| `app/muesli-native/sources/muesli-native-app/new-feature-badge.swift` | EDIT | Remove timeTurner and vidshots cases, keep remaining feature badges. |
| `app/muesli-native/sources/muesli-native-app/notch-indicator-controller.swift` | EDIT | Remove feedbackCapture panel and FeedbackCapturePillView presentation, keep notch indicator states. |
| `app/muesli-native/sources/muesli-native-app/permission-restart-recovery.swift` | EDIT | Remove the PermissionRestartDestination.timeTurnerPermissions case and its screen-history recovery branch, keep shared permission recovery. |
| `app/muesli-native/sources/muesli-native-app/product-analytics.swift` | EDIT | Remove time_turner and recap AnalyticsFeature and AnalyticsValue cases, keep remaining analytics. |
| `app/muesli-native/sources/muesli-native-app/screen-video-recorder.swift` | EDIT | Remove the feedbackCapture initializer flag, fragment interval and feedback audio branches, keep meeting screen recording, AAC and VideoToolbox paths. |
| `app/muesli-native/sources/muesli-native-app/settings-section-list.swift` | EDIT | Remove Vidshot and Time Turner search groups/rows and source references, keep remaining settings search and n117 routes. |
| `app/muesli-native/sources/muesli-native-app/settings-view.swift` | EDIT | Remove the Vidshot Experimental section and TimeTurnerSettingsView, keep Computer Use, Quill and Cotypist sections and n117 page changes. |
| `app/muesli-native/sources/muesli-native-app/shortcut-assignment.swift` | EDIT | Remove the feedbackCapture case, setting ID, label, key path and update dispatch, keep the four surviving global shortcuts. |
| `app/muesli-native/sources/muesli-native-app/shortcut-hotkey-policy.swift` | EDIT | Remove feedbackCaptureHotkeysConflict, validateFeedbackCaptureHotkey and the feedbackCapture case, keep shared conflict logic. |
| `app/muesli-native/sources/muesli-native-app/shortcuts-table-layout.swift` | EDIT | Remove .feedbackCapture table titles/areas/switches/defaults/order and the Time Turner proper name, keep remaining shortcut rows. |
| `app/muesli-native/sources/muesli-native-app/shortcuts-view.swift` | EDIT | Remove enableFeedbackCapture bindings, recording target case, help and reset default logic, keep surviving shortcuts UI. |
| `app/muesli-native/sources/muesli-native-app/sidebar-order.swift` | EDIT | Remove .timeTurner and .vidshots from defaults, SidebarSection.of, labels and icons, keep .insights from n117 and prove saved-order migration in tests. |
| `app/muesli-native/sources/muesli-native-app/status-bar-controller.swift` | EDIT | Remove the Vidshot menu item, Time Turner sections and ambient indicator callbacks, keep meeting recording, dictation, model and status panel content. |
| `app/muesli-native/sources/muesli-native-app/status-panel-menu.swift` | EDIT | Remove timeTurnerSections, vidshotTitle/vidshot content and row insertion rules, keep remaining panels. |
| `app/muesli-native/sources/muesli-native-app/time-turner-daily-schedule.swift` | DELETE | Delete Time Turner recap scheduling types (TimeTurnerDailySchedule, TimeTurnerDailyAttempt). |
| `app/muesli-native/sources/muesli-native-app/time-turner-day-snapshot.swift` | DELETE | Delete Time Turner day snapshot model (TimeTurnerDaySnapshot). |
| `app/muesli-native/sources/muesli-native-app/time-turner-focus-presenter.swift` | DELETE | Delete the Time Turner focus viewer (TimeTurnerFocusPresenter, FocusPanel, backdrop). |
| `app/muesli-native/sources/muesli-native-app/time-turner-icon.swift` | DELETE | Delete the Time Turner mark (TimeTurnerIcon). |
| `app/muesli-native/sources/muesli-native-app/time-turner-page.swift` | DELETE | Delete the Time Turner page, its tabs and its Open insights action (TimeTurnerPage, TimeTurnerPageLogic). |
| `app/muesli-native/sources/muesli-native-app/time-turner-recap-history.swift` | DELETE | Delete Time Turner recap history type aliases. |
| `app/muesli-native/sources/muesli-native-app/time-turner-recap-inputs.swift` | DELETE | Delete the Time Turner recap source preference extension on MuesliHistoryKind. |
| `app/muesli-native/sources/muesli-native-app/time-turner-recap-search.swift` | DELETE | Delete Time Turner recap search (TimeTurnerRecapSearch). |
| `app/muesli-native/sources/muesli-native-app/time-turner-recap-store.swift` | DELETE | Delete the Time Turner recap and to-do store (TimeTurnerRecapStore, SavedTimeTurnerRecap, TimeTurnerRecapSelection, TimeTurnerRetention). |
| `app/muesli-native/sources/muesli-native-app/time-turner-recap-task.swift` | DELETE | Delete the Time Turner recap task tool (TimeTurnerRecapTask). |
| `app/muesli-native/sources/muesli-native-app/time-turner-recap-view.swift` | DELETE | Delete the Time Turner recap view. |
| `app/muesli-native/sources/muesli-native-app/time-turner-recap.swift` | DELETE | Delete the Time Turner recap model, prompt and task context (TimeTurnerRecap, TimeTurnerRecapModel). |
| `app/muesli-native/sources/muesli-native-app/time-turner-settings-view.swift` | DELETE | Delete Time Turner settings and setup sheet views (TimeTurnerSettingsView, TimeTurnerSetupView, TimeTurnerSetupStep). |
| `app/muesli-native/sources/muesli-native-app/time-turner-setup-card.swift` | DELETE | Delete the Time Turner pristine setup card (TimeTurnerSetupCard). |
| `app/muesli-native/sources/muesli-native-app/time-turner-task-reconciliation.swift` | DELETE | Delete Time Turner to-do task reconciliation (TimeTurnerTaskReconciliation). |
| `app/muesli-native/sources/muesli-native-app/time-turner-todos-view.swift` | DELETE | Delete the Time Turner To-dos view and recap schedule settings (TimeTurnerTodosView, RecapScheduleSettings). |
| `app/muesli-native/sources/muesli-native-app/time-turner-view.swift` | DELETE | Delete the Time Turner memory explorer, controls, search and scrub views. |
| `app/muesli-native/sources/muesli-native-app/transcription-runtime.swift` | EDIT | Remove CaptureInference and the transcribeFeedbackCapture extension and FeedbackCaptureTranscriptionJob usage, keep the shared transcription coordinator. |
| `app/muesli-native/sources/muesli-native-app/ui-inspection-server.swift` | EDIT | Remove timeTurner and vidshots inspection screen mappings, keep remaining destinations and n117 Settings page handling. |
| `app/muesli-native/sources/muesli-native-app/vidshot-icon.swift` | DELETE | Delete the Vidshot mark (VidshotIcon). |
| `app/muesli-native/sources/muesli-native-app/visual-memory-controller.swift` | EDIT | Trim to meeting screen recording only, rename to MeetingScreenRecordingController in meeting-screen-recording-controller.swift, drop ambient capture, history, retention, compaction, health and TimeTurnerPauseState, keep MeetingVideoStore and ScreenVideoRecorder meeting path. |
| `app/muesli-native/sources/muesli-native-app/visual-memory-encoding.swift` | DELETE | Delete Time Turner Vision OCR, HEIC encoding and archive compaction (VisualMemoryEncoding). |

## App Swift sources (muesli-core)

| File | Action | Reason and symbols |
|------|--------|---------------------|
| `app/muesli-native/sources/muesli-core/global-search-match-text.swift` | EDIT | Drop the screen history example from the match-marking doc comment, keep the shared search highlight helper. |
| `app/muesli-native/sources/muesli-core/README.md` | EDIT | Update module reference: remove visual-memory and feedback-capture entries and document the renamed meeting video types. |
| `app/muesli-native/sources/muesli-core/dictation-store.swift` | EDIT | Remove FeedbackCaptureStore.migrate call and the vidshots timeline UNION, labels, capture filters and switch cases, keep remaining history and migrations. |
| `app/muesli-native/sources/muesli-core/feedback-capture-context.swift` | DELETE | Delete Vidshots context summary and zoom selector builder (FeedbackCaptureContext). |
| `app/muesli-native/sources/muesli-core/feedback-capture-events.swift` | DELETE | Delete Vidshots event journal codec (FeedbackCaptureEvents). |
| `app/muesli-native/sources/muesli-core/feedback-capture-ink.swift` | DELETE | Delete Vidshots stroke and mark store (FeedbackCaptureInk, FeedbackCaptureDrawModifier, FeedbackCaptureStroke, FeedbackCaptureMark). |
| `app/muesli-native/sources/muesli-core/feedback-capture-manifest.swift` | DELETE | Delete Vidshots manifest, state and record models (FeedbackCaptureManifest, FeedbackCaptureRecord, FeedbackCaptureTarget, FeedbackCaptureState, FeedbackCaptureFailure). |
| `app/muesli-native/sources/muesli-core/feedback-capture-store.swift` | DELETE | Delete the Vidshots bundle store, vidshots migration and rows (FeedbackCaptureStore). |
| `app/muesli-native/sources/muesli-core/feedback-capture-transcript.swift` | DELETE | Delete the Vidshot narration transcript model, remove the quietCut helper with its quietCuts branch. |
| `app/muesli-native/sources/muesli-core/global-search-index.swift` | EDIT | Remove screenHistory/recap/vidshot kinds, sources, exclusions and counts-title case, keep other sources and host the moved GlobalSearchHistoryCursor type. |
| `app/muesli-native/sources/muesli-core/global-search-service.swift` | EDIT | Remove the screenHistory store, VisualMemoryStore reads, recap/screen filters and media availability, keep remaining federated search. |
| `app/muesli-native/sources/muesli-core/local-storage-usage.swift` | EDIT | Remove the .feedbackCaptures category and feedback-captures prefix mapping, keep remaining storage helper categories. |
| `app/muesli-native/sources/muesli-core/meeting-chat-history-dependencies.swift` | EDIT | Remove vidshots and recap dependency rules, keep remaining chat history dependency rules. |
| `app/muesli-native/sources/muesli-core/meeting-video-store.swift` | EDIT | Host shared MeetingVideoClip (same Codable keys as VisualMemoryItem) and ScreenRecordingPauseState, keep meeting video storage, recovery, migration and cleanup. |
| `app/muesli-native/sources/muesli-core/muesli-history-access.swift` | EDIT | Remove VisualMemoryStore captures, screenRoot sampling and the packet captures field, keep history sampling for remaining MuesliHistoryKind sources and the CLI. |
| `app/muesli-native/sources/muesli-core/muesli-history-kind.swift` | EDIT | Remove the .vidshots case, label and recap settingID, keep remaining kinds. |
| `app/muesli-native/sources/muesli-core/muesli-history-reader.swift` | EDIT | Remove the .vidshots query case and recapRevision, keep remaining history kinds and chat validation. |
| `app/muesli-native/sources/muesli-core/muesli-history-skill.swift` | EDIT | Remove screen/time-turner/vidshots instructions and copy from guide and markdown, keep MuesliHistoryTask used by Chat skills. |
| `app/muesli-native/sources/muesli-core/storage-models.swift` | EDIT | Remove TimelineEntry.vidshot case, id, timestamp and FeedbackCaptureRecord reference, keep remaining entries. |
| `app/muesli-native/sources/muesli-core/ui-inspection.swift` | EDIT | Remove timeTurner and vidshots UIInspectionScreen cases and the timeturner parse alias, keep remaining destinations. |
| `app/muesli-native/sources/muesli-core/visual-memory-store.swift` | DELETE | Delete the Time Turner catalog store and types after moving shared MeetingVideoClip fields, ScreenRecordingPauseState and the history cursor to meeting-video-store.swift and global-search-index.swift. |

## App Swift sources (muesli-cli)

| File | Action | Reason and symbols |
|------|--------|---------------------|
| `app/muesli-native/sources/muesli-cli/README.md` | EDIT | Update the command and module reference for removed time-turner and captures commands and history sources. |
| `app/muesli-native/sources/muesli-cli/captures-command.swift` | DELETE | Delete the Vidshots captures CLI command and its list, get, frames and zoom subcommands. |
| `app/muesli-native/sources/muesli-cli/history-command.swift` | EDIT | Remove screen-root sampling, vidshot/screen-history options and help wording, keep remaining history sample/read sources and skills commands. |
| `app/muesli-native/sources/muesli-cli/muesli-cli.swift` | EDIT | Remove TimeTurnerCommand and CapturesCommand from subcommands and spec output and remove the captures routing comment, keep remaining CLI. |
| `app/muesli-native/sources/muesli-cli/time-turner-command.swift` | DELETE | Delete the Time Turner CLI command and its history, search and get subcommands. |
| `app/muesli-native/sources/muesli-cli/ui-command.swift` | EDIT | Remove time-turner and vidshots from ui navigate usage choices, keep remaining destinations. |

## App tests

| File | Action | Reason and symbols |
|------|--------|---------------------|
| `app/muesli-native/tests/muesli-tests/design-system-baseline.tsv` | EDIT | Drop the baseline rows that named the deleted feedback capture view and vidshot pill sources. |
| `app/muesli-native/tests/muesli-tests/meeting-discard-tests.swift` | EDIT | Remove the feedback capture cleanup assertion from the meeting discard test, keep the meeting cleanup assertions. |
| `app/muesli-native/tests/muesli-tests/README.md` | EDIT | Update suite descriptions: remove deleted Time Turner/Vidshot suites, guard-suite count and shared video store wording. |
| `app/muesli-native/tests/muesli-tests/buffered-microphone-capture-tests.swift` | EDIT | Remove the FeedbackCaptureAttempt fixture case, keep buffered capture tests. |
| `app/muesli-native/tests/muesli-tests/captures-cli-tests.swift` | DELETE | Delete the Vidshot CLI suite (CapturesCLITests, 11 tests). |
| `app/muesli-native/tests/muesli-tests/computer-use-settings-tests.swift` | EDIT | Remove feedbackChordConflicts, recapSourceDefinitions and timeTurnerDeletionPolicy cases and reword permission explanations, keep Computer Use settings tests. |
| `app/muesli-native/tests/muesli-tests/design-review-experimental-tests.swift` | EDIT | Remove TimeTurnerPageLogic and VidshotsPageLogic tests, keep sidebar, empty-state and remaining experimental tests. |
| `app/muesli-native/tests/muesli-tests/design-system-convention-tests.swift` | EDIT | Remove the time-turner- file prefix allowance, keep conventions. |
| `app/muesli-native/tests/muesli-tests/design-system-molecule-tests.swift` | EDIT | Remove TimelineVidshotRow from expected row pages, keep other molecule tests. |
| `app/muesli-native/tests/muesli-tests/feature-tour-tests.swift` | EDIT | Remove Time Turner and Vidshot steps, icons, targets and sidebar order expectations, keep remaining tour tests. |
| `app/muesli-native/tests/muesli-tests/feedback-capture-context-tests.swift` | DELETE | Delete the Vidshot context suite (FeedbackCaptureContextTests, 14 tests). |
| `app/muesli-native/tests/muesli-tests/feedback-capture-events-tests.swift` | DELETE | Delete the Vidshot events suite (FeedbackCaptureEventsTests, 4 tests). |
| `app/muesli-native/tests/muesli-tests/feedback-capture-finalizer-tests.swift` | DELETE | Delete the Vidshot finalizer and context finalization suites (FeedbackCaptureFinalizerTests, FeedbackCaptureContextFinalizerTests, 19 tests). |
| `app/muesli-native/tests/muesli-tests/feedback-capture-ink-export-tests.swift` | DELETE | Delete the Vidshot ink export and input suites (FeedbackCaptureInkExportTests, FeedbackCaptureInkInputTests, 10 tests). |
| `app/muesli-native/tests/muesli-tests/feedback-capture-ink-tests.swift` | DELETE | Delete the Vidshot ink, overlay and persistence suites (FeedbackCaptureInkTests, FeedbackCaptureInkOverlayTests, FeedbackCaptureInkPersistenceTests, 14 tests). |
| `app/muesli-native/tests/muesli-tests/feedback-capture-input-tests.swift` | DELETE | Delete the Vidshot input suite (FeedbackCaptureInputTests, 16 tests). |
| `app/muesli-native/tests/muesli-tests/feedback-capture-lifecycle-tests.swift` | DELETE | Delete the Vidshot lifecycle suite (FeedbackCaptureLifecycleTests, 28 tests). |
| `app/muesli-native/tests/muesli-tests/feedback-capture-pill-tests.swift` | DELETE | Delete the Vidshot pill suite (FeedbackCapturePillTests, 7 tests). |
| `app/muesli-native/tests/muesli-tests/feedback-capture-renderer-tests.swift` | DELETE | Delete the Vidshot renderer suite (FeedbackCaptureRendererTests, 14 tests). |
| `app/muesli-native/tests/muesli-tests/feedback-capture-store-tests.swift` | DELETE | Delete the Vidshot storage suite (FeedbackCaptureStoreTests, 33 tests). |
| `app/muesli-native/tests/muesli-tests/feedback-capture-transcript-tests.swift` | DELETE | Delete the Vidshot narration suite (FeedbackCaptureTranscriptTests, 35 tests). |
| `app/muesli-native/tests/muesli-tests/feedback-window-zoom-tests.swift` | DELETE | Delete the FeedbackCaptureWindowController zoom suite (FeedbackWindowZoomTests, 4 tests). |
| `app/muesli-native/tests/muesli-tests/floating-surfaces-tests.swift` | EDIT | Remove the Vidshot pill source entry and pill tests, keep call notice, Meeting now, notch, recording picker and Quill panel tests. |
| `app/muesli-native/tests/muesli-tests/global-search-layout-tests.swift` | EDIT | Remove the screenHistory text-only fixture case, keep layout tests. |
| `app/muesli-native/tests/muesli-tests/global-search-presentation-tests.swift` | EDIT | Remove recap/screen-history presentation and capture navigation cases, keep remaining search presentation tests. |
| `app/muesli-native/tests/muesli-tests/global-search-tests.swift` | EDIT | Remove time_turner_recaps and VisualMemoryStore screen history cases, keep remaining index and search tests. |
| `app/muesli-native/tests/muesli-tests/global-search-worker-tests.swift` | EDIT | Remove screen catalog and recap worker cases and VisualMemoryStore helpers, keep remaining worker tests. |
| `app/muesli-native/tests/muesli-tests/hotkey-shortcut-recorder-tests.swift` | EDIT | Replace feedbackRequiresLetterChord with surviving shortcut coverage, keep recorder tests. |
| `app/muesli-native/tests/muesli-tests/interaction-permission-monitor-tests.swift` | EDIT | Remove missingForScreenHistory assertions, keep monitor tests. |
| `app/muesli-native/tests/muesli-tests/interactive-audio-session-ownership-tests.swift` | EDIT | Remove the feedbackCapture ownership case, keep dictation, computer use and Quill cases. |
| `app/muesli-native/tests/muesli-tests/item-context-menu-convention-tests.swift` | EDIT | Remove Vidshot row and Time Turner rows convention entries, keep remaining surfaces. |
| `app/muesli-native/tests/muesli-tests/local-storage-usage-tests.swift` | EDIT | Remove the feedback-capture subtree case, keep remaining storage categories. |
| `app/muesli-native/tests/muesli-tests/meeting-templates-page-tests.swift` | EDIT | Update the saved sidebar-order fixture string removing timeTurner and vidshots while keeping other entries, keep page tests (shared with n118). |
| `app/muesli-native/tests/muesli-tests/meeting-video-store-tests.swift` | EDIT | Rename VisualMemoryItem to MeetingVideoClip, drop the .moment fixture and move the ScreenRecordingPauseState test here, keep meeting video storage tests. |
| `app/muesli-native/tests/muesli-tests/meetings-activity-tests.swift` | EDIT | Update scope and option expectations after Vidshots removal, keep remaining activity tests. |
| `app/muesli-native/tests/muesli-tests/meetings-area-design-tests.swift` | EDIT | Remove Vidshot page layout assertions, keep meetings area tests. |
| `app/muesli-native/tests/muesli-tests/meetings-navigation-tests.swift` | EDIT | Rename controller/clip types and adapt the two meeting video independence tests to no Time Turner catalog, keep navigation tests. |
| `app/muesli-native/tests/muesli-tests/models-tests.swift` | EDIT | Remove feedbackCaptureDefaults and feedback admission tests, keep config tests for surviving keys and hotkeys. |
| `app/muesli-native/tests/muesli-tests/muesli-history-skill-tests.swift` | EDIT | Remove the VisualMemory sampling assertions and update MuesliHistoryAccess init, keep remaining history skill tests. |
| `app/muesli-native/tests/muesli-tests/muesli-task-runner-tests.swift` | EDIT | Remove Time Turner recap task, checklist, reconciliation and vidshot SQL history cases, keep shared task runner, skills and template tests. |
| `app/muesli-native/tests/muesli-tests/muesli-zoom-state-global-tests.swift` | EDIT | Remove the FeedbackCapturePillView exempt zoom case, keep remaining surfaces. |
| `app/muesli-native/tests/muesli-tests/native-dropdown-guard-tests.swift` | EDIT | Remove time-turner-recap-view and time-turner-view allowance entries, keep guard. |
| `app/muesli-native/tests/muesli-tests/paste-shortcut-tests.swift` | EDIT | Remove the .feedbackCapture case from the shortcut target table, keep paste shortcut tests. |
| `app/muesli-native/tests/muesli-tests/people-sidebar-order-tests.swift` | EDIT | Update the saved order string removing timeTurner/vidshots and moved-to target, keep people sidebar order tests. |
| `app/muesli-native/tests/muesli-tests/permission-restart-recovery-tests.swift` | EDIT | Replace .timeTurnerPermissions destination fixtures with a surviving destination, keep recovery tests. |
| `app/muesli-native/tests/muesli-tests/responsive-sidebar-tests.swift` | EDIT | Remove feedbackCapture conflict fixture and SidebarSection .vidshots expectation, keep responsive sidebar tests. |
| `app/muesli-native/tests/muesli-tests/screenshot-reference-render-tests.swift` | EDIT | Remove Time Turner, Vidshots, feedback pill and Vidshot pill render cases/fixtures, retarget the notice blocker sample and shortcuts conflict fixture, keep remaining renders (shared with n117/n118). |
| `app/muesli-native/tests/muesli-tests/settings-review-tests.swift` | EDIT | Remove Vidshot toggle, start grouping and shortcut conflict fixtures, keep settings review tests for surviving features. |
| `app/muesli-native/tests/muesli-tests/settings-section-list-tests.swift` | EDIT | Remove time-turner-settings-view source from heading and label parity, keep remaining settings search tests. |
| `app/muesli-native/tests/muesli-tests/shortcuts-table-tests.swift` | EDIT | Remove feedbackCapture default cap/row/conflict checks and Time Turner area expectation, keep remaining shortcut table tests. |
| `app/muesli-native/tests/muesli-tests/sidebar-layout-tests.swift` | EDIT | Update defaults and sections expectations removing .timeTurner/.vidshots while keeping .insights from n117, add saved-order migration coverage. |
| `app/muesli-native/tests/muesli-tests/status-panel-menu-tests.swift` | EDIT | Remove Time Turner sections and Vidshot placement cases, keep remaining panel tests. |
| `app/muesli-native/tests/muesli-tests/time-turner-focus-zoom-tests.swift` | DELETE | Delete the Time Turner focus zoom suite (TimeTurnerFocusZoomTests, 5 tests). |
| `app/muesli-native/tests/muesli-tests/time-turner-pause-state-tests.swift` | DELETE | Delete the Time Turner automatic resume suite (TimeTurnerPauseStateTests, 4 tests). |
| `app/muesli-native/tests/muesli-tests/time-turner-recap-source-tests.swift` | DELETE | Delete the Time Turner recap source suite (TimeTurnerRecapSourceTests, 23 tests). |
| `app/muesli-native/tests/muesli-tests/time-turner-recap-tests.swift` | DELETE | Delete the Time Turner daily recap suite (TimeTurnerRecapTests, 29 tests). |
| `app/muesli-native/tests/muesli-tests/ui-inspection-tests.swift` | EDIT | Remove the time turner parse assertion, keep remaining selector and destination tests. |
| `app/muesli-native/tests/muesli-tests/ui-polish-convention-tests.swift` | EDIT | Remove time-turner- filename allowance and comment references, keep conventions. |
| `app/muesli-native/tests/muesli-tests/visual-memory-store-tests.swift` | DELETE | Delete the Local visual evidence store suite (VisualMemoryStoreTests, 27 tests), move meetingResumeDoesNotOverrideExplicitVideoPause to meeting-video-store-tests. |
| `app/muesli-native/tests/muesli-tests/window-appearance-tests.swift` | EDIT | Update sidebar label and order restoration tests for removed tabs and keep Insights, keep appearance tests. |
| `app/muesli-native/tests/muesli-tests/zoom-sheet-fit-tests.swift` | EDIT | Remove Time Turner setup, settings and search sheet entries, keep remaining sheet fits. |

## App docs (architecture, schema, fork, package)

| File | Action | Reason and symbols |
|------|--------|---------------------|
| `app/ARCHITECTURE.md` | EDIT | Remove Vidshot pill, Time Turner/Vidshot page logic and shared privacy copy mentions, update component counts and architecture text for surviving surfaces. |
| `app/database-schema.md` | EDIT | Remove Time Turner observations, daily recaps and Vidshot captures schemas, projections, permissions and privacy mentions, keep remaining schema guidance and note old tables stay unread on disk. |
| `app/fork/README.md` | EDIT | Reword historical fork feature rows that mention Time Turner/Vidshots and update the guard-suite list to the three surviving suites. |
| `app/muesli-native/README.md` | EDIT | Update package target and key-file tables that name TimeTurnerCommand, CapturesCommand and deleted sources. |

## App design system

| File | Action | Reason and symbols |
|------|--------|---------------------|
| `app/design-system/components/action-bar/README.md` | EDIT | Remove Time Turner and Vidshots from the list of pages that use the list style header. |
| `app/design-system/DESIGN.md` | EDIT | Remove Time Turner and Vidshot rules and component sections, reword blocker, empty state, header, privacy and palette copy for surviving features. |
| `app/design-system/README.md` | EDIT | Remove Vidshot pill and Time Turner sections, custom mark, sidebar, privacy, date and feature-tour references, keep shared components. |
| `app/design-system/components.json` | EDIT | Remove the Vidshot pill manifest entry, update Sidebar, List row, Pane header, Stats line and affected component entries. |
| `app/design-system/components/list-row/README.md` | EDIT | Remove the TimelineVidshotRow example, keep list row docs. |
| `app/design-system/components/pane-header/README.md` | EDIT | Remove Vidshots and Time Turner from full-width page header examples, keep pane header docs. |
| `app/design-system/components/sidebar/sidebar-view.swift` | KEEP | Keep tracked symlink to design-system/organisms/sidebar-view.swift, follows the edited shared source. |
| `app/design-system/components/stats-line/README.md` | EDIT | Reword the privacy explanation rule naming Time Turner, keep stats line docs. |
| `app/design-system/components/stats-line/muesli-stats-line.swift` | KEEP | Keep tracked symlink to design-system/molecules/muesli-stats-line.swift, follows the edited shared source. |
| `app/design-system/components/vidshot-pill/README.md` | DELETE | Delete the Vidshot pill component page with the removed component. |
| `app/design-system/components/vidshot-pill/vidshot-pill.swift` | DELETE | Delete the tracked symlink to deleted design-system/molecules/vidshot-pill.swift. |
| `app/design-system/muesli-design-system.html` | EDIT | Remove Vidshot pill card, Time Turner specimens/status rows/sidebar/privacy/feature-tour copy and component links. |
| `app/design-system/styles/mapping.md` | EDIT | Remove the Vidshot capture dot from the Coral Pulse role description, keep role mapping. |

## App feature catalog

| File | Action | Reason and symbols |
|------|--------|---------------------|
| `app/feature-catalog/app-shell/sidebar-order.md` | EDIT | Rewrite the saved-order tabs description after the removed ids left the defaults, re-point shifted anchors. |
| `app/feature-catalog/dictation/indicator-style.md` | EDIT | Update the recording indicator picker rows and re-point shifted anchors after the removal. |
| `app/feature-catalog/meeting-recording/pause-resume-recording.md` | EDIT | Repoint the setMeetingPaused anchor to the renamed controller and drop the removed controller name. |
| `app/feature-catalog/meeting-recording/recording-format.md` | EDIT | Drop the removed narration channel sentence and re-point the shifted writer and settings anchors. |
| `app/feature-catalog/meeting-recording/screen-recording.md` | EDIT | Repoint the requestRecording anchor to the renamed controller and drop the deleted lifecycle test row. |
| `app/feature-catalog/meeting-recording/screen-source-picker.md` | EDIT | Repoint the source picker anchor to the renamed controller. |
| `app/feature-catalog/app-shell/custom-menu-panel.md` | EDIT | Remove Time Turner/Vidshots references, rows, links and stale source anchors, renumber MUE ids contiguously where later ids shift. |
| `app/feature-catalog/app-shell/item-context-menu.md` | EDIT | Remove Time Turner/Vidshots references, rows, links and stale source anchors, renumber MUE ids contiguously where later ids shift. |
| `app/feature-catalog/app-shell/menu-bar-menu.md` | EDIT | Remove Time Turner/Vidshots references, rows, links and stale source anchors, renumber MUE ids contiguously where later ids shift. |
| `app/feature-catalog/app-shell/phosphor-icons.md` | EDIT | Remove Time Turner/Vidshots references, rows, links and stale source anchors, renumber MUE ids contiguously where later ids shift. |
| `app/feature-catalog/app-shell/privacy-mode.md` | EDIT | Remove Time Turner/Vidshots references, rows, links and stale source anchors, renumber MUE ids contiguously where later ids shift. |
| `app/feature-catalog/app-shell/settings-window.md` | EDIT | Remove Time Turner/Vidshots references, rows, links and stale source anchors, renumber MUE ids contiguously where later ids shift. |
| `app/feature-catalog/app-shell/shortcuts-screen.md` | EDIT | Remove Time Turner/Vidshots references, rows, links and stale source anchors, renumber MUE ids contiguously where later ids shift. |
| `app/feature-catalog/app-shell/sidebar.md` | EDIT | Remove Time Turner/Vidshots references, rows, links and stale source anchors, renumber MUE ids contiguously where later ids shift. |
| `app/feature-catalog/app-shell/storage-usage.md` | EDIT | Remove Time Turner/Vidshots references, rows, links and stale source anchors, renumber MUE ids contiguously where later ids shift. |
| `app/feature-catalog/app-shell/zoom.md` | EDIT | Remove Time Turner/Vidshots references, rows, links and stale source anchors, renumber MUE ids contiguously where later ids shift. |
| `app/feature-catalog/command-line/captures-frames.md` | DELETE | Delete the removed Time Turner/Vidshots feature catalog entry and its scenario id. |
| `app/feature-catalog/command-line/captures-get.md` | DELETE | Delete the removed Time Turner/Vidshots feature catalog entry and its scenario id. |
| `app/feature-catalog/command-line/captures-list.md` | DELETE | Delete the removed Time Turner/Vidshots feature catalog entry and its scenario id. |
| `app/feature-catalog/command-line/captures-zoom.md` | DELETE | Delete the removed Time Turner/Vidshots feature catalog entry and its scenario id. |
| `app/feature-catalog/command-line/history-read.md` | EDIT | Remove Time Turner/Vidshots references, rows, links and stale source anchors, renumber MUE ids contiguously where later ids shift. |
| `app/feature-catalog/command-line/history-sample.md` | EDIT | Remove Time Turner/Vidshots references, rows, links and stale source anchors, renumber MUE ids contiguously where later ids shift. |
| `app/feature-catalog/command-line/time-turner-get.md` | DELETE | Delete the removed Time Turner/Vidshots feature catalog entry and its scenario id. |
| `app/feature-catalog/command-line/time-turner-history.md` | DELETE | Delete the removed Time Turner/Vidshots feature catalog entry and its scenario id. |
| `app/feature-catalog/command-line/time-turner-search.md` | DELETE | Delete the removed Time Turner/Vidshots feature catalog entry and its scenario id. |
| `app/feature-catalog/command-line/ui-inspection.md` | EDIT | Remove Time Turner/Vidshots references, rows, links and stale source anchors, renumber MUE ids contiguously where later ids shift. |
| `app/feature-catalog/feature-catalog.md` | EDIT | Remove Time Turner/Vidshots references, rows, links and stale source anchors, renumber MUE ids contiguously where later ids shift. |
| `app/feature-catalog/meeting-chat/chat-tools.md` | EDIT | Remove Time Turner/Vidshots references, rows, links and stale source anchors, renumber MUE ids contiguously where later ids shift. |
| `app/feature-catalog/meetings-library/meeting-media.md` | EDIT | Remove Time Turner/Vidshots references, rows, links and stale source anchors, renumber MUE ids contiguously where later ids shift. |
| `app/feature-catalog/meetings-library/meetings-activity.md` | EDIT | Remove Time Turner/Vidshots references, rows, links and stale source anchors, renumber MUE ids contiguously where later ids shift. |
| `app/feature-catalog/meetings-library/meetings-screen.md` | EDIT | Remove Time Turner/Vidshots references, rows, links and stale source anchors, renumber MUE ids contiguously where later ids shift. |
| `app/feature-catalog/screen-memory/memory-explorer.md` | DELETE | Delete the removed Time Turner/Vidshots feature catalog entry and its scenario id. |
| `app/feature-catalog/screen-memory/recap-schedule.md` | DELETE | Delete the removed Time Turner/Vidshots feature catalog entry and its scenario id. |
| `app/feature-catalog/screen-memory/screen-history-capture.md` | DELETE | Delete the removed Time Turner/Vidshots feature catalog entry and its scenario id. |
| `app/feature-catalog/screen-memory/time-turner-exclusions.md` | DELETE | Delete the removed Time Turner/Vidshots feature catalog entry and its scenario id. |
| `app/feature-catalog/screen-memory/time-turner-recaps.md` | DELETE | Delete the removed Time Turner/Vidshots feature catalog entry and its scenario id. |
| `app/feature-catalog/screen-memory/time-turner-retention.md` | DELETE | Delete the removed Time Turner/Vidshots feature catalog entry and its scenario id. |
| `app/feature-catalog/screen-memory/time-turner-settings.md` | DELETE | Delete the removed Time Turner/Vidshots feature catalog entry and its scenario id. |
| `app/feature-catalog/screen-memory/time-turner-todos.md` | DELETE | Delete the removed Time Turner/Vidshots feature catalog entry and its scenario id. |
| `app/feature-catalog/screen-memory/time-turner.md` | DELETE | Delete the removed Time Turner/Vidshots feature catalog entry and its scenario id. |
| `app/feature-catalog/screen-memory/vidshot-annotation.md` | DELETE | Delete the removed Time Turner/Vidshots feature catalog entry and its scenario id. |
| `app/feature-catalog/screen-memory/vidshot-capture.md` | DELETE | Delete the removed Time Turner/Vidshots feature catalog entry and its scenario id. |
| `app/feature-catalog/screen-memory/vidshot-gallery.md` | DELETE | Delete the removed Time Turner/Vidshots feature catalog entry and its scenario id. |
| `app/feature-catalog/search-and-insights/global-search.md` | EDIT | Remove Time Turner/Vidshots references, rows, links and stale source anchors, renumber MUE ids contiguously where later ids shift. |

## App manual testing playbook

| File | Action | Reason and symbols |
|------|--------|---------------------|
| `app/manual-testing-playbook/search-and-insights/global-search.md` | EDIT | Rewrite the global search scenario after the removed kinds left the panel, re-point shifted anchors. |
| `app/manual-testing-playbook/app-shell/custom-menu-panel.md` | EDIT | Remove Time Turner/Vidshots wording, index rows, links and scenario references, renumber MUE ids contiguously where later ids shift. |
| `app/manual-testing-playbook/app-shell/feature-tour.md` | EDIT | Remove Time Turner/Vidshots wording, index rows, links and scenario references, renumber MUE ids contiguously where later ids shift. |
| `app/manual-testing-playbook/app-shell/phosphor-icons.md` | EDIT | Remove Time Turner/Vidshots wording, index rows, links and scenario references, renumber MUE ids contiguously where later ids shift. |
| `app/manual-testing-playbook/app-shell/privacy-mode.md` | EDIT | Remove Time Turner/Vidshots wording, index rows, links and scenario references, renumber MUE ids contiguously where later ids shift. |
| `app/manual-testing-playbook/app-shell/shortcuts-screen.md` | EDIT | Remove Time Turner/Vidshots wording, index rows, links and scenario references, renumber MUE ids contiguously where later ids shift. |
| `app/manual-testing-playbook/app-shell/sidebar-order.md` | EDIT | Remove Time Turner/Vidshots wording, index rows, links and scenario references, renumber MUE ids contiguously where later ids shift. |
| `app/manual-testing-playbook/app-shell/sidebar.md` | EDIT | Remove Time Turner/Vidshots wording, index rows, links and scenario references, renumber MUE ids contiguously where later ids shift. |
| `app/manual-testing-playbook/app-shell/whats-new.md` | EDIT | Remove Time Turner/Vidshots wording, index rows, links and scenario references, renumber MUE ids contiguously where later ids shift. |
| `app/manual-testing-playbook/command-line/captures-frames.md` | DELETE | Delete the removed Time Turner/Vidshots playbook scenario and its MUE id. |
| `app/manual-testing-playbook/command-line/captures-get.md` | DELETE | Delete the removed Time Turner/Vidshots playbook scenario and its MUE id. |
| `app/manual-testing-playbook/command-line/captures-list.md` | DELETE | Delete the removed Time Turner/Vidshots playbook scenario and its MUE id. |
| `app/manual-testing-playbook/command-line/captures-zoom.md` | DELETE | Delete the removed Time Turner/Vidshots playbook scenario and its MUE id. |
| `app/manual-testing-playbook/command-line/history-read.md` | EDIT | Remove Time Turner/Vidshots wording, index rows, links and scenario references, renumber MUE ids contiguously where later ids shift. |
| `app/manual-testing-playbook/command-line/history-sample.md` | EDIT | Remove Time Turner/Vidshots wording, index rows, links and scenario references, renumber MUE ids contiguously where later ids shift. |
| `app/manual-testing-playbook/command-line/spec.md` | EDIT | Remove Time Turner/Vidshots wording, index rows, links and scenario references, renumber MUE ids contiguously where later ids shift. |
| `app/manual-testing-playbook/command-line/time-turner-get.md` | DELETE | Delete the removed Time Turner/Vidshots playbook scenario and its MUE id. |
| `app/manual-testing-playbook/command-line/time-turner-history.md` | DELETE | Delete the removed Time Turner/Vidshots playbook scenario and its MUE id. |
| `app/manual-testing-playbook/command-line/time-turner-search.md` | DELETE | Delete the removed Time Turner/Vidshots playbook scenario and its MUE id. |
| `app/manual-testing-playbook/computer-use/quill-assistant.md` | EDIT | Remove Time Turner/Vidshots wording, index rows, links and scenario references, renumber MUE ids contiguously where later ids shift. |
| `app/manual-testing-playbook/dictation/indicator-style.md` | EDIT | Remove Time Turner/Vidshots wording, index rows, links and scenario references, renumber MUE ids contiguously where later ids shift. |
| `app/manual-testing-playbook/dictation/notch-indicator.md` | EDIT | Remove Time Turner/Vidshots wording, index rows, links and scenario references, renumber MUE ids contiguously where later ids shift. |
| `app/manual-testing-playbook/manual-testing-playbook.md` | EDIT | Remove Time Turner/Vidshots wording, index rows, links and scenario references, renumber MUE ids contiguously where later ids shift. |
| `app/manual-testing-playbook/meeting-detection/call-end-detection.md` | EDIT | Remove Time Turner/Vidshots wording, index rows, links and scenario references, renumber MUE ids contiguously where later ids shift. |
| `app/manual-testing-playbook/meetings-library/meetings-activity.md` | EDIT | Remove Time Turner/Vidshots wording, index rows, links and scenario references, renumber MUE ids contiguously where later ids shift. |
| `app/manual-testing-playbook/screen-memory/memory-explorer.md` | DELETE | Delete the removed Time Turner/Vidshots playbook scenario and its MUE id. |
| `app/manual-testing-playbook/screen-memory/recap-schedule.md` | DELETE | Delete the removed Time Turner/Vidshots playbook scenario and its MUE id. |
| `app/manual-testing-playbook/screen-memory/screen-history-capture.md` | DELETE | Delete the removed Time Turner/Vidshots playbook scenario and its MUE id. |
| `app/manual-testing-playbook/screen-memory/time-turner-exclusions.md` | DELETE | Delete the removed Time Turner/Vidshots playbook scenario and its MUE id. |
| `app/manual-testing-playbook/screen-memory/time-turner-recaps.md` | DELETE | Delete the removed Time Turner/Vidshots playbook scenario and its MUE id. |
| `app/manual-testing-playbook/screen-memory/time-turner-retention.md` | DELETE | Delete the removed Time Turner/Vidshots playbook scenario and its MUE id. |
| `app/manual-testing-playbook/screen-memory/time-turner-settings.md` | DELETE | Delete the removed Time Turner/Vidshots playbook scenario and its MUE id. |
| `app/manual-testing-playbook/screen-memory/time-turner-todos.md` | DELETE | Delete the removed Time Turner/Vidshots playbook scenario and its MUE id. |
| `app/manual-testing-playbook/screen-memory/time-turner.md` | DELETE | Delete the removed Time Turner/Vidshots playbook scenario and its MUE id. |
| `app/manual-testing-playbook/screen-memory/vidshot-annotation.md` | DELETE | Delete the removed Time Turner/Vidshots playbook scenario and its MUE id. |
| `app/manual-testing-playbook/screen-memory/vidshot-capture.md` | DELETE | Delete the removed Time Turner/Vidshots playbook scenario and its MUE id. |
| `app/manual-testing-playbook/screen-memory/vidshot-gallery.md` | DELETE | Delete the removed Time Turner/Vidshots playbook scenario and its MUE id. |

## App screenshots, indexes and manifest

| File | Action | Reason and symbols |
|------|--------|---------------------|
| `app/assets/screenshots/components/contact-sheet.html` | EDIT | Remove Time Turner/Vidshots rows, tiles and links, refresh index Head/taken and manifest hashes after the full fixture render. |
| `app/assets/screenshots/components/dark/vidshot-pill.png` | DELETE | Delete the Vidshot pill component gallery render. |
| `app/assets/screenshots/components/index.md` | EDIT | Remove Time Turner/Vidshots rows, tiles and links, refresh index Head/taken and manifest hashes after the full fixture render. |
| `app/assets/screenshots/manifest.tsv` | EDIT | Remove Time Turner/Vidshots rows, tiles and links, refresh index Head/taken and manifest hashes after the full fixture render. |
| `app/assets/screenshots/screens/contact-sheet.html` | EDIT | Remove Time Turner/Vidshots rows, tiles and links, refresh index Head/taken and manifest hashes after the full fixture render. |
| `app/assets/screenshots/screens/dark/22c-shortcuts-conflict.png` | DELETE | Delete the Shortcuts conflict render seeded only by the Vidshot shortcut. |
| `app/assets/screenshots/screens/dark/24-time-turner.png` | DELETE | Delete the Time Turner page render. |
| `app/assets/screenshots/screens/dark/25-vidshots.png` | DELETE | Delete the Vidshots page render. |
| `app/assets/screenshots/screens/dark/53-feedback-pill-recording.png` | DELETE | Delete the Vidshot pill recording render. |
| `app/assets/screenshots/screens/dark/54-feedback-pill-ready.png` | DELETE | Delete the Vidshot pill ready render. |
| `app/assets/screenshots/screens/dark/55-feedback-pill-failed.png` | DELETE | Delete the Vidshot pill failed render. |
| `app/assets/screenshots/screens/index.md` | EDIT | Remove Time Turner/Vidshots rows, tiles and links, refresh index Head/taken and manifest hashes after the full fixture render. |

## App changelog

| File | Action | Reason and symbols |
|------|--------|---------------------|
| `app/changelog/v0.1.0.0.md` | KEEP | Released v0.1.0.0 notes keep their historical Time Turner and Vidshots lines. |
| `app/changelog/v0.1.1.0.md` | EDIT | Remove Time Turner/Vidshots notes from the pending version and add the single removal note naming the two data folders and dropped settings keys. |

## App scripts, build and CI

| File | Action | Reason and symbols |
|------|--------|---------------------|
| `app/scripts/README.md` | EDIT | Remove the test_time_turner_cli.py row and update script descriptions. |
| `app/scripts/build_native_app.sh` | EDIT | Reword NSMicrophone and NSScreenCapture usage strings to drop Vidshot narration/recordings, keep the keys for dictation, meetings and meeting screen recording. |
| `app/scripts/diagnose_core_crash.py` | EDIT | Replace the vidshot group with a non-empty surviving core-suite grouping and drop Vidshot interaction text, keep crash isolation. |
| `app/scripts/run_ci_test_shard.sh` | EDIT | Remove the 22 deleted suite filters from the core and dictation shards, keep remaining filters. |
| `app/scripts/test_ci_test_shards.sh` | EDIT | Remove deleted FeedbackCapture suite loop entries and update the serial-shard comment, keep shard assignment checks. |
| `app/scripts/test_diagnose_core_crash.py` | EDIT | Update the fake crash suite and expected diagnostic group names after the group rename, keep the test. |
| `app/scripts/test_meeting_video_encoding.py` | EDIT | Drop feedbackCapture probes and the deleted feedback-capture-audio-writing.swift source inclusion, keep meeting AAC, delayed finalization, first frame and stalled meeting drain probes passing. |
| `app/scripts/test_packaged_cli.sh` | EDIT | Remove the call to deleted test_time_turner_cli.py, keep packaged CLI smoke checks. |
| `app/scripts/test_time_turner_cli.py` | DELETE | Delete the Time Turner CLI test script. |
| `scripts/fork.sh` | EDIT | Remove FeedbackCapturePillTests, FeedbackCaptureTranscriptTests and TimeTurnerFocusZoomTests from TEST_FILTERS, keep surviving suite filters and n117/n118 additions. |

## Root skill docs and scripts

| File | Action | Reason and symbols |
|------|--------|---------------------|
| `references/app/meeting-screen-recording.md` | EDIT | Repoint the controller link and symbols to the renamed meeting screen recording controller. |
| `AGENTS.md` | EDIT | Remove Time Turner from the boundary line, keep iCloud sync off unless the operator says yes. |
| `README.md` | EDIT | Remove the Time Turner screen-capture clause, keep local-first copy. |
| `ROUTER.md` | EDIT | Remove time turner keywords from the HISTORY route description and routing JSON. |
| `SKILL.md` | EDIT | Remove Time Turner/screen history/Vidshot boundary lines, command refusals and status check wording, keep remaining rules. |
| `changelog/v0.1.2.0.md` | KEEP | Released skill changelog v0.1.2.0 keeps its dated Time Turner sentence. |
| `feature-catalog/feature-catalog.md` | EDIT | Remove Time Turner mentions from recap, privacy and command lines, keep catalog. |
| `feature-catalog/improvement/cli-capabilities.md` | EDIT | Remove the time-turner/captures command-list wording, keep CLI reference. |
| `feature-catalog/operations/meeting-recaps.md` | EDIT | Reword the recap feature to drop the Time Turner contrast and off-decision explanation. |
| `feature-catalog/safety/privacy-and-secrets.md` | EDIT | Remove the turn-on-time-turner trigger, settled-decision row and removed scenario link, keep privacy guidance. |
| `local-skills/local-skilled-transcriber/references/testing/gate.md` | EDIT | Update the guard suite list from four to three after FeedbackCaptureTranscriptTests deletion. |
| `manual-testing-playbook/conversations/daily-recap.md` | EDIT | Remove Time Turner wording from the recap conversation, keep the meeting-data recap. |
| `manual-testing-playbook/conversations/status.md` | EDIT | Remove Time Turner from the status escalation wording. |
| `manual-testing-playbook/manual-testing-playbook.md` | EDIT | Remove SAFE-002 and Time Turner wording, update OPS-002 title/index rows and scenario references. |
| `manual-testing-playbook/operations/daily-recap.md` | EDIT | Reword OPS-002 title and body to drop Time Turner. |
| `manual-testing-playbook/operations/open-action-items.md` | EDIT | Reword the OPS-003 note that referenced Time Turner To-dos. |
| `manual-testing-playbook/safety/time-turner-request.md` | DELETE | Delete the SAFE-002 Time Turner request scenario and its settled-decision test. |
| `references/README.md` | EDIT | Reword the recaps reference row to remove the Time Turner contrast. |
| `references/app/history-skills.md` | EDIT | Remove the never-run-time-turner/captures instruction, keep remaining history skill rules. |
| `references/app/meeting-chat-architecture.md` | EDIT | Remove Time Turner OCR, Recap sources, Vidshot narration and screen-history references from architecture notes. |
| `references/cli-capabilities.md` | EDIT | Remove the time-turner and captures command rows and off-by-decision notes. |
| `references/history-and-open-items.md` | EDIT | Update the settled Time Turner decision, open items naming captures and timeline mentions, record the 2026-12-20 removal where appropriate. |
| `references/recaps-and-actions.md` | EDIT | Reword the recap description and body to remove the Time Turner contrast, keep the operator workflow. |
| `references/system-map.md` | EDIT | Remove the Time Turner off row and visual-memory storage row, keep the system map. |
| `references/user-guide.md` | EDIT | Remove screen history/Vidshot mentions from activity and search descriptions, keep guide. |
| `scripts/status.sh` | EDIT | Remove time_turner_enabled extraction and the Time Turner privacy check, keep the iCloud sync off check and other status checks. |

## Historical spec packets (specs/**), all KEEP

The following 197 tracked files under `specs/` mention a removed feature or type as dated evidence. They are historical packet records, not product surfaces, and stay untouched. The build lane reconciliation at head `aa466440` added sixteen rows to the planning count of 181: the 113 loop record and its verify script, five landed 117 packet records and this packet's own nine documents. This packet's own documents are the one spec packet allowed to carry new matches, and the build lane edits them as packet evidence.

| File | Action | Reason and symbols |
|------|--------|---------------------|
| `specs/system/001-muesli-meetings-skill/goal.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/001-muesli-meetings-skill/implementation-summary.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/001-muesli-meetings-skill/spec.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/001-muesli-meetings-skill/tasks.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/002-skill-upgrade-cli-and-workflows/001-cli-capability-reference/goal.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/002-skill-upgrade-cli-and-workflows/001-cli-capability-reference/implementation-summary.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/002-skill-upgrade-cli-and-workflows/001-cli-capability-reference/spec.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/002-skill-upgrade-cli-and-workflows/goal.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/002-skill-upgrade-cli-and-workflows/graph-metadata.json` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/002-skill-upgrade-cli-and-workflows/spec.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/003-library-open-items/graph-metadata.json` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/003-library-open-items/spec.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/007-fork-in-repo-and-repin/implementation-summary.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/007-fork-in-repo-and-repin/tasks.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/003-global-search-terms-cli-search/implementation-summary.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/003-global-search-terms-cli-search/plan.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/003-global-search-terms-cli-search/spec.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/003-global-search-terms-cli-search/tasks.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/013-code-conventions/acceptance-criteria.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/013-code-conventions/plan.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/013-code-conventions/tasks.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/015-file-names/plan.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/016-core-cli-scripts/plan.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/017-app-sources-a-l/plan.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/018-app-sources-m/plan.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/019-app-sources-n-w/decision-record.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/019-app-sources-n-w/implementation-summary.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/019-app-sources-n-w/plan.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/020-test-sources/plan.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/026-conversion-install/decision-record.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/026-conversion-install/tasks.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/030-agent-terminal/002-terminal-screen/spec.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/032-design-pass/acceptance-criteria.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/032-design-pass/decision-record.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/032-design-pass/implementation-summary.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/033-ui-references/ui-improvements-plan.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/033-ui-references/ui-polish-plan.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/035-ui-build/spec.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/035-ui-build/tasks.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/037-screenshot-reference/implementation-summary.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/045-raycast-layout-timeline-dictations/implementation-summary.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/045-raycast-layout-timeline-dictations/spec.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/046-raycast-layout-search-sidebar/implementation-summary.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/047-raycast-layout-fidelity/audit.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/049-raycast-layout-settings-models/graph-metadata.json` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/049-raycast-layout-settings-models/implementation-summary.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/049-raycast-layout-settings-models/plan.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/049-raycast-layout-settings-models/review.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/049-raycast-layout-settings-models/spec.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/049-raycast-layout-settings-models/tasks.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/051-raycast-layout-review-fixes/implementation-summary.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/051-raycast-layout-review-fixes/review.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/052-raycast-layout-user-feedback-1/review.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/053-raycast-background-tint/implementation-summary.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/053-raycast-background-tint/review.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/053-raycast-background-tint/spec.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/061-component-library/goal.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/061-component-library/graph-metadata.json` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/061-component-library/research.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/061-component-library/spec.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/064-meeting-now-overlay/checklist.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/064-meeting-now-overlay/spec.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/069-item-context-menus/acceptance-criteria.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/069-item-context-menus/checklist.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/069-item-context-menus/goal.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/069-item-context-menus/implementation-summary.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/069-item-context-menus/plan.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/069-item-context-menus/scripts/done-check.sh` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/069-item-context-menus/spec.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/069-item-context-menus/tasks.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/072-app-docs-to-skill-references/checklist.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/072-app-docs-to-skill-references/implementation-summary.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/072-app-docs-to-skill-references/plan.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/072-app-docs-to-skill-references/spec.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/072-app-docs-to-skill-references/tasks.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/075-sk-code-alignment/records/python-shell.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/079-public-release-and-licensing/spec.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/082-today-finished-meetings-collapse/spec.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/084-sidebar-shortcut-renumber/spec.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/087-finder-folder-browser/implementation-summary.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/088-dictionary-inline-fields/mockups/option-a-table.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/088-dictionary-inline-fields/mockups/option-b-field-rows.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/088-dictionary-inline-fields/mockups/option-c-cards-switch.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/090-templates-page-refinement/mockups/option-a.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/090-templates-page-refinement/mockups/option-b.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/093-settings-modal/decision.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/093-settings-modal/implementation-summary.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/093-settings-modal/mockups/generate-mockups.py` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/093-settings-modal/mockups/index.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/093-settings-modal/mockups/option-a-window.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/093-settings-modal/mockups/option-b-overlay.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/093-settings-modal/mockups/option-c-sheet.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/093-settings-modal/scripts/done-check.sh` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/093-settings-modal/spec.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/093-settings-modal/tasks.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/094-stop-and-discard-recording/acceptance-criteria.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/094-stop-and-discard-recording/decision.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/094-stop-and-discard-recording/implementation-summary.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/094-stop-and-discard-recording/plan.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/094-stop-and-discard-recording/round-2/02-status-bar-menu.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/094-stop-and-discard-recording/round-2/build/frames.py` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/094-stop-and-discard-recording/round-3/01-meetings-scope-chip.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/094-stop-and-discard-recording/round-3/02-status-bar-submenus.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/094-stop-and-discard-recording/round-3/build/frames.py` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/094-stop-and-discard-recording/round-3/design-system-menu.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/094-stop-and-discard-recording/round-3/inventory.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/094-stop-and-discard-recording/round-3/ordering.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/094-stop-and-discard-recording/round-4/01-status-bar-panel.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/094-stop-and-discard-recording/round-4/04-radio-picker.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/094-stop-and-discard-recording/round-4/build/frames.py` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/094-stop-and-discard-recording/round-4/conversion-map.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/094-stop-and-discard-recording/round-4/menu-panel-v2.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/094-stop-and-discard-recording/scripts/done-check.sh` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/094-stop-and-discard-recording/spec.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/095-phosphor-icons/checklist.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/095-phosphor-icons/decision.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/095-phosphor-icons/goal.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/095-phosphor-icons/implementation-summary.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/095-phosphor-icons/mapping.tsv` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/095-phosphor-icons/scripts/build_mapping.py` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/095-phosphor-icons/scripts/done-check.sh` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/095-phosphor-icons/scripts/render_design_system_icons.py` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/095-phosphor-icons/scripts/render_inventory.py` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/095-phosphor-icons/scripts/render_mockups.swift` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/095-phosphor-icons/spec.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/109-responsive-sidebar-overlay/scripts/done-check.sh` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/112-merged-meetings-browser/mockups/project/Folder.dc.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/112-merged-meetings-browser/mockups/project/Main.dc.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/112-merged-meetings-browser/mockups/project/Narrow.dc.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/112-merged-meetings-browser/scripts/done-check.sh` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/001-meeting-page/mockups/project/Narrow.dc.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/001-meeting-page/mockups/project/Notes.dc.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/001-meeting-page/mockups/project/Processing.dc.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/001-meeting-page/mockups/project/Recording.dc.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/001-meeting-page/mockups/project/Transcript.dc.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/002-insights-bklit-charts/mockups/project/FirstDictation.dc.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/002-insights-bklit-charts/mockups/project/FirstView.dc.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/002-insights-bklit-charts/mockups/project/Narrow.dc.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/002-insights-bklit-charts/mockups/project/Wide.dc.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/003-onboarding/scripts/done-check.sh` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/004-library-pages/scripts/done-check.sh` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces/acceptance-criteria.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces/checklist.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces/description.json` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces/graph-metadata.json` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces/implementation-summary.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces/plan.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces/scripts/done-check.sh` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces/spec.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/006-floating-surfaces/tasks.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/007-sidebar-empty-and-experimental/acceptance-criteria.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/007-sidebar-empty-and-experimental/checklist.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/007-sidebar-empty-and-experimental/description.json` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/007-sidebar-empty-and-experimental/graph-metadata.json` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/007-sidebar-empty-and-experimental/implementation-summary.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/007-sidebar-empty-and-experimental/plan.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/007-sidebar-empty-and-experimental/scripts/done-check.sh` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/007-sidebar-empty-and-experimental/spec.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/007-sidebar-empty-and-experimental/tasks.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/008-meetings-area/acceptance-criteria.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/008-meetings-area/checklist.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/008-meetings-area/implementation-summary.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/008-meetings-area/spec.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/010-settings-shortcuts-models/acceptance-criteria.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/010-settings-shortcuts-models/checklist.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/010-settings-shortcuts-models/plan.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/010-settings-shortcuts-models/scripts/done-check.sh` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/010-settings-shortcuts-models/spec.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/010-settings-shortcuts-models/tasks.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/011-component-library-and-search-highlight/scripts/done-check.sh` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/012-notes-block-editor/mockups/project/Block.dc.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/012-notes-block-editor/mockups/project/Drag.dc.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/012-notes-block-editor/mockups/project/Editor.dc.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/012-notes-block-editor/mockups/project/Narrow.dc.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/012-notes-block-editor/mockups/project/Review.dc.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/012-notes-block-editor/mockups/project/Select.dc.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/012-notes-block-editor/mockups/project/Slash.dc.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/012-notes-block-editor/mockups/project/Tasks.dc.html` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/board-ledger.json` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/115-design-review-wave/spec.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/016-speaker-identification/002-people-page-and-assignment/spec.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/loop.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/113-loop-finish-all-open-and/scripts/verify.sh` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/117-operator-navigation-and-pages/goal.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/117-operator-navigation-and-pages/graph-metadata.json` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/117-operator-navigation-and-pages/implementation-summary.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/117-operator-navigation-and-pages/plan.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/117-operator-navigation-and-pages/spec.md` | KEEP | Historical packet record under specs/system, dated evidence and anchors stay untouched. |
| `specs/system/010-app-fork-improvements/119-remove-time-turner-and-vidshots/acceptance-criteria.md` | KEEP | This packet's own document, edited by the build lane as packet evidence. |
| `specs/system/010-app-fork-improvements/119-remove-time-turner-and-vidshots/checklist.md` | KEEP | This packet's own document, edited by the build lane as packet evidence. |
| `specs/system/010-app-fork-improvements/119-remove-time-turner-and-vidshots/description.json` | KEEP | This packet's own document, edited by the build lane as packet evidence. |
| `specs/system/010-app-fork-improvements/119-remove-time-turner-and-vidshots/graph-metadata.json` | KEEP | This packet's own document, edited by the build lane as packet evidence. |
| `specs/system/010-app-fork-improvements/119-remove-time-turner-and-vidshots/implementation-summary.md` | KEEP | This packet's own document, edited by the build lane as packet evidence. |
| `specs/system/010-app-fork-improvements/119-remove-time-turner-and-vidshots/inventory.md` | KEEP | This packet's own document, edited by the build lane as packet evidence. |
| `specs/system/010-app-fork-improvements/119-remove-time-turner-and-vidshots/plan.md` | KEEP | This packet's own document, edited by the build lane as packet evidence. |
| `specs/system/010-app-fork-improvements/119-remove-time-turner-and-vidshots/spec.md` | KEEP | This packet's own document, edited by the build lane as packet evidence. |
| `specs/system/010-app-fork-improvements/119-remove-time-turner-and-vidshots/tasks.md` | KEEP | This packet's own document, edited by the build lane as packet evidence. |

