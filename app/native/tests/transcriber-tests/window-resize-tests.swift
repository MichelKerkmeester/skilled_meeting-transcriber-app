// ───────────────────────────────────────────────────────────────
// MODULE: Window Resize Tests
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

// What a width change costs on every main page. The suite hosts the real dashboard over an
// invented library, in a window that is never shown, at 150 percent, and steps the width in
// 8 point steps from 1500 down to 1100 and back. It prints one table line per page and fails on
// nothing but a crash: the numbers say what a step did, and any budget is judged from them
// rather than guessed here.
//
// Like the performance budget, the suite measures in a process of its own, because instructions,
// counters and the zoom belong to the whole process and the gate runs its suites side by side.
// Its zoom and view settings stay in that process's memory.

/// The environment key that marks the process that measures. Its value is that process's home.
private let resizeHomeKey = "TRANSCRIBER_RESIZE_HOME"

@Suite("Window resize", .serialized)
struct WindowResizeTests {
    @Test("every main page while the window changes width")
    @MainActor
    func pagesWhileResizing() async throws {
        if let home = ProcessInfo.processInfo.environment[resizeHomeKey] {
            try await WindowResizeMeasure(home: URL(fileURLWithPath: home, isDirectory: true)).run()
        } else {
            try await runAlone()
        }
    }

    private func runAlone() async throws {
        let home = FileManager.default.temporaryDirectory
            .appendingPathComponent("window-resize-\(UUID().uuidString)", isDirectory: true)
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
        arguments += ["--filter", "WindowResizeTests"]

        let log = home.appendingPathComponent("resize.log")
        FileManager.default.createFile(atPath: log.path, contents: nil)
        let output = try FileHandle(forWritingTo: log)
        defer { try? output.close() }
        let child = Process()
        child.executableURL = URL(fileURLWithPath: CommandLine.arguments[0])
        child.arguments = arguments
        var environment = ProcessInfo.processInfo.environment
        environment[resizeHomeKey] = home.path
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
        let report = text.split(separator: "\n").filter { $0.hasPrefix("RESIZE") }
        report.forEach { print($0) }
        #expect(report.contains { $0.hasPrefix("RESIZE done") }, "the measuring process did not finish:\n\(text.suffix(4000))")
        #expect(status == 0, "the measuring process failed:\n\(report.joined(separator: "\n"))\n\(text.suffix(4000))")
    }
}

// MARK: - The measuring process

@MainActor
private final class WindowResizeMeasure {
    private let home: URL
    private var controller: TranscriberController!
    private var window: NSWindow!
    private var host: NSHostingView<AnyView>!
    private var meetings: [Int64] = []
    private var recorded: Int64 = 0
    private var recording: URL!
    /// The scope the counters of this library use.
    private var library = ""
    private var state: AppState { controller.appState }
    private var zoom: TranscriberZoom { TranscriberTheme.zoom }

    init(home: URL) {
        self.home = home
    }

    // MARK: Fixture

    /// The zoom and the view the suite measures with, for this process only. A home of its own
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

