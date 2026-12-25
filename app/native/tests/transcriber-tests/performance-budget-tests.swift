// ───────────────────────────────────────────────────────────────
// MODULE: Performance Budget Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import AVFoundation
import Darwin
import Foundation
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

// The performance budget. There are three kinds of check, because a time means nothing on a busy
// machine: counts fail, instructions warn at 10 percent and fail at 20 percent above the stored
// value, and milliseconds are only printed.
//
// Instructions, counters, memory and the zoom belong to the whole process, and the gate runs its
// suites side by side. So the test starts this same test bundle once more with only this suite, and
// measures there, with a home folder of its own under the temporary folder. Its zoom and view
// settings stay in that process's memory.

/// The environment key that marks the process that measures. Its value is that process's home.
private let budgetHomeKey = "TRANSCRIBER_BUDGET_HOME"

@Suite("Performance budget", .serialized)
struct PerformanceBudgetTests {
    @Test("the budget holds on an invented library")
    @MainActor
    func budgetHolds() async throws {
        if let home = ProcessInfo.processInfo.environment[budgetHomeKey] {
            try await PerformanceBudget(home: URL(fileURLWithPath: home, isDirectory: true)).run()
        } else {
            try await runAlone()
        }
    }

    private func runAlone() async throws {
        let home = FileManager.default.temporaryDirectory
            .appendingPathComponent("performance-budget-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(
            at: home.appendingPathComponent("Library/Preferences"), withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }

        // The runner's own arguments, without its filters and without any file it writes its results to.
        var arguments: [String] = []
        var given = Array(CommandLine.arguments.dropFirst())
        while !given.isEmpty {
            let argument = given.removeFirst()
            if ["--filter", "--skip", "--xunit-output", "--event-stream-output-path",
                "--configuration-path", "--attachments-path"].contains(argument) {
                if !given.isEmpty { given.removeFirst() }
            } else {
                arguments.append(argument)
            }
        }
        arguments += ["--filter", "PerformanceBudgetTests"]

        let log = home.appendingPathComponent("budget.log")
        FileManager.default.createFile(atPath: log.path, contents: nil)
        let output = try FileHandle(forWritingTo: log)
        defer { try? output.close() }
        let child = Process()
        child.executableURL = URL(fileURLWithPath: CommandLine.arguments[0])
        child.arguments = arguments
        var environment = ProcessInfo.processInfo.environment
        environment[budgetHomeKey] = home.path
        environment["HOME"] = home.path
        environment["CFFIXED_USER_HOME"] = home.path
        child.environment = environment
        child.standardOutput = output
        child.standardError = output
        let status: Int32 = try await withCheckedThrowingContinuation { continuation in
            child.terminationHandler = { continuation.resume(returning: $0.terminationStatus) }
            do {
                try child.run()
                // A child that hangs must not hang the gate. Only this child is ended.
                DispatchQueue.global().asyncAfter(deadline: .now() + 600) {
                    if child.isRunning { child.terminate() }
                }
            } catch {
                child.terminationHandler = nil
                continuation.resume(throwing: error)
            }
        }
        let text = String(decoding: try Data(contentsOf: log), as: UTF8.self)
        let report = text.split(separator: "\n").filter { $0.hasPrefix("BUDGET") }
        report.forEach { print($0) }
        #expect(report.contains { $0.hasPrefix("BUDGET done") }, "the measuring process did not finish:\n\(text.suffix(4000))")
        #expect(status == 0, "over budget:\n\(report.joined(separator: "\n"))\n\(text.suffix(4000))")
    }
}

// MARK: - The stored budget

/// Instructions in millions, from the line `BUDGET instructions` that every run prints, in the debug
/// build of the gate.
private enum Budget {
    // Recorded on the merged tree in the full test of the gate. Dearer than on the tree before the
    // merge: a letter in the list search (94), opening a folder (1111), opening a middle meeting
    // (908) and a letter in the global search (2.7). The rest costs less.
    static let origin = "recorded on 24 December 2026"
    static let goToMeetings = 1147.0
    static let openFolder = 1257.0
    static let openSubfolder = 1468.0
    static let backToList = 1240.0
    static let openMiddleMeeting = 949.0
    static let openLongestMeeting = 1038.0
    static let letterInListSearch = 113.0
    static let letterInGlobalSearch = 3.7
    static let arrowKey = 272.0
    /// PF-08 lowers it.
    static let scrollList: Double? = 189.0
    static let unchangedRefresh = 36.0
    static let listAtRest = 1.3
    static let pausedRecordingAtRest = 1.1

