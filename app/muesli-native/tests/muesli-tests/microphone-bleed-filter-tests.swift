// ───────────────────────────────────────────────────────────────
// MODULE: Microphone Bleed Filter Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import FluidAudio
import Foundation
import Testing
@testable import MuesliNativeApp

@Suite("Microphone bleed filter")
struct MicrophoneBleedFilterTests {

    @Test("drops an identical echo sentence and every injected echo in the measured fixture")
    func dropsIdenticalEchoAndMeasuredFixtureEchoes() {
        let mic = [SpeechSegment(start: 0, end: 2, text: "alpha beta gamma delta epsilon")]
        let system = [SpeechSegment(start: 0, end: 2, text: "alpha beta gamma delta epsilon")]
        let result = MicrophoneBleedFilter.filter(micTurns: mic, systemSegments: system)
        #expect(result.micTurns.isEmpty)
        #expect(result.droppedSentences == 1)
        #expect(result.droppedWords == 5)
        #expect(result.droppedCharacters == "alpha beta gamma delta epsilon".count)

        let fixture = BleedFilterFixtures.measuredShape
        #expect(fixture.micTurns.count == 38)
        #expect(fixture.systemSegments.count == 30)
        #expect(fixture.echoSentences.count == 11)
        #expect(fixture.localSentences.count == 19)
        #expect(fixture.injectedLocalSentences.count == 4)
        #expect(fixture.backchannels.count == 3)
        #expect(fixture.runCharacterCounts.count == 3)
        #expect(fixture.runCharacterCounts.allSatisfy { $0 > 2_000 })
        let fraction = BleedFilterFixtures.sharedTrigramFraction(fixture)
        #expect(abs(fraction - 0.36) < 0.03)
        #expect(fixture.farAwaySentence.hasPrefix(fixture.systemSegments[20].text.prefix(20)))

        let filtered = MicrophoneBleedFilter.filter(
            micTurns: fixture.micTurns,
            systemSegments: fixture.systemSegments
        )
        #expect(filtered.droppedSentences == fixture.expectedDroppedSentences)
        #expect(filtered.droppedWords == fixture.expectedDroppedWords)
        let keptTexts = Set(filtered.micTurns.map(\.text))
        for echo in fixture.echoSentences where echo != fixture.farAwaySentence {
            #expect(!keptTexts.contains(echo))
        }
        #expect(filtered.micTurns.filter { $0.text == fixture.farAwaySentence }.count == 1)
        for local in fixture.localSentences + fixture.injectedLocalSentences + fixture.backchannels {
            #expect(keptTexts.contains(local))
        }
        #expect(keptTexts.contains(fixture.farAwaySentence))
    }

    @Test("keeps a mic sentence with no shared trigram")
    func keepsMicSentenceWithNoSharedTrigrams() {
        let result = MicrophoneBleedFilter.filter(
            micTurns: [SpeechSegment(start: 1, end: 3, text: "we are talking about entirely different things")],
            systemSegments: [SpeechSegment(start: 1, end: 3, text: "nothing in common here today")]
        )
        #expect(result.micTurns.map(\.text) == ["we are talking about entirely different things"])
        #expect(result.droppedSentences == 0)
        #expect(result.droppedWords == 0)
    }

    @Test("keeps a two-word backchannel inside a system window under the word floor")
    func keepsTwoWordBackchannelUnderWordFloor() {
        let result = MicrophoneBleedFilter.filter(
            micTurns: [SpeechSegment(start: 1, end: 1.5, text: "yes right")],
            systemSegments: [SpeechSegment(start: 0.5, end: 2, text: "yes right")]
        )
        #expect(result.micTurns.map(\.text) == ["yes right"])
        #expect(result.droppedSentences == 0)
    }

    @Test("drops only the echo half of a mixed sentence")
    func dropsOnlyEchoHalfOfMixedSentence() {
        let result = MicrophoneBleedFilter.filter(
            micTurns: [SpeechSegment(start: 0, end: 4, text: "so the plan is this. can you hear me okay")],
            systemSegments: [SpeechSegment(start: 1.5, end: 4, text: "can you hear me okay")]
        )
        #expect(result.micTurns.count == 1)
        #expect(result.micTurns[0].text.hasPrefix("so the plan is this"))
        #expect(result.droppedSentences == 1)
        #expect(result.droppedWords == 5)
    }

