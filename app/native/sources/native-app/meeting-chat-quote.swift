// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Chat Quote
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The words a question to Chat is about: a selection or a block of a meeting's notes, or a line
// of its transcript. The composer holds one beside the draft until the question is sent.
import Foundation

// MARK: - 1. QUOTE

struct MeetingChatQuote: Equatable, Sendable {
    let meetingID: Int64
    /// Plain text without the blank space around it.
    let text: String
    /// Seconds into the recording, when the quote has a moment.
    let time: TimeInterval?

    /// Nil when there is nothing to quote, so an empty block opens Chat without one.
    init?(meetingID: Int64, text: String, time: TimeInterval? = nil) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        self.meetingID = meetingID
        self.text = text
        self.time = time
    }
}

/// What the notes editor asks about. The editor knows its text, not its meeting.
struct NotesAskQuote: Equatable, Sendable {
    let text: String
    var time: TimeInterval? = nil
}
