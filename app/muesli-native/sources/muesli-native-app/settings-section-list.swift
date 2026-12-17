// ───────────────────────────────────────────────────────────────
// MODULE: Settings Section List
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. DESTINATIONS
/// A row of the settings section list: a Settings pane, or the Models page under its own
/// "Models" heading, opened on a category. Settings and Models share the list, so either page
/// reaches the other.
enum SettingsDestination: Hashable {
    case pane(SettingsPane)
    case models(ModelsCategory)

    var title: String {
        switch self {
        case .pane(let pane): pane.title
        case .models: "Models"
        }
    }

    var symbol: String {
        switch self {
        case .pane(.general): "gearshape"
        case .pane(.dictation): "mic"
        case .pane(.meetings): "person.2"
        case .pane(.appearance): "paintbrush"
        case .pane(.experimental): "flask"
        case .models: "square.stack.3d.up"
        }
    }

    /// The panes first, then the one Models row, as the list draws them. Models lists every
    /// category in one list, so its row opens the page on the category it last showed.
    @MainActor static func all(models category: ModelsCategory) -> [SettingsDestination] {
        SettingsPane.allCases.map { .pane($0) } + [.models(category)]
    }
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
}

/// A page in the left column while a search runs, with how many hits it holds.
struct SettingsSearchPage: Hashable, Identifiable {
    let destination: SettingsDestination
    let hits: Int
    /// Where opening the page scrolls: its first matching section.
    let anchor: String?

    var id: SettingsDestination { destination }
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

    /// The pages the sections sit on, in page order, each with its hit count. The Models
    /// categories share one page, so their hits add up on one "Models" row that opens the first
    /// matching category.
    static func pages(_ sections: [SettingsSearchSection]) -> [SettingsSearchPage] {
        var order: [String] = []
        var first: [String: SettingsSearchSection] = [:]
        var hits: [String: Int] = [:]
        for section in sections {
            let page = section.entry.destination.title
            if first[page] == nil {
                order.append(page)
                first[page] = section
            }
            hits[page, default: 0] += section.hitCount
        }
        return order.compactMap { page in
            first[page].map { SettingsSearchPage(destination: $0.entry.destination, hits: hits[page] ?? 0, anchor: $0.entry.anchor) }
        }
    }

    /// Opens a destination: a pane in Settings, scrolled to the heading when one is given, or a
    /// category on the Models page.
    @MainActor static func open(_ destination: SettingsDestination, anchor: String? = nil, appState: AppState) {
        switch destination {
        case .pane(let pane):
            appState.settingsSearchAnchor = anchor
            appState.selectedSettingsPane = pane
            appState.selectedTab = .settings
        case .models(let category):
            appState.selectedModelsCategory = category
            appState.selectedTab = .models
        }
    }
}

/// A heading a search opened, keyed with the pane so the scroll waits for that pane to show.
struct SettingsSearchScrollRequest: Equatable {
    let anchor: String?
    let pane: SettingsPane
}

// MARK: - 3. PAGE LAYOUT
/// A page's own search in place of the settings search: the Models page searches its models.
struct SettingsPageSearch {
    let placeholder: String
    let accessibilityLabel: String
    let identifier: String
    let text: Binding<String>
    /// A scope menu drawn as the chip on the right of the field.
    var scope: AnyView? = nil
    /// The shorter placeholder and chip a narrow page draws, so the field keeps room to read.
    var compactPlaceholder: String? = nil
    var compactScope: AnyView? = nil
}

