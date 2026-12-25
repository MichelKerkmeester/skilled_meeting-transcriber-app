---
title: "Skilled Transcriber Native Tests: App Test Suites"
description: "Swift Testing suites for the Skilled Transcriber native app, core and CLI targets."
trigger_phrases:
  - "Skilled Transcriber native tests"
  - "app test suites"
  - "swift testing target"
  - "test folder layout"
version: 1.0.0.0
---

# Skilled Transcriber Native Tests: App Test Suites

---

## 1. OVERVIEW

This folder holds the source files of the SwiftPM test target that the package manifest declares. The target depends on `TranscriberCore`, `TranscriberApp`, `TranscriberCLI`, `TranscriberLLM`, `GemmaAudioEvaluation`, `AudioGraphExceptionBridge`, `AudioGraphTestSupport`, `HeadlessPresentationTestSupport`, `LocalVQEBridge`, `ZIPFoundation` and `MLXNN`. Suites use the Swift Testing framework with `@Suite`, `@Test` and `#expect`.

Files group by feature area. The areas include dictation capture and storage, meeting recording and chat, model backends and downloads, computer use, dictionaries, CloudKit sync and window or settings behavior. `test-credential-vault.swift` supplies shared test vaults and store factories for other suites. Section 3 of the [maintenance README](../../../maintenance/README.md) holds the test gate command.

No test puts a window or panel on the real screen. `HeadlessPresentationTestSupport` takes over `NSWindow` ordering when the bundle loads, with no opt-in, so a controller that orders a notification, an indicator pill or an app window in leaves it off screen while `isVisible` still reports it shown. A test can render a window through `cacheDisplay(in:to:)` but must not rely on it being on screen. A test whose SwiftUI view only answers clicks in a window the WindowServer holds calls `TranscriberHeadlessPresentationOrderInTransparent(window)`, which orders it in with an alpha of 0, as the speaker picker click test does. The [support target README](../headless-presentation-test-support/README.md) holds the details.

---

## 2. KEY FILES

