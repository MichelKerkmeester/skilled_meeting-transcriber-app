// ───────────────────────────────────────────────────────────────
// MODULE: Meetings Area Design Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

/// The meetings-area design contract: role-aware browser column widths, title-first rows, the
/// shared search highlight and match count style, recording ownership, Privacy wording, the
/// compact rail, the floating Ask shell and the global search route.
@MainActor
@Suite("Meetings area design")
struct MeetingsAreaDesignTests {
    // MARK: - Activity header

    @Test("the Activity header fits the pane a zoomed window leaves and keeps Privacy by name")
    func activityHeaderFitsNarrowPane() async {
        let library = SampleLibrary.preview { library in
            library.controller.appState.meetingsActivity = .all
        }
        defer { try? FileManager.default.removeItem(at: library.support) }
        let appState = library.controller.appState
        let page = ActivityFeedView(appState: appState, controller: library.controller,
                                    search: .constant(""), scopeChip: AnyView(Text("All activity")))
        // At actual size 620 points stand for the 930 point pane of a 1225 point window at 150 percent.
        let probe = RenderedViewProbe(page, width: 620, height: 600)
        await probe.settle()
        defer { probe.close() }
        // Set after the library's own figures have loaded, to the size a long used library shows.
        appState.dictationStats = DictationStats(totalWords: 184_302, totalSessions: 2_140, averageWordsPerSession: 86,
                                                 averageWPM: 142, currentStreakDays: 128, longestStreakDays: 140)
        appState.meetingStats = MeetingStats(totalWords: 912_400, totalMeetings: 1_284, averageWPM: 150)
        await probe.settle()
        #expect(probe.strings.contains { $0.contains("day streak") && $0.hasPrefix("128") })
        #expect(probe.strings.contains("Privacy"))
        let size = NSHostingController(rootView: page).sizeThatFits(in: CGSize(width: 620, height: 600))
        #expect(size.width <= 620, "the page is \(size.width) points wide")
    }

