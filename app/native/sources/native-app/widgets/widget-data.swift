// ───────────────────────────────────────────────────────────────
// MODULE: Widget Data
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Veil source: Sources/Veil/Widgets.swift lines 8-315
import Combine
import Foundation
import IOKit.ps

/// The in-app widget feed: today's meetings, the current track, weather and battery level. Live
/// sources fill it through `attach` and the injected loaders, while sample data feeds previews
/// and tests so no render reads the operator's calendar or machine.
@MainActor
final class WidgetData: ObservableObject {
    static let shared = WidgetData()

    struct Meeting: Identifiable, Equatable, Sendable {
        let id: String
        var title: String
        var start: Date
        var end: Date
        var joinURL: URL?
        var attendeeCount: Int
        var calendarName: String
        var notes: String?
        var people: [String]
    }

    struct Track: Equatable, Sendable {
        var title: String
        var artist: String
        var playing: Bool
        var app: String
        var artwork: URL? = nil
        var position: Double = 0
        var duration: Double = 0
        var url: URL? = nil
        var shuffling = false
        var album = ""
        var repeating = false
        var volume: Double = 0
        var readAt = Date()

        /// Where the song is now, estimated since the last poll.
        func position(at now: Date) -> Double {
            guard duration > 0 else { return 0 }
            return min(duration, position + (playing ? max(0, now.timeIntervalSince(readAt)) : 0))
        }
    }

    struct Weather: Equatable, Sendable {
        var city: String
        var temperature: Double
        var code: Int
        var sunrise: Date? = nil
        var sunset: Date? = nil
    }

    struct Battery: Equatable, Sendable {
        var level: Int
        var charging: Bool
    }

    @Published var today: [Meeting] = []
    @Published var track: Track?
    @Published var weather: Weather?
    @Published var battery: Battery?
    /// macOS refused the control of Spotify and Music at the last read.
    @Published var musicBlocked = false
    /// Dictations on each day of the current week, from the locale's first weekday to its last.
    /// Nil until the local history has been read.
    @Published var dictationDays: [Int]?
    var weeklyDictations: Int? { dictationDays.map { $0.reduce(0, +) } }
    @Published private(set) var usingSamples = false

    /// Why the weather tile has nothing to show. Each reason has words of its own and, where the person
    /// can act, a way out in the tile.
    enum WeatherGap: Equatable, Sendable {
        case noCity, lookupOff, reading, failed

        var text: String {
            switch self {
            case .noCity: return "No city yet"
            case .lookupOff: return "Weather lookup is off"
            case .reading: return "Reading the weather…"
            case .failed: return "Couldn’t read the weather"
            }
        }
    }

    @Published private(set) var weatherFailed = false
    /// A gap to draw in a picture. Nil works it out.
    var sampleWeatherGap: WeatherGap?

    /// The city for the weather widget and whether its lookup is allowed.
    static let cityKey = "weatherCity"
    static let weatherConsentKey = "weatherLookupAllowed"

    /// Injected sources for live reads and fixtures. No Veil service is contacted.
    var weatherLoader: ((String) async -> Weather?)?
    var trackLoader: (() async -> Track?)?
    var musicCommand: ((String) -> Void)?
    /// Opens the macOS settings that allow the control of the players.
    var openMusicSettings: (() -> Void)?

    private var batteryFetchedAt: Date?
    private var weatherFetchedAt: Date?
    private var trackFetchedAt: Date?

    // MARK: - 1. LIVE AND SAMPLE DATA

    /// Replaces today's meetings with the non-all-day events that fall on `now`'s day and that
    /// the operator has not declined. Emails never enter the feed, only display names.
    func attach(_ events: [UnifiedCalendarEvent], now: Date = Date(), calendar: Calendar = .current) {
        let todays = events
            .filter { calendar.isDate($0.startDate, inSameDayAs: now) && !$0.isAllDay && !$0.isDeclined }
            .sorted { $0.startDate < $1.startDate }
        today = todays.map { event in
            let attendeeNames = event.attendees.map(\.displayName).filter { !$0.isEmpty }
            let guestNames = event.guests.map(\.displayName).filter { !$0.isEmpty }
            let people = attendeeNames.isEmpty ? guestNames : attendeeNames
            let count = max(people.count, event.attendees.count, event.guests.count)
            return Meeting(
                id: event.id,
                title: event.title,
                start: event.startDate,
                end: event.endDate,
                joinURL: event.joinLink(),
                attendeeCount: count,
                calendarName: event.calendarName ?? "",
                notes: event.notes,
                people: people
            )
        }
    }

