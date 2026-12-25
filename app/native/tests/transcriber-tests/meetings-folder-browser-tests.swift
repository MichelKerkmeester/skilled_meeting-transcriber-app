// ───────────────────────────────────────────────────────────────
// MODULE: Meetings Folder Browser Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import SwiftUI
import TranscriberCore
import Testing
@testable import TranscriberApp

// MARK: - 1. HELPERS
private enum FolderFixture {
    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    /// 17 December 2026, 12:00 UTC.
    static var now: Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 17, hour: 12))!
    }

    static func date(day: Int, month: Int = 12, year: Int = 2026, hour: Int = 10, minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    static func iso(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.string(from: date)
    }

    static func row(_ id: Int64, _ title: String, start: Date, minutes: Double = 30, folderID: Int64?) -> FolderMeetingRow {
        FolderMeetingRow(id: id, title: title, startTime: iso(start), durationSeconds: minutes * 60, folderID: folderID)
    }

    static func folder(_ id: Int64, _ name: String, parentID: Int64? = nil) -> MeetingFolder {
        MeetingFolder(id: id, name: name, parentID: parentID, createdAt: "2026-12-01T09:00:00Z")
    }

    /// Two top-level folders with subfolders, one folder with no meetings of its own, and one
    /// meeting in no folder.
    static var folders: [MeetingFolder] {
        [
            folder(1, "Dailies"),
            folder(2, "D. Core", parentID: 1),
            folder(3, "D. Funnel", parentID: 1),
            folder(4, "Clients"),
            folder(5, "Northwind", parentID: 4),
            folder(6, "Archive"),
        ]
    }

    static var rows: [FolderMeetingRow] {
        [
            row(1, "Morning standup", start: date(day: 15, hour: 9), minutes: 20, folderID: 1),
            row(2, "Core sync", start: date(day: 17, hour: 10), minutes: 30, folderID: 2),
            row(3, "Core planning", start: date(day: 17, hour: 11), minutes: 40, folderID: 2),
            row(4, "Funnel review", start: date(day: 16, hour: 14), minutes: 25, folderID: 3),
            row(5, "Northwind kickoff", start: date(day: 1, hour: 16), minutes: 50, folderID: 5),
            row(6, "Old yearly retro", start: date(day: 1, month: 9, hour: 9), minutes: 60, folderID: 1),
            row(7, "Loose note", start: date(day: 16, hour: 17), minutes: 15, folderID: nil),
        ]
    }

    static var participants: [Int64: [String]] {
        [
            2: ["Avery Quinn", "Jordan Vale"],
            3: ["Jordan Vale", "Sam Ortega"],
            4: ["Sam Ortega"],
            5: ["Avery Quinn"],
            7: ["Riley Park"],
        ]
    }

    static func summaries(_ rows: [FolderMeetingRow] = rows, participants: [Int64: [String]] = participants,
                          folders: [MeetingFolder] = folders, now: Date = FolderFixture.now) -> [FolderSummary] {
        FolderSummaryLogic.summaries(meetings: rows, folders: folders, participants: participants,
                                     now: now, calendar: calendar)
    }
}

// MARK: - 2. SUMMARY TESTS
@Suite("Folder summaries")
struct FolderSummaryTests {
    @Test("A folder rolls up its subfolders' meetings, dates, durations and people")
    func rollsUpSubfolders() throws {
        let summaries = FolderFixture.summaries()
        #expect(summaries.count == FolderFixture.folders.count + 1)
        #expect(summaries.last?.id == nil)
        #expect(summaries.last?.name == "Unfiled")

        let dailies = try #require(FolderSummaryLogic.summary(for: 1, in: summaries))
        #expect(dailies.directCount == 2)
        #expect(dailies.count == 5)
        #expect(dailies.subfolderCount == 2)
        #expect(dailies.newestDate == FolderFixture.date(day: 17, hour: 11))
        #expect(dailies.totalDuration == (20 + 30 + 40 + 25 + 60) * 60)
        #expect(dailies.people == ["Jordan Vale", "Sam Ortega", "Avery Quinn"])
        #expect(dailies.newestMeetings.map(\.title) == ["Core planning", "Core sync", "Funnel review"])

        let clients = try #require(FolderSummaryLogic.summary(for: 4, in: summaries))
        #expect(clients.directCount == 0)
        #expect(clients.count == 1)
        #expect(clients.subfolderCount == 1)
        #expect(clients.newestDate == FolderFixture.date(day: 1, hour: 16))
        #expect(clients.newestMeetings.map(\.title) == ["Northwind kickoff"])

        let archive = try #require(FolderSummaryLogic.summary(for: 6, in: summaries))
        #expect(archive.isEmpty)
        #expect(archive.count == 0)
        #expect(archive.newestDate == nil)
        #expect(archive.newestMeetings.isEmpty)
        #expect(archive.totalDuration == 0)

        let unfiled = try #require(FolderSummaryLogic.summary(for: nil, in: summaries))
        #expect(unfiled.count == 1)
        #expect(unfiled.people == ["Riley Park"])
        #expect(unfiled.newestMeetings.map(\.title) == ["Loose note"])
    }

    @Test("A folder with no meetings of its own previews its subfolders' newest three")
    func folderWithoutOwnMeetingsTakesSubfolderPreviews() throws {
        let folders = [FolderFixture.folder(1, "Dailies"), FolderFixture.folder(2, "D. Core", parentID: 1)]
        let rows = [
            FolderFixture.row(1, "First", start: FolderFixture.date(day: 10), folderID: 2),
            FolderFixture.row(2, "Second", start: FolderFixture.date(day: 11), folderID: 2),
            FolderFixture.row(3, "Third", start: FolderFixture.date(day: 12), folderID: 2),
            FolderFixture.row(4, "Fourth", start: FolderFixture.date(day: 13), folderID: 2),
        ]
        let summaries = FolderSummaryLogic.summaries(meetings: rows, folders: folders, now: FolderFixture.now)
        let dailies = try #require(FolderSummaryLogic.summary(for: 1, in: summaries))
        #expect(dailies.directCount == 0)
        #expect(dailies.count == 4)
        #expect(dailies.newestMeetings.map(\.title) == ["Fourth", "Third", "Second"])
    }

    @Test("The timeline covers the last eight weeks and rolls up from subfolders")
    func timelineWindowIsEightWeeksAndRollsUp() throws {
        let rows = [
            FolderFixture.row(1, "At the edge", start: FolderFixture.now.addingTimeInterval(-55 * 86_400), folderID: 2),
            FolderFixture.row(2, "Too old", start: FolderFixture.now.addingTimeInterval(-57 * 86_400), folderID: 2),
            FolderFixture.row(3, "In the future", start: FolderFixture.now.addingTimeInterval(3_600), folderID: 2),
            FolderFixture.row(4, "Recent", start: FolderFixture.now.addingTimeInterval(-2 * 86_400), folderID: 3),
        ]
        let summaries = FolderFixture.summaries(rows, participants: [:], now: FolderFixture.now)
        let dailies = try #require(FolderSummaryLogic.summary(for: 1, in: summaries))
        #expect(dailies.recentMeetings.count == 2)
        #expect(dailies.recentMeetings.first?.start == FolderFixture.now.addingTimeInterval(-55 * 86_400))
        #expect(dailies.recentMeetings.last?.start == FolderFixture.now.addingTimeInterval(-2 * 86_400))
        #expect(dailies.timelineWindow.start == FolderFixture.now.addingTimeInterval(-56 * 86_400))
        #expect(dailies.timelineWindow.end == FolderFixture.now)
        #expect(FolderSummaryLogic.timelineDays == 56)
    }

    @Test("The newest bar is the latest meeting in any order, and the month marks centre on their visible part")
    func newestBarAndMonthMarks() throws {
        let spans = [
            FolderMeetingSpan(start: FolderFixture.date(day: 15), duration: 600),
            FolderMeetingSpan(start: FolderFixture.date(day: 2), duration: 600),
            FolderMeetingSpan(start: FolderFixture.date(day: 9), duration: 600),
        ]
        #expect(FolderSummaryLogic.newestSpanIndex(spans) == 0)
        #expect(FolderSummaryLogic.newestSpanIndex([]) == nil)

        let window = DateInterval(start: FolderFixture.now.addingTimeInterval(-56 * 86_400), end: FolderFixture.now)
        let marks = FolderSummaryLogic.monthMarks(window: window, calendar: FolderFixture.calendar,
                                                  locale: Locale(identifier: "en_US_POSIX"))
        #expect(marks.map(\.label) == ["Nov", "Dec"])
        // November lies wholly inside the window and December runs to the window's end.
        let november = try #require(marks.first?.fraction)
        let december = try #require(marks.last?.fraction)
        #expect(abs(november - 24.5 / 56) < 0.001)
        #expect(abs(december - 47.75 / 56) < 0.001)
        #expect(december < 1)
    }

