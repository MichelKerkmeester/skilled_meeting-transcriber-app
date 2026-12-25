// ───────────────────────────────────────────────────────────────
// MODULE: Widgets Page
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import SwiftUI

// MARK: - 1. METRICS

/// Sizes of the Widgets page. The page grid gives the shared ones, and these are its own.
enum WidgetsPageMetrics {
    /// The board's height for its width, between the least that keeps its tiles readable and the height
    /// of the editor's board, past which a tile would only grow empty.
    static let boardAspect: CGFloat = 0.625
    static var boardMinHeight: CGFloat { rem(400) }
    static var boardMaxHeight: CGFloat { WidgetEditorMetrics.sideHeight }
    /// Below this content width the narrow page puts one tile on a line.
    static let oneColumnBreakpoint: CGFloat = 420
    static var tileMinHeight: CGFloat { rem(176) }
    static var tileGap: CGFloat { TranscriberTheme.spacing12 }
    static var belowSwitch: CGFloat { TranscriberTheme.spacing16 }
    static var top: CGFloat { TranscriberTheme.spacing20 }

    enum Arrangement: Equatable { case board, twoColumns, oneColumn }

    /// How the tiles stand in `width`, the room inside the page's gutters.
    static func arrangement(_ width: CGFloat, factor: CGFloat = TranscriberTheme.zoom.factor) -> Arrangement {
        if !TranscriberPageGrid.isBelow(TranscriberPageGrid.widgetTilesBreakpoint, width: width, factor: factor) { return .board }
        return TranscriberPageGrid.isBelow(oneColumnBreakpoint, width: width, factor: factor) ? .oneColumn : .twoColumns
    }

    static func boardHeight(_ width: CGFloat) -> CGFloat { min(boardMaxHeight, max(boardMinHeight, width * boardAspect)) }
}

// MARK: - 2. PAGE

/// The person's own widgets as a page of the app: a switch between the Widgets and the Up next
/// board, and the tiles at work. A wide page draws the board as it was laid out, a narrow one puts
/// the same tiles in reading order. The board itself is changed in the editor, behind Edit widgets.
struct WidgetsPage: View {
    @Binding var screen: WidgetScreen
    let events: [UnifiedCalendarEvent]
    let calendarAllowed: Bool
    let onReviewCalendar: () -> Void
    let onEdit: () -> Void
    let onAsk: () -> Void
    @ObservedObject private var store: MyWidgets
    @ObservedObject private var data: WidgetData
    private let reminders: WidgetRemindersSource
    private let stats: WidgetSystemStats
    /// A fixed time for pictures and tests. Nil follows the clock.
    private let fixedNow: Date?
    private let loading: Bool
    @State private var panel: TranscriberActionPanelState

    init(
        screen: Binding<WidgetScreen>,
        events: [UnifiedCalendarEvent],
        calendarAllowed: Bool,
        onReviewCalendar: @escaping () -> Void,
        onEdit: @escaping () -> Void,
        onAsk: @escaping () -> Void,
        store: MyWidgets? = nil,
        data: WidgetData? = nil,
        reminders: WidgetRemindersSource? = nil,
        stats: WidgetSystemStats? = nil,
        now: Date? = nil,
        loading: Bool = false,
        opensActions: Bool = false
    ) {
        _screen = screen
        self.events = events
        self.calendarAllowed = calendarAllowed
        self.onReviewCalendar = onReviewCalendar
        self.onEdit = onEdit
        self.onAsk = onAsk
        _store = ObservedObject(wrappedValue: store ?? .shared)
        _data = ObservedObject(wrappedValue: data ?? .shared)
        self.reminders = reminders ?? .shared
        self.stats = stats ?? .shared
        fixedNow = now
        self.loading = loading
        var panel = TranscriberActionPanelState()
        if opensActions { panel.toggle() }
        _panel = State(initialValue: panel)
    }

    private var live: Bool { !data.usingSamples }
    private var spots: [WidgetSpot] { store.widgets(screen) }

