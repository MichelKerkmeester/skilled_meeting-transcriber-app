// ───────────────────────────────────────────────────────────────
// MODULE: Settings Section List
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. DESTINATIONS
/// A place in the Settings window: a Settings pane, the Models tab opened on a category, the
/// Shortcuts table or About. Every caller that opens settings names one of these, and the window
/// opens on the tab that holds it.
enum SettingsDestination: Hashable {
    case pane(SettingsPane)
    case models(ModelsCategory)
    case shortcuts
    case about

    var title: String { SettingsTab(self).title }
}

// MARK: - 2. SEARCH INDEX
/// One setting row of a Settings section: the label the page shows, its gray description, and
/// the id of the `MuesliSetting` definition its control draws, whose own label is searched too.
struct SettingsSearchRow: Hashable {
    let title: String
    var detail: String?
    var settingID: String?

    init(_ title: String, detail: String? = nil, setting settingID: String? = nil) {
        self.title = title
        self.detail = detail
        self.settingID = settingID
    }
}

/// One searchable heading of the Settings and Models pages with the setting rows under it.
struct SettingsSearchEntry: Hashable, Identifiable {
    let heading: String
    let destination: SettingsDestination
    var rows: [SettingsSearchRow] = []

    var id: String { "\(destination)|\(heading)" }

    /// The row labels, as the page shows them.
    var keywords: [String] { rows.map(\.title) }

    /// The Settings page scrolls to this heading; a Models category opens at its top.
    var anchor: String? {
        if case .pane = destination { return SettingsSearchIndex.anchor(heading) }
        return nil
    }
}

/// A section a search found: its entry and the rows that matched, in page order. A section whose
/// heading or page matched every word shows all its rows.
struct SettingsSearchSection: Hashable, Identifiable {
    let entry: SettingsSearchEntry
    let rows: [SettingsSearchRow]

    var id: String { entry.id }

    /// How many hits the section adds to its page's count: its rows, or one for a section
    /// without rows.
    var hitCount: Int { max(rows.count, 1) }

    /// The tab and heading a result group is named by. A Models category group names its tab,
    /// and a pane group names the tab then the heading when they differ.
    var pathTitle: String {
        switch entry.destination {
        case .pane:
            SettingsSearchTaxonomy.groupPath(tab: entry.destination.title, heading: entry.heading)
        case .models, .shortcuts, .about:
            entry.destination.title
        }
    }

    /// The group heading a result list prints, such as "Experimental / Quill · 4".
    var groupTitle: String {
        SettingsSearchTaxonomy.groupTitle(path: pathTitle, count: hitCount)
    }
}

/// The naming rule every settings search group shares, so the source path in a heading and the
/// count beside it read the same in settings and shortcut results.
enum SettingsSearchTaxonomy {
    static func groupPath(tab: String, heading: String) -> String {
        let trimmed = heading.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty || trimmed == tab ? tab : "\(tab) / \(trimmed)"
    }

    /// A source group heading names its tab path and the result records under it in `path · N`
    /// form, because the heading counts result rows rather than match occurrences.
    static func groupTitle(path: String, count: Int) -> String {
        "\(path) · \(count)"
    }
}

/// The one header a settings search prints: the query, the total result count, the title Return
/// opens and the Clear hint. The view draws the Return and Escape key caps beside them.
struct SettingsSearchHeader: Equatable {
    let query: String
    let total: Int
    let returnTarget: String?
    let clearHint: String

    init(query: String, total: Int, returnTarget: String?) {
        self.query = query
        self.total = total
        self.returnTarget = returnTarget
        self.clearHint = "Clear"
    }

    /// The header names the query and its result records, such as `7 results for “quill”`, with a
    /// singular form for one hit, because it counts result records rather than match occurrences.
    var title: String {
        "\(total) \(total == 1 ? "result" : "results") for “\(query)”"
    }

    /// The Return action label, or nil when nothing can open.
    var returnLabel: String? {
        guard let returnTarget else { return nil }
        return "Open \(returnTarget)"
    }
}

/// The one recovery a settings search hit shows beside its definition: the actual missing grant
/// in words and the one action that opens the permission it names.
struct SettingsSearchRecovery: Equatable {
    let message: String
    let actionTitle: String
}

