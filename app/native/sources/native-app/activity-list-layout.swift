// ───────────────────────────────────────────────────────────────
// MODULE: Activity List Layout
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The keyboard list of the Meetings activity feed and the Dictations screen: their shortcuts, what one row shows,
// what Return does on it, which actions the panel lists, the gray stats line and which notice the
// action bar carries.
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI
import TranscriberCore

// MARK: - 2. SHORTCUTS
enum ActivityShortcuts {
    /// Return copies a row's text, or opens a meeting.
    static let primary = TranscriberShortcut.returnKey
    static let paste = TranscriberShortcut(key: .returnKey, .command)
    static let details = TranscriberShortcut("y", .command)
    static let delete = MeetingsBottomEdge.deleteShortcut
    static let ask = MeetingsBottomEdge.askShortcut
    static let actions = MeetingsBottomEdge.actionsShortcut

    /// Every key the two screens answer themselves. None may belong to a menu item.
    static let listShortcuts: [TranscriberShortcut] = [ask, actions, paste, details, delete]
}

// MARK: - 3. ROWS
enum ActivityKind: Equatable {
    case dictation, meeting, cotypist, quill
}

/// What Return does on a row: text is copied, a meeting opens.
enum ActivityPrimary: Equatable {
    case copy(String)
    case open(String)

    var label: String {
        switch self {
        case .copy(let label), .open(let label): return label
        }
    }
}

/// One line of the activity feed or the Dictations list, as the list draws it and the keyboard drives it.
struct ActivityRow: Equatable {
    let id: String
    let kind: ActivityKind
    let time: String
    let title: String
    /// Nil on the Dictations list, where every row is a dictation and the time column leads. A row
    /// with a glyph shows its time as a gray accessory on the right instead, as a meetings row does.
    let icon: TranscriberListIcon?
    let accessories: [TranscriberListAccessory]
    let primary: ActivityPrimary
    /// The text Return copies and Command-Return pastes; nil for a row that opens.
    let text: String?
    /// Whether Command-Y shows more below the row: the whole text, a computer-use trace or a
    /// Quill conversation. A title is cut to the window width, so any text may need it.
    let hasDetails: Bool
    /// Words of an active search highlighted in the row's title through the shared highlight.
    var searchTerms: [String] = []
    /// The occurrence count shown in the fixed trailing column of a searched Dictations row.
    var fixedMatchCount: Int? = nil
}

struct ActivityDayGroup: Identifiable {
    let id: Date
    let header: String
    let entries: [TimelineEntry]
}

enum ActivityListLogic {
    /// The start time as the left accessory, in the locale's short time.
    static func time(_ raw: String, locale: Locale = .current, timeZone: TimeZone = .current) -> String {
        guard let date = MeetingBrowserLogic.parseDate(raw) else { return MeetingBrowserLogic.formatStartTime(raw) }
        var style = Date.FormatStyle(date: .omitted, time: .shortened)
        style.locale = locale
        style.timeZone = timeZone
        return date.formatted(style)
    }

    /// A Dictations row's leading time with its hour digits under one another: a single digit
    /// hour takes a figure space, which is as wide as a digit.
    static func alignedTime(_ time: String) -> String {
        let digits = time.prefix { $0.isNumber }
        return digits.count == 1 ? "\u{2007}" + time : time
    }

    /// A text as one line: line breaks and runs of spaces become one space.
    static func title(_ text: String) -> String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// `showsKind` is true on the activity feed, where rows of every kind mix: there the leading glyph
    /// names the kind, so a row carries at most one gray tag, and every row ends with its time the
    /// way a meetings row does. A meeting in the feed is drawn exactly as the meetings face draws
    /// it: its status glyph, its tags and folder, then the time and the length. The Dictations list
    /// draws no glyph, leads with the time and names only the dictations that are not plain ones
    /// in a tag. A search's `matchCount` reads "N matches" just before the time, or last on the
    /// Dictations list.
    /// The fixed trailing width of the occurrence count column on searched Dictations rows, so a
    /// changing count ("1 match" to "12 matches") never shifts the app chips beside it.
    static let matchCountColumnWidth: CGFloat = 72
    /// Two empty date columns that keep that column's room inside a searched row, so the count
    /// is drawn over the lit plate and the app chips stay where they are.
    static let matchCountRoom: [TranscriberListAccessory] = [.column(""), .column(" ")]

