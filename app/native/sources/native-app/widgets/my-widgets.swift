// ───────────────────────────────────────────────────────────────
// MODULE: My Widgets
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Veil source: Sources/Veil/MyWidgets.swift lines 5-166
import Combine
import Foundation
import SwiftUI

// The placement model also draws on Sources/Veil/Scene.swift lines 193-532: the widget spot,
// per-kind options and shared widget style records, trimmed to the kinds this port ships.

// MARK: - 1. SCREENS

/// The two in-app surfaces that own a widget board, each with its own placement.
enum WidgetScreen: String, Codable, CaseIterable, Sendable {
    case widgets
    case home

    var label: String {
        switch self {
        case .widgets: return "Widgets"
        case .home: return "Up next"
        }
    }
}

// MARK: - 2. PLACEMENT STORE

/// The operator's own widgets: switching themes keeps them, and the store keeps one board per
/// screen plus the page each board was laid out on. Stored locally in UserDefaults.
@MainActor
final class MyWidgets: ObservableObject {
    static let shared = MyWidgets()
    static let key = "myWidgets"

    struct Stored: Codable, Equatable {
        var boards: [String: [WidgetSpot]] = [:]
        var style: WidgetStyle? = nil
        var pages: [String: CGSize]? = nil

        func widgets(_ screen: WidgetScreen) -> [WidgetSpot] { boards[screen.rawValue] ?? [] }
        func page(_ screen: WidgetScreen) -> CGSize? { pages?[screen.rawValue] }
    }

    /// Where boards nobody could read are kept when the person starts over.
    static let unreadableKey = "myWidgets.unreadable"

    @Published private(set) var stored: Stored
    /// The saved boards exist but cannot be read. Nothing is written over them until the person
    /// tries again or starts over.
    @Published private(set) var isUnreadable = false
    private let defaults: UserDefaults
    private let defaultPage: CGSize

    init(defaults: UserDefaults = .standard, defaultPage: CGSize = CGSize(width: 1440, height: 900)) {
        self.defaults = defaults
        self.defaultPage = defaultPage
        stored = Stored()
        read()
    }

    /// Reads the saved boards again, after they could not be read.
    func retry() {
        guard isUnreadable else { return }
        read()
    }

    /// Begins with empty boards. What could not be read moves aside and is not lost.
    func startOver() {
        guard isUnreadable else { return }
        if let data = defaults.data(forKey: Self.key) { defaults.set(data, forKey: Self.unreadableKey) }
        defaults.removeObject(forKey: Self.key)
        isUnreadable = false
        stored = Stored()
    }

    private func read() {
        var decoded = Stored()
        if let data = defaults.data(forKey: Self.key) {
            guard let value = try? JSONDecoder().decode(Stored.self, from: data) else {
                isUnreadable = true
                return
            }
            decoded = value
        }
        isUnreadable = false
        var normalized = Stored(boards: decoded.boards, style: decoded.style, pages: decoded.pages)
        var pages = normalized.pages ?? [:]
        for screen in WidgetScreen.allCases where normalized.boards[screen.rawValue] != nil && pages[screen.rawValue] == nil {
            pages[screen.rawValue] = defaultPage
        }
        if !pages.isEmpty { normalized.pages = pages }
        stored = normalized
        if normalized != decoded || (defaults.data(forKey: Self.key) == nil && !normalized.boards.isEmpty) {
            write()
        }
    }

    func widgets(_ screen: WidgetScreen) -> [WidgetSpot] { stored.widgets(screen) }
    var style: WidgetStyle? { stored.style }

    func save(_ new: Stored) {
        guard !isUnreadable, new != stored else { return }
        stored = new
        write()
    }

    /// Seeds a board directly, used by previews and tests.
    func replace(_ new: Stored) {
        stored = new
        write()
    }

    private func write() {
        guard let data = try? JSONEncoder().encode(stored) else { return }
        defaults.set(data, forKey: Self.key)
    }