    var body: some View {
        VStack(spacing: 0) {
            TranscriberActionBar(
                title: "Widgets",
                detail: "Widgets",
                detailSymbol: .squaresFour,
                // The main action stays on a page whose boards cannot be read too.
                pageActionLabel: "Edit widgets",
                pageActionSymbol: .pencilSimple,
                // The empty page holds the filled button itself.
                pageActionKind: showsEmpty ? .secondary : .primary,
                onPageAction: onEdit,
                onAsk: onAsk,
                onActions: { panel.toggle() },
                placement: .headerWithRule
            )
            WidgetsPageGutter { gutter in
                GeometryReader { proxy in
                    let width = max(0, min(proxy.size.width - gutter * 2, rem(TranscriberPageGrid.wideColumn)))
                    if showsEmpty {
                        VStack(alignment: .leading, spacing: 0) {
                            screens
                            empty.transcriberEmptyPlacement()
                        }
                        .frame(width: width, alignment: .topLeading)
                        .padding(.top, WidgetsPageMetrics.top)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    } else {
                        ScrollView {
                            VStack(alignment: .leading, spacing: WidgetsPageMetrics.belowSwitch) {
                                screens
                                content(width: width)
                            }
                            .frame(width: width, alignment: .topLeading)
                            .padding(.top, WidgetsPageMetrics.top)
                            .padding(.bottom, TranscriberTheme.pageInset)
                            // Centred on the page and not on the scroll view's room, which a scroll bar
                            // that always shows narrows on one side. The bar then stands in the gutter.
                            .padding(.leading, (proxy.size.width - width) / 2)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .scrollIndicators(.automatic)
                    }
                }
            }
        }
        .background(TranscriberTheme.backgroundBase)
        .overlay {
            if panel.isOpen {
                // The panel ends on the page grid's content right line, not on the window edge.
                WidgetsPageGutter { gutter in
                    TranscriberActionPanelState.overlay(root: actionRoot, panel: $panel, trailingInset: gutter)
                        .padding(.top, rem(TranscriberActionBar.height))
                }
            }
        }
        .transcriberKeyMonitor(isActive: true, editorShortcuts: [MeetingsBottomEdge.askShortcut]) { command, _ in
            handleKey(command)
        }
        .onAppear {
            if live { MusicControl.installWidgetHooks(on: data) }
            attach(fixedNow ?? Date())
        }
        .onChange(of: events) { _, _ in attach(fixedNow ?? Date()) }
        .transcriberPageContainer()
    }

    /// The keys the bar's hints name, and those of the open Actions panel.
    private func handleKey(_ command: TranscriberListCommand) -> Bool {
        let menuOpen = TranscriberContextMenuCoordinator.isAnyOpen
        if command == .shortcut(MeetingsBottomEdge.askShortcut), !menuOpen {
            panel.close()
            onAsk()
            return true
        }
        var current = panel
        let result = SettingsPanelLogic.handle(command, panel: &current, root: actionRoot, menuOpen: menuOpen)
        panel = current
        result.action?.perform()
        return result.used
    }

    // MARK: Content

    /// The Up next page always has its agenda, so only the Widgets page can be empty.
    private var showsEmpty: Bool { !loading && !store.isUnreadable && screen == .widgets && spots.isEmpty }

    private var screens: some View {
        TranscriberSegmentedControl(
            options: WidgetScreen.allCases,
            selection: $screen,
            accessibilityLabel: "Widget board",
            title: { $0.label }
        )
        .fixedSize()
    }

    private var empty: some View {
        TranscriberEmptyState(symbol: "square.grid.2x2", title: "No widgets yet",
                              detail: "Choose what you want to see here, such as a clock, your next meeting or reminders.") {
            Button(action: onEdit) { TranscriberButtonLabel("Edit widgets") }
                .buttonStyle(.transcriber(.primary, size: .regular))
        }
    }

    @ViewBuilder private func content(width: CGFloat) -> some View {
        if store.isUnreadable {
            WidgetsUnreadableNotice(store: store)
        } else if loading || width == 0 {
            loadingTiles(width: width)
        } else if let fixedNow {
            tiles(width: width, now: fixedNow)
        } else {
            // Each part keeps the clock its kind needs, so a tile that shows no seconds does not
            // redraw when a neighbour's second passes. The sources keep their present pace on a
            // driver of their own, once a second, and the clocks run only while the page is there.
            tiles(width: width, now: nil)
                .overlay { WidgetPageTickDriver { old, now in tick(from: old, to: now) } }
        }
    }

    /// Placeholders on the places the tiles take, so nothing moves when the board comes.
    @ViewBuilder private func loadingTiles(width: CGFloat) -> some View {
        switch WidgetsPageMetrics.arrangement(width) {
        case .board:
            WidgetLoadingGrid(showsAdd: false, keepsAgenda: screen == .home)
                .frame(height: WidgetsPageMetrics.boardHeight(width))
        case .twoColumns, .oneColumn:
            let columns = WidgetsPageMetrics.arrangement(width) == .twoColumns ? 2 : 1
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: WidgetsPageMetrics.tileGap), count: columns),
                      spacing: WidgetsPageMetrics.tileGap) {
                ForEach(0..<WidgetSpot.Kind.gallery.count, id: \.self) { _ in
                    TranscriberShimmerBlock(cornerRadius: TranscriberTheme.cornerLarge)
                        .frame(height: WidgetsPageMetrics.tileMinHeight)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Loading widgets")
        }
    }

