// ───────────────────────────────────────────────────────────────
// MODULE: Item Context Menu Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberApp

@Suite("Item context menu")
@MainActor
struct ItemContextMenuTests {
    // MARK: - PLACEMENT

    @Test("placement: below the item with room")
    func placementBelow() {
        let container = CGRect(x: 0, y: 0, width: 800, height: 600)
        let anchor = CGRect(x: 100, y: 100, width: 300, height: 36)
        let placement = TranscriberContextMenuLayout.place(anchor: anchor, container: container,
                                                      pointX: 150, measuredHeight: 200)
        #expect(!placement.isFlipped)
        #expect(placement.x == 150)
        #expect(placement.y == 138)
        #expect(placement.width == TranscriberListMetrics.actionPanelWidth)
        #expect(placement.height == 200)
    }

    @Test("placement: flip above near the bottom edge")
    func placementFlipAbove() {
        let container = CGRect(x: 0, y: 0, width: 800, height: 600)
        let anchor = CGRect(x: 100, y: 520, width: 300, height: 36)
        let placement = TranscriberContextMenuLayout.place(anchor: anchor, container: container,
                                                      pointX: 150, measuredHeight: 200)
        #expect(placement.isFlipped)
        #expect(placement.y == 318)
        #expect(placement.height == 200)
    }

    @Test("placement: left clamp at the leading window edge")
    func placementLeftClamp() {
        let container = CGRect(x: 0, y: 0, width: 800, height: 600)
        let anchor = CGRect(x: 10, y: 100, width: 300, height: 36)
        let placement = TranscriberContextMenuLayout.place(anchor: anchor, container: container,
                                                      pointX: 0, measuredHeight: 200)
        #expect(placement.x == TranscriberContextMenuLayout.margin)
    }

    @Test("placement: right clamp at the trailing window edge")
    func placementRightClamp() {
        let container = CGRect(x: 0, y: 0, width: 800, height: 600)
        let anchor = CGRect(x: 400, y: 100, width: 300, height: 36)
        let placement = TranscriberContextMenuLayout.place(anchor: anchor, container: container,
                                                      pointX: 790, measuredHeight: 200)
        #expect(placement.x == 800 - TranscriberContextMenuLayout.margin - TranscriberListMetrics.actionPanelWidth)
    }

    @Test("placement: short container keeps a visible scrollable panel")
    func placementShortContainer() {
        let container = CGRect(x: 0, y: 0, width: 300, height: 200)
        let anchor = CGRect(x: 10, y: 10, width: 200, height: 20)
        let placement = TranscriberContextMenuLayout.place(anchor: anchor, container: container,
                                                      pointX: 30, measuredHeight: nil)
        #expect(placement.x == TranscriberContextMenuLayout.margin)
        #expect(placement.y == anchor.maxY + TranscriberContextMenuLayout.gap)
        #expect(placement.width == 330)
        let roomBelow = container.maxY - TranscriberContextMenuLayout.margin - placement.y
        #expect(placement.height == roomBelow)
    }

    @Test("placement: a panel taller than both sides is cut to the larger one")
    func placementLargerSide() {
        let container = CGRect(x: 0, y: 0, width: 800, height: 600)
        let anchor = CGRect(x: 100, y: 400, width: 300, height: 36)
        let placement = TranscriberContextMenuLayout.place(anchor: anchor, container: container,
                                                      pointX: 150, measuredHeight: 500, panelMaxHeight: 500)
        #expect(placement.isFlipped)
        #expect(placement.y == TranscriberContextMenuLayout.margin)
        #expect(placement.height == anchor.minY - TranscriberContextMenuLayout.gap - TranscriberContextMenuLayout.margin)
    }

    @Test("placement: an anchored menu keeps the room to the edge that a page menu keeps")
    func placementMargin() {
        #expect(TranscriberContextMenuLayout.margin == TranscriberPagePanelLayout.margin)
    }

    // MARK: - REGISTRY

