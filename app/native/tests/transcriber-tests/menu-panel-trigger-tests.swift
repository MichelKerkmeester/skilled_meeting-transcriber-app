// ───────────────────────────────────────────────────────────────
// MODULE: Menu Panel Trigger Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberApp

@Suite("Menu panel triggers")
struct MenuPanelTriggerTests {
    private func choices() -> [TranscriberAction] {
        [
            TranscriberAction(id: "custom", title: "Custom value", symbol: "gearshape", isEnabled: false),
            TranscriberAction(id: "alpha", title: "Alpha", symbol: "a"),
            TranscriberAction(id: "beta", title: "Beta", symbol: "b"),
            TranscriberAction(id: "beta-two", title: "Beta", symbol: "b"),
        ]
    }

    @Test("A pop-up reports its selection by index, never by a duplicate title")
    func popUpSelectsByIndex() {
        var picked: [Int] = []
        let actions = TranscriberMenuTriggerLogic.popUpActions(choices: choices(), selectedIndex: 1) { picked.append($0) }
        #expect(actions[1].mark == .on)
        #expect(actions[2].mark == .off)
        #expect(!actions[0].isEnabled)
        actions[2].perform()
        actions[3].perform()
        #expect(picked == [2, 3])
        #expect(TranscriberMenuTriggerLogic.selectedID(choices: choices(), selectedIndex: 3) == "beta-two")
        #expect(TranscriberMenuTriggerLogic.selectedID(choices: choices(), selectedIndex: 9) == nil)
    }

    @Test("A pop-up fits its widest choice and honours a fixed width")
    func popUpWidth() {
        let rows = [TranscriberAction(id: "a", title: "Short", symbol: "a")]
        #expect(TranscriberMenuTriggerLayout.popUpWidth(choices: rows, width: nil) == 80)
        let long = [TranscriberAction(id: "a", title: String(repeating: "x", count: 30), symbol: "a")]
        #expect(TranscriberMenuTriggerLayout.popUpWidth(choices: long, width: nil) > 200)
        #expect(TranscriberMenuTriggerLayout.popUpWidth(choices: long, width: 140) == 140)
    }

    @Test("The pull-down variant picks the List variant without a field and the field variant when it has one")
    func variantResolution() {
        #expect(TranscriberMenuPanelVariant.resolved(placeholder: "Search actions…", footer: nil, notice: false) == .list)
        #expect(TranscriberMenuPanelVariant.resolved(placeholder: "Search models…", footer: nil, notice: false) == .listWithField)
        #expect(TranscriberMenuPanelVariant.resolved(placeholder: "Search actions…", footer: "Keys", notice: false) == .listWithField)
        #expect(TranscriberMenuPanelVariant.resolved(placeholder: "Search actions…", footer: nil, notice: true) == .listWithField)
    }

