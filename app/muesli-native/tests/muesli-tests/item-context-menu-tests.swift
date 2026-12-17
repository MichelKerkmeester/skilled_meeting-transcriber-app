// ───────────────────────────────────────────────────────────────
// MODULE: Item Context Menu Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Testing
@testable import MuesliNativeApp

@Suite("Item context menu")
@MainActor
struct ItemContextMenuTests {
    // MARK: - PLACEMENT

    @Test("placement: below the item with room")
    func placementBelow() {
        let container = CGRect(x: 0, y: 0, width: 800, height: 600)
        let anchor = CGRect(x: 100, y: 100, width: 300, height: 36)
        let placement = MuesliContextMenuLayout.place(anchor: anchor, container: container,
                                                      pointX: 150, measuredHeight: 200)
        #expect(!placement.isFlipped)
        #expect(placement.x == 150)
        #expect(placement.y == 138)
        #expect(placement.width == MuesliListMetrics.actionPanelWidth)
        #expect(placement.height == 200)
    }

    @Test("placement: flip above near the bottom edge")
    func placementFlipAbove() {
        let container = CGRect(x: 0, y: 0, width: 800, height: 600)
        let anchor = CGRect(x: 100, y: 520, width: 300, height: 36)
        let placement = MuesliContextMenuLayout.place(anchor: anchor, container: container,
                                                      pointX: 150, measuredHeight: 200)
        #expect(placement.isFlipped)
        #expect(placement.y == 318)
        #expect(placement.height == 200)
    }

    @Test("placement: left clamp at the leading window edge")
    func placementLeftClamp() {
        let container = CGRect(x: 0, y: 0, width: 800, height: 600)
        let anchor = CGRect(x: 10, y: 100, width: 300, height: 36)
        let placement = MuesliContextMenuLayout.place(anchor: anchor, container: container,
                                                      pointX: 0, measuredHeight: 200)
        #expect(placement.x == MuesliContextMenuLayout.margin)
    }

    @Test("placement: right clamp at the trailing window edge")
    func placementRightClamp() {
        let container = CGRect(x: 0, y: 0, width: 800, height: 600)
        let anchor = CGRect(x: 400, y: 100, width: 300, height: 36)
        let placement = MuesliContextMenuLayout.place(anchor: anchor, container: container,
                                                      pointX: 790, measuredHeight: 200)
        #expect(placement.x == 800 - MuesliContextMenuLayout.margin - MuesliListMetrics.actionPanelWidth)
    }

    @Test("placement: short container keeps a visible scrollable panel")
    func placementShortContainer() {
        let container = CGRect(x: 0, y: 0, width: 300, height: 200)
        let anchor = CGRect(x: 10, y: 10, width: 200, height: 20)
        let placement = MuesliContextMenuLayout.place(anchor: anchor, container: container,
                                                      pointX: 30, measuredHeight: nil)
        #expect(placement.x == MuesliContextMenuLayout.margin)
        #expect(placement.y == MuesliContextMenuLayout.margin)
        #expect(placement.width == 330)
        #expect(placement.height == MuesliListMetrics.actionPanelMaxHeight)
    }

    // MARK: - REGISTRY

    @Test("registry: topmost region wins")
    func registryTopmostRegionWins() {
        // The default reads the real mouse, so a held click during the run would read as a drag.
        let registry = MuesliSecondaryClickRegistry()
        registry.isDragSessionActive = { false }
        var hits: [String] = []
        registry.register(frame: CGRect(x: 0, y: 0, width: 100, height: 40)) { _, _ in hits.append("first") }
        registry.register(frame: CGRect(x: 20, y: 0, width: 100, height: 40)) { _, _ in hits.append("second") }
        #expect(registry.press(at: CGPoint(x: 50, y: 20)))
        #expect(hits == ["second"])
    }

    @Test("registry: a point in no region returns nothing")
    func registryNoRegion() {
        let registry = MuesliSecondaryClickRegistry()
        registry.isDragSessionActive = { false }
        registry.register(frame: CGRect(x: 0, y: 0, width: 100, height: 40)) { _, _ in }
        #expect(!registry.press(at: CGPoint(x: 500, y: 500)))
    }

    @Test("registry: a dismantled region is not hit")
    func registryDismantledRegion() {
        let registry = MuesliSecondaryClickRegistry()
        registry.isDragSessionActive = { false }
        var hits = 0
        let id = registry.register(frame: CGRect(x: 0, y: 0, width: 100, height: 40)) { _, _ in hits += 1 }
        #expect(registry.press(at: CGPoint(x: 50, y: 20)))
        registry.unregister(id)
        #expect(!registry.press(at: CGPoint(x: 50, y: 20)))
        #expect(hits == 1)
    }

