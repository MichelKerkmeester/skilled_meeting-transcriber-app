// ───────────────────────────────────────────────────────────────
// MODULE: Library Refresh Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Observation
import Testing
import TranscriberCore
@testable import TranscriberApp

/// Counts how often the app state announces the values one page reads.
@MainActor
private final class AnnouncementCounter {
    private(set) var count = 0
    private let read: () -> Void

    init(_ read: @escaping () -> Void) {
        self.read = read
        observe()
    }

    private func observe() {
        withObservationTracking {
            read()
        } onChange: { [weak self] in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.count += 1
                self.observe()
            }
        }
    }
}

@MainActor
struct LibraryRefreshTestLibrary {
    let support: URL
    let store: DictationStore
    let controller: TranscriberController

    init(downloadedBackendOptions: @escaping () -> [BackendOption] = { [] }) throws {
        support = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-library-refresh-\(UUID().uuidString)", isDirectory: true)
        store = DictationStore(databaseURL: support.appendingPathComponent("transcriber.db"))
        try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        try store.migrateIfNeeded()
        let configStore = makeTestConfigStore(supportDirectory: support)
        var config = AppConfig()
        config.showFloatingIndicator = false
        config.iCloudSyncEnabled = false
        configStore.save(config)
        controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: support, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store,
            configStore: configStore,
            downloadedBackendOptions: downloadedBackendOptions
        )
    }

    @discardableResult
    func insertMeeting(_ title: String, notes: String = "## Notes", folderID: Int64? = nil) throws -> Int64 {
        let now = Date()
        let id = try store.insertMeeting(
            title: title, calendarEventID: nil, startTime: now, endTime: now.addingTimeInterval(60),
            rawTranscript: "Transcript", formattedNotes: notes, micAudioPath: nil, systemAudioPath: nil
        )
        if let folderID { try store.moveMeeting(id: id, toFolder: folderID) }
        return id
    }

    /// One refresh with the figures behind it.
    func refresh() async {
        controller.syncAppState()
        await controller.historyStatsTask?.value
    }

    func remove() { try? FileManager.default.removeItem(at: support) }
}

@MainActor
@Suite("Library refresh")
struct LibraryRefreshTests {
    // MARK: - EQUAL DATA

    @Test("a refresh without a change announces nothing")
    func unchangedRefreshIsSilent() async throws {
        let library = try LibraryRefreshTestLibrary()
        defer { library.remove() }
        let state = library.controller.appState
        _ = try library.store.createFolder(name: "Planning")
        let id = try library.insertMeeting("Weekly planning")
        _ = try library.store.insertDictation(text: "Two words", durationSeconds: 1, startedAt: Date(), endedAt: Date())
        state.selectedMeetingID = id
        await library.refresh()
        await library.refresh()
        #expect(state.meetingRows.map(\.id) == [id])
        #expect(state.dictationStats.totalSessions == 1)

        let counter = AnnouncementCounter {
            _ = state.meetingRows
            _ = state.folders
            _ = state.dictationRows
            _ = state.selectedMeetingRecord
            _ = state.dictationStats
            _ = state.filteredDictationStats
            _ = state.meetingStats
        }
        await library.refresh()
        #expect(counter.count == 0)
    }

    @Test("a changed title is announced once")
    func changedTitleAnnouncesOnce() async throws {
        let library = try LibraryRefreshTestLibrary()
        defer { library.remove() }
        let state = library.controller.appState
        let id = try library.insertMeeting("Weekly planning")
        await library.refresh()
        await library.refresh()

        let counter = AnnouncementCounter { _ = state.meetingRows }
        try library.store.updateMeetingTitle(id: id, title: "Monthly planning")
        await library.refresh()
        #expect(counter.count == 1)
        #expect(state.meetingRows.first?.title == "Monthly planning")
    }

    @Test("the Activity page still hears of a change behind its first page")
    func activityRevisionStillMoves() async throws {
        let library = try LibraryRefreshTestLibrary()
        defer { library.remove() }
        await library.refresh()
        let revision = library.controller.appState.timelineHistoryRevision
        await library.refresh()
        #expect(library.controller.appState.timelineHistoryRevision != revision)
    }

