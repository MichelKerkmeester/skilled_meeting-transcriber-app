// ───────────────────────────────────────────────────────────────
// MODULE: Meetings List Layout
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The keyboard list of the Meetings screen: which items the selection walks, which bottom edge
// the screen shows, and the detail pane that follows the selection in a wide window.
// MARK: - 1. IMPORTS
import SwiftUI
import MuesliCore

// MARK: - 2. ITEMS
/// One stop of the Meetings list selection. A meeting of today appears twice, as its Today card
/// and as its list row, and the two are separate stops. The finished group adds one disclosure
/// stop below the active cards and its expanded rows only while the group is open.
enum MeetingsListItemID: Hashable {
    case today(TodayCardID)
    case todayFinishedToggle
    case meeting(Int64)

    var meetingID: Int64? {
        switch self {
        case .meeting(let id), .today(.meeting(let id)): return id
        case .today(.event), .todayFinishedToggle: return nil
        }
    }

    var todayCardID: TodayCardID? {
        if case .today(let id) = self { return id }
        return nil
    }

    var eventID: String? {
        if case .today(.event(let id)) = self { return id }
        return nil
    }
}

/// Where Command-T jumps in the Today band, and whether that stop sits behind the finished
/// disclosure and needs the group opened before the row is listed.
struct MeetingsNextMeeting: Equatable {
    let item: MeetingsListItemID
    let expandsFinished: Bool
}

/// What Return or Space does with the selected stop of the list.
enum MeetingsListActivation: Equatable {
    case toggleFinishedDisclosure
    case activateSelection
    case none
}

enum MeetingsListLogic {
    /// The order the arrow keys walk: active Today cards first in time order, then one finished
    /// disclosure when meetings are finished, then its expanded rows only while open, then every
    /// row in display order.
    static func order(
        today: TodayOverview?,
        groups: [MeetingDayGroup],
        isFinishedExpanded: Bool = false
    ) -> [MeetingsListItemID] {
        var items: [MeetingsListItemID] = []
        if let today {
            let group = TodayFinishedGroupLogic.group(today)
            items = group.active.map { MeetingsListItemID.today($0.id) }
            if group.showsDisclosure {
                items.append(.todayFinishedToggle)
                if isFinishedExpanded {
                    items += group.expandedRows.map { MeetingsListItemID.today($0.id) }
                }
            }
        }
        return items + groups.flatMap { $0.meetings.map { MeetingsListItemID.meeting($0.id) } }
    }

    /// The selection the screen draws: the stored one while it is still listed, else the first
    /// meeting row, as Raycast selects the first row of its list; the first Today card only when
    /// there is no row.
    static func effectiveSelection(_ stored: MeetingsListItemID?, order: [MeetingsListItemID]) -> MeetingsListItemID? {
        if let stored, order.contains(stored) { return stored }
        return order.first { if case .meeting = $0 { return true }; return false } ?? order.first
    }

    /// Whether a stop is one of the finished meetings' row stops.
    static func isFinishedRow(_ item: MeetingsListItemID?, today: TodayOverview?) -> Bool {
        guard let item, let cardID = item.todayCardID, let today else { return false }
        return TodayFinishedGroupLogic.group(today).finished.contains { $0.id == cardID }
    }

    /// The selection after the finished group collapses: a selected finished row hands the stop
    /// to the disclosure, which keeps keyboard focus on the control that closed the group; every
    /// other change follows the existing reconciliation rule.
    static func selectionAfterFinishedCollapse(
        stored: MeetingsListItemID?,
        effective: MeetingsListItemID?,
        today: TodayOverview?,
        previousOrder: [MeetingsListItemID],
        newOrder: [MeetingsListItemID]
    ) -> MeetingsListItemID? {
        if let stored, !newOrder.contains(stored),
           isFinishedRow(stored, today: today), newOrder.contains(.todayFinishedToggle) {
            return .todayFinishedToggle
        }
        return MuesliListSelection.reconciled(effective, previousOrder: previousOrder, newOrder: newOrder)
    }

    /// Where Command-T jumps: the Today card of the meeting that is live now, else the next
    /// active card that has not ended, else the latest finished row, opening the finished group
    /// when that row is behind the disclosure. With no finished row left the fallback stays the
    /// last card of the band. Nil when the band is not shown.
    static func nextMeetingItem(in order: [MeetingsListItemID], today: TodayOverview?, now: Date) -> MeetingsNextMeeting? {
        guard let today, let target = TodayFinishedGroupLogic.commandTarget(overview: today, now: now) else { return nil }
        let item = MeetingsListItemID.today(target.cardID)
        if target.expandsFinished {
            guard order.contains(.todayFinishedToggle) || order.contains(item) else { return nil }
            return MeetingsNextMeeting(item: item, expandsFinished: true)
        }
        guard order.contains(item) else { return nil }
        return MeetingsNextMeeting(item: item, expandsFinished: false)
    }

    /// What Return or Space does with the selected stop: the finished disclosure toggles, any
    /// other stop runs its primary action on Return, and Space does nothing elsewhere.
    static func activation(for command: MuesliListCommand, selection: MeetingsListItemID?) -> MeetingsListActivation {
        switch command {
        case .activate:
            guard let selection else { return .none }
            return selection == .todayFinishedToggle ? .toggleFinishedDisclosure : .activateSelection
        case .shortcut(let shortcut) where shortcut == MuesliShortcut(" "):
            return selection == .todayFinishedToggle ? .toggleFinishedDisclosure : .none
        default:
            return .none
        }
    }

    /// Whether a bare Space goes to the list while the search field holds the focus. The field
    /// keeps the focus after every action and menu, so Space would never reach the selected
    /// finished disclosure otherwise. An empty field loses nothing by it; once anything is typed
    /// the field keeps Space for the search.
    static func takesSpaceFromSearch(selection: MeetingsListItemID?, query: String) -> Bool {
        selection == .todayFinishedToggle && query.isEmpty
    }

