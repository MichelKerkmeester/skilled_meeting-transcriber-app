// ───────────────────────────────────────────────────────────────
// MODULE: Menu Context V2 Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Testing
@testable import MuesliNativeApp

@Suite("Menu context v2")
@MainActor
struct MenuContextV2Tests {
    private func sections() -> [MuesliActionSection] {
        [MuesliActionSection(id: "item", title: "Planning", actions: [
            MuesliAction(id: "open", title: "Open meeting", symbol: "arrow.up.right.square"),
            MuesliAction(id: "copy", title: "Copy notes", symbol: "doc.on.doc"),
            MuesliAction(id: "delete", title: "Delete meeting…", symbol: "trash", role: .destructive),
        ])]
    }

    @Test("A second context request closes the first once")
    func replacingRequestClosesFirst() {
        let coordinator = MuesliContextMenuCoordinator()
        var firstClosed = 0
        coordinator.open(MuesliContextMenuRequest(itemID: "one", title: "One", sections: sections(),
                                                  anchor: .init(x: 10, y: 10, width: 100, height: 30), pointX: 20,
                                                  onClose: { firstClosed += 1 }))
        coordinator.open(MuesliContextMenuRequest(itemID: "two", title: "Two", sections: sections(),
                                                  anchor: .init(x: 10, y: 70, width: 100, height: 30), pointX: 25,
                                                  onClose: nil))
        #expect(firstClosed == 1)
        #expect(coordinator.request?.itemID == "two")
    }

    @Test("The press point converts from the window's top-left space to screen coordinates")
    func screenPointerConversion() {
        let window = NSWindow(contentRect: NSRect(x: 120, y: 140, width: 400, height: 300),
                              styleMask: [.borderless], backing: .buffered, defer: true)
        let content = NSView(frame: NSRect(x: 0, y: 0, width: 400, height: 300))
        window.contentView = content
        let request = MuesliContextMenuRequest(itemID: "one", title: "One", sections: sections(),
                                               anchor: CGRect(x: 20, y: 40, width: 100, height: 30), pointX: 55)
        let screen = request.screenPointer(in: window)
        let expected = window.convertPoint(toScreen: CGPoint(x: 55, y: 260))
        #expect(screen.x == expected.x && screen.y == expected.y)
        let detached = request.screenPointer(in: nil)
        #expect(detached == CGPoint(x: 20, y: 40))
    }

    @Test("A context panel hides its field until the first typed character reveals it with that letter")
    func contextFieldRevealedByTyping() {
        let request = MuesliMenuPanelRequest(title: "Planning", sections: sections(), variant: .context)
        let model = MuesliMenuPanelModel(request: request)
        model.open()
        #expect(!model.showsField)
        #expect(model.visibleSections.flatMap(\.actions).count == 3)
        #expect(model.handle(.typeCharacter("o")))
        #expect(model.showsField)
        #expect(model.state.query == "o")
        #expect(model.visibleSections.flatMap(\.actions).map(\.id) == ["open", "copy"])
        model.setQuery("")
        #expect(model.showsField)
    }
}
