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
import MuesliCore

// MARK: - 2. SHORTCUTS
enum ActivityShortcuts {
    /// Return copies a row's text, or opens a meeting or a Vidshot.
    static let primary = MuesliShortcut.returnKey
    static let paste = MuesliShortcut(key: .returnKey, .command)
    static let details = MuesliShortcut("y", .command)
    static let delete = MeetingsBottomEdge.deleteShortcut
    static let ask = MeetingsBottomEdge.askShortcut
    static let actions = MeetingsBottomEdge.actionsShortcut

    /// Every key the two screens answer themselves. None may belong to a menu item.
    static let listShortcuts: [MuesliShortcut] = [ask, actions, paste, details, delete]
}

// MARK: - 3. ROWS
enum ActivityKind: Equatable {
    case dictation, meeting, cotypist, quill, vidshot
}

/// What Return does on a row: text is copied, a meeting or a Vidshot opens.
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
    let icon: MuesliListIcon?
    let accessories: [MuesliListAccessory]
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

    /// The fixed trailing count column's label, using the one shared match count wording.
    static func matchCountLabel(_ count: Int) -> String {
        MuesliMatchCount.label(count)
    }

    /// The accessories a row draws beside its title. A Dictations row with a fixed count column
    /// leaves its count out of the accessories and draws it in the reserved trailing column.
    static func displayedAccessories(for row: ActivityRow) -> [MuesliListAccessory] {
        guard let count = row.fixedMatchCount, count > 0 else { return row.accessories }
        let label = matchCountLabel(count)
        return row.accessories.filter { accessory in
            if case .text(let value) = accessory, value == label { return false }
            return true
        }
    }

    static func row(
        for entry: TimelineEntry,
        showsKind: Bool = true,
        matchCount: Int? = nil,
        folders: [MeetingFolder] = [],
        searchTerms: [String] = [],
        locale: Locale = .current,
        timeZone: TimeZone = .current
    ) -> ActivityRow {
        let time = time(entry.timestamp, locale: locale, timeZone: timeZone)
        // The row model keeps the count in its tail as before, and the view moves it to the
        // fixed trailing column on Dictations rows so app chips never shift.
        let count = MuesliMatchCount.accessory(matchCount)
        // The feed's gray tail: the count, the time, then a length when the row has one.
        func tail(_ length: MuesliListAccessory? = nil) -> [MuesliListAccessory] {
            [count, showsKind ? .text(time) : nil, length].compactMap { $0 }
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
                               icon: MeetingsListLogic.icon(for: record),
                               accessories: MeetingsListLogic.accessories(for: record, folderName: folder, matchCount: matchCount,
                                                                          locale: locale, timeZone: timeZone),
                               primary: .open("Open meeting"), text: nil, hasDetails: false)
        case .cotypist(let record):
            let text = record.acceptances.map { $0.contextBefore + $0.text }.joined(separator: "\n")
            var accessories: [MuesliListAccessory] = []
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
        case .vidshot(let record):
            let seconds = Int(max(0, record.durationMs / 1000))
            return ActivityRow(id: entry.id, kind: .vidshot, time: time, title: "Vidshot",
                               icon: .symbol("video"),
                               accessories: tail(.text(String(format: "%d:%02d", seconds / 60, seconds % 60))),
                               primary: .open("Open Vidshot"), text: nil, hasDetails: false)
        }
    }

    private static func dictationRow(_ record: DictationRecord, id: String, time: String, showsKind: Bool) -> ActivityRow {
        var accessories: [MuesliListAccessory] = []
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
        return "\(MuesliMatchCount.label(matches)) in \(records) \(nouns)"
    }

    /// The action bar's record count while searching: "13 of 32 dictations", so the figure never
    /// reads as the number of occurrences. Otherwise the plain total.
    static func barCountLabel(shown: Int, total: Int, searching: Bool) -> String {
        let noun = total == 1 ? "dictation" : "dictations"
        return searching ? "\(shown) of \(total) \(noun)" : "\(total) \(noun)"
    }

    /// The Dictations header's leading period, the same period the date filter names and the
    /// figures describe, so the stats strip is never undated.
    static func periodLabel(_ filter: HistoryDateFilter) -> String {
        filter.label
    }

    /// The selected row: the stored one while it is still listed, else the first row.
    static func effectiveSelection(_ stored: String?, order: [String]) -> String? {
        if let stored, order.contains(stored) { return stored }
        return order.first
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
    var shortcut: MuesliShortcut? = nil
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
        case .vidshot: return "Vidshot"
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

    /// The app that was in front before this window, when another app is available.
    @MainActor
    static func currentDestinationName(ownBundleID: String? = Bundle.main.bundleIdentifier) -> String? {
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
    static let syncTitle = "Sync settings…"
    static let setupCommandTitles = [formattingTitle, syncTitle]
}

/// The search bar's settled count wording for Dictations: occurrences apart from the records
/// that hold them ("15 matches in 13 dictations").
enum DictationSearchSummary {
    static func label(matches: Int, records: Int) -> String? {
        ActivityListLogic.searchCountLabel(matches: matches, records: records)
    }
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
            let noun = row.kind == .quill ? "conversation" : "details"
            items.append(ActivityActionItem(id: .details, title: isExpanded ? "Hide \(noun)" : "Show \(noun)",
                                            symbol: isExpanded ? "chevron.up" : "chevron.down",
                                            shortcut: ActivityShortcuts.details))
        }
        if case .vidshot(let record) = entry {
            let busy = record.state == .recording || record.state == .processing
            items.append(ActivityActionItem(id: .copy, title: "Copy summary and transcript", symbol: "doc.on.doc",
                                            isEnabled: !busy))
        }
        if case .dictation(let record) = entry, record.computerUseTrace != nil, record.source != "quil" {
            items.append(ActivityActionItem(id: .copyTrace, title: "Copy CUA trace", symbol: "list.bullet.clipboard"))
        }
        if let delete = deleteItem(for: entry) {
            items.append(delete)
        }
        return items
    }

    private static func deleteItem(for entry: TimelineEntry) -> ActivityActionItem? {
        let title: String
        var enabled = true
        switch entry {
        case .meeting: return nil
        case .dictation: title = "Delete dictation…"
        case .cotypist: title = "Remove from activity…"
        case .quill: title = "Delete Quill conversation…"
        case .vidshot(let record):
            title = "Delete Vidshot…"
            enabled = record.state != .recording && record.state != .processing
        }
        return ActivityActionItem(id: .delete, title: title, symbol: "trash", shortcut: ActivityShortcuts.delete,
                                  isDestructive: true, isEnabled: enabled)
    }

    /// What the confirmation of a delete asks and says.
    static func deleteConfirmation(for entry: TimelineEntry) -> (title: String, button: String, message: String) {
        switch entry {
        case .dictation:
            return ("Delete Dictation", "Delete", "Are you sure you want to delete this dictation? This cannot be undone.")
        case .cotypist:
            return ("Remove from activity", "Remove", "The accepted Cotypist suggestions of this run leave the activity feed.")
        case .quill:
            return ("Delete Quill Conversation", "Delete", "Every question and answer of this conversation will be deleted.")
        case .vidshot:
            return ("Delete this Vidshot and all its files?", "Delete Vidshot",
                    "The video, narration, transcript, frames, and capture data will be deleted.")
        case .meeting:
            return ("Delete Meeting", "Delete", "")
        }
    }
}

