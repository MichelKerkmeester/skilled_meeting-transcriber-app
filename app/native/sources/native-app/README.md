---
title: "native-app: macOS App Target"
description: "Source folder of the TranscriberApp target, holding app startup, the central controller, feature controllers and the SwiftUI windows."
trigger_phrases:
  - "Skilled Transcriber native app target"
  - "menu bar app startup"
  - "dictation and meeting controllers"
  - "dashboard and settings views"
version: 1.0.0.0
---

# native-app: macOS App Target

---

## 1. OVERVIEW

`native-app/` is the source folder of the `TranscriberApp` target. The package manifest two folders up, `../../Package.swift`, declares that target with the source path `sources/native-app`, declares the bundled resources under `resources/` and lists the package dependencies. The `TranscriberAppShell` executable target depends on this target and calls the `run` method on `TranscriberAppEntry` at launch.

The folder holds the app lifecycle, the `TranscriberController` that coordinates the services, the observable `AppState` and the SwiftUI views that render the dashboard, the dictation and meeting screens and the settings panes. It also holds the local and hosted transcription backends, the meeting chat client and tools, the computer use executor and the CloudKit sync engine. Files import `TranscriberCore` for shared records, configuration and storage.

The shared design system lives under `design-system/`: tokens in `design-system/tokens/` including `MeetingPageMetrics`, atoms, molecules and organisms in tier folders, the shared drag pointer in `design-system/atoms/drag-hand-cursor.swift`, the one shared search highlight in `design-system/molecules/search-highlight.swift`, the meeting page components `TranscriberTimeLink`, `TranscriberDecisionRow`, `TranscriberActionItemRow`, `TranscriberTranscriptTurn`, `TranscriberRecordingBar` and `TranscriberContextRail`, and the canonical style reference in `app/design-system/DESIGN.md` with a pointer at `app/DESIGN.md`. Each component in `app/design-system/components.json` has one folder under `app/design-system/components/<name>/` with its README and relative symlinks to its real Swift source in the tier folder and its dedicated gallery PNG.

First run is `onboarding-window-controller.swift`, `onboarding-view.swift`, `onboarding-flow.swift`, `onboarding-progress.swift` and `onboarding-setup-state.swift`. It opens an 800 by 560 window with the shared `TranscriberSetupSteps` rail and runs eight steps in seven views: Welcome, Speech model, Shortcut, the shared Permissions and Meetings view, Try it, Calendar and Finish.

---

## 2. STARTUP FLOW

`app-entry.swift` holds the code that runs at launch. The shell target calls `run` on `TranscriberAppEntry`, which creates `NSApplication`, assigns `AppDelegate` and enters `NSApplicationMain`.

```text
TranscriberAppShell (executable target)
                  │
                  ▼
┌──────────────────────────────────┐
│ TranscriberAppEntry.run()             │
└─────────────────┬────────────────┘
                  ▼
┌──────────────────────────────────┐
│ AppDelegate                      │
│ applicationDidFinishLaunching    │
└─────────────────┬────────────────┘
                  ▼
┌──────────────────────────────────┐
│ RuntimePaths.resolve()           │
│ AppFonts.registerIfNeeded        │
└─────────────────┬────────────────┘
                  ▼
┌──────────────────────────────────┐
│ TranscriberController(runtime:)       │
│ controller.start()               │
└─────────────────┬────────────────┘
                  ▼
┌──────────────────────────────────┐
│ AppState                         │
└──────────────────────────────────┘
```

`applicationDidFinishLaunching` resolves `RuntimePaths`, registers `AppFonts`, creates a `TranscriberController` with the resolved runtime paths and calls `controller.start()`. It creates a `SPUStandardUpdaterController` only when the bundle sets a nonempty `SUFeedURL`. When `RuntimePaths.resolve()` throws, the delegate shows an alert and calls `ApplicationTermination.request()`. `applicationShouldTerminate` runs `controller.shutdown()` inside `ShutdownDeadline.run(seconds:)` and replies to AppKit from a task.