    @Test("registry: a press during a drag is ignored")
    func registryDragIgnored() {
        let registry = MuesliSecondaryClickRegistry()
        registry.isDragSessionActive = { true }
        var hits = 0
        registry.register(frame: CGRect(x: 0, y: 0, width: 100, height: 40)) { _, _ in hits += 1 }
        #expect(!registry.press(at: CGPoint(x: 50, y: 20)))
        #expect(hits == 0)
    }

    // MARK: - COORDINATOR STATE

    private func sampleActions() -> (page: MuesliAction, leaf: MuesliAction, child: MuesliAction) {
        let child = MuesliAction(id: "folder-a", title: "Folder A", symbol: "folder")
        let page = MuesliAction(id: "move", title: "Move to folder…", symbol: "folder",
                                children: [MuesliActionSection(id: "folders", actions: [child])])
        let leaf = MuesliAction(id: "open", title: "Open meeting", symbol: "arrow.up.right.square")
        return (page, leaf, child)
    }

    private func sampleRequest(actions: [MuesliAction], onClose: @escaping () -> Void) -> MuesliContextMenuRequest {
        MuesliContextMenuRequest(
            itemID: "meeting-1",
            title: "Planning",
            sections: [MuesliActionSection(id: "meeting", title: "Planning", actions: actions)],
            anchor: CGRect(x: 20, y: 20, width: 200, height: 36),
            pointX: 30,
            onClose: onClose
        )
    }

    @Test("request: carries only the item sections")
    func requestCarriesOnlyItemSections() {
        let coordinator = MuesliContextMenuCoordinator()
        let actions = sampleActions()
        coordinator.open(sampleRequest(actions: [actions.leaf], onClose: {}))
        #expect(coordinator.request?.sections.map(\.id) == ["meeting"])
        #expect(!(coordinator.request?.sections.contains { $0.id == "screen" } ?? true))
        #expect(coordinator.selectedID == "open")
    }

    @Test("state: a page action keeps the menu open")
    func statePageActionKeepsMenuOpen() {
        let coordinator = MuesliContextMenuCoordinator()
        let actions = sampleActions()
        var closeCount = 0
        coordinator.open(sampleRequest(actions: [actions.page, actions.leaf]) { closeCount += 1 })
        #expect(coordinator.run(actions.page) == nil)
        #expect(coordinator.isOpen)
        #expect(coordinator.panel.pageTitle == "Move to folder")
        #expect(closeCount == 0)
        coordinator.back()
        #expect(coordinator.isOpen)
        coordinator.back()
        #expect(!coordinator.isOpen)
        #expect(closeCount == 1)
    }

    @Test("state: a second request replaces the first")
    func stateSecondRequestReplacesFirst() {
        let coordinator = MuesliContextMenuCoordinator()
        let actions = sampleActions()
        coordinator.open(sampleRequest(actions: [actions.page]) {})
        coordinator.open(MuesliContextMenuRequest(
            itemID: "meeting-2",
            title: "Second",
            sections: [MuesliActionSection(id: "meeting", title: "Second", actions: [actions.leaf])],
            anchor: CGRect(x: 20, y: 80, width: 200, height: 36),
            pointX: 40,
            onClose: nil
        ))
        #expect(coordinator.isOpen)
        #expect(coordinator.request?.itemID == "meeting-2")
        #expect(coordinator.request?.title == "Second")
        #expect(coordinator.panel.pageTitle == nil)
    }

    @Test("state: a leaf action closes the menu once")
    func stateLeafActionClosesOnce() {
        let coordinator = MuesliContextMenuCoordinator()
        let actions = sampleActions()
        var closeCount = 0
        coordinator.open(sampleRequest(actions: [actions.page, actions.leaf]) { closeCount += 1 })
        let performed = coordinator.run(actions.leaf)
        #expect(performed?.id == "open")
        #expect(!coordinator.isOpen)
        #expect(closeCount == 1)
        coordinator.close()
        #expect(closeCount == 1)
    }

    // MARK: - FIRST PLACEMENT AND SCROLL

    private func actions(_ count: Int) -> [MuesliActionSection] {
        [MuesliActionSection(id: "item", title: "Planning", actions: (0..<count).map {
            MuesliAction(id: "a\($0)", title: "Action \($0)", symbol: "circle")
        })]
    }

    @Test("estimate: a short menu is far below the cap and a long one stops at it")
    func estimateShortAndCapped() {
        let short = MuesliContextMenuLayout.estimatedHeight(of: actions(3))
        #expect(short < MuesliListMetrics.actionPanelMaxHeight)
        #expect(short >= MuesliListMetrics.actionPanelSearchHeight + 3 * MuesliListMetrics.actionPanelRowHeight)
        #expect(MuesliContextMenuLayout.estimatedHeight(of: actions(40)) == MuesliListMetrics.actionPanelMaxHeight)
    }