    @Test("keeps the same text when the system segment is outside the padded time window")
    func keepsMatchingSentenceOutsideTimeWindow() {
        let text = "we will review the quarterly budget tomorrow morning"
        let result = MicrophoneBleedFilter.filter(
            micTurns: [SpeechSegment(start: 60, end: 63, text: text)],
            systemSegments: [SpeechSegment(start: 0, end: 3, text: text)]
        )
        #expect(result.micTurns.map(\.text) == [text])
        #expect(result.droppedSentences == 0)
    }

    @Test("keeps a 0.59 overlap ratio and drops 0.61 at the 0.6 boundary")
    func boundaryThresholdKeepsPointFiveNineAndDropsPointSixOne() {
        let words = (0..<102).map { "token\(String(format: "%03d", $0))" }
        let sentence = words.joined(separator: " ")
        let mic = [SpeechSegment(start: 0, end: 10, text: sentence)]
        let lower = words.prefix(61).joined(separator: " ")
        let upper = words.prefix(63).joined(separator: " ")

        let kept = MicrophoneBleedFilter.filter(
            micTurns: mic,
            systemSegments: [SpeechSegment(start: 0, end: 10, text: lower)]
        )
        #expect(kept.micTurns.count == 1)
        #expect(kept.droppedSentences == 0)

        let dropped = MicrophoneBleedFilter.filter(
            micTurns: mic,
            systemSegments: [SpeechSegment(start: 0, end: 10, text: upper)]
        )
        #expect(dropped.micTurns.isEmpty)
        #expect(dropped.droppedSentences == 1)
    }

    @Test("normalizes punctuation, case and Devanagari combining marks")
    func normalizesPunctuationCaseAndDevanagariCombiningMarks() {
        #expect(
            MicrophoneBleedFilter.normalizedText("Hello, WORLD! रिश्ते में संवाद")
                == "hello world रिश्ते में संवाद"
        )

        let punctuation = MicrophoneBleedFilter.filter(
            micTurns: [SpeechSegment(start: 0, end: 2, text: "The Quick, Brown Fox!")],
            systemSegments: [SpeechSegment(start: 0, end: 2, text: "the quick brown fox")]
        )
        #expect(punctuation.micTurns.isEmpty)
        #expect(punctuation.droppedSentences == 1)

        let devanagari = MicrophoneBleedFilter.filter(
            micTurns: [SpeechSegment(start: 0, end: 2, text: "विस्तार से बताइए कृपया")],
            systemSegments: [SpeechSegment(start: 0, end: 2, text: "रिश्ते में संवाद जरूरी है")]
        )
        #expect(devanagari.micTurns.map(\.text) == ["विस्तार से बताइए कृपया"])
        #expect(devanagari.droppedSentences == 0)
    }

    @Test("leaves mic turns untouched without an overlapping system segment and returns zero counts")
    func leavesMicTurnsUntouchedWithoutOverlappingSystemSegments() {
        let mic = [
            SpeechSegment(start: 0, end: 2, text: "first local sentence"),
            SpeechSegment(start: 4, end: 6, text: "second local sentence"),
        ]
        let result = MicrophoneBleedFilter.filter(
            micTurns: mic,
            systemSegments: [SpeechSegment(start: 100, end: 104, text: "first local sentence")],
            configuration: BleedFilterConfiguration()
        )
        #expect(result.micTurns.map(\.text) == mic.map(\.text))
        #expect(result.droppedSentences == 0)
        #expect(result.droppedWords == 0)
        #expect(result.droppedCharacters == 0)
    }

    @Test("preserveAll keeps every mic turn for a user who turns the filter off")
    func preserveAllKeepsEveryMicTurn() {
        let text = "we will review the quarterly budget tomorrow morning"
        let result = MicrophoneBleedFilter.filter(
            micTurns: [SpeechSegment(start: 0, end: 3, text: text)],
            systemSegments: [SpeechSegment(start: 0, end: 3, text: text)],
            configuration: .preserveAll
        )
        #expect(result.micTurns.map(\.text) == [text])
        #expect(result.droppedSentences == 0)
        #expect(result.droppedWords == 0)
    }
}
