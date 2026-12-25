// ───────────────────────────────────────────────────────────────
// MODULE: Widgets Page Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import HeadlessPresentationTestSupport
import SwiftUI
import Testing
@testable import TranscriberApp

/// The Widgets page and the store it shares with the editor: how tiles stand at each width, what
/// happens to boards that cannot be read, and that a click in the editor never works a widget.
@MainActor
@Suite("Widgets page", .serialized)
struct WidgetsPageTests {
    private let fixedNow = Date(timeIntervalSinceReferenceDate: 1_000_000_000)

    private func scratchDefaults() throws -> (defaults: UserDefaults, name: String) {
        let name = "widgets-page-tests-\(UUID().uuidString)"
        return (try #require(UserDefaults(suiteName: name)), name)
    }

    private func sampleReminders() -> WidgetRemindersSource {
        let source = WidgetRemindersSource(access: .allowed)
        source.items = WidgetRemindersSource.samples(now: fixedNow)
        return source
    }

    private func page(_ model: WidgetEditorModel, screen: WidgetScreen = .widgets, calendarAllowed: Bool = true) -> WidgetsPage {
        WidgetsPage(screen: .constant(screen), events: [], calendarAllowed: calendarAllowed, onReviewCalendar: {}, onEdit: {}, onAsk: {},
                    store: model.store, data: model.data, reminders: model.reminders, stats: model.stats, now: fixedNow)
    }

    private func render<V: View>(_ view: V, size: CGSize) -> CGImage? {
        let renderer = ImageRenderer(content: view.frame(width: size.width, height: size.height).environment(\.colorScheme, .dark))
        renderer.scale = 1
        return renderer.cgImage
    }

    private func host<V: View>(_ view: V, size: CGSize) async -> (window: NSWindow, content: NSView) {
        _ = NSApplication.shared
        let content = NSHostingView(rootView: view)
        content.frame = CGRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: content.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = content
        // SwiftUI answers a synthetic click only in a window the WindowServer holds. This one is
        // fully transparent and lets every pointer event through.
        TranscriberHeadlessPresentationOrderInTransparent(window)
        await settle(content)
        return (window, content)
    }

    private func settle(_ view: NSView) async {
        for _ in 0..<15 {
            view.layoutSubtreeIfNeeded()
            try? await Task.sleep(for: .milliseconds(20))
        }
    }

    /// A press and a release at a point from the view's top left corner.
    private func click(_ point: CGPoint, in window: NSWindow, _ content: NSView) async throws {
        let place = CGPoint(x: point.x, y: content.bounds.height - point.y)
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            let event = try #require(NSEvent.mouseEvent(with: type, location: place, modifierFlags: [], timestamp: 0,
                                                        windowNumber: window.windowNumber, context: nil, eventNumber: 0,
                                                        clickCount: 1, pressure: type == .leftMouseDown ? 1 : 0))
            window.sendEvent(event)
        }
        await settle(content)
    }

    // MARK: - Layout

    @Test("the tiles stand as a board, then two and then one on a line, at every zoom", arguments: [1.0, 1.5, 2.0])
    func arrangements(factor: Double) {
        let scale = CGFloat(factor)
        #expect(WidgetsPageMetrics.arrangement(528 * scale, factor: scale) == .board)
        #expect(WidgetsPageMetrics.arrangement(527 * scale, factor: scale) == .twoColumns)
        #expect(WidgetsPageMetrics.arrangement(420 * scale, factor: scale) == .twoColumns)
        #expect(WidgetsPageMetrics.arrangement(419 * scale, factor: scale) == .oneColumn)
    }

    @Test("the board keeps its least height on a small page and its shape on a large one")
    func boardHeight() {
        #expect(WidgetsPageMetrics.boardHeight(640) == WidgetsPageMetrics.boardMinHeight)
        #expect(WidgetsPageMetrics.boardHeight(980) == 612.5)
        // Past the height of the editor's board a tile would only grow empty.
        #expect(WidgetsPageMetrics.boardHeight(1_240) == 620)
    }

    @Test("the narrow page reads the board line by line and leaves out what the agenda already shows")
    func readingOrder() {
        let spots = [
            WidgetSpot(kind: .music, x: 0.7, y: 0.4), WidgetSpot(kind: .weather, x: 0.05, y: 0.4),
            WidgetSpot(kind: .reminders, x: 0.7, y: 0.05), WidgetSpot(kind: .clock, x: 0.05, y: 0.05),
        ]
        let two = WidgetsPage.rows(spots, screen: .widgets, fromPage: nil, columns: 2)
        #expect(two.map { $0.map(\.spot.kind) } == [[.clock, .reminders], [.weather, .music]])
        let one = WidgetsPage.rows(spots, screen: .home, fromPage: nil, columns: 1)
        #expect(one.map { $0.map(\.spot.kind) } == [[.reminders], [.weather], [.music]])
        #expect(WidgetsPage.rows([], screen: .widgets, fromPage: nil, columns: 2).isEmpty)
        for kind in WidgetSpot.Kind.allCases {
            #expect(WidgetsPage.tileHeight(WidgetSpot(kind: kind)) >= WidgetsPageMetrics.tileMinHeight)
        }
    }

    // Fails when the column centres in the scroll view's room: a scroll bar that always shows narrows
    // that room on one side, and the column then stands off the middle of the page.
    @Test("the column is centred on the page and not on the room beside a scroll bar")
    func columnCentredOnThePage() throws {
        let source = try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/widgets/widgets-page.swift"), encoding: .utf8)
        let scroll = try #require(source.components(separatedBy: "ScrollView {").dropFirst().first?
            .components(separatedBy: ".scrollIndicators(").first)
        #expect(scroll.contains(".padding(.leading, (proxy.size.width - width) / 2)"))
        #expect(scroll.contains(".frame(maxWidth: .infinity, alignment: .leading)"))
    }

    @Test("the page draws every state at the widths a window can have")
    func pageRenders() throws {
        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let model = WidgetEditorModel.sample(defaults: defaults, now: fixedNow)
        for size in [CGSize(width: 1_225, height: 800), CGSize(width: 740, height: 800), CGSize(width: 520, height: 600)] {
            for screen in WidgetScreen.allCases {
                #expect(render(page(model, screen: screen), size: size) != nil, "empty \(screen) at \(size)")
            }
        }
        model.session.fit(to: WidgetEditorModel.defaultPage)
        for kind in WidgetSpot.Kind.gallery { model.session.add(kind) }
        model.session.save()
        #expect(model.store.widgets(.widgets).count == WidgetSpot.Kind.gallery.count)
        for size in [CGSize(width: 1_225, height: 800), CGSize(width: 740, height: 800), CGSize(width: 520, height: 600)] {
            #expect(render(page(model), size: size) != nil)
            #expect(render(page(model, calendarAllowed: false), size: size) != nil)
        }
    }

    @Test("Tab goes through the tiles line by line, whatever order they were added in")
    func tilesInLineOrder() {
        let boxes = [CGRect(x: 200, y: 100, width: 90, height: 90), CGRect(x: 0, y: 100.3, width: 90, height: 90),
                     CGRect(x: 100, y: 0, width: 90, height: 90), CGRect(x: 0, y: 0, width: 90, height: 90)]
        #expect(WidgetBoardView.lineOrder(boxes) == [3, 2, 1, 0])
        #expect(WidgetBoardView.lineOrder([]).isEmpty)
    }

    // Fails when the agenda starts at the next meeting: the one that runs then never shows.
    @Test("the agenda leads with the running meeting, then the next one and the rest, and drops none")
    func agendaRows() {
        let data = WidgetData()
        data.useSamples(now: fixedNow)
        let before = data.agenda(at: fixedNow)
        #expect(before.running.isEmpty && before.next?.title == "Design review")
        #expect(before.later.map(\.title) == ["Project sync", "Quarterly planning"])
        let during = data.agenda(at: fixedNow.addingTimeInterval(10 * 60))
        #expect(during.running.map(\.title) == ["Design review"] && during.next?.title == "Project sync")
        #expect(during.later.map(\.title) == ["Quarterly planning"] && during.count == 3)
        #expect(data.agenda(at: fixedNow.addingTimeInterval(12 * 3600)).count == 0)
        #expect(WidgetAgendaCard.more(2) == "2 more today")
    }

    // Fails when the list of the day hangs at the top of the tall column over an empty card.
    @Test("a filled agenda stands in the middle of its tall column")
    func agendaStandsInTheMiddle() async throws {
        let data = WidgetData()
        data.useSamples(now: fixedNow)
        let probe = RenderedViewProbe(
            WidgetAgendaCard(data: data, now: fixedNow, live: false, calendarAllowed: true, onReviewCalendar: nil)
                .frame(width: rem(320), height: rem(900)),
            width: rem(320), height: rem(900))
        defer { probe.close() }
        await probe.settle()
        let lead = try #require(probe.nodes.first { ($0.label ?? $0.value ?? "") == "Design review" })
        // The card fills the window, so the window's middle is the card's.
        #expect(abs(lead.frame.midY - probe.window.frame.midY) < rem(180))
    }

    @Test("the empty editor invites a first widget, while the empty page keeps its own words")
    func emptyEditorWords() async throws {
        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let model = WidgetEditorModel.sample(defaults: defaults, now: fixedNow)
        model.session.fit(to: WidgetEditorModel.defaultPage)
        let probe = RenderedViewProbe(
            WidgetEditorView(session: model.session, data: model.data, reminders: model.reminders, stats: model.stats,
                             live: false, now: fixedNow),
            width: rem(1_000), height: rem(900))
        defer { probe.close() }
        await probe.settle()
        #expect(probe.strings.contains("Add your first widget"))
        #expect(probe.strings.contains("Choose a widget to place it on this screen."))
        #expect(!probe.strings.contains("No widgets yet"))
    }

    @Test("a month too high for its tile starts at this week, and never runs past its last one")
    func monthWeeks() {
        #expect(WidgetClockView.firstWeek(showing: 5, of: 5, thisWeek: 3) == 0)
        #expect(WidgetClockView.firstWeek(showing: 2, of: 5, thisWeek: 1) == 1)
        #expect(WidgetClockView.firstWeek(showing: 3, of: 5, thisWeek: 4) == 2)
        #expect(WidgetClockView.firstWeek(showing: 1, of: 6, thisWeek: 5) == 5)
    }

    /// Guards a low tile that shows two weeks under the month's name and says nothing of the rest.
    @Test("a month that shows only some of its weeks says how many under its name")
    func monthSaysHowManyWeeksShow() async throws {
        // Five weeks, whichever day the locale starts its week on.
        let date = try #require(Calendar.current.date(from: DateComponents(year: 2032, month: 9, day: 9, hour: 12)))
        func strings(width: CGFloat, height: CGFloat) async -> [String] {
            let view = WidgetClockView(spot: WidgetSpot(kind: .clock, look: "month"), now: date)
                .frame(width: rem(width), height: rem(height))
            let probe = RenderedViewProbe(view, width: rem(width), height: rem(height))
            defer { probe.close() }
            await probe.settle()
            return probe.strings
        }
        let low = await strings(width: 320, height: 84)
        #expect(low.contains("2 of 5 weeks"))
        #expect(low.contains(WidgetDateFormatting.month(date)))
        // A narrow tile draws the short count and still speaks the whole one.
        let narrow = await strings(width: 166, height: 84)
        #expect(narrow.contains("2 of 5 weeks"))
        let whole = await strings(width: 320, height: 200)
        #expect(!whole.contains { $0.hasSuffix("weeks") })
    }

    // Fails when the gallery row names the calendar step with other words than the tiles do, or when
    // the System tile lets a row's width cut a reading inside its unit.
    @Test("the gallery says Review access as the tiles do, and a System reading keeps its whole width")
    func reviewWordsAndSystemReadings() throws {
        let widgets = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/widgets")
        let editor = try String(contentsOf: widgets.appendingPathComponent("widget-editor.swift"), encoding: .utf8)
        #expect(editor.contains("Text(\"Review access\")"))
        #expect(!editor.contains("Text(\"Review\")"))
        let kinds = try String(contentsOf: widgets.appendingPathComponent("widget-kinds.swift"), encoding: .utf8)
        let tall = try #require(kinds.components(separatedBy: "private func tallLine(").dropFirst().first?
            .components(separatedBy: "private func denseRow(").first)
        #expect(tall.contains(".fixedSize(horizontal: true, vertical: false)"))
        #expect(WidgetMetrics.sparklineLeast < WidgetMetrics.sparklineWidth)
    }

    @Test("the other bars stand well off today's, also in grey")
    func barContrast() {
        func light(_ hex: Int) -> Double {
            func channel(_ shift: Int) -> Double {
                let value = Double((hex >> shift) & 0xFF) / 255
                return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0)
        }
        let today = light(TranscriberTheme.successTextHex) + 0.05
        #expect(today / (light(TranscriberPalette.smokeHex) + 0.05) >= 2.5)
        #expect((light(TranscriberPalette.smokeHex) + 0.05) / (light(TranscriberPalette.ironHex) + 0.05) >= 1.5)
    }

    @Test("the page's actions name the board that is not shown")
    func actions() {
        var shown: WidgetScreen?
        let sections = WidgetsPage.actionSections(screen: .widgets, onEdit: {}, onAsk: {}) { shown = $0 }
        #expect(sections.flatMap(\.actions).map(\.title) == ["Edit widgets", "Show Up next", "Ask"])
        sections.flatMap(\.actions)[1].perform()
        #expect(shown == .home)
        #expect(WidgetsPage.actionSections(screen: .home, onEdit: {}, onAsk: {}) { _ in }.flatMap(\.actions)[1].title == "Show Widgets")
    }

    @MainActor @Observable
    fileprivate final class PageState { var screen = WidgetScreen.widgets; var asks = 0; var edits = 0 }

    private struct PageHost: View {
        let state: PageState
        let model: WidgetEditorModel
        let now: Date
        var body: some View {
            WidgetsPage(screen: Binding(get: { state.screen }, set: { state.screen = $0 }), events: [], calendarAllowed: true,
                        onReviewCalendar: {}, onEdit: { state.edits += 1 }, onAsk: { state.asks += 1 },
                        store: model.store, data: model.data, reminders: model.reminders, stats: model.stats, now: now)
        }
    }

    // Fails when the page answers only Command-J, Command-K and Escape: the highlight then stayed and Return did nothing.
    @Test("the Actions panel answers the arrows, Return, a typed filter and Escape, and opens under the bar")
    func panelKeys() async throws {
        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let state = PageState()
        let host = PageHost(state: state, model: WidgetEditorModel.sample(defaults: defaults, now: fixedNow), now: fixedNow)
        let probe = RenderedViewProbe(host, width: 1_225, height: 800)
        defer { probe.close() }
        // The keyboard only moves to the field of a panel that opens again in a window the WindowServer holds.
        TranscriberHeadlessPresentationOrderInTransparent(probe.window)
        await probe.settle()
        func press(_ characters: String, _ code: UInt16, _ flags: NSEvent.ModifierFlags = []) async throws {
            NSApp.sendEvent(try #require(NSEvent.keyEvent(
                with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: probe.window.windowNumber,
                context: nil, characters: characters, charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code)))
            await probe.settle(12)
        }
        func isOpen() -> Bool { probe.strings.contains { $0.contains("Show Up next") || $0.contains("Show Widgets") } }

        try await press("k", 40, .command)
        #expect(isOpen())
        try await press("\u{F701}", 125)
        try await press("\r", 36)
        #expect(state.screen == .home && state.edits == 0)
        #expect(!isOpen())

        try await press("k", 40, .command)
        for _ in 0..<40 where !(probe.window.firstResponder is NSTextView) { await probe.settle(2) }
        let field = try #require(probe.window.firstResponder as? NSTextView,
                                 "the panel's field holds the caret, open \(isOpen()), first \(String(describing: probe.window.firstResponder))")
        field.insertText("show", replacementRange: NSRange(location: NSNotFound, length: 0))
        await probe.settle(12)
        try await press("\r", 36)
        #expect(state.screen == .widgets)

        try await press("k", 40, .command)
        try await press("\u{1B}", 53)
        #expect(!isOpen())
        try await press("j", 38, .command)
        #expect(state.asks == 1 && state.edits == 0)
        let source = try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/widgets/widgets-page.swift"), encoding: .utf8)
        #expect(source.contains(".padding(.top, rem(TranscriberActionBar.height))"))
    }

    // Fails when a later row grows past the type of the small tiles and cuts a short title, or
    // when the Up next line turns green again.
    @Test("a later row of the agenda has the small type, and the Up next line is neutral")
    func agendaRowTypeAndNeutralLine() throws {
        let widgets = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/widgets")
        let page = try String(contentsOf: widgets.appendingPathComponent("widgets-page.swift"), encoding: .utf8)
        let rows = try #require(page.components(separatedBy: "private func rows(_ later:").dropFirst().first?
            .components(separatedBy: "// MARK:").first)
        #expect(rows.contains(".font(TranscriberTheme.caption())") && rows.contains(".font(TranscriberTheme.metadata())"))
        #expect(!rows.contains("callout"))
        let kinds = try String(contentsOf: widgets.appendingPathComponent("widget-kinds.swift"), encoding: .utf8)
        let line = try #require(kinds.components(separatedBy: "WidgetProgress(fraction: Self.progress(meeting, now: now)")
            .dropFirst().first?.components(separatedBy: ".accessibilityHidden(true)").first)
        #expect(!line.contains("tint:"))
    }

    // MARK: - Store

    @Test("boards that cannot be read stay byte for byte until the person starts over")
    func unreadableBoards() throws {
        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let damaged = Data(#"{"boards":{"widgets":[{"kind":"later"}]}}"#.utf8)
        defaults.set(damaged, forKey: MyWidgets.key)
        let store = MyWidgets(defaults: defaults)
        #expect(store.isUnreadable)
        let session = WidgetEditSession(store: store)
        session.add(.clock)
        session.save()
        #expect(defaults.data(forKey: MyWidgets.key) == damaged, "an edit wrote over boards nobody could read")
        store.retry()
        #expect(store.isUnreadable && defaults.data(forKey: MyWidgets.key) == damaged)
        store.startOver()
        #expect(!store.isUnreadable)
        #expect(store.widgets(.widgets).isEmpty)
        #expect(defaults.data(forKey: MyWidgets.unreadableKey) == damaged, "starting over lost the old boards")
    }

    @Test("trying again reads boards that came back")
    func retryReads() throws {
        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        defaults.set(Data("not json".utf8), forKey: MyWidgets.key)
        let store = MyWidgets(defaults: defaults)
        let good = MyWidgets.Stored(boards: ["widgets": [WidgetSpot(kind: .clock)]])
        defaults.set(try JSONEncoder().encode(good), forKey: MyWidgets.key)
        store.retry()
        #expect(!store.isUnreadable)
        #expect(store.widgets(.widgets).map(\.kind) == [.clock])
    }

    @Test("an edit and its Undo reach the store at once, and a change elsewhere reaches the editor")
    func oneStore() throws {
        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let store = MyWidgets(defaults: defaults)
        let session = WidgetEditSession(store: store)
        session.fit(to: WidgetEditorModel.defaultPage)
        session.add(.clock)
        session.save()
        #expect(store.widgets(.widgets).map(\.kind) == [.clock])
        #expect(session.canUndo, "the session took its own save for a change from elsewhere")
        session.undo()
        session.save()
        #expect(store.widgets(.widgets).isEmpty)
        store.save(MyWidgets.Stored(boards: ["widgets": [WidgetSpot(kind: .music)]]))
        #expect(session.widgets.map(\.kind) == [.music])
        #expect(!session.canUndo && !session.canRedo)
    }

    // MARK: - Editor

    @Test("a click on Play in the editor only selects the tile, and on the page it plays")
    func clicksInTheEditor() async throws {
        let size = CGSize(width: 960, height: 600)
        var music = WidgetSpot(kind: .music, x: 0, y: 0)
        music.w = 464
        music.h = 284
        music.card = .solid
        let data = WidgetData()
        var played = 0
        data.track = WidgetData.Track(title: "Fixture Song", artist: "Fixture Artist", playing: true, app: "Music", readAt: fixedNow)
        data.musicCommand = { _ in played += 1 }
        var selected: [Int] = []
        func board(_ editing: WidgetBoardEditing?) -> some View {
            WidgetBoardView(spots: [music], pageSize: WidgetEditorModel.defaultPage, data: data, reminders: sampleReminders(),
                            stats: WidgetSystemStats(), live: true, now: fixedNow, editing: editing)
                .frame(width: size.width, height: size.height)
        }
        // Every point of a coarse grid over the tile, so the Play button is hit wherever it stands.
        let points = stride(from: CGFloat(12), to: 312, by: 14).flatMap { x in
            stride(from: CGFloat(12), to: 190, by: 14).map { CGPoint(x: x, y: $0) }
        }
        let (editor, editorContent) = await host(board(WidgetBoardEditing(onSelect: { selected.append($0) })), size: size)
        for point in points { try await clickQuickly(point, in: editor, editorContent) }
        await settle(editorContent)
        editor.contentView = nil
        #expect(played == 0, "a click in the editor worked the widget")
        #expect(!selected.isEmpty && selected.allSatisfy { $0 == 0 })
        selected = []
        let (page, pageContent) = await host(board(nil), size: size)
        for point in points { try await clickQuickly(point, in: page, pageContent) }
        await settle(pageContent)
        page.contentView = nil
        #expect(played > 0, "no click reached the widget on the page, so the check above proves nothing")
        #expect(selected.isEmpty)
    }

    private func clickQuickly(_ point: CGPoint, in window: NSWindow, _ content: NSView) async throws {
        let place = CGPoint(x: point.x, y: content.bounds.height - point.y)
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            window.sendEvent(try #require(NSEvent.mouseEvent(with: type, location: place, modifierFlags: [], timestamp: 0,
                                                             windowNumber: window.windowNumber, context: nil, eventNumber: 0,
                                                             clickCount: 1, pressure: type == .leftMouseDown ? 1 : 0)))
        }
        await Task.yield()
    }

    @Test("one press anywhere on a gallery row adds one widget, and a calendar row without access opens its review")
    func galleryRows() async throws {
        var added: [WidgetSpot.Kind] = []
        var reviewed = 0
        let size = CGSize(width: 260, height: 640)
        let gallery = WidgetGalleryView(screen: .widgets, isFull: false, calendarAllowed: false, onReviewCalendar: { reviewed += 1 }) {
            added.append($0)
        }
        .frame(width: size.width, height: size.height, alignment: .top)
        let (window, content) = await host(gallery, size: size)
        defer { window.contentView = nil }
        let row = WidgetEditorMetrics.rowHeight + TranscriberTheme.spacing4
        // The rows are one height, and the heading above them takes less than one.
        for index in 0..<WidgetSpot.Kind.gallery.count {
            let y = 40 + row * CGFloat(index) + row / 2
            try await click(CGPoint(x: 120, y: y), in: window, content)
            #expect(added.count + reviewed == index + 1, "row \(index) answered \(added.count + reviewed - index) times")
        }
        #expect(reviewed == 2)
        #expect(added == WidgetSpot.Kind.gallery.filter { $0 != .calendar && $0 != .upNext })
    }

    @Test("a calendar tile without access keeps its review button in the editor, and no other tile keeps a control")
    func reviewStays() {
        let blocked = WidgetTileContext(calendarAllowed: false, onReviewCalendar: {}, isEditing: true)
        #expect(WidgetView.asksForCalendar(WidgetSpot(kind: .calendar), blocked))
        #expect(WidgetView.asksForCalendar(WidgetSpot(kind: .upNext), blocked))
        #expect(!WidgetView.asksForCalendar(WidgetSpot(kind: .reminders), blocked))
        #expect(!WidgetView.asksForCalendar(WidgetSpot(kind: .calendar), WidgetTileContext(onReviewCalendar: {}, isEditing: true)))
    }

    // Fails when a board with no calendar widget is told to grant calendar access.
    @Test("the line under the editor's board names only a need that a widget on the board has")
    func footnoteNamesTheBoardsNeed() {
        func line(_ widgets: [WidgetSpot]) -> String { WidgetEditorView.footnote(for: widgets) }
        let shown = "Shown on the Widgets page. Widgets stay on this Mac."
        let weather = shown + " Weather stays offline until you allow Open-Meteo to receive the city you type."
        let calendar = shown + " Calendar widgets need calendar access or a connected account."
        #expect(line([WidgetSpot(kind: .calendar), WidgetSpot(kind: .weather)]) == weather)
        #expect(line([WidgetSpot(kind: .calendar)]) == calendar)
        #expect(line([WidgetSpot(kind: .bluetooth), WidgetSpot(kind: .upNext)]) == calendar)
        #expect(line([WidgetSpot(kind: .bluetooth)]) == shown)
        // The date is read from the clock, so it asks for nothing.
        #expect(line([WidgetSpot(kind: .clock, look: "date")]) == shown)
        #expect(line([]) == shown)
    }

    // MARK: - Options

    @Test("a chosen countdown day and time come back from the stored form")
    func countdownTarget() throws {
        let date = try #require(Calendar.current.date(from: DateComponents(year: 2027, month: 3, day: 9, hour: 14, minute: 5)))
        #expect(WidgetOptions.target(date) == "2027-03-09T14:05")
        #expect(WidgetOptions.date(WidgetOptions.target(date)) == date)
        // A day without a time, as older boards store it, still reads.
        #expect(WidgetOptions.date("2027-03-09") != nil)
    }

    @Test("the city panel offers every known city once and leaves out the chosen ones")
    func cities() {
        var picked: String?
        let sections = WidgetZonesEditor.sections(without: ["Europe/Amsterdam"]) { picked = $0 }
        let actions = sections.flatMap(\.actions)
        #expect(!actions.contains { $0.title.hasPrefix("Amsterdam") })
        #expect(Set(actions.map(\.id)).count == actions.count)
        let york = actions.first { $0.title == "New York, America" }
        york?.perform()
        #expect(picked == "America/New_York")
    }

    @Test("a reminders list that is gone for now stays chosen in its menu")
    func reminderLists() {
        var picked: [String?] = []
        let sections = WidgetReminderLists.sections(["Home", "Work"], selected: "Trip") { picked.append($0) }
        let actions = sections.flatMap(\.actions)
        #expect(actions.map(\.title) == ["All lists", "Home", "Work", "Trip"])
        #expect(actions.filter { $0.mark == .on }.map(\.title) == ["Trip"])
        actions[0].perform()
        actions[2].perform()
        #expect(picked == [nil, "Work"])
    }

    @Test("a tile is called by its own name in the sentences about it")
    func tileNames() {
        #expect(WidgetSpot(kind: .clock, look: "date").tileName == "Date")
        #expect(WidgetSpot(kind: .clock, look: "world").tileName == "World clocks")
        #expect(WidgetSpot(kind: .calendar, look: "prep").tileName == "Get ready")
        #expect(WidgetSpot(kind: .upNext, look: "countdown").tileName == "Up next")
        #expect(WidgetSpot(kind: .music).tileName == "Music")
    }

    @Test("the dictation bars take the height left, and their letters leave only when no bar would read")
    func dictationChart() {
        let under = WidgetMetrics.chartGap + WidgetMetrics.weekdayLine
        let tall = WidgetDictationView.chart(room: WidgetMetrics.barsHeight * 3)
        #expect(tall.bars == WidgetMetrics.barsHeight && tall.letters)
        let low = WidgetDictationView.chart(room: under + WidgetMetrics.barsLeast)
        #expect(low.bars == WidgetMetrics.barsLeast && low.letters)
        let lowest = WidgetDictationView.chart(room: under + WidgetMetrics.barsLeast - 1)
        #expect(!lowest.letters && lowest.bars <= under + WidgetMetrics.barsLeast)
        // The letters give their room to the bars, so these stay taller than a row of dashes.
        #expect(lowest.bars >= WidgetMetrics.barsLeast)
    }

    @Test("countdowns and players pad both parts of a time under an hour")
    func clockText() {
        #expect(WidgetDateFormatting.clock(30) == "00:30")
        #expect(WidgetDateFormatting.clock(94) == "01:34")
        #expect(WidgetDateFormatting.clock(3_723) == "1:02:03")
    }

    @Test("an empty tile says else only after the day held a meeting")
    func emptySentences() {
        #expect(WidgetNothingLeft.sentence(dayIsEmpty: true) == "Nothing today")
        #expect(WidgetNothingLeft.sentence(dayIsEmpty: false) == "Nothing else today")
        #expect(WidgetNothingLeft.noMeetingAhead == "No meeting coming up")
    }

    @Test("the weather line names the city before the sky")
    func weatherLine() {
        #expect(WidgetWeatherCopy.line(city: "London", code: 3) == "London · Cloudy")
        #expect(WidgetWeatherCopy.line(city: "London", code: 61) == "London · Rain")
    }

    @Test("the widest column gives each of the board's three rows about 199 points, never over 200")
    func widestRows() {
        let height = WidgetsPageMetrics.boardHeight(rem(TranscriberPageGrid.wideColumn))
        #expect(height == WidgetsPageMetrics.boardMaxHeight)
        let tile = (height + WidgetEditorMetrics.tileGap) / 3 - WidgetEditorMetrics.tileGap
        #expect(tile > rem(190) && tile <= rem(200))
    }

    @Test("a low Bluetooth tile keeps a device with a button, and a tall one shows them all")
    func bluetoothRows() {
        let devices = BluetoothAudio.samples
        func shown(_ room: CGFloat, narrow: Bool) -> [String] {
            BluetoothAudioTileLogic.shown(devices, pendingID: nil, room: room, narrow: narrow).map(\.id)
        }
        let oneAction = TranscriberBluetoothAudioMetrics.stackedRowHeight + BluetoothAudioTileLogic.countHeight
        #expect(shown(oneAction, narrow: true) == ["s2"])
        #expect(shown(oneAction + TranscriberBluetoothAudioMetrics.tileRowHeight, narrow: true) == ["s1", "s2"])
        #expect(shown(TranscriberBluetoothAudioMetrics.tileRowHeight * 3, narrow: false) == ["s1", "s2", "s3"])
        #expect(shown(TranscriberBluetoothAudioMetrics.tileRowHeight, narrow: false) == ["s2"])
    }

    @Test("the typed time keeps the leading zero of a 24 hour clock")
    func typedTimeText() throws {
        let zone = try #require(TimeZone(identifier: "Europe/Amsterdam"))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let early = try #require(calendar.date(from: DateComponents(year: 2027, month: 3, day: 9, hour: 3, minute: 46)))
        #expect(CalendarTimeEntry.text(early, locale: Locale(identifier: "en_150"), timeZone: zone) == "03:46")
    }

    @Test("a narrow editor keeps free tiles to add to, closing its last line and one line more")
    func reflowedSlots() {
        let page = WidgetEditorModel.defaultPage
        let shown = WidgetBoardView.shownEntries(spots: [WidgetSpot(kind: .clock)], ids: nil, screen: .widgets)
        #expect(WidgetBoardView.reflowSlots(shown: shown, screen: .widgets, page: page, columns: 2).count == 3)
        #expect(WidgetBoardView.reflowSlots(shown: [], screen: .widgets, page: page, columns: 2).count == 2)
    }

    // Fails when a line of free tiles past the last widget is read from the list of widgets, which
    // ended the app on a narrow page.
    @Test("a narrow editor gives a line of free tiles alone its own height")
    func reflowedRowHeights() {
        let least = WidgetsPageMetrics.tileMinHeight
        let tall = least + 40
        #expect(WidgetEditorView.reflowRowHeights(tiles: [tall], free: 3, columns: 2) == [tall, least])
        #expect(WidgetEditorView.reflowRowHeights(tiles: [least, tall, least], free: 1, columns: 2) == [tall, least])
        #expect(WidgetEditorView.reflowRowHeights(tiles: [], free: 2, columns: 1) == [least, least])
        #expect(WidgetEditorView.reflowRowHeights(tiles: [], free: 0, columns: 2).isEmpty)
    }

    // Fails when the last column runs to the edge of the board, on the well's rim.
    @Test("a narrow editor keeps half a tile gap at both edges of its columns", arguments: [1, 2])
    func reflowedColumnEdges(columns: Int) {
        let width: CGFloat = 640
        let gap = TranscriberTheme.spacing12
        let placed = (0..<columns).map { WidgetBoardView.reflowColumn($0, of: columns, in: width) }
        #expect(abs(placed[0].x - gap / 2) < 0.001)
        #expect(abs(placed[columns - 1].x + placed[columns - 1].width - (width - gap / 2)) < 0.001)
        for (left, right) in zip(placed, placed.dropFirst()) {
            #expect(abs(right.x - (left.x + left.width) - gap) < 0.001)
        }
    }

    @Test("a bar's tooltip names its day and counts in words")
    func dictationTooltip() {
        let one = WidgetDictationView.tooltip(1, on: fixedNow)
        #expect(one.hasSuffix(", 1 dictation"))
        #expect(WidgetDictationView.tooltip(5, on: fixedNow).hasSuffix(", 5 dictations"))
    }
}
