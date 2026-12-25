// ───────────────────────────────────────────────────────────────
// MODULE: Notes Editor Resize Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

/// Resize proofs for the notes overlay. Every window is far off screen and is never ordered in.
/// The note and all of its values are invented, and no speech model or network is involved.
@Suite("Notes editor resize", .serialized)
struct NotesEditorResizeTests {
    @Test("ten widths above the prose width restyle and redraw no decoration")
    @MainActor
    func wideWidthsDoNoDecorationWork() async throws {
        let fixture = NotesEditorResizeFixture(markdown: Self.inventedNote, width: 760)
        defer { fixture.close() }
        fixture.draw()
        try await fixture.settled()
        let session = try fixture.session()
        #expect(session.visibleBlocks.count == 40)
        let task = try #require(session.visibleBlocks.first { $0.kind == .task })
        let scope = task.id.uuidString
        try #require(PerformanceCounters.value(.notesDecorationRuns, scope: scope) > 0)
        // Counted for this editor alone, because other suites draw editors in the same process.
        let editorScope = session.controller.counterScope
        let blockScopes = session.visibleBlocks.map(\.id.uuidString)
        func decorationRuns() -> Int { blockScopes.reduce(0) { $0 + PerformanceCounters.value(.notesDecorationRuns, scope: $1) } }
        let restyles = PerformanceCounters.value(.notesEditorRestyles, scope: editorScope)
        let decorations = decorationRuns()

        for step in 1...10 {
            // The last step is a fraction of a point, which the overlay has to follow as well.
            let width = step == 10 ? 741.75 : 760 - CGFloat(step * 2)
            try #require(width > NotesEditorMetrics.proseWidth)
            fixture.setWidth(width)
            fixture.draw()
            try await fixture.settle(20)
        }
        try await fixture.settled()
        #expect(PerformanceCounters.value(.notesEditorRestyles, scope: editorScope) == restyles)
        #expect(decorationRuns() == decorations)
        #expect(session.editorWidth == 741.75)
    }

    @Test("a drag and its chip placement flips match fresh editors")
    @MainActor
    func dragMatchesFreshEditors() async throws {
        let fixture = NotesEditorResizeFixture(markdown: Self.inventedNote, width: 900)
        defer { fixture.close() }
        fixture.draw()
        try await fixture.settled()
        let session = try fixture.session()
        #expect(session.visibleBlocks.count == 40)
        var previousPlacement = session.controller.chipPlacement
        var flipCount = 0
        let downward = Array(stride(from: 900, through: 420, by: -20))
        let upward = Array(stride(from: 440, through: 700, by: 20))

        for width in downward + upward {
            fixture.setWidth(CGFloat(width))
            fixture.draw()
            try await fixture.settle(20)
            let placement = session.controller.chipPlacement
            let flipped = placement != previousPlacement
            if flipped { flipCount += 1 }
            if flipped || width == 700 {
                try await fixture.settled()
                try await compareWithFreshEditor(fixture, width: CGFloat(width),
                                                 label: "width \(width)")
            }
            previousPlacement = placement
        }
        #expect(flipCount > 0, "the drag did not cross a chip placement boundary")
    }