    @Test("A meeting whose folder is gone counts as Unfiled, and people are counted once each")
    func orphanedMeetingAndDistinctPeople() throws {
        let folders = [FolderFixture.folder(1, "Clients")]
        let rows = [
            FolderFixture.row(1, "One", start: FolderFixture.date(day: 10), folderID: 999),
            FolderFixture.row(2, "Two", start: FolderFixture.date(day: 11), folderID: 1),
            FolderFixture.row(3, "Three", start: FolderFixture.date(day: 12), folderID: 1),
        ]
        let participants: [Int64: [String]] = [
            2: ["Avery Quinn", "Jordan Vale"],
            3: ["Avery Quinn", "  "],
        ]
        let summaries = FolderSummaryLogic.summaries(meetings: rows, folders: folders,
                                                     participants: participants, now: FolderFixture.now)
        let clients = try #require(FolderSummaryLogic.summary(for: 1, in: summaries))
        #expect(clients.people == ["Avery Quinn", "Jordan Vale"])
        let unfiled = try #require(FolderSummaryLogic.summary(for: nil, in: summaries))
        #expect(unfiled.count == 1)
        #expect(unfiled.newestMeetings.map(\.title) == ["One"])
    }

    @Test("All meetings has no folder id and is still not Unfiled, so its tile keeps a solid edge")
    func allMeetingsIsNotUnfiled() {
        let library = FolderSummaryLogic.librarySummary(meetings: [], now: FolderFixture.now)
        #expect(library.id == nil && !library.isUnfiled)
        let unfiled = FolderSummaryLogic.summaries(meetings: [], folders: [], participants: [:], now: FolderFixture.now)
            .first { $0.id == nil }
        #expect(unfiled?.isUnfiled == true)
    }
}

@Suite("Places column heading")
@MainActor
struct PlacesColumnHeadingTests {
    @Test("The root heading counts its folders, and no heading stands where no folder follows")
    func rootHeading() async throws {
        let filled = try TodayBandPage([.init(title: "Done", minutesAgo: 60)], location: .library, view: .columns) {
            _ = $0.createFolder(name: "Client projects")
        }
        defer { filled.close() }
        #expect(await filled.reaches { filled.labels.contains("Folders, 1") })

        let bare = try TodayBandPage([.init(title: "Done", minutesAgo: 60)], location: .library, view: .columns)
        defer { bare.close() }
        #expect(await bare.reaches { bare.labels.contains { $0.contains("Unfiled") } })
        #expect(!bare.labels.contains { $0 == "Folders" || $0.hasPrefix("Folders, ") })
    }
}

// MARK: - 3. SORTING, ENTRIES, PATH AND HISTORY
@Suite("Folder browser")
struct FolderBrowserTests {
    @Test("The folder column narrows with the page, and the preview gives way before the list does")
    func fluidPanes() {
        let fitting = TranscriberBrowserPanes.fitting
        // The page the board draws keeps both widths, and a grown preview keeps its own.
        #expect(fitting(1244, 268, 344) == TranscriberBrowserPanes(places: 268, preview: 344))
        #expect(fitting(1600, 268, 400) == TranscriberBrowserPanes(places: 268, preview: 400))
        #expect(fitting(1000, 220, 284) == TranscriberBrowserPanes(places: 220, preview: 300))
        // Between the narrow page and the compact form the list may give up points.
        #expect(fitting(800, 200, 243) == TranscriberBrowserPanes(places: 200, preview: 243))
        // On a narrow page the list keeps 400 and the preview goes, never the folder column.
        #expect(fitting(744, 200, 224) == TranscriberBrowserPanes(places: 200, preview: 0))
        #expect(fitting(744, 200, 0) == TranscriberBrowserPanes(places: 200, preview: 0))
    }

    @Test("Folder and document visits traverse both ways and branch")
    func meetingVisits() {
        var visits = DashboardVisits()
        let folder = DashboardVisit(tab: .meetings, location: .folder(4), page: .browser)
        let meeting = DashboardVisit(tab: .meetings, location: .folder(4), page: .document(3))
        visits.record(folder)
        visits.record(meeting)
        #expect(visits.step(forward: false) == folder)
        #expect(visits.step(forward: true) == meeting)
        _ = visits.step(forward: false)
        visits.record(DashboardVisit(tab: .people, location: .folder(4), page: .browser))
        #expect(visits.forward.isEmpty)
    }

    @Test("A step back across tabs records nothing and both stacks keep only real visits")
    func crossTabStepKeepsRealVisits() {
        var visits = DashboardVisits()
        let browser = DashboardVisit(tab: .meetings, location: .all, page: .browser)
        let document = DashboardVisit(tab: .meetings, location: .all, page: .document(3))
        let people = DashboardVisit(tab: .people, location: .all, page: .browser)
        visits.record(browser)
        visits.record(document)
        visits.record(people)
        // Stepping back from People to the meeting document moves the stacks exactly once.
        #expect(visits.step(forward: false) == document)
        // The view records whatever pageVisit it renders. The stepped-to visit is already the
        // current one, so that record changes nothing and both stacks keep only real visits.
        visits.record(document)
        #expect(visits.back == [browser])
        #expect(visits.forward == [people])
        // A second step back crosses to the Meetings browser the same way.
        #expect(visits.step(forward: false) == browser)
        visits.record(browser)
        #expect(visits.back.isEmpty)
        #expect(visits.forward == [people, document])
        // Forward walks the same real visits back in order.
        #expect(visits.step(forward: true) == document)
        visits.record(document)
        #expect(visits.step(forward: true) == people)
        visits.record(people)
        #expect(visits.back == [browser, document])
        #expect(visits.forward.isEmpty)
    }

    @Test("A page that is gone leaves the history, and no press lands where the person already is")
    func vanishedVisits() {
        let all = DashboardVisit(tab: .meetings, location: .all, page: .browser)
        let gone = DashboardVisit(tab: .meetings, location: .all, page: .document(3))
        let people = DashboardVisit(tab: .people, location: .folder(4), page: .document(3))
        let folder = DashboardVisit(tab: .meetings, location: .folder(4), page: .browser)
        let filed = DashboardVisit(tab: .meetings, location: .folder(4), page: .document(5))
        func drop(_ visits: inout DashboardVisits) {
            visits.keep { $0.surviving(goneMeetings: [3], goneFolders: [4]) }
        }
        // The open meeting is deleted: the list that follows is the visit before it, not a second one.
        var visits = DashboardVisits()
        for visit in [people, all, gone] { visits.record(visit) }
        drop(&visits)
        visits.record(all)
        // People keeps its place without the folder and the meeting behind it.
        #expect(visits.back == [DashboardVisit(tab: .people, location: .library, page: .browser)])
        // A deleted meeting between two visits of one list, and a deleted folder with a meeting that stays.
        visits = DashboardVisits()
        for visit in [all, gone, all, folder, filed, all] { visits.record(visit) }
        drop(&visits)
        #expect(visits.back == [all, DashboardVisit(tab: .meetings, location: .library, page: .document(5))])
        #expect(visits.step(forward: false) == DashboardVisit(tab: .meetings, location: .library, page: .document(5)))
        #expect(visits.step(forward: false) == all)
        #expect(visits.step(forward: false) == nil)
    }

    @Test("Back from a first page opens its start, and Forward returns")
    func backWithoutAnEarlierVisit() {
        let list = DashboardVisit(tab: .meetings, location: .all, page: .browser)
        let meeting = DashboardVisit(tab: .meetings, location: .all, page: .document(3))
        var visits = DashboardVisits()
        visits.record(meeting)
        #expect(visits.step(forward: true, start: list) == nil)
        #expect(visits.step(forward: false, start: list) == list)
        #expect(visits.back.isEmpty)
        #expect(visits.step(forward: true) == meeting)
    }