    @Test("registry: topmost region wins")
    func registryTopmostRegionWins() {
        // The default reads the real mouse, so a held click during the run would read as a drag.
        let registry = TranscriberSecondaryClickRegistry()
        registry.isDragSessionActive = { false }
        var hits: [String] = []
        registry.register(frame: CGRect(x: 0, y: 0, width: 100, height: 40)) { _, _ in hits.append("first") }
        registry.register(frame: CGRect(x: 20, y: 0, width: 100, height: 40)) { _, _ in hits.append("second") }
        #expect(registry.press(at: CGPoint(x: 50, y: 20)))
        #expect(hits == ["second"])
    }

    @Test("registry: a point in no region returns nothing")
    func registryNoRegion() {
        let registry = TranscriberSecondaryClickRegistry()
        registry.isDragSessionActive = { false }
        registry.register(frame: CGRect(x: 0, y: 0, width: 100, height: 40)) { _, _ in }
        #expect(!registry.press(at: CGPoint(x: 500, y: 500)))
    }

    @Test("registry: a dismantled region is not hit")
    func registryDismantledRegion() {
        let registry = TranscriberSecondaryClickRegistry()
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
        let registry = TranscriberSecondaryClickRegistry()
        registry.isDragSessionActive = { true }
        var hits = 0
        registry.register(frame: CGRect(x: 0, y: 0, width: 100, height: 40)) { _, _ in hits += 1 }
        #expect(!registry.press(at: CGPoint(x: 50, y: 20)))
        #expect(hits == 0)
    }

    // MARK: - COORDINATOR STATE

    private func sampleActions() -> (page: TranscriberAction, leaf: TranscriberAction, child: TranscriberAction) {
        let child = TranscriberAction(id: "folder-a", title: "Folder A", symbol: "folder")
        let page = TranscriberAction(id: "move", title: "Move to folder…", symbol: "folder",
                                children: [TranscriberActionSection(id: "folders", actions: [child])])
        let leaf = TranscriberAction(id: "open", title: "Open meeting", symbol: "arrow.up.right.square")
        return (page, leaf, child)
    }

    private func sampleRequest(actions: [TranscriberAction], onClose: @escaping () -> Void) -> TranscriberContextMenuRequest {
        TranscriberContextMenuRequest(
            itemID: "meeting-1",
            title: "Planning",
            sections: [TranscriberActionSection(id: "meeting", title: "Planning", actions: actions)],
            anchor: CGRect(x: 20, y: 20, width: 200, height: 36),
            pointX: 30,
            onClose: onClose
        )
    }

    @Test("request: carries only the item sections")
    func requestCarriesOnlyItemSections() {
        let coordinator = TranscriberContextMenuCoordinator()
        let actions = sampleActions()
        coordinator.open(sampleRequest(actions: [actions.leaf], onClose: {}))
        #expect(coordinator.request?.sections.map(\.id) == ["meeting"])
        #expect(!(coordinator.request?.sections.contains { $0.id == "screen" } ?? true))
        #expect(coordinator.selectedID == "open")
    }