    @Test("task edits and zoom redraw the edited row and preserve its accessibility")
    @MainActor
    func taskChangesRedrawTheirRow() async throws {
        let fixture = NotesEditorResizeFixture(markdown: Self.inventedNote, width: 700)
        defer { fixture.close() }
        fixture.draw()
        try await fixture.settled()
        let session = try fixture.session()
        let task = try #require(session.visibleBlocks.first {
            $0.kind == .task && $0.task?.ownerSlug != nil
        })
        let index = try #require(session.visibleBlocks.firstIndex { $0.id == task.id })
        let scope = task.id.uuidString
        try #require(PerformanceCounters.value(.notesDecorationRuns, scope: scope) > 0)

        let doneLabels = fixture.labels().filter { $0 == "Mark as not done" }.count
        var runs = PerformanceCounters.value(.notesDecorationRuns, scope: scope)
        #expect(fixture.pressLabel("Mark as done"), "the invented open task has no tick")
        fixture.draw()
        try await fixture.settled()
        #expect(PerformanceCounters.value(.notesDecorationRuns, scope: scope) > runs)
        #expect(fixture.labels().filter { $0 == "Mark as not done" }.count == doneLabels + 1)
        #expect(!fixture.labels().contains("Mark as done"))
        #expect(session.controller.accessibilityLabel(forBlockAt: index)?.contains("checked") == true)

        runs = PerformanceCounters.value(.notesDecorationRuns, scope: scope)
        session.setOwner(blockID: task.id, person: "Jordan Vale")
        fixture.draw()
        try await fixture.settled()
        #expect(PerformanceCounters.value(.notesDecorationRuns, scope: scope) > runs)
        #expect(fixture.labels().contains("Owner, Jordan Vale"))
        #expect(!fixture.labels().contains("Owner, Avery Quinn"))
        #expect(session.controller.accessibilityLabel(forBlockAt: index)?.contains("owner jordan-vale") == true)

        let newDate = "2031-02-03"
        let due = try #require(TranscriberActionItemRowLogic.dueLabel(
            isoDate: newDate, reference: fixture.referenceDate))
        runs = PerformanceCounters.value(.notesDecorationRuns, scope: scope)
        session.setDue(blockID: task.id, isoDate: newDate)
        fixture.draw()
        try await fixture.settled()
        #expect(PerformanceCounters.value(.notesDecorationRuns, scope: scope) > runs)
        #expect(fixture.labels().contains("Due date, \(due)"))
        #expect(session.controller.accessibilityLabel(forBlockAt: index)?.contains("due \(newDate)") == true)

        let zoom = TranscriberTheme.zoom
        let restingScale = zoom.scale
        defer { zoom.setScale(restingScale) }
        let labelFrames = fixture.frames(label: "Mark as not done")
        runs = PerformanceCounters.value(.notesDecorationRuns, scope: scope)
        zoom.setScale(restingScale == 1 ? 1.25 : 1)
        fixture.draw()
        try await fixture.settled()
        #expect(PerformanceCounters.value(.notesDecorationRuns, scope: scope) > runs)
        // Zoom changes the drawing and its geometry, not the words VoiceOver reads.
        #expect(fixture.labels().contains("Mark as not done"))
        let zoomedFrames = fixture.frames(label: "Mark as not done")
        #expect(zoomedFrames.count == labelFrames.count)
        #expect(zip(labelFrames, zoomedFrames).contains { left, right in
            abs(left.width - right.width) > 0.5 || abs(left.height - right.height) > 0.5
                || abs(left.minX - right.minX) > 0.5 || abs(left.minY - right.minY) > 0.5
        })
    }

    @Test("decoration rows stand still over twenty widths and a hover")
    @MainActor
    func decorationRowsOnlyMoveWithGeometry() async throws {
        let fixture = NotesEditorResizeFixture(markdown: Self.inventedNote, width: 760)
        defer { fixture.close() }
        fixture.draw()
        try await fixture.settled()
        let session = try fixture.session()
        let scope = session.controller.counterScope
        let initialRuns = PerformanceCounters.value(.notesDecorationRowsRuns, scope: scope)
        try #require(initialRuns > 0)
        let task = try #require(session.visibleBlocks.first { $0.kind == .task })
        let above = (1...10).map { 760 - CGFloat($0 * 2) }
        let below = (1...10).map { 710 - CGFloat($0 * 20) }
        #expect(above.allSatisfy { $0 > NotesEditorMetrics.proseWidth })
        #expect(below.allSatisfy { $0 < NotesEditorMetrics.proseWidth })

        for width in above + below {
            fixture.setWidth(width)
            fixture.draw()
            try await fixture.settle(20)
        }
        try await fixture.settled()
        #expect(PerformanceCounters.value(.notesDecorationRowsRuns, scope: scope) == initialRuns)

        session.hoveredBlockID = task.id
        fixture.draw()
        try await fixture.settled()
        #expect(PerformanceCounters.value(.notesDecorationRowsRuns, scope: scope) == initialRuns)
    }

    @Test("dragged decoration accessibility matches fresh editors before and after a task toggle")
    @MainActor
    func draggedDecorationAccessibilityMatchesFreshEditors() async throws {
        let fixture = NotesEditorResizeFixture(markdown: Self.inventedNote, width: 900)
        defer { fixture.close() }
        fixture.draw()
        try await fixture.settled()
        #expect(fixture.frames(label: "Mark as done").count == 1)
        #expect(!fixture.frames(label: "Owner, Avery Quinn").isEmpty)
        #expect(!fixture.frames(label: "Play from 05:00").isEmpty)
        #expect(!fixture.frames(label: "Play from 06:00").isEmpty)
        #expect(!fixture.frames(label: "•").isEmpty)
        #expect(!fixture.frames(label: "01").isEmpty)
        let widths: [CGFloat] = [900, 700, 520, 420]

        for width in widths {
            fixture.setWidth(width)
            fixture.draw()
            try await fixture.settled()
            try await compareDecorationAccessibilityWithFreshEditor(fixture, width: width,
                                                                    togglesTask: false,
                                                                    label: "before toggle at \(width)")
        }

        #expect(fixture.pressLabel("Mark as done"), "the invented open task has no tick")
        fixture.draw()
        try await fixture.settled()
        let toggledWidths: [CGFloat] = [420, 520, 700, 900]
        for width in toggledWidths {
            fixture.setWidth(width)
            fixture.draw()
            try await fixture.settled()
            try await compareDecorationAccessibilityWithFreshEditor(fixture, width: width,
                                                                    togglesTask: true,
                                                                    label: "after toggle at \(width)")
        }
    }

    @Test("an owner change redraws the decoration rows")
    @MainActor
    func ownerChangeRedrawsDecorationRows() async throws {
        let fixture = NotesEditorResizeFixture(markdown: Self.inventedNote, width: 700)
        defer { fixture.close() }
        fixture.draw()
        try await fixture.settled()
        let session = try fixture.session()
        let task = try #require(session.visibleBlocks.first {
            $0.kind == .task && $0.task?.ownerSlug != nil
        })
        let scope = session.controller.counterScope
        let runs = PerformanceCounters.value(.notesDecorationRowsRuns, scope: scope)
        try #require(runs > 0)

        session.setOwner(blockID: task.id, person: "Jordan Vale")
        fixture.draw()
        try await fixture.settled()
        #expect(PerformanceCounters.value(.notesDecorationRowsRuns, scope: scope) > runs)
        #expect(fixture.labels().contains("Owner, Jordan Vale"))
    }

    @MainActor
    private func compareDecorationAccessibilityWithFreshEditor(_ moved: NotesEditorResizeFixture,
                                                               width: CGFloat, togglesTask: Bool,
                                                               label: String) async throws {
        let fresh = NotesEditorResizeFixture(markdown: moved.markdown, width: width)
        defer { fresh.close() }
        fresh.draw()
        try await fresh.settled()
        if togglesTask {
            #expect(fresh.pressLabel("Mark as done"), "the fresh invented open task has no tick")
            fresh.draw()
            try await fresh.settled()
        }
        expectSameDecorationAccessibility(moved, fresh, label: label)
    }

    @MainActor
    private func compareWithFreshEditor(_ moved: NotesEditorResizeFixture, width: CGFloat,
                                        label: String) async throws {
        let fresh = NotesEditorResizeFixture(markdown: moved.markdown, width: width)
        defer { fresh.close() }
        fresh.draw()
        try await fresh.settled()
        let movedSession = try moved.session()
        let freshSession = try fresh.session()
        let expected = NotesEditorSnapshot(controller: freshSession.controller)
        let actual = NotesEditorSnapshot(controller: movedSession.controller)
        expectSameSnapshot(actual, expected, label: label)
    }

    /// A comparison of two editors passes when both are wrong in the same way, so this one holds the
    /// parts to the lines of text they belong to.
    @Test("every tick, chip and number stands on the line of its block, before and after a drag")
    @MainActor
    func partsStandOnTheirLines() async throws {
        let fixture = NotesEditorResizeFixture(markdown: Self.inventedNote, width: 900)
        defer { fixture.close() }
        fixture.draw()
        try await fixture.settled()
        for width: CGFloat in [900, 760, 820] {
            fixture.setWidth(width)
            fixture.draw()
            try await fixture.settled()
            let session = try fixture.session()
            let geometry = session.editorGeometry
            let tasks = session.visibleBlocks.filter { if case .task = $0.kind { true } else { false } }
            try #require(tasks.count >= 2)
            let lines = try tasks.map { try #require(geometry.pairMiddles[$0.id] ?? geometry.firstLines[$0.id]?.middle) }.sorted()
            let ticks = fixture.framesInPage { $0.hasPrefix("Mark as ") }
            #expect(ticks.count == lines.count)
            for (tick, line) in zip(ticks, lines) {
                #expect(abs(tick.midY - line) <= 1, "at \(width) a tick at \(tick.midY) stands off its line at \(line)")
                #expect(tick.minX < TranscriberTheme.spacing8, "at \(width) a tick stands at \(tick.minX), inside the text")
            }
            let owners = fixture.framesInPage { $0.hasPrefix("Owner,") }
            try #require(!owners.isEmpty)
            for owner in owners {
                #expect(lines.contains { abs($0 - owner.midY) <= 1 }, "at \(width) an owner chip stands on no task line")
            }
            let times = fixture.framesInPage { $0.hasPrefix("Play from ") }
            try #require(!times.isEmpty)
            for time in times {
                // The click area reaches a little past the chip that is drawn.
                #expect(abs(time.maxX - geometry.width) <= rem(NotesEditorMetrics.chipHeight) / 4,
                        "at \(width) a time ends at \(time.maxX), not at the end of the text")
            }
        }
    }

    private static var inventedNote: String {
        var blocks = [
            "## Action items",
            "Invented opening paragraph with enough words to wrap at a narrow width.",
            "- Invented bullet with a second clause for wrapping",
            "  - Invented nested bullet one\n  - Invented nested bullet two",
            "- [ ] Invented task with details @owner(avery-quinn) @due(2030-01-02) [05:00](#t=300)",
            "- [x] Invented done task",
            "1. Invented numbered point one [06:00](#t=360)",
            "2. Invented numbered point two",
            "---",
            "| Invented name | Invented value |\n| --- | --- |\n| Alpha | Beta |",
        ]
        while blocks.count < 40 {
            let number = blocks.count + 1
            blocks.append("Invented paragraph \(number) carries ordinary words through the resize proof.")
        }
        return blocks.joined(separator: "\n\n")
    }
}