    @Test("A pop-up with a divider opens two radio sections and offsets rows below the separator")
    func popUpDivider() {
        var picked: [Int] = []
        let sections = TranscriberMenuTriggerLogic.popUpSections(id: "apps", choices: choices(), selectedIndex: 1,
                                                            dividerBeforeIndex: 1) { picked.append($0) }
        #expect(sections.count == 2)
        #expect(sections[0].actions.count == 1)
        #expect(sections[1].actions.count == 3)
        let ids = sections.flatMap(\.actions).map(\.id)
        #expect(ids == choices().map(\.id))
        #expect(TranscriberMenuTriggerLogic.separatorHeight(forRowIndex: 0, dividerBeforeIndex: 1) == 0)
        #expect(TranscriberMenuTriggerLogic.separatorHeight(forRowIndex: 1, dividerBeforeIndex: 1) > 0)
        let noDivider = TranscriberMenuTriggerLogic.popUpSections(id: "apps", choices: choices(), selectedIndex: 1,
                                                             dividerBeforeIndex: nil) { picked.append($0) }
        #expect(noDivider.count == 1)
        var described = choices()
        described[0].subtitle = "One line about the row"
        #expect(TranscriberMenuTriggerLogic.describedRowsHeight(choices: described, upTo: 0) == 0)
        #expect(TranscriberMenuTriggerLogic.describedRowsHeight(choices: described, upTo: 1)
            == TranscriberListMetrics.actionPanelTwoLineRowHeight - TranscriberListMetrics.actionPanelRowHeight)
    }

    @Test("A pop-up anchor puts the chosen row over the trigger even with a mark column")
    func popUpAnchor() {
        let trigger = CGRect(x: 100, y: 400, width: 180, height: 28)
        let rows = TranscriberMenuTriggerLogic.popUpActions(choices: choices(), selectedIndex: 2) { _ in }
        let sections = [TranscriberActionSection(id: "choices", actions: rows, kind: .radio)]
        let anchor = TranscriberMenuTriggerLayout.popUpAnchor(trigger: trigger, chosenRowIndex: 2, sections: sections)
        guard case .popUp(let anchorRect, let offset, let titleInset) = anchor else {
            Issue.record("pop-up anchor expected")
            return
        }
        #expect(anchorRect == trigger)
        #expect(titleInset == TranscriberMenuPanelLayout.popUpTitleOffset(showsMarkColumn: true))
        let placed = TranscriberMenuPanelLayout.place(anchor: anchor, panelSize: CGSize(width: 220, height: 200),
                                                  visibleFrame: CGRect(x: 0, y: 0, width: 1440, height: 900))
        let rowCenter = placed.origin.y + 200 - offset
        #expect(abs(rowCenter - trigger.midY) < 0.01)
    }

    @Test("The trigger registry opens the matching trigger in its own window")
    @MainActor
    func triggerRegistryOpensMatchingTrigger() {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 300, height: 200),
                              styleMask: [.titled], backing: .buffered, defer: false)
        let other = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 300, height: 200),
                             styleMask: [.titled], backing: .buffered, defer: false)
        let id = UUID()
        var opened = 0
        TranscriberMenuTriggerRegistry.shared.register(id: id, itemID: "chat.skills.window", window: window) {
            opened += 1
        }
        defer { TranscriberMenuTriggerRegistry.shared.unregister(id: id) }
        #expect(TranscriberMenuTriggerRegistry.shared.open(matching: { $0.hasPrefix("chat.skills.") }, in: window))
        #expect(opened == 1)
        #expect(!TranscriberMenuTriggerRegistry.shared.open(matching: { $0.hasPrefix("chat.skills.") }, in: other))
        #expect(!TranscriberMenuTriggerRegistry.shared.open(matching: { $0 == "folder-sort-chip" }, in: window))
        #expect(opened == 1)
    }

    @Test("A list is measured against the trigger as drawn, in unzoomed points")
    func unzoomedTriggerWidth() {
        #expect(TranscriberMenuTriggerLayout.unzoomedWidth(of: CGRect(x: 40, y: 0, width: 300, height: 28), zoom: 1.25) == 240)
        #expect(TranscriberMenuTriggerLayout.unzoomedWidth(of: .zero, zoom: 1) == 0)
        let rows = [TranscriberActionSection(id: "s", actions: [TranscriberAction(id: "a", title: "Lite", symbol: "circle")], kind: .radio)]
        #expect(TranscriberMenuPanelLayout.listWidth(sections: rows, width: nil, triggerWidth: 300) == 300)
        // The pop-up list grows by the shift that lines its title up, so it ends at the trigger's
        // right edge.
        let inset = TranscriberMenuPanelLayout.popUpTitleOffset(showsMarkColumn: true, showsIcons: false)
        let floor = TranscriberMenuTriggerLayout.popUpListFloor(triggerWidth: 274, titleInset: inset)
        #expect(floor - (inset - TranscriberMenuPanelLayout.popUpTriggerTitleInset) == 274)
        #expect(TranscriberMenuTriggerLayout.popUpListFloor(triggerWidth: 274, titleInset: 4) == 274)
    }

    private func callName(enclosing match: Range<String.Index>, in text: String) -> String? {
        var index = match.lowerBound
        var depth = 0
        while index > text.startIndex {
            index = text.index(before: index)
            switch text[index] {
            case ")":
                depth += 1
            case "(":
                if depth == 0 {
                    var start = index
                    while start > text.startIndex {
                        let previous = text.index(before: start)
                        let character = text[previous]
                        guard character.isLetter || character.isNumber || character == "_" || character == "."
                        else { break }
                        start = previous
                    }
                    return String(text[start..<index])
                }
                depth -= 1
            default:
                break
            }
        }
        return nil
    }

    @Test("No menu row swaps its icon for a checkmark: the mark column carries the choice")
    func chosenRowsKeepTheirIcon() throws {
        let pattern = try NSRegularExpression(pattern: #"symbol:[^\n]*\?\s*"checkmark"\s*:"#)
        var offenders: [String] = []
        for (file, text) in try NativeDropdownGuardTests.sources() {
            let matches = pattern.matches(in: text, range: NSRange(text.startIndex..., in: text))
            let swapsInMenuRow = matches.contains { match in
                guard let range = Range(match.range, in: text) else { return false }
                return callName(enclosing: range, in: text) == "TranscriberAction"
            }
            if swapsInMenuRow { offenders.append(file) }
        }
        #expect(offenders.sorted() == [])
    }

    @Test("A pop-up whose choices share one symbol drops the icon slot and lines its title up without it")
    func sharedSymbolDropsIconSlot() throws {
        let plain = ["Automatic", "Built-in microphone", "AirPods"].map { TranscriberAction(id: $0, title: $0, symbol: "circle") }
        let rows = TranscriberMenuTriggerLogic.popUpActions(choices: plain, selectedIndex: 0) { _ in }
        #expect(rows.allSatisfy { $0.symbol.isEmpty })
        let sections = [TranscriberActionSection(id: "choices", actions: rows, kind: .radio)]
        #expect(!TranscriberMenuPanelLayout.showsIcons(sections))
        let anchor = TranscriberMenuTriggerLayout.popUpAnchor(trigger: CGRect(x: 0, y: 0, width: 200, height: 28),
                                                         chosenRowIndex: 0, sections: sections)
        guard case .popUp(_, _, let titleInset) = anchor else {
            Issue.record("pop-up anchor expected")
            return
        }
        #expect(titleInset == TranscriberMenuPanelLayout.popUpTitleOffset(showsMarkColumn: true, showsIcons: false))
        #expect(titleInset < TranscriberMenuPanelLayout.popUpTitleOffset(showsMarkColumn: true))
        // Distinct symbols mean something about each choice, so they stay.
        let kept = TranscriberMenuTriggerLogic.popUpActions(choices: choices(), selectedIndex: 1) { _ in }
        #expect(kept.map(\.symbol) == choices().map(\.symbol))
    }

    @Test("A trigger's anchor reports the trigger's whole frame, not a point at its centre")
    @MainActor
    func anchorReportsWholeTriggerFrame() throws {
        let model = TranscriberMenuAnchorModel()
        let host = NSHostingView(rootView: Color.clear.frame(width: 200, height: 28).transcriberMenuAnchor(model)
            .frame(width: 300, height: 100, alignment: .topLeading))
        let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 300, height: 100),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        host.subviews.forEach { $0.layoutSubtreeIfNeeded() }
        let frame = model.screenFrame
        #expect(frame.width == 200)
        #expect(frame.height == 28)
        #expect(frame.minX == window.frame.minX)
    }
}