    // MARK: - Fixture

    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    static let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 17, hour: 12))!

    static func iso(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.string(from: date)
    }

    static func date(day: Int, month: Int = 12, hour: Int = 10) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour))!
    }

    static func folder(_ id: Int64, _ name: String, parentID: Int64? = nil) -> MeetingFolder {
        MeetingFolder(id: id, name: name, parentID: parentID, createdAt: "2026-12-01T09:00:00Z")
    }

    static let folders: [MeetingFolder] = [
        folder(4, "Client projects"),
        folder(5, "Workshops", parentID: 4),
        folder(6, "Archive"),
    ]

    static func row(_ id: Int64, _ title: String, start: Date, minutes: Double = 30, folderID: Int64?) -> FolderMeetingRow {
        FolderMeetingRow(id: id, title: title, startTime: iso(start), durationSeconds: minutes * 60, folderID: folderID)
    }

    static let rows: [FolderMeetingRow] = [
        row(1, "Quillet design review", start: date(day: 17, hour: 10), minutes: 32, folderID: 5),
        row(2, "Quillet handoff", start: date(day: 16, hour: 9), minutes: 32, folderID: 5),
        row(3, "Brennix setup", start: date(day: 15), minutes: 28, folderID: 4),
    ]

    static func summaries(_ rows: [FolderMeetingRow] = rows) -> [FolderSummary] {
        FolderSummaryLogic.summaries(meetings: rows, folders: folders,
                                     participants: [1: ["Avery Quinn", "Jordan Vale"]],
                                     now: now, calendar: calendar)
    }

    static func meeting(_ id: Int64, _ title: String, status: MeetingStatus = .completed,
                        notes: String = "", manual: String = "", folderID: Int64? = nil,
                        source: MeetingSource = .meeting) -> MeetingRecord {
        MeetingRecord(id: id, title: title, startTime: iso(date(day: 17, hour: 11)), durationSeconds: 1_800,
                      rawTranscript: "", formattedNotes: notes, wordCount: 12, folderID: folderID,
                      status: status, manualNotes: manual, source: source)
    }

    static var repoRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
    }

    static func source(_ relative: String) throws -> String {
        let stripped = relative.hasPrefix("app/") ? String(relative.dropFirst(4)) : relative
        var candidates = [repoRoot.appendingPathComponent(relative),
                          repoRoot.appendingPathComponent(stripped),
                          repoRoot.appendingPathComponent("app").appendingPathComponent(stripped)]
        var up = repoRoot
        for _ in 0..<5 {
            up = up.deletingLastPathComponent()
            candidates.append(up.appendingPathComponent(relative))
            candidates.append(up.appendingPathComponent("app").appendingPathComponent(stripped))
        }
        for candidate in candidates where FileManager.default.fileExists(atPath: candidate.path) {
            return try String(contentsOf: candidate, encoding: .utf8)
        }
        throw CocoaError(.fileNoSuchFile)
    }

    // MARK: - Browser columns

    private static func columnWidths(_ available: CGFloat, _ count: Int, places: CGFloat = 268) -> [CGFloat] {
        FolderBrowserLogic.columnWidths(available: available, count: count, places: places,
                                        ancestor: TranscriberBrowserMetrics.ancestor,
                                        tight: TranscriberBrowserMetrics.tightPlaces,
                                        minimum: TranscriberPageGrid.mainListMinimum,
                                        pairedMinimum: TranscriberBrowserMetrics.pairedList)
    }

    @Test func columnWidthsGiveTheActiveLevelTheRemainder() {
        #expect(Self.columnWidths(900, 2) == [268, 632])
        #expect(Self.columnWidths(900, 3) == [220, 220, 460])
        #expect(Self.columnWidths(900, 1) == [900])
        #expect(Self.columnWidths(900, 0).isEmpty)
        #expect(TranscriberBrowserMetrics.places == 268)
        #expect(TranscriberBrowserMetrics.ancestor == 220)
        #expect(TranscriberBrowserMetrics.rail == 68)
    }

    /// 639 and 684 points are what a full preview leaves at windows of 1120 and 1225.
    @Test func aDeepFolderKeepsAReadableListAndScrolls() {
        #expect(Self.columnWidths(639, 2, places: 220) == [220, 419])
        #expect(Self.columnWidths(684, 2) == [268, 416])
        // A crowded path narrows its ancestors, and the oldest ones stand whole before the row.
        #expect(Self.columnWidths(639, 3) == [200, 200, 439])
        #expect(Self.columnWidths(684, 3) == [200, 200, 484])
        #expect(Self.columnWidths(639, 4) == [200, 200, 200, 439])
        #expect(Self.columnWidths(684, 5) == [200, 200, 200, 200, 484])
        // The places never leave the row while the list beside them can still be read.
        #expect(Self.columnWidths(476, 2, places: 220) == [220, 256])
        // A row narrower than the minimum gives the level the whole row.
        #expect(Self.columnWidths(360, 3) == [200, 200, 360])
    }

    /// The page at a window of 1225. The preview narrows to its floor first, then the ancestors, and
    /// what scrolls out is a whole number of columns, so none is partly in sight.
    @Test(arguments: [3, 4, 5]) func aDeepPathGivesUpRoomInOneOrder(count: Int) {
        let pane: CGFloat = 1_029
        let start = MeetingsPaneWidths.resolve(pane: pane).forColumns(pane: pane).fitted(pane: pane)
        let panes = start.forPath(pane: pane, columns: count)
        #expect(panes.preview == MeetingsPaneWidths.previewFloor && panes.places == start.places)
        let room = pane - panes.preview
        let widths = FolderBrowserLogic.columnWidths(available: room, count: count, places: panes.places)
        #expect(widths.count == count && widths.dropLast().allSatisfy { $0 == 200 }, "\(widths)")
        // The last three levels are in sight: the row's start is the edge of the column before them.
        #expect(widths.suffix(3).reduce(0, +) == room, "\(widths) in \(room)")
        // A short path keeps the preview it had.
        #expect(start.forPath(pane: pane, columns: 2) == start)
    }

    /// The tightest wide page scrolled a deep folder until its parent was a strip of 100 points.
    @Test(arguments: [763, 843, 903]) func aDeepFolderKeepsItsParentInSightOnTheTightPage(pane: Int) {
        let panes = MeetingsPaneWidths.resolve(pane: CGFloat(pane))
        let room = CGFloat(pane) - panes.preview
        let widths = FolderBrowserLogic.columnWidths(available: room, count: 4, places: panes.places)
        #expect(widths.count == 4 && widths.dropLast().allSatisfy { $0 == 200 })
        #expect(widths[3] >= 320 && widths[2] + widths[3] <= room, "\(widths) in \(room)")
        // Beside the places alone the list has what the pane widths promise.
        #expect(FolderBrowserLogic.columnWidths(available: room, count: 2, places: panes.places) == [200, panes.list])
    }

    /// An unpicked view keeps the folder column at every width of the wide page and gives the list
    /// 320 points from 760 and 400 from 904. Under 904 the list was the smallest of the three panes.
    @Test(arguments: [1.0, 1.5]) func theListGetsItsRoomFirst(zoom: Double) {
        for points in stride(from: 760, through: 2400, by: 1) {
            let pane = CGFloat(points)
            let widths = MeetingsPaneWidths.resolve(pane: pane)
            #expect(FolderBrowserLogic.resolvedView(picked: nil, width: pane * zoom, zoom: zoom) == .columns, "\(points)")
            #expect(widths.list >= (pane >= 904 ? 400 : 320), "\(points)")
            #expect(widths.list > widths.preview && widths.list > widths.places, "\(points)")
            #expect(widths.preview + widths.places + widths.list == pane, "\(points)")
        }
        for points in stride(from: 320, to: 760, by: 1) {
            let pane = CGFloat(points)
            #expect(MeetingsPaneWidths.resolve(pane: pane).isNarrow)
            #expect(FolderBrowserLogic.resolvedView(picked: nil, width: pane * zoom, zoom: zoom) == .list)
            #expect(FolderBrowserLogic.resolvedView(picked: .columns, width: pane * zoom, zoom: zoom) == .columns)
        }
    }

    @Test func thePreviewGrowsOnAWideWindow() {
        let preview: (CGFloat) -> CGFloat = { MeetingsPaneWidths.resolve(pane: $0).preview }
        #expect(MeetingsPaneWidths.wideStart == 1012)
        #expect(MeetingsPaneWidths.compactStart == 904)
        #expect(preview(760) == 240)
        #expect(preview(763) == 243 && preview(903) == 243)
        #expect(preview(904) == 284)
        #expect(preview(1011) == 284)
        #expect(preview(1012) == 344)
        #expect(preview(1243) == 344)
        #expect(preview(1531) == 425)
        #expect(preview(1723) == 478)
        #expect(preview(2400) == 520)
    }

    /// The sweep asks 400 points for every list with a pane beside it. From 760 to 903 the folder
    /// column stays instead, so there the layout names no other panes and `theListGetsItsRoomFirst`
    /// holds the 320 points. A narrow page has the preview alone beside its list.
    @Test func meetingsPageHasNoJumpAwayFromItsBreakpoints() {
        let findings = PageGridSweep.findings(page: "Meetings", breakpoints: [667, 760, MeetingsPaneWidths.compactStart,
                                                                         MeetingsPaneWidths.wideStart]) { window, factor in
            let widths = MeetingsPaneWidths.resolve(pane: window / factor)
            let panes = widths.isNarrow ? [widths.preview] : [widths.preview, widths.places]
            let keepsFolderColumn = (760..<904).contains(window / factor)
            return PageGridSweep.Layout(gutter: nil, list: widths.list * factor,
                                        others: keepsFolderColumn ? [] : panes.filter { $0 > 0 }.map { $0 * factor })
        }
        #expect(findings.isEmpty, "\(findings)")
    }

    @Test func nestedColumnsKeepDatesAndPath() {
        let summaries = Self.summaries()
        let nested = FolderBrowserLogic.columns(location: .folder(5), folders: Self.folders,
                                                summaries: summaries, meetings: Self.rows, sort: .default)
        #expect(nested.map(\.title) == ["Meetings", "Client projects", "Workshops"])
        #expect(nested.last?.entries.meetings.map(\.title) == ["Quillet design review", "Quillet handoff"])
        let crumbs = FolderBrowserLogic.crumbs(location: .folder(5), selection: nil, folders: Self.folders,
                                               summaries: summaries, meetings: Self.rows)
        #expect(crumbs.map(\.title) == ["Meetings", "Client projects", "Workshops"])
        let parent = FolderBrowserLogic.columns(location: .folder(4), folders: Self.folders,
                                                summaries: summaries, meetings: Self.rows, sort: .default)
        #expect(parent.last?.entries.folders.map(\.name) == ["Workshops"])
        #expect(parent.last?.entries.meetings.map(\.title) == ["Brennix setup"])
    }

    @Test func rootFocusDiffersFromOpenedPlace() {
        #expect(FolderBrowserLogic.primaryActionTitle(selection: .all) == "Open All meetings")
        #expect(FolderBrowserLogic.primaryActionTitle(selection: .folder(1)) == "Open folder")
        #expect(FolderBrowserLogic.primaryActionTitle(selection: .unfiled) == "Open folder")
        #expect(FolderBrowserLogic.primaryActionTitle(selection: .meeting(1)) == "Open meeting")
        #expect(FolderBrowserLogic.primaryActionTitle(selection: .none) == nil)
    }

    @Test func rowTitleSurvivesBeforeAvatarsCollapse() {
        let meeting = Self.meeting(7, "Quillet design review", folderID: 5)
        let stacked = MeetingsListLogic.accessories(for: meeting, folderName: "Workshops", matchCount: 2,
                                                    showsFolder: false, showsMatchCount: false)
        #expect(!stacked.contains(.folder("Workshops")))
        #expect(!stacked.contains(.column("2 matches", .matchCount)))
        #expect(MeetingsListLogic.rowSubtitle(folder: "Workshops", matchCount: 2) == "Workshops · 2 matches")
        #expect(MeetingsListLogic.rowSubtitle(folder: nil, matchCount: nil) == "Unfiled")
        #expect(TranscriberBrowserMetrics.meeting == 44)
        #expect(TranscriberBrowserMetrics.avatarLimit == 3)
        #expect(TranscriberAvatarStack.overflow(6) == 3)
    }

    @Test func avatarStackCollapsesToCountUnderWidthPressure() {
        func links(_ names: [String]) -> [TranscriberPersonLink] {
            names.map { name in
                TranscriberPersonLink(person: MeetingParticipantDraft(participantIdentifier: name, displayName: name),
                                 card: { TranscriberPersonCard(name: name, count: 1, last: nil, folders: []) },
                                 open: {}, filter: {}, rename: {})
            }
        }
        let three = links(["Avery Quinn", "Jordan Vale", "Sam Ortega"])
        let four = links(["Avery Quinn", "Jordan Vale", "Sam Ortega", "Riley Park"])
        let face = rem(TranscriberBrowserMetrics.avatar)
        let overlap = rem(TranscriberBrowserMetrics.overlap)
        let expandedThree = 3 * face - 2 * overlap
        let expandedFour = 4 * face - 3 * overlap
        let collapsed = face

        func width(_ links: [TranscriberPersonLink], proposed: CGFloat) -> CGFloat {
            NSHostingController(rootView: TranscriberAvatarStack(links: links, meetingID: 1))
                .sizeThatFits(in: CGSize(width: proposed, height: rem(TranscriberBrowserMetrics.avatar))).width
        }

        let wideThree = width(three, proposed: expandedThree + face)
        let narrowThree = width(three, proposed: collapsed)
        #expect(abs(wideThree - expandedThree) < 0.5)
        #expect(abs(narrowThree - collapsed) < 0.5)
        #expect(narrowThree < wideThree)

        let wideFour = width(four, proposed: expandedFour + face)
        let narrowFour = width(four, proposed: collapsed)
        #expect(abs(wideFour - expandedFour) < 0.5)
        #expect(abs(narrowFour - collapsed) < 0.5)
        #expect(narrowFour < wideFour)
    }

    @Test func titleFirstRowGivesTheTitleHigherLayoutPriority() throws {
        let source = try Self.source("app/native/sources/native-app/design-system/molecules/list-row.swift")
        let title = try #require(source.range(of: "stackedTitle(String(title), lines: lines)"))
        let titleTail = String(source[title.upperBound...].prefix(240))
        #expect(titleTail.contains(".layoutPriority(2)"))
        #expect(source.contains(".fixedSize(horizontal: !isTitleFirst, vertical: false)"))
        #expect(!source.contains(".layoutPriority(subtitleLine == nil ? 1 : 2)"))
    }

    @Test func pathMenuNamesTheRoot() {
        let crumbs = FolderBrowserLogic.crumbs(location: .folder(5), selection: nil, folders: Self.folders,
                                               summaries: Self.summaries(), meetings: Self.rows)
        let root = try! #require(crumbs.first)
        let choices = FolderBrowserLogic.menuChoices(for: root, location: .folder(5),
                                                     folders: Self.folders, summaries: Self.summaries())
        #expect(choices.prefix(2).map(\.title) == ["All meetings", "Unfiled"])
        #expect(choices.contains { $0.location == .folder(4) && !$0.isChosen })
        #expect(root.title == "Meetings")
    }

    @Test func sortMenuStartsOnTheChosenKey() {
        let sections = [TranscriberActionSection(id: "sort-by", title: "Sort by", actions: [
            TranscriberAction(id: "name", title: "Name", symbol: "textformat", isChosen: false),
            TranscriberAction(id: "last", title: "Last meeting", symbol: "clock", isChosen: true),
        ])]
        #expect(TranscriberActionPanelLogic.checkedID(in: sections) == "last")
        var state = TranscriberActionPanelState()
        state.open()
        state.selection = TranscriberActionPanelLogic.checkedID(in: sections)
        #expect(state.selectedID(root: sections) == "last")
        let first = TranscriberActionPanelLogic.checkedID(in: [TranscriberActionSection(id: "plain", actions: [
            TranscriberAction(id: "open", title: "Open", symbol: "arrow"),
        ])])
        #expect(first == nil)
    }

    @Test func previewFactsSayUnfiled() {
        let meeting = Self.meeting(8, "Loose note", folderID: nil)
        #expect(MeetingsListLogic.folderFact(meeting.folderID, folders: Self.folders) == "Unfiled")
        #expect(MeetingsListLogic.folderFact(5, folders: Self.folders) == "Client projects / Workshops")
        #expect(MeetingsListLogic.folderFact(999, folders: Self.folders) == "Unfiled")
    }

    @Test func personCardFocusReturnsToSource() {
        let person = MeetingParticipantDraft(participantIdentifier: "p1", displayName: "Avery Quinn")
        var opened = false
        let link = TranscriberPersonLink(person: person,
                                    card: { TranscriberPersonCard(name: "Avery Quinn", count: 2, last: nil, folders: []) },
                                    open: { opened = true }, filter: {}, rename: {})
        let actions = link.actions.flatMap(\.actions)
        #expect(actions.map(\.title) == ["Open in People", "Meetings with Avery Quinn", "Rename speaker…"])
        #expect(actions.first?.shortcut == .returnKey)
        actions.first?.perform()
        #expect(opened)
        let source = try? Self.source("app/native/sources/native-app/design-system/organisms/person-card.swift")
        #expect(source?.contains("focusRingWidth") == true)
        #expect(source?.contains("TranscriberTheme.accentText") == true)
    }

    @Test func previewNotesExposeOverflowAndLabels() {
        #expect(MeetingsDetailPane.peopleNames(["jordan.vale@example.com"]) == ["Jordan Vale"])
        #expect(MeetingsListLogic.folderFact(nil, folders: Self.folders) == "Unfiled")
        #expect(MeetingsPreviewCopy.title(for: Self.meeting(9, "A", notes: "## Summary\nBody")) == "Copy summary")
        #expect(MeetingsPreviewCopy.title(for: Self.meeting(9, "A", notes: "## Notes\nBody")) == "Copy notes")
        #expect(MeetingsPreviewCopy.hasText(Self.meeting(10, "B", notes: "Body")))
    }

    @Test func noteOnlyPreviewOffersAddNotes() {
        let note = Self.meeting(11, "Quick note", status: .noteOnly)
        #expect(MeetingsDetailPane.summaryTitle(note) == "Notes")
        #expect(MeetingsDetailPane.notesMarkdown(note).isEmpty)
        #expect(MeetingsDetailPane.summaryTitle(Self.meeting(12, "Written", notes: "## Summary\nBody")) == "Notes")
        #expect(MeetingsDetailPane.summaryTitle(Self.meeting(13, "Agenda", manual: "- Item")) == "Agenda")
    }

    // MARK: - Folder views and menus

    @Test func emptyFolderTileReadsZeroMeetings() {
        let archive = FolderSummaryLogic.summary(for: 6, in: Self.summaries())
        #expect(archive?.isEmpty == true)
        #expect(archive.map { FolderBrowserLogic.tileInfoLabel($0) } == "0 meetings")
        #expect(FolderBrowserLogic.tileInfoLabel(FolderSummaryLogic.summary(for: 5, in: Self.summaries())!) == "2 meetings")
    }

    @Test func folderListCollapsesLatestFirst() {
        let wide = FolderBrowserLogic.visibleListColumns(width: TranscriberBrowserMetrics.listTightWidth + 180, scale: 1).map(\.key)
        #expect(wide.contains(.latest))
        let tight = FolderBrowserLogic.visibleListColumns(width: TranscriberBrowserMetrics.listTightWidth - 220, scale: 1).map(\.key)
        #expect(!tight.contains(.latest))
        #expect(tight.contains(.name))
        #expect(tight.contains(.lastMeeting))
        #expect(tight.contains(.meetings))
        #expect(TranscriberBrowserMetrics.listTightWidth == 720)
    }

    /// Ten arrow keys redraw the list ten times. The columns are measured once in a place with
    /// folders and never in one without.
    @Test func listColumnsAreMeasuredOnce() {
        let entries = FolderBrowserLogic.columns(location: .folder(4), folders: Self.folders, summaries: Self.summaries(),
                                                 meetings: Self.rows, sort: .default).last?.entries ?? FolderBrowserEntries()
        let rows = FolderBrowserLogic.listRows(entries: entries, folders: Self.folders, summaries: Self.summaries(),
                                               expanded: [], sort: .default, allSummary: Self.summaries()[0])
        #expect(!entries.folders.isEmpty)
        let memory = FolderBrowserLogic.ListWidthMemory()
        for _ in 0..<10 { _ = memory.widths(rows: rows, hasFolders: false, now: Self.now, factor: 1) }
        #expect(memory.measurements == 0)
        for _ in 0..<10 { _ = memory.widths(rows: rows, hasFolders: true, now: Self.now, factor: 1) }
        #expect(memory.measurements == 1)
        #expect(memory.widths(rows: rows, hasFolders: true, now: Self.now, factor: 1)
                == FolderBrowserLogic.measuredListWidths(rows: rows, now: Self.now))
        _ = memory.widths(rows: rows, hasFolders: true, now: Self.now, factor: 1.5)
        #expect(memory.measurements == 2)
        _ = memory.widths(rows: Array(rows.dropLast()), hasFolders: true, now: Self.now, factor: 1.5)
        #expect(memory.measurements == 3)
    }

    @Test func folderHeaderSeparatesDirectCounts() {
        let summaries = Self.summaries()
        let client = FolderSummaryLogic.summary(for: 4, in: summaries)!
        #expect(FolderBrowserLogic.folderDirectLabel(client, name: "Client projects") == "1 directly in Client projects")
        #expect(FolderBrowserLogic.locationMeta(location: .folder(4), summaries: summaries,
                                                folders: Self.folders, totalMeetings: Self.rows.count)
            .contains("1 directly in Client projects"))
        #expect(FolderBrowserLogic.locationMeta(location: .folder(4), summaries: summaries,
                                                folders: Self.folders, totalMeetings: Self.rows.count)
            .contains("3 in all"))
    }

    @Test func folderIconSizeNamesScope() {
        #expect(FolderBrowserLogic.iconSizeControlTitle(view: .icons, location: .folder(5)) == "Folder icon size")
        #expect(FolderBrowserLogic.iconSizeControlTitle(view: .icons, location: .all) == "Icon size")
        #expect(FolderBrowserLogic.iconSizeControlTitle(view: .list, location: .folder(5)) == "Icon size")
    }

    @Test func compactSortAnnouncesFieldAndOrder() {
        #expect(TranscriberSortChip.announcement(title: "Last meeting", ascending: false) == "Sort: Last meeting, descending")
        #expect(TranscriberSortChip.announcement(title: "Name", ascending: true) == "Sort: Name, ascending")
        #expect(TranscriberSortChip.help(title: "Last meeting", ascending: false) == "Sort by last meeting, descending")
        #expect(TranscriberSortChip.help(title: "Name", ascending: true) == "Sort by name, ascending")
    }

    /// Export opened the ordinary meeting menu, Delete included.
    @Test func exportOffersTheFourDocuments() {
        var picked: [MeetingExportChoice] = []
        let actions = MeetingExporter.exportSections { picked.append($0) }.flatMap(\.actions)
        #expect(actions.count == 4)
        #expect(actions.allSatisfy { $0.role != .destructive && !$0.title.contains("Delete") })
        actions.forEach { $0.perform() }
        #expect(picked.map(\.content) == [.notes, .notes, .fullMeeting, .fullMeeting])
        #expect(Set(picked.map(\.format)).count == 2)
    }

    @Test func folderActionSeparatesCreationFromView() {
        let viewTitles = FolderBrowserViewMode.allCases.map(\.label)
        #expect(viewTitles == ["Icons", "List", "Columns"])
        #expect(!viewTitles.contains("New folder"))
        let source = try? Self.source("app/native/sources/native-app/meetings-view.swift")
        #expect(source?.contains("TranscriberActionSection(id: \"new\", title: \"New\"") == true)
    }

    // MARK: - Shared search highlight and counts

    @Test func theActionPanelKeepsDeleteLast() {
        func section(_ id: String) -> TranscriberActionSection { TranscriberActionSection(id: id, actions: []) }
        let order = MeetingsView.panelOrder(meeting: ["meeting", "organize", "delete"].map(section),
                                            export: [section("export")], page: ["view", "new"].map(section))
        #expect(order.map(\.id) == ["meeting", "organize", "export", "view", "new", "delete"])
    }

    @Test func meetingSearchUsesSharedHighlight() {
        let terms = TranscriberSearchHighlightLogic.terms(in: "launch")
        #expect(terms == ["launch"])
        let styled = TranscriberSearchHighlightLogic.attributed("Halvik launch standup", terms: terms)
        let runs = styled.runs.filter { $0.backgroundColor != nil }
        #expect(runs.count == 1)
        #expect(runs.first.map { String(styled[$0.range].characters) } == "launch")
        #expect(styled.runs.allSatisfy { run in
            run.backgroundColor == nil || run.foregroundColor == TranscriberTheme.textPrimary
        })
        #expect(styled.runs.contains { $0.transcriberSearchHighlightWeight == .medium })
        #expect(MeetingsListLogic.rowSubtitle(folder: "Unfiled", matchCount: 2) == "Unfiled · 2 matches")
    }

    @Test func previewNotesHighlightAgendaLines() throws {
        let layout = try Self.source("app/native/sources/native-app/meetings-list-layout.swift")
        #expect(layout.contains("MeetingNotesView(markdown: notes, searchTerms: searchTerms,"))
        let terms = TranscriberSearchHighlightLogic.terms(in: "launch")
        let heading = TranscriberSearchHighlightLogic.attributed("Launch checklist", terms: terms)
        let item = TranscriberSearchHighlightLogic.attributed("Store page copy", terms: terms)
        #expect(heading.runs.contains { $0.backgroundColor != nil })
        #expect(!item.runs.contains { $0.backgroundColor != nil })
    }

    /// Both widths draw one preview and one row, so a match is marked in each of them.
    @Test func previewAndRowsMarkTheSearch() throws {
        let view = try Self.source("app/native/sources/native-app/meetings-view.swift")
        let row = try Self.source("app/native/sources/native-app/meetings-row-shell.swift")
        #expect(view.components(separatedBy: "MeetingsDetailPane(").count == 2)
        #expect(view.components(separatedBy: "EquatableMeetingRowView(").count == 2)
        #expect(!view.contains("TranscriberListRow("))
        #expect(row.components(separatedBy: "TranscriberListRow(").count == 2)
        #expect(view.contains("searchTerms: TranscriberSearchHighlightLogic.terms(in: titleQuery)"))
        #expect(view.contains("highlights: terms"))
        #expect(row.contains("titleHighlights: highlights"))
        let columns = FolderBrowserLogic.columns(location: .folder(5), folders: Self.folders,
                                                 summaries: Self.summaries(), meetings: Self.rows,
                                                 query: "Quillet", sort: .default)
        #expect(columns.last?.entries.meetings.map(\.title) == ["Quillet design review", "Quillet handoff"])
    }

    @Test func meetingSearchKeepsBothTotalsAndFocus() {
        let counts = [1: 2, 2: 1]
        #expect(TranscriberMatchCount.total(counts.values) == "3 matches")
        #expect(TranscriberMatchCount.label(2) == "2 matches")
        #expect(TranscriberMatchCount.label(1) == "1 match")
        #expect(MeetingsListLogic.matchCounts(["meeting:1": GlobalSearchMatchSummary(count: 2, excerpt: ""),
                                               "dictation:4": GlobalSearchMatchSummary(count: 9, excerpt: "")])
            == [Int64(1): 2])
        let source = try? Self.source("app/native/sources/native-app/meetings-view.swift")
        #expect(source?.contains("titleQueryFocused") == true)
        #expect(source?.contains("matchCounts = MeetingsListLogic.matchCounts(summaries)") == true)
    }

    @Test func theSearchRowGivesUpWordsBeforeTheField() {
        func form(_ width: CGFloat) -> MeetingsSearchRowForm { .resolve(width: width) }
        #expect(form(1028) == .words && form(700) == .words)
        #expect(form(699) == .shortPrivacy && form(560) == .shortPrivacy)
        #expect(form(559) == .short && form(480) == .short)
        #expect(form(479) == .twoRows)
        // The page width alone picks the form, so a long folder, a person and a date range never
        // add a row at 620 points, and 744 and 760 points keep every word.
        #expect(form(620) == .shortPrivacy)
        #expect(form(744) == .words && form(760) == .words)
        // Chips that do not fit beside the field step down from the form of the width.
        #expect(MeetingsSearchRowForm.words.steps == [.words, .shortPrivacy, .short])
        #expect(MeetingsSearchRowForm.shortPrivacy.steps == [.shortPrivacy, .short])
        #expect(MeetingsSearchRowForm.shortPrivacy.showsSortTitle && !MeetingsSearchRowForm.shortPrivacy.showsPrivacyTitle)
        #expect(!MeetingsSearchRowForm.short.showsSortTitle && !MeetingsSearchRowForm.short.showsPrivacyTitle)
        #expect(MeetingsSearchRowForm.twoRows.showsSortTitle && MeetingsSearchRowForm.twoRows.showsPrivacyTitle)
        #expect(MeetingsSearchRowForm.maximumScope == 140)
        // At 760, 620 and 460 points: every word, then no Privacy word, then two rows.
        #expect(form(760) == .words && form(620) == .shortPrivacy && form(460) == .twoRows)
        // The short forms are whole words or a glyph, never a cut name.
        #expect(MeetingsSearchRowForm.shortName("Avery Quinn") == "Avery")
        #expect(MeetingsSearchRowForm.shortScope("All meetings", isWholeLibrary: true) == "All")
        #expect(MeetingsSearchRowForm.shortScope("Hiring", isWholeLibrary: false) == "Hiring")
        #expect(MeetingsSearchRowForm.shortScope("Client projects and reviews", isWholeLibrary: false) == nil)
        // The total of a search stands inside the field, which never goes under 160 points.
        #expect(MeetingsSearchRowForm.minimumField == 160)
        // A filtered date range stands in the wider chip, counted against the one-line forms.
        #expect(MeetingsSearchRowForm.filteredDateChipExtraWidth == 28)
        #expect(MeetingsSearchRowForm.resolve(width: 620, hasFilteredDate: true) == .shortPrivacy)
        #expect(MeetingsSearchRowForm.resolve(width: 565, hasFilteredDate: true) == .short)
        #expect(MeetingsSearchRowForm.resolve(width: 588, hasFilteredDate: true) == .shortPrivacy)
        #expect(MeetingsSearchRowForm.resolve(width: 727, hasFilteredDate: true) == .shortPrivacy)
        #expect(MeetingsSearchRowForm.resolve(width: 728, hasFilteredDate: true) == .words)
        #expect(MeetingsSearchRowForm.resolve(width: 460, hasFilteredDate: true) == .twoRows)
    }

    @Test func filteredDateRangeWearsTheSearchChipOnlyInMeetings() throws {
        let components = try Self.source("app/native/sources/native-app/activity-list-components.swift")
        #expect(components.contains("var showsChip = false"))
        #expect(components.contains(".transcriberScopeChip()"))
        #expect(components.contains("TranscriberTheme.captionMedium()"))
        let view = try Self.source("app/native/sources/native-app/meetings-view.swift")
        #expect(view.contains("showsChip: true"))
        let feed = try Self.source("app/native/sources/native-app/activity-feed-view.swift")
        #expect(!feed.contains("showsChip"))
    }

    @Test func startingNoticeKeepsTheFailureNoticeInsets() throws {
        let view = try Self.source("app/native/sources/native-app/meetings-view.swift")
        #expect(view.contains("dismissHelp: \"Cancel meeting preparation\"\n            )\n            .padding(.horizontal, TranscriberTheme.spacing16)\n            .padding(.vertical, TranscriberTheme.spacing8)"))
    }

    @Test func compactPreviewPullsItsFirstRowUpToItsHeading() throws {
        let notes = try Self.source("app/native/sources/native-app/meeting-notes-view.swift")
        #expect(notes.contains("baseSpacing.top - MeetingNotesRhythm.listBlockTop"))
        #expect(notes.contains("pullsUp ? -TranscriberTheme.spacing8 : 0"))
        #expect(notes.contains("var scrolls = true"))
    }

    /// Columns picked on a narrow page give the open folder its width: the parent takes its least
    /// first, and the preview gives up points while the list would be under 400.
    @Test func narrowColumnsKeepTheOpenFolderReadable() {
        // The fluid widths never take the preview off a page that shows it.
        for pane in [CGFloat(620), 744, 1029, 1400] {
            let present = MeetingsPaneWidths.resolve(pane: pane).forColumns(pane: pane)
            #expect((present.fitted(pane: pane).preview > 0) == (present.preview > 0))
        }
        let at743 = MeetingsPaneWidths.resolve(pane: 743).forColumns(pane: 743)
        #expect(at743.places == 200 && at743.preview == 200)
        #expect(FolderBrowserLogic.columnWidths(available: 743 - at743.preview, count: 2, places: at743.places) == [200, 343])
        #expect(MeetingsPaneWidths.resolve(pane: 620).forColumns(pane: 620).preview == 0)
        #expect(MeetingsPaneWidths.resolve(pane: 670).forColumns(pane: 670).preview == MeetingsPaneWidths.previewFloor)
        let wide = MeetingsPaneWidths.resolve(pane: 1_029)
        #expect(wide.forColumns(pane: 1_029) == wide)
    }

    /// A chip asks for the ideal size of its label, so a plain maximum width would let a long name through.
    @Test func aLongNameIsCutInsideItsChip() {
        func width(_ title: String) -> CGFloat {
            NSHostingController(rootView: MeetingsCappedLabel(maximum: 84) { TranscriberScopeChipLabel(title: title) }
                .transcriberScopeChip()).sizeThatFits(in: CGSize(width: 600, height: 60)).width
        }
        let long = width("Regional partner programme and launches")
        #expect(long > width("Unfiled"))
        #expect(long <= 84 + 40)
    }

    /// The tiles, the places and the meetings start on the text line of the page.
    @Test func everyLevelStartsOnTheTextLine() {
        for width in [CGFloat(360), 455, 658, 1_000] {
            let fit = FolderBrowserLogic.gridFit(width: rem(width), iconSize: .medium)
            let sideRoom = (fit.cellWidth - rem(FolderIconSize.medium.width)) / 2
            #expect(abs(fit.inset + sideRoom - rem(TranscriberPageGrid.listTextInset)) < 0.01)
        }
        // A 461 point list holds a fourth tile where the full side room would leave a hole.
        #expect(FolderBrowserLogic.gridFit(width: rem(461), iconSize: .medium).columns == 4)
        #expect(TranscriberPageGrid.listPlateInset + TranscriberListMetrics.rowInset == TranscriberPageGrid.listTextInset)
        for size in FolderIconSize.allCases { #expect(size.cellWidth == size.width + 26) }
    }

    /// Numbers read loosely when they start at the left of their column.
    @Test func numbersEndUnderTheEndOfTheirHeader() {
        for column in FolderBrowserLogic.listColumns {
            #expect(column.alignsTrailing == (column.sortStyle == .number), "\(column.title)")
        }
        #expect(FolderBrowserListRowView.rowHeight == 36)
        #expect(FolderBrowserColumnRow.height == 38)
    }

    /// The badge of a row, the older list item and the pane name a failed meeting with one word.
    @Test func aFailedMeetingHasOneWord() {
        #expect(MeetingStatus.failed.displayLabel == "Failed")
        #expect(MeetingsStateLabel.of(Self.meeting(9, "Failed one", status: .failed), liveMeetingID: nil)?.text
                == MeetingStatus.failed.displayLabel)
    }

    /// An empty library has nothing to move and nothing filed, whichever place is open.
    @Test func anEmptyLibrarySaysTheSameEverywhere() {
        func cause(_ location: MeetingsFolderLocation, query: String = "", isEmpty: Bool = true) -> MeetingsEmptyCause {
            .resolve(query: query, location: location, scope: "Unfiled", hasFilters: false, libraryIsEmpty: isEmpty)
        }
        #expect(cause(.folder(4)) == .library && cause(.unfiled) == .library && cause(.all) == .library)
        #expect(cause(.folder(4), isEmpty: false) == .folder && cause(.unfiled, isEmpty: false) == .unfiled)
        #expect(cause(.unfiled, query: "Brennix").actions == [.clearSearch, .searchAll])
    }

    @Test func activityNamesItselfAndLeadsBack() {
        for scope in MeetingsActivityScope.activities {
            let crumbs = ActivityFeedView.crumbs(scope)
            #expect(crumbs.map(\.title) == ["Meetings", scope.label])
            #expect(crumbs[0].destination(isLast: false) == .library)
            #expect(crumbs[1].destination(isLast: true) == nil)
        }
    }

    @Test func meetingSearchDoesNotCountPreviewTwice() {
        let terms = TranscriberSearchHighlightLogic.terms(in: "launch")
        let rowTitle = "Halvik launch standup"
        let agenda = "Launch checklist\nStore page copy\nScreenshots"
        #expect(TranscriberSearchHighlightLogic.occurrenceCount(in: rowTitle, terms: terms) == 1)
        #expect(TranscriberSearchHighlightLogic.occurrenceCount(in: agenda, terms: terms) == 1)
        // The occurrence total comes from the index summary once, never the preview's own ranges.
        #expect(TranscriberMatchCount.total([2, 1]) == "3 matches")
        #expect(TranscriberMatchCount.total([2, 1, 2]) == "5 matches")
    }

    @Test func activityCountsUseSharedStyle() throws {
        let sources = ["meetings-view.swift", "activity-feed-view.swift", "dictations-view.swift",
                       "activity-list-layout.swift", "activity-list-components.swift"]
        for file in sources {
            let text = try Self.source("app/native/sources/native-app/\(file)")
            #expect(!text.contains("ActivityStatsLine"))
            #expect(!text.contains("PrivacyStatlineControl"))
            #expect(!text.contains("PrivacyStatlineNote"))
        }
        for file in ["activity-feed-view.swift", "dictations-view.swift"] {
            let text = try Self.source("app/native/sources/native-app/\(file)")
            #expect(text.contains("TranscriberStatsLine("))
        }
        // The figures stand on Activity, Dictations and Insights. The list keeps Privacy and the dates.
        #expect(try !Self.source("app/native/sources/native-app/meetings-view.swift").contains("TranscriberStatsLine("))
        for file in ["meetings-view.swift", "activity-feed-view.swift"] {
            let text = try Self.source("app/native/sources/native-app/\(file)")
            #expect(text.contains("TranscriberPrivacyControl("))
            #expect(text.contains("TranscriberPrivacyNote()"))
            // The list is drawn after the row with Privacy and would cover the open explanation.
            #expect(text.contains(file == "meetings-view.swift"
                ? "// The explanation of Privacy lies over the list.\n            .zIndex(1)" : "headerLine.zIndex(1)"))
        }
        #expect(TranscriberMatchCount.accessory(2) == .column("2 matches", .matchCount))
        #expect(TranscriberMatchCount.accessory(0) == nil)
        #expect(TranscriberMatchCount.accessory(nil) == nil)
        let stats = ActivityStatsLogic.stats(dictation: DictationStats(totalWords: 93, totalSessions: 8,
                                                                        averageWordsPerSession: 11.6, averageWPM: 73,
                                                                        currentStreakDays: 0, longestStreakDays: 0),
                                              meetings: MeetingStats(totalWords: 1_200, totalMeetings: 37, averageWPM: 120),
                                              showsMeetings: true)
        #expect(stats.count == 4)
        #expect(stats.last?.text == "37 meetings")
    }

    // MARK: - Recording ownership and the Today row

    @Test func aStoredRecordingWithoutALiveOneReadsInterrupted() {
        let recording = Self.meeting(1, "Halvik launch standup", status: .recording)
        let done = Self.meeting(2, "Quillet weekly sync", status: .completed)
        #expect(MeetingsRecordingOwnership.ownsRecording(meeting: recording, recordingID: 1))
        #expect(!MeetingsRecordingOwnership.ownsRecording(meeting: recording, recordingID: nil))
        #expect(!MeetingsRecordingOwnership.ownsRecording(meeting: done, recordingID: 2))
        #expect(MeetingsRecordingOwnership.isInterrupted(meeting: recording, liveMeetingID: nil))
        #expect(!MeetingsRecordingOwnership.isInterrupted(meeting: recording, liveMeetingID: 1))
        #expect(!MeetingsRecordingOwnership.isInterrupted(meeting: done, liveMeetingID: nil))

        #expect(MeetingsListLogic.accessories(for: recording, folderName: nil, recordingIsLive: false).first
                == .tag("Interrupted", .warning))
        #expect(MeetingsListLogic.icon(for: recording, recordingIsLive: false) == .status("record.circle", .warning))
        #expect(MeetingsListLogic.icon(for: recording, recordingIsLive: true) == .status("record.circle", .destructive))
        #expect(MeetingsStateLabel.of(done, liveMeetingID: nil) == nil)
    }

    /// A new recording takes nothing from an older meeting that still says recording: that one stays
    /// Interrupted, and its menu has no Stop, Pause or Discard, which would act on the new one.
    @Test func aStaleRecordingStaysInterruptedBesideALiveOne() {
        let live = Self.meeting(1, "Halvik launch standup", status: .recording)
        let stale = Self.meeting(2, "Quillet weekly sync", status: .recording)
        // Paused is the amber word of the pill and the card, and an interrupted meeting stays Interrupted.
        #expect(MeetingsStateLabel.of(live, liveMeetingID: 1, isPaused: true)
                == MeetingsStateLabel(text: "Paused", tone: .warning, symbol: "pause.fill"))
        #expect(MeetingsStateLabel.of(stale, liveMeetingID: 1, isPaused: true)?.text == "Interrupted")
        #expect(MeetingsEmptyCause.unfiled.detail(in: "Unfiled") != nil)
        #expect(MeetingsEmptyCause.filters.detail(in: "All meetings") == "Searched in All meetings.")
        #expect(MeetingsStateLabel.of(live, liveMeetingID: 1)?.text == "Recording")
        #expect(MeetingsStateLabel.of(stale, liveMeetingID: 1)?.text == "Interrupted")
        #expect(MeetingsRecordingOwnership.isLive(live, liveMeetingID: 1))
        #expect(!MeetingsRecordingOwnership.isLive(stale, liveMeetingID: 1))
        #expect(MeetingsRecordingOwnership.ownsRecording(meeting: live, recordingID: 1))
        #expect(!MeetingsRecordingOwnership.ownsRecording(meeting: stale, recordingID: 1))
        // While it starts there is nothing to stop or pause yet, and only its own row says Starting.
        #expect(MeetingsStateLabel.of(live, liveMeetingID: 1, isStarting: true)
                == MeetingsStateLabel(text: "Starting", tone: .neutral, symbol: "hourglass"))
        #expect(MeetingsStateLabel.of(stale, liveMeetingID: 1, isStarting: true)?.text == "Interrupted")
        #expect(!MeetingsRecordingOwnership.ownsRecording(meeting: live, recordingID: nil))
        #expect(!MeetingsRecordingOwnership.isInterrupted(meeting: live, liveMeetingID: 1))
    }

    /// Under 400 points the title keeps the first line: the badge starts the second one, and the
    /// time and the length keep their columns.
    @Test func aTightRowMovesItsBadgeUnderTheTitle() {
        #expect(MeetingsListLogic.isTightRow(listWidth: 256, factor: 1))
        #expect(MeetingsListLogic.isTightRow(listWidth: 399, factor: 1))
        #expect(!MeetingsListLogic.isTightRow(listWidth: 400, factor: 1))
        #expect(MeetingsListLogic.isTightRow(listWidth: 598, factor: 1.5))
        #expect(!MeetingsListLogic.isTightRow(listWidth: 600, factor: 1.5))

        let row = MeetingsListLogic.tightRow([.tag("Interrupted", .warning), .symbol("speaker.wave.2", label: "Saved recording"),
                                              .column("9:53", .time), .column("52m", .length)],
                                             subtitle: "Workshops · 2 matches")
        #expect(row.accessories == [.symbol("speaker.wave.2", label: "Saved recording"), .column("9:53", .time),
                                    .column("52m", .length)])
        #expect(row.badge == TranscriberRowBadge(text: "Interrupted", tone: .warning))
        #expect(row.subtitle == "Workshops · 2 matches")
        // A missing length keeps its place, so the columns of the rows around it stay on one line.
        #expect(MeetingsListLogic.tightRow([.column("28.10.2026", .date), .column("", .length)], subtitle: "Unfiled").accessories
            == [.column("28.10.2026", .date), .column("", .length)])
    }

    @Test func aBadgeThatWouldSqueezeTheTitleMovesUnderIt() {
        let columns: [TranscriberListAccessory] = [.column("9:53", .time), .column("52m", .length)]
        let tagged = [TranscriberListAccessory.tag("Interrupted", .warning)] + columns
        func room(_ accessories: [TranscriberListAccessory]) -> CGFloat {
            MeetingsListLogic.meetingRowRoom(rowWidth: 500, accessories: accessories, people: 0,
                                             faceLimit: 3, badgeOnSecondLine: false).room
        }
        // The badge takes its word, the padding on both sides and one gap between the parts of the end.
        let badge = TranscriberListColumn.tabularWidth("Interrupted") + 2 * TranscriberTheme.spacing6
        #expect(abs(room(columns) - room(tagged) - badge - TranscriberTheme.spacing8) < 0.5)
        let title = "Quillet design review"
        #expect(!MeetingsListLogic.cutsTitle(title, rowWidth: 600, accessories: tagged, people: 0, faceLimit: 3))
        #expect(MeetingsListLogic.cutsTitle(title, rowWidth: 240, accessories: tagged, people: 0, faceLimit: 3))
        #expect(MeetingsListLogic.facesWidth(people: 0, limit: 3) == 0)
        #expect(MeetingsListLogic.facesWidth(people: 2, limit: 3) == 44)
        #expect(MeetingsListLogic.facesWidth(people: 5, limit: 3) == 84)
    }

    @Test("At the Columns list width of a 1120 window the faces narrow to one and the count before the title is cut")
    func facesNarrowInTheColumnsListAt1120() throws {
        // The window less the sidebar and its line.
        let panes = MeetingsPaneWidths.resolve(pane: 1_120 - DashboardWindowLayout.sidebarWidth - 1)
        #expect(panes.list == 419 && panes.preview > 0)
        let row = panes.list - 2 * TranscriberPageGrid.listPlateInset
        let columns: [TranscriberListAccessory] = [.column("9:53", .time), .column("25m", .length)]
        let faces = TranscriberAvatarStack.listFaces(width: panes.list)
        #expect(faces == 2)
        // The longest title that is cut beside two faces and whole beside one and the count, because
        // the width of the clock column decides which one that is.
        let words = "Zorvane quarterly planning and review"
        // Found in a loop: a closure or a macro around the check would leave the main actor.
        var fitting: String?
        for end in words.indices.reversed() where fitting == nil {
            let candidate = String(words[...end])
            let cutBesideFaces = MeetingsListLogic.cutsTitle(candidate, rowWidth: row, accessories: columns, people: 3,
                                                             faceLimit: faces, faceAndCount: false)
            let cutBesideCount = MeetingsListLogic.cutsTitle(candidate, rowWidth: row, accessories: columns, people: 3,
                                                             faceLimit: faces, faceAndCount: true)
            if cutBesideFaces && !cutBesideCount { fitting = candidate }
        }
        let title = try #require(fitting)
        let cut = MeetingsListLogic.cutsTitle(title, rowWidth: row, accessories: columns, people: 3, faceLimit: faces)
        #expect(cut)
        // One face and the count of two more take less, and leave the title whole.
        let cutBesideFaceAndCount = MeetingsListLogic.cutsTitle(title, rowWidth: row, accessories: columns, people: 3,
                                                                faceLimit: faces, faceAndCount: true)
        #expect(!cutBesideFaceAndCount)
        let cutBesideOne = MeetingsListLogic.cutsTitle(title, rowWidth: row, accessories: columns, people: 3, faceLimit: 1)
        #expect(!cutBesideOne)
        #expect(MeetingsListLogic.rowFaces(titleIsCut: cut, cutBesideFaceAndCount: cutBesideFaceAndCount,
                                           cutBesideOneFace: cutBesideOne,
                                           previewNamesPeople: true) == .faceAndCount)
    }

    @Test("The person and the place shorten before the sort loses its name")
    func namesShortenBeforeTheSort() {
        let wide = MeetingsSearchRowForm.words.rungs
        #expect(wide.map(\.form) == [.words, .shortPrivacy, .shortPrivacy, .shortPrivacy, .short, .short])
        #expect(wide.map(\.shortNames) == [false, false, true, true, false, true])
        #expect(wide.map(\.tight) == [false, false, false, true, false, false])
        let middle = MeetingsSearchRowForm.shortPrivacy.rungs
        #expect(middle.map(\.form) == [.shortPrivacy, .shortPrivacy, .shortPrivacy, .short, .short])
        #expect(middle.map(\.shortNames) == [false, true, true, false, true])
        #expect(middle.map(\.tight) == [false, false, true, false, false])
        // A page too narrow for the sort's name never tries it.
        let narrow = MeetingsSearchRowForm.short.rungs
        #expect(narrow.map(\.form) == [.short, .short] && narrow.map(\.shortNames) == [false, true])
    }

    @Test func thePanelNamesTheMeetingOnce() {
        let sections = [
            TranscriberActionSection(id: "meeting", title: "Halvik launch standup", actions: []),
            TranscriberActionSection(id: "view", title: "View", actions: []),
        ]
        #expect(MeetingsView.namingTitleOnce("Halvik launch standup", in: sections).map(\.title) == [nil, "View"])
        #expect(MeetingsView.namingTitleOnce("All meetings", in: sections).map(\.title) == ["Halvik launch standup", "View"])
    }

    /// A short and a missing length keep the column, so times line up down the list.
    @Test func rowTimesAndLengthsKeepTheirColumns() {
        let utc = TimeZone(identifier: "UTC")!
        let shown = MeetingsListLogic.accessories(for: Self.meeting(4, "Working", status: .processing), folderName: nil,
                                                  fixedColumns: true, locale: Locale(identifier: "en_GB"), timeZone: utc)
        let columns = shown.compactMap { accessory -> TranscriberListColumn? in
            if case .column(_, let column) = accessory { return column } else { return nil }
        }
        #expect(columns == [.time, .length])
    }

    @Test func aPlaceRowKeepsItsDateApart() throws {
        let summary = try #require(FolderSummaryLogic.summary(for: 5, in: Self.summaries()))
        let parts = FolderBrowserLogic.latestParts(summary, now: Self.now, calendar: Self.calendar)
        let date = try #require(parts.date)
        #expect("\(parts.title), \(date)" == FolderBrowserLogic.latestLabel(summary, now: Self.now, calendar: Self.calendar))
        let empty = try #require(FolderSummaryLogic.summary(for: 6, in: Self.summaries()))
        #expect(FolderBrowserLogic.latestParts(empty, now: Self.now).title == "No meetings")
        #expect(FolderBrowserLogic.latestParts(empty, now: Self.now).date == nil)
    }

    @Test("A meeting listed by name carries the glyph of its state, and a finished one the waveform")
    func namedMeetingsCarryTheirState() {
        let interrupted = Self.meeting(1, "Standup", status: .recording)
        let glyph = MeetingsListLogic.namedGlyph(for: interrupted, recordingIsLive: false)
        #expect(glyph == .status("record.circle", .warning, label: "Interrupted"))
        #expect(MeetingsListLogic.icon(for: interrupted, recordingIsLive: false) == .status("record.circle", .warning))
        #expect(MeetingsListLogic.namedGlyph(for: interrupted, recordingIsLive: true)
                == .status("record.circle", .destructive, label: "Recording"))
        #expect(MeetingsListLogic.namedGlyph(for: Self.meeting(2, "Review"), recordingIsLive: false) == .symbol("waveform"))
    }

    @Test("The newest meetings of a summary take their glyphs as they are drawn")
    func newestMeetingsTakeTheirGlyphs() throws {
        let summary = try #require(FolderSummaryLogic.summary(for: 5, in: Self.summaries()))
        let first = try #require(summary.newestMeetings.first)
        #expect(first.glyph == .symbol("waveform"))
        let drawn = summary.drawingNewest { $0 == first.id ? .status("record.circle", .warning) : .symbol("waveform") }
        #expect(drawn.newestMeetings.first?.glyph == .status("record.circle", .warning))
        #expect(drawn.newestMeetings.map(\.id) == summary.newestMeetings.map(\.id))
    }

    @Test func actionPanelKeepsContextWhileFiltering() {
        let sections = [
            TranscriberActionSection(id: "meeting", title: "Halvik launch standup", actions: [
                TranscriberAction(id: "open", title: "Open notes", symbol: "arrow.up.right.square"),
                TranscriberAction(id: "copy", title: "Copy notes", symbol: "doc.on.doc"),
            ]),
            TranscriberActionSection(id: "recording", title: "Recording", actions: [
                TranscriberAction(id: "stop", title: "Stop recording", symbol: "stop.fill"),
            ]),
        ]
        let filtered = TranscriberActionPanelLogic.filtered(sections, query: "stop")
        #expect(filtered.map(\.id) == ["recording"])
        #expect(TranscriberActionPanelLogic.filtered(sections, query: "open").first?.title == "Halvik launch standup")
        #expect(TranscriberActionPanelLogic.filtered(sections, query: "").count == 2)
    }

    @Test func actionPanelScrollsWholeGroups() {
        let sections = [TranscriberActionSection(id: "one", title: "Open notes", actions: [
            TranscriberAction(id: "a", title: "Open notes", symbol: "arrow"),
            TranscriberAction(id: "b", title: "Copy notes", symbol: "doc"),
        ])]
        let filtered = TranscriberActionPanelLogic.filtered(sections, query: "notes")
        #expect(filtered.flatMap(\.actions).count == 2)
        #expect(TranscriberActionPanelLogic.checkedID(in: sections) == nil)
        #expect(TranscriberActionPanelLogic.firstEnabledID(in: sections) == "a")
    }

    @Test func upNextShowsFullTimeRangeAndJoinExplanation() {
        let start = Self.date(day: 17, hour: 12)
        let end = start.addingTimeInterval(1_800)
        let formatter = Date.FormatStyle(date: .omitted, time: .shortened)
        let range = "Up next · \(start.formatted(formatter)) to \(end.formatted(formatter))"
        #expect(range.contains(" to "))
        let explanation = "Halvik launch standup is recording. Joining opens the call without transcription."
        #expect(explanation.contains("is recording"))
        #expect(explanation.contains("without transcription"))
        let source = try? Self.source("app/native/sources/native-app/meetings-today-line.swift")
        #expect(source?.contains("Up next · \\(start) to \\(card.end.formatted") == true)
        #expect(source?.contains("Join") == false || source?.contains("onJoinNext") == true)
    }

    @Test func captureModeTriggerIsCheckedAndKeyed() {
        let sections = FolderBrowserTodayLine.captureSections(current: .inPerson) { _ in }
        let actions = sections.flatMap(\.actions)
        #expect(sections.first?.kind == .radio)
        #expect(actions.map(\.title) == ["Live meeting", "In person"])
        #expect(actions.filter { TranscriberActionPanelLogic.mark(of: $0) == .on }.map(\.id) == ["capture-mode-in_person"])
        #expect(actions.allSatisfy { !$0.subtitle!.isEmpty })
        #expect(MeetingCaptureMode.allCases.count == 2)
        #expect(FolderBrowserTodayLine.captureTitle(.call) == "Capture mode, Live meeting")
        #expect(FolderBrowserTodayLine.captureTitle(.inPerson) == "Capture mode, In person")
    }

    /// An event without a call is recorded in the room, so its card shows the mode and no menu.
    @Test func anEventWithoutALinkOffersNoCaptureMenu() {
        func card(_ url: URL?) -> TodayCard {
            let start = Self.date(day: 17, hour: 12)
            let event = UnifiedCalendarEvent(id: "event-1", title: "Quillet weekly sync", startDate: start,
                                             endDate: start.addingTimeInterval(1_800), isAllDay: false, source: .eventKit,
                                             meetingURL: url)
            return TodayCard(id: .event("event-1"), kind: .upcoming, title: event.title, start: event.startDate,
                             end: event.endDate, event: event)
        }
        #expect(FolderBrowserTodayLine.offersCaptureChoice(card(URL(string: "https://meet.example.com/1"))))
        #expect(!FolderBrowserTodayLine.offersCaptureChoice(card(nil)))
    }

    @Test func liveControlsFollowActiveSession() {
        let stale = Self.meeting(3, "Past review", status: .recording)
        for other in [nil, 9] as [Int64?] {
            #expect(!MeetingsRecordingOwnership.ownsRecording(meeting: stale, recordingID: other))
            #expect(MeetingsRecordingOwnership.isInterrupted(meeting: stale, liveMeetingID: other))
        }
        #expect(MeetingsRecordingOwnership.ownsRecording(meeting: stale, recordingID: 3))
        let tags = MeetingsListLogic.accessories(for: Self.meeting(4, "Working", status: .processing),
                                                 folderName: nil, matchCount: nil)
        #expect(tags.first == .tag("Processing", .warning))
    }

    @Test func todayRowReadsTodayWithinThisWeek() {
        #expect(MeetingBrowserLogic.relativeDay(for: Self.now, now: Self.now, calendar: Self.calendar) == "Today")
        let today = Self.row(1, "Quillet design review", start: Self.now, folderID: 5)
        let groups = FolderBrowserLogic.sections([today], weekly: true, now: Self.now, sort: .default,
                                                 calendar: Self.calendar)
        #expect(groups.first?.title == "This week")
        let daily = FolderBrowserLogic.sections([today], weekly: false, now: Self.now, sort: .default,
                                                calendar: Self.calendar)
        #expect(daily.first?.title == "Today")
    }

    @Test func finishedRowsKeepChronologyAndLabels() {
        let note = Self.meeting(20, "Quick note", status: .noteOnly)
        let recorded = Self.meeting(21, "Recorded review", status: .completed)
        #expect(MeetingsListLogic.icon(for: note, recordingIsLive: false) == .symbol("note.text"))
        #expect(MeetingsListLogic.icon(for: recorded, recordingIsLive: false) == .symbol("waveform"))
        #expect(MeetingsListLogic.icon(for: Self.meeting(22, "Failed", status: .failed), recordingIsLive: false)
            == .status("exclamationmark.triangle", .destructive))
        let noteTags = MeetingsListLogic.accessories(for: note, folderName: nil)
        #expect(!noteTags.contains { if case .tag = $0 { return true } else { return false } })
        #expect(MeetingsListLogic.accessories(for: Self.meeting(23, "Recording", status: .recording), folderName: nil).first
            == .tag("Recording", .destructive))
    }

    @Test func moreTodayMovesIntoEventMenu() {
        let card = TodayCard(id: .event("event-1"), kind: .upcoming, title: "Quillet weekly sync",
                             start: Self.date(day: 17, hour: 12), end: Self.date(day: 17, hour: 12))
        let line = FolderBrowserTodayLine(card: card, more: 2, action: "Join only", onJoinNext: {},
                                          explanation: nil, captureMode: .inPerson, onSelectCaptureMode: { _ in })
        #expect(line.more == 2)
        #expect(line.captureMode == .inPerson)
        let source = try? Self.source("app/native/sources/native-app/meetings-today-line.swift")
        #expect(source?.contains("more today") == true)
    }

    @Test func selectedCompletedPreviewKeepsCheckboxes() {
        let recorded = Self.meeting(24, "Recorded review", status: .completed,
                                    notes: "## Action Items\n- [ ] Send the prototype to Quillet.\n- [x] Test tab order.")
        let markdown = MeetingsDetailPane.notesMarkdown(recorded)
        #expect(markdown.contains("- [ ] Send the prototype to Quillet."))
        #expect(markdown.contains("- [x] Test tab order."))
        #expect(MeetingsDetailPane.summaryTitle(recorded) == "Notes")
    }

    // MARK: - Rail, narrow window and Ask shell

    @Test func aPickedViewStaysPickedAtEveryWidth() {
        for width in [CGFloat(379), 671, 900, 1225] {
            for view in FolderBrowserViewMode.allCases {
                #expect(FolderBrowserLogic.resolvedView(picked: view, width: width, zoom: 1) == view)
            }
        }
        #expect(FolderBrowserLogic.resolvedView(picked: nil, width: 671, zoom: 1) == .list)
        #expect(FolderBrowserLogic.resolvedView(picked: nil, width: 900, zoom: 1) == .columns)
        // The operator's 1225 point window at 150 percent is the narrow page.
        #expect(FolderBrowserLogic.resolvedView(picked: nil, width: 930, zoom: 1.5) == .list)
    }

    @Test func overlayReturnsFocusAndBlocksDimmedCommands() {
        let sidebar = DashboardSidebarPresentation()
        sidebar.update(isCompact: true)
        #expect(sidebar.style == .rail)
        sidebar.toggle()
        #expect(sidebar.style == .overlay)
        sidebar.closeOverlay()
        #expect(sidebar.style == .rail)
        #expect(sidebar.mode == .compact)
        let wide = DashboardSidebarPresentation()
        wide.update(isCompact: false)
        #expect(wide.style == .inline)
    }

    @Test func askShellUsesChooseMeetings() {
        #expect(ChatPopoverCopy.chooseMeetings == "Choose meetings…")
        #expect(ChatPopoverMetrics.scopeIsDefault(.meetings([])))
        #expect(!ChatPopoverMetrics.scopeIsDefault(.meetings([1])))
        #expect(!ChatPopoverMetrics.scopeIsDefault(.folder(5)))
    }

    @Test func askShellKeepsSourceAtMinimumWidth() {
        let metrics = ChatPopoverMetrics.fixed
        #expect(metrics.headerHeight == 44)
        #expect(metrics.panelWidth(visibleColumn: 520) == 488)
        #expect(metrics.panelWidth(visibleColumn: 1200) == 560)
        #expect(ChatPopoverMetrics.scopeLine(defaultScope: false, label: "Quillet design review", dates: nil)
            == "Quillet design review")
        #expect(ChatPopoverMetrics.scopeLine(defaultScope: true, label: "All saved meetings", dates: nil) == nil)
    }

    // MARK: - Routes, activity and Privacy

    @Test func globalSearchRouteUsesSharedPanel() {
        let dashboard = try? Self.source("app/native/sources/native-app/dashboard-root-view.swift")
        #expect(dashboard?.contains("SearchResultsView") == false)
        #expect(dashboard?.contains("GlobalSearchOverlay(controller: controller, appState: appState)") == true)
        let panel = try? Self.source("app/native/sources/native-app/global-search-panel.swift")
        #expect(panel?.contains("struct GlobalSearchPanel") == true)
        #expect(panel?.contains("appState.globalSearchPresented = false") == true)
    }

    @Test func globalSearchKeepsDraftAndRestoresFocus() {
        let dashboard = try? Self.source("app/native/sources/native-app/dashboard-root-view.swift")
        #expect(dashboard?.contains(".environment(\\.transcriberKeyMonitorsSuspended, appState.isPageCovered)") == true)
        #expect(dashboard?.contains(".accessibilityHidden(appState.isPageCovered)") == true)
        let state = try? Self.source("app/native/sources/native-app/app-state.swift")
        #expect(state?.contains("var isPageCovered: Bool { globalSearchPresented || dashboardIsBehindMeetingNow }") == true)
        let overlay = try? Self.source("app/native/sources/native-app/global-search-panel.swift")
        #expect(overlay?.contains(".onTapGesture { appState.globalSearchPresented = false }") == true)
        #expect(GlobalSearchPanelLayout.width > 0)
        #expect(GlobalSearchPanelLayout.searchLineHeight == 48)
        #expect(GlobalSearchPanelLayout.actionBarHeight == 38)
    }

    @Test func activityTypeSubmenuShowsCurrentValue() {
        let action = MeetingsActivityActions.showActivity(current: .quill) { _ in }
        #expect(action.title == "Activity type")
        #expect(action.valueText == "Quill")
        let options = action.children?.first?.actions ?? []
        #expect(options.filter(\.isChosen).map(\.title) == ["Quill"])
        #expect(options.first?.title == "Meetings")
    }

    @Test func privacyExplainsBeforeToggle() {
        let explanation = TranscriberPrivacyLogic.explanation
        #expect(explanation.contains("Cotypist is paused"))
        #expect(explanation.contains("Only meetings and their recordings are saved on this Mac"))
        // What Privacy does not stop has to be said at the switch as well.
        #expect(explanation.contains("Switching clears temporary chats"))
        #expect(explanation.contains("History from other devices still syncs"))
        #expect(explanation.contains("Cloud providers still receive the audio and text"))
        #expect(explanation.hasPrefix(TranscriberPrivacyLogic.note))
        // OpenAI dictation still runs in Privacy mode, so the reason speaks for Mistral alone.
        #expect(MistralAccess.privateModeReason.contains("Mistral"))
        #expect(HostedDictationActivationPolicy.blockingMessage(provider: .openAI, openAIAPIKey: "k", isPrivateMode: true) == nil)
        #expect(!TranscriberPrivacyLogic.showsExplanation(hovering: false, isFocused: true, keyboardNavigation: false))
        #expect(TranscriberPrivacyLogic.showsExplanation(hovering: false, isFocused: true, keyboardNavigation: true))
        #expect(TranscriberPrivacyLogic.showsExplanation(hovering: true, isFocused: false, keyboardNavigation: false))
        #expect(!TranscriberPrivacyLogic.showsExplanation(hovering: false, isFocused: false, keyboardNavigation: true))
    }

    @Test func privacyAnnouncesChange() {
        let on = TranscriberPrivacyLogic.announcement(isOn: true)
        let off = TranscriberPrivacyLogic.announcement(isOn: false)
        #expect(on != off)
        #expect(on.hasPrefix("Privacy on."))
        #expect(off.hasPrefix("Privacy off."))
        #expect(off.contains("Cotypist resumes"))
        let source = try? Self.source("app/native/sources/native-app/design-system/molecules/stats-line.swift")
        #expect(source?.contains("AccessibilityNotification.Announcement") == true)
    }

    @Test func emptyLibrarySpansPanesAndPrioritizesNewMeeting() {
        #expect(MeetingsEmptyCause.library.actions == [.create])
        #expect(MeetingsBottomEdge.newMeetingShortcut == TranscriberShortcut("n", .command))
        let source = try? Self.source("app/native/sources/native-app/meetings-view.swift")
        #expect(source?.contains("libraryEmptyState") == true)
        #expect(source?.contains("chrome.bar = emptyLibrary ? nil : content") == true)
    }
}