---

## 3. DIRECTORY TREE

```text
native-app/
+-- app-entry.swift                 # Startup entry from the shell target
+-- app-delegate.swift              # Launch, menus, termination
+-- controller.swift         # Central app controller
+-- app-state.swift                 # Observable view state
+-- config-store.swift              # Config load and save
+-- runtime-paths.swift             # Bundle and dev asset paths
+-- app-fonts.swift                 # Bundled font registration
+-- dashboard-root-view.swift       # Window root and tab switching
+-- dashboard-sidebar-presentation.swift # Responsive sidebar state model
+-- dashboard-sidebar-overlay.swift # Compact sidebar overlay above the detail
+-- overlay-dismiss-layer.swift # Shared outside-click and Escape layer
+-- sidebar-view.swift              # Sidebar sections and rows
+-- settings-view.swift             # Settings panes
+-- meeting-session.swift           # Meeting chunk collection and result
+-- transcription-runtime.swift     # Speech results and coordinator
+-- resources/                      # Bundled app resources
|   +-- fonts/                      # Inter font files
|   `-- licenses/                   # Bundled license texts
`-- README.md
```

The tree shows the main entries. The folder holds more files than it lists.

---

## 4. KEY FILES

| File | Responsibility |
|---|---|
| `app-entry.swift` | Defines `TranscriberAppEntry` with the `run` method. Creates `NSApplication`, installs `AppDelegate` and calls `NSApplicationMain`. |
| `app-delegate.swift` | Defines `AppDelegate`, `SparkleUpdateDelegate` and `UpdateFailureGuidance`. Handles launch, menus, reopen and termination. |
| `controller.swift` | Defines `TranscriberController`. Owns the config store, dictation, meeting recording, hotkey monitors, the floating indicator and the meeting chat coordinator. |
| `app-state.swift` | Defines `AppState` and the navigation enums `DashboardTab`, `SettingsPane`, `ModelsCategory` and `MeetingsNavigationState`. |
| `config-store.swift` | Defines `ConfigStore`. Loads and saves the app configuration and keeps API keys in a `CredentialVault`. |
| `folder-external-change-relay.swift` | Defines `FolderExternalChangeRelay`. Reads the folder order from disk after the content-free CLI notice, refreshes folders and meetings and drops navigation and visible undo that names a deleted folder, without saving the app's older order over the new one. |
| `dictionary-external-change-relay.swift` | Defines `DictionaryExternalChangeRelay`. Subscribes to the dictionary and folder notices and calls both reloads, so the existing app startup and shutdown own both external change paths. |
| `controller+folders.swift` | Adds `reconcileExternalFolderReferences` to `TranscriberController`, dropping selection, browser and page history and visible undo that names a deleted folder. |
| `runtime-paths.swift` | Defines `RuntimePaths.resolve()`. Reads bundle resources or searches parent folders for a development asset root. |
| `app-fonts.swift` | Defines `AppFonts`. Registers the Inter faces from `resources/fonts`, turns on tabular figures and caches `NSFont` instances. |
| `design-system/tokens/palette.swift` | Defines `TranscriberPalette`, the raw values the semantic roles read. |
| `design-system/tokens/theme.swift` | Defines `TranscriberTheme` colors, chart roles and text styles, `TranscriberChartMotion` and `TranscriberChartMetrics` for the bklit chart motion and geometry, plus the one dark appearance name. |
| `design-system/molecules/stat-strip.swift` | Defines `TranscriberStatStrip`, the period cells and the inline All time strip. |
| `flow-layout.swift` | Defines `TranscriberWordFlowLayout`, the wrapping flow layout for word and filter chips. |
| `date-formatting.swift` | Defines `TranscriberDateFormatting`, the shared month, weekday, duration and day text rules. |
| `design-system/organisms/bar-chart.swift` | Defines `TranscriberBarChart` and `TranscriberBarChartLogic`, the shared bar chart with aggregation, domain, ticks, hover and morph. |
| `design-system/organisms/calendar-heatmap.swift` | Defines `TranscriberCalendarHeatmap`, `TranscriberCalendarHeatmapLogic` and `TranscriberCalendarHeatmapLegend`, the numbered calendar heatmap. |
| `page-layout.swift` | Defines `PageTitle`, `PageHeader` and `transcriberPage`, the shared page column. |
| `setting.swift` | Defines `TranscriberSetting` and the `apply` function in `TranscriberSettings`. The apply path checks a selection before the setter runs and verifies the saved value. |
| `settings-definitions.swift` | Adds the `TranscriberSetting` definitions to `TranscriberController` so the settings UI and the voice tools share one catalog. |
| `dashboard-root-view.swift` | Defines `DashboardRootView`. Switches the selected `DashboardTab` into a detail view, keeps the one chat composer and the Meetings action bar along the top of the detail column, and presents the global search overlay, the feature tour overlay and the incident sheet. Also holds `DashboardWindowLayout`, including the compact sidebar breakpoint and detail width math, and `DashboardContentLayout`, which draws the inline sidebar or the compact rail plus overlay. |
| `dashboard-sidebar-presentation.swift` | Defines `DashboardSidebarPresentation`, the one model for the regular or compact sidebar mode, the remembered regular collapse choice and the compact overlay open state, with the style, overlay state, mode and focus target enums, and `DashboardSidebarCommand`, the one Control-Command-S toggle command the View menu, the tooltips and the Command-K panel rows read. It also keeps the folds of the folder tree and the opening hook. `CoveredPageKeyboard` takes the keyboard from a covered page and gives it back. |
| `dashboard-sidebar-overlay.swift` | Defines `DashboardSidebarOverlay` and its metrics: the compact-mode scrim, raised 196 point panel, shadow, slide and fade motion and labelled modal accessibility region. |
| `overlay-dismiss-layer.swift` | Defines `TranscriberOverlayDismissLayer`, `TranscriberOverlayDismissTrigger` and `TranscriberOverlayDismissGeometry`, the reusable dismiss layer for outside clicks and Escape in an in-window overlay. |
| `sidebar-view.swift` | Defines `SidebarView` and `SidebarToggleButton`: the sidebar sections, rows, surface, toggle focus and destination callback in the inline, rail and overlay presentations. |
| `meetings-view.swift` | Defines `MeetingsView`: the merged Meetings browser with its one-row path bar header, search row and scope menu (folders, sources, the activity scopes and People), the gray line of figures with Privacy and the date range, the Up next line, day-grouped rows with avatar stacks, the person filter, detail pane with its Copy summary button, action panel and keys, the meetings column beside an open meeting with its keys and its remembered width, and `MeetingBrowserLogic` for filtering, sorting and day groups. |
| `person-card.swift` | Defines `TranscriberAvatarStack`, `TranscriberPersonTrigger` and `TranscriberPersonCard`: the three-avatar stack with its +N chip that collapses to one count under width pressure, the avatar and chip triggers and the person card with Open in People, Meetings with the person and Rename speaker in the Menu panel. The shared browser metrics live in `design-system/molecules/browser-metrics.swift` (`TranscriberBrowserMetrics`) and the decorative reading variant in `design-system/molecules/avatar-stack-reading.swift`. |
| `activity-feed-view.swift` | Defines `ActivityFeedView`, the Meetings page while its scope is an activity: meetings, dictations, Cotypist runs and Quill conversations in one day-grouped keyboard list with search, origin, app, Privacy and date controls. `MeetingsActivityScope` and `MeetingsActivityActions` in `meetings-list-layout.swift` hold its scopes and its shared Command-K entries. |
| `meeting-page-models.swift` | Defines `MeetingPageLayout`, `MeetingHeaderText`, `MeetingNotesStructure`, `TranscriptFollowingState`, `MeetingProcessingBannerModel`, `RecordingLayoutMode` and `TranscriptSeekRequest`: the pure rules behind the approved meeting page, its notes metadata, following playback, honest processing rows with the pipeline summary state, recording layout and render preview environment. |
| `list-components.swift` | The keyboard list pieces every list screen shares: `TranscriberShortcut`, `TranscriberKeyCap`, `TranscriberListRow`, `TranscriberActionBar` and `TranscriberActionPanel`. |
| `search-bar.swift` | `TranscriberSearchBar` and `TranscriberSearchField`, the one search bar of every list screen, with `TranscriberSearchFieldLogic` for Escape and `TranscriberMatchCount` for the "N matches" accessory. See the API below. |
| `activity-list-layout.swift` | The pure rules of the Meetings activity feed and the Dictations list: their shortcuts, one row per activity, the Return action, the panel actions, the key routing, the gray stats line, the bar notice and the paste to the front app. |
| `activity-list-components.swift` | What the activity feed and the Dictations list share in views: `ActivityListModel` with its key handling, `ActivityRowView`, the details under a row, the action panel overlay, and the statline pieces (`StatlineDateMenu`, `StatlineSwitchStyle`) of the Meetings gray line. |
| `global-search-layout.swift` | The pure rules of the global search panel: `GlobalSearchScope` for the scope menu, `GlobalSearchSort`, one-line rows with their match counts, the count line, the action panel items, the key routing and `GlobalSearchTransition` for the fade. |
| `global-search-panel.swift` | `GlobalSearchPanel` and `GlobalSearchOverlay`, which floats the panel over the dimmed window with an opacity fade, plus `GlobalSearchPresentation` for results, sort and people counts. |
| `sidebar-order.swift` | `SidebarOrder` with the saved row and section tokens, `SidebarSection` with the Library, Capture and App headers, `SidebarShortcuts` with the View menu keys the rows show and the row and whole-section drag, drop, menu and VoiceOver modifiers. Section headings and the folder grip use the shared drag hand, while click-first rows keep the arrow. |
| `list-keyboard.swift` | `TranscriberListSelection`, `TranscriberKeyRouting` and `TranscriberKeyMonitor`: moving a list selection, keeping it through a refresh and taking only the keys no menu item owns. A monitor stands aside while `transcriberKeyMonitorsSuspended` is set under a floating panel or an open sidebar overlay, leaves the list keys to a focused sidebar control and leaves Space to a focused button of the page. |
| `settings-view.swift` | Defines `SettingsView` and the controls for each `SettingsPane`. |
| `settings-page.swift` | Defines `SettingsPageView`, the in-page section navigation, `SettingsTab`, `SettingsSectionHistory` and the settings search. |
| `settings-section-bar.swift` | Defines `SettingsSectionBar` and the preference that carries it: what an open Settings section asks the page to draw in its one bar. |
| `page-history-routing.swift` | Defines `PageHistoryEvent`, `PageHistoryPage` and `PageHistoryRouter` for the mouse back and forward buttons and the trackpad swipe. |
| `meeting-session.swift` | Defines `MeetingChunkCollector`, `MeetingSessionResult` and `MeetingSession`. |
| `meeting-recording-readings.swift` | Defines `MeetingRecordedTime`, the recorded time without its pauses, `MeetingSystemAudioLevel`, the level of the call audio on the microphone's scale, and `MeetingLevelMeter`, the live level that is read only while a view shows it. |
| `wav-recording-file.swift` | Defines `WavRecordingFile`, the one WAV file every live recorder writes through. A write that fails, such as on a full disk, ends the file and never the capture. |
| `meeting-capture-gap.swift` | Defines `MeetingCaptureGap`, which finds the time a source did not deliver from the capture time of its blocks. |
| `meeting-capture-notices.swift` | Defines `MeetingCaptureNotice`, what a running meeting tells the person when a part of its capture is in trouble, and `MeetingRecordingDiskSpace`, the free space check. |
| `meeting-detail-view.swift` | Defines `MeetingDetailView`: the approved meeting page with the path bar, header, player card, Notes and Transcript tabs, context rail, speaker gutter transcript, live recording and processing pages, and the `MeetingPageMetrics` sizing shared with its design-system components like Time Link and Context Rail. |
| `meeting-edits.swift` | Defines `TranscriptEdit`, `MeetingEditSave`, `SupersededMeetingEdit` and `SupersededMeetingEditFile`: the stored text an open edit may replace, what the store answered, the alert that offers typed text that was not saved, and the file `meeting-unsaved-edits.json` beside the library that keeps an open offer for the next start. |
| `meeting-detail-chrome.swift` | The pure rules of the meeting page: its shortcuts, the Return action, the Command-K groups, the key routing and the header crumb and meta line. |
| `meeting-links-line.swift` | The line under a meeting's date: the meeting before and after it, and the related meetings where the page has no rail. |
| `meeting-media-view.swift` | The screen recording of a meeting: the row on the live page, and the row with Show video on a finished one. |
| `meeting-participants-view.swift` | The People sheet of a meeting: everyone in it, Add person and Find participants. |
| `shortcuts-table-layout.swift` | The pure rules of the Shortcuts table: its areas and rows from the global shortcuts, the main menu and the list keys, the search by action, area, scope or key, the selection kept when the screen clears a search, the conflict note of a global shortcut and the column split. |
| `meeting-chat-coordinator.swift` | Defines `MeetingChatWorker` and `MeetingChatCoordinator`. Owns chat sessions, turns and file attachments. |
| `meeting-chat-quote.swift` | Defines `MeetingChatQuote`, the passage of a meeting a question is about, and `NotesAskQuote`, the same as the notes editor hands it over. |
| `transcription-runtime.swift` | Defines `SpeechSegment`, `SpeechTranscriptionResult`, `AppleSpeechUseLifecycle` and `TranscriptionCoordinator`. |
| `models.swift` | Defines `BackendOption` and the language enums used by the model pickers. |
| `computer-use-action-risk.swift` | Defines `ComputerUseActionRisk`, which words, keys and controls stop a computer use run before it acts. |
| `computer-use-executor.swift` | Defines `ComputerUseToolExecutor`, `ComputerUseExecutor` and `ComputerUseExecutionResult`. |
| `icloud-sync-engine.swift` | Defines the iCloud sync result types and `ICloudChangeTokenStore`. |