    static func row(
        for entry: TimelineEntry,
        showsKind: Bool = true,
        matchCount: Int? = nil,
        folders: [MeetingFolder] = [],
        searchTerms: [String] = [],
        recordingIsLive: Bool = true,
        isStarting: Bool = false,
        isPaused: Bool = false,
        locale: Locale = .current,
        timeZone: TimeZone = .current
    ) -> ActivityRow {
        let time = time(entry.timestamp, locale: locale, timeZone: timeZone)
        // On the Dictations list the count is drawn in the fixed trailing column instead of the
        // accessories, so no app chip or other text accessory is ever displaced or filtered.
        let count = showsKind ? TranscriberMatchCount.accessory(matchCount) : nil
        // The feed's gray tail: the count, then the time and length columns, so both keep one x
        // down the list. A row without a length keeps its place empty.
        func tail() -> [TranscriberListAccessory] {
            var tail = [count].compactMap { $0 }
            if showsKind { tail += [.column(time, .time), .column("", .length)] }
            return tail
        }
        switch entry {
        case .dictation(let record):
            let row = dictationRow(record, id: entry.id, time: time, showsKind: showsKind)
            return ActivityRow(id: row.id, kind: row.kind, time: row.time, title: row.title, icon: row.icon,
                               accessories: row.accessories + tail(), primary: row.primary, text: row.text,
                               hasDetails: row.hasDetails, searchTerms: searchTerms,
                               fixedMatchCount: showsKind ? nil : matchCount)
        case .meeting(let record):
            let folder = MeetingsListLogic.folderPath(of: record, folders: folders, browsedFolderID: nil)
            return ActivityRow(id: entry.id, kind: .meeting, time: time, title: record.title,
                               icon: MeetingsListLogic.icon(for: record, recordingIsLive: recordingIsLive, isStarting: isStarting,
                                                            isPaused: isPaused),
                               accessories: MeetingsListLogic.accessories(for: record, folderName: folder, matchCount: matchCount,
                                                                          recordingIsLive: recordingIsLive, isStarting: isStarting,
                                                                          isPaused: isPaused,
                                                                          fixedColumns: true,
                                                                          locale: locale, timeZone: timeZone),
                               primary: .open("Open meeting"), text: nil, hasDetails: false)
        case .cotypist(let record):
            let text = record.acceptances.map { $0.contextBefore + $0.text }.joined(separator: "\n")
            var accessories: [TranscriberListAccessory] = []
            if !record.targetAppName.isEmpty { accessories.append(.text(record.targetAppName)) }
            return ActivityRow(id: entry.id, kind: .cotypist, time: time,
                               title: title(record.acceptances.last.map { $0.contextBefore + $0.text } ?? "Cotypist"),
                               icon: .symbol("text.cursor"), accessories: accessories + tail(),
                               primary: .copy("Copy sentences"), text: text, hasDetails: true)
        case .quill(let record):
            let turns = "\(record.turnCount) \(record.turnCount == 1 ? "turn" : "turns")"
            return ActivityRow(id: entry.id, kind: .quill, time: time,
                               title: title(record.turns.first?.question ?? "Quill conversation"),
                               icon: .symbol("quote.bubble"), accessories: [.text(turns)] + tail(),
                               primary: .copy("Copy answer"), text: record.turns.last?.answer,
                               hasDetails: true)
        }
    }

    private static func dictationRow(_ record: DictationRecord, id: String, time: String, showsKind: Bool) -> ActivityRow {
        var accessories: [TranscriberListAccessory] = []
        if let trace = record.computerUseTrace, record.source != "quil" {
            accessories.append(.text(DictationDetailLogic.displayFinalStatus(trace.finalStatus)))
        }
        if let app = record.targetAppName, !app.isEmpty { accessories.append(.tag(app, .neutral)) }
        if let origin = SyncOriginDisplay.badgeLabel(forDictationSource: record.source) {
            accessories.append(.tag(origin, .accent))
        }
        let kind = dictationKind(record.source)
        if !showsKind && kind != "Dictation" { accessories.append(.tag(kind, .neutral)) }
        return ActivityRow(id: id, kind: .dictation, time: time, title: title(record.rawText),
                           icon: showsKind ? .symbol(dictationSymbol(record.source)) : nil,
                           accessories: accessories, primary: .copy("Copy"), text: record.rawText, hasDetails: true)
    }

