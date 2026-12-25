// ───────────────────────────────────────────────────────────────
// MODULE: Menu Panel V2 Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import SwiftUI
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

    @Test("A list that opens with commands starts on its first command, a list of choices and a page on the current row")
    @MainActor
    func commandsKeepReturnOnTheFirstCommand() {
        // Command-K on Meetings: the meeting's commands, then the view with one row always chosen.
        let commands = TranscriberActionSection(id: "meeting", actions: [
            TranscriberAction(id: "open", title: "Open", symbol: "arrow.right"),
            TranscriberAction(id: "move", title: "Move", symbol: "folder"),
        ])
        let view = TranscriberActionSection(id: "view", title: "View", actions: [
            TranscriberAction(id: "columns", title: "Columns", symbol: "square"),
            TranscriberAction(id: "list", title: "List", symbol: "square", isChosen: true),
        ])
        var panel = TranscriberActionPanelState()
        panel.open()
        #expect(panel.selectedID(root: [commands, view]) == "open")
        let hosted = TranscriberMenuPanelModel(request: .init(title: "Actions", sections: [commands, view], variant: .commandK))
        hosted.open()
        #expect(hosted.selectedID == "open")
        let context = TranscriberContextMenuCoordinator()
        context.open(TranscriberContextMenuRequest(itemID: "one", title: "One", sections: [commands, view],
                                              anchor: .init(x: 0, y: 0, width: 100, height: 30), pointX: 10, onClose: nil))
        #expect(context.selectedID == "open")
        context.close()
        // The same rows as a page of choices start on the current one.
        panel.openPage(title: "View", sections: [commands, view])
        #expect(panel.selectedID(root: []) == "list")

        // A list of choices may hold its current row in a later group, with commands after it.
        func radio(_ id: String, on: Bool) -> TranscriberActionSection {
            TranscriberActionSection(id: id, actions: [
                TranscriberAction(id: id + "-row", title: id, symbol: "", mark: on ? .on : .off),
            ], kind: .radio)
        }
        let scope = [radio("folders", on: false), radio("activity", on: true), commands]
        #expect(TranscriberActionPanelLogic.startID(in: scope, query: "") == "activity-row")
        #expect(TranscriberActionPanelLogic.startID(in: [view, commands], query: "") == "list")
        #expect(TranscriberActionPanelLogic.startID(in: scope, query: "o") == "folders-row")
    }

    @Test("A list opened on a row below the ones that show scrolls to it, a visible one stays at the top")
    func openingScrollsOnlyToAHiddenRow() {
        let sections = [TranscriberActionSection(id: "languages", actions: (0..<40).map {
            TranscriberAction(id: "l\($0)", title: "Language \($0)", symbol: "", mark: $0 == 30 ? .on : .off)
        }, kind: .radio)]
        let edges = TranscriberActionPanelLogic.rowEdges(of: sections)
        let fit = TranscriberActionPanelLogic.listFit(edges: edges, cap: TranscriberListMetrics.actionPanelRoomCap)
        let start = TranscriberActionPanelLogic.startID(in: sections, query: "")
        #expect(start == "l30")
        #expect(TranscriberActionPanelLogic.endsBelowFold(start, in: sections, edges: edges, rowsHeight: fit.rowsHeight))
        #expect(!TranscriberActionPanelLogic.endsBelowFold("l0", in: sections, edges: edges, rowsHeight: fit.rowsHeight))
        #expect(!TranscriberActionPanelLogic.endsBelowFold("l3", in: sections, edges: edges, rowsHeight: fit.rowsHeight))
        #expect(!TranscriberActionPanelLogic.endsBelowFold(nil, in: sections, edges: edges, rowsHeight: fit.rowsHeight))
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

    @Test("A list says that it goes on until its last row is in view")
    func rowsBelowTheCutEdge() {
        #expect(TranscriberActionPanelLogic.hasRowsBelow(contentHeight: 520, visibleBottom: 340))
        #expect(!TranscriberActionPanelLogic.hasRowsBelow(contentHeight: 520, visibleBottom: 520))
        #expect(!TranscriberActionPanelLogic.hasRowsBelow(contentHeight: 520, visibleBottom: 519.5))
        #expect(!TranscriberActionPanelLogic.hasRowsBelow(contentHeight: 120, visibleBottom: 120))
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

    @Test("A list panel fits content between 220 and 330, never narrower than a short trigger, and only a long name takes it to 440")
    func listWidth() {
        let tiny = [TranscriberActionSection(id: "a", actions: [TranscriberAction(id: "x", title: "X", symbol: "x")])]
        #expect(TranscriberMenuPanelLayout.listWidth(sections: tiny, width: nil, triggerWidth: 0) == 220)
        #expect(TranscriberMenuPanelLayout.listWidth(sections: tiny, width: nil, triggerWidth: 260) == 260)
        let long = [TranscriberActionSection(id: "a", actions: [TranscriberAction(id: "x", title: String(repeating: "Wide ", count: 20), symbol: "x")])]
        #expect(TranscriberMenuPanelLayout.listWidth(sections: long, width: nil, triggerWidth: 0) == 440)
        #expect(TranscriberMenuPanelLayout.listWidth(sections: long, width: 280, triggerWidth: 0) == 280)
        // A row with a second line keeps its whole name beside the step that fixes it.
        func model(_ subtitle: String?) -> [TranscriberActionSection] {
            [TranscriberActionSection(id: "m", actions: [TranscriberAction(id: "m", title: "Nemotron 3.5 Multilingual", symbol: "",
                                                                           subtitle: subtitle, mark: .on, valueText: "Download")])]
        }
        let plain = TranscriberMenuPanelLayout.listWidth(sections: model(nil), width: nil, triggerWidth: 0)
        #expect(TranscriberMenuPanelLayout.listWidth(sections: model("Not downloaded"), width: nil, triggerWidth: 0) == min(plain + 28, 330))
        #expect(TranscriberMenuPanelLayout.listWidth(sections: model(String(repeating: "word ", count: 20)), width: nil, triggerWidth: 0) == 330)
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

        // A trigger at the end of its row ends its panel on the same right edge.
        let end = CGRect(x: 500, y: 300, width: 120, height: 28)
        let trailing = TranscriberMenuPanelLayout.place(anchor: .list(trigger: end, alignsTrailing: true),
                                                   panelSize: size, visibleFrame: screen)
        #expect(trailing.origin.x + size.width == end.maxX)
        #expect(!trailing.flippedLeft)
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
        let clampedRight: CGFloat = 708
        #expect(clamped.origin.x == clampedRight)
        #expect(clamped.origin.y == 12)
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

    /// A language list whose chosen row is not the first, as a model row's chip passes it.
    private var languageSections: [TranscriberActionSection] {
        [TranscriberActionSection(id: "languages", actions: [
            TranscriberAction(id: "en", title: "English", symbol: "", mark: .off),
            TranscriberAction(id: "nl", title: "Dutch", symbol: "", mark: .on),
        ], kind: .radio)]
    }

    @Test("A menu that passes no row opens on the checked one, so Return keeps the choice")
    @MainActor
    func opensOnTheCheckedRow() {
        for variant in [TranscriberMenuPanelVariant.list, .listWithField, .context] {
            let model = TranscriberMenuPanelModel(request: .init(title: "Language", sections: languageSections, variant: variant))
            model.open()
            #expect(model.selectedID == "nl", "\(variant)")
        }
        let asked = TranscriberMenuPanelModel(request: .init(title: "Language", sections: languageSections,
                                                             variant: .list, selectedID: "en"))
        asked.open()
        #expect(asked.selectedID == "en", "a row the caller names still wins")

        var state = TranscriberActionPanelState()
        state.open()
        #expect(state.selectedID(root: languageSections) == "nl")

        // A child page starts the same way, and a typed filter starts at its first match.
        let parent = [TranscriberActionSection(id: "root", actions: [
            TranscriberAction(id: "change", title: "Language…", symbol: "globe", children: languageSections),
        ])]
        let paged = TranscriberMenuPanelModel(request: .init(title: "Model", sections: parent, variant: .list))
        paged.open()
        #expect(paged.handle(.openPage))
        #expect(paged.selectedID == "nl")
        paged.setQuery("e")
        #expect(paged.selectedID == "en")
    }

    @Test("A child page names itself once, searches with one word and needs no field until a letter is typed")
    @MainActor
    func childPageNamesItselfOnce() throws {
        let children = [TranscriberActionSection(id: "models", title: "Final transcript", actions: [
            TranscriberAction(id: "a", title: "Alpha", symbol: ""),
            TranscriberAction(id: "b", title: "Beta", symbol: ""),
        ])]
        let parent = [TranscriberActionSection(id: "root", actions: [
            TranscriberAction(id: "final", title: "Final transcript", symbol: "cpu", children: children, filtersPage: false),
        ])]
        for variant in [TranscriberMenuPanelVariant.listWithField, .context] {
            let model = TranscriberMenuPanelModel(request: .init(title: "Models", sections: parent, variant: variant))
            model.open()
            #expect(model.handle(.openPage))
            #expect(model.visibleSections.first?.title == nil, "\(variant)")
            #expect(!model.showsField, "\(variant)")
            #expect(model.handle(.typeCharacter("b")))
            #expect(model.showsField)
            #expect(model.visibleSections.flatMap(\.actions).map(\.id) == ["b"])
            #expect(model.handle(.back))
            #expect(model.pageTitle == nil)
        }
        // A group with a name of its own keeps it.
        let other = TranscriberActionPanelLogic.withoutRepeatedTitle(children, pageTitle: "Live text")
        #expect(other.first?.title == "Final transcript")
        let page = TranscriberActionPanel(pageTitle: "Final transcript", sections: children, selectedID: nil,
                                          query: .constant(""), onRun: { _ in })
        #expect(page.fieldPrompt == "Search…")
    }

    @Test("A plain row of a staying-open section runs and leaves the menu up")
    @MainActor
    func plainRowStaysOpen() {
        var played = 0
        var leaves = 0
        let sections = [TranscriberActionSection(id: "samples", actions: [
            TranscriberAction(id: "one", title: "Sample", symbol: "play.fill") { played += 1 },
        ], staysOpen: true)]
        let model = TranscriberMenuPanelModel(request: .init(title: "Play sample", sections: sections, variant: .list))
        model.onLeaf = { _ in leaves += 1 }
        model.open()
        model.run(sections[0].actions[0])
        #expect(played == 1)
        #expect(leaves == 0)
        #expect(model.request.sections[0].actions[0].mark == .none, "only a check box flips")
    }

    @Test("The menu pictures are all drawn at one density, so a pair of zooms measures its ratio")
    @MainActor
    func menuPicturesShareOneDensity() {
        #expect(MenusStateShots.components().allSatisfy { $0.terms.density == MenusStateShots.pixelsPerPoint })
    }

    @Test("A list takes the room its host has, up to 560 points, and is cut to a room short of the shared cap")
    func listUsesTheRoom() {
        func list(maximum: CGFloat? = nil, room: CGFloat?) -> CGFloat {
            TranscriberActionPanelLogic.listHeight(maximumHeight: maximum, roomCap: room, showsFilterField: true,
                                                   hasBackRow: false, hasPreview: false, footerReserved: 0)
        }
        let field = TranscriberListMetrics.actionPanelSearchHeight + TranscriberListMetrics.actionPanelHairline
        #expect(list(room: nil) == TranscriberListMetrics.actionPanelScrollCap)
        #expect(list(room: 200) == 200 - field)
        #expect(list(room: 40) == TranscriberListMetrics.minimumActionPanelListHeight)
        #expect(list(room: 500) == 500 - field)
        #expect(list(room: 2_000) == TranscriberListMetrics.actionPanelRoomCap)
        // A caller's own bound still wins over the room.
        #expect(list(maximum: 260, room: 2_000) == 260 - field)
        // A screen that places its own panel gets the same room as the shared overlay, less the
        // gap under the bar and the margin, so its list grows too.
        let room = TranscriberActionPanelLogic.room(surfaceHeight: rem(800))
        #expect(abs(room - (800 - 6 - TranscriberMenuPanelLayout.margin)) < 0.001)

        let window = CGRect(x: 100, y: 100, width: 800, height: 600)
        let screen = CGRect(x: 0, y: 0, width: 1440, height: 900)
        let trigger = CGRect(x: 200, y: 600, width: 100, height: 28)
        let below = TranscriberMenuPanelLayout.room(for: .list(trigger: trigger), visibleFrame: screen, parentFrame: window)
        #expect(below == trigger.minY - window.minY - TranscriberMenuPanelLayout.gap - TranscriberMenuPanelLayout.margin)
        let pointer = TranscriberMenuPanelLayout.room(for: .pointer(.zero), visibleFrame: screen, parentFrame: window)
        #expect(pointer == window.height - 2 * TranscriberContextMenuLayout.margin)
        // At 200 percent the same window holds half as many points.
        let zoomed = TranscriberMenuPanelLayout.room(for: .pointer(.zero), visibleFrame: screen, parentFrame: window, zoom: 2)
        #expect(zoomed == (window.height - 4 * TranscriberContextMenuLayout.margin) / 2)
        let loose = TranscriberMenuPanelLayout.room(for: .pointer(.zero), visibleFrame: screen, parentFrame: nil)
        #expect(loose == screen.height - 2 * TranscriberContextMenuLayout.margin)
    }

    @Test("A panel inside the window is cut to the height the window has, under a bar it must leave in sight")
    func panelStaysInsideItsSurface() {
        func list(limit: CGFloat?) -> CGFloat {
            TranscriberActionPanelLogic.listHeight(maximumHeight: nil, roomCap: limit, limit: limit, showsFilterField: true,
                                                   hasBackRow: false, hasPreview: false, footerReserved: 0)
        }
        let field = TranscriberListMetrics.actionPanelSearchHeight + TranscriberListMetrics.actionPanelHairline
        #expect(list(limit: nil) == TranscriberListMetrics.actionPanelScrollCap)
        // A low window cuts the list under the shared cap, so the panel never passes its edge.
        #expect(list(limit: 295) == 295 - field)
        #expect(list(limit: 40) == TranscriberListMetrics.minimumActionPanelListHeight)
        #expect(list(limit: 500) == 500 - field)

        let surface = CGRect(x: 0, y: 40, width: 800, height: 600)
        let bar = CGRect(x: 0, y: 150, width: 800, height: 44)
        #expect(TranscriberActionPanelLogic.covered(by: bar, surface: surface) == 154)
        #expect(TranscriberActionPanelLogic.covered(by: nil, surface: surface) == 0)
        #expect(TranscriberActionPanelLogic.covered(by: CGRect(x: 0, y: 0, width: 800, height: 30), surface: surface) == 0)
        let open = TranscriberActionPanelLogic.room(surfaceHeight: 600)
        let under = TranscriberActionPanelLogic.room(surfaceHeight: 600, covered: 154)
        #expect(abs(open - under - 154 / rem(1)) < 0.001)
    }

    @Test("The More below line goes once the end of the list fits in its place")
    func listEndTakesTheMoreLine() {
        let rows: CGFloat = 300
        let more = TranscriberListMetrics.actionPanelMoreHeight
        #expect(TranscriberActionPanelLogic.listEndIsInView(end: rows + more, rowsHeight: rows))
        #expect(!TranscriberActionPanelLogic.listEndIsInView(end: rows + more + 4, rowsHeight: rows))
        let long = TranscriberActionPanelListFit(rowsHeight: rows, continues: true)
        #expect(TranscriberActionPanelLogic.viewportHeight(long, showsListEnd: false) == rows)
        #expect(TranscriberActionPanelLogic.viewportHeight(long, showsListEnd: true) == rows + more)
        let short = TranscriberActionPanelListFit(rowsHeight: rows, continues: false)
        #expect(TranscriberActionPanelLogic.viewportHeight(short, showsListEnd: true) == rows)
    }

    @Test("Two columns end above the next section title, with room for the fade and the More below line")
    @MainActor
    func columnsEndAboveTheNextTitle() {
        let columns = TemplateLayoutText.slashColumns(query: "")
        let spans = TranscriberActionPanelLogic.columnSpans(of: columns)
        let padding = TranscriberListMetrics.actionPanelPadding
        let header = TranscriberContextMenuLayout.headerHeight
        let row = TranscriberListMetrics.actionPanelRowHeight
        let separator = TranscriberListMetrics.actionPanelHairline + 2 * TranscriberContextMenuLayout.dividerPadding
        // The Text title of the left column, under its six placeholder rows, stands in the spans.
        let textTitleTop = padding + header + 6 * row + separator
        #expect(TranscriberActionPanelLogic.headerSpans(of: columns[0]).contains(
            TranscriberActionPanelRowSpan(top: textTitleTop, bottom: textTitleTop + header)))
        // 298 is what the list gets in a window of 1410 by 690 at 150 percent.
        let cap: CGFloat = 298
        let fit = TranscriberActionPanelLogic.columnFit(spans: spans, cap: cap)
        #expect(fit.continues)
        #expect(fit.rowsHeight <= cap - TranscriberListMetrics.actionPanelFadeHeight
            - TranscriberListMetrics.actionPanelMoreHeight)
        #expect(fit.rowsHeight < textTitleTop)
        #expect(TranscriberActionPanelLogic.cutsNoRow(at: fit.rowsHeight, spans: spans))
        for cap in stride(from: CGFloat(180), through: 360, by: 4) {
            let fit = TranscriberActionPanelLogic.columnFit(spans: spans, cap: cap)
            #expect(fit.continues, "\(cap)")
            #expect(fit.rowsHeight <= cap - TranscriberListMetrics.actionPanelFadeHeight
                - TranscriberListMetrics.actionPanelMoreHeight, "\(cap)")
            #expect(TranscriberActionPanelLogic.cutsNoRow(at: fit.rowsHeight, spans: spans), "\(cap)")
        }
    }

    @Test("Menu and panel triggers wear the shared chrome, say when their panel is open and keep the app's look")
    func triggersTakeTheSharedParts() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("native/sources/native-app")
        let menus = try String(contentsOf: root.appendingPathComponent("design-system/organisms/item-context-menu.swift"), encoding: .utf8)
        // The system's plain style dimmed a control the page had only covered.
        #expect(!menus.contains(".buttonStyle(.plain)"))
        #expect(menus.contains(".transcriberTriggerPress()"))
        // The labels mute their own inks, so an opacity on the trigger would dim them twice.
        #expect(!menus.contains(".opacity(looksEnabled"))
        #expect(menus.contains(".environment(\\.transcriberTriggerIsOpen, isOpen)"))
        #expect(menus.contains(".transcriberTriggerChrome(.field)"))
        for name in ["design-system/organisms/action-panel.swift", "custom-panel.swift"] {
            let panel = try String(contentsOf: root.appendingPathComponent(name), encoding: .utf8)
            #expect(panel.contains(".transcriberElevation("), "\(name)")
            #expect(!panel.contains(".shadow("), "\(name)")
        }
    }

    @Test("A list too tall for both sides of its trigger is cut to the larger one and stays inside its window")
    @MainActor
    func tallListStaysInTheWindow() {
        let screen = CGRect(x: 0, y: 0, width: 1440, height: 900)
        let window = CGRect(x: 100, y: 100, width: 900, height: 600)
        let trigger = CGRect(x: 200, y: 480, width: 120, height: 28)
        let anchor = TranscriberMenuPanelAnchor.list(trigger: trigger)
        let bounds = TranscriberMenuPanelLayout.windowBounds(for: anchor, visibleFrame: screen, parentFrame: window)
        #expect(bounds == window)
        let cap = TranscriberMenuPanelLayout.roomCap(for: anchor, visibleFrame: screen, parentFrame: window,
                                                   windowBounds: bounds)
        let below = trigger.minY - window.minY - TranscriberMenuPanelLayout.gap - TranscriberMenuPanelLayout.margin
        #expect(cap == below)
        let height = TranscriberMenuPanelLayout.estimatedHeight(sections: rows(40), variant: .listWithField, roomCap: cap)
        #expect(height <= below)
        let placed = TranscriberMenuPanelLayout.place(anchor: anchor, panelSize: CGSize(width: 260, height: height),
                                                    visibleFrame: window)
        #expect(!placed.flippedAbove)
        #expect(placed.origin.y >= window.minY + TranscriberMenuPanelLayout.margin)
        #expect(placed.origin.y + height == trigger.minY - TranscriberMenuPanelLayout.gap)

        // Taller than either side even so: the side with more room wins and the window holds it.
        let tall = TranscriberMenuPanelLayout.place(anchor: anchor, panelSize: CGSize(width: 260, height: 500),
                                                  visibleFrame: window)
        #expect(!tall.flippedAbove)
        #expect(tall.origin.y == window.minY + TranscriberMenuPanelLayout.margin)
    }

    @Test("A menu of a window too small for a list takes the screen and keeps the shared height")
    @MainActor
    func smallWindowLeavesTheMenuTheScreen() {
        let screen = CGRect(x: 0, y: 0, width: 1440, height: 900)
        let card = CGRect(x: 600, y: 700, width: 360, height: 120)
        let anchor = TranscriberMenuPanelAnchor.list(trigger: CGRect(x: 620, y: 720, width: 100, height: 28))
        #expect(TranscriberMenuPanelLayout.windowBounds(for: anchor, visibleFrame: screen, parentFrame: card) == nil)
        #expect(TranscriberMenuPanelLayout.roomCap(for: anchor, visibleFrame: screen, parentFrame: card,
                                                 windowBounds: nil) == nil)
        // A panel without a window, such as the status panel, keeps the room of the screen.
        #expect(TranscriberMenuPanelLayout.roomCap(for: anchor, visibleFrame: screen, parentFrame: nil, windowBounds: nil)
            == TranscriberMenuPanelLayout.room(for: anchor, visibleFrame: screen, parentFrame: nil))
    }

    /// The rows of the panel People opens on a person, by their shape: groups, described rows and
    /// one-line rows.
    private var peopleShapedSections: [TranscriberActionSection] {
        func group(_ id: String, title: String? = nil, _ described: [Bool]) -> TranscriberActionSection {
            TranscriberActionSection(id: id, title: title, actions: described.enumerated().map { index, isDescribed in
                TranscriberAction(id: "\(id)-\(index)", title: "Row", symbol: "person",
                                  subtitle: isDescribed ? "What it does." : nil)
            })
        }
        return [group("person", title: "Avery Quinn", [true, true, false, false, true, false]),
                group("delete", [false, false]),
                group("people", title: "People", [false, false, false]),
                group("all", [false]),
                group("panel", [false])]
    }

    @Test("At 100 percent the People panel stops on a whole row and says that rows remain")
    @MainActor
    func peoplePanelSaysThatItGoesOn() throws {
        let cap = TranscriberListMetrics.actionPanelRoomCap
        let edges = TranscriberActionPanelLogic.rowEdges(of: peopleShapedSections)
        let fit = TranscriberActionPanelLogic.listFit(edges: edges, cap: cap)
        #expect(fit.continues)
        #expect(edges.contains(fit.rowsHeight))
        #expect(fit.rowsHeight <= cap - TranscriberListMetrics.actionPanelMoreHeight)
        let end = try #require(edges.last) + TranscriberListMetrics.actionPanelPadding
        #expect(!TranscriberActionPanelLogic.showsListEnd(end: end, fit: fit))
        // A first fit that took the list for whole must not leave its answer to the measured one.
        let early = TranscriberActionPanelListFit(rowsHeight: cap, continues: false)
        #expect(!TranscriberActionPanelLogic.showsListEnd(end: end, fit: early))
        // Scrolled to its end, the list takes the line's place.
        #expect(TranscriberActionPanelLogic.showsListEnd(end: fit.rowsHeight + TranscriberListMetrics.actionPanelMoreHeight,
                                                         fit: fit))
    }

    @Test("The caret of a pop-up is the size of every other field caret")
    func popUpCaretSize() {
        #expect(TranscriberMenuTriggerLayout.popUpIndicatorSize == 12)
    }

    // MARK: Room, height and keys of a hosted panel

    private func rows(_ count: Int, marked: Int? = nil) -> [TranscriberActionSection] {
        [TranscriberActionSection(id: "rows", actions: (0..<count).map {
            TranscriberAction(id: "r\($0)", title: "Row \($0)", symbol: "", mark: $0 == marked ? .on : .off)
        }, kind: .radio)]
    }

    @Test("The width of a panel counts the names of the pages under its rows")
    @MainActor func widthCountsPages() {
        let page = TranscriberActionSection(id: "p", actions: [
            TranscriberAction(id: "long", title: "Client projects and the northern region", symbol: "folder"),
        ])
        let root = [TranscriberActionSection(id: "a", actions: [
            TranscriberAction(id: "move", title: "Move", symbol: "folder", children: [page]),
        ])]
        #expect(TranscriberMenuPanelLayout.withPages(root).map(\.id) == ["a", "p"])
        let model = TranscriberMenuPanelModel(request: TranscriberMenuPanelRequest(title: "Move", sections: root, variant: .list))
        #expect(model.panelWidth == TranscriberMenuPanelLayout.listWidth(sections: [page], width: nil, triggerWidth: 0))
        #expect(model.panelWidth > TranscriberMenuPanelLayout.listWidth(sections: root, width: nil, triggerWidth: 0))
    }

    @Test("A panel that changes height keeps its edge at the trigger and stays on the screen")
    func resizedPanel() {
        let screen = CGRect(x: 0, y: 0, width: 1000, height: 800)
        let high = TranscriberMenuPanelAnchor.list(trigger: CGRect(x: 100, y: 600, width: 120, height: 28))
        let below = TranscriberMenuPanelLayout.place(anchor: high, panelSize: CGSize(width: 220, height: 200), visibleFrame: screen)
        let shorter = TranscriberMenuPanelLayout.resized(below, to: 80, anchor: high, visibleFrame: screen)
        #expect(shorter.origin.y + 80 == below.origin.y + 200)
        let longer = TranscriberMenuPanelLayout.resized(below, to: 700, anchor: high, visibleFrame: screen)
        #expect(longer.origin.y == TranscriberMenuPanelLayout.margin)

        let low = TranscriberMenuPanelAnchor.list(trigger: CGRect(x: 100, y: 100, width: 120, height: 28))
        let above = TranscriberMenuPanelLayout.place(anchor: low, panelSize: CGSize(width: 220, height: 200), visibleFrame: screen)
        #expect(above.flippedAbove)
        #expect(TranscriberMenuPanelLayout.resized(above, to: 80, anchor: low, visibleFrame: screen).origin.y == above.origin.y)
        #expect(above.windowFrame(shadowMargin: 32) == CGRect(x: 68, y: above.origin.y - 32, width: 284, height: 264))
    }

    @Test("The chosen row of a long pop-up is placed where the scrolled list shows it")
    func shownRowOffset() {
        let sections = rows(40)
        let cap = TranscriberListMetrics.actionPanelScrollCap
        let fit = TranscriberActionPanelLogic.listFit(edges: TranscriberActionPanelLogic.rowEdges(of: sections), cap: cap)
        func shown(_ row: Int) -> CGFloat {
            let offset = TranscriberMenuPanelLayout.chosenRowOffsetFromTop(rowIndex: row, showsMarkColumn: true)
            return TranscriberMenuPanelLayout.shownRowOffset(offset, sections: sections, cap: cap)
        }
        #expect(shown(2) == TranscriberMenuPanelLayout.chosenRowOffsetFromTop(rowIndex: 2, showsMarkColumn: true))
        // A row far down stands near the middle. The list opens on a row's edge, so it is off by less
        // than a row.
        #expect(abs(shown(20) - fit.rowsHeight / 2) < TranscriberListMetrics.actionPanelRowHeight)
        // The last row stands at the end of the list, above its padding, in a viewport that
        // starts on a row's edge.
        let atEnd = TranscriberActionPanelLogic.viewportHeight(
            fit, showsListEnd: true, spans: TranscriberActionPanelLogic.rowSpans(of: sections))
        #expect(atEnd <= fit.rowsHeight + TranscriberListMetrics.actionPanelMoreHeight)
        #expect(shown(39) == atEnd - TranscriberListMetrics.actionPanelPadding - TranscriberListMetrics.actionPanelRowHeight / 2)
    }

    @Test("Delete runs the row that shows it, but edits text once a field has the keyboard")
    func deleteKey() {
        let delete = TranscriberShortcut(key: .delete)
        #expect(TranscriberMenuPanelKeyboard.interpret(shortcut: delete, variant: .context, fieldFocused: false, queryIsEmpty: true) == .keyEquivalent(delete))
        #expect(TranscriberMenuPanelKeyboard.interpret(shortcut: delete, variant: .context, fieldFocused: true, queryIsEmpty: true) == nil)
        func route(_ takesDelete: Bool) -> TranscriberListCommand? {
            TranscriberKeyRouting.command(for: delete, focus: .singleLineField, menuOwnsShortcut: false, takesDelete: takesDelete)
        }
        #expect(route(true) == .shortcut(delete))
        #expect(route(false) == nil)
    }

    @Test("A page menu opens below its row or above it, moves along the page when neither side holds it, and scrolls only in a page too low for it")
    func pagePanelSide() {
        func fit(_ y: CGFloat, height: CGFloat = 330, pageHeight: CGFloat = 700, factor: CGFloat = 1) -> TranscriberPagePanelLayout.Fit {
            TranscriberPagePanelLayout.fit(anchor: CGRect(x: 40, y: y, width: 600, height: 30),
                                           surface: CGSize(width: 900, height: pageHeight),
                                           wantedHeight: height, factor: factor)
        }
        #expect(fit(100) == .init(side: .below, maximumHeight: 700 - 12 - 4 - 130))
        #expect(fit(600) == .init(side: .above, maximumHeight: 600 - 4 - 12))
        // Neither side holds the whole list and the page does, so it stands whole along the edge.
        #expect(fit(320, height: 500) == .init(side: .alongEdge, maximumHeight: TranscriberPagePanelLayout.tallest))
        // A page too low for the whole list leaves it on the larger side, where it scrolls.
        #expect(fit(150, height: 500, pageHeight: 500) == .init(side: .below, maximumHeight: 500 - 12 - 4 - 180))
        #expect(fit(150, pageHeight: 320).side == .alongEdge)
        let edgeMaximum: CGFloat = 320 - 24
        #expect(fit(150, pageHeight: 320).maximumHeight == edgeMaximum)
        // The same page at 150 percent holds two thirds of the points.
        let zoomedMaximum: CGFloat = 700 / 1.5 - 12 - 4 - 120
        let zoomed = fit(150, factor: 1.5)
        #expect(zoomed.side == .below)
        #expect(zoomed.maximumHeight == zoomedMaximum)
        #expect(fit(10, pageHeight: 2000).maximumHeight == TranscriberPagePanelLayout.tallest)
        // A row scrolled past the lower edge hangs its menu from that edge, inside the margin.
        #expect(fit(900, pageHeight: 500) == .init(side: .above, maximumHeight: 500 - 12 - 12))
        #expect(fit(-200, pageHeight: 500) == .init(side: .below, maximumHeight: 500 - 12 - 12))
    }

    @Test("The height the due menu asks for is the height it draws with Remove date")
    @MainActor func dueMenuHeightHolds() {
        let day = Date(timeIntervalSince1970: 1_760_000_000)
        let month = NSHostingView(rootView: TranscriberCalendarPanelView(
            model: TranscriberDatePickerModel(selection: day, now: { day }), drawsSurface: false)).fittingSize.height
        let row = TranscriberListMetrics.actionPanelRowHeight
        let inset = 2 * NotesEditorMetrics.panelPadding
        // Three short choices, a rule, the month, a rule and Remove date.
        let drawn = (3 * row + inset) + 1 + month + 1 + (row + inset)
        #expect(abs(drawn - NotesEditorMetrics.dueMenuHeight) <= 2, "the due menu draws \(drawn)")
    }

    @Test("A page menu that opens upward, or along its page, stays under the page bar")
    func pagePanelUnderBar() {
        // The due chip of the notes in the window of 1225 by 800 at 150 percent, whose page surface
        // starts at the top of the window, under the bar.
        let surface = CGSize(width: 930, height: 900)
        let anchor = CGRect(x: 640, y: 547, width: 134, height: 33)
        let reserve = TranscriberPagePanelLayout.topReserve(surfaceMinY: 0, factor: 1.5)
        #expect(reserve == 57)
        // A surface that already starts under the bar gives nothing up.
        #expect(TranscriberPagePanelLayout.topReserve(surfaceMinY: 57, factor: 1.5) == 0)
        #expect(TranscriberPagePanelLayout.topReserve(surfaceMinY: 200, factor: 1.5) == 0)
        // The page holds the whole menu though neither side of the chip does, so it stands along the
        // lower edge and reaches no higher than the bar.
        let whole = TranscriberPagePanelLayout.fit(anchor: anchor, surface: surface,
                                                   wantedHeight: NotesEditorMetrics.dueMenuHeight,
                                                   factor: 1.5, topReserve: reserve)
        #expect(whole.side == .alongEdge)
        #expect(whole.maximumHeight >= NotesEditorMetrics.dueMenuHeight)
        let wholeTop = surface.height - (TranscriberPagePanelLayout.margin + whole.maximumHeight) * 1.5
        #expect(abs(wholeTop - (reserve + TranscriberPagePanelLayout.margin * 1.5)) < 0.001)

        // In a window too low for it the menu opens above the chip, under the bar, and scrolls.
        let fit = TranscriberPagePanelLayout.fit(anchor: anchor, surface: CGSize(width: 930, height: 700),
                                                 wantedHeight: NotesEditorMetrics.dueMenuHeight,
                                                 factor: 1.5, topReserve: reserve)
        #expect(fit.side == .above)
        let top = anchor.minY - (TranscriberPagePanelLayout.gap + fit.maximumHeight) * 1.5
        #expect(abs(top - (reserve + TranscriberPagePanelLayout.margin * 1.5)) < 0.001)

        let low = TranscriberPagePanelLayout.fit(anchor: CGRect(x: 40, y: 150, width: 600, height: 30),
                                                 surface: CGSize(width: 900, height: 400), wantedHeight: 330,
                                                 factor: 1.5, topReserve: reserve)
        #expect(low.side == .alongEdge)
        let lowMaximum: CGFloat = 400 / 1.5 - 24 - 38
        #expect(abs(low.maximumHeight - lowMaximum) < 0.001)

        // A row scrolled under the bar hangs its menu from below the bar, not from behind it.
        let shown = TranscriberPagePanelLayout.kept(anchor: CGRect(x: 40, y: -200, width: 600, height: 30),
                                                    surface: surface, factor: 1.5, topReserve: reserve)
        #expect(shown.minY == 57)
        #expect(shown.maxY == 69)
    }

    @Test("A floating panel hears a scroll of the view its trigger stands in, and neither a new size nor another view")
    @MainActor func panelHearsItsPageScroll() {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 300, height: 200), styleMask: [.borderless],
                              backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        func scroller(x: CGFloat) -> NSScrollView {
            let view = NSScrollView(frame: NSRect(x: x, y: 0, width: 100, height: 100))
            view.documentView = NSView(frame: NSRect(x: 0, y: 0, width: 100, height: 400))
            window.contentView?.addSubview(view)
            return view
        }
        let holding = scroller(x: 0)
        let other = scroller(x: 150)
        let trigger = window.convertToScreen(NSRect(x: 20, y: 40, width: 40, height: 20))
        var scrolls = 0
        let observers = TranscriberCustomPanelHost.observeScrolls(holding: .list(trigger: trigger), in: window) { scrolls += 1 }
        defer { observers.forEach { NotificationCenter.default.removeObserver($0) } }
        #expect(observers.count == 1)
        other.contentView.scroll(to: NSPoint(x: 0, y: 50))
        holding.contentView.setFrameSize(NSSize(width: 100, height: 80))
        #expect(scrolls == 0)
        holding.contentView.scroll(to: NSPoint(x: 0, y: 50))
        #expect(scrolls > 0)
    }

    @Test("A form pop-up wears the field edge only while it can be opened, and a disabled one the faint edge")
    @MainActor func lockedFieldEdge() {
        #expect(TranscriberMenuTriggerLogic.popUpEdge(isFormField: true, looksEnabled: true) == TranscriberTheme.borderStrong)
        #expect(TranscriberMenuTriggerLogic.popUpEdge(isFormField: true, looksEnabled: false) == TranscriberTheme.listBorder)
        #expect(TranscriberMenuTriggerLogic.popUpEdge(isFormField: false, looksEnabled: true) == TranscriberTheme.surfaceBorder)
        #expect(TranscriberMenuTriggerLogic.popUpEdge(isFormField: false, looksEnabled: false) == TranscriberTheme.listBorder)
    }

    @Test("The shared Text and heading rows carry no icon of their own")
    func insertMenuTextRows() throws {
        let sections = TranscriberSlashInserterModel.leftSections(timeLabel: "", people: [])
        let text = try #require(sections.first { $0.id == "slash.text" })
        #expect(text.actions.map(\.id) == ["slash-text", "slash-h1", "slash-h2", "slash-h3"])
        #expect(text.actions.first?.symbol == NotesToolbarBlockType.text.symbol)
        // The heading rows carry their own mark in their words.
        #expect(text.actions.dropFirst().allSatisfy { $0.symbol.isEmpty })
    }

    @Test("A page menu keeps 12 points to both sides of its page")
    func pagePanelLeading() {
        let page = CGSize(width: 500, height: 700)
        func leading(_ x: CGFloat, trailing: Bool = false) -> CGFloat {
            TranscriberPagePanelLayout.leading(anchor: CGRect(x: x, y: 0, width: 80, height: 20), width: 330, surface: page,
                                               factor: 1, alignsTrailing: trailing)
        }
        #expect(leading(40) == 40)
        let trailingMaximum: CGFloat = 500 - 12 - 330
        #expect(leading(400) == trailingMaximum)
        #expect(leading(0) == 12)
        #expect(leading(380, trailing: true) == 130)
    }

    @Test("A panel that neither side of its row holds stands beside its trigger at 150 percent")
    func pagePanelBesideItsTrigger() {
        let page = CGSize(width: 930, height: 700)
        func leading(_ anchor: CGRect, width: CGFloat = 252) -> CGFloat {
            TranscriberPagePanelLayout.besideLeading(anchor: anchor, width: width, surface: page, factor: 1.5,
                                                     alignsTrailing: true)
        }
        // Right of the trigger, a gap of 4 units away, while it ends inside the page margin.
        #expect(leading(CGRect(x: 120, y: 300, width: 135, height: 60)) == 261)
        #expect(leading(CGRect(x: 393, y: 300, width: 135, height: 60)) == 534)
        // Else left of it, the same gap away.
        #expect(leading(CGRect(x: 650, y: 300, width: 135, height: 60)) == 266)
        #expect(leading(CGRect(x: 402, y: 300, width: 135, height: 60)) == 18)
        // Else where a panel under or over its row would stand.
        let wide = CGRect(x: 100, y: 300, width: 700, height: 60)
        #expect(leading(wide) == TranscriberPagePanelLayout.leading(anchor: wide, width: 252, surface: page,
                                                                   factor: 1.5, alignsTrailing: true))
        #expect(leading(wide) == 422)
    }

    @Test("A menu of a row as wide as its column takes a side of the row instead of covering it, at 150 percent")
    @MainActor func pagePanelKeepsItsTriggerClear() {
        // The surface of the menus is the window, and its top lies under the page bar.
        let reserve = TranscriberPagePanelLayout.topReserve(surfaceMinY: 0, factor: 1.5)
        func fit(_ anchor: CGRect, window: CGSize, wanted: CGFloat, width: CGFloat?) -> TranscriberPagePanelLayout.Fit {
            TranscriberPagePanelLayout.fit(anchor: anchor, surface: window, wantedHeight: wanted, factor: 1.5,
                                           topReserve: reserve, clearingWidth: width)
        }
        let low = CGSize(width: 1410, height: 690)
        let narrow = CGSize(width: 1225, height: 800)
        for (window, row, wanted, above) in [
            (low, CGRect(x: 295, y: 480, width: 1079, height: 60), CGFloat(390), CGFloat(266)),
            (narrow, CGRect(x: 295, y: 450, width: 894, height: 60), CGFloat(400), CGFloat(246)),
        ] {
            for width in [TranscriberBlockActionMenu.width, TranscriberSlashInserterModel.width] {
                let drawn = TranscriberPagePanelLayout.drawnWidth(width, surface: window, factor: 1.5)
                let clear = fit(row, window: window, wanted: wanted, width: drawn)
                #expect(clear.side == .above)
                #expect(abs(clear.maximumHeight - above) < 0.001)
                // Without the flag the menu stands whole along the edge, as before.
                #expect(fit(row, window: window, wanted: wanted, width: nil).side == .alongEdge)
            }
        }
        // A chip has room beside it, so its menu stays along the edge and whole.
        let chip = CGRect(x: 640, y: 547, width: 134, height: 33)
        for window in [low, narrow] {
            #expect(fit(chip, window: window, wanted: 390, width: NotesEditorMetrics.dueMenuWidth)
                == fit(chip, window: window, wanted: 390, width: nil))
            #expect(fit(chip, window: window, wanted: 390, width: NotesEditorMetrics.dueMenuWidth).side == .alongEdge)
        }
        // Where both sides of the row are too low to read a list, the menu covers it as before.
        let middle = CGRect(x: 295, y: 320, width: 1079, height: 90)
        #expect(fit(middle, window: low, wanted: 390, width: TranscriberBlockActionMenu.width).side == .alongEdge)
    }

    @Test("A panel wider than its page keeps the page margin on both sides")
    func pagePanelInANarrowPage() {
        for (pageWidth, drawn) in [(460, 436), (451, 427)] as [(CGFloat, CGFloat)] {
            for factor: CGFloat in [1, 1.5] {
                let page = CGSize(width: pageWidth * factor, height: 700)
                let width = TranscriberPagePanelLayout.drawnWidth(440, surface: page, factor: factor)
                #expect(width == drawn)
                let leading = TranscriberPagePanelLayout.leading(anchor: CGRect(x: 360, y: 20, width: 80, height: 22),
                                                                 width: width, surface: page, factor: factor)
                #expect(leading == TranscriberPagePanelLayout.margin * factor)
                #expect(leading + width * factor == page.width - TranscriberPagePanelLayout.margin * factor)
            }
        }
        #expect(TranscriberPagePanelLayout.drawnWidth(268, surface: CGSize(width: 460, height: 700), factor: 1) == 268)
    }

    @Test("The keys of a page menu move the mark, run a row, open and leave a page, and close it")
    func pageMenuKeys() {
        let page = TranscriberActionSection(id: "p", actions: [TranscriberAction(id: "child", title: "Child", symbol: "")])
        let root = [TranscriberActionSection(id: "a", actions: [
            TranscriberAction(id: "one", title: "One", symbol: ""),
            TranscriberAction(id: "more", title: "More…", symbol: "", children: [page]),
            TranscriberAction(id: "delete", title: "Delete", symbol: "", shortcut: TranscriberShortcut(key: .delete)),
        ])]
        func ran(_ outcome: TranscriberActionPanelState.KeyOutcome) -> String? {
            if case .run(let action) = outcome { return action.id }
            return nil
        }
        var state = TranscriberActionPanelState()
        #expect(ran(state.handle(.activate, root: root)) == nil)
        state.open()
        #expect(state.selectedID(root: root) == "one")
        _ = state.handle(.moveDown, root: root)
        #expect(state.selectedID(root: root) == "more")
        _ = state.handle(.shortcut(.rightArrow), root: root)
        #expect(state.pageTitle == "More")
        _ = state.handle(.shortcut(.leftArrow), root: root)
        #expect(state.pageTitle == nil && state.isOpen)
        #expect(state.selectedID(root: root) == "more")
        #expect(ran(state.handle(.shortcut(TranscriberShortcut(key: .delete)), root: root)) == "delete")
        #expect(!state.isOpen)
        state.open()
        #expect(ran(state.handle(.shortcut(.returnKey), root: root)) == "one")
        state.open()
        _ = state.handle(.escape, root: root)
        #expect(!state.isOpen)
    }

    @Test("While a page menu owns the keys, no other monitor of its window takes one")
    @MainActor func pageMenuOwnsKeys() {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 100, height: 100), styleMask: [.borderless],
                              backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        let menu = TranscriberKeyMonitor.MonitorView()
        menu.configuration = (true, [], false, false, nil, { _, _ in true })
        window.contentView?.addSubview(menu)
        #expect(TranscriberKeyMonitor.MonitorView.owner(in: window) == nil)
        menu.ownsKeys = true
        #expect(TranscriberKeyMonitor.MonitorView.owner(in: window) === menu)
        menu.removeFromSuperview()
        #expect(TranscriberKeyMonitor.MonitorView.owner(in: window) == nil)
    }

    @Test("An overlay gives the keyboard back only when nothing else took it")
    @MainActor func focusGoesBack() {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 100, height: 100), styleMask: [.borderless],
                              backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        let text = NSTextView(frame: NSRect(x: 0, y: 0, width: 50, height: 50))
        #expect(TranscriberOverlayFocusKeeper.isFree(nil, in: window))
        #expect(TranscriberOverlayFocusKeeper.isFree(window, in: window))
        #expect(TranscriberOverlayFocusKeeper.isFree(text, in: window))
        window.contentView?.addSubview(text)
        #expect(!TranscriberOverlayFocusKeeper.isFree(text, in: window))
    }

    // Fails when empty room between the name and what trails it costs a row its key cap again.
    @Test("A row asks for its parts and their gaps, so its key cap stays while the name has room")
    @MainActor
    func rowAsksOnlyForItsParts() {
        let m = TranscriberTheme.metrics
        let shortcut = TranscriberShortcut("m", [.command, .shift])
        let action = TranscriberAction(id: "move", title: "Move to folder", symbol: "folder", shortcut: shortcut,
                                       children: [TranscriberActionSection(id: "folders", actions: [])])
        func idealWidth(_ view: some View) -> CGFloat {
            let host = NSHostingView(rootView: view.fixedSize())
            host.layoutSubtreeIfNeeded()
            return host.fittingSize.width
        }
        let font = TranscriberTheme.nativeFont(size: 13, weight: .medium)
        let title = ceil((action.title as NSString).size(withAttributes: [.font: font]).width)
        let trailing = idealWidth(TranscriberShortcutHint(shortcut: shortcut)) + m.spacing4 + m.glyphSmall
        // The row's two sides, the icon slot, one gap after the icon and one before what trails the name.
        let parts = 2 * m.spacing10 + m.rem(15) + title + trailing + 2 * m.spacing10
        let row = idealWidth(TranscriberActionRow(action: action, isSelected: false) {})
        #expect(row <= parts + m.spacing4, "\(row) against \(parts)")
    }

    // Fails when the step button sits on the title line again: its height then drops the
    // description and makes the row taller than a row of two lines.
    @Test("A step on a row of two lines stands beside both, so the row keeps its height")
    @MainActor
    func stepBesideTwoLines() {
        func described(step: Bool) -> TranscriberAction {
            var action = TranscriberAction(id: "whisper", title: "Whisper Small", symbol: "cpu",
                                           subtitle: "OpenAI · Not downloaded")
            if step {
                action.valueText = "Download"
                action.valueIsStep = true
            }
            return action
        }
        func height(_ action: TranscriberAction) -> CGFloat {
            let row = TranscriberActionRow(action: action, isSelected: false) {}
            let host = NSHostingView(rootView: row.frame(width: rem(360))
                .fixedSize(horizontal: false, vertical: true))
            host.layoutSubtreeIfNeeded()
            return host.fittingSize.height
        }
        #expect(TranscriberActionPanelLogic.stepStandsBesideText(described(step: true)))
        #expect(!TranscriberActionPanelLogic.stepStandsBesideText(described(step: false)))
        #expect(height(described(step: true)) == height(described(step: false)))
    }

    @Test("A menu row takes the font of its line and dims a disabled word once")
    func rowTypeAndInk() throws {
        let file = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("native/sources/native-app/design-system/organisms/action-panel.swift")
        let source = try String(contentsOf: file, encoding: .utf8)
        let start = try #require(source.range(of: "struct TranscriberActionRow: View {"))
        let end = try #require(source.range(of: "\n}\n", range: start.upperBound..<source.endIndex))
        let row = source[start.upperBound..<end.lowerBound]
        #expect(!row.contains("\\.font) private var"))
        #expect(!row.contains(".buttonStyle(.plain)"))
        #expect(row.contains(".transcriberTriggerPress()"))
    }
}