    /// The detail pane needs room beside a readable list, so a narrow window hides it.
    static let detailPaneMinimumWidth: CGFloat = 820
    static let detailPaneWidth: CGFloat = 330

    static func showsDetailPane(width: CGFloat) -> Bool {
        width >= rem(detailPaneMinimumWidth)
    }

    /// The accessories of one row, left to right: a live or working state, the device a synced
    /// meeting came from, the folder when it is not the one being browsed, how often a search
    /// matches in it, the start and the length. Under Date grouping the day header carries the
    /// day, so the start is a clock time; under Folder grouping no header names the day, so the
    /// start names it too.
    static func accessories(
        for meeting: MeetingRecord,
        folderName: String?,
        matchCount: Int? = nil,
        grouping: MeetingsGrouping = .date,
        now: Date = Date(),
        locale: Locale = .current,
        timeZone: TimeZone = .current
    ) -> [MuesliListAccessory] {
        var accessories: [MuesliListAccessory] = []
        switch meeting.status {
        case .recording: accessories.append(.tag("Recording", .destructive))
        case .processing: accessories.append(.tag("Processing", .warning))
        case .failed: accessories.append(.tag("Failed", .destructive))
        case .completed, .noteOnly: break
        }
        if let origin = SyncOriginDisplay.badgeLabel(forMeetingSource: meeting.source) {
            accessories.append(.tag(origin, .accent))
        }
        if let folderName { accessories.append(.folder(folderName)) }
        if hasSavedRecording(meeting) {
            accessories.append(.symbol("speaker.wave.2", label: "Saved recording"))
        }
        if let count = MuesliMatchCount.accessory(matchCount) { accessories.append(count) }
        if let start = MeetingBrowserLogic.parseDate(meeting.startTime) {
            switch grouping {
            case .date:
                var style = Date.FormatStyle(date: .omitted, time: .shortened)
                style.locale = locale
                style.timeZone = timeZone
                accessories.append(.text(start.formatted(style)))
            case .folder:
                accessories.append(.text(datedStart(start, now: now, locale: locale, timeZone: timeZone)))
            }
        }
        if meeting.source != .granolaImport, let duration = MeetingsListFormatting.shortDuration(meeting.durationSeconds) {
            accessories.append(.text(duration))
        }
        return accessories
    }

    /// A start with its day: "Today 9:53" and "Yesterday 14:00" as the day headers say them,
    /// "Mon 6 Oct 9:53" within the year and "6 Oct 2025 9:53" before it.
    static func datedStart(_ start: Date, now: Date, locale: Locale = .current, timeZone: TimeZone = .current) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        calendar.timeZone = timeZone
        var time = Date.FormatStyle(date: .omitted, time: .shortened)
        time.locale = locale
        time.timeZone = timeZone
        let clock = start.formatted(time)
        if let relative = MeetingBrowserLogic.relativeDay(for: start, now: now, calendar: calendar) {
            return "\(relative) \(clock)"
        }
        var day = calendar.isDate(start, equalTo: now, toGranularity: .year)
            ? Date.FormatStyle().weekday(.abbreviated).day().month(.abbreviated)
            : Date.FormatStyle().day().month(.abbreviated).year()
        day.locale = locale
        day.timeZone = timeZone
        return "\(start.formatted(day)) \(clock)"
    }

    /// The match counts of meeting results by meeting id.
    static func matchCounts(_ summaries: [String: GlobalSearchMatchSummary]) -> [Int64: Int] {
        var counts: [Int64: Int] = [:]
        for (id, summary) in summaries where id.hasPrefix("meeting:") {
            if let meetingID = Int64(id.dropFirst("meeting:".count)) { counts[meetingID] = summary.count }
        }
        return counts
    }

    /// A meeting whose audio is kept on disk, which the meeting page can play.
    static func hasSavedRecording(_ meeting: MeetingRecord) -> Bool {
        guard let path = meeting.savedRecordingPath else { return false }
        return !path.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Where the Today band shows. The whole library shows the day with its calendar events;
    /// a folder shows its own meetings of today when it has any, since events belong to no
    /// folder; a search narrows the list to matches, so the band steps aside.
    static func todayBandScope(selectedFolderID: Int64?, query: String) -> TodayBandScope {
        guard query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return .hidden }
        return selectedFolderID == nil ? .library : .folder
    }

    /// The figures line waits until the library holds something to count: an empty library would
    /// otherwise show a row of zeros above its "No meetings yet" state.
    static func showsStatsLine(meetings: MeetingStats, dictation: DictationStats) -> Bool {
        meetings.totalMeetings > 0 || dictation.totalSessions > 0 || dictation.totalWords > 0
    }

    /// The meetings figure counts the whole library, so only the activity feed shows it: the
    /// meetings face already counts the list it shows in the action bar.
    static func showsMeetingsFigure(on activity: MeetingsActivityScope) -> Bool {
        activity.showsFeed
    }

    /// The scope menu marks one choice per section. A source is marked only while the meetings
    /// face shows, since picking one leaves the activity feed.
    static func marksSource(_ origin: RecordOriginFilter, current: RecordOriginFilter, showsMeetings: Bool) -> Bool {
        showsMeetings && origin == current
    }

    static func icon(for meeting: MeetingRecord) -> MuesliListIcon {
        switch meeting.status {
        case .recording: return .symbol("record.circle")
        case .processing: return .symbol("hourglass")
        case .noteOnly: return .symbol("note.text")
        case .failed: return .symbol("exclamationmark.triangle")
        case .completed: return .symbol(meeting.source == .audioImport ? "square.and.arrow.down" : "waveform")
        }
    }

    /// "Grandparent / Parent / Folder" for a meeting outside the browsed folder, else nil.
    static func folderPath(of meeting: MeetingRecord, folders: [MeetingFolder], browsedFolderID: Int64?) -> String? {
        guard let folderID = meeting.folderID, folderID != browsedFolderID else { return nil }
        return folderPath(folderID, folders: folders)
    }

    static func folderPath(_ folderID: Int64, folders: [MeetingFolder]) -> String? {
        let byID = Dictionary(folders.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        guard let folder = byID[folderID] else { return nil }
        var parts = [folder.name]
        var current = folder.parentID
        var seen: Set<Int64> = [folder.id]
        while let parentID = current, let parent = byID[parentID], seen.insert(parentID).inserted {
            parts.insert(parent.name, at: 0)
            current = parent.parentID
        }
        return parts.joined(separator: " / ")
    }
}