    /// The activity feed glyph of a dictation's kind, which stands in for the kind's tag there.
    static func dictationSymbol(_ source: String) -> String {
        switch source {
        case "cua": return "cursorarrow.click"
        case "quil": return "quote.bubble"
        // A finished meeting draws the plain waveform, so a voice note takes the tape.
        case "voice_note": return "recordingtape"
        default: return "mic"
        }
    }

    /// The kind a dictation's source names: a computer-use command, a Quill rewrite, a voice
    /// note or a plain dictation.
    static func dictationKind(_ source: String) -> String {
        switch source {
        case "cua": return "CUA"
        case "quil": return "Quill"
        case "voice_note": return "Voice note"
        default: return "Dictation"
        }
    }

    /// Entries by local day, newest day first and newest entry first within a day.
    static func dayGroups(_ entries: [TimelineEntry], now: Date = Date(), calendar: Calendar = .current) -> [ActivityDayGroup] {
        let today = calendar.startOfDay(for: now)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)
        var byDay: [Date: [TimelineEntry]] = [:]
        for entry in entries {
            let date = MeetingBrowserLogic.parseDate(entry.timestamp) ?? .distantPast
            byDay[calendar.startOfDay(for: date), default: []].append(entry)
        }
        return byDay.keys.sorted(by: >).map { day in
            let header: String
            if day == today {
                header = "Today"
            } else if day == yesterday {
                header = "Yesterday"
            } else {
                header = day.formatted(.dateTime.weekday(.wide).day().month(.wide))
            }
            let sorted = (byDay[day] ?? []).sorted {
                (MeetingBrowserLogic.parseDate($0.timestamp) ?? .distantPast) > (MeetingBrowserLogic.parseDate($1.timestamp) ?? .distantPast)
            }
            return ActivityDayGroup(id: day, header: header, entries: sorted)
        }
    }

    /// The search bar's count wording for Dictations: occurrences apart from records, such as
    /// "15 matches in 13 dictations". Nil when nothing was counted.
    static func searchCountLabel(matches: Int, records: Int) -> String? {
        guard matches > 0 else { return nil }
        let nouns = records == 1 ? "dictation" : "dictations"
        return "\(TranscriberMatchCount.label(matches)) in \(records) \(nouns)"
    }

    /// The action bar's record count while searching: "13 of 32 dictations", so the figure never
    /// reads as the number of occurrences. Otherwise the plain total.
    static func barCountLabel(shown: Int, total: Int, searching: Bool) -> String {
        let noun = total == 1 ? "dictation" : "dictations"
        return searching ? "\(shown) of \(total) \(noun)" : "\(total) \(noun)"
    }

    /// The selected row: the stored one while it is still listed, else the first row.
    static func effectiveSelection(_ stored: String?, order: [String]) -> String? {
        if let stored, order.contains(stored) { return stored }
        return order.first
    }

    /// The row that wears the plate: the one a person moved to, or the first result of a search.
    /// Nil at rest, so a page that just opened marks nothing.
    static func chosenRow(_ stored: String?, order: [String], query: String) -> String? {
        if let stored, order.contains(stored) { return stored }
        return query.trimmingCharacters(in: .whitespaces).isEmpty ? nil : order.first
    }
}

// MARK: - 4. ACTIONS
/// One command of a row as the action panel lists it, without what it does.
struct ActivityActionItem: Equatable {
    enum ID: String, Equatable {
        case open, copy, paste, details, copyTrace, delete
    }

    let id: ID
    let title: String
    let symbol: String
    var shortcut: TranscriberShortcut? = nil
    var isDestructive = false
    var isEnabled = true
}