/// The readable value and destination a model-bearing search hit exposes in place of a raw
/// repository identifier.
struct SettingsSearchModelValue: Equatable {
    let label: String
    let destinationLabel: String
    let destination: SettingsDestination
}

/// The recovery and model value a settings search hit derives from the setting definition and
/// its live availability, so a search result reads exactly as its tab does.
enum SettingsSearchTopHit {
    static let reviewAccessTitle = MuesliSettingControl.reviewAccessTitle

    /// The recovery pair for a setting whose definition reports an unavailable reason and a
    /// recovery action, or nil when the setting is available or has no recovery.
    @MainActor
    static func recovery(forSettingID settingID: String, definitions: [MuesliSetting],
                         config: AppConfig, permissions: OnboardingPermissionSnapshot? = nil) -> SettingsSearchRecovery? {
        guard let availability = MuesliSettingControl.availability(forSettingID: settingID, definitions: definitions,
                                                                   config: config, permissions: permissions),
              let actionTitle = availability.recoveryTitle else { return nil }
        return SettingsSearchRecovery(message: availability.reason, actionTitle: actionTitle)
    }

    /// The readable model label and the destination the setting definition links to, for a
    /// setting whose value names a model rather than a plain flag.
    static func modelValue(for setting: MuesliSetting, currentLabel: String) -> SettingsSearchModelValue? {
        guard let link = setting.modelLink else { return nil }
        return SettingsSearchModelValue(label: currentLabel,
                                        destinationLabel: link.destinationLabel,
                                        destination: link.destination)
    }
}

/// Row descriptions shared by the Settings page and its search index, so the two always read the same.
enum SettingsRowCopy {
    static let stopRecordingWhenMeetingEnds = "Stops recording when a call ends. Sources with a clear end signal stop at once with Undo. Other sources count down first with Keep recording, and the silence safety net stops a recording that stays quiet."
    static let callEndCountdown = "Seconds to count down before stopping when the call end is not certain."
    static let callEndGrace = "How long the end signal has to hold before the call counts as ended."
    static let callEndMergeFloor = "A next call that starts sooner than this stays in the same recording."
    static let callEndSplitThreshold = "A next call that starts after a gap this long starts a new meeting."
    static let silenceSafetyNet = "Stops the recording after both sides stay quiet for this long when the call end is not certain."
}

enum SettingsSearchIndex {
    static func anchor(_ heading: String) -> String { "settings.section.\(heading)" }