// MARK: - 5. KEYS
enum ActivityKeyLogic {
    enum Outcome: Equatable {
        case moveUp, moveDown, runPrimary, closeChat, clearQuery, toggleChat, toggleActions, itemMenu
        case action(MuesliShortcut)
        case ignore
    }

    /// What a key does on the list while the action panel is closed. Escape closes the composer
    /// first, then clears the search; the list leaves it alone after that, as the Meetings list does.
    static func outcome(
        for command: MuesliListCommand,
        focus: MuesliKeyRouting.Focus,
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

/// The figures as one line of gray accessories, each a quiet link into Insights, optionally
/// led by the period the figures describe ("Last 7 days") so the strip is never undated.
struct ActivityStatsLine: View {
    let stats: [ActivityStat]
    var leadingPeriod: String? = nil
    let onSelect: (InsightsSection) -> Void

    var body: some View {
        HStack(spacing: MuesliTheme.spacing16) {
            if let leadingPeriod {
                Text(leadingPeriod)
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .lineLimit(1)
                    .accessibilityLabel("Period \(leadingPeriod)")
            }
            ForEach(Array(stats.enumerated()), id: \.offset) { _, stat in
                Button { onSelect(stat.section) } label: {
                    (Text(stat.value).foregroundStyle(MuesliTheme.textPrimary).fontWeight(.medium)
                        + Text(" \(stat.label)").foregroundStyle(MuesliTheme.textTertiary))
                        .font(MuesliTheme.font(size: 12))
                        .monospacedDigit()
                        .lineLimit(1)
                        .contentShape(Rectangle())
                        .accessibilityLabel(stat.text)
                }
                .buttonStyle(.plain)
                .help(stat.help)
                .accessibilityHint(stat.help)
            }
        }
        .fixedSize()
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
    /// second setup tip never takes its place. The action stays an outlined Set up button and
    /// the setup commands stay reachable under Setup in the Actions panel.
    static let setupActionIsOutlined = true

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
/// sync line, all drawn through `MuesliNotice` except the sync card.
extension ActivityNotice {
    @MainActor
    func noticeView(appState: AppState, controller: MuesliController) -> AnyView {
        switch self {
        case .formatting:
            return AnyView(MuesliNotice(
                style: .info,
                presentation: .bar,
                title: "Tip:",
                message: "format words per app",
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
            return AnyView(MuesliNotice(
                style: .failure,
                presentation: .bar,
                message: "iCloud sync failed",
                symbol: "cloudSlash",
                actionTitle: appState.isICloudSyncInProgress ? "Retrying…" : "Retry",
                actionIsEnabled: !appState.isICloudSyncInProgress,
                action: { controller.performICloudSync() }
            ))
        }
    }
}

struct ActivityNoticeCloseButton: View {
    let help: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            MuesliIcon(.x, size: MuesliTheme.glyphSmall)
                .foregroundStyle(MuesliTheme.textTertiary)
                .frame(width: rem(22), height: rem(22))
                .contentShape(Rectangle())
        }
        .buttonStyle(.muesli(.quiet))
        .help(help)
        .accessibilityLabel(help)
    }
}

// MARK: - 8. PASTE TO FRONT APP
enum FrontAppPastePolicy {
    /// Muesli hides first, so the app that was in front before it takes the paste. Until another
    /// app is in front there is nothing to paste into.
    static func canPaste(into frontBundleID: String?, ownBundleID: String?) -> Bool {
        guard let frontBundleID, !frontBundleID.isEmpty else { return false }
        return frontBundleID != ownBundleID
    }

    /// How long Muesli waits for the app behind it to come forward, in polls of 50 milliseconds.
    static let maxPolls = 20
}