### Shared search bar

The list screens, the global search panel and its app filter, and the search fields inside Chat and the meetings People directory draw their search with `TranscriberSearchBar` or `TranscriberSearchField`, which compose the shared pieces. The Models page search goes through it as well, from `SettingsPageLayout`. A few search fields still build their own: the action panel's filter and the Shortcuts search are bare `transcriberField`s in their own layouts, and the transcript's find field and the Dictionary search keep a boxed well with `chrome: .search`. Every search field, shared or not, shows focus with its caret alone, with no focus ring, and a convention test fails on a magnifying glass field that would draw one:

```swift
TranscriberSearchBar("Search meetings…", text: $query, isFocused: $queryFocused,
                count: TranscriberMatchCount.total(matchCounts.values),
                accessibilityIdentifier: "meetings.titleFilter") {
    Menu { /* scope choices */ } label: { TranscriberScopeChipLabel(title: "All meetings") }
        .transcriberScopeChip()
}
```

| Parameter | Meaning |
|---|---|
| `placeholder` | The gray prompt of an empty field. |
| `text`, `isFocused` | The query binding and a `FocusState<Bool>.Binding`. |
| `count` | Optional gray text after the field, such as the total from `TranscriberMatchCount.total`. |
| `accessibilityLabel`, `accessibilityIdentifier` | Passed to the native field. |
| `dragsWindow` | False in a sheet or panel, where the bar must not move the window. |
| `onSubmit` | What Return does in the field, such as opening the first match. |
| `onTab` | What Tab and Shift-Tab do, for a floating panel that must keep the keyboard. Omit it to let Tab move focus. |
| trailing builder | The screen's accessory, usually its scope chip. Omit it for none. |