    // MARK: - WHAT PAGES READ BESIDE THE ROWS

    @Test("a meeting outside the loaded rows lets the page draw again when its notes change")
    func separatelyReadMeetingStaysFresh() async throws {
        let library = try LibraryRefreshTestLibrary()
        defer { library.remove() }
        let controller = library.controller
        let folder = try library.store.createFolder(name: "Planning")
        try library.insertMeeting("Inside", folderID: folder)
        let outside = try library.insertMeeting("Outside", notes: "First notes")
        controller.showMeetingsHome(folderID: folder)
        // The first figures write the achievement ledger, which is a change of its own.
        await library.refresh()
        #expect(controller.appState.meetingRows.map(\.title) == ["Inside"])

        // The parent column of the folder reads this one while it draws.
        #expect(controller.meeting(id: outside)?.formattedNotes == "First notes")
        let counter = AnnouncementCounter { _ = controller.appState.meetingRows }
        await library.refresh()
        #expect(counter.count == 0)

        try library.store.updateMeetingNotes(id: outside, formattedNotes: "Second notes")
        await library.refresh()
        #expect(counter.count == 1)
        #expect(controller.meeting(id: outside)?.formattedNotes == "Second notes")
    }

    @Test("the selected meeting outside the loaded rows lets the browser draw again when its notes change")
    func selectedMeetingOutsideRowsStaysFresh() async throws {
        let library = try LibraryRefreshTestLibrary()
        defer { library.remove() }
        let controller = library.controller, state = controller.appState
        let folder = try library.store.createFolder(name: "Planning")
        try library.insertMeeting("Inside", folderID: folder)
        let outside = try library.insertMeeting("Outside", notes: "First notes")
        // Back from an open meeting keeps it selected.
        controller.showMeetingDocument(id: outside)
        controller.showMeetingsHome(folderID: folder)
        // The first figures write the achievement ledger, which is a change of its own.
        await library.refresh()
        #expect(state.selectedMeetingID == outside && state.meetingRows.map(\.title) == ["Inside"])

        // The preview pane reads it while it draws, and a refresh reads it for the open page.
        #expect(controller.meeting(id: outside)?.formattedNotes == "First notes")
        let counter = AnnouncementCounter { _ = state.meetingRows }
        await library.refresh()
        #expect(counter.count == 0)

        try library.store.updateMeetingNotes(id: outside, formattedNotes: "Second notes")
        await library.refresh()
        #expect(counter.count == 1)
        #expect(state.selectedMeetingRecord?.formattedNotes == "Second notes")
        await library.refresh()
        #expect(counter.count == 1)
    }

    @Test("a reader that draws nothing cannot hide a change from the page that drew the older text")
    func separateReadInTwoVersions() {
        let freshness = LibraryFreshness()
        func record(_ notes: String) -> MeetingRecord {
            MeetingRecord(id: 7, title: "Outside", startTime: "", durationSeconds: 0, rawTranscript: "",
                          formattedNotes: notes, wordCount: 0, folderID: nil)
        }
        _ = freshness.separateReadsChanged(loaded: [], place: .all) { _ in nil }
        freshness.didReadSeparately(record("First"))
        freshness.didReadSeparately(record("Second"))
        #expect(freshness.separateReadsChanged(loaded: [], place: .all) { _ in record("Second") })

        // Back to the first text: a page may have drawn the one in between.
        freshness.didReadSeparately(record("First"))
        freshness.didReadSeparately(record("Second"))
        #expect(freshness.separateReadsChanged(loaded: [], place: .all) { _ in record("First") })
        #expect(!freshness.separateReadsChanged(loaded: [], place: .all) { _ in record("First") })
    }