    @Test("A page step sets the visit's tab before the navigation calls, which leave the tab alone")
    func stepPageSetsTabBeforeNavigation() throws {
        let folder = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("sources/native-app")
        let controller = try String(contentsOf: folder.appendingPathComponent("controller.swift"), encoding: .utf8)
        let stepStart = try #require(controller.range(of: "func stepPage(forward: Bool)"))
        let stepEnd = try #require(controller.range(of: "\n    func ", range: stepStart.upperBound..<controller.endIndex))
        let step = String(controller[stepStart.lowerBound..<stepEnd.lowerBound])
        let tab = try #require(step.range(of: "appState.selectedTab = visit.tab"))
        let navigation = try #require(step.range(of: "switch visit.page"))
        #expect(tab.upperBound < navigation.lowerBound)
        #expect(step.contains("isSteppingPageHistory = true"))
        // Both navigation helpers guard their tab assignment, so a step never pulls the tab back.
        let tabGuard = "if !isSteppingPageHistory { appState.selectedTab = .meetings }"
        #expect(controller.components(separatedBy: tabGuard).count - 1 == 2)
    }

    private static let sortFolders: [FolderSummary] = [
        FolderSummary(id: 1, name: "Beta", directCount: 2, count: 2, subfolderCount: 0,
                      newestDate: FolderFixture.date(day: 10), totalDuration: 7_200,
                      people: ["A", "B"], newestMeetings: [], recentMeetings: [],
                      timelineWindow: DateInterval(start: FolderFixture.date(day: 1), duration: 60)),
        FolderSummary(id: 2, name: "alpha", directCount: 1, count: 5, subfolderCount: 2,
                      newestDate: FolderFixture.date(day: 16), totalDuration: 3_600,
                      people: ["A"], newestMeetings: [], recentMeetings: [],
                      timelineWindow: DateInterval(start: FolderFixture.date(day: 1), duration: 60)),
        FolderSummary(id: 3, name: "Gamma", directCount: 3, count: 3, subfolderCount: 0,
                      newestDate: nil, totalDuration: 0, people: [],
                      newestMeetings: [], recentMeetings: [],
                      timelineWindow: DateInterval(start: FolderFixture.date(day: 1), duration: 60)),
    ]

    @Test("Each sort key orders both ways, with empty folders last and ties broken by name")
    func sortsAllKeysBothWays() {
        #expect(FolderBrowserLogic.sorted(Self.sortFolders, by: FolderSort(key: .name, ascending: true)).map(\.name) == ["alpha", "Beta", "Gamma"])
        #expect(FolderBrowserLogic.sorted(Self.sortFolders, by: FolderSort(key: .name, ascending: false)).map(\.name) == ["Gamma", "Beta", "alpha"])
        #expect(FolderBrowserLogic.sorted(Self.sortFolders, by: FolderSort(key: .lastMeeting, ascending: false)).map(\.name) == ["alpha", "Beta", "Gamma"])
        #expect(FolderBrowserLogic.sorted(Self.sortFolders, by: FolderSort(key: .lastMeeting, ascending: true)).map(\.name) == ["Beta", "alpha", "Gamma"])
        #expect(FolderBrowserLogic.sorted(Self.sortFolders, by: FolderSort(key: .meetingCount, ascending: false)).map(\.name) == ["alpha", "Gamma", "Beta"])
        #expect(FolderBrowserLogic.sorted(Self.sortFolders, by: FolderSort(key: .meetingCount, ascending: true)).map(\.name) == ["Beta", "Gamma", "alpha"])
        #expect(FolderBrowserLogic.sorted(Self.sortFolders, by: FolderSort(key: .recordedTime, ascending: false)).map(\.name) == ["Beta", "alpha", "Gamma"])
        #expect(FolderBrowserLogic.sorted(Self.sortFolders, by: FolderSort(key: .people, ascending: false)).map(\.name) == ["Beta", "alpha", "Gamma"])
        #expect(FolderBrowserLogic.sorted(Self.sortFolders, by: FolderSort(key: .people, ascending: true)).map(\.name) == ["Gamma", "alpha", "Beta"])
    }

    @Test("A header click on the same key reverses it and another key starts in its own first direction")
    func headerClicks() {
        let current = FolderSort(key: .lastMeeting, ascending: false)
        #expect(FolderBrowserLogic.headerClick(.lastMeeting, current: current) == FolderSort(key: .lastMeeting, ascending: true))
        #expect(FolderBrowserLogic.headerClick(.name, current: current) == FolderSort(key: .name, ascending: true))
        #expect(FolderBrowserLogic.headerClick(.meetingCount, current: current) == FolderSort(key: .meetingCount, ascending: false))
        #expect(FolderBrowserLogic.headerClick(nil, current: current) == current)
        #expect(FolderSortKey.name.defaultAscending)
        #expect(!FolderSortKey.lastMeeting.defaultAscending)
    }

    @Test("The list columns map to the five sort keys and Latest does not sort")
    func listColumns() {
        #expect(FolderBrowserLogic.listColumns.count == 6)
        #expect(FolderBrowserLogic.listColumns.map(\.title) == ["Name", "Latest", "Last meeting", "Meetings", "Recorded", "People"])
        #expect(FolderBrowserLogic.listColumns.first { $0.key == .latest }?.isSortable == false)
        #expect(FolderBrowserLogic.listColumns.first { $0.key == .lastMeeting }?.sortStyle == .date)
        #expect(FolderListColumn.allCases.compactMap(\.sortKey).count == 5)
        // The head and every value of a figure column share one trailing edge.
        #expect(FolderBrowserLogic.listColumns.filter(\.alignsTrailing).map(\.key) == [.meetings, .recorded, .people])
    }

    @Test("At the root, entries are the top-level folders, pinned scopes first and no meetings")
    func rootEntries() {
        let summaries = FolderFixture.summaries()
        let entries = FolderBrowserLogic.entries(location: .library, folders: FolderFixture.folders,
                                                 summaries: summaries, meetings: FolderFixture.rows,
                                                 sort: FolderSort(key: .lastMeeting, ascending: false))
        #expect(entries.folders.map(\.name) == ["Dailies", "Clients", "Archive"])
        #expect(entries.unfiled?.count == 1)
        #expect(entries.meetings.isEmpty)
        #expect(entries.items.prefix(2) == [.all, .unfiled])
        #expect(entries.items[2] == .folder(1))
    }

    @Test("Inside a folder, entries hold its subfolders and its direct meetings, narrowed by the search")
    func folderEntries() {
        let summaries = FolderFixture.summaries()
        let dailies = FolderBrowserLogic.entries(location: .folder(1), folders: FolderFixture.folders,
                                                 summaries: summaries, meetings: FolderFixture.rows,
                                                 sort: FolderSort(key: .name, ascending: true))
        #expect(dailies.folders.map(\.name) == ["D. Core", "D. Funnel"])
        #expect(dailies.unfiled == nil)
        #expect(dailies.meetings.map(\.title) == ["Morning standup", "Old yearly retro"])

        let searched = FolderBrowserLogic.entries(location: .folder(1), folders: FolderFixture.folders,
                                                  summaries: summaries, meetings: FolderFixture.rows,
                                                  query: "morning", sort: FolderSort.default)
        #expect(searched.folders.count == 2)
        #expect(searched.meetings.map(\.title) == ["Morning standup"])

        let unfiled = FolderBrowserLogic.entries(location: .unfiled, folders: FolderFixture.folders,
                                                 summaries: summaries, meetings: FolderFixture.rows,
                                                 sort: FolderSort.default)
        #expect(unfiled.folders.isEmpty)
        #expect(unfiled.meetings.map(\.title) == ["Loose note"])
    }

