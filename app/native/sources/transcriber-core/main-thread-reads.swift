// ───────────────────────────────────────────────────────────────
// MODULE: Main Thread Reads
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import SQLite3

/// The version of the library as one kept connection sees it. `dataVersion` is SQLite's
/// data_version, asked on a connection that never writes: it moves when another connection or
/// process committed since the last time it was asked. A checkpoint moves it too, which costs one
/// read more and nothing else. The value compares only on the
/// connection that read it, so `generation` counts that connection and a replaced one reads as new.
public struct KeptLibraryVersion: Equatable, Sendable {
    public let generation: Int
    public let dataVersion: Int64

    public init(generation: Int, dataVersion: Int64) {
        self.generation = generation
        self.dataVersion = dataVersion
    }
}

/// Keeps one library connection open for the reads the main thread does on every click.
///
/// A new connection parses the whole schema again, about 1.3 ms for each read against 0.01 ms on
/// an open one. Only the app keeps a connection, by naming its library with `keep`. Every other
/// process, library and thread, every write and a read inside another read opens its own.
///
/// All state is touched on the main thread alone, which is what makes it safe to share.
public final class MainThreadReads: @unchecked Sendable {
    public static let shared = MainThreadReads()

    /// The file a connection was opened on, so a library put in its place is noticed.
    private struct FileIdentity: Equatable {
        let device: dev_t
        let node: ino_t
        let created: Int
        let createdNanoseconds: Int

        init?(path: String) {
            var info = stat()
            guard stat(path, &info) == 0 else { return nil }
            device = info.st_dev
            node = info.st_ino
            created = info.st_birthtimespec.tv_sec
            createdNanoseconds = info.st_birthtimespec.tv_nsec
        }
    }

    private var path: String?
    private var db: OpaquePointer?
    private var identity: FileIdentity?
    private var isLent = false
    /// Counts the connections opened here, because data_version compares only on one connection.
    private var generation = 0

    init() {}

    /// Keeps a connection to this library from its next read on. It replaces an earlier library.
    @MainActor
    public func keep(_ databaseURL: URL) {
        guard path != databaseURL.path else { return }
        stop()
        path = databaseURL.path
    }

    /// Closes the connection and keeps none. Call it at quit, and before anything moves, restores,
    /// deletes or replaces the library while the app runs.
    @MainActor
    public func stop() {
        path = nil
        // A read in progress still needs it, so `takeBack` closes it then.
        if !isLent { close() }
    }

    /// The kept connection, or nil when this read must open its own.
    func lend(_ databaseURL: URL, open: () throws -> OpaquePointer?) -> OpaquePointer? {
        guard Thread.isMainThread, !isLent, path == databaseURL.path else { return nil }
        let current = FileIdentity(path: databaseURL.path)
        if current == nil || current != identity { close() }
        if db == nil {
            guard let current, let opened = try? open() else { return nil }
            db = opened
            identity = current
            generation += 1
        }
        isLent = true
        return db
    }

    /// Takes a connection back after its read. False means it was never lent, so the reader closes it.
    func takeBack(_ connection: OpaquePointer?) -> Bool {
        guard Thread.isMainThread, isLent, connection == db else { return false }
        isLent = false
        // An open transaction would hold an old view of the library and keep its log from shrinking.
        // A statement that was not finalized holds that view too, and data_version would stand still.
        let isIdle = sqlite3_get_autocommit(connection) != 0 && sqlite3_next_stmt(connection, nil) == nil
        let isHealthy = [SQLITE_OK, SQLITE_ROW, SQLITE_DONE].contains(sqlite3_errcode(connection))
        if path == nil || !isIdle || !isHealthy { close() }
        return true
    }

    /// The version the kept connection sees now, or nil when this read must open its own
    /// connection or the pragma fails. Borrows the connection the way a read does, so the file
    /// identity check and the health check on the way back apply here too.
    func keptVersion(_ databaseURL: URL, open: () throws -> OpaquePointer?) -> KeptLibraryVersion? {
        guard let db = lend(databaseURL, open: open) else { return nil }
        defer { _ = takeBack(db) }
        var statement: OpaquePointer?
        defer { sqlite3_finalize(statement) }
        guard sqlite3_prepare_v2(db, "PRAGMA data_version", -1, &statement, nil) == SQLITE_OK,
              sqlite3_step(statement) == SQLITE_ROW else { return nil }
        return KeptLibraryVersion(generation: generation, dataVersion: sqlite3_column_int64(statement, 0))
    }

    private func close() {
        // Closes also with a statement still open, once that statement ends.
        sqlite3_close_v2(db)
        db = nil
        identity = nil
    }
}