The field is `.transcriberField(..., leadingSymbol: "magnifyingglass", font: 14, chrome: .bare)` inside `.transcriberListSearchBar()`. Focus shows only the caret, with no focus ring and no border. While the field holds text a gray circled x sits at its trailing edge. It empties the query and keeps the caret in the field, so the list shows everything again (`TranscriberSearchFieldLogic.cleared`). Escape empties a field that holds text, and an empty field gives the keyboard back to the list (`TranscriberSearchFieldLogic.escape`). A bar that sits inside another line, such as the Chat page's, uses `TranscriberSearchField` alone. A row that can match more than once ends its accessories with `TranscriberMatchCount.accessory(count)`, which reads "1 match" or "50 matches". Read the counts from the search index (`GlobalSearchWorker.matchSummaries`) for the ids the list shows after its filter and sort, never with a scan per row, and keep the last counts on screen until the new read lands so they do not blink while typing.

The global search panel uses `TranscriberSearchBar` too. It routes the arrows, Return and Escape from its key monitor while the field has the caret, checks `TranscriberSearchFieldLogic.isComposing` first so an input method keeps its keys, and passes `onTab` so Tab never leaves the panel.

### Insights page

`insights-view.swift` holds `InsightsView`, `InsightsPageLogic` and `InsightsMetric`. The page draws one `TranscriberActionBar` with Save image, Ask and Actions, the period pop-up with Refresh and Copy summary, the period `TranscriberStatStrip`, `TranscriberBarChart` Daily activity, `TranscriberCalendarHeatmap` Dictation streaks, the paired `TranscriberListRow` breakdowns with meter accessories, separate word chip rows, the inline All time strip, the collapsed Curiosities row and the privacy note under the last card. The first-dictation state uses the titled `TranscriberNotice` info card. `insights-share-view.swift` holds `InsightsShareContent`, `InsightsShareRenderer` and the PNG file writer for the local Save image export, which ranks meeting types anonymously with no template names.

