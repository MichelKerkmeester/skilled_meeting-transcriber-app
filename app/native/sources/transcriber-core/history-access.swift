// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber History Access
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

/// Shared by local task execution and external agents. Never silently widens an
/// empty source selection.
public struct TranscriberHistoryPacket: Codable, Sendable {
    public let from: Date
    public let until: Date
    public let meetings: [MeetingChatPassage]
    public let history: [TranscriberHistorySource]
    public let coverage: String
}

public struct TranscriberHistoryAccess: Sendable {
    public let databaseURL: URL
    public init(databaseURL: URL) {
        self.databaseURL = databaseURL
    }

    /// Bounded, stratified samples across a fixed half-open interval. Search is
    /// applied before sampling; the result never promises exhaustive coverage.
    public func sample(interval: DateInterval, kinds: Set<TranscriberHistoryKind>, query: String = "", meetingScope: MeetingChatScope? = nil) throws -> TranscriberHistoryPacket {
        guard interval.duration > 0, interval.duration <= 31 * 86400, query.utf8.count <= 300 else {
            throw NSError(domain: "TranscriberHistory", code: 2, userInfo: [NSLocalizedDescriptionKey: "Choose a valid interval of at most 31 days and a query of at most 300 bytes."])
        }
        let meetingStart = max(interval.start, meetingScope?.startDate ?? interval.start)
        let meetingEnd = min(interval.end, meetingScope?.endDateExclusive ?? interval.end)
        let scope = MeetingChatScope(selection: meetingScope?.selection ?? .all,
            startDate: meetingStart, endDateExclusive: meetingEnd)
        let meetings = kinds.contains(.meetings) && meetingStart < meetingEnd && scope.selection != .meetings([]) ? try MeetingChatRetrieval(databaseURL: databaseURL).retrieve(
            question: query.isEmpty ? "Daily recap" : query,
            scope: scope, broadRecap: query.isEmpty).passages : []
        var history: [TranscriberHistorySource] = []
        if !kinds.subtracting([.meetings]).isEmpty {
            let reader = try TranscriberHistoryReader(databaseURL: databaseURL)
            for kind in TranscriberHistoryKind.allCases where kind != .meetings && kinds.contains(kind) {
                history += try reader.samples(kind: kind, interval: interval, query: query)
            }
        }
        let packet = TranscriberHistoryPacket(from: interval.start, until: interval.end,
            meetings: meetings, history: history,
            coverage: "Partial samples, not exhaustive history. Chats use conversation update time; messages may be older.")
        guard try areCurrent(meetings: packet.meetings.map(\.citation), history: packet.history) else {
            throw GlobalSearchError.changedSources
        }
        return packet
    }

    public func areCurrent(meetings: [MeetingChatCitation], history: [TranscriberHistorySource]) throws -> Bool {
        if !history.isEmpty, try !TranscriberHistoryReader(databaseURL: databaseURL).areCurrent(history) { return false }
        guard !meetings.isEmpty else { return true }
        return try MeetingChatStore(databaseURL: databaseURL, readOnly: true).dependenciesAreCurrent(
            meetings.map { MeetingChatDependency(meetingID: $0.meetingID, revision: $0.revision) })
    }
}
