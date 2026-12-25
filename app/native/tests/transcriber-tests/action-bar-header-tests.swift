// ───────────────────────────────────────────────────────────────
// MODULE: Action Bar Header Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The shared action bar is the first row of every list page, joined to the page header under it,
// while floating panels and document pages keep it as their foot. Its label uses the secondary
// heading role, so it never scales twice with the window zoom.
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberApp

// MARK: - 1. SOURCES
private enum ActionBarHeaderSources {
    static func source(_ name: String) throws -> String {
        let folder = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("sources/native-app")
        return try String(contentsOf: folder.appendingPathComponent(name), encoding: .utf8)
    }
}

// MARK: - 2. PLACEMENT
@Suite("Action bar as a page header")
struct ActionBarHeaderTests {
    @Test("A header joins the page header with no rule, a lone header closes itself, a footer keeps its top rule")
    func placementRules() {
        #expect(TranscriberActionBar(title: "People").placement == .header)
        #expect(TranscriberActionBarPlacement.header.ruleEdge == nil)
        #expect(TranscriberActionBarPlacement.headerWithRule.ruleEdge == .bottom)
        #expect(TranscriberActionBarPlacement.footer.ruleEdge == .top)
        #expect(TranscriberActionBarPlacement.header.isHeader && TranscriberActionBarPlacement.headerWithRule.isHeader)
        #expect(!TranscriberActionBarPlacement.footer.isHeader)
    }

    @Test("The Actions panel drops from the header bar and rises from a footer bar")
    func panelFollowsTheBar() {
        #expect(TranscriberActionBarPlacement.header.panelAlignment == .topTrailing)
        #expect(TranscriberActionBarPlacement.headerWithRule.panelAlignment == .topTrailing)
        #expect(TranscriberActionBarPlacement.footer.panelAlignment == .bottomTrailing)
    }

    @Test("The bar label uses the secondary heading role instead of a pre-zoomed size")
    func labelUsesTheSecondaryHeading() throws {
        let bar = try ActionBarHeaderSources.source("design-system/organisms/action-bar.swift")
        #expect(bar.contains(".font(TranscriberTheme.calloutSemibold())"))
        // A size already multiplied by the zoom, passed to a font that multiplies again, drew the
        // label at the square of the zoom factor.
        #expect(!bar.contains("TranscriberActionBarMetrics"))
    }

    @Test("The dashboard draws the list screens' bar along the top and keeps only the composer at the foot")
    func hostDrawsTheBarOnTop() throws {
        let host = try ActionBarHeaderSources.source("dashboard-root-view.swift")
        #expect(host.contains(".safeAreaInset(edge: .top, spacing: 0) {\n                        DashboardHeaderView("))
        #expect(host.contains("var body: some View {\n        VStack(spacing: 0) {\n            headerBar"))
        let bottomStart = try #require(host.range(of: "private func bottomEdge(windowWidth: CGFloat) -> some View {"))
        let headerStart = try #require(host.range(of: "private var headerBar: some View {"))
        let bottomBody = host[bottomStart.upperBound..<headerStart.lowerBound]
        #expect(!bottomBody.contains("TranscriberActionBar("))
    }