    /// The look of widgets: the board's style merged over the current theme's style.
    static func look(_ implied: WidgetStyle?, mine: WidgetStyle?) -> WidgetStyle {
        (implied ?? WidgetStyle()).merged(mine)
    }
}

// MARK: - 3. WIDGET SPOT

/// One placed widget: its kind, position as fractions of the page, size, card look, alignment,
/// per-kind options and optional style override.
struct WidgetSpot: Codable, Equatable, Sendable {
    enum Kind: String, Codable, CaseIterable, Sendable {
        case clock
        case calendar
        case upNext
        case reminders
        case systemStats
        case dictation
        case weather
        case music
        case bluetooth

        /// Every kind can be added. Weather asks before it sends the city it is about anywhere.
        static var gallery: [Self] { allCases }

        var label: String {
            switch self {
            case .clock: return "Clock"
            case .calendar: return "Calendar"
            case .upNext: return "Up next"
            case .reminders: return "Reminders"
            case .systemStats: return "System"
            case .dictation: return "Dictation"
            case .weather: return "Weather"
            case .music: return "Music"
            case .bluetooth: return "Bluetooth audio"
            }
        }

        var symbol: String {
            switch self {
            case .clock: return "clock"
            case .calendar: return "calendar"
            case .upNext: return "video"
            case .reminders: return "checklist"
            case .systemStats: return "gauge.with.dots.needle.50percent"
            case .dictation: return "waveform"
            case .weather: return "cloud.sun"
            case .music: return "music.note"
            case .bluetooth: return "headphones"
            }
        }

        var blurb: String {
            switch self {
            case .clock: return "The time, the date, world clocks or the month."
            case .calendar: return "Today's meetings or getting ready for the next one."
            case .upNext: return "The next meeting or a countdown to the start."
            case .reminders: return "Today's reminders, to tick off."
            case .systemStats: return "Battery, CPU, memory and network."
            case .dictation: return "Recent dictations"
            case .weather: return "Your city's weather."
            case .music: return "What is playing, with play and pause."
            case .bluetooth: return "Paired headphones and speakers to connect."
            }
        }

        static let groups: [(String, [Kind])] = [
            ("Time and meetings", [.clock, .calendar, .upNext]),
            ("Day and media", [.reminders, .dictation, .weather, .music, .bluetooth]),
            ("System", [.systemStats]),
        ]
    }

    enum Card: String, Codable, CaseIterable, Sendable {
        case none
        case glass
        case solid

        var label: String {
            switch self {
            case .none: return "None"
            case .glass: return "Glass"
            case .solid: return "Solid"
            }
        }
    }

    var kind = Kind.clock
    var x: Double = 0.06
    var y: Double = 0.08
    /// The zoom from before widgets could be resized. Still applied to widgets with no box.
    var size: Double = 1
    /// The widget's box in points. Nil lays the widget out at its natural size.
    var w: Double? = nil
    var h: Double? = nil
    var card: Card? = nil
    /// Leading, centre or trailing text, for widgets near an edge.
    var align = "leading"
    var options: WidgetOptions? = nil
    var style: WidgetStyle? = nil

    init(kind: Kind = .clock, x: Double = 0.06, y: Double = 0.08) {
        self.kind = kind
        self.x = x
        self.y = y
    }

    init(kind: Kind, look: String?, x: Double = 0.06, y: Double = 0.08) {
        self.init(kind: kind, x: x, y: y)
        if let look { options = WidgetOptions(style: look) }
    }

    /// What its tile calls it, for sentences about this one widget.
    var tileName: String {
        switch (kind, look) {
        case (.clock, "date"): return "Date"
        case (.clock, "world"): return "World clocks"
        case (.clock, "month"): return "Month"
        case (.calendar, "prep"): return "Get ready"
        default: return kind.label
        }
    }

    /// Whether the widget has a box of its own.
    var isSized: Bool { w != nil && h != nil }

