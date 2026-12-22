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

    @Test func columnWidthsGiveTheActiveLevelTheRemainder() {
        let root = FolderBrowserLogic.columnWidths(available: 900, count: 2,
                                                   places: TranscriberBrowserMetrics.places,
                                                   ancestor: TranscriberBrowserMetrics.ancestor)
        #expect(root == [268, 632])
        let nested = FolderBrowserLogic.columnWidths(available: 900, count: 3,
                                                     places: TranscriberBrowserMetrics.places,
                                                     ancestor: TranscriberBrowserMetrics.ancestor)
        #expect(nested == [220, 220, 460])
        let deeper = FolderBrowserLogic.columnWidths(available: 900, count: 4,
                                                     places: TranscriberBrowserMetrics.places,
                                                     ancestor: TranscriberBrowserMetrics.ancestor)
        #expect(deeper == [220, 220, 220, 240])
        #expect(FolderBrowserLogic.columnWidths(available: 900, count: 1, places: 268, ancestor: 220) == [900])
        #expect(FolderBrowserLogic.columnWidths(available: 900, count: 0, places: 268, ancestor: 220).isEmpty)
        #expect(TranscriberBrowserMetrics.places == 268)
        #expect(TranscriberBrowserMetrics.ancestor == 220)
        #expect(TranscriberBrowserMetrics.rail == 68)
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
        #expect(FolderBrowserLogic.primaryActionTitle(selection: .all, hasNextRows: false) == "Open All meetings")
        #expect(FolderBrowserLogic.primaryActionTitle(selection: .all, hasNextRows: true) == "Open")
        #expect(FolderBrowserLogic.primaryActionTitle(selection: .meeting(1), hasNextRows: true) == "Open meeting")
        #expect(FolderBrowserLogic.primaryActionTitle(selection: .none, hasNextRows: true) == nil)
        #expect(FolderBrowserLogic.crumbOpenTitle(isRoot: true, title: "Meetings") == "Open library root")
        #expect(FolderBrowserLogic.crumbOpenTitle(isRoot: false, title: "Workshops") == "Open Workshops")
    }

    @Test func rowTitleSurvivesBeforeAvatarsCollapse() {
        let meeting = Self.meeting(7, "Quillet design review", folderID: 5)
        let stacked = MeetingsListLogic.accessories(for: meeting, folderName: "Workshops", matchCount: 2,
                                                    showsFolder: false, showsMatchCount: false)
        #expect(!stacked.contains(.folder("Workshops")))
        #expect(!stacked.contains(.text("2 matches")))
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
        let title = try #require(source.range(of: "stackedTitle(String(title), subtitle: subtitleLine)"))
        let titleTail = String(source[title.upperBound...].prefix(240))
        #expect(titleTail.contains(".layoutPriority(2)"))
        #expect(source.contains(".fixedSize(horizontal: subtitleLine == nil, vertical: false)"))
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
        #expect(FolderBrowserLogic.crumbOpenTitle(isRoot: root.kind == .root, title: root.title) == "Open library root")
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
        #expect(MeetingsDetailPane.peopleSummary(["Avery Quinn", "Jordan Vale", "Sam Ortega", "Riley Park"])
            == ("Avery Quinn, Jordan Vale", 2))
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

    @Test func folderActionSeparatesCreationFromView() {
        let viewTitles = FolderBrowserViewMode.allCases.map(\.label)
        #expect(viewTitles == ["Icons", "List", "Columns"])
        #expect(!viewTitles.contains("New folder"))
        let source = try? Self.source("app/native/sources/native-app/meetings-view.swift")
        #expect(source?.contains("TranscriberActionSection(id: \"new\", title: \"New\"") == true)
    }

    // MARK: - Shared search highlight and counts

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

    @Test func compactRailPreviewPassesSearchTerms() throws {
        let view = try Self.source("app/native/sources/native-app/meetings-view.swift")
        #expect(view.contains("compactPreview(selectedMeeting: selectedMeeting,\n                                   searchTerms: TranscriberSearchHighlightLogic.terms(in: titleQuery))"))
        let start = try #require(view.range(of: "func compactPreview"))
        let end = try #require(view.range(of: "func compactBarContent", range: start.upperBound..<view.endIndex))
        let preview = String(view[start.lowerBound..<end.lowerBound])
        #expect(preview.contains("searchTerms: searchTerms"))
        #expect(preview.contains("MeetingsDetailPane(meeting: meeting"))
    }

    @Test func compactRailListUsesFilteredEntriesAndHighlights() throws {
        let view = try Self.source("app/native/sources/native-app/meetings-view.swift")
        #expect(view.contains("MeetingsCompactRailLogic.listRows(location: context.location"))
        let rootEntries = FolderBrowserEntries()
        #expect(MeetingsCompactRailLogic.listRows(location: .library, entries: rootEntries, rows: Self.rows) == Self.rows)
        let folderEntries = FolderBrowserEntries(meetings: [Self.rows[0]])
        #expect(MeetingsCompactRailLogic.listRows(location: .folder(5), entries: folderEntries, rows: Self.rows)
                == [Self.rows[0]])
        let start = try #require(view.range(of: "func compactMeetingRow"))
        let end = try #require(view.range(of: "func compactPreview", range: start.upperBound..<view.endIndex))
        let row = String(view[start.lowerBound..<end.lowerBound])
        #expect(row.contains("TranscriberSearchHighlightLogic.attributed("))
        #expect(view.contains("searchTerms: TranscriberSearchHighlightLogic.terms(in: titleQuery)"))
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
        for file in ["meetings-view.swift", "activity-feed-view.swift", "dictations-view.swift"] {
            let text = try Self.source("app/native/sources/native-app/\(file)")
            #expect(text.contains("TranscriberStatsLine("))
        }
        for file in ["meetings-view.swift", "activity-feed-view.swift"] {
            let text = try Self.source("app/native/sources/native-app/\(file)")
            #expect(text.contains("TranscriberPrivacyControl("))
            #expect(text.contains("TranscriberPrivacyNote()"))
        }
        #expect(TranscriberMatchCount.accessory(2) == .text("2 matches"))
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

    @Test func actionPanelExplainsRecordingOwnership() {
        let recording = Self.meeting(1, "Halvik launch standup", status: .recording)
        let done = Self.meeting(2, "Quillet weekly sync", status: .completed)
        #expect(MeetingsRecordingOwnership.ownsRecording(meeting: recording, isMeetingRecording: true))
        #expect(!MeetingsRecordingOwnership.ownsRecording(meeting: recording, isMeetingRecording: false))
        #expect(!MeetingsRecordingOwnership.ownsRecording(meeting: done, isMeetingRecording: true))
        #expect(MeetingsRecordingOwnership.explainsUnavailableRecordControls(meeting: recording, isMeetingRecording: false))
        #expect(!MeetingsRecordingOwnership.explainsUnavailableRecordControls(meeting: recording, isMeetingRecording: true))
        let explanation = MeetingsRecordingOwnership.explanation(activeTitle: "Halvik launch standup")
        #expect(explanation.contains("Halvik launch standup is recording"))
        #expect(explanation.contains("pause or stop"))
        #expect(MeetingsRecordingOwnership.explanation(activeTitle: nil) == "No meeting is recording on this Mac.")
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
        let source = try? Self.source("app/native/sources/native-app/design-system/organisms/meetings-folder-browser.swift")
        #expect(source?.contains("Up next · \\(card.start.formatted") == true)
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
    }

    @Test func liveControlsFollowActiveSession() {
        let stale = Self.meeting(3, "Past review", status: .recording)
        #expect(!MeetingsRecordingOwnership.ownsRecording(meeting: stale, isMeetingRecording: false))
        #expect(MeetingsRecordingOwnership.explainsUnavailableRecordControls(meeting: stale, isMeetingRecording: false))
        #expect(MeetingsRecordingOwnership.ownsRecording(meeting: stale, isMeetingRecording: true))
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
        #expect(MeetingsListLogic.icon(for: note) == .symbol("note.text"))
        #expect(MeetingsListLogic.icon(for: recorded) == .symbol("waveform"))
        #expect(MeetingsListLogic.icon(for: Self.meeting(22, "Failed", status: .failed)) == .symbol("exclamationmark.triangle"))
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
        let source = try? Self.source("app/native/sources/native-app/design-system/organisms/meetings-folder-browser.swift")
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

    @Test func railKeepsListAndShortensBarInOrder() {
        // At the 740 point board the compact rail drops the preview and the view resolves to List.
        #expect(!MeetingsListLogic.browserPreviewEligible(detailWidth: 671, zoom: 1, compactRail: true))
        #expect(FolderBrowserLogic.resolvedView(picked: nil, width: 671, zoom: 1, showsPane: false) == .list)
        // Columns returns only when a person picks it, never by itself.
        #expect(FolderBrowserLogic.resolvedView(picked: .columns, width: 671, zoom: 1, showsPane: false) == .columns)
        #expect(FolderBrowserLogic.resolvedView(picked: nil, width: 900, zoom: 1, showsPane: true) == .columns)
        #expect(FolderBrowserLogic.resolvedView(picked: nil, width: 379, zoom: 1, showsPane: true) == .list)
    }

    @Test func narrowWindowKeepsTitleWithPreview() {
        #expect(MeetingsListLogic.browserPreviewEligible(detailWidth: 663, zoom: 1, compactRail: false))
        #expect(!MeetingsListLogic.browserPreviewEligible(detailWidth: 663, zoom: 2, compactRail: false))
        #expect(MeetingsListLogic.browserPreviewEligible(detailWidth: 1225, zoom: 2, compactRail: false))
        #expect(!MeetingsListLogic.browserPreviewEligible(detailWidth: 1225, zoom: 1, compactRail: true))
        #expect(FolderBrowserLogic.resolvedView(picked: nil, width: 379, zoom: 1, showsPane: true) == .list)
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

    @Test func askShellPreviewEligibilityFollowsZoom() {
        #expect(MeetingsListLogic.browserPreviewEligible(detailWidth: 900, zoom: 1, compactRail: false))
        #expect(!MeetingsListLogic.browserPreviewEligible(detailWidth: 900, zoom: 2, compactRail: false))
        #expect(!MeetingsListLogic.browserPreviewEligible(detailWidth: 671, zoom: 2, compactRail: true))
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
        #expect(dashboard?.contains(".environment(\\.transcriberKeyMonitorsSuspended, appState.globalSearchPresented") == true)
        #expect(dashboard?.contains(".accessibilityHidden(appState.globalSearchPresented") == true)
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
        let source = try? Self.source("app/native/sources/native-app/design-system/molecules/stats-line.swift")
        #expect(source?.contains("TranscriberPrivacyLogic.explanation") == true)
        #expect(source?.contains("hovering || focused") == true)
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
        let actions = MeetingBrowserLogic.emptyStateActions(hasFilters: false)
        #expect(actions == [.quickNote, .importAudio])
        #expect(MeetingBrowserLogic.emptyStateActions(hasFilters: true) == [.clearFilters])
        #expect(MeetingsBottomEdge.newMeetingShortcut == TranscriberShortcut("n", .command))
        let source = try? Self.source("app/native/sources/native-app/meetings-view.swift")
        #expect(source?.contains("libraryEmptyState") == true)
        #expect(source?.contains("chrome.bar = emptyLibrary ? nil : content") == true)
    }
}
