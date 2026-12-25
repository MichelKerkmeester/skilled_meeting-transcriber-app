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
    @Test("only a finished meeting carries the Notes and Transcript tabs")
    func tabsFollowStatus() {
        #expect(MeetingDocumentTabsPolicy.showsTabs(status: .completed))
        #expect(!MeetingDocumentTabsPolicy.showsTabs(status: .processing))
        #expect(!MeetingDocumentTabsPolicy.showsTabs(status: .recording))
        #expect(!MeetingDocumentTabsPolicy.showsTabs(status: .noteOnly))
        #expect(!MeetingDocumentTabsPolicy.showsTabs(status: .failed))
    }

    @Test("the processing card reports a finished transcript as done")
    func processingRows() {
        let waiting = MeetingProcessingBannerModel.rows(audioSeconds: 60, transcriptExists: false, summaryState: .queued)
        let written = MeetingProcessingBannerModel.rows(audioSeconds: 60, transcriptExists: true, summaryState: .summarizing)
        #expect(waiting.first { $0.id == "transcription" }?.kind == .indeterminate)
        #expect(written.first { $0.id == "transcription" }?.kind == .complete)
    }

    @Test("a second pass says how it ended, and a running one shows its share")
    func retranscriptionNotice() {
        var job = MeetingRetranscriptionProgress()
        job.phase = .transcribing
        job.fraction = 0.42
        let running = MeetingRetranscriptionNotice(job)
        #expect(running.style == .progress)
        #expect(running.rows.first?.detail == "42 percent")
        #expect(running.rows.last?.kind == .waiting)
        job.phase = .summarizing
        #expect(MeetingRetranscriptionNotice(job).rows.first?.kind == .complete)
        job.phase = .failed
        job.message = "The model could not be loaded."
        let failed = MeetingRetranscriptionNotice(job)
        #expect(failed.style == .failure)
        #expect(failed.title == "Transcription stopped")
        #expect(failed.message == "The model could not be loaded.")
        #expect(failed.rows.isEmpty)
        job.phase = .cancelled
        #expect(MeetingRetranscriptionNotice(job).style == .info)
    }

    @Test("a meeting being processed offers no document it does not have")
    func processingActions() {
        let state = MeetingDetailChromeState(status: .processing, documentMode: .transcript)
        let items = MeetingDetailActionLogic.groups(state).flatMap(\.items)

        #expect(!items.contains { $0.id == .notes || $0.id == .transcript })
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

    @Test("a whole-speaker pick names the label, and Just this line moves one line to a fresh label")
    func speakerPickerSections() {
        let people = [TranscriptSpeakerPerson(personID: "p1", displayName: "Avery Stone"),
                      TranscriptSpeakerPerson(personID: "p2", displayName: "Jordan Lee")]
        var picks: [TranscriptSpeakerPick] = []
        let sections = TranscriptSpeakerPicker.sections(label: "Speaker 2", sourceLine: 3, people: people,
                                                        currentPersonID: "p2", perform: { picks.append($0) })
        let actions = sections.flatMap(\.actions)
        #expect(actions.map(\.title) == ["Avery Stone", "Jordan Lee", "New person…", "Just this line", "Clear name"])
        // A person shows their initials, and a command keeps its symbol.
        #expect(actions.map(\.avatarName) == ["Avery Stone", "Jordan Lee", nil, nil, nil])
        #expect(actions[1].mark == .on)
        #expect(sections.map(\.title) == ["Every line of Jordan Lee"])
        #expect(TranscriptSpeakerPicker.sections(label: "Speaker 2", sourceLine: 3, people: people, currentPersonID: nil,
                                                 perform: { _ in }).map(\.title) == ["Every line of Speaker 2"])
        actions[0].perform()
        #expect(picks.last == TranscriptSpeakerPick(label: "Speaker 2", shownName: "Jordan Lee", sourceLine: 3, scope: .speaker,
                                                    target: .person(id: "p1", name: "Avery Stone")))
        // The page shows no "Speaker 2" here, so the toast and the New person alert say the shown name.
        #expect(picks.last?.savedMessage(name: "Avery Stone") == "Every line of Jordan Lee is now Avery Stone")
        #expect(picks.last?.newPersonMessage == "Add a person to People and name every line of Jordan Lee after them.")
        let linePage = actions.first { $0.id == "speaker-line-page" }?.children?.flatMap(\.actions) ?? []
        #expect(linePage.map(\.title) == ["Avery Stone", "Jordan Lee", "New person…"])
        linePage[2].perform()
        #expect(picks.last == TranscriptSpeakerPick(label: "Speaker 2", shownName: "Jordan Lee", sourceLine: 3, scope: .line,
                                                    target: .newPerson))
        #expect(picks.last?.savedMessage(name: "Avery Stone") == "This line is now Avery Stone")
        #expect(picks.last?.newPersonMessage == "Add a person to People and name this line after them.")
        // The picker opens on the ticked person, so one Return never renames the speaker to somebody else.
        #expect(TranscriberActionPanelLogic.startID(in: sections, query: "") == "speaker-person-p2")
        // One line has no current person, so its page starts at the top.
        let linePageSections = actions.first { $0.id == "speaker-line-page" }?.children ?? []
        #expect(TranscriberActionPanelLogic.startID(in: linePageSections, isPage: true, query: "") == "line-person-p1")
    }

    @Test("a reserved label refuses a whole-speaker pick and offers this line only")
    func speakerPickerReservedLabel() {
        let people = [TranscriptSpeakerPerson(personID: "p1", displayName: "Avery Stone")]
        let sections = TranscriptSpeakerPicker.sections(label: "Others", sourceLine: 0, people: people,
                                                        currentPersonID: nil, perform: { _ in })
        #expect(!TranscriptSpeakerPicker.takesWholeSpeaker("Others"))
        #expect(!TranscriptSpeakerPicker.takesWholeSpeaker("You"))
        #expect(TranscriptSpeakerPicker.takesWholeSpeaker("Local speaker 2"))
        #expect(sections.count == 1)
        #expect(sections[0].title == TranscriptSpeakerPicker.perLineReason(label: "Others"))
        #expect(sections[0].actions.allSatisfy { $0.id.hasPrefix("line-") })
        #expect(TranscriptSpeakerPicker.sections(label: "Others", sourceLine: nil, people: people,
                                                 currentPersonID: nil, perform: { _ in }).isEmpty)
    }

    @Test("the reason for a line pick is true for the label and fits the picker",
          arguments: [("Others", "Several voices"), ("You", "Several voices"), ("Avery Stone", "Already named")])
    func speakerPickerReason(label: String, reason: String) {
        let sections = TranscriptSpeakerPicker.sections(label: label, sourceLine: 0, people: [],
                                                        currentPersonID: nil, perform: { _ in })
        let title = sections.first?.title ?? ""
        #expect(title.hasPrefix(reason))
        #expect(TranscriberMenuPanelLayout.listWidth(sections: sections, width: nil, triggerWidth: 0) <= TranscriberMenuPanelLayout.listWithFieldWidth)
    }

    @Test("a one-line split rewrites only that line's label and keeps the route family")
    func speakerLineSplit() {
        let transcript = "[10:00:00] Speaker 1: Hello.\n\n[10:00:05] Speaker 2: Hi.\n[10:00:09] Speaker 1: Agenda.\n[10:00:12] Others: Yes."
        #expect(TranscriptSpeakerPicker.freshLabel(splitting: "Speaker 1", in: transcript) == "Speaker 3")
        #expect(TranscriptSpeakerPicker.freshLabel(splitting: "Others", in: transcript) == "Speaker 3")
        #expect(TranscriptSpeakerPicker.freshLabel(splitting: "You", in: transcript) == "Local speaker 1")
        let split = TranscriptSpeakerPicker.relabel(transcript: transcript, sourceLine: 2, from: "Speaker 1", to: "Speaker 3")
        #expect(split == "[10:00:00] Speaker 1: Hello.\n\n[10:00:05] Speaker 2: Hi.\n[10:00:09] Speaker 3: Agenda.\n[10:00:12] Others: Yes.")
        #expect(TranscriptSpeakerPicker.relabel(transcript: transcript, sourceLine: 1, from: "Speaker 1", to: "Speaker 3") == nil)
        let others = TranscriptSpeakerPicker.relabel(transcript: transcript, sourceLine: 3, from: "Others", to: "Speaker 3")
        #expect(others?.hasSuffix("[10:00:12] Speaker 3: Yes.") == true)
    }

    @Test("Clear name is the last row of a named speaker, and of nothing else")
    func speakerPickerClear() {
        let people = [TranscriptSpeakerPerson(personID: "p1", displayName: "Avery Quinn")]
        var picked: [TranscriptSpeakerPick] = []
        func actions(_ label: String, person: String?) -> [TranscriberAction] {
            TranscriptSpeakerPicker.sections(label: label, sourceLine: 2, people: people, currentPersonID: person) {
                picked.append($0)
            }.flatMap(\.actions)
        }
        let named = actions("Speaker 1", person: "p1")
        #expect(named.last?.title == "Clear name")
        named.last?.perform()
        #expect(picked.map(\.target) == [.clear])
        #expect(picked.map(\.scope) == [.speaker])
        #expect(!actions("Speaker 1", person: nil).contains { $0.id == "speaker-clear" })
        #expect(!actions("Others", person: "p1").contains { $0.id == "speaker-clear" })
        // The page for one line keeps only the people to choose from.
        let line = named.first { $0.id == "speaker-line-page" }?.children?.flatMap(\.actions) ?? []
        #expect(!line.isEmpty && !line.contains { $0.title == "Clear name" })
    }

    /// Undo once wrote the whole transcript from before the pick back, over everything edited since.
    @Test("undoing a one-line split keeps every other edit made since")
    func speakerLineSplitUndo() {
        let edited = "[10:00:00] Speaker 1: Hello there.\n\n[10:00:03] Others: New line.\r\n[10:00:09] Speaker 3: Agenda."
        #expect(TranscriptSpeakerPicker.relabelBack(transcript: edited, from: "Speaker 3", to: "Speaker 1")
            == "[10:00:00] Speaker 1: Hello there.\n\n[10:00:03] Others: New line.\n[10:00:09] Speaker 1: Agenda.")
        #expect(TranscriptSpeakerPicker.relabelBack(transcript: "[10:00:00] Speaker 1: Ask Speaker 3: when?", from: "Speaker 3", to: "Speaker 1") == nil)
    }
}
