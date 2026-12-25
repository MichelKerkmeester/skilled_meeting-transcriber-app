// ───────────────────────────────────────────────────────────────
// MODULE: Folder Change Store
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import SQLite3

public struct FolderMeetingPlacement: Codable, Equatable, Sendable {
    public let id: Int64
    public let folderID: Int64?

    public init(id: Int64, folderID: Int64?) {
        self.id = id
        self.folderID = folderID
    }
}

public struct FolderSnapshot: Codable, Equatable, Sendable {
    public var folders: [MeetingFolder]
    public var meetings: [FolderMeetingPlacement]

    public init(folders: [MeetingFolder], meetings: [FolderMeetingPlacement]) {
        self.folders = folders
        self.meetings = meetings
    }
}

public struct FolderReparent: Codable, Equatable, Sendable {
    public let folderID: Int64
    public let newParentID: Int64?

    public init(folderID: Int64, newParentID: Int64?) {
        self.folderID = folderID
        self.newParentID = newParentID
    }
}

public struct FolderDeletePlan: Codable, Equatable, Sendable {
    public let folderID: Int64
    public let meetingIDs: [Int64]
    public let meetingCount: Int
    public let subfolders: [FolderReparent]
    /// Subfolders that will stand beside a folder with the same name after the delete.
    public let sameNameFolderIDs: [Int64]

    public init(folderID: Int64, meetingIDs: [Int64], subfolders: [FolderReparent], sameNameFolderIDs: [Int64] = []) {
        self.folderID = folderID
        self.meetingIDs = meetingIDs
        self.meetingCount = meetingIDs.count
        self.subfolders = subfolders
        self.sameNameFolderIDs = sameNameFolderIDs
    }
}

public enum FolderChange: Equatable, Sendable {
    case create(name: String, parentID: Int64?)
    case rename(id: Int64, name: String)
    case move(id: Int64, parentID: Int64?)
    case delete(id: Int64)
    case file(meetingIDs: [Int64], folderID: Int64?)
}

public struct FolderChangeResult: Equatable, Sendable {
    public let dryRun: Bool
    public let changed: Bool
    public let written: Bool
    public let before: FolderSnapshot
    public let after: FolderSnapshot
    public let backupURL: URL?
    public let createdFolderID: Int64?
    public let deletePlan: FolderDeletePlan?
    public let verified: Bool?
    public let note: String?

    public init(
        dryRun: Bool,
        changed: Bool,
        written: Bool,
        before: FolderSnapshot,
        after: FolderSnapshot,
        backupURL: URL?,
        createdFolderID: Int64?,
        deletePlan: FolderDeletePlan?,
        verified: Bool?,
        note: String?
    ) {
        self.dryRun = dryRun
        self.changed = changed
        self.written = written
        self.before = before
        self.after = after
        self.backupURL = backupURL
        self.createdFolderID = createdFolderID
        self.deletePlan = deletePlan
        self.verified = verified
        self.note = note
    }
}

public struct FolderOrderWrite: Equatable, Sendable {
    public let configBackupURL: URL
    public let verified: Bool

    public init(configBackupURL: URL, verified: Bool) {
        self.configBackupURL = configBackupURL
        self.verified = verified
    }
}

public struct FolderOrderChangeResult: Equatable, Sendable {
    public let dryRun: Bool
    public let changed: Bool
    public let written: Bool
    public let before: FolderSnapshot
    public let after: FolderSnapshot
    public let beforeOrder: [Int64]
    public let afterOrder: [Int64]
    public let backupURL: URL?
    public let orderWrite: FolderOrderWrite?
    public let verified: Bool?
    public let note: String?

    public init(
        dryRun: Bool,
        changed: Bool,
        written: Bool,
        before: FolderSnapshot,
        after: FolderSnapshot,
        beforeOrder: [Int64],
        afterOrder: [Int64],
        backupURL: URL?,
        orderWrite: FolderOrderWrite?,
        verified: Bool?,
        note: String?
    ) {
        self.dryRun = dryRun
        self.changed = changed
        self.written = written
        self.before = before
        self.after = after
        self.beforeOrder = beforeOrder
        self.afterOrder = afterOrder
        self.backupURL = backupURL
        self.orderWrite = orderWrite
        self.verified = verified
        self.note = note
    }
}

