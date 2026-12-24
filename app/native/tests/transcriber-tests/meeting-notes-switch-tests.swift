// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Notes Switch Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Testing
import TranscriberCore
@testable import TranscriberApp

@Suite("My notes switch")
struct MeetingNotesSwitchTests {

    private let typedNotes = "Typed during the call"
    private let aiNotes = "## Summary\n- AI point"

    private func makeMeeting(
        title: String = "Weekly Standup",
        startTime: String = "2026-04-14T10:00:00",
        durationSeconds: Double = 1800,
        rawTranscript: String = "[00:00:05] You: Hello everyone\n[00:00:10] Speaker 1: Hi there",
        formattedNotes: String = "## Summary\n- AI point",
        wordCount: Int = 42,
        templateName: String? = "Default",
        templateKind: MeetingTemplateKind? = .builtin,
        status: MeetingStatus = .completed,
        manualNotes: String = "",
        source: MeetingSource = .meeting
    ) -> MeetingRecord {
        MeetingRecord(
            id: 1,
            title: title,
            startTime: startTime,
            durationSeconds: durationSeconds,
            rawTranscript: rawTranscript,
            formattedNotes: formattedNotes,
            wordCount: wordCount,
            folderID: nil,
            status: status,
            manualNotes: manualNotes,
            selectedTemplateName: templateName,
            selectedTemplateKind: templateKind,
            source: source
        )
    }

    /// Whether the switch is there when the page opens, before any edit.
    private func showsSwitch(_ meeting: MeetingRecord) -> Bool {
        MeetingDetailView.showsNotesSwitch(for: meeting, showsMyNotes: false, summaryEdited: false)
    }

    /// With its title line deleted, an edited transcript started with the heading of the fallback, and
    /// the page built the text again from the transcript, so the next key saved that over the edit.
    @Test("Edited notes that start with the transcript heading show as they were saved")
    func editedFallbackShowsStoredText() {
        let transcript = "[00:00:05] You: Hello everyone"
        let edited = "## Raw Transcript\n\nMy own line\n\n" + transcript
        let meeting = makeMeeting(rawTranscript: transcript, formattedNotes: edited)
        #expect(meeting.notesState == .structuredNotes)
        #expect(MeetingDetailView.notesContent(for: meeting) == edited)
        #expect(MeetingDetailView.notesCopyContent(for: meeting) == edited)
        #expect(MeetingDetailView.defaultDocumentMode(for: meeting) == .notes)
        let untouched = makeMeeting(rawTranscript: transcript, formattedNotes: "## Raw Transcript\n\n" + transcript)
        #expect(untouched.notesState == .rawTranscriptFallback)
        #expect(MeetingDetailView.notesContent(for: untouched).hasPrefix("# Weekly Standup"))
        // The copy of a recovery stands in as well. A write of the transcript takes it along.
        let recovered = "## Raw Transcript\n\nRecovered from live transcript checkpoints after the meeting did not finalize normally.\n\n"
        let changed = "[00:00:05] You: Hello all"
        #expect(makeMeeting(rawTranscript: transcript, formattedNotes: recovered + transcript).notesState == .rawTranscriptFallback)
        let followed = MeetingRecord.recoveredNotes(recovered + transcript, of: transcript, following: changed)
        #expect(followed?.hasSuffix("\n\n" + changed) == true)
        #expect(makeMeeting(rawTranscript: changed, formattedNotes: followed ?? "").notesState == .rawTranscriptFallback)
    }

    /// Any line with a time and a speaker counted as written by the app below the opening of a recovery, and
    /// so did words typed behind that opening. The page then showed the stored transcript in their place.
    @Test("An edit below the opening of a recovery shows as it was saved", arguments: [
        ".\n\n[00:00:05] You: Hello Jordan\n[00:00:09] Others: Fine", ".\n\n[00:00:05] You: Hello Jon",
        ". Call Jon\n\n[00:00:05] You: Hello Jon\n[00:00:09] Others: Fine",
    ])
    @MainActor
    func editBelowARecoveryIsKept(tail: String) {
        let transcript = "[00:00:05] You: Hello Jon\n[00:00:09] Others: Fine"
        let edited = "## Raw Transcript\n\nRecovered from live transcript checkpoints after the meeting did not finalize normally" + tail
        let meeting = makeMeeting(rawTranscript: transcript, formattedNotes: edited)
        #expect(meeting.notesState == .structuredNotes)
        #expect(MeetingDetailView.editorNotes(for: meeting, showsMyNotes: false, summaryEdited: false) == edited)
        #expect(MeetingRecord.recoveredNotes(edited, of: transcript, following: "[00:00:05] You: Other") == nil)
        #expect(TranscriberController.notesToKeep(of: meeting) == edited)
    }