    /// Up next with nothing beside its agenda, which then takes the whole column.
    private var showsAgendaAlone: Bool {
        screen == .home && WidgetBoardView.shownEntries(spots: spots, ids: nil, screen: screen).isEmpty
    }

    /// The tiles at work. A nil now puts every part on the clock its kind needs; a fixed now
    /// draws that moment for pictures and tests and starts no clock.
    private func tiles(width: CGFloat, now: Date?) -> some View {
        VStack(alignment: .leading, spacing: WidgetsPageMetrics.tileGap) {
            switch WidgetsPageMetrics.arrangement(width) {
            case _ where showsAgendaAlone:
                WidgetPageClockView(cadence: .minute, fixedNow: now) { agendaAlone(now: $0) }
                Text("Add widgets beside your agenda in Edit widgets.")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            case .board:
                // The board draws its tiles itself and puts each on the clock its kind needs. The
                // now it is given is the agenda's, and that reads in minutes.
                WidgetPageClockView(cadence: .minute, fixedNow: now) { date in
                    WidgetBoardView(
                        spots: spots,
                        fromPage: store.stored.page(screen),
                        pageSize: WidgetEditorModel.defaultPage,
                        screen: screen,
                        data: data,
                        reminders: reminders,
                        stats: stats,
                        style: store.style ?? WidgetStyle(),
                        live: live,
                        now: date,
                        runsTileClocks: now == nil,
                        calendarAllowed: calendarAllowed,
                        onReviewCalendar: onReviewCalendar,
                        onEdit: onEdit,
                        showsAgenda: true
                    )
                    // The board keeps half a gap around every tile. Its outer tiles stand on the page's edges.
                    .padding(-WidgetEditorMetrics.wellInset)
                    .frame(width: width, height: WidgetsPageMetrics.boardHeight(width))
                }
            case .twoColumns:
                WidgetTileList(page: self, columns: 2, width: width, now: now)
            case .oneColumn:
                WidgetTileList(page: self, columns: 1, width: width, now: now)
            }
        }
        .accessibilityElement(children: .contain)
        // The bar and the switch say Widgets already, so the group says which board it is.
        .accessibilityLabel("\(screen.label) board")
    }

