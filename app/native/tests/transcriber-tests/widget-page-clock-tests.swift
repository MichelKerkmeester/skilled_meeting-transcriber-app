// ───────────────────────────────────────────────────────────────
// MODULE: Widget Page Clock Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import os
import SwiftUI
import Testing
@testable import TranscriberApp

/// The clocks of the Widgets page: which clock each kind needs, the minute clock on the minute,
/// a clock that runs only while its tiles are on screen, and the fresh time a wake or a change
/// of the system clock publishes. Every date and folder here is invented.
@Suite("Widget page clock", .serialized)
struct WidgetPageClockTests {
    @Test("every kind names the clock its tile needs")
    func everyKindNamesItsClock() {
        let expected: [WidgetSpot.Kind: WidgetPageClockCadence] = [
            .clock: .minute,
            .calendar: .minute,
            .upNext: .minute,
            .reminders: .minute,
            .systemStats: .minute,
            .dictation: .minute,
            .weather: .minute,
            .music: .second,
            .bluetooth: .minute,
        ]
        // The dictionary names every kind, so a new kind fails here until it is placed.
        #expect(Set(expected.keys) == Set(WidgetSpot.Kind.allCases))
        for kind in WidgetSpot.Kind.allCases {
            #expect(WidgetSpot(kind: kind).pageClockCadence == expected[kind], "kind \(kind)")
        }
        // The looks that show seconds or a running time take the second clock, and the compact
        // music row, which shows no position, does not.
        #expect(WidgetSpot(kind: .upNext, look: "countdown").pageClockCadence == .second)
        #expect(WidgetSpot(kind: .upNext, look: "next").pageClockCadence == .minute)
        #expect(WidgetSpot(kind: .music, look: "bar").pageClockCadence == .second)
        #expect(WidgetSpot(kind: .music, look: "compact").pageClockCadence == .minute)
        #expect(WidgetSpot(kind: .clock, look: "date").pageClockCadence == .minute)
        #expect(WidgetSpot(kind: .clock, look: "world").pageClockCadence == .minute)
        #expect(WidgetSpot(kind: .clock, look: "month").pageClockCadence == .minute)
        #expect(WidgetSpot(kind: .calendar, look: "prep").pageClockCadence == .minute)
    }

    @Test("the minute clock waits for the next minute boundary")
    func minuteWaitsForTheBoundary() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Amsterdam"))
        func date(_ hour: Int, _ minute: Int, _ second: Int) throws -> Date {
            try #require(calendar.date(from: DateComponents(year: 2027, month: 3, day: 9,
                                                            hour: hour, minute: minute, second: second)))
        }
        let midMinute = try date(12, 34, 56)
        let onMinute = try date(12, 34, 0)
        let lastSecond = try date(12, 34, 59)
        let beforeMidnight = try date(23, 59, 30)
        #expect(WidgetPageClock.delayToNextMinute(from: midMinute, calendar: calendar) == 4)
        #expect(WidgetPageClock.delayToNextMinute(from: onMinute, calendar: calendar) == 60)
        #expect(WidgetPageClock.delayToNextMinute(from: lastSecond, calendar: calendar) == 1)
        #expect(WidgetPageClock.delayToNextMinute(from: beforeMidnight, calendar: calendar) == 30)
    }

    @Test("a clock runs only while its tiles are on screen")
    @MainActor
    func runsOnlyWhileWatched() {
        let clock = WidgetPageClock(cadence: .minute)
        #expect(!clock.isRunning && clock.watcherCount == 0)
        clock.start()
        #expect(clock.isRunning && clock.watcherCount == 1)
        #expect(abs(clock.now.timeIntervalSince(Date())) < 5)
        // A second tile on the same clock adds a watcher, not a second timer.
        clock.start()
        #expect(clock.isRunning && clock.watcherCount == 2)
        clock.stop()
        #expect(clock.isRunning && clock.watcherCount == 1)
        clock.stop()
        #expect(!clock.isRunning && clock.watcherCount == 0)
    }

    @Test("a wake or a changed system clock publishes the true time at once, and a stopped clock ignores both")
    @MainActor
    func notificationsPublishAtOnce() async throws {
        let clock = WidgetPageClock(cadence: .minute)
        clock.start()
        let before = clock.now
        NSWorkspace.shared.notificationCenter.post(name: NSWorkspace.didWakeNotification, object: nil)
        NotificationCenter.default.post(name: .NSSystemClockDidChange, object: nil)
        try await Task.sleep(for: .milliseconds(200))
        #expect(clock.now > before)
        clock.stop()
        let stopped = clock.now
        NSWorkspace.shared.notificationCenter.post(name: NSWorkspace.didWakeNotification, object: nil)
        NotificationCenter.default.post(name: .NSSystemClockDidChange, object: nil)
        try await Task.sleep(for: .milliseconds(200))
        #expect(clock.now == stopped)
    }

    @Test("the tick driver keeps the sources at their present pace, once a second")
    @MainActor
    func tickDriverKeepsItsPace() async throws {
        let clock = WidgetPageClock(cadence: .second)
        let ticks = OSAllocatedUnfairLock(initialState: 0)
        let probe = RenderedViewProbe(
            WidgetPageTickDriver(clock: clock) { _, _ in ticks.withLock { $0 += 1 } },
            width: 40, height: 40)
        defer { probe.close() }
        await probe.settle()
        try await Task.sleep(for: .milliseconds(2_600))
        await probe.settle()
        // Once a second over two and a half seconds, with room for a busy machine.
        let count = ticks.withLock { $0 }
        #expect(count >= 1 && count <= 6, "ticks in 2.6 s: \(count)")
        #expect(clock.isRunning)
    }
}
