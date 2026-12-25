// ───────────────────────────────────────────────────────────────
// MODULE: Widgets State Shots
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The pictures of the states of the Widgets page and its options, for the screenshot reference. Every name,
// title and address in them is invented.
import AppKit
import SwiftUI
import Testing
@testable import TranscriberApp

@MainActor
enum WidgetsStateShots {
    typealias Shot = ScreenshotReferenceRenderTests.Shot

    private static let now = Date(timeIntervalSinceReferenceDate: 1_000_000_000)

    static func screens() -> [Shot] {
        [
            widgets("59-widgets-page", "Widgets page: the Widgets and Up next switch over the person's board at work, with Edit widgets, Ask and Actions in the header bar", showsScrollBars: true),
            widgets("59b-widgets-page-up-next", "Widgets page on Up next: the next meeting with Join and the rest of today in the middle, and the widgets on both sides", screen: .home, showsScrollBars: true),
            widgets("59c-widgets-page-empty", "Widgets page without widgets: No widgets yet with Edit widgets", kinds: []),
            widgets("59d-widgets-page-narrow", "Widgets page in a narrow window: the tiles in reading order, two on a line", size: NSSize(width: 600, height: 800), showsScrollBars: true),
            widgets("59d2-widgets-page-740", "Widgets page in a half window: the board as it was arranged, three across", size: NSSize(width: 740, height: 900), showsScrollBars: true),
            widgets("59e-widgets-page-minimum", "Widgets page on Up next at the smallest window: the agenda first, then the tiles", size: NSSize(width: 520, height: 600), screen: .home, showsScrollBars: true),
            widgets("59f-widgets-page-error", "Widgets page when the saved boards cannot be read: they are kept as they are, with Try again and Start over", unreadable: true),
            widgets("59g-widgets-page-calendar-off", "Widgets page on Up next with calendar access off: the agenda and the meeting tiles offer Review access", screen: .home, calendarAllowed: false, showsScrollBars: true),
            widgets("59h-widgets-page-200", "Widgets page at 200 percent: every size twice as large", size: NSSize(width: 1_440, height: 900), zoom: .percent200, showsScrollBars: true),
            widgets("59i-widgets-page-loading", "Widgets page before its board is there: nine shimmer tiles under the switch", loading: true, showsScrollBars: true),
            widgets("59j-widgets-page-1920", "Widgets page in a large window: the board stops growing at its widest and stands in the middle", size: NSSize(width: 1_920, height: 1_080), showsScrollBars: true),
            widgets("59s-widgets-page-running", "Widgets page on Up next while a meeting runs: it leads with Now, its end and Join, then the next meeting and the rest", screen: .home, showsScrollBars: true) { model in
                model.data.today[1].start = now.addingTimeInterval(-10 * 60)
                model.data.today[2].joinURL = URL(string: "https://meet.example.com/abc-defg-hij")
            },
            widgets("59t-widgets-page-ten-meetings", "Widgets page on Up next with ten meetings today: as many as fit, and the last line counts the others", screen: .home, showsScrollBars: true) { model in
                model.data.today = meetings(10)
            },
            widgets("59u-widgets-page-agenda-alone", "Widgets page on Up next without widgets: the agenda over the whole column, as high as what it lists, with the hint under it", screen: .home, kinds: []),
            // Empty names the agenda alone. The empty library keeps what earlier pictures left in it, so
            // the sidebar beside this page would count differently from one run to the next.
            widgets("59u2-widgets-page-agenda-alone-empty", "Widgets page on Up next without widgets and with no meeting left today", screen: .home, kinds: [], keepsSeededFixture: true) { $0.data.today = [] },
            widgets("59v-widgets-page-nothing-left", "Widgets page on Up next with widgets after the day's last meeting: Nothing else today in the agenda and the countdown, in the middle of the column", screen: .home, showsScrollBars: true) { model in
                model.data.today = model.data.today.filter { $0.end <= now }
            },
            widgets("59v2-widgets-page-one-left", "Widgets page on Up next with one meeting left: its title, time and Join stand in the middle of the column", screen: .home, showsScrollBars: true) { $0.data.today = Array($0.data.today[1...1]) },
            widgets("59x-widgets-page-long", "Widgets page with long titles and full lists: a title ends in dots, whole rows are dropped, and the counts tell all of them", showsScrollBars: true) { model in
                model.data.today = meetings(7, title: longTitle)
                model.data.track?.title = longTitle
                model.reminders.items = (0..<7).map {
                    WidgetRemindersSource.Item(id: "long-\($0)", title: longTitle, due: now.addingTimeInterval(Double($0 - 2) * 3_600), list: "Work")
                }
            },
            widgets("59y-widgets-page-actions", "Widgets page with its Actions open under the header bar", opensActions: true, showsScrollBars: true),
            inspector("59k-widgets-options-countdown", "Widgets section with a countdown selected: Next meeting or A date, then the date with its weekday, the time and the label", wide, countdown, scalesHeightWithZoom: true),
            inspector("59l-widgets-options-countdown-narrow", "Widgets section in a narrow window with a countdown selected: the same choices in the two column inspector under the board", narrow, countdown, scalesHeightWithZoom: true),
            inspector("59m-widgets-options-cities", "Widgets section with world clocks selected: a row for each city with its remove button, and Add city", wide, cities, scalesHeightWithZoom: true),
            inspector("59n-widgets-options-cities-narrow", "Widgets section in a narrow window with world clocks selected: the cities under the display, card and alignment choices", narrow, cities, scalesHeightWithZoom: true),
            inspector("59o-widgets-options-reminders", "Widgets section with reminders selected: the List menu on All lists", wide, WidgetSpot(kind: .reminders), scalesHeightWithZoom: true),
            inspector("59p-widgets-options-reminders-narrow", "Widgets section in a narrow window with reminders selected: the List menu beside its caption", narrow, WidgetSpot(kind: .reminders), scalesHeightWithZoom: true),
            inspector("59q-widgets-options-minimum", "Widgets section at the smallest window with the clock selected: every caption above its choices, and the size steppers under each other", NSSize(width: 520, height: 1_300), WidgetSpot(kind: .clock), scalesHeightWithZoom: true),
            inspector("59r-widgets-options-150", "Widgets section at 150 percent with the clock selected: the choices stand over the size and the buttons in one column", NSSize(width: 720, height: 1_950), WidgetSpot(kind: .clock), zoom: .percent150, scalesHeightWithZoom: true),
        ]
    }

