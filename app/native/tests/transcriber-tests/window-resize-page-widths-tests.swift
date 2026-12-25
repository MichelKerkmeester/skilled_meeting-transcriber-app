// ───────────────────────────────────────────────────────────────
// MODULE: Window Resize Page Widths Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

// What a width step may rebuild on the Insights page. The page is hosted on its own in a window far
// outside every screen that is never ordered in, with a store, a home and defaults of this test's
// own. Ten steps inside one layout class must run the cards zero times.
//
// Counting bodies cannot prove that what the page shows still reaches the drawing, so after steps
// across each breakpoint and back, and after a change of the zoom and the data, the hosted page is
// compared with a freshly hosted page of the same state and width, by its accessibility nodes with
// their frames and by its bitmap. A page that stayed old differs from the fresh one and fails.

@Suite("Window resize page widths", .serialized)
struct WindowResizePageWidthsTests {
    @Test("the insights cards run zero times on a width step inside one layout class")
    @MainActor
    func insightsCardsRunZeroTimes() async throws {
        let fixture = try PageWidthFixture()
        defer { fixture.close() }
        try fixture.prepare()
        let invented = InventedInsights.self
        var current = invented.figures
        // Every hosted page opens its own stream, so the data change goes to all of them. A stream
        // whose host has closed ignores the yield.
        var continuations: [AsyncThrowingStream<InsightsFigures, Error>.Continuation] = []
        let loadFigures: (InsightsRange) -> AsyncThrowingStream<InsightsFigures, Error> = { _ in
            AsyncThrowingStream { cont in
                continuations.append(cont)
                cont.yield(current)
            }
        }
        // Pages other suites draw at the same time, and the fresh hosts of this test, count apart.
        let scope = fixture.home.path
        func page(counterScope: String = "") -> InsightsView {
            InsightsView(
                initialSection: .words,
                loadSnapshot: { _ in current.snapshot },
                loadFigures: loadFigures,
                loadCuriosity: { _, _ in nil },
                onBack: {}, onAsk: {}, onOpenDictations: {},
                counterScope: counterScope
            )
        }
        fixture.host(page(counterScope: scope), width: 1_000)
        fixture.draw()
        try await fixture.settle(1_000)
        fixture.draw()
        try await fixture.settle(200)

        let before = PerformanceCounters.value(.insightsCardRuns, scope: scope)
        try #require(before > 0, "the insights cards are not counted")

        // Ten steps inside the one layout class: no breakpoint, gap or column count moves here.
        for step in 1...10 {
            fixture.setWidth(1_000 - CGFloat(8 * step))
            fixture.draw()
            try await fixture.settle()
        }
        fixture.draw()
        try await fixture.settle(200)
        #expect(PerformanceCounters.value(.insightsCardRuns, scope: scope) == before,
                "a width step ran the insights cards")

        // The height belongs to the first-use message alone, so with figures it moves no card.
        for step in 1...5 {
            fixture.setHeight(800 - CGFloat(8 * step))
            fixture.draw()
            try await fixture.settle()
        }
        fixture.setHeight(800)
        fixture.draw()
        try await fixture.settle(200)
        #expect(PerformanceCounters.value(.insightsCardRuns, scope: scope) == before,
                "a height step ran the insights cards")

        // Down across every breakpoint of the page and back, comparing with a fresh host.
        try await fixture.stepWidths(from: 928, through: 400, by: -8)
        try await fixture.expectMatchesFreshHost(page(), label: "insights narrow")
        try await fixture.stepWidths(from: 400, through: 1_000, by: 8)
        try await fixture.expectMatchesFreshHost(page(), label: "insights back")

        // A zoom change still reaches the cards.
        let zoom = TranscriberTheme.zoom
        let resting = zoom.scale
        defer { zoom.setScale(resting) }
        zoom.setScale(resting == 1 ? 1.25 : 1)
        fixture.draw()
        try await fixture.settle(300)
        fixture.draw()
        try await fixture.expectMatchesFreshHost(page(), label: "insights zoomed")
        zoom.setScale(resting)
        fixture.draw()
        try await fixture.settle(300)
        try await fixture.expectMatchesFreshHost(page(), label: "insights rest")

        // A change of the data still reaches the cards.
        current = invented.laterFigures
        for cont in continuations { cont.yield(current) }
        fixture.draw()
        try await fixture.settle(500)
        fixture.draw()
        try await fixture.expectMatchesFreshHost(page(), label: "insights new data")
    }
}

// MARK: - Invented figures

