// ───────────────────────────────────────────────────────────────
// MODULE: Widget Kinds
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Veil source: Sources/Veil/WidgetKinds.swift lines 7-741
import AppKit
import Combine
import Darwin
import EventKit
import Foundation
import SwiftUI

// The reminders source also draws on Sources/Veil/RemindersSource.swift lines 9-190, its tick box on
// Sources/Veil/Board/NoteCard.swift lines 116-136 and the system stats sampler on
// Sources/Veil/SystemStats.swift lines 8-269. Widget chrome stays on the
// design system roles and shared components rather than a styling copy of Veil.

// MARK: - 1. METRICS

/// Local sizes of the widget kinds, kept in one place so every length follows the zoom.
enum WidgetMetrics {
    static var cardPadding: CGFloat { TranscriberTheme.spacing16 }
    static var headerHeight: CGFloat { rem(16) }
    static var headerGlyph: CGFloat { rem(14) }
    static var headerGap: CGFloat { TranscriberTheme.spacing8 }
    static var rowSpacing: CGFloat { TranscriberTheme.spacing6 }
    static var tightSpacing: CGFloat { TranscriberTheme.spacing4 }
    /// The time and the countdown, as the approved board draws them.
    static var figureDigits: CGFloat { rem(24) }
    /// The battery, the temperature and the dictation count.
    static var valueDigits: CGFloat { rem(20) }
    static var dayDigits: CGFloat { rem(28) }
    static var zoneDigits: CGFloat { rem(18) }
    static var systemIcon: CGFloat { rem(16) }
    static var sparklineWidth: CGFloat { rem(64) }
    /// The narrowest a curve gets when the reading beside it needs the room.
    static var sparklineLeast: CGFloat { rem(24) }
    static var sparklineHeight: CGFloat { rem(22) }
    static var denseSparklineHeight: CGFloat { rem(12) }
    static var monthCellWidth: CGFloat { rem(24) }
    static var monthCellHeight: CGFloat { rem(18) }
    static var monthRowGap: CGFloat { rem(2) }
    /// The widest a day's column grows, so a wide tile keeps the month together.
    static var monthColumn: CGFloat { rem(28) }
    static var progressHeight: CGFloat { rem(3) }
    static var tickHeight: CGFloat { rem(8) }
    static var tickGap: CGFloat { rem(2) }
    static var weekCell: CGFloat { rem(18) }
    static var barWidth: CGFloat { rem(7) }
    static var barGap: CGFloat { rem(5) }
    static var barsHeight: CGFloat { rem(38) }
    static var barMinHeight: CGFloat { rem(3) }
    /// The line of weekday letters under the bars.
    static var weekdayLine: CGFloat { rem(14) }
    /// The gap over the bars and under them, small so a low tile keeps both its bars and letters.
    static var chartGap: CGFloat { TranscriberTheme.spacing2 }
    /// The least height of bars that still tells today from the other days.
    static var barsLeast: CGFloat { rem(24) }
    /// The count over its words. A tile lower than this sets both on one line.
    static var figureStack: CGFloat { rem(44) }
    /// Half the height of the label over the pointed bar.
    static var tooltipHalf: CGFloat { rem(12) }
    /// Under this width the bars stand under the count instead of beside it.
    static var sideBySideBars: CGFloat { rem(200) }
    /// The column of times beside the meetings, so their titles share a left edge.
    static var timeColumn: CGFloat { rem(32) }
    static var artwork: CGFloat { rem(36) }
    /// How far a title and artist on one line shrink before the end of the line is cut.
    static let joinedLineLeastScale: CGFloat = 0.85
    /// Where the tooltip of the bars stands under their top: over the weekday letters, clear of the
    /// tile's name and its count, and never further under the chart than the tile's padding.
    static func tooltipTop(bars: CGFloat, chart: CGFloat) -> CGFloat {
        min(bars + TranscriberTheme.spacing14, chart + cardPadding - tooltipHalf)
    }
    /// How far an arrow key moves the song, in seconds.
    static let seekStep: Double = 5
    /// The tick box of a reminder, the tick inside it and how far its click reaches past its edge.
    static var tickBox: CGFloat { TranscriberTheme.glyphSmall }
    static var tickGlyph: CGFloat { rem(10) }
    static var tickReach: CGFloat { TranscriberTheme.spacing4 }
    static var selectionRing: CGFloat { rem(2) }
    static var ringGap: CGFloat { rem(4) }
    /// The dashes of the ring that follows the keyboard, so it never reads as the selected widget.
    static var keyboardDash: [CGFloat] { [rem(6), rem(4)] }
    /// The box a widget's contents are designed for. A smaller tile draws them smaller, down to
    /// the least scale, rather than cutting them off. A list in it drops rows and keeps its type.
    static let designBox = CGSize(width: 168, height: 112)
    static let leastScale: CGFloat = 0.5
}

// MARK: - 2. FORMATTING

enum WidgetDateFormatting {
    static func time(_ date: Date, zone: TimeZone? = nil, hours24: Bool? = nil) -> String {
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.timeZone = zone ?? .current
        if let hours24 {
            formatter.dateFormat = hours24 ? "HH:mm" : "h:mm a"
        } else {
            formatter.timeStyle = .short
            formatter.dateStyle = .none
        }
        return formatter.string(from: date)
    }

    static func range(_ start: Date, _ end: Date) -> String {
        "\(time(start)) to \(time(end))"
    }

    static func day(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }

    static func month(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.setLocalizedDateFormatFromTemplate("MMMMYYYY")
        return formatter.string(from: date)
    }

    static func weekday(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.setLocalizedDateFormatFromTemplate("EEEE")
        return formatter.string(from: date)
    }

    static func monthDay(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.setLocalizedDateFormatFromTemplate("dMMMMYYYY")
        return formatter.string(from: date)
    }

    /// "Mon, 21 December" in the reader's own order.
    static func shortDay(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.setLocalizedDateFormatFromTemplate("EEEdMMMM")
        return formatter.string(from: date)
    }

    /// Whether the reader's region writes the time on a 24-hour clock.
    static var regionUses24Hours: Bool {
        !(DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: .current) ?? "").contains("a")
    }

    /// "In 7 minutes", for the wait before a meeting.
    static func wait(_ interval: TimeInterval) -> String {
        let minutes = Int((max(0, interval) / 60).rounded(.up))
        if minutes < 1 { return "Starting now" }
        if minutes < 60 { return "In \(minutes) minute\(minutes == 1 ? "" : "s")" }
        return "In \(duration(interval))"
    }

    static func clock(_ seconds: TimeInterval) -> String {
        let total = Int(max(0, seconds))
        if total >= 86400 { return "\(total / 86400)d \(total / 3600 % 24)h" }
        if total >= 3600 { return String(format: "%d:%02d:%02d", total / 3600, total / 60 % 60, total % 60) }
        return String(format: "%02d:%02d", total / 60, total % 60)
    }

    static func duration(_ interval: TimeInterval) -> String {
        let minutes = Int(max(0, interval) / 60)
        return minutes >= 60 ? "\(minutes / 60)h \(minutes % 60)m" : "\(minutes)m"
    }
}

// MARK: - 3. REMINDERS SOURCE

/// Today's reminders for the Reminders widget, and ticking them off. Access is asked only when
/// the operator presses Allow, never on init, so previews and tests show sample reminders.
@MainActor
final class WidgetRemindersSource: ObservableObject {
    static let shared = WidgetRemindersSource()

    struct Item: Identifiable, Equatable, Sendable {
        let id: String
        let title: String
        let due: Date?
        let list: String
        var done = false
    }

    enum Access: Equatable, Sendable {
        case unknown, allowed, denied
    }

    @Published var items: [Item] = []
    /// Loaded reminders per list filter, so two reminders widgets can show different lists.
    @Published private(set) var itemsByList: [String: [Item]] = [:]
    @Published var access: Access = .unknown
    @Published var lists: [String] = []

    private struct Watcher {
        let token: UUID
        let list: String?
    }

    private lazy var store = EKEventStore()
    private var watching = false
    private var observer: NSObjectProtocol?
    private var watchers: [Watcher] = []

    init(access: Access? = nil) {
        if let access {
            self.access = access
        } else {
            readAccess()
        }
    }

    static func samples(now: Date = Date()) -> [Item] {
        [
            Item(id: "sample-1", title: "Send the design review notes", due: now.addingTimeInterval(3600), list: "Work"),
            Item(id: "sample-2", title: "Book a room for Thursday", due: now.addingTimeInterval(-1800), list: "Work"),
            Item(id: "sample-3", title: "Reply to Alex", due: nil, list: "Work"),
            Item(id: "sample-4", title: "Pick up oat milk", due: now.addingTimeInterval(5 * 3600), list: "Home"),
        ]
    }

    private func readAccess() {
        switch EKEventStore.authorizationStatus(for: .reminder) {
        case .fullAccess, .authorized: access = .allowed
        case .denied, .restricted, .writeOnly: access = .denied
        default: access = .unknown
        }
    }

    /// Asks for access. Only called from the operator's Allow button.
    func requestAccess() {
        guard access == .unknown else { return }
        store.requestFullAccessToReminders { [weak self] granted, _ in
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    self?.access = granted ? .allowed : .denied
                    if granted {
                        self?.loadLists()
                        self?.reload()
                    }
                }
            }
        }
    }

    private static func key(_ list: String?) -> String { list ?? "" }

    var watcherCount: Int { watchers.count }
    var activeLists: [String?] { watchers.map(\.list) }

    /// Starts watching a reminder list and returns the watcher token this view stops by.
    @discardableResult
    func start(list: String?) -> UUID {
        let token = UUID()
        watchers.append(Watcher(token: token, list: list))
        guard access == .allowed else { return token }
        if !watching {
            watching = true
            observer = NotificationCenter.default.addObserver(forName: .EKEventStoreChanged, object: store, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.reload() }
            }
        }
        reload(list: list)
        return token
    }

    func stop(_ token: UUID) {
        watchers.removeAll { $0.token == token }
        guard watchers.isEmpty else { return }
        stopWatching()
    }

    /// Stops the most recently started watcher, for callers that do not keep a token.
    func stop() {
        guard let last = watchers.last else { return }
        stop(last.token)
    }

    private func stopWatching() {
        if let observer { NotificationCenter.default.removeObserver(observer) }
        observer = nil
        watching = false
    }

    func loadLists() {
        guard access == .allowed else { return }
        lists = store.calendars(for: .reminder).map(\.title).sorted()
    }

    /// Reloads every watched list once, without letting one list overwrite another.
    func reload() {
        guard access == .allowed, !watchers.isEmpty else { return }
        var seen = Set<String>()
        for watcher in watchers where seen.insert(Self.key(watcher.list)).inserted {
            reload(list: watcher.list)
        }
    }

    private func reload(list: String?) {
        guard access == .allowed, watchers.contains(where: { $0.list == list }) else { return }
        let calendars = store.calendars(for: .reminder).filter { list == nil || $0.title == list }
        guard !calendars.isEmpty else {
            apply([], for: list)
            return
        }
        let end = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: Date()))
        let predicate = store.predicateForIncompleteReminders(
            withDueDateStarting: nil,
            ending: list == nil ? end : nil,
            calendars: calendars
        )
        let filter = list
        store.fetchReminders(matching: predicate) { [weak self] found in
            let fetched = (found ?? [])
                .map { reminder in
                    Item(
                        id: reminder.calendarItemIdentifier,
                        title: reminder.title ?? "Reminder",
                        due: reminder.dueDateComponents.flatMap { Calendar.current.date(from: $0) },
                        list: reminder.calendar.title
                    )
                }
                .filter { filter != nil || $0.due != nil }
                .sorted { ($0.due ?? .distantFuture) < ($1.due ?? .distantFuture) }
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    self?.apply(fetched, for: list)
                }
            }
        }
    }

    /// The reminders currently shown for one list filter.
    func items(for list: String?) -> [Item] {
        if let stored = itemsByList[Self.key(list)] { return stored }
        return list == nil ? items : []
    }

    /// Merges a fetched list result with any reminders ticked off a moment ago.
    func apply(_ fetched: [Item], for list: String?) {
        let ticked = items(for: list).filter(\.done)
        let merged = ticked + fetched.filter { item in !ticked.contains { $0.id == item.id } }
        itemsByList[Self.key(list)] = merged
        if list == nil { items = merged }
    }

    func complete(_ item: Item) {
        guard access == .allowed, let reminder = store.calendarItem(withIdentifier: item.id) as? EKReminder else { return }
        for key in Array(itemsByList.keys) {
            guard var list = itemsByList[key], let index = list.firstIndex(where: { $0.id == item.id }) else { continue }
            list[index].done = true
            itemsByList[key] = list
            if key.isEmpty { items = list }
        }
        if let index = items.firstIndex(where: { $0.id == item.id }) { items[index].done = true }
        reminder.isCompleted = true
        try? store.save(reminder, commit: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
            MainActor.assumeIsolated {
                guard let self else { return }
                for key in Array(self.itemsByList.keys) {
                    self.itemsByList[key]?.removeAll { $0.id == item.id && $0.done }
                }
                self.items.removeAll { $0.id == item.id && $0.done }
            }
        }
    }

    static func openSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Reminders") {
            NSWorkspace.shared.open(url)
        }
    }
}

