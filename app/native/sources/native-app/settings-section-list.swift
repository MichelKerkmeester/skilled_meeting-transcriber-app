// ───────────────────────────────────────────────────────────────
// MODULE: Settings Section List
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. DESTINATIONS
/// A place on the Settings page: a Settings pane, the Models section opened on a category, the
/// Shortcuts table or About. Every caller that opens settings names one of these, and the page
/// opens on the section that holds it.
enum SettingsDestination: Hashable {
    case pane(SettingsPane)
    case models(ModelsCategory)
    case shortcuts
    case about

    var title: String { SettingsTab(self).title }
}

// MARK: - 2. SEARCH INDEX
/// One setting row of a Settings section: the label the page shows, its gray description, and
/// the id of the `TranscriberSetting` definition its control draws, whose own label is searched too.
struct SettingsSearchRow: Hashable {
    let title: String
    var detail: String?
    var settingID: String?
    /// Words that find the row although the page does not print them.
    var terms: String?

    init(_ title: String, detail: String? = nil, setting settingID: String? = nil, terms: String? = nil) {
        self.title = title
        self.detail = detail
        self.settingID = settingID
        self.terms = terms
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

    /// The page header's two parts: the query in quotes as the title and the record count beside it.
    var quotedQuery: String { "“\(query)”" }
    var countLabel: String { "\(total) \(total == 1 ? "result" : "results")" }

    /// The page header's Return hint, which names the action rather than the target so it keeps
    /// one width while Up and Down move the target. Nil when nothing can open.
    var goToLabel: String? { returnTarget == nil ? nil : "Go to setting" }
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
    static let reviewAccessTitle = TranscriberSettingControl.reviewAccessTitle

    /// The recovery pair for a setting whose definition reports an unavailable reason and a
    /// recovery action, or nil when the setting is available or has no recovery.
    @MainActor
    static func recovery(forSettingID settingID: String, definitions: [TranscriberSetting],
                         config: AppConfig, permissions: OnboardingPermissionSnapshot? = nil) -> SettingsSearchRecovery? {
        guard let availability = TranscriberSettingControl.availability(forSettingID: settingID, definitions: definitions,
                                                                   config: config, permissions: permissions),
              let actionTitle = availability.recoveryTitle else { return nil }
        return SettingsSearchRecovery(message: availability.reason, actionTitle: actionTitle)
    }

    /// The readable model label and the destination the setting definition links to, for a
    /// setting whose value names a model rather than a plain flag.
    static func modelValue(for setting: TranscriberSetting, currentLabel: String) -> SettingsSearchModelValue? {
        guard let link = setting.modelLink else { return nil }
        return SettingsSearchModelValue(label: currentLabel,
                                        destinationLabel: link.destinationLabel,
                                        destination: link.destination)
    }
}

/// Row descriptions shared by the Settings page and its search index, so the two always read the same.
enum SettingsRowCopy {
    static let stopRecordingWhenMeetingEnds = "On by default. Stops recording when a call ends with confidence. A certain end stops at once with Undo or counts down first, and an unconfirmed end shows a quiet notice with Stop recording while the recording continues. The silence safety net stops a recording that stays quiet. With this off, a call end shows the notice and the recording continues."
    static let callEndCountdown = "Seconds to count down before stopping a certain end from a source that is not reliable."
    static let callEndGrace = "How long the end signal has to hold before the call counts as ended."
    static let callEndMergeFloor = "A next call that starts sooner than this stays in the same recording."
    static let callEndSplitThreshold = "A next call that starts after a gap this long starts a new meeting."
    static let silenceSafetyNet = "Stops the recording after both sides stay quiet for this long on an unreliable source."
}

enum SettingsSearchIndex {
    static func anchor(_ heading: String) -> String { "settings.section.\(heading)" }

    /// The found row that restarts the app carries the form's own button.
    static let restartRow = "Restart app"