// MARK: - THE PAGE AT EVERY WIDTH
/// The Meetings page with the chrome its bar reads, so a test sees what the page and the bar offer
/// at one width and sends the keys as the key monitor does.
@MainActor
private final class MeetingsListPage {
    static let titles = ["Quillet weekly sync", "Brennix setup", "Halvik launch standup"]

    let chrome = MeetingsListChrome()
    let controller: TranscriberController
    let probe: RenderedViewProbe<AnyView>
    let store: DictationStore
    private let root: URL
    private(set) var ids: [Int64] = []

    /// The meetings are a day apart and listed newest first, in the order of `titles` and then of
    /// `older`.
    init(width: CGFloat, search: String? = nil, older: [String] = [], view: FolderBrowserViewMode? = nil,
         prepare: (TranscriberController) -> Void = { _ in }) throws {
        root = FileManager.default.temporaryDirectory
            .appendingPathComponent("meetings-list-page-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        store = DictationStore(databaseURL: root.appendingPathComponent("test.db"))
        try store.migrateIfNeeded()
        controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: root, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store, configStore: makeTestConfigStore())
        controller.updateConfig { $0.onboardingUseCase = OnboardingUseCase.meetings.rawValue }
        let now = Date()
        for (index, title) in Self.titles.enumerated() {
            let start = now.addingTimeInterval(-Double(index + 2) * 86_400)
            ids.append(try store.insertMeeting(
                title: title, calendarEventID: nil, startTime: start, endTime: start.addingTimeInterval(1_200),
                rawTranscript: "", formattedNotes: "## Notes\nCopy for \(title).", micAudioPath: nil, systemAudioPath: nil))
        }
        for (index, title) in older.enumerated() {
            let start = now.addingTimeInterval(-Double(index + Self.titles.count + 2) * 86_400)
            _ = try store.insertMeeting(
                title: title, calendarEventID: nil, startTime: start, endTime: start.addingTimeInterval(1_200),
                rawTranscript: "", formattedNotes: "", micAudioPath: nil, systemAudioPath: nil)
        }
        prepare(controller)
        controller.syncAppState()
        controller.openFolderBrowser(.all)
        probe = RenderedViewProbe(AnyView(
            MeetingsView(appState: controller.appState, controller: controller, chrome: chrome)
                .environment(\.transcriberPresetSearch, search)
                .environment(\.meetingsFolderBrowserRender, view.map { MeetingsFolderBrowserRenderState(view: $0) })
        ), width: width, height: 760)
    }