    @Test("Meetings follow the sort key where it means something and stay newest first otherwise")
    func meetingSorts() {
        let rows = [
            FolderFixture.row(1, "Beta", start: FolderFixture.date(day: 10), minutes: 60, folderID: 1),
            FolderFixture.row(2, "alpha", start: FolderFixture.date(day: 12), minutes: 20, folderID: 1),
            FolderFixture.row(3, "Gamma", start: FolderFixture.date(day: 11), minutes: 40, folderID: 1),
        ]
        #expect(FolderBrowserLogic.sortedMeetings(rows, by: FolderSort(key: .lastMeeting, ascending: false)).map(\.title) == ["alpha", "Gamma", "Beta"])
        #expect(FolderBrowserLogic.sortedMeetings(rows, by: FolderSort(key: .lastMeeting, ascending: true)).map(\.title) == ["Beta", "Gamma", "alpha"])
        #expect(FolderBrowserLogic.sortedMeetings(rows, by: FolderSort(key: .name, ascending: true)).map(\.title) == ["alpha", "Beta", "Gamma"])
        #expect(FolderBrowserLogic.sortedMeetings(rows, by: FolderSort(key: .recordedTime, ascending: false)).map(\.title) == ["Beta", "Gamma", "alpha"])
        #expect(FolderBrowserLogic.sortedMeetings(rows, by: FolderSort(key: .recordedTime, ascending: true)).map(\.title) == ["alpha", "Gamma", "Beta"])
        #expect(FolderBrowserLogic.sortedMeetings(rows, by: FolderSort(key: .meetingCount, ascending: false)).map(\.title) == ["alpha", "Gamma", "Beta"])
    }

    @Test("The path bar is the browsed path followed by the selected item, and each folder part has a menu")
    func pathBarAndMenus() {
        let summaries = FolderFixture.summaries()
        let crumbs = FolderBrowserLogic.crumbs(location: .library, selection: .folder(4),
                                               folders: FolderFixture.folders, summaries: summaries,
                                               meetings: FolderFixture.rows)
        #expect(crumbs.map(\.title) == ["Meetings", "Clients"])
        #expect(crumbs.map(\.isLocation) == [true, false])
        #expect(crumbs[0].hasMenu)
        #expect(crumbs[1].hasMenu)

        let inside = FolderBrowserLogic.crumbs(location: .folder(5), selection: .meeting(5),
                                               folders: FolderFixture.folders, summaries: summaries,
                                               meetings: FolderFixture.rows)
        #expect(inside.map(\.title) == ["Meetings", "Clients", "Northwind", "Northwind kickoff"])
        #expect(inside.last?.hasMenu == false)
        #expect(inside[1].hasMenu)

        let noDuplicate = FolderBrowserLogic.crumbs(location: .folder(4), selection: .folder(4),
                                                    folders: FolderFixture.folders, summaries: summaries,
                                                    meetings: FolderFixture.rows)
        #expect(noDuplicate.map(\.title) == ["Meetings", "Clients"])

        // A folder with no folders in it has nothing to list, so its part carries no menu.
        let leaf = FolderBrowserLogic.crumbs(location: .folder(5), selection: nil,
                                             folders: FolderFixture.folders, summaries: summaries,
                                             meetings: FolderFixture.rows)
        #expect(leaf.map(\.hasMenu) == [true, true, false])

        let rootMenu = FolderBrowserLogic.menuChoices(for: crumbs[0], location: .library,
                                                      folders: FolderFixture.folders, summaries: summaries)
        #expect(rootMenu.map(\.title) == ["All meetings", "Unfiled", "Dailies", "Clients", "Archive"])
        #expect(rootMenu.allSatisfy { !$0.isChosen })
        #expect(rootMenu[1].location == .unfiled)

        let clientsMenu = FolderBrowserLogic.menuChoices(for: inside[1], location: .folder(5),
                                                         folders: FolderFixture.folders, summaries: summaries)
        #expect(clientsMenu.map(\.title) == ["Northwind"])
        #expect(clientsMenu.first?.isChosen == true)

        let archiveCrumb = FolderBrowserCrumb(kind: .folder(6), title: "Archive", symbol: "folder",
                                              isLocation: true, hasMenu: false)
        let archiveMenu = FolderBrowserLogic.menuChoices(for: archiveCrumb, location: .folder(6),
                                                         folders: FolderFixture.folders, summaries: summaries)
        #expect(archiveMenu.isEmpty)
    }

    @Test("A subfolder selected in the outline brings every folder between it and the browsed level onto the path")
    func nestedSelectionPath() {
        let summaries = FolderFixture.summaries()
        let nested = FolderBrowserLogic.crumbs(location: .library, selection: .folder(5),
                                               folders: FolderFixture.folders, summaries: summaries,
                                               meetings: FolderFixture.rows)
        #expect(nested.map(\.title) == ["Meetings", "Clients", "Northwind"])
        #expect(nested.map(\.isLocation) == [true, false, false])
        #expect(nested[1].hasMenu)
        #expect(!nested[2].hasMenu)
    }

    @Test("Every part before the last one is a link, and the last one only when it is a folder still to open")
    func partDestinations() {
        func destinations(_ location: MeetingsFolderLocation, _ selection: FolderBrowserItem?) -> [MeetingsFolderLocation?] {
            let crumbs = FolderBrowserLogic.crumbs(location: location, selection: selection, folders: FolderFixture.folders,
                                                   summaries: FolderFixture.summaries(), meetings: FolderFixture.rows)
            return crumbs.enumerated().map { $1.destination(isLast: $0 == crumbs.count - 1) }
        }
        #expect(destinations(.library, .all) == [nil])
        #expect(destinations(.all, .meeting(5)) == [.library, .all, nil])
        #expect(destinations(.all, nil) == [.library, nil])
        #expect(destinations(.unfiled, nil) == [.library, nil])
        #expect(destinations(.library, .unfiled) == [.library, .unfiled])
        #expect(destinations(.library, .folder(5)) == [.library, .folder(4), .folder(5)])
        #expect(destinations(.folder(5), .meeting(5)) == [.library, .folder(4), .folder(5), nil])
    }

    @Test("An opened meeting's path has one part for each folder above it")
    func documentPath() {
        let nested = FolderBrowserLogic.documentCrumbs(meetingID: 5, title: "Northwind kickoff", folderID: 5,
                                                       folders: FolderFixture.folders)
        #expect(nested.map(\.title) == ["Meetings", "Clients", "Northwind", "Northwind kickoff"])
        #expect(nested.map(\.place) == [.library, .folder(4), .folder(5), nil])
        let loose = FolderBrowserLogic.documentCrumbs(meetingID: 6, title: "Loose note", folderID: nil,
                                                      folders: FolderFixture.folders)
        #expect(loose.map(\.title) == ["Meetings", "Loose note"])
    }

    @Test("A focused path keeps the keys that press it and leaves the page the rest")
    func pathKeys() {
        for command in [TranscriberListCommand.activate, .moveDown, .moveUp, .shortcut(TranscriberShortcut(" "))] {
            #expect(FolderBrowserLogic.pathKeeps(command))
        }
        #expect(!FolderBrowserLogic.pathKeeps(.escape))
        #expect(!FolderBrowserLogic.pathKeeps(.shortcut(MeetingsBottomEdge.actionsShortcut)))
        #expect(!FolderBrowserLogic.pathKeeps(.shortcut(FolderBrowserLogic.backShortcut)))
    }

    @Test("The list view walks its visible outline rows, the other views the level's own items")
    func visibleItemsFollowView() {
        let summaries = FolderFixture.summaries()
        let entries = FolderBrowserLogic.entries(location: .library, folders: FolderFixture.folders,
                                                 summaries: summaries, meetings: FolderFixture.rows,
                                                 sort: FolderSort(key: .name, ascending: true))
        let rows = FolderBrowserLogic.listRows(entries: entries, folders: FolderFixture.folders,
                                               summaries: summaries, expanded: [4],
                                               sort: FolderSort(key: .name, ascending: true))
        let list = FolderBrowserLogic.visibleItems(view: .list, entries: entries, rows: rows)
        #expect(list.contains(.folder(5)))
        #expect(list.firstIndex(of: .folder(5)) == list.firstIndex(of: .folder(4)).map { $0 + 1 })
        #expect(FolderBrowserLogic.visibleItems(view: .icons, entries: entries, rows: rows) == entries.items)
        #expect(FolderBrowserLogic.visibleItems(view: .columns, entries: entries, rows: rows) == entries.items)
        #expect(!entries.items.contains(.folder(5)))
    }

    @Test("Miller columns share the room evenly between a floor and a ceiling")
    func millerColumnWidth() {
        #expect(FolderBrowserLogic.columnWidth(available: 701, count: 2, minimum: 220, maximum: 330) == 330)
        #expect(FolderBrowserLogic.columnWidth(available: 692, count: 3, minimum: 220, maximum: 330) == 230)
        #expect(FolderBrowserLogic.columnWidth(available: 500, count: 4, minimum: 220, maximum: 330) == 220)
        #expect(FolderBrowserLogic.columnWidth(available: 0, count: 0, minimum: 220, maximum: 330) == 220)
    }