/// The figures the Insights page is hosted with, all invented.
@MainActor
private enum InventedInsights {
    static let generatedAt = Date(timeIntervalSince1970: 1_750_000_000)

    static var figures: InsightsFigures {
        InsightsFigures(snapshot: snapshot(wordCount: 4_000, word: "invented"), isUpdating: false)
    }

    static var laterFigures: InsightsFigures {
        InsightsFigures(snapshot: snapshot(wordCount: 9_000, word: "later"), isUpdating: false)
    }

    private static func snapshot(wordCount: Int, word: String) -> InsightsSnapshot {
        let calendar = Calendar.current
        let end = calendar.startOfDay(for: generatedAt)
        var days: [InsightsDailyActivity] = []
        for offset in (0..<30).reversed() {
            let day = calendar.date(byAdding: .day, value: -offset, to: end) ?? end
            days.append(InsightsDailyActivity(date: day, words: wordCount / 30 + offset,
                                              meetings: offset % 3, meetingWords: 40 * (offset % 3),
                                              averageWPM: 120 + Double(offset)))
        }
        let totals = InsightsTotals(dictationWords: wordCount, dictationSessions: 12,
                                    meetingWords: 1_200, meetings: 10, averageWPM: 132,
                                    meetingDurationSeconds: 3_600)
        return InsightsSnapshot(
            range: .thirtyDays, generatedAt: generatedAt, lifetime: totals, selected: totals,
            dailyActivity: days, currentStreakDays: 4, longestStreakDays: 9,
            activeDaysInRange: days.count,
            dictationWords: [InsightsWordFrequency(word: word, count: 7)],
            meetingWords: [InsightsWordFrequency(word: "meeting", count: 3)],
            modelUsage: [InsightsUsage(id: "whisper:small", name: "Whisper", sessions: 4,
                                       words: wordCount, backend: "whisper")],
            appUsage: [InsightsUsage(id: "app.invented", name: "Invented App", sessions: 3,
                                     words: wordCount / 2, backend: "whisper")],
            meetingTypeUsage: [InsightsUsage(id: "type.invented", name: "Invented Type", sessions: 2,
                                             words: 400, backend: "whisper")]
        )
    }
}

// MARK: - The fixture

/// One node of a hosted page's accessibility tree, read through the selectors the rendered view
/// probe uses, plus the identifier and the label the probe reads.
@MainActor
private struct HostedNode {
    let node: NSObject

    private func object(_ name: String) -> Any? {
        let selector = NSSelectorFromString(name)
        return node.responds(to: selector) ? node.perform(selector)?.takeUnretainedValue() : nil
    }

    var identifier: String? { object("accessibilityIdentifier") as? String }
    var label: String? { object("accessibilityLabel") as? String }
    var children: [Any] { object("accessibilityChildren") as? [Any] ?? [] }

    /// The element's frame in screen coordinates.
    var frame: CGRect {
        let selector = NSSelectorFromString("accessibilityFrame")
        guard node.responds(to: selector) else { return .null }
        let method = unsafeBitCast(node.method(for: selector), to: (@convention(c) (AnyObject, Selector) -> CGRect).self)
        return method(node, selector)
    }

    static func all(_ node: Any) -> [HostedNode] {
        guard let node = node as? NSObject else { return [] }
        let element = HostedNode(node: node)
        return [element] + element.children.flatMap { all($0) }
    }
}

/// One accessibility node of a hosted page, with its frame relative to the window.
private struct PageNode: Equatable {
    let label: String?
    let identifier: String?
    let frame: CGRect
}

/// The complete content of one hosted page: its accessibility nodes and its bitmap.
private struct PageSnapshot {
    let nodes: [PageNode]
    let bitmap: NSBitmapImageRep
}

@MainActor
private final class PageWidthFixture {
    let home: URL
    private(set) var controller: TranscriberController!
    private(set) var window: NSWindow!
    private(set) var host: NSHostingView<AnyView>!
    private var contentHeight: CGFloat = 800
    private var previousDefaults: [String: Any]?
    private var previousEnhanced: Any?
    private let enhancedAttribute = NSAccessibility.Attribute(rawValue: "AXEnhancedUserInterface")
    var state: AppState { controller.appState }