@Suite("Menu panel lists at rest")
struct MenuPanelListRestTests {
    private typealias Logic = TranscriberActionPanelLogic

    private func rows(_ count: Int) -> [TranscriberActionSection] {
        [TranscriberActionSection(id: "rows", actions: (0..<count).map {
            TranscriberAction(id: "r\($0)", title: "Row \($0)", symbol: "")
        }, kind: .radio)]
    }

    @Test("A list that opens near its end starts on a whole row and ends on its last")
    func openingNearTheEnd() throws {
        let sections = rows(26)
        let cap = TranscriberListMetrics.actionPanelScrollCap
        let fit = Logic.listFit(edges: Logic.rowEdges(of: sections), cap: cap)
        let spans = Logic.rowSpans(of: sections)
        let first = try #require(Logic.openingRowID("r23", in: sections, spans: spans, rowsHeight: fit.rowsHeight))
        let top = try #require(Logic.endViewTop(spans: spans, rowsHeight: fit.rowsHeight))
        let index = try #require(spans.firstIndex { $0.top == top })
        #expect(first == "r\(index)")
        #expect(index <= 23)
        let height = Logic.viewportHeight(fit, showsListEnd: true, spans: spans)
        let end = try #require(spans.last).bottom + TranscriberListMetrics.actionPanelPadding
        #expect(height == end - top)
        #expect(height <= fit.rowsHeight + TranscriberListMetrics.actionPanelMoreHeight)
        #expect(Logic.showsListEnd(end: end - top, fit: fit))
    }