    @Test("Column view shows one column per level from the top down to the browsed folder")
    func millerColumns() {
        let summaries = FolderFixture.summaries()
        let columns = FolderBrowserLogic.columns(location: .folder(5), folders: FolderFixture.folders,
                                                 summaries: summaries, meetings: FolderFixture.rows,
                                                 sort: FolderSort.default)
        #expect(columns.map(\.title) == ["Meetings", "Clients", "Northwind"])
        #expect(columns[0].entries.folders.map(\.name) == ["Dailies", "Clients", "Archive"])
        #expect(columns[1].entries.folders.map(\.name) == ["Northwind"])
        #expect(columns[2].entries.meetings.map(\.title) == ["Northwind kickoff"])

        let root = FolderBrowserLogic.columns(location: .library, folders: FolderFixture.folders,
                                              summaries: summaries, meetings: FolderFixture.rows,
                                              sort: FolderSort.default)
        #expect(root.count == 1)

        let unfiled = FolderBrowserLogic.columns(location: .unfiled, folders: FolderFixture.folders,
                                                 summaries: summaries, meetings: FolderFixture.rows,
                                                 sort: FolderSort.default)
        #expect(unfiled.map(\.title) == ["Meetings", "Unfiled"])
        #expect(unfiled[1].entries.meetings.map(\.title) == ["Loose note"])
    }

    @Test("History pushes the place left behind, back and forward walk it, and a new move drops forward")
    func history() {
        var history = FolderBrowserHistory()
        #expect(!history.canGoBack && !history.canGoForward)
        history.go(to: .folder(1))
        history.go(to: .folder(2))
        #expect(history.back == [.all, .folder(1)])
        #expect(history.location == .folder(2))
        history.goBack()
        #expect(history.location == .folder(1))
        #expect(history.canGoForward)
        history.goForward()
        #expect(history.location == .folder(2))
        history.goBack()
        history.go(to: .unfiled)
        #expect(history.location == .unfiled)
        #expect(history.forward.isEmpty)
        history.go(to: .unfiled)
        #expect(history.back.count == 2)
    }

    @Test("Enclosing walks up the folder tree to the library root")
    func enclosing() {
        #expect(FolderBrowserLogic.enclosing(of: .library, folders: FolderFixture.folders) == nil)
        #expect(FolderBrowserLogic.enclosing(of: .folder(5), folders: FolderFixture.folders) == .folder(4))
        #expect(FolderBrowserLogic.enclosing(of: .folder(4), folders: FolderFixture.folders) == .library)
        #expect(FolderBrowserLogic.enclosing(of: .unfiled, folders: FolderFixture.folders) == .library)
    }

    @Test("View, sort and icon size are remembered per folder, with Use as defaults resetting the rest")
    func perFolderMemory() {
        var store = FolderBrowserStore()
        #expect(MeetingsFolderBrowserMemory.settings(for: .library, in: store) == FolderBrowserSettings())
        store = MeetingsFolderBrowserMemory.updating(store, location: .folder(1)) { $0.view = .list }
        store = MeetingsFolderBrowserMemory.updating(store, location: .folder(1)) { $0.sort = FolderSort(key: .name, ascending: true) }
        #expect(MeetingsFolderBrowserMemory.settings(for: .folder(1), in: store).view == .list)
        #expect(MeetingsFolderBrowserMemory.settings(for: .folder(1), in: store).sort == FolderSort(key: .name, ascending: true))
        #expect(MeetingsFolderBrowserMemory.settings(for: .folder(2), in: store) == FolderBrowserSettings())
        #expect(MeetingsFolderBrowserMemory.settings(for: .library, in: store) == FolderBrowserSettings())

        let used = MeetingsFolderBrowserMemory.usingAsDefaults(store, location: .folder(1))
        #expect(used.defaults.view == .list)
        #expect(used.defaults.sort == FolderSort(key: .name, ascending: true))
        #expect(used.folders.isEmpty)
        #expect(MeetingsFolderBrowserMemory.settings(for: .folder(2), in: used).view == .list)

        let encoded = MeetingsFolderBrowserMemory.encode(store)
        #expect(MeetingsFolderBrowserMemory.decode(encoded) == store)
        #expect(MeetingsFolderBrowserMemory.decode("not json") == FolderBrowserStore())
        #expect(MeetingsFolderBrowserMemory.decode("") == FolderBrowserStore())
        #expect(MeetingsFolderBrowserMemory.key(for: .library) == "library")
        #expect(MeetingsFolderBrowserMemory.key(for: .unfiled) == "unfiled")
        #expect(MeetingsFolderBrowserMemory.key(for: .folder(7)) == "folder-7")
    }

    @Test("The three views cycle, and Control-Command-1, 2 and 3 switch them")
    func viewModes() {
        #expect(FolderBrowserViewMode.allCases == [.icons, .list, .columns])
        #expect(FolderBrowserViewMode.icons.toggled == .list)
        #expect(FolderBrowserViewMode.list.toggled == .columns)
        #expect(FolderBrowserViewMode.columns.toggled == .icons)
        #expect(FolderBrowserViewMode.icons.shortcut == TranscriberShortcut("1", [.control, .command]))
        #expect(FolderBrowserViewMode.list.shortcut == TranscriberShortcut("2", [.control, .command]))
        #expect(FolderBrowserViewMode.columns.shortcut == TranscriberShortcut("3", [.control, .command]))
        #expect(FolderBrowserLogic.backShortcut == TranscriberShortcut("[", .command))
        #expect(FolderBrowserLogic.forwardShortcut == TranscriberShortcut("]", .command))
        #expect(FolderBrowserLogic.enclosingShortcut == TranscriberShortcut(key: .upArrow, .command))
    }

    @Test("The three icon sizes and the tile tiers sit on the 64 and 120 point boundaries")
    func iconSizesAndTiers() {
        #expect(FolderIconSize.small.width == 48)
        #expect(FolderIconSize.medium.width == 96)
        #expect(FolderIconSize.large.width == 144)
        #expect(FolderIconSize.small.next == .medium)
        #expect(FolderIconSize.large.previous == .medium)
        #expect(FolderTileTier(unzoomedWidth: 48) == .small)
        #expect(FolderTileTier(unzoomedWidth: 63.9) == .small)
        #expect(FolderTileTier(unzoomedWidth: 64) == .medium)
        #expect(FolderTileTier(unzoomedWidth: 119.9) == .medium)
        #expect(FolderTileTier(unzoomedWidth: 120) == .large)
        #expect(FolderTileTier(unzoomedWidth: 144) == .large)
    }