    /// Every heading the Settings panes and Models categories draw, in page order. A test keeps
    /// it in step with the headings and labels in the source.
    static let entries: [SettingsSearchEntry] = [
        .init(heading: "General", destination: .pane(.general), rows: [
            .init("Launch at login", setting: "launch_at_login"),
            .init("Open dashboard on launch", setting: "open_dashboard"),
        ]),
        .init(heading: "iCloud sync", destination: .pane(.general), rows: [
            .init("Sync with iPhone or iPad"),
        ]),
        .init(heading: "Permissions", destination: .pane(.general), rows: [
            .init("Microphone"),
            .init("Accessibility"),
            .init("Input Monitoring"),
            .init("Screen Recording"),
            .init("System Audio"),
            .init("Calendars"),
            .init("Restart \(AppIdentity.displayName)"),
        ]),
        .init(heading: "Local storage", destination: .pane(.general), rows: [
            .init("\(AppIdentity.displayName) data and downloaded models"),
        ]),
        .init(heading: "Data", destination: .pane(.general), rows: [
            .init("Clear dictation history"),
            .init("Clear meeting history"),
        ]),
        .init(heading: "Speech recognition", destination: .pane(.dictation), rows: [
            .init("Provider", setting: "dictation_provider"),
            .init("Watch text appear during hands-free mode", detail: "Preview as you speak; apply enabled cleanup when you stop.", setting: "buffered_live_dictation"),
            .init("Cohere language"),
            .init("Bodhan language"),
            .init("Whisper language"),
            .init("Bodhan output", setting: "bodhan_output"),
            .init("Connection"),
        ]),
        .init(heading: "Transcription", destination: .pane(.dictation), rows: [
            .init("Microphone", detail: "Automatic uses system input, or Mac mic with AirPods.", setting: "dictation_microphone"),
            .init("Dictionary suggestions", detail: "Suggests words from your corrections. Briefly reads focused app text via Accessibility after dictation.", setting: "dictionary_suggestions"),
        ]),
        .init(heading: "Dictation cleanup", destination: .pane(.dictation), rows: [
            .init("AI transcript cleanup", setting: "transcript_cleanup"),
            .init("Cleanup source", setting: "cleanup_source"),
            .init("Cleanup model", setting: "cleanup_on_device_model"),
            .init("Cleanup preset", setting: "cleanup_preset"),
            .init("Cleanup prompt"),
        ]),
        .init(heading: "App formatting", destination: .pane(.dictation)),
        .init(heading: "Advanced", destination: .pane(.dictation), rows: [
            .init("Paste shortcut", detail: "Uses your keyboard layout. Re-record a custom shortcut after changing layouts."),
            .init("Pause media during dictation", setting: "pause_media"),
            .init("Mute system audio during dictation", setting: "mute_audio"),
            .init("App context"),
            .init("Screen OCR context"),
        ]),
        .init(heading: "Transcription", destination: .pane(.meetings), rows: [
            .init("Microphone", detail: "Only affects the app. Changes apply immediately.", setting: "meeting_microphone"),
            .init("Show transcript on hover", detail: "Over the recording pill or notch.", setting: "meeting_hover_transcript"),
            .init("Live transcript model", setting: "live_transcript"),
            .init("Identify in-room speakers", detail: "Speaker playback may cause duplicate labels; headphones help.", setting: "diarize_microphone"),
            .init("Filter speaker bleed from mic lines", detail: "Drops microphone sentences whose words repeat the call audio in the same moment.", setting: "microphone_bleed_filter"),
            .init("Mic bleed overlap threshold", detail: "Share of a sentence's word trigrams that must match the call audio to drop it.", setting: "microphone_bleed_filter_threshold"),
            .init("Remember voices", detail: "Keeps one voice sample per speaker on this Mac to recognize people later.", setting: "speaker_voice_memory"),
            .init("Name speakers automatically", detail: "Applies a name only when a voice clearly matches a known person.", setting: "speaker_auto_naming"),
            .init("Show live speaker names", detail: "Shows a provisional name while the meeting runs.", setting: "speaker_live_names"),
            .init("Final transcript", setting: "meeting_model"),
            .init("Language"),
        ]),
        .init(heading: "Meeting context", destination: .pane(.meetings), rows: [
            .init("Meeting context"),
        ]),
        .init(heading: "Meeting summaries", destination: .pane(.meetings), rows: [
            .init("Summary backend", setting: "summary_source"),
            .init("Custom executable path", detail: "Override the detected Claude Code CLI"),
            .init("Chat default model", detail: "New chats start with this model. Meeting summaries keep the backend above."),
            .init("Output token limit", detail: "No added limit lets the model finish naturally. Provider and model limits still apply.", setting: "summary_output_limit"),
            .init("API Format", setting: "custom_llm_format"),
            .init("Endpoint"),
            .init("API Key Command", detail: "Runs shell code with your permissions before each request. Failures use the saved API key."),
            .init("Headers", detail: "Optional authentication or routing headers."),
        ]),
        .init(heading: "Meeting notes", destination: .pane(.meetings), rows: [
            .init("Default template", setting: "meeting_template"),
            .init("Summary retries", detail: "Retries transient AI failures before saving failed notes."),
            .init("Templates"),
        ]),
        .init(heading: "Recording", destination: .pane(.meetings), rows: [
            .init("Auto-record calendar meetings", setting: "auto_record_meetings"),
            .init("Capture mode", detail: "Live meeting records the call and your mic, In person the mic only. Each meeting can switch on its Today card or while it records.", setting: "meeting_capture_mode"),
            .init("Stop recording when a meeting ends", detail: SettingsRowCopy.stopRecordingWhenMeetingEnds, setting: "meeting_auto_stop"),
            .init("Countdown before stopping", detail: SettingsRowCopy.callEndCountdown, setting: "call_end_countdown_seconds"),
            .init("Silence safety net", detail: SettingsRowCopy.silenceSafetyNet, setting: "call_end_silence_threshold_seconds"),
            .init("Wait before stopping", detail: SettingsRowCopy.callEndGrace, setting: "call_end_grace_seconds"),
            .init("Merge short gaps", detail: SettingsRowCopy.callEndMergeFloor, setting: "call_end_merge_floor_seconds"),
            .init("Start a new meeting after a gap", detail: SettingsRowCopy.callEndSplitThreshold, setting: "call_end_split_threshold_seconds"),
            .init("Save meeting recording", setting: "recording_policy"),
            .init("Recording format", detail: "WAV is lossless and keeps your side and the other side on separate channels. M4A uses less storage.", setting: "recording_format"),
            .init("Re-transcribe after each meeting", detail: "When a meeting ends, the saved recording is transcribed again in full and replaces the live transcript. An edit you make in the meantime is kept.", setting: "auto_full_pass"),
        ]),
        .init(heading: "Auto export", destination: .pane(.meetings), rows: [
            .init("Auto-export meetings", setting: "auto_export_meetings"),
            .init("Destination folder"),
            .init("Content", setting: "export_content"),
            .init("File format", setting: "export_format"),
        ]),
        .init(heading: "Meeting notifications", destination: .pane(.meetings), rows: [
            .init("Scheduled meetings", detail: "For calendar events with a join link.", setting: "meeting_reminders"),
            .init("Reminder timing", setting: "meeting_reminder_time"),
            .init("Meeting overlay", detail: "Covers the app window when a calendar meeting is about to start.", setting: "meeting_now_overlay"),
            .init("Overlay lead time", setting: "meeting_now_lead_time"),
            .init("Default action", setting: "meeting_join_action"),
            .init("Auto-detected meetings", detail: "Detects calls from browser, camera, microphone, or app audio activity.", setting: "meeting_detection"),
        ]),
        .init(heading: "Calendars", destination: .pane(.meetings), rows: [
            .init("Calendar access"),
            .init("Upcoming meetings", detail: "How far ahead to show meetings and check reminders.", setting: "upcoming_meetings"),
            .init("Only show events with a meeting link", setting: "calendar_meeting_links_only"),
        ]),
        .init(heading: "Advanced", destination: .pane(.meetings), rows: [
            .init("Enable post-meeting hook", detail: "Runs your chosen executable with your user permissions after each completed meeting. It receives the meeting ID and completion time as JSON on stdin.", setting: "meeting_hook"),
            .init("Hook script"),
            .init("Timeout"),
        ]),
        .init(heading: "Recording indicator", destination: .pane(.appearance), rows: [
            .init("Keep visible when idle", detail: "When off, appears only during recording and processing.", setting: "show_floating_indicator"),
            .init("Position", setting: "indicator_position"),
            .init("Show keyboard shortcut on hover", setting: "show_hotkey_hover"),
        ]),
        .init(heading: "Appearance", destination: .pane(.appearance), rows: [
            .init("Menu bar icon"),
            .init("Show hotkey in menu bar", setting: "show_hotkey_menu"),
            .init("Play sound effects", setting: "sound"),
            .init("Show next meeting in menu bar", setting: "show_next_meeting"),
        ]),
        .init(heading: "Vidshot", destination: .pane(.experimental), rows: [
            .init("Enable Vidshot", detail: "Record a window or screen region with microphone narration. Captures stay on this Mac.", setting: "feedback_capture"),
            .init("Draw modifier", setting: "feedback_capture_draw_modifier"),
        ]),
        .init(heading: "Time Turner", destination: .pane(.experimental), rows: [
            .init("Screen history", detail: "Searchable snapshots stored on this Mac.", setting: "time_turner_enabled"),
            .init("Capture needs permission"),
            .init("Pause on inactivity", detail: "Pause after 1 minute without keyboard or mouse input. Resume when you return.", setting: "time_turner_pause_on_inactivity"),
            .init("Check screen every", setting: "time_turner_interval"),
            .init("App exclusions"),
            .init("Keep screenshots for", setting: "time_turner_screenshot_retention"),
            .init("Keep searchable history for", setting: "time_turner_history_retention"),
            .init("Screenshot storage budget", setting: "time_turner_budget"),
            .init("Screenshot storage"),
            .init("Available disk space"),
        ]),
        .init(heading: "Computer Use", destination: .pane(.experimental), rows: [
            .init("Enable planner", setting: "cua_planner"),
            .init("Planner backend", setting: "cua_backend"),
            .init("Planner model", setting: "cua_model"),
            .init("Execution timeout", detail: "Limits desktop observation and actions. Model thinking and time spent answering questions are excluded."),
        ]),
        .init(heading: "Quill", destination: .pane(.experimental), rows: [
            .init("Rewrite selected text", detail: "Highlight text to transform it. With no selection, Quill generates and pastes at the cursor.", setting: "quill"),
            .init("Play Quill sounds", setting: "quill_sound"),
            .init("Writing model source", detail: "Shared by Quill and Computer Use writing tasks.", setting: "quill_source"),
            .init("Writing model", setting: "quill_local_model"),
        ]),
        .init(heading: "Cotypist", destination: .pane(.experimental), rows: [
            .init("Typeahead suggestions", setting: "cotypist_enabled"),
            .init("Suggestion length", setting: "cotypist_length"),
            .init("How often to suggest", detail: "Fewer shows only suggestions the model is sure of.", setting: "cotypist_frequency"),
            .init("Pause before completing", setting: "cotypist_word_pause"),
            .init("Finish half-typed words", setting: "cotypist_complete_words"),
            .init("Use on-screen text", detail: "Reads the window around the text field. Off while a meeting records.", setting: "cotypist_screen_context"),
            .init("Quiet in these apps", detail: "Cotypist won't suggest anything in apps you add here."),
        ]),
        .init(heading: "Dictation", destination: .models(.dictation), rows: [
            .init("Parakeet"),
            .init("Whisper"),
        ]),
        .init(heading: "Live meetings", destination: .models(.streaming)),
        .init(heading: "Cleanup", destination: .models(.postProcessing)),
        .init(heading: "Quill", destination: .models(.quill)),
        .init(heading: "Cotypist", destination: .models(.cotypist)),
    ]