    static func components() -> [Shot] {
        [
            Shot(name: "widget-system-network", state: "System tile at its least size with the network row: the download and the upload speed, both readable", fitWidth: 220, view: { _ in
                AnyView(tile(.systemStats, size: CGSize(width: 200, height: 80)) { $0.metrics = ["network"] })
            }),
            Shot(name: "widget-dictation-hover", state: "Dictation tile with the pointer on a bar: the day and its count over the bar, the other bars dimmed", fitWidth: 320, view: { _ in
                AnyView(WidgetDictationView(spot: WidgetSpot(kind: .dictation), data: data(), now: now, initialHover: 3)
                    .padding(TranscriberTheme.spacing16)
                    .frame(width: rem(280), height: rem(140)))
            }),
            Shot(name: "widget-dictation-hover-edges", state: "Dictation tiles with the pointer on the first and on the last bar: the tooltip stays inside the tile, clear of its name and count", fitWidth: 620, view: { _ in
                AnyView(HStack(spacing: TranscriberTheme.spacing12) {
                    ForEach([0, 6], id: \.self) { day in
                        TranscriberCard(style: .raised, inset: WidgetMetrics.cardPadding) {
                            WidgetDictationView(spot: WidgetSpot(kind: .dictation), data: data(), now: now, initialHover: day)
                        }
                        .frame(width: rem(200), height: rem(125))
                    }
                }
                .padding(TranscriberTheme.spacing16))
            }),
            Shot(name: "widget-tile-gaps", state: "Tiles without data or access: weather without a city, with its lookup off, while it reads and after a failed read, music with nothing playing and blocked by macOS, reminders before access and refused, a calendar without access and a Mac without a battery", fitWidth: 660, view: { _ in
                AnyView(gaps().padding(TranscriberTheme.spacing16))
            }),
            Shot(name: "widget-looks-low", state: "The other looks at the least size of a board tile: the month from this week on, four cities, four system rows, Get ready with Join beside the title, the date and the countdown", fitWidth: 660, view: { _ in
                AnyView(LazyVGrid(columns: tileColumns, spacing: TranscriberTheme.spacing12) {
                    tile(.clock, size: lowTile) { $0.style = "month" }
                    tile(.clock, size: lowTile) { $0.style = "world"; $0.zones = ["Europe/Amsterdam", "America/New_York", "Asia/Tokyo", "Australia/Sydney"] }
                    tile(.systemStats, size: lowTile) { $0.metrics = WidgetOptions.allMetrics }
                    tile(.calendar, size: lowTile) { $0.style = "prep" }
                    tile(.clock, size: lowTile) { $0.style = "date" }
                    tile(.upNext, size: lowTile) { $0.style = "countdown" }
                }
                .padding(TranscriberTheme.spacing16))
            }),
            Shot(name: "calendar-accounts-narrow", state: "Calendar accounts in the narrowest card: the buttons of the head and of each account go under what they belong to, and a long address keeps 20 letters", fitWidth: 404, view: { _ in
                AnyView(accounts.padding(TranscriberTheme.spacing16))
            }),
            Shot(name: "calendar-accounts-long", state: "Calendar accounts at the width of the form with an address of 40 letters, one row with Can edit and one with View only", fitWidth: 816, view: { _ in
                AnyView(accounts.padding(TranscriberTheme.spacing16))
            }),
            Shot(name: "calendar-event-two-days", state: "New event over two days: both dates with their weekday share a row, every field starts and ends on one line", fitWidth: 816, view: { _ in
                AnyView(newEvent.padding(TranscriberTheme.spacing16))
            }),
            narrowEvent,
        ]
    }

