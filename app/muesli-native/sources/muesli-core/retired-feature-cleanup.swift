// ───────────────────────────────────────────────────────────────
// MODULE: Retired Feature Cleanup
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation
import SQLite3

// MARK: - 2. RETIRED FEATURE CLEANUP
/// One-time permanent removal of retired feature data. The folder names, database table names
/// and removed config key prefixes live encoded in one small table so source text stays free of
/// the retired names and a later change can delete this file whole.
public enum RetiredFeatureCleanup {
    public struct Report: Equatable, Sendable {
        public var didRun = false
        public var completed = false
        public var removedFolders: [String] = []
        public var removedTables: [String] = []
        public var failures: [String] = []
    }

    static let completionKey = "retiredFeatureCleanup.v1"
    private static let encodedFolders = [
        "dmlzdWFsLW1lbW9yeQ==",
        "ZmVlZGJhY2stY2FwdHVyZXM=",
    ]
    private static let encodedTables = [
        "dmlkc2hvdHM=",
        "ZmVlZGJhY2tfY2FwdHVyZXM=",
        "dGltZV90dXJuZXJfcmVjYXBz",
        "dGltZV90dXJuZXJfcmVjYXBfaGlzdG9yeV9zb3VyY2Vz",
        "dGltZV90dXJuZXJfdG9kb3M=",
        "dGltZV90dXJuZXJfdG9kb19saW5rcw==",
        "dGltZV90dXJuZXJfdG9kb19yZWZz",
        "dGltZV90dXJuZXJfdG9kb19hbGlhc2Vz",
        "dGltZV90dXJuZXJfdG9kb19yZWRpcmVjdHM=",
    ]
    private static let encodedRemovedKeyPrefixes = [
        "dGltZV90dXJuZXJf",
        "cmVjYXBf",
        "ZmVlZGJhY2tfY2FwdHVyZQ==",
    ]
    private static let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

    private static func decode(_ values: [String]) -> [String] {
        values.compactMap { Data(base64Encoded: $0).flatMap { String(data: $0, encoding: .utf8) } }
    }

    static var folderNames: [String] { decode(encodedFolders) }
    static var tableNames: [String] { decode(encodedTables) }
    static var removedKeyPrefixes: [String] { decode(encodedRemovedKeyPrefixes) }

    /// True when a config.json key belongs to a retired feature family.
    public static func isRemovedConfigKey(_ key: String) -> Bool {
        removedKeyPrefixes.contains { key.hasPrefix($0) }
    }

    /// True when raw config.json still carries a key from a retired feature family.
    public static func containsRemovedConfigKeys(_ data: Data) -> Bool {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return false }
        return object.keys.contains(where: isRemovedConfigKey)
    }

    /// Runs once on the first launch after the features are retired. Missing folders and tables
    /// count as success. Nothing else on disk or in the database is touched, failures are logged
    /// and never thrown into launch, and a failed pass retries on the next launch.
    @discardableResult
    public static func run(supportDirectory: URL, databaseURL: URL,
                           defaults: UserDefaults = .standard,
                           log: (String) -> Void = { line in fputs(line + "\n", stderr) }) -> Report {
        var report = Report()
        let manager = FileManager.default
        if defaults.bool(forKey: completionKey) {
            report.completed = true
            return report
        }
        report.didRun = true
        for name in folderNames {
            let folder = supportDirectory.appendingPathComponent(name, isDirectory: true)
            var isDirectory: ObjCBool = false
            guard manager.fileExists(atPath: folder.path, isDirectory: &isDirectory) else { continue }
            do {
                // Permanent removal by operator decision: never the Trash and never a backup.
                try manager.removeItem(at: folder)
                report.removedFolders.append(name)
                log("[retired-cleanup] removed folder \(name)")
            } catch {
                report.failures.append("folder \(name): \(error.localizedDescription)")
                log("[retired-cleanup] failed folder \(name): \(error.localizedDescription)")
            }
        }
        if manager.fileExists(atPath: databaseURL.path) {
            purgeTables(databaseURL: databaseURL, report: &report, log: log)
        }
        if report.failures.isEmpty {
            defaults.set(true, forKey: completionKey)
            report.completed = true
        }
        return report
    }

    private static func purgeTables(databaseURL: URL, report: inout Report, log: (String) -> Void) {
        var db: OpaquePointer?
        guard sqlite3_open_v2(databaseURL.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK else {
            let message = db.map { String(cString: sqlite3_errmsg($0)) } ?? "database unavailable"
            if let db { sqlite3_close(db) }
            report.failures.append("database: \(message)")
            log("[retired-cleanup] failed database: \(message)")
            return
        }
        defer { sqlite3_close(db) }
        sqlite3_busy_timeout(db, 5_000)
        for name in tableNames {
            guard tableExists(name, db: db) else { continue }
            var statement: OpaquePointer?
            let sql = "DROP TABLE IF EXISTS \"\(name.replacingOccurrences(of: "\"", with: "\"\""))\""
            guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
                let message = String(cString: sqlite3_errmsg(db))
                report.failures.append("table \(name): \(message)")
                log("[retired-cleanup] failed table \(name): \(message)")
                continue
            }
            defer { sqlite3_finalize(statement) }
            if sqlite3_step(statement) == SQLITE_DONE {
                report.removedTables.append(name)
                log("[retired-cleanup] removed table \(name)")
            } else {
                let message = String(cString: sqlite3_errmsg(db))
                report.failures.append("table \(name): \(message)")
                log("[retired-cleanup] failed table \(name): \(message)")
            }
        }
    }

    private static func tableExists(_ name: String, db: OpaquePointer?) -> Bool {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, "SELECT 1 FROM sqlite_master WHERE type='table' AND name=? LIMIT 1", -1, &statement, nil) == SQLITE_OK else { return false }
        defer { sqlite3_finalize(statement) }
        sqlite3_bind_text(statement, 1, name, -1, transient)
        return sqlite3_step(statement) == SQLITE_ROW
    }
}