    /// The sections that hold every word of the query, in page order, each with only its matching
    /// rows. A row matches on its label, its description, the label of the setting definition it
    /// draws (`settingLabels`, keyed by setting id), its section heading and its page, so
    /// "floating" finds "Keep visible when idle" through "Always show floating indicator".
    /// Hidden headings (Cotypist when it is unavailable) never match.
    static func sections(_ query: String, hiding hidden: Set<String> = [],
                         settingLabels: [String: String] = [:],
                         in entries: [SettingsSearchEntry] = entries) -> [SettingsSearchSection] {
        let words = query.lowercased().split(whereSeparator: \.isWhitespace).map(String.init)
        guard !words.isEmpty else { return [] }
        func hit(_ texts: [String?]) -> Bool {
            let lower = texts.compactMap { $0 }.joined(separator: " ").lowercased()
            return words.allSatisfy { lower.contains($0) }
        }
        return entries.compactMap { entry in
            guard !hidden.contains(entry.heading) else { return nil }
            let context = [entry.heading, entry.destination.title]
            if hit(context) { return SettingsSearchSection(entry: entry, rows: entry.rows) }
            let rows = entry.rows.filter { row in
                hit(context + [row.title, row.detail, row.settingID.flatMap { settingLabels[$0] }])
            }
            return rows.isEmpty ? nil : SettingsSearchSection(entry: entry, rows: rows)
        }
    }