    /// Sample data for previews and the widget gallery. Every name and title is invented.
    func useSamples(now: Date = Date()) {
        usingSamples = true
        dictationDays = [1, 2, 3, 4, 2, 0, 0]
        let at = { (minutes: Double) in now.addingTimeInterval(minutes * 60) }
        today = [
            Meeting(id: "sample-1", title: "Daily standup", start: at(-180), end: at(-165),
                    joinURL: nil, attendeeCount: 6, calendarName: "Work", notes: nil, people: []),
            Meeting(id: "sample-2", title: "Design review", start: at(0.5), end: at(30.5),
                    joinURL: URL(string: "https://meet.example.com/abc-defg-hij"), attendeeCount: 5,
                    calendarName: "Work", notes: "Walk through the new onboarding flow\nDecide on the icon set",
                    people: ["Alex Reed", "Jordan Lee", "Casey Morgan", "Riley Chen", "Morgan Blake"]),
            Meeting(id: "sample-3", title: "Project sync", start: at(75), end: at(105),
                    joinURL: nil, attendeeCount: 2, calendarName: "Work", notes: nil, people: ["Alex Reed"]),
            Meeting(id: "sample-4", title: "Quarterly planning", start: at(150), end: at(210),
                    joinURL: nil, attendeeCount: 9, calendarName: "Work", notes: nil, people: []),
        ]
        track = Track(
            title: "Tidal Drift",
            artist: "Harbor Lights",
            playing: true,
            app: "Spotify",
            position: 94,
            duration: 480,
            album: "Ambient Examples",
            volume: 70,
            readAt: now
        )
        weather = Weather(city: "London", temperature: 14, code: 3, sunrise: at(-420), sunset: at(240))
        battery = Battery(level: 82, charging: false)
    }

    // MARK: - 2. BATTERY

