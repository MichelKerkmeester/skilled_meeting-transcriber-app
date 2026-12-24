// ───────────────────────────────────────────────────────────────
// MODULE: Recorded Session
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

/// Where the text of one recording stands in the transcript of its meeting.
///
/// A resumed meeting has one transcript of several sessions, and each recording holds one of them.
/// The store writes this down when a session is saved, because the transcript alone does not tell
/// that a session was recorded without text.
public enum RecordedSession: Equatable, Sendable {
    /// The session at this place, counted from zero.
    case at(Int)
    /// The transcript has no text of this recording. New text is added as a session of its own.
    case missing
    /// Nothing tells it: a meeting resumed in an earlier version, or an edit that moved the sessions
    /// since. New text replaces a session only when their words clearly match.
    case unknown
    /// The transcript has fewer sessions than when the place was written down, so an edit may have joined
    /// two of them. New text replaces nothing, because words cannot show how short the other part is.
    case joined

    /// How many sessions of a transcript have text. An empty transcript has none.
    public static func count(in transcript: String) -> Int {
        guard !transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return 0 }
        return TranscriptTimeBase.sessions(of: transcript).count
    }
}
