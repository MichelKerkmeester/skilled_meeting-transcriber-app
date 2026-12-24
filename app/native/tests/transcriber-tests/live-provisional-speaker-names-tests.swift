// ───────────────────────────────────────────────────────────────
// MODULE: Live Provisional Speaker Names Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Testing
import TranscriberCore
@testable import TranscriberApp

@MainActor @Suite("Live provisional speaker names") struct LiveProvisionalSpeakerNamesTests {

    // The source stamps lines with the Gregorian calendar in the current zone, so a segment five
    // seconds into the day reads 00:00:05 in every zone.
    private let meetingStart = Calendar(identifier: .gregorian)
        .startOfDay(for: Date(timeIntervalSince1970: 1_775_000_000))

    private func segment(_ start: Double, _ text: String) -> SpeechSegment {
        SpeechSegment(start: start, end: start + 2, text: text)
    }

    private func line(_ stamp: String, _ speaker: String, _ text: String) throws -> TranscriptChatMessage {
        try #require(TranscriptChatMessage.messages(from: "[\(stamp)] \(speaker): \(text)").first)
    }

    @Test("a recorded name is read back for its Others line")
    func recordedNameIsRead() throws {
        let names = LiveProvisionalSpeakerNames()
        names.record(
            segments: [segment(5, "First line")],
            meetingStart: meetingStart,
            customWords: [],
            name: "Person A"
        )

        let key = LiveProvisionalSpeakerNames.key(timestamp: "00:00:05", text: "First line")
        #expect(names.name(for: try line("00:00:05", "Others", "First line")) == "Person A")
        #expect(names.namesByLine.count == 1)
        #expect(names.namesByLine[key] == "Person A")
    }

    @Test("a line without a name reads nil so the bubble keeps its plain label")
    func unnamedLineReadsNil() throws {
        let names = LiveProvisionalSpeakerNames()
        names.record(
            segments: [segment(5, "First line")],
            meetingStart: meetingStart,
            customWords: [],
            name: "Person A"
        )

        #expect(names.name(for: try line("00:00:09", "Others", "Second line")) == nil)
        #expect(names.name(for: try line("00:00:06", "Others", "First line")) == nil)
        #expect(names.name(for: try line("00:00:05", "You", "First line")) == nil)
        #expect(names.name(for: try line("00:00:05", "others", "First line")) == "Person A")
    }

    @Test("an empty segment records nothing")
    func emptySegmentRecordsNothing() {
        let names = LiveProvisionalSpeakerNames()
        names.record(
            segments: [segment(5, "   ")],
            meetingStart: meetingStart,
            customWords: [],
            name: "Person A"
        )

        #expect(names.namesByLine.isEmpty)
    }

    @Test("clear drops every name, as the stop path does")
    func clearDropsEveryName() throws {
        let names = LiveProvisionalSpeakerNames()
        names.record(
            segments: [segment(5, "First line"), segment(9, "Second line")],
            meetingStart: meetingStart,
            customWords: [],
            name: "Person A"
        )
        #expect(names.namesByLine.count == 2)

        names.clear()
        #expect(names.namesByLine.isEmpty)
        #expect(names.name(for: try line("00:00:05", "Others", "First line")) == nil)

        names.clear()
        #expect(names.namesByLine.isEmpty)
    }

    @Test("a later name for the same line replaces the earlier one")
    func laterNameWins() throws {
        let names = LiveProvisionalSpeakerNames()
        names.record(
            segments: [segment(5, "First line")],
            meetingStart: meetingStart,
            customWords: [],
            name: "Person A"
        )
        names.record(
            segments: [segment(5, "First line")],
            meetingStart: meetingStart,
            customWords: [],
            name: "Person B"
        )

        #expect(names.name(for: try line("00:00:05", "Others", "First line")) == "Person B")
        #expect(names.namesByLine.count == 1)
    }

    @Test("the map holds display names and never a voice vector")
    func mapHoldsNoVectors() {
        let names = LiveProvisionalSpeakerNames()
        names.record(
            segments: [segment(5, "First line")],
            meetingStart: meetingStart,
            customWords: [],
            name: "Person A"
        )

        let stored: [String: String] = names.namesByLine
        #expect(Set(stored.values) == ["Person A"])

        // The observation macro keeps a registrar beside the map, so the check reads the property
        // the type stores for itself.
        let storedTypes: [ObjectIdentifier] = Mirror(reflecting: names).children
            .filter { !($0.label ?? "").hasSuffix("observationRegistrar") }
            .map { ObjectIdentifier(type(of: $0.value)) }
        #expect(storedTypes == [ObjectIdentifier([String: String].self)])
    }

    @Test("the live page shows a guess for its line, also when the line became several turns")
    func livePageRows() {
        let names = LiveProvisionalSpeakerNames()
        names.record(segments: [segment(5, "First line")], meetingStart: meetingStart, customWords: [], name: "Person A")
        let rows = LiveTranscriptRows.rows(from: "[00:00:05] Others: First line\n[00:00:09] Others: Second line\n[00:00:12] You: Mine",
                                           meetingStart: meetingStart)
        let shown = rows.turns.map { LiveTranscriptRows.speaker(of: $0, in: rows, names: nil, guesses: names) }
        #expect(shown.map(\.title) == ["Person A (provisional)", "Others", "You"])
        #expect(shown.map(\.isGuess) == [true, false, false])
    }

    @Test("the live pane copies everything said so far, with the words in flight")
    func copyOnTheLivePage() async throws {
        let page = try await MeetingPageProbe.make(recording: true, meeting: { $0.recordingMeetingID }) { library, _ in
            library.controller.appState.liveMeetingTranscript = "[10:00:00] You: First words."
            library.controller.appState.liveMeetingPartialOthers = "still talking"
        }
        defer { page.close() }
        let saved = NSPasteboard.general.string(forType: .string)
        defer {
            NSPasteboard.general.clearContents()
            if let saved { NSPasteboard.general.setString(saved, forType: .string) }
        }
        try await page.press("Copy transcript")
        let copied = NSPasteboard.general.string(forType: .string) ?? ""
        #expect(copied.contains("First words."))
        #expect(copied.hasSuffix("Others: still talking"))
        #expect(page.control("Copied") != nil)
    }
}
