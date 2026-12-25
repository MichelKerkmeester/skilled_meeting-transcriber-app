// ───────────────────────────────────────────────────────────────
// MODULE: Library Read Cache
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import TranscriberCore

extension PerformanceCounters.Name {
    /// A read `syncAppState` really ran against the store, against a kept result it handed back.
    static let syncAppStateStoreRead = PerformanceCounters.Name(rawValue: "syncAppStateStoreRead")
}

/// Keeps the result of each read `syncAppState` repeats, with the key it was read under, and
/// hands the kept result back while the key is the same.
///
/// The key is the arguments of the read plus the version of the library. The version is SQLite's
/// data_version on the connection kept for the main thread. That connection never writes, so its
/// data_version moves when another connection or process has committed. A checkpoint moves it too,
/// which only costs a read more. A write inside a transaction that is still open moves nothing and
/// is seen by nobody. data_version compares only on the
/// connection that read it, so the version counts that connection too and a replaced one reads as
/// new. Without a kept connection or when the pragma fails, the version is nil and
/// every read goes to the store and nothing is kept.
///
/// One kept result per read. A read under a new key or version replaces the old result, and the
/// arrays share their storage with the app state, so a kept result costs no second copy. A read
/// that throws keeps nothing. The caller assigns the result the same way as a fresh read, so a
/// write the app state took directly is put back to the store's truth on the next refresh. A read
/// that depends on the day, the time zone or on files beside the database is not kept here.
@MainActor
final class LibraryReadCache {
    private let store: DictationStore

    init(store: DictationStore) {
        self.store = store
    }

    /// What one refresh reads. Each case keeps one result.
    private enum Read: Hashable {
        case timeline
        case dictations
        case dictationTargetApplications
        case timelineTargetApplications
        case recentMeetings
        case folderMeetingRows
        case browserPeople
        case meetingCounts
        case folders
    }

    private struct Entry {
        let key: AnyHashable
        let version: KeptLibraryVersion
        let value: Any
    }

    private var entries: [Read: Entry] = [:]

    /// The arguments the paged history reads take.
    private struct PageKey: Hashable {
        let limit: Int
        let offset: Int
        let fromDate: String?
        let toDate: String?
        let origin: RecordOriginFilter
        let targetApplication: DictationTargetApplication?
    }

    /// The arguments the meetings list takes.
    private struct MeetingsKey: Hashable {
        let limit: Int?
        let folderID: Int64?
        let origin: RecordOriginFilter
    }

    /// The origin filter alone.
    private struct OriginKey: Hashable {
        let origin: RecordOriginFilter
    }

    /// The timeline's application list sorts its names in Swift, which follows the locale.
    private struct ApplicationsKey: Hashable {
        let locale: String
    }

    /// A read without arguments.
    private struct NoKey: Hashable {}

    /// The counts a refresh reads, boxed so the kept result has one concrete type.
    private struct CountsBox {
        let total: Int
        let byFolder: [Int64: Int]
        let directByFolder: [Int64: Int]
    }

    /// The kept result while the key and the version are unchanged, otherwise a fresh read that
    /// becomes the kept one. Only the reads that really go to the store are counted.
    private func read<Value>(
        _ slot: Read, key: AnyHashable = AnyHashable(NoKey()), version: KeptLibraryVersion?,
        _ body: () throws -> Value
    ) rethrows -> Value {
        if let version, let entry = entries[slot], entry.key == key, entry.version == version,
           let value = entry.value as? Value {
            return value
        }
        PerformanceCounters.count(.syncAppStateStoreRead, scope: store.resolvedDatabaseURL.path)
        let value = try body()
        if let version {
            entries[slot] = Entry(key: key, version: version, value: value)
        }
        return value
    }

    func timelineEntries(
        limit: Int, offset: Int, fromDate: String?, toDate: String?,
        origin: RecordOriginFilter, targetApplication: DictationTargetApplication?,
        version: KeptLibraryVersion?
    ) throws -> [TimelineEntry] {
        try read(.timeline, key: PageKey(
            limit: limit, offset: offset, fromDate: fromDate, toDate: toDate,
            origin: origin, targetApplication: targetApplication
        ), version: version) {
            try store.timelineEntries(
                limit: limit, offset: offset, fromDate: fromDate, toDate: toDate,
                origin: origin, targetApplication: targetApplication
            )
        }
    }

    func recentDictations(
        limit: Int, offset: Int, fromDate: String?, toDate: String?,
        origin: RecordOriginFilter, targetApplication: DictationTargetApplication?,
        version: KeptLibraryVersion?
    ) throws -> [DictationRecord] {
        try read(.dictations, key: PageKey(
            limit: limit, offset: offset, fromDate: fromDate, toDate: toDate,
            origin: origin, targetApplication: targetApplication
        ), version: version) {
            try store.recentDictations(
                limit: limit, offset: offset, fromDate: fromDate, toDate: toDate,
                origin: origin, targetApplication: targetApplication
            )
        }
    }

    func dictationTargetApplications(version: KeptLibraryVersion?) throws -> [DictationTargetApplication] {
        try read(.dictationTargetApplications, version: version) {
            try store.dictationTargetApplications()
        }
    }

    func timelineTargetApplications(version: KeptLibraryVersion?) throws -> [DictationTargetApplication] {
        try read(.timelineTargetApplications, key: ApplicationsKey(locale: Locale.current.identifier), version: version) {
            try store.timelineTargetApplications()
        }
    }

    func recentMeetings(
        limit: Int?, folderID: Int64?, origin: RecordOriginFilter,
        version: KeptLibraryVersion?
    ) throws -> [MeetingRecord] {
        try read(.recentMeetings, key: MeetingsKey(limit: limit, folderID: folderID, origin: origin), version: version) {
            try store.recentMeetings(limit: limit, folderID: folderID, origin: origin)
        }
    }

    func folderMeetingRows(origin: RecordOriginFilter, version: KeptLibraryVersion?) throws -> [FolderMeetingRow] {
        try read(.folderMeetingRows, key: OriginKey(origin: origin), version: version) {
            try store.folderMeetingRows(origin: origin)
        }
    }

    func browserParticipants(version: KeptLibraryVersion?) throws -> [Int64: [MeetingParticipantDraft]] {
        try read(.browserPeople, version: version) {
            try store.browserParticipants()
        }
    }

    func meetingCounts(
        origin: RecordOriginFilter, version: KeptLibraryVersion?
    ) throws -> (total: Int, byFolder: [Int64: Int], directByFolder: [Int64: Int]) {
        let boxed: CountsBox = try read(.meetingCounts, key: OriginKey(origin: origin), version: version) {
            let counts = try store.meetingCounts(origin: origin)
            return CountsBox(total: counts.total, byFolder: counts.byFolder, directByFolder: counts.directByFolder)
        }
        return (total: boxed.total, byFolder: boxed.byFolder, directByFolder: boxed.directByFolder)
    }

    func listFolders(version: KeptLibraryVersion?) throws -> [MeetingFolder] {
        try read(.folders, version: version) {
            try store.listFolders()
        }
    }
}