// MARK: - 4b. PANEL HEADER AND PASTE DESTINATION
/// What the action panel header names for a selected activity row: the day and time of the
/// selection and its source (the app), such as "Today at 16:42 · Notes".
enum ActivityPanelLogic {
    static func dayWord(for date: Date, now: Date = Date(), locale: Locale = .current,
                        timeZone: TimeZone = .current) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        if calendar.isDate(date, inSameDayAs: now) { return "Today" }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
           calendar.isDate(date, inSameDayAs: yesterday) { return "Yesterday" }
        let style = Date.FormatStyle(locale: locale, timeZone: timeZone)
        return date.formatted(style.day().month(.abbreviated))
    }

    static func sourceLabel(for row: ActivityRow, entry: TimelineEntry) -> String {
        if case .dictation(let record) = entry,
           let app = record.targetAppName?.trimmingCharacters(in: .whitespacesAndNewlines), !app.isEmpty {
            return app
        }
        switch entry {
        case .dictation(let record):
            let kind = ActivityListLogic.dictationKind(record.source)
            return kind == "Dictation" ? "Notes" : kind
        case .meeting: return "Meeting"
        case .cotypist: return "Cotypist"
        case .quill: return "Quill"
        }
    }

    /// The selected row's panel header, or nil when it cannot be timed.
    static func selectionHeader(
        row: ActivityRow,
        entry: TimelineEntry,
        now: Date = Date(),
        locale: Locale = .current,
        timeZone: TimeZone = .current
    ) -> String? {
        guard let date = MeetingBrowserLogic.parseDate(entry.timestamp) else { return nil }
        let day = dayWord(for: date, now: now, locale: locale, timeZone: timeZone)
        let time = ActivityListLogic.time(entry.timestamp, locale: locale, timeZone: timeZone)
        return "\(day) at \(time) · \(sourceLabel(for: row, entry: entry))"
    }
}

/// The paste action names the destination when the app in front is known ("Paste into Mail") and
/// falls back to the generic front-app wording otherwise.
enum PasteDestinationLogic {
    static let genericTitle = "Paste to front app"

    static func actionTitle(destinationName: String?) -> String {
        guard let name = destinationName?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty else {
            return genericTitle
        }
        return "Paste into \(name)"
    }

    #if DEBUG
    /// The name a fixture picture shows, so the app in front of the drawing Mac never lands in it.
    @MainActor static var fixtureDestinationName: String?
    #endif

    /// The app that was in front before this window, when another app is available.
    @MainActor
    static func currentDestinationName(ownBundleID: String? = Bundle.main.bundleIdentifier) -> String? {
        #if DEBUG
        if let fixtureDestinationName { return fixtureDestinationName }
        #endif
        guard let app = NSWorkspace.shared.frontmostApplication else { return nil }
        if let ownBundleID, app.bundleIdentifier == ownBundleID { return nil }
        let name = app.localizedName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return name.isEmpty ? nil : name
    }
}

/// The Dictations screen's grouped commands: setup actions live one level down under Setup, so
/// App formatting and sync stay reachable without crowding the top-level screen actions.
enum DictationScreenLogic {
    static let setupTitle = "Setup"
    static let formattingTitle = "App formatting…"
}

/// Actions Delete first and destructive items last. The paste action's title comes from the
/// resolved destination.
enum ActivityActionLogic {
    /// The actions of one row, Return's first and the destructive one last. A meeting has no
    /// delete here: it is deleted from its own page, as before. The paste action names the
    /// destination when the front app is known.
    static func items(for row: ActivityRow, entry: TimelineEntry, isExpanded: Bool = false,
                      pasteDestination: String? = nil) -> [ActivityActionItem] {
        var items: [ActivityActionItem] = []
        switch row.primary {
        case .open(let label):
            items.append(ActivityActionItem(id: .open, title: label, symbol: "arrow.up.right.square",
                                            shortcut: ActivityShortcuts.primary))
        case .copy(let label):
            items.append(ActivityActionItem(id: .copy, title: label, symbol: "doc.on.doc", shortcut: ActivityShortcuts.primary,
                                            isEnabled: !(row.text ?? "").isEmpty))
            items.append(ActivityActionItem(id: .paste, title: PasteDestinationLogic.actionTitle(destinationName: pasteDestination),
                                            symbol: "arrow.down.doc",
                                            shortcut: ActivityShortcuts.paste, isEnabled: !(row.text ?? "").isEmpty))
        }
        if row.hasDetails {
            items.append(ActivityActionItem(id: .details, title: detailsTitle(row, isExpanded: isExpanded),
                                            symbol: isExpanded ? "chevron.up" : "chevron.down",
                                            shortcut: ActivityShortcuts.details))
        }
        if case .dictation(let record) = entry, record.computerUseTrace != nil, record.source != "quil" {
            items.append(ActivityActionItem(id: .copyTrace, title: "Copy CUA trace", symbol: "list.bullet.clipboard"))
        }
        if let delete = deleteItem(for: entry) {
            items.append(delete)
        }
        return items
    }

