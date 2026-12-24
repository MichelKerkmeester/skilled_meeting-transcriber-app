// ───────────────────────────────────────────────────────────────
// MODULE: Widget Data Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import TranscriberApp

/// The widget feed and placement store: sample data, live calendar mapping, the weather and
/// music fixtures, per-screen persistence across a relaunch and adaptation across window sizes.
@MainActor
@Suite("Widget data")
struct WidgetDataTests {
    private let fixedNow = Date(timeIntervalSinceReferenceDate: 1_000_000_000)

    private func scratchDefaults() throws -> (defaults: UserDefaults, name: String) {
        let name = "widget-data-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        return (defaults, name)
    }

    private func event(
        id: String = "event-1",
        title: String = "Fixture review",
        start: Date,
        end: Date,
        allDay: Bool = false,
        attendees: [CalendarAttendee] = [],
        guests: [CalendarEventGuest] = [],
        response: CalendarEventResponse? = nil,
        calendarName: String? = "Work",
        notes: String? = nil
    ) -> UnifiedCalendarEvent {
        UnifiedCalendarEvent(
            id: id,
            title: title,
            startDate: start,
            endDate: end,
            isAllDay: allDay,
            source: .eventKit,
            attendees: attendees,
            notes: notes,
            calendarName: calendarName,
            guests: guests,
            myResponse: response
        )
    }

    @Test("sample data fills every feed source and answers the day queries")
    func sampleFeed() throws {
        let data = WidgetData()
        data.useSamples(now: fixedNow)
        #expect(data.usingSamples)
        #expect(data.today.count == 4)
        #expect(data.today.map(\.id) == ["sample-1", "sample-2", "sample-3", "sample-4"])
        #expect(data.today.first?.title == "Daily standup")
        #expect(data.track?.title == "Tidal Drift")
        #expect(data.track?.playing == true)
        #expect(data.weather?.city == "London")
        #expect(data.weather?.code == 3)
        #expect(data.battery == WidgetData.Battery(level: 82, charging: false))

        #expect(data.nextUp(after: fixedNow)?.id == "sample-2")
        #expect(data.nextUp(after: fixedNow, skipping: "sample-2")?.id == "sample-3")
        #expect(data.nextUp(after: fixedNow.addingTimeInterval(-190 * 60))?.id == "sample-1")

        let empty = WidgetData()
        #expect(empty.nextUp(after: fixedNow) == nil)

        let track = try #require(data.track)
        #expect(track.position(at: fixedNow) == 94)
        #expect(track.position(at: fixedNow.addingTimeInterval(10)) == 104)
        #expect(track.position(at: fixedNow.addingTimeInterval(10_000)) == 480)
        var paused = track
        paused.playing = false
        #expect(paused.position(at: fixedNow.addingTimeInterval(100)) == 94)

        data.refreshBattery(now: fixedNow.addingTimeInterval(100))
        #expect(data.battery == WidgetData.Battery(level: 82, charging: false))

        #expect(WidgetData.symbol(0) == "sun.max.fill")
        #expect(WidgetData.symbol(3) == "cloud.fill")
        #expect(WidgetData.symbol(61) == "cloud.rain.fill")
        #expect(WidgetData.symbol(95) == "cloud.bolt.rain.fill")
        #expect(WidgetData.symbol(999) == "cloud.fill")
    }