    func close() {
        probe.close()
        try? FileManager.default.removeItem(at: root)
    }

    func reaches(_ condition: () -> Bool) async -> Bool {
        for _ in 0..<150 {
            if condition() { return true }
            await probe.settle(2)
        }
        return condition()
    }

    /// Orders the probe window on screen, off every display, so a sheet can present over the page.
    func show() async {
        probe.window.setFrameOrigin(NSPoint(x: -10_000, y: -10_000))
        probe.window.makeKeyAndOrderFront(nil)
        await probe.settle(20)
    }

    /// What the sheet over the page says.
    var sheetText: [String] {
        guard let contentView = probe.window.attachedSheet?.contentView else { return [] }
        contentView.layoutSubtreeIfNeeded()
        return renderedText(contentView)
    }

    func count(_ text: String) -> Int { probe.nodes.filter { $0.label == text && $0.role == "AXButton" }.count }
    /// A page action is spoken by its title, so its help is what names it apart.
    func helped(_ text: String) -> Int { probe.nodes.filter { $0.help == text && $0.role == "AXButton" }.count }
    func shows(_ text: String) -> Bool { probe.strings.contains { $0.contains(text) } }

    /// The meeting row that opens with `title`, apart from a place row that only names it. A row
    /// that is a container is found by its title.
    func row(_ title: String) -> RenderedAccessibilityNode? {
        probe.nodes.first { $0.role == "AXButton" && ($0.label == title || $0.label?.hasPrefix("\(title), ") == true) }
    }