    /// The narrow form adds rows once it has measured its width, which a sheet sized from its
    /// first layout cuts off. Its canvas is named, tall enough for the whole card and its footer.
    private static var narrowEvent: Shot {
        var shot = Shot(name: "calendar-event-two-days-narrow", state: "New event over two days in the narrowest card: the end date and All day have a row of their own, and the footer closes the card", size: NSSize(width: 404, height: 560), view: { _ in
            AnyView(newEvent.padding(TranscriberTheme.spacing16).frame(maxHeight: .infinity, alignment: .top))
        })
        shot.canvas = .sheet
        return shot
    }

    private static let longTitle = "Quarterly planning with the design, product and research teams of both offices"
    private static let lowTile = CGSize(width: 200, height: 125)
    private static var tileColumns: [GridItem] {
        Array(repeating: GridItem(.fixed(rem(lowTile.width)), spacing: TranscriberTheme.spacing12), count: 3)
    }

    /// `count` meetings half an hour apart, the first one soon.
    private static func meetings(_ count: Int, title: String? = nil) -> [WidgetData.Meeting] {
        let names = ["Design review", "Project sync", "Quarterly planning", "Interview", "Budget check"]
        return (0..<count).map { index in
            let start = now.addingTimeInterval(Double(index) * 2_700 + 600)
            return WidgetData.Meeting(id: "shot-\(index)", title: title ?? names[index % names.count], start: start,
                                      end: start.addingTimeInterval(1_800), joinURL: nil, attendeeCount: 3, calendarName: "Work",
                                      notes: nil, people: ["Alex Reed"])
        }
    }