// MARK: - 4. SYSTEM STATS SOURCE

/// CPU, memory and network for the system widget. Samples every two seconds and only while a
/// system widget that shows them is on screen; `start` and `stop` count the watchers.
@MainActor
final class WidgetSystemStats: ObservableObject {
    static let shared = WidgetSystemStats()
    static let length = 30

    /// 0...1, oldest first.
    @Published private(set) var cpu: [Double] = []
    /// 0...1 of physical memory in use.
    @Published private(set) var memory: [Double] = []
    /// Bytes a second, in and out.
    @Published private(set) var down: [Double] = []
    @Published private(set) var up: [Double] = []

    private var watchers = 0
    private var timer: Timer?
    private var lastTicks: (busy: UInt64, total: UInt64)?
    private var lastBytes: (down: UInt64, up: UInt64, at: Date)?

    var watcherCount: Int { watchers }
    var isSampling: Bool { timer != nil }

    func start() {
        watchers += 1
        guard timer == nil else { return }
        sample()
        let timer = Timer(timeInterval: 2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.sample() }
        }
        timer.tolerance = 0.5
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stop() {
        watchers = max(0, watchers - 1)
        guard watchers == 0 else { return }
        timer?.invalidate()
        timer = nil
        lastTicks = nil
        lastBytes = nil
    }

    private func push(_ value: Double, to list: inout [Double]) {
        list.append(value)
        if list.count > Self.length { list.removeFirst(list.count - Self.length) }
    }

    private func sample() {
        if let ticks = Self.cpuTicks() {
            if let last = lastTicks, ticks.total > last.total {
                push(Double(ticks.busy &- last.busy) / Double(ticks.total - last.total), to: &cpu)
            }
            lastTicks = ticks
        }
        if let used = Self.memoryUsed() { push(used, to: &memory) }
        if let bytes = Self.networkBytes() {
            let now = Date()
            if let last = lastBytes {
                let interval = max(0.5, now.timeIntervalSince(last.at))
                if bytes.down >= last.down, bytes.up >= last.up {
                    push(Double(bytes.down - last.down) / interval, to: &down)
                    push(Double(bytes.up - last.up) / interval, to: &up)
                }
            }
            lastBytes = (bytes.down, bytes.up, now)
        }
    }

    static func cpuTicks() -> (busy: UInt64, total: UInt64)? {
        var info = host_cpu_load_info()
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info_data_t>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        let user = UInt64(info.cpu_ticks.0)
        let system = UInt64(info.cpu_ticks.1)
        let idle = UInt64(info.cpu_ticks.2)
        let nice = UInt64(info.cpu_ticks.3)
        return (user + system + nice, user + system + nice + idle)
    }

    /// Active, wired and compressed memory as a share of all of it.
    static func memoryUsed() -> Double? {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &stats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        let page = Double(vm_kernel_page_size)
        let used = Double(UInt64(stats.active_count) + UInt64(stats.wire_count) + UInt64(stats.compressor_page_count)) * page
        let total = Double(ProcessInfo.processInfo.physicalMemory)
        return total > 0 ? min(1, used / total) : nil
    }

    /// Bytes in and out since boot, over every interface but loopback.
    static func networkBytes() -> (down: UInt64, up: UInt64)? {
        var list: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&list) == 0, let first = list else { return nil }
        defer { freeifaddrs(list) }
        var down: UInt64 = 0
        var up: UInt64 = 0
        for pointer in sequence(first: first, next: { $0.pointee.ifa_next }) {
            let address = pointer.pointee
            guard let addr = address.ifa_addr, addr.pointee.sa_family == UInt8(AF_LINK),
                  let data = address.ifa_data, !String(cString: address.ifa_name).hasPrefix("lo") else { continue }
            let interface = data.assumingMemoryBound(to: if_data.self).pointee
            down += UInt64(interface.ifi_ibytes)
            up += UInt64(interface.ifi_obytes)
        }
        return (down, up)
    }

    static func rate(_ bytes: Double) -> String {
        switch bytes {
        case ..<1_000: return "\(Int(bytes)) B/s"
        case ..<1_000_000: return "\(Int(bytes / 1_000)) KB/s"
        default: return String(format: "%.1f MB/s", bytes / 1_000_000)
        }
    }

    /// The network speeds as the row shows them, and as VoiceOver reads them.
    static func network(down: [Double], up: [Double]) -> (shown: [String], spoken: String) {
        guard let down = down.last.map(rate) else { return (["-"], "-") }
        let up = up.last.map(rate) ?? "-"
        return (["\u{2193} \(down)", "\u{2191} \(up)"], "Download \(down), Upload \(up)")
    }

    /// Made-up readings for previews and the gallery.
    static let sampleCPU: [Double] = wave(0.18, 0.12, 0.55)
    static let sampleMemory: [Double] = wave(0.62, 0.02, 0.3)
    static let sampleDown: [Double] = wave(500_000, 300_000, 0.8)
    static let sampleUp: [Double] = wave(70_000, 40_000, 0.6)

    private static func wave(_ base: Double, _ amplitude: Double, _ frequency: Double) -> [Double] {
        (0..<length).map { index in
            let t = Double(index)
            return base + amplitude * sin(t * frequency) + amplitude * 0.5 * sin(t * frequency * 3.1)
        }
    }
}

// MARK: - 5. WIDGET VIEW

/// What the board tells its widgets: whether the calendar can be read, how to review it, where
/// their settings are, and whether the tile under the pointer shows its grip.
struct WidgetTileContext {
    var calendarAllowed = true
    var onReviewCalendar: (() -> Void)? = nil
    /// Opens the editor, where a tile's own settings are. Nil on the editor's board, which is there.
    var onEdit: (() -> Void)? = nil
    var showsGrip = false
    /// On the editor's board a click selects the tile, so its own controls do nothing.
    var isEditing = false
}

private struct WidgetTileContextKey: EnvironmentKey {
    static var defaultValue: WidgetTileContext { WidgetTileContext() }
}

extension EnvironmentValues {
    var widgetTile: WidgetTileContext {
        get { self[WidgetTileContextKey.self] }
        set { self[WidgetTileContextKey.self] = newValue }
    }
}

/// One widget: its card and its content, on the design system roles and shared controls.
@MainActor
struct WidgetView: View {
    let spot: WidgetSpot
    @ObservedObject private var data: WidgetData
    @ObservedObject private var reminders: WidgetRemindersSource
    @ObservedObject private var stats: WidgetSystemStats
    @ObservedObject private var bluetooth: BluetoothAudio
    let style: WidgetStyle
    let live: Bool
    let now: Date
    /// The size to draw at when a board lays the widget out itself. Nil uses its own box.
    let box: CGSize?
    /// The tile under the pointer or chosen for editing takes the selected surface.
    let highlighted: Bool
    @State private var startedStats = false
    @Environment(\.widgetTile) private var tile

    init(
        spot: WidgetSpot,
        data: WidgetData? = nil,
        reminders: WidgetRemindersSource? = nil,
        stats: WidgetSystemStats? = nil,
        bluetooth: BluetoothAudio? = nil,
        style: WidgetStyle = WidgetStyle(),
        live: Bool = true,
        now: Date = Date(),
        box: CGSize? = nil,
        highlighted: Bool = false
    ) {
        self.box = box
        self.highlighted = highlighted
        self.spot = spot
        self._data = ObservedObject(wrappedValue: data ?? WidgetData.shared)
        self._reminders = ObservedObject(wrappedValue: reminders ?? WidgetRemindersSource.shared)
        self._stats = ObservedObject(wrappedValue: stats ?? WidgetSystemStats.shared)
        self._bluetooth = ObservedObject(wrappedValue: bluetooth ?? BluetoothAudio.shared)
        self.style = style
        self.live = live
        self.now = now
    }

    // MARK: Natural size

    /// Its size before any resizing.
    static func natural(_ spot: WidgetSpot) -> CGSize {
        switch (spot.kind, spot.look) {
        case (.clock, "date"): return CGSize(width: 220, height: 110)
        case (.clock, "world"): return CGSize(width: 300, height: 30 + 40 * Double(min(4, max(1, spot.options?.zones?.count ?? 2))))
        case (.clock, "month"): return CGSize(width: 240, height: 220)
        case (.clock, _): return CGSize(width: 220, height: 120)
        case (.calendar, "prep"): return CGSize(width: 300, height: 190)
        case (.calendar, _): return CGSize(width: 260, height: 160)
        case (.upNext, "countdown"): return CGSize(width: 260, height: 110)
        case (.upNext, _): return CGSize(width: 260, height: 96)
        case (.reminders, _): return CGSize(width: 280, height: 170)
        case (.systemStats, _):
            let rows = max(1, spot.options?.metrics?.count ?? 1)
            return CGSize(width: 260, height: rows == 1 ? 132 : 32 + 40 * Double(rows) + secondLine(spot))
        case (.dictation, _): return natural(WidgetSpot(kind: .systemStats))
        case (.weather, _): return CGSize(width: 220, height: 92)
        case (.music, "compact"): return CGSize(width: 280, height: 72)
        // The transport row under the artist needs the height the old single pause button did not.
        case (.music, _): return CGSize(width: 300, height: 160)
        case (.bluetooth, _): return CGSize(width: 280, height: 170)
        }
    }

