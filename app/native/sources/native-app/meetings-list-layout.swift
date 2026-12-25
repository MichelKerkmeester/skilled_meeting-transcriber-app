// ───────────────────────────────────────────────────────────────
// MODULE: Meetings List Layout
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The keyboard list of the Meetings screen: which items the selection walks, which bottom edge
// the screen shows, and the detail pane that follows the selection in a wide window.
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI
import TranscriberCore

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

/// What a meeting row draws of its people: every face its list allows, one face with the count of
/// the others, one circle with the face or the count, or none.
enum MeetingRowFaces: Equatable {
    case full, faceAndCount, one, none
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
        isFinishedExpanded: Bool = false,
        finishedRowLimit: Int = TodayFinishedGroupLogic.expandedRowLimit
    ) -> [MeetingsListItemID] {
        var items: [MeetingsListItemID] = []
        if let today {
            let group = TodayFinishedGroupLogic.group(today, rowLimit: finishedRowLimit)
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
        return TranscriberListSelection.reconciled(effective, previousOrder: previousOrder, newOrder: newOrder)
    }

    /// Where Command-T jumps when it joins nothing: the Today card of the meeting that records, else the next
    /// active card that has not ended, else the latest finished row, opening the finished group
    /// when that row is behind the disclosure. With no finished row left the fallback stays the
    /// last card of the band. Nil when the band is not shown.
    static func nextMeetingItem(in order: [MeetingsListItemID], today: TodayOverview?, now: Date,
                                recordingID: Int64?) -> MeetingsNextMeeting? {
        guard let today, let target = TodayFinishedGroupLogic.commandTarget(overview: today, now: now, recordingID: recordingID) else { return nil }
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
    static func activation(for command: TranscriberListCommand, selection: MeetingsListItemID?) -> MeetingsListActivation {
        switch command {
        case .activate:
            guard let selection else { return .none }
            return selection == .todayFinishedToggle ? .toggleFinishedDisclosure : .activateSelection
        case .shortcut(let shortcut) where shortcut == TranscriberShortcut(" "):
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

    static let detailPaneWidth: CGFloat = 330

    /// The accessories of one row, left to right: a live or working state, the device a synced
    /// meeting came from, the folder when it is not the one being browsed, how often a search
    /// matches in it, the start and the length. With `fixedColumns` the start and the length take
    /// the row's fixed trailing columns, and a missing one keeps its place, so they line up down
    /// the list. Under Date grouping the day header carries the
    /// day, so the start is a clock time; under Folder grouping no header names the day, so the
    /// start names it too. `recordingIsLive` says whether the running recording is this meeting's,
    /// `isStarting` whether that recording is still on its way and `isPaused` whether it is paused.
    static func accessories(
        for meeting: MeetingRecord,
        folderName: String?,
        matchCount: Int? = nil,
        includesDay: Bool = false,
        showsFolder: Bool = true,
        showsMatchCount: Bool = true,
        recordingIsLive: Bool = true,
        isStarting: Bool = false,
        isPaused: Bool = false,
        fixedColumns: Bool = false,
        now: Date = Date(),
        locale: Locale = .current,
        timeZone: TimeZone = .current
    ) -> [TranscriberListAccessory] {
        var accessories: [TranscriberListAccessory] = []
        if let state = MeetingsStateLabel.of(meeting, liveMeetingID: recordingIsLive ? meeting.id : nil,
                                             isStarting: isStarting, isPaused: isPaused) {
            accessories.append(.tag(state.text, state.tone))
        }
        if let origin = SyncOriginDisplay.badgeLabel(forMeetingSource: meeting.source) {
            accessories.append(.tag(origin, .accent))
        }
        if showsFolder, let folderName { accessories.append(.folder(folderName)) }
        if hasSavedRecording(meeting) {
            accessories.append(.symbol("speaker.wave.2", label: "Saved recording"))
        }
        if showsMatchCount, let count = TranscriberMatchCount.accessory(matchCount) { accessories.append(count) }
        let start = MeetingBrowserLogic.parseDate(meeting.startTime).map { start -> String in
            guard !includesDay else { return datedStart(start, now: now, locale: locale, timeZone: timeZone) }
            var style = Date.FormatStyle(date: .omitted, time: .shortened)
            style.locale = locale
            style.timeZone = timeZone
            return start.formatted(style)
        }
        let length = meeting.source == .granolaImport ? nil : MeetingsListFormatting.recordingLength(meeting.durationSeconds)
        if fixedColumns {
            accessories += [.column(start ?? "", .time), .column(length ?? "", .length)]
        } else {
            accessories += [start, length].compactMap { $0.map { .text($0) } }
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

    /// What the Today band covers. All meetings and the Meetings root show the whole day with its
    /// calendar events, a folder and Unfiled their own meetings of today. A search or a person narrows
    /// the list to matches, so the band steps aside there.
    static func todayBandScope(at location: MeetingsFolderLocation, query: String, filtersPerson: Bool) -> TodayBandScope {
        guard !filtersPerson, query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return .hidden }
        switch location {
        case .all, .library: return .library
        case .folder, .unfiled: return .folder
        }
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

    /// A recording, a working and a failed meeting carry the hue of their state on the glyph as well
    /// as on the badge, so the state reads before the words do. `recordingIsLive` is the value the
    /// accessories of the same row get, and has no default, so glyph and badge cannot disagree.
    static func icon(for meeting: MeetingRecord, recordingIsLive: Bool, isStarting: Bool = false,
                     isPaused: Bool = false) -> TranscriberListIcon {
        if let state = MeetingsStateLabel.of(meeting, liveMeetingID: recordingIsLive ? meeting.id : nil,
                                             isStarting: isStarting, isPaused: isPaused) {
            return .status(state.symbol, state.tone)
        }
        if meeting.status == .noteOnly { return .symbol("note.text") }
        return .symbol(meeting.source == .audioImport ? "square.and.arrow.down" : "waveform")
    }

    /// The glyph of a meeting that a preview or a table lists by name. One that is not simply done
    /// carries the glyph, the hue and the word of its state, as its row and its badge say it, and
    /// any other draws the waveform.
    static func namedGlyph(for meeting: MeetingRecord, recordingIsLive: Bool, isStarting: Bool = false,
                           isPaused: Bool = false) -> TranscriberListIcon {
        guard let state = MeetingsStateLabel.of(meeting, liveMeetingID: recordingIsLive ? meeting.id : nil,
                                                isStarting: isStarting, isPaused: isPaused) else {
            return .symbol("waveform")
        }
        return .status(state.symbol, state.tone, label: state.text)
    }

    /// "Grandparent / Parent / Folder" for a meeting outside the browsed folder, else nil.
    static func folderPath(of meeting: MeetingRecord, folders: [MeetingFolder], browsedFolderID: Int64?) -> String? {
        guard let folderID = meeting.folderID, folderID != browsedFolderID else { return nil }
        return folderPath(folderID, folders: folders)
    }

    static func folderPath(_ folderID: Int64, folders: [MeetingFolder]) -> String? {
        let byID = Dictionary(folders.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return folderPath(folderID, byID: byID)
    }

    /// Every folder's path built from one map, for menus that list all folders at once.
    static func folderPaths(folders: [MeetingFolder]) -> [Int64: String] {
        let byID = Dictionary(folders.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var paths: [Int64: String] = [:]
        paths.reserveCapacity(folders.count)
        for folder in folders {
            if let path = folderPath(folder.id, byID: byID) { paths[folder.id] = path }
        }
        return paths
    }

    private static func folderPath(_ folderID: Int64, byID: [Int64: MeetingFolder]) -> String? {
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

    /// The folder fact a meeting's preview shows: its path, or Unfiled for a meeting no folder
    /// holds, so the pane never says None where the rest of the browser says Unfiled.
    static func folderFact(_ folderID: Int64?, folders: [MeetingFolder]) -> String {
        guard let folderID, let path = folderPath(folderID, folders: folders) else { return "Unfiled" }
        return path
    }

    /// The secondary line of a title-first meeting row: the folder, or Unfiled, and the match
    /// count when the meeting matched a search.
    static func rowSubtitle(folder: String?, matchCount: Int?) -> String {
        var parts = [folder ?? "Unfiled"]
        if let matchCount, matchCount > 0 {
            parts.append(TranscriberMatchCount.label(matchCount))
        }
        return parts.joined(separator: " · ")
    }

    /// Whether a list is too small for the fixed columns of a meeting row, in points as drawn. Half
    /// a point covers the rounding of a zoomed width.
    static func isTightRow(listWidth: CGFloat, factor: CGFloat) -> Bool {
        listWidth < TranscriberPageGrid.mainListMinimum * factor - 0.5
    }

    /// The width of a row's face stack in unzoomed points: each face over the one before, and the
    /// count of the rest as one more face.
    static func facesWidth(people: Int, limit: Int) -> CGFloat {
        let shown = min(people, limit) + (people > limit ? 1 : 0)
        guard shown > 0 else { return 0 }
        return CGFloat(shown) * TranscriberBrowserMetrics.avatar - CGFloat(shown - 1) * TranscriberBrowserMetrics.overlap
    }

    /// The row of a list without that room. The first badge moves to the start of the second line
    /// and any other badge joins its words, so the title keeps the first one and nothing is left
    /// out. The start time and the length keep their columns, so both line up down the list, and
    /// the glyph keeps the hue of the state.
    static func tightRow(_ accessories: [TranscriberListAccessory],
                         subtitle: String)
        -> (accessories: [TranscriberListAccessory], badge: TranscriberRowBadge?, subtitle: String) {
        var kept: [TranscriberListAccessory] = []
        var badge: TranscriberRowBadge?
        var words: [String] = []
        for accessory in accessories {
            switch accessory {
            case .tag(let text, let tone) where badge == nil: badge = TranscriberRowBadge(text: text, tone: tone)
            case .tag(let text, _): words.append(text)
            default: kept.append(accessory)
            }
        }
        return (kept, badge, (words + [subtitle]).filter { !$0.isEmpty }.joined(separator: " · "))
    }

    /// Whether a row keeps its faces and count. They leave before the title is cut, but only while
    /// the preview beside the list names the people, so nothing is left without a place to read it.
    static func keepsFaces(titleIsCut: Bool, previewNamesPeople: Bool) -> Bool {
        !(titleIsCut && previewNamesPeople)
    }

    /// The faces give way in steps: to one face with the count, then to one circle, each where it
    /// leaves the title whole, and away only where the title would still be cut beside the circle.
    /// A row that has no face with a count to offer counts that step as cutting.
    static func rowFaces(titleIsCut: Bool, cutBesideFaceAndCount: @autoclosure () -> Bool = true,
                         cutBesideOneFace: @autoclosure () -> Bool,
                         previewNamesPeople: Bool) -> MeetingRowFaces {
        if keepsFaces(titleIsCut: titleIsCut, previewNamesPeople: previewNamesPeople) { return .full }
        if keepsFaces(titleIsCut: cutBesideFaceAndCount(), previewNamesPeople: previewNamesPeople) { return .faceAndCount }
        return keepsFaces(titleIsCut: cutBesideOneFace(), previewNamesPeople: previewNamesPeople) ? .one : .none
    }

    /// The words after a badge in a row too narrow for all of its parts. The faces leave first,
    /// then the folder word leaves whole, so it is never cut in the middle. `room` is what the
    /// words have beside the faces and `roomWithoutFaces` what they have once those are gone,
    /// both in points as drawn.
    static func secondLine(_ subtitle: String, folder: String, room: CGFloat, roomWithoutFaces: CGFloat,
                           width: (String) -> CGFloat) -> (subtitle: String, showsFaces: Bool) {
        let needed = width(subtitle)
        if needed <= room { return (subtitle, true) }
        if needed <= roomWithoutFaces { return (subtitle, false) }
        let rest = subtitle.components(separatedBy: " · ").filter { $0 != folder }
        return (rest.joined(separator: " · "), false)
    }

    /// The room the second line of a meeting row has for its words, beside the faces and once they
    /// have left, in points as drawn. Across, the row is its inset, the glyph, the title column, the
    /// spring that holds the end apart and the end, a `gap` between each. The parts of the end stand
    /// `endGap` apart, and a row without an end has no spring either. `spring` is nothing
    /// where a badge stands on the line, since the words then reach up to the end themselves. `beforeWords` is the badge and
    /// its gap, or nothing.
    static func secondLineRoom(rowWidth: CGFloat, inset: CGFloat, glyph: CGFloat, gap: CGFloat, spring: CGFloat?,
                               endGap: CGFloat, columns: [CGFloat], faces: CGFloat,
                               beforeWords: CGFloat) -> (room: CGFloat, roomWithoutFaces: CGFloat) {
        func room(_ parts: [CGFloat]) -> CGFloat {
            let end = parts.filter { $0 > 0 }
            let endRoom = end.isEmpty ? 0
                : (spring.map { 2 * gap + $0 } ?? gap) + end.reduce(0, +) + CGFloat(end.count - 1) * endGap
            return rowWidth - 2 * inset - glyph - gap - endRoom - beforeWords
        }
        return (room(columns + [faces]), room(columns))
    }

    /// The room beside a meeting row's glyph, with the sizes the row draws itself with, so the title
    /// and the words of the second line are measured against one row. `rowWidth` is in points as
    /// drawn. A badge on the second line lets the words reach up to the end, so no spring stands there.
    /// A `faceLimit` of 1 is one circle, unless `faceAndCount` asks for one face beside the count.
    @MainActor
    static func meetingRowRoom(rowWidth: CGFloat, accessories: [TranscriberListAccessory], people: Int,
                               faceLimit: Int?, badgeOnSecondLine: Bool, faceAndCount: Bool = false,
                               beforeWords: CGFloat = 0) -> (room: CGFloat, roomWithoutFaces: CGFloat) {
        let end = accessories.compactMap { accessory -> CGFloat? in
            switch accessory {
            case .tag(let text, _): return TranscriberListColumn.tabularWidth(text) + 2 * TranscriberTheme.spacing6
            case .column(_, let column): return column.width()
            case .symbol: return TranscriberTheme.glyphSmall
            default: return nil
            }
        }
        // A stack narrowed to one circle draws only that, whoever else took part.
        let faces = faceAndCount ? rem(facesWidth(people: people, limit: 1))
            : faceLimit == 1 ? (people > 0 ? rem(TranscriberBrowserMetrics.avatar) : 0)
            : rem(facesWidth(people: people, limit: faceLimit ?? TranscriberBrowserMetrics.avatarLimit))
        return secondLineRoom(
            rowWidth: rowWidth, inset: rem(TranscriberListMetrics.rowInset),
            glyph: rem(TranscriberListMetrics.iconBoxSide), gap: TranscriberTheme.spacing10,
            spring: badgeOnSecondLine ? nil : TranscriberTheme.spacing8, endGap: TranscriberTheme.spacing8,
            columns: end, faces: faces, beforeWords: beforeWords)
    }

    /// Whether a meeting's title would be cut beside everything else its row draws.
    @MainActor
    static func cutsTitle(_ title: String, rowWidth: CGFloat, accessories: [TranscriberListAccessory],
                          people: Int, faceLimit: Int?, badgeOnSecondLine: Bool = false,
                          faceAndCount: Bool = false) -> Bool {
        let font = AppFonts.font(size: TranscriberTheme.textSize(TranscriberListMetrics.titleSize), weight: .medium)
        let width = ceil((title as NSString).size(withAttributes: [.font: font]).width)
        return width > meetingRowRoom(rowWidth: rowWidth, accessories: accessories, people: people,
                                      faceLimit: faceLimit, badgeOnSecondLine: badgeOnSecondLine,
                                      faceAndCount: faceAndCount).room + 0.5
    }

    /// A folder path, outermost name first, cut from its front until it fits `room`, as
    /// "…/ Workshops", so the folder the meeting stands in is always whole. A path that fits stays
    /// as it is, and where the last folder is too wide with the mark, its name stands alone.
    static func frontCutPath(_ names: [String], room: CGFloat, width: (String) -> CGFloat) -> String {
        let path = names.joined(separator: " / ")
        guard names.count > 1, width(path) > room else { return path }
        for first in 1..<names.count {
            let cut = "…/ " + names[first...].joined(separator: " / ")
            if width(cut) <= room { return cut }
        }
        return names[names.count - 1]
    }

    /// Whether the Today band and the list under it scroll as one page: the band stands at its own
    /// height, and what is left under it is less than the list keeps.
    static func pageScrollsAsOne(bandHeight: CGFloat, room: CGFloat, listLeast: CGFloat) -> Bool {
        bandHeight > 0 && room > 0 && bandHeight + listLeast > room + 0.5
    }
}

extension MeetingsListFormatting {
    /// The length of one finished recording, "5s", "25m" or "1h 05m", in the units a folder adds
    /// its lengths up in, so it never reads as a time of day beside the start. Nil without a whole
    /// recorded second, such as a note.
    static func recordingLength(_ seconds: Double) -> String? {
        let total = Int(seconds.rounded())
        guard total > 0 else { return nil }
        return total < 60 ? "\(total)s" : FolderBrowserLogic.recordedLabel(seconds)
    }

    /// The running length of a live recording as a clock reads it, "00:05", "08:24" or "1:02:03".
    static func liveClock(_ seconds: Double) -> String? {
        let total = Int(seconds.rounded())
        guard total > 0 else { return nil }
        let clock = String(format: "%02d:%02d", total / 60 % 60, total % 60)
        return total < 3_600 ? clock : "\(total / 3_600):\(clock)"
    }
}

/// Where the Today band shows, and which meetings and events it covers.
enum TodayBandScope: Equatable {
    case library
    /// One folder, or the meetings in none.
    case folder
    case hidden

    /// The calendar events the band offers. An event belongs to no folder.
    func events(_ upcoming: [UnifiedCalendarEvent]) -> [UnifiedCalendarEvent] {
        self == .library ? upcoming : []
    }

    /// The library shows the band on an empty day too, a folder or Unfiled only with a meeting of today.
    func shows(_ overview: TodayOverview) -> Bool {
        switch self {
        case .library: return true
        case .folder: return !overview.isEmpty
        case .hidden: return false
        }
    }
}

// MARK: - 3. BOTTOM EDGE
/// Whether the composer or nothing takes the bottom edge, and whether the list header draws the
/// action bar. On the Meetings list and its activity feed, Dictations and a meeting page the chat
/// composer stays folded and floats over the page as a panel with Command-J. The People directory and search results keep the docked composer. The composer stays mounted, folded, so its native editor,
/// draft, selection and undo history follow the person between screens and survive the panel
/// closing.
enum MeetingsBottomEdge {
    enum Composer: Equatable {
        /// Not part of this screen.
        case none
        /// Docked along the bottom edge, as on every browsing screen.
        case docked
        /// Mounted but folded away.
        case collapsed
        /// Opened by Command-J as a floating panel over the lower trailing corner of the page.
        case panel

        /// Only the docked composer takes room from the page; the panel floats over it.
        var takesPageSpace: Bool { self == .docked }
        var floats: Bool { self == .panel }
    }

    /// The widest the floating composer panel grows, so it reads as a panel beside the page.
    static let panelWidth: CGFloat = ChatPopoverMetrics.panelWidth

    static let askShortcut = TranscriberShortcut("j", .command)
    static let actionsShortcut = TranscriberShortcut("k", .command)
    static let newMeetingShortcut = TranscriberCreationActions.newMeetingShortcut
    static let renameShortcut = TranscriberShortcut("r", .command)
    static let moveShortcut = TranscriberShortcut("m", [.command, .shift])
    static let deleteShortcut = TranscriberShortcut("x", .control)
    /// Stop belongs to the Meeting menu; the list shows its key and leaves it to the menu.
    static let stopShortcut = TranscriberShortcut(".", .command)
    /// Stop and discard belongs to the Meeting menu too. Option on Stop's key reads as "Stop,
    /// differently", while the row sits apart from Stop so the key is the only thing they share.
    static let discardShortcut = TranscriberShortcut(".", [.command, .option])
    /// Joins the next meeting. While one records, or with nothing to join, it selects a card.
    static let todayShortcut = TranscriberShortcut("t", .command)
    /// Copies the selected meeting's summary: the key a meeting page copies its notes with.
    static let copySummaryShortcut = TranscriberShortcut("c", [.command, .shift])
    /// Switches the capture mode of the selected Today card or the live meeting.
    static let captureModeShortcut = MeetingCaptureModeControl.shortcut
    /// Opens the person card of the selected row's first person. Control-Command keeps it clear
    /// of the meeting page's Shift-Command-P and Option-Command-P.
    static let personShortcut = TranscriberShortcut("p", [.control, .command])

    /// Every key the Meetings list answers itself. None may belong to a menu item.
    static let listShortcuts: [TranscriberShortcut] = [
        askShortcut, actionsShortcut, newMeetingShortcut, renameShortcut, moveShortcut, deleteShortcut, todayShortcut,
        copySummaryShortcut, captureModeShortcut, personShortcut,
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
        if documentOpen { return (chatPanelOpen ? .panel : .collapsed, false) }
        guard [.dictations, .meetings, .people].contains(tab) else { return (.none, false) }
        guard !searchActive else { return (.docked, false) }
        if tab == .meetings, navigation != .browser || showsPeople { return (.docked, false) }
        return (chatPanelOpen ? .panel : .collapsed, true)
    }
}

/// What the action bar shows, published by the list screen or the open meeting page for the
/// dashboard that draws the bar as the first row of the page.
struct MeetingsActionBarContent: Equatable {
    var title: String
    var detail: String?
    var toast: String?
    /// A standing key hint the bar names before the item actions, with its shortcut.
    var hintLabel: String? = nil
    var hintShortcut: TranscriberShortcut? = nil
    /// An action offered beside the toast, such as Undo after a split.
    var toastActionLabel: String? = nil
    /// A second action the bar names before the primary one, such as Move with its shortcut.
    var secondaryLabel: String? = nil
    var secondaryShortcut: TranscriberShortcut? = nil
    /// False while the second action has nothing to act on, such as Move without a selected meeting.
    var secondaryEnabled = true
    var primaryLabel: String?
    /// False while the primary action keeps its place with nothing to act on.
    var primaryEnabled = true
    /// The key the primary action answers to, such as Command-N on a page without rows.
    var primaryShortcut: TranscriberShortcut = .returnKey
    var primaryEscapeHint = false
    /// The selected item or library totals beside the title, outside editing.
    var context: String? = nil
    /// An open draft: the bar shows its status with one Cancel and one Save.
    var editSession: TranscriberEditSession? = nil
    /// False on a page that offers Ask itself. The page answers Command-J without the button.
    var showsAsk = true
    /// True on a page whose Command-J opens the chat window, so its Ask opens the same one.
    var asksInWindow = false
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
    /// The meetings the list shows, in its order, for the previous and next meeting of an open page.
    var meetingOrder: [Int64] = []
    /// This meeting opens with its people sheet. The meeting page sets it back to nil.
    var peopleRequest: Int64?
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
    /// Bumped by the bar's Cancel; the screen restores the open draft and leaves it.
    var cancelRequest = 0
    /// Bumped by the bar's error count; the screen reveals and focuses the first problem.
    var showErrorRequest = 0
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

/// The second page a meeting's action panel opens on as it appears, for the screenshot reference.
private struct MeetingsListOpenPanelPageKey: EnvironmentKey {
    static let defaultValue: MeetingDetailActionItem.ID? = nil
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

    var meetingsListOpenPanelPage: MeetingDetailActionItem.ID? {
        get { self[MeetingsListOpenPanelPageKey.self] }
        set { self[MeetingsListOpenPanelPageKey.self] = newValue }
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
/// draws them, scrolling under the pinned facts while room remains under them and together with
/// them in one scroll when it does not, and a calendar event its time, guests and link.
struct MeetingsDetailPane: View {
    let meeting: MeetingRecord?
    let event: UnifiedCalendarEvent?
    let folders: [MeetingFolder]
    let controller: TranscriberController
    /// People to show without asking the store, for a picture of the pane.
    var presetPeople: [String]? = nil
    var links: [TranscriberPersonLink] = []
    /// Words of a search to highlight in the title, so a matching meeting preview shows its hits.
    var searchTerms: [String] = []
    /// The meeting the page takes for the recording session, where it differs from the published one.
    var sessionMeetingID: Int64? = nil
    /// Copies the meeting's summary and answers whether the pasteboard took it; nil hides the button.
    var onCopySummary: ((MeetingRecord) -> Bool)? = nil
    @State private var people: [String] = []
    /// The meeting whose summary was just copied, so its button shows a check for a moment.
    @State private var copiedMeetingID: Int64?
    /// The measured height of the pinned facts, so a short pane can tell how much room they leave.
    @State private var factsHeight: CGFloat = 0
    @State private var paneHeight: CGFloat = 0
    /// The label column of the facts, already scaled. It follows the width of the pane.
    @State private var factLabelWidth = MeetingsDetailPaneMetrics.factLabelWidth(paneWidth: .infinity)

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let meeting {
                meetingDetail(meeting)
            } else if let event {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) { eventDetail(event) }
                        .padding(.horizontal, MeetingsDetailPaneMetrics.paneHorizontalInset)
                        .padding(.vertical, TranscriberTheme.spacing16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else {
                MeetingsNothingSelected()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        // Only the label column the width asks for is kept, so a width step that keeps it draws
        // no fact and no note again.
        .onGeometryChange(for: CGFloat.self) {
            MeetingsDetailPaneMetrics.factLabelWidth(paneWidth: $0.size.width)
        } action: { factLabelWidth = $0 }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { paneHeight = $0 }
        .background(TranscriberTheme.backgroundBase)
        .task(id: meeting?.id) {
            copiedMeetingID = nil
            if !links.isEmpty { return }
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
        let header = VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: TranscriberTheme.spacing8) {
                heading(meeting.title, status: meeting.status.displayLabel,
                        state: MeetingsStateLabel.of(meeting, liveMeetingID: sessionMeetingID
                                                        ?? controller.appState.activeMeetingCaptureID,
                                                     isStarting: controller.appState.isMeetingStarting,
                                                     isPaused: controller.appState.isMeetingRecordingPaused))
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let onCopySummary {
                    copySummaryButton(meeting, perform: onCopySummary)
                }
            }
            keyGrid {
                field("Date", Self.dateLine(meeting))
                peopleField
                field("Folder", MeetingsListLogic.folderFact(meeting.folderID, folders: folders))
                if let template = meeting.selectedTemplateName, !template.isEmpty {
                    field("Template", template)
                }
            }
            // A label like the fact keys, so it never reads as a heading beside the notes' own.
            Text(Self.summaryTitle(meeting))
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textTertiary)
        }
        .padding(.horizontal, MeetingsDetailPaneMetrics.paneHorizontalInset)
        .padding(.top, TranscriberTheme.spacing16)
        // The room under the facts decides the scroll, so the pane measures them as drawn.
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { factsHeight = $0 }
        let notes = Self.notesMarkdown(meeting)
        if MeetingsDetailPaneMetrics.scrollsTogether(paneHeight: paneHeight, factsHeight: factsHeight) {
            // Too little room stands under the facts for a scroll of their own, so the facts and
            // the notes travel together and the summary text is reached by scrolling, not lost.
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header
                    detailNotes(meeting, notes: notes, scrolls: false)
                }
            }
            .id(meeting.id)
        } else {
            VStack(alignment: .leading, spacing: 0) {
                header
                detailNotes(meeting, notes: notes, scrolls: true)
            }
        }
    }

    @ViewBuilder
    private func detailNotes(_ meeting: MeetingRecord, notes: String, scrolls: Bool) -> some View {
        if notes.isEmpty {
            if meeting.status == .noteOnly {
                Button {
                    controller.showMeetingDocument(id: meeting.id)
                } label: {
                    Text("Add notes")
                        .font(TranscriberTheme.callout())
                        .foregroundStyle(TranscriberTheme.accentText)
                        .padding(.horizontal, MeetingsDetailPaneMetrics.paneHorizontalInset)
                        .padding(.top, TranscriberTheme.spacing6)
                }
                .buttonStyle(.transcriber(.quiet))
                .accessibilityHint("Opens the meeting to write notes")
            } else {
                Text("No notes yet.")
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .padding(.horizontal, MeetingsDetailPaneMetrics.paneHorizontalInset)
                    .padding(.top, TranscriberTheme.spacing6)
            }
        } else {
            // The meeting page's own renderer, so headings, bold, lists, checkboxes and quotes read
            // the same in the pane. It scrolls on its own under the pinned facts, or not at all
            // when the pane carries it in the shared scroll.
            let notesView = MeetingNotesView(markdown: notes, searchTerms: searchTerms,
                             alignsToPageEdge: true, compact: true, verticalInset: 6, scrolls: scrolls)
                // A new meeting opens at the top of its notes, not where the last one was left.
                .id(meeting.id)
                .padding(.horizontal, MeetingsDetailPaneMetrics.paneHorizontalInset)
            if scrolls {
                notesView
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            } else {
                notesView
                    .frame(maxWidth: .infinity, alignment: .topLeading)
            }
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
            TranscriberIcon((copied) ? .check : .copy, size: TranscriberTheme.glyphSmall)
                .frame(width: TranscriberTheme.controlHeight, height: TranscriberTheme.controlHeight)
        }
        .buttonStyle(.transcriber(.quiet, disabledPlate: false))
        .disabled(!canCopy)
        .help("\(title) (\(MeetingsBottomEdge.copySummaryShortcut.label))")
        .accessibilityLabel(copied ? "Copied" : title)
    }

    private func personChip(_ link: TranscriberPersonLink) -> some View {
        TranscriberPersonTrigger(link: link, triggerID: "preview-\(link.person.participantIdentifier)", style: .chip)
    }

    /// Everybody in the meeting: a chip each where the people are known, else their names.
    @ViewBuilder
    private var peopleField: some View {
        Group {
            if links.isEmpty {
                let shown = Self.peopleNames(people)
                HStack(alignment: .firstTextBaseline, spacing: MeetingsDetailPaneMetrics.factRowSpacing) {
                    peopleLabel.frame(width: factLabelWidth, alignment: .leading)
                    // The pane names everybody. Only a list row counts the rest.
                    fieldValue(shown.isEmpty ? "No one added" : shown.joined(separator: ", "))
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                // Two chips a line when both whole names fit, as the wide pane holds them, then one
                // a line. Where even one does not fit beside the label, the label moves above and
                // the chips take the pane's whole width, so a name is never cut to a few letters.
                ViewThatFits(in: .horizontal) {
                    besidePeopleLabel {
                        Grid(alignment: .leading, horizontalSpacing: TranscriberTheme.spacing8,
                             verticalSpacing: TranscriberTheme.spacing8) {
                            ForEach(Array(stride(from: 0, to: links.count, by: 2)), id: \.self) { start in
                                GridRow {
                                    ForEach(links[start..<min(start + 2, links.count)], id: \.person.participantIdentifier) { link in
                                        personChip(link)
                                    }
                                }
                            }
                        }
                    }
                    besidePeopleLabel { personColumn }
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
                        peopleLabel
                        personColumn
                    }
                }
            }
        }
        .padding(.vertical, MeetingsDetailPaneMetrics.factRowVerticalInset)
        .accessibilityElement(children: .contain)
    }

    private var peopleLabel: some View {
        Text("People")
            .font(TranscriberTheme.caption())
            .foregroundStyle(TranscriberTheme.textTertiary)
    }

    private func besidePeopleLabel<Chips: View>(@ViewBuilder _ chips: () -> Chips) -> some View {
        HStack(alignment: .top, spacing: MeetingsDetailPaneMetrics.factRowSpacing) {
            peopleLabel.frame(width: factLabelWidth, alignment: .leading)
            chips()
        }
    }

    private var personColumn: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            ForEach(links, id: \.person.participantIdentifier) { link in
                personChip(link)
            }
        }
    }

    private func fieldValue(_ value: String) -> Text {
        Text(value)
            .font(TranscriberTheme.caption())
            .foregroundStyle(TranscriberTheme.textSecondary)
    }

    @ViewBuilder
    private func eventDetail(_ event: UnifiedCalendarEvent) -> some View {
        heading(event.title, status: "Coming up")
        keyGrid {
            field("Time", "\(event.startDate.formatted(date: .abbreviated, time: .shortened)) to \(event.endDate.formatted(date: .omitted, time: .shortened))")
            field("People", event.attendees.isEmpty ? "No one listed" : event.attendees.map(\.displayName).joined(separator: ", "))
            if let host = event.meetingURL?.host() {
                field("Link", host, help: host)
            }
        }
    }

    private func heading(_ title: String, status: String, state: MeetingsStateLabel? = nil) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
            Group {
                if searchTerms.isEmpty {
                    Text(title)
                } else {
                    Text(TranscriberSearchHighlightLogic.attributed(
                        title, terms: searchTerms,
                        font: TranscriberTheme.paneTitle()))
                }
            }
            .font(TranscriberTheme.paneTitle())
            .foregroundStyle(TranscriberTheme.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
            // Every state takes the same plate in the same place, so a finished meeting reads as one too.
            TranscriberBadge(text: state?.text ?? status, tone: state?.tone ?? .neutral)
        }
    }

    /// The facts between two hairlines, as Raycast's metadata list draws them.
    private func keyGrid<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
            content()
        }
        .padding(.vertical, TranscriberTheme.spacing12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .top) { Rectangle().fill(TranscriberTheme.listHairline).frame(height: 1) }
        .overlay(alignment: .bottom) { Rectangle().fill(TranscriberTheme.listHairline).frame(height: 1) }
        .padding(.vertical, TranscriberTheme.spacing12)
    }

    private func field(_ label: String, _ value: String, help: String? = nil) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: MeetingsDetailPaneMetrics.factRowSpacing) {
            Text(label)
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textTertiary)
                .frame(width: factLabelWidth, alignment: .leading)
            if let help {
                // A long value gives way on one line instead of growing the row; the help carries it whole.
                fieldValue(value)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .help(help)
            } else {
                fieldValue(value)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        // A 12 point line on the mockup's 18.5 point line box, so the facts step 24.5 points.
        .padding(.vertical, MeetingsDetailPaneMetrics.factRowVerticalInset)
        .accessibilityElement(children: .combine)
    }

    /// What the text under the facts is: the notes, the agenda typed before the meeting, or the transcript.
    static func summaryTitle(_ meeting: MeetingRecord) -> String {
        if !meeting.formattedNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "Notes" }
        if !meeting.manualNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "Agenda" }
        if meeting.status == .noteOnly { return "Notes" }
        return "Transcript"
    }

    private static func dateLine(_ meeting: MeetingRecord) -> String {
        guard let start = MeetingBrowserLogic.parseDate(meeting.startTime) else {
            return MeetingBrowserLogic.formatStartTime(meeting.startTime)
        }
        let date = start.formatted(date: .abbreviated, time: .shortened)
        guard let duration = MeetingsListFormatting.recordingLength(meeting.durationSeconds) else { return date }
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

}

/// The preview while no meeting, event or folder is chosen.
struct MeetingsNothingSelected: View {
    var body: some View {
        TranscriberEmptyState(symbol: "waveform", title: "Nothing selected",
                              detail: "Choose a meeting to read its notes here.")
            .padding(.horizontal, TranscriberTheme.spacing16)
            .transcriberEmptyPlacement()
    }
}

// MARK: - 7. ACTIVITY SCOPE
/// What the Meetings page lists. Meetings is its own list; every other scope shows the activity
/// feed, one day-grouped list of meetings, dictations, Cotypist runs and Quill conversations,
/// or of one of those kinds.
enum MeetingsActivityScope: String, CaseIterable, Equatable, Sendable {
    case meetings, all, dictations, cotypist, quill

    /// The scopes of the feed, in the order the scope menu lists them.
    static let activities: [MeetingsActivityScope] = [.all, .dictations, .cotypist, .quill]

    var label: String {
        switch self {
        case .meetings: return "Meetings"
        case .all: return "All activity"
        case .dictations: return "Dictations"
        case .cotypist: return "Cotypist"
        case .quill: return "Quill"
        }
    }

    /// The activity name the history store filters by; it matches the label.
    var searchActivity: String { label }

    var symbol: String {
        switch self {
        case .meetings: return "person.wave.2"
        case .all: return "clock"
        case .dictations: return "mic"
        case .cotypist: return "text.cursor"
        case .quill: return "quote.bubble"
        }
    }

    var showsFeed: Bool { self != .meetings }

    /// One kind asks the store even without a search; all activity reads the loaded feed rows.
    var filtersFeed: Bool { showsFeed && self != .all }
}

/// The Command-K entries the Meetings page and its activity feed share, built here so the two
/// faces list them alike and tests can run them.
enum MeetingsActivityActions {
    static func ask(scope: MeetingsActivityScope, perform: @escaping () -> Void) -> TranscriberAction {
        TranscriberAction(id: "ask", title: scope.showsFeed ? "Ask about activity" : "Ask about meetings",
                     symbol: "bubble.left.and.text.bubble.right", shortcut: MeetingsBottomEdge.askShortcut,
                     perform: perform)
    }

    /// A second page with Meetings first, then each activity, the current one checked and named
    /// beside the Activity type label so the panel says what the feed shows now.
    static func showActivity(current: MeetingsActivityScope,
                             onPick: @escaping (MeetingsActivityScope) -> Void) -> TranscriberAction {
        let scopes = [MeetingsActivityScope.meetings] + MeetingsActivityScope.activities
        return TranscriberAction(id: "activity", title: "Activity type", symbol: "line.3.horizontal.decrease.circle",
                            children: [
            TranscriberActionSection(id: "activity-options", actions: scopes.map { scope in
                TranscriberAction(id: "activity-\(scope.rawValue)", title: scope.label,
                             symbol: scope.symbol,
                             isChosen: scope == current) { onPick(scope) }
            }),
        ], valueText: current.label)
    }

    static func dateRange<Filter: Hashable>(_ filters: [Filter], current: Filter, label: @escaping (Filter) -> String,
                                            onPick: @escaping (Filter) -> Void) -> TranscriberAction {
        TranscriberAction(id: "range", title: "Date range", symbol: "line.3.horizontal.decrease", children: [
            TranscriberActionSection(id: "range-options", actions: filters.map { filter in
                TranscriberAction(id: "range-\(label(filter))", title: label(filter),
                             symbol: "calendar",
                             isChosen: filter == current) { onPick(filter) }
            }),
        ])
    }

    static func openInsights(perform: @escaping () -> Void) -> TranscriberAction {
        TranscriberAction(id: "insights", title: "Open insights", symbol: "chart.bar", perform: perform)
    }
}

// MARK: - 8b. RECORDING OWNERSHIP
/// Separates the meeting that records now from one whose stored state still says recording. The
/// live id is `AppState.activeMeetingCaptureID`, which the controller publishes from the first
/// preparation of a recording until its capture has ended. `AppState.recordingMeetingID` is that
/// id while a capture runs.
enum MeetingsRecordingOwnership {
    /// A meeting shows Pause, Stop and Discard only when the running recording is its own, because
    /// those commands act on the running recording.
    static func ownsRecording(meeting: MeetingRecord, recordingID: Int64?) -> Bool {
        isLive(meeting, liveMeetingID: recordingID)
    }

    /// Whether another meeting than `id` holds the recording session.
    static func recordsAnother(than id: Int64, recordingID: Int64?) -> Bool {
        recordingID.map { $0 != id } ?? false
    }

    /// How long a start may take before an older recording could be mistaken for it.
    static let startWindow: TimeInterval = 3_600

    /// The meeting that holds the recording session, for what a row, a preview and a menu say. A
    /// start publishes its id, and until then it is the recording that began last and no longer
    /// ago than `startWindow`, so one that stopped earlier stays Interrupted. An import starts no
    /// recording.
    static func sessionMeetingID(published: Int64?, isStarting: Bool, isImporting: Bool,
                                 meetings: [MeetingRecord], now: Date) -> Int64? {
        if let published { return published }
        guard isStarting, !isImporting else { return nil }
        return meetings.compactMap { meeting -> (id: Int64, start: Date)? in
            guard meeting.status == .recording,
                  let start = MeetingBrowserLogic.parseDate(meeting.startTime),
                  now.timeIntervalSince(start) < startWindow else { return nil }
            return (meeting.id, start)
        }
        .max { $0.start < $1.start }?.id
    }

    static func isLive(_ meeting: MeetingRecord, liveMeetingID: Int64?) -> Bool {
        meeting.status == .recording && meeting.id == liveMeetingID
    }

    /// A stored recording state without a running recording of its own, also while another meeting
    /// records: the row, the preview and the menu all say that it stopped before it was finished.
    static func isInterrupted(meeting: MeetingRecord, liveMeetingID: Int64?) -> Bool {
        meeting.status == .recording && meeting.id != liveMeetingID
    }
}

/// The word, the hue and the glyph of a meeting that is not simply done. Nil for one that is.
struct MeetingsStateLabel: Equatable {
    let text: String
    let tone: TranscriberBadgeTone
    let symbol: String

    /// A meeting that still starts records nothing yet, so it says Starting. Its id is already the live
    /// one then, which keeps an older stopped recording Interrupted meanwhile.
    static func of(_ meeting: MeetingRecord, liveMeetingID: Int64?, isStarting: Bool = false,
                   isPaused: Bool = false) -> MeetingsStateLabel? {
        if MeetingsRecordingOwnership.isInterrupted(meeting: meeting, liveMeetingID: liveMeetingID) {
            return MeetingsStateLabel(text: "Interrupted", tone: .warning, symbol: "record.circle")
        }
        switch meeting.status {
        case .recording:
            if isStarting {
                return MeetingsStateLabel(text: meeting.status.displayLabel(isStarting: true), tone: .neutral,
                                          symbol: "hourglass")
            }
            // A paused meeting records nothing for now, so it reads in the word and the amber of the
            // sidebar pill and the Today card, never in the coral of a running recording.
            return isPaused
                ? MeetingsStateLabel(text: TranscriberRecordingBarLogic.pausedLabel, tone: .warning, symbol: "pause.fill")
                : MeetingsStateLabel(text: "Recording", tone: .destructive, symbol: "record.circle")
        case .processing: return MeetingsStateLabel(text: "Processing", tone: .warning, symbol: "hourglass")
        case .failed: return MeetingsStateLabel(text: "Failed", tone: .destructive, symbol: "exclamationmark.triangle")
        case .completed, .noteOnly: return nil
        }
    }
}

// MARK: - 9. FOLDER BROWSER
/// Where the folder browser is: the whole library at the top level, one folder, or the meetings
/// no folder holds. The browser keeps this beside the sidebar's selected folder, since Unfiled
/// is a place without a folder id.
enum MeetingsFolderLocation: Hashable, Codable, Sendable {
    case library
    case all
    case folder(Int64)
    case unfiled

    var folderID: Int64? {
        if case .folder(let id) = self { return id }
        return nil
    }

    var title: String {
        switch self {
        case .library: return "Meetings"
        case .all: return "All meetings"
        case .folder: return "Folder"
        case .unfiled: return "Unfiled"
        }
    }
}

/// One meeting's place on a folder's timeline: when it started and how long it ran.
struct FolderMeetingSpan: Equatable, Hashable, Sendable {
    let start: Date
    let duration: TimeInterval
}

/// A month name under the large tile's timeline and where it sits along the axis.
struct FolderTimelineMonthMark: Equatable, Sendable {
    let label: String
    let fraction: Double
}

/// One of a folder's newest meetings, as the preview pane lists it.
struct FolderLatestMeeting: Equatable, Hashable, Sendable {
    let id: Int64
    let title: String
    let date: Date
    let duration: TimeInterval
    /// What the meeting draws before its name. Set as the row is drawn, since a summary is kept
    /// while a recording starts and stops.
    var glyph: TranscriberListIcon = .symbol("waveform")
}

/// A folder's rolled-up facts: everything the tile, the list columns and the preview pane read.
/// `id` is nil for Unfiled, which holds the meetings no folder claims and always sorts last.
struct FolderSummary: Identifiable, Equatable, Sendable {
    let id: Int64?
    let name: String
    /// Meetings filed directly in this folder.
    let directCount: Int
    /// Meetings in this folder or any of its subfolders.
    let count: Int
    /// Folders directly inside this one.
    let subfolderCount: Int
    /// The newest meeting at or below this folder.
    let newestDate: Date?
    /// The summed length of every meeting at or below this folder.
    let totalDuration: TimeInterval
    /// Distinct people across the folder and its subfolders, most recently met first.
    let people: [String]
    /// Up to three newest meetings. A folder with no meetings of its own takes them from its
    /// subfolders, so a parent such as Dailies still previews what is inside.
    var newestMeetings: [FolderLatestMeeting]
    /// Every meeting of the last eight weeks at or below this folder, oldest to newest.
    let recentMeetings: [FolderMeetingSpan]
    /// The eight weeks the tile's timeline draws.
    let timelineWindow: DateInterval

    /// True for All meetings, which has no folder id either but is every meeting, not the loose ones.
    var isLibrary = false

    var isEmpty: Bool { count == 0 }
    var isUnfiled: Bool { id == nil && !isLibrary }

    /// The summary with the glyph of each of its newest meetings as `glyph` answers now.
    func drawingNewest(_ glyph: (Int64) -> TranscriberListIcon) -> FolderSummary {
        var summary = self
        for index in summary.newestMeetings.indices {
            summary.newestMeetings[index].glyph = glyph(summary.newestMeetings[index].id)
        }
        return summary
    }
}

enum FolderSummaryLogic {
    /// The timeline window and `recentMeetings` cover eight weeks.
    static let timelineDays = 56
    static let newestLimit = 3

    /// The bar the tile draws in Mist: the newest meeting in the window, whatever order the
    /// spans arrive in. Nil when the window is empty.
    static func newestSpanIndex(_ spans: [FolderMeetingSpan]) -> Int? {
        spans.indices.max { left, right in
            spans[left].start != spans[right].start
                ? spans[left].start < spans[right].start
                : left < right
        }
    }

    /// The month marks under a large tile's axis: the current month and the one before it, each
    /// centred on the part of its month the window shows, as a fraction of the window from 0 at
    /// its start to 1 at its end.
    static func monthMarks(window: DateInterval, calendar: Calendar = .current,
                           locale: Locale = .current) -> [FolderTimelineMonthMark] {
        let duration = max(window.duration, 1)
        let end = window.end.addingTimeInterval(-1)
        let months = [calendar.date(byAdding: .month, value: -1, to: end), end].compactMap { $0 }
        var style = Date.FormatStyle().month(.abbreviated)
        style.locale = locale
        style.timeZone = calendar.timeZone
        return months.compactMap { date in
            guard let month = calendar.dateInterval(of: .month, for: date) else { return nil }
            let left = max(window.start, month.start)
            let right = min(window.end, month.end)
            guard right > left else { return nil }
            let middle = (left.timeIntervalSince(window.start) + right.timeIntervalSince(window.start)) / 2
            return FolderTimelineMonthMark(label: date.formatted(style), fraction: middle / duration)
        }
    }

    /// One summary per folder in the order the folders are given, then Unfiled last. A meeting
    /// whose folder is gone counts as Unfiled, so nothing in the library disappears from the grid.
    static func summaries(
        meetings: [FolderMeetingRow],
        folders: [MeetingFolder],
        participants: [Int64: [String]] = [:],
        now: Date,
        calendar: Calendar = .current
    ) -> [FolderSummary] {
        let knownFolderIDs = Set(folders.map(\.id))
        let children = Dictionary(grouping: folders.compactMap { folder -> (Int64, Int64)? in
            guard let parentID = folder.parentID, knownFolderIDs.contains(parentID) else { return nil }
            return (parentID, folder.id)
        }, by: { $0.0 }).mapValues { $0.map { $0.1 } }

        var datedRows: [Int64: [DatedFolderRow]] = [:]
        var unfiledRows: [DatedFolderRow] = []
        for meeting in meetings {
            let dated = DatedFolderRow(row: meeting, date: MeetingBrowserLogic.parseDate(meeting.startTime))
            if let folderID = meeting.folderID, knownFolderIDs.contains(folderID) {
                datedRows[folderID, default: []].append(dated)
            } else {
                unfiledRows.append(dated)
            }
        }

        var rolled: [Int64: [DatedFolderRow]] = [:]
        func rowsUnder(_ id: Int64) -> [DatedFolderRow] {
            if let known = rolled[id] { return known }
            var all = datedRows[id] ?? []
            for child in children[id] ?? [] { all += rowsUnder(child) }
            rolled[id] = all
            return all
        }

        let window = DateInterval(start: now.addingTimeInterval(-Double(timelineDays) * 86_400), end: now)
        var result: [FolderSummary] = folders.map { folder in
            makeSummary(
                id: folder.id,
                name: folder.name,
                directCount: datedRows[folder.id]?.count ?? 0,
                all: rowsUnder(folder.id),
                subfolderCount: children[folder.id]?.count ?? 0,
                participants: participants,
                window: window
            )
        }
        result.append(makeSummary(
            id: nil,
            name: "Unfiled",
            directCount: unfiledRows.count,
            all: unfiledRows,
            subfolderCount: 0,
            participants: participants,
            window: window
        ))
        return result
    }

    private struct DatedFolderRow {
        let row: FolderMeetingRow
        let date: Date?
    }

    private static func makeSummary(
        id: Int64?,
        name: String,
        directCount: Int,
        all: [DatedFolderRow],
        subfolderCount: Int,
        participants: [Int64: [String]],
        window: DateInterval
    ) -> FolderSummary {
        let dated = all.filter { $0.date != nil }
        let newestDate = dated.compactMap(\.date).max()
        let totalDuration = all.reduce(0) { $0 + max(0, $1.row.durationSeconds) }

        let byRecency = dated.sorted { left, right in
            let l = left.date ?? .distantPast
            let r = right.date ?? .distantPast
            if l != r { return l > r }
            return left.row.id > right.row.id
        }
        var seenPeople = Set<String>()
        var people: [String] = []
        for entry in byRecency {
            for raw in participants[entry.row.id] ?? [] {
                let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { continue }
                if seenPeople.insert(trimmed.lowercased()).inserted { people.append(trimmed) }
            }
        }
        let newestMeetings = byRecency.prefix(newestLimit).map { entry in
            FolderLatestMeeting(
                id: entry.row.id,
                title: entry.row.title,
                date: entry.date ?? .distantPast,
                duration: max(0, entry.row.durationSeconds)
            )
        }
        let recent = dated.compactMap { entry -> FolderMeetingSpan? in
            guard let date = entry.date, date >= window.start, date <= window.end else { return nil }
            return FolderMeetingSpan(start: date, duration: max(0, entry.row.durationSeconds))
        }.sorted { left, right in
            if left.start != right.start { return left.start < right.start }
            return left.duration < right.duration
        }
        return FolderSummary(
            id: id,
            name: name,
            directCount: directCount,
            count: all.count,
            subfolderCount: subfolderCount,
            newestDate: newestDate,
            totalDuration: totalDuration,
            people: people,
            newestMeetings: Array(newestMeetings),
            recentMeetings: recent,
            timelineWindow: window
        )
    }

    /// One summary over every meeting, for the All meetings place. Folders do not matter here,
    /// so it carries no subfolder count and its direct count is the whole library.
    static func librarySummary(
        meetings: [FolderMeetingRow],
        participants: [Int64: [String]] = [:],
        now: Date
    ) -> FolderSummary {
        let window = DateInterval(start: now.addingTimeInterval(-Double(timelineDays) * 86_400), end: now)
        let rows = meetings.map { DatedFolderRow(row: $0, date: MeetingBrowserLogic.parseDate($0.startTime)) }
        var summary = makeSummary(id: nil, name: "All meetings", directCount: rows.count, all: rows, subfolderCount: 0,
                                  participants: participants, window: window)
        summary.isLibrary = true
        return summary
    }

    /// The last summaries and what they were made from. The typed search does not change them, so a
    /// letter in the search reads them here. Their window of days moves on with the clock, which a
    /// minute is close enough for.
    @MainActor
    final class SummaryMemory {
        private struct Key: Equatable {
            let meetings: [FolderMeetingRow]
            let folders: [MeetingFolder]
            let participants: [Int64: [String]]
            let minute: Int
        }

        private var key: Key?
        private var value: (folders: [FolderSummary], library: FolderSummary)?

        func summaries(meetings: [FolderMeetingRow], folders: [MeetingFolder], participants: [Int64: [String]],
                       now: Date) -> (folders: [FolderSummary], library: FolderSummary) {
            let key = Key(meetings: meetings, folders: folders, participants: participants,
                          minute: Int((now.timeIntervalSinceReferenceDate / 60).rounded(.down)))
            if let value, key == self.key { return value }
            let made = (folders: FolderSummaryLogic.summaries(meetings: meetings, folders: folders,
                                                              participants: participants, now: now),
                        library: FolderSummaryLogic.librarySummary(meetings: meetings, participants: participants, now: now))
            self.key = key
            value = made
            return made
        }
    }

    /// The summary for a folder id, or Unfiled for nil.
    static func summary(for id: Int64?, in summaries: [FolderSummary]) -> FolderSummary? {
        summaries.first { $0.id == id }
    }
}

/// The five ways a folder grid can be ordered, as Finder's View menu names them.
enum FolderSortKey: String, CaseIterable, Hashable, Codable, Sendable {
    case name, lastMeeting, recordedTime, meetingCount, people

    /// The sort button and the action panel name.
    var label: String {
        switch self {
        case .name: return "Name"
        case .lastMeeting: return "Last meeting"
        case .recordedTime: return "Recorded time"
        case .meetingCount: return "Meetings"
        case .people: return "People"
        }
    }

    /// The list view's column header.
    var columnTitle: String {
        switch self {
        case .name: return "Name"
        case .lastMeeting: return "Last meeting"
        case .recordedTime: return "Recorded"
        case .meetingCount: return "Meetings"
        case .people: return "People"
        }
    }

    var symbol: String {
        switch self {
        case .name: return "textformat"
        case .lastMeeting: return "clock"
        case .recordedTime: return "timer"
        case .meetingCount: return "number"
        case .people: return "person.2"
        }
    }

    /// A text key starts at A and numbers and dates start at the top, as a Finder header click does.
    var defaultAscending: Bool { self == .name }

    /// What the two directions read for this key, as the action panel and VoiceOver say them.
    func directionLabel(ascending: Bool) -> String {
        switch self {
        case .name: return ascending ? "A to Z" : "Z to A"
        case .lastMeeting: return ascending ? "Oldest first" : "Newest first"
        case .recordedTime: return ascending ? "Shortest first" : "Longest first"
        case .meetingCount, .people: return ascending ? "Low to high" : "High to low"
        }
    }

    var sortStyle: TranscriberSortDirectionStyle {
        switch self {
        case .name: return .text
        case .lastMeeting: return .date
        case .recordedTime, .meetingCount, .people: return .number
        }
    }
}

/// A key and its direction. The default is the newest meeting first, which is how the grid opens.
struct FolderSort: Equatable, Hashable, Codable, Sendable {
    var key: FolderSortKey = .lastMeeting
    var ascending: Bool = false

    static let `default` = FolderSort(key: .lastMeeting, ascending: false)

    var chipLabel: String { "\(key.label) \(ascending ? "↑" : "↓")" }
}

/// The three Finder views the view switch offers, in switch order.
enum FolderBrowserViewMode: String, CaseIterable, Hashable, Codable, Sendable {
    case icons, list, columns

    var label: String {
        switch self {
        case .icons: return "Icons"
        case .list: return "List"
        case .columns: return "Columns"
        }
    }

    var symbol: String {
        switch self {
        case .icons: return "square.grid.2x2"
        case .list: return "list.bullet"
        case .columns: return "rectangle.split.3x1"
        }
    }

    /// Command-1, 2 and 3 jump to sidebar rows, so the view keys take Control too.
    var shortcut: TranscriberShortcut {
        switch self {
        case .icons: return TranscriberShortcut("1", [.control, .command])
        case .list: return TranscriberShortcut("2", [.control, .command])
        case .columns: return TranscriberShortcut("3", [.control, .command])
        }
    }

    var toggled: FolderBrowserViewMode {
        switch self {
        case .icons: return .list
        case .list: return .columns
        case .columns: return .icons
        }
    }
}

/// The three icon sizes the slider steps through: 48, 96 and 144 points at 100 percent.
enum FolderIconSize: String, CaseIterable, Hashable, Codable, Sendable {
    case small, medium, large

    var width: CGFloat {
        switch self {
        case .small: return 48
        case .medium: return 96
        case .large: return 144
        }
    }

    var label: String {
        switch self {
        case .small: return "Small"
        case .medium: return "Medium"
        case .large: return "Large"
        }
    }

    /// The room beside a tile, into which its name may run.
    static let cellSideRoom: CGFloat = 13
    /// The space one tile takes in the grid, tile plus its side padding for the name.
    var cellWidth: CGFloat { width + 2 * Self.cellSideRoom }

    var next: FolderIconSize {
        switch self {
        case .small: return .medium
        case .medium: return .large
        case .large: return .large
        }
    }

    var previous: FolderIconSize {
        switch self {
        case .small: return .small
        case .medium: return .small
        case .large: return .medium
        }
    }
}

/// The semantic zoom of a folder tile, picked from the unzoomed width so text never drops below
/// the 11 point metadata step.
enum FolderTileTier: String, CaseIterable, Hashable, Sendable {
    case small, medium, large

    init(unzoomedWidth: CGFloat) {
        if unzoomedWidth < 64 {
            self = .small
        } else if unzoomedWidth < 120 {
            self = .medium
        } else {
            self = .large
        }
    }
}

/// What a tile, row or grid item draws: at rest, under the pointer or chosen.
enum TranscriberTileState: Equatable, Hashable, Sendable {
    case rest, hover, selected
}

/// What the folder browser opens with in one place. View, sort and icon size are remembered per
/// folder, falling back to the defaults.
struct FolderBrowserSettings: Equatable, Codable, Sendable {
    /// The view the person chose for this place, or nil while the place follows the width.
    var pickedView: FolderBrowserViewMode?
    /// The view to draw. Without a pick it reads Columns, and the browser replaces that with
    /// `FolderBrowserLogic.defaultView(width:zoom:)` when it knows the width. Setting it is a pick.
    var view: FolderBrowserViewMode {
        get { pickedView ?? .columns }
        set { pickedView = newValue }
    }
    var sort: FolderSort = .default
    var iconSize: FolderIconSize = .medium
}

/// The stored memory of the folder browser: one default and a per-folder override where the
/// operator changed something. Folders are keyed by their id, with the library root and Unfiled
/// as their own keys.
struct FolderBrowserStore: Equatable, Codable, Sendable {
    var defaults = FolderBrowserSettings()
    var folders: [String: FolderBrowserSettings] = [:]
}

extension PerformanceCounters.Name {
    /// The stored folder view settings were decoded from their JSON text.
    static let folderBrowserDecode = PerformanceCounters.Name(rawValue: "folderBrowserDecode")
}

enum MeetingsFolderBrowserMemory {
    static let storageKey = "meetings.folderBrowser.v1"

    private final class StoreBox: @unchecked Sendable {
        let store: FolderBrowserStore
        init(_ store: FolderBrowserStore) { self.store = store }
    }

    /// The decoded stores by their stored text, so a redraw that asks again does not decode the
    /// same JSON. NSCache is thread-safe, and the stored text is the content of the value.
    private static let decodedStores = NSCache<NSString, StoreBox>()

    static func key(for location: MeetingsFolderLocation) -> String {
        switch location {
        case .library: return "library"
        case .all: return "all"
        case .unfiled: return "unfiled"
        case .folder(let id): return "folder-\(id)"
        }
    }

    /// Runs once per install: rewrites the stored places so every one follows the width again,
    /// and drops the retired Date and Folder grouping choice. The old `view` key is not decoded,
    /// so re-encoding keeps each place's sort and icon size and loses only its view.
    static func migrate(_ defaults: UserDefaults) {
        defaults.removeObject(forKey: "meetings_grouping")
        let marker = storageKey + ".responsive"
        guard !defaults.bool(forKey: marker) else { return }
        if let old = defaults.string(forKey: storageKey) {
            defaults.set(encode(decode(old)), forKey: storageKey)
        }
        defaults.set(true, forKey: marker)
    }

    static func decode(_ stored: String) -> FolderBrowserStore {
        let key = stored as NSString
        if let cached = decodedStores.object(forKey: key) { return cached.store }
        PerformanceCounters.count(.folderBrowserDecode, scope: stored)
        guard let data = stored.data(using: .utf8),
              let store = try? JSONDecoder().decode(FolderBrowserStore.self, from: data) else {
            return FolderBrowserStore()
        }
        decodedStores.setObject(StoreBox(store), forKey: key)
        return store
    }

    static func encode(_ store: FolderBrowserStore) -> String {
        guard let data = try? JSONEncoder().encode(store), let text = String(data: data, encoding: .utf8) else {
            return ""
        }
        return text
    }

    static func settings(for location: MeetingsFolderLocation, in store: FolderBrowserStore) -> FolderBrowserSettings {
        store.folders[key(for: location)] ?? store.defaults
    }

    static func updating(_ store: FolderBrowserStore, location: MeetingsFolderLocation,
                         _ change: (inout FolderBrowserSettings) -> Void) -> FolderBrowserStore {
        var next = store
        var settings = settings(for: location, in: store)
        change(&settings)
        next.folders[key(for: location)] = settings
        return next
    }

    /// "Use as defaults": the current place's settings become the default for every folder and
    /// the per-folder overrides are cleared, as Finder's Use as Defaults resets its views.
    static func usingAsDefaults(_ store: FolderBrowserStore, location: MeetingsFolderLocation) -> FolderBrowserStore {
        var next = store
        next.defaults = settings(for: location, in: store)
        next.folders = [:]
        return next
    }
}

/// One thing the browser can select: a folder, Unfiled or a meeting.
enum FolderBrowserItem: Hashable, Sendable {
    case all
    case folder(Int64)
    case unfiled
    case meeting(Int64)
}

/// What one folder level holds: its subfolders in sort order, two pinned scopes at the root, and the
/// meetings directly in it.
struct FolderBrowserEntries: Equatable {
    var allCount: Int?
    var folders: [FolderSummary] = []
    var unfiled: FolderSummary? = nil
    var meetings: [FolderMeetingRow] = []

    var isEmpty: Bool { folders.isEmpty && unfiled == nil && meetings.isEmpty }

    /// All meetings and Unfiled, which Icons draws as a full row each above its tiles.
    var fullRowCount: Int { (allCount == nil ? 0 : 1) + (unfiled == nil ? 0 : 1) }

    var items: [FolderBrowserItem] {
        var order: [FolderBrowserItem] = allCount == nil ? [] : [.all]
        if unfiled != nil { order.append(.unfiled) }
        order += folders.compactMap { $0.id.map(FolderBrowserItem.folder) }
        return order + meetings.map { .meeting($0.id) }
    }
}

/// A column of the Finder column view: one folder level, named by its header.
struct FolderBrowserColumn: Identifiable, Equatable {
    let id: String
    let title: String
    let entries: FolderBrowserEntries
}

/// A part of the header path bar. A part names a place or the selected meeting, and `hasMenu`
/// says that the places inside it are listed from the caret beside it.
struct FolderBrowserCrumb: Identifiable, Equatable {
    enum Kind: Equatable {
        case root
        case all
        case folder(Int64)
        case unfiled
        case meeting(Int64)
    }

    let kind: Kind
    let title: String
    let symbol: String
    let isLocation: Bool
    let hasMenu: Bool

    var id: String {
        switch kind {
        case .root: return "root"
        case .all: return "all"
        case .folder(let id): return "folder-\(id)"
        case .unfiled: return "unfiled"
        case .meeting(let id): return "meeting-\(id)"
        }
    }

    /// The place the part stands for, or nil for a meeting, which is no place of the browser.
    var place: MeetingsFolderLocation? {
        switch kind {
        case .root: return .library
        case .all: return .all
        case .folder(let id): return .folder(id)
        case .unfiled: return .unfiled
        case .meeting: return nil
        }
    }

    /// Where a click on the part goes. Every part before the last one is a link. The last part is
    /// one only when it names a selected folder that is not open yet, since a link to the page a
    /// person is already on does nothing.
    func destination(isLast: Bool) -> MeetingsFolderLocation? {
        isLast && isLocation ? nil : place
    }
}

/// One part of a drawn path: a crumb, or the ellipsis that stands for the crumbs a narrow row
/// folds away, named so a hover and VoiceOver still say what it hides.
enum FolderBrowserTrailPart: Equatable, Identifiable {
    case crumb(FolderBrowserCrumb)
    case collapsed([FolderBrowserCrumb])

    var id: String {
        switch self {
        case .crumb(let crumb): return crumb.id
        case .collapsed: return "collapsed"
        }
    }
}

/// One row of a folder part's menu: where it goes, what it reads and whether it is where the
/// browser already is.
struct FolderBrowserMenuChoice: Equatable {
    let title: String
    let location: MeetingsFolderLocation
    let isChosen: Bool
}

/// The back and forward stacks of the browser. Moving somewhere new pushes the place left behind
/// and drops any forward history, as Finder does.
struct FolderBrowserHistory: Equatable, Sendable {
    var location: MeetingsFolderLocation = .all
    var back: [MeetingsFolderLocation] = []
    var forward: [MeetingsFolderLocation] = []

    var canGoBack: Bool { !back.isEmpty }
    var canGoForward: Bool { !forward.isEmpty }

    mutating func go(to next: MeetingsFolderLocation) {
        guard next != location else { return }
        back.append(location)
        forward.removeAll()
        location = next
    }

    mutating func goBack() {
        guard let previous = back.popLast() else { return }
        forward.append(location)
        location = previous
    }

    mutating func goForward() {
        guard let next = forward.popLast() else { return }
        back.append(location)
        location = next
    }
}

/// The list view's columns. Every column but Latest sorts; Latest shows the newest meeting by
/// title and date as round three planned.
enum FolderListColumn: Hashable, CaseIterable, Sendable {
    case name, latest, lastMeeting, meetings, recorded, people

    var title: String {
        switch self {
        case .name: return "Name"
        case .latest: return "Latest"
        case .lastMeeting: return "Last meeting"
        case .meetings: return "Meetings"
        case .recorded: return "Recorded"
        case .people: return "People"
        }
    }

    var sortKey: FolderSortKey? {
        switch self {
        case .name: return .name
        case .latest: return nil
        case .lastMeeting: return .lastMeeting
        case .meetings: return .meetingCount
        case .recorded: return .recordedTime
        case .people: return .people
        }
    }

    var sortStyle: TranscriberSortDirectionStyle? {
        switch self {
        case .name: return .text
        case .latest: return nil
        case .lastMeeting: return .date
        case .meetings, .recorded, .people: return .number
        }
    }
}

/// The rules of the folder browser: the summaries' sort order, what a level holds, the path bar
/// and its menus, the column levels, the history and the grid keyboard. All pure, so the tests
/// pin the behaviour without a window.
enum FolderBrowserLogic {
    static let backShortcut = TranscriberShortcut("[", .command)
    static let forwardShortcut = TranscriberShortcut("]", .command)
    static let enclosingShortcut = TranscriberShortcut(key: .upArrow, .command)
    static let openShortcut = TranscriberShortcut(key: .downArrow, .command)

    // MARK: SORT

    static func sorted(_ summaries: [FolderSummary], by sort: FolderSort) -> [FolderSummary] {
        summaries.sorted { left, right in
            let primary = compare(left, right, key: sort.key, ascending: sort.ascending)
            if primary != .orderedSame { return primary == .orderedAscending }
            let names = left.name.localizedStandardCompare(right.name)
            if names != .orderedSame { return names == .orderedAscending }
            return (left.id ?? -1) < (right.id ?? -1)
        }
    }

    private static func compare(_ left: FolderSummary, _ right: FolderSummary, key: FolderSortKey,
                                ascending: Bool) -> ComparisonResult {
        switch key {
        case .name:
            let result = left.name.localizedStandardCompare(right.name)
            if result == .orderedSame { return .orderedSame }
            return (result == .orderedAscending) == ascending ? .orderedAscending : .orderedDescending
        case .lastMeeting:
            switch (left.newestDate, right.newestDate) {
            case (nil, nil): return .orderedSame
            case (nil, _): return .orderedDescending
            case (_, nil): return .orderedAscending
            case let (l?, r?):
                if l == r { return .orderedSame }
                return (l < r) == ascending ? .orderedAscending : .orderedDescending
            }
        case .recordedTime:
            return ordered(left.totalDuration, right.totalDuration, ascending: ascending)
        case .meetingCount:
            return ordered(left.count, right.count, ascending: ascending)
        case .people:
            return ordered(left.people.count, right.people.count, ascending: ascending)
        }
    }

    private static func ordered<T: Comparable>(_ left: T, _ right: T, ascending: Bool) -> ComparisonResult {
        if left == right { return .orderedSame }
        return (left < right) == ascending ? .orderedAscending : .orderedDescending
    }

    /// The sort after a click on a list header: the same column reverses, another column starts
    /// in its own first direction, and a column that does not sort changes nothing.
    static func headerClick(_ key: FolderSortKey?, current: FolderSort) -> FolderSort {
        guard let key else { return current }
        if key == current.key { return FolderSort(key: key, ascending: !current.ascending) }
        return FolderSort(key: key, ascending: key.defaultAscending)
    }

    // MARK: ENTRIES

    /// What a level holds, with folders sorted by the current sort, folders first, Unfiled last
    /// at the root, and the meetings directly in the folder narrowed by the search text.
    static func entries(
        location: MeetingsFolderLocation,
        folders: [MeetingFolder],
        summaries: [FolderSummary],
        meetings: [FolderMeetingRow],
        query: String = "",
        sort: FolderSort
    ) -> FolderBrowserEntries {
        let normalized = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let known = Set(folders.map(\.id))
        let children: [MeetingFolder]
        switch location {
        case .library:
            children = folders.filter { $0.parentID == nil || !known.contains($0.parentID ?? -1) }
        case .folder(let id):
            children = folders.filter { $0.parentID == id }
        case .unfiled, .all:
            children = []
        }
        let childSummaries = sorted(children.compactMap { FolderSummaryLogic.summary(for: $0.id, in: summaries) }, by: sort)

        func matches(_ meeting: FolderMeetingRow) -> Bool {
            guard !normalized.isEmpty else { return true }
            return meeting.title.range(of: normalized, options: [.caseInsensitive, .diacriticInsensitive]) != nil
        }

        switch location {
        case .library:
            let unfiled = FolderSummaryLogic.summary(for: nil, in: summaries)
            return FolderBrowserEntries(allCount: meetings.count, folders: childSummaries, unfiled: unfiled)
        case .all:
            return FolderBrowserEntries(meetings: sortedMeetings(meetings.filter(matches), by: sort))
        case .folder(let id):
            let direct = meetings.filter { $0.folderID == id && matches($0) }
            return FolderBrowserEntries(folders: childSummaries, unfiled: nil,
                                         meetings: sortedMeetings(direct, by: sort))
        case .unfiled:
            let loose = meetings.filter { meeting in
                guard let folderID = meeting.folderID else { return true }
                return !known.contains(folderID)
            }.filter(matches)
            return FolderBrowserEntries(folders: [], unfiled: nil, meetings: sortedMeetings(loose, by: sort))
        }
    }

    /// Meetings inside a folder sort by the same keys as folders where the key means something:
    /// name and length follow the direction, date uses its own, and the folder-only keys keep the
    /// newest meeting first.
    static func sortedMeetings(_ meetings: [FolderMeetingRow], by sort: FolderSort) -> [FolderMeetingRow] {
        let dated = meetings.map { ($0, MeetingBrowserLogic.parseDate($0.startTime) ?? .distantPast) }
        return dated.sorted { left, right in
            switch sort.key {
            case .name:
                let order = left.0.title.localizedCaseInsensitiveCompare(right.0.title)
                if order != .orderedSame { return (order == .orderedAscending) == sort.ascending }
            case .lastMeeting:
                if left.1 != right.1 { return (left.1 < right.1) == sort.ascending }
            case .recordedTime:
                if left.0.durationSeconds != right.0.durationSeconds {
                    return (left.0.durationSeconds < right.0.durationSeconds) == sort.ascending
                }
            case .meetingCount, .people:
                if left.1 != right.1 { return left.1 > right.1 }
            }
            let names = left.0.title.localizedCaseInsensitiveCompare(right.0.title)
            if names != .orderedSame { return names == .orderedAscending }
            return left.0.id < right.0.id
        }.map(\.0)
    }

    // MARK: TREE AND PATH

    /// The folders from the top level down to and including `id`, or empty when it is unknown.
    static func ancestorChain(of id: Int64, in folders: [MeetingFolder]) -> [MeetingFolder] {
        let byID = Dictionary(folders.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var chain: [MeetingFolder] = []
        var seen = Set<Int64>()
        var current: Int64? = id
        while let folderID = current, let folder = byID[folderID], seen.insert(folderID).inserted {
            chain.insert(folder, at: 0)
            current = folder.parentID
        }
        return chain
    }

    /// The folder one level above the location, or nil at the top level.
    static func enclosing(of location: MeetingsFolderLocation, folders: [MeetingFolder]) -> MeetingsFolderLocation? {
        switch location {
        case .library: return nil
        case .all, .unfiled: return .library
        case .folder(let id):
            guard let folder = folders.first(where: { $0.id == id }) else { return .library }
            guard let parentID = folder.parentID, folders.contains(where: { $0.id == parentID }) else { return .library }
            return .folder(parentID)
        }
    }

    /// The path bar: the browsed path from the root down, then the selected folder or meeting as
    /// its last part when that is not already on the path.
    static func crumbs(
        location: MeetingsFolderLocation,
        selection: FolderBrowserItem?,
        folders: [MeetingFolder],
        summaries: [FolderSummary],
        meetings: [FolderMeetingRow]
    ) -> [FolderBrowserCrumb] {
        func hasChildFolders(_ id: Int64) -> Bool { folders.contains { $0.parentID == id } }
        var crumbs: [FolderBrowserCrumb] = [
            FolderBrowserCrumb(kind: .root, title: "Meetings", symbol: "person.wave.2",
                               isLocation: true, hasMenu: true),
        ]
        switch location {
        case .library: break
        case .all:
            crumbs.append(FolderBrowserCrumb(kind: .all, title: "All meetings", symbol: "calendar",
                                             isLocation: true, hasMenu: false))
        case .folder(let id):
            for folder in ancestorChain(of: id, in: folders) {
                crumbs.append(FolderBrowserCrumb(kind: .folder(folder.id), title: folder.name, symbol: "folder",
                                                 isLocation: true, hasMenu: hasChildFolders(folder.id)))
            }
        case .unfiled:
            crumbs.append(FolderBrowserCrumb(kind: .unfiled, title: "Unfiled", symbol: "tray",
                                             isLocation: true, hasMenu: false))
        }
        guard let selection else { return crumbs }
        let alreadyListed: Bool
        switch selection {
        case .folder(let id): alreadyListed = crumbs.contains { $0.kind == .folder(id) }
        case .unfiled: alreadyListed = crumbs.contains { $0.kind == .unfiled }
        case .meeting: alreadyListed = false
        case .all: return crumbs
        }
        guard !alreadyListed else { return crumbs }
        switch selection {
        case .all: break
        case .folder(let id):
            // The list outline can select a subfolder several levels down, so the path carries
            // every folder between the browsed level and the selection.
            for folder in ancestorChain(of: id, in: folders) where !crumbs.contains(where: { $0.kind == .folder(folder.id) }) {
                crumbs.append(FolderBrowserCrumb(kind: .folder(folder.id), title: folder.name, symbol: "folder",
                                                 isLocation: false, hasMenu: hasChildFolders(folder.id)))
            }
        case .unfiled:
            crumbs.append(FolderBrowserCrumb(kind: .unfiled, title: "Unfiled", symbol: "tray",
                                             isLocation: false, hasMenu: false))
        case .meeting(let id):
            if let meeting = meetings.first(where: { $0.id == id }) {
                crumbs.append(FolderBrowserCrumb(kind: .meeting(id), title: meeting.title, symbol: "waveform",
                                                 isLocation: false, hasMenu: false))
            }
        }
        return crumbs
    }

    /// The path of an opened meeting: the library, each folder down to the meeting's own, then the
    /// meeting. Every folder is a part of its own, so each one can be opened.
    static func documentCrumbs(meetingID: Int64, title: String, folderID: Int64?,
                               folders: [MeetingFolder]) -> [FolderBrowserCrumb] {
        let chain = folderID.map { ancestorChain(of: $0, in: folders) } ?? []
        return [FolderBrowserCrumb(kind: .root, title: "Meetings", symbol: "person.wave.2",
                                   isLocation: true, hasMenu: false)]
            + chain.map { FolderBrowserCrumb(kind: .folder($0.id), title: $0.name, symbol: "folder",
                                             isLocation: true, hasMenu: false) }
            + [FolderBrowserCrumb(kind: .meeting(meetingID), title: title, symbol: "waveform",
                                  isLocation: false, hasMenu: false)]
    }

    /// The keys a focused path part or caret needs for itself. The page's key monitor
    /// sees every key first and would open the selected row or play the meeting with them.
    static func pathKeeps(_ command: TranscriberListCommand) -> Bool {
        switch command {
        case .moveUp, .moveDown, .activate: return true
        case .shortcut(let shortcut):
            return shortcut.modifiers.isEmpty && [.character(" "), .leftArrow, .rightArrow].contains(shortcut.key)
        case .escape, .itemMenu: return false
        }
    }

    /// The folders at the level a path part stands for: the top-level folders for the root, and
    /// the child folders of a folder part. Unfiled is offered at the root when it holds anything.
    static func menuChoices(
        for crumb: FolderBrowserCrumb,
        location: MeetingsFolderLocation,
        folders: [MeetingFolder],
        summaries: [FolderSummary]
    ) -> [FolderBrowserMenuChoice] {
        let known = Set(folders.map(\.id))
        func choice(_ folder: MeetingFolder) -> FolderBrowserMenuChoice {
            FolderBrowserMenuChoice(title: folder.name, location: .folder(folder.id), isChosen: location == .folder(folder.id))
        }
        switch crumb.kind {
        case .root:
            return [
                FolderBrowserMenuChoice(title: "All meetings", location: .all, isChosen: location == .all),
                FolderBrowserMenuChoice(title: "Unfiled", location: .unfiled, isChosen: location == .unfiled)
            ] + folders.filter { $0.parentID == nil || !known.contains($0.parentID ?? -1) }.map(choice)
        case .folder(let id):
            return folders.filter { $0.parentID == id }.map(choice)
        case .all, .unfiled, .meeting:
            return []
        }
    }

    // MARK: COLUMNS

    /// The Miller columns: the top level first, then one column per folder on the way down to the
    /// browsed folder, whose own contents close the row.
    static func columns(
        location: MeetingsFolderLocation,
        folders: [MeetingFolder],
        summaries: [FolderSummary],
        meetings: [FolderMeetingRow],
        query: String = "",
        sort: FolderSort
    ) -> [FolderBrowserColumn] {
        let rootEntries = entries(location: .library, folders: folders, summaries: summaries, meetings: meetings,
                                  query: "", sort: sort)
        var columns = [FolderBrowserColumn(id: "root", title: "Meetings", entries: rootEntries)]
        switch location {
        case .library:
            break
        case .folder(let id):
            for folder in ancestorChain(of: id, in: folders) {
                let level = entries(location: .folder(folder.id), folders: folders, summaries: summaries,
                                    meetings: meetings, query: query, sort: sort)
                columns.append(FolderBrowserColumn(id: "folder-\(folder.id)", title: folder.name, entries: level))
            }
        case .all:
            let level = entries(location: .all, folders: folders, summaries: summaries, meetings: meetings,
                                query: query, sort: sort)
            columns.append(FolderBrowserColumn(id: "all", title: "All meetings", entries: level))
        case .unfiled:
            let level = entries(location: .unfiled, folders: folders, summaries: summaries, meetings: meetings,
                                query: query, sort: sort)
            columns.append(FolderBrowserColumn(id: "unfiled", title: "Unfiled", entries: level))
        }
        return columns
    }

    /// The width each Miller column takes: an even share of the room the browser has, never
    /// narrower than `minimum` and never wider than `maximum`, so two or three levels fill the
    /// page instead of leaving most of it empty, and a deep path scrolls.
    static func columnWidth(available: CGFloat, count: Int, minimum: CGFloat, maximum: CGFloat) -> CGFloat {
        let columns = CGFloat(max(count, 1))
        let share = (available - (columns - 1)) / columns
        return min(maximum, max(minimum, share))
    }

    /// Whether a blank is the Space key of the Today band and not a letter of a typed title.
    static func spaceBelongsToToday(_ characters: String, selection: MeetingsListItemID?) -> Bool {
        characters == " " && selection != nil
    }

    /// Why a changed folder name cannot be saved, by the rule the sidebar uses. An unchanged or an
    /// empty name stores nothing, so it needs no answer.
    static func renameWarning(_ edit: TranscriberInlineEdit<Int64>, in folders: [MeetingFolder]) -> String? {
        guard case .save(let name) = edit.commit(allowsEmpty: false),
              let folder = folders.first(where: { $0.id == edit.cell }) else { return nil }
        return SidebarFolderRename.warning(for: name, renaming: folder, in: folders)
    }

    /// Role-aware widths for the merged browser's columns. The places column and every ancestor
    /// keep their own width and the active level takes the rest. Where that would leave the active
    /// level under `minimum`, the ancestors take `tight`, and where that is not enough the oldest
    /// columns scroll out whole, so the row rests on a column edge and no column is partly in sight.
    /// Two columns are the places beside the active level. They share the row down to
    /// `pairedMinimum`, so the places stay in sight.
    static func columnWidths(available: CGFloat, count: Int, places: CGFloat, ancestor: CGFloat,
                             tight: CGFloat, minimum: CGFloat, pairedMinimum: CGFloat) -> [CGFloat] {
        guard count > 0 else { return [] }
        let room = max(available, 0)
        guard count > 1 else { return [room] }
        if count == 2 {
            let first = min(places, room)
            return [first, max(room - first, min(room, pairedMinimum))]
        }
        let levels = count - 1
        if room >= ancestor * CGFloat(levels) + minimum - 0.5 {
            return Array(repeating: ancestor, count: levels) + [room - ancestor * CGFloat(levels)]
        }
        // How many ancestors fit beside the active level. The others stand before the row's start.
        let fitting = tight > 0 ? Int(((room - minimum + 0.5) / tight).rounded(.down)) : 0
        let shown = min(max(fitting, 0), levels)
        return Array(repeating: tight, count: levels)
            + [max(room - tight * CGFloat(shown), min(room, minimum))]
    }

    /// The same widths at the current zoom, with the places column in unzoomed points. The tightest
    /// wide page passes a places column under the width of an ancestor. Its ancestors take that
    /// width too, and the open level gives up points down to 320, so its parent stays in sight.
    /// A crowded path narrows its ancestors to the tight places width first.
    static func columnWidths(available: CGFloat, count: Int, places: CGFloat) -> [CGFloat] {
        let ancestor = rem(min(places, TranscriberBrowserMetrics.ancestor))
        let full = rem(TranscriberPageGrid.mainListMinimum)
        let minimum = places < TranscriberBrowserMetrics.ancestor
            ? min(full, max(available - ancestor, rem(TranscriberBrowserMetrics.tightList))) : full
        return columnWidths(available: available, count: count, places: rem(places), ancestor: ancestor,
                            tight: min(ancestor, rem(TranscriberBrowserMetrics.tightPlaces)),
                            minimum: minimum, pairedMinimum: rem(TranscriberBrowserMetrics.pairedList))
    }

    /// What has to fit under the "Folders" heading before it draws: the gap to the grid and one
    /// whole tile row with its caption.
    static func folderHeaderRoom(tileHeight: CGFloat, captionRoom: CGFloat, gap: CGFloat) -> CGFloat {
        gap + tileHeight + captionRoom
    }

    /// Whether the folders of the icon view draw as list rows, because not one whole row of tiles
    /// fits in the list. `above` is what stands over the first tile, the heading included, and
    /// `headerRoom` what has to fit under the heading, both in points as drawn like `listHeight`.
    /// A list not measured yet keeps its tiles.
    static func iconFoldersDrawAsRows(listHeight: CGFloat, above: CGFloat, headerRoom: CGFloat) -> Bool {
        listHeight > 0 && above + headerRoom > listHeight + 0.5
    }

    // MARK: GRID KEYBOARD

    /// The icon grid across a row of `width` points as drawn. The tiles stand on the text lines of
    /// the page and a cell gives up the side room of its name before the row gives up a column, so
    /// a narrow page leaves no wide hole after its last tile. A small tile keeps that room, or its
    /// name would be cut to a few letters.
    static func gridFit(width: CGFloat, iconSize: FolderIconSize) -> FolderGridFit {
        let tile = rem(iconSize.width)
        let edge = rem(TranscriberPageGrid.listTextInset)
        let spacing = TranscriberTheme.spacing4
        let natural = 2 * rem(FolderIconSize.cellSideRoom) + spacing
        let least = iconSize == .small ? natural : TranscriberTheme.spacing12
        let area = max(width - 2 * edge, tile)
        let columns = max(1, Int((area + least) / (tile + least)))
        let gap = columns > 1 ? min(natural, (area - CGFloat(columns) * tile) / CGFloat(columns - 1)) : natural
        let side = max((gap - spacing) / 2, 0)
        return FolderGridFit(columns: columns, cellWidth: tile + 2 * side, inset: max(edge - side, 0))
    }

    /// The tile index one arrow move lands on in a grid of `columns`.
    static func movedIndex(_ index: Int?, count: Int, columns: Int, direction: TranscriberTileGridDirection) -> Int? {
        TranscriberTileGridLayout.moved(index, count: count, columns: columns, direction: direction)
    }

    /// The same move in icon view, where the meetings start a new row after the folders.
    static func movedIndex(_ index: Int?, count: Int, columns: Int, sectionStart: Int,
                           direction: TranscriberTileGridDirection) -> Int? {
        TranscriberTileGridLayout.moved(index, count: count, columns: columns, sectionStart: sectionStart, direction: direction)
    }

    /// The same move with `fullRows` items above the tiles that take a row each. They are walked one
    /// by one, and the tiles below count their columns from their own first tile.
    static func iconIndex(_ index: Int?, count: Int, columns: Int, fullRows: Int, sectionStart: Int,
                          direction: TranscriberTileGridDirection) -> Int? {
        guard fullRows > 0, let index, (0..<count).contains(index) else {
            return movedIndex(index, count: count, columns: columns, sectionStart: sectionStart, direction: direction)
        }
        if index < fullRows {
            switch direction {
            case .up: return max(index - 1, 0)
            case .down: return min(index + 1, count - 1)
            case .left, .right: return index
            }
        }
        let local = index - fullRows
        if direction == .up, local < max(columns, 1) && (local < sectionStart - fullRows || sectionStart <= fullRows) {
            return fullRows - 1
        }
        return movedIndex(local, count: count - fullRows, columns: columns, sectionStart: sectionStart - fullRows,
                          direction: direction).map { $0 + fullRows }
    }

    /// The items a view shows in order, which the selection, the arrow keys and type-to-select
    /// walk: the outline's visible rows in list view, with expanded subfolders, and the level's
    /// own folders, Unfiled and meetings in icon and column view.
    static func visibleItems(view: FolderBrowserViewMode, entries: FolderBrowserEntries,
                             rows: [ListRow]) -> [FolderBrowserItem] {
        view == .list ? rows.map(\.item) : entries.items
    }

    /// The neighbour to select once a move took the selected meeting out of the list: the item that
    /// slid into its place, or the new last one. Nil when the move left the selection alone.
    static func selectionAfterMove(_ moved: Int64?, stored: FolderBrowserItem?, from previous: [FolderBrowserItem],
                                   to current: [FolderBrowserItem]) -> FolderBrowserItem? {
        guard let moved, stored == .meeting(moved), !current.contains(.meeting(moved)), !current.isEmpty,
              let index = previous.firstIndex(of: .meeting(moved)) else { return nil }
        return current[min(index, current.count - 1)]
    }

    /// Type-to-select: the next item whose title starts with the typed prefix, searching on from
    /// the current one and wrapping round. Nil when nothing matches.
    static func typeSelectIndex(titles: [String], prefix: String, from current: Int?) -> Int? {
        TranscriberTileGridLayout.typeSelectIndex(titles: titles, prefix: prefix, from: current)
    }

    // MARK: LIST ROWS

    /// One visible row of the list view: a folder at its outline depth, Unfiled, or a meeting.
    struct ListRow: Identifiable, Equatable {
        let item: FolderBrowserItem
        let depth: Int
        let hasChildren: Bool
        let isExpanded: Bool
        let summary: FolderSummary?
        let meeting: FolderMeetingRow?

        var id: String {
            switch item {
            case .all: return "all"
            case .folder(let id): return "folder-\(id)"
            case .unfiled: return "unfiled"
            case .meeting(let id): return "meeting-\(id)"
            }
        }
    }

    /// The rows the list view draws: the level's folders at depth zero, each expanded folder's
    /// subfolders right under it at the next depth, Unfiled last, then the level's meetings.
    static func listRows(
        entries: FolderBrowserEntries,
        folders: [MeetingFolder],
        summaries: [FolderSummary],
        expanded: Set<Int64>,
        sort: FolderSort,
        allSummary: FolderSummary? = nil
    ) -> [ListRow] {
        var rows: [ListRow] = []
        func appendFolder(_ summary: FolderSummary, depth: Int) {
            guard let id = summary.id else { return }
            let children = folders.filter { $0.parentID == id }
                .compactMap { FolderSummaryLogic.summary(for: $0.id, in: summaries) }
            let isExpanded = expanded.contains(id)
            rows.append(ListRow(item: .folder(id), depth: depth, hasChildren: !children.isEmpty,
                                isExpanded: isExpanded, summary: summary, meeting: nil))
            guard isExpanded else { return }
            for child in sorted(children, by: sort) {
                appendFolder(child, depth: depth + 1)
            }
        }
        if entries.allCount != nil {
            rows.insert(ListRow(item: .all, depth: 0, hasChildren: false, isExpanded: false, summary: allSummary,
                                meeting: nil), at: 0)
        }
        if let unfiled = entries.unfiled {
            rows.append(ListRow(item: .unfiled, depth: 0, hasChildren: false, isExpanded: false,
                                summary: unfiled, meeting: nil))
        }
        for folder in entries.folders { appendFolder(folder, depth: 0) }
        for meeting in entries.meetings {
            rows.append(ListRow(item: .meeting(meeting.id), depth: 0, hasChildren: false, isExpanded: false,
                                summary: nil, meeting: meeting))
        }
        return rows
    }

    /// The folder ids of the visible rows, so a selected folder that is not one of the level's
    /// own folders (an expanded parent, for example) still resolves to its summary.
    static func summary(for item: FolderBrowserItem, in summaries: [FolderSummary]) -> FolderSummary? {
        switch item {
        case .folder(let id): return FolderSummaryLogic.summary(for: id, in: summaries)
        case .unfiled: return FolderSummaryLogic.summary(for: nil, in: summaries)
        case .all, .meeting: return nil
        }
    }

    /// The list view's columns: Name first, then Latest, then the four sortable facts. Latest
    /// and Recorded give way first in a narrow window.
    static let listColumns: [TranscriberTableColumn<FolderListColumn>] = [
        TranscriberTableColumn(key: .name, title: FolderListColumn.name.title, minWidth: 195, sortStyle: .text),
        TranscriberTableColumn(key: .latest, title: FolderListColumn.latest.title, minWidth: 110, dropOrder: 3, sortStyle: nil),
        TranscriberTableColumn(key: .lastMeeting, title: FolderListColumn.lastMeeting.title, minWidth: 96, dropOrder: 2, sortStyle: .date),
        TranscriberTableColumn(key: .meetings, title: FolderListColumn.meetings.title, minWidth: 66, sortStyle: .number, alignsTrailing: true),
        TranscriberTableColumn(key: .recorded, title: FolderListColumn.recorded.title, minWidth: 68, dropOrder: 1, sortStyle: .number,
                               alignsTrailing: true),
        TranscriberTableColumn(key: .people, title: FolderListColumn.people.title, minWidth: 52, sortStyle: .number, alignsTrailing: true),
    ]

    // MARK: LIST CELL WORDS

    /// The Name cell's word: the fixed All meetings label, the folder name or the meeting title.
    static func listDisplayName(_ row: ListRow) -> String {
        if row.item == .all { return "All meetings" }
        if let folder = row.summary { return folder.name }
        if let meeting = row.meeting { return meeting.title }
        return ""
    }

    /// The Latest cell: the newest meeting's title and date, or the header alone.
    static func listLatestText(_ row: ListRow, now: Date) -> String {
        guard let folder = row.summary else { return "" }
        return latestLabel(folder, now: now)
    }

    /// The Last meeting cell: the newest date short, or None for an empty folder.
    static func listDateText(_ row: ListRow, now: Date, calendar: Calendar = .current) -> String {
        if let folder = row.summary {
            return folder.newestDate.map { shortDate($0, now: now, calendar: calendar) } ?? "No meetings"
        }
        guard let meeting = row.meeting, let date = MeetingBrowserLogic.parseDate(meeting.startTime) else { return "" }
        return shortDate(date, now: now, calendar: calendar)
    }

    /// The Recorded cell: the rolled-up duration or the single meeting's short length.
    static func listDurationText(_ row: ListRow) -> String {
        if let folder = row.summary { return recordedLabel(folder.totalDuration) ?? "" }
        return MeetingsListFormatting.recordingLength(row.meeting?.durationSeconds ?? 0) ?? ""
    }

    static func listMeetingsText(_ row: ListRow) -> String {
        row.summary.map { "\($0.count)" } ?? ""
    }

    static func listPeopleText(_ row: ListRow) -> String {
        row.summary.map { $0.people.isEmpty ? "" : "\($0.people.count)" } ?? ""
    }

    /// The preferred width of each list column in points at the current zoom, measured from the
    /// header and every visible row in the current list, not only the rows a lazy stack has
    /// drawn. A folder's disclosure and glyph, and a folded-out subfolder's indent, are part of
    /// the Name cell's need.
    static func measuredListWidths(rows: [ListRow], now: Date) -> [FolderListColumn: CGFloat] {
        let sortable: (FolderListColumn) -> Bool = { column in
            listColumns.first { $0.key == column }?.isSortable ?? false
        }
        let maxDepth = rows.map(\.depth).max() ?? 0
        return [
            .name: TranscriberTableMeasurement.preferredWidth(
                header: FolderListColumn.name.title, values: rows.map(listDisplayName),
                cellSize: TranscriberListMetrics.titleSize, cellWeight: .medium,
                sortable: sortable(.name), extra: 40, maxDepth: maxDepth, depthStep: 16),
            .latest: TranscriberTableMeasurement.preferredWidth(
                header: FolderListColumn.latest.title, values: rows.map { listLatestText($0, now: now) },
                cellSize: 12, sortable: sortable(.latest)),
            .lastMeeting: TranscriberTableMeasurement.preferredWidth(
                header: FolderListColumn.lastMeeting.title, values: rows.map { listDateText($0, now: now) },
                cellSize: 12, sortable: sortable(.lastMeeting)),
            .meetings: TranscriberTableMeasurement.preferredWidth(
                header: FolderListColumn.meetings.title, values: rows.map(listMeetingsText),
                cellSize: 12, sortable: sortable(.meetings)),
            .recorded: TranscriberTableMeasurement.preferredWidth(
                header: FolderListColumn.recorded.title, values: rows.map(listDurationText),
                cellSize: 12, sortable: sortable(.recorded)),
            .people: TranscriberTableMeasurement.preferredWidth(
                header: FolderListColumn.people.title, values: rows.map(listPeopleText),
                cellSize: 12, sortable: sortable(.people)),
        ]
    }

    /// The place on screen and what it was made from. The width of the page changes none of it, so a
    /// window resize filters, sorts and groups the library once instead of at every step. The date
    /// filters and the day heads move on with the clock, which a minute is close enough for.
    @MainActor
    final class PlaceMemory {
        struct Key: Equatable {
            let meetings: [FolderMeetingRow]
            /// Read for the person filter only.
            let people: [Int64: [MeetingParticipantDraft]]
            let personID: String?
            let filter: MeetingBrowserFilter
            let folders: [MeetingFolder]
            let participants: [Int64: [String]]
            let location: MeetingsFolderLocation
            let query: String
            let sort: FolderSort
            let clock: Clock
        }

        /// The minute, and the settings of the person that name and order the days.
        struct Clock: Equatable {
            let minute: Int
            let calendar: Calendar
            let locale: Locale

            init(now: Date, calendar: Calendar = .current, locale: Locale = .current) {
                minute = Int((now.timeIntervalSinceReferenceDate / 60).rounded(.down))
                self.calendar = calendar
                self.locale = locale
            }
        }

        struct Place {
            let rows: [FolderMeetingRow]
            let summaries: [FolderSummary]
            let allSummary: FolderSummary
            let columns: [FolderBrowserColumn]
            let meetingsByID: [Int64: FolderMeetingRow]
        }

        private struct SectionKey: Equatable {
            let rows: [FolderMeetingRow]
            let weekly: Bool
            let sort: FolderSort
            let clock: Clock
        }

        private var key: Key?
        private var value: Place?
        /// One entry for each list on screen: the columns view shows several places side by side.
        private var sectionValues: [(key: SectionKey, sections: [Section])] = []
        /// How often each part was worked out, for the test of a resize.
        private(set) var placesMade = 0
        private(set) var sectionsMade = 0

        func place(_ key: Key, make: () -> Place) -> Place {
            if let value, key == self.key { return value }
            let made = make()
            self.key = key
            value = made
            placesMade += 1
            return made
        }

        func sections(_ rows: [FolderMeetingRow], weekly: Bool, now: Date, sort: FolderSort) -> [Section] {
            let key = SectionKey(rows: rows, weekly: weekly, sort: sort, clock: Clock(now: now))
            if let kept = sectionValues.first(where: { $0.key == key }) { return kept.sections }
            let made = FolderBrowserLogic.sections(rows, weekly: weekly, now: now, sort: sort)
            // A deep path shows a list for each level. More than this many are places left behind.
            if sectionValues.count >= 8 { sectionValues.removeFirst() }
            sectionValues.append((key, made))
            sectionsMade += 1
            return made
        }
    }

    /// The measured widths of one list view, kept until its rows, the day, the zoom or the font
    /// change. Measuring sets every cell of every row in type, so a list without folders, which
    /// draws no columns, measures nothing, and an arrow key measures nothing again.
    @MainActor
    final class ListWidthMemory {
        private struct RowKey: Equatable {
            let item: FolderBrowserItem
            let depth: Int
            let name: String
            let latest: FolderLatestMeeting?
            let count: Int
            let duration: TimeInterval
            let people: Int
            let meeting: FolderMeetingRow?

            init(_ row: ListRow) {
                item = row.item
                depth = row.depth
                name = row.summary?.name ?? ""
                latest = row.summary?.newestMeetings.first
                count = row.summary?.count ?? 0
                duration = row.summary?.totalDuration ?? 0
                people = row.summary?.people.count ?? 0
                meeting = row.meeting
            }
        }

        private struct Key: Equatable {
            let rows: [RowKey]
            let day: Date
            let factor: CGFloat
            let font: String
        }

        private var key: Key?
        private var widths: [FolderListColumn: CGFloat] = [:]
        /// How often the rows were measured.
        private(set) var measurements = 0

        func widths(rows: [ListRow], hasFolders: Bool, now: Date,
                    factor: CGFloat = TranscriberTheme.zoom.factor) -> [FolderListColumn: CGFloat] {
            guard hasFolders else { return [:] }
            let next = Key(rows: rows.map(RowKey.init), day: Calendar.current.startOfDay(for: now), factor: factor,
                           font: AppFonts.family)
            if next != key {
                key = next
                measurements += 1
                PerformanceCounters.count(.listWidthMeasurement)
                widths = FolderBrowserLogic.measuredListWidths(rows: rows, now: now)
            }
            return widths
        }
    }

    // MARK: PRESENTATION

    /// The tile's date label: "Today" or "15 Dec".
    static func tileDateLabel(_ date: Date, now: Date, calendar: Calendar = .current,
                              locale: Locale = .current, timeZone: TimeZone = .current) -> String {
        if calendar.isDate(date, inSameDayAs: now) { return "Today" }
        var style = Date.FormatStyle().day().month(.abbreviated)
        style.locale = locale
        style.timeZone = timeZone
        return date.formatted(style)
    }

    /// "22h 47m", or "55m" under an hour; nil when there is nothing recorded to add up.
    static func recordedLabel(_ seconds: TimeInterval) -> String? {
        let minutes = Int((seconds / 60).rounded())
        guard minutes > 0 else { return nil }
        if minutes < 60 { return "\(minutes)m" }
        let hours = minutes / 60
        let remainder = minutes % 60
        return remainder == 0 ? "\(hours)h" : "\(hours)h \(String(format: "%02d", remainder))m"
    }

    /// "38 meetings", or "1 meeting".
    static func countLabel(_ count: Int) -> String {
        "\(count) meeting\(count == 1 ? "" : "s")"
    }

    /// The line under a tile's name: "38 meetings", or "0 meetings" for an empty folder.
    static func tileInfoLabel(_ summary: FolderSummary) -> String {
        summary.isEmpty ? "0 meetings" : countLabel(summary.count)
    }

    /// What VoiceOver reads for a tile: its name, how many meetings it rolls up and when the
    /// newest was, or that it is empty.
    static func tileAccessibilityLabel(_ summary: FolderSummary, now: Date, calendar: Calendar = .current) -> String {
        guard !summary.isEmpty else { return "\(summary.name), Empty folder" }
        var parts = ["\(summary.name) folder", countLabel(summary.count)]
        if let newest = summary.newestDate {
            parts.append("last meeting \(shortDate(newest, now: now, calendar: calendar))")
        }
        return parts.joined(separator: ", ")
    }

    /// "Today" or "Yesterday", or "Tue 15 Dec" within the year, or "15 Dec 2025" before it.
    static func shortDate(_ date: Date, now: Date, calendar: Calendar = .current,
                          locale: Locale = .current, timeZone: TimeZone = .current) -> String {
        if let relative = MeetingBrowserLogic.relativeDay(for: date, now: now, calendar: calendar) { return relative }
        var style = calendar.isDate(date, equalTo: now, toGranularity: .year)
            ? Date.FormatStyle().weekday(.abbreviated).day().month(.abbreviated)
            : Date.FormatStyle().day().month(.abbreviated).year()
        style.locale = locale
        style.timeZone = timeZone
        return date.formatted(style)
    }

    /// The Latest column: the newest meeting's title and date, or "No meetings".
    static func latestLabel(_ summary: FolderSummary, now: Date, calendar: Calendar = .current) -> String {
        let parts = latestParts(summary, now: now, calendar: calendar)
        return parts.date.map { "\(parts.title), \($0)" } ?? parts.title
    }

    /// The same line in two parts, so a narrow row cuts the title and keeps the date.
    static func latestParts(_ summary: FolderSummary, now: Date, calendar: Calendar = .current) -> (title: String, date: String?) {
        guard let latest = summary.newestMeetings.first else { return ("No meetings", nil) }
        return (latest.title, shortDate(latest.date, now: now, calendar: calendar))
    }

    /// The shortest date a place row can end on: "Today", "Yesterday" or "7 Oct", with the year
    /// for an older one.
    static func compactDate(_ date: Date, now: Date, calendar: Calendar = .current,
                            locale: Locale = .current, timeZone: TimeZone = .current) -> String {
        if let relative = MeetingBrowserLogic.relativeDay(for: date, now: now, calendar: calendar) { return relative }
        var style = calendar.isDate(date, equalTo: now, toGranularity: .year)
            ? Date.FormatStyle().day().month(.abbreviated)
            : Date.FormatStyle().day().month(.abbreviated).year()
        style.locale = locale
        style.timeZone = timeZone
        return date.formatted(style)
    }

    /// A place's quiet figure: folders and meetings at the root, direct
    /// meetings and the rolled-up total inside a folder.
    static func locationMeta(location: MeetingsFolderLocation, summaries: [FolderSummary],
                             folders: [MeetingFolder], totalMeetings: Int) -> String {
        switch location {
        case .all: return countLabel(totalMeetings)
        case .library:
            return "\(folders.filter { $0.parentID == nil }.count) folders, \(countLabel(totalMeetings))"
        case .folder(let id):
            guard let summary = FolderSummaryLogic.summary(for: id, in: summaries) else { return "" }
            var parts: [String] = []
            if summary.subfolderCount > 0 { parts.append("\(summary.subfolderCount) folder\(summary.subfolderCount == 1 ? "" : "s")") }
            parts.append(summary.subfolderCount > 0
                         ? folderDirectLabel(summary, name: summary.name)
                         : countLabel(summary.directCount))
            if summary.count != summary.directCount { parts.append("\(summary.count) in all") }
            return parts.joined(separator: ", ")
        case .unfiled:
            guard let summary = FolderSummaryLogic.summary(for: nil, in: summaries) else { return "" }
            return countLabel(summary.count)
        }
    }

    /// The action bar's detail for a location: the rolled-up count and its recorded time.
    static func locationDetail(location: MeetingsFolderLocation, summaries: [FolderSummary],
                               folders: [MeetingFolder], totalMeetings: Int) -> String {
        switch location {
        case .all: return countLabel(totalMeetings)
        case .library:
            return "\(folders.filter { $0.parentID == nil }.count) folders, \(countLabel(totalMeetings))"
        case .folder(let id):
            guard let summary = FolderSummaryLogic.summary(for: id, in: summaries) else { return "" }
            if summary.isEmpty { return "Empty" }
            return [countLabel(summary.count), recordedLabel(summary.totalDuration)].compactMap { $0 }.joined(separator: ", ")
        case .unfiled:
            guard let summary = FolderSummaryLogic.summary(for: nil, in: summaries) else { return "" }
            if summary.isEmpty { return "Empty" }
            return [countLabel(summary.count), recordedLabel(summary.totalDuration)].compactMap { $0 }.joined(separator: ", ")
        }
    }

    /// The path bar's quiet line on the right: how many folders the level holds and whether one is
    /// selected, or how many meetings it holds.
    static func pathMeta(location: MeetingsFolderLocation, entries: FolderBrowserEntries, selection: FolderBrowserItem?) -> String {
        var parts: [String] = []
        let folderCount = entries.folders.count
        if folderCount > 0 { parts.append("\(folderCount) folder\(folderCount == 1 ? "" : "s")") }
        if !entries.meetings.isEmpty || entries.meetings.count > 0 { parts.append(countLabel(entries.meetings.count)) }
        if let selection {
            switch selection {
            case .all, .folder, .unfiled: parts.append("1 selected")
            case .meeting: parts.append("1 meeting selected")
            }
        }
        if parts.isEmpty { return "Empty" }
        return parts.joined(separator: ", ")
    }

    /// Whether a search query narrows the level's meetings, for an empty result line.
    static func searchEmpty(location: MeetingsFolderLocation, entries: FolderBrowserEntries, query: String) -> Bool {
        let normalized = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else { return false }
        return entries.meetings.isEmpty && entries.folders.isEmpty && entries.unfiled == nil
    }
}

/// How many tiles a row of the icon view holds, with the cell and the side inset in points as drawn.
struct FolderGridFit: Equatable {
    let columns: Int
    let cellWidth: CGFloat
    let inset: CGFloat
}

/// What a fixture render pins in the folder browser: where it starts, how it draws and what it
/// selects. The app never sets it.
struct MeetingsFolderBrowserRenderState: Equatable {
    var location: MeetingsFolderLocation?
    var personCard = false
    var view: FolderBrowserViewMode?
    var sort: FolderSort?
    var iconSize: FolderIconSize?
    var selection: FolderBrowserItem?
    var expanded: Set<Int64>?
    var query: String?
    /// A folder shown in its name field.
    var renaming: Int64?
}

private struct MeetingsFolderBrowserRenderKey: EnvironmentKey {
    static let defaultValue: MeetingsFolderBrowserRenderState? = nil
}

extension EnvironmentValues {
    var meetingsFolderBrowserRender: MeetingsFolderBrowserRenderState? {
        get { self[MeetingsFolderBrowserRenderKey.self] }
        set { self[MeetingsFolderBrowserRenderKey.self] = newValue }
    }
}

// MARK: - 10. MEETING SECTIONS
extension FolderBrowserLogic {
    /// The trails a path bar tries, longest first: the whole path, then the root and the last two
    /// parts around an ellipsis, then the root and the last part, then the last part alone. The
    /// bar draws the first that fits its row, so the end of the path, the place and the selection,
    /// is the last thing to go, as Untitled UI's breadcrumbs fold their middle.
    static func trails(_ crumbs: [FolderBrowserCrumb]) -> [[FolderBrowserTrailPart]] {
        let count = crumbs.count
        var result = [crumbs.map(FolderBrowserTrailPart.crumb)]
        for kept in [2, 1] where count - 1 - kept >= 1 {
            result.append([.crumb(crumbs[0]), .collapsed(Array(crumbs[1..<(count - kept)]))]
                          + crumbs[(count - kept)...].map(FolderBrowserTrailPart.crumb))
        }
        if count >= 2 {
            result.append([.collapsed(Array(crumbs[..<(count - 1)])), .crumb(crumbs[count - 1])])
        }
        return result
    }

    /// Columns wherever the page is wide enough for its panes, so the folder column is always in
    /// sight there, and one List on the narrow page. The width is the whole page with the preview.
    static func defaultView(width: CGFloat, zoom: CGFloat) -> FolderBrowserViewMode {
        MeetingsPaneWidths.resolve(pane: width / max(zoom, 0.01)).isNarrow ? .list : .columns
    }

    /// The view a place draws: the picked one, else what the width of the page decides.
    static func resolvedView(picked: FolderBrowserViewMode?, width: CGFloat, zoom: CGFloat) -> FolderBrowserViewMode {
        picked ?? defaultView(width: width, zoom: zoom)
    }

    /// The Return action of the selected browser row, which always names what it opens.
    static func primaryActionTitle(selection: FolderBrowserItem?) -> String? {
        switch selection {
        case .none: return nil
        case .meeting: return "Open meeting"
        case .all: return "Open All meetings"
        case .folder, .unfiled: return "Open folder"
        }
    }

    /// The direct meeting count of a folder header, labelled apart from the rolled-up child total.
    static func folderDirectLabel(_ summary: FolderSummary, name: String) -> String {
        "\(summary.directCount) directly in \(name)"
    }

    /// The icon-size control's name: inside a folder view that only resizes folder tiles it names
    /// that scope, elsewhere it stays the general Icon size.
    static func iconSizeControlTitle(view: FolderBrowserViewMode, location: MeetingsFolderLocation) -> String {
        location.folderID != nil && view == .icons ? "Folder icon size" : "Icon size"
    }

    /// The width the rows take in a pane of `width` points as drawn: the pane's own, up to the widest
    /// list of the app. On a wider pane a row would hold its title at one end and its time and
    /// length a screen away at the other.
    static func rowsColumn(pane width: CGFloat, factor: CGFloat = TranscriberTheme.zoom.factor) -> CGFloat {
        min(width, TranscriberPageGrid.wideColumn * factor)
    }

    /// The list columns at a width: the non-sortable Latest column collapses first when the table
    /// is too tight for every column, while the full values stay in the preview.
    static func visibleListColumns(width: CGFloat, scale: CGFloat = 1) -> [TranscriberTableColumn<FolderListColumn>] {
        let tight = width < TranscriberBrowserMetrics.listTightWidth * max(scale, 0.01)
        return tight ? listColumns.filter { $0.key != .latest } : listColumns
    }

    /// The meetings a person took part in, matched by person id rather than display name, so two
    /// people who share a name stay apart. A nil id leaves the list as it is.
    static func filtered(_ meetings: [FolderMeetingRow], people: [Int64: [MeetingParticipantDraft]],
                         personID: String?) -> [FolderMeetingRow] {
        guard let personID else { return meetings }
        return meetings.filter { meeting in
            people[meeting.id]?.contains { $0.personID == personID } == true
        }
    }

    /// One date group of meeting rows under its header title.
    struct Section: Identifiable {
        let id: Date
        let title: String
        var rows: [FolderMeetingRow]
    }

    /// Keep a section contiguous for both rendering and keyboard traversal.
    /// A non-date sort applies within the chronological sections.
    static func sections(_ rows: [FolderMeetingRow], weekly: Bool, now: Date,
                         sort: FolderSort, calendar: Calendar = .current) -> [Section] {
        let week = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        let previous = calendar.date(byAdding: .weekOfYear, value: -1, to: week) ?? week
        var groups: [Date: Section] = [:]
        for row in rows {
            let date = MeetingBrowserLogic.parseDate(row.startTime) ?? .distantPast
            let key: Date
            let title: String
            if !weekly {
                key = calendar.startOfDay(for: date)
                title = MeetingBrowserLogic.relativeDay(for: date, now: now, calendar: calendar)
                    ?? date.formatted(.dateTime.weekday(.wide).day().month(.wide))
            } else if date >= week {
                key = week
                title = "This week"
            } else if date >= previous {
                key = previous
                title = "Last week"
            } else {
                key = calendar.dateInterval(of: .month, for: date)?.start ?? date
                let month = date.formatted(.dateTime.month(.wide))
                if calendar.isDate(date, equalTo: now, toGranularity: .month) {
                    title = "Earlier in \(month)"
                } else {
                    title = calendar.isDate(date, equalTo: now, toGranularity: .year)
                        ? month : date.formatted(.dateTime.month(.wide).year())
                }
            }
            groups[key, default: Section(id: key, title: title, rows: [])].rows.append(row)
        }
        let oldest = sort.key == .lastMeeting && sort.ascending
        return groups.values.sorted { oldest ? $0.id < $1.id : $0.id > $1.id }
    }
}

// MARK: - 10b. PANE WIDTHS
/// The panes of the Meetings page in unzoomed points, all from the width of the page. The meeting
/// list gets its room first: a small page takes the narrow preview and the narrow folder column,
/// and only a page with room to spare lets the preview grow. The folder column is there at every
/// width the panes stand side by side. Under 904 points it and the preview take their smallest
/// form, so the list is never the smallest pane.
struct MeetingsPaneWidths: Equatable {
    /// Zero where a narrow page has no room for it.
    let preview: CGFloat
    /// On the narrow page the folder column stands beside the list only after a pick of Columns.
    let places: CGFloat
    /// What the list keeps beside the preview and, on the wide page, the folder column.
    let list: CGFloat
    let isNarrow: Bool

    /// From here the full preview and folder column leave the list its 400 points.
    static let wideStart: CGFloat = TranscriberPageGrid.preview + TranscriberBrowserMetrics.places
        + TranscriberPageGrid.mainListMinimum
    /// From here the compact preview and folder column leave the list its 400 points.
    static let compactStart: CGFloat = TranscriberPageGrid.previewCompact + TranscriberBrowserMetrics.ancestor
        + TranscriberPageGrid.mainListMinimum

    static func resolve(pane: CGFloat) -> MeetingsPaneWidths {
        if MeetingsCompactRailLogic.isCompactWidth(detailWidth: pane, factor: 1) {
            let preview = MeetingsCompactRailLogic.showsPreview(detailWidth: pane, factor: 1)
                ? MeetingsCompactRailLogic.previewWidth : 0
            return MeetingsPaneWidths(preview: preview, places: TranscriberBrowserMetrics.ancestor,
                                      list: max(pane - preview, 0), isNarrow: true)
        }
        if pane < compactStart {
            let places = TranscriberBrowserMetrics.tightPlaces
            let preview = min(MeetingsCompactRailLogic.previewWidth, pane - places - TranscriberBrowserMetrics.tightList)
            return MeetingsPaneWidths(preview: preview, places: places, list: pane - preview - places, isNarrow: false)
        }
        let isWide = pane >= wideStart
        let growth = max(pane - TranscriberPageGrid.previewGrowthStart, 0) * TranscriberPageGrid.previewGrowth
        let preview = isWide
            ? min(TranscriberPageGrid.preview + growth.rounded(), TranscriberPageGrid.previewMaximum)
            : TranscriberPageGrid.previewCompact
        let places = isWide ? TranscriberBrowserMetrics.places : TranscriberBrowserMetrics.ancestor
        return MeetingsPaneWidths(preview: preview, places: places, list: pane - preview - places, isNarrow: false)
    }
}

extension MeetingsPaneWidths {
    /// The least the preview keeps while it makes room for the open folder.
    static let previewFloor: CGFloat = 200
    /// From here a list inside a place keeps the folder column beside it.
    static let listPlacesStart: CGFloat = TranscriberPageGrid.narrowBreakpoint

    /// The panes of Columns picked on a narrow page. The parent column takes its least width first,
    /// and the preview gives up points while the list would still be under its least width. Only
    /// the wide page, which keeps the folder column, lets a list go narrower.
    func forColumns(pane: CGFloat) -> MeetingsPaneWidths {
        guard isNarrow else { return self }
        let parent = TranscriberBrowserMetrics.tightPlaces
        let shown = preview > 0
            ? max(min(preview, pane - parent - TranscriberPageGrid.mainListMinimum), Self.previewFloor) : 0
        return MeetingsPaneWidths(preview: shown, places: parent, list: max(pane - shown, 0), isNarrow: true)
    }

    /// The panes of Columns on a path of three levels or more. The preview gives up points first,
    /// down to its floor, while the levels at their own width would leave the open one under its
    /// least. The columns give the rest themselves.
    func forPath(pane: CGFloat, columns: Int) -> MeetingsPaneWidths {
        guard columns > 2, preview > 0 else { return self }
        let levels = min(places, TranscriberBrowserMetrics.ancestor) * CGFloat(columns - 1)
        let shown = max(min(preview, pane - levels - TranscriberPageGrid.mainListMinimum),
                        min(preview, Self.previewFloor))
        return MeetingsPaneWidths(preview: shown, places: places,
                                  list: pane - shown - (isNarrow ? 0 : places), isNarrow: isNarrow)
    }

    /// The panes of Columns with the fluid folder column and preview. A preview the page shows
    /// stays on it: where the three cannot all keep their limits, the widths stay as they are.
    func fitted(pane: CGFloat) -> MeetingsPaneWidths {
        let fit = TranscriberBrowserPanes.fitting(page: pane, places: places, preview: preview)
        guard preview == 0 || fit.preview > 0 else { return self }
        return MeetingsPaneWidths(preview: fit.preview, places: fit.places,
                                  list: pane - fit.preview - (isNarrow ? 0 : fit.places), isNarrow: isNarrow)
    }
}

// MARK: - 10c. SEARCH ROW
/// How the search row of the Meetings page fits its width, in unzoomed points. Words leave whole
/// before the search field gives way, and no chip ever cuts one: Privacy first, then the name of the
/// sort, then the person and the place take their short forms. Under 480 points the row becomes two,
/// the field over its controls. The width of the page picks the first form, and where its chips do
/// not fit beside the field, the row steps down to the next one.
enum MeetingsSearchRowForm: Equatable {
    case words, shortPrivacy, short, twoRows

    /// The widest a place name stays in the scope chip of the activity feed.
    static let maximumScope: CGFloat = 140
    /// The longest place name, in characters, the scope chip still shows in its short form.
    static let shortScopeLimit = 12
    /// The least the search field keeps. The total of a search stands inside it.
    static let minimumField: CGFloat = 160
    /// The extra width, in unzoomed points, of the filtered date chip over the bare funnel it
    /// replaces, counted so a chosen range steps the row down at the same crowded width as before.
    static let filteredDateChipExtraWidth: CGFloat = 28

    static func resolve(width: CGFloat, hasFilteredDate: Bool = false) -> MeetingsSearchRowForm {
        if width < 480 { return .twoRows }
        // The second line holds every chip whole, so only the one-line forms count the wider chip.
        let counted = width - (hasFilteredDate ? filteredDateChipExtraWidth : 0)
        if counted >= 700 { return .words }
        return counted >= 560 ? .shortPrivacy : .short
    }

    /// The forms one row of chips tries in turn, this one first.
    var steps: [MeetingsSearchRowForm] {
        switch self {
        case .words: return [.words, .shortPrivacy, .short]
        case .shortPrivacy: return [.shortPrivacy, .short]
        case .short: return [.short]
        case .twoRows: return [.twoRows]
        }
    }

    /// One set of chips the row can draw: its form, whether the person and the place are short, and
    /// whether the chips stand closer together.
    struct Rung: Hashable {
        let form: MeetingsSearchRowForm
        let shortNames: Bool
        var tight = false
    }

    /// Every set of chips tried beside the field, widest first. The person and the place take their
    /// short forms, and the chips close up, before the sort loses its name, on a page wide enough to
    /// keep that name at all.
    var rungs: [Rung] {
        var tried = steps.map { Rung(form: $0, shortNames: false) }
        if steps.contains(.shortPrivacy), let sortless = tried.firstIndex(where: { $0.form == .short }) {
            tried.insert(contentsOf: [Rung(form: .shortPrivacy, shortNames: true),
                                      Rung(form: .shortPrivacy, shortNames: true, tight: true)], at: sortless)
        }
        tried.append(Rung(form: steps.last ?? self, shortNames: true))
        return tried
    }

    var showsPrivacyTitle: Bool { self == .words || self == .twoRows }
    var showsSortTitle: Bool { self != .short }

    /// A person's chip in its short form names them by their first name.
    static func shortName(_ name: String) -> String {
        name.split(separator: " ").first.map(String.init) ?? name
    }

    /// The scope chip in its short form. The whole library reads "All", a short place name stays
    /// and a longer one is nil, so the chip draws its glyph alone and the help names the place.
    static func shortScope(_ title: String, isWholeLibrary: Bool) -> String? {
        if isWholeLibrary { return "All" }
        return title.count <= shortScopeLimit ? title : nil
    }
}

/// A line of text at its own width up to `maximum`, in points as drawn, and cut beyond it. It keeps
/// that cap inside a chip that asks for the ideal size of its label.
struct MeetingsCappedLabel: Layout {
    let maximum: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let label = subviews.first else { return .zero }
        let ideal = label.sizeThatFits(.unspecified)
        return CGSize(width: min(ideal.width, maximum), height: ideal.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(width: bounds.width, height: bounds.height))
    }
}

// MARK: - 11. MEETINGS DETAIL PANE METRICS
/// Local lengths for the detail pane facts and their label rows. The theme applies the window
/// zoom when it reads a length.
enum MeetingsDetailPaneMetrics {
    static var paneHorizontalInset: CGFloat { rem(18) }
    static var factRowSpacing: CGFloat { rem(10) }
    /// A pane under this width uses the narrow label column.
    static var narrowPane: CGFloat { rem(250) }
    static var narrowFactLabel: CGFloat { rem(56) }
    static var wideFactLabel: CGFloat { rem(80) }
    /// The fact label column as drawn: a narrow pane gives the values the room a wide label
    /// would take, so a date or a folder name stands on fewer lines.
    static func factLabelWidth(paneWidth: CGFloat) -> CGFloat {
        paneWidth < narrowPane ? narrowFactLabel : wideFactLabel
    }
    static var factRowVerticalInset: CGFloat { rem(1.75) }
    /// The least room under the facts for the notes to stand on a scroll of their own. Below it
    /// the facts and the notes scroll together.
    static var singleScrollRoom: CGFloat { rem(120) }

    static func scrollsTogether(paneHeight: CGFloat, factsHeight: CGFloat) -> Bool {
        paneHeight > 0 && factsHeight > 0 && paneHeight - factsHeight < singleScrollRoom
    }
}

// MARK: - 12. COMPACT RAIL
/// The sizes of the narrow Meetings page: one list level beside a small preview, which goes before it
/// would squeeze a title. It draws the same rows and answers the same keys as the wide page, and a
/// picked Columns or Icons view stays picked.
enum MeetingsCompactRailLogic {
    static let previewWidth: CGFloat = 243
    static let minimumListWidth: CGFloat = 424
    static var previewThreshold: CGFloat { previewWidth + minimumListWidth }
    static let headerHeight: CGFloat = 40
    static let folderColumnWidth: CGFloat = 252
    /// The detail width below which the browser drops to the compact rail. It carries the same
    /// unzoomed width as the window breakpoint in `DashboardWindowLayout` but compares the
    /// detail column, so it stays a separate constant.
    static let compactDetailWidthThreshold: CGFloat = TranscriberPageGrid.narrowBreakpoint

    /// Compares the detail width against the zoom-scaled threshold, so a zoomed window keeps
    /// the compact rail at the same unzoomed width as a window at actual size.
    static func isCompactWidth(detailWidth: CGFloat, factor: CGFloat) -> Bool {
        detailWidth < TranscriberMetrics(factor: factor).rem(compactDetailWidthThreshold)
    }

    static func showsPreview(detailWidth: CGFloat, factor: CGFloat) -> Bool {
        detailWidth >= TranscriberMetrics(factor: factor).rem(previewThreshold)
    }

    /// "9 meetings · 4h 40m": the action bar states the library total once and leaves scope to the
    /// path header.
    static func footerDetail(count: Int, totalDuration: TimeInterval) -> String {
        let duration = FolderBrowserLogic.recordedLabel(totalDuration) ?? "0m"
        return "\(FolderBrowserLogic.countLabel(count)) · \(duration)"
    }

    /// The width below which the action bar drops the duration total to keep every command visible.
    static let footerFullDetailMinimumWidth: CGFloat = 620
    /// The width below which the action bar drops the count as well and shows only the scope title.
    static let footerCountMinimumWidth: CGFloat = 480

    /// The action bar detail that fits the available width: the count and duration total while there
    /// is room for every command, the count alone when the duration must give way, and nil when
    /// the bar falls back to its scope title.
    static func footerDetail(count: Int, totalDuration: TimeInterval, availableWidth: CGFloat) -> String? {
        footerDetail(count: count, totalDuration: totalDuration, availableWidth: availableWidth,
                     factor: TranscriberTheme.zoom.factor)
    }

    static func footerDetail(count: Int, totalDuration: TimeInterval, availableWidth: CGFloat,
                             factor: CGFloat) -> String? {
        let metrics = TranscriberMetrics(factor: factor)
        if availableWidth >= metrics.rem(footerFullDetailMinimumWidth) {
            return footerDetail(count: count, totalDuration: totalDuration)
        }
        if availableWidth >= metrics.rem(footerCountMinimumWidth) {
            return FolderBrowserLogic.countLabel(count)
        }
        return nil
    }
}

// MARK: - 12b. WHY A LIST IS EMPTY
/// Why the meeting list shows nothing, so the page names the reason and offers the way out of it.
/// A search comes first, since it is what the person typed last.
enum MeetingsEmptyCause: Equatable {
    enum Action: Equatable {
        case clearSearch, searchAll, clearFilters, create
    }

    case query(String, scope: String, isWholeLibrary: Bool, hasFilters: Bool)
    case filters
    /// The source is the only filter that hides the meetings, so the page names it.
    case source(RecordOriginFilter)
    case folder
    case unfiled
    case library

    /// `libraryIsEmpty` is a library without one meeting. It has none to move into a folder and
    /// nothing filed, so each of its places says the same as All meetings.
    static func resolve(query: String, location: MeetingsFolderLocation, scope: String, hasFilters: Bool,
                        onlySource: RecordOriginFilter? = nil, libraryIsEmpty: Bool = false) -> MeetingsEmptyCause {
        let words = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if !words.isEmpty {
            return .query(words, scope: scope, isWholeLibrary: location == .all || location == .library, hasFilters: hasFilters)
        }
        if hasFilters { return onlySource.map(MeetingsEmptyCause.source) ?? .filters }
        if libraryIsEmpty { return .library }
        switch location {
        case .folder: return .folder
        case .unfiled: return .unfiled
        case .all, .library: return .library
        }
    }

    var symbol: String {
        switch self {
        case .query: return "magnifyingglass"
        case .filters, .source: return "line.3.horizontal.decrease"
        case .folder: return "folder"
        case .unfiled: return "tray"
        case .library: return "person.wave.2"
        }
    }

    var title: String {
        switch self {
        case .query(let words, _, _, _):
            return "No matches for “\(words.count > 40 ? String(words.prefix(40)) + "…" : words)”"
        case .source(.thisMac): return "No meetings from this Mac"
        case .source(.fromIPhone): return "No meetings from iPhone"
        case .filters, .source(.all): return "No meetings match these filters"
        case .folder: return "Empty folder"
        case .unfiled: return "Everything is filed"
        case .library: return MeetingsEmptyLibraryLogic.title
        }
    }

    var detail: String? {
        switch self {
        case .query(_, let scope, _, _): return "Searched in \(scope)."
        case .filters, .source: return nil
        case .unfiled: return "Every meeting is in a folder."
        case .folder: return "Drag a meeting here or start one in this folder."
        case .library: return MeetingsEmptyLibraryLogic.detail
        }
    }

    /// The sentence of the empty block in the place named `scope`. Filters that hide every
    /// meeting say where they looked, as a search does.
    func detail(in scope: String) -> String? {
        switch self {
        case .filters, .source: return "Searched in \(scope)."
        default: return detail
        }
    }

    var actions: [Action] {
        switch self {
        case .query(_, _, let isWholeLibrary, let hasFilters):
            return [.clearSearch] + (isWholeLibrary ? [] : [.searchAll]) + (hasFilters ? [.clearFilters] : [])
        case .filters, .source: return [.clearFilters]
        case .folder, .library: return [.create]
        case .unfiled: return []
        }
    }
}

// MARK: - 12c. TODAY OVERVIEW MEMORY
/// Keeps the Today overview of the last pass under everything the overview reads. The overview
/// loops every meeting and every upcoming event, so a width step inside one minute, where the
/// inputs stand, reads the kept value instead of computing it again. The clock is cut to the
/// minute for the live app, the same granularity the Today timeline ticks on, and stays exact
/// under a fixed clock. A new minute, a meeting or event change, a new name or a recording
/// starting all miss the key and reach the band as before.
@MainActor
final class TodayOverviewMemory {
    struct Key: Equatable {
        let now: Date
        let minute: Int
        let meetings: [MeetingRecord]
        let upcoming: [UnifiedCalendarEvent]
        let knownAs: [String: Set<String>]
        let isStarting: Bool
        let calendar: Calendar

        static func == (left: Self, right: Self) -> Bool {
            guard left.minute == right.minute,
                  left.now == right.now,
                  left.isStarting == right.isStarting,
                  left.calendar == right.calendar,
                  left.knownAs == right.knownAs,
                  left.upcoming == right.upcoming else { return false }
            return TodayOverviewMemory.sameStorage(left.meetings, right.meetings) || left.meetings == right.meetings
        }
    }

    private var key: Key?
    private var value: TodayOverview?
    private var unfiledSource: [MeetingRecord] = []
    private var unfiledValue: [MeetingRecord] = []
    /// How often the overview was computed, for the test of a resize.
    private(set) var overviewsMade = 0

    /// The start of the minute `date` stands in. The reference date has whole minute bounds, so
    /// this needs no calendar and no time zone.
    nonisolated static func minuteStart(_ date: Date) -> Date {
        let interval = date.timeIntervalSinceReferenceDate
        return Date(timeIntervalSinceReferenceDate: (interval / 60).rounded(.down) * 60)
    }

    nonisolated static func minute(_ date: Date) -> Int {
        Int((date.timeIntervalSinceReferenceDate / 60).rounded(.down))
    }

    /// True when two arrays are the same array storage, so an immutable copy shares its elements.
    nonisolated static func sameStorage<Element>(_ left: [Element], _ right: [Element]) -> Bool {
        guard left.count == right.count, !left.isEmpty else { return left.isEmpty && right.isEmpty }
        let leftAddress = left.withUnsafeBufferPointer { $0.baseAddress }
        let rightAddress = right.withUnsafeBufferPointer { $0.baseAddress }
        return leftAddress == rightAddress
    }

    /// The meetings of the Unfiled place, kept while the library array is the same storage, so
    /// the filtered copy shares its storage between passes and the overview key compares it fast.
    func unfiled(_ meetings: [MeetingRecord]) -> [MeetingRecord] {
        if Self.sameStorage(meetings, unfiledSource) { return unfiledValue }
        let filtered = meetings.filter { $0.folderID == nil }
        unfiledSource = meetings
        unfiledValue = filtered
        return filtered
    }

    func overview(for key: Key, scope: String, make: () -> TodayOverview) -> TodayOverview {
        if let value, let keptKey = self.key, key == keptKey { return value }
        let made = make()
        self.key = key
        value = made
        overviewsMade += 1
        PerformanceCounters.count(.meetingsTodayOverviewsMade, scope: scope)
        return made
    }
}

// MARK: - 13. PRISTINE EMPTY LIBRARY
/// The pristine Meetings library: no meetings, no query and no filter, so the results and the
/// preview merge into one pane beside the folder column while the saved view preference stays
/// untouched for the first meeting.
enum MeetingsEmptyLibraryLogic {
    static let title = "No meetings yet"
    static let detail = "Record a meeting or use an audio file."
    static let clearFiltersTitle = "Clear filters"

    static func isPristine(totalMeetingCount: Int, hasPreset: Bool, query: String,
                           hasOriginFilter: Bool, hasPersonFilter: Bool, filterIsAll: Bool) -> Bool {
        totalMeetingCount == 0 && !hasPreset
            && query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !hasOriginFilter && !hasPersonFilter && filterIsAll
    }

    static func footerDetail(count: Int) -> String {
        "\(count) meeting\(count == 1 ? "" : "s")"
    }
}