    @Test("live calendar events map to today's feed without emails, declined or all-day events")
    func liveCalendarMapping() throws {
        let calendar = Calendar.current
        let day = calendar.startOfDay(for: fixedNow)
        let alex = try #require(CalendarAttendee(identifier: "a1", displayName: "Alex Reed", emailAddress: "alex@example.com"))
        let guest = CalendarEventGuest(
            email: "jordan@example.com",
            name: "Jordan Lee",
            response: .accepted,
            isSelf: false,
            isOrganizer: false,
            isOptional: false
        )
        let events = [
            event(id: "late", title: "Alpha", start: day.addingTimeInterval(10 * 3600),
                  end: day.addingTimeInterval(10.5 * 3600), attendees: [alex],
                  guests: [guest], calendarName: "Work", notes: "Bring notes"),
            event(id: "early", title: "Early", start: day.addingTimeInterval(9 * 3600),
                  end: day.addingTimeInterval(9.5 * 3600), calendarName: "Team"),
            event(id: "allday", title: "Holiday", start: day, end: day.addingTimeInterval(86_400), allDay: true),
            event(id: "declined", title: "Declined", start: day.addingTimeInterval(11 * 3600),
                  end: day.addingTimeInterval(11.5 * 3600), response: .declined),
            event(id: "tomorrow", title: "Tomorrow", start: day.addingTimeInterval(30 * 3600),
                  end: day.addingTimeInterval(30.5 * 3600)),
        ]
        let data = WidgetData()
        let noon = day.addingTimeInterval(12 * 3600)
        data.attach(events, now: noon, calendar: calendar)
        #expect(data.today.map(\.id) == ["early", "late"])
        let late = try #require(data.today.last)
        #expect(late.title == "Alpha")
        #expect(late.attendeeCount == 1)
        #expect(late.people == ["Alex Reed"])
        #expect(late.calendarName == "Work")
        #expect(late.notes == "Bring notes")
        #expect(!late.people.contains { $0.contains("@") })
        #expect(data.nextUp(after: day.addingTimeInterval(8 * 3600))?.id == "early")
        #expect(data.nextUp(after: day.addingTimeInterval(9 * 3600 + 600))?.id == "late")
        #expect(data.nextUp(after: noon) == nil)
    }

    @Test("weather fixtures parse and the cached loader reads once per half hour")
    func weatherFixture() async throws {
        let forecast = """
        {"timezone":"Europe/London","current":{"temperature_2m":14.5,"weather_code":3},
         "daily":{"sunrise":["2026-01-15T08:01"],"sunset":["2026-01-15T16:20"]}}
        """
        let weather = try #require(WidgetData.parseForecast(Data(forecast.utf8), city: "London"))
        #expect(weather.city == "London")
        #expect(weather.temperature == 14.5)
        #expect(weather.code == 3)
        #expect(weather.sunrise != nil)
        #expect(weather.sunset != nil)
        #expect(WidgetData.parseForecast(Data("{}".utf8), city: "London") == nil)

        let geocoding = """
        {"results":[{"name":"London","latitude":51.5,"longitude":-0.12}]}
        """
        let place = try #require(WidgetData.place(fromGeocoding: Data(geocoding.utf8), fallbackCity: "Fallback"))
        #expect(place.name == "London")
        #expect(place.latitude == 51.5)
        #expect(place.longitude == -0.12)
        #expect(WidgetData.geocodingURL(city: "London") != nil)
        #expect(WidgetData.forecastURL(latitude: 51.5, longitude: -0.12) != nil)

        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let data = WidgetData()
        await data.refreshWeather(force: true, now: fixedNow, defaults: defaults) { _ in
            WidgetData.Weather(city: "Nowhere", temperature: 4, code: 1)
        }
        #expect(data.weather == nil)

        defaults.set("London", forKey: WidgetData.cityKey)
        var calls = 0
        let loader: (String) async -> WidgetData.Weather? = { city in
            calls += 1
            return WidgetData.Weather(city: city, temperature: 12, code: 2)
        }
        await data.refreshWeather(force: true, now: fixedNow, defaults: defaults, loader: loader)
        #expect(data.weather == nil)
        #expect(calls == 0)

        defaults.set(true, forKey: WidgetData.weatherConsentKey)
        await data.refreshWeather(force: true, now: fixedNow, defaults: defaults, loader: loader)
        #expect(data.weather?.temperature == 12)
        #expect(calls == 1)
        await data.refreshWeather(now: fixedNow.addingTimeInterval(60), defaults: defaults, loader: loader)
        #expect(calls == 1)
        await data.refreshWeather(now: fixedNow.addingTimeInterval(1_801), defaults: defaults, loader: loader)
        #expect(calls == 2)

        defaults.set(false, forKey: WidgetData.weatherConsentKey)
        await data.refreshWeather(force: true, now: fixedNow, defaults: defaults, loader: loader)
        #expect(data.weather == nil)
        #expect(calls == 2)
    }