    /// What Command-Y does to a row, named alike by the bar and the Actions panel.
    static func detailsTitle(_ row: ActivityRow, isExpanded: Bool) -> String {
        let noun = row.kind == .quill ? "conversation" : "details"
        return isExpanded ? "Hide \(noun)" : "Show \(noun)"
    }

    /// The bar's offer to read the selected row in full, or nil for a row with nothing to open.
    static func detailsHint(for row: ActivityRow?, expanded: Set<String>) -> String? {
        guard let row, row.hasDetails else { return nil }
        return detailsTitle(row, isExpanded: expanded.contains(row.id))
    }

    private static func deleteItem(for entry: TimelineEntry) -> ActivityActionItem? {
        let title: String
        var enabled = true
        switch entry {
        case .meeting: return nil
        case .dictation: title = "Delete dictation…"
        case .cotypist: title = "Remove from activity…"
        case .quill: title = "Delete Quill conversation…"
        }
        return ActivityActionItem(id: .delete, title: title, symbol: "trash", shortcut: ActivityShortcuts.delete,
                                  isDestructive: true, isEnabled: enabled)
    }

    /// What the confirmation of a delete asks and says.
    static func deleteConfirmation(for entry: TimelineEntry) -> (title: String, button: String, message: String) {
        switch entry {
        case .dictation:
            return ("Delete dictation", "Delete", "Are you sure you want to delete this dictation? This cannot be undone.")
        case .cotypist:
            return ("Remove from activity", "Remove", "The accepted Cotypist suggestions of this run leave the activity feed.")
        case .quill:
            return ("Delete Quill conversation", "Delete", "Every question and answer of this conversation will be deleted.")
        case .meeting(let record):
            return (MeetingDeleteCopy.title, MeetingDeleteCopy.button, MeetingDeleteCopy.message(meetingTitle: record.title))
        }
    }
}

// MARK: - 5. KEYS
enum ActivityKeyLogic {
    enum Outcome: Equatable {
        case moveUp, moveDown, runPrimary, closeChat, clearQuery, toggleChat, toggleActions, itemMenu
        case action(TranscriberShortcut)
        case ignore
    }

    /// What a key does on the list while the action panel is closed. Escape closes the composer
    /// first, then clears the search; the list leaves it alone after that, as the Meetings list does.
    static func outcome(
        for command: TranscriberListCommand,
        focus: TranscriberKeyRouting.Focus,
        chatOpen: Bool,
        hasQuery: Bool,
        hasRows: Bool
    ) -> Outcome {
        switch command {
        case .moveUp: return hasRows ? .moveUp : .ignore
        case .moveDown: return hasRows ? .moveDown : .ignore
        case .activate: return hasRows ? .runPrimary : .ignore
        case .escape:
            if chatOpen { return .closeChat }
            return hasQuery ? .clearQuery : .ignore
        case .itemMenu:
            return hasRows ? .itemMenu : .ignore
        case .shortcut(let shortcut):
            if shortcut == ActivityShortcuts.ask { return .toggleChat }
            if focus == .multiLineEditor { return .ignore }
            if shortcut == ActivityShortcuts.actions { return .toggleActions }
            return .action(shortcut)
        }
    }
}

// MARK: - 6. STATS LINE
/// One gray figure of the header line, opening its Insights section when clicked.
struct ActivityStat: Equatable {
    /// The figure, drawn in the primary ink: "93".
    let value: String
    /// What it counts, in gray: "words dictated".
    let label: String
    let section: InsightsSection
    let help: String

    var text: String { "\(value) \(label)" }
}

enum ActivityStatsLogic {
    static func stats(dictation: DictationStats, meetings: MeetingStats, showsMeetings: Bool) -> [ActivityStat] {
        var stats = [
            ActivityStat(value: "\(dictation.currentStreakDays)", label: "day streak", section: .streak, help: "Open streak insights"),
            ActivityStat(value: wordCount(dictation.totalWords), label: dictation.totalWords == 1 ? "word dictated" : "words dictated",
                         section: .words, help: "Open word activity insights"),
            ActivityStat(value: String(format: "%.0f", dictation.averageWPM), label: "avg WPM", section: .pace,
                         help: "Open speaking pace insights"),
        ]
        if showsMeetings {
            stats.append(ActivityStat(value: "\(meetings.totalMeetings)", label: meetings.totalMeetings == 1 ? "meeting" : "meetings",
                                      section: .meetings, help: "Open meeting insights"))
        }
        return stats
    }