    init() throws {
        home = FileManager.default.temporaryDirectory
            .appendingPathComponent("page-widths-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(
            at: home.appendingPathComponent("Library/Preferences"), withIntermediateDirectories: true)
        // Defaults of this test's own, held in the argument domain, which is searched first and
        // never stored. The previous values go back when the fixture closes.
        let defaults = UserDefaults.standard
        previousDefaults = defaults.volatileDomain(forName: UserDefaults.argumentDomain)
        var values = previousDefaults ?? [:]
        values[TranscriberZoom.preferenceKey] = TranscriberZoomStep.actualSize.rawValue
        values[MeetingsFolderBrowserMemory.storageKey] = ""
        values[SidebarOrder.preferenceKey] = ""
        defaults.setVolatileDomain(values, forName: UserDefaults.argumentDomain)
        // The accessibility tree of a window that is never shown, read the way the rendered view
        // probe reads it.
        _ = NSApplication.shared
        previousEnhanced = NSApp.accessibilityAttributeValue(enhancedAttribute)
        NSApp.accessibilitySetValue(true, forAttribute: enhancedAttribute)
    }

    func prepare() throws {
        // Nothing of the person's may be read: every path resolves under the temporary home.
        let support = home.appendingPathComponent("library", isDirectory: true)
        try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        let store = DictationStore(databaseURL: support.appendingPathComponent("transcriber.db"))
        try store.migrateIfNeeded()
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
        controller.syncAppState()
    }

