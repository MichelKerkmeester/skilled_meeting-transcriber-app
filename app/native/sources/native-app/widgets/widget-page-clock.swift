// ───────────────────────────────────────────────────────────────
// MODULE: Widget Page Clock
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Combine
import Foundation
import SwiftUI

/// The pace a tile's clock keeps on the Widgets page.
enum WidgetPageClockCadence: Equatable, Sendable {
    case second
    case minute
}

extension WidgetSpot {
    /// The clock this tile needs on the page: by the second when the tile shows seconds or a
    /// running time, by the minute for the rest. The countdown counts down in seconds and the
    /// music bar shows the running position in seconds, so those looks take the second clock.
    /// Every other look reads in minutes or coarser, so the minute clock keeps it current.
    var pageClockCadence: WidgetPageClockCadence {
        switch (kind, look) {
        case (.upNext, "countdown"): return .second
        case (.music, "compact"): return .minute
        case (.music, _): return .second
        default: return .minute
        }
    }
}

/// The clock a tile on the Widgets page reads. One clock per cadence is shared and runs only
/// while tiles that need it are on screen. Each fire publishes the true time, the minute clock
/// on the minute, and a wake, a change of the system clock or a return to the app publishes at
/// once, so no tile keeps showing a time from before today.
@MainActor
final class WidgetPageClock: ObservableObject {
    /// The shared clock for a cadence.
    static func shared(_ cadence: WidgetPageClockCadence) -> WidgetPageClock {
        cadence == .second ? second : minute
    }

    private static let second = WidgetPageClock(cadence: .second)
    private static let minute = WidgetPageClock(cadence: .minute)

    @Published private(set) var now: Date

    private let cadence: WidgetPageClockCadence
    private var watchers = 0
    private var timer: Timer?
    private var observers: [(center: NotificationCenter, token: NSObjectProtocol)] = []

    init(cadence: WidgetPageClockCadence) {
        self.cadence = cadence
        now = Date()
    }

    var watcherCount: Int { watchers }
    var isRunning: Bool { timer != nil }

    func start() {
        watchers += 1
        guard timer == nil else { return }
        now = Date()
        schedule()
        installObservers()
    }

    func stop() {
        watchers = max(0, watchers - 1)
        guard watchers == 0 else { return }
        timer?.invalidate()
        timer = nil
        for (center, token) in observers { center.removeObserver(token) }
        observers = []
    }

    /// The wait from `now` to the next minute boundary, so the minute clock fires on the minute.
    nonisolated static func delayToNextMinute(from now: Date, calendar: Calendar = .current) -> TimeInterval {
        guard let start = calendar.dateInterval(of: .minute, for: now)?.start,
              let next = calendar.date(byAdding: .minute, value: 1, to: start) else { return 60 }
        return max(0, next.timeIntervalSince(now))
    }

    /// Publishes the true time and lays the next fire on the cadence.
    private func fire() {
        now = Date()
        schedule()
    }

    /// Lays the next fire: in a second for the second clock, on the next minute boundary for the
    /// minute clock, so the minute clock fires on the minute whatever the drift.
    private func schedule() {
        timer?.invalidate()
        let delay: TimeInterval
        switch cadence {
        case .second: delay = 1
        case .minute: delay = Self.delayToNextMinute(from: Date())
        }
        let timer = Timer(timeInterval: max(0.05, delay), repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.fire() }
        }
        timer.tolerance = cadence == .second ? 0.25 : 0.05
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    /// A wake, a changed system clock or a return to the app publishes the true time at once
    /// and lays the next fire again, so no tile shows a time from before today.
    private func installObservers() {
        let workspace = NSWorkspace.shared.notificationCenter
        let center = NotificationCenter.default
        observers = [
            (workspace, workspace.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.fire() }
            }),
            (center, center.addObserver(forName: .NSSystemClockDidChange, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.fire() }
            }),
            (center, center.addObserver(forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.fire() }
            }),
        ]
    }
}

/// A tile's own clock on the page. The content is rebuilt only when this clock publishes, so a
/// tile that shows no seconds does not redraw when a neighbour's second passes. A fixed now
/// draws that moment for pictures and tests and starts no clock.
struct WidgetPageClockView<Content: View>: View {
    let fixedNow: Date?
    @ObservedObject private var clock: WidgetPageClock
    @ViewBuilder let content: (Date) -> Content

    init(cadence: WidgetPageClockCadence, fixedNow: Date? = nil, clock: WidgetPageClock? = nil,
         @ViewBuilder content: @escaping (Date) -> Content) {
        self.fixedNow = fixedNow
        _clock = ObservedObject(wrappedValue: clock ?? .shared(cadence))
        self.content = content
    }

    var body: some View {
        Group {
            if let fixedNow {
                content(fixedNow)
            } else {
                content(clock.now)
            }
        }
        .onAppear { if fixedNow == nil { clock.start() } }
        .onDisappear { if fixedNow == nil { clock.stop() } }
    }
}

/// Keeps the page's sources at their present pace, once a second, on the second clock, without
/// rebuilding the tiles around it. It draws nothing and takes no room.
struct WidgetPageTickDriver: View {
    @ObservedObject private var clock: WidgetPageClock
    let onTick: (Date, Date) -> Void

    // A default argument is worked out outside the main actor, where the shared clock is out of reach.
    init(clock: WidgetPageClock? = nil, onTick: @escaping (Date, Date) -> Void) {
        _clock = ObservedObject(wrappedValue: clock ?? .shared(.second))
        self.onTick = onTick
    }

    var body: some View {
        Color.clear
            .frame(width: 0, height: 0)
            .onAppear { clock.start() }
            .onDisappear { clock.stop() }
            .onChange(of: clock.now) { old, now in onTick(old, now) }
    }
}
