// ───────────────────────────────────────────────────────────────
// MODULE: Menu Panel V2 Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Testing
@testable import TranscriberApp

@Suite("Menu panel v2")
struct MenuPanelV2Tests {
    private var radioSections: [TranscriberActionSection] {
        [
            TranscriberActionSection(id: "models", title: "Models", actions: [
                TranscriberAction(id: "one", title: "One", symbol: "cpu", mark: .on),
                TranscriberAction(id: "two", title: "Two", symbol: "cpu", mark: .off),
                TranscriberAction(id: "three", title: "Three", symbol: "cpu", mark: .off),
            ], kind: .radio),
            TranscriberActionSection(id: "other", actions: [
                TranscriberAction(id: "disabled", title: "Disabled", symbol: "x", isEnabled: false, mark: .off),
                TranscriberAction(id: "éclair", title: "Éclair review", symbol: "x", mark: .mixed),
                TranscriberAction(id: "parent", title: "More", symbol: "folder", children: [
                    TranscriberActionSection(id: "child", actions: [
                        TranscriberAction(id: "child-one", title: "Child", symbol: "check"),
                    ]),
                ]),
            ]),
        ]
    }

    @Test("A panel shows its mark column as soon as one row carries a mark")
    func markColumn() {
        #expect(!TranscriberActionPanelLogic.showsMarkColumn([TranscriberActionSection(id: "a", actions: [
            TranscriberAction(id: "x", title: "X", symbol: "x"),
        ])]))
        #expect(TranscriberActionPanelLogic.showsMarkColumn([TranscriberActionSection(id: "a", actions: [
            TranscriberAction(id: "x", title: "X", symbol: "x"),
            TranscriberAction(id: "y", title: "Y", symbol: "x", mark: .on),
        ])]))
        #expect(TranscriberActionPanelLogic.mark(of: TranscriberAction(id: "z", title: "Z", symbol: "x", isChosen: true)) == .on)
        #expect(TranscriberMenuAccessibilityBuilder.markChar(.on) == "✓")
        #expect(TranscriberMenuAccessibilityBuilder.markChar(.mixed) == "–")
        #expect(TranscriberMenuAccessibilityBuilder.markChar(.off) == nil)
    }

    @Test("Type-to-select builds a prefix within one second, resets after a pause, skips disabled rows, folds case and diacritics and wraps")
    func typeToSelect() {
        var typer = TranscriberTypeToSelect()
        #expect(typer.typed("e", at: 10) == "e")
        #expect(typer.typed("c", at: 10.4) == "ec")
        #expect(typer.typed("l", at: 12) == "l")
        typer.reset()
        #expect(typer.prefix.isEmpty)

        #expect(TranscriberActionPanelLogic.typeSelectMatch(prefix: "three", in: radioSections, from: "one") == "three")
        #expect(TranscriberActionPanelLogic.typeSelectMatch(prefix: "e", in: radioSections, from: "one") == "éclair")
        let sections = radioSections
        #expect(TranscriberActionPanelLogic.typeSelectMatch(prefix: "one", in: sections, from: "three") == "one")
        #expect(TranscriberActionPanelLogic.typeSelectMatch(prefix: "disabled", in: sections, from: "one") == nil)
        #expect(TranscriberActionPanelLogic.typeSelectMatch(prefix: "zzz", in: sections, from: "one") == nil)
    }

    @Test("Arrow keys wrap, Option arrows and Home and End jump to the ends, and page keys move a clamped page")
    func movement() {
        let sections = radioSections
        #expect(TranscriberActionPanelLogic.movedWrapping("one", in: sections, by: -1) == "parent")
        #expect(TranscriberActionPanelLogic.movedWrapping("parent", in: sections, by: 1) == "one")
        #expect(TranscriberActionPanelLogic.movedWrapping("two", in: sections, by: 1) == "three")
        #expect(TranscriberActionPanelLogic.lastEnabledID(in: sections) == "parent")
        #expect(TranscriberActionPanelLogic.pageMoved("one", in: sections, by: 1, pageRows: 2) == "three")
        #expect(TranscriberActionPanelLogic.pageMoved("parent", in: sections, by: 1, pageRows: 2) == "parent")

        var panel = TranscriberActionPanelState()
        panel.open()
        #expect(panel.selectedID(root: sections) == "one")
        panel.move(by: -1, root: sections)
        #expect(panel.selectedID(root: sections) == "parent")
        panel.moveToFirst(root: sections)
        #expect(panel.selectedID(root: sections) == "one")
        panel.moveToLast(root: sections)
        #expect(panel.selectedID(root: sections) == "parent")
    }

    @Test("The keyboard table covers wrap arrows, page keys, pages, Escape, Command-period, Tab and typing")
    func keyboardTable() {
        let list = TranscriberMenuPanelVariant.list
        let field = TranscriberMenuPanelVariant.listWithField
        #expect(TranscriberMenuPanelKeyboard.interpret(shortcut: .upArrow, variant: list, fieldFocused: false, queryIsEmpty: true) == .moveUp)
        #expect(TranscriberMenuPanelKeyboard.interpret(shortcut: .downArrow, variant: list, fieldFocused: false, queryIsEmpty: true) == .moveDown)
        #expect(TranscriberMenuPanelKeyboard.interpret(shortcut: TranscriberShortcut(key: .upArrow, [.option]), variant: list, fieldFocused: false, queryIsEmpty: true) == .first)
        #expect(TranscriberMenuPanelKeyboard.interpret(shortcut: TranscriberShortcut(key: .downArrow, [.option]), variant: list, fieldFocused: false, queryIsEmpty: true) == .last)
        #expect(TranscriberMenuPanelKeyboard.interpret(shortcut: TranscriberShortcut(key: .home), variant: list, fieldFocused: false, queryIsEmpty: true) == .first)
        #expect(TranscriberMenuPanelKeyboard.interpret(shortcut: TranscriberShortcut(key: .end), variant: list, fieldFocused: false, queryIsEmpty: true) == .last)
        #expect(TranscriberMenuPanelKeyboard.interpret(shortcut: TranscriberShortcut(key: .pageUp), variant: list, fieldFocused: false, queryIsEmpty: true) == .pageUp)
        #expect(TranscriberMenuPanelKeyboard.interpret(shortcut: TranscriberShortcut(key: .pageDown), variant: list, fieldFocused: false, queryIsEmpty: true) == .pageDown)
        #expect(TranscriberMenuPanelKeyboard.interpret(shortcut: .returnKey, variant: list, fieldFocused: false, queryIsEmpty: true) == .activate)
        #expect(TranscriberMenuPanelKeyboard.interpret(shortcut: TranscriberShortcut(" "), variant: list, fieldFocused: false, queryIsEmpty: true) == .activate)
        #expect(TranscriberMenuPanelKeyboard.interpret(shortcut: TranscriberShortcut(" "), variant: field, fieldFocused: true, queryIsEmpty: true) == nil)
        #expect(TranscriberMenuPanelKeyboard.interpret(shortcut: TranscriberShortcut(key: .rightArrow), variant: list, fieldFocused: false, queryIsEmpty: true) == .openPage)
        #expect(TranscriberMenuPanelKeyboard.interpret(shortcut: TranscriberShortcut(key: .leftArrow), variant: list, fieldFocused: false, queryIsEmpty: true) == .back)
        #expect(TranscriberMenuPanelKeyboard.interpret(shortcut: TranscriberShortcut(key: .leftArrow), variant: field, fieldFocused: true, queryIsEmpty: false) == nil)
        #expect(TranscriberMenuPanelKeyboard.interpret(shortcut: .escape, variant: list, fieldFocused: false, queryIsEmpty: true) == .back)
        #expect(TranscriberMenuPanelKeyboard.interpret(shortcut: TranscriberShortcut(".", [.command]), variant: list, fieldFocused: false, queryIsEmpty: true) == .back)
        #expect(TranscriberMenuPanelKeyboard.interpret(shortcut: TranscriberShortcut(key: .tab), variant: list, fieldFocused: false, queryIsEmpty: true) == .ignored)
        #expect(TranscriberMenuPanelKeyboard.interpret(shortcut: TranscriberShortcut("k", [.command]), variant: list, fieldFocused: false, queryIsEmpty: true) == .keyEquivalent(TranscriberShortcut("k", [.command])))
        #expect(TranscriberMenuPanelKeyboard.interpret(shortcut: TranscriberShortcut("o"), variant: list, fieldFocused: false, queryIsEmpty: true) == .typeCharacter("o"))
        #expect(TranscriberMenuPanelKeyboard.interpret(shortcut: TranscriberShortcut("o"), variant: field, fieldFocused: true, queryIsEmpty: true) == nil)
    }

    @Test("A list panel fits content between 220 and 330 and never narrower than a short trigger")
    func listWidth() {
        let tiny = [TranscriberActionSection(id: "a", actions: [TranscriberAction(id: "x", title: "X", symbol: "x")])]
        #expect(TranscriberMenuPanelLayout.listWidth(sections: tiny, width: nil, triggerWidth: 0) == 220)
        #expect(TranscriberMenuPanelLayout.listWidth(sections: tiny, width: nil, triggerWidth: 260) == 260)
        let long = [TranscriberActionSection(id: "a", actions: [TranscriberAction(id: "x", title: String(repeating: "Wide ", count: 20), symbol: "x")])]
        #expect(TranscriberMenuPanelLayout.listWidth(sections: long, width: nil, triggerWidth: 0) == 330)
        #expect(TranscriberMenuPanelLayout.listWidth(sections: long, width: 280, triggerWidth: 0) == 280)
    }

    @Test("List placement sits below its trigger and above when there is no room, clamped to the screen")
    func listPlacement() {
        let screen = CGRect(x: 0, y: 0, width: 1000, height: 800)
        let trigger = CGRect(x: 100, y: 300, width: 120, height: 28)
        let size = CGSize(width: 220, height: 200)
        let below = TranscriberMenuPanelLayout.place(anchor: .list(trigger: trigger), panelSize: size, visibleFrame: screen)
        #expect(!below.flippedAbove)
        #expect(below.origin.x == 100)
        #expect(below.origin.y == trigger.minY - TranscriberMenuPanelLayout.gap - 200)

        let low = CGRect(x: 100, y: 100, width: 120, height: 28)
        let above = TranscriberMenuPanelLayout.place(anchor: .list(trigger: low), panelSize: size, visibleFrame: screen)
        #expect(above.flippedAbove)
        #expect(above.origin.y == low.maxY + TranscriberMenuPanelLayout.gap)

        let edge = CGRect(x: 900, y: 300, width: 120, height: 28)
        let flipped = TranscriberMenuPanelLayout.place(anchor: .list(trigger: edge), panelSize: size, visibleFrame: screen)
        let edgeRight: CGFloat = 772
        #expect(flipped.origin.x == edgeRight)
        #expect(flipped.flippedLeft)
    }

    @Test("A pop-up lines its chosen row over the trigger and its title up with the trigger title")
    func popUpPlacement() {
        let screen = CGRect(x: 0, y: 0, width: 1000, height: 800)
        let trigger = CGRect(x: 200, y: 400, width: 180, height: 28)
        let offset = TranscriberMenuPanelLayout.chosenRowOffsetFromTop(rowIndex: 2, showsMarkColumn: true)
        let titleInset = TranscriberMenuPanelLayout.popUpTitleOffset(showsMarkColumn: true)
        let size = CGSize(width: 240, height: 180)
        let placed = TranscriberMenuPanelLayout.place(anchor: .popUp(trigger: trigger, chosenRowOffsetFromTop: offset, titleInset: titleInset),
                                                  panelSize: size, visibleFrame: screen)
        let rowCenter = placed.origin.y + size.height - offset
        #expect(abs(rowCenter - trigger.midY) < 0.001)
        #expect(placed.origin.x + titleInset == trigger.minX + TranscriberMenuPanelLayout.popUpTriggerTitleInset)
    }

    @Test("A context panel opens its top-left at the pointer and flips inside the screen edges")
    func contextPlacement() {
        let screen = CGRect(x: 0, y: 0, width: 1000, height: 800)
        let size = CGSize(width: 280, height: 200)
        let point = CGPoint(x: 500, y: 500)
        let placed = TranscriberMenuPanelLayout.place(anchor: .pointer(point), panelSize: size, visibleFrame: screen)
        #expect(placed.origin.x == 500)
        #expect(placed.origin.y == 300)
        #expect(!placed.flippedAbove && !placed.flippedLeft)
        let lowCorner = CGPoint(x: 950, y: 100)
        let clamped = TranscriberMenuPanelLayout.place(anchor: .pointer(lowCorner), panelSize: size, visibleFrame: screen)
        let clampedRight: CGFloat = 712
        #expect(clamped.origin.x == clampedRight)
        #expect(clamped.origin.y == 8)
        #expect(clamped.flippedAbove && clamped.flippedLeft)
    }

    @Test("The status panel sits 4 points under the menu bar, left aligned with its button and clamped to the screen")
    func statusPlacement() {
        let screen = CGRect(x: 0, y: 0, width: 1000, height: 800)
        let button = CGRect(x: 800, y: 770, width: 30, height: 24)
        let size = CGSize(width: 280, height: 300)
        let placed = TranscriberMenuPanelLayout.place(anchor: .statusButton(button: button), panelSize: size, visibleFrame: screen)
        #expect(placed.origin.y + size.height == button.minY - TranscriberMenuPanelLayout.statusGap)
        let placedRight: CGFloat = 712
        #expect(placed.origin.x == placedRight)
        #expect(placed.flippedLeft)
    }

    @Test("Placement scales its gap, margin and pop-up row offsets with the zoom")
    func zoomedPlacement() {
        let screen = CGRect(x: 0, y: 0, width: 1000, height: 800)
        let trigger = CGRect(x: 200, y: 400, width: 180, height: 35)
        let size = CGSize(width: 240, height: 225)
        let offset = TranscriberMenuPanelLayout.chosenRowOffsetFromTop(rowIndex: 2, showsMarkColumn: true)
        let titleInset = TranscriberMenuPanelLayout.popUpTitleOffset(showsMarkColumn: true)
        let placed = TranscriberMenuPanelLayout.place(
            anchor: .popUp(trigger: trigger, chosenRowOffsetFromTop: offset, titleInset: titleInset),
            panelSize: size, visibleFrame: screen, zoom: 1.25)
        let rowCenter = placed.origin.y + size.height - offset * 1.25
        #expect(abs(rowCenter - trigger.midY) < 0.001)
        #expect(placed.origin.x + titleInset * 1.25 == trigger.minX + TranscriberMenuPanelLayout.popUpTriggerTitleInset * 1.25)

        let listTrigger = CGRect(x: 100, y: 300, width: 120, height: 28)
        let below = TranscriberMenuPanelLayout.place(anchor: .list(trigger: listTrigger),
                                                panelSize: CGSize(width: 220, height: 200),
                                                visibleFrame: screen, zoom: 1.25)
        #expect(below.origin.y == listTrigger.minY - TranscriberMenuPanelLayout.gap * 1.25 - 200)
        let edge = TranscriberMenuPanelLayout.place(anchor: .list(trigger: CGRect(x: 900, y: 300, width: 120, height: 28)),
                                               panelSize: CGSize(width: 220, height: 200),
                                               visibleFrame: screen, zoom: 1.25)
        #expect(edge.origin.x == screen.maxX - TranscriberMenuPanelLayout.margin * 1.25 - 220)
        #expect(edge.flippedLeft)
    }

    @Test("Visible frame comes from the screen holding the anchor, falling back to the parent screen")
    func anchorScreenSelection() {
        let left = (frame: CGRect(x: 0, y: 0, width: 1000, height: 800), visibleFrame: CGRect(x: 0, y: 0, width: 1000, height: 760))
        let right = (frame: CGRect(x: 1000, y: 0, width: 1200, height: 900), visibleFrame: CGRect(x: 1000, y: 0, width: 1200, height: 860))
        let screens = [left, right]
        let onRight = TranscriberMenuPanelLayout.visibleFrame(
            for: .list(trigger: CGRect(x: 1500, y: 300, width: 100, height: 28)),
            screens: screens, parentVisibleFrame: left.visibleFrame)
        #expect(onRight == right.visibleFrame)
        let pointerOnLeft = TranscriberMenuPanelLayout.visibleFrame(
            for: .pointer(CGPoint(x: 100, y: 100)),
            screens: screens, parentVisibleFrame: right.visibleFrame)
        #expect(pointerOnLeft == left.visibleFrame)
        let offAll = TranscriberMenuPanelLayout.visibleFrame(
            for: .list(trigger: CGRect(x: 5000, y: 300, width: 100, height: 28)),
            screens: screens, parentVisibleFrame: left.visibleFrame)
        #expect(offAll == left.visibleFrame)
    }

    @Test("An anchor reports its live frame after its view scrolls or moves")
    @MainActor
    func liveAnchorFrame() throws {
        let model = TranscriberMenuAnchorModel()
        let clip = NSView(frame: CGRect(x: 0, y: 0, width: 200, height: 120))
        clip.wantsLayer = true
        let scroll = NSScrollView(frame: CGRect(x: 0, y: 0, width: 200, height: 120))
        let document = NSView(frame: CGRect(x: 0, y: 0, width: 200, height: 600))
        scroll.documentView = document
        let anchor = NSView(frame: CGRect(x: 10, y: 400, width: 80, height: 28))
        document.addSubview(anchor)
        let window = NSWindow(contentRect: CGRect(x: 100, y: 100, width: 200, height: 120),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = scroll
        model.attach(anchor)
        let before = model.screenFrame
        #expect(before.width == 80)
        #expect(before.height == 28)
        document.frame.origin.y = -200
        let after = model.screenFrame
        #expect(after != before)
        #expect(abs(after.minY - before.minY + 200) < 0.5)
        _ = clip
    }

    @Test("A staying-open checkbox section flips its mark in place and keeps the panel open")
    @MainActor
    func checkboxSection() {
        var flipped: [String] = []
        let sections = [
            TranscriberActionSection(id: "filters", title: "Show", actions: [
                TranscriberAction(id: "photos", title: "Has photos", symbol: "photo", mark: .on) { flipped.append("photos") },
                TranscriberAction(id: "links", title: "Has links", symbol: "link", mark: .off) { flipped.append("links") },
            ], kind: .checkbox, staysOpen: true),
        ]
        let request = TranscriberMenuPanelRequest(title: "Filters", sections: sections, variant: .list)
        let model = TranscriberMenuPanelModel(request: request)
        model.open()
        let action = sections[0].actions[1]
        model.run(action)
        #expect(flipped == ["links"])
        #expect(model.request.sections[0].actions[1].mark == .on)
        #expect(model.request.sections[0].actions[0].mark == .on)
        #expect(model.state.pages.isEmpty)
    }

    @Test("A page shows a back row, opens on Right and comes back, and the accessibility tree carries menu roles, marks and submenus")
    @MainActor
    func pageAndAccessibility() {
        let sections = radioSections
        let request = TranscriberMenuPanelRequest(title: "Options", sections: sections, variant: .list, selectedID: "one")
        let model = TranscriberMenuPanelModel(request: request)
        model.open()
        model.hover("parent")
        #expect(model.handle(.openPage))
        #expect(model.pageTitle == "More")
        #expect(model.handle(.back))
        #expect(model.pageTitle == nil)
        #expect(model.handle(.back))

        let tree = TranscriberMenuAccessibilityBuilder.tree(title: "Options", sections: sections)
        #expect(tree.role == "menu")
        #expect(tree.label == "Options")
        #expect(tree.children.contains { $0.role == "staticText" && $0.label == "Models" })
        let chosen = tree.children.first { $0.role == "menuItem" && $0.label == "One" }
        #expect(chosen?.markChar == "✓")
        let mixed = tree.children.first { $0.label == "Éclair review" }
        #expect(mixed?.markChar == "–")
        let parent = tree.children.first { $0.label == "More" }
        #expect(parent?.hasSubmenu == true)
        #expect(parent?.children.first?.role == "menu")
        #expect(parent?.children.first?.children.first?.label == "Child")

        let view = TranscriberMenuPanelAccessibilityView(frame: NSRect(x: 0, y: 0, width: 330, height: 200))
        view.apply(title: "Options", sections: sections, onRun: { model.run($0) }, onBack: {})
        #expect(view.accessibilityRole() == .menu)
        #expect(view.accessibilityLabel() == "Options")
        let children = (view.accessibilityChildren() ?? []).compactMap { $0 as? TranscriberAccessibilityMenuItem }
        #expect(children.count == tree.children.count)
        #expect(children.first { $0.accessibilityLabel() == "One" }?.accessibilityValue() as? String == "✓")
        #expect(children.first { $0.accessibilityLabel() == "Disabled" }?.isAccessibilityEnabled() == false)
        let more = children.first { $0.accessibilityLabel() == "More" }
        #expect(more?.accessibilityChildren()?.count == 1)

        let pageTree = TranscriberMenuAccessibilityBuilder.tree(title: "Options", sections: sections, pageTitle: "More", parentTitle: "Options")
        #expect(pageTree.children.first?.label == "Back to Options", "first: \(String(describing: pageTree.children.first))")
    }
}