    @Test("state: a page action keeps the menu open")
    func statePageActionKeepsMenuOpen() {
        let coordinator = TranscriberContextMenuCoordinator()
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
        let coordinator = TranscriberContextMenuCoordinator()
        let actions = sampleActions()
        coordinator.open(sampleRequest(actions: [actions.page]) {})
        coordinator.open(TranscriberContextMenuRequest(
            itemID: "meeting-2",
            title: "Second",
            sections: [TranscriberActionSection(id: "meeting", title: "Second", actions: [actions.leaf])],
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
        let coordinator = TranscriberContextMenuCoordinator()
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

    private func actions(_ count: Int) -> [TranscriberActionSection] {
        [TranscriberActionSection(id: "item", title: "Planning", actions: (0..<count).map {
            TranscriberAction(id: "a\($0)", title: "Action \($0)", symbol: "circle")
        })]
    }

    @Test("estimate: a short menu is far below the cap and a long one stops at it")
    func estimateShortAndCapped() {
        let short = TranscriberContextMenuLayout.estimatedHeight(of: actions(3))
        #expect(short < TranscriberListMetrics.actionPanelMaxHeight)
        #expect(short >= TranscriberListMetrics.actionPanelSearchHeight + 3 * TranscriberListMetrics.actionPanelRowHeight)
        // A long menu ends on a whole row above its More below line, within the cap and close to it.
        let long = TranscriberContextMenuLayout.estimatedHeight(of: actions(40))
        #expect(long == TranscriberContextMenuLayout.estimatedHeight(of: actions(80)))
        #expect(long <= TranscriberListMetrics.actionPanelMaxHeight)
        #expect(long > TranscriberListMetrics.actionPanelMaxHeight - TranscriberListMetrics.actionPanelRowHeight)
    }

    @Test("estimate: a short menu on a low row opens below on the first placement")
    func estimateKeepsShortMenuBelow() {
        let container = CGRect(x: 0, y: 0, width: 800, height: 600)
        let anchor = CGRect(x: 100, y: 364, width: 300, height: 36)
        let first = TranscriberContextMenuLayout.place(anchor: anchor, container: container, pointX: 150,
                                                  measuredHeight: TranscriberContextMenuLayout.estimatedHeight(of: actions(3)))
        #expect(!first.isFlipped)
        let unmeasured = TranscriberContextMenuLayout.place(anchor: anchor, container: container, pointX: 150, measuredHeight: nil)
        #expect(unmeasured.isFlipped)
    }

    @Test("scroll: over the panel keeps it open, elsewhere closes it")
    func scrollOverPanelKeepsMenu() {
        let panel = CGRect(x: 100, y: 140, width: 330, height: 375)
        #expect(!TranscriberContextMenuLayout.scrollDismisses(at: CGPoint(x: 200, y: 400), panelFrame: panel))
        #expect(TranscriberContextMenuLayout.scrollDismisses(at: CGPoint(x: 600, y: 400), panelFrame: panel))
        #expect(TranscriberContextMenuLayout.scrollDismisses(at: CGPoint(x: 200, y: 400), panelFrame: nil))
    }

    // MARK: - ONE COORDINATOR PER WINDOW

    @Test("coordinator: each window has its own and keeps it")
    func coordinatorPerWindow() {
        let first = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 200, height: 200), styleMask: [.borderless],
                             backing: .buffered, defer: true)
        let second = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 200, height: 200), styleMask: [.borderless],
                              backing: .buffered, defer: true)
        let coordinator = TranscriberContextMenuCoordinator.coordinator(for: first)
        #expect(coordinator === TranscriberContextMenuCoordinator.coordinator(for: first))
        #expect(coordinator !== TranscriberContextMenuCoordinator.coordinator(for: second))
        coordinator.open(sampleRequest(actions: [sampleActions().leaf], onClose: {}))
        #expect(TranscriberContextMenuCoordinator.isAnyOpen)
        #expect(!TranscriberContextMenuCoordinator.coordinator(for: second).isOpen)
        TranscriberContextMenuCoordinator.closeAll()
        #expect(!TranscriberContextMenuCoordinator.isAnyOpen)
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
        let shiftF10 = try #require(TranscriberShortcut(keyCode: 109, characters: nil, flags: [.shift, .function]))
        #expect(shiftF10 == TranscriberShortcut(key: .f10, .shift))
        #expect(TranscriberKeyRouting.command(for: shiftF10, focus: .singleLineField, menuOwnsShortcut: false) == .itemMenu)
        #expect(TranscriberKeyRouting.command(for: shiftF10, focus: .none, menuOwnsShortcut: false) == .itemMenu)
        let menuKey = try #require(TranscriberShortcut(keyCode: 110, characters: nil, flags: []))
        #expect(TranscriberKeyRouting.command(for: menuKey, focus: .none, menuOwnsShortcut: false) == .itemMenu)
        #expect(TranscriberKeyRouting.command(for: shiftF10, focus: .multiLineEditor, menuOwnsShortcut: false) == nil)
        #expect(TranscriberKeyRouting.command(for: shiftF10, focus: .none, menuOwnsShortcut: true) == nil)
    }

    // MARK: - TRIGGER LABELS

    /// Guards the chat composer's plus, the one control that showed no keyboard focus.
    @Test("the bare menu trigger label draws the shared ring under keyboard focus")
    func menuIconLabelDrawsTheFocusRing() throws {
        func pixels(_ state: TranscriberPictureState?) throws -> Data {
            let label = TranscriberMenuIconLabel(size: 32, icon: .plus)
                .padding(8)
                .transcriberPictureState(state)
            let image = try #require(ImageRenderer(content: label).cgImage)
            return try #require(NSBitmapImageRep(cgImage: image).tiffRepresentation)
        }
        let rest = try pixels(nil)
        let focused = try pixels(.focused)
        #expect(focused != rest, "the focused label draws as at rest")
    }

    // MARK: - OPEN TRIGGERS

    /// Guards a button trigger that looked closed while its menu was open.
    @Test("an open button trigger is filled as a pressed one and takes an edge", arguments: [
        TranscriberButtonStyle.Kind.secondary, .raised, .quiet,
    ])
    func openButtonTriggerReadsAsPressed(kind: TranscriberButtonStyle.Kind) throws {
        func drawn(isOpen: Bool = false, state: TranscriberForcedInteractionState? = nil) throws -> NSBitmapImageRep {
            let button = Button {} label: { Color.clear.frame(width: 60, height: 28) }
                .buttonStyle(.transcriber(kind))
                .environment(\.transcriberTriggerIsOpen, isOpen)
                .environment(\.transcriberForcedInteractionState, state)
            let renderer = ImageRenderer(content: button)
            renderer.scale = 2
            return NSBitmapImageRep(cgImage: try #require(renderer.cgImage))
        }
        func centre(_ image: NSBitmapImageRep) -> NSColor? {
            image.colorAt(x: image.pixelsWide / 2, y: image.pixelsHigh / 2)
        }
        let rest = try drawn()
        let open = try drawn(isOpen: true)
        #expect(centre(open) == centre(try drawn(state: .pressed)))
        #expect(centre(open) != centre(rest))
        let edge = try #require(open.colorAt(x: open.pixelsWide / 2, y: 0))
        let fill = try #require(centre(open))
        #expect(edge != fill, "the open trigger has no edge")
    }

    /// Guards a model chip that answered its open panel with a faint fill and no edge.
    @Test("the menu chip label is bare at rest and takes an edge while its panel is open")
    func menuChipLabelShowsItsOpenPanel() throws {
        func alphas(isOpen: Bool) throws -> (edge: CGFloat, fill: CGFloat) {
            let label = TranscriberMenuChipLabel(glyph: "sparkles", text: "Model")
                .environment(\.transcriberTriggerIsOpen, isOpen)
            let renderer = ImageRenderer(content: label)
            renderer.scale = 2
            let image = NSBitmapImageRep(cgImage: try #require(renderer.cgImage))
            let edge = try #require(image.colorAt(x: image.pixelsWide / 2, y: 0))
            // Inside the edge and left of the glyph.
            let fill = try #require(image.colorAt(x: 4, y: image.pixelsHigh / 2))
            return (edge.alphaComponent, fill.alphaComponent)
        }
        let rest = try alphas(isOpen: false)
        #expect(rest.edge == 0 && rest.fill == 0)
        let open = try alphas(isOpen: true)
        #expect(open.fill > 0)
        #expect(open.edge > open.fill)
    }

    /// Guards a pressed label that lost the edge its hover had shown.
    @Test("a pressed bare trigger keeps its edge")
    func pressedBareTriggerKeepsItsEdge() throws {
        let label = Color.clear.frame(width: 60, height: 20)
            .transcriberTriggerChrome(.bare, isPressed: true, isFocused: false)
        let renderer = ImageRenderer(content: label)
        renderer.scale = 2
        let image = NSBitmapImageRep(cgImage: try #require(renderer.cgImage))
        let edge = try #require(image.colorAt(x: image.pixelsWide / 2, y: 0))
        let fill = try #require(image.colorAt(x: image.pixelsWide / 2, y: image.pixelsHigh / 2))
        #expect(edge.alphaComponent > fill.alphaComponent)
    }
}