    @Test("a page that draws again takes a separately read meeting from memory until a refresh finds it changed")
    func separateReadIsKept() {
        let freshness = LibraryFreshness()
        func record(_ notes: String) -> MeetingRecord {
            MeetingRecord(id: 7, title: "Outside", startTime: "", durationSeconds: 0, rawTranscript: "",
                          formattedNotes: notes, wordCount: 0, folderID: nil)
        }
        _ = freshness.separateReadsChanged(loaded: [], place: .all) { _ in nil }
        #expect(freshness.separateRead(id: 7) == nil)
        freshness.didReadSeparately(record("First"))
        #expect(freshness.separateRead(id: 7) == record("First"))
        #expect(freshness.separateReadsChanged(loaded: [], place: .all) { _ in record("Second") })
        #expect(freshness.separateRead(id: 7) == nil)

        // Read in two versions, neither is certain, so the store answers.
        freshness.didReadSeparately(record("First"))
        freshness.didReadSeparately(record("Second"))
        #expect(freshness.separateRead(id: 7) == nil)
    }

    @Test("a deleted meeting outside the loaded rows is announced, and only once")
    func separatelyReadMeetingDeleted() {
        let freshness = LibraryFreshness()
        let record = MeetingRecord(id: 7, title: "Outside", startTime: "", durationSeconds: 0, rawTranscript: "",
                                   formattedNotes: "", wordCount: 0, folderID: nil)
        _ = freshness.separateReadsChanged(loaded: [], place: .all) { _ in nil }
        freshness.didReadSeparately(record)
        #expect(!freshness.separateReadsChanged(loaded: [], place: .all) { _ in record })
        #expect(freshness.separateReadsChanged(loaded: [], place: .all) { _ in nil })
        #expect(!freshness.separateReadsChanged(loaded: [], place: .all) { _ in nil })
    }

    @Test("too many separate reads draw again instead of being read again")
    func separateReadLimit() {
        let freshness = LibraryFreshness()
        _ = freshness.separateReadsChanged(loaded: [], place: .all) { _ in nil }
        for id in 0...Int64(LibraryFreshness.separateReadLimit) {
            freshness.didReadSeparately(MeetingRecord(id: id, title: "", startTime: "", durationSeconds: 0,
                                                      rawTranscript: "", formattedNotes: "", wordCount: 0, folderID: nil))
        }
        var reads = 0
        let changed = freshness.separateReadsChanged(loaded: [], place: .all) { _ in
            reads += 1
            return nil
        }
        #expect(changed)
        #expect(reads == 0)
    }

    @Test("a new day, a recording file that appears and an action that opens up all draw again")
    func surroundingsAreCompared() throws {
        let freshness = LibraryFreshness()
        let utc = try #require(TimeZone(identifier: "UTC"))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = utc
        let evening = Date(timeIntervalSince1970: 1_766_444_400)
        func surroundings(at now: Date) -> LibrarySurroundings {
            let day = LibrarySurroundings.calendarDay(now: now, calendar: calendar, locale: Locale(identifier: "en_US"))
            return LibrarySurroundings(day: day.day, timeZone: day.timeZone, locale: day.locale)
        }
        var current = surroundings(at: evening)
        #expect(!freshness.surroundingsChanged(to: current))
        #expect(!freshness.surroundingsChanged(to: surroundings(at: evening.addingTimeInterval(60))))
        current = surroundings(at: evening.addingTimeInterval(86_400))
        #expect(freshness.surroundingsChanged(to: current))
        current.openRecordingPath = "/synthetic/recording.wav"
        #expect(freshness.surroundingsChanged(to: current))
        current.openRecordingExists = true
        #expect(freshness.surroundingsChanged(to: current))
        current.retranscribingMeetings = [4]
        #expect(freshness.surroundingsChanged(to: current))
        #expect(!freshness.surroundingsChanged(to: current))
    }

    @Test("a changed setting lets the library pages draw again, an equal one does not")
    func changedSettingAnnouncesRows() async throws {
        let library = try LibraryRefreshTestLibrary()
        defer { library.remove() }
        await library.refresh()
        let counter = AnnouncementCounter { _ = library.controller.appState.meetingRows }
        library.controller.publishConfig()
        #expect(counter.count == 0)
        library.controller.updateConfig { $0.userName = "Synthetic person" }
        #expect(counter.count == 1)
    }