    /// Roughly how big a widget is at zoom 1, for keeping widgets apart.
    static func estimate(_ spot: WidgetSpot) -> CGSize {
        if let w = spot.w, let h = spot.h { return CGSize(width: w, height: h) }
        return natural(spot)
    }

    /// Lists start at the top of a resized box; single figures sit in its middle.
    static func topAligned(_ spot: WidgetSpot) -> Bool {
        switch (spot.kind, spot.look) {
        case (.calendar, "list"), (.calendar, "prep"), (.reminders, _), (.systemStats, _), (.bluetooth, _):
            return true
        case (.music, let look):
            return look != "compact"
        default:
            return false
        }
    }

    /// The least box a kind's contents need before they are drawn smaller. The month, the cities and
    /// the system rows show fewer lines in a low tile instead, as every list does, and Get ready and
    /// Music step down to a shorter form, so their tiles read at the size of their neighbours.
    static func designBox(_ spot: WidgetSpot) -> CGSize {
        let base = WidgetMetrics.designBox
        switch (spot.kind, spot.look) {
        case (.music, "compact"): return CGSize(width: base.width, height: 68)
        default: return base
        }
    }

    /// The box in which a kind shows every line it has, for a page that can give each tile its height.
    static func fullBox(_ spot: WidgetSpot) -> CGSize {
        let base = WidgetMetrics.designBox
        switch (spot.kind, spot.look) {
        case (.clock, "month"): return CGSize(width: base.width, height: 196)
        case (.clock, "world"):
            return CGSize(width: base.width, height: 56 + 34 * Double(min(4, max(1, spot.options?.zones?.count ?? 2))))
        case (.systemStats, _):
            let rows = max(1, spot.options?.metrics?.count ?? 1)
            return CGSize(width: base.width, height: rows == 1 ? base.height : 56 + 32 * Double(rows) + secondLine(spot))
        case (.music, "compact"): return designBox(spot)
        // The song with its times on a line of their own. A lower tile draws it in a shorter form.
        case (.music, _): return CGSize(width: base.width, height: 150)
        default: return designBox(spot)
        }
    }

    /// The network row names two speeds, which stand under each other in a narrow tile.
    private static func secondLine(_ spot: WidgetSpot) -> Double {
        spot.options?.metrics?.contains("network") == true ? 16 : 0
    }

    /// How large the contents draw in a box, so a small tile keeps every line of its widget.
    static func contentScale(_ spot: WidgetSpot, in size: CGSize, zoom: CGFloat = 1) -> CGFloat {
        let design = designBox(spot)
        guard design.width > 0, design.height > 0, zoom > 0 else { return 1 }
        let fit = min(size.width / (design.width * zoom), size.height / (design.height * zoom))
        return min(1, max(WidgetMetrics.leastScale, fit))
    }

    /// A calendar tile without access holds nothing but the button that reviews it.
    static func asksForCalendar(_ spot: WidgetSpot, _ tile: WidgetTileContext) -> Bool {
        !tile.calendarAllowed && tile.onReviewCalendar != nil && (spot.kind == .calendar || spot.kind == .upNext)
    }

    // MARK: Body

    private var textAlignment: TextAlignment {
        spot.align == "trailing" ? .trailing : spot.align == "center" ? .center : .leading
    }

    private var cardKind: WidgetSpot.Card {
        spot.card ?? style.card ?? .glass
    }

    private var content: some View {
        kindBody
            .multilineTextAlignment(textAlignment)
            .foregroundStyle(TranscriberTheme.textPrimary)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    /// The card before its box frames it. Contents higher than the design box make it grow past the
    /// box, which would put one tile of a row out of line with the others.
    var card: some View {
        Group {
            if cardKind == .none && !highlighted {
                content.padding(WidgetMetrics.cardPadding)
            } else {
                TranscriberCard(
                    style: .raised,
                    inset: WidgetMetrics.cardPadding,
                    fill: highlighted ? TranscriberTheme.surfaceSelected : nil
                ) {
                    content
                }
            }
        }
    }

    var body: some View {
        let size = box ?? Self.estimate(spot)
        let scale = Self.contentScale(spot, in: size, zoom: rem(1))
        card
        .frame(width: size.width / scale, height: size.height / scale)
        .scaleEffect(scale, anchor: .topLeading)
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        // The way to review calendar access is the one control the editor leaves working.
        .allowsHitTesting(!tile.isEditing || Self.asksForCalendar(spot, tile))
        .accessibilityElement(children: tile.isEditing && !Self.asksForCalendar(spot, tile) ? .ignore : .contain)
        .accessibilityLabel("\(spot.kind.label) widget")
        .onAppear { appeared() }
        .onDisappear { disappeared() }
        .onChange(of: metrics) { _, _ in syncStats() }
    }

    @ViewBuilder private var kindBody: some View {
        switch spot.kind {
        case .clock:
            WidgetClockView(spot: spot, now: now)
        case .calendar:
            WidgetCalendarView(spot: spot, data: data, now: now, live: live)
        case .upNext:
            WidgetUpNextView(spot: spot, data: data, now: now)
        case .reminders:
            WidgetRemindersView(spot: spot, source: reminders, live: live, now: now)
        case .systemStats:
            WidgetSystemView(spot: spot, data: data, stats: stats, live: live, now: now)
        case .dictation:
            WidgetDictationView(spot: spot, data: data, now: now)
        case .weather:
            WidgetWeatherView(spot: spot, data: data, live: live)
        case .music:
            WidgetMusicView(spot: spot, data: data, live: live, now: now)
        case .bluetooth:
            BluetoothAudioWidgetView(spot: spot, source: bluetooth, live: live)
        }
    }

    private var metrics: [String] {
        spot.options?.metrics ?? ["battery"]
    }

    private func appeared() {
        guard live else { return }
        switch spot.kind {
        case .weather:
            if !data.usingSamples && data.weather == nil { Task { await data.refreshWeather() } }
        case .systemStats:
            syncStats()
            if data.battery == nil { data.refreshBattery() }
        case .music:
            if !data.usingSamples && data.trackLoader != nil { Task { await data.refreshTrack() } }
        case .bluetooth:
            bluetooth.start()
        default:
            break
        }
    }

    private func disappeared() {
        guard live else { return }
        if spot.kind == .bluetooth { bluetooth.stop() }
        if startedStats {
            stats.stop()
            startedStats = false
        }
    }

    /// Starts or stops the sampler from what this view holds, so a live row edit cannot strand it.
    private func syncStats() {
        guard live, spot.kind == .systemStats else { return }
        let samples = metrics.contains(where: { $0 != "battery" })
        if samples && !startedStats {
            stats.start()
            startedStats = true
        } else if !samples && startedStats {
            stats.stop()
            startedStats = false
        }
    }
}

// MARK: - 6. TILE PARTS

/// The one arrangement every kind shares: a quiet glyph and name on top, with a small detail or
/// the grip at the far end, and the widget's own picture centred in the room below. A board of
/// mixed widgets then scans like a gallery, and only the pictures differ.
struct WidgetTile<Content: View>: View {
    let title: String
    let symbol: String
    let align: String
    var detail: String? = nil
    /// The detail for a top row with no room for the whole one, so it is never cut in a word.
    var shortDetail: String? = nil
    /// A quiet command at the far end of the top row, such as Refresh.
    var actionTitle: String? = nil
    var onAction: () -> Void = {}
    @ViewBuilder let content: Content
    @Environment(\.widgetTile) private var tile

    private var alignment: Alignment {
        align == "trailing" ? .trailing : align == "center" ? .center : .leading
    }

    var body: some View {
        VStack(spacing: WidgetMetrics.headerGap) {
            // The gap after the name is the least one, so the name stands whole in a narrow tile.
            HStack(spacing: 0) {
                TranscriberStoredIcon(symbol: symbol, size: WidgetMetrics.headerGlyph)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .accessibilityHidden(true)
                    .padding(.trailing, TranscriberTheme.spacing8)
                Text(title)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(1)
                    // The name keeps its room before the trailing pair gives way.
                    .layoutPriority(1)
                Spacer(minLength: TranscriberTheme.spacing4)
                HStack(spacing: TranscriberTheme.spacing8) {
                    // The detail and the grip stand together, so selecting a tile never costs its count.
                    if let detail {
                        Group {
                            if let shortDetail {
                                ViewThatFits(in: .horizontal) {
                                    Text(detail).fixedSize()
                                    Text(shortDetail)
                                }
                                .help(detail)
                                .accessibilityElement(children: .ignore)
                                .accessibilityLabel(detail)
                            } else {
                                Text(detail)
                            }
                        }
                        .font(TranscriberTheme.metadataRegular())
                        .monospacedDigit()
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .lineLimit(1)
                    }
                    if let actionTitle {
                        // The command draws as a bare glyph with its word in help and VoiceOver, so a
                        // narrow tile keeps the name of the widget beside it.
                        Button(action: onAction) {
                            TranscriberIcon(.arrowClockwise, size: TranscriberTheme.glyphMedium)
                        }
                        .buttonStyle(.transcriberIcon(size: .regular, tone: .quiet))
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .help("\(actionTitle) \(title)")
                        .accessibilityLabel("\(actionTitle) \(title)")
                    }
                    if tile.showsGrip {
                        TranscriberGripDots()
                            .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                }
            }
            .frame(height: WidgetMetrics.headerHeight)
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: alignment)
        }
    }
}

private extension WidgetSpot {
    var stackAlignment: HorizontalAlignment {
        align == "trailing" ? .trailing : align == "center" ? .center : .leading
    }
}

/// The large number a tile is about, at one size in every kind.
private struct WidgetFigure: View {
    let text: String
    var size: CGFloat = WidgetMetrics.figureDigits

    var body: some View {
        Text(text)
            .font(TranscriberTheme.unscaledFont(size: size, weight: .medium, design: .default))
            .monospacedDigit()
            .lineLimit(1)
    }
}

/// The line under a figure or a title.
struct WidgetDetail: View {
    let text: String
    var ink: Color = TranscriberTheme.textSecondary

    init(_ text: String, ink: Color = TranscriberTheme.textSecondary) {
        self.text = text
        self.ink = ink
    }

    var body: some View {
        Text(text)
            .font(TranscriberTheme.caption())
            .foregroundStyle(ink)
            .lineLimit(1)
    }
}

/// What a widget says when it has nothing to show or may not read its source yet.
struct WidgetMessage: View {
    let text: String
    var action: String? = nil
    var perform: () -> Void = {}

    var body: some View {
        // Two lines over the button, and one line closer to it where the tile is low.
        ViewThatFits(in: .vertical) {
            message(lines: 2, spacing: TranscriberTheme.spacing8)
            message(lines: 1, spacing: TranscriberTheme.spacing4)
        }
    }

    private func message(lines: Int, spacing: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: spacing) {
            Text(text)
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(lines)
                .fixedSize(horizontal: false, vertical: true)
            if let action {
                Button(action: perform) { TranscriberButtonLabel(action) }
                    .buttonStyle(.transcriber(.secondary, size: .regular))
            }
        }
    }
}