public enum FolderChangeError: Error, LocalizedError, Equatable {
    case folderNotFound(id: Int64)
    case parentNotFound(id: Int64)
    case meetingNotFound(id: Int64)
    case emptyName
    case duplicateName(parentID: Int64?)
    case cycle(folderID: Int64, parentID: Int64)
    case duplicateMeetingID(id: Int64)
    case emptyMeetingList
    case invalidReorderTarget
    case reorderTargetNotSibling(folderID: Int64, targetID: Int64)
    case readBackMismatch

    public var errorDescription: String? {
        switch self {
        case let .folderNotFound(id):
            return "No folder exists with id \(id)."
        case let .parentNotFound(id):
            return "No parent folder exists with id \(id)."
        case let .meetingNotFound(id):
            return "No meeting exists with id \(id). No meetings were moved."
        case .emptyName:
            return "A folder name cannot be empty."
        case let .duplicateName(parentID):
            let place = parentID.map { "under parent \($0)" } ?? "at the top level"
            return "A sibling folder already has that name \(place), compared without case or outer spaces."
        case let .cycle(folderID, parentID):
            return "Folder \(folderID) cannot move under \(parentID), because that is itself or one of its descendants."
        case let .duplicateMeetingID(id):
            return "Meeting \(id) was given more than once. No meetings were moved."
        case .emptyMeetingList:
            return "Pass at least one meeting id. No meetings were moved."
        case .invalidReorderTarget:
            return "Pass exactly one reorder target, and not the folder itself."
        case let .reorderTargetNotSibling(folderID, targetID):
            return "Folder \(targetID) is not a sibling of folder \(folderID)."
        case .readBackMismatch:
            return "The folder change did not read back as expected, so it was rolled back."
        }
    }
}

extension DictationStore {
    public func folderSnapshot() throws -> FolderSnapshot {
        try withReadDatabase { db in
            try self.folderSnapshot(db: db)
        }
    }

    public func folderDeletePlan(id: Int64) throws -> FolderDeletePlan {
        let snapshot = try folderSnapshot()
        return try self.deletePlan(id: id, in: snapshot)
    }

    @discardableResult
    public func applyFolderChange(
        _ change: FolderChange,
        dryRun: Bool,
        backupDirectory: URL,
        now: Date = Date(),
        beforeWrite: (() throws -> Void)? = nil
    ) throws -> FolderChangeResult {
        if dryRun {
            return try withReadDatabase { db in
                try self.performFolderChange(
                    change,
                    db: db,
                    write: false,
                    backupDirectory: backupDirectory,
                    now: now,
                    beforeWrite: beforeWrite
                )
            }
        }
        return try withFolderWriteTransaction { db in
            try self.performFolderChange(
                change,
                db: db,
                write: true,
                backupDirectory: backupDirectory,
                now: now,
                beforeWrite: beforeWrite
            )
        }
    }

    @discardableResult
    public func changeFolderOrder(
        folderID: Int64,
        beforeID: Int64?,
        afterID: Int64?,
        currentOrder: [Int64],
        dryRun: Bool,
        backupDirectory: URL,
        now: Date = Date(),
        writeOrder: ([Int64], FolderSnapshot) throws -> FolderOrderWrite
    ) throws -> FolderOrderChangeResult {
        if dryRun {
            return try withReadDatabase { db in
                try self.performFolderOrderChange(
                    folderID: folderID,
                    beforeID: beforeID,
                    afterID: afterID,
                    currentOrder: currentOrder,
                    db: db,
                    write: false,
                    backupDirectory: backupDirectory,
                    now: now,
                    writeOrder: writeOrder
                )
            }
        }
        return try withFolderWriteTransaction { db in
            try self.performFolderOrderChange(
                folderID: folderID,
                beforeID: beforeID,
                afterID: afterID,
                currentOrder: currentOrder,
                db: db,
                write: true,
                backupDirectory: backupDirectory,
                now: now,
                writeOrder: writeOrder
            )
        }
    }

    private func withFolderWriteTransaction<Value>(_ body: (OpaquePointer?) throws -> Value) throws -> Value {
        let db = try openDatabase()
        defer { sqlite3_close(db) }
        try exec("BEGIN IMMEDIATE", db: db)
        var committed = false
        defer { if !committed { try? exec("ROLLBACK", db: db) } }
        let value = try body(db)
        try exec("COMMIT", db: db)
        committed = true
        return value
    }