private struct NotesEditorResizeHost: View {
    let markdown: String
    let handle: NotesEditorHandle
    let referenceDate: Date

    var body: some View {
        GeometryReader { proxy in
            NotesBlockEditor(markdown: markdown, columnWidth: proxy.size.width,
                             hidesChapterLines: false, handle: handle,
                             people: ["Avery Quinn", "Jordan Vale"], referenceDate: referenceDate)
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
        }
    }
}

@MainActor
private final class NotesEditorResizeFixture {
    let markdown: String
    let referenceDate = Date(timeIntervalSince1970: 1_750_000_000)
    let handle = NotesEditorHandle()
    private(set) var window: NSWindow!
    private(set) var host: NSHostingView<AnyView>!
    private var contentHeight: CGFloat = 900
    private var previousDefaults: [String: Any]?
    private var previousScale: CGFloat = 1
    private var previousFollowsWindowWidth = false
    private var previousEnhanced: Any?
    private let enhancedAttribute = NSAccessibility.Attribute(rawValue: "AXEnhancedUserInterface")

    init(markdown: String, width: CGFloat) {
        self.markdown = markdown
        let defaults = UserDefaults.standard
        previousDefaults = defaults.volatileDomain(forName: UserDefaults.argumentDomain)
        var values = previousDefaults ?? [:]
        values[TranscriberZoom.preferenceKey] = TranscriberZoomStep.actualSize.rawValue
        values[NotesTaskOrder.storageKey] = false
        defaults.setVolatileDomain(values, forName: UserDefaults.argumentDomain)
        let zoom = TranscriberTheme.zoom
        previousScale = zoom.scale
        previousFollowsWindowWidth = zoom.followsWindowWidth
        zoom.followsWindowWidth = false
        zoom.reload()
        zoom.setScale(1)
        _ = NSApplication.shared
        previousEnhanced = NSApp.accessibilityAttributeValue(enhancedAttribute)
        NSApp.accessibilitySetValue(true, forAttribute: enhancedAttribute)

        let root = NotesEditorResizeHost(markdown: markdown, handle: handle, referenceDate: referenceDate)
        host = NSHostingView(rootView: AnyView(root))
        window = PinnedScaleWindow(
            contentRect: NSRect(x: -20_000, y: -20_000, width: width, height: contentHeight),
            styleMask: [.titled, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: .darkAqua)
        window.contentView = host
        contentHeight = window.contentRect(forFrameRect: window.frame).height
        host.frame = NSRect(origin: .zero, size: window.contentRect(forFrameRect: window.frame).size)
    }

    func session() throws -> NotesBlockEditorSession {
        try #require(handle.session)
    }

    func setWidth(_ width: CGFloat) {
        let targetContent = NSRect(x: 0, y: 0, width: width, height: contentHeight)
        let targetFrame = window.frameRect(forContentRect: targetContent)
        var frame = window.frame
        frame.size = targetFrame.size
        window.setFrame(frame, display: false)
        // The window keeps whole points, the page can stand at a part of one.
        host.frame = NSRect(x: 0, y: 0, width: width, height: contentHeight)
    }

    func draw() {
        host.layoutSubtreeIfNeeded()
        window.displayIfNeeded()
        CATransaction.flush()
    }

    func settle(_ milliseconds: Int = 60) async throws {
        try await Task.sleep(for: .milliseconds(milliseconds))
        draw()
    }

    /// Draws until the editor's geometry has stood still for five looks, for at most four seconds.
    func settled() async throws {
        var last = try session().editorGeometry
        var still = 0
        for _ in 0..<200 where still < 5 {
            try await settle(20)
            let now = try session().editorGeometry
            still = now == last && !now.frames.isEmpty ? still + 1 : 0
            last = now
        }
        #expect(still == 5, "the editor did not come to rest")
    }

    func labels() -> [String] {
        NotesEditorAccessibilityNode.all(host).compactMap(\.label)
    }

    func frames(label: String) -> [CGRect] {
        NotesEditorAccessibilityNode.all(host).filter { $0.words == label }.map(\.frame)
    }

    func decorationAccessibilityFrames() -> [String: [CGRect]] {
        var result: [String: [CGRect]] = [:]
        for node in NotesEditorAccessibilityNode.all(host) {
            guard let label = node.label, Self.isDecorationLabel(label) else { continue }
            let frame = node.frame
            guard !frame.isNull else { continue }
            result[label, default: []].append(frame)
        }
        for label in result.keys {
            result[label]?.sort { left, right in
                if left.minY != right.minY { return left.minY < right.minY }
                if left.minX != right.minX { return left.minX < right.minX }
                if left.width != right.width { return left.width < right.width }
                return left.height < right.height
            }
        }
        return result
    }

    private static func isDecorationLabel(_ label: String) -> Bool {
        if label == "•" { return true }
        if label.count == 2, label.allSatisfy({ $0.isNumber }) { return true }
        let prefixes = ["Mark as ", "Owner,", "Due date,", "Play from ", "Seek from "]
        return prefixes.contains { label.hasPrefix($0) }
    }

    /// The parts whose words fit, from the top down, in the space of the pane that the text measures in.
    func framesInPage(_ fits: (String) -> Bool) -> [CGRect] {
        // The room under the title bar belongs to the window, not to the pane.
        let top = host.safeAreaInsets.top
        return NotesEditorAccessibilityNode.all(host)
            .filter { node in node.label.map(fits) ?? false }
            .map { node in
                let inWindow = window.convertFromScreen(node.frame)
                let inHost = host.convert(inWindow, from: nil)
                let y = host.isFlipped ? inHost.minY : host.bounds.height - inHost.maxY
                return CGRect(x: inHost.minX, y: y - top, width: inHost.width, height: inHost.height)
            }
            .sorted { $0.minY < $1.minY }
    }

    func pressLabel(_ label: String) -> Bool {
        for node in NotesEditorAccessibilityNode.all(host) where node.label == label {
            if node.press() { return true }
        }
        return false
    }

    func close() {
        if let window {
            window.contentView = nil
            window.close()
        }
        host = nil
        window = nil
        NSApp.accessibilitySetValue(previousEnhanced, forAttribute: enhancedAttribute)
        if let previousDefaults {
            UserDefaults.standard.setVolatileDomain(previousDefaults, forName: UserDefaults.argumentDomain)
        }
        let zoom = TranscriberTheme.zoom
        zoom.reload()
        zoom.setScale(previousScale)
        zoom.followsWindowWidth = previousFollowsWindowWidth
    }
}

@MainActor
private struct NotesEditorAccessibilityNode {
    let node: NSObject