/// The words a tile shows when its day holds nothing left, in the same centred form the agenda
/// card uses, so one message reads the same in every tile. A tile too low for the glyph keeps
/// the words alone, still centred, in the quiet caption of every other tile message, so they never
/// outweigh the meeting titles beside them.
struct WidgetNothingLeft: View {
    /// For a tile that prepares one meeting, where nothing "else" would have anything to follow.
    static let noMeetingAhead = "No meeting coming up"

    /// "Else" only when the day held a meeting before now.
    static func sentence(dayIsEmpty: Bool) -> String { dayIsEmpty ? "Nothing today" : "Nothing else today" }

    let title: String

    var body: some View {
        ViewThatFits(in: .vertical) {
            VStack(spacing: TranscriberTheme.spacing8) {
                TranscriberIcon(.videoCamera, size: TranscriberTheme.glyphLarge)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .accessibilityHidden(true)
                words(TranscriberTheme.title3(), ink: TranscriberTheme.textPrimary)
            }
            words(TranscriberTheme.caption(), ink: TranscriberTheme.textSecondary)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func words(_ font: Font, ink: Color) -> some View {
        Text(title)
            .font(font)
            .foregroundStyle(ink)
            .lineLimit(2)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// A row of upright ticks with the reached ones lit: the hours of the day on the clock and the
/// charge on the battery, so both read as one family.
private struct WidgetTicks: View {
    let count: Int
    let filled: Int
    var tint: Color = TranscriberTheme.chartSeries

    var body: some View {
        HStack(spacing: WidgetMetrics.tickGap) {
            ForEach(0..<count, id: \.self) { index in
                Capsule()
                    .fill(index < filled ? tint : TranscriberTheme.chartTrack)
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(height: WidgetMetrics.tickHeight)
        .accessibilityHidden(true)
    }
}

/// A line that fills on its track as a wait or a song goes on.
private struct WidgetProgress: View {
    let fraction: Double
    var tint: Color = TranscriberTheme.chartSeries
    var height: CGFloat = WidgetMetrics.progressHeight

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(TranscriberTheme.chartTrack)
                Capsule().fill(tint)
                    .frame(width: geometry.size.width * CGFloat(min(1, max(0, fraction))))
            }
        }
        .frame(height: height)
    }
}

/// Shows as many rows as fit the tile whole, so a small tile drops rows instead of cutting one.
struct WidgetRows<Item, Row: View>: View {
    let items: [Item]
    var most = 6
    var spacing: CGFloat = WidgetMetrics.rowSpacing
    @ViewBuilder let row: (Item) -> Row

    var body: some View {
        ViewThatFits(in: .vertical) {
            ForEach(Array(stride(from: min(most, items.count), through: 1, by: -1)), id: \.self) { count in
                VStack(alignment: .leading, spacing: spacing) {
                    ForEach(0..<count, id: \.self) { index in row(items[index]) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

/// Rows with a figure of their own, which stand on one line each where the tile is low, so it still
/// shows every one of them. Only a tile too low for that drops rows from the end.
private struct WidgetDenseRows<Item, Tall: View, Dense: View>: View {
    let items: [Item]
    @ViewBuilder let tall: (Item) -> Tall
    @ViewBuilder let dense: (Item) -> Dense

    var body: some View {
        ViewThatFits(in: .vertical) {
            VStack(alignment: .leading, spacing: WidgetMetrics.rowSpacing) {
                ForEach(items.indices, id: \.self) { tall(items[$0]) }
            }
            ForEach(Array(stride(from: items.count, through: 1, by: -1)), id: \.self) { count in
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                    ForEach(0..<count, id: \.self) { dense(items[$0]) }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - 7. CLOCK

struct WidgetClockView: View {
    let spot: WidgetSpot
    let now: Date

    private var options: WidgetOptions { spot.options ?? WidgetOptions() }

    var body: some View {
        switch spot.look {
        case "date": dateView
        case "world": worldView
        case "month": monthView
        default: clockView
        }
    }

    /// The time over the day's 24 hours, so a glance also says how much of the day is left.
    private var clockView: some View {
        WidgetTile(title: "Clock", symbol: WidgetSpot.Kind.clock.symbol, align: spot.align) {
            // A small tile closes its gaps before anything is cut, so its card keeps its height.
            ViewThatFits(in: .vertical) {
                clockFace(spacing: WidgetMetrics.tightSpacing, tickGap: WidgetMetrics.tightSpacing)
                clockFace(spacing: TranscriberTheme.spacing2)
                // For a display that rounds each line of text up to a whole point.
                clockFace(spacing: 0)
            }
        }
    }

    private func clockFace(spacing: CGFloat, tickGap: CGFloat = 0) -> some View {
        VStack(alignment: spot.stackAlignment, spacing: spacing) {
            WidgetFigure(text: WidgetDateFormatting.time(now, hours24: options.hours24))
            WidgetDetail(WidgetDateFormatting.shortDay(now))
            WidgetTicks(count: 24, filled: Calendar.current.component(.hour, from: now) + 1)
                .padding(.top, tickGap)
        }
    }

    /// The day of the month beside its name, over the week with today marked.
    private var dateView: some View {
        WidgetTile(title: "Date", symbol: WidgetSpot.Kind.calendar.symbol, align: spot.align) {
            VStack(alignment: spot.stackAlignment, spacing: WidgetMetrics.tightSpacing) {
                HStack(spacing: TranscriberTheme.spacing12) {
                    WidgetFigure(text: now.formatted(.dateTime.day()), size: WidgetMetrics.dayDigits)
                        .fixedSize()
                    VStack(alignment: .leading, spacing: 0) {
                        Text(WidgetDateFormatting.weekday(now))
                            .font(TranscriberTheme.calloutMedium())
                            .lineLimit(1)
                        WidgetDetail(WidgetDateFormatting.month(now))
                    }
                }
                weekStrip
            }
        }
    }

    private var weekStrip: some View {
        let calendar = Calendar.current
        let days = WidgetData.weekDays(of: now, calendar: calendar)
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        return HStack(spacing: 0) {
            ForEach(days, id: \.self) { day in
                let isToday = calendar.isDate(day, inSameDayAs: now)
                Text(symbols[calendar.component(.weekday, from: day) - 1])
                    .font(isToday ? TranscriberTheme.sectionHeading() : TranscriberTheme.metadataRegular())
                    .foregroundStyle(isToday ? TranscriberTheme.onAccent : TranscriberTheme.textTertiary)
                    .frame(width: WidgetMetrics.weekCell, height: WidgetMetrics.weekCell)
                    .background(Circle().fill(isToday ? TranscriberTheme.accent : Color.clear))
                    .frame(maxWidth: .infinity)
            }
        }
        .accessibilityHidden(true)
    }

    private var worldZones: [TimeZone] {
        let identifiers = (options.zones?.isEmpty == false ? options.zones! : WidgetOptions.defaultZones)
        return identifiers.compactMap { TimeZone(identifier: $0) }
    }

    private var worldView: some View {
        WidgetTile(title: "World clocks", symbol: "globe", align: spot.align) {
            WidgetDenseRows(items: worldZones) { zone in
                HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing8) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(Self.city(zone))
                            .font(TranscriberTheme.captionMedium())
                            .lineLimit(1)
                        Text(Self.offset(zone, now))
                            .font(TranscriberTheme.metadataRegular())
                            .foregroundStyle(TranscriberTheme.textTertiary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    WidgetFigure(text: WidgetDateFormatting.time(now, zone: zone, hours24: options.hours24),
                                 size: WidgetMetrics.zoneDigits)
                }
            } dense: { zone in
                // Every row of a low tile is one line, so the rows of one tile keep one height. A
                // narrow row ends the day and the hour offset in dots, and help holds them whole.
                HStack(spacing: TranscriberTheme.spacing6) {
                    Text(Self.city(zone))
                        .font(TranscriberTheme.captionMedium())
                        .lineLimit(1)
                        .layoutPriority(1)
                    Text(Self.offset(zone, now))
                        .font(TranscriberTheme.metadataRegular())
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .lineLimit(1)
                        .help(Self.offset(zone, now))
                    Spacer(minLength: 0)
                    Text(WidgetDateFormatting.time(now, zone: zone, hours24: options.hours24))
                        .font(TranscriberTheme.captionMedium())
                        .monospacedDigit()
                        .fixedSize()
                }
            }
        }
    }

    static func city(_ zone: TimeZone) -> String { city(zone.identifier) }

    static func city(_ identifier: String) -> String {
        let last = identifier.split(separator: "/").last.map(String.init) ?? identifier
        return last.replacingOccurrences(of: "_", with: " ")
    }

    /// "Today, +5h" against the local time zone.
    static func offset(_ zone: TimeZone, _ now: Date) -> String {
        let difference = (zone.secondsFromGMT(for: now) - TimeZone.current.secondsFromGMT(for: now)) / 60
        var calendar = Calendar.current
        calendar.timeZone = zone
        let theirDay = calendar.component(.day, from: now)
        let ourDay = Calendar.current.component(.day, from: now)
        let day: String
        if theirDay == ourDay {
            day = "Today"
        } else if calendar.startOfDay(for: now) > Calendar.current.startOfDay(for: now) {
            day = "Tomorrow"
        } else {
            day = "Yesterday"
        }
        if difference == 0 { return day }
        let hours = difference / 60
        let minutes = abs(difference % 60)
        let sign = difference > 0 ? "+" : "-"
        return "\(day), \(sign)\(abs(hours))\(minutes > 0 ? ":\(String(format: "%02d", minutes))" : "")h"
    }

    private var monthView: some View {
        let calendar = Calendar.current
        let first = calendar.date(from: calendar.dateComponents([.year, .month], from: now)) ?? now
        let days = calendar.range(of: .day, in: .month, for: now)?.count ?? 30
        let lead = (calendar.component(.weekday, from: first) - calendar.firstWeekday + 7) % 7
        let today = calendar.component(.day, from: now)
        let rows = (lead + days + 6) / 7
        let thisWeek = (lead + today - 1) / 7
        let symbols = Array(calendar.veryShortStandaloneWeekdaySymbols[(calendar.firstWeekday - 1)...] + calendar.veryShortStandaloneWeekdaySymbols[..<(calendar.firstWeekday - 1)])
        // A low tile shows this week and the ones after it, as far as they fit whole, and says how
        // many of the month's weeks those are. The whole tile is measured, as its top row names them.
        return ViewThatFits(in: .vertical) {
            ForEach(Array(stride(from: rows, through: 1, by: -1)), id: \.self) { count in
                let first = Self.firstWeek(showing: count, of: rows, thisWeek: thisWeek)
                WidgetTile(title: WidgetDateFormatting.month(now), symbol: WidgetSpot.Kind.calendar.symbol, align: spot.align,
                           detail: count < rows ? "\(count) of \(rows) weeks" : nil,
                           shortDetail: count < rows ? "\(count) of \(rows)" : nil) {
                    Grid(horizontalSpacing: 0, verticalSpacing: WidgetMetrics.monthRowGap) {
                        GridRow {
                            ForEach(0..<7, id: \.self) { index in
                                Text(symbols[index])
                                    .font(TranscriberTheme.metadata())
                                    .foregroundStyle(TranscriberTheme.textTertiary)
                                    .frame(maxWidth: WidgetMetrics.monthColumn, minHeight: WidgetMetrics.monthCellHeight)
                            }
                        }
                        ForEach(first..<(first + count), id: \.self) { row in
                            GridRow {
                                ForEach(0..<7, id: \.self) { column in
                                    monthDay(row * 7 + column - lead + 1, days: days, today: today)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    /// The first week a month shows in `count` rows: the whole month when it fits, else from this week
    /// on, and from earlier when the month ends before the rows do.
    static func firstWeek(showing count: Int, of rows: Int, thisWeek: Int) -> Int {
        max(0, min(thisWeek, rows - count))
    }

    private func monthDay(_ day: Int, days: Int, today: Int) -> some View {
        Text(day >= 1 && day <= days ? "\(day)" : "")
            .font(day == today ? TranscriberTheme.captionSemibold() : TranscriberTheme.caption())
            .monospacedDigit()
            .fixedSize()
            .foregroundStyle(day == today ? TranscriberTheme.onAccent : TranscriberTheme.textSecondary)
            .frame(minWidth: 0, maxWidth: WidgetMetrics.monthCellWidth, minHeight: WidgetMetrics.monthCellHeight, maxHeight: WidgetMetrics.monthCellHeight)
            .background {
                if day == today {
                    RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall).fill(TranscriberTheme.accent)
                }
            }
            .frame(maxWidth: WidgetMetrics.monthColumn)
    }
}

// MARK: - 8. CALENDAR

/// Says that calendar access is off in the tile itself, with the way to review it.
private struct WidgetCalendarOff: View {
    @Environment(\.widgetTile) private var tile

    var body: some View {
        WidgetMessage(text: "Calendar access is off",
                      action: tile.onReviewCalendar == nil ? nil : "Review access") { tile.onReviewCalendar?() }
    }
}

/// The way into a meeting that has a link, with one face in every widget and in the agenda. In a
/// picture it shows and opens nothing.
struct WidgetJoinButton: View {
    let meeting: WidgetData.Meeting
    let live: Bool
    var size: TranscriberControlSize = .regular

    var body: some View {
        if let url = meeting.joinURL {
            Button { if live { NSWorkspace.shared.open(url) } } label: { TranscriberButtonLabel("Join") }
                .buttonStyle(.transcriber(.secondary, size: size))
                .fixedSize()
                .accessibilityLabel("Join \(meeting.title)")
        }
    }
}

private struct WidgetCalendarView: View {
    let spot: WidgetSpot
    @ObservedObject var data: WidgetData
    let now: Date
    let live: Bool
    @Environment(\.widgetTile) private var tile

    var body: some View {
        if spot.look == "prep" {
            prepView
        } else {
            agendaView
        }
    }

    /// What is left of today, one line a meeting, with the running one in the live tint.
    private var agendaView: some View {
        let remaining = data.today.filter { $0.end > now }
        return WidgetTile(title: WidgetSpot.Kind.calendar.label, symbol: WidgetSpot.Kind.calendar.symbol, align: spot.align,
                          detail: tile.calendarAllowed && !remaining.isEmpty ? "\(remaining.count) left" : nil) {
            if !tile.calendarAllowed {
                WidgetCalendarOff()
            } else if remaining.isEmpty {
                WidgetNothingLeft(title: WidgetNothingLeft.sentence(dayIsEmpty: data.today.isEmpty))
            } else {
                WidgetRows(items: remaining) { meeting in
                    let running = meeting.start <= now
                    HStack(spacing: TranscriberTheme.spacing8) {
                        Text(running ? "Now" : WidgetDateFormatting.time(meeting.start))
                            .font(TranscriberTheme.metadata())
                            .monospacedDigit()
                            .foregroundStyle(running ? TranscriberTheme.successText : TranscriberTheme.textTertiary)
                            .fixedSize()
                            .frame(minWidth: WidgetMetrics.timeColumn, alignment: .leading)
                        Text(meeting.title)
                            .font(TranscriberTheme.caption())
                            .lineLimit(1)
                    }
                }
            }
        }
    }

    /// What a low tile gives up, one step at a time: the event's notes row by row, then the room
    /// between the lines, then the height of Join where it shares the people line, then the faces.
    /// Join and the people line always stand.
    struct PrepForm: Hashable {
        enum Gaps { case open, close, tight }

        let noteRows: Int
        var faces = true
        var gaps = Gaps.open
        var joinSize = TranscriberControlSize.regular

        static func all(hasNotes: Bool) -> [PrepForm] {
            (hasNotes ? [PrepForm(noteRows: 2), PrepForm(noteRows: 1)] : []) + [
                PrepForm(noteRows: 0),
                PrepForm(noteRows: 0, gaps: .close),
                PrepForm(noteRows: 0, gaps: .tight),
                PrepForm(noteRows: 0, gaps: .tight, joinSize: .compact),
                PrepForm(noteRows: 0, faces: false, gaps: .tight, joinSize: .compact),
            ]
        }

        /// Between the blocks of the tile.
        var spacing: CGFloat {
            switch gaps {
            case .open: return TranscriberTheme.spacing8
            case .close: return TranscriberTheme.spacing4
            case .tight: return TranscriberTheme.spacing2
            }
        }

        /// Between the title and its time.
        var headingSpacing: CGFloat {
            switch gaps {
            case .open: return WidgetMetrics.tightSpacing
            case .close: return TranscriberTheme.spacing2
            case .tight: return 0
            }
        }
    }

    @ViewBuilder private var prepView: some View {
        if tile.calendarAllowed, let meeting = data.nextUp(after: now) {
            let hasNotes = meeting.notes?.isEmpty == false
            // The whole tile is one candidate, so its top row can say that notes were left out.
            ViewThatFits(in: .vertical) {
                ForEach(PrepForm.all(hasNotes: hasNotes), id: \.self) { form in
                    prepTile(detail: hasNotes && form.noteRows == 0 ? "More notes" : nil) {
                        prep(meeting, form: form)
                    }
                }
            }
        } else {
            prepTile(detail: nil) {
                if !tile.calendarAllowed {
                    WidgetCalendarOff()
                } else {
                    WidgetNothingLeft(title: WidgetNothingLeft.noMeetingAhead)
                }
            }
        }
    }

    private func prepTile<Content: View>(detail: String?, @ViewBuilder content: () -> Content) -> some View {
        let built = content()
        return WidgetTile(title: "Get ready", symbol: WidgetSpot.Kind.calendar.symbol, align: spot.align, detail: detail) { built }
    }

    /// Join stands beside the title while the time reads on one line next to it. A narrower tile
    /// gives the title and the time its whole width and moves Join to the people line, so the wait
    /// never breaks inside a phrase.
    private func prep(_ meeting: WidgetData.Meeting, form: PrepForm) -> some View {
        ViewThatFits(in: .horizontal) {
            prep(meeting, form: form, joinBeside: true)
            prep(meeting, form: form, joinBeside: false)
        }
    }

    private func prep(_ meeting: WidgetData.Meeting, form: PrepForm, joinBeside: Bool) -> some View {
        // The title, the people and the notes report no ideal width, so only the time line and Join
        // decide which arrangement fits. Long words elsewhere end in dots or wrap as they would.
        VStack(alignment: .leading, spacing: form.spacing) {
            if joinBeside {
                HStack(spacing: TranscriberTheme.spacing8) {
                    heading(meeting, spacing: form.headingSpacing)
                    WidgetJoinButton(meeting: meeting, live: live)
                }
            } else {
                heading(meeting, spacing: form.headingSpacing)
            }
            if !meeting.people.isEmpty {
                HStack(spacing: 0) {
                    people(meeting, faces: form.faces ? min(3, meeting.people.count) : 0)
                        .frame(idealWidth: 0, maxWidth: .infinity, alignment: .leading)
                        .layoutPriority(1)
                    if !joinBeside, meeting.joinURL != nil {
                        Spacer(minLength: TranscriberTheme.spacing8)
                        WidgetJoinButton(meeting: meeting, live: live, size: form.joinSize)
                    }
                }
            } else if !joinBeside {
                WidgetJoinButton(meeting: meeting, live: live, size: form.joinSize)
            }
            if form.noteRows > 0, let text = meeting.notes, !text.isEmpty {
                Text(text)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(form.noteRows)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(idealWidth: 0, maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func heading(_ meeting: WidgetData.Meeting, spacing: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: spacing) {
            Text(meeting.title)
                .font(TranscriberTheme.headline())
                .lineLimit(1)
                .frame(idealWidth: 0, maxWidth: .infinity, alignment: .leading)
            Text(meeting.start > now
                ? "\(WidgetDateFormatting.time(meeting.start)) · \(WidgetDateFormatting.wait(meeting.start.timeIntervalSince(now)))"
                : "Now · until \(WidgetDateFormatting.time(meeting.end))")
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// As many faces as leave the count its words whole.
    private func people(_ meeting: WidgetData.Meeting, faces: Int) -> some View {
        ViewThatFits(in: .horizontal) {
            ForEach(Array(stride(from: faces, through: 0, by: -1)), id: \.self) { count in
                HStack(spacing: WidgetMetrics.tightSpacing) {
                    ForEach(Array(meeting.people.prefix(count).enumerated()), id: \.offset) { _, person in
                        TranscriberAvatar(name: person, fontSize: 11)
                    }
                    // Only the last form, the words alone, may end in dots.
                    WidgetDetail(Self.people(meeting))
                        .fixedSize(horizontal: count > 0, vertical: false)
                }
            }
        }
    }

    static func people(_ meeting: WidgetData.Meeting) -> String {
        let first = meeting.people.first?.split(separator: " ").first.map(String.init) ?? ""
        let others = max(meeting.attendeeCount, meeting.people.count) - 1
        guard others > 0 else { return first }
        return first.isEmpty ? "\(others) other\(others == 1 ? "" : "s")" : "\(first) and \(others) other\(others == 1 ? "" : "s")"
    }
}

// MARK: - 9. UP NEXT

private struct WidgetUpNextView: View {
    let spot: WidgetSpot
    @ObservedObject var data: WidgetData
    let now: Date
    @Environment(\.widgetTile) private var tile

    private var options: WidgetOptions { spot.options ?? WidgetOptions() }

    var body: some View {
        if spot.look == "countdown" {
            countdownView
        } else {
            nextView
        }
    }

    /// The last hour before a meeting fills the line, and a running meeting fills it again.
    static func progress(_ meeting: WidgetData.Meeting, now: Date) -> Double {
        if meeting.start > now { return 1 - min(1, meeting.start.timeIntervalSince(now) / 3600) }
        let length = meeting.end.timeIntervalSince(meeting.start)
        return length > 0 ? min(1, max(0, now.timeIntervalSince(meeting.start) / length)) : 1
    }

    private var nextView: some View {
        WidgetTile(title: WidgetSpot.Kind.upNext.label, symbol: WidgetSpot.Kind.upNext.symbol, align: spot.align,
                   detail: tile.calendarAllowed ? data.nextUp(after: now).map { WidgetDateFormatting.time($0.start) } : nil) {
            if !tile.calendarAllowed {
                WidgetCalendarOff()
            } else if let meeting = data.nextUp(after: now) {
                let running = meeting.start <= now
                VStack(alignment: spot.stackAlignment, spacing: WidgetMetrics.tightSpacing) {
                    Text(meeting.title)
                        .font(TranscriberTheme.paneTitle())
                        .lineLimit(1)
                    WidgetDetail(running ? "Until \(WidgetDateFormatting.time(meeting.end))"
                                         : WidgetDateFormatting.wait(meeting.start.timeIntervalSince(now)),
                                 ink: running ? TranscriberTheme.successText : TranscriberTheme.textSecondary)
                    // Neutral, since the green of this tile is the word that says a meeting runs.
                    WidgetProgress(fraction: Self.progress(meeting, now: now),
                                   height: rem(TranscriberProgressBar.height))
                        .padding(.top, WidgetMetrics.rowSpacing)
                        .accessibilityHidden(true)
                }
            } else {
                WidgetNothingLeft(title: WidgetNothingLeft.sentence(dayIsEmpty: data.today.isEmpty))
            }
        }
    }

    private var countdownView: some View {
        let fixed = options.target.flatMap(WidgetOptions.date)
        let meeting = fixed == nil && tile.calendarAllowed ? data.nextUp(after: now) : nil
        let target = fixed ?? meeting?.start
        let caption = options.label ?? meeting.map { "Until \($0.title)" } ?? (fixed == nil ? "Next meeting" : "Countdown")
        return WidgetTile(title: WidgetSpot.Kind.upNext.label, symbol: "timer", align: spot.align) {
            if let target {
                VStack(alignment: spot.stackAlignment, spacing: WidgetMetrics.tightSpacing) {
                    WidgetFigure(text: target > now ? WidgetDateFormatting.clock(target.timeIntervalSince(now)) : "Now")
                    WidgetDetail(caption)
                    WidgetDetail(Calendar.current.isDateInToday(target) ? WidgetDateFormatting.time(target) : WidgetDateFormatting.day(target),
                                 ink: TranscriberTheme.textTertiary)
                }
            } else if !tile.calendarAllowed {
                WidgetCalendarOff()
            } else {
                WidgetNothingLeft(title: WidgetNothingLeft.sentence(dayIsEmpty: data.today.isEmpty))
            }
        }
    }
}

// MARK: - 10. REMINDERS

private struct WidgetRemindersView: View {
    let spot: WidgetSpot
    @ObservedObject var source: WidgetRemindersSource
    let live: Bool
    let now: Date
    @State private var watcher: UUID?

    private var listName: String? { spot.options?.list }

    var body: some View {
        let blocked = live && source.access != .allowed
        // A picture shows the reminders its fixture holds, else the invented ones.
        let items = live ? source.items(for: listName) : source.items.isEmpty ? WidgetRemindersSource.samples(now: now) : source.items
        let open = items.filter { !$0.done }.count
        WidgetTile(title: listName ?? "Reminders", symbol: WidgetSpot.Kind.reminders.symbol, align: spot.align,
                   detail: blocked || open == 0 ? nil : "\(open) open") {
            if blocked {
                let denied = source.access == .denied
                // Both states name their cause, so the tile never asks for a permission it does not say is missing.
                WidgetMessage(text: denied ? "Reminders access is off" : "Reminders access is not on yet",
                              action: denied ? "Review access" : "Allow Reminders") {
                    if denied { WidgetRemindersSource.openSettings() } else { source.requestAccess() }
                }
            } else if items.isEmpty {
                WidgetMessage(text: "All done for today")
            } else {
                WidgetRows(items: items, most: 5, spacing: 0) { item in row(item) }
            }
        }
        .onAppear {
            guard live else { return }
            watcher = source.start(list: listName)
        }
        .onDisappear {
            guard live, let watcher else { return }
            source.stop(watcher)
            self.watcher = nil
        }
        .onChange(of: listName) { _, newList in
            guard live else { return }
            if let watcher { source.stop(watcher) }
            watcher = source.start(list: newList)
        }
    }

    private func row(_ item: WidgetRemindersSource.Item) -> some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            Button {
                if live { source.complete(item) }
            } label: {
                WidgetTickBox(done: item.done)
            }
            .buttonStyle(.transcriberIcon(size: .compact, tone: .quiet))
            // The target is wider than the box, which stands on the title's left edge.
            .frame(width: WidgetMetrics.tickBox)
            .accessibilityLabel(item.done ? "\(item.title), done" : "Mark \(item.title) done")
            Text(item.title)
                .font(TranscriberTheme.caption())
                .lineLimit(1)
                .strikethrough(item.done)
                .foregroundStyle(item.done ? TranscriberTheme.textTertiary : TranscriberTheme.textPrimary)
            Spacer(minLength: 0)
            if let due = item.due, due < now, !item.done {
                Text("Late")
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(TranscriberTheme.warningText)
                    .fixedSize()
                    .accessibilityLabel("Overdue, \(WidgetDateFormatting.time(due))")
            }
        }
    }
}

/// The box that ticks a reminder off: it fills with a small bounce and draws its tick.
private struct WidgetTickBox: View {
    let done: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let fill = Animation.spring(duration: TranscriberTheme.MotionTokens.popIn,
                                               bounce: TranscriberTheme.MotionTokens.bloomBounce)
    private static let draw = TranscriberTheme.EasingTokens.standard.animation(duration: TranscriberTheme.MotionTokens.popIn)

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerTiny, style: .continuous)
                .strokeBorder(done ? TranscriberTheme.accent : TranscriberTheme.borderStrong, lineWidth: TranscriberTheme.hairline)
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerTiny, style: .continuous)
                .fill(TranscriberTheme.accent)
                .scaleEffect(done ? 1 : 0.4)
                .opacity(done ? 1 : 0)
                .animation(reduceMotion ? nil : Self.fill, value: done)
            TranscriberIcon(.check, size: WidgetMetrics.tickGlyph)
                .foregroundStyle(TranscriberTheme.onAccent)
                .scaleEffect(done ? 1 : 0.3)
                .opacity(done ? 1 : 0)
                .animation(reduceMotion ? nil : Self.draw.delay(done ? 0.05 : 0), value: done)
        }
        .frame(width: WidgetMetrics.tickBox, height: WidgetMetrics.tickBox)
        .contentShape(Rectangle().inset(by: -WidgetMetrics.tickReach))
    }
}

// MARK: - 11. SYSTEM

private struct WidgetSystemView: View {
    let spot: WidgetSpot
    @ObservedObject var data: WidgetData
    @ObservedObject var stats: WidgetSystemStats
    let live: Bool
    let now: Date

    private static let batteryTicks = 20

    private var metrics: [String] {
        let chosen = spot.options?.metrics
        return chosen?.isEmpty == false ? chosen! : ["battery"]
    }

    var body: some View {
        WidgetTile(title: "System", symbol: WidgetSpot.Kind.systemStats.symbol, align: spot.align) {
            if metrics == ["battery"] {
                battery
            } else {
                WidgetDenseRows(items: metrics) { row($0, dense: false) } dense: { row($0, dense: true) }
            }
        }
    }

    @ViewBuilder private func row(_ metric: String, dense: Bool) -> some View {
        switch metric {
        case "cpu":
            let series = live ? stats.cpu : WidgetSystemStats.sampleCPU
            line(symbol: "cpu", title: "CPU", values: [Self.percent(series.last)], series: series, top: 1, dense: dense)
        case "memory":
            let series = live ? stats.memory : WidgetSystemStats.sampleMemory
            line(symbol: "memorychip", title: "Memory", values: [Self.percent(series.last)], series: series, top: 1, dense: dense)
        case "network":
            let down = live ? stats.down : WidgetSystemStats.sampleDown
            let speeds = WidgetSystemStats.network(down: down, up: live ? stats.up : WidgetSystemStats.sampleUp)
            line(symbol: "arrow.up.arrow.down", title: "Network", values: speeds.shown, spoken: speeds.spoken,
                 series: down, top: max(50_000, (down.max() ?? 0) * 1.1), dense: dense)
        default:
            line(symbol: "bolt", title: data.battery?.charging == true ? "Charging" : "Battery",
                 values: [data.battery.map { "\($0.level)%" } ?? "On power"], series: [], top: 1, dense: dense)
        }
    }

    private static func percent(_ value: Double?) -> String {
        value.map { "\(Int(($0 * 100).rounded()))%" } ?? "-"
    }

    /// Two values stand beside each other where they fit and under each other where they do not. A
    /// dense row is one line: the name, then the reading at the far end, after its curve if there is room.
    @ViewBuilder private func line(
        symbol: String, title: String, values: [String], spoken: String? = nil, series: [Double], top: Double, dense: Bool
    ) -> some View {
        Group {
            if dense {
                denseRow(title: title, values: values, series: series, top: top)
            } else {
                // A reading is never cut: the curve narrows first, then two values stand under each
                // other, and a row too narrow even for that takes the dense form.
                ViewThatFits(in: .horizontal) {
                    tallLine(symbol: symbol, title: title, values: values, series: series, top: top, stacked: false)
                    if values.count > 1 {
                        tallLine(symbol: symbol, title: title, values: values, series: series, top: top, stacked: true)
                    }
                    denseRow(title: title, values: values, series: series, top: top)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title), \(spoken ?? values.joined(separator: ", "))")
    }

    private func tallLine(
        symbol: String, title: String, values: [String], series: [Double], top: Double, stacked: Bool
    ) -> some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            TranscriberStoredIcon(symbol: symbol, size: WidgetMetrics.systemIcon)
                .foregroundStyle(TranscriberTheme.textSecondary)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(TranscriberTheme.metadataRegular())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                Group {
                    if stacked {
                        VStack(alignment: .leading, spacing: 0) { texts(values) }
                    } else {
                        HStack(spacing: TranscriberTheme.spacing8) { texts(values) }
                    }
                }
                .font(TranscriberTheme.captionMedium())
                .monospacedDigit()
                .lineLimit(1)
            }
            .fixedSize(horizontal: true, vertical: false)
            Spacer(minLength: TranscriberTheme.spacing4)
            if !series.isEmpty {
                sparkline(series, top: top, height: WidgetMetrics.sparklineHeight)
            }
        }
    }

    /// One line, which gives up its curve, then its name, then its second value.
    private func denseRow(title: String, values: [String], series: [Double], top: Double) -> some View {
        ViewThatFits(in: .horizontal) {
            denseLine(title: title, values: values, series: series, top: top)
            denseLine(title: title, values: values, series: [], top: top)
            // The arrows of the two speeds say what they are, so the name goes before a speed does.
            if values.count > 1 { denseLine(title: nil, values: values, series: [], top: top) }
            denseLine(title: title, values: Array(values.prefix(1)), series: [], top: top)
        }
    }

    private func denseLine(title: String?, values: [String], series: [Double], top: Double) -> some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            if let title {
                Text(title)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize()
                Spacer(minLength: 0)
            }
            if !series.isEmpty {
                sparkline(series, top: top, height: WidgetMetrics.denseSparklineHeight)
            }
            texts(values)
                .font(TranscriberTheme.captionMedium())
                .monospacedDigit()
                .fixedSize()
        }
    }

    /// The curve takes its full width where there is room. The fit test counts it at its least, and
    /// it claims the free room ahead of the spacer beside it.
    private func sparkline(_ series: [Double], top: Double, height: CGFloat) -> some View {
        WidgetSparkline(values: series, top: top)
            .frame(minWidth: WidgetMetrics.sparklineLeast, idealWidth: WidgetMetrics.sparklineLeast,
                   maxWidth: WidgetMetrics.sparklineWidth)
            .frame(height: height)
            .layoutPriority(1)
    }

    private func texts(_ values: [String]) -> some View {
        ForEach(values, id: \.self) { Text($0) }
    }

    @ViewBuilder private var battery: some View {
        if let battery = data.battery {
            let low = battery.level <= 20 && !battery.charging
            let tint = low ? TranscriberTheme.destructiveText : TranscriberTheme.successText
            VStack(alignment: spot.stackAlignment, spacing: WidgetMetrics.tightSpacing) {
                HStack(spacing: TranscriberTheme.spacing6) {
                    WidgetFigure(text: "\(battery.level)%", size: WidgetMetrics.valueDigits)
                    if battery.charging {
                        TranscriberIcon(.lightning, size: WidgetMetrics.systemIcon, weight: .state)
                            .foregroundStyle(tint)
                            .accessibilityHidden(true)
                    }
                }
                WidgetTicks(count: Self.batteryTicks,
                            filled: Int((Double(battery.level) / 100 * Double(Self.batteryTicks)).rounded()), tint: tint)
                WidgetDetail(battery.charging ? "Charging" : low ? "Plug in soon" : "Battery remaining")
            }
            .accessibilityElement(children: .combine)
        } else {
            WidgetMessage(text: "On power, no battery to show")
        }
    }
}

/// A small line graph for the system widget.
private struct WidgetSparkline: View {
    let values: [Double]
    let top: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Canvas(rendersAsynchronously: !reduceMotion) { context, size in
            guard values.count > 1, top > 0 else { return }
            let step = size.width / CGFloat(WidgetSystemStats.length - 1)
            let startX = size.width - step * CGFloat(values.count - 1)
            func y(_ value: Double) -> CGFloat {
                size.height - 2 - CGFloat(min(1, max(0, value / top))) * (size.height - 4)
            }
            var line = Path()
            for (index, value) in values.enumerated() {
                let point = CGPoint(x: startX + step * CGFloat(index), y: y(value))
                if index == 0 { line.move(to: point) } else { line.addLine(to: point) }
            }
            var fill = line
            fill.addLine(to: CGPoint(x: size.width, y: size.height))
            fill.addLine(to: CGPoint(x: startX, y: size.height))
            fill.closeSubpath()
            context.fill(
                fill,
                with: .linearGradient(
                    Gradient(colors: [TranscriberTheme.chartSeries.opacity(TranscriberTheme.opacityMedium), TranscriberTheme.chartSeries.opacity(0)]),
                    startPoint: .zero,
                    endPoint: CGPoint(x: 0, y: size.height)
                )
            )
            context.stroke(line, with: .color(TranscriberTheme.chartSeries), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
        }
        .accessibilityHidden(true)
    }
}

// MARK: - 12. DICTATION

/// This week's dictations as one count beside a bar for each day, today's bar lit.
struct WidgetDictationView: View {
    let spot: WidgetSpot
    @ObservedObject var data: WidgetData
    let now: Date
    /// The day drawn as pointed at, for a picture.
    var initialHover: Int? = nil
    @State private var grown = false
    @State private var hovered: Int?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        WidgetTile(title: "Dictation", symbol: WidgetSpot.Kind.dictation.symbol, align: spot.align) {
            if let days = data.dictationDays {
                // A narrow tile sets the count and its words on one line over the bars, and so does
                // a low one beside them. The bars take the height that is left.
                GeometryReader { proxy in
                    if proxy.size.width < WidgetMetrics.sideBySideBars {
                        VStack(alignment: .leading, spacing: WidgetMetrics.chartGap) {
                            figure(days, oneLine: true)
                            GeometryReader { room in
                                bars(days, room: room.size.height)
                            }
                        }
                    } else {
                        HStack(alignment: .bottom, spacing: TranscriberTheme.spacing8) {
                            figure(days, oneLine: proxy.size.height < WidgetMetrics.figureStack)
                            Spacer(minLength: 0)
                            bars(days, room: proxy.size.height)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    }
                }
            } else {
                WidgetMessage(text: "No dictation history yet")
            }
        }
    }

    private func figure(_ days: [Int], oneLine: Bool) -> some View {
        let layout = oneLine
            ? AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: WidgetMetrics.rowSpacing))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: WidgetMetrics.tightSpacing))
        return layout {
            WidgetFigure(text: days.reduce(0, +).formatted(), size: WidgetMetrics.valueDigits)
            WidgetDetail("This week")
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(days.reduce(0, +)) dictations this week")
    }

    /// The height of the bars in `room`, and whether the weekday letters stand under them. The
    /// letters leave before the bars would flatten into a row of dashes.
    static func chart(room: CGFloat) -> (bars: CGFloat, letters: Bool) {
        let under = WidgetMetrics.chartGap + WidgetMetrics.weekdayLine
        let letters = room - under >= WidgetMetrics.barsLeast
        return (min(WidgetMetrics.barsHeight, max(WidgetMetrics.barMinHeight, letters ? room - under : room)), letters)
    }

    /// "Thu, 5 dictations", for the day under the pointer.
    static func tooltip(_ count: Int, on day: Date) -> String {
        "\(day.formatted(.dateTime.weekday(.abbreviated))), \(count) dictation\(count == 1 ? "" : "s")"
    }

    private func bars(_ days: [Int], room: CGFloat) -> some View {
        let calendar = Calendar.current
        let dates = WidgetData.weekDays(of: now, calendar: calendar)
        let letters = calendar.veryShortStandaloneWeekdaySymbols
        let most = max(1, days.max() ?? 1)
        let slot = WidgetMetrics.barWidth + WidgetMetrics.barGap
        let chart = Self.chart(room: room)
        let under = chart.letters ? WidgetMetrics.chartGap + WidgetMetrics.weekdayLine : 0
        return HStack(alignment: .bottom, spacing: 0) {
            ForEach(days.indices, id: \.self) { index in
                let date = dates.indices.contains(index) ? dates[index] : nil
                let isToday = date.map { calendar.isDate($0, inSameDayAs: now) } ?? false
                let height = max(WidgetMetrics.barMinHeight, chart.bars * CGFloat(days[index]) / CGFloat(most))
                VStack(spacing: WidgetMetrics.chartGap) {
                    Capsule()
                        .fill(isToday ? TranscriberTheme.successText
                            : days[index] > 0 ? TranscriberTheme.chartCategoryRest : TranscriberTheme.chartTrack)
                        .frame(width: WidgetMetrics.barWidth, height: grown || reduceMotion ? height : WidgetMetrics.barMinHeight)
                        .animation(TranscriberChartMotion.barAnimation(index: index, count: days.count, reduceMotion: reduceMotion),
                                   value: grown)
                        .frame(height: chart.bars, alignment: .bottom)
                    if chart.letters {
                        Text(date.map { letters[calendar.component(.weekday, from: $0) - 1] } ?? "")
                            .font(isToday ? TranscriberTheme.sectionHeading() : TranscriberTheme.metadataRegular())
                            .foregroundStyle(isToday ? TranscriberTheme.textPrimary : TranscriberTheme.chartAxisLabel)
                            .fixedSize()
                            .frame(height: WidgetMetrics.weekdayLine)
                    }
                }
                .frame(width: slot)
                .opacity(hovered == nil || hovered == index ? 1 : TranscriberChartMetrics.dimmedOpacity)
                .contentShape(Rectangle())
                .onHover { inside in
                    withAnimation(TranscriberChartMotion.tooltipAnimation(reduceMotion: reduceMotion)) {
                        if inside { hovered = index } else if hovered == index { hovered = nil }
                    }
                }
            }
        }
        .overlay(alignment: .top) {
            if let hovered, days.indices.contains(hovered), dates.indices.contains(hovered) {
                let width = slot * CGFloat(days.count)
                // The tooltip stays inside the chart column, so it never covers the count and its
                // caption beside the bars, at any bar under the pointer.
                WidgetChartTooltip(text: Self.tooltip(days[hovered], on: dates[hovered]))
                    .transcriberChartTooltip(x: (CGFloat(hovered) + 0.5) * slot,
                                             y: WidgetMetrics.tooltipTop(bars: chart.bars, chart: chart.bars + under),
                                             within: 0...width)
                    .transition(.opacity)
            }
        }
        .accessibilityHidden(true)
        .onAppear {
            grown = true
            if let initialHover { hovered = initialHover }
        }
    }
}

/// The label a chart in a tile shows over the bar under the pointer, in the look of the charts' own.
private struct WidgetChartTooltip: View {
    let text: String

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: TranscriberChartMetrics.tooltipCornerRadius)
        Text(text)
            .font(TranscriberTheme.sectionHeading())
            .monospacedDigit()
            .foregroundStyle(TranscriberTheme.textPrimary)
            .padding(.horizontal, TranscriberTheme.spacing8)
            .padding(.vertical, TranscriberTheme.spacing4)
            .background(TranscriberTheme.backgroundBase, in: shape)
            .overlay { shape.strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline) }
            .fixedSize()
            .allowsHitTesting(false)
    }
}

// MARK: - 13. WEATHER

/// The words for the sky, from the WMO code the forecast gives, grouped as its symbol is.
enum WidgetWeatherCopy {
    static func condition(_ code: Int) -> String {
        switch code {
        case 0: return "Clear"
        case 1: return "Mostly clear"
        case 2: return "Partly cloudy"
        case 45, 48: return "Fog"
        case 51...57: return "Drizzle"
        case 61...67, 80...82: return "Rain"
        case 71...77, 85, 86: return "Snow"
        case 95...99: return "Thunderstorm"
        default: return "Cloudy"
        }
    }

    /// The city leads, so a narrow tile cuts the sky's words before the place.
    static func line(city: String, code: Int) -> String { "\(city) · \(condition(code))" }
}

private struct WidgetWeatherView: View {
    let spot: WidgetSpot
    @ObservedObject var data: WidgetData
    let live: Bool
    @AppStorage(WidgetData.cityKey) private var city = ""
    @AppStorage(WidgetData.weatherConsentKey) private var lookupAllowed = false
    @Environment(\.widgetTile) private var tile

    var body: some View {
        WidgetTile(title: WidgetSpot.Kind.weather.label, symbol: WidgetSpot.Kind.weather.symbol, align: spot.align) {
            if let weather = data.weather {
                // A low tile closes up the lines, so the sunset stays and the card keeps its height.
                ViewThatFits(in: .vertical) {
                    forecast(weather, spacing: WidgetMetrics.tightSpacing)
                    forecast(weather, spacing: 0)
                }
            } else {
                missing(data.weatherGap(city: city, lookupAllowed: lookupAllowed))
            }
        }
    }

    /// The picture of the sky leaves before the words beside it are cut.
    private func forecast(_ weather: WidgetData.Weather, spacing: CGFloat) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 0) {
                reading(weather, spacing: spacing)
                Spacer(minLength: TranscriberTheme.spacing8)
                TranscriberStoredIcon(symbol: WidgetData.symbol(weather.code), size: WidgetMetrics.artwork)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .accessibilityHidden(true)
            }
            reading(weather, spacing: spacing)
        }
    }

    private func reading(_ weather: WidgetData.Weather, spacing: CGFloat) -> some View {
        let line = WidgetWeatherCopy.line(city: weather.city, code: weather.code)
        return VStack(alignment: .leading, spacing: spacing) {
            WidgetFigure(text: "\(Int(weather.temperature.rounded()))°", size: WidgetMetrics.valueDigits)
            WidgetDetail(line)
                .help(line)
            if let sunset = weather.sunset {
                WidgetDetail("Sunset \(WidgetDateFormatting.time(sunset))", ink: TranscriberTheme.textTertiary)
            }
        }
    }

    @ViewBuilder private func missing(_ gap: WidgetData.WeatherGap) -> some View {
        switch gap {
        case .noCity, .lookupOff:
            WidgetMessage(text: gap.text, action: tile.onEdit == nil ? nil : "Edit widgets") { tile.onEdit?() }
        case .reading:
            WidgetMessage(text: gap.text)
        case .failed:
            WidgetMessage(text: gap.text, action: "Try again") {
                if live { Task { await data.refreshWeather(force: true) } }
            }
        }
    }
}

// MARK: - 14. MUSIC

private struct WidgetMusicView: View {
    let spot: WidgetSpot
    @ObservedObject var data: WidgetData
    let live: Bool
    let now: Date

    var body: some View {
        if spot.look == "compact" {
            Group {
                if data.musicBlocked { blocked } else { song }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        } else {
            WidgetTile(title: spot.options?.label.flatMap { $0.isEmpty ? nil : $0 } ?? "Music",
                       symbol: WidgetSpot.Kind.music.symbol, align: spot.align, detail: data.track?.app) {
                if data.musicBlocked {
                    blocked
                } else {
                    // A low tile gives up height before size: the times move onto the line of the
                    // bar and the buttons get smaller, then the times go beside the buttons in the
                    // room of the note glyph, which says nothing the header does not, and last the
                    // title and the artist share a line. Play, previous, next and the bar stay in
                    // every form.
                    ViewThatFits(in: .vertical) {
                        player(buttons: .regular, times: .below, spacing: TranscriberTheme.spacing8)
                        player(buttons: .compact, times: .beside, spacing: TranscriberTheme.spacing4)
                        player(buttons: .compact, times: .withButtons, spacing: TranscriberTheme.spacing4)
                        player(buttons: .compact, times: .withButtons, spacing: TranscriberTheme.spacing2, joined: true)
                    }
                }
            }
        }
    }

    private func player(buttons: TranscriberIconButtonStyle.Size, times: WidgetSongProgress.Times,
                        spacing: CGFloat, joined: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: spacing) {
            if let track = data.track {
                // Without the note glyph nothing stands beside the words, so no gap is held for it
                // and the time ends where the bar ends.
                HStack(alignment: .top, spacing: times == .withButtons ? 0 : TranscriberTheme.spacing8) {
                    if times != .withButtons { artwork }
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                        if joined {
                            joinedLine(track)
                        } else {
                            Text(track.title)
                                .font(TranscriberTheme.calloutMedium())
                                .lineLimit(1)
                            WidgetDetail(track.artist)
                        }
                        if times == .withButtons, track.duration > 0 {
                            HStack(spacing: TranscriberTheme.spacing2) {
                                transport(track, size: buttons, spacing: TranscriberTheme.spacing2)
                                Spacer(minLength: 0)
                                WidgetSongTimes(position: track.position(at: now), duration: track.duration)
                            }
                        } else {
                            transport(track, size: buttons)
                        }
                    }
                    Spacer(minLength: 0)
                }
                if track.duration > 0 {
                    WidgetSongProgress(track: track, now: now, times: times) { if live { data.seek(to: $0, now: now) } }
                }
            } else {
                nothingPlaying
            }
        }
    }

    /// The title and the artist as one line. It draws a little smaller before it ends in dots, and
    /// the title stands first, so the artist gives way first. Help holds both whole.
    private func joinedLine(_ track: WidgetData.Track) -> some View {
        (Text(track.title).font(TranscriberTheme.calloutMedium())
            + Text(" · \(track.artist)")
            .font(TranscriberTheme.caption())
            .foregroundStyle(TranscriberTheme.textSecondary))
            .lineLimit(1)
            .minimumScaleFactor(WidgetMetrics.joinedLineLeastScale)
            .help("\(track.title) · \(track.artist)")
    }

    /// macOS refused the control of the players, which only its own settings can change.
    private var blocked: some View {
        WidgetMessage(text: "macOS blocks control of Spotify and Music", action: "Review access") {
            if live { data.openMusicSettings?() }
        }
    }

    /// The compact look keeps one row, with the way to pause as a bare glyph.
    @ViewBuilder private var song: some View {
        if let track = data.track {
            HStack(spacing: TranscriberTheme.spacing8) {
                artwork
                lines(track.title, track.artist)
                Spacer(minLength: 0)
                playPauseButton(track)
            }
        } else {
            nothingPlaying
        }
    }

    private var nothingPlaying: some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            artwork
            lines("Nothing playing", "Spotify or Music")
        }
    }

    /// The transport under the artist: previous, pause and next as bare glyphs on the shared quiet
    /// icon button, in one row, with no boxed button face of their own.
    private func transport(_ track: WidgetData.Track, size: TranscriberIconButtonStyle.Size,
                           spacing: CGFloat = TranscriberTheme.spacing8) -> some View {
        HStack(spacing: spacing) {
            Button {
                if live { data.stepTrack(to: false) }
            } label: {
                TranscriberIcon(.arrowLeft, size: TranscriberTheme.glyphSmall, weight: .state)
            }
            .buttonStyle(.transcriberIcon(size: size, tone: .quiet))
            .accessibilityLabel("Previous track")
            .help("Previous track")
            playPauseButton(track, size: size)
            Button {
                if live { data.stepTrack(to: true) }
            } label: {
                TranscriberIcon(.arrowRight, size: TranscriberTheme.glyphSmall, weight: .state)
            }
            .buttonStyle(.transcriberIcon(size: size, tone: .quiet))
            .accessibilityLabel("Next track")
            .help("Next track")
        }
    }

    private func playPauseButton(_ track: WidgetData.Track, size: TranscriberIconButtonStyle.Size = .regular) -> some View {
        Button {
            if live { data.playPause() }
        } label: {
            TranscriberIcon(track.playing ? .pause : .play, size: TranscriberTheme.glyphSmall, weight: .state)
        }
        .buttonStyle(.transcriberIcon(size: size, tone: .quiet))
        .accessibilityLabel(track.playing ? "Pause" : "Play")
        .help(track.playing ? "Pause" : "Play")
    }

    private var artwork: some View {
        TranscriberStoredIcon(symbol: "music.note", size: TranscriberTheme.glyphMedium)
            .foregroundStyle(TranscriberTheme.textSecondary)
            .frame(width: WidgetMetrics.artwork, height: WidgetMetrics.artwork)
            .background(TranscriberTheme.surfaceSelected, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
            .accessibilityHidden(true)
    }

    private func lines(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
            Text(title)
                .font(TranscriberTheme.calloutMedium())
                .lineLimit(1)
            WidgetDetail(detail)
        }
    }
}

/// The played and the whole time on one line, for a tile too low to give the bar a line of times.
/// A narrow row keeps the played time alone, then nothing, so a time is never cut. The bar speaks
/// both, so the words stay silent.
struct WidgetSongTimes: View {
    let position: Double
    let duration: Double

    var body: some View {
        ViewThatFits(in: .horizontal) {
            line("\(WidgetDateFormatting.clock(position)) / \(WidgetDateFormatting.clock(duration))")
            line(WidgetDateFormatting.clock(position))
            Color.clear.frame(width: 0, height: 0)
        }
        .accessibilityHidden(true)
    }

    private func line(_ text: String) -> some View {
        Text(text)
            .font(TranscriberTheme.metadataRegular())
            .monospacedDigit()
            .foregroundStyle(TranscriberTheme.textTertiary)
            .lineLimit(1)
            .fixedSize()
    }
}

/// Where the song is. A click or a drag moves it, and so do the left and right arrows while the
/// keyboard is on it.
private struct WidgetSongProgress: View {
    /// Where the played and the whole time stand: under the bar, at its two ends, or beside the
    /// buttons above it.
    enum Times { case below, beside, withButtons }

    let track: WidgetData.Track
    let now: Date
    var times = Times.below
    let onSeek: (Double) -> Void
    @Environment(\.widgetTile) private var tile
    @FocusState private var isFocused: Bool

    private var position: Double { track.position(at: now) }

    var body: some View {
        switch times {
        case .below:
            VStack(spacing: WidgetMetrics.tightSpacing) {
                bar
                HStack {
                    time(position)
                    Spacer(minLength: 0)
                    time(track.duration)
                }
            }
        case .beside:
            HStack(spacing: TranscriberTheme.spacing8) {
                time(position)
                bar
                time(track.duration)
            }
        case .withButtons:
            bar
        }
    }

    /// The bar speaks the position and the length, so the drawn times stay silent.
    private func time(_ seconds: TimeInterval) -> some View {
        Text(WidgetDateFormatting.clock(seconds))
            .font(TranscriberTheme.metadataRegular())
            .monospacedDigit()
            .foregroundStyle(TranscriberTheme.textTertiary)
            .accessibilityHidden(true)
    }

    private var bar: some View {
        WidgetProgress(fraction: position / track.duration)
            .overlay {
                GeometryReader { proxy in
                    Color.clear
                        .contentShape(Rectangle().inset(by: -WidgetMetrics.tightSpacing))
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onEnded { value in
                                    let share = Double(min(max(0, value.location.x / max(1, proxy.size.width)), 1))
                                    onSeek(share * track.duration)
                                }
                        )
                }
            }
            // The editor's board has keys of its own, so there the song takes none.
            .focusable(!tile.isEditing)
            .focused($isFocused)
            .focusEffectDisabled()
            .transcriberFocusRing(Capsule(), isFocused: isFocused)
            .onKeyPress(.leftArrow) { step(-1) }
            .onKeyPress(.rightArrow) { step(1) }
            .accessibilityElement()
            .accessibilityLabel("Playback progress")
            .accessibilityValue("\(WidgetDateFormatting.clock(position)) of \(WidgetDateFormatting.clock(track.duration))")
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: _ = step(1)
                case .decrement: _ = step(-1)
                @unknown default: break
                }
            }
    }

    private func step(_ direction: Double) -> KeyPress.Result {
        onSeek(max(0, position + direction * WidgetMetrics.seekStep))
        return .handled
    }
}