    /// A line with a time and a speaker counted as written by the app, and a missing one was not noticed. The
    /// page then showed the old transcript, and the next key saved that over the corrected notes.
    @Test("Transcript lines corrected or removed in the notes show as they were saved", arguments: [
        "[00:00:05] You: Hello Jordan\n[00:00:09] Others: Fine", "[00:00:05] You: Hello Jon", "[00:00:09] Others: Fine\n[00:00:05] You: Hello Jon", "",
    ])
    func correctedTranscriptLinesAreNotes(lines: String) {
        let transcript = "[00:00:05] You: Hello Jon\n\n[00:00:09] Others: Fine"
        let edited = "## Raw Transcript\n\n" + lines
        let meeting = makeMeeting(rawTranscript: transcript, formattedNotes: edited)
        #expect(meeting.notesState == .structuredNotes)
        #expect(MeetingDetailView.editorNotes(for: meeting, showsMyNotes: false, summaryEdited: false) == edited)
        // Blank lines and spaces at the end of a line are no edit.
        let spaced = makeMeeting(rawTranscript: transcript, formattedNotes: "## Raw Transcript\n[00:00:05] You: Hello Jon \n[00:00:09] Others: Fine\n")
        #expect(spaced.notesState == .rawTranscriptFallback)
    }

    @Test("Switch appears for a completed meeting with typed and AI notes")
    func switchAppearsWhenBothNotesOfferAChoice() {
        let meeting = makeMeeting(formattedNotes: aiNotes, manualNotes: typedNotes)
        #expect(showsSwitch(meeting))
    }

    @Test("Switch hides when the operator typed nothing")
    func switchHidesWithoutTypedNotes() {
        #expect(!showsSwitch(makeMeeting(formattedNotes: aiNotes)))
        #expect(!showsSwitch(makeMeeting(formattedNotes: aiNotes, manualNotes: " \n\t ")))
    }