/// Where the Today band of the Meetings list shows, and which meetings and events it covers.
enum TodayBandScope: Equatable {
    case library
    case folder
    case hidden

    /// The calendar events the band offers: the whole library only.
    func events(_ upcoming: [UnifiedCalendarEvent]) -> [UnifiedCalendarEvent] {
        self == .library ? upcoming : []
    }

    /// The library always shows the band, with its quiet line on an empty day; a folder only
    /// when it has a meeting today.
    func shows(_ overview: TodayOverview) -> Bool {
        switch self {
        case .library: return true
        case .folder: return !overview.isEmpty
        case .hidden: return false
        }
    }
}

// MARK: - 3. BOTTOM EDGE
/// Which control owns the bottom edge. On the Meetings list and its activity feed, Dictations and a meeting
/// page the action bar takes it and the chat composer floats over it as a panel with Command-J; the
/// People directory and search results keep the docked composer. The composer stays mounted, folded, so its native editor,
/// draft, selection and undo history follow the person between screens and survive the panel
/// closing.
enum MeetingsBottomEdge {
    enum Composer: Equatable {
        /// Not part of this screen.
        case none
        /// Docked along the bottom edge, as on every browsing screen.
        case docked
        /// Mounted but folded away under the action bar.
        case collapsed
        /// Opened by Command-J as a floating panel anchored to the action bar.
        case panel

        /// Only the docked composer takes room from the page; the panel floats over it.
        var takesPageSpace: Bool { self == .docked }
        var floats: Bool { self == .panel }
    }

    /// The widest the floating composer panel grows, so it reads as a panel beside the page.
    static let panelWidth: CGFloat = ChatPopoverMetrics.panelWidth

    static let askShortcut = MuesliShortcut("j", .command)
    static let actionsShortcut = MuesliShortcut("k", .command)
    static let newMeetingShortcut = MuesliShortcut("n", .command)
    static let renameShortcut = MuesliShortcut("r", .command)
    static let moveShortcut = MuesliShortcut("m", [.command, .shift])
    static let deleteShortcut = MuesliShortcut("x", .control)
    /// Stop belongs to the Meeting menu; the list shows its key and leaves it to the menu.
    static let stopShortcut = MuesliShortcut(".", .command)
    /// Stop and discard belongs to the Meeting menu too. Option on Stop's key reads as "Stop,
    /// differently", while the row sits apart from Stop so the key is the only thing they share.
    static let discardShortcut = MuesliShortcut(".", [.command, .option])
    /// Selects the meeting that is live now, or the next one that has not ended.
    static let todayShortcut = MuesliShortcut("t", .command)
    /// Copies the selected meeting's summary: the key a meeting page copies its notes with.
    static let copySummaryShortcut = MuesliShortcut("c", [.command, .shift])
    /// Switches the capture mode of the selected Today card or the live meeting.
    static let captureModeShortcut = MeetingCaptureModeControl.shortcut
    /// Switches the list between Date and Folder grouping.
    static let groupingShortcut = MuesliShortcut("g", [.command, .option])

    /// Every key the Meetings list answers itself. None may belong to a menu item.
    static let listShortcuts: [MuesliShortcut] = [
        askShortcut, actionsShortcut, newMeetingShortcut, renameShortcut, moveShortcut, deleteShortcut, todayShortcut,
        copySummaryShortcut, captureModeShortcut, groupingShortcut,
    ]

    /// `documentOpen` is true while the window shows a meeting page, from the Meetings list,
    /// its activity feed or a search.
    static func layout(
        tab: DashboardTab,
        navigation: MeetingsNavigationState,
        searchActive: Bool,
        showsPeople: Bool,
        chatPanelOpen: Bool,
        documentOpen: Bool = false
    ) -> (composer: Composer, showsActionBar: Bool) {
        if documentOpen { return (chatPanelOpen ? .panel : .collapsed, true) }
        guard [.dictations, .meetings, .people].contains(tab) else { return (.none, false) }
        guard !searchActive else { return (.docked, false) }
        if tab == .meetings, navigation != .browser || showsPeople { return (.docked, false) }
        return (chatPanelOpen ? .panel : .collapsed, true)
    }
}

/// What the action bar shows, published by the list screen or the open meeting page for the
/// dashboard that draws the bar under the composer.
struct MeetingsActionBarContent: Equatable {
    var title: String
    var detail: String?
    var toast: String?
    /// A standing key hint the bar names before the item actions, such as Group by with its shortcut.
    var hintLabel: String? = nil
    var hintShortcut: MuesliShortcut? = nil
    /// An action offered beside the toast, such as Undo after a split.
    var toastActionLabel: String? = nil
    /// A second action the bar names before the primary one, such as Move with its shortcut.
    var secondaryLabel: String? = nil
    var secondaryShortcut: MuesliShortcut? = nil
    var primaryLabel: String?
}

