// ───────────────────────────────────────────────────────────────
// MODULE: Transcript Turns
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Purpose: Splits a saved transcript into spoken turns for the finished meeting's
// Transcript tab, one bubble per turn.

// MARK: - 1. IMPORTS
import Foundation
import TranscriberCore

// MARK: - 2. TRANSCRIPT TURNS
/// The app's own writers stamp every line with a generic label (`You`, `Others`, `Speaker 2`) and
/// apply names at display time. A transcript that reached the store another way, an import, a
/// hand edit or a model that wrote names into its own text, can carry a person's name as the
/// label, or several `Name: text` turns run together inside one line. The line parser takes only
/// generic labels, so such a line reads as one unnamed block. This reads the names as speakers
/// and splits a run of turns, for display only: the stored text is never rewritten, and every
/// word keeps its place in order.
enum TranscriptTurns {
    /// A label longer than this is a sentence that happens to hold a colon, not a name.
    static let maxLabelLength = 32
    static let maxLabelWords = 4

    /// Lowercase words a name may carry between its capitalized parts, as in a family name.
    private static let nameParticles: Set<String> = [
        "al", "bin", "da", "de", "del", "della", "den", "der", "di", "du", "la", "le", "ten", "ter", "van", "von",
    ]

    /// One turn per speaker change, numbered in order. Each turn keeps the ordinal of the line it
    /// came from in `sourceLine`, which is how a citation into the stored text finds its turn.
    static func turns(from transcript: String) -> [TranscriptChatMessage] {
        turns(fromLines: TranscriptChatMessage.messages(from: transcript))
    }

    /// The turns of lines already read from a transcript.
    static func turns(fromLines lines: [TranscriptChatMessage]) -> [TranscriptChatMessage] {
        growth(fromLines: lines).turns
    }

    /// The turns of a transcript and what reading them learned, kept so lines appended later can be
    /// added to them without splitting the older lines again.
    struct Growth {
        var turns: [TranscriptChatMessage]
        var known: Set<String>
        var inlineCounts: [String: Int]
    }

    /// The full turn read, together with the speakers and inline-name counts it was decided by.
    static func growth(fromLines lines: [TranscriptChatMessage]) -> Growth {
        guard !lines.isEmpty else { return Growth(turns: [], known: [], inlineCounts: [:]) }

        // A timestamped line always comes from a writer that puts a label first, so a name there
        // is a speaker. An untimestamped line only counts as named when that name already
        // speaks somewhere else in the transcript.
        var labeled = lines.map(stepOne)
        let known = Set(labeled.compactMap(\.speaker))
        labeled = labeled.map { line in
            guard line.speaker == nil, let split = leadingLabel(in: line.text), known.contains(split.label) else { return line }
            return TranscriptChatMessage(id: line.id, timestamp: line.timestamp, speaker: split.label, text: split.body)
        }

        // A name inside a line opens a turn when it is a known speaker, when it opens turns more
        // than once in the transcript, or when its line holds at least two such openings. A lone
        // "Note: ..." in the middle of speech meets none of these and stays text.
        let candidatesByLine = labeled.map { inlineCandidates(in: $0.text) }
        var inlineCounts: [String: Int] = [:]
        for candidates in candidatesByLine {
            for candidate in candidates { inlineCounts[candidate.label, default: 0] += 1 }
        }

        var turns: [TranscriptChatMessage] = []
        turns.reserveCapacity(labeled.count)
        for (line, candidates) in zip(labeled, candidatesByLine) {
            let accepted = candidates.filter { candidate in
                known.contains(candidate.label) || inlineCounts[candidate.label, default: 0] >= 2 || candidates.count >= 2
            }
            for piece in pieces(of: line, splitAt: accepted) {
                turns.append(turn(piece, of: line, id: turns.count))
            }
        }
        return Growth(turns: turns, known: known, inlineCounts: inlineCounts)
    }