    /// The gray line a result row shows: its description, or the label of the setting definition
    /// it draws when only that label holds a typed word, so the reader sees why the row is listed.
    static func detail(for row: SettingsSearchRow, query: String, settingLabels: [String: String]) -> String? {
        let words = query.lowercased().split(whereSeparator: \.isWhitespace).map(String.init)
        func holds(_ text: String?) -> Bool {
            guard let text = text?.lowercased() else { return false }
            return words.contains { text.contains($0) }
        }
        if holds(row.title) || holds(row.detail) { return row.detail }
        if let label = row.settingID.flatMap({ settingLabels[$0] }), holds(label) { return label }
        return row.detail
    }

    /// Opens a destination in the Settings window: selects its tab, the pane or the Models
    /// category it names, and the heading to scroll to when one is given. The main window's page
    /// never changes, and the window comes forward through the presenter the controller installs.
    @MainActor static func open(_ destination: SettingsDestination, anchor: String? = nil, source: String? = nil,
                                appState: AppState) {
        switch destination {
        case .pane(let pane):
            appState.settingsSearchAnchor = anchor
            appState.selectedSettingsPane = pane
        case .models(let category):
            appState.selectedModelsCategory = category
        case .shortcuts, .about:
            break
        }
        appState.selectedSettingsTab = SettingsTab(destination)
        appState.settingsOpenedFrom = source
        appState.selectedTab = .settings
        appState.settingsPagePresenter?()
    }
}