/// The state the Meetings list and the meeting page share with the dashboard: the bottom edge
/// belongs to the dashboard, which keeps the one chat composer, while the screen knows its
/// selection and actions. Only one of the two screens shows at a time.
@MainActor
@Observable
final class MeetingsListChrome {
    var showsPeople = false
    var chatPanelOpen = false
    var bar: MeetingsActionBarContent?
    /// Bumped by the bar; the list answers with the selected item's primary action.
    var primaryRequest = 0
    /// Bumped by the bar; the list opens or closes its action panel.
    var actionsRequest = 0
    /// Bumped by the bar; the screen runs the second action the bar names.
    var secondaryRequest = 0
    /// Bumped by the bar; the screen runs the key hint the bar names.
    var hintRequest = 0
    /// Bumped by the bar; the screen runs the action beside a toast, such as Undo.
    var toastActionRequest = 0
    /// Bumped when the composer opens, so it takes the caret.
    var chatFocusRequest = 0

    func toggleChatPanel() {
        chatPanelOpen.toggle()
        if chatPanelOpen { chatFocusRequest &+= 1 }
    }

    /// Folds the composer away again; its draft stays in the one mounted composer.
    func closeChatPanel() {
        chatPanelOpen = false
    }
}

// MARK: - 4. OPEN PANEL
/// A panel the Meetings list or a meeting page opens as it appears. The app always starts with
/// none; the screenshot reference sets one to draw the action panel and the chat panel.
enum MeetingsListOpenPanel {
    case none, actions, chat
}

private struct MeetingsListOpenPanelKey: EnvironmentKey {
    static let defaultValue = MeetingsListOpenPanel.none
}

/// Text typed into the action panel a meeting page opens as it appears, so the screenshot
/// reference can draw a filtered panel. The app never sets it.
private struct MeetingsListOpenPanelQueryKey: EnvironmentKey {
    static let defaultValue: String? = nil
}

private struct MeetingsListRenderSelectionKey: EnvironmentKey {
    static let defaultValue: MeetingsListItemID? = nil
}

private struct MeetingsListCollapsedSectionsKey: EnvironmentKey {
    static let defaultValue: Set<String>? = nil
}

extension EnvironmentValues {
    var meetingsListOpenPanel: MeetingsListOpenPanel {
        get { self[MeetingsListOpenPanelKey.self] }
        set { self[MeetingsListOpenPanelKey.self] = newValue }
    }

    var meetingsListOpenPanelQuery: String? {
        get { self[MeetingsListOpenPanelQueryKey.self] }
        set { self[MeetingsListOpenPanelQueryKey.self] = newValue }
    }

    /// The list stop a fixture render highlights without a click. Nil leaves the list's own
    /// selection in charge; the app never sets it.
    var meetingsListRenderSelection: MeetingsListItemID? {
        get { self[MeetingsListRenderSelectionKey.self] }
        set { self[MeetingsListRenderSelectionKey.self] = newValue }
    }

    /// The folder sections a fixture render draws folded. Nil leaves the list's own fold state
    /// in charge; the app never sets it.
    var meetingsListCollapsedSections: Set<String>? {
        get { self[MeetingsListCollapsedSectionsKey.self] }
        set { self[MeetingsListCollapsedSectionsKey.self] = newValue }
    }
}

// MARK: - 5. PREVIEW COPY
/// What "Copy summary" puts on the pasteboard: the section under the notes' summary heading as
/// markdown, else the whole text the pane draws, the notes, the agenda or the transcript.
enum MeetingsPreviewCopy {
    /// How long the pane's copy button shows its check.
    static let confirmationSeconds: Double = 1.5

    struct Copy: Equatable {
        let text: String
        /// What the action bar names: "summary", "notes", "agenda" or "transcript".
        let what: String

        var toast: String { "Copied the \(what)" }
    }

    /// Whether the pane has any text to copy: the notes, the agenda or the transcript. It stops at
    /// the first character that is not white space, so a render or a keypress never parses notes.
    static func hasText(_ meeting: MeetingRecord) -> Bool {
        [meeting.formattedNotes, meeting.manualNotes, meeting.rawTranscript]
            .contains { $0.contains { !$0.isWhitespace } }
    }

    /// The button and action title: "Copy summary" when the notes have a summary section, which
    /// is what a copy takes, else "Copy notes" for the whole text.
    @MainActor
    static func title(for meeting: MeetingRecord) -> String {
        hasSummary(meeting) ? "Copy summary" : "Copy notes"
    }

    /// Whether the notes have a summary section, kept per meeting and notes text. The same notes
    /// compare as one shared string, so a render or a keypress reads the answer back without
    /// parsing the notes again; changed notes are parsed once.
    @MainActor
    static func hasSummary(_ meeting: MeetingRecord) -> Bool {
        if let known = summaryCache[meeting.id], known.notes == meeting.formattedNotes { return known.hasSummary }
        let found = summarySection(meeting.formattedNotes) != nil
        if summaryCache.count >= summaryCacheLimit { summaryCache.removeAll(keepingCapacity: true) }
        summaryCache[meeting.id] = (meeting.formattedNotes, found)
        return found
    }

    @MainActor private static var summaryCache: [Int64: (notes: String, hasSummary: Bool)] = [:]
    private static let summaryCacheLimit = 256

    static func copy(for meeting: MeetingRecord) -> Copy {
        if let summary = summarySection(meeting.formattedNotes) {
            return Copy(text: summary, what: "summary")
        }
        return Copy(text: MeetingsDetailPane.notesMarkdown(meeting),
                    what: MeetingsDetailPane.summaryTitle(meeting).lowercased())
    }

