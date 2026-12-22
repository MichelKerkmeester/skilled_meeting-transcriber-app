// ───────────────────────────────────────────────────────────────
// MODULE: Identity Migration Database
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import CryptoKit
import Foundation
import SQLite3

// MARK: - 2. IDENTITY DATABASE COPY
/// Copies one closed database with every committed row, those still in its write-ahead log included.
/// The original is only ever read as a file: SQLite opens a private clone of it, so not even a
/// shared-memory file changes beside the original.
enum IdentityDatabaseCopy {
    private static let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

    static func copy(from source: URL, to destination: URL, work: URL, rewrite: IdentityRewrite,
                     whileReading: () throws -> Void = {}) throws -> [String: Int] {
        let manager = FileManager.default
        let folder = work.appendingPathComponent(".database-\(UUID().uuidString)", isDirectory: true)
        try manager.createDirectory(at: folder, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        defer { try? manager.removeItem(at: folder) }
        let clone = try cloneForReading(source, in: folder, whileReading)

        let input = try open(clone, SQLITE_OPEN_READWRITE)
        defer { sqlite3_close(input) }
        let counts = try rowCounts(input)
        let output = try open(destination, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE)
        defer { sqlite3_close(output) }
        guard let backup = sqlite3_backup_init(output, "main", input, "main") else { throw failure(output, source) }
        let step = sqlite3_backup_step(backup, -1)
        guard sqlite3_backup_finish(backup) == SQLITE_OK, step == SQLITE_DONE else { throw failure(output, source) }

        // A name of a removed feature must not survive in a page SQLite marks as free either.
        try run("PRAGMA journal_mode=DELETE; PRAGMA secure_delete=ON;", output, source)
        let retired = RetiredFeatureCleanup.tableNames.filter { counts[$0] != nil }
        for table in retired { try run("DROP TABLE IF EXISTS \(quoted(table));", output, source) }
        try repairSearchIndexes(output, source)
        try rewriteColumns(output, rewrite, source)
        if !retired.isEmpty { try run("VACUUM;", output, source) }

        guard try text("PRAGMA integrity_check", output) == "ok" else {
            throw IdentityMigrationError.stopped("\(source.lastPathComponent) is damaged, so nothing was copied. Put a sound backup of it in its place, then open the app again.")
        }
        let kept = counts.filter { !retired.contains($0.key) }
        guard try rowCounts(output) == kept else {
            throw IdentityMigrationError.stopped("The copy of \(source.lastPathComponent) does not hold the same rows, so it was discarded.")
        }
        let attributes = try manager.attributesOfItem(atPath: source.path)
        if let permissions = attributes[.posixPermissions] {
            try manager.setAttributes([.posixPermissions: permissions], ofItemAtPath: destination.path)
        }
        return kept
    }

    /// True when a database holds any row outside the bookkeeping tables. A file that is not a
    /// readable database throws, so an unknown file is never taken for an empty one.
    static func holdsRows(at url: URL) throws -> Bool {
        try inspect(url) { database in
            try rowCounts(database).contains { table, count in count > 0 && !bookkeepingTables.contains(table) }
        }
    }

    /// True when a file carries SQLite's own header, whatever it is called.
    static func hasDatabaseHeader(_ url: URL) -> Bool {
        guard let file = try? FileHandle(forReadingFrom: url) else { return false }
        defer { try? file.close() }
        return (try? file.read(upToCount: 16)) == Data("SQLite format 3\0".utf8)
    }

    /// True when the bytes of a database or its log name a table of a removed feature. It works on
    /// a file SQLite cannot open.
    static func namesRetiredTable(_ url: URL) throws -> Bool {
        for suffix in ["", "-wal", "-journal"] where FileManager.default.fileExists(atPath: url.path + suffix) {
            let data = try Data(contentsOf: URL(fileURLWithPath: url.path + suffix), options: .alwaysMapped)
            if RetiredFeatureCleanup.tableNames.contains(where: { data.range(of: Data($0.utf8)) != nil }) { return true }
        }
        return false
    }

    static func rowCounts(at url: URL) throws -> [String: Int] {
        try inspect(url) { try rowCounts($0) }
    }

    /// A digest of what a database holds, its write-ahead log included. It stays the same when the
    /// file moves to another disk or when SQLite folds the log into it.
    static func contentDigest(of url: URL) throws -> String {
        try withClone(url) { clone in
            let database = try open(clone, SQLITE_OPEN_READWRITE)
            do {
                defer { sqlite3_close(database) }
                _ = try column("SELECT count(*) FROM sqlite_master", database)
                _ = try column("PRAGMA wal_checkpoint(TRUNCATE)", database)
            }
            let file = try FileHandle(forReadingFrom: clone)
            defer { try? file.close() }
            var digest = SHA256()
            while let block = try autoreleasepool(invoking: { try file.read(upToCount: 4 << 20) }), !block.isEmpty { digest.update(data: block) }
            return digest.finalize().map { String(format: "%02x", $0) }.joined()
        }
    }

    /// Tables a new, unused library fills by itself.
    static let bookkeepingTables: Set<String> = ["local_migrations", "meeting_chat_source_version", "insights_cache_meta", "cloud_sync_state"]

    // MARK: - 2.1 READING
    private static func inspect<Value>(_ url: URL, _ body: (OpaquePointer?) throws -> Value) throws -> Value {
        try withClone(url) { clone in
            let database = try open(clone, SQLITE_OPEN_READWRITE)
            defer { sqlite3_close(database) }
            return try body(database)
        }
    }

    private static func withClone<Value>(_ url: URL, _ body: (URL) throws -> Value) throws -> Value {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("transcriber-inspect-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        defer { try? FileManager.default.removeItem(at: folder) }
        return try body(try cloneForReading(url, in: folder))
    }

    private static func cloneForReading(_ source: URL, in folder: URL, _ whileReading: () throws -> Void = {}) throws -> URL {
        let manager = FileManager.default
        let clone = folder.appendingPathComponent("source.db")
        // Two writes within one second are common, so the state holds the full clock of the file system.
        func stamp() -> [String?] { ["", "-wal", "-journal"].map { IdentityMigration.fileState(source.path + $0) } }
        let before = stamp()
        for suffix in ["", "-wal", "-journal"] where manager.fileExists(atPath: source.path + suffix) {
            try manager.copyItem(atPath: source.path + suffix, toPath: clone.path + suffix)
        }
        try whileReading()
        guard stamp() == before else {
            throw IdentityMigrationError.changing(source.lastPathComponent)
        }
        return clone
    }

    private static func open(_ url: URL, _ flags: Int32) throws -> OpaquePointer? {
        var database: OpaquePointer?
        guard sqlite3_open_v2(url.path, &database, flags | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK else {
            defer { sqlite3_close(database) }
            throw failure(database, url)
        }
        return database
    }

    // MARK: - 2.2 TABLES
    /// Rows of the ordinary tables. A search index and its helper tables are derived from them, and
    /// a rebuild changes how many blocks they use.
    private static func rowCounts(_ database: OpaquePointer?) throws -> [String: Int] {
        var counts: [String: Int] = [:]
        let names = try column("SELECT name FROM pragma_table_list WHERE schema='main' AND type='table' AND name NOT LIKE 'sqlite_%'", database)
        for name in names { counts[name] = Int(try text("SELECT count(*) FROM \(quoted(name))", database) ?? "") ?? 0 }
        return counts
    }

    /// Rebuilds each search index that does not match its rows. The rows themselves are untouched,
    /// so damage in an index never keeps a library from being copied.
    private static func repairSearchIndexes(_ database: OpaquePointer?, _ source: URL) throws {
        let indexes = try column("SELECT name FROM sqlite_master WHERE type='table' AND sql LIKE 'CREATE VIRTUAL TABLE%USING fts5%'", database)
        for name in indexes {
            let table = quoted(name)
            func passes(_ command: String) -> Bool { sqlite3_exec(database, command, nil, nil, nil) == SQLITE_OK }
            let check = "INSERT INTO \(table)(\(table),rank) VALUES('integrity-check',1);"
            let rebuild = "INSERT INTO \(table)(\(table)) VALUES('rebuild');"
            if passes(check) || (passes(rebuild) && passes(check)) { continue }
            let literal = "'" + name.replacingOccurrences(of: "'", with: "''") + "'"
            guard let create = try text("SELECT sql FROM sqlite_master WHERE name=\(literal)", database) else { continue }
            // An index that owns its text keeps it in a content table, which survives the new index.
            let content = quoted(name + "_content")
            let ownsText = try text("SELECT count(*) FROM sqlite_master WHERE name=\(literal)||'_content'", database) == "1"
            let columns = ownsText ? try column("SELECT name FROM pragma_table_info(\(literal))", database).map(quoted) : []
            try run("BEGIN IMMEDIATE;", database, source)
            if ownsText { try run("CREATE TEMP TABLE kept_index_text AS SELECT * FROM \(content);", database, source) }
            try run("DROP TABLE \(table); \(create);", database, source)
            if ownsText {
                let values = columns.indices.map { "c\($0)" }
                try run("INSERT INTO \(table)(\((["rowid"] + columns).joined(separator: ","))) SELECT \((["id"] + values).joined(separator: ",")) FROM temp.kept_index_text; DROP TABLE temp.kept_index_text;", database, source)
            } else {
                try run(rebuild, database, source)
            }
            try run("COMMIT;", database, source)
        }
    }

    /// Paths into the copied folders and stored ids. Text the person wrote or spoke is not touched.
    private static func rewriteColumns(_ database: OpaquePointer?, _ rewrite: IdentityRewrite, _ source: URL) throws {
        try run("BEGIN IMMEDIATE;", database, source)
        let tables = try column("SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%' AND sql NOT LIKE 'CREATE VIRTUAL%'", database)
        for table in tables {
            for name in try column("SELECT name FROM pragma_table_info('\(table.replacingOccurrences(of: "'", with: "''"))')", database) {
                let whole = name.hasSuffix("_path") || name == "path" || name.hasSuffix("model")
                let record = name == "trace_json" || (name == "body" && table.hasPrefix("meeting_video_"))
                guard whole || record else { continue }
                let values = try column("SELECT DISTINCT \(quoted(name)) FROM \(quoted(table)) WHERE typeof(\(quoted(name)))='text'", database)
                for value in values {
                    let current = whole ? rewrite.rewriteValue(value) : rewrite.rewrite(value)
                    guard current != value else { continue }
                    try run("UPDATE \(quoted(table)) SET \(quoted(name))=? WHERE \(quoted(name))=?", database, source, [current, value])
                }
            }
        }
        try run("COMMIT;", database, source)
    }

    // MARK: - 2.3 STATEMENTS
    private static func quoted(_ name: String) -> String { "\"" + name.replacingOccurrences(of: "\"", with: "\"\"") + "\"" }

    private static func text(_ sql: String, _ database: OpaquePointer?) throws -> String? { try column(sql, database).first }

    private static func column(_ sql: String, _ database: OpaquePointer?) throws -> [String] {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(database, sql, -1, &statement, nil) == SQLITE_OK else { throw failure(database, nil) }
        defer { sqlite3_finalize(statement) }
        var values: [String] = []
        while true {
            let status = sqlite3_step(statement)
            if status == SQLITE_DONE { return values }
            guard status == SQLITE_ROW else { throw failure(database, nil) }
            if let value = sqlite3_column_text(statement, 0) { values.append(String(cString: value)) }
        }
    }

    private static func run(_ sql: String, _ database: OpaquePointer?, _ source: URL, _ arguments: [String] = []) throws {
        guard !arguments.isEmpty else {
            guard sqlite3_exec(database, sql, nil, nil, nil) == SQLITE_OK else { throw failure(database, source) }
            return
        }
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(database, sql, -1, &statement, nil) == SQLITE_OK else { throw failure(database, source) }
        defer { sqlite3_finalize(statement) }
        for (index, argument) in arguments.enumerated() { sqlite3_bind_text(statement, Int32(index + 1), argument, -1, transient) }
        guard sqlite3_step(statement) == SQLITE_DONE else { throw failure(database, source) }
    }

    private static func failure(_ database: OpaquePointer?, _ source: URL?) -> IdentityMigrationError {
        let reason = database.map { String(cString: sqlite3_errmsg($0)) } ?? "the file cannot be opened"
        return .stopped("\(source?.lastPathComponent ?? "The library database") could not be copied: \(reason).")
    }
}
