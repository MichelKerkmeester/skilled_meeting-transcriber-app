// ───────────────────────────────────────────────────────────────
// MODULE: Global Search Worker
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation
import SQLite3
import TranscriberCore

// MARK: - 2. WORKER
/// App-owned validation keeps derived chat answers out of search after their evidence changes.
/// UI integration must discard superseded requests and refresh on source mutation before publication.
actor GlobalSearchWorker {
    private let databaseURL: URL
    private var service: GlobalSearchService?
    private var peopleIndex: GlobalSearchIndex?
    private let mainMonitor: GlobalSearchDatabaseMonitor
    private var mainIdentity: String?

    init(databaseURL: URL) {
        self.databaseURL = databaseURL
        mainMonitor = GlobalSearchDatabaseMonitor(url: databaseURL, required: true)
    }

    func changeToken() throws -> [Int64] {
        try [mainMonitor.revision()]
    }

    func search(_ query: GlobalSearchQuery) throws -> [GlobalSearchResult] {
        try searchResponse(query).matches()
    }

    func people(matching query: String) throws -> [MeetingParticipantDraft] {
        _ = try mainMonitor.revision()
        if mainIdentity != mainMonitor.fileIdentity {
            service = nil; peopleIndex = nil; mainIdentity = mainMonitor.fileIdentity
        }
        if peopleIndex == nil { peopleIndex = try GlobalSearchIndex(databaseURL: databaseURL) }
        try peopleIndex?.installAvailableSources()
        return try DictationStore(databaseURL: databaseURL, readOnly: true).searchMeetingPeople(query: query, limit: 100)
    }

    /// The people `people(matching:)` finds, each with the number of meetings they are in.
    func peopleWithMeetingCounts(matching query: String) throws -> [MeetingPersonSearchHit] {
        _ = try mainMonitor.revision()
        if mainIdentity != mainMonitor.fileIdentity {
            service = nil; peopleIndex = nil; mainIdentity = mainMonitor.fileIdentity
        }
        if peopleIndex == nil { peopleIndex = try GlobalSearchIndex(databaseURL: databaseURL) }
        try peopleIndex?.installAvailableSources()
        return try DictationStore(databaseURL: databaseURL, readOnly: true).searchMeetingPeopleWithMeetingCounts(query: query, limit: 100)
    }

    /// How often `text` matches in each listed result, and its excerpt, from one index read. A
    /// list that filters by its own rules, such as the Meetings title filter, shows the same
    /// counts as global search this way.
    func matchSummaries(text: String, resultIDs: [String]) throws -> [String: GlobalSearchMatchSummary] {
        _ = try mainMonitor.revision()
        if service == nil || mainIdentity != mainMonitor.fileIdentity {
            if mainIdentity != mainMonitor.fileIdentity { peopleIndex = nil }
            service = try GlobalSearchService(databaseURL: databaseURL)
            mainIdentity = mainMonitor.fileIdentity
        }
        return try service?.matchSummaries(text: text, resultIDs: resultIDs) ?? [:]
    }

    /// A page of results with each match count and sentence filled in from one index read, for
    /// the panel's second pass after the page is already on screen.
    func summarized(_ results: [GlobalSearchResult], text: String) throws -> [GlobalSearchResult] {
        _ = try mainMonitor.revision()
        if service == nil || mainIdentity != mainMonitor.fileIdentity {
            if mainIdentity != mainMonitor.fileIdentity { peopleIndex = nil }
            service = try GlobalSearchService(databaseURL: databaseURL)
            mainIdentity = mainMonitor.fileIdentity
        }
        return try service?.summarized(results, text: text) ?? results
    }

    func duplicatePeople() throws -> [DuplicateMeetingPeople] {
        try DictationStore(databaseURL: databaseURL, readOnly: true).duplicateMeetingPeople()
    }

    func peopleMergeHistory() throws -> [MeetingPeopleMerge] {
        try DictationStore(databaseURL: databaseURL, readOnly: true).meetingPeopleMergeHistory()
    }

    func mergePeople(targetID: String, sourceID: String) throws {
        try DictationStore(databaseURL: databaseURL).mergeMeetingPeople(targetID: targetID, sourceID: sourceID)
    }

    func undoPeopleMerge(id: String) throws {
        try DictationStore(databaseURL: databaseURL).undoMeetingPeopleMerge(id: id)
    }

    func searchResponse(_ query: GlobalSearchQuery) throws -> GlobalSearchResponse {
        PerformanceCounters.countWithThread(.globalSearch, scope: databaseURL.path)
        guard !query.kinds.isEmpty, query.from < query.until,
              (!query.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || query.person != nil),
              query.text.utf8.count <= 4096 else { return .init() }
        if case .unavailable = try GlobalSearchRead<Int64>.perform({ try mainMonitor.revision() }) {
            // Never query an old connection after removal/replacement
            service = nil
            peopleIndex = nil
        }
        if service == nil || mainIdentity != mainMonitor.fileIdentity {
            if mainIdentity != mainMonitor.fileIdentity { peopleIndex = nil }
            service = try GlobalSearchService(databaseURL: databaseURL)
            mainIdentity = mainMonitor.fileIdentity
        }
        let chat = MeetingChatStore(databaseURL: databaseURL, readOnly: true)
        guard let service else { return .init(unavailableKinds: query.kinds) }
        return try service.searchResponse(query) { kind, id in
            switch kind {
            case .chat:
                guard let sessionID = UUID(uuidString: id) else { return false }
                return try Self.searchableChatIsCurrent(sessionID, store: chat)
            default:
                return false
            }
        }
    }
}