    /// The markdown under the first heading that names a summary, such as "## Summary" or
    /// "### Meeting Summary:", up to the next heading of the same or a higher level, without the
    /// heading itself. Nil when no heading names one or its section is empty; a failed or
    /// unavailable summary's heading names none, and headings inside code fences are not headings.
    static func summarySection(_ markdown: String) -> String? {
        let lines = markdown.components(separatedBy: "\n")
        var inFence = false
        var start: Int?
        var level = 0
        var end = lines.count
        for (index, line) in lines.enumerated() {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("```") || trimmed.hasPrefix("~~~") { inFence.toggle(); continue }
            guard !inFence, let heading = heading(trimmed) else { continue }
            if start == nil {
                if namesSummary(heading.text) { start = index + 1; level = heading.level }
            } else if heading.level <= level {
                end = index
                break
            }
        }
        guard let start, start <= end else { return nil }
        let body = lines[start..<end].joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        return body.isEmpty ? nil : body
    }

    /// An ATX heading's level and its text without closing hashes, bold marks or a trailing colon.
    static func heading(_ line: String) -> (level: Int, text: String)? {
        let hashes = line.prefix { $0 == "#" }.count
        guard (1...6).contains(hashes) else { return nil }
        let rest = line.dropFirst(hashes)
        guard rest.isEmpty || rest.first == " " else { return nil }
        var text = rest.trimmingCharacters(in: .whitespaces)
        while text.hasSuffix("#") { text.removeLast() }
        text = text.replacingOccurrences(of: "**", with: "").replacingOccurrences(of: "__", with: "")
        text = text.trimmingCharacters(in: .whitespaces)
        if text.hasSuffix(":") { text.removeLast() }
        return (hashes, text.trimmingCharacters(in: .whitespaces))
    }

    static func namesSummary(_ text: String) -> Bool {
        let words = text.lowercased().split(whereSeparator: { !$0.isLetter })
        guard let index = words.firstIndex(of: "summary") else { return false }
        let next = words.index(after: index)
        return next == words.endIndex || !["failed", "unavailable"].contains(words[next])
    }
}