    private func folderSnapshot(db: OpaquePointer?) throws -> FolderSnapshot {
        let folders = try listFoldersInternal(db: db)
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(
            db,
            "SELECT id, folder_id FROM meetings WHERE deleted_at IS NULL ORDER BY id ASC",
            -1,
            &statement,
            nil
        ) == SQLITE_OK else { throw lastError(db) }
        defer { sqlite3_finalize(statement) }
        var meetings: [FolderMeetingPlacement] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            let folderID: Int64? = sqlite3_column_type(statement, 1) == SQLITE_NULL
                ? nil
                : sqlite3_column_int64(statement, 1)
            meetings.append(FolderMeetingPlacement(id: sqlite3_column_int64(statement, 0), folderID: folderID))
        }
        return FolderSnapshot(folders: folders, meetings: meetings)
    }

    private func performFolderChange(
        _ change: FolderChange,
        db: OpaquePointer?,
        write: Bool,
        backupDirectory: URL,
        now: Date,
        beforeWrite: (() throws -> Void)?
    ) throws -> FolderChangeResult {
        let before = try folderSnapshot(db: db)
        var expected = before
        var createdFolderID: Int64?
        var deletePlan: FolderDeletePlan?
        var note: String?
        var touchedMeetingIDs: [Int64] = []

        switch change {
        case let .create(name, parentID):
            if let parentID, !before.folders.contains(where: { $0.id == parentID }) {
                throw FolderChangeError.parentNotFound(id: parentID)
            }
            let trimmed = try validatedName(name, parentID: parentID, in: before.folders, excluding: nil)
            let id = try nextFolderID(db: db)
            createdFolderID = id
            expected.folders.append(MeetingFolder(
                id: id,
                name: trimmed,
                parentID: parentID,
                createdAt: Self.folderTimestamp(now)
            ))
        case let .rename(id, name):
            guard let folder = before.folders.first(where: { $0.id == id }) else {
                throw FolderChangeError.folderNotFound(id: id)
            }
            let trimmed = try validatedName(name, parentID: folder.parentID, in: before.folders, excluding: id)
            if folder.name == trimmed {
                note = "The folder already has that name, so nothing was written."
            } else {
                expected.folders = before.folders.map { row in
                    row.id == id
                        ? MeetingFolder(id: row.id, name: trimmed, parentID: row.parentID, createdAt: row.createdAt)
                        : row
                }
            }
        case let .move(id, parentID):
            guard let folder = before.folders.first(where: { $0.id == id }) else {
                throw FolderChangeError.folderNotFound(id: id)
            }
            if let parentID, !before.folders.contains(where: { $0.id == parentID }) {
                throw FolderChangeError.parentNotFound(id: parentID)
            }
            if folder.parentID == parentID {
                note = "The folder already has that parent, so nothing was written."
                break
            }
            if let parentID {
                let descendants = descendantIDs(of: id, in: before.folders)
                guard parentID != id, !descendants.contains(parentID) else {
                    throw FolderChangeError.cycle(folderID: id, parentID: parentID)
                }
            }
            _ = try validatedName(folder.name, parentID: parentID, in: before.folders, excluding: id)
            expected.folders = before.folders.map { row in
                row.id == id
                    ? MeetingFolder(id: row.id, name: row.name, parentID: parentID, createdAt: row.createdAt)
                    : row
            }
        case let .delete(id):
            let plan = try self.deletePlan(id: id, in: before)
            deletePlan = plan
            touchedMeetingIDs = plan.meetingIDs
            expected.folders = before.folders.compactMap { row -> MeetingFolder? in
                if row.id == id { return nil }
                guard let reparent = plan.subfolders.first(where: { $0.folderID == row.id }) else { return row }
                return MeetingFolder(id: row.id, name: row.name, parentID: reparent.newParentID, createdAt: row.createdAt)
            }
            expected.meetings = before.meetings.map { meeting in
                meeting.folderID == id
                    ? FolderMeetingPlacement(id: meeting.id, folderID: nil)
                    : meeting
            }
        case let .file(meetingIDs, folderID):
            guard !meetingIDs.isEmpty else { throw FolderChangeError.emptyMeetingList }
            if let folderID, !before.folders.contains(where: { $0.id == folderID }) {
                throw FolderChangeError.folderNotFound(id: folderID)
            }
            var seen: Set<Int64> = []
            for id in meetingIDs {
                guard seen.insert(id).inserted else { throw FolderChangeError.duplicateMeetingID(id: id) }
                guard before.meetings.contains(where: { $0.id == id }) else {
                    throw FolderChangeError.meetingNotFound(id: id)
                }
            }
            touchedMeetingIDs = meetingIDs
            expected.meetings = before.meetings.map { meeting in
                seen.contains(meeting.id)
                    ? FolderMeetingPlacement(id: meeting.id, folderID: folderID)
                    : meeting
            }
            if expected.meetings == before.meetings {
                note = "Every meeting already has that folder, so nothing was written."
            }
        }

        let changed = expected != before
        guard changed else {
            return FolderChangeResult(
                dryRun: !write,
                changed: false,
                written: false,
                before: before,
                after: before,
                backupURL: nil,
                createdFolderID: createdFolderID,
                deletePlan: deletePlan,
                verified: nil,
                note: note
            )
        }

        var backupURL: URL?
        if write {
            backupURL = try makeFolderBackup(
                before,
                touchedMeetingIDs: touchedMeetingIDs,
                directory: backupDirectory,
                now: now,
                db: db
            )
            try beforeWrite?()
            switch change {
            case let .create(name, parentID):
                let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
                createdFolderID = try insertFolder(name: trimmed, parentID: parentID, db: db)
            case let .rename(id, name):
                try writeStatement("UPDATE meeting_folders SET name = ? WHERE id = ?", db: db) { statement in
                    SQLiteText.bind(name.trimmingCharacters(in: .whitespacesAndNewlines), at: 1, in: statement)
                    sqlite3_bind_int64(statement, 2, id)
                }
            case let .move(id, parentID):
                try writeStatement("UPDATE meeting_folders SET parent_id = ? WHERE id = ?", db: db) { statement in
                    if let parentID { sqlite3_bind_int64(statement, 1, parentID) } else { sqlite3_bind_null(statement, 1) }
                    sqlite3_bind_int64(statement, 2, id)
                }
            case let .delete(id):
                for reparent in deletePlan?.subfolders ?? [] {
                    try writeStatement("UPDATE meeting_folders SET parent_id = ? WHERE id = ?", db: db) { statement in
                        if let parentID = reparent.newParentID {
                            sqlite3_bind_int64(statement, 1, parentID)
                        } else {
                            sqlite3_bind_null(statement, 1)
                        }
                        sqlite3_bind_int64(statement, 2, reparent.folderID)
                    }
                }
                try writeStatement("UPDATE meetings SET folder_id = NULL WHERE folder_id = ?", db: db) { statement in
                    sqlite3_bind_int64(statement, 1, id)
                }
                try writeStatement("DELETE FROM meeting_folders WHERE id = ?", db: db) { statement in
                    sqlite3_bind_int64(statement, 1, id)
                }
            case let .file(meetingIDs, folderID):
                for id in meetingIDs {
                    try writeStatement("UPDATE meetings SET folder_id = ? WHERE id = ? AND deleted_at IS NULL", db: db) { statement in
                        if let folderID { sqlite3_bind_int64(statement, 1, folderID) } else { sqlite3_bind_null(statement, 1) }
                        sqlite3_bind_int64(statement, 2, id)
                    }
                }
            }
            let actual = try folderSnapshot(db: db)
            try validateFolderWrite(change, before: before, expected: expected, actual: actual, createdFolderID: createdFolderID)
            if case .create = change {
                let known = Set(before.folders.map(\.id))
                createdFolderID = actual.folders.first(where: { !known.contains($0.id) })?.id
                expected = actual
            } else {
                expected = actual
            }
        }

        return FolderChangeResult(
            dryRun: !write,
            changed: true,
            written: write,
            before: before,
            after: expected,
            backupURL: backupURL,
            createdFolderID: createdFolderID,
            deletePlan: deletePlan,
            verified: write ? true : nil,
            note: note
        )
    }

    private func performFolderOrderChange(
        folderID: Int64,
        beforeID: Int64?,
        afterID: Int64?,
        currentOrder: [Int64],
        db: OpaquePointer?,
        write: Bool,
        backupDirectory: URL,
        now: Date,
        writeOrder: ([Int64], FolderSnapshot) throws -> FolderOrderWrite
    ) throws -> FolderOrderChangeResult {
        guard (beforeID == nil) != (afterID == nil) else { throw FolderChangeError.invalidReorderTarget }
        let targetID = beforeID ?? afterID
        guard let targetID, targetID != folderID else { throw FolderChangeError.invalidReorderTarget }
        let before = try folderSnapshot(db: db)
        guard let folder = before.folders.first(where: { $0.id == folderID }) else {
            throw FolderChangeError.folderNotFound(id: folderID)
        }
        guard let target = before.folders.first(where: { $0.id == targetID }) else {
            throw FolderChangeError.folderNotFound(id: targetID)
        }
        guard folder.parentID == target.parentID else {
            throw FolderChangeError.reorderTargetNotSibling(folderID: folderID, targetID: targetID)
        }
        let ordered = FolderTree.ordered(before.folders, order: currentOrder)
        guard let newOrder = FolderTree.moving(folderID, over: targetID, in: ordered, after: afterID != nil) else {
            throw FolderChangeError.reorderTargetNotSibling(folderID: folderID, targetID: targetID)
        }
        let changed = newOrder != ordered.map(\.id)
        guard changed else {
            return FolderOrderChangeResult(
                dryRun: !write,
                changed: false,
                written: false,
                before: before,
                after: before,
                beforeOrder: currentOrder,
                afterOrder: currentOrder,
                backupURL: nil,
                orderWrite: nil,
                verified: nil,
                note: "The folder already holds that position, so nothing was written."
            )
        }

        var backupURL: URL?
        var orderWrite: FolderOrderWrite?
        if write {
            backupURL = try makeFolderBackup(before, touchedMeetingIDs: [], directory: backupDirectory, now: now, db: db)
            orderWrite = try writeOrder(newOrder, before)
            let actual = try folderSnapshot(db: db)
            guard actual == before else { throw FolderChangeError.readBackMismatch }
        }
        return FolderOrderChangeResult(
            dryRun: !write,
            changed: true,
            written: write,
            before: before,
            after: before,
            beforeOrder: currentOrder,
            afterOrder: newOrder,
            backupURL: backupURL,
            orderWrite: orderWrite,
            verified: write ? orderWrite?.verified : nil,
            note: nil
        )
    }

    private func validateFolderWrite(
        _ change: FolderChange,
        before: FolderSnapshot,
        expected: FolderSnapshot,
        actual: FolderSnapshot,
        createdFolderID: Int64?
    ) throws {
        if case .create = change {
            let known = Set(before.folders.map(\.id))
            let added = actual.folders.filter { !known.contains($0.id) }
            let expectedAdded = expected.folders.filter { !known.contains($0.id) }
            guard added.count == 1,
                  expectedAdded.count == 1,
                  actual.folders.count == before.folders.count + 1,
                  actual.meetings == before.meetings,
                  actual.folders.filter({ known.contains($0.id) }) == before.folders,
                  added[0].name == expectedAdded[0].name,
                  added[0].parentID == expectedAdded[0].parentID
            else { throw FolderChangeError.readBackMismatch }
            if let createdFolderID, added[0].id != createdFolderID { throw FolderChangeError.readBackMismatch }
            return
        }
        guard actual == expected else { throw FolderChangeError.readBackMismatch }
    }

    private func validatedName(
        _ name: String,
        parentID: Int64?,
        in folders: [MeetingFolder],
        excluding id: Int64?
    ) throws -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw FolderChangeError.emptyName }
        let key = Self.folderNameKey(trimmed)
        let duplicate = folders.contains { folder in
            folder.id != id && folder.parentID == parentID && Self.folderNameKey(folder.name) == key
        }
        guard !duplicate else { throw FolderChangeError.duplicateName(parentID: parentID) }
        return trimmed
    }

    private static func folderNameKey(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private func descendantIDs(of id: Int64, in folders: [MeetingFolder]) -> Set<Int64> {
        var result: Set<Int64> = []
        var queue: [Int64] = [id]
        while !queue.isEmpty {
            let current = queue.removeFirst()
            for child in folders where child.parentID == current && child.id != id && result.insert(child.id).inserted {
                queue.append(child.id)
            }
        }
        return result
    }

    private func deletePlan(id: Int64, in snapshot: FolderSnapshot) throws -> FolderDeletePlan {
        guard let folder = snapshot.folders.first(where: { $0.id == id }) else {
            throw FolderChangeError.folderNotFound(id: id)
        }
        let meetingIDs = snapshot.meetings.filter { $0.folderID == id }.map(\.id)
        let subfolders = snapshot.folders.filter { $0.parentID == id }.map {
            FolderReparent(folderID: $0.id, newParentID: folder.parentID)
        }
        // The app moves a subfolder up even when a folder there has the same name, so this does too
        // and names those folders instead of refusing.
        let moving = Set(subfolders.map(\.folderID))
        let after = snapshot.folders.filter { $0.id != id && ($0.parentID == folder.parentID || moving.contains($0.id)) }
        let equalNames = Dictionary(grouping: after) { Self.folderNameKey($0.name) }
        let sameName = after.filter { moving.contains($0.id) && (equalNames[Self.folderNameKey($0.name)]?.count ?? 0) > 1 }
        return FolderDeletePlan(
            folderID: id,
            meetingIDs: meetingIDs,
            subfolders: subfolders,
            sameNameFolderIDs: sameName.map(\.id)
        )
    }

    private func nextFolderID(db: OpaquePointer?) throws -> Int64 {
        var maximum: Int64 = 0
        var maximumStatement: OpaquePointer?
        guard sqlite3_prepare_v2(db, "SELECT COALESCE(MAX(id), 0) FROM meeting_folders", -1, &maximumStatement, nil) == SQLITE_OK else {
            throw lastError(db)
        }
        defer { sqlite3_finalize(maximumStatement) }
        if sqlite3_step(maximumStatement) == SQLITE_ROW { maximum = sqlite3_column_int64(maximumStatement, 0) }
        var sequenceStatement: OpaquePointer?
        guard sqlite3_prepare_v2(
            db,
            "SELECT COALESCE(MAX(seq), 0) FROM sqlite_sequence WHERE name = 'meeting_folders'",
            -1,
            &sequenceStatement,
            nil
        ) == SQLITE_OK else { throw lastError(db) }
        defer { sqlite3_finalize(sequenceStatement) }
        if sqlite3_step(sequenceStatement) == SQLITE_ROW {
            maximum = max(maximum, sqlite3_column_int64(sequenceStatement, 0))
        }
        return maximum + 1
    }

    private static func folderTimestamp(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.string(from: date)
    }

    private func insertFolder(name: String, parentID: Int64?, db: OpaquePointer?) throws -> Int64 {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, "INSERT INTO meeting_folders (name, parent_id) VALUES (?, ?)", -1, &statement, nil) == SQLITE_OK else {
            throw lastError(db)
        }
        defer { sqlite3_finalize(statement) }
        SQLiteText.bind(name, at: 1, in: statement)
        if let parentID { sqlite3_bind_int64(statement, 2, parentID) } else { sqlite3_bind_null(statement, 2) }
        guard try GlobalSearchIndex.stepSourceWrite(statement) == SQLITE_DONE else { throw lastError(db) }
        return sqlite3_last_insert_rowid(db)
    }

    private func writeStatement(
        _ sql: String,
        db: OpaquePointer?,
        bind: (OpaquePointer?) -> Void
    ) throws {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else { throw lastError(db) }
        defer { sqlite3_finalize(statement) }
        bind(statement)
        guard try GlobalSearchIndex.stepSourceWrite(statement) == SQLITE_DONE else { throw lastError(db) }
    }

    private struct FolderBackupRow: Codable {
        let id: Int64
        let name: String
        let parentID: Int64?
        let createdAt: String
        let sortOrder: Int64
    }

    private struct FolderBackup: Codable {
        let schemaVersion = 1
        let createdAt: String
        let folders: [FolderBackupRow]
        let meetings: [FolderMeetingPlacement]
    }

    private func makeFolderBackup(
        _ snapshot: FolderSnapshot,
        touchedMeetingIDs: [Int64],
        directory: URL,
        now: Date,
        db: OpaquePointer?
    ) throws -> URL {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(
            db,
            "SELECT id, name, parent_id, created_at, sort_order FROM meeting_folders ORDER BY id ASC",
            -1,
            &statement,
            nil
        ) == SQLITE_OK else { throw lastError(db) }
        defer { sqlite3_finalize(statement) }
        var rows: [FolderBackupRow] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            let parentID: Int64? = sqlite3_column_type(statement, 2) == SQLITE_NULL
                ? nil
                : sqlite3_column_int64(statement, 2)
            rows.append(FolderBackupRow(
                id: sqlite3_column_int64(statement, 0),
                name: stringColumn(statement, index: 1),
                parentID: parentID,
                createdAt: stringColumn(statement, index: 3),
                sortOrder: sqlite3_column_int64(statement, 4)
            ))
        }
        let touched = Set(touchedMeetingIDs)
        let backup = FolderBackup(
            createdAt: ISO8601DateFormatter().string(from: now),
            folders: rows,
            meetings: snapshot.meetings.filter { touched.contains($0.id) }
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let bytes = try encoder.encode(backup)
        return try DictionaryConfigFile.createBackup(of: bytes, in: directory, now: now, prefix: "folders-backup-")
    }
}