    /// Every tile that has nothing to show, each on a source of its own. They are live, so their
    /// words are the real ones, and sample data keeps every reader away from this Mac.
    private static func gaps() -> some View {
        func empty(_ change: (WidgetData) -> Void = { _ in }) -> WidgetData {
            let data = Self.data()
            data.weather = nil
            data.track = nil
            data.battery = nil
            change(data)
            return data
        }
        func gap(_ kind: WidgetSpot.Kind, _ data: WidgetData, reminders: WidgetRemindersSource.Access = .denied) -> some View {
            WidgetView(spot: WidgetSpot(kind: kind), data: data, reminders: WidgetRemindersSource(access: reminders),
                       stats: WidgetSystemStats(), live: true, now: now, box: CGSize(width: rem(lowTile.width), height: rem(lowTile.height)))
        }
        let weather: [WidgetData.WeatherGap] = [.noCity, .lookupOff, .reading, .failed]
        return LazyVGrid(columns: tileColumns, spacing: TranscriberTheme.spacing12) {
            ForEach(weather, id: \.self) { reason in gap(.weather, empty { $0.sampleWeatherGap = reason }) }
            gap(.music, empty())
            gap(.music, empty { $0.musicBlocked = true })
            gap(.reminders, empty(), reminders: .unknown)
            gap(.reminders, empty())
            gap(.calendar, empty())
            gap(.systemStats, empty())
        }
        .environment(\.widgetTile, WidgetTileContext(calendarAllowed: false, onReviewCalendar: {}, onEdit: {}))
    }

    private static let writable = CalendarAccount(email: "jordan.vale@example.com", provider: .google)
    private static let readable = CalendarAccount(email: "avery.quinn.research.and.design@example.com", provider: .microsoft)

    private static var accounts: some View {
        CalendarAccountsControl(
            accounts: [writable, readable], consent: [writable.id: true], microsoftConfigured: true, microsoftClientID: "fixture-client-id",
            onSetEnabled: { _, _ in }, onSetWriteConsent: { _, _ in }, onSetMicrosoftClientID: { _ in }, onConnectGoogle: {}, onConnectMicrosoft: {}
        )
    }

    private static var newEvent: some View {
        let calendar = CalendarAccountCalendar(id: "primary", accountID: writable.id, name: "Work", isPrimary: true,
                                               colorHex: nil, accessRole: "writer", onlineMeetingProvider: nil)
        let model = CalendarNewEventModel(day: now, targets: [CalendarEventWriteTarget(account: writable, calendar: calendar)],
                                          client: RecordingEditingClient(), isWriteConsented: true, now: now)
        model.draft.title = "Design days"
        model.draft.location = "Studio 3"
        model.draft.end = model.draft.end.addingTimeInterval(86_400)
        return CalendarNewEventPopover(model: model, inline: true)
    }

    private static let wide = NSSize(width: 1_100, height: 900)
    /// Tall enough for the whole narrow inspector at 100 percent, so the canvas the zoom grows
    /// still holds it whole at 150 percent.
    private static let narrow = NSSize(width: 720, height: 1_200)

    private static var countdown: WidgetSpot {
        var spot = WidgetSpot(kind: .upNext, look: "countdown")
        spot.options?.target = WidgetOptions.target(now.addingTimeInterval(9 * 86_400))
        spot.options?.label = "Launch day"
        return spot
    }

    private static var cities: WidgetSpot {
        var spot = WidgetSpot(kind: .clock, look: "world")
        spot.options?.zones = ["Europe/Amsterdam", "America/New_York", "Asia/Tokyo"]
        return spot
    }