| File | Responsibility |
|---|---|
| `about-acknowledgements-tests.swift` | The About acknowledgements model, its parity with `Package.resolved` and bundled license files, the model terms entry points and the About notices sheet wiring. |
| `activity-list-layout-tests.swift` | The activity feed and the Dictations list: rows and their accessories, the panel actions per kind, the keys against the menus, the stats line, the bar notice and its saved dismissal, and the paste target. |
| `accessibility-permission-guide-tests.swift` | Guide layout, drop policy, copy and retry policy for the accessibility permission guide. |
| `app-scoped-dictation-recorder-tests.swift` | App-scoped dictation recording with a fake streaming recorder and buffer counter. |
| `appearance-effects-tests.swift` | The sounds asked for through `SoundOutput`, and menu bar icon rendering. |
| `support-folder-guard-tests.swift` | The test host stays away from the real library, settings, clipboard, Keychain, login items and speakers. |
| `apple-speech-analyzer-backend-tests.swift` | Apple Speech analyzer backend, preparation order and request counters. |
| `audio-ducking-controller-tests.swift` | Audio ducking with a fake device client for mute and volume calls. |
| `audio-file-import-controller-tests.swift` | Audio file import controller behavior. |
| `audio-graph-exception-bridge-tests.swift` | AVFAudio exception boundary reads and input routing. |
| `audio-queue-input-recorder-tests.swift` | Audio queue input recorder callbacks. |
| `audio-route-classifier-tests.swift` | Audio route classification. |
| `backend-tests.swift` | WhisperKit, FluidAudio, Nemotron, SenseVoice and Gemma backends plus a backend coverage suite. |
| `bodhan-artifact-validation-tests.swift` | Bodhan artifact validation. |
| `bodhan-backend-tests.swift` | Bodhan backend behavior. |
| `bodhan-lifecycle-tests.swift` | Bodhan runtime lifecycle with stub and preview runtimes. |
| `browser-meeting-activity-collector-tests.swift` | Browser meeting activity collection. |
| `buffered-adapter-confidence-tests.swift` | FluidAudio word timing parity and confidence checks. |
| `buffered-dictation-finalizer-tests.swift` | Buffered dictation finalization. |
| `buffered-dictation-preview-delivery-tests.swift` | Buffered dictation preview delivery. |
| `buffered-dictation-recovery-tests.swift` | Buffered dictation recovery. |
| `buffered-live-transcription-policy-tests.swift` | Buffered live transcription policy and backend load recording. |
| `buffered-meeting-partial-engine-tests.swift` | Buffered meeting partial engine updates and decode gating. |
| `buffered-microphone-capture-tests.swift` | Buffered microphone capture and streaming recorder buffers. |
| `buffered-transcription-backend-integration-tests.swift` | Buffered transcription backend integration with smoke output and replay. |
| `buffered-transcription-continuity-tests.swift` | Buffered transcription continuity across invalid windows and PCM inputs. |
| `buffered-transcription-session-tests.swift` | Buffered session windows, previews, cancellation and recovery oracles. |
| `calendar-event-query-tests.swift` | Calendar event queries. |
| `calendar-meetings-tests.swift` | Which calendar meetings are shown and acted on, with named faults and random sequences. |
| `calendar-monitor-lifecycle-tests.swift` | Calendar monitor lifecycle. |
| `calendar-permission-state-tests.swift` | Calendar permission state. |
| `camera-activity-monitor-tests.swift` | Camera activity monitoring with a fake observer. |
| `chat-attachment-tests.swift` | Chat attachments and reply probes. |
| `chat-pdf-processing-tests.swift` | Chat PDF processing and document loop probes. |
| `chat-search-state-shots.swift` | Reference pictures of the states of chat and global search, joined by `state-shot-catalog.swift`. |
| `chatgpt-auth-tests.swift` | ChatGPT authentication. |
| `chatgpt-codex-transport-tests.swift` | ChatGPT Responses transport. |
| `claude-code-summarizer-tests.swift` | Claude Code summarization. |
| `cleanup-formatting-replay-tests.swift` | Cleanup formatting replay. |
| `cleanup-formatting-tests.swift` | Cleanup output keeps lists, paragraphs and layout while filtering cues. |
| `cleanup-mlx-evaluation-tests.swift` | MLX cleanup evaluation, Bodhan decoder smoke and Gemma MTP evaluation. |
| `cleanup-model-update-tests.swift` | Cleanup model updates. |
| `computer-use-action-risk-tests.swift` | The stop before a risky computer use action. |
| `computer-use-executor-tests.swift` | Computer use execution. |
| `computer-use-local-planner-benchmark-tests.swift` | Local computer use planner benchmarks. |
| `computer-use-local-planner-tests.swift` | Local computer use planner. |
| `computer-use-planner-tests.swift` | Tool registry, observation capture, responses, requests, traces, runtime and diagnostics. |
| `computer-use-settings-tests.swift` | Computer use settings definitions, shortcut conflicts and mutations. |
| `config-store-tests.swift` | Config store behavior. |
| `content-privacy-tests.swift` | Privacy sessions, admitted writes and private dictation storage. |
| `contribution-milestone-tests.swift` | Contribution milestone boundaries and stored milestones. |
| `control-center-sensor-attribution-monitor-tests.swift` | Control Center sensor attribution monitoring. |
| `core-audio-system-recorder-tests.swift` | Core Audio system recording. |
| `cotypist-history-tests.swift` | Cotypist history. |
| `cotypist-model-comparison-tests.swift` | Cotypist model comparison. |
| `cotypist-setup-guide-layout-tests.swift` | Cotypist setup guide layout. |
| `cotypist-shaper-tests.swift` | Cotypist text shaping. |
| `credential-migration-tests.swift` | Credential migration. |
| `custom-llm-header-propagation-tests.swift` | Custom LLM header propagation through a URL protocol. |
| `custom-llm-request-headers-tests.swift` | Custom LLM request headers. |
| `custom-llmapi-key-command-tests.swift` | Custom LLM API key resolution. |
| `custom-meeting-template-codec-tests.swift` | Custom meeting template encoding and decoding. |
| `custom-word-corpus-tests.swift` | Custom word corpus statistics and report output. |
| `custom-word-dictionary-tests.swift` | Custom word dictionary. |
| `custom-word-matcher-tests.swift` | Jaro-Winkler matching and custom word application. |
| `custom-word-metadata-tests.swift` | Custom word metadata. |
| `diagnostic-incident-tests.swift` | Diagnostic incidents and reporting. |
| `diarizer-runtime-policy-tests.swift` | Diarizer runtime policy, preload diagnostics and coordination. |
| `dictation-app-formatting-tests.swift` | App-specific dictation formatting rules. |
| `dictation-attribution-policy-tests.swift` | Dictation attribution policy. |
| `dictation-audio-graph-exception-tests.swift` | Dictation audio graph startup, recovery and stop cleanup failures. |
| `dictation-audio-route-controller-tests.swift` | Audio route selection for dictation with a fake device inspector. |
| `dictation-audio-session-manager-tests.swift` | Session startup states, capture failures and stale events with fakes. |
| `dictation-backend-preparation-tests.swift` | Dictation backend preparation. |
| `dictation-capture-health-tests.swift` | Dictation capture health with a HAL driver. |
| `dictation-correction-monitor-tests.swift` | Dictation correction monitoring. |
| `dictation-dev-fault-tests.swift` | Dictation development faults. |
| `dictation-paste-spacing-policy-tests.swift` | Dictation paste spacing policy. |
| `dictation-paste-spacing-tests.swift` | Dictation paste spacing. |
| `dictation-recovery-tests.swift` | Dictation recovery and write lock state. |
| `dictation-startup-watchdog-tests.swift` | Startup watchdog with a test scheduler, reports and clock. |
| `dictation-store-tests.swift` | Dictation store persistence, timeline queries, Quill turns and sync reads. |
| `dictation-streaming-recovery-integration-tests.swift` | Streaming recovery pipeline with a test rig, microphone and routing fakes. |
| `dictation-test-lifecycle-tests.swift` | Dictation history clearing and stale failure handling. |
| `dictation-word-analytics-tests.swift` | Dictation word analytics. |
| `folders-command-tests.swift` | Folder commands on synthetic stores: tree lists, checked writes, delete confirmation, order backups and retry, filing rule warnings, notices and the open-app relay. |
| `dictionary-browser-tests.swift` | Dictionary browsing. |
| `drag-hand-cursor-tests.swift` | Open, closed and arrow pointer states, cleanup, one owner, system drag boundaries and the requested grip and heading integrations. |
| `sidebar-name-tip-tests.swift` | When a sidebar name counts as cut, what stands under the whole name and when the pointer has rested on it. |
| `dictionary-correction-detector-tests.swift` | Correction detection, snapshot stabilization, suggestion config and substitution. |
| `dictionary-file-operations-tests.swift` | Dictionary file operations. |
| `dictionary-suggestion-prompt-controller-tests.swift` | Dictionary suggestion prompt controller. |
| `disabled-calendar-filter-tests.swift` | Disabled calendar filtering. |
| `fallback-streaming-dictation-recorder-tests.swift` | Fallback streaming dictation capture with a fake recorder. |
| `feature-tour-tests.swift` | Feature discovery, tour scrolling, version comparison and frame tracking. |
| `filler-word-filter-tests.swift` | Filler word filtering. |
| `floating-state-shots.swift` | Reference pictures of the states of the floating surfaces, joined by `state-shot-catalog.swift`. |
| `fluid-audio-model-load-tests.swift` | FluidAudio model loading. |
| `insights-card-layout-tests.swift` | The editable Insights cards: order, packing, isolated preference stores, undo history, page controls, keyboard and VoiceOver actions. |
| `insights-state-shots.swift` | Reference pictures of the states of Insights, joined by `state-shot-catalog.swift`. |
| `library-state-shots.swift` | Reference pictures of the states of People and the dictionary, joined by `state-shot-catalog.swift`. |
| `meeting-page-state-shots.swift` | Reference pictures of the states of the meeting page, joined by `state-shot-catalog.swift`. |
| `meetings-state-shots.swift` | Reference pictures of the states of the Meetings browser, joined by `state-shot-catalog.swift`. |
| `models-state-shots.swift` | Reference pictures of the states of Models, joined by `state-shot-catalog.swift`. |
| `notes-state-shots.swift` | Reference pictures of the states of the notes editor, joined by `state-shot-catalog.swift`. |
| `query-plan-tests.swift` | Folder meeting list query plan and chronological index. |
| `gemma-audio-end-to-end-tests.swift` | Gemma audio end to end. |
| `gemma-meeting-chat-tests.swift` | Gemma meeting chat with a native probe. |
| `gemma-native-audio-tests.swift` | Gemma native audio. |
| `global-search-layout-tests.swift` | The global search panel: the scope menu order and its request, the one-line rows, the count line, the panel actions, the keys and that no panel key belongs to a menu item. |
| `global-search-presentation-tests.swift` | Global search presentation. |
| `global-search-tests.swift` | Global search. |
| `global-search-worker-tests.swift` | Global search worker. |
| `google-calendar-tests.swift` | Google Calendar decoding and video call fixtures. |
| `granola-import-tests.swift` | Granola import. |
| `hosted-dictation-policy-tests.swift` | Hosted dictation fallback and activation policy with the OpenAI provider. |
| `hotkey-shortcut-recorder-tests.swift` | Hotkey shortcut recording. |
| `icloud-sync-callback-deadline-tests.swift` | iCloud sync callback deadlines and bridge working copies. |
| `insights-tests.swift` | Local insights snapshots and code-switch metrics. |
| `interaction-permission-monitor-tests.swift` | Permission monitoring with reader probes and snapshot delivery. |
| `interactive-audio-session-ownership-tests.swift` | Interactive audio session ownership. |
| `launch-at-login-manager-tests.swift` | Launch at login management with a fake manager. |
| `live-dictation-final-paste-tests.swift` | Live dictation final paste. |
| `live-dictation-keyboard-input-tests.swift` | Live dictation keyboard input. |
| `live-dictation-text-target-tests.swift` | Live dictation text target handling. |
| `llm-generation-limit-tests.swift` | LLM generation limits. |
| `local-chat-tool-tests.swift` | Local chat tools with a tool fixture. |
| `local-storage-usage-tests.swift` | Storage category scans and byte accounting. |
| `log-content-tests.swift` | Log lines that must not hold titles, page addresses or the answer of a service. |
| `med-asr-integration-tests.swift` | MedASR integration with FluidAudio samples. |
| `med-asr-tests.swift` | MedASR preparation, license and signaling. |
| `media-playback-controller-tests.swift` | Media playback control with a fake client. |
| `meeting-audio-recovery-deadlines-tests.swift` | Meeting audio recovery deadlines. |
| `meeting-auto-stop-policy-tests.swift` | Meeting auto-stop policy with an observer rig. |
| `meeting-candidate-resolver-tests.swift` | Meeting candidate resolution and calendar association. |
| `meeting-capture-lifecycle-tests.swift` | Meeting capture lifecycle with buffered and failing recorders. |
| `meeting-capture-shutdown-tests.swift` | Meeting capture shutdown. |
| `meeting-chat-client-tests.swift` | Chat replies, prompts, summaries and titles. |
| `meeting-chat-context-budget-tests.swift` | Chat context budgets and summary context validation. |
| `meeting-chat-exporter-tests.swift` | Meeting chat export. |
| `meeting-chat-history-loading-tests.swift` | Meeting chat history loading. |
| `meeting-chat-native-budget-tests.swift` | Native meeting chat budgets. |
| `meeting-chat-navigation-tests.swift` | Meeting chat navigation. |
| `meeting-chat-notes-action-tests.swift` | Chat notes actions and source grouping. |
| `meeting-chat-presentation-tests.swift` | Chat presentation and undo editing. |
| `meeting-chat-retrieval-tests.swift` | Chat retrieval and coverage tools. |
| `meeting-chat-review-tests.swift` | Chat replies, history, tool presentation, attachments and rolling memory. |
| `meeting-chat-store-tests.swift` | Meeting chat storage. |
| `meeting-contact-identity-tests.swift` | Meeting contact identity. |
| `meeting-contact-resolver-tests.swift` | Contact resolution with a fake reader. |
| `meeting-detail-chrome-tests.swift` | The meeting page chrome: the Return action, the action panel groups per state, the key routing against the menus, the header meta line, the floating composer, the panel state and the list gaps. |
| `meeting-detector-tests.swift` | Meeting detection. |
| `meeting-exporter-tests.swift` | Meeting export. |
| `meeting-follow-up-tests.swift` | Follow-up policy, threads and summary prompts. |
| `meeting-hook-integration-tests.swift` | Meeting hook integration with a dispatcher spy. |
| `meeting-hook-runner-tests.swift` | Meeting hook execution. |
| `meeting-markdown-auto-exporter-tests.swift` | Markdown auto export. |
| `meeting-media-session-tracker-tests.swift` | Meeting media session tracking. |
| `meeting-media-signal-filter-tests.swift` | Meeting media signal filtering. |
| `meeting-mic-health-tracker-tests.swift` | Microphone health tracking. |
| `meeting-mic-recovery-coordinator-tests.swift` | Microphone recovery coordination and recent meeting identity. |
| `meeting-microphone-delivery-tests.swift` | Microphone delivery contracts with producers, queues and AEC. |
| `meeting-mode-switch-clock-tests.swift` | Chunk times, ledger and recording around mode switches and pauses. |
| `meeting-neural-aec-tests.swift` | Neural AEC with a passthrough processor. |
| `meeting-notes-inline-markdown-tests.swift` | Inline Markdown in meeting notes. |
| `meeting-notes-markdown-block-tests.swift` | The shared Markdown block parser of the notes and Chat answers: every block, its edge cases, quotes that hold other blocks, blocks a loose list item holds and their rhythm, the blank lines a loose item drops off the page edge, a list's number column, empty items, a table row with no pipe, table column widths, the widest drawn word as a column's floor, a four column table that fits the list pane, the six heading steps, the Chat link and tag policy that spares code and the source lines of each block. |
| `meeting-notification-controller-tests.swift` | Meeting notification controller, and the proof that the completion notification under the headless guard puts no window on screen. |
| `meeting-participant-store-tests.swift` | Meeting participant storage. |
| `meeting-preview-text-tests.swift` | Meeting preview text. |
| `meeting-prompt-state-machine-tests.swift` | Meeting prompt state machine. |
| `meeting-recording-transcriber-tests.swift` | Meeting recording transcription with a window probe. |
| `meeting-recording-writer-tests.swift` | Meeting recording writes with a subtracting AEC processor. |
| `meeting-resume-policy-tests.swift` | Meeting resume policy. |
| `meeting-session-diagnostics-tests.swift` | Meeting session diagnostics. |
| `meeting-session-title-tests.swift` | Processing stages, session titles and recovery policy. |
| `meeting-signal-refresh-policy-tests.swift` | Signal refresh, monitoring mode and audio attribution. |
| `meeting-streaming-partial-session-tests.swift` | Streaming partial sessions with scripted, delayed and failing engines. |
| `meeting-summary-client-tests.swift` | Summary retries, log categories, output limits, streaming and transcript caps. |
| `meeting-system-audio-watchdog-tests.swift` | Meeting system audio watchdog. |
| `meeting-template-file-operations-tests.swift` | Meeting template file operations with a message box. |
| `meeting-templates-default-fallback-tests.swift` | Default meeting template fallback. |
| `meeting-termination-policy-tests.swift` | Meeting termination policy. |
| `meeting-title-layout-tests.swift` | Meeting title layout. |
| `meeting-page-probe.swift` | Test helper: a hosted meeting page that is pressed, typed in and read through accessibility. |
| `meeting-page-state-shots.swift` | The pictures of the states of a meeting page and its recording. |
| `meeting-transcript-health-monitor-tests.swift` | Transcript health monitoring. |
| `meeting-transcription-selection-observation-tests.swift` | Transcription selection observation. |
| `meeting-video-audio-tests.swift` | Video capture spans, mixing and AEC feedback timing. |
| `meeting-video-store-tests.swift` | Meeting video storage. |
| `meeting-vocabulary-corpus-tests.swift` | Vocabulary corpus apply and live rows. |
| `meeting-vocabulary-tests.swift` | Meeting vocabulary hints and traces. |
| `meetings-activity-tests.swift` | The Meetings activity scope (`MeetingsActivityScopeTests`: the scopes, their store names, the app's first page), the Command-K entries moved from the Timeline (`MeetingsActivityActionTests`: Ask, Show activity, Date range, Open insights) and the Timeline redirects (`TimelineRedirectTests`: a stored or typed name, a saved sidebar order, the View menu, the Insights return). |
| `meetings-list-layout-tests.swift` | The Meetings keyboard list: selection, key routing, menu shortcut collisions, the action panel filter, the Today overview, the bottom edge and the preview copy (`MeetingsPreviewCopyTests`: the summary section, its fallback, the button title and Shift-Command-C). |
| `meetings-navigation-tests.swift` | Meetings navigation, browser logic and participant suggestions. |
| `mic-turn-normalizer-tests.swift` | Microphone turn normalization. |
| `microphone-activity-monitor-tests.swift` | Microphone activity monitoring with a fake observer. |
| `model-download-coordinator-tests.swift` | Model downloads with a URL protocol, trackers and completion flags. |
| `model-library-preparation-tests.swift` | Model library preparation. |
| `models-tests.swift` | Option catalogs, app config, hotkeys, templates, dictation state and summary policy. |
| `bridge-device-identity-tests.swift` | Bridge device identity, app state and refresh policy. |
| `ck-sync-engine-tests.swift` | CloudKit sync engine cycles, pending state and cancellation probes. |
| `cleanup-v2-tests.swift` | Cleanup V2 and managed cleanup V12. |
| `cli-tests.swift` | CLI spec payload, model parity, native routing and error mapping. |
| `color-roles-tests.swift` | Color role tokens. |
| `dark-only-appearance-tests.swift` | Dark-only appearance decoding, the absent theme setting and the role map. |
| `neutral-accent-tests.swift` | The removed accent presets: old configs load and save without the key, no accent setting, and the neutral accent roles. |
| `history-skill-tests.swift` | History skill behavior. |
| `settings-state-shots.swift` | Reference pictures of the states of Settings, joined by `state-shot-catalog.swift`. |
| `setup-sheet-state-shots.swift` | Reference pictures of the states of the first setup and the sheets, joined by `state-shot-catalog.swift`. |
| `state-shot-catalog.swift` | Joins the state pictures of every area for `screenshot-reference-render-tests.swift`. |
| `task-runner-tests.swift` | Shared task execution, chat dependency migration and source deletion. |
| `templates-state-shots.swift` | Reference pictures of the states of Templates, joined by `state-shot-catalog.swift`. |
| `typography-tests.swift` | Typography tokens. |
| `nemotron-streaming-tests.swift` | Streaming dictation control and Nemotron WAV loading with recorder and transcriber fakes. |
| `notch-indicator-tests.swift` | Notch indicator geometry, notices and pointer behavior. |
| `onboarding-flow-tests.swift` | Onboarding eight steps in seven views, resume steps, model gating and completion tabs. |
| `onboarding-progress-tests.swift` | Onboarding progress schema five, step migration, meeting choice and the permission gate. |
| `onboarding-redesign-tests.swift` | Onboarding pure view state: welcome cards, model compare and download formatting, shortcut preview, permission rows, practice phases, finish quick reference and window metrics. |
| `parakeet-model-preparation-tests.swift` | Parakeet model preparation. |
| `paste-controller-tests.swift` | Paste controller behavior. |
| `paste-shortcut-tests.swift` | Paste shortcuts. |
| `pcm-chunk-recorder-tests.swift` | PCM chunk recording. |
| `permission-restart-recovery-tests.swift` | Permission recovery after restart. |
| `phonon25-integration-tests.swift` | Phonon25 integration. |
| `product-analytics-model-tests.swift` | Analytics model catalog privacy. |
| `product-analytics-tests.swift` | Analytics emitter, attempts, consent and finite event fields. |
| `push-to-talk-enablement-policy-tests.swift` | Push-to-talk enablement policy. |
| `qol-tests.swift` | Readiness, token storage, indicator visibility, frame size, chunks, logo and idle state. |
| `quil-transformation-tests.swift` | Quil transformation, availability, direct audio, preview and question probes. |
| `quill-assistant-tests.swift` | Quill assistant. |
| `qwen-mlx-download-tests.swift` | Qwen MLX artifact download and cache reuse. |
| `qwen3-vendor-tests.swift` | Qwen3 vendor, language and language selection. |
| `recording-indicator-style-tests.swift` | Recording indicator style. |
| `recording-ux-tests.swift` | Recording UX with a transcript test view. |
| `route-aware-dictation-recorder-tests.swift` | Route-aware dictation recording with fake child recorders. |
| `route-aware-meeting-mic-recorder-tests.swift` | Route-aware meeting microphone handoff, timeout and live observations. |
| `settings-model-field-tests.swift` | Settings model fields. |
| `settings-permission-refresh-reason-tests.swift` | Settings permission refresh reasons. |
| `shortcut-feature-enablement-policy-tests.swift` | Shortcut feature enablement policy. |
| `shortcuts-table-tests.swift` | The Shortcuts table: every menu key and global shortcut as a row, list keys free of the menu bar, search, the selection kept when the screen clears a search, conflict notes, and Delete to clear and the held modifiers while recording. |
| `shutdown-deadline-tests.swift` | Shutdown deadlines with stuck work. |
| `sidebar-layout-tests.swift` | The sidebar sections and their saved order, drops and moves within a section, the View menu keys behind every hint and the count or key a row shows. |
| `sidebar-section-order-tests.swift` | Whole-section storage, moves, number keys, drop types, menus, VoiceOver and the reference picture states, with isolated preferences and render-state fixtures. |
| `sidebar-state-shots.swift` | The sidebar reference pictures, including Capture first, App first, a section drop mark and Capture first in the rail. |
| `speaker-attribution-tests.swift` | Speaker attribution. |
| `standard-menu-shortcut-tests.swift` | Standard menu shortcuts with a meeting action probe. |
| `streaming-vad-controller-tests.swift` | Streaming VAD boundaries and event scripts. |
| `system-turn-normalizer-tests.swift` | System turn normalization. |
| `test-credential-vault.swift` | Shared test vault and config and ChatGPT factories. |
| `transcript-chat-message-tests.swift` | Transcript chat messages. |
| `transcript-formatter-tests.swift` | Transcript formatting. |
| `transcript-reconciler-tests.swift` | Transcript reconciliation. |
| `transcription-runtime-tests.swift` | Speech segments, inference gating, coordination, language and artifact filtering. |
| `upcoming-meetings-window-tests.swift` | Upcoming meetings window. |
| `update-failure-guidance-tests.swift` | Update failure guidance, action routing and sidebar hit areas. |
| `wav-recording-file-tests.swift` | Live recordings on a full disk: the samples kept, the one report and the capture that goes on. |
| `whisper-preview-presentation-tests.swift` | Whisper preview presentation. |
| `whisper-preview-segment-seeker-tests.swift` | Whisper preview segment seeking. |
| `window-appearance-tests.swift` | Window appearance, sidebar order, layouts and settings editor identity. |

---

## 3. RELATED

- [native README](../../README.md)
- [Headless presentation test support](../headless-presentation-test-support/README.md)
- [Architecture document](../../../ARCHITECTURE.md)
- [maintenance README](../../../maintenance/README.md)