    /// Every heading the Settings panes and Models categories draw, in page order. A test keeps
    /// it in step with the headings and labels in the source.
    static let entries: [SettingsSearchEntry] = [
        .init(heading: "Startup", destination: .pane(.general), rows: [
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
            .init(restartRow, detail: SettingsGeneralCopy.restartExplanation),
        ]),
        .init(heading: "Local storage", destination: .pane(.general), rows: [
            .init("App data and downloaded models"),
        ]),
        .init(heading: "Data", destination: .pane(.general), rows: [
            .init("Dictation history", detail: SettingsGeneralCopy.clearDictationsScope, terms: "Clear"),
            .init("Meeting history", detail: SettingsGeneralCopy.clearMeetingsScope, terms: "Clear"),
        ]),
        .init(heading: "Speech recognition", destination: .pane(.dictation), rows: [
            .init("Provider", setting: "dictation_provider"),
            .init("Watch text appear during hands-free mode", detail: "Preview as you speak. Cleanup runs when you stop.", setting: "buffered_live_dictation"),
            .init("Cohere language"),
            .init("Bodhan language"),
            .init("Whisper language"),
            .init("Bodhan output", setting: "bodhan_output"),
            .init("Connection"),
        ]),
        .init(heading: MistralSettingsCopy.heading, destination: .pane(.dictation), rows: [
            .init(MistralSettingsCopy.keyTitle, detail: MistralSettingsCopy.keyDetail),
            .init(MistralSettingsCopy.connectionTitle),
            .init(MistralSettingsCopy.useTitle(.dictation)),
            .init(MistralSettingsCopy.useTitle(.live)),
            .init(MistralSettingsCopy.useTitle(.final)),
            .init(MistralSettingsCopy.languagesTitle, detail: MistralSettingsCopy.languagesDetail),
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
            .init("Final transcript", setting: "meeting_model"),
            .init("Language"),
            .init("Live transcript model", setting: "live_transcript"),
            .init("Show transcript on hover", detail: "Over the recording pill or notch.", setting: "meeting_hover_transcript"),
            .init("Identify in-room speakers", detail: "Playback through speakers can repeat labels. Headphones help.", setting: "diarize_microphone"),
            .init("Remember voices", detail: "Keeps one voice sample per speaker on this Mac to recognize people later.", setting: "speaker_voice_memory"),
            .init("Name speakers automatically", detail: "Applies a name only when a voice clearly matches a known person.", setting: "speaker_auto_naming"),
            .init("Show live speaker names", detail: "Shows a provisional name while the meeting runs.", setting: "speaker_live_names"),
            .init("Filter speaker bleed from microphone lines", detail: "Drops microphone sentences whose words repeat the call audio in the same moment.", setting: "microphone_bleed_filter"),
            .init("Microphone bleed overlap threshold", detail: SettingsMeetingsCopy.bleedThresholdExplanation, setting: "microphone_bleed_filter_threshold"),
        ]),
        .init(heading: "Meeting context", destination: .pane(.meetings), rows: [
            .init(SettingsMeetingsCopy.contextRowTitle),
        ]),
        .init(heading: "Meeting summaries", destination: .pane(.meetings), rows: [
            .init("Summary provider", setting: "summary_source"),
            .init("Custom executable path", detail: "Override the detected Claude Code CLI"),
            .init("Chat default model", detail: ChatDefaultSettingsCopy.description),
            .init("Output token limit", detail: "No added limit lets the model finish naturally. Provider and model limits still apply.", setting: "summary_output_limit"),
            .init("API format", setting: "custom_llm_format"),
            .init("Endpoint"),
            .init("API key command", detail: "Runs shell code with your permissions before each request. Failures use the saved API key."),
            .init("Headers", detail: "Optional authentication or routing headers."),
        ]),
        .init(heading: "Meeting notes", destination: .pane(.meetings), rows: [
            .init("Default template", setting: "meeting_template"),
            .init("Summary retries", detail: "Tries again when the provider fails to answer."),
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
            .init("Meeting overlay", detail: "Covers the whole screen when a calendar meeting is about to start.", setting: "meeting_now_overlay"),
            .init("Overlay lead time", setting: "meeting_now_lead_time"),
            .init("Default action", setting: "meeting_join_action"),
            .init("Auto-detected meetings", detail: "Detects calls from browser, camera, microphone, or app audio activity.", setting: "meeting_detection"),
        ]),
        .init(heading: "Calendars", destination: .pane(.meetings), rows: [
            .init("Calendar access"),
            .init("Calendar reminder on Meetings", detail: "Says under Today when no calendar can be read.", setting: "calendar_access_row"),
            .init("Upcoming meetings", detail: "How far ahead to show meetings and check reminders.", setting: "upcoming_meetings"),
            .init("Only show events with a meeting link", setting: "calendar_meeting_links_only"),
        ]),
        .init(heading: "Advanced", destination: .pane(.meetings), rows: [
            .init("Enable post-meeting hook", detail: "Runs your chosen executable with your user permissions after each completed meeting. It receives the meeting ID and completion time as JSON on stdin.", setting: "meeting_hook"),
            .init("Hook script"),
            .init("Timeout"),
        ]),
        .init(heading: "Menu bar and sounds", destination: .pane(.appearance), rows: [
            .init("Menu bar icon"),
            .init("Show hotkey in menu bar", setting: "show_hotkey_menu"),
            .init("Play sound effects", setting: "sound"),
            .init("Show next meeting in menu bar", setting: "show_next_meeting"),
        ]),
        .init(heading: "Recording indicator", destination: .pane(.appearance), rows: [
            .init("Keep visible when idle", detail: "When off, appears only during recording and processing.", setting: "show_floating_indicator"),
            .init("Position", setting: "indicator_position"),
            .init("Show keyboard shortcut on hover", setting: "show_hotkey_hover"),
        ]),
        .init(heading: "Themes", destination: .pane(.appearance)),
        .init(heading: "Widgets", destination: .pane(.appearance)),
        .init(heading: "Computer Use", destination: .pane(.experimental), rows: [
            .init("Enable planner", setting: "cua_planner"),
            .init("Planner provider", setting: "cua_backend"),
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
        .init(heading: "Transcription", destination: .models(.dictation), rows: [
            .init("Parakeet"),
            .init("Whisper"),
        ]),
        .init(heading: "Live meetings", destination: .models(.streaming)),
        .init(heading: "Cleanup", destination: .models(.postProcessing)),
        .init(heading: "Quill", destination: .models(.quill)),
        .init(heading: "Cotypist", destination: .models(.cotypist)),
    ]

    /// The entries with the models a query names added under their Models category, by the names
    /// the catalogs give them. They stay out of `entries`, which holds only the words the pages
    /// spell out, and a query that names no model lists none.
    static func entriesNamingModels(for query: String) -> [SettingsSearchEntry] {
        let words = query.lowercased().split(whereSeparator: \.isWhitespace).map(String.init)
        return entries.map { entry in
            let names: [String]
            switch entry.destination {
            // The streaming models stand under Live meetings on Models, so a hit names them there.
            case .models(.dictation):
                names = BackendOption.all.filter { !BackendOption.streaming.contains($0) }.map(\.label)
                    + [ModelsHostedModel.file.title]
            case .models(.streaming):
                names = BackendOption.streaming.map(\.label) + [ModelsHostedModel.realtime.title]
            case .models(.postProcessing): names = PostProcessorOption.all.map(\.label)
            default: return entry
            }
            let context = (entry.heading + " " + entry.destination.title).lowercased()
            var listed = Set(entry.keywords)
            var named = entry
            for name in names {
                let lower = name.lowercased()
                guard words.contains(where: { lower.contains($0) }),
                      words.allSatisfy({ lower.contains($0) || context.contains($0) }),
                      listed.insert(name).inserted else { continue }
                named.rows.append(SettingsSearchRow(name))
            }
            return named
        }
    }

    /// The download a model hit names, so opening it selects that model and not only its
    /// category. A family's own row keeps the variant in use.
    static func modelID(named title: String, in category: ModelsCategory, active: BackendOption) -> String? {
        if let hosted = ModelsHostedModel.allCases.first(where: { $0.title == title && $0.category == category }) {
            return hosted.modelID
        }
        switch category {
        case .dictation:
            switch title {
            case "Parakeet": return (BackendOption.parakeetFamily.contains(active) ? active : .parakeetUnified).model
            case "Whisper": return (BackendOption.whisperFamily.contains(active) ? active : .whisperSmall).model
            default: return BackendOption.all.first { $0.label == title }?.model
            }
        case .streaming:
            return BackendOption.streaming.first { $0.label == title }?.model
        case .postProcessing:
            return PostProcessorOption.all.first { $0.label == title }?.id
        default:
            return nil
        }
    }

    /// Asks Models for the model a hit names, before the page opens on its category.
    @MainActor static func askForModel(named title: String, at destination: SettingsDestination, active: BackendOption) {
        guard case .models(let category) = destination,
              let id = modelID(named: title, in: category, active: active) else { return }
        ModelsRevealRequest.shared.ask(id, in: category)
    }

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
                hit(context + [row.title, row.detail, row.terms, row.settingID.flatMap { settingLabels[$0] }])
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

    /// Opens a destination on the Settings page: selects its section, the pane or the Models
    /// category it names, and the heading to scroll to when one is given. The main window shows
    /// the page and comes forward through the presenter the controller installs.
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
        NotificationCenter.default.post(name: .settingsDestinationOpened, object: appState)
    }
}

extension Notification.Name {
    /// Posted with the app state when a destination opens on the Settings page. The page leaves
    /// its search then, also when the section it asks for is already the open one.
    static let settingsDestinationOpened = Notification.Name("settingsDestinationOpened")
}

/// A heading a search opened, keyed with the pane so the scroll waits for that pane to show.
struct SettingsSearchScrollRequest: Equatable {
    let anchor: String?
    let pane: SettingsPane
}

// MARK: - 3. PAGE LAYOUT
extension EnvironmentValues {
    /// The query of the Settings page's one search field, when it also searches the section
    /// under it. That section then draws no field of its own.
    @Entry var settingsPageQuery: Binding<String>? = nil
}

/// A page's own search over its own rows, such as the Models page's search of its models.
struct SettingsPageSearch {
    let placeholder: String
    let accessibilityLabel: String
    let identifier: String
    let text: Binding<String>
    /// A scope menu drawn as the chip on the right of the field.
    var scope: AnyView? = nil
}

/// A section of the Settings page: the form, under the page's own search bar when the page has
/// one. The page around it holds the sections and the search over every setting, so the page draws
/// no section list and no settings search of its own. Rows inside draw as the form style.
struct SettingsPageLayout<Content: View>: View {
    /// The page's own search, such as the Models page's. Without one the page is the form alone.
    var search: SettingsPageSearch? = nil
    @ViewBuilder let content: Content
    @FocusState private var searchFocused: Bool
    @Environment(\.settingsPageQuery) private var pageQuery