    /// The editor with one widget on its board, selected, so its options stand in the inspector.
    /// `scalesHeightWithZoom` grows the canvas with the zoom, so the drawing at 150 percent shows
    /// the whole inspector under the board instead of stopping at the board hint.
    private static func inspector(_ name: String, _ state: String, _ size: NSSize, _ spot: WidgetSpot,
                                  zoom: TranscriberZoomStep? = nil, scalesHeightWithZoom: Bool = false) -> Shot {
        var shot = Shot(name: name, state: state, size: size, zoom: zoom, view: { _ in
            let suite = "widgets-state-shots-\(name)"
            guard let defaults = UserDefaults(suiteName: suite) else { return AnyView(EmptyView()) }
            defaults.removePersistentDomain(forName: suite)
            let model = WidgetEditorModel.sample(defaults: defaults, now: now)
            model.session.fit(to: WidgetEditorModel.defaultPage)
            model.session.add(spot.kind)
            model.session.update(0) { $0.options = spot.options }
            model.session.selected = 0
            return AnyView(
                WidgetEditorView(session: model.session, data: model.data, reminders: model.reminders, stats: model.stats,
                                 live: false, now: now)
                    .padding(TranscriberTheme.spacing20)
                    .fixedSize(horizontal: false, vertical: true)
                    // The height flows with the content, so a canvas grown by the zoom shows the
                    // whole inspector, and the window still clips what exceeds its own height.
                    .frame(width: size.width, alignment: .topLeading)
                    .background(TranscriberTheme.backgroundBase)
            )
        })
        shot.scalesHeightWithZoom = scalesHeightWithZoom
        return shot
    }

    private static func data() -> WidgetData {
        let data = WidgetData()
        data.useSamples(now: now)
        return data
    }

    private static func tile(_ kind: WidgetSpot.Kind, size: CGSize, options change: (inout WidgetOptions) -> Void) -> some View {
        var spot = WidgetSpot(kind: kind)
        var options = WidgetOptions()
        change(&options)
        spot.options = options
        return WidgetView(spot: spot, data: data(), stats: WidgetSystemStats(), live: false, now: now,
                          box: CGSize(width: rem(size.width), height: rem(size.height)))
    }

    /// The page beside the real sidebar, so it gets the width it has in the window: open from
    /// 800 points at 100 percent, and a rail under that.
    private struct Pane: View {
        let page: WidgetsPage
        let appState: AppState
        let controller: TranscriberController

        var body: some View {
            GeometryReader { proxy in
                HStack(spacing: 0) {
                    let isOpen = proxy.size.width >= rem(800)
                    SidebarView(appState: appState, controller: controller, isCollapsed: !isOpen)
                        .frame(width: rem(isOpen ? 196 : 68))
                    Rectangle()
                        .fill(TranscriberTheme.surfaceBorder)
                        .frame(width: TranscriberTheme.hairline)
                    page
                }
            }
        }
    }

    /// The page on a store of its own, so no picture reads the person's boards.
    private static func widgets(
        _ name: String, _ state: String, size: NSSize = NSSize(width: 1_225, height: 800), zoom: TranscriberZoomStep? = nil,
        screen: WidgetScreen = .widgets, kinds: [WidgetSpot.Kind] = WidgetSpot.Kind.gallery,
        calendarAllowed: Bool = true, unreadable: Bool = false, loading: Bool = false, opensActions: Bool = false,
        showsScrollBars: Bool = false, keepsSeededFixture: Bool = false,
        change: @escaping (WidgetEditorModel) -> Void = { _ in }
    ) -> Shot {
        var shot = Shot(name: name, state: state, size: size, zoom: zoom, view: { fixture in
            // By the app's own route, so the sidebar marks the page the picture shows.
            fixture.show(.widgets)
            let suite = "widgets-state-shots-\(name)"
            guard let defaults = UserDefaults(suiteName: suite) else { return AnyView(EmptyView()) }
            defaults.removePersistentDomain(forName: suite)
            if unreadable { defaults.set(Data("unreadable".utf8), forKey: MyWidgets.key) }
            let model = WidgetEditorModel.sample(defaults: defaults, now: now)
            model.session.fit(to: WidgetEditorModel.defaultPage)
            model.session.screen = screen
            for kind in kinds { model.session.add(kind) }
            model.session.save()
            change(model)
            let page = WidgetsPage(
                screen: .constant(screen), events: [], calendarAllowed: calendarAllowed, onReviewCalendar: {}, onEdit: {}, onAsk: {},
                store: model.store, data: model.data, reminders: model.reminders, stats: model.stats, now: now, loading: loading,
                opensActions: opensActions
            )
            defaults.removePersistentDomain(forName: suite)
            return AnyView(Pane(page: page, appState: fixture.appState, controller: fixture.controller))
        })
        shot.keepsSeededFixture = keepsSeededFixture
        // The page stands beside the sidebar, so a zoom pair is checked on the sidebar's width.
        shot.measuresSidebarWidth = true
        // A page longer than its window keeps a legacy bar, so the scrolled-off rows say more follows.
        shot.terms.showsScrollBars = showsScrollBars
        if showsScrollBars {
            // The page takes most of the window, so the sidebar's own list is passed by.
            shot.afterLayout = { _, window in
                ShotScrollKnob.lay(over: window) { $0.frame.width > window.frame.width / 2 }
            }
        }
        return shot
    }

