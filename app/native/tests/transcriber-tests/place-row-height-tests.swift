// ───────────────────────────────────────────────────────────────
// MODULE: Place Row Height Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import TranscriberCore
import Testing
@testable import TranscriberApp

// Every row that opens a place in a column has a newest meeting line and one height. The rows are
// read off the hosted dashboard, so a call site that draws its own shorter row is caught too.
// Extends the process-wide zoom suite and so shares its opt-in gate.
@MainActor
extension TranscriberZoomGlobalTests {
    private struct PlaceRow {
        let name: String
        let value: String
        let frame: NSRect
    }

    /// The column rows that open one of `names`. The sidebar and the path bar name places too, so
    /// only an element right of the sidebar and as wide as a column row counts.
    private func placeRows(in root: NSView, names: [String]) -> [PlaceRow] {
        NSApp.accessibilitySetValue(true, forAttribute: NSAccessibility.Attribute(rawValue: "AXEnhancedUserInterface"))
        return RenderedAccessibilityNode.all(root).compactMap { node in
            guard node.role == NSAccessibility.Role.button.rawValue, let label = node.label,
                  let name = names.first(where: { label == $0 || label.hasPrefix("\($0) folder") || label.hasPrefix("\($0), ") })
            else { return nil }
            guard let frame = screenFrame(node) else { return nil }
            let fromLeftEdge = frame.minX - (root.window?.frame.minX ?? 0)
            return fromLeftEdge >= rem(DashboardWindowLayout.sidebarWidth) && frame.width >= rem(150) ? PlaceRow(name: name, value: node.value ?? "", frame: frame) : nil
        }
    }

    private func screenFrame(_ node: RenderedAccessibilityNode) -> NSRect? {
        let selector = NSSelectorFromString("accessibilityFrame")
        guard node.node.responds(to: selector) else { return nil }
        let read = unsafeBitCast(node.node.method(for: selector), to: (@convention(c) (AnyObject, Selector) -> NSRect).self)
        return read(node.node, selector)
    }