    var body: some View {
        VStack(spacing: 0) {
            if let search {
                if let pageQuery {
                    scopeRow(search, mirroring: pageQuery)
                } else {
                    pageSearchRow(search)
                }
            }
            content.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .background(TranscriberTheme.backgroundBase)
        .environment(\.settingsGroupStyle, .form)
    }

    /// Under the page's one field only the scope chip is left, and without one no line at all. The
    /// section's own query follows that field both ways, so it filters its rows and clearing it
    /// clears the field.
    private func scopeRow(_ search: SettingsPageSearch, mirroring pageQuery: Binding<String>) -> some View {
        HStack(spacing: 0) {
            Spacer(minLength: 0)
            if let scope = search.scope {
                scope
            }
        }
        .padding(.horizontal, TranscriberTheme.spacing16)
        .padding(.top, search.scope == nil ? 0 : TranscriberTheme.spacing8)
        // Rows scrolling under the chip are cut a step below it, so the chip never lies on a row.
        .padding(.bottom, search.scope == nil ? 0 : TranscriberTheme.spacing4)
        // The chip ends on the edge of the field and the column, which stop growing together.
        .frame(maxWidth: rem(TranscriberPageGrid.wideColumn))
        .frame(maxWidth: .infinity)
        // An empty field leaves a query the section opened with, which then fills the field.
        .onAppear {
            if !pageQuery.wrappedValue.isEmpty { search.text.wrappedValue = pageQuery.wrappedValue }
        }
        .onChange(of: pageQuery.wrappedValue) { _, words in
            if search.text.wrappedValue != words { search.text.wrappedValue = words }
        }
        .onChange(of: search.text.wrappedValue) { _, words in
            if pageQuery.wrappedValue != words { pageQuery.wrappedValue = words }
        }
    }

    /// The page's own search on the shared bar, with its scope chip.
    private func pageSearchRow(_ search: SettingsPageSearch) -> some View {
        TranscriberSearchBar(search.placeholder, text: search.text, isFocused: $searchFocused,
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
/// The rows of one search source group: plain on a compact list, or held in one raised card on
/// the Settings page so a found row reads in the same chrome as the form it came from. The card's
/// small inset leaves room for the selected row's plate inside its edge.
struct SettingsResultGroup<Content: View>: View {
    var inCard: Bool
    @ViewBuilder let content: Content

    var body: some View {
        if inCard {
            TranscriberCard(style: .raised, inset: rem(SettingsFormMetrics.resultCardInset)) {
                VStack(alignment: .leading, spacing: 0) { content }
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.bottom, rem(SettingsFormMetrics.resultCardBottomSpacing))
        } else {
            VStack(alignment: .leading, spacing: 0) { content }
        }
    }
}

struct SettingsSearchResults: View {
    let sections: [SettingsSearchSection]
    let query: String
    var settingLabels: [String: String] = [:]
    let controller: TranscriberController?
    let onOpen: (SettingsDestination, String?) -> Void
    /// False when a host scrolls the results together with more rows below them.
    var scrolls = true
    /// Empties the query from the no-results state, which is the one action that state offers.
    var onClear: (() -> Void)? = nil
    /// The live permission snapshot the top hit's recovery reads, so a warning names the actual
    /// missing grant rather than three permissions in a trailing block.
    var permissions: OnboardingPermissionSnapshot? = nil
    /// The catalog definitions the search rows and their recovery slots read.
    var definitions: [TranscriberSetting] = []
    /// The config the definitions snapshot reads for their live availability.
    var config: AppConfig = AppConfig()
    /// The readable current value of each setting definition, keyed by setting id.
    var settingValues: [String: String] = [:]
    /// Opens a destination from a model value's action such as View local models.
    var onOpenModel: ((SettingsDestination) -> Void)? = nil
    var selectedID: String?
    /// True on the Settings page, where each source group's rows sit in one card like the form.
    var inCards = false
    /// Whether each permission is granted, keyed by its row title, for the Permissions hits.
    var grants: [String: Bool] = [:]
    /// Asks for the permission a row title names.
    var onGrant: ((String) -> Void)? = nil
    @Environment(\.settingsGroupStyle) private var hostStyle
    @Environment(\.settingsStacksControls) private var stacksControls

    var body: some View {
        // In cards the rows are the form's own, so their switches, notes and dividers match it.
        Group {
            if scrolls {
                ScrollView { rows }
                    .accessibilityElement(children: .contain)
                    .accessibilityLabel("Matching settings")
            } else {
                rows
            }
        }
        .environment(\.settingsGroupStyle, inCards ? .formCard : hostStyle)
    }

    private var rows: some View {
        VStack(alignment: .leading, spacing: 0) {
            if sections.isEmpty {
                TranscriberEmptyState(symbol: "magnifyingglass", title: "No matching settings",
                                 detail: "Try another word") {
                    if let onClear {
                        Button(action: onClear) { TranscriberButtonLabel("Clear search") }
                            .buttonStyle(.transcriber(.secondary, size: .regular))
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.top, SettingsSectionListMetrics.emptyStateTopInset)
            }
            ForEach(sections) { section in
                // The form's own group heading, inset from the card edge as SettingsGroup draws it.
                SettingsSectionHeading(title: section.groupTitle)
                    .padding(.leading, rem(SettingsFormMetrics.cardHeadingInset))
                    .padding(.top, rem(SettingsFormMetrics.cardHeadingTopSpacing))
                    .padding(.bottom, rem(SettingsFormMetrics.cardHeadingBottomSpacing))
                    .accessibilityIdentifier("settings.result.\(section.entry.heading)")
                SettingsResultGroup(inCard: inCards) {
                    if section.rows.isEmpty {
                        resultRow(SettingsSearchRow("Open \(section.entry.heading)"), in: section)
                    }
                    ForEach(Array(section.rows.enumerated()), id: \.element) { index, row in
                        if inCards, index > 0 {
                            SettingsDivider()
                                .padding(.horizontal, rem(SettingsFormMetrics.resultRowInset))
                        }
                        resultRow(row, in: section)
                        // A first Mistral choice made here asks here, as its form row does.
                        if let controller, let id = row.settingID {
                            MistralConsentRow(settingID: id, controller: controller, appState: controller.appState)
                                .padding(.horizontal, rem(SettingsFormMetrics.resultRowInset))
                        }
                    }
                }
            }
        }
        // On the Settings page the card edges stand where the form's do, so the page insets them.
        .padding(.horizontal, inCards ? 0 : rem(SettingsFormMetrics.resultListInset))
        .padding(.vertical, SettingsSectionListMetrics.resultsVerticalInset)
    }

    /// One found row as the form draws it: the name, its description and reason on the left, the
    /// recovery and the control on the right, placed against that column as the form places a
    /// row's control.
    private func resultRow(_ row: SettingsSearchRow, in section: SettingsSearchSection) -> some View {
        let key = SettingsResultTarget.key(section, section.rows.isEmpty ? nil : row)
        let terms = TranscriberSearchHighlightLogic.terms(in: query)
        let availability = row.settingID.flatMap {
            TranscriberSettingControl.availability(forSettingID: $0, definitions: definitions,
                                               config: config, permissions: permissions)
        }
        let isPermission = section.entry.heading == "Permissions"
        let history = controller == nil ? nil : SettingsHistory(rawValue: row.title)
        let blockedReason = controller.flatMap { history?.blockedReason($0) }
        let usedBy = isPermission
            ? SettingsGeneralCopy.permissionExplanations.first { $0.permission == row.title }?.usedBy : nil
        // The linked model value reads as one quiet line under the description, its full name on
        // hover, never as a wrapped identifier beside the control.
        let model = row.settingID.flatMap { id -> SettingsSearchModelValue? in
            guard controller != nil, let setting = definitions.first(where: { $0.id == id }) else { return nil }
            return settingValues[id].flatMap { SettingsSearchTopHit.modelValue(for: setting, currentLabel: $0) }
        }
        // A pending consent question says so on the row that raised it, as its form row does.
        let consentWaits = row.settingID != nil
            && row.settingID == controller?.appState.meetingModels.consentSettingID
        let detail = SettingsSearchIndex.detail(for: row, query: query, settingLabels: settingLabels) ?? usedBy
        let reason = availability?.reason ?? blockedReason
        // A name with lines under it is set and padded as the form's described row. A name alone
        // keeps the control-high line, so it stands level with its control.
        let isDescribed = consentWaits || detail != nil || model != nil || reason != nil
        let verticalPadding = isDescribed ? TranscriberTheme.spacing12
            : inCards ? SettingsFormMetrics.rowVerticalPadding : rem(SettingsFormMetrics.resultRowVerticalInset)
        let firstLineCentre = isDescribed
            ? rem(SettingsFormMetrics.labelLineHeight) / 2 : SettingsLayout.firstLineHeight / 2
        // A narrow page puts the control under the text, as the form does.
        let stacked = stacksControls && row.settingID != nil
        let layout = stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: TranscriberTheme.spacing8))
            : AnyLayout(SettingsResultColumns(spacing: rem(SettingsFormMetrics.resultColumnSpacing),
                                              firstLineCentre: firstLineCentre, rowPadding: verticalPadding))
        let textColumn = VStack(alignment: .leading, spacing: rem(SettingsFormMetrics.descriptionSpacing)) {
            TranscriberSearchHighlight(row.title, terms: terms)
                .font(TranscriberTheme.body())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .frame(minHeight: isDescribed ? nil : SettingsLayout.firstLineHeight, alignment: .leading)
            if consentWaits {
                Text(MistralSettingsCopy.consentWaiting)
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.warningText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let detail {
                TranscriberSearchHighlight(detail, terms: terms)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let model {
                Text(model.label)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .help(model.label)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if let reason {
                Text(reason)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        let accessory = settingHitAccessory(row, availability: availability, isPermission: isPermission, model: model)
            .frame(minHeight: SettingsLayout.firstLineHeight)
        let open = {
            if let controller {
                SettingsSearchIndex.askForModel(named: row.title, at: section.entry.destination,
                                                active: controller.appState.selectedBackend)
            }
            onOpen(section.entry.destination, section.entry.anchor)
        }
        // A row with a live control keeps that control outside the button, so the two never
        // nest. A row that only opens its page is one button over text and chevron alike.
        let carriesLiveControl = controller != nil && (row.settingID != nil || row.title == SettingsSearchIndex.restartRow)
            || isPermission && grants[row.title] != nil || history != nil
        return Group {
            if carriesLiveControl {
                layout {
                    Button(action: open) { textColumn.contentShape(Rectangle()) }
                        .buttonStyle(.transcriber(.quiet, compresses: false))
                    accessory
                }
            } else {
                Button(action: open) {
                    layout {
                        textColumn
                        accessory
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.transcriber(.quiet, compresses: false))
            }
        }
        .padding(.horizontal, rem(SettingsFormMetrics.resultRowInset))
        .padding(.vertical, verticalPadding)
        .background(selectedID == key ? TranscriberTheme.surfaceSelected : .clear,
                    in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
        .id(key)
        .accessibilityElement(children: .contain)
    }

    /// The right side of a found row: the form's restart button, or a permission's state or the
    /// word that says where it is checked, or the recovery, the model link and the live control of
    /// a setting, or the Clear button of a history, or a chevron for a row that only opens its
    /// page. The model value itself reads on the left, as one quiet line under the description.
    @ViewBuilder
    private func settingHitAccessory(_ row: SettingsSearchRow, availability: TranscriberSettingAvailability?,
                                     isPermission: Bool, model: SettingsSearchModelValue?) -> some View {
        if let controller, row.title == SettingsSearchIndex.restartRow {
            // The form's button, so a found restart asks the same question before the app quits.
            Button { controller.confirmPermissionRestart() } label: { TranscriberButtonLabel("Restart app…") }
                .buttonStyle(.transcriber(.secondary, size: .regular))
                .fixedSize()
        } else if isPermission {
            if let granted = grants[row.title] {
                SettingsPermissionStatus(granted: granted) { onGrant?(row.title) }
            } else {
                // A permission the reading does not carry is checked on the General pane.
                Text("Checked in General")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
        } else if let controller, let id = row.settingID {
            let setting = definitions.first { $0.id == id }
            // A model row with nothing to choose shows the way to Models instead of a control.
            let offersChoice = model == nil || !(setting?.choices.isEmpty ?? true)
            HStack(spacing: TranscriberTheme.spacing8) {
                if let title = availability?.recoveryTitle, let recovery = availability?.recovery {
                    TranscriberSettingControl.InlineRecoveryAction(title: title, help: availability?.recoveryHelp,
                                                              action: recovery)
                }
                if let model {
                    Button { onOpenModel?(model.destination) } label: { TranscriberButtonLabel(model.destinationLabel) }
                        .buttonStyle(.transcriber(.secondary, size: .regular))
                        .fixedSize()
                }
                if offersChoice {
                    let control = TranscriberSettingControl(controller: controller, id: id, showsUnavailableReason: false,
                                                            permissions: permissions)
                    // A switch keeps its own size. A menu takes the form's control column, so found
                    // menus start on one x and end on the card's inner edge.
                    if Set(setting?.choices.map(\.id) ?? []) == ["on", "off"] {
                        control.fixedSize()
                    } else {
                        control.frame(width: stacksControls ? nil : SettingsLayout.controlWidth)
                            .frame(maxWidth: SettingsLayout.controlWidth)
                    }
                }
            }
        } else if let controller, let history = SettingsHistory(rawValue: row.title) {
            SettingsClearHistoryButton(history: history, controller: controller)
        } else {
            SettingsResultChevron()
        }
    }
}

// MARK: - RESULT COLUMNS
/// The text and the accessory of a found row, side by side. The accessory takes its own width
/// first and the text the rest, and stands where the form's control would: centred on a text of
/// one or two lines, on the first line from three on.
struct SettingsResultColumns: Layout {
    let spacing: CGFloat
    /// The middle of the text's first line. The default is that of a name standing alone in a
    /// control-high line.
    var firstLineCentre: CGFloat = SettingsLayout.firstLineHeight / 2
    /// The padding the row puts above and below this layout.
    var rowPadding: CGFloat = 0

    /// The accessory's top, measured from the text's top. A name standing alone is a control
    /// high, so its line is centred in that height. A described name is a bare line of text, and
    /// its caller passes the middle of that line.
    static func accessoryTop(labelHeight: CGFloat, accessoryHeight: CGFloat,
                             firstLineCentre: CGFloat = SettingsLayout.firstLineHeight / 2) -> CGFloat {
        SettingsRowPlacement.controlTop(labelHeight: labelHeight, controlHeight: accessoryHeight,
                                        tallHeight: rem(SettingsFormMetrics.tallLabelHeight),
                                        firstLineCentre: firstLineCentre,
                                        firstControlHeight: SettingsLayout.firstLineHeight)
    }

    private func vertical(label: CGSize, accessory: CGSize) -> (top: CGFloat, rise: CGFloat) {
        let top = Self.accessoryTop(labelHeight: label.height, accessoryHeight: accessory.height,
                                    firstLineCentre: firstLineCentre)
        let rise = SettingsRowPlacement.rise(controlTop: top, labelHeight: label.height,
                                             tallHeight: rem(SettingsFormMetrics.tallLabelHeight),
                                             rowPadding: rowPadding)
        return (top, rise)
    }

    private func measure(_ proposal: ProposedViewSize, _ subviews: Subviews) -> (label: CGSize, accessory: CGSize) {
        let accessory = subviews[1].sizeThatFits(ProposedViewSize(width: proposal.width, height: nil))
        let room = proposal.width.map { max(0, $0 - accessory.width - spacing) }
        return (subviews[0].sizeThatFits(ProposedViewSize(width: room, height: nil)), accessory)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard subviews.count == 2 else { return .zero }
        let size = measure(proposal, subviews)
        let (top, rise) = vertical(label: size.label, accessory: size.accessory)
        let height = max(size.label.height, top + size.accessory.height) + rise
        return CGSize(width: proposal.width ?? size.label.width + spacing + size.accessory.width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 2 else { return }
        let size = measure(ProposedViewSize(width: bounds.width, height: nil), subviews)
        let (top, rise) = vertical(label: size.label, accessory: size.accessory)
        let origin = bounds.minY + rise
        subviews[0].place(at: CGPoint(x: bounds.minX, y: origin), anchor: .topLeading,
                          proposal: ProposedViewSize(width: max(0, bounds.width - size.accessory.width - spacing),
                                                     height: size.label.height))
        subviews[1].place(at: CGPoint(x: bounds.maxX, y: origin + top), anchor: .topTrailing,
                          proposal: ProposedViewSize(width: size.accessory.width, height: size.accessory.height))
    }
}

// MARK: - CLEAR HISTORY
/// The two histories the Data card clears. The raw value is the row's title.
enum SettingsHistory: String, CaseIterable {
    case dictations = "Dictation history"
    case meetings = "Meeting history"

    var buttonLabel: String {
        switch self {
        case .dictations: "Clear dictation history"
        case .meetings: "Clear meeting history"
        }
    }

    var question: String {
        switch self {
        case .dictations: "Clear dictation history?"
        case .meetings: "Clear meeting history?"
        }
    }

    var consequence: String {
        switch self {
        case .dictations: SettingsGeneralCopy.clearDictationsConfirmation
        case .meetings: SettingsGeneralCopy.clearMeetingsConfirmation
        }
    }

    var confirmLabel: String {
        switch self {
        case .dictations: "Clear Dictations"
        case .meetings: "Clear Meetings"
        }
    }

    /// Why the history cannot be cleared now, or nil when it can.
    @MainActor
    func blockedReason(_ controller: TranscriberController) -> String? {
        guard self == .meetings,
              controller.appState.isMeetingRecording || controller.isMeetingRecording() else { return nil }
        return SettingsGeneralCopy.clearMeetingsWhileRecording
    }
}

/// The Clear button of a history row with its question, so the form and a found row ask the same
/// one before anything goes.
struct SettingsClearHistoryButton: View {
    let history: SettingsHistory
    let controller: TranscriberController
    @State private var isAsking = false

    var body: some View {
        Button { isAsking = true } label: { TranscriberButtonLabel("Clear…") }
            .buttonStyle(.transcriber(.destructive, size: .regular))
            .fixedSize()
            .disabled(history.blockedReason(controller) != nil)
            .accessibilityLabel(history.buttonLabel)
            .alert(history.question, isPresented: $isAsking) {
                Button("Cancel", role: .cancel) {}
                Button(history.confirmLabel, role: .destructive) {
                    switch history {
                    case .dictations: _ = controller.clearDictationHistory()
                    case .meetings: controller.clearMeetingHistory()
                    }
                }
            } message: {
                Text(history.consequence)
            }
    }
}

/// The trailing mark of a search result that opens its page rather than carrying a control.
struct SettingsResultChevron: View {
    var body: some View {
        TranscriberIcon(.caretRight, size: TranscriberTheme.glyphSmall)
            .foregroundStyle(TranscriberTheme.textTertiary)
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