    // Fails when one text answers for all four: a person without a city then waits, and one with a failed read types it again.
    @Test("a weather tile without weather names its cause: no city, lookup off, reading or a failed read")
    func weatherGaps() async throws {
        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let data = WidgetData()
        #expect(data.weatherGap(city: "  ", lookupAllowed: true) == .noCity)
        #expect(data.weatherGap(city: "Testville", lookupAllowed: false) == .lookupOff)
        #expect(data.weatherGap(city: "Testville", lookupAllowed: true) == .reading)
        defaults.set("Testville", forKey: WidgetData.cityKey)
        defaults.set(true, forKey: WidgetData.weatherConsentKey)
        await data.refreshWeather(force: true, now: fixedNow, defaults: defaults) { _ in nil }
        #expect(data.weatherGap(city: "Testville", lookupAllowed: true) == .failed)
        await data.refreshWeather(force: true, now: fixedNow, defaults: defaults) { WidgetData.Weather(city: $0, temperature: 9, code: 0) }
        #expect(data.weather?.city == "Testville" && !data.weatherFailed)
    }

    @Test("music reads a fixture track and keeps its commands")
    func musicFeed() async throws {
        let data = WidgetData()
        var commands: [String] = []
        data.musicCommand = { commands.append($0) }
        let now = fixedNow
        data.trackLoader = {
            WidgetData.Track(title: "Fixture Song", artist: "Fixture Artist", playing: true, app: "Spotify",
                             position: 10, duration: 120, readAt: now)
        }
        await data.refreshTrack(force: true, now: now)
        #expect(data.track?.title == "Fixture Song")
        data.playPause()
        #expect(data.track?.playing == false)
        #expect(commands == ["playpause"])
        data.stepTrack(to: false)
        data.stepTrack(to: true)
        #expect(commands == ["playpause", "previous", "next"])
        data.seek(to: 500, now: now)
        #expect(data.track?.position == 119.5)
        #expect(commands == ["playpause", "previous", "next", "seek:119.50"])

        data.trackLoader = {
            WidgetData.Track(title: "Second Song", artist: "Fixture Artist", playing: false, app: "Spotify")
        }
        await data.refreshTrack(now: now.addingTimeInterval(1))
        #expect(data.track?.title == "Fixture Song")
        await data.refreshTrack(now: now.addingTimeInterval(2))
        #expect(data.track?.title == "Second Song")

        let unread = WidgetData()
        await unread.refreshTrack(force: true, now: now)
        #expect(unread.track == nil)
    }