// MARK: - 6. DETAIL PANE
/// The pane on the right of a wide Meetings list. It follows the selection: a meeting shows its
/// title, status, date, people, folder and template, then its whole notes as the meeting page
/// draws them, scrolling under the pinned facts; a calendar event its time, guests and link.
struct MeetingsDetailPane: View {
    let meeting: MeetingRecord?
    let event: UnifiedCalendarEvent?
    let folders: [MeetingFolder]
    let controller: MuesliController
    /// People to show without asking the store, for a picture of the pane.
    var presetPeople: [String]? = nil
    /// Copies the meeting's summary and answers whether the pasteboard took it; nil hides the button.
    var onCopySummary: ((MeetingRecord) -> Bool)? = nil
    @State private var people: [String] = []
    @State private var showsAllPeople = false
    /// The meeting whose summary was just copied, so its button shows a check for a moment.
    @State private var copiedMeetingID: Int64?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let meeting {
                meetingDetail(meeting)
            } else if let event {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) { eventDetail(event) }
                        .padding(.horizontal, rem(18))
                        .padding(.vertical, rem(16))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else {
                Text("Nothing selected")
                    .font(MuesliTheme.callout())
                    .foregroundStyle(MuesliTheme.textTertiary)
                    .padding(.horizontal, rem(18))
                    .padding(.vertical, rem(16))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(MuesliTheme.backgroundBase)
        .task(id: meeting?.id) {
            showsAllPeople = false
            copiedMeetingID = nil
            if let presetPeople { people = presetPeople; return }
            people = []
            guard let id = meeting?.id else { return }
            let found = (try? await controller.meetingParticipants(meetingID: id)) ?? []
            guard !Task.isCancelled else { return }
            people = found.map(\.displayName)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Details")
    }

    @ViewBuilder
    private func meetingDetail(_ meeting: MeetingRecord) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: rem(8)) {
                heading(meeting.title, status: meeting.status.displayLabel)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let onCopySummary {
                    copySummaryButton(meeting, perform: onCopySummary)
                }
            }
            keyGrid {
                field("Date", Self.dateLine(meeting))
                peopleField
                field("Folder", meeting.folderID.flatMap { MeetingsListLogic.folderPath($0, folders: folders) } ?? "None")
                if let template = meeting.selectedTemplateName, !template.isEmpty {
                    field("Template", template)
                }
            }
            // A label like the fact keys, so it never reads as a heading beside the notes' own.
            Text(Self.summaryTitle(meeting))
                .font(MuesliTheme.font(size: 12))
                .foregroundStyle(MuesliTheme.textTertiary)
        }
        .padding(.horizontal, rem(18))
        .padding(.top, rem(16))
        let notes = Self.notesMarkdown(meeting)
        if notes.isEmpty {
            Text("No notes yet.")
                .font(MuesliTheme.callout())
                .foregroundStyle(MuesliTheme.textTertiary)
                .padding(.horizontal, rem(18))
                .padding(.top, rem(6))
        } else {
            // The meeting page's own renderer, so headings, bold, lists, checkboxes and quotes read
            // the same in the pane; it scrolls on its own under the pinned facts.
            MeetingNotesView(markdown: notes, alignsToPageEdge: true, compact: true, verticalInset: 6)
                // A new meeting opens at the top of its notes, not where the last one was left.
                .id(meeting.id)
                .padding(.horizontal, rem(18))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    /// The quiet icon button beside the title that copies the summary, or the notes when they
    /// have none; it shows a check for a moment after a copy, while the action bar names what was copied.
    private func copySummaryButton(_ meeting: MeetingRecord, perform: @escaping (MeetingRecord) -> Bool) -> some View {
        let copied = copiedMeetingID == meeting.id
        let canCopy = MeetingsPreviewCopy.hasText(meeting)
        let title = MeetingsPreviewCopy.title(for: meeting)
        return Button {
            guard perform(meeting) else { return }
            copiedMeetingID = meeting.id
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(MeetingsPreviewCopy.confirmationSeconds))
                if copiedMeetingID == meeting.id { copiedMeetingID = nil }
            }
        } label: {
            Image(systemName: copied ? "checkmark" : "doc.on.doc")
                .font(.system(size: rem(12), weight: .medium))
                .frame(width: rem(24), height: rem(24))
        }
        .buttonStyle(.muesli(.quiet))
        .disabled(!canCopy)
        .help("\(title) (\(MeetingsBottomEdge.copySummaryShortcut.label))")
        .accessibilityLabel(copied ? "Copied" : title)
    }

    /// Two names and a count; the count opens the whole list, and a hover shows it too.
    private var peopleField: some View {
        let shown = Self.peopleNames(people)
        let summary = Self.peopleSummary(people)
        return HStack(alignment: .firstTextBaseline, spacing: rem(10)) {
            Text("People")
                .font(MuesliTheme.font(size: 12))
                .foregroundStyle(MuesliTheme.textTertiary)
                .frame(width: rem(80), alignment: .leading)
            if shown.isEmpty {
                fieldValue("None added")
            } else if showsAllPeople || summary.hidden == 0 {
                fieldValue(shown.joined(separator: ", "))
            } else {
                HStack(alignment: .firstTextBaseline, spacing: rem(6)) {
                    fieldValue(summary.shown).lineLimit(1)
                    Button { showsAllPeople = true } label: {
                        Text("+\(summary.hidden)")
                            .font(MuesliTheme.font(size: 12, weight: .medium))
                            .foregroundStyle(MuesliTheme.accentText)
                            .padding(.horizontal, rem(6))
                            .frame(minHeight: rem(20))
                    }
                    // The quiet style's fill on hover and press, as muesli's links keep.
                    .buttonStyle(.muesli(.quiet))
                    .help("Show everyone")
                    .accessibilityLabel("Show \(summary.hidden) more people")
                }
            }
        }
        .padding(.vertical, rem(1.75))
        .help(people.joined(separator: "\n"))
        .accessibilityElement(children: .combine)
    }

    private func fieldValue(_ value: String) -> Text {
        Text(value)
            .font(MuesliTheme.font(size: 12))
            .foregroundStyle(MuesliTheme.textSecondary)
    }

    @ViewBuilder
    private func eventDetail(_ event: UnifiedCalendarEvent) -> some View {
        heading(event.title, status: "Coming up")
        keyGrid {
            field("Time", "\(event.startDate.formatted(date: .abbreviated, time: .shortened)) to \(event.endDate.formatted(date: .omitted, time: .shortened))")
            field("People", event.attendees.isEmpty ? "None listed" : event.attendees.map(\.displayName).joined(separator: ", "))
            if let host = event.meetingURL?.host() {
                field("Link", host)
            }
        }
    }

    private func heading(_ title: String, status: String) -> some View {
        VStack(alignment: .leading, spacing: rem(4)) {
            Text(title)
                .font(MuesliTheme.font(size: 15, weight: .semibold))
                .foregroundStyle(MuesliTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Text(status)
                .font(MuesliTheme.callout())
                .foregroundStyle(MuesliTheme.textSecondary)
        }
    }

    /// The facts between two hairlines, as Raycast's metadata list draws them.
    private func keyGrid<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: rem(6)) {
            content()
        }
        .padding(.vertical, rem(12))
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .top) { Rectangle().fill(MuesliTheme.listHairline).frame(height: 1) }
        .overlay(alignment: .bottom) { Rectangle().fill(MuesliTheme.listHairline).frame(height: 1) }
        .padding(.vertical, rem(12))
    }

    private func field(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: rem(10)) {
            Text(label)
                .font(MuesliTheme.font(size: 12))
                .foregroundStyle(MuesliTheme.textTertiary)
                .frame(width: rem(80), alignment: .leading)
            fieldValue(value)
                .fixedSize(horizontal: false, vertical: true)
        }
        // A 12 point line on the mockup's 18.5 point line box, so the facts step 24.5 points.
        .padding(.vertical, rem(1.75))
        .accessibilityElement(children: .combine)
    }

    /// What the text under the facts is: the notes, the agenda typed before the meeting, or the transcript.
    static func summaryTitle(_ meeting: MeetingRecord) -> String {
        if !meeting.formattedNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "Notes" }
        if !meeting.manualNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "Agenda" }
        return "Transcript"
    }

    private static func dateLine(_ meeting: MeetingRecord) -> String {
        guard let start = MeetingBrowserLogic.parseDate(meeting.startTime) else {
            return MeetingBrowserLogic.formatStartTime(meeting.startTime)
        }
        let date = start.formatted(date: .abbreviated, time: .shortened)
        guard let duration = MeetingsListFormatting.duration(meeting.durationSeconds) else { return date }
        return "\(date), \(duration)"
    }

    /// The whole markdown the pane draws: the notes, else the agenda, else the transcript, never cut.
    static func notesMarkdown(_ meeting: MeetingRecord) -> String {
        let source: String
        if !meeting.formattedNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            source = meeting.formattedNotes
        } else if !meeting.manualNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            source = meeting.manualNotes
        } else {
            source = meeting.rawTranscript
        }
        return source.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Each person as a name: a bare address reads as the name in front of its at sign,
    /// "jane.doe@example.com" as "Jane Doe"; the full address stays in the hover list.
    static func peopleNames(_ people: [String]) -> [String] {
        people.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }.map(displayName)
    }

    static func displayName(_ entry: String) -> String {
        guard let at = entry.firstIndex(of: "@"), !entry.contains(" ") else { return entry }
        let words = entry[..<at].split(whereSeparator: { ".-_+".contains($0) }).filter { !$0.allSatisfy(\.isNumber) }
        guard !words.isEmpty else { return entry }
        return words.map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined(separator: " ")
    }

    /// "Avery Quinn, Jordan Vale" and how many more stay behind the count.
    static func peopleSummary(_ people: [String]) -> (shown: String, hidden: Int) {
        let names = peopleNames(people)
        return (names.prefix(2).joined(separator: ", "), max(0, names.count - 2))
    }
}