    static func wordCount(_ count: Int) -> String {
        count >= 1000 ? String(format: "%.1fk", Double(count) / 1000.0) : "\(count)"
    }
}

// MARK: - 7. NOTICE
/// The notice the action bar of a list screen carries: a failed iCloud sync on Meetings and
/// Dictations until it syncs again, otherwise an invitation until it is set up or dismissed.
/// Both dismissals are saved in the config, so a notice that was closed stays closed.
enum ActivityNotice: Equatable {
    case formatting, sync, iCloudFailed

    /// A failed iCloud sync comes first, since the search bars no longer show sync state. Then
    /// Dictations invites to app formatting first, then to iPhone sync once formatting is set up
    /// or skipped. Once either setup tip is dismissed for the session, the slot stays quiet so a
    /// second setup tip never takes its place. The shared notice draws Set up as an outlined
    /// secondary button and the setup commands stay reachable under Setup in the Actions panel.
    static func current(tab: DashboardTab, formattingInvited: Bool, syncInvited: Bool,
                        iCloudFailed: Bool = false, sessionSuppressed: Bool = false) -> ActivityNotice? {
        if iCloudFailed, [.meetings, .dictations].contains(tab) { return .iCloudFailed }
        switch tab {
        case .dictations:
            if sessionSuppressed { return nil }
            if formattingInvited { return .formatting }
            return syncInvited ? .sync : nil
        default: return nil
        }
    }

    static func formattingInvited(_ config: AppConfig) -> Bool {
        !config.dictationFormattingSetupDismissed
            && config.dictationAppFormattingRules.isEmpty
            && config.resolvedOnboardingUseCase.includesDictation
    }

    static func syncInvited(_ config: AppConfig) -> Bool {
        config.showIOSCompanionPrompt
    }
}

/// The action-bar notice for a list screen: a formatting invitation, the sync card or a failed
/// sync line, all drawn through `TranscriberNotice` except the sync card.
extension ActivityNotice {
    @MainActor
    func noticeView(appState: AppState, controller: TranscriberController) -> AnyView {
        switch self {
        case .formatting:
            return AnyView(TranscriberNotice(
                style: .info,
                presentation: .bar,
                message: "Format words per app",
                actionTitle: "Set up",
                action: { controller.openDictationFormattingSettings() },
                dismissHelp: "Skip app formatting",
                onDismiss: {
                    appState.dictationsSetupTipsDismissed = true
                    controller.dismissDictationFormattingSetup()
                },
                help: "Prefer lowercase messages or fewer final periods? Set up formatting for your most-used apps."
            ))
        case .sync:
            return AnyView(IPhoneBridgeCard(appState: appState, controller: controller, compact: true))
        case .iCloudFailed:
            return AnyView(TranscriberNotice(
                style: .failure,
                presentation: .bar,
                message: "iCloud sync failed",
                symbol: "cloudSlash",
                actionTitle: appState.isICloudSyncInProgress ? "Retrying…" : "Try again",
                actionIsEnabled: !appState.isICloudSyncInProgress,
                action: { controller.performICloudSync() }
            ))
        }
    }
}

/// The Dismiss of a notice. It stays at actual size with its notice on a zoom exempt surface.
struct ActivityNoticeCloseButton: View {
    /// The smallest hit target a control may take, at actual size.
    static let minimumSide: CGFloat = 24
    let help: String
    let action: () -> Void
    @Environment(\.transcriberZoomExempt) private var exempt
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    var body: some View {
        Button(action: action) {
            TranscriberIcon(.x, size: m.glyphSmall)
                .foregroundStyle(TranscriberTheme.textTertiary)
                .frame(width: m.rem(Self.minimumSide), height: m.rem(Self.minimumSide))
                .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet, shape: .rounded(m.cornerMedium)))
        .help(help)
        .accessibilityLabel(help)
    }
}

// MARK: - 8. PASTE TO FRONT APP
enum FrontAppPastePolicy {
    /// Transcriber hides first, so the app that was in front before it takes the paste. Until another
    /// app is in front there is nothing to paste into.
    static func canPaste(into frontBundleID: String?, ownBundleID: String?) -> Bool {
        guard let frontBundleID, !frontBundleID.isEmpty else { return false }
        return frontBundleID != ownBundleID
    }

    /// How long Transcriber waits for the app behind it to come forward, in polls of 50 milliseconds.
    static let maxPolls = 20
}