    /// The agenda as high as what it lists, and never lower than a tile.
    private func agendaAlone(now: Date) -> some View {
        HStack(spacing: 0) {
            WidgetAgendaCard(data: data, now: now, live: live, calendarAllowed: calendarAllowed,
                             onReviewCalendar: onReviewCalendar, showsAll: true)
            Color.clear.frame(width: 0, height: WidgetsPageMetrics.tileMinHeight)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: Narrow page

    /// The tiles in reading order, with the agenda first on Up next.
    private struct WidgetTileList: View {
        let page: WidgetsPage
        let columns: Int
        let width: CGFloat
        /// Nil puts every tile on the clock its kind needs; a fixed now draws that moment.
        let now: Date?

        var body: some View {
            let rows = WidgetsPage.rows(page.spots, screen: page.screen, fromPage: page.store.stored.page(page.screen), columns: columns)
            let gap = WidgetsPageMetrics.tileGap
            let tile = (width - gap * CGFloat(columns - 1)) / CGFloat(columns)
            VStack(alignment: .leading, spacing: gap) {
                if page.screen == .home {
                    WidgetPageClockView(cadence: .minute, fixedNow: now) { page.agendaAlone(now: $0) }
                }
                ForEach(rows, id: \.first?.id) { row in
                    let height = row.map { WidgetsPage.tileHeight($0.spot) }.max() ?? WidgetsPageMetrics.tileMinHeight
                    HStack(alignment: .top, spacing: gap) {
                        ForEach(row) { entry in
                            WidgetPageClockView(cadence: entry.spot.pageClockCadence, fixedNow: now) { date in
                                WidgetView(
                                    spot: entry.spot,
                                    data: page.data,
                                    reminders: page.reminders,
                                    stats: page.stats,
                                    style: (page.store.style ?? WidgetStyle()).merged(entry.spot.style),
                                    live: page.live,
                                    now: date,
                                    box: CGSize(width: max(0, tile), height: height)
                                )
                            }
                        }
                    }
                }
            }
            .environment(\.widgetTile, WidgetTileContext(calendarAllowed: page.calendarAllowed, onReviewCalendar: page.onReviewCalendar,
                                                         onEdit: page.onEdit))
        }
    }

    /// A widget's tile on the narrow page: tall enough for what it shows, and never under the least.
    static func tileHeight(_ spot: WidgetSpot) -> CGFloat {
        max(WidgetsPageMetrics.tileMinHeight, rem(WidgetView.fullBox(spot).height))
    }

    /// The shown widgets from top left to bottom right, `columns` on a line.
    static func rows(_ spots: [WidgetSpot], screen: WidgetScreen, fromPage: CGSize?, columns: Int) -> [[WidgetBoardView.Entry]] {
        let page = WidgetEditorModel.defaultPage
        let adapted = WidgetSpot.adapted(spots, from: fromPage, to: page)
        let ordered = WidgetBoardView.readingOrder(WidgetBoardView.shownEntries(spots: adapted, ids: nil, screen: screen), page: page)
        return stride(from: 0, to: ordered.count, by: max(1, columns)).map { start in
            Array(ordered[start..<min(ordered.count, start + max(1, columns))])
        }
    }

    // MARK: Sources

    private func attach(_ now: Date) {
        guard live else { return }
        data.attach(events, now: now)
    }

    /// Asks the slow sources once a second. Each answers from its last reading until that is old.
    /// Weather is not among them: it goes over the network, so only its tile reads it, as it appears.
    private func tick(from old: Date, to now: Date) {
        guard live else { return }
        if !Calendar.current.isDate(old, inSameDayAs: now) { attach(now) }
        let kinds = Set(spots.map(\.kind))
        if kinds.contains(.systemStats) { data.refreshBattery(now: now) }
        if kinds.contains(.music) { Task { await data.refreshTrack(now: now) } }
    }

    // MARK: Actions

    static func actionSections(screen: WidgetScreen, onEdit: @escaping () -> Void, onAsk: @escaping () -> Void,
                               show: @escaping (WidgetScreen) -> Void) -> [TranscriberActionSection] {
        let other: WidgetScreen = screen == .widgets ? .home : .widgets
        return [TranscriberActionSection(id: "widgets-page", title: "Widgets", actions: [
            TranscriberAction(id: "widgets-edit", title: "Edit widgets", symbol: "pencil", perform: onEdit),
            TranscriberAction(id: "widgets-show-\(other.rawValue)", title: "Show \(other.label)",
                              symbol: other == .home ? "video" : "square.grid.2x2") { show(other) },
            TranscriberAction(id: "widgets-ask", title: "Ask", symbol: "sparkles", perform: onAsk),
        ])]
    }

    private var actionRoot: [TranscriberActionSection] {
        Self.actionSections(screen: screen, onEdit: onEdit, onAsk: onAsk) { screen = $0 }
    }
}

/// Hands its content the side margin of the page, which follows the width of the page's container.
private struct WidgetsPageGutter<Content: View>: View {
    @ViewBuilder let content: (CGFloat) -> Content
    @Environment(\.transcriberPageWidth) private var pageWidth

    var body: some View {
        content(TranscriberFluidLength.pageGutter.points(width: pageWidth))
    }
}

// MARK: - 3. AGENDA

/// The middle of the Up next page: what runs now, the next meeting with its way in, then the rest of
/// today as far as it fits.
struct WidgetAgendaCard: View {
    @ObservedObject var data: WidgetData
    let now: Date
    let live: Bool
    let calendarAllowed: Bool
    let onReviewCalendar: (() -> Void)?
    /// Lists every meeting and takes the height that needs, for a page that scrolls.
    var showsAll = false

    /// What the last line says about meetings that did not fit.
    static func more(_ count: Int) -> String { "\(count) more today" }

    var body: some View {
        TranscriberCard(style: .raised, inset: WidgetMetrics.cardPadding) {
            WidgetTile(title: WidgetSpot.Kind.calendar.label, symbol: WidgetSpot.Kind.calendar.symbol, align: "leading") {
                content
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Agenda")
    }

    @ViewBuilder private var content: some View {
        if !calendarAllowed {
            single(title: "Calendar access is off") {
                if let onReviewCalendar {
                    Button(action: onReviewCalendar) { TranscriberButtonLabel("Review access") }
                        .buttonStyle(.transcriber(.secondary, size: .regular))
                }
            }
        } else {
            let agenda = data.agenda(at: now)
            let first = agenda.running.first ?? agenda.next
            if let first, agenda.count > 1 || showsAll {
                list(agenda, first: first)
            } else if let first {
                single(title: first.title) {
                    time(first)
                    WidgetJoinButton(meeting: first, live: live)
                }
            } else {
                single(title: WidgetNothingLeft.sentence(dayIsEmpty: data.today.isEmpty)) { EmptyView() }
            }
        }
    }

    /// One thing to say, in the middle of the tall column instead of alone at its top.
    private func single<Detail: View>(title: String, @ViewBuilder detail: () -> Detail) -> some View {
        VStack(spacing: TranscriberTheme.spacing8) {
            TranscriberIcon(.videoCamera, size: TranscriberTheme.glyphLarge)
                .foregroundStyle(TranscriberTheme.textSecondary)
                .accessibilityHidden(true)
            Text(title)
                .font(TranscriberTheme.title3())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            detail()
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// The running meetings lead, and the first of what follows stands large. With nothing after them
    /// the first running one does. A short day stands in the middle of the tall column, as one thing
    /// to say does.
    private func list(_ agenda: WidgetData.Agenda, first: WidgetData.Meeting) -> some View {
        let main = agenda.next ?? first
        return VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            ForEach(agenda.running.filter { $0.id != main.id }) { meeting in
                // The way in stands under the text at every width and zoom, as it does for the
                // next meeting below, so the time and its end read whole.
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                        time(meeting)
                        Text(meeting.title)
                            .font(TranscriberTheme.headline())
                            .foregroundStyle(TranscriberTheme.textPrimary)
                            .lineLimit(1)
                    }
                    WidgetJoinButton(meeting: meeting, live: live)
                }
                rule
            }
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                Text(main.title)
                    .font(TranscriberTheme.title3())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                time(main)
            }
            WidgetJoinButton(meeting: main, live: live)
            rule
            if agenda.later.isEmpty {
                WidgetDetail(WidgetNothingLeft.sentence(dayIsEmpty: false))
            } else if showsAll {
                rows(agenda.later, shown: agenda.later.count)
            } else {
                // The rest takes the room that is left, and what has none is counted. It is only as
                // high as its rows, so the whole list can stand in the middle.
                ViewThatFits(in: .vertical) {
                    ForEach(Array(stride(from: agenda.later.count, through: 0, by: -1)), id: \.self) { count in
                        rows(agenda.later, shown: count)
                    }
                }
                .layoutPriority(-1)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var rule: some View {
        Rectangle()
            .fill(TranscriberTheme.listHairline)
            .frame(height: TranscriberTheme.hairline)
            .accessibilityHidden(true)
    }

    /// "Now, until 11:30" while a meeting runs, else its start and its end.
    private func time(_ meeting: WidgetData.Meeting) -> some View {
        Group {
            if meeting.start <= now {
                (Text("Now").foregroundStyle(TranscriberTheme.successText).fontWeight(.medium)
                    + Text(" · until \(WidgetDateFormatting.time(meeting.end))").foregroundStyle(TranscriberTheme.textSecondary))
            } else {
                Text(WidgetDateFormatting.range(meeting.start, meeting.end)).foregroundStyle(TranscriberTheme.textSecondary)
            }
        }
        .font(TranscriberTheme.caption())
        .monospacedDigit()
        .lineLimit(1)
    }

    private func rows(_ later: [WidgetData.Meeting], shown: Int) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            ForEach(later.prefix(shown)) { meeting in
                HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing8) {
                    Text(WidgetDateFormatting.time(meeting.start))
                        .font(TranscriberTheme.metadata())
                        .monospacedDigit()
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .fixedSize()
                        .frame(minWidth: WidgetMetrics.timeColumn, alignment: .leading)
                    // One line each, so every row has the same height and help holds a cut title.
                    // The type of the small tiles, so a title they show whole is whole here too.
                    Text(meeting.title)
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .help(meeting.title)
                }
                .accessibilityElement(children: .combine)
            }
            if shown < later.count { WidgetDetail(Self.more(later.count - shown)) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - 4. SHARED STATES

/// Placeholder tiles while a board is measured or read. The editor's last one is its Add tile.
struct WidgetLoadingGrid: View {
    var showsAdd = true
    /// The middle column of Up next is one tall card.
    var keepsAgenda = false

    var body: some View {
        Group {
            if keepsAgenda {
                HStack(spacing: WidgetEditorMetrics.tileGap) {
                    ForEach(0..<3, id: \.self) { column in
                        VStack(spacing: WidgetEditorMetrics.tileGap) {
                            ForEach(0..<(column == 1 ? 1 : 3), id: \.self) { _ in
                                TranscriberShimmerBlock(cornerRadius: TranscriberTheme.cornerLarge)
                            }
                        }
                    }
                }
            } else {
                grid
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Loading widgets")
    }

    private var grid: some View {
        Grid(horizontalSpacing: WidgetEditorMetrics.tileGap, verticalSpacing: WidgetEditorMetrics.tileGap) {
            ForEach(0..<3, id: \.self) { row in
                GridRow {
                    ForEach(0..<3, id: \.self) { column in
                        if showsAdd, row == 2, column == 2 {
                            WidgetDashedTile { WidgetTileHint(symbol: .plus, text: "Add widget") }
                        } else {
                            TranscriberShimmerBlock(cornerRadius: TranscriberTheme.cornerLarge)
                        }
                    }
                }
            }
        }
    }
}

/// Says that the saved boards cannot be read. They stay as they are until the person chooses.
struct WidgetsUnreadableNotice: View {
    @ObservedObject var store: MyWidgets
    @State private var asks = false

    var body: some View {
        TranscriberNotice(style: .failure, title: "Couldn’t read your widgets",
                          message: "Your saved boards are kept as they are.",
                          actionTitle: "Try again", action: { store.retry() },
                          secondaryActionTitle: "Start over…", secondaryAction: { asks = true })
            .confirmationDialog("Start over with empty boards?", isPresented: $asks) {
                Button("Start over", role: .destructive) { store.startOver() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("The boards that can’t be read stay on this Mac, but they no longer show here.")
            }
    }
}