    @Test("placement persists per screen across a relaunch and adapts across window sizes")
    func placementAndAdaptation() throws {
        let (defaults, name) = try scratchDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let page = CGSize(width: 1440, height: 900)
        var clock = WidgetSpot(kind: .clock, look: "date")
        clock.x = 0.94
        clock.y = 0.1
        clock.align = "trailing"
        clock = clock.onGrid()
        var weather = WidgetSpot(kind: .weather)
        weather.x = 0.06
        weather.y = 0.8
        weather = weather.onGrid()

        let store = MyWidgets(defaults: defaults)
        store.replace(MyWidgets.Stored(
            boards: [WidgetScreen.widgets.rawValue: [clock], WidgetScreen.home.rawValue: [weather]],
            style: WidgetStyle(card: .solid, radius: 14, opacity: 0.5, accent: "accent"),
            pages: [WidgetScreen.widgets.rawValue: page, WidgetScreen.home.rawValue: page]
        ))

        let relaunched = MyWidgets(defaults: defaults)
        #expect(relaunched.widgets(.widgets) == [clock])
        #expect(relaunched.widgets(.home) == [weather])
        #expect(relaunched.style?.card == .solid)
        #expect(relaunched.stored.page(.widgets) == page)
        #expect(relaunched.stored.page(.home) == page)

        let smaller = CGSize(width: 1000, height: 700)
        let adapted = clock.adapted(from: page, to: smaller)
        #expect(adapted != clock)
        let box = WidgetEditSession.box(adapted, natural: WidgetView.estimate(adapted), in: smaller)
        #expect(box.minX >= -1)
        #expect(box.maxX <= smaller.width + 1)
        #expect(box.minY >= -1)
        #expect(box.maxY <= smaller.height + 1)
        #expect(box.maxX > smaller.width * 0.8)
        #expect(clock.adapted(from: page, to: page) == clock)
        #expect(WidgetSpot.adapted([clock], from: nil, to: smaller) == [clock])

        let wide = CGSize(width: 1920, height: 1080)
        let wideBox = WidgetEditSession.box(
            clock.adapted(from: page, to: wide),
            natural: WidgetView.estimate(clock),
            in: wide
        )
        #expect(wideBox.maxX <= wide.width + 1)
        #expect(wideBox.maxX > wide.width * 0.8)
    }

    @Test("grid maths, box limits and sanitising keep every widget on the page")
    func gridAndSanitising() throws {
        #expect(WidgetSpot.stepped(300, 150, 900) == 304)
        #expect(WidgetSpot.tiles(304) == "2")
        #expect(WidgetSpot.tiles(144) == "1")
        #expect(WidgetSpot.gridOrigin(CGSize(width: 1440, height: 900)) == CGPoint(x: 0, y: 10))
        #expect(WidgetSpot.snapEdge(100, origin: 0) == 88)

        let clock = WidgetSpot(kind: .clock, look: "date").onGrid()
        #expect(clock.isSized)
        #expect(clock.w == 304)
        #expect(clock.h == 144)
        #expect(clock.size == 1)

        let dateLimits = WidgetSpot.sizeLimits(.clock, "date")
        #expect(dateLimits.min == CGSize(width: 120, height: 90))
        #expect(dateLimits.max == CGSize(width: 720, height: 600))
        var huge = WidgetSpot(kind: .clock, look: "date")
        huge.w = 5_000
        huge.h = 5_000
        huge.clampBox()
        #expect(huge.w == 720)
        #expect(huge.h == 600)

        var messy = WidgetSpot(kind: .clock, look: "world")
        messy.x = 5
        messy.y = -2
        messy.size = 99
        messy.align = "sideways"
        messy.options = WidgetOptions(
            zones: ["America/New_York", "Not/AZone", "Asia/Tokyo", "Europe/Paris", "Europe/Rome", "Asia/Seoul"],
            target: "not-a-date",
            label: String(repeating: "x", count: 100),
            style: "world",
            metrics: ["cpu", "cpu", "bogus", "network"]
        )
        messy.style = WidgetStyle(radius: 400, opacity: -1, accent: "#12", text: "accent")
        let clean = messy.sanitised()
        #expect(clean.x == 1)
        #expect(clean.y == 0)
        #expect(clean.size == 1.6)
        #expect(clean.align == "leading")
        #expect(clean.options?.zones?.count == 4)
        #expect(clean.options?.zones?.contains("Not/AZone") == false)
        #expect(clean.options?.target == nil)
        #expect(clean.options?.label?.count == 40)
        #expect(clean.options?.metrics == ["cpu", "network"])
        #expect(clean.style?.radius == 40)
        #expect(clean.style?.opacity == 0)
        #expect(clean.style?.accent == nil)
        #expect(clean.style?.text == "accent")
        #expect(WidgetOptions.date("2026-12-20") != nil)
        #expect(WidgetOptions.date("2026-12-20T09:30") != nil)
        #expect(WidgetOptions.date("soon") == nil)
        #expect(WidgetStyle(card: .solid).merged(WidgetStyle(radius: 10)) == WidgetStyle(card: .solid, radius: 10))
    }
}