    private func object(_ name: String) -> Any? {
        let selector = NSSelectorFromString(name)
        return node.responds(to: selector) ? node.perform(selector)?.takeUnretainedValue() : nil
    }

    var label: String? { object("accessibilityLabel") as? String }
    /// A plain text says its words as its value.
    var words: String? { label ?? object("accessibilityValue") as? String }
    var children: [Any] { object("accessibilityChildren") as? [Any] ?? [] }

    var frame: CGRect {
        let selector = NSSelectorFromString("accessibilityFrame")
        guard node.responds(to: selector) else { return .null }
        let method = unsafeBitCast(node.method(for: selector),
                                   to: (@convention(c) (AnyObject, Selector) -> CGRect).self)
        return method(node, selector)
    }

    func press() -> Bool {
        let selector = NSSelectorFromString("accessibilityPerformPress")
        guard node.responds(to: selector) else { return false }
        let method = unsafeBitCast(node.method(for: selector),
                                   to: (@convention(c) (AnyObject, Selector) -> Bool).self)
        return method(node, selector)
    }

    static func all(_ node: Any) -> [NotesEditorAccessibilityNode] {
        guard let node = node as? NSObject else { return [] }
        let element = NotesEditorAccessibilityNode(node: node)
        return [element] + element.children.flatMap { all($0) }
    }
}

private struct NotesEditorLineEnd {
    let maxX: CGFloat
    let minY: CGFloat
}

@MainActor
private struct NotesEditorSnapshot {
    let frames: [Int: CGRect]
    let firstLines: [Int: NotesBlockFirstLine]
    let textBoxes: [Int: CGRect]
    let lineEnds: [Int: [NotesEditorLineEnd]]