`insights-layout.swift` adds `InsightsCard`, `InsightsCardLayout`, `InsightsLayoutStore` and `InsightsLayoutSession`. It stores only card names under `insightsCardLayout.v1`, reconciles damaged and older values, packs the standard rows and records one undo step per change or drag. `insights-card-editing.swift` adds `InsightsCardFlowLayout`, `InsightsEditableCard`, the Cards menu rows, the grip and Hide controls, drag and drop marks, keyboard and VoiceOver moves and the Command-Z monitor. The Cards button stays in the Overview row at every width, including the tightest two-line form. Drag offset and pointer hover stay outside `InsightsCardsInputs`, so they do not rebuild the cards. The grip and static heading show an open hand on hover, and the region that started the drag owns the closed hand with the pointer.

---

## 5. RELATED

- [Parent package README](../../README.md)
- [Architecture document](../../../ARCHITECTURE.md)
- Section 3 of the [maintenance README](../../../maintenance/README.md) holds the test gate command.


## Notes block editor

The meeting notes surface and the live and processing My notes panes use the always-editable notes block editor. It runs on one TextKit 2 text view with the lossless `NotesBlockDocument` Markdown model. `NotesBlockPage` in `notes-block-page.swift` takes every typed edit and command into the notes and needs no view, so `scripts/checks/check_notes_page.sh` checks it alone. `NotesEditorLayout` in `notes-editor-layout.swift` holds the pure placement rules for the handle, the chips, the bar and the cards. The surface has a floating bar over a selection, hover and focus block handles, a selection bubble and page actions, with board geometry in `NotesEditorMetrics`. The grip shows an open hand on hover and a closed hand during its own drag, while the plus keeps the arrow.