    /// Its look: the style it is set to, or its kind's first.
    var look: String { options?.style ?? WidgetOptions.styles(for: kind).first ?? "" }

    /// The smallest and largest box this kind and look lay out in, in points.
    static func sizeLimits(_ kind: Kind, _ look: String) -> (min: CGSize, max: CGSize) {
        func box(_ minW: Double, _ minH: Double, _ maxW: Double, _ maxH: Double) -> (min: CGSize, max: CGSize) {
            (CGSize(width: minW, height: minH), CGSize(width: maxW, height: maxH))
        }
        switch (kind, look) {
        case (.clock, "date"): return box(120, 90, 720, 600)
        case (.clock, "world"): return box(200, 70, 900, 600)
        case (.clock, "month"): return box(200, 190, 900, 800)
        case (.clock, _): return box(150, 64, 900, 500)
        case (.calendar, _): return box(220, 110, 720, 900)
        case (.upNext, _): return box(200, 76, 800, 450)
        case (.reminders, _): return box(220, 110, 720, 900)
        case (.systemStats, _): return box(200, 80, 900, 700)
        case (.dictation, _), (.weather, _): return box(170, 64, 720, 450)
        case (.music, "compact"): return box(240, 64, 720, 140)
        case (.music, _): return box(300, 88, 1000, 500)
        case (.bluetooth, _): return box(200, 110, 720, 900)
        }
    }

    /// The box clamped to what this kind lays out, with the zoom reset to 1.
    mutating func clampBox() {
        guard let boxW = w, let boxH = h, boxW.isFinite, boxH.isFinite else {
            w = nil
            h = nil
            return
        }
        let limits = Self.sizeLimits(kind, look)
        w = min(max(boxW, limits.min.width), limits.max.width)
        h = min(max(boxH, limits.min.height), limits.max.height)
        size = 1
    }

    /// Position and options clamped to finite values and the page.
    func sanitised() -> WidgetSpot {
        var spot = self
        spot.x = x.isFinite ? min(max(x, 0), 1) : 0.06
        spot.y = y.isFinite ? min(max(y, 0), 1) : 0.08
        spot.size = size.isFinite ? min(max(size, 0.6), 1.6) : 1
        if align != "leading" && align != "center" && align != "trailing" { spot.align = "leading" }
        spot.options = options?.sanitised()
        spot.style = style?.sanitised()
        spot.clampBox()
        if !(spot.w != nil && spot.h != nil) { spot.w = nil; spot.h = nil }
        return spot
    }
}

// MARK: - 4. WIDGET OPTIONS

/// Per-kind widget settings. Each kind reads only the ones it uses.
struct WidgetOptions: Codable, Equatable, Sendable {
    /// clock (world): time zone ids, up to four.
    var zones: [String]? = nil
    /// upNext (countdown): "yyyy-MM-dd" or "yyyy-MM-ddTHH:mm". Nil counts to the next meeting.
    var target: String? = nil
    /// A short label for the kind, such as a countdown caption or a custom music caption.
    var label: String? = nil
    /// The kind's look, one of `styles(for:)`. Nil is the first.
    var style: String? = nil
    /// clock: 24-hour time.
    var hours24: Bool? = nil
    /// systemStats: what to show, from "battery", "cpu", "memory", "network". Nil is the battery.
    var metrics: [String]? = nil
    /// reminders: the name of one reminders list. Nil shows what is due today from every list.
    var list: String? = nil

    /// The cities of a World clock nobody has chosen any for.
    static let defaultZones = ["America/New_York", "Asia/Tokyo"]
    static let allMetrics = ["battery", "cpu", "memory", "network"]

    /// A system row's name, for the editor. It reads as the row itself does.
    static func metricLabel(_ metric: String) -> String {
        metric == "cpu" ? "CPU" : metric.capitalized
    }