    @Test("Records, counts and labels read the way the tiles, columns and pane show them")
    func labels() {
        #expect(FolderBrowserLogic.recordedLabel(55 * 60) == "55m")
        #expect(FolderBrowserLogic.recordedLabel(22 * 3_600 + 47 * 60) == "22h 47m")
        #expect(FolderBrowserLogic.recordedLabel(3_600) == "1h")
        #expect(FolderBrowserLogic.recordedLabel(0) == nil)
        #expect(FolderBrowserLogic.countLabel(1) == "1 meeting")
        #expect(FolderBrowserLogic.countLabel(38) == "38 meetings")
        let summaries = FolderFixture.summaries()
        let dailies = FolderSummaryLogic.summary(for: 1, in: summaries)!
        let archive = FolderSummaryLogic.summary(for: 6, in: summaries)!
        let unfiled = FolderSummaryLogic.summary(for: nil, in: summaries)!
        #expect(FolderBrowserLogic.tileInfoLabel(dailies) == "5 meetings")
        #expect(FolderBrowserLogic.tileInfoLabel(archive) == "0 meetings")
        #expect(FolderBrowserLogic.tileAccessibilityLabel(archive, now: FolderFixture.now, calendar: FolderFixture.calendar) == "Archive, Empty folder")
        #expect(FolderBrowserLogic.tileAccessibilityLabel(dailies, now: FolderFixture.now, calendar: FolderFixture.calendar).hasPrefix("Dailies folder, 5 meetings, last meeting Today"))
        #expect(FolderBrowserLogic.shortDate(FolderFixture.date(day: 17), now: FolderFixture.now, calendar: FolderFixture.calendar,
                                             locale: Locale(identifier: "en_150"), timeZone: TimeZone(identifier: "UTC")!) == "Today")
        #expect(FolderBrowserLogic.shortDate(FolderFixture.date(day: 16), now: FolderFixture.now, calendar: FolderFixture.calendar,
                                             locale: Locale(identifier: "en_150"), timeZone: TimeZone(identifier: "UTC")!) == "Yesterday")
        let past = FolderBrowserLogic.shortDate(FolderFixture.date(day: 15), now: FolderFixture.now, calendar: FolderFixture.calendar,
                                                locale: Locale(identifier: "en_150"), timeZone: TimeZone(identifier: "UTC")!)
        #expect(past.contains("15") && past.contains("Dec"))
        #expect(FolderBrowserLogic.latestLabel(archive, now: FolderFixture.now, calendar: FolderFixture.calendar) == "No meetings")
        #expect(FolderBrowserLogic.latestLabel(unfiled, now: FolderFixture.now, calendar: FolderFixture.calendar).hasPrefix("Loose note, "))
        #expect(FolderBrowserLogic.locationMeta(location: .library, summaries: summaries, folders: FolderFixture.folders, totalMeetings: 7) == "3 folders, 7 meetings")
        #expect(FolderBrowserLogic.locationMeta(location: .folder(1), summaries: summaries, folders: FolderFixture.folders, totalMeetings: 7) == "2 folders, 2 directly in Dailies, 5 in all")
        #expect(FolderBrowserLogic.locationMeta(location: .unfiled, summaries: summaries, folders: FolderFixture.folders, totalMeetings: 7) == "1 meeting")
        #expect(FolderBrowserLogic.locationDetail(location: .folder(4), summaries: summaries, folders: FolderFixture.folders, totalMeetings: 7) == "1 meeting, 50m")
        #expect(FolderBrowserLogic.locationDetail(location: .folder(6), summaries: summaries, folders: FolderFixture.folders, totalMeetings: 7) == "Empty")
    }

    @Test("The list view folds subfolders open under their parent, folders first and pinned scopes first")
    func listRows() {
        let summaries = FolderFixture.summaries()
        let entries = FolderBrowserLogic.entries(location: .library, folders: FolderFixture.folders,
                                                 summaries: summaries, meetings: FolderFixture.rows,
                                                 sort: FolderSort.default)
        let collapsed = FolderBrowserLogic.listRows(entries: entries, folders: FolderFixture.folders,
                                                    summaries: summaries, expanded: [], sort: .default)
        #expect(collapsed.map(\.item) == [.all, .unfiled, .folder(1), .folder(4), .folder(6)])
        #expect(collapsed.allSatisfy { $0.depth == 0 })
        #expect(collapsed.map(\.hasChildren) == [false, false, true, true, false])

        let expanded = FolderBrowserLogic.listRows(entries: entries, folders: FolderFixture.folders,
                                                   summaries: summaries, expanded: [1], sort: FolderSort(key: .name, ascending: true))
        #expect(expanded.map(\.item) == [.all, .unfiled, .folder(1), .folder(2), .folder(3), .folder(4), .folder(6)])
        #expect(expanded.map(\.depth) == [0, 0, 0, 1, 1, 0, 0])
        #expect(expanded[3].isExpanded == false)

        let inside = FolderBrowserLogic.entries(location: .folder(1), folders: FolderFixture.folders,
                                                summaries: summaries, meetings: FolderFixture.rows,
                                                sort: FolderSort.default)
        let rows = FolderBrowserLogic.listRows(entries: inside, folders: FolderFixture.folders,
                                               summaries: summaries, expanded: [], sort: .default)
        #expect(rows.map(\.item) == [.folder(2), .folder(3), .meeting(1), .meeting(6)])
    }

    @Test("Search narrows only the meetings, and an empty match reads as a search miss")
    func searchEmpty() {
        let summaries = FolderFixture.summaries()
        let entries = FolderBrowserLogic.entries(location: .folder(1), folders: FolderFixture.folders,
                                                 summaries: summaries, meetings: FolderFixture.rows,
                                                 query: "zzz", sort: .default)
        #expect(entries.meetings.isEmpty)
        #expect(!entries.folders.isEmpty)
        #expect(!FolderBrowserLogic.searchEmpty(location: .folder(1), entries: entries, query: "zzz"))
        let empty = FolderBrowserLogic.entries(location: .folder(6), folders: FolderFixture.folders,
                                               summaries: summaries, meetings: FolderFixture.rows, sort: .default)
        #expect(empty.isEmpty)
    }
}

// MARK: - 4. GRID KEYBOARD
@Suite("Transcriber tile grid")
struct TranscriberTileGridTests {
    @Test("Arrow keys walk the grid in two dimensions and clamp at its edges")
    func arrowMoves() {
        #expect(TranscriberTileGridLayout.moved(nil, count: 7, columns: 3, direction: .right) == 0)
        #expect(TranscriberTileGridLayout.moved(nil, count: 7, columns: 3, direction: .down) == 0)
        #expect(TranscriberTileGridLayout.moved(nil, count: 7, columns: 3, direction: .left) == 6)
        #expect(TranscriberTileGridLayout.moved(nil, count: 7, columns: 3, direction: .up) == 6)
        #expect(TranscriberTileGridLayout.moved(0, count: 7, columns: 3, direction: .right) == 1)
        #expect(TranscriberTileGridLayout.moved(0, count: 7, columns: 3, direction: .left) == 0)
        #expect(TranscriberTileGridLayout.moved(0, count: 7, columns: 3, direction: .down) == 3)
        #expect(TranscriberTileGridLayout.moved(0, count: 7, columns: 3, direction: .up) == 0)
        #expect(TranscriberTileGridLayout.moved(6, count: 7, columns: 3, direction: .down) == 6)
        #expect(TranscriberTileGridLayout.moved(6, count: 7, columns: 3, direction: .right) == 6)
        // The last row has one tile, so moving right from the row end stays put.
        #expect(TranscriberTileGridLayout.moved(5, count: 7, columns: 3, direction: .right) == 5)
        #expect(TranscriberTileGridLayout.moved(4, count: 7, columns: 3, direction: .down) == 4)
        #expect(TranscriberTileGridLayout.moved(1, count: 7, columns: 3, direction: .up) == 1)
        #expect(TranscriberTileGridLayout.moved(0, count: 0, columns: 3, direction: .right) == nil)
    }

    @Test("Meetings start a new row after the folders, and Up and Down cross between the two")
    func sectionMoves() {
        func move(_ from: Int?, _ direction: TranscriberTileGridDirection, count: Int = 6, start: Int = 1) -> Int? {
            TranscriberTileGridLayout.moved(from, count: count, columns: 4, sectionStart: start, direction: direction)
        }
        // One folder, then five meetings in rows of four and one.
        #expect(move(0, .right) == 0)
        #expect(move(0, .down) == 1)
        #expect(move(1, .left) == 1)
        #expect(move(1, .down) == 5)
        #expect(move(4, .up) == 0)
        #expect(move(4, .right) == 4)
        #expect(move(5, .up) == 1)
        // Four folders over two meetings: Down from the fourth lands on the nearest meeting.
        #expect(move(3, .down, start: 4) == 5)
        #expect(move(5, .up, start: 4) == 1)
        // No second section behaves as one grid.
        #expect(move(0, .down, count: 7, start: 0) == TranscriberTileGridLayout.moved(0, count: 7, columns: 4, direction: .down))
        #expect(move(nil, .down) == 0)
    }

    @Test("Space goes to the marked stop of the Today band and letters go to the list")
    func spaceInTheTodayBand() {
        #expect(FolderBrowserLogic.spaceBelongsToToday(" ", selection: .todayFinishedToggle))
        #expect(!FolderBrowserLogic.spaceBelongsToToday("a", selection: .todayFinishedToggle))
        #expect(!FolderBrowserLogic.spaceBelongsToToday(" ", selection: nil))
    }

    @Test("A folder name that a sibling has is refused on the Meetings page as in the sidebar")
    func renameRefusesASiblingsName() {
        let folders = [MeetingFolder(id: 1, name: "Clients", createdAt: ""), MeetingFolder(id: 2, name: "Team", createdAt: ""),
                       MeetingFolder(id: 3, name: "Clients", parentID: 2, createdAt: "")]
        func warning(_ id: Int64, _ text: String) -> String? {
            FolderBrowserLogic.renameWarning(TranscriberInlineEdit(cell: id, original: folders.first { $0.id == id }?.name ?? "", text: text),
                                             in: folders)
        }
        #expect(warning(2, " clients ") == "Name already in use")
        #expect(warning(2, "Clients 2") == nil)
        #expect(warning(2, "Team") == nil)
        #expect(warning(2, "  ") == nil)
        #expect(warning(3, "Team") == nil)
    }