    /// Reads the battery at most once a minute. Macs without one leave it nil, and sample data
    /// keeps its sample reading so previews stay the same on every run.
    func refreshBattery(now: Date = Date()) {
        guard !usingSamples else { return }
        if let at = batteryFetchedAt, now.timeIntervalSince(at) < 60 { return }
        batteryFetchedAt = now
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else {
            battery = nil
            return
        }
        for source in list {
            guard let description = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
                  description[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
                  let current = description[kIOPSCurrentCapacityKey] as? Int,
                  let maximum = description[kIOPSMaxCapacityKey] as? Int, maximum > 0 else { continue }
            battery = Battery(
                level: Int((Double(current) / Double(maximum) * 100).rounded()),
                charging: description[kIOPSIsChargingKey] as? Bool ?? false
            )
            return
        }
        battery = nil
    }

    // MARK: - 3. YOUR DAY

    /// The start of each day of the week `now` falls in.
    nonisolated static func weekDays(of now: Date, calendar: Calendar = .current) -> [Date] {
        guard let week = calendar.dateInterval(of: .weekOfYear, for: now) else { return [] }
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: week.start) }
    }

    /// The next meeting after `now`, skipping the one the overlay is showing.
    func nextUp(after now: Date, skipping current: String? = nil) -> Meeting? {
        today.first { $0.start > now && $0.id != current }
            ?? today.first { $0.end > now && $0.id != current && $0.start <= now }
    }

    /// What is left of a day: the meetings that run now, the next one, then the rest in order.
    struct Agenda: Equatable, Sendable {
        var running: [Meeting]
        var next: Meeting?
        var later: [Meeting]

        var count: Int { running.count + (next == nil ? 0 : 1) + later.count }
    }

    func agenda(at now: Date) -> Agenda {
        let left = today.filter { $0.end > now }
        let ahead = left.filter { $0.start > now }
        return Agenda(running: left.filter { $0.start <= now }, next: ahead.first, later: Array(ahead.dropFirst()))
    }

    // MARK: - 4. NOW PLAYING

    /// Reads the current track through the injected loader at most once every two seconds.
    func refreshTrack(force: Bool = false, now: Date = Date()) async {
        if !force, let at = trackFetchedAt, now.timeIntervalSince(at) < 2 { return }
        trackFetchedAt = now
        guard let trackLoader else {
            if !usingSamples { track = nil }
            return
        }
        track = await trackLoader()
    }

    func playPause() {
        guard var current = track else { return }
        current.playing.toggle()
        current.readAt = Date()
        track = current
        musicCommand?("playpause")
    }

    /// Asks the running player for the previous or next song. The track itself follows on the
    /// next read, so the tile never invents a song it has not seen.
    func stepTrack(to next: Bool) {
        guard track != nil else { return }
        musicCommand?(next ? "next" : "previous")
    }

    /// Jumps to `seconds` into the current song.
    func seek(to seconds: Double, now: Date = Date()) {
        guard var current = track, current.duration > 0 else { return }
        current.position = min(max(0, seconds), current.duration - 0.5)
        current.readAt = now
        track = current
        musicCommand?("seek:\(String(format: "%.2f", locale: Locale(identifier: "en_US_POSIX"), current.position))")
    }

    // MARK: - 5. WEATHER

    /// Why there is no weather, for a tile that has none.
    func weatherGap(city: String, lookupAllowed: Bool) -> WeatherGap {
        if let sampleWeatherGap { return sampleWeatherGap }
        if city.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return .noCity }
        if !lookupAllowed { return .lookupOff }
        return weatherFailed ? .failed : .reading
    }

    /// Reads the weather for the city in defaults at most once every half hour. Nothing leaves
    /// the Mac until the operator turns on the Open-Meteo lookup; the default loader sends only
    /// the typed city name to Open-Meteo. Tests inject a fixture loader.
    func refreshWeather(
        force: Bool = false,
        now: Date = Date(),
        defaults: UserDefaults = .standard,
        loader: ((String) async -> Weather?)? = nil
    ) async {
        let city = (defaults.string(forKey: Self.cityKey) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !city.isEmpty else {
            weather = nil
            return
        }
        guard defaults.bool(forKey: Self.weatherConsentKey) else {
            weather = nil
            return
        }
        if !force, let at = weatherFetchedAt, now.timeIntervalSince(at) < 1800, weather?.city == city { return }
        weatherFetchedAt = now
        weatherFailed = false
        let fetch: (String) async -> Weather? = loader ?? weatherLoader ?? { city in
            await Self.openMeteoWeather(city: city)
        }
        if let loaded = await fetch(city) {
            weather = loaded
        } else {
            weatherFailed = true
        }
    }

    static func openMeteoWeather(city: String) async -> Weather? {
        do {
            guard let geocodingURL = geocodingURL(city: city) else { return nil }
            let (geocodingData, _) = try await URLSession.shared.data(from: geocodingURL)
            guard let place = place(fromGeocoding: geocodingData, fallbackCity: city),
                  let forecastURL = forecastURL(latitude: place.latitude, longitude: place.longitude) else { return nil }
            let (forecastData, _) = try await URLSession.shared.data(from: forecastURL)
            return parseForecast(forecastData, city: place.name)
        } catch {
            return nil
        }
    }

    static func geocodingURL(city: String) -> URL? {
        var components = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")
        components?.queryItems = [
            URLQueryItem(name: "name", value: city),
            URLQueryItem(name: "count", value: "1"),
        ]
        return components?.url
    }

    static func forecastURL(latitude: Double, longitude: Double) -> URL? {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")
        components?.queryItems = [
            URLQueryItem(name: "latitude", value: "\(latitude)"),
            URLQueryItem(name: "longitude", value: "\(longitude)"),
            URLQueryItem(name: "current", value: "temperature_2m,weather_code"),
            URLQueryItem(name: "daily", value: "sunrise,sunset"),
            URLQueryItem(name: "timezone", value: "auto"),
            URLQueryItem(name: "forecast_days", value: "1"),
        ]
        return components?.url
    }

    static func place(fromGeocoding data: Data, fallbackCity: String) -> (name: String, latitude: Double, longitude: Double)? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let results = root["results"] as? [[String: Any]],
              let first = results.first,
              let latitude = first["latitude"] as? Double,
              let longitude = first["longitude"] as? Double else { return nil }
        let name = (first["name"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        return ((name?.isEmpty == false ? name : fallbackCity) ?? fallbackCity, latitude, longitude)
    }

    static func parseForecast(_ data: Data, city: String) -> Weather? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let current = root["current"] as? [String: Any],
              let temperature = current["temperature_2m"] as? Double else { return nil }
        let daily = root["daily"] as? [String: Any]
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm"
        if let zone = root["timezone"] as? String { formatter.timeZone = TimeZone(identifier: zone) }
        let sunrise = (daily?["sunrise"] as? [String])?.first.flatMap { formatter.date(from: $0) }
        let sunset = (daily?["sunset"] as? [String])?.first.flatMap { formatter.date(from: $0) }
        return Weather(
            city: city,
            temperature: temperature,
            code: current["weather_code"] as? Int ?? 0,
            sunrise: sunrise,
            sunset: sunset
        )
    }

    /// An SF Symbol name for a WMO weather code, translated on read by `TranscriberStoredIcon`.
    static func symbol(_ code: Int) -> String {
        switch code {
        case 0: return "sun.max.fill"
        case 1, 2: return "cloud.sun.fill"
        case 3: return "cloud.fill"
        case 45, 48: return "cloud.fog.fill"
        case 51...57: return "cloud.drizzle.fill"
        case 61...67, 80...82: return "cloud.rain.fill"
        case 71...77, 85, 86: return "cloud.snow.fill"
        case 95...99: return "cloud.bolt.rain.fill"
        default: return "cloud.fill"
        }
    }
}
