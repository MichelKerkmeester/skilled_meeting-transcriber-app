// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Chat Quoted Question
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// How a quote reads: as the chip beside the draft, and inside the question that is sent. The
// question is what Chat saves, retrieves by and answers, so the words travel with it.
import Foundation

// MARK: - 1. PRESENTATION

extension MeetingChatQuote {
    /// The shortest piece of a long quote that still says what the question is about.
    static let shortestPiece = 80

    /// The quote's moment as minutes and seconds, with hours only past an hour.
    var momentLabel: String? {
        guard let time else { return nil }
        let total = max(0, Int(time))
        let hours = total / 3_600, minutes = total % 3_600 / 60, seconds = total % 60
        return hours > 0
            ? String(format: "%d:%02d:%02d", hours, minutes, seconds)
            : String(format: "%d:%02d", minutes, seconds)
    }

    /// The chip's one line: the moment when there is one, then the words.
    var chipTitle: String {
        let words = "“" + text.split(whereSeparator: \.isNewline).joined(separator: " ") + "”"
        return momentLabel.map { $0 + " · " + words } ?? words
    }

    /// The machine's words between the question and the quote. `MeetingChatQuotedQuestion` splits on
    /// them, so a saved question reads as the person wrote it.
    static let questionLead = "\n\nAbout these words from the meeting"

    /// The question as it is sent and saved: what was typed, then the words it is about. Long words
    /// are cut to fit `limit`, the longest question Chat takes. Nil when not even a short piece
    /// fits, so the question is refused rather than sent without its quote.
    func question(about typed: String, limit: Int = 2_000) -> String? {
        let lead = Self.questionLead + (momentLabel.map { " at " + $0 } ?? "") + ":\n“"
        let tail = "”"
        let room = limit - typed.count - lead.count - tail.count
        if text.count <= room { return typed + lead + text + tail }
        guard room >= Self.shortestPiece else { return nil }
        return typed + lead + text.prefix(room - 1).trimmingCharacters(in: .whitespacesAndNewlines) + "…" + tail
    }
}

// MARK: - 2. SENT QUESTION

/// A saved question taken apart again for the page: what was typed, the moment and the words it is
/// about. Nil for a question without a quote and for any text that does not have the exact shape,
/// which is then shown as it is.
struct MeetingChatQuotedQuestion: Equatable {
    let typed: String
    let moment: String?
    let words: String

    init?(sent text: String) {
        guard let lead = text.range(of: MeetingChatQuote.questionLead),
              let open = text.range(of: ":\n“", range: lead.upperBound..<text.endIndex),
              text.hasSuffix("”") else { return nil }
        let between = text[lead.upperBound..<open.lowerBound]
        let words = text[open.upperBound...].dropLast()
        guard !words.isEmpty else { return nil }
        if between.isEmpty {
            moment = nil
        } else {
            let time = between.dropFirst(4)
            guard between.hasPrefix(" at "), !time.isEmpty,
                  time.allSatisfy({ $0.isNumber || $0 == ":" }) else { return nil }
            moment = String(time)
        }
        typed = String(text[..<lead.lowerBound])
        self.words = "“" + words + "”"
    }
}