    /// A picture taken off screen paints no scroller, so this draws the knob in the room the page's
    /// own scroll view keeps for it. It reads that view as it is captured, and draws nothing where
    /// all of the page is in sight.
    final class ShotScrollKnob: NSView {
        private weak var scroll: NSScrollView?

        /// Lays a knob on every scroll view of the window that `picks` takes.
        static func lay(over window: NSWindow, where picks: (NSScrollView) -> Bool) {
            func scrolls(_ view: NSView) -> [NSScrollView] {
                (view as? NSScrollView).map { [$0] } ?? view.subviews.flatMap(scrolls)
            }
            for scroll in window.contentView.map(scrolls) ?? [] where picks(scroll) {
                let knob = ShotScrollKnob(frame: scroll.bounds)
                knob.scroll = scroll
                scroll.addSubview(knob, positioned: .above, relativeTo: nil)
            }
        }

        override var isFlipped: Bool { true }

        override func draw(_ dirtyRect: NSRect) {
            guard let scroll, let document = scroll.documentView else { return }
            let seen = scroll.contentView.bounds
            let length = document.frame.height
            guard length > seen.height + 1 else { return }
            let room = NSScroller.scrollerWidth(for: .regular, scrollerStyle: .legacy)
            let height = bounds.height * seen.height / length
            let offset = document.isFlipped ? seen.origin.y : length - seen.maxY
            let travelled = min(1, max(0, offset / (length - seen.height)))
            let knob = NSRect(x: bounds.width - room, y: (bounds.height - height) * travelled,
                              width: room, height: height).insetBy(dx: room / 4, dy: 2)
            NSColor(white: 1, alpha: 0.3).setFill()
            NSBezierPath(roundedRect: knob, xRadius: knob.width / 2, yRadius: knob.width / 2).fill()
        }
    }
}

@Suite("Widgets move mode")
@MainActor
struct WidgetsMoveModeTests {
    @Test("during a move only the status line names the keys, and the well keeps its hint")
    func keysAreNamedOnce() async throws {
        let suite = "widgets-move-mode-hint"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        defer { defaults.removePersistentDomain(forName: suite) }
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000_000)
        let model = WidgetEditorModel.sample(defaults: defaults, now: now)
        model.session.fit(to: WidgetEditorModel.defaultPage)
        model.session.add(.clock)
        model.session.selected = 0
        let probe = RenderedViewProbe(
            WidgetEditorView(session: model.session, data: model.data, reminders: model.reminders, stats: model.stats,
                             live: false, now: now, startsMoving: true),
            width: rem(1_100), height: rem(830))
        defer { probe.close() }
        await probe.settle()
        #expect(probe.strings.contains { $0.hasPrefix("Arrows move") })
        #expect(probe.strings.contains { $0.hasPrefix("Drag to arrange") })
        #expect(!probe.strings.contains { $0.hasPrefix("Arrow keys") })
    }
}