    init(controller: NotesBlockEditorController) {
        controller.textView.layoutSubtreeIfNeeded()
        controller.measureBlockFrames()
        // Two editors give the same block different ids, so blocks are matched by their place.
        let places = Dictionary(uniqueKeysWithValues: controller.visibleBlocks.enumerated().map { ($1.id, $0) })
        func placed<Value>(_ values: [UUID: Value]) -> [Int: Value] {
            Dictionary(uniqueKeysWithValues: values.compactMap { id, value in places[id].map { ($0, value) } })
        }
        frames = placed(controller.blockFrames)
        firstLines = placed(controller.blockFirstLines)
        textBoxes = placed(controller.blockTextBoxes)
        var ends: [UUID: [NotesEditorLineEnd]] = [:]
        if let manager = controller.textView.textLayoutManager {
            manager.ensureLayout(for: manager.documentRange)
            let documentStart = manager.documentRange.location
            let origin = controller.textView.textContainerOrigin
            manager.enumerateTextLayoutFragments(from: documentStart, options: [.ensuresLayout]) { fragment in
                let start = manager.offset(from: documentStart, to: fragment.rangeInElement.location)
                guard let id = controller.blockID(at: start) else { return true }
                let frame = fragment.layoutFragmentFrame
                for line in fragment.textLineFragments where line.characterRange.length > 0 {
                    ends[id, default: []].append(NotesEditorLineEnd(
                        maxX: frame.minX + origin.x + line.typographicBounds.maxX,
                        minY: frame.minY + origin.y - controller.textView.scrolledPast + line.typographicBounds.minY))
                }
                return true
            }
        }
        lineEnds = placed(ends)
    }
}

@MainActor
private func expectSameDecorationAccessibility(_ moved: NotesEditorResizeFixture,
                                               _ fresh: NotesEditorResizeFixture, label: String) {
    let actual = moved.decorationAccessibilityFrames()
    let expected = fresh.decorationAccessibilityFrames()
    #expect(Set(actual.keys) == Set(expected.keys), "\(label) accessibility labels")
    for key in Set(actual.keys).intersection(expected.keys) {
        let left = actual[key] ?? []
        let right = expected[key] ?? []
        #expect(left.count == right.count, "\(label) \(key) frame count")
        for (index, pair) in zip(left, right).enumerated() {
            expectRect(pair.0, pair.1, label: "\(label) \(key) frame \(index)")
        }
    }
}

private func expectRect(_ left: CGRect?, _ right: CGRect?, label: String) {
    guard let leftRect = left, let rightRect = right else {
        #expect(left == nil && right == nil, "\(label) presence")
        return
    }
    #expect(abs(leftRect.minX - rightRect.minX) <= 0.5
                && abs(leftRect.minY - rightRect.minY) <= 0.5
                && abs(leftRect.width - rightRect.width) <= 0.5
                && abs(leftRect.height - rightRect.height) <= 0.5,
            "\(label): \(NSStringFromRect(leftRect)) != \(NSStringFromRect(rightRect))")
}

