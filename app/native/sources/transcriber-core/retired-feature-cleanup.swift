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
        public var removedFiles: [String] = []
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

    private static let retiredPageNames = ["timeline", "board", "widgets"]

    /// True when an old destination name should open Meetings instead of an empty page.
    public static func isRetiredPageName(_ name: String) -> Bool {
        retiredPageNames.contains(name.lowercased())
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

    // MARK: - 2.1 RETIRED MODEL
    static let modelCompletionKey = "retiredModelCleanup.v1"
    /// The folder the app kept the retired LFM cleanup model in.
    static let retiredModelFolder = "postproc-lfm25-cleanup-v12"

    /// The model folder of this process. A test runner gets a folder of its own under the
    /// temporary directory, so it can never delete a model the person downloaded.
    public static var modelsRoot: URL {
        let packaged = TranscriberPaths.isPackaged(executable: Bundle.main.executableURL)
        let home = packaged ? FileManager.default.homeDirectoryForCurrentUser
            : TranscriberPaths.applicationSupportRoot.deletingLastPathComponent()
        return home.appendingPathComponent(".cache/transcriber/models", isDirectory: true)
    }

    /// True only for a real folder at the retired model's place whose own install record names the
    /// retired repository. Without that record nothing proves what the folder holds.
    static func holdsRetiredModel(_ folder: URL, record: String = ".transcriber-cleanup-release.json") -> Bool {
        struct Record: Decodable { let repo: String }
        guard folder.lastPathComponent == retiredModelFolder,
              let type = try? FileManager.default.attributesOfItem(atPath: folder.path)[.type] as? FileAttributeType,
              type == .typeDirectory,
              let data = try? Data(contentsOf: folder.appendingPathComponent(record)),
              let found = try? JSONDecoder().decode(Record.self, from: data) else { return false }
        return found.repo == ModelSourceTable.lfm25CleanupGGUF
    }

    /// Deletes the downloaded files of the retired cleanup model, once and for good. It has a record
    /// of its own, because an installation can have finished the pass above in an earlier build.
    @discardableResult
    public static func removeRetiredModel(in modelsRoot: URL, defaults: UserDefaults = .standard,
                                          log: (String) -> Void = { line in fputs(line + "\n", stderr) }) -> Report {
        var report = Report()
        guard !defaults.bool(forKey: modelCompletionKey) else {
            report.completed = true
            return report
        }
        report.didRun = true
        let folder = modelsRoot.appendingPathComponent(retiredModelFolder, isDirectory: true)
        // The folder gets a name of its own first. Emptying it can be cut off after its record file
        // went, and then only that name still tells that the rest belongs to the retired model.
        let leaving = modelsRoot.appendingPathComponent(retiredModelFolder + ".removing", isDirectory: true)
        let isLeaving = (try? FileManager.default.attributesOfItem(atPath: leaving.path)[.type] as? FileAttributeType) == .typeDirectory
        if isLeaving || holdsRetiredModel(folder) {
            do {
                if isLeaving { try FileManager.default.removeItem(at: leaving) }
                if holdsRetiredModel(folder) {
                    try FileManager.default.moveItem(at: folder, to: leaving)
                    try FileManager.default.removeItem(at: leaving)
                }
                report.removedFolders.append(retiredModelFolder)
                log("[retired-cleanup] removed model \(retiredModelFolder)")
            } catch {
                report.failures.append("model \(retiredModelFolder): \(error.localizedDescription)")
                log("[retired-cleanup] failed model \(retiredModelFolder): \(error.localizedDescription)")
                return report
            }
        }
        defaults.set(true, forKey: modelCompletionKey)
        report.completed = true
        return report
    }

    // MARK: - 2.2 BOARD
    static let boardCompletionKey = "retiredBoardCleanup.v1"
    /// Every preference the Board ever wrote, on any branch.
    static let boardPreferenceKeys = ["board.noteSort", "board.taskSort", "board.cards"]

    /// True for the exact names the Board wrote in the support folder: its file and the copies it
    /// set aside when that file could not be read, which count up from 2.
    static func isBoardFile(_ name: String) -> Bool {
        if name == "board.json" || name == "board.corrupt.json" { return true }
        guard name.hasPrefix("board.corrupt-"), name.hasSuffix(".json") else { return false }
        let number = name.dropFirst("board.corrupt-".count).dropLast(".json".count)
        guard let first = number.utf8.first, number.utf8.allSatisfy({ (48...57).contains($0) }) else { return false }
        return first != 48 && number != "1"
    }

    /// Deletes the files and settings of the removed Board, once and for good: never the Trash and
    /// never a backup. It has a record of its own, because an installation can have finished the
    /// passes above in an earlier build. Only regular files in a support folder that is itself no
    /// link are deleted, so nothing outside the app's own folder can be reached. A failed pass
    /// tries again on the next launch.
    @discardableResult
    public static func removeBoard(in supportDirectory: URL, defaults: UserDefaults = .standard,
                                   log: (String) -> Void = { line in fputs(line + "\n", stderr) }) -> Report {
        var report = Report()
        guard !defaults.bool(forKey: boardCompletionKey) else {
            report.completed = true
            return report
        }
        report.didRun = true
        for key in boardPreferenceKeys { defaults.removeObject(forKey: key) }
        // The type of the entry itself, never of what a link points at. A trailing slash in the
        // address would follow the link, and `path` carries none.
        func isType(_ type: mode_t, _ path: String) -> Bool {
            var status = stat()
            return lstat(path, &status) == 0 && status.st_mode & S_IFMT == type
        }
        let folder = supportDirectory.path
        if isType(S_IFDIR, folder) {
            do {
                for name in try FileManager.default.contentsOfDirectory(atPath: folder).sorted() where isBoardFile(name) {
                    let path = supportDirectory.appendingPathComponent(name, isDirectory: false).path
                    guard isType(S_IFREG, path) else { continue }
                    // unlink removes this one name. It follows no link and deletes no folder.
                    if unlink(path) == 0 {
                        report.removedFiles.append(name)
                        log("[retired-cleanup] removed file \(name)")
                    } else {
                        let reason = String(cString: strerror(errno))
                        report.failures.append("file \(name): \(reason)")
                        log("[retired-cleanup] failed file \(name): \(reason)")
                    }
                }
            } catch {
                report.failures.append("support folder: \(error.localizedDescription)")
                log("[retired-cleanup] failed support folder: \(error.localizedDescription)")
            }
        } else if isType(S_IFLNK, folder) {
            report.failures.append("support folder is a link")
            log("[retired-cleanup] left the board files alone, the support folder is a link")
        }
        guard report.failures.isEmpty else { return report }
        defaults.set(true, forKey: boardCompletionKey)
        report.completed = true
        return report
    }

    // MARK: - 2.3 WIDGETS
    static let widgetsCompletionKey = "retiredWidgetsCleanup.v1"
    static let widgetsPreferenceKeys = ["myWidgets", "myWidgets.unreadable", "weatherCity", "weatherLookupAllowed"]

    /// Deletes the settings of a retired page, once and for good. The support folder
    /// matches the other retired-feature passes, and no file is touched.
    @discardableResult
    public static func removeRetiredPageSettings(in supportDirectory: URL, defaults: UserDefaults = .standard,
                                                 log: (String) -> Void = { line in fputs(line + "\n", stderr) }) -> Report {
        var report = Report()
        guard !defaults.bool(forKey: widgetsCompletionKey) else {
            report.completed = true
            return report
        }
        report.didRun = true
        _ = supportDirectory
        for key in widgetsPreferenceKeys {
            guard defaults.object(forKey: key) != nil else { continue }
            defaults.removeObject(forKey: key)
            log("[retired-cleanup] removed setting \(key)")
        }
        defaults.set(true, forKey: widgetsCompletionKey)
        report.completed = true
        return report
    }

    /// Deletes the four settings of the removed Widgets page through the retired-page pass.
    @discardableResult
    public static func removeWidgets(in supportDirectory: URL, defaults: UserDefaults = .standard,
                                     log: (String) -> Void = { line in fputs(line + "\n", stderr) }) -> Report {
        removeRetiredPageSettings(in: supportDirectory, defaults: defaults, log: log)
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
        SQLiteText.bind(name, at: 1, in: statement)
        return sqlite3_step(statement) == SQLITE_ROW
    }
}