    /// Library connections the main thread opens. PF-03 keeps one open, so a step opens none.
    static let connections = 0
    /// Exactly this many: fewer means the page never came, more is work done twice.
    static let refreshesOnGoToMeetings = 1
    static let refreshesOnBackToList = 1
    static let announcementsWhilePaused = 0
    /// Growth of the memory footprint after 50 meetings were opened and closed.
    static let memoryGrowthMB = 20.0

    /// The list measures its columns once for the same rows, so an arrow key measures nothing (PF-04).
    static let measurementsOnArrowKey = 0
    /// Equal rows are not announced, so a refresh without a change draws no list (PF-02).
    static let drawingsWithoutChange = 0
    /// The transcript is built when its tab is opened, not with a page that opens on its notes (PF-15).
    static let transcriptBuildsOnNotes = 0
}

// MARK: - The measuring process

@MainActor
private final class PerformanceBudget {
    private let home: URL
    private var controller: TranscriberController!
    private var window: NSWindow!
    private var host: NSHostingView<AnyView>!
    private var folders: [Int64] = []
    private var subfolders: [Int64] = []
    private var longest: Int64 = 0
    private var middle: Int64 = 0
    private var recorded: Int64 = 0
    /// The one meeting without a summary, so its page opens on the transcript.
    private var withoutSummary: Int64 = 0
    private var meetings: [Int64] = []
    private var recording: URL!
    /// The scope the counters of this library use.
    private var library = ""
    private var state: AppState { controller.appState }

    init(home: URL) {
        self.home = home
    }

    // MARK: Fixture