        var folders: [Int64] = []
        var subfolders: [Int64] = []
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
        for index in 0..<220 {
            let characters = index == 0 ? 100_000 : 1_000 + index * 40
            let when = start.addingTimeInterval(-Double(index) * 5_400)
            let id = try store.insertMeeting(
                title: "Invented meeting \(index)", calendarEventID: nil,
                startTime: when, endTime: when.addingTimeInterval(1_800),
                rawTranscript: Self.transcript(characters: characters),
                formattedNotes: index == 219 ? "" : "## Summary\n\nInvented notes \(index).\n\n- [ ] An invented task\n- A second line",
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
        recorded = meetings[100]
        library = store.resolvedDatabaseURL.path
        // A wrong scope or a release build would count nothing and pass every limit.
        try #require(connections() > 0, "the connections of this library are not counted")
        // The app does this in `start()`, which the suite never calls. Without it every read opens
        // a connection of its own.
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

        let size = NSSize(width: 1_500, height: 800)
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
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("resize-silence-\(UUID().uuidString).wav")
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

    private func settle(_ milliseconds: Int = 120) async throws {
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
    private static func milliseconds() -> Double { Double(DispatchTime.now().uptimeNanoseconds) / 1e6 }

    private func connections() -> Int { PerformanceCounters.value(.mainThreadConnection, scope: library) }

    private static func median(_ values: [Double]) -> Double { values.sorted()[values.count / 2] }

    /// The widths of one drag: 1500 down to 1100 in 8 point steps and back up again.
    private static func dragWidths() -> [CGFloat] {
        var widths: [CGFloat] = []
        var width: CGFloat = 1_500
        while width >= 1_100 {
            widths.append(width)
            width -= 8
        }
        width = 1_108
        while width <= 1_500 {
            widths.append(width)
            width += 8
        }
        return widths
    }

    /// Hosts one page in the never-shown window and steps its width through one drag, printing
    /// the table line for the page. `prepare` puts the app state where the page draws, before the
    /// first layout of the new host.
    /// `loaded` counts a page that has all it shows. Without it a busy machine resizes the loading
    /// picture, which costs almost three times as much as the page itself.
    private func measure(page name: String, preset: MeetingsFolderBrowserRenderState? = nil,
                         loaded: PerformanceCounters.Name? = nil,
                         prepare: () -> Void) async throws {
        let root = DashboardRootView(appState: state, controller: controller)
        let content: AnyView
        if let preset {
            content = AnyView(root.environment(\.meetingsFolderBrowserRender, preset))
        } else {
            content = AnyView(root)
        }
        host = NSHostingView(rootView: content)
        window.contentView = host
        host.frame = NSRect(origin: .zero, size: window.contentRect(forFrameRect: window.frame).size)
        let loadsBefore = loaded.map { PerformanceCounters.value($0) } ?? 0
        prepare()
        draw()
        try await settle(400)
        draw()
        if let loaded {
            for _ in 0..<600 where PerformanceCounters.value(loaded) == loadsBefore {
                try await settle(50)
                draw()
            }
            try #require(PerformanceCounters.value(loaded) > loadsBefore, "\(name) never had its content")
            // The entrance of the new content ends before the drag starts.
            try await settle(1_000)
            draw()
        }

        let height = window.contentRect(forFrameRect: window.frame).height
        let publicationsBefore = zoom.publicationCount
        let readsBefore = TranscriberZoom.factorReadCount
        let iconsBefore = PerformanceCounters.value(.phosphorPathBuilds)
        let dragsBefore = PerformanceCounters.value(.folderDragTargetReductions)
        var times: [Double] = []
        var instructions: [Double] = []
        var reads: [Double] = []
        // One drag, bracketed the way the window controller brackets a live resize.
        zoom.liveResizeBegan()
        for width in Self.dragWidths() {
            let frame = NSRect(x: -20_000, y: -20_000, width: width, height: height)
            let started = Self.milliseconds()
            let instructionsBefore = Self.instructions()
            let stepReadsBefore = TranscriberZoom.factorReadCount
            window.setFrame(frame, display: false)
            host.frame = NSRect(origin: .zero, size: window.contentRect(forFrameRect: frame).size)
            // The one call the window controller makes on every resize notification.
            zoom.windowWidthChanged(to: window.contentRect(forFrameRect: frame).width)
            draw()
            times.append(Self.milliseconds() - started)
            instructions.append(Self.instructions() - instructionsBefore)
            reads.append(Double(TranscriberZoom.factorReadCount - stepReadsBefore))
            // A real drag runs the run loop between two mouse events, so the tree settles here.
            try await settle(8)
        }
        zoom.liveResizeEnded()
        draw()
        try await settle(200)

        let scaleChanges = zoom.publicationCount - publicationsBefore
        print("RESIZE page=\(name) median_ms=\(String(format: "%.1f", Self.median(times)))"
            + " worst_ms=\(String(format: "%.1f", times.max() ?? 0))"
            + " median_instr=\(String(format: "%.1f", Self.median(instructions)))"
            + " scale_changes=\(scaleChanges)")
        // Extra diagnostics beside the table line. The reads stand for the view bodies that
        // re-read a length, because SwiftUI offers no counter of its own for bodies.
        print("RESIZE reads page=\(name) median=\(Int(Self.median(reads)))"
            + " worst=\(Int(reads.max() ?? 0)) total=\(TranscriberZoom.factorReadCount - readsBefore)")
        print("RESIZE icons page=\(name) builds=\(PerformanceCounters.value(.phosphorPathBuilds) - iconsBefore)")
        print("RESIZE drag page=\(name) reductions=\(PerformanceCounters.value(.folderDragTargetReductions) - dragsBefore)")
    }

    // MARK: The pages

    func run() async throws {
        // Before the first use of the zoom, which reads its step once.
        Self.setPreferencesForThisProcess()
        try #require(TranscriberTheme.zoom.step == .percent150)
        zoom.followsWindowWidth = true
        TranscriberZoom.countsFactorReads = true
        try prepare()
        defer {
            window.contentView = nil
            MainThreadReads.shared.stop()
            TranscriberZoom.countsFactorReads = false
            try? FileManager.default.removeItem(at: recording)
        }
        controller.syncAppState()
        draw()
        try await settle(1_500)

        try await measure(page: "today", prepare: { controller.showMeetingsHome() })
        try await measure(page: "meetings-list", preset: MeetingsFolderBrowserRenderState(view: .list),
                          prepare: { controller.showMeetingsHome() })
        try await measure(page: "meetings-columns", preset: MeetingsFolderBrowserRenderState(view: .columns),
                          prepare: { controller.showMeetingsHome() })
        try await measure(page: "meetings-gallery", preset: MeetingsFolderBrowserRenderState(view: .icons),
                          prepare: { controller.showMeetingsHome() })
        try await measure(page: "meeting-page", prepare: { controller.showMeetingDocument(id: recorded) })
        try await measure(page: "dictations", prepare: {
            state.meetingsNavigationState = .browser
            state.selectedTab = .dictations
        })
        try await measure(page: "insights", loaded: .insightsLoads, prepare: {
            state.meetingsNavigationState = .browser
            state.selectedTab = .insights
        })
        try await measure(page: "models", prepare: {
            state.meetingsNavigationState = .browser
            state.selectedTab = .models
            // The tab alone opens the section shown last, which is General.
            state.selectedSettingsTab = .models
        })
        try await measure(page: "settings", prepare: {
            state.meetingsNavigationState = .browser
            state.selectedTab = .settings
            state.selectedSettingsTab = .general
        })
        try await measure(page: "templates", prepare: {
            state.meetingsNavigationState = .browser
            state.selectedTab = .templates
        })
        print("RESIZE done")
    }
}

// MARK: - The repairs

/// The behaviour every repair of a resize cause must keep. These tests run in the ordinary gate
/// process, next to the measuring suite, and each one uses a zoom or a store of its own so no
/// test touches another suite's state.
@Suite("Window resize repairs", .serialized)
struct WindowResizeRepairTests {
    /// A zoom of its own, so a test never touches the process-wide one.
    private func makeZoom() throws -> (zoom: TranscriberZoom, defaults: UserDefaults, suite: String) {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        let zoom = TranscriberZoom(defaults: defaults)
        zoom.followsWindowWidth = true
        return (zoom, defaults, suite)
    }

    @Test("a held drag publishes nothing until it ends and rests where step by step publishing rests")
    @MainActor
    func heldDragRestsWhereStepPublishingRests() throws {
        let sequences: [[CGFloat]] = [
            (0...50).map { CGFloat(1_500 - 8 * $0) },
            (0...50).map { CGFloat(1_100 + 8 * $0) },
            // A drag that reverses direction before it ends.
            [1_500, 1_400, 1_300, 1_500, 1_400, 1_100, 1_500].map { CGFloat($0) },
            // A drag that never leaves one step of the curve.
            [1_500, 1_500, 1_500].map { CGFloat($0) },
        ]
        for sequence in sequences {
            let (held, heldDefaults, heldSuite) = try makeZoom()
            let (stepped, steppedDefaults, steppedSuite) = try makeZoom()
            defer {
                heldDefaults.removePersistentDomain(forName: heldSuite)
                steppedDefaults.removePersistentDomain(forName: steppedSuite)
            }
            // The width every window reports when it opens, before any drag.
            held.windowWidthChanged(to: 1_500)
            stepped.windowWidthChanged(to: 1_500)
            #expect(held.scale == stepped.scale)
            held.liveResizeBegan()
            let resting = held.scale
            for width in sequence {
                held.windowWidthChanged(to: width)
                stepped.windowWidthChanged(to: width)
                // Nothing reaches the tree while the drag runs.
                #expect(held.scale == resting)
            }
            held.liveResizeEnded()
            // The drag rests on exactly the scale the same reports published one by one.
            #expect(held.scale == stepped.scale)
        }
    }

    @Test("an equal scale publishes nothing")
    @MainActor
    func equalScalePublishesNothing() throws {
        let (zoom, defaults, suite) = try makeZoom()
        defer { defaults.removePersistentDomain(forName: suite) }
        // The first width rests on the scale the model already holds, so it publishes nothing.
        zoom.windowWidthChanged(to: 1_500)
        #expect(zoom.publicationCount == 0)
        // A report inside the hysteresis band moves no step of the curve.
        zoom.windowWidthChanged(to: 1_504)
        #expect(zoom.publicationCount == 0)
        zoom.setScale(zoom.scale)
        #expect(zoom.publicationCount == 0)
        zoom.setScale(1.25)
        #expect(zoom.publicationCount == 1)
        zoom.setScale(1.25)
        #expect(zoom.publicationCount == 1)
        // A width the curve answers with a new step publishes exactly once.
        zoom.windowWidthChanged(to: 1_100)
        #expect(zoom.publicationCount == 2)
        #expect(zoom.scale == 0.92)
    }

    @Test("ending a resize that never began publishes nothing")
    @MainActor
    func endWithoutBeginPublishesNothing() throws {
        let (zoom, defaults, suite) = try makeZoom()
        defer { defaults.removePersistentDomain(forName: suite) }
        zoom.windowWidthChanged(to: 1_500)
        let before = zoom.publicationCount
        zoom.liveResizeEnded()
        #expect(zoom.publicationCount == before)
    }

    /// Two paths draw the same artwork when every element agrees to a thousandth of a point.
    /// A cached path is transformed per ask, and a transform can move a point by one ulp, which
    /// no eye can see and no exact comparison should chase.
    private func sameArtwork(_ a: Path, _ b: Path) -> Bool {
        var ae: [Path.Element] = []
        var be: [Path.Element] = []
        a.forEach { ae.append($0) }
        b.forEach { be.append($0) }
        guard ae.count == be.count else { return false }
        func close(_ p: CGPoint, _ q: CGPoint) -> Bool {
            abs(p.x - q.x) <= 0.001 && abs(p.y - q.y) <= 0.001
        }
        for (x, y) in zip(ae, be) {
            switch (x, y) {
            case let (.move(p), .move(q)), let (.line(p), .line(q)):
                guard close(p, q) else { return false }
            case let (.quadCurve(p, pc), .quadCurve(q, qc)):
                guard close(p, q), close(pc, qc) else { return false }
            case let (.curve(p, c1, c2), .curve(q, d1, d2)):
                guard close(p, q), close(c1, d1), close(c2, d2) else { return false }
            case (.closeSubpath, .closeSubpath):
                continue
            default:
                return false
            }
        }
        return true
    }

    @Test("a glyph path is built once and every later ask draws the same artwork")
    @MainActor
    func glyphPathIsBuiltOnce() {
        let frame = CGRect(x: 0, y: 0, width: 16, height: 16)
        let shape = TranscriberPhosphorShape(name: .gearSix, weight: .bold)
        let first = shape.path(in: frame)
        // A later ask for a moved frame draws the same artwork, only translated.
        let moved = shape.path(in: CGRect(x: 40, y: 24, width: 16, height: 16))
        #expect(sameArtwork(moved, first.applying(CGAffineTransform(translationX: 40, y: 24))))
        // Asking again changes nothing, so the cache returns what it kept.
        #expect(shape.path(in: frame) == first)
        // The cache keeps keys apart: another glyph draws another path.
        let other = TranscriberPhosphorShape(name: .warning, weight: .bold).path(in: frame)
        #expect(other != first)
        // Another weight of the same glyph is its own key.
        let filled = TranscriberPhosphorShape(name: .gearSix, weight: .fill).path(in: frame)
        #expect(filled != first)
        // A badged glyph is stable across asks at the same frame and keeps badges apart.
        let badged = TranscriberPhosphorBadgedShape(name: .gearSix, weight: .bold, badge: .plus)
        let badgedFirst = badged.path(in: frame)
        #expect(badged.path(in: frame) == badgedFirst)
        let otherBadge = TranscriberPhosphorBadgedShape(name: .gearSix, weight: .bold, badge: .gear)
            .path(in: frame)
        #expect(otherBadge != badgedFirst)
    }

    @Test("drag targets are collected only while a drag runs")
    @MainActor
    func dragTargetsOnlyWhileDragging() async throws {
        let appState = AppState()
        let folderID: Int64 = 42
        let model = DragTargetProbeModel()
        let host = NSHostingView(rootView: DragTargetProbe(appState: appState, folderID: folderID, model: model))
        // Far outside every screen and never ordered in.
        let window = NSWindow(
            contentRect: NSRect(x: -20_000, y: -20_000, width: 400, height: 400),
            styleMask: [.titled], backing: .buffered, defer: false)
        window.contentView = host
        defer { window.contentView = nil }

        func layout() async throws {
            host.layoutSubtreeIfNeeded()
            CATransaction.flush()
            try await Task.sleep(for: .milliseconds(50))
        }
        try await layout()

        // No drag: no row writes the preference, so nothing reduces it and no anchor arrives.
        let before = PerformanceCounters.value(.folderDragTargetReductions)
        try await layout()
        #expect(PerformanceCounters.value(.folderDragTargetReductions) == before)
        #expect(model.anchor == nil)

        // A drag with this row as its target publishes the row's frame.
        let provider = appState.folderDrag.begin(.folder(folderID))
        appState.folderDrag.target = folderID
        try await layout()
        // One row alone is handed up without a reduction, so the anchor is the proof.
        #expect(model.anchor != nil)
        _ = provider

        // The drag ends: the preference leaves again and the anchor clears.
        appState.folderDrag.clear()
        try await layout()
        #expect(model.anchor == nil)
    }

    @Test("a frame is kept only for a change the person finished")
    func frameIsKeptOnlyForAFinishedChange() {
        // The person's own resting change keeps the frame.
        #expect(DashboardFrameStore.savesFrame(isPlacingWindow: false, isFullScreen: false,
                                               holdsCompactFrame: false, inLiveResize: false))
        // Every step of a drag on the top or left edge also moves the window, and none of those
        // steps may write the preference.
        #expect(!DashboardFrameStore.savesFrame(isPlacingWindow: false, isFullScreen: false,
                                                holdsCompactFrame: false, inLiveResize: true))
        // The app placing the window itself, full screen and the narrow frame beside a call keep
        // their own rules.
        #expect(!DashboardFrameStore.savesFrame(isPlacingWindow: true, isFullScreen: false,
                                                holdsCompactFrame: false, inLiveResize: false))
        #expect(!DashboardFrameStore.savesFrame(isPlacingWindow: false, isFullScreen: true,
                                                holdsCompactFrame: false, inLiveResize: false))
        #expect(!DashboardFrameStore.savesFrame(isPlacingWindow: false, isFullScreen: false,
                                                holdsCompactFrame: true, inLiveResize: false))
    }

    @Test("the folder tree is built once per change of its inputs")
    @MainActor
    func folderTreeBuiltOncePerChange() {
        let memo = FolderTreeMemo()
        let folders = [
            MeetingFolder(id: 1, name: "Invented folder", parentID: nil, createdAt: "2026-01-01"),
            MeetingFolder(id: 2, name: "Invented subfolder", parentID: 1, createdAt: "2026-01-01"),
            MeetingFolder(id: 3, name: "Invented second folder", parentID: nil, createdAt: "2026-01-01"),
        ]
        let first = memo.tree(folders: folders, collapsed: [])
        #expect(memo.buildCount == 1)
        // A pass that changes no input reuses the tree.
        let again = memo.tree(folders: folders, collapsed: [])
        #expect(memo.buildCount == 1)
        #expect(again.visibleFolders.map(\.id) == first.visibleFolders.map(\.id))
        #expect(again.depth(of: folders[1]) == first.depth(of: folders[1]))
        // A changed input builds once more, and the tree answers the change.
        let folded = memo.tree(folders: folders, collapsed: [1])
        #expect(memo.buildCount == 2)
        #expect(folded.visibleFolders.map(\.id) == [1, 3])
        // The next unchanged pass reuses that tree too.
        _ = memo.tree(folders: folders, collapsed: [1])
        #expect(memo.buildCount == 2)
    }
}

// MARK: - Drag target probe

/// The state a hosted probe reads back, because a view struct cannot be read from outside.
@MainActor @Observable
private final class DragTargetProbeModel {
    var anchor: Anchor<CGRect>?
}

/// One row that publishes its frame as a drag target through the same helper the sidebar uses.
private struct DragTargetProbe: View {
    let appState: AppState
    let folderID: Int64
    let model: DragTargetProbeModel

    var body: some View {
        Rectangle()
            .frame(width: 120, height: 28)
            .folderDragTarget(folderID, appState: appState)
            .onPreferenceChange(FolderDragTargetKey.self) { anchor in
                model.anchor = anchor
            }
    }
}