    /// The first label pass: a timestamped line without a parsed speaker can still start with a name.
    private static func stepOne(_ line: TranscriptChatMessage) -> TranscriptChatMessage {
        guard line.speaker == nil, line.timestamp != nil, let split = leadingLabel(in: line.text) else { return line }
        return TranscriptChatMessage(id: line.id, timestamp: line.timestamp, speaker: split.label, text: split.body)
    }

    /// Appends the turns of new lines to a kept transcript that was empty or ended in a line break.
    /// Returns false when a new line could change how a kept line splits, or carries a resume mark,
    /// so the caller reads the whole transcript again. The kept turns and counts change only when it
    /// returns true.
    static func growing(_ growth: inout Growth, with lines: [TranscriptChatMessage]) -> Bool {
        let known = growth.known
        var labeled: [TranscriptChatMessage] = []
        labeled.reserveCapacity(lines.count)
        for line in lines {
            let first = stepOne(line)
            if let speaker = first.speaker {
                // A name the transcript did not know can relabel earlier lines.
                guard known.contains(speaker) else { return false }
            }
            labeled.append(first)
        }

        labeled = labeled.map { line in
            guard line.speaker == nil, let split = leadingLabel(in: line.text), known.contains(split.label) else { return line }
            return TranscriptChatMessage(id: line.id, timestamp: line.timestamp, speaker: split.label, text: split.body)
        }

        var inlineCounts = growth.inlineCounts
        let candidatesByLine = labeled.map { line -> [Candidate] in
            let candidates = inlineCandidates(in: line.text)
            for candidate in candidates { inlineCounts[candidate.label, default: 0] += 1 }
            return candidates
        }
        // A second occurrence of an unknown inline name makes earlier lone matches open turns too.
        for candidates in candidatesByLine {
            for candidate in candidates where !known.contains(candidate.label) {
                if growth.inlineCounts[candidate.label, default: 0] == 1,
                   inlineCounts[candidate.label, default: 0] >= 2 { return false }
            }
        }
        for line in labeled where TranscriptTimeBase.isResumeMark(line.text) { return false }

        for (line, candidates) in zip(labeled, candidatesByLine) {
            let accepted = candidates.filter { candidate in
                known.contains(candidate.label) || inlineCounts[candidate.label, default: 0] >= 2 || candidates.count >= 2
            }
            for piece in pieces(of: line, splitAt: accepted) {
                let id = growth.turns.count
                growth.turns.append(turn(piece, of: line, id: id))
            }
        }
        growth.inlineCounts = inlineCounts
        return true
    }

    private static func turn(_ piece: (speaker: String?, text: String), of line: TranscriptChatMessage,
                             id: Int) -> TranscriptChatMessage {
        TranscriptChatMessage(id: id, timestamp: line.timestamp, speaker: piece.speaker, text: piece.text,
                              sourceLine: line.id)
    }

    /// The last transcript read and its turns. A view's initializer runs on every render of the
    /// page around it, so a long transcript is split once per change instead of once per render.
    @MainActor private static var memo: (transcript: String, turns: [TranscriptChatMessage])?

    @MainActor
    static func cachedTurns(from transcript: String) -> [TranscriptChatMessage] {
        if let memo, memo.transcript == transcript { return memo.turns }
        let parsed = turns(from: transcript)
        memo = (transcript, parsed)
        return parsed
    }

    /// The first turn drawn from a stored line, or nil when the line is not in the transcript.
    static func turnID(forLine line: Int, in turns: [TranscriptChatMessage]) -> Int? {
        turns.first { $0.sourceLine == line }?.id
    }

    // MARK: - 3. LABELS

    /// A speaker label and the words after it, when `text` opens with `Label: body`.
    static func leadingLabel(in text: String) -> (label: String, body: String)? {
        guard let colon = text.range(of: ": ") else { return nil }
        let label = String(text[..<colon.lowerBound])
        guard isSpeakerLabel(label) else { return nil }
        let body = text[colon.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines)
        guard !body.isEmpty else { return nil }
        return (label, body)
    }