    /// Whether a node left light ink where it stands. A row held back as cut does not: it stays in
    /// the tree, at a strength that draws nothing.
    func draws(_ node: RenderedAccessibilityNode) -> Bool {
        guard let host = probe.window.contentView,
              let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return false }
        host.cacheDisplay(in: host.bounds, to: bitmap)
        var frame = host.convert(probe.window.convertFromScreen(node.frame), from: nil)
        if !host.isFlipped { frame.origin.y = host.bounds.height - frame.maxY }
        frame = frame.intersection(host.bounds)
        guard !frame.isNull else { return false }
        let scale = CGFloat(bitmap.pixelsWide) / host.bounds.width
        return (Int(frame.minY * scale)..<Int(frame.maxY * scale)).contains { y in
            (Int(frame.minX * scale)..<Int(frame.maxX * scale)).contains { x in
                (bitmap.colorAt(x: x, y: y)?.usingColorSpace(.sRGB)?.brightnessComponent ?? 0) > 0.5
            }
        }
    }

    var selectedRow: String? {
        // A row with faces is a container, so its title stands on one of its children; a row
        // without them combines its texts into one label that opens with the title. A place row
        // reads "Latest, <title>", which neither form matches.
        let texts = probe.nodes.filter(\.isSelected).flatMap { RenderedAccessibilityNode.all($0.node) }.flatMap(\.text)
        return Self.titles.first { title in
            texts.contains { $0 == title || $0.hasPrefix("\(title), ") || $0.hasPrefix("\(title) ") }
        }
    }

    @discardableResult
    func key(_ command: TranscriberListCommand) async -> Bool {
        func monitors(_ view: NSView) -> [TranscriberKeyMonitor.MonitorView] {
            ((view as? TranscriberKeyMonitor.MonitorView).map { [$0] } ?? []) + view.subviews.flatMap(monitors)
        }
        let used = monitors(probe.window.contentView!).contains {
            $0.configuration?.isActive == true && $0.configuration?.handler(command, .none) == true
        }
        await probe.settle(4)
        return used
    }

    /// No row is marked at rest, so a test that reads the mark first moves to the first row.
    func chooseFirstRow() async {
        #expect(await reaches { chrome.bar != nil && !chrome.meetingOrder.isEmpty })
        await key(.moveDown)
        #expect(await reaches { selectedRow == Self.titles[0] })
    }
}

