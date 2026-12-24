// ───────────────────────────────────────────────────────────────
// MODULE: Launch Profiling
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import os

/// Times the parts of an app start as signposts for Instruments, and writes one line at the end so
/// a normal start can be read back from the system log. Names and numbers only, never content.
@MainActor
enum LaunchProfiling {
    private static let signposter = OSSignposter(subsystem: "com.skilled.transcriber.native", category: .pointsOfInterest)
    private static let logger = Logger(subsystem: "com.skilled.transcriber.native", category: "Launch")
    private static var parts: [(name: String, milliseconds: Double)] = []

    static func measure<T>(_ name: StaticString, _ work: () throws -> T) rethrows -> T {
        let interval = signposter.beginInterval(name)
        let start = ContinuousClock.now
        defer {
            signposter.endInterval(name, interval)
            let elapsed = (ContinuousClock.now - start).components
            parts.append(("\(name)", Double(elapsed.seconds) * 1000 + Double(elapsed.attoseconds) / 1e15))
        }
        return try work()
    }

    /// Writes the line and forgets the parts. A part inside another one is listed before it.
    static func finish(launchedAt: Date? = NSRunningApplication.current.launchDate, now: Date = Date()) {
        let line = summary(parts, sinceLaunch: launchedAt.map { now.timeIntervalSince($0) })
        parts.removeAll()
        logger.notice("\(line, privacy: .public)")
    }

    nonisolated static func summary(_ parts: [(name: String, milliseconds: Double)], sinceLaunch: TimeInterval?) -> String {
        let total = sinceLaunch.map { "start ready after \(Int(($0 * 1000).rounded())) ms" } ?? "start ready"
        let list = parts.map { "\($0.name) \(Int($0.milliseconds.rounded()))" }
        return ([total] + list).joined(separator: ", ")
    }
}