    @Test("Pages that draw their own bar put it first, and panels and documents keep a footer")
    func pagesPlaceTheirBar() throws {
        for (file, first) in [("dictionary-view.swift", "if !state.marked.isEmpty {"),
                              ("insights-view.swift", "actionBar\n                ScrollViewReader")] {
            let text = try ActionBarHeaderSources.source(file)
            #expect(text.contains(first), "\(file) does not lead with its action bar")
        }
        let templates = try ActionBarHeaderSources.source("meeting-templates-view.swift")
        #expect(templates.contains("placement: .headerWithRule"))
        let insights = try ActionBarHeaderSources.source("insights-view.swift")
        #expect(insights.contains("placement: .headerWithRule"), "Insights has no header row to carry the rule")
        for file in ["global-search-panel.swift", "chat-popover-chrome.swift"] {
            let text = try ActionBarHeaderSources.source(file)
            #expect(text.contains("placement: .footer"), "\(file) should keep its bar at the foot")
        }
        // The meeting page leads with the same bar and puts the path row under it, so Ask and Back
        // keep their place when a meeting opens.
        let meeting = try ActionBarHeaderSources.source("meeting-detail-view.swift")
        #expect(meeting.contains("pageActionBar(meeting)\n                .transcriberWindowDragArea()\n                .dashboardReachesTopEdge()\n            MeetingScrollFrame(content: pageScrollContent(meeting),\n"))
        let page = try #require(meeting.range(of: "func pageScrollContent(_ meeting: MeetingRecord)"))
        let lead = try #require(meeting.range(of: "VStack(alignment: .leading, spacing: 0) {\n",
                                              range: page.upperBound..<meeting.endIndex))
        #expect(meeting[lead.upperBound...].hasPrefix("            pagePathBar(meeting)\n"))
        // The header leads the block under the path row.
        let path = try #require(meeting.range(of: "            pagePathBar(meeting)\n",
                                              range: page.upperBound..<meeting.endIndex))
        let block = try #require(meeting.range(of: "VStack(alignment: .leading, spacing: 0) {\n",
                                               range: path.upperBound..<meeting.endIndex))
        #expect(meeting[path.upperBound..<block.lowerBound].split(separator: "\n").allSatisfy {
            let line = $0.drop { $0 == " " }
            return line.isEmpty || line.hasPrefix("//")
        })
        #expect(meeting[block.upperBound...].hasPrefix("                pageHeader(meeting, "))
        #expect(!meeting.contains("placement: .footer"))
        // Its panel hangs under that bar over the path row, never over the opposite corner.
        #expect(meeting.contains(".overlay(alignment: TranscriberActionBarPlacement.header.panelAlignment) {\n                if panel.isOpen"))
        #expect(!meeting.contains(".bottomTrailing"))
    }

    @Test("An open draft reads Editing until it differs, then Unsaved, and Save waits for a clean, changed draft")
    func editSessionStates() {
        let clean = TranscriberEditSession.draft(context: "Otis Reed · Email", isDirty: false)
        #expect(clean.statusLabel == "Editing")
        #expect(!clean.canSave)
        #expect(clean.canCancel)
        let pageDraft = TranscriberEditSession.draft(isDirty: false)
        #expect(pageDraft.statusLabel == nil)
        let dirty = TranscriberEditSession.draft(isDirty: true)
        #expect(dirty.statusLabel == "Unsaved")
        #expect(dirty.canSave)
        let broken = TranscriberEditSession.draft(isDirty: true, errorCount: 2)
        #expect(broken.errorLabel == "2 errors")
        #expect(!broken.canSave)
        #expect(TranscriberEditSession.draft(isDirty: true, errorCount: 1).errorLabel == "1 error")
        #expect(!TranscriberEditSession.draft(isDirty: true, isValid: false).canSave)
        let saving = TranscriberEditSession.draft(isDirty: true, isSaving: true)
        #expect(saving.statusLabel == "Saving…")
        #expect(!saving.canSave && !saving.canCancel)
        #expect(TranscriberEditSession.saveShortcut == TranscriberShortcut("s", .command))
    }

    @Test("A secondary action with no key still draws its button and runs")
    @MainActor
    func secondaryNeedsNoShortcut() async throws {
        var runs = 0
        let probe = RenderedViewProbe(
            TranscriberActionBar(title: "People", secondaryLabel: "Edit email", onSecondary: { runs += 1 },
                                 primaryLabel: "Rename"),
            width: 700, height: 60
        )
        await probe.settle()
        defer { probe.close() }
        let button = try #require(probe.node(label: "Edit email"))
        #expect(button.press())
        #expect(runs == 1)
    }

    @Test("A shimmering name starts where the resting count starts, and is spoken as it reads")
    @MainActor
    func shimmeringNameKeepsItsPlace() async throws {
        func left(_ bar: TranscriberActionBar, label: String) async throws -> CGFloat {
            let probe = RenderedViewProbe(bar, width: 600, height: 60)
            await probe.settle()
            defer { probe.close() }
            return try #require(probe.node(label: label)).frame.minX
        }
        #expect(!TranscriberActionBar(title: "Search").shimmersTitle)
        let resting = try await left(TranscriberActionBar(title: "Search", detail: "6 results", titleSymbol: .magnifyingGlass,
                                                          placement: .footer),
                                     label: "Search, 6 results")
        let working = try await left(TranscriberActionBar(title: "Searching…", titleSymbol: .magnifyingGlass,
                                                          shimmersTitle: true, placement: .footer),
                                     label: "Searching…")
        #expect(abs(resting - working) < 0.5, "\(resting) against \(working)")
    }

    /// The labels a People bar draws at a width, without their key names.
    @MainActor
    private func peopleBarLabels(width: CGFloat, placement: TranscriberActionBarPlacement) async -> [String] {
        let probe = RenderedViewProbe(
            TranscriberActionBar(title: "People", context: "2 people · 1 unnamed", secondaryLabel: "Edit email",
                                 primaryLabel: "Rename", onAsk: {}, placement: placement),
            width: width, height: 60
        )
        await probe.settle()
        defer { probe.close() }
        return ["Edit email", "Rename", "Ask", "Actions"].filter { name in
            probe.nodes.contains { $0.label?.hasPrefix(name) == true }
        }
    }

    @Test("A header keeps the name, the primary action, Ask and Actions however narrow it gets")
    @MainActor
    func headerKeepsTheMainActions() async {
        #expect(await peopleBarLabels(width: 700, placement: .header) == ["Edit email", "Rename", "Ask", "Actions"])
        for width in [CGFloat(520), 451] {
            // 451 is the detail column of the smallest window beside the compact rail.
            let labels = await peopleBarLabels(width: width, placement: .headerWithRule)
            #expect(["Rename", "Ask", "Actions"].allSatisfy(labels.contains), "\(width): \(labels)")
        }
        // A footer in a small window takes the same shorter forms.
        let footer = await peopleBarLabels(width: 451, placement: .footer)
        #expect(["Rename", "Ask", "Actions"].allSatisfy(footer.contains), "\(footer)")
    }

    @Test("A bar on one line that gets narrower gives things up in one order, and nothing comes back")
    @MainActor
    func partsLeaveInOrder() async {
        var previous = ["Edit email", "Rename", "Ask", "Actions"]
        for width in stride(from: CGFloat(800), through: 300, by: -50) {
            let labels = await peopleBarLabels(width: width, placement: .headerWithRule)
            #expect(labels.contains("Rename") && labels.contains("Actions"), "\(width): \(labels)")
            #expect(labels.allSatisfy(previous.contains), "\(width): \(labels) after \(previous)")
            #expect(labels.contains("Ask") || !labels.contains("Edit email"), "Ask left before the second action at \(width)")
            previous = labels
        }
    }

    @Test("A long page name keeps Ask on a second line and gives it up only where that line cannot hold it")
    @MainActor
    func askLeavesOnlyInATightBar() async {
        let bar = TranscriberActionBar(title: "Client workshops and planning", primaryLabel: "Open meeting",
                                       onAsk: {}, placement: .headerWithRule)
        for (width, keepsAsk) in [(CGFloat(620), true), (451, true), (350, true), (180, false)] {
            let probe = RenderedViewProbe(bar, width: width, height: 120)
            await probe.settle()
            defer { probe.close() }
            func shows(_ name: String) -> Bool { probe.nodes.contains { $0.label?.hasPrefix(name) == true } }
            #expect(shows("Open meeting") && shows("Actions"), "\(width)")
            #expect(shows("Ask") == keepsAsk, "\(width)")
        }
    }

    @Test("A bar on two lines keeps the second action on its action line")
    @MainActor
    func twoLineBarKeepsTheSecondAction() async {
        let bar = TranscriberActionBar(title: "Client workshops and planning", secondaryLabel: "Move",
                                       secondaryShortcut: MeetingsBottomEdge.moveShortcut,
                                       primaryLabel: "Open meeting", onAsk: {}, placement: .headerWithRule)
        // Too narrow for the name beside the actions, wide enough for the actions alone.
        for width in [CGFloat(350), 320] {
            let probe = RenderedViewProbe(bar, width: width, height: 120)
            await probe.settle()
            defer { probe.close() }
            for name in ["Open meeting", "Move", "Ask", "Actions"] {
                #expect(probe.nodes.contains { $0.label?.hasPrefix(name) == true }, "\(name) at \(width)")
            }
        }
    }

    @Test("A history footer keeps its key cap down to a 16 point gap before Actions")
    @MainActor
    func footerKeepsItsKeyCapInANarrowColumn() async throws {
        let bar = TranscriberActionBar(title: "Chat", detail: "0 chats", titleSymbol: DashboardTab.meetingChat.barSymbol,
                                       onActions: {}, placement: .footer,
                                       barHeight: TranscriberChatLayout.historyFooterHeight)
        func frames(_ width: CGFloat) async throws -> (name: CGRect, actions: CGRect) {
            let probe = RenderedViewProbe(bar, width: width, height: 60)
            await probe.settle()
            defer { probe.close() }
            let name = try #require(probe.node(label: "Chat, 0 chats")).frame
            let actions = try #require(probe.nodes.first { $0.label?.hasPrefix("Actions") == true }).frame
            return (name, actions)
        }
        let wide = try await frames(400)
        // Give up all the free room but a few points, which is less than a 24 point gap would ask.
        let free = wide.actions.minX - wide.name.maxX - 2 * TranscriberTheme.spacing8
        let narrow = try await frames(400 - free + 5)
        #expect(abs(narrow.actions.width - wide.actions.width) < 0.5, "\(narrow.actions) against \(wide.actions)")
    }

    @Test("A count badge with more digits grows away from its tab's glyph")
    @MainActor
    func countBadgeGrowsAwayFromTheGlyph() throws {
        func picture(_ hits: Int) throws -> NSBitmapImageRep {
            let tab = TranscriberToolbarTab(id: 0, title: "A", symbol: "gearshape", badge: .count(hits))
            let button = TranscriberToolbarTabButton(tab: tab, isSelected: false, showsFocus: false,
                                                     position: "Tab 1 of 1", action: {})
            return NSBitmapImageRep(cgImage: try #require(ImageRenderer(content: button).cgImage))
        }
        let one = try picture(1)
        let two = try picture(24)
        try #require(one.pixelsWide == two.pixelsWide && one.pixelsHigh == two.pixelsHigh)
        // The tab is at its least width with the glyph in the middle. Up to just past that middle
        // the glyph stands alone, whatever the count.
        let glyphSide = Int(rem(TranscriberToolbarTabsMetrics.tabMinWidth / 2 + 4))
        let changed = (0..<one.pixelsWide).filter { x in
            (0..<one.pixelsHigh).contains { y in one.colorAt(x: x, y: y) != two.colorAt(x: x, y: y) }
        }
        let firstChanged = try #require(changed.first, "the two counts drew alike")
        #expect(firstChanged >= glyphSide, "columns \(changed) of \(one.pixelsWide) changed")
    }

    @Test("The main action stands before the second action and the key hint")
    @MainActor
    func mainActionLeads() async throws {
        let probe = RenderedViewProbe(
            TranscriberActionBar(title: "Dictionary", hintLabel: "Find", hintShortcut: TranscriberShortcut("f", .command),
                                 secondaryLabel: "Edit word", primaryLabel: "Add word", onAsk: {}),
            width: 900, height: 60)
        await probe.settle()
        defer { probe.close() }
        func left(_ name: String) throws -> CGFloat {
            try #require(probe.nodes.first { $0.label?.hasPrefix(name) == true }, "\(name) is not drawn").frame.minX
        }
        #expect(try left("Add word") < left("Edit word"))
        #expect(try left("Edit word") < left("Find"))
    }

    @Test("A forced disabled state dims what reads the look, and a picture's slot takes its ring")
    func forcedStatesReachTheBar() throws {
        var values = EnvironmentValues()
        #expect(values.transcriberLooksEnabled)
        values.transcriberForcedInteractionState = .disabled
        #expect(!values.transcriberLooksEnabled)
        let bar = try ActionBarHeaderSources.source("design-system/organisms/action-bar.swift")
        #expect(bar.contains("if let pictureFocusedSlot { return pictureFocusedSlot }"))
        // A key cap that left one line does not come back on the second.
        #expect(!bar.contains("actionLine(.withoutHint"))
    }

    @Test("Tabs with actions take a second line only when one line cannot hold them")
    @MainActor
    func tabsWithActionsWrap() {
        func height(_ width: CGFloat) -> CGFloat {
            let block = TranscriberUnderlineTabsBlock(
                options: ["Notes", "Transcript"], selection: .constant("Notes"), accessibilityLabel: "Tabs",
                title: { $0 }
            ) { _ in
                Color.clear.frame(width: 260, height: 20)
            }
            return NSHostingView(rootView: block.frame(width: width)).fittingSize.height
        }
        #expect(height(700) == TranscriberUnderlineTabMetrics.height)
        #expect(height(300) == 2 * TranscriberUnderlineTabMetrics.height)
    }

    @Test("A row of tabs too wide for its place rests with whole tabs and the open one in view")
    func toolbarTabsRestWhole() {
        typealias Logic = TranscriberToolbarTabsLogic
        let natural: [CGFloat] = [68, 68, 70, 68, 77, 68, 68, 68]
        // The row fits, so its tabs share the place as before.
        #expect(Logic.wholeTabWidth(place: 620, natural: natural, spacing: 6) == nil)
        #expect(Logic.wholeTabWidth(place: 0, natural: natural, spacing: 6) == nil)
        // Three tabs of the widest name fit 300, and they fill it exactly.
        #expect(Logic.wholeTabWidth(place: 300, natural: natural, spacing: 6) == 96)
        #expect(Logic.wholeTabs(place: 300, widest: 96, spacing: 6) == 3)
        #expect(Logic.firstShown(selected: 0, shown: 3, count: 8) == 0)
        #expect(Logic.firstShown(selected: 4, shown: 3, count: 8) == 3)
        #expect(Logic.firstShown(selected: 7, shown: 3, count: 8) == 5)
    }

    @Test("The main action and Actions never leave the bar, and a forced focus rings one slot")
    @MainActor
    func mainActionAndActionsNeverLeave() async throws {
        for width in [CGFloat(520), 451, 320] {
            let narrow = TranscriberActionBar(title: "Meetings", detail: "8 meetings", primaryLabel: "Open meeting",
                                              onAsk: {}, onActions: {})
            let narrowProbe = RenderedViewProbe(narrow, width: width, height: 120)
            await narrowProbe.settle()
            defer { narrowProbe.close() }
            #expect(narrowProbe.nodes.contains { $0.label?.hasPrefix("Open meeting") == true }, "\(width)")
            #expect(narrowProbe.nodes.contains { $0.label?.hasPrefix("Actions") == true }, "\(width)")
        }
        let bar = try ActionBarHeaderSources.source("design-system/organisms/action-bar.swift")
        #expect(bar.contains("enum TranscriberActionBarFocusedSlot"))
        #expect(bar.contains("guard forced == .focused else { return forced }"))
        #expect(bar.contains("return slot == active ? .focused : nil"))
    }

    @Test("A footer keeps its shared Actions and Close quiet under a forced focus")
    func footerKeepsSharedActionsQuietUnderForcedFocus() throws {
        let bar = try ActionBarHeaderSources.source("design-system/organisms/action-bar.swift")
        // The footer's chrome never takes the picture's forced ring. The ring belongs to the
        // control the surface itself focuses, and a header's actions still take it.
        #expect(bar.contains("ignoresForcedFocus: footerChrome"))
        #expect(bar.contains("let footerChrome = !placement.isHeader"))
        #expect(bar.contains("if ignoresForcedFocus { return nil }"))
    }

    @Test("A gallery pin rings every bar slot under a forced focus")
    func galleryPinRingsEveryBarSlot() throws {
        var values = EnvironmentValues()
        #expect(!values.meetingPageRenderRingsAllBarSlots)
        values.meetingPageRenderRingsAllBarSlots = true
        #expect(values.meetingPageRenderRingsAllBarSlots)
        let bar = try ActionBarHeaderSources.source("design-system/organisms/action-bar.swift")
        // The pin stands after the footer's chrome rule and before the one active slot, so the
        // chrome stays quiet and every other slot takes the ring.
        #expect(bar.contains("@Environment(\\.meetingPageRenderRingsAllBarSlots)"))
        #expect(bar.contains("if ringsAllBarSlots { return .focused }"))
    }

    @Test("An open draft drops the item name whole before its field is cut")
    @MainActor
    func draftDropsItemContextWhole() async {
        let bar = TranscriberActionBar(title: "People", onAsk: {}, onActions: {}, placement: .headerWithRule,
                                       editSession: .draft(context: "Jordan Vale · Name", isDirty: true))
        let probe = RenderedViewProbe(bar, width: 230, height: 120)
        await probe.settle()
        defer { probe.close() }
        #expect(probe.strings.contains("Name"))
        #expect(probe.strings.contains("Unsaved"))
        #expect(!probe.strings.contains(where: { $0.contains("Jordan") }))
        #expect(!probe.strings.contains(where: { $0.contains("…") }))
    }

    // Fails when a name line that does not fit takes Ask off the action line, which has room for it.
    @Test("A draft whose label line is too wide keeps Ask on the action line")
    @MainActor
    func draftLabelLineLeavesAskAlone() async {
        let bar = TranscriberActionBar(title: "Templates", titleSymbol: DashboardTab.templates.barSymbol,
                                       onAsk: {}, onActions: {}, placement: .headerWithRule,
                                       editSession: .draft(isDirty: true, errorCount: 1))
        // 279 is the pane of a 347 point window beside the rail. At 250 the label line alone is
        // too wide, while Cancel, Save, Ask and Actions still share theirs.
        for width in [CGFloat(279), 250] {
            let probe = RenderedViewProbe(bar, width: width, height: 120)
            await probe.settle()
            defer { probe.close() }
            for name in ["Cancel", "Save", "Ask", "Actions", "1 error"] {
                #expect(probe.nodes.contains { $0.label?.hasPrefix(name) == true }, "\(name) at \(width)")
            }
            #expect(probe.strings.contains("Unsaved"), "\(width)")
        }
    }

    @Test("The page bar never cuts a name in the middle and compacts the draft context first")
    func pageNameIsFixedAndContextCompacts() throws {
        let bar = try ActionBarHeaderSources.source("design-system/organisms/action-bar.swift")
        #expect(bar.contains(".font(TranscriberTheme.calloutSemibold())"))
        #expect(bar.contains(".fixedSize(horizontal: true, vertical: false)"))
        #expect(bar.contains("compactEditContext"))
        #expect(!bar.contains("truncationMode(.middle)"))
        #expect(!bar.contains("TranscriberShortcutHint(shortcut: .escape)"))
    }

    @Test("The actions on marked items take a second line and none of them leaves")
    @MainActor
    func markedItemsKeepTheirActions() async {
        let names = ["Clear", "Delete…", "Add tag", "Set match"]
        let bar = TranscriberActionBar(
            title: "Dictionary", context: "3 selected",
            itemActions: names.map { TranscriberActionBarItem(id: $0, label: $0, kind: $0 == "Delete…" ? .destructive : .leading) },
            onAsk: {}, placement: .headerWithRule)
        for width in [CGFloat(900), 620, 480] {
            let probe = RenderedViewProbe(bar, width: width, height: 120)
            await probe.settle()
            defer { probe.close() }
            for name in names + ["Ask", "Actions"] {
                #expect(probe.nodes.contains { $0.label?.hasPrefix(name) == true }, "\(name) at \(width)")
            }
        }
    }

    @Test("Undo and Redo stand in the bar, and one without a step rests")
    @MainActor
    func historyStandsInTheBar() async throws {
        var undone = 0
        var redone = 0
        let probe = RenderedViewProbe(
            TranscriberActionBar(title: "", savedStatus: "Saved on this Mac",
                                 history: TranscriberActionBarHistory(canUndo: true, canRedo: false,
                                                                      onUndo: { undone += 1 }, onRedo: { redone += 1 }),
                                 primaryLabel: "Copy", onAsk: {}),
            width: 620, height: 60)
        await probe.settle()
        defer { probe.close() }
        #expect(try #require(probe.nodes.first { $0.label?.hasPrefix("Undo") == true }).press())
        _ = try #require(probe.nodes.first { $0.label?.hasPrefix("Redo") == true }).press()
        #expect(undone == 1 && redone == 0)
    }

    @Test("Every page has a glyph for its bar")
    @MainActor
    func everyPageHasAGlyph() {
        for tab in DashboardTab.allCases { #expect(tab.barSymbol != nil, "\(tab)") }
    }

    @Test("A click between two buttons of the dashboard's bar never reaches the list under it")
    func barKeepsItsClicks() throws {
        let host = try ActionBarHeaderSources.source("dashboard-root-view.swift")
        let start = try #require(host.range(of: "private var headerBar: some View {"))
        let end = try #require(host.range(of: "private var barNotice: ActivityNotice? {"))
        #expect(host[start.upperBound..<end.lowerBound].contains(".transcriberWindowDragArea()"))
    }

    @Test("A page keeps its column while an always visible scroll bar comes and goes")
    @MainActor
    func scrollBarRoom() {
        #expect(TranscriberScrollBarRoom.leastHeight(viewport: 600, room: 0) == 600)
        #expect(TranscriberScrollBarRoom.leastHeight(viewport: 600, room: 15) == 601)
    }

    @Test("Tabs share a wide row and scroll in one that cannot hold their names")
    @MainActor
    func tabRowWidth() {
        typealias Scroller = TranscriberTabScroller<Int, EmptyView>
        let least = TranscriberToolbarTabs<Int>.leastWidth(tabs: 8)
        #expect(least == 8 * TranscriberToolbarTabsMetrics.tabMinWidth + 7 * TranscriberToolbarTabsMetrics.tabSpacing)
        // The Settings row in the operator's window has 620 less its two margins.
        #expect(Scroller.rowWidth(place: 596, minimum: least) == 596)
        #expect(Scroller.rowWidth(place: 427, minimum: least) == least)
    }

    @Test("Toolbar tab names keep six points apart, the eight fit the operator's row and the strip fades its cut edge")
    func toolbarTabSpacing() throws {
        let gap = 2 * TranscriberToolbarTabsMetrics.distributedLabelPadding
            + TranscriberToolbarTabsMetrics.tabSpacing
        #expect(gap >= 6)
        #expect(TranscriberToolbarTabs<Int>.leastWidth(tabs: 8) <= 620)
        #expect(TranscriberTabStripLogic.fadeLength == 24)
        #expect(TranscriberTabStripLogic.showsLeading(contentMinX: -1))
        #expect(!TranscriberTabStripLogic.showsLeading(contentMinX: 0))
        #expect(TranscriberTabStripLogic.showsTrailing(contentMaxX: 590, viewportWidth: 560))
        #expect(!TranscriberTabStripLogic.showsTrailing(contentMaxX: 560, viewportWidth: 560))
        // A row that fits draws no caret, also while the viewport still reads an inset width.
        #expect(!TranscriberTabStripLogic.rowScrolls(rowWidth: 560, viewportWidth: 560, place: 560))
        #expect(!TranscriberTabStripLogic.rowScrolls(rowWidth: 540, viewportWidth: 520, place: 560))
        #expect(!TranscriberTabStripLogic.rowScrolls(rowWidth: 600, viewportWidth: 0, place: 560))
        #expect(TranscriberTabStripLogic.rowScrolls(rowWidth: 600, viewportWidth: 520, place: 560))
        // Tabs of their own widths never sum to more than the place, so such a row never scrolls.
        let labels: [CGFloat] = [72.5, 84.25, 90.75, 107.5, 115.25, 70.5, 96.75, 61.5]
        let own = try #require(TranscriberToolbarTabsLogic.ownWidths(place: 882, labels: labels, spacing: 9))
        #expect(own.reduce(0, +) + 9 * CGFloat(labels.count - 1) <= 882)
        let tabs = try ActionBarHeaderSources.source("design-system/molecules/underline-tabs.swift")
        #expect(tabs.contains(".scrollTargetLayout()"))
        #expect(tabs.contains(".scrollTargetBehavior(.viewAligned)"))
        #expect(tabs.contains(".clipped()"))
        #expect(tabs.contains("TranscriberTabStripFade(isLeading: true)"))
        #expect(tabs.contains("TranscriberTabStripFade(isLeading: false)"))
    }

    @Test("The words of page actions can end on the edge of the column under them")
    @MainActor
    func pageActionsOnTheColumnEdge() {
        #expect(TranscriberPageActions.plateInset(wordInset: nil) == NotesEditorMetrics.pageActionsPaddingX)
        #expect(TranscriberPageActions.plateInset(wordInset: 0) == -NotesEditorMetrics.pageActionPaddingX)
        #expect(TranscriberPageActions.plateInset(wordInset: TranscriberPageGrid.listTextInset)
                == TranscriberPageGrid.listTextInset - NotesEditorMetrics.pageActionPaddingX)
    }

    @Test("A detail that does not fit gives way to the plain title, which keeps the full name for VoiceOver")
    @MainActor
    func detailGivesWayToTheTitle() async {
        let bar = TranscriberActionBar(title: "Roadmap", detail: String(repeating: "Meetings / ", count: 12) + "Roadmap",
                                       onAsk: {}, placement: .headerWithRule)
        let probe = RenderedViewProbe(bar, width: 451, height: 60)
        await probe.settle()
        defer { probe.close() }
        #expect(probe.nodes.contains { $0.label?.hasPrefix("Roadmap, Meetings /") == true })
        #expect(probe.nodes.contains { $0.label?.hasPrefix("Ask") == true })
    }

    @Test("A resting Ask keeps its place and takes no press, and a hint without a key keeps its word")
    @MainActor
    func askRestsInPlace() async throws {
        var asked = 0
        let bar = TranscriberActionBar(title: "Settings", hintLabel: "Find", primaryLabel: "Add",
                                       onAsk: { asked += 1 }, askEnabled: false, placement: .headerWithRule)
        let probe = RenderedViewProbe(bar, width: 900, height: 60)
        await probe.settle()
        defer { probe.close() }
        let ask = try #require(probe.nodes.first { $0.label?.hasPrefix("Ask") == true })
        _ = ask.press()
        await probe.settle()
        #expect(asked == 0)
        // The word alone, with no key named after it.
        #expect(probe.nodes.contains { $0.label == "Find" })
    }

    @Test("Unsaved reads the same with and without a context, and Saving carries no dot")
    func unsavedLooksTheSameEverywhere() {
        let row = TranscriberEditSession.draft(context: "Otis Reed · Email", isDirty: true)
        let page = TranscriberEditSession.draft(isDirty: true)
        for session in [row, page] {
            #expect(session.showsStatusDot)
            #expect(session.statusInk == TranscriberTheme.warningText)
            #expect(session.statusLabel == "Unsaved")
        }
        let saving = TranscriberEditSession.draft(isDirty: true, isSaving: true)
        #expect(!saving.showsStatusDot)
        #expect(saving.statusInk == TranscriberTheme.textTertiary)
    }

    @Test("A resting bar button draws no plate and mutes its word and key cap")
    func restingButtonDims() throws {
        let bar = try ActionBarHeaderSources.source("design-system/organisms/action-bar.swift")
        // A disabled quiet button drew a plate around a bright key cap, so it stood out more.
        #expect(bar.contains(".buttonStyle(.transcriber(.quiet, disabledPlate: false))"))
        #expect(bar.contains("isEnabled ? ink : TranscriberTheme.textTertiary"))
        #expect(bar.contains(".opacity(isEnabled ? 1 : TranscriberTheme.disabledGraphic)"))
    }

    @Test("Cancel rests only where the page says there is nothing to cancel")
    func cancelCanRest() {
        #expect(TranscriberEditSession.draft(isDirty: false).canCancel)
        #expect(TranscriberEditSession.draft(isDirty: true).canCancel)
        #expect(!TranscriberEditSession.draft(isDirty: true, isSaving: true).canCancel)
        #expect(!TranscriberEditSession.draft(isDirty: false, hasSomethingToCancel: false).canCancel)
    }

    /// The buttons an open draft's header draws at a width, and the height it takes.
    @MainActor
    private func editHeader(_ title: String, _ session: TranscriberEditSession,
                            width: CGFloat) async -> (buttons: [String], height: CGFloat) {
        let bar = TranscriberActionBar(title: title, secondaryLabel: "Edit email", primaryLabel: "Rename", onAsk: {},
                                       placement: .headerWithRule, editSession: session)
        let probe = RenderedViewProbe(bar, width: width, height: 120)
        await probe.settle()
        defer { probe.close() }
        let host = NSHostingView(rootView: bar.frame(width: width))
        return (["Edit email", "Rename", "Cancel", "Save", "Ask", "Actions"].filter { name in
            probe.nodes.contains { $0.label?.hasPrefix(name) == true }
        }, host.fittingSize.height)
    }

    @Test("An open draft takes a second line before its label is cut, and keeps every action while they fit")
    @MainActor
    func editSessionTakesASecondLine() async {
        let one = TranscriberActionBar.height
        let two = TranscriberActionBar.height + TranscriberActionBar.editLabelLineHeight
        let all = ["Cancel", "Save", "Ask", "Actions"]
        let email = TranscriberEditSession.draft(context: "Jordan Vale · Email", isDirty: true, errorCount: 1)
        let layout = TranscriberEditSession.draft(isDirty: true, errorCount: 1)

        let wide = await editHeader("People", email, width: 900)
        #expect(wide.buttons == all && wide.height == one)
        for (title, session) in [("People", email), ("Templates", layout)] {
            // The detail column of the smallest window beside the compact rail.
            let tight = await editHeader(title, session, width: 451)
            #expect(tight.buttons == all && tight.height == two, "\(title)")
        }
        // Ask is the only action a draft can spare, and a long name never costs it.
        let small = await editHeader("People", email, width: 320)
        #expect(small.buttons == all && small.height == two, "the key caps leave before Ask")
        let narrowest = await editHeader("People", email, width: 225)
        #expect(narrowest.buttons == ["Cancel", "Save", "Actions"] && narrowest.height == two)
        let long = TranscriberEditSession.draft(context: String(repeating: "Long name ", count: 20) + "· Email", isDirty: true)
        #expect(await editHeader("People", long, width: 451).buttons == all)
    }

    @Test("Every page that draws its own header keeps Actions inside the smallest detail column")
    @MainActor
    func pagesKeepActionsInTheSmallestColumn() async throws {
        let library = SampleLibrary.preview { library in
            library.controller.updateConfig { $0.customMeetingTemplates = [SampleLibrary.structuredTemplate] }
        }
        defer { try? FileManager.default.removeItem(at: library.support) }
        let state = library.controller.appState
        let pages: [(String, AnyView)] = [
            ("Templates", AnyView(TemplatesPage(appState: state, controller: library.controller))),
            ("Dictionary", AnyView(DictionaryView(appState: state, controller: library.controller))),
        ]
        for (name, page) in pages {
            let probe = RenderedViewProbe(page, width: 451, height: 760)
            await probe.settle(12)
            defer { probe.close() }
            let actions = try #require(probe.nodes.first { $0.label?.hasPrefix("Actions, ") == true }, "\(name) has no Actions")
            #expect(actions.frame.width > 0, "\(name)")
            #expect(actions.frame.maxX <= probe.window.frame.maxX, "\(name) draws Actions past the window")
            #expect(actions.frame.minX >= probe.window.frame.minX, "\(name)")
        }
    }

    @Test("The bar a Settings section publishes keeps Actions inside the smallest detail column",
          arguments: [(SettingsTab.models, "Settings / Models"), (.shortcuts, "Settings / Shortcuts")])
    @MainActor
    func publishedBarsKeepActionsInTheSmallestColumn(tab: SettingsTab, title: String) async throws {
        let library = SampleLibrary.preview { library in
            library.controller.settingsAvailabilityScan = { _ in SettingsModelAvailability() }
        }
        defer { try? FileManager.default.removeItem(at: library.support) }
        let state = library.controller.appState
        state.selectedSettingsTab = tab
        state.selectedTab = .settings
        let probe = RenderedViewProbe(SettingsPageView(appState: state, controller: library.controller),
                                      width: 451, height: 760)
        await probe.settle(12)
        defer { probe.close() }
        // Fails when the page keeps its own "Settings" bar and the section's never arrives.
        #expect(probe.strings.contains(title), "\(title) is not drawn")
        let actions = try #require(probe.nodes.first { $0.label?.hasPrefix("Actions, ") == true }, "\(title) has no Actions")
        #expect(actions.frame.width > 0, "\(title)")
        #expect(actions.frame.maxX <= probe.window.frame.maxX, "\(title) draws Actions past the window")
        #expect(actions.frame.minX >= probe.window.frame.minX, "\(title)")
    }

    @Test("Every page whose header can give up Ask lists it in its Actions panel")
    func panelsOfferAsk() throws {
        for file in ["meeting-templates-view.swift", "models-view.swift", "shortcuts-view.swift", "dictionary-view.swift",
                     "meetings-view.swift", "activity-feed-view.swift"] {
            let text = try ActionBarHeaderSources.source(file)
            #expect(text.contains("MeetingsActivityActions.ask("), "\(file) has no Ask row")
        }
        for file in ["people-view.swift", "dictations-view.swift", "insights-view.swift", "chat-popover-chrome.swift"] {
            let text = try ActionBarHeaderSources.source(file)
            #expect(text.contains("TranscriberAction(id: \"ask\""), "\(file) has no Ask row")
        }
    }
}