private let moveHelp = "Move the selected meeting, Shift-Command-M"
private let askHelp = "Ask about these meetings, Command-J"

extension MeetingsAreaDesignTests {
    @Test("A search without a match keeps the main action in the bar, switched off")
    func noMatchKeepsTheMainAction() async throws {
        let page = try MeetingsListPage(width: 543, search: "Zorvanex")
        defer { page.close() }
        #expect(await page.reaches { page.chrome.bar?.primaryEnabled == false })
        #expect(page.chrome.bar?.primaryLabel == "Open meeting")
        #expect(page.chrome.bar?.secondaryEnabled == false)
    }

    @Test("In the Columns list of a 1120 window a row of three people draws a face and the count of two more")
    func aFaceAndTheCountInTheColumnsListAt1120() async throws {
        let page = try MeetingsListPage(width: rem(1_120 - DashboardWindowLayout.sidebarWidth - 1), view: .columns)
        defer { page.close() }
        // A scroll bar that always shows takes room from the row, and the Mac can switch its style while
        // the tests run. So the title is the longest one that calls for this step in the room there is.
        let list = MeetingsPaneWidths.resolve(pane: 1_120 - DashboardWindowLayout.sidebarWidth - 1).list
        let row = TranscriberInlineTableLayout.rowWidth(scrollWidth: list, margins: 0) - 2 * TranscriberPageGrid.listPlateInset
        func cuts(_ title: String, faceAndCount: Bool) -> Bool {
            MeetingsListLogic.cutsTitle(
                title, rowWidth: row, accessories: [.column("9:53", .time), .column("25m", .length)], people: 3,
                faceLimit: TranscriberAvatarStack.listFaces(width: list), faceAndCount: faceAndCount)
        }
        let words = "Zorvane quarterly planning"
        let title = try #require(words.indices.reversed().map { String(words[...$0]) }.first {
            cuts($0, faceAndCount: false) && !cuts($0, faceAndCount: true)
        })
        let start = Date().addingTimeInterval(-86_400)
        let id = try page.store.insertMeeting(
            title: title, calendarEventID: nil, startTime: start,
            endTime: start.addingTimeInterval(1_500), rawTranscript: "", formattedNotes: "", micAudioPath: nil,
            systemAudioPath: nil)
        for name in ["Avery Quinn", "Jordan Vale", "Sam Ortega"] {
            let address = name.lowercased().replacingOccurrences(of: " ", with: ".") + "@example.com"
            try page.store.attachMeetingParticipant(meetingID: id, participant: MeetingParticipantDraft(
                participantIdentifier: "email:\(address)", displayName: name, emailAddress: address))
        }
        page.controller.syncAppState()
        #expect(await page.reaches { page.probe.nodes.contains { $0.label == "2 more people" } })
    }

    /// The cue is hidden from VoiceOver, so no rendered node names it and this reads the source.
    @Test("The band and list that scroll as one page end in the fade and More below of the lists")
    func thePageThatScrollsAsOneCarriesTheCue() throws {
        let source = try Self.source("app/native/sources/native-app/meetings-view.swift")
        let start = try #require(source.range(of: "private func todayAndList("))
        let end = try #require(source.range(of: "private func browserList(", range: start.upperBound..<source.endIndex))
        let page = source[start.lowerBound..<end.lowerBound]
        #expect(page.contains("SidebarFadingScroll(surface: TranscriberTheme.backgroundBase,"))
        #expect(!page.contains("ScrollView(.vertical)"))
    }

    /// 620 points is the page of a 1225 window at 150 percent. The row is measured at 100 percent,
    /// where every part of it scales alike.
    @Test("A person and a date filter leave the sort its name on a 620 point page")
    func theSortKeepsItsNameBesideBothFilters() async throws {
        let page = try MeetingsListPage(width: rem(620))
        defer { page.close() }
        try page.store.attachMeetingParticipant(meetingID: page.ids[0], participant: MeetingParticipantDraft(
            participantIdentifier: "email:avery.quinn@example.com", displayName: "Avery Quinn",
            emailAddress: "avery.quinn@example.com"))
        page.controller.syncAppState()
        await page.show()
        let avatar = TranscriberAvatarStack.triggerID(meetingID: page.ids[0], index: 0)
        #expect(await page.reaches {
            TranscriberMenuTriggerRegistry.shared.open(matching: { $0 == avatar }, in: page.probe.window)
        })
        #expect(await page.reaches { TranscriberMenuPanelHost.shared.run(actionID: "with") })
        #expect(await page.reaches { page.probe.node(label: "Remove filter for Avery Quinn") != nil })
        #expect(await page.reaches {
            TranscriberMenuTriggerRegistry.shared.open(matching: { $0 == "statline.date-range" }, in: page.probe.window)
        })
        #expect(await page.reaches {
            TranscriberMenuPanelHost.shared.run(actionID: "date-\(MeetingBrowserFilter.lastWeek)")
        })
        await page.probe.settle(20)
        // The glyph alone is as wide as it is high and a little more. The word and its arrow are not.
        let sort = TranscriberSortChip.announcement(title: "Last meeting", ascending: false)
        let chip = try #require(page.probe.node(label: sort))
        #expect(chip.frame.width > rem(90), "the sort chip is \(chip.frame.width) points wide")
    }

    /// 1028 and 543 points are the pages of windows of 1225 and 740.
    @Test(arguments: [CGFloat(1028), 543]) func moveAndAskShowOnce(width: CGFloat) async throws {
        let page = try MeetingsListPage(width: width)
        defer { page.close() }
        await page.chooseFirstRow()
        #expect(await page.reaches { page.chrome.bar?.primaryLabel == "Open meeting" })
        let bar = try #require(page.chrome.bar)
        let isWide = width > 760
        #expect(page.helped(moveHelp) == (isWide ? 1 : 0))
        #expect(page.helped(askHelp) == (isWide ? 1 : 0))
        #expect(bar.secondaryLabel == (isWide ? nil : "Move"))
        #expect(bar.showsAsk == !isWide)
        #expect(await page.key(.shortcut(MeetingsBottomEdge.moveShortcut)))
        #expect(await page.reaches { page.shows("Move to folder") })
    }

    /// The open page steps through the meetings as the list showed them, a search included.
    @Test(arguments: [CGFloat(1028), 543]) func thePageLearnsTheOrderOfTheList(width: CGFloat) async throws {
        let page = try MeetingsListPage(width: width)
        defer { page.close() }
        #expect(await page.reaches { page.chrome.meetingOrder == page.ids })
        let searched = try MeetingsListPage(width: width, search: "Brennix")
        defer { searched.close() }
        #expect(await searched.reaches { searched.chrome.meetingOrder == [searched.ids[1]] })
    }

    @Test(arguments: [CGFloat(1028), 543]) func editPeopleOpensTheMeetingWithItsPeople(width: CGFloat) async throws {
        let page = try MeetingsListPage(width: width)
        defer { page.close() }
        await page.show()
        await page.chooseFirstRow()
        #expect(await page.key(.shortcut(MeetingDetailShortcuts.people)))
        #expect(await page.reaches { page.controller.appState.meetingsNavigationState == .document(page.ids[0]) })
        // The page that opens consumes the request and raises the people sheet of that meeting.
        #expect(await page.reaches { page.chrome.peopleRequest == nil })
        #expect(await page.reaches { page.sheetText.contains { $0.contains("Find participants") } })
    }

    /// Ask on the page, its row in Command-K and Command-J open one chat. The chat is a window, so
    /// this reads the source and opens none.
    @Test func askAndItsKeyOpenOneChat() async throws {
        let source = try Self.source("app/native/sources/native-app/meetings-view.swift")
        let start = try #require(source.range(of: "TranscriberPageAction(id: \"ask\""))
        let action = source[start.lowerBound...].prefix(500)
        #expect(action.contains("controller.showMeetingChatWindow()") && !action.contains("toggleChatPanel"))
        #expect(source.contains("if shortcut == MeetingsBottomEdge.askShortcut { controller.showMeetingChatWindow(); return true }"))
        let page = try MeetingsListPage(width: 543)
        defer { page.close() }
        #expect(await page.reaches { page.chrome.bar?.asksInWindow == true })
    }

    /// The narrow page answers the keys of the wide one, with the Actions panel closed and open.
    @Test(arguments: [CGFloat(1028), 700, 543]) func keysWorkAtEveryWidth(width: CGFloat) async throws {
        let page = try MeetingsListPage(width: width)
        defer { page.close() }
        await page.chooseFirstRow()
        #expect(await page.key(.moveDown))
        #expect(await page.reaches { page.selectedRow == MeetingsListPage.titles[1] })

        #expect(await page.key(.shortcut(MeetingsBottomEdge.actionsShortcut)))
        #expect(await page.reaches { page.shows("Rename…") })
        #expect(await page.key(.moveDown))
        // The arrow walked the panel, not the list under it.
        #expect(page.selectedRow == MeetingsListPage.titles[1])
        #expect(await page.key(.escape))
        #expect(await page.reaches { !page.shows("Rename…") })

        #expect(await page.key(.moveUp))
        #expect(await page.reaches { page.selectedRow == MeetingsListPage.titles[0] })
        #expect(await page.key(.activate))
        #expect(await page.reaches { page.controller.appState.meetingsNavigationState == .document(page.ids[0]) })
    }

    @Test(arguments: [CGFloat(1028), 543]) func escapeClosesTheChatThenTheSearch(width: CGFloat) async throws {
        let page = try MeetingsListPage(width: width, search: "Brennix")
        defer { page.close() }
        #expect(await page.reaches { page.selectedRow == MeetingsListPage.titles[1] })
        // The search narrows the meetings level; the places column keeps naming its own places.
        #expect(page.chrome.meetingOrder == [page.ids[1]])
        page.chrome.chatPanelOpen = true
        #expect(await page.key(.escape))
        #expect(!page.chrome.chatPanelOpen)
        #expect(page.chrome.meetingOrder == [page.ids[1]])
        #expect(await page.key(.escape))
        #expect(await page.reaches { page.shows(MeetingsListPage.titles[0]) })
    }

    /// The second match stands below the window before the search shortens the list, and its row
    /// has to be drawn once it moves up into sight.
    @Test func aSearchDrawsEveryRowItCounts() async throws {
        let older = (1...9).map { "Older sync \($0)" } + ["Fen-Karu launch retro"]
        let page = try MeetingsListPage(width: 1028, search: "launch", older: older, view: .columns)
        defer { page.close() }
        await page.show()
        let found = ["Halvik launch standup", "Fen-Karu launch retro"]
        #expect(await page.reaches { page.shows("2 meetings") })
        #expect(await page.reaches {
            found.allSatisfy { title in page.row(title).map { page.draws($0) } == true }
        })
    }

    @Test func aRowOfTheOpenFolderNamesThatFolderAlone() async throws {
        let page = try MeetingsListPage(width: 543)
        defer { page.close() }
        let parent = try #require(page.controller.createFolder(name: "Client projects"))
        let child = try #require(page.controller.createSubfolder(name: "Workshops", parentID: parent))
        page.controller.moveMeeting(id: page.ids[0], toFolder: child)
        let title = MeetingsListPage.titles[0]
        page.controller.openFolderBrowser(.folder(child))
        #expect(await page.reaches { page.row(title)?.label?.contains("Workshops") == true })
        #expect(page.row(title)?.label?.contains("Client projects") == false)
        // Outside the folder the narrow page has no folder column, so the row names the path.
        page.controller.openFolderBrowser(.all)
        #expect(await page.reaches { page.row(title)?.label?.contains("Client projects / Workshops") == true })
    }

    @Test func aNarrowSearchWithoutAMatchSaysSo() async throws {
        let page = try MeetingsListPage(width: 543, search: "Zorvane")
        defer { page.close() }
        #expect(await page.reaches { page.shows("No matches for “Zorvane”") })
        #expect(page.shows("Searched in All meetings."))
        #expect(!page.shows("Nothing selected"))
        #expect(page.probe.node(label: "Clear search")?.press() == true)
        #expect(await page.reaches { page.shows(MeetingsListPage.titles[0]) })
    }

    /// An empty list had the words of its cause beside a second empty pane.
    @Test(arguments: [CGFloat(1028), 760, 543]) func anEmptyListHasNoSecondEmptyPane(width: CGFloat) async throws {
        let page = try MeetingsListPage(width: width, search: "Zorvane")
        defer { page.close() }
        #expect(await page.reaches { page.shows("No matches for “Zorvane”") })
        #expect(!page.shows("Nothing selected"))
        #expect(page.count("Clear search") >= 1)
    }

    @Test(arguments: [CGFloat(1028), 760, 520]) func privacyAndDatesStandInTheSearchRow(width: CGFloat) async throws {
        let page = try MeetingsListPage(width: width) { $0.appState.privateMode = true }
        defer { page.close() }
        await page.chooseFirstRow()
        #expect(page.shows("Privacy mode"))
        #expect(page.shows("Date range"))
        // While Privacy is on the row stands its note; the full explanation hangs on the switch
        // as its help and shows on hover and keyboard focus, which the copy test pins.
        #expect(page.shows(TranscriberPrivacyLogic.note))
        #expect(page.probe.nodes.contains { ($0.help ?? "").contains(TranscriberPrivacyLogic.explanation) })
        #expect(!page.shows("avg WPM") && !page.shows("words dictated"))
    }

    /// A pane of 760 points leaves the list 320, and 1028 leaves it 416. In a list under 400
    /// points the length keeps its trailing column so the figures line up down the list, and the
    /// second line keeps the folder alone.
    @Test func aSmallListKeepsTheLengthInItsColumn() async throws {
        let small = try MeetingsListPage(width: 760)
        defer { small.close() }
        #expect(await small.reaches { small.shows("20m") })
        #expect(!small.shows("20m · Unfiled"))
        let wide = try MeetingsListPage(width: 1028)
        defer { wide.close() }
        await wide.chooseFirstRow()
        #expect(wide.shows("20m"))
        #expect(!wide.shows("20m · Unfiled"))
    }

    @Test func aRunningRecordingLeavesAnOlderOneInterrupted() async throws {
        let page = try MeetingsListPage(width: 1028)
        defer { page.close() }
        try page.store.updateMeetingStatus(id: page.ids[0], status: .recording)
        try page.store.updateMeetingStatus(id: page.ids[1], status: .recording)
        page.controller.syncAppState()
        page.controller.appState.isMeetingRecording = true
        page.controller.appState.activeMeetingCaptureID = page.ids[0]
        #expect(await page.reaches { page.shows("Recording") && page.shows("Interrupted") })
        await page.chooseFirstRow()
        #expect(await page.key(.moveDown))
        #expect(await page.reaches { page.selectedRow == MeetingsListPage.titles[1] })
        #expect(await page.key(.shortcut(MeetingsBottomEdge.actionsShortcut)))
        #expect(await page.reaches { page.shows("Rename…") })
        #expect(!page.shows("Stop recording") && !page.shows("Pause recording"))
    }

    @Test(arguments: [CGFloat(1028), 543]) func aStartingMeetingCanBeCancelledAtEveryWidth(width: CGFloat) async throws {
        let page = try MeetingsListPage(width: width)
        defer { page.close() }
        await page.chooseFirstRow()
        page.controller.appState.isMeetingStarting = true
        #expect(await page.reaches { page.shows(MeetingStartCopy.startingTitle) && page.count("Cancel") == 1 })
    }
}

extension TranscriberZoomGlobalTests {
    @Test("At 150 percent the narrow bar's Move is on for the selected meeting")
    func narrowBarMoveAtOneAndAHalf() async throws {
        setGlobalZoom(.percent150)
        defer { setGlobalZoom(.actualSize) }
        let page = try MeetingsListPage(width: 930)
        defer { page.close() }
        await page.chooseFirstRow()
        #expect(await page.reaches { page.chrome.bar?.secondaryEnabled == true })
        #expect(page.chrome.bar?.secondaryLabel == "Move")
    }

    @Test("At 200 percent the Meetings page keeps Privacy, the date range and the keys")
    func meetingsPageAtDoubleSize() async throws {
        setGlobalZoom(.percent200)
        defer { setGlobalZoom(.actualSize) }
        let page = try MeetingsListPage(width: 1028)
        defer { page.close() }
        await page.chooseFirstRow()
        #expect(page.shows("Privacy mode") && page.shows("Date range"))
        #expect(page.chrome.bar?.secondaryLabel == "Move")
        #expect(await page.key(.moveDown))
        #expect(await page.reaches { page.selectedRow == MeetingsListPage.titles[1] })
    }
}