    /// The looks each kind has, the first being the default.
    static func styles(for kind: WidgetSpot.Kind) -> [String] {
        switch kind {
        case .clock: return ["clock", "date", "world", "month"]
        case .calendar: return ["list", "prep"]
        case .upNext: return ["next", "countdown"]
        case .music: return ["bar", "compact"]
        default: return []
        }
    }

    /// A look's name, for the editor.
    static func styleLabel(_ style: String) -> String {
        switch style {
        case "clock": return "Clock"
        case "date": return "Date"
        case "world": return "World"
        case "month": return "Month"
        case "list": return "Today"
        case "prep": return "Get ready"
        case "next": return "Next up"
        case "countdown": return "Countdown"
        case "bar": return "Bar"
        case "compact": return "Compact"
        default: return style.capitalized
        }
    }

    func sanitised() -> WidgetOptions {
        var result = self
        if let zones {
            let valid = zones.filter { TimeZone(identifier: $0) != nil }
            result.zones = Array(valid.prefix(4))
        }
        result.label = label.map { String($0.prefix(40)) }
        if let target, WidgetOptions.date(target) == nil { result.target = nil }
        result.style = style.map { String($0.prefix(20)) }
        if let metrics {
            var seen = Set<String>()
            let valid = metrics.filter { Self.allMetrics.contains($0) && seen.insert($0).inserted }
            result.metrics = valid.isEmpty ? nil : valid
        }
        result.list = list.map { String($0.prefix(80)) }
        if let zones = result.zones, zones.isEmpty { result.zones = nil }
        return result
    }

    /// The stored form of a day and time to count down to.
    static func target(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm"
        return formatter.string(from: date)
    }

    /// Reads "yyyy-MM-dd" or "yyyy-MM-ddTHH:mm" in local time.
    static func date(_ value: String) -> Date? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        for format in ["yyyy-MM-dd'T'HH:mm", "yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd"] {
            formatter.dateFormat = format
            if let date = formatter.date(from: value) { return date }
        }
        return nil
    }
}

// MARK: - 5. WIDGET STYLE

/// How widgets look: set once for a board, and per widget to override. Chrome maps these
/// values onto the design system roles and card styles rather than raw theme colours.
struct WidgetStyle: Codable, Equatable, Sendable {
    var card: WidgetSpot.Card? = nil
    /// Corner radius, 0...40, kept for stored data. Chrome uses the design system corners.
    var radius: Double? = nil
    /// How solid the card is, 0...1.
    var opacity: Double? = nil
    var font: FontChoice? = nil
    /// Highlight token name, or a hex colour, kept for stored data.
    var accent: String? = nil
    /// Text token name, or a hex colour, kept for stored data.
    var text: String? = nil

    /// This style with another's set fields on top.
    func merged(_ over: WidgetStyle?) -> WidgetStyle {
        guard let over else { return self }
        return WidgetStyle(
            card: over.card ?? card,
            radius: over.radius ?? radius,
            opacity: over.opacity ?? opacity,
            font: over.font ?? font,
            accent: over.accent ?? accent,
            text: over.text ?? text
        )
    }

    func sanitised() -> WidgetStyle {
        var result = self
        func clamp(_ value: Double, _ low: Double, _ high: Double) -> Double {
            value.isFinite ? min(max(value, low), high) : low
        }
        result.radius = result.radius.map { clamp($0, 0, 40) }
        result.opacity = result.opacity.map { clamp($0, 0, 1) }
        let named = ["accent", "text", "color1", "color2", "accentText"]
        func valid(_ colour: String?) -> String? {
            guard let colour else { return nil }
            return named.contains(colour) || colour.range(of: #"^#[0-9a-fA-F]{6}$"#, options: .regularExpression) != nil ? colour : nil
        }
        result.accent = valid(result.accent)
        result.text = valid(result.text)
        return result
    }
}

// MARK: - 6. WIDGET GRID

/// Widgets sit on one grid of half tiles with a gutter, centred on the page, so their edges
/// line up. A widget is a whole number of steps wide and tall, less the gutter.
extension WidgetSpot {
    /// Half a tile, in points.
    static let step: Double = 80
    /// The space between neighbouring widgets.
    static let gutter: Double = 16
    /// Every new and never resized widget starts this many steps wide.
    static let startSteps: Double = 4