    // MARK: - ONE REFRESH FOR ONE ACTION

    @Test("deleting a meeting refreshes once, with and without a window", arguments: [false, true])
    func deleteMeetingRefreshesOnce(hasWindow: Bool) async throws {
        let library = try LibraryRefreshTestLibrary()
        defer { library.remove() }
        let controller = library.controller
        _ = controller.installRefreshWindowsForTesting(history: hasWindow, preferences: false)
        defer { _ = controller.installRefreshWindowsForTesting(history: false, preferences: false) }
        let id = try library.insertMeeting("Weekly planning")
        await library.refresh()

        let before = controller.libraryRefreshCount
        controller.deleteMeeting(id: id)
        #expect(controller.libraryRefreshCount == before + 1)
        #expect(controller.appState.meetingRows.isEmpty)
    }

    @Test("a new folder refreshes once")
    func newFolderRefreshesOnce() async throws {
        let library = try LibraryRefreshTestLibrary()
        defer { library.remove() }
        // The first folder also writes the folder order, which is a change of its own.
        _ = try library.store.createFolder(name: "Planning")
        await library.refresh()

        let before = library.controller.libraryRefreshCount
        library.controller.createFolder(name: "Reviews")
        #expect(library.controller.libraryRefreshCount == before + 1)
        #expect(library.controller.appState.folders.map(\.name).contains("Reviews"))
    }

    // MARK: - SAVED NOTES

    @Test("a note save updates the list, the open page, Activity and the store without a whole refresh",
          arguments: [false, true])
    func noteSaveReadsOneMeeting(manual: Bool) async throws {
        let library = try LibraryRefreshTestLibrary()
        defer { library.remove() }
        let controller = library.controller, state = controller.appState
        let id = try library.insertMeeting("Weekly planning")
        let other = try library.insertMeeting("Other meeting")
        state.selectedMeetingID = id
        await library.refresh()
        await library.refresh()

        // Changed behind the app's back, so reading any other list would show it.
        try library.store.updateMeetingTitle(id: other, title: "Changed elsewhere")
        let refreshes = controller.libraryRefreshCount
        let revision = state.timelineHistoryRevision
        let text = "Decided to ship in spring"
        if manual {
            controller.updateMeetingManualNotes(id: id, notes: text)
        } else {
            controller.updateMeetingNotes(id: id, notes: text)
        }

        func notes(_ record: MeetingRecord?) -> String? { manual ? record?.manualNotes : record?.formattedNotes }
        #expect(notes(state.meetingRows.first { $0.id == id }) == text)
        #expect(notes(state.selectedMeetingRecord) == text)
        #expect(notes(controller.meeting(id: id)) == text)
        let stored = try library.store.meeting(id: id)
        #expect(notes(stored) == text)
        let entry = state.timelineRows.compactMap { entry -> MeetingRecord? in
            if case .meeting(let record) = entry, record.id == id { return record }
            return nil
        }.first
        #expect(notes(entry) == text)
        #expect(state.timelineHistoryRevision != revision)
        #expect(controller.libraryRefreshCount == refreshes)
        #expect(state.meetingRows.first { $0.id == other }?.title == "Other meeting")
        #expect(state.selectedMeetingRecord == state.meetingRows.first { $0.id == id })

        await controller.historyStatsTask?.value
        let figures = try library.store.meetingStats()
        #expect(state.meetingStats == figures)
    }

    @Test("a note save outside the loaded rows reaches the open page and an Activity search")
    func noteSaveOutsideRows() async throws {
        let library = try LibraryRefreshTestLibrary()
        defer { library.remove() }
        let controller = library.controller, state = controller.appState
        let folder = try library.store.createFolder(name: "Planning")
        try library.insertMeeting("Inside", folderID: folder)
        let outside = try library.insertMeeting("Outside")
        controller.showMeetingsHome(folderID: folder)
        controller.showMeetingDocument(id: outside)
        state.timelineRows = []
        let revision = state.timelineHistoryRevision

        controller.updateMeetingNotes(id: outside, notes: "New notes")
        #expect(state.selectedMeeting?.formattedNotes == "New notes")
        #expect(state.meetingRows.map(\.title) == ["Inside"])
        #expect(state.timelineHistoryRevision != revision)
    }