    /// Whether `label` reads as who is talking: a generic label the line parser knows, or a
    /// person's name of up to four words, capitalized apart from name particles.
    static func isSpeakerLabel(_ label: String) -> Bool {
        guard !label.isEmpty, label.count <= maxLabelLength, label == label.trimmingCharacters(in: .whitespaces) else {
            return false
        }
        if TranscriptChatMessage.isLikelySpeakerLabel(label) { return true }
        let words = label.split(separator: " ", omittingEmptySubsequences: false)
        guard !words.isEmpty, words.count <= maxLabelWords else { return false }
        for (index, word) in words.enumerated() {
            guard let first = word.first, word.allSatisfy(isNameCharacter) else { return false }
            if first.isUppercase || (index > 0 && first.isNumber) { continue }
            // A particle sits between name parts, never first or last.
            guard index > 0, index < words.count - 1, nameParticles.contains(String(word)) else { return false }
        }
        return words[0].first?.isLetter == true
    }

    private static func isNameCharacter(_ character: Character) -> Bool {
        character.isLetter || character.isNumber || character == "-" || character == "'" || character == "\u{2019}" || character == "."
    }

    // MARK: - 4. INLINE TURNS

    struct Candidate: Equatable {
        let label: String
        /// Where the label starts in the line's text.
        let labelStart: String.Index
        /// Where the spoken words after `Label: ` start.
        let bodyStart: String.Index
    }

    /// Every `Name: ` inside the text that opens a sentence, in order. The text's own first label
    /// was already read by the line parser, so a candidate at the very start is a second label.
    static func inlineCandidates(in text: String) -> [Candidate] {
        var found: [Candidate] = []
        var searchStart = text.startIndex
        while let colon = text.range(of: ": ", range: searchStart..<text.endIndex) {
            searchStart = colon.upperBound
            let labelStart = sentenceStart(before: colon.lowerBound, in: text)
            let label = String(text[labelStart..<colon.lowerBound])
            guard isSpeakerLabel(label) else { continue }
            // A label needs words after it, or it is only a trailing colon.
            let rest = text[colon.upperBound...]
            guard rest.contains(where: { !$0.isWhitespace }) else { continue }
            found.append(Candidate(label: label, labelStart: labelStart, bodyStart: colon.upperBound))
        }
        return found
    }

    /// The start of the sentence holding `index`: just past the last `.`, `?`, `!` or `…` that is
    /// followed by a space, or the start of the text.
    private static func sentenceStart(before index: String.Index, in text: String) -> String.Index {
        var cursor = index
        while cursor > text.startIndex {
            let previous = text.index(before: cursor)
            if text[previous].isWhitespace, previous > text.startIndex {
                let mark = text[text.index(before: previous)]
                if mark == "." || mark == "?" || mark == "!" || mark == "\u{2026}" {
                    return cursor
                }
            }
            if text[previous].isNewline { return cursor }
            cursor = previous
        }
        return text.startIndex
    }

    /// The line cut at each accepted candidate. Words before the first one stay with the line's
    /// own speaker; each candidate's words run to the next candidate.
    private static func pieces(of line: TranscriptChatMessage, splitAt candidates: [Candidate]) -> [(speaker: String?, text: String)] {
        guard !candidates.isEmpty else { return [(line.speaker, line.text)] }
        let text = line.text
        var result: [(speaker: String?, text: String)] = []
        let lead = text[..<candidates[0].labelStart].trimmingCharacters(in: .whitespacesAndNewlines)
        if !lead.isEmpty { result.append((line.speaker, lead)) }
        for (index, candidate) in candidates.enumerated() {
            let end = index + 1 < candidates.count ? candidates[index + 1].labelStart : text.endIndex
            let body = text[candidate.bodyStart..<end].trimmingCharacters(in: .whitespacesAndNewlines)
            result.append((candidate.label, body))
        }
        return result
    }
}