    @Test("estimate: a short menu on a low row opens below on the first placement")
    func estimateKeepsShortMenuBelow() {
        let container = CGRect(x: 0, y: 0, width: 800, height: 600)
        let anchor = CGRect(x: 100, y: 364, width: 300, height: 36)
        let first = MuesliContextMenuLayout.place(anchor: anchor, container: container, pointX: 150,
                                                  measuredHeight: MuesliContextMenuLayout.estimatedHeight(of: actions(3)))
        #expect(!first.isFlipped)
        let unmeasured = MuesliContextMenuLayout.place(anchor: anchor, container: container, pointX: 150, measuredHeight: nil)
        #expect(unmeasured.isFlipped)
    }

    @Test("scroll: over the panel keeps it open, elsewhere closes it")
    func scrollOverPanelKeepsMenu() {
        let panel = CGRect(x: 100, y: 140, width: 330, height: 375)
        #expect(!MuesliContextMenuLayout.scrollDismisses(at: CGPoint(x: 200, y: 400), panelFrame: panel))
        #expect(MuesliContextMenuLayout.scrollDismisses(at: CGPoint(x: 600, y: 400), panelFrame: panel))
        #expect(MuesliContextMenuLayout.scrollDismisses(at: CGPoint(x: 200, y: 400), panelFrame: nil))
    }

    // MARK: - ONE COORDINATOR PER WINDOW

    @Test("coordinator: each window has its own and keeps it")
    func coordinatorPerWindow() {
        let first = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 200, height: 200), styleMask: [.borderless],
                             backing: .buffered, defer: true)
        let second = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 200, height: 200), styleMask: [.borderless],
                              backing: .buffered, defer: true)
        let coordinator = MuesliContextMenuCoordinator.coordinator(for: first)
        #expect(coordinator === MuesliContextMenuCoordinator.coordinator(for: first))
        #expect(coordinator !== MuesliContextMenuCoordinator.coordinator(for: second))
        coordinator.open(sampleRequest(actions: [sampleActions().leaf], onClose: {}))
        #expect(MuesliContextMenuCoordinator.isAnyOpen)
        #expect(!MuesliContextMenuCoordinator.coordinator(for: second).isOpen)
        MuesliContextMenuCoordinator.closeAll()
        #expect(!MuesliContextMenuCoordinator.isAnyOpen)
    }

    // MARK: - TRANSCRIPT BUBBLES

    @Test("bubble: the menu names the speaker and the time")
    func bubbleTitleNamesSpeakerAndTime() {
        #expect(TranscriptBubbleMenu.title(speaker: "Avery Quinn", timestamp: "10:42") == "Avery Quinn, 10:42")
        #expect(TranscriptBubbleMenu.title(speaker: "Avery Quinn", timestamp: nil) == "Avery Quinn")
    }

    @Test("bubble: no speaker reads as unknown, and the live key carries no spoken words")
    func bubbleTitleWithoutSpeaker() {
        #expect(TranscriptBubbleMenu.title(speaker: nil, timestamp: "10:42") == "Unknown speaker, 10:42")
        #expect(TranscriptBubbleMenu.title(speaker: "  ", timestamp: "") == "Unknown speaker")
        #expect(TranscriptBubbleMenu.liveItemID(key: "message-4") == "live-bubble-message-4")
    }

    // MARK: - COMMAND

    @Test("command: Shift-F10 maps to .contextMenu")
    func commandShiftF10MapsToContextMenu() throws {
        let shiftF10 = try #require(MuesliShortcut(keyCode: 109, characters: nil, flags: [.shift, .function]))
        #expect(shiftF10 == MuesliShortcut(key: .f10, .shift))
        #expect(MuesliKeyRouting.command(for: shiftF10, focus: .singleLineField, menuOwnsShortcut: false) == .itemMenu)
        #expect(MuesliKeyRouting.command(for: shiftF10, focus: .none, menuOwnsShortcut: false) == .itemMenu)
        let menuKey = try #require(MuesliShortcut(keyCode: 110, characters: nil, flags: []))
        #expect(MuesliKeyRouting.command(for: menuKey, focus: .none, menuOwnsShortcut: false) == .itemMenu)
        #expect(MuesliKeyRouting.command(for: shiftF10, focus: .multiLineEditor, menuOwnsShortcut: false) == nil)
        #expect(MuesliKeyRouting.command(for: shiftF10, focus: .none, menuOwnsShortcut: true) == nil)
    }
}