/// The Settings and Models pages: a 48 point search bar over a 190 point section list and the
/// form, as Raycast's settings draws them. Rows inside draw as the form style.
struct SettingsPageLayout<Content: View>: View {
    let appState: AppState
    let current: SettingsDestination
    /// The page's own search; without one the bar searches every setting.
    var search: SettingsPageSearch? = nil
    /// Draws a found setting's own control beside it; without one a found row only opens its page.
    var controller: MuesliController?
    @ViewBuilder let content: Content
    @Environment(\.muesliSettingDefinitions) private var definitions
    @Environment(\.muesliPresetSearch) private var presetSearch
    @State private var query = ""
    @State private var isCompact = false
    @FocusState private var searchFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            searchRow
            if isCompact {
                // Too narrow for the list beside a usable form: the sections move into a menu in
                // the search bar, and a search shows its results in place of the form.
                if isSearching {
                    results
                } else {
                    form
                }
            } else {
                HStack(spacing: 0) {
                    sectionList
                        .frame(width: rem(SettingsFormMetrics.sectionListWidth))
                    Rectangle()
                        .fill(MuesliTheme.listHairline)
                        .frame(width: 1)
                        .accessibilityHidden(true)
                    if isSearching { results } else { form }
                }
            }
        }
        .background {
            GeometryReader { proxy in
                Color.clear
                    .onAppear { updateCompact(width: proxy.size.width) }
                    .onChange(of: proxy.size.width) { _, width in updateCompact(width: width) }
                    .onChange(of: MuesliTheme.zoom.factor) { _, _ in updateCompact(width: proxy.size.width) }
            }
        }
        .background(MuesliTheme.backgroundBase)
        .environment(\.settingsGroupStyle, .form)
        .onAppear { if let presetSearch { query = presetSearch } }
    }

    private var form: some View {
        content.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    /// While a search runs, the form gives way to only the rows that match, under their headings.
    private var results: some View {
        SettingsSearchResults(sections: sections, query: trimmedQuery, settingLabels: settingLabels,
                              controller: controller, onOpen: open)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var sectionList: some View {
        SettingsSectionList(current: current, destinations: destinations, pages: SettingsSearchIndex.pages(sections),
                            isSearching: isSearching, onOpen: open)
    }

    private func updateCompact(width: CGFloat) {
        let compact = SettingsFormMetrics.usesSectionMenu(pageWidth: width)
        if isCompact != compact { isCompact = compact }
    }

    private var isSearching: Bool { !trimmedQuery.isEmpty }

    private var trimmedQuery: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// One availability source for Cotypist: the one the Settings model check keeps, never a
    /// disk probe in a view body.
    private var cotypistAvailable: Bool { appState.settingsModelAvailability.cotypistAvailable }

    private var destinations: [SettingsDestination] {
        if case .models(let category) = current { return SettingsDestination.all(models: category) }
        return SettingsDestination.all(models: appState.selectedModelsCategory)
    }

    /// The labels of the setting definitions the pages draw, keyed by id, from the definitions
    /// the page already holds, so a search reads them and never builds them.
    private var settingLabels: [String: String] {
        Dictionary(definitions.map { ($0.id, $0.label) }, uniquingKeysWith: { first, _ in first })
    }

    private var sections: [SettingsSearchSection] {
        SettingsSearchIndex.sections(trimmedQuery, hiding: cotypistAvailable ? [] : ["Cotypist"],
                                     settingLabels: settingLabels)
    }

    /// The shared `MuesliSearchBar` of every list screen: the settings search, or the page's own
    /// search such as the Models page's, with the section menu as its scope chip when the page is
    /// too narrow for the list.
    @ViewBuilder
    private var searchRow: some View {
        if let search {
            pageSearchRow(search)
        } else {
            settingsSearchRow
        }
    }

    /// The page's own search on the shared bar, with its scope chip, and the section menu when
    /// the page is narrow.
    private func pageSearchRow(_ search: SettingsPageSearch) -> some View {
        MuesliSearchBar(isCompact ? (search.compactPlaceholder ?? search.placeholder) : search.placeholder,
                        text: search.text, isFocused: $searchFocused,
                        accessibilityLabel: search.accessibilityLabel, accessibilityIdentifier: search.identifier) {
            if let scope = isCompact ? (search.compactScope ?? search.scope) : search.scope {
                scope
            }
            if isCompact {
                sectionMenu
            }
        }
    }

    /// The settings search. Return opens the first match.
    private var settingsSearchRow: some View {
        MuesliSearchBar("Search settings…", text: $query, isFocused: $searchFocused,
                        accessibilityIdentifier: "settings.search", onSubmit: {
            guard let first = sections.first else { return }
            open(first.entry.destination, first.entry.anchor)
        }) {
            if isCompact {
                sectionMenu
            }
        }
    }

    /// The compact form of the section list: the same panes and Models group in a scope menu.
    private var sectionMenu: some View {
        Menu {
            ForEach(destinations.filter { if case .pane = $0 { true } else { false } }, id: \.self) { destination in
                Button(destination.title) { open(destination, nil) }
            }
            Section("Models") {
                ForEach(destinations.filter { if case .models = $0 { true } else { false } }, id: \.self) { destination in
                    Button(destination.title) { open(destination, nil) }
                }
            }
        } label: {
            MuesliScopeChipLabel(title: current.title)
        }
        .muesliScopeChip()
        .accessibilityLabel("Settings section, \(current.title)")
        .accessibilityIdentifier("settings.sectionMenu")
    }

    private func open(_ destination: SettingsDestination, _ anchor: String?) {
        query = ""
        SettingsSearchIndex.open(destination, anchor: anchor, appState: appState)
    }
}

// MARK: - 4. SECTION LIST
/// The left column: the five Settings panes, then the Models group. While a search runs it lists
/// the pages that hold a match instead, each with its number of hits in gray.
struct SettingsSectionList: View {
    let current: SettingsDestination
    let destinations: [SettingsDestination]
    let pages: [SettingsSearchPage]
    let isSearching: Bool
    let onOpen: (SettingsDestination, String?) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 1) {
                if isSearching {
                    if pages.isEmpty {
                        Text("No matching settings")
                            .font(MuesliTheme.callout())
                            .foregroundStyle(MuesliTheme.textTertiary)
                            .padding(.horizontal, rem(8))
                            .frame(minHeight: rem(SettingsFormMetrics.sectionRowHeight))
                    }
                    ForEach(Array(pages.enumerated()), id: \.element.id) { index, page in
                        SettingsSectionRow(symbol: page.destination.symbol, title: page.destination.title,
                                           detail: "\(page.hits)", isSelected: index == 0) {
                            onOpen(page.destination, page.anchor)
                        }
                    }
                } else {
                    ForEach(destinations.filter { if case .pane = $0 { true } else { false } }, id: \.self) { row($0) }
                    MuesliListSectionHeader(title: "Models")
                        .padding(.leading, rem(-2))
                        .featureTourTarget(isModelsPage ? .modelLibrary : nil)
                    ForEach(destinations.filter { if case .models = $0 { true } else { false } }, id: \.self) { row($0) }
                }
            }
            .padding(.horizontal, rem(8))
            .padding(.vertical, rem(10))
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Settings sections")
    }

    private var isModelsPage: Bool {
        if case .models = current { return true }
        return false
    }

    private func row(_ destination: SettingsDestination) -> some View {
        SettingsSectionRow(symbol: destination.symbol, title: destination.title, detail: nil,
                           isSelected: destination == current) {
            onOpen(destination, nil)
        }
    }
}