// MARK: - 7. ACTIVITY SCOPE
/// What the Meetings page lists. Meetings is its own list; every other scope shows the activity
/// feed, one day-grouped list of meetings, dictations, Cotypist runs, Quill conversations and
/// Vidshots, or of one of those kinds.
enum MeetingsActivityScope: String, CaseIterable, Equatable, Sendable {
    case meetings, all, dictations, cotypist, quill, vidshots

    /// The scopes of the feed, in the order the scope menu lists them.
    static let activities: [MeetingsActivityScope] = [.all, .dictations, .cotypist, .quill, .vidshots]

    var label: String {
        switch self {
        case .meetings: return "Meetings"
        case .all: return "All activity"
        case .dictations: return "Dictations"
        case .cotypist: return "Cotypist"
        case .quill: return "Quill"
        case .vidshots: return "Vidshots"
        }
    }

    /// The activity name the history store filters by; it matches the label.
    var searchActivity: String { label }

    var symbol: String {
        switch self {
        case .meetings: return "person.2"
        case .all: return "clock"
        case .dictations: return "mic"
        case .cotypist: return "text.cursor"
        case .quill: return "quote.bubble"
        case .vidshots: return "video"
        }
    }

    var showsFeed: Bool { self != .meetings }

    /// One kind asks the store even without a search; all activity reads the loaded feed rows.
    var filtersFeed: Bool { showsFeed && self != .all }
}

/// The Command-K entries the Meetings page and its activity feed share, built here so the two
/// faces list them alike and tests can run them.
enum MeetingsActivityActions {
    static func ask(scope: MeetingsActivityScope, perform: @escaping () -> Void) -> MuesliAction {
        MuesliAction(id: "ask", title: scope.showsFeed ? "Ask about activity" : "Ask about meetings",
                     symbol: "bubble.left.and.text.bubble.right", shortcut: MeetingsBottomEdge.askShortcut,
                     perform: perform)
    }

    /// A second page with Meetings first, then each activity, the current one checked.
    static func showActivity(current: MeetingsActivityScope,
                             onPick: @escaping (MeetingsActivityScope) -> Void) -> MuesliAction {
        let scopes = [MeetingsActivityScope.meetings] + MeetingsActivityScope.activities
        return MuesliAction(id: "activity", title: "Show activity", symbol: "line.3.horizontal.decrease.circle", children: [
            MuesliActionSection(id: "activity-options", actions: scopes.map { scope in
                MuesliAction(id: "activity-\(scope.rawValue)", title: scope.label,
                             symbol: scope == current ? "checkmark" : scope.symbol,
                             isChosen: scope == current) { onPick(scope) }
            }),
        ])
    }

    static func dateRange<Filter: Hashable>(_ filters: [Filter], current: Filter, label: @escaping (Filter) -> String,
                                            onPick: @escaping (Filter) -> Void) -> MuesliAction {
        MuesliAction(id: "range", title: "Date range", symbol: "line.3.horizontal.decrease", children: [
            MuesliActionSection(id: "range-options", actions: filters.map { filter in
                MuesliAction(id: "range-\(label(filter))", title: label(filter),
                             symbol: filter == current ? "checkmark" : "calendar",
                             isChosen: filter == current) { onPick(filter) }
            }),
        ])
    }

    static func openInsights(perform: @escaping () -> Void) -> MuesliAction {
        MuesliAction(id: "insights", title: "Open insights", symbol: "chart.bar", perform: perform)
    }
}

// MARK: - 8. GROUPING
/// How the Meetings list groups its rows: by day, as the list has always drawn them, or by folder.
enum MeetingsGrouping: String, CaseIterable, Hashable, Sendable {
    case date
    case folder

    /// The preference key the choice is remembered under. This is a view preference, so it stays
    /// out of the app config and its settings definitions.
    static let storageKey = "meetings_grouping"

    var label: String {
        switch self {
        case .date: return "Date"
        case .folder: return "Folder"
        }
    }

    var symbol: String {
        switch self {
        case .date: return "calendar"
        case .folder: return "folder"
        }
    }

    /// The other grouping, which the Group by shortcut switches to.
    var toggled: MeetingsGrouping {
        self == .date ? .folder : .date
    }

    /// Reads a stored raw value, falling back to Date for anything it does not recognize.
    init(stored raw: String?) {
        guard let raw, let grouping = MeetingsGrouping(rawValue: raw) else {
            self = .date
            return
        }
        self = grouping
    }
}

/// One header and the meetings under it: a day group in Date mode, a folder or Unfiled in Folder mode.
struct MeetingsListSection: Identifiable, Equatable {
    let id: String
    let header: String
    let meetings: [MeetingRecord]
    let folderID: Int64?

    // MeetingRecord carries no Equatable conformance, so the meeting ids are compared.
    static func == (lhs: MeetingsListSection, rhs: MeetingsListSection) -> Bool {
        lhs.id == rhs.id && lhs.header == rhs.header && lhs.folderID == rhs.folderID
            && lhs.meetings.map(\.id) == rhs.meetings.map(\.id)
    }
}

extension MeetingsListLogic {
    /// The UserDefaults key the grouping choice is remembered under.
    static let groupingKey = MeetingsGrouping.storageKey

    /// The grouping preference read from its stored value, Date when the value is missing or unknown.
    static func grouping(fromStored raw: String?) -> MeetingsGrouping {
        MeetingsGrouping(stored: raw)
    }