    @Test("Type-to-select finds the next title with the typed prefix and wraps round")
    func typeSelect() {
        let titles = ["Dailies", "Clients", "Archive", "Unfiled", "Clients archive"]
        #expect(TranscriberTileGridLayout.typeSelectIndex(titles: titles, prefix: "c", from: nil) == 1)
        #expect(TranscriberTileGridLayout.typeSelectIndex(titles: titles, prefix: "cl", from: 1) == 4)
        #expect(TranscriberTileGridLayout.typeSelectIndex(titles: titles, prefix: "d", from: 2) == 0)
        #expect(TranscriberTileGridLayout.typeSelectIndex(titles: titles, prefix: "u", from: 0) == 3)
        #expect(TranscriberTileGridLayout.typeSelectIndex(titles: titles, prefix: "zz", from: nil) == nil)
        #expect(TranscriberTileGridLayout.typeSelectIndex(titles: titles, prefix: "", from: nil) == nil)
        #expect(TranscriberTileGridLayout.typeSelectIndex(titles: [], prefix: "a", from: nil) == nil)
    }

    @Test("In Icons the arrows take All meetings and Unfiled one by one above the tiles", arguments: [3, 8])
    func iconIndexWalksTheFullRows(folders: Int) {
        // Two full rows, then the folders in rows of six, then two meetings in a row of their own.
        let start = 2 + folders
        func move(_ index: Int, _ direction: TranscriberTileGridDirection) -> Int? {
            FolderBrowserLogic.iconIndex(index, count: start + 2, columns: 6, fullRows: 2, sectionStart: start, direction: direction)
        }
        #expect(move(0, .up) == 0)
        #expect(move(0, .down) == 1)
        #expect(move(1, .down) == 2)
        #expect(move(1, .up) == 0)
        for tile in 2..<(2 + min(folders, 6)) { #expect(move(tile, .up) == 1) }
        #expect(move(2, .down) == (folders == 3 ? start : 8))
        #expect(move(3, .right) == 4)
        #expect(move(2, .left) == 2)
        #expect(move(start, .up).map { $0 >= 2 && $0 < start } == true)
        // Without folders the meetings follow the two rows at once.
        #expect(FolderBrowserLogic.iconIndex(2, count: 4, columns: 6, fullRows: 2, sectionStart: 2, direction: .up) == 1)
        // A page without the two rows keeps the plain grid.
        #expect(FolderBrowserLogic.iconIndex(1, count: 4, columns: 6, fullRows: 0, sectionStart: 4, direction: .up) == 1)
    }

    @Test("The grid asks for at least one column and follows the width and icon size")
    func gridColumns() {
        let medium = FolderBrowserLogic.gridFit(width: rem(900), iconSize: .medium).columns
        let small = FolderBrowserLogic.gridFit(width: rem(900), iconSize: .small).columns
        let large = FolderBrowserLogic.gridFit(width: rem(900), iconSize: .large).columns
        #expect(small > medium && medium > large)
        #expect(large >= 1)
        #expect(FolderBrowserLogic.gridFit(width: rem(10), iconSize: .large).columns == 1)
    }

    @Test("Folders whose names end in numbers sort by the number")
    func foldersSortNumerically() {
        let folders = [FolderFixture.folder(1, "Project 10"), FolderFixture.folder(2, "Project 2"),
                       FolderFixture.folder(3, "Project 1")]
        let summaries = FolderSummaryLogic.summaries(meetings: [], folders: folders, participants: [:], now: FolderFixture.now)
            .filter { !$0.isUnfiled }
        #expect(FolderBrowserLogic.sorted(summaries, by: FolderSort(key: .name, ascending: true)).map(\.name)
            == ["Project 1", "Project 2", "Project 10"])
    }
}

// MARK: - 5. STORE ROWS
@Suite("Folder meeting rows")
struct FolderMeetingRowsStoreTests {
    @Test("The store returns the light rows newest first and the participant names per meeting")
    func rowsAndParticipants() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("folder-rows-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = DictationStore(databaseURL: directory.appendingPathComponent("transcriber.db"))
        try store.migrateIfNeeded()
        let folderID = try store.createFolder(name: "Clients")
        let base = Date(timeIntervalSince1970: 1_797_000_000)
        let older = try store.insertMeeting(
            title: "Older call", calendarEventID: nil, startTime: base, endTime: base.addingTimeInterval(1_200),
            rawTranscript: "Transcript one", formattedNotes: "Notes one", micAudioPath: nil, systemAudioPath: nil, folderID: folderID)
        let newer = try store.insertMeeting(
            title: "Newer call", calendarEventID: nil, startTime: base.addingTimeInterval(86_400),
            endTime: base.addingTimeInterval(86_400 + 1_800), rawTranscript: "Transcript two", formattedNotes: "Notes two",
            micAudioPath: nil, systemAudioPath: nil, folderID: nil)
        try store.attachMeetingParticipant(meetingID: older, participant: MeetingParticipantDraft(
            participantIdentifier: "manual:one", displayName: "Avery Quinn"))
        try store.attachMeetingParticipant(meetingID: older, participant: MeetingParticipantDraft(
            participantIdentifier: "manual:two", displayName: "Jordan Vale"))
        try store.attachMeetingParticipant(meetingID: newer, participant: MeetingParticipantDraft(
            participantIdentifier: "manual:three", displayName: "Sam Ortega"))

        let rows = try store.folderMeetingRows()
        #expect(rows.map(\.id) == [newer, older])
        #expect(rows.first?.title == "Newer call")
        #expect(rows.first?.folderID == nil)
        #expect(rows.last?.folderID == folderID)
        #expect(rows.last?.durationSeconds == 1_200)
        #expect(rows.last?.startTime.isEmpty == false)

        let names = try store.meetingParticipantNames()
        #expect(names[older] == ["Avery Quinn", "Jordan Vale"])
        #expect(names[newer] == ["Sam Ortega"])
    }
}

// MARK: - 5. MERGED BROWSER
@Suite("Merged meetings browser")
@MainActor
struct MergedMeetingsBrowserTests {
    @Test(arguments: [1.0, 1.5])
    func responsiveView(zoom: Double) {
        let room = TranscriberPageGrid.narrowBreakpoint * zoom
        #expect(FolderBrowserLogic.defaultView(width: room, zoom: zoom) == .columns)
        #expect(FolderBrowserLogic.defaultView(width: room - 1, zoom: zoom) == .list)
        #expect(FolderBrowserSettings().view == .columns)
    }