    /// After the AI notes were emptied, the next visit had no switch and no other way to My notes.
    @Test("Typed notes stay in reach on a new visit to a meeting without AI notes")
    func switchAppearsWithoutSummary() {
        #expect(showsSwitch(makeMeeting(formattedNotes: "", manualNotes: typedNotes)))
        #expect(MeetingDetailView.showsNotesSwitch(for: makeMeeting(formattedNotes: "", manualNotes: typedNotes),
                                                   showsMyNotes: true, summaryEdited: false))
    }

    @Test("Switch hides outside a completed meeting")
    func switchHidesOutsideCompletedMeetings() {
        for status in [MeetingStatus.noteOnly, .recording, .processing] {
            let meeting = makeMeeting(status: status, manualNotes: typedNotes)
            #expect(!showsSwitch(meeting))
        }
    }

    @Test("Switch hides on imported meetings")
    func switchHidesForImportedMeetings() {
        let meeting = makeMeeting(manualNotes: typedNotes, source: .granolaImport)
        #expect(!showsSwitch(meeting))
    }

    /// The emptied summary of an import made place for its own notes, and the next key was saved to those.
    @Test("An import whose AI notes were emptied keeps them in the editor")
    func emptiedImportStaysOnTheSummary() {
        let meeting = makeMeeting(formattedNotes: "", manualNotes: typedNotes, source: .granolaImport)
        #expect(MeetingDetailView.editorNotes(for: meeting, showsMyNotes: false, summaryEdited: true).isEmpty)
        #expect(MeetingDetailView.editorSource(for: meeting, showsMyNotes: false, summaryEdited: true) == .summary)
        // Opened again it is an import without a summary, which edits its own notes.
        #expect(MeetingDetailView.editorNotes(for: meeting, showsMyNotes: false, summaryEdited: false) == typedNotes)
        #expect(MeetingDetailView.editorSource(for: meeting, showsMyNotes: false, summaryEdited: false) == .manual)
    }

    @Test("My notes selection shows the typed notes")
    func typedSelectionUsesManualNotes() {
        let meeting = makeMeeting(formattedNotes: aiNotes, manualNotes: typedNotes)
        #expect(MeetingDetailView.notesContent(for: meeting, showsMyNotes: true) == typedNotes)
        #expect(MeetingDetailView.notesSource(for: meeting, showsMyNotes: true) == .manual)
        #expect(MeetingDetailView.notesExportOverride(for: meeting, showsMyNotes: true) == typedNotes)
        #expect(MeetingDetailView.notesCopyContent(for: meeting, showsMyNotes: true) == typedNotes)
    }

    @Test("AI notes selection shows the summary")
    func summarySelectionUsesAINotes() {
        let meeting = makeMeeting(formattedNotes: aiNotes, manualNotes: typedNotes)
        #expect(MeetingDetailView.notesContent(for: meeting, showsMyNotes: false) == aiNotes)
        #expect(MeetingDetailView.notesSource(for: meeting, showsMyNotes: false) == .summary)
        #expect(MeetingDetailView.notesExportOverride(for: meeting, showsMyNotes: false) == nil)
        #expect(MeetingDetailView.notesCopyContent(for: meeting, showsMyNotes: false) == aiNotes)
    }

    @Test("Copy is offered only when the shown document has words")
    func copyNeedsWords() {
        let empty = makeMeeting(rawTranscript: "  \n", formattedNotes: "", manualNotes: " ")
        #expect(!MeetingDetailView.hasCopyContent(for: empty, content: .notes))
        #expect(!MeetingDetailView.hasCopyContent(for: empty, content: .transcript))
        // The title that stands in for missing notes is not a word of the meeting.
        #expect(!MeetingDetailView.hasCopyContent(for: empty, content: .notes, editedText: "# Weekly Standup"))
        #expect(MeetingDetailView.hasCopyContent(for: empty, content: .notes, editedText: "First line"))
        let both = makeMeeting(formattedNotes: aiNotes, manualNotes: typedNotes)
        #expect(MeetingDetailView.hasCopyContent(for: both, content: .notes))
        #expect(MeetingDetailView.hasCopyContent(for: both, content: .notes, showsMyNotes: true))
        #expect(MeetingDetailView.hasCopyContent(for: both, content: .transcript))
        let live = makeMeeting(rawTranscript: "", formattedNotes: "", status: .noteOnly, manualNotes: "")
        #expect(!MeetingDetailView.hasCopyContent(for: live, content: .notes))
    }

    @MainActor
    @Test("Copy on a page without words leaves the pasteboard alone")
    func emptyCopyKeepsThePasteboard() throws {
        let support = FileManager.default.temporaryDirectory
            .appendingPathComponent("meeting-empty-copy-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: support) }
        let library = try SampleLibrary.make(support: support, vault: TestCredentialVault.forDirectory(support))
        let empty = makeMeeting(rawTranscript: "", formattedNotes: "", manualNotes: "")
        let page = MeetingDetailView(meeting: empty, controller: library.controller, appState: library.controller.appState)
        let before = NSPasteboard.general.changeCount
        page.runPrimary(for: empty)
        #expect(NSPasteboard.general.changeCount == before)
    }

    private func source(_ kind: MeetingChatSourceKind, meetingID: Int64 = 1) -> MeetingChatCitation {
        MeetingChatCitation(sourceKey: "S1", meetingID: meetingID, title: "Weekly Standup", startDate: Date(timeIntervalSince1970: 0),
                            kind: kind, excerpt: "Typed", range: .init(location: 0, length: 5), revision: "fixture")
    }

    /// The page named the passage and showed the AI notes below it.
    @Test("A chat source in the typed notes opens those notes")
    func ownNotesSourceOpensThem() {
        let meeting = makeMeeting(formattedNotes: aiNotes, manualNotes: typedNotes)
        #expect(MeetingDetailView.opensOwnNotes(for: meeting, source: source(.manualNotes)))
        #expect(!MeetingDetailView.opensOwnNotes(for: meeting, source: source(.generatedNotes)))
        #expect(!MeetingDetailView.opensOwnNotes(for: meeting, source: source(.manualNotes, meetingID: 2)))
        #expect(!MeetingDetailView.opensOwnNotes(for: meeting, source: nil))
        // An import shows them in a section above its summary, a note-only meeting has them in view.
        #expect(MeetingDetailView.opensOwnNotes(for: makeMeeting(manualNotes: typedNotes, source: .granolaImport), source: source(.manualNotes)))
        #expect(!MeetingDetailView.opensOwnNotes(for: makeMeeting(status: .noteOnly, manualNotes: typedNotes), source: source(.manualNotes)))
    }

    /// Emptied My notes once turned into the summary in the same editor, and the next key saved the
    /// whole summary as My notes.
    @Test("My notes stay chosen when they are emptied")
    func emptiedOwnNotesStayEmpty() {
        let meeting = makeMeeting(formattedNotes: aiNotes)
        #expect(MeetingDetailView.editorNotes(for: meeting, showsMyNotes: true, summaryEdited: false).isEmpty)
        #expect(MeetingDetailView.notesSource(for: meeting, showsMyNotes: true) == .manual)
        #expect(MeetingDetailView.notesCopyContent(for: meeting, showsMyNotes: true).isEmpty)
        #expect(MeetingDetailView.showsNotesSwitch(for: meeting, showsMyNotes: true, summaryEdited: false))
        #expect(!MeetingDetailView.showsNotesSwitch(for: meeting, showsMyNotes: false, summaryEdited: false))
    }

    /// An emptied summary once turned into the title with the raw transcript.
    @Test("AI notes stay empty when they are emptied, and My notes stay in reach")
    func emptiedSummaryStaysEmpty() {
        let meeting = makeMeeting(formattedNotes: "", manualNotes: typedNotes)
        #expect(MeetingDetailView.editorNotes(for: meeting, showsMyNotes: false, summaryEdited: true).isEmpty)
        #expect(MeetingDetailView.editorNotes(for: meeting, showsMyNotes: true, summaryEdited: true) == typedNotes)
        #expect(MeetingDetailView.showsNotesSwitch(for: meeting, showsMyNotes: false, summaryEdited: true))
        #expect(MeetingDetailView.showsNotesSwitch(for: meeting, showsMyNotes: true, summaryEdited: true))
        // A meeting that never had a summary still shows its transcript there.
        #expect(MeetingDetailView.editorNotes(for: meeting, showsMyNotes: false, summaryEdited: false).contains("## Raw Transcript"))
    }

    @Test("The pane saves to the note it shows, also before the first own word exists")
    func paneSources() {
        let summaryOnly = makeMeeting(formattedNotes: aiNotes)
        #expect(MeetingDetailView.notesSource(for: summaryOnly, showsMyNotes: true) == .manual)
        #expect(MeetingDetailView.notesSource(for: summaryOnly, showsMyNotes: false) == .summary)
        let imported = makeMeeting(manualNotes: typedNotes, source: .granolaImport)
        #expect(MeetingDetailView.notesSource(for: imported, showsMyNotes: true) == .summary)
        #expect(!MeetingDetailView.showsNotesSwitch(for: imported, showsMyNotes: true, summaryEdited: false))
    }

    @MainActor
    @Test("Each note has a button on the page, and an edit made just before the switch stays in its own note",
          arguments: [true, false])
    func editSurvivesTheSwitch(startsOnSummary: Bool) async throws {
        let typed = typedNotes
        let summary = aiNotes
        let page = try await MeetingPageProbe.make { library, id in
            try library.store.updateMeetingNotes(id: id, formattedNotes: summary)
            try library.store.updateMeetingManualNotes(id: id, manualNotes: typed)
        }
        defer { page.close() }
        if !startsOnSummary { try await page.press("My notes") }
        let editor = try #require(page.editor)
        editor.insertText("Fresh ", replacementRange: NSRange(location: 0, length: 0))
        // No wait: the switch comes well inside the 0.45 seconds before the save.
        try await page.press(startsOnSummary ? "My notes" : "AI notes")
        await page.settle(40)
        let saved = try #require(page.record)
        #expect(saved.formattedNotes.contains("Fresh") == startsOnSummary)
        #expect(saved.manualNotes.contains("Fresh") == !startsOnSummary)
        #expect(saved.manualNotes.contains(typed))
        #expect(saved.formattedNotes.contains("AI point"))
    }

    @MainActor
    @Test("Add notes opens an empty own note, and leaving it empty returns to the summary")
    func addingOwnNotes() async throws {
        let page = try await MeetingPageProbe.make(width: 930)
        defer { page.close() }
        // The offer stands beside the tabs and takes no row of its own from the summary.
        #expect(!page.has("No notes of your own yet"))
        let offer = try #require(page.frame("Add notes"))
        let export = try #require(page.action("Export the meeting").flatMap { page.frame($0) })
        #expect(abs(offer.midY - export.midY) <= 1)
        try await page.press("Add notes")
        #expect(page.control("Add notes") == nil)
        #expect(page.control("AI notes") != nil)
        try await page.press("AI notes")
        #expect(page.control("Add notes") != nil)
        #expect(page.record?.manualNotes.isEmpty == true)
    }

    @Test("A quoted line goes to the open note, and never replaces a missing summary")
    func quoteTarget() {
        let both = makeMeeting(formattedNotes: aiNotes, manualNotes: typedNotes)
        #expect(MeetingDetailView.quoteSource(for: both, showsMyNotes: false) == .summary)
        #expect(MeetingDetailView.quoteSource(for: both, showsMyNotes: true) == .manual)
        #expect(MeetingDetailView.quoteSource(for: makeMeeting(formattedNotes: ""), showsMyNotes: false) == .manual)
    }

    @Test("The quoted line is the playing one, then the match, with a time only when it is known")
    func quotedTurn() {
        let messages = TranscriptChatMessage.messages(from: "[00:05] You: First words.\n[00:09] You: Second words.")
        let ids = messages.map(\.id)
        let offsets: [Int: TimeInterval] = [ids[0]: 5]
        #expect(MeetingTranscriptExcerpt.quoted(playing: nil, currentMatch: nil, in: messages, offsets: offsets) == nil)
        #expect(MeetingTranscriptExcerpt.quoted(playing: ids[0], currentMatch: ids[1], in: messages, offsets: offsets)?.id == ids[0])
        let match = MeetingTranscriptExcerpt.quoted(playing: nil, currentMatch: ids[1], in: messages, offsets: offsets)
        #expect(match?.offset == nil)
        #expect(MeetingTranscriptExcerpt.appending(match!, to: "One\n") == "One\n\n> Second words.\n")
        let timed = MeetingTranscriptExcerpt.turn(messages[0], offsets: offsets)
        #expect(MeetingTranscriptExcerpt.appending(timed!, to: "").contains("00:05"))
    }

    /// Only `mm:ss` was read as a place once, so a line with a time on the clock got a link to second 0.
    @Test("The link of a quoted line opens its place in the recording, on the clock, after a pause and from zero")
    func quoteLinkOfClockTime() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(secondsFromGMT: 0))
        // 4 March 2026, 14:00:00 in the fixed zone.
        let start = Date(timeIntervalSince1970: 1_772_632_800)
        func quote(_ line: String, pauses: MeetingPauses = MeetingPauses()) throws -> String {
            let messages = TranscriptChatMessage.messages(from: line)
            let offsets = TranscriptPlayback.offsets(in: messages, meetingStart: start, pauses: pauses,
                                                     recordedLength: 3_600, calendar: calendar)
            let message = try #require(messages.first)
            return MeetingTranscriptExcerpt.appending(
                try #require(MeetingTranscriptExcerpt.turn(message, offsets: offsets)), to: "")
        }
        let link = "> Words. [08:24](#t=504)\n"
        #expect(try quote("[14:08:24] You: Words.") == link)
        let paused = MeetingPauses(sessions: [.init(start: start, pauses: [.init(at: 60, seconds: 600)])])
        #expect(try quote("[14:18:24] You: Words.", pauses: paused) == link)
        #expect(try quote("[00:08:24] You: Words.") == link)
    }
}