    @Test("saving notes of a meeting that is gone refreshes the whole library")
    func noteSaveOfMissingMeeting() async throws {
        let library = try LibraryRefreshTestLibrary()
        defer { library.remove() }
        let id = try library.insertMeeting("Weekly planning")
        await library.refresh()
        try library.store.deleteMeeting(id: id)
        library.controller.updateMeetingNotes(id: id, notes: "Late notes")
        #expect(library.controller.appState.meetingRows.isEmpty)
    }

    // MARK: - SAVED SETTINGS

    @Test("saving a setting looks for models once and refreshes no library rows")
    func settingSaveIsLight() async throws {
        let scans = ScanCounter()
        let library = try LibraryRefreshTestLibrary(downloadedBackendOptions: {
            scans.count += 1
            return [.whisperSmall]
        })
        defer { library.remove() }
        let controller = library.controller, state = controller.appState
        _ = controller.installRefreshWindowsForTesting(history: true, preferences: false)
        defer { _ = controller.installRefreshWindowsForTesting(history: false, preferences: false) }
        await library.refresh()

        let refreshes = controller.libraryRefreshCount
        scans.count = 0
        controller.updateConfig {
            $0.userName = "Synthetic person"
            $0.hiddenCalendarEventIDs = ["hidden-event"]
        }
        #expect(scans.count == 1)
        #expect(controller.libraryRefreshCount == refreshes)
        #expect(state.config.userName == "Synthetic person")
        #expect(state.hiddenCalendarEventIDs == ["hidden-event"])
        #expect(state.config == controller.config)
    }

    @Test("a model that disappears from the disk is noticed at the next save")
    func modelsAreReadAgainForEachSave() throws {
        let scans = ScanCounter()
        let library = try LibraryRefreshTestLibrary(downloadedBackendOptions: {
            scans.isInstalled ? [.whisperSmall] : []
        })
        defer { library.remove() }
        library.controller.updateConfig {
            $0.meetingTranscriptionBackend = BackendOption.whisperSmall.backend
            $0.meetingTranscriptionModel = BackendOption.whisperSmall.model
        }
        #expect(library.controller.refreshMeetingTranscriptionSelectionForAvailability() == .whisperSmall)
        scans.isInstalled = false
        library.controller.updateConfig { $0.userName = "Synthetic person" }
        #expect(library.controller.refreshMeetingTranscriptionSelectionForAvailability() == nil)
    }

    @Test("a new folder order shows at once")
    func folderOrderStillShows() async throws {
        let library = try LibraryRefreshTestLibrary()
        defer { library.remove() }
        let first = try library.store.createFolder(name: "Planning")
        let second = try library.store.createFolder(name: "Reviews")
        await library.refresh()
        #expect(library.controller.appState.folders.map(\.id) == [first, second])
        library.controller.reorderFolders(ids: [second, first], moved: second)
        #expect(library.controller.appState.folders.map(\.id) == [second, first])
    }

    @Test("a longer dictionary reaches the achievement figures without a library refresh")
    func dictionarySizeReachesAchievements() async throws {
        let library = try LibraryRefreshTestLibrary()
        defer { library.remove() }
        let controller = library.controller
        await library.refresh()
        #expect(controller.historyStatsTask == nil)
        let refreshes = controller.libraryRefreshCount
        controller.updateConfig { $0.customWords.append(CustomWord(word: "Telodo", replacement: nil)) }
        #expect(controller.historyStatsTask != nil)
        await controller.historyStatsTask?.value
        #expect(controller.libraryRefreshCount == refreshes)
    }
}

private final class ScanCounter {
    var count = 0
    var isInstalled = true
}