    @Test("A list that opens mid-list starts on a row and keeps the ticked one in view")
    func openingMidList() throws {
        let sections = rows(26)
        let fit = Logic.listFit(edges: Logic.rowEdges(of: sections), cap: TranscriberListMetrics.actionPanelScrollCap)
        let spans = Logic.rowSpans(of: sections)
        let first = try #require(Logic.openingRowID("r12", in: sections, spans: spans, rowsHeight: fit.rowsHeight))
        let index = try #require(Int(first.dropFirst()))
        #expect(index > 0 && index < 12)
        #expect(spans[12].bottom - spans[index].top <= fit.rowsHeight)
        // Its end is out of view, so the More below line stays.
        let end = try #require(spans.last).bottom + TranscriberListMetrics.actionPanelPadding
        #expect(!Logic.showsListEnd(end: end - spans[index].top, fit: fit))
        #expect(Logic.openingRowID("r2", in: sections, spans: spans, rowsHeight: fit.rowsHeight) == nil)
    }

    @Test("The two columns of the Templates insert menu never rest on half a row")
    @MainActor
    func templateColumnsRestOnWholeRows() throws {
        let columns = TemplateLayoutText.slashColumns(query: "")
        let spans = Logic.columnSpans(of: columns)
        let end = try #require(spans.map(\.bottom).max()) + TranscriberListMetrics.actionPanelPadding
        // 298 is what the list gets in a window of 1410 by 690 at 150 percent.
        for cap in [CGFloat(298)] + Array(stride(from: CGFloat(180), through: 360, by: 4)) {
            let fit = Logic.columnFit(spans: spans, cap: cap)
            #expect(fit.continues, "\(cap)")
            #expect(fit.rowsHeight <= cap - TranscriberListMetrics.actionPanelMoreHeight, "\(cap)")
            #expect(Logic.cutsNoRow(at: fit.rowsHeight, spans: spans), "\(cap)")
            let top = try #require(Logic.endViewTop(spans: spans, rowsHeight: fit.rowsHeight))
            #expect(Logic.cutsNoRow(at: top, spans: spans), "\(cap)")
            #expect(Logic.viewportHeight(fit, showsListEnd: true, spans: spans) == end - top, "\(cap)")
        }
        #expect(!Logic.columnFit(spans: spans, cap: end).continues)
    }

    @Test("The mark column follows the listed rows, not the rows only a search finds")
    func markColumnFollowsListedRows() {
        var hidden = TranscriberAction(id: "hidden", title: "Hidden", symbol: "", mark: .on)
        hidden.isSearchOnly = true
        let sections = [TranscriberActionSection(id: "a", actions: [
            TranscriberAction(id: "plain", title: "Plain", symbol: ""), hidden,
        ])]
        #expect(!Logic.showsMarkColumn(Logic.filtered(sections, query: "")))
    }
}
