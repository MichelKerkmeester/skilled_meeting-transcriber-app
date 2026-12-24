// ───────────────────────────────────────────────────────────────
// MODULE: Microphone Bleed Filter
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import FluidAudio
import Foundation

struct BleedFilterConfiguration: Equatable, Sendable {
    var isEnabled: Bool = true
    var overlapThreshold: Double = 0.6
    var windowPaddingSeconds: Double = 0.75
    var minimumSentenceWords: Int = 4
    var minimumSharedTrigrams: Int = 2

    init(
        isEnabled: Bool = true,
        overlapThreshold: Double = 0.6,
        windowPaddingSeconds: Double = 0.75,
        minimumSentenceWords: Int = 4,
        minimumSharedTrigrams: Int = 2
    ) {
        self.isEnabled = isEnabled
        self.overlapThreshold = overlapThreshold
        self.windowPaddingSeconds = windowPaddingSeconds
        self.minimumSentenceWords = minimumSentenceWords
        self.minimumSharedTrigrams = minimumSharedTrigrams
    }

    static let `default` = BleedFilterConfiguration()
    /// Keeps every microphone turn, for callers and users that turn the filter off.
    static let preserveAll = BleedFilterConfiguration(isEnabled: false)
}

struct BleedFilterResult: Sendable {
    let micTurns: [SpeechSegment]
    let droppedSentences: Int
    let droppedWords: Int
    let droppedCharacters: Int
    /// What is left of each turn that lost a sentence, by the place of the turn in the input. A turn
    /// that is not named here passed whole.
    var turnsWithDrops: [Int: [SpeechSegment]] = [:]
}

enum MicrophoneBleedFilter {
    private struct SystemEntry {
        let start: TimeInterval
        let end: TimeInterval
        let paddedStart: TimeInterval
        let paddedEnd: TimeInterval
        let trigrams: Set<String>
    }

    /// Drops the microphone sentences whose words repeat the system route in a padded
    /// time window. The sentence is the unit so a mixed turn keeps its local half.
    static func filter(
        micTurns: [SpeechSegment],
        systemSegments: [SpeechSegment],
        configuration: BleedFilterConfiguration = .default
    ) -> BleedFilterResult {
        guard configuration.isEnabled else {
            return BleedFilterResult(
                micTurns: micTurns,
                droppedSentences: 0,
                droppedWords: 0,
                droppedCharacters: 0
            )
        }

        let systemEntries = systemSegments.map { segment in
            SystemEntry(
                start: segment.start,
                end: segment.end,
                paddedStart: segment.start - configuration.windowPaddingSeconds,
                paddedEnd: segment.end + configuration.windowPaddingSeconds,
                trigrams: trigrams(in: words(in: normalizedText(segment.text)))
            )
        }
        let hasSystemSegments = !systemEntries.isEmpty

        var keptTurns: [SpeechSegment] = []
        var droppedSentences = 0
        var droppedWords = 0
        var droppedCharacters = 0
        var turnsWithDrops: [Int: [SpeechSegment]] = [:]

        for (turnIndex, turn) in micTurns.enumerated() {
            let droppedBefore = droppedSentences
            let keptBefore = keptTurns.count
            let overlappingSystem = hasSystemSegments && systemEntries.contains {
                overlaps(turn, padded: $0, configuration: configuration)
            }
            let sentences: [SpeechSegment]
            if overlappingSystem {
                sentences = SentenceTimeline.split(
                    text: turn.text,
                    start: turn.start,
                    end: max(turn.end, turn.start + 0.1)
                )
            } else {
                sentences = [turn]
            }

            for sentence in sentences {
                let normalized = normalizedText(sentence.text)
                let sentenceWords = words(in: normalized)
                guard sentenceWords.count >= configuration.minimumSentenceWords else {
                    keptTurns.append(sentence)
                    continue
                }

                let candidates = hasSystemSegments ? systemEntries.filter {
                    overlaps(sentence, padded: $0, configuration: configuration)
                } : []
                guard !candidates.isEmpty else {
                    keptTurns.append(sentence)
                    continue
                }

                let sentenceTrigrams = trigrams(in: sentenceWords)
                guard !sentenceTrigrams.isEmpty else {
                    keptTurns.append(sentence)
                    continue
                }
                let systemTrigrams = candidates.reduce(into: Set<String>()) { combined, entry in
                    combined.formUnion(entry.trigrams)
                }
                let sharedCount = sentenceTrigrams.reduce(0) { count, trigram in
                    count + (systemTrigrams.contains(trigram) ? 1 : 0)
                }
                let overlapRatio = Double(sharedCount) / Double(sentenceTrigrams.count)
                let shouldDrop = sharedCount >= configuration.minimumSharedTrigrams
                    && overlapRatio >= configuration.overlapThreshold

                if shouldDrop {
                    droppedSentences += 1
                    droppedWords += sentenceWords.count
                    droppedCharacters += sentence.text.count
                } else {
                    keptTurns.append(sentence)
                }
            }
            if droppedSentences > droppedBefore {
                turnsWithDrops[turnIndex] = Array(keptTurns[keptBefore...])
            }
        }

        return BleedFilterResult(
            micTurns: keptTurns,
            droppedSentences: droppedSentences,
            droppedWords: droppedWords,
            droppedCharacters: droppedCharacters,
            turnsWithDrops: turnsWithDrops
        )
    }

    /// One normaliser for the filter and the reconciler, so the two cannot drift.
    static func normalizedText(_ text: String) -> String {
        let lowercase = text.lowercased()
        let replaced = lowercase.replacingOccurrences(
            of: #"[^\p{L}\p{M}\p{N}\s]"#,
            with: " ",
            options: .regularExpression
        )
        return replaced.replacingOccurrences(
            of: #"\s+"#,
            with: " ",
            options: .regularExpression
        ).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func overlaps(
        _ segment: SpeechSegment,
        padded system: SystemEntry,
        configuration: BleedFilterConfiguration
    ) -> Bool {
        let start = segment.start
        let end = max(segment.end, start)
        return start <= system.paddedEnd && system.paddedStart <= end
    }

    private static func words(in normalized: String) -> [String] {
        normalized.isEmpty ? [] : normalized.split(separator: " ").map(String.init)
    }

    /// A shared trigram is built inside one segment, never across a boundary into the next.
    private static func trigrams(in words: [String]) -> Set<String> {
        guard words.count >= 3 else { return [] }
        var result = Set<String>()
        for index in 0..<(words.count - 2) {
            result.insert("\(words[index]) \(words[index + 1]) \(words[index + 2])")
        }
        return result
    }
}