/// One 28 point row of the section list: a gray icon and the title, on the sidebar's selected
/// fill when it is the open page.
struct SettingsSectionRow: View {
    let symbol: String
    let title: String
    let detail: String?
    let isSelected: Bool
    let action: () -> Void
    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: rem(8)) {
                Image(systemName: symbol)
                    .font(.system(size: rem(12), weight: .medium))
                    .foregroundStyle(isSelected ? MuesliTheme.textPrimary : MuesliTheme.textTertiary)
                    .frame(width: rem(12))
                    .accessibilityHidden(true)
                Text(title)
                    .font(MuesliTheme.callout())
                    .foregroundStyle(isSelected ? MuesliTheme.textPrimary : MuesliTheme.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: rem(4))
                if let detail {
                    Text(detail)
                        .font(MuesliTheme.metadata())
                        .foregroundStyle(MuesliTheme.textTertiary)
                        .lineLimit(1)
                        .fixedSize()
                }
            }
            .padding(.horizontal, rem(8))
            .frame(maxWidth: .infinity, minHeight: rem(SettingsFormMetrics.sectionRowHeight), alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                    .fill(isSelected ? MuesliTheme.surfaceSelected : (isHovering ? MuesliTheme.backgroundHover : .clear))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
        .accessibilityLabel(detail.map { "\(title), \($0)" } ?? title)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}

// MARK: - 5. SEARCH RESULTS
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

    private var terms: [String] { SearchExcerptHighlight.terms(in: query) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                if sections.isEmpty {
                    MuesliEmptyState(symbol: "magnifyingglass", title: "No matching settings",
                                     detail: "Try another word")
                        .frame(maxWidth: .infinity)
                        .padding(.top, rem(48))
                }
                ForEach(sections) { section in
                    MuesliListSectionHeader(title: "\(section.entry.heading) · \(section.entry.destination.title)")
                        .accessibilityIdentifier("settings.result.\(section.entry.heading)")
                    if section.rows.isEmpty {
                        resultRow(SettingsSearchRow("Open \(section.entry.heading)"), in: section)
                    }
                    ForEach(section.rows, id: \.self) { row in
                        resultRow(row, in: section)
                    }
                }
            }
            .padding(.horizontal, rem(SettingsFormMetrics.formHorizontalInset))
            .padding(.vertical, rem(10))
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Matching settings")
    }

    private func resultRow(_ row: SettingsSearchRow, in section: SettingsSearchSection) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: rem(12)) {
            VStack(alignment: .leading, spacing: rem(2)) {
                Text(highlighted(row.title))
                    .font(MuesliTheme.body())
                    .foregroundStyle(MuesliTheme.textPrimary)
                if let detail = SettingsSearchIndex.detail(for: row, query: query, settingLabels: settingLabels) {
                    Text(highlighted(detail))
                        .font(MuesliTheme.caption())
                        .foregroundStyle(MuesliTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture { onOpen(section.entry.destination, section.entry.anchor) }
            if let controller, let id = row.settingID {
                MuesliSettingControl(controller: controller, id: id)
                    .fixedSize()
            } else {
                Image(systemName: "chevron.right")
                    .font(.system(size: rem(11), weight: .semibold))
                    .foregroundStyle(MuesliTheme.textTertiary)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, rem(10))
        .padding(.vertical, rem(8))
        .accessibilityElement(children: .combine)
        .accessibilityAction(named: "Open in \(section.entry.destination.title)") {
            onOpen(section.entry.destination, section.entry.anchor)
        }
    }

    private func highlighted(_ text: String) -> AttributedString {
        SearchExcerptHighlight.attributed(text, terms: terms)
    }
}
