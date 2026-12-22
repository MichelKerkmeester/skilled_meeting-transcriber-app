// ───────────────────────────────────────────────────────────────
// MODULE: Sentence Timeline
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import FluidAudio
import Foundation
import NaturalLanguage

enum SentenceTimeline {
    /// Splits text into sentences whose times are interpolated by visible length.
    /// The normalizer and the formatter share this so every split lands on the same boundary.
    static func split(
        text: String,
        start: TimeInterval,
        end: TimeInterval
    ) -> [SpeechSegment] {
        let units = sentenceUnits(from: text)
        guard units.count > 1 else {
            return [SpeechSegment(start: start, end: end, text: text)]
        }

        let weights = units.map(visibleLength)
        let totalWeight = max(weights.reduce(0, +), 1)
        let totalDuration = max(end - start, 0.1)

        var cursor = start
        var segments: [SpeechSegment] = []

        for (index, unit) in units.enumerated() {
            let duration: TimeInterval
            if index == units.count - 1 {
                duration = max(end - cursor, 0.05)
            } else {
                duration = max(totalDuration * (Double(weights[index]) / Double(totalWeight)), 0.05)
            }
            let segmentEnd = min(end, cursor + duration)
            segments.append(SpeechSegment(start: cursor, end: max(segmentEnd, cursor), text: unit))
            cursor = segmentEnd
        }

        return segments
    }

    private static func sentenceUnits(from text: String) -> [String] {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        let tokenizer = NLTokenizer(unit: .sentence)
        tokenizer.string = trimmed

        var units: [String] = []
        tokenizer.enumerateTokens(in: trimmed.startIndex..<trimmed.endIndex) { range, _ in
            let sentence = trimmed[range].trimmingCharacters(in: .whitespacesAndNewlines)
            if !sentence.isEmpty {
                units.append(String(sentence))
            }
            return true
        }

        if units.count == 1 {
            let punctuationUnits = unitsByTerminalPunctuation(trimmed)
            if punctuationUnits.count > 1 { return punctuationUnits }
        }
        if units.isEmpty {
            return [trimmed]
        }
        return units
    }

    /// The tokenizer treats lowercase multi-sentence ASR text as one unit, so terminal
    /// punctuation followed by whitespace supplies the boundaries in that case.
    private static func unitsByTerminalPunctuation(_ text: String) -> [String] {
        let terminals: Set<Character> = [".", "!", "?", "…"]
        let characters = Array(text)
        var units: [String] = []
        var current = ""
        var index = 0
        while index < characters.count {
            let character = characters[index]
            current.append(character)
            index += 1
            guard terminals.contains(character) else { continue }
            while index < characters.count, terminals.contains(characters[index]) {
                current.append(characters[index])
                index += 1
            }
            guard index < characters.count, characters[index].isWhitespace else { continue }
            let sentence = current.trimmingCharacters(in: .whitespacesAndNewlines)
            if !sentence.isEmpty { units.append(sentence) }
            current = ""
            while index < characters.count, characters[index].isWhitespace {
                index += 1
            }
        }
        let tail = current.trimmingCharacters(in: .whitespacesAndNewlines)
        if !tail.isEmpty { units.append(tail) }
        return units
    }

    private static func visibleLength(of text: String) -> Int {
        text.unicodeScalars.reduce(0) { partialResult, scalar in
            partialResult + (CharacterSet.whitespacesAndNewlines.contains(scalar) ? 0 : 1)
        }
    }
}
