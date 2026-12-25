// ───────────────────────────────────────────────────────────────
// MODULE: Performance Counters
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

/// Counts work that should happen rarely, so a test can prove that it did not happen. Counts are
/// exact on a busy machine, where times are not. A release build counts nothing.
public enum PerformanceCounters {
    /// What is counted. A file that counts something of its own adds its name in an extension.
    public struct Name: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }

        /// A library connection opened on the main thread, which parses the whole schema again.
        public static let mainThreadConnection = Name(rawValue: "mainThreadConnection")
        /// A meeting or dictation whose words Insights analysed.
        public static let insightsAnalysis = Name(rawValue: "insightsAnalysis")
        /// A search of all history, counted with `countWithThread`.
        public static let globalSearch = Name(rawValue: "globalSearch")
        /// The list view of the Meetings page was drawn again.
        public static let meetingsListDrawing = Name(rawValue: "meetingsListDrawing")
        /// The list view measured the words of its rows to size its columns.
        public static let listWidthMeasurement = Name(rawValue: "listWidthMeasurement")
        /// A meeting page built its transcript.
        public static let transcriptBuild = Name(rawValue: "transcriptBuild")
    }

    #if DEBUG
    private struct Key: Hashable {
        let name: Name
        let scope: String
    }

    private final class Storage: @unchecked Sendable {
        let lock = NSLock()
        var values: [Key: Int] = [:]
    }

    private static let storage = Storage()
    #endif

    /// `scope` keeps suites that run side by side apart, such as the path of their own library.
    public static func count(_ name: Name, scope: String = "", by amount: Int = 1) {
        #if DEBUG
        storage.lock.withLock { storage.values[Key(name: name, scope: scope), default: 0] += amount }
        #endif
    }

    /// Counts in `scope`, and in `mainThread(scope)` as well when it runs on the main thread, where
    /// the work delays the next drawing.
    public static func countWithThread(_ name: Name, scope: String = "") {
        count(name, scope: scope)
        if Thread.isMainThread { count(name, scope: mainThread(scope)) }
    }

    /// The scope that holds the main thread's part of `scope`.
    public static func mainThread(_ scope: String) -> String { scope + "|main thread" }

    /// How often `name` was counted since the start of the process, always 0 in a release build.
    public static func value(_ name: Name, scope: String = "") -> Int {
        #if DEBUG
        return storage.lock.withLock { storage.values[Key(name: name, scope: scope), default: 0] }
        #else
        return 0
        #endif
    }
}
