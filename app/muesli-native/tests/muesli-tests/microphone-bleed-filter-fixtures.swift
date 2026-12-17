// ───────────────────────────────────────────────────────────────
// MODULE: Microphone Bleed Filter Fixtures
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import FluidAudio
import Foundation
@testable import MuesliNativeApp

struct BleedFilterFixture {
    let micTurns: [SpeechSegment]
    let systemSegments: [SpeechSegment]
    let echoSentences: [String]
    let localSentences: [String]
    let injectedLocalSentences: [String]
    let backchannels: [String]
    let farAwaySentence: String
    let farAwaySystemStart: TimeInterval
    let runCharacterCounts: [Int]
    let expectedDroppedSentences: Int
    let expectedDroppedWords: Int
}

enum BleedFilterFixtures {
    private static let wordsPerSentence = 36
    private static let sentenceDuration: TimeInterval = 4.0
    private static let sentenceGap: TimeInterval = 0.2
    private static let sentencesPerRun = 10
    private static let runGap: TimeInterval = 5.0

    private static let echoStems = [
        "brazlek", "crombel", "darnith", "fenlora", "glimber", "harvoth", "jombril", "kelvane",
        "lornisk", "mervolt", "norveth", "pelgrim", "quorlan", "rivmoor", "soltane", "torvick",
    ]
    private static let localStems = [
        "ashbren", "belwick", "cindral", "droveth", "elmarin", "faldorn", "gorvane", "hilmoor",
        "irvbeck", "jaldren", "korvish", "lendral", "morvane", "neldrik", "orveth", "palbrin",
    ]
    private static let tails = ["a", "en", "is"]

    private static func vocabulary(stems: [String]) -> [String] {
        stems.flatMap { stem in tails.map { stem + $0 } }
    }

    private static let echoVocabulary = vocabulary(stems: echoStems)
    private static let localVocabulary = vocabulary(stems: localStems)

    private static func sentence(
        words: [String],
        offset: Int,
        count: Int = wordsPerSentence
    ) -> String {
        (0..<count).map { words[(offset + $0) % words.count] }.joined(separator: " ")
    }

    private static func runStart(_ run: Int) -> TimeInterval {
        let runSpan = Double(sentencesPerRun - 1) * (sentenceDuration + sentenceGap) + sentenceDuration
        return Double(run) * (runSpan + runGap)
    }

    static let measuredShape: BleedFilterFixture = makeMeasuredShape()

    private static func makeMeasuredShape() -> BleedFilterFixture {
        let echoIndices: Set<Int> = [0, 1, 2, 3, 10, 11, 12, 13, 20, 21, 22]
        var micTurns: [SpeechSegment] = []
        var systemSegments: [SpeechSegment] = []
        var echoSentences: [String] = []
        var localSentences: [String] = []
        var runTexts = ["", "", ""]

        for index in 0..<(sentencesPerRun * 3) {
            let run = index / sentencesPerRun
            let position = index % sentencesPerRun
            let start = runStart(run) + Double(position) * (sentenceDuration + sentenceGap)
            let end = start + sentenceDuration
            let isEcho = echoIndices.contains(index)
            let micText = isEcho
                ? sentence(words: echoVocabulary, offset: index * 7)
                : sentence(words: localVocabulary, offset: index * 5)
            if isEcho {
                echoSentences.append(micText)
                systemSegments.append(SpeechSegment(start: start, end: end, text: micText))
            } else {
                localSentences.append(micText)
                let otherSystemText = sentence(words: echoVocabulary, offset: index * 11 + 3)
                systemSegments.append(SpeechSegment(start: start, end: end, text: otherSystemText))
            }
            micTurns.append(SpeechSegment(start: start, end: end, text: micText))
            runTexts[run] += micText
        }

        var injectedLocalSentences: [String] = []
        for index in 0..<4 {
            let text = sentence(words: localVocabulary, offset: 200 + index * 3, count: 6)
            injectedLocalSentences.append(text)
            let start = 160 + Double(index) * 5
            micTurns.append(SpeechSegment(start: start, end: start + sentenceDuration, text: text))
        }

        var backchannels: [String] = []
        for index in 0..<3 {
            let text = "\(localVocabulary[index * 2]) \(localVocabulary[index * 2 + 1])"
            backchannels.append(text)
            let start = 2.0 + Double(index) * 4.2
            micTurns.append(SpeechSegment(start: start, end: start + 0.5, text: text))
        }

        let repeatedSystem = systemSegments[20]
        let farAwayStart = repeatedSystem.start + 90
        let farAwaySentence = repeatedSystem.text
        micTurns.append(SpeechSegment(
            start: farAwayStart,
            end: farAwayStart + sentenceDuration,
            text: farAwaySentence
        ))

        return BleedFilterFixture(
            micTurns: micTurns.sorted { $0.start < $1.start },
            systemSegments: systemSegments.sorted { $0.start < $1.start },
            echoSentences: echoSentences,
            localSentences: localSentences,
            injectedLocalSentences: injectedLocalSentences,
            backchannels: backchannels,
            farAwaySentence: farAwaySentence,
            farAwaySystemStart: repeatedSystem.start,
            runCharacterCounts: runTexts.map(\.count),
            expectedDroppedSentences: echoSentences.count,
            expectedDroppedWords: echoSentences.count * wordsPerSentence
        )
    }

    /// Share of microphone trigrams that match words of a system turn in the padded window.
    static func sharedTrigramFraction(_ fixture: BleedFilterFixture) -> Double {
        func words(_ text: String) -> [String] {
            let normalized = MicrophoneBleedFilter.normalizedText(text)
            return normalized.isEmpty ? [] : normalized.split(separator: " ").map(String.init)
        }
        func trigrams(_ words: [String]) -> [String] {
            guard words.count >= 3 else { return [] }
            return (0..<(words.count - 2)).map { "\(words[$0]) \(words[$0 + 1]) \(words[$0 + 2])" }
        }
        let system = fixture.systemSegments.map { segment in
            (segment: segment, trigrams: Set(trigrams(words(segment.text))))
        }
        var total = 0
        var shared = 0
        for turn in fixture.micTurns {
            let sentenceTrigrams = trigrams(words(turn.text))
            total += sentenceTrigrams.count
            let candidates = system.filter { entry in
                turn.start <= entry.segment.end + 0.75 && entry.segment.start - 0.75 <= turn.end
            }
            let pool = candidates.reduce(into: Set<String>()) { $0.formUnion($1.trigrams) }
            shared += sentenceTrigrams.filter { pool.contains($0) }.count
        }
        return total > 0 ? Double(shared) / Double(total) : 0
    }
}