// MARK: - 3. DESTINATION
/// Resolved from the source store at activation time, never from the cached search snippet.
enum GlobalSearchDestination: Sendable {
    case text(String)
    case meeting(MeetingRecord)
    case chat(UUID)
}

// MARK: - 4. DESTINATION RESOLUTION
extension GlobalSearchWorker {
    /// Match the index projection: deleted-source turns contribute no searchable
    /// text, but must not hide unrelated surviving turns in the same conversation.
    private static func searchableChatIsCurrent(_ id: UUID, store: MeetingChatStore) throws -> Bool {
        let turns = try store.turns(sessionID: id).filter { $0.state != .sourceDeleted }
        guard !turns.isEmpty else { return false }
        for turn in turns where turn.state == .completed {
            guard try store.dependenciesAreCurrent(store.dependencies(turnID: turn.id)) else { return false }
        }
        return true
    }

    func destination(for result: GlobalSearchResult) throws -> GlobalSearchDestination? {
        try resolveDestination(for: result).value(for: [result.kind])
    }

    func resolveDestination(for result: GlobalSearchResult) throws -> GlobalSearchRead<GlobalSearchDestination> {
        try GlobalSearchRead.perform { try readDestination(for: result) }
    }

    private func readDestination(for result: GlobalSearchResult) throws -> GlobalSearchDestination? {
        let store = DictationStore(databaseURL: databaseURL, readOnly: true)
        switch result.kind {
        case .dictation, .command:
            guard let id = Int64(result.sourceID), let record = try store.dictation(id: id) else { return nil }
            return .text(record.rawText)
        case .quill:
            guard let id = Int64(result.sourceID), let record = try store.quillConversation(id: id) else { return nil }
            return .text(record.turns.map { [$0.question, $0.answer].compactMap { $0 }.joined(separator: "\n\n") }.joined(separator: "\n\n—\n\n"))
        case .cotypist:
            guard let id = Int64(result.sourceID), let record = try store.cotypistSession(id: id) else { return nil }
            return .text(record.acceptances.map(\.text).joined(separator: "\n\n"))
        case .meeting:
            guard let id = Int64(result.sourceID), let record = try store.meeting(id: id) else { return nil }
            return .meeting(record)
        case .chat:
            guard let id = UUID(uuidString: result.sourceID) else { return nil }
            let chat = MeetingChatStore(databaseURL: databaseURL, readOnly: true)
            guard try Self.searchableChatIsCurrent(id, store: chat) else { return nil }
            return .chat(id)
        }
    }
}

// MARK: - 5. DATABASE MONITOR
/// A persistent connection compares SQLite data_version across polls. File identity
/// detects replacement; a failed optional catalog is retried only after its file/WAL
/// changes. Transient lock/I/O errors are retried without manufacturing new revisions.
private final class GlobalSearchDatabaseMonitor {
    private let url: URL
    private let required: Bool
    private var db: OpaquePointer?
    private var identity: String?
    var fileIdentity: String? { identity }
    private var failedFingerprint: String?
    private var lastState: String?
    private var counter: Int64 = 0
    private(set) var isAvailable = false
    private(set) var isPresent = false

    init(url: URL, required: Bool) { self.url = url; self.required = required }
    deinit { sqlite3_close(db) }

    private func attributes(_ path: String) -> [FileAttributeKey: Any]? {
        try? FileManager.default.attributesOfItem(atPath: path)
    }
    private func stamp(_ info: [FileAttributeKey: Any]?) -> String {
        guard let info else { return "missing" }
        return [info[.systemNumber], info[.systemFileNumber], info[.size], info[.modificationDate], info[.posixPermissions]]
            .map { value in (value as? Date).map { String($0.timeIntervalSince1970) } ?? String(describing: value) }.joined(separator: "|")
    }
    private func publish(_ state: String) -> Int64 {
        if state != lastState { counter += 1; lastState = state }
        return counter
    }
    private func close() { sqlite3_close(db); db = nil }

    func revision() throws -> Int64 {
        let info = attributes(url.path)
        isPresent = info != nil
        guard let info else {
            close(); identity = nil; failedFingerprint = nil; isAvailable = false
            if required { throw CocoaError(.fileReadNoSuchFile) }
            return publish("missing")
        }
        let fingerprint = stamp(info) + stamp(attributes(url.path + "-wal"))
        let fileID = "\(String(describing: info[.systemNumber]))|\(String(describing: info[.systemFileNumber]))|\(String(describing: info[.creationDate]))"
        if identity != fileID { close(); identity = fileID; failedFingerprint = nil }
        if failedFingerprint == fingerprint { return publish("unavailable|" + fingerprint) }
        do {
            if db == nil {
                guard sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READONLY | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK else {
                    throw CocoaError(.fileReadUnknown)
                }
                sqlite3_busy_timeout(db, 5000)
            }
            var statement: OpaquePointer?
            defer { sqlite3_finalize(statement) }
            guard sqlite3_prepare_v2(db, "PRAGMA data_version", -1, &statement, nil) == SQLITE_OK,
                  sqlite3_step(statement) == SQLITE_ROW else { throw CocoaError(.fileReadUnknown) }
            let version = sqlite3_column_int64(statement, 0)
            isAvailable = true; failedFingerprint = nil
            return publish("available|\(fileID)|\(version)")
        } catch {
            let code = sqlite3_errcode(db)
            // Reopening on each poll is useful only for transient failures. Retain
            // a file fingerprint for damaged catalogs until there is new content.
            failedFingerprint = [SQLITE_CORRUPT, SQLITE_NOTADB].contains(code) ? fingerprint : nil
            close(); isAvailable = false
            if required { throw error }
            return publish("unavailable|" + fingerprint)
        }
    }
}
