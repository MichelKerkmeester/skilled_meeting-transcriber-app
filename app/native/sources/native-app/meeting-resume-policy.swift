// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Resume Policy
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import TranscriberCore

/// Decides whether a finished meeting may be resumed (reopened to append more
/// recording onto the same meeting row).
///
/// Resume is intentionally age-independent: users may continue transcribing into
/// an older meeting artifact when that is the right product-level grouping.
enum MeetingResumePolicy {
    /// Only finalized meetings can be resumed. Active, processing, note-only, and
    /// failed rows have separate lifecycle actions.
    static func canResume(status: MeetingStatus) -> Bool {
        status == .completed
    }

    /// Separator inserted between the prior transcript and the newly recorded one
    /// when a meeting is resumed (Approach A — concatenate, see the PRD).
    static let resumeSeparator = "\n\n— Resumed —\n\n"

    /// Whether the text holds anything a trim would keep. It stops at the first visible scalar
    /// instead of trimming and copying the whole text just to learn that it is not empty.
    static func hasVisibleText(_ text: String) -> Bool {
        text.unicodeScalars.contains { !CharacterSet.whitespacesAndNewlines.contains($0) }
    }

    /// Concatenates the prior transcript with the newly recorded one. If nothing
    /// new was captured (empty/whitespace), the prior transcript is returned
    /// unchanged so a no-op resume never appends a dangling separator.
    static func combinedResumeTranscript(prior: String, new: String) -> String {
        guard hasVisibleText(new) else { return prior }
        guard hasVisibleText(prior) else { return new }
        return prior + resumeSeparator + new
    }

    /// Keeps the last join so a partial word, which changes neither side, never trims or copies
    /// a long prior transcript again.
    @MainActor
    final class JoinedTranscriptMemory {
        private var prior: String?
        private var new: String?
        private var joined = ""

        func combined(prior: String, new: String) -> String {
            if self.prior == prior, self.new == new { return joined }
            let result = MeetingResumePolicy.combinedResumeTranscript(prior: prior, new: new)
            self.prior = prior
            self.new = new
            joined = result
            return result
        }
    }

    /// Said when a second pass added its text because nothing told which session the recording holds.
    static let unknownSessionNotice = "The app cannot tell which part of this meeting the recording holds. "
        + "It added the new text at the end and replaced nothing, so one part can be there twice."

    /// The session whose text a second pass over a recording replaces. The store knows it for every
    /// session saved since it writes that down. Only a resumed meeting of an earlier version is told by
    /// its words, and only when they clearly match one session. Another language or a bad first pass
    /// leaves no such match, and then no session may be replaced, because its text can be the only copy.
    /// An edit can also have joined two sessions. The new text then matches one part of the stored text,
    /// so it replaces it only when it covers the whole of it,
    /// and never when the store knows that the transcript once had more sessions.
    /// - Returns: Nil when the text is added as a session of its own.
    static func sessionIndex(of recordingText: String, in sessions: [String], recorded: RecordedSession) -> Int? {
        switch recorded {
        case .at(let index): return sessions.indices.contains(index) ? index : nil
        case .missing, .joined: return nil
        case .unknown: break
        }
        let pairs = wordPairs(in: recordingText)
        let scores = sessions.map { similarity(pairs, wordPairs(in: $0)) }
        guard let best = scores.indices.max(by: { scores[$0] < scores[$1] }), scores[best] >= 0.3,
              scores.indices.allSatisfy({ $0 == best || scores[best] >= 2 * scores[$0] }),
              covers(pairs, orderedWordPairs(in: sessions[best])) else { return nil }
        return best
    }

    /// Whether the new text says what the stored text says, from its start to its end. Most pairs have to
    /// be there, and no stretch of about ten seconds of speech may be missing from it.
    private static func covers(_ new: [String: Int], _ stored: [String]) -> Bool {
        let counts = stored.reduce(into: [String: Int]()) { $0[$1, default: 0] += 1 }
        let shared = counts.reduce(0) { $0 + min($1.value, new[$1.key] ?? 0) }
        guard !stored.isEmpty, Double(shared) >= 0.6 * Double(stored.count) else { return false }
        let length = min(stretchLength, stored.count)
        // The last stretch reaches back from the end, so a short rest is judged as well.
        let starts = Array(stride(from: 0, to: stored.count - length, by: length)) + [stored.count - length]
        return starts.allSatisfy { start in
            4 * stored[start..<start + length].filter { new[$0] != nil }.count >= length
        }
    }

    private static let stretchLength = 24

    /// Counts each pair of neighbouring words, without the time and the speaker of a line. Pairs tell
    /// two talks in one language apart, single words do not.
    private static func wordPairs(in text: String) -> [String: Int] {
        orderedWordPairs(in: text).reduce(into: [:]) { $0[$1, default: 0] += 1 }
    }

    private static func orderedWordPairs(in text: String) -> [String] {
        var words: [Substring] = []
        for line in text.lowercased().split(separator: "\n") {
            var spoken = line
            if line.hasPrefix("["), let label = line.range(of: ": ") { spoken = line[label.upperBound...] }
            words += spoken.split { !$0.isLetter && !$0.isNumber }
        }
        return zip(words, words.dropFirst()).map { "\($0) \($1)" }
    }

    /// The share of word pairs two texts have in common, from 0 to 1.
    private static func similarity(_ left: [String: Int], _ right: [String: Int]) -> Double {
        let total = left.values.reduce(0, +) + right.values.reduce(0, +)
        guard total > 0 else { return 0 }
        let shared = left.reduce(0) { $0 + min($1.value, right[$1.key] ?? 0) }
        return Double(2 * shared) / Double(total)
    }

    static func hasNewTranscriptContent(prior: String, new: String) -> Bool {
        hasVisibleText(new)
    }

    /// Combined visual context is prefix-capped so repeated resumes cannot grow
    /// the stored value without bound (each session's drain is already capped
    /// by MeetingScreenContextCollector).
    static let combinedVisualContextLimit = 20_000

    /// Merges the resumed meeting's stored visual context with the context the
    /// resumed session captured, mirroring combinedResumeTranscript: either
    /// side may be missing, and a no-op side never appends a dangling separator.
    /// At the cap, the oldest prior content is dropped first so the resumed
    /// session's context (the freshest) always survives whole.
    static func combinedResumeVisualContext(prior: String?, new: String?) -> String? {
        let trimmedPrior = prior?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let trimmedNew = new?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if trimmedNew.isEmpty { return trimmedPrior.isEmpty ? nil : prior }
        guard !trimmedPrior.isEmpty, let prior, let new else { return new }
        return String((prior + resumeSeparator + new).suffix(combinedVisualContextLimit))
    }
}

/// The saved audio of one session of a meeting. A resumed meeting has one for each session that kept
/// its recording.
struct MeetingRecordingPart: Equatable, Identifiable {
    let path: String
    let savedAt: Date
    var id: String { path }

    /// The parts that are on disk, oldest first, each path once.
    static func parts(paths: [String], savedAt: (String) -> Date? = Self.creationDate) -> [MeetingRecordingPart] {
        var seen: Set<String> = []
        return paths
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && seen.insert($0).inserted }
            .compactMap { path in savedAt(path).map { MeetingRecordingPart(path: path, savedAt: $0) } }
            .sorted { $0.savedAt < $1.savedAt }
    }

    static func creationDate(_ path: String) -> Date? {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: path) else { return nil }
        return attributes[.creationDate] as? Date ?? .distantPast
    }
}