@MainActor
private func expectSameSnapshot(_ left: NotesEditorSnapshot, _ right: NotesEditorSnapshot, label: String) {
    #expect(Set(left.frames.keys) == Set(right.frames.keys), "\(label) block frame ids")
    #expect(Set(left.firstLines.keys) == Set(right.firstLines.keys), "\(label) first line ids")
    #expect(Set(left.textBoxes.keys) == Set(right.textBoxes.keys), "\(label) text box ids")
    #expect(Set(left.lineEnds.keys) == Set(right.lineEnds.keys), "\(label) line end ids")
    for id in left.frames.keys {
        expectRect(left.frames[id], right.frames[id], label: "\(label) frame \(id)")
        expectRect(left.textBoxes[id], right.textBoxes[id], label: "\(label) text box \(id)")
        let leftLine = left.firstLines[id]
        let rightLine = right.firstLines[id]
        #expect(leftLine != nil && rightLine != nil, "\(label) first line \(id)")
        if let leftLine, let rightLine {
            #expect(abs(leftLine.baseline - rightLine.baseline) <= 0.5
                        && abs(leftLine.middle - rightLine.middle) <= 0.5,
                    "\(label) first line \(id)")
        }
        let leftEnds = left.lineEnds[id] ?? []
        let rightEnds = right.lineEnds[id] ?? []
        #expect(leftEnds.count == rightEnds.count, "\(label) line count \(id)")
        for (index, pair) in zip(leftEnds, rightEnds).enumerated() {
            #expect(abs(pair.0.maxX - pair.1.maxX) <= 0.5
                        && abs(pair.0.minY - pair.1.minY) <= 0.5,
                    "\(label) line \(index) of \(id)")
        }
    }
}