    /// Whether the Group by control has no folder to switch to yet.
    static func groupingUnavailable(folders: [MeetingFolder]) -> Bool {
        folders.isEmpty
    }

    /// The sections the Meetings list draws. Date mode returns the day groups the browser already
    /// sorts, unchanged. Folder mode draws one section per folder that holds meetings, the folder
    /// with the most recent meeting first, and puts the meetings with no folder or an unknown
    /// folder last. While a folder is browsed, its own meetings lead, above its subfolders.
    static func sections(
        meetings: [MeetingRecord],
        grouping: MeetingsGrouping,
        folders: [MeetingFolder],
        browsedFolderID: Int64? = nil,
        now: Date,
        calendar: Calendar
    ) -> [MeetingsListSection] {
        switch grouping {
        case .date:
            return MeetingBrowserLogic.dayGroups(meetings, now: now, calendar: calendar).map { group in
                MeetingsListSection(
                    id: "date-\(group.id.timeIntervalSince1970)",
                    header: group.header,
                    meetings: group.meetings,
                    folderID: nil
                )
            }
        case .folder:
            return folderSections(meetings: meetings, folders: folders, browsedFolderID: browsedFolderID)
        }
    }

    private static func folderSections(
        meetings: [MeetingRecord],
        folders: [MeetingFolder],
        browsedFolderID: Int64?
    ) -> [MeetingsListSection] {
        let knownFolderIDs = Set(folders.map(\.id))
        var byFolder: [Int64: [MeetingRecord]] = [:]
        var unfiled: [MeetingRecord] = []
        for meeting in meetings {
            if let folderID = meeting.folderID, knownFolderIDs.contains(folderID) {
                byFolder[folderID, default: []].append(meeting)
            } else {
                unfiled.append(meeting)
            }
        }
        var sections: [MeetingsListSection] = []
        for folder in folders {
            guard let rows = byFolder[folder.id], !rows.isEmpty else { continue }
            sections.append(MeetingsListSection(
                id: "folder-\(folder.id)",
                header: folderPath(folder.id, folders: folders) ?? folder.name,
                meetings: rows,
                folderID: folder.id
            ))
        }
        // A stable sort over the tree order: equal or missing starts keep the folders' own order.
        let latest = sections.map { section in
            section.meetings.compactMap { MeetingBrowserLogic.parseDate($0.startTime) }.max()
        }
        sections = zip(sections, latest).enumerated().sorted { lhs, rhs in
            let (left, right) = (lhs.element, rhs.element)
            if let browsedFolderID {
                let leftBrowsed = left.0.folderID == browsedFolderID
                let rightBrowsed = right.0.folderID == browsedFolderID
                if leftBrowsed != rightBrowsed { return leftBrowsed }
            }
            switch (left.1, right.1) {
            case let (l?, r?) where l != r: return l > r
            case (_?, nil): return true
            case (nil, _?): return false
            default: return lhs.offset < rhs.offset
            }
        }.map { $0.element.0 }
        if !unfiled.isEmpty {
            let hasNamedUnfiled = folders.contains { $0.name.caseInsensitiveCompare("Unfiled") == .orderedSame }
            sections.append(MeetingsListSection(
                id: "folder-unfiled",
                header: hasNamedUnfiled ? "Unfiled (no folder)" : "Unfiled",
                meetings: unfiled,
                folderID: nil
            ))
        }
        return sections
    }

    /// The order the arrow keys walk across sections: the Today band first, with its finished
    /// disclosure and open finished rows, then every row in the order the sections draw it.
    /// A folded section keeps its header and gives up its rows, so the keys skip them.
    static func order(
        today: TodayOverview?,
        sections: [MeetingsListSection],
        collapsed: Set<String> = [],
        isFinishedExpanded: Bool = false
    ) -> [MeetingsListItemID] {
        order(today: today, groups: [], isFinishedExpanded: isFinishedExpanded)
            + sections.filter { !collapsed.contains($0.id) }
                .flatMap { $0.meetings.map { MeetingsListItemID.meeting($0.id) } }
    }

    /// The symbol a Sort order row shows while it is not the pick.
    static func sortSymbol(_ sort: MeetingBrowserSort) -> String {
        switch sort {
        case .newestFirst: return "arrow.down"
        case .oldestFirst: return "arrow.up"
        }
    }

    /// Only folder sections fold; the day headers of Date mode stay plain headers.
    static func foldsSections(_ grouping: MeetingsGrouping) -> Bool {
        grouping == .folder
    }

    /// The fold state after a header is pressed: the section opens when folded, else folds.
    static func toggledCollapse(_ collapsed: Set<String>, sectionID: String) -> Set<String> {
        var next = collapsed
        if next.remove(sectionID) == nil { next.insert(sectionID) }
        return next
    }

    /// What VoiceOver reads for a folder section's count.
    static func sectionCountLabel(_ count: Int) -> String {
        "\(count) meeting\(count == 1 ? "" : "s")"
    }

    /// The bar names the Group by key while the library has a folder to group by and the window
    /// is wide enough for it beside the item actions; a narrow window keeps the bar to those.
    static func showsGroupingHint(width: CGFloat, folders: [MeetingFolder]) -> Bool {
        !groupingUnavailable(folders: folders) && showsDetailPane(width: width)
    }

    /// Whether a row hides its folder accessory: inside the section of that folder, and inside the
    /// folder being browsed as before.
    static func folderAccessoryHidden(
        for meeting: MeetingRecord,
        sectionFolderID: Int64?,
        browsedFolderID: Int64?
    ) -> Bool {
        guard let folderID = meeting.folderID else { return false }
        if let sectionFolderID, folderID == sectionFolderID { return true }
        return folderID == browsedFolderID
    }
}