/// A heading a search opened, keyed with the pane so the scroll waits for that pane to show.
struct SettingsSearchScrollRequest: Equatable {
    let anchor: String?
    let pane: SettingsPane
}

// MARK: - 3. PAGE LAYOUT
/// A page's own search over its own rows, such as the Models page's search of its models.
struct SettingsPageSearch {
    let placeholder: String
    let accessibilityLabel: String
    let identifier: String
    let text: Binding<String>
    /// A scope menu drawn as the chip on the right of the field.
    var scope: AnyView? = nil
}

/// A tab of the Settings window: the form, under the page's own search bar when the page has
/// one. The window's toolbar holds the tabs and the search over every setting, so the page draws
/// no section list and no settings search of its own. Rows inside draw as the form style.
struct SettingsPageLayout<Content: View>: View {
    /// The page's own search, such as the Models page's. Without one the page is the form alone.
    var search: SettingsPageSearch? = nil
    @ViewBuilder let content: Content
    @FocusState private var searchFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            if let search {
                pageSearchRow(search)
            }
            content.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .background(MuesliTheme.backgroundBase)
        .environment(\.settingsGroupStyle, .form)
    }

    /// The page's own search on the shared bar, with its scope chip.
    private func pageSearchRow(_ search: SettingsPageSearch) -> some View {
        MuesliSearchBar(search.placeholder, text: search.text, isFocused: $searchFocused,
                        accessibilityLabel: search.accessibilityLabel, accessibilityIdentifier: search.identifier) {
            if let scope = search.scope {
                scope
            }
        }
    }
}

// MARK: - 4. SEARCH RESULTS
/// What a Settings search shows in place of the form: only the matching rows, each under its
/// heading and page, with the typed words tinted the way search excerpts are. A row found through
/// its setting definition's label shows that label as its gray line. A row whose setting
/// has a definition carries its live control; a click elsewhere on a row opens it on its page.
struct SettingsSearchResults: View {
    let sections: [SettingsSearchSection]
    let query: String
    var settingLabels: [String: String] = [:]
    let controller: MuesliController?
    let onOpen: (SettingsDestination, String?) -> Void
    /// False when a host scrolls the results together with more rows below them.
    var scrolls = true
    /// Empties the query from the no-results state, which is the one action that state offers.
    var onClear: (() -> Void)? = nil
    /// The live permission snapshot the top hit's recovery reads, so a warning names the actual
    /// missing grant rather than three permissions in a trailing block.
    var permissions: OnboardingPermissionSnapshot? = nil
    /// The catalog definitions the search rows and their recovery slots read.
    var definitions: [MuesliSetting] = []
    /// The config the definitions snapshot reads for their live availability.
    var config: AppConfig = AppConfig()
    /// The readable current value of each setting definition, keyed by setting id.
    var settingValues: [String: String] = [:]
    /// Opens a destination from a model value's action such as View local models.
    var onOpenModel: ((SettingsDestination) -> Void)? = nil

    var body: some View {
        if scrolls {
            ScrollView { rows }
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Matching settings")
        } else {
            rows
        }
    }