    /// `showsColumns` presets the column view. A preset also stops the empty library drawing its
    /// own page, so that state passes none.
    private func placeWindow(_ controller: TranscriberController, showsColumns: Bool = true) -> NSWindow {
        _ = NSApplication.shared
        let host = NSHostingView(rootView: DashboardRootView(appState: controller.appState, controller: controller)
            .environment(\.meetingsFolderBrowserRender,
                         showsColumns ? MeetingsFolderBrowserRenderState(view: .columns) : nil))
        host.sizingOptions = []
        // Wide and tall enough that 150 percent keeps the columns and draws every row.
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 2200, height: 1300),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: .darkAqua)
        window.contentView = host
        return window
    }

    @Test("every place row has a newest meeting line and the same height at 100 and 150 percent")
    func placeRowsShareOneHeight() async throws {
        setGlobalZoom(.actualSize)
        defer { setGlobalZoom(.actualSize) }
        let fixture = try ZoomDashboardFixture.make()
        defer { fixture.remove() }
        let controller = fixture.controller
        controller.syncAppState()
        let parent = try #require(controller.appState.folders.first { $0.name == "Synthetic projects" }?.id)
        _ = try #require(controller.createSubfolder(name: "Synthetic pilots", parentID: parent))
        _ = try #require(controller.createFolder(name: "Synthetic archive"))

        let support = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-place-rows-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: support) }
        let emptyStore = DictationStore(databaseURL: support.appendingPathComponent("transcriber.db"))
        try emptyStore.migrateIfNeeded()
        let configStore = makeTestConfigStore(supportDirectory: support)
        configStore.save(AppConfig())
        let emptyLibrary = TranscriberController(
            runtime: RuntimePaths(repoRoot: support, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: emptyStore,
            configStore: configStore
        )
        emptyLibrary.syncAppState()

        let states: [(name: String, controller: TranscriberController, location: MeetingsFolderLocation, places: [String])] = [
            ("root", controller, .library, ["All meetings", "Unfiled", "Synthetic projects", "Synthetic archive"]),
            ("inside a folder", controller, .folder(parent),
             ["All meetings", "Unfiled", "Synthetic projects", "Synthetic archive", "Synthetic pilots"]),
            ("empty library", emptyLibrary, .library, ["All meetings", "Unfiled"]),
        ]
        for step in [TranscriberZoomStep.percent100, .percent150] {
            setGlobalZoom(step)
            var heights: [String: CGFloat] = [:]
            for state in states {
                state.controller.appState.selectedTab = .meetings
                state.controller.openFolderBrowser(state.location)
                let window = placeWindow(state.controller, showsColumns: state.controller !== emptyLibrary)
                defer { window.contentView = nil; window.close() }
                let root = try #require(window.contentView)
                await settleDashboard(root)
                let rows = placeRows(in: root, names: state.places)
                #expect(Set(rows.map(\.name)) == Set(state.places), "\(state.name) at \(step.rawValue)%")
                for row in rows {
                    heights["\(state.name): \(row.name)"] = row.frame.height
                    #expect(row.value.hasPrefix("Latest, "), "\(state.name): \(row.name) has no newest meeting line")
                }
            }
            let shortest = heights.values.min() ?? 0
            let tallest = heights.values.max() ?? 0
            #expect(tallest - shortest <= 0.5, "\(step.rawValue)%: \(heights.sorted { $0.key < $1.key })")
        }
    }

    @Test("a folder being renamed keeps the place row height and its name field fits it")
    func renamedPlaceRowKeepsItsHeight() async throws {
        setGlobalZoom(.actualSize)
        defer { setGlobalZoom(.actualSize) }
        for step in [TranscriberZoomStep.percent100, .percent150] {
            setGlobalZoom(.actualSize)
            let fixture = try ZoomDashboardFixture.make()
            defer { fixture.remove() }
            let controller = fixture.controller
            _ = try #require(controller.createFolder(name: "Synthetic archive"))
            _ = try #require(controller.createFolder(name: "Synthetic drafts"))
            controller.appState.selectedTab = .meetings
            controller.openFolderBrowser(.library)
            setGlobalZoom(step)
            let names = ["Synthetic projects", "Synthetic archive", "Synthetic drafts"]
            let window = placeWindow(controller)
            defer { window.contentView = nil; window.close() }
            let root = try #require(window.contentView)
            await settleDashboard(root)
            let before = placeRows(in: root, names: names).map(\.frame)
            let height = try #require(before.first?.height)

            // The action is spoken by its word, and its help names the place the folder is made in.
            let add = try #require(RenderedAccessibilityNode.all(root).first {
                $0.label == "New folder" && $0.help == "Create a folder"
            })
            #expect(add.press())
            await settleDashboard(root)
            // The new folder is in its name field and no longer reads as a button, so it shows as
            // the room it holds among the other folder rows, one row high.
            let after = placeRows(in: root, names: names).map(\.frame).sorted { $0.minY > $1.minY }
            #expect(after.count == 3)
            let gaps = zip(after, after.dropFirst()).map { (top: $0.minY, bottom: $1.maxY) }
            let edited = gaps.filter { abs(($0.top - $0.bottom) - height) <= 0.5 }
            #expect(edited.count == 1, "\(step.rawValue)%: one row of \(height) between two folders: \(gaps)")
            let room = try #require(edited.first)
            // The name field sits above the newest meeting line, so a field too tall for the row
            // pushes that line out through the row's bottom edge and its own edge out through the top.
            let lines = RenderedAccessibilityNode.all(root).compactMap { node -> NSRect? in
                guard node.value == "No meetings" || node.label == "No meetings" else { return nil }
                return screenFrame(node)
            }.filter { $0.midY > room.bottom && $0.midY < room.top }
            let line = try #require(lines.first, "the renamed row draws its newest meeting line")
            let below = line.minY - room.bottom
            print("PLACE-ROWS rename \(step.rawValue)%: row \(height), line ends \(below) above its bottom")
            #expect(below >= -0.5, "\(step.rawValue)%: the line ends \(-below) points under its row")
        }
    }
}