    /// A length in whole steps less the gutter, as near `value` as the bounds allow.
    static func stepped(_ value: Double, _ low: Double, _ high: Double) -> Double {
        let fewest = max(1, ((low + gutter) / step).rounded(.up))
        let most = max(fewest, ((high + gutter) / step).rounded(.down))
        let count = min(max(((value + gutter) / step).rounded(), fewest), most)
        return count * step - gutter
    }

    /// How many tiles a length is ("1.5"), for the editor's size label.
    static func tiles(_ length: Double) -> String {
        let count = (length + gutter) / (step * 2)
        return count == count.rounded() ? String(Int(count)) : String(format: "%.1f", count)
    }

    /// Where the grid lines start on a page, centred so both margins match.
    static func gridOrigin(_ page: CGSize) -> CGPoint {
        CGPoint(
            x: page.width.truncatingRemainder(dividingBy: step) / 2,
            y: page.height.truncatingRemainder(dividingBy: step) / 2
        )
    }

    /// A widget's leading or top edge snapped half a gutter inside the nearest grid line.
    static func snapEdge(_ value: Double, origin: Double) -> Double {
        ((value - gutter / 2 - origin) / step).rounded() * step + origin + gutter / 2
    }

    /// This widget laid out on a page of `from`, shown on a page of `to`: it keeps its distance
    /// from the edge or middle it is nearest, across and down, and snaps onto the new page's
    /// grid. On the page it was laid out on it stays exactly where it is.
    @MainActor
    func adapted(from: CGSize, to: CGSize) -> WidgetSpot {
        guard from.width > 0, from.height > 0, to.width > 0, to.height > 0,
              abs(from.width - to.width) >= 1 || abs(from.height - to.height) >= 1 else { return self }
        let old = WidgetEditSession.box(self, natural: WidgetView.estimate(self), in: from)
        /// -1 holds the near edge, 1 the far edge, 0 the middle.
        func moved(_ low: Double, _ extent: Double, _ limit: Double, _ anchor: Int) -> Double {
            anchor < 0 ? low : anchor > 0 ? limit - (extent - low) : limit / 2 + (low - extent / 2)
        }
        let middle = old.midY / from.height
        let down = middle < 0.36 ? -1 : middle > 0.64 ? 1 : 0
        let across = align == "trailing" ? 1 : align == "center" ? 0 : -1
        let box = CGRect(
            x: moved(old.minX, from.width, to.width, across),
            y: moved(old.minY, from.height, to.height, down),
            width: old.width,
            height: old.height
        )
        return WidgetEditSession.spot(self, box: box, in: to)
    }

    /// A board laid out on `from` (nil means this page) shown on a page of `to`.
    @MainActor
    static func adapted(_ spots: [WidgetSpot], from: CGSize?, to: CGSize) -> [WidgetSpot] {
        guard let from else { return spots }
        return spots.map { $0.adapted(from: from, to: to) }
    }

    /// The same widget with a box on the grid. One never resized gets the starting width and
    /// its natural height rounded up to a step; a resized one keeps its size snapped to steps.
    @MainActor
    func onGrid() -> WidgetSpot {
        var spot = self
        let limits = Self.sizeLimits(kind, look)
        let natural = WidgetView.natural(self)
        let width = self.w ?? Self.startSteps * Self.step - Self.gutter
        let height = self.h ?? ((natural.height * size + Self.gutter) / Self.step).rounded(.up) * Self.step - Self.gutter
        spot.w = Self.stepped(width, limits.min.width, limits.max.width)
        spot.h = Self.stepped(height, limits.min.height, limits.max.height)
        spot.size = 1
        return spot
    }
}