    @Test func migrationKeepsSortAndSize() throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let key = MeetingsFolderBrowserMemory.storageKey
        let legacy = #"{"view":"icons","sort":{"key":"name","ascending":true},"iconSize":"large"}"#
        defaults.set("{\"defaults\":\(legacy),\"folders\":{\"folder-5\":\(legacy)}}", forKey: key)
        defaults.set("folder", forKey: "meetings_grouping")
        MeetingsFolderBrowserMemory.migrate(defaults)
        var store = MeetingsFolderBrowserMemory.decode(defaults.string(forKey: key) ?? "")
        #expect(defaults.object(forKey: "meetings_grouping") == nil)
        #expect(store.defaults.pickedView == nil)
        #expect(store.folders["folder-5"]?.pickedView == nil)
        #expect(store.folders["folder-5"]?.sort == FolderSort(key: .name, ascending: true))
        #expect(store.folders["folder-5"]?.iconSize == .large)
        store.defaults.view = .icons
        defaults.set(MeetingsFolderBrowserMemory.encode(store), forKey: key)
        MeetingsFolderBrowserMemory.migrate(defaults)
        #expect(MeetingsFolderBrowserMemory.decode(defaults.string(forKey: key) ?? "") == store)
    }

    @Test func mergedColumns() {
        let rows = FolderFixture.rows
        for location in [MeetingsFolderLocation.all, .unfiled, .folder(5)] {
            let columns = FolderBrowserLogic.columns(location: location, folders: FolderFixture.folders,
                                                     summaries: FolderFixture.summaries(), meetings: rows, sort: .default)
            #expect(columns[0].entries.items.prefix(2) == [.all, .unfiled])
            let expected = location == .all ? rows : rows.filter { $0.folderID == location.folderID }
            #expect(Set(columns.last!.entries.meetings.map(\.id)) == Set(expected.map(\.id)))
        }
    }

    @Test func weeklySections() {
        let rows = [16, 10, 2, -3].map { day in
            FolderFixture.row(Int64(day), "Example", start: FolderFixture.date(day: day), folderID: 5)
        }
        let groups = FolderBrowserLogic.sections(rows, weekly: true, now: FolderFixture.now,
                                                 sort: .default, calendar: FolderFixture.calendar)
        #expect(groups.map(\.title) == ["This week", "Last week", "Earlier in December", "November"])
        #expect(groups.flatMap(\.rows) == rows)
    }

    @Test func pathTrailsFoldTheMiddleFirst() {
        func crumb(_ kind: FolderBrowserCrumb.Kind, _ title: String) -> FolderBrowserCrumb {
            FolderBrowserCrumb(kind: kind, title: title, symbol: "folder", isLocation: true, hasMenu: true)
        }
        let root = crumb(.root, "Meetings"), clients = crumb(.folder(4), "Clients")
        let workshops = crumb(.folder(5), "Workshops"), meeting = crumb(.meeting(9), "Review")
        let trails = FolderBrowserLogic.trails([root, clients, workshops, meeting])
        #expect(trails == [
            [.crumb(root), .crumb(clients), .crumb(workshops), .crumb(meeting)],
            [.crumb(root), .collapsed([clients]), .crumb(workshops), .crumb(meeting)],
            [.crumb(root), .collapsed([clients, workshops]), .crumb(meeting)],
            [.collapsed([root, clients, workshops]), .crumb(meeting)]
        ])
        #expect(FolderBrowserLogic.trails([root, clients]) == [[.crumb(root), .crumb(clients)], [.collapsed([root]), .crumb(clients)]])
        #expect(FolderBrowserLogic.trails([root]) == [[.crumb(root)]])
    }

    @Test func avatarOverflow() {
        #expect([0, 1, 3, 4, 8].map { TranscriberAvatarStack.overflow($0) } == [0, 0, 0, 1, 5])
    }

    @Test func personFilterByIdentity() {
        let rows = FolderFixture.rows
        let people = [rows[0].id: [MeetingParticipantDraft(participantIdentifier: "first", displayName: "Guest", personID: "one")],
                      rows[1].id: [MeetingParticipantDraft(participantIdentifier: "second", displayName: "Guest", personID: "two")]]
        #expect(FolderBrowserLogic.filtered(rows, people: people, personID: "two") == [rows[1]])
        #expect(FolderBrowserLogic.filtered(rows, people: people, personID: nil) == rows)
    }

    @Test func folderEditCommitAndRevert() {
        let edit = TranscriberInlineEdit(cell: 1, original: "First", text: " Second ")
        #expect(edit.commit(allowsEmpty: false) == .save("Second"))
        #expect(edit.escape == .revert)
        #expect(edit.reverted().commit(allowsEmpty: false) == .unchanged)
    }

    @Test func personKey() {
        let shortcut = MeetingsBottomEdge.personShortcut
        #expect(shortcut == TranscriberShortcut("p", [.control, .command]))
        #expect(Set(MeetingsBottomEdge.listShortcuts).count == MeetingsBottomEdge.listShortcuts.count)
        #expect(TranscriberKeyRouting.command(for: shortcut, focus: .singleLineField, menuOwnsShortcut: false) == .shortcut(shortcut))
    }

    @Test func folderBrowserDecodeRunsOncePerStoredText() {
        let unique = UUID().uuidString
        let stored = "{\"defaults\":{\"iconSize\":\"medium\",\"sort\":{\"key\":\"lastMeeting\",\"ascending\":false}},"
            + "\"folders\":{\"\(unique)\":{\"pickedView\":\"list\",\"sort\":{\"key\":\"lastMeeting\",\"ascending\":false},\"iconSize\":\"medium\"}}}"
        let before = PerformanceCounters.value(.folderBrowserDecode, scope: stored)
        let first = MeetingsFolderBrowserMemory.decode(stored)
        let second = MeetingsFolderBrowserMemory.decode(stored)
        #expect(first == second)
        #expect(first.folders[unique]?.pickedView == .list)
        #expect(PerformanceCounters.value(.folderBrowserDecode, scope: stored) - before == 1)
    }
}

// MARK: - PLACE MEMORY
@Suite("Place memory")
@MainActor
struct PlaceMemoryTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func row(_ id: Int64, title: String = "Weekly") -> FolderMeetingRow {
        FolderMeetingRow(id: id, title: title, startTime: "2027-01-1\(id)T09:00:00Z", durationSeconds: 60, folderID: nil)
    }

    private func key(_ rows: [FolderMeetingRow], query: String = "", personID: String? = nil,
                     filter: MeetingBrowserFilter = .all, location: MeetingsFolderLocation = .all,
                     later: TimeInterval = 0) -> FolderBrowserLogic.PlaceMemory.Key {
        .init(meetings: rows, people: [:], personID: personID, filter: filter, folders: [], participants: [:],
              location: location, query: query, sort: .default, clock: .init(now: now.addingTimeInterval(later)))
    }

    private func place(_ rows: [FolderMeetingRow]) -> FolderBrowserLogic.PlaceMemory.Place {
        .init(rows: rows, summaries: [], allSummary: FolderSummaryLogic.librarySummary(meetings: rows, now: now),
              columns: [], meetingsByID: [:])
    }

    @Test("a resize works out the place and its day sections once")
    func resizeKeepsThePlace() {
        let memory = FolderBrowserLogic.PlaceMemory()
        let rows = [row(1), row(2), row(3)]
        for _ in 0..<96 {
            let kept = memory.place(key(rows)) { place(rows) }
            #expect(kept.rows == rows)
            #expect(memory.sections(rows, weekly: false, now: now, sort: .default).flatMap(\.rows).count == 3)
        }
        #expect(memory.placesMade == 1)
        #expect(memory.sectionsMade == 1)
    }

    @Test("a changed meeting, search, person, date filter, place or minute works it out again")
    func changesAreSeen() {
        let memory = FolderBrowserLogic.PlaceMemory()
        let rows = [row(1), row(2)]
        let renamed = [row(1, title: "Monthly"), row(2)]
        let keys = [key(rows), key(renamed), key(rows, query: "we"), key(rows, personID: "p"),
                    key(rows, filter: .lastWeek), key(rows, location: .unfiled), key(rows, later: 61)]
        for (index, key) in keys.enumerated() {
            _ = memory.place(key) { place(rows) }
            #expect(memory.placesMade == index + 1)
        }
        _ = memory.sections(rows, weekly: false, now: now, sort: .default)
        #expect(memory.sections(renamed, weekly: false, now: now, sort: .default).flatMap(\.rows).contains { $0.title == "Monthly" })
        #expect(memory.sectionsMade == 2)
    }
}

@MainActor
@Suite("Places column at rest", .serialized)
struct PlacesColumnRestTests {
    @Test("Beside a list inside All meetings no place is marked before a person moves")
    func nothingMarkedAtRest() async throws {
        let library = SampleLibrary.preview()
        defer { try? FileManager.default.removeItem(at: library.support) }
        let suite = library.support.lastPathComponent
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        // All meetings as a list, the view that draws the places column beside it.
        defaults.set(#"{"defaults":{"iconSize":"medium","sort":{"key":"lastMeeting","ascending":false}},"folders":{"all":{"pickedView":"list","sort":{"key":"lastMeeting","ascending":false},"iconSize":"medium"}}}"#,
                     forKey: MeetingsFolderBrowserMemory.storageKey)
        defaults.set(true, forKey: MeetingsFolderBrowserMemory.storageKey + ".responsive")
        library.controller.openFolderBrowser(.all)
        let probe = RenderedViewProbe(
            MeetingsView(appState: library.controller.appState, controller: library.controller, chrome: MeetingsListChrome())
                .defaultAppStorage(defaults),
            width: rem(1_400), height: rem(800))
        defer { probe.close() }
        await probe.settle(20)
        let places = probe.nodes.filter {
            ($0.label == "All meetings" || $0.label == "Unfiled") && $0.value?.hasPrefix("Latest, ") == true
        }
        #expect(places.count == 2, "The places column is not drawn")
        #expect(places.allSatisfy { !$0.isSelected }, "A place looks chosen at rest")
    }
}
