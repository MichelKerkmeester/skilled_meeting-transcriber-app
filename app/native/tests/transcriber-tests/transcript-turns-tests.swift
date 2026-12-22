// ───────────────────────────────────────────────────────────────
// MODULE: Transcript Turns Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import TranscriberCore
import Testing
@testable import TranscriberApp

// MARK: - 1. TURN SPLITTING
@Suite("Transcript turns")
struct TranscriptTurnsTests {
    private func words(_ text: String) -> [Substring] {
        text.split(whereSeparator: \.isWhitespace)
    }

    @Test("a line with a generic label and no inline name stays one turn")
    func noPrefix() {
        let turns = TranscriptTurns.turns(from: "[10:00:00] Speaker 1: Hello there, thanks for joining.")

        #expect(turns.count == 1)
        #expect(turns[0].speaker == "Speaker 1")
        #expect(turns[0].timestamp == "10:00:00")
        #expect(turns[0].text == "Hello there, thanks for joining.")
        #expect(turns[0].sourceLine == 0)
    }

    @Test("a line with no label at all keeps its words and names no speaker")
    func noLabel() {
        let turns = TranscriptTurns.turns(from: "just some words without a speaker")

        #expect(turns.count == 1)
        #expect(turns[0].speaker == nil)
        #expect(turns[0].text == "just some words without a speaker")
    }

    @Test("several name prefixes inside one line become one turn each, in order")
    func multiplePrefixes() {
        let line = "[10:00:00] Alex Morgan: Hello there. Sam Lee: Hi, good to see you. Alex Morgan: Shall we start?"
        let turns = TranscriptTurns.turns(from: line)

        #expect(turns.map(\.speaker) == ["Alex Morgan", "Sam Lee", "Alex Morgan"])
        #expect(turns.map(\.text) == ["Hello there.", "Hi, good to see you.", "Shall we start?"])
        #expect(turns.map(\.id) == [0, 1, 2])
        #expect(turns.allSatisfy { $0.timestamp == "10:00:00" && $0.sourceLine == 0 })
    }

    @Test("splitting never loses or reorders a word")
    func keepsEveryWord() {
        let line = "[10:00:00] Alex Morgan: First point. Then a second. Sam Lee: A reply here. Alex Morgan: And a close."
        let turns = TranscriptTurns.turns(from: line)
        let spoken = turns.flatMap { words($0.text) }

        #expect(spoken == words("First point. Then a second. A reply here. And a close."))
    }

    @Test("a colon inside what was said is not a speaker")
    func colonInsideText() {
        let line = "[10:00:00] Speaker 1: The plan is simple: we ship at 10:30 on Friday. Remember: bring the keys."
        let turns = TranscriptTurns.turns(from: line)

        #expect(turns.count == 1)
        #expect(turns[0].speaker == "Speaker 1")
        #expect(turns[0].text == "The plan is simple: we ship at 10:30 on Friday. Remember: bring the keys.")
    }

    @Test("names with spaces and particles are speakers")
    func namesWithSpaces() {
        let turns = TranscriptTurns.turns(from: """
        [10:00:00] Anna van Dijk: Good morning.
        [10:00:05] Mary Ann Lee: Morning. Anna van Dijk: Ready when you are.
        """)

        #expect(turns.map(\.speaker) == ["Anna van Dijk", "Mary Ann Lee", "Anna van Dijk"])
        #expect(turns.map(\.text) == ["Good morning.", "Morning.", "Ready when you are."])
        #expect(turns.map(\.sourceLine) == [0, 1, 1])
    }

    @Test("an untimestamped line counts as named only when that name speaks elsewhere")
    func untimestampedNeedsKnownName() {
        let turns = TranscriptTurns.turns(from: """
        [10:00:00] Alex Morgan: Hello.
        Alex Morgan: A line pasted without its time.
        Agenda: three items today.
        """)

        #expect(turns.map(\.speaker) == ["Alex Morgan", "Alex Morgan", nil])
        #expect(turns[2].text == "Agenda: three items today.")
    }

    @Test("a single name inside a line that speaks nowhere else stays part of the text")
    func loneInlineNameStaysText() {
        let turns = TranscriptTurns.turns(from: "[10:00:00] Speaker 1: We asked around. Finance: not this quarter.")

        #expect(turns.count == 1)
        #expect(turns[0].text == "We asked around. Finance: not this quarter.")
    }

    @Test("a sentence is never read as a name")
    func sentencesAreNotLabels() {
        #expect(TranscriptTurns.isSpeakerLabel("Alex Morgan"))
        #expect(TranscriptTurns.isSpeakerLabel("Speaker 3"))
        #expect(TranscriptTurns.isSpeakerLabel("Local speaker 2"))
        #expect(!TranscriptTurns.isSpeakerLabel("The plan is simple"))
        #expect(!TranscriptTurns.isSpeakerLabel("we ship at 10"))
        #expect(!TranscriptTurns.isSpeakerLabel("One Two Three Four Five"))
        #expect(!TranscriptTurns.isSpeakerLabel("van Dijk"))
        #expect(!TranscriptTurns.isSpeakerLabel(""))
    }