    /// Hosts one page in a window far outside every screen that is never ordered in.
    func host<Content: View>(_ content: Content, width: CGFloat) {
        host = NSHostingView(rootView: AnyView(content))
        window = PinnedScaleWindow(
            contentRect: NSRect(x: -20_000, y: -20_000, width: width, height: contentHeight),
            styleMask: [.titled, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: .darkAqua)
        window.contentView = host
        contentHeight = window.contentRect(forFrameRect: window.frame).height
        host.frame = NSRect(origin: .zero, size: window.contentRect(forFrameRect: window.frame).size)
    }

    func setWidth(_ width: CGFloat) {
        let frame = NSRect(x: -20_000, y: -20_000, width: width, height: contentHeight)
        window.setFrame(frame, display: false)
        host.frame = NSRect(origin: .zero, size: window.contentRect(forFrameRect: frame).size)
    }

    func setHeight(_ height: CGFloat) {
        contentHeight = height
        setWidth(window.frame.width)
    }

    func draw() {
        host.layoutSubtreeIfNeeded()
        window.displayIfNeeded()
        CATransaction.flush()
    }

    func settle(_ milliseconds: Int = 60) async throws {
        try await Task.sleep(for: .milliseconds(milliseconds))
    }

    /// Walks the width through the given steps, drawing and settling between them as a drag does.
    func stepWidths(from start: Int, through end: Int, by step: Int) async throws {
        for width in stride(from: start, through: end, by: step) {
            setWidth(CGFloat(width))
            draw()
            try await settle(16)
        }
        draw()
        try await settle(200)
    }

    /// The whole hosting view, with every finite accessibility frame relative to the window.
    func snapshot(host: NSView, window: NSWindow) -> PageSnapshot? {
        NSApp.accessibilitySetValue(true, forAttribute: enhancedAttribute)
        let origin = window.contentRect(forFrameRect: window.frame).origin
        var nodes: [PageNode] = []
        for element in HostedNode.all(host) {
            let screen = element.frame
            guard screen.minX.isFinite, screen.maxX.isFinite,
                  screen.minY.isFinite, screen.maxY.isFinite else { continue }
            nodes.append(PageNode(label: element.label, identifier: element.identifier,
                                  frame: CGRect(x: screen.minX - origin.x, y: screen.minY - origin.y,
                                                width: screen.width, height: screen.height)))
        }
        nodes.sort { a, b in
            if a.frame.minY != b.frame.minY { return a.frame.minY < b.frame.minY }
            if a.frame.minX != b.frame.minX { return a.frame.minX < b.frame.minX }
            if (a.identifier ?? "") != (b.identifier ?? "") {
                return (a.identifier ?? "") < (b.identifier ?? "")
            }
            return (a.label ?? "") < (b.label ?? "")
        }
        let rect = NSRect(origin: .zero, size: host.bounds.size)
        guard let bitmap = host.bitmapImageRepForCachingDisplay(in: rect) else { return nil }
        host.cacheDisplay(in: rect, to: bitmap)
        return PageSnapshot(nodes: nodes, bitmap: bitmap)
    }

    func nodesEqual(_ a: [PageNode], _ b: [PageNode]) -> Bool {
        guard a.count == b.count else { return false }
        for (left, right) in zip(a, b) {
            guard left.label == right.label, left.identifier == right.identifier else { return false }
            guard framesEqual(left.frame, right.frame) else { return false }
        }
        return true
    }

    func framesEqual(_ a: CGRect, _ b: CGRect, tolerance: CGFloat = 0.5) -> Bool {
        abs(a.minX - b.minX) <= tolerance && abs(a.minY - b.minY) <= tolerance
            && abs(a.width - b.width) <= tolerance && abs(a.height - b.height) <= tolerance
    }

    /// Two bitmaps of a page, equal within a small tolerance per pixel. A few pixels may differ,
    /// which is what an animation frame changes. A page that stayed old differs by whole rows.
    func bitmapsEqual(_ a: NSBitmapImageRep, _ b: NSBitmapImageRep) -> Bool {
        guard a.pixelsWide == b.pixelsWide, a.pixelsHigh == b.pixelsHigh,
              a.samplesPerPixel == b.samplesPerPixel, a.bitsPerPixel == b.bitsPerPixel,
              let aData = a.bitmapData, let bData = b.bitmapData else { return false }
        let bytesPerPixel = max(1, a.bitsPerPixel / 8)
        let allowance = 100
        var mismatched = 0
        for y in 0..<a.pixelsHigh {
            let aRow = aData.advanced(by: y * a.bytesPerRow)
            let bRow = bData.advanced(by: y * b.bytesPerRow)
            for x in 0..<a.pixelsWide {
                let aPixel = aRow.advanced(by: x * bytesPerPixel)
                let bPixel = bRow.advanced(by: x * bytesPerPixel)
                var differs = false
                for byte in 0..<bytesPerPixel {
                    if abs(Int(aPixel[byte]) - Int(bPixel[byte])) > 4 { differs = true; break }
                }
                if differs {
                    mismatched += 1
                    if mismatched > allowance { return false }
                }
            }
        }
        return true
    }

    /// Hosts a fresh page of the same state and the width the window has now, next to the hosted
    /// one, and checks that the hosted page draws the same, by its accessibility nodes and by its
    /// bitmap. Polls until they agree, at most three seconds, so a busy machine does not fail.
    func expectMatchesFreshHost<Content: View>(_ content: Content, label: String) async throws {
        let freshHost = NSHostingView(rootView: AnyView(content))
        let size = window.contentRect(forFrameRect: window.frame).size
        let freshWindow = PinnedScaleWindow(
            contentRect: NSRect(x: -20_000, y: -20_000, width: size.width, height: size.height),
            styleMask: [.titled, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        freshWindow.isReleasedWhenClosed = false
        freshWindow.appearance = NSAppearance(named: .darkAqua)
        freshWindow.contentView = freshHost
        freshHost.frame = NSRect(origin: .zero, size: size)
        defer {
            freshWindow.contentView = nil
            freshWindow.close()
        }
        let deadline = ContinuousClock.now + .seconds(3)
        var nodesEqual = false
        var bitmapEqual = false
        var difference = ""
        while true {
            draw()
            freshHost.layoutSubtreeIfNeeded()
            freshWindow.displayIfNeeded()
            CATransaction.flush()
            if let mine = snapshot(host: host, window: window),
               let theirs = snapshot(host: freshHost, window: freshWindow) {
                nodesEqual = self.nodesEqual(mine.nodes, theirs.nodes)
                bitmapEqual = bitmapsEqual(mine.bitmap, theirs.bitmap)
                let pair = zip(mine.nodes, theirs.nodes).first {
                    $0.label != $1.label || $0.identifier != $1.identifier || !framesEqual($0.frame, $1.frame)
                }
                difference = "\(mine.nodes.count) and \(theirs.nodes.count) nodes, first \(String(describing: pair))"
            }
            if nodesEqual && bitmapEqual { return }
            if ContinuousClock.now >= deadline { break }
            try await Task.sleep(for: .milliseconds(50))
        }
        #expect(nodesEqual, "\(label): the hosted page did not draw the nodes a fresh host draws: \(difference)")
        #expect(bitmapEqual, "\(label): the hosted page did not draw the bitmap a fresh host draws")
    }

    func close() {
        if let window {
            window.contentView = nil
            window.close()
        }
        if let previousDefaults {
            UserDefaults.standard.setVolatileDomain(previousDefaults, forName: UserDefaults.argumentDomain)
        }
        NSApp.accessibilitySetValue(previousEnhanced, forAttribute: enhancedAttribute)
        try? FileManager.default.removeItem(at: home)
    }
}