    private var rows: some View {
        VStack(alignment: .leading, spacing: 0) {
            if sections.isEmpty {
                MuesliEmptyState(symbol: "magnifyingglass", title: "No matching settings",
                                 detail: "Try another word") {
                    if let onClear {
                        Button("Clear search", action: onClear)
                            .buttonStyle(.muesli(.secondary))
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.top, SettingsSectionListMetrics.emptyStateTopInset)
            }
            ForEach(sections) { section in
                MuesliListSectionHeader(title: section.groupTitle)
                    .accessibilityIdentifier("settings.result.\(section.entry.heading)")
                if section.rows.isEmpty {
                    resultRow(SettingsSearchRow("Open \(section.entry.heading)"), in: section)
                }
                ForEach(section.rows, id: \.self) { row in
                    resultRow(row, in: section)
                }
            }
        }
        .padding(.horizontal, rem(SettingsFormMetrics.resultListInset))
        .padding(.vertical, SettingsSectionListMetrics.resultsVerticalInset)
    }

    private func resultRow(_ row: SettingsSearchRow, in section: SettingsSearchSection) -> some View {
        let terms = MuesliSearchHighlightLogic.terms(in: query)
        return HStack(alignment: .firstTextBaseline, spacing: rem(SettingsFormMetrics.resultColumnSpacing)) {
            VStack(alignment: .leading, spacing: rem(SettingsFormMetrics.resultLineSpacing)) {
                MuesliSearchHighlight(row.title, terms: terms)
                    .font(MuesliTheme.body())
                    .foregroundStyle(MuesliTheme.textPrimary)
                if let detail = SettingsSearchIndex.detail(for: row, query: query, settingLabels: settingLabels) {
                    MuesliSearchHighlight(detail, terms: terms)
                        .font(MuesliTheme.caption())
                        .foregroundStyle(MuesliTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                settingHitAccessory(row)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture { onOpen(section.entry.destination, section.entry.anchor) }
            if let controller, let id = row.settingID {
                // The top hit repeats the missing grant with one Review access action in its label
                // column, so its control keeps the same definition without drawing the slots twice.
                let showsUnavailableReason = SettingsSearchTopHit.recovery(forSettingID: id, definitions: definitions,
                                                                           config: config, permissions: permissions) == nil
                MuesliSettingControl(controller: controller, id: id,
                                     showsUnavailableReason: showsUnavailableReason)
                    .fixedSize()
            } else {
                SettingsResultChevron()
            }
        }
        .padding(.horizontal, rem(SettingsFormMetrics.resultRowInset))
        .padding(.vertical, rem(SettingsFormMetrics.resultRowVerticalInset))
        .accessibilityElement(children: .combine)
        .accessibilityAction(named: "Open in \(section.entry.destination.title)") {
            onOpen(section.entry.destination, section.entry.anchor)
        }
    }

    /// The missing-grant recovery or the readable model value a setting hit shows beside its
    /// definition, so a search result carries the same grant and destination as its tab.
    @ViewBuilder
    private func settingHitAccessory(_ row: SettingsSearchRow) -> some View {
        if let id = row.settingID {
            if let recovery = SettingsSearchTopHit.recovery(forSettingID: id, definitions: definitions,
                                                             config: config, permissions: permissions) {
                MuesliSettingControl.AvailabilitySlots(
                    reason: recovery.message, recoveryTitle: recovery.actionTitle,
                    recoveryHelp: recovery.message,
                    recovery: { controller?.requestSettingsPermissions() })
            } else if let current = settingValues[id],
                      let setting = definitions.first(where: { $0.id == id }),
                      let model = SettingsSearchTopHit.modelValue(for: setting, currentLabel: current) {
                HStack(spacing: MuesliTheme.spacing8) {
                    Text(model.label)
                        .font(MuesliTheme.captionMedium())
                        .foregroundStyle(MuesliTheme.textPrimary)
                    Button(model.destinationLabel) { onOpenModel?(model.destination) }
                        .buttonStyle(.muesli(.secondary))
                        .fixedSize()
                }
            }
        }
    }
}

/// The trailing mark of a search result that opens its page rather than carrying a control.
struct SettingsResultChevron: View {
    var body: some View {
        MuesliIcon(.caretRight, size: MuesliTheme.glyphSmall)
            .foregroundStyle(MuesliTheme.textTertiary)
            .accessibilityHidden(true)
    }
}

// MARK: - SETTINGS SECTION LIST METRICS
/// Local insets for the settings search results list. The theme applies the window zoom when it
/// reads a length.
private enum SettingsSectionListMetrics {
    static var emptyStateTopInset: CGFloat { rem(48) }
    static var resultsVerticalInset: CGFloat { rem(10) }
}