    @Test("a citation into a stored line finds the first turn read from it")
    func citationFindsTurn() {
        let turns = TranscriptTurns.turns(from: """
        [10:00:00] Speaker 1: Opening words.
        [10:00:05] Alex Morgan: One. Sam Lee: Two. Alex Morgan: Three.
        [10:00:09] Speaker 2: Closing words.
        """)

        #expect(TranscriptTurns.turnID(forLine: 0, in: turns) == 0)
        #expect(TranscriptTurns.turnID(forLine: 1, in: turns) == 1)
        #expect(TranscriptTurns.turnID(forLine: 2, in: turns) == 4)
        #expect(TranscriptTurns.turnID(forLine: 7, in: turns) == nil)
    }

    @Test("a long transcript splits into every turn")
    func longTranscript() {
        let transcript = (0..<1_500).map { index in
            let speaker = index.isMultiple(of: 2) ? "Speaker 1" : "Speaker 2"
            return "[10:\(String(format: "%02d", (index / 60) % 60)):\(String(format: "%02d", index % 60))] \(speaker): Turn number \(index)."
        }.joined(separator: "\n")
        let turns = TranscriptTurns.turns(from: transcript)

        #expect(turns.count == 1_500)
        #expect(turns.last?.text == "Turn number 1499.")
    }
}

// MARK: - 2. PROCESSING TABS
@MainActor
@Suite("Transcript processing tabs")
struct TranscriptProcessingTabsTests {
    @Test("a finished and a processing meeting carry the Notes and Transcript tabs")
    func tabsFollowStatus() {
        #expect(MeetingDocumentTabsPolicy.showsTabs(status: .completed))
        #expect(MeetingDocumentTabsPolicy.showsTabs(status: .processing))
        #expect(!MeetingDocumentTabsPolicy.showsTabs(status: .recording))
        #expect(!MeetingDocumentTabsPolicy.showsTabs(status: .noteOnly))
        #expect(!MeetingDocumentTabsPolicy.showsTabs(status: .failed))
    }

    @Test("a processing meeting's Transcript tab waits, honestly, with no progress it does not have")
    func processingWaits() {
        let state = TranscriptPaneState.resolve(status: .processing, retranscription: nil)

        #expect(state == .pending(title: "Transcribing\u{2026}", detail: TranscriptPaneState.processingDetail, fraction: nil))
        #expect(TranscriptPaneState.resolve(status: .completed, retranscription: nil) == .transcript)
    }

    @Test("a running re-transcription reports its own step and share")
    func retranscriptionProgress() {
        var job = MeetingRetranscriptionProgress()
        job.phase = .transcribing
        job.fraction = 0.42
        job.message = "Transcribing audio."
        let state = TranscriptPaneState.resolve(status: .processing, retranscription: job)

        #expect(state == .pending(title: "Transcribing\u{2026}", detail: "Transcribing audio. 42 percent done.", fraction: 0.42))
    }

    @Test("the tabs' keys and panel actions work while a meeting is processed")
    func processingActions() {
        let state = MeetingDetailChromeState(status: .processing, documentMode: .transcript)
        let items = MeetingDetailActionLogic.groups(state).flatMap(\.items)

        #expect(items.first { $0.id == .notes }?.shortcut == MeetingDetailShortcuts.notes)
        #expect(items.first { $0.id == .transcript }?.isEnabled == false)
        // Nothing to copy from a transcript that does not exist yet.
        #expect(MeetingDetailPrimaryAction.resolve(state) == .copyNotes)
        #expect(!TranscriptFind.offersFind(status: .processing, transcript: "[10:00:00] Speaker 1: Hello."))
    }

    @Test("a speaker chip names an unassigned or missing speaker, and only a numbered label opens the picker")
    func speakerChip() {
        #expect(MeetingSpeakerChip.title(label: nil, model: nil) == "Unknown speaker")
        #expect(MeetingSpeakerChip.title(label: "Speaker 1", model: nil) == "Speaker 1")
        #expect(MeetingSpeakerChip.isAssignable(label: "Speaker 1", hasModel: true))
        #expect(MeetingSpeakerChip.isAssignable(label: "Local speaker 2", hasModel: true))
        #expect(!MeetingSpeakerChip.isAssignable(label: "Speaker 1", hasModel: false))
        #expect(!MeetingSpeakerChip.isAssignable(label: "You", hasModel: true))
        #expect(!MeetingSpeakerChip.isAssignable(label: "Alex Morgan", hasModel: true))
        #expect(!MeetingSpeakerChip.isAssignable(label: nil, hasModel: true))
    }
}