    /// The zoom and the view the budget measures with, for this process only. A home of its own
    /// does not move the preferences: every test host writes one shared domain, which other runs
    /// read. The argument domain is searched before that domain and is never stored.
    private static func setPreferencesForThisProcess() {
        var values = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)
        values[TranscriberZoom.preferenceKey] = TranscriberZoomStep.percent150.rawValue
        // All meetings as a list, the view in which the list draws and measures the most.
        values[MeetingsFolderBrowserMemory.storageKey] =
            #"{"defaults":{"iconSize":"medium","sort":{"key":"lastMeeting","ascending":false}},"folders":{"all":{"pickedView":"list","sort":{"key":"lastMeeting","ascending":false},"iconSize":"medium"}}}"#
        // Marked as migrated, so the page does not rewrite the view when it appears.
        values[MeetingsFolderBrowserMemory.storageKey + ".responsive"] = true
        UserDefaults.standard.setVolatileDomain(values, forName: UserDefaults.argumentDomain)
    }

    private func prepare() throws {
        // Nothing of the person's may be read: every default place resolves under the temporary home.
        try #require(NSHomeDirectory() == home.path)
        let support = home.appendingPathComponent("library", isDirectory: true)
        try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        let store = DictationStore(databaseURL: support.appendingPathComponent("transcriber.db"))
        try store.migrateIfNeeded()

        for index in 0..<7 {
            folders.append(try store.createFolder(name: "Invented folder \(index + 1)"))
        }
        for index in 0..<4 {
            subfolders.append(try store.createFolder(name: "Invented subfolder \(index + 1)", parentID: folders[index]))
        }
        let places = folders + subfolders
        recording = try Self.silentRecording(seconds: 30)
        let start = Date(timeIntervalSince1970: 1_750_000_000)
        let people = ["Ada Example", "Bram Sample", "Cleo Invented", "Dani Placeholder", "Eli Fixture"]
        for index in 0..<210 {
            let characters = index == 0 ? 100_000 : 1_000 + index * 40
            let when = start.addingTimeInterval(-Double(index) * 5_400)
            let id = try store.insertMeeting(
                title: "Invented meeting \(index)", calendarEventID: nil,
                startTime: when, endTime: when.addingTimeInterval(1_800),
                rawTranscript: Self.transcript(characters: characters),
                formattedNotes: index == 209 ? "" : "## Summary\n\nInvented notes \(index).\n\n- [ ] An invented task\n- A second line",
                micAudioPath: nil, systemAudioPath: nil,
                savedRecordingPath: index == 100 ? recording.path : nil,
                folderID: index % 3 == 0 ? nil : places[index % places.count])
            meetings.append(id)
            if index % 2 == 0 {
                try store.attachMeetingParticipant(
                    meetingID: id,
                    participant: MeetingParticipantDraft(
                        participantIdentifier: "manual:\(index % people.count)",
                        displayName: people[index % people.count]))
            }
        }
        longest = meetings[0]
        middle = meetings[105]
        recorded = meetings[100]
        withoutSummary = meetings[209]
        library = store.resolvedDatabaseURL.path
        // A wrong scope or a release build would count nothing and pass every limit.
        try #require(connections() > 0, "the connections of this library are not counted")
        // The app does this in `start()`, which the budget never calls. Without it every read opens
        // a connection of its own and PF-03 seems to do nothing.
        MainThreadReads.shared.keep(store.resolvedDatabaseURL)

        let configStore = makeTestConfigStore(supportDirectory: support)
        var config = AppConfig()
        config.hasCompletedOnboarding = true
        configStore.save(config)
        controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: support, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store, configStore: configStore, downloadedBackendOptions: { [] })
        controller.calendarReader = CalendarReader(availableCalendars: { [] }, upcomingEvents: { _, _, _, _ in [] })
        controller.calendarAccountStore = CalendarAccountStore(defaults: nil, initialAccounts: [])
        controller.calendarWriteConsentStore = CalendarWriteConsentStore(defaults: nil)

        let size = NSSize(width: 2160, height: 1269)
        host = NSHostingView(rootView: AnyView(DashboardRootView(appState: state, controller: controller)))
        host.frame = NSRect(origin: .zero, size: size)
        // Far outside every screen and never ordered in.
        window = NSWindow(
            contentRect: NSRect(origin: NSPoint(x: -20_000, y: -20_000), size: size),
            styleMask: [.titled, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: .darkAqua)
        window.contentView = host
    }

    /// Zeros only, so nothing is ever heard.
    private static func silentRecording(seconds: Double) throws -> URL {
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: 8_000, channels: 1))
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("budget-silence-\(UUID().uuidString).wav")
        let file = try AVAudioFile(forWriting: url, settings: format.settings)
        let frames = AVAudioFrameCount(seconds * format.sampleRate)
        let buffer = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames))
        buffer.frameLength = frames
        try file.write(from: buffer)
        return url
    }

    private static func transcript(characters: Int) -> String {
        var text = ""
        var line = 0
        while text.count < characters {
            let speaker = line % 2 == 0 ? "You" : "Others"
            text += String(format: "[%02d:%02d:%02d] ", line / 360, line / 6 % 60, line * 10 % 60)
                + "\(speaker): an invented sentence about the agenda and the plan, number \(line).\n"
            line += 1
        }
        return text
    }

    // MARK: Measuring

    private func settle(_ milliseconds: Int = 500) async throws {
        try await Task.sleep(for: .milliseconds(milliseconds))
    }

    private func draw() {
        host.layoutSubtreeIfNeeded()
        window.displayIfNeeded()
        CATransaction.flush()
    }

    private static func usage() -> rusage_info_v4 {
        var info = rusage_info_v4()
        _ = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
                proc_pid_rusage(getpid(), RUSAGE_INFO_V4, $0)
            }
        }
        return info
    }

    private static func instructions() -> Double { Double(usage().ri_instructions) / 1e6 }
    private static func footprint() -> Double { Double(usage().ri_phys_footprint) / 1_048_576 }
    private static func milliseconds() -> Double { Double(DispatchTime.now().uptimeNanoseconds) / 1e6 }

    private func connections() -> Int { PerformanceCounters.value(.mainThreadConnection, scope: library) }

    /// The most one repeat of a step reached.
    private struct Counts {
        var connections = 0
        var refreshes = 0
        var drawings = 0
        var measurements = 0
        var transcripts = 0
        /// The least one repeat reached, so a repeat that did nothing is not hidden by the others.
        var fewestRefreshes = Int.max
    }

    private var failures = 0

    private static func median(_ values: [Double]) -> Double { values.sorted()[values.count / 2] }

    /// Runs the step six times. The first fills caches and is left out. The instructions are those
    /// from the action to the drawn page, the counts run on until the page has come to rest.
    ///
    /// Every limit is an upper bound, which an action that does nothing passes. So `arrived` says
    /// whether the app is where the step leads: false before each action and true at rest after it.
    /// It is nil for a step that proves its work in another way.
    private func step(
        _ name: String, budget: Double?,
        reset: () async throws -> Void = {},
        arrived: (Int) -> Bool? = { _ in nil },
        action: (Int) async throws -> Void
    ) async throws -> Counts {
        var counts = Counts()
        var instructions: [Double] = []
        var times: [Double] = []
        for repeatIndex in 0..<6 {
            try await reset()
            draw()
            try await settle()
            if let already = arrived(repeatIndex) {
                try #require(!already, "\(name): already there before repeat \(repeatIndex)")
            }
            let connectionsBefore = connections()
            let refreshesBefore = controller.libraryRefreshCount
            let drawingsBefore = PerformanceCounters.value(.meetingsListDrawing)
            let measurementsBefore = PerformanceCounters.value(.listWidthMeasurement)
            let transcriptsBefore = PerformanceCounters.value(.transcriptBuild)
            let time = Self.milliseconds()
            let start = Self.instructions()
            try await action(repeatIndex)
            draw()
            let used = Self.instructions() - start
            let waited = Self.milliseconds() - time
            try await settle()
            if let there = arrived(repeatIndex) {
                try #require(there, "\(name): did not get there in repeat \(repeatIndex)")
            }
            guard repeatIndex > 0 else { continue }
            instructions.append(used)
            times.append(waited)
            counts.connections = max(counts.connections, connections() - connectionsBefore)
            counts.drawings = max(counts.drawings, PerformanceCounters.value(.meetingsListDrawing) - drawingsBefore)
            counts.measurements = max(counts.measurements, PerformanceCounters.value(.listWidthMeasurement) - measurementsBefore)
            counts.transcripts = max(counts.transcripts, PerformanceCounters.value(.transcriptBuild) - transcriptsBefore)
            let refreshes = controller.libraryRefreshCount - refreshesBefore
            counts.refreshes = max(counts.refreshes, refreshes)
            counts.fewestRefreshes = min(counts.fewestRefreshes, refreshes)
        }
        judge(name, Self.median(instructions), budget: budget)
        print("BUDGET milliseconds \(name) \(String(format: "%.1f", Self.median(times)))")
        print("BUDGET counts \(name) connections=\(counts.connections) refreshes=\(counts.refreshes) "
            + "list drawings=\(counts.drawings) width measurements=\(counts.measurements) transcripts=\(counts.transcripts)")
        return counts
    }

    /// Warns at 10 percent and fails at 20 percent above the stored value. A step of a few million
    /// gets 5 million on top, because a single timer that fires inside it is that large.
    private func judge(_ name: String, _ value: Double, budget: Double?) {
        let stored = budget.map { String(format: "%.1f", $0) } ?? "nothing"
        print("BUDGET instructions \(name) \(String(format: "%.1f", value)) stored \(stored), \(Budget.origin)")
        guard let budget else { return }
        if value > max(budget * 1.2, budget + 5) {
            failures += 1
            print("BUDGET FAIL instructions \(name)")
            Issue.record("instructions of \(name): \(value) M, stored \(budget) M, \(Budget.origin)")
        } else if value > max(budget * 1.1, budget + 5) {
            print("BUDGET WARN instructions \(name)")
        }
    }

    private func limit(_ name: String, _ value: Int, atMost limit: Int) {
        print("BUDGET count \(name) \(value) limit \(limit)")
        if value > limit {
            print("BUDGET FAIL count \(name)")
            Issue.record("\(name): \(value), limit \(limit)")
        }
    }

    private func refreshes(on name: String, _ counts: Counts, exactly expected: Int) {
        limit("refreshes on \(name)", counts.refreshes, atMost: expected)
        if counts.fewestRefreshes < expected {
            print("BUDGET FAIL count refreshes on \(name)")
            Issue.record("refreshes on \(name): only \(counts.fewestRefreshes) in one repeat, expected \(expected)")
        }
    }

    private func views(_ view: NSView) -> [NSView] { [view] + view.subviews.flatMap(views) }

    private func showList() async throws {
        controller.showMeetingsHome()
        draw()
        try await settle()
    }

    private func perSecond(_ name: String, budget: Double) async throws {
        var values: [Double] = []
        for _ in 0..<5 {
            let start = Self.instructions()
            try await settle(1_000)
            values.append(Self.instructions() - start)
        }
        judge(name, Self.median(values), budget: budget)
    }

    // MARK: The steps

    func run() async throws {
        // Before the first use of the zoom, which reads its step once.
        Self.setPreferencesForThisProcess()
        try #require(TranscriberTheme.zoom.step == .percent150)
        try prepare()
        defer {
            window.contentView = nil
            MainThreadReads.shared.stop()
            try? FileManager.default.removeItem(at: recording)
        }
        controller.syncAppState()
        draw()
        try await settle(2_000)

        let meetingsPage = try await step("go to Meetings", budget: Budget.goToMeetings, reset: {
            state.selectedTab = .people
        }, arrived: { _ in
            state.selectedTab == .meetings && state.meetingsNavigationState == .browser
        }) { _ in controller.showMeetingsHome() }
        refreshes(on: "go to Meetings", meetingsPage, exactly: Budget.refreshesOnGoToMeetings)
        limit("connections on go to Meetings", meetingsPage.connections, atMost: Budget.connections)

        let folder = try await step("open a folder", budget: Budget.openFolder, reset: {
            try await showList()
        }, arrived: { index in
            state.folderBrowserLocation == .folder(folders[index % 2])
        }) { index in
            controller.openFolderBrowser(.folder(folders[index % 2]))
        }
        limit("connections on open a folder", folder.connections, atMost: Budget.connections)
        let subfolder = try await step("open a subfolder", budget: Budget.openSubfolder, reset: {
            try await showList()
        }, arrived: { index in
            state.folderBrowserLocation == .folder(subfolders[index % 2])
        }) { index in
            controller.openFolderBrowser(.folder(subfolders[index % 2]))
        }
        limit("connections on open a subfolder", subfolder.connections, atMost: Budget.connections)

        // The step before leaves a subfolder selected. Opening a meeting keeps it, and Back would
        // return there, so the browser goes to All meetings first.
        try await showList()
        let back = try await step("back to the list", budget: Budget.backToList, reset: {
            controller.showMeetingDocument(id: middle)
        }, arrived: { _ in
            // The open meeting keeps the location, so the location alone says nothing about Back.
            // It must still be All meetings: a subfolder would show columns, not the list.
            state.meetingsNavigationState == .browser && state.folderBrowserLocation == .all
        }) { _ in controller.stepPage(forward: false) }
        refreshes(on: "back to the list", back, exactly: Budget.refreshesOnBackToList)

        for (name, id, budget) in [
            ("open a middle meeting", middle, Budget.openMiddleMeeting),
            ("open the longest meeting", longest, Budget.openLongestMeeting),
        ] {
            let opened = try await step(name, budget: budget, reset: {
                try await showList()
            }, arrived: { _ in
                state.meetingsNavigationState == .document(id)
            }) { _ in
                controller.showMeetingDocument(id: id)
            }
            limit("transcript builds on \(name)", opened.transcripts, atMost: Budget.transcriptBuildsOnNotes)
            limit("connections on \(name)", opened.connections, atMost: Budget.connections)
        }
        // A page that opens on its transcript builds it, or none above would prove nothing.
        let buildsBefore = PerformanceCounters.value(.transcriptBuild)
        controller.showMeetingDocument(id: withoutSummary)
        draw()
        try await settle()
        try #require(PerformanceCounters.value(.transcriptBuild) > buildsBefore, "transcript builds are not counted")

        try await showList()
        let field = try #require(views(host).compactMap { $0 as? NSTextField }.first { $0.isEditable })
        window.makeFirstResponder(field)
        try await settle()
        let editor = try #require(window.firstResponder as? NSTextView)
        let word = Array("agenda")
        let letter = try await step("letter in the list search", budget: Budget.letterInListSearch, arrived: { index in
            editor.string == String(word[...index])
        }) { index in
            editor.insertText(String(word[index]), replacementRange: NSRange(location: NSNotFound, length: 0))
        }
        limit("connections on a letter in the list search", letter.connections, atMost: Budget.connections)
        editor.selectAll(nil)
        editor.insertText("", replacementRange: editor.selectedRange())
        window.makeFirstResponder(nil)

        let worker = controller.globalSearchWorker
        let day = Date(timeIntervalSince1970: 1_750_000_000)
        let mainThread = PerformanceCounters.mainThread(library)
        let searchesBefore = PerformanceCounters.value(.globalSearch, scope: library)
        let onMainBefore = PerformanceCounters.value(.globalSearch, scope: mainThread)
        _ = try await step("letter in global search", budget: Budget.letterInGlobalSearch) { index in
            let query = GlobalSearchQuery(
                text: String("agenda".prefix(index + 1)),
                from: day.addingTimeInterval(-90 * 86_400), until: day.addingTimeInterval(86_400))
            _ = try await worker.searchResponse(query)
        }
        // The six searches must be counted, or none on the main thread would prove nothing.
        try #require(PerformanceCounters.value(.globalSearch, scope: library) - searchesBefore == 6)
        limit("searches on the main thread",
              PerformanceCounters.value(.globalSearch, scope: mainThread) - onMainBefore, atMost: 0)

        try await showList()
        func arrowDown() -> Bool {
            let monitor = views(host).compactMap { $0 as? TranscriberKeyMonitor.MonitorView }
                .first { $0.configuration?.isActive == true }
            return monitor?.configuration?.handler(.moveDown, .none) == true
        }
        try #require(arrowDown(), "no list took the arrow key")
        let arrow = try await step("arrow key in the list", budget: Budget.arrowKey) { _ in
            try #require(arrowDown(), "the list did not take the arrow key")
        }
        // The key moves the highlight, so the list is drawn. That also shows that drawings are counted.
        try #require(arrow.drawings > 0, "the drawings of the list are not counted")
        limit("width measurements on an arrow key", arrow.measurements, atMost: Budget.measurementsOnArrowKey)

        // The list is the widest scroll view with room for all six repeats. Each one brings 600
        // points of rows into view that were not drawn before.
        try await showList()
        let widest = views(host).compactMap { $0 as? NSScrollView }
            .filter { ($0.documentView?.frame.height ?? 0) > $0.contentView.bounds.height + 3_600 }
            .max { $0.frame.width < $1.frame.width }
        let list = try #require(widest, "no list is long enough to scroll")
        func scrollList(to y: CGFloat) {
            list.contentView.scroll(to: NSPoint(x: list.contentView.bounds.minX, y: y))
            list.reflectScrolledClipView(list.contentView)
        }
        scrollList(to: 0)
        _ = try await step("scroll the list by 600 points", budget: Budget.scrollList) { index in
            scrollList(to: CGFloat(index + 1) * 600)
        }
        // Rows that turn out taller than expected may move the list a little.
        try #require(list.contentView.bounds.minY > 3_000, "the list did not stay where it was scrolled")
        scrollList(to: 0)

        let refresh = try await step("unchanged refresh", budget: Budget.unchangedRefresh) { _ in
            controller.syncAppState()
        }
        limit("connections on an unchanged refresh", refresh.connections, atMost: Budget.connections)
        limit("list drawings on an unchanged refresh", refresh.drawings, atMost: Budget.drawingsWithoutChange)

        try await showList()
        try await settle(1_500)
        let drawingsBefore = PerformanceCounters.value(.meetingsListDrawing)
        try await perSecond("list at rest, per second", budget: Budget.listAtRest)
        limit("list drawings at rest", PerformanceCounters.value(.meetingsListDrawing) - drawingsBefore,
              atMost: Budget.drawingsWithoutChange)

        controller.showMeetingDocument(id: recorded)
        draw()
        try await settle(2_000)
        try await perSecond("paused recording at rest, per second", budget: Budget.pausedRecordingAtRest)
        let model = MeetingPlaybackModel()
        try model.load(url: recording)
        var announcements = 0
        let watch = model.objectWillChange.sink { announcements += 1 }
        for _ in 0..<20 { model.tick() }
        watch.cancel()
        limit("announcements in 20 ticks while paused", announcements, atMost: Budget.announcementsWhilePaused)

        func openAndClose(_ ids: ArraySlice<Int64>) async throws {
            for id in ids {
                controller.showMeetingDocument(id: id)
                draw()
                try await settle(60)
                controller.stepPage(forward: false)
                try #require(state.meetingsNavigationState == .browser, "back stayed on the meeting")
                draw()
                try await settle(60)
            }
        }
        // Back goes to the page before, so the list has to be that page.
        try await showList()
        // Ten meetings first, so what the first page loads once is not counted as growth.
        try await openAndClose(meetings[1..<11])
        try await settle(1_500)
        let memory = Self.footprint()
        try await openAndClose(meetings[11..<61])
        try await settle(1_500)
        let growth = Self.footprint() - memory
        print("BUDGET memory growth \(String(format: "%.1f", growth)) MB limit \(Budget.memoryGrowthMB)")
        #expect(growth <= Budget.memoryGrowthMB)
        print("BUDGET done, \(failures) instruction failures")
    }
}
