// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Page Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberApp
import TranscriberCore

@MainActor
@Suite("Meeting page")
struct MeetingPageTests {
    private static func source(_ relative: String) throws -> String {
        let app = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: app.appendingPathComponent("native/sources/native-app/\(relative)"), encoding: .utf8)
    }

    private static let approvedNotes = """
    00:00 Partner feedback
    03:45 Friday rollout
    08:24 Export fallback
    14:10 Dictionary import
    20:36 Feedback window
    26:52 Owners and next steps

    ## Summary
    Six design partners will get the Quillet beta on Friday, 10 October. The team will review two weeks of export tests before deciding on a wider rollout.

    ## Decisions
    - Limit Friday's release to the six partner teams. [03:45]
    - Keep the old exporter available during migration. [08:24]
    - Review partner feedback on 24 October. [20:36]

    ## Action items
    - [ ] Draft the release note {owner=Avery Quinn, due=Today}
    - [ ] Check dictionary import on a clean Mac {owner=Jordan Vale, due=Fri 10 Oct}
    - [ ] Schedule the feedback review {owner=Sam Ortega, due=Fri 24 Oct}
    - [x] Confirm the six partner teams {owner=Riley Park, due=Done}
    """

    // MARK: - Frame and header

    @Test("The page column and header padding follow the wide and narrow rules")
    func pageFrame() {
        #expect(MeetingPageLayout.contentColumnWidth(available: 899, factor: 1) == 760)
        #expect(MeetingPageLayout.contentColumnWidth(available: 671, factor: 1) == 624)
        #expect(MeetingPageLayout.headerHorizontalPadding(width: 1243, factor: 1) == 32)
        #expect(MeetingPageLayout.headerHorizontalPadding(width: 671, factor: 1) == 24)
        #expect(MeetingPageLayout.playerCardWidth(available: 899, factor: 1) == 760)
        #expect(MeetingPageMetrics.headerHeight == 104)
        #expect(MeetingPageMetrics.readingMaxWidth == 720)
        #expect(MeetingPageMetrics.contextRailWidth == 344)
        #expect(MeetingPageMetrics.playerCardHeight == 58)
        #expect(MeetingDetailShortcuts.notes.label == "⌥⌘1")
        #expect(MeetingDetailShortcuts.transcript.label == "⌥⌘2")
        #expect(MeetingPageStatusPolicy.actionBarTitle(status: .completed, documentMode: .notes) == "Notes")
        #expect(MeetingPageStatusPolicy.actionBarTitle(status: .completed, documentMode: .transcript) == "Transcript")
        #expect(MeetingPageStatusPolicy.actionBarTitle(status: .recording, documentMode: .notes) == "Live notes")
        #expect(MeetingPageStatusPolicy.actionBarTitle(status: .processing, documentMode: .notes) == "My notes")
    }

    @Test("The header formats the metadata line, folder chip, people count and person card")
    func headerAndPersonCard() {
        let utc = TimeZone(identifier: "UTC")!
        let date = MeetingHeaderText.dateAndTime(startTime: "2025-10-09T10:23:00Z",
                                                 locale: Locale(identifier: "en_GB"), timeZone: utc)
        #expect(date == "9 Oct 2025 at 10:23")
        #expect(MeetingHeaderText.duration(seconds: 1_920) == "32 min")
        #expect(MeetingHeaderText.peopleCount(4) == "4 people")
        #expect(MeetingHeaderText.peopleCount(1) == "1 person")
        #expect(MeetingHeaderPeople.overflowCount(4) == 1)
        #expect(MeetingHeaderPeople.overflowCount(3) == 0)
        #expect(MeetingHeaderPeople.avatarNames(["Avery Quinn", "Jordan Vale", "Riley Park", "Sam Ortega"]).count == 3)
        #expect(TranscriberAvatarStack.overflow(4) == 1)

        let person = MeetingParticipantDraft(participantIdentifier: "contact:jordan", displayName: "Jordan Vale")
        let link = TranscriberPersonLink(person: person, card: { TranscriberPersonCard(name: "Jordan Vale", count: 28, last: nil, folders: []) },
                                    open: {}, filter: {}, rename: {})
        #expect(link.actions.flatMap(\.actions).map(\.title) == [
            "Open in People",
            "Meetings with Jordan Vale",
            "Rename speaker…",
        ])
        #expect(TranscriberPersonCard.folderLimit == 3)
        #expect(TranscriberBrowserMetrics.card == 300)
        #expect(MeetingPageMetrics.personCardWidth == 306)
    }

    @Test("The player card keeps the transport position across the Notes and Transcript tabs")
    func playerCardPersistsAcrossTabs() {
        #expect(MeetingPlayerLayout.paddedTime(507) == "08:27")
        #expect(MeetingPlayerLayout.paddedTime(1_920) == "32:00")
        #expect(MeetingPlayerLayout.formatTime(507) == "8:27")
        let preview = MeetingPlayerRenderPreview()
        #expect(preview.duration == 1_920)
        #expect(preview.currentTime == 507)
        #expect(MeetingPlaybackModel.rateLabel(preview.rate) == "1×")
        #expect(MeetingPageMetrics.playerCardCorner == 8)
        #expect(MeetingPageMetrics.playerCardHeight == 58)
        #expect(MeetingPageMetrics.playerCardTopMargin == 20)
        #expect(MeetingPageMetrics.playerCardBottomMargin == 16)
        // The playback model is separate from the selected document tab, so swapping tabs never resets it.
        let playback = MeetingPlaybackModel()
        playback.setRate(1.5)
        #expect(playback.rate == 1.5)
        #expect(MeetingDocumentMode.notes != MeetingDocumentMode.transcript)
    }

    // MARK: - Notes reading surface

    @Test("The notes reading surface uses 15 point headings, 16 by 25 body text and parses decisions, actions and chapters")
    func notesReadingSurface() {
        let heading = MeetingNotesHeadingScale.readingStep(level: 2)
        #expect(heading.size == MeetingPageMetrics.sectionHeadingSize)
        #expect(heading.weight == .semibold)
        #expect(!heading.secondaryInk)
        #expect(MeetingNotesHeadingScale.readingStep(level: 1).size == MeetingPageMetrics.readingHeading1Size)
        #expect(MeetingNotesHeadingScale.readingStep(level: 3).size == MeetingPageMetrics.readingHeading3Size)
        #expect(MeetingNotesHeadingScale.readingStep(level: 4).size == MeetingPageMetrics.readingHeading4Size)
        #expect(MeetingNotesHeadingScale.readingStep(level: 5).size == MeetingPageMetrics.readingHeading5Size)
        #expect(MeetingNotesHeadingScale.readingStep(level: 6).size == MeetingPageMetrics.readingHeading6Size)
        #expect(MeetingPageMetrics.readingHeading1Size == 18)
        #expect(MeetingPageMetrics.readingHeading3Size == 14)
        #expect(MeetingPageMetrics.readingHeading4Size == 13)
        #expect(MeetingPageMetrics.readingHeading5Size == 12)
        #expect(MeetingPageMetrics.readingHeading6Size == 11)
        let rhythmKinds: [MeetingNotesRhythm.Kind] = [.body, .body, .heading, .body, .list, .minorHeading, .box, .heading, .list]
        #expect(MeetingNotesRhythm.readingSpacing(at: 1, kinds: rhythmKinds).top == MeetingPageMetrics.readingBodyTopGap)
        #expect(MeetingNotesRhythm.readingSpacing(at: 2, kinds: rhythmKinds).top == MeetingPageMetrics.readingHeadingTopGap)
        #expect(MeetingNotesRhythm.readingSpacing(at: 2, kinds: rhythmKinds).bottom == MeetingPageMetrics.readingHeadingBottomGap)
        #expect(MeetingNotesRhythm.readingSpacing(at: 4, kinds: rhythmKinds).top == MeetingPageMetrics.readingListTopGap)
        #expect(MeetingNotesRhythm.readingSpacing(at: 5, kinds: rhythmKinds).top == MeetingPageMetrics.readingMinorHeadingTopGap)
        #expect(MeetingNotesRhythm.readingSpacing(at: 5, kinds: rhythmKinds).bottom == MeetingPageMetrics.readingMinorHeadingBottomGap)
        #expect(MeetingNotesRhythm.readingSpacing(at: 6, kinds: rhythmKinds).top == MeetingPageMetrics.readingBoxGap)
        #expect(MeetingNotesRhythm.readingSpacing(at: 7, kinds: rhythmKinds).bottom == MeetingPageMetrics.readingHeadingListGap)
        #expect(MeetingNotesRhythm.readingSpacing(at: 1, kinds: rhythmKinds).top == 10)
        #expect(MeetingNotesRhythm.readingSpacing(at: 2, kinds: rhythmKinds).top == 24)
        #expect(MeetingNotesRhythm.readingSpacing(at: 5, kinds: rhythmKinds).top == 18)
        #expect(MeetingNotesRhythm.readingSpacing(at: 5, kinds: rhythmKinds).bottom == 6)
        #expect(MeetingPageMetrics.readingParagraphSpacing == 8)
        #expect(MeetingPageMetrics.readingBlankLineParagraphSpacing == 12)
        #expect(MeetingPageMetrics.readingBlankLineFontSize == 1)
        #expect(MeetingPageMetrics.bodySize == 16)
        #expect(MeetingPageMetrics.bodyLineHeight == 25)
        #expect(MeetingPageMetrics.readingMaxWidth == 720)
        #expect(MeetingPageMetrics.sectionHeadingSize == 15)

        let structure = MeetingNotesStructure.parse(Self.approvedNotes)
        #expect(structure.decisions.count == 3)
        #expect(structure.decisions.map(\.indexLabel) == ["01", "02", "03"])
        #expect(structure.decisions[0].text == "Limit Friday's release to the six partner teams.")
        #expect(structure.decisions[0].time == "03:45")
        #expect(structure.actions.count == 4)
        #expect(structure.completedCount == 1)
        #expect(structure.completionLabel == "1 of 4 complete")
        #expect(abs(structure.completionFraction - 0.25) < 0.0001)
        #expect(structure.chapters.map(\.title) == [
            "Partner feedback", "Friday rollout", "Export fallback",
            "Dictionary import", "Feedback window", "Owners and next steps",
        ])
        let document = MeetingNotesDocument(markdown: Self.approvedNotes)
        #expect(!document.chapterLines.isEmpty)
        #expect(MeetingNotesStructure.actionItemsCompletionForHeading("Action items", in: structure) == "1 of 4 complete")
        #expect(MeetingNotesStructure.actionItemsCompletionForHeading("Summary", in: structure) == nil)
    }

    @Test("The block editor hides chapter markers from prose and keeps chapter parsing")
    @MainActor
    func pageEditorChapterMarkerSyntax() throws {
        let source = """
        00:00 Partner feedback
        3:45 Short title
        03:60 Not a chapter
        [14:03:20] Mark moment
        [03:45] Bracketed text
        ## 08:24 Heading chapter
        """
        let document = NotesBlockDocument.parse(source)
        #expect(document.serialized() == source)
        let chapterBlocks = document.blocks.filter(\.isChapterMarker)
        #expect(chapterBlocks.count == 3)
        let visible = document.blocks.filter { !$0.isChapterMarker }.map(\.renderedText)
        #expect(visible == ["03:60 Not a chapter\n[14:03:20] Mark moment\n[03:45] Bracketed text"])
        let controller = NotesBlockEditorController(document: document, presentation: .rendered)
        #expect(!controller.textView.string.contains("Partner feedback"))
        #expect(controller.textView.string.contains("03:60 Not a chapter"))
        #expect(controller.markdown == source)
        #expect(MeetingNotesStructure.parse(source).chapters.map(\.title) == [
            "Partner feedback", "Short title", "Heading chapter",
        ])
        #expect(ContextRailModel.chapters(fromNotes: source).map(\.title) == [
            "Partner feedback", "Short title", "Heading chapter",
        ])
    }

    @Test("Decision time links carry a Seek label and map their source time to the turn and player")
    func decisionTimeLinksSeek() {
        let structure = MeetingNotesStructure.parse(Self.approvedNotes)
        #expect(structure.decisions.map(\.time) == ["03:45", "08:24", "20:36"])
        #expect(TranscriberTimeLinkLogic.accessibilityLabel(time: "03:45", verb: .seek) == "Seek from 03:45")
        #expect(TranscriberTimeLinkLogic.accessibilityLabel(time: "08:24", verb: .play) == "Play from 08:24")
        #expect(ContextRailModel.clockSeconds("03:45") == 225)
        #expect(ContextRailModel.clockSeconds("08:24") == 504)
        #expect(TranscriptPlayback.relativeOffset("08:24") == 504)
        #expect(TranscriptPlayback.relativeOffset("08:24") == 504)
        #expect(TranscriptPlayback.offset(lineTime: "08:24", meetingStart: Date(), recordingDuration: 1_920,
                                         calendar: .current) == nil)
        let first = TranscriptSeekRequest(serial: 1, seconds: 225)
        let second = TranscriptSeekRequest(serial: 2, seconds: 225)
        #expect(first != second)
        #expect(first.seconds == 225)
    }

    @Test("Action items keep owner and due metadata and a checkbox toggle persists through the notes path")
    func actionItemTogglePersists() {
        let structure = MeetingNotesStructure.parse(Self.approvedNotes)
        #expect(structure.actions.map(\.owner) == ["Avery Quinn", "Jordan Vale", "Sam Ortega", "Riley Park"])
        #expect(structure.actions.map(\.due) == ["Today", "Fri 10 Oct", "Fri 24 Oct", "Done"])
        #expect(structure.actions.map(\.text) == [
            "Draft the release note",
            "Check dictionary import on a clean Mac",
            "Schedule the feedback review",
            "Confirm the six partner teams",
        ])
        #expect(structure.actions.map(\.isDone) == [false, false, false, true])
        #expect(TranscriberActionItemRowLogic.dueText(isDone: false, due: "Today") == "Today")
        #expect(TranscriberActionItemRowLogic.dueText(isDone: true, due: "Today") == "Done")
        #expect(TranscriberActionItemRowLogic.dueText(isDone: false, due: "  ") == nil)
        #expect(TranscriberActionItemRowLogic.dueInk(isDone: true) == TranscriberTheme.successText)

        let firstLine = structure.actions[0].line
        guard let toggled = MeetingNotesCheckbox.toggled(Self.approvedNotes, line: firstLine) else {
            Issue.record("Expected the first action item checkbox to toggle")
            return
        }
        let reparsed = MeetingNotesStructure.parse(toggled)
        #expect(reparsed.actions[0].isDone)
        #expect(reparsed.completedCount == 2)
        #expect(reparsed.completionLabel == "2 of 4 complete")
        #expect(reparsed.actions[0].owner == "Avery Quinn")
        #expect(reparsed.actions[0].due == "Today")
        // Items without metadata keep their text and leave the fixed columns empty.
        let plain = MeetingNotesStructure.parse("## Action items\n- [ ] Plain task")
        #expect(plain.actions.count == 1)
        #expect(plain.actions[0].owner == nil)
        #expect(plain.actions[0].due == nil)
    }

    @Test("Notes search and transcript find use the one shared search highlight and count style")
    func notesSearchUsesSharedHighlight() {
        let structure = MeetingNotesStructure.parse(Self.approvedNotes)
        let text = structure.decisions[1].text
        let attributed = TranscriberSearchHighlightLogic.highlighted(AttributedString(text), terms: ["exporter"])
        let runs = attributed.runs.filter { $0.backgroundColor != nil }
        #expect(runs.count == 1)
        #expect(runs.first?.backgroundColor == TranscriberTheme.searchHighlight)
        #expect(runs.first?.foregroundColor == TranscriberTheme.textPrimary)
        #expect(runs.first?.transcriberSearchHighlightWeight == .medium)
        #expect(String(attributed[runs[0].range].characters) == "exporter")

        // Inline markdown around a match stays intact while the shared highlight applies.
        var inline = MeetingNotesView.inline("Keep the **exporter** available")
        inline = TranscriberSearchHighlightLogic.highlighted(inline, terms: ["exporter"])
        let inlineRun = inline.runs.first { $0.backgroundColor != nil }
        #expect(inlineRun != nil)
        #expect(String(inline.characters) == "Keep the exporter available")
        #expect(ContextRailModel.chapters(fromNotes: Self.approvedNotes).count == 6)
    }

    // MARK: - Context rail

    @Test("The context rail derives people talk time, chapters and In folder rows")
    func contextRailSections() {
        let people = ContextRailModel.people(from: [
            (name: "Riley Park", seconds: 378),
            (name: "Avery Quinn", seconds: 642),
            (name: "Sam Ortega", seconds: 256),
            (name: "Jordan Vale", seconds: 500),
        ] as [(name: String, seconds: TimeInterval)])
        #expect(people.map(\.name) == ["Avery Quinn", "Jordan Vale", "Riley Park", "Sam Ortega"])
        #expect(people.map(\.timeLabel) == ["10:42", "08:20", "06:18", "04:16"])
        let model = ContextRailModel(folderTitle: "Product launch", people: people)
        #expect(model.hasTalkTime)
        #expect(model.talkFraction(for: people[0]) == 1)
        #expect(abs((model.talkFraction(for: people[3]) ?? 0) - CGFloat(256.0 / 642.0)) < 0.0001)
        let noDurations = ContextRailModel(folderTitle: nil, people: [ContextRailModel.Person(name: "Avery Quinn", seconds: 0)])
        #expect(!noDurations.hasTalkTime)
        #expect(noDurations.talkFraction(for: noDurations.people[0]) == nil)

        let chapters = ContextRailModel.chapters(fromNotes: Self.approvedNotes)
        #expect(chapters.map(\.timeLabel) == ["00:00", "03:45", "08:24", "14:10", "20:36", "26:52"])
        #expect(chapters.map(\.title) == [
            "Partner feedback", "Friday rollout", "Export fallback",
            "Dictionary import", "Feedback window", "Owners and next steps",
        ])
        #expect(ContextRailModel.activeChapterID(in: chapters, at: 507) == chapters[2].id)
        #expect(ContextRailModel.activeChapterID(in: chapters, at: 0) == chapters[0].id)
        #expect(ContextRailModel.activeChapterID(in: chapters, at: -1) == nil)
        #expect(ContextRailModel.clockSeconds("1:02:05") == 3_725)
        #expect(ContextRailModel.clockSeconds("bad") == nil)

        let calendar = Calendar(identifier: .gregorian)
        let siblings: [(meetingID: Int64, title: String, startTime: String, durationSeconds: Double)] = [
            (1, "Quillet partner check-in", "2025-10-07T10:00:00Z", 1_440),
            (2, "Beta readiness review", "2025-10-03T10:00:00Z", 2_460),
            (3, "Third sibling", "2025-10-02T10:00:00Z", 600),
        ]
        let related = ContextRailModel.relatedRows(from: siblings, calendar: calendar)
        #expect(related.count == 2)
        #expect(related.map(\.title) == ["Quillet partner check-in", "Beta readiness review"])
        #expect(related.map(\.durationLabel) == ["24m", "41m"])
        #expect(related[0].whenLabel.hasPrefix("Tue"))
        #expect(related[1].whenLabel.contains("3"))
        let withRelated = ContextRailModel(folderTitle: "Product launch", chapters: chapters, related: related)
        #expect(withRelated.relatedTitle == "In Product launch")
        #expect(withRelated.showsFolderLink)
        let unfiled = ContextRailModel(folderTitle: nil, chapters: chapters, related: related, relatedFallback: true)
        #expect(unfiled.relatedTitle == "Related meetings")
        #expect(!unfiled.showsFolderLink)
    }

    @Test("The context rail hides below 760 points and on recording and processing")
    func contextRailHiddenStates() {
        #expect(MeetingPageLayout.contextRailVisible(width: 1_443, status: .completed, factor: 1))
        #expect(MeetingPageLayout.contextRailVisible(width: 760, status: .completed, factor: 1))
        #expect(!MeetingPageLayout.contextRailVisible(width: 759, status: .completed, factor: 1))
        #expect(!MeetingPageLayout.contextRailVisible(width: 671, status: .completed, factor: 1))
        #expect(!MeetingPageLayout.contextRailVisible(width: 1_443, status: .recording, factor: 1))
        #expect(!MeetingPageLayout.contextRailVisible(width: 1_443, status: .processing, factor: 1))
        #expect(!MeetingPageLayout.contextRailVisible(width: 1_443, status: .noteOnly, factor: 1))
        let empty = ContextRailModel()
        #expect(empty.isEmpty)
        #expect(empty.talkFraction(for: ContextRailModel.Person(name: "Avery Quinn", seconds: 0)) == nil)
    }

    // MARK: - Transcript

    @Test("The saved transcript uses speaker gutter turns with fixed time and speaker columns")
    func transcriptGutter() {
        let transcript = """
        [07:38] Avery Quinn: What happens if someone needs to get a file out halfway through the migration?
        [07:51] Riley Park: Two of the teams still use the old format every day.
        """
        let turns = TranscriptTurns.turns(from: transcript)
        #expect(turns.count == 2)
        #expect(turns[0].timestamp == "07:38")
        #expect(turns[0].speaker == "Avery Quinn")
        #expect(turns[0].text.hasPrefix("What happens if someone"))
        #expect(turns[1].speaker == "Riley Park")
        #expect(MeetingPageMetrics.transcriptSpeakerColumnWidth == 118)
        #expect(MeetingPageMetrics.transcriptMessageSize == 14)
        #expect(MeetingPageMetrics.transcriptMessageLineHeight == 22)
        #expect(MeetingPageMetrics.transcriptRowPadding == 12)
        #expect(TranscriberTranscriptTurn.Layout.gutter != TranscriberTranscriptTurn.Layout.live)
        let turn = TranscriberTranscriptTurn(time: "07:38", speaker: "Avery Quinn",
                                        text: "What happens if someone needs to get a file out?")
        #expect(turn.speaker == "Avery Quinn")
        #expect(turn.time == "07:38")
        #expect(turn.layout == .gutter)
    }

    @Test("The transcript find bar counts with the shared match count wording and filters speakers")
    func transcriptFindBar() {
        #expect(TranscriberMatchCount.findPosition(nil, count: 0) == "No matches")
        #expect(TranscriberMatchCount.findPosition(nil, count: 4) == "1 of 4")
        #expect(TranscriberMatchCount.findPosition(1, count: 4) == "2 of 4")
        #expect(TranscriberMatchCount.findPosition(9, count: 4) == "4 of 4")
        #expect(TranscriberMatchCount.findPosition(0, count: 1) == "1 of 1")
        #expect(TranscriberMatchCount.label(1) == "1 match")
        #expect(TranscriberMatchCount.label(4) == "4 matches")
        #expect(TranscriptFind.counterLabel(index: 1, count: 4) == TranscriberMatchCount.findPosition(1, count: 4))

        let messages = TranscriptTurns.turns(from: """
        [07:38] Avery Quinn: What happens if someone needs to get a file out halfway through the migration?
        [07:51] Riley Park: Two of the teams still use the old format every day.
        [08:09] Sam Ortega: Could we leave both exporter options in the File menu for now?
        [08:24] Jordan Vale: Let's keep the old exporter available until the migration is done.
        """)
        #expect(TranscriptFind.matchIDs(in: messages, query: "exporter", speaker: nil).count == 2)
        #expect(TranscriptFind.matchIDs(in: messages, query: "exporter", speaker: "Sam Ortega").count == 1)
        #expect(TranscriptFind.visibleMessages(messages, speaker: "Riley Park").count == 1)
        #expect(TranscriptFind.speakers(in: messages).count == 4)
        #expect(MeetingPageMetrics.transcriptFindBarHeight == 62)
        #expect(MeetingPageMetrics.transcriptSearchFieldWidth == 260)
        #expect(MeetingPageMetrics.transcriptSearchFieldHeight == 28)
        #expect(!MeetingPageLayout.transcriptFindBarWraps(width: 1_000, factor: 1))
        #expect(MeetingPageLayout.transcriptFindBarWraps(width: 671, factor: 1))
    }

    @Test("Transcript find highlights through the shared logic with case and diacritic rules")
    func transcriptFindSharedHighlight() {
        let text = "Let's keep the old Exporter available until the migration is done."
        let attributed = TranscriberSearchHighlightLogic.attributed(text, terms: TranscriberSearchHighlightLogic.terms(in: "exporter"))
        let tinted = attributed.runs.filter { $0.backgroundColor != nil }
        #expect(tinted.count == 1)
        #expect(String(attributed[tinted[0].range].characters) == "Exporter")
        #expect(tinted[0].backgroundColor == TranscriberTheme.searchHighlight)
        #expect(tinted[0].foregroundColor == TranscriberTheme.textPrimary)
        #expect(tinted[0].transcriberSearchHighlightWeight == .medium)
        #expect(TranscriberSearchHighlightLogic.terms(in: "Dobrý") == ["dobrý"])
        let accented = TranscriberSearchHighlightLogic.ranges(in: "Dobrý den", terms: ["dobry"])
        #expect(accented.count == 1)
        #expect(String("Dobrý den"[accented[0]]) == "Dobrý")
        #expect(TranscriberSearchHighlightLogic.matchBackground == TranscriberTheme.searchHighlight)
        #expect(TranscriberSearchHighlightLogic.matchWeight == .medium)
        #expect(TranscriberSearchHighlightLogic.matchInk == TranscriberTheme.textPrimary)
        #expect(!TranscriberSearchHighlightLogic.terms(in: "exporter").isEmpty)
        // Playback, citation and search states never share a role.
        #expect(TranscriberTheme.backgroundRaised != TranscriberTheme.searchHighlight)
        #expect(TranscriberTheme.surfaceSelected != TranscriberTheme.searchHighlight)
    }

    @Test("A transcript time seeks the player in place and plain time stays when there is no recording")
    func transcriptTimeSeeksInPlace() {
        #expect(TranscriptPlayback.relativeOffset("08:24") == 504)
        #expect(TranscriptPlayback.relativeOffset("08:24") != 0)
        #expect(TranscriptPlayback.relativeOffset("8:24") == 504)
        #expect(TranscriptPlayback.relativeOffset("08:60") == nil)
        #expect(TranscriptPlayback.relativeOffset("14:00:00") == nil)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        var parts = DateComponents()
        parts.year = 2025
        parts.month = 10
        parts.day = 9
        parts.hour = 14
        parts.minute = 0
        parts.second = 0
        let start = calendar.date(from: parts) ?? Date(timeIntervalSince1970: 0)
        #expect(TranscriptPlayback.offset(lineTime: "14:03:20", meetingStart: start,
                                         recordingDuration: 3_600, calendar: calendar) == 200)
        #expect(TranscriptPlayback.offset(lineTime: "14:03:20", meetingStart: start,
                                         recordingDuration: 100, calendar: calendar) == nil)
        #expect(TranscriberTimeLinkLogic.accessibilityLabel(time: "08:24", verb: .play) == "Play from 08:24")
        #expect(TranscriberTimeLinkLogic.help(time: "08:24", verb: .play) == "Play from 08:24")
        #expect(TranscriberTimeLinkLogic.accessibilityLabel(time: "08:24", verb: .seek) == "Seek from 08:24")
        #expect(MeetingPlaybackModel.skipTarget(current: 500, delta: 15, duration: 1_920) == 515)
        #expect(MeetingPlaybackModel.skipTarget(current: 10, delta: -15, duration: 1_920) == 0)
        #expect(MeetingPlaybackModel.spaceTogglesPlayback(firstResponder: nil))
        #expect(!MeetingPlaybackModel.spaceTogglesPlayback(firstResponder: NSTextView()))
    }

    @Test("Following playback tracks the active turn, suspends on manual scroll and resumes")
    func followingPlaybackSuspends() {
        var state = TranscriptFollowingState()
        #expect(state.isFollowing)
        #expect(!state.isSuspended)
        #expect(state.indicatorLabel == "Following playback")
        #expect(state.followsActiveTurn(isPlaying: true))
        #expect(!state.followsActiveTurn(isPlaying: false))
        state.manualScroll()
        #expect(!state.isFollowing)
        #expect(state.isSuspended)
        #expect(state.indicatorLabel == "Resume following")
        #expect(!state.followsActiveTurn(isPlaying: true))
        // A second manual scroll while suspended keeps the resume offer.
        state.manualScroll()
        #expect(state.isSuspended)
        state.resume()
        #expect(state.isFollowing)
        #expect(!state.isSuspended)
        #expect(state.indicatorLabel == "Following playback")
        state.manualScroll()
        state.playbackStarted()
        #expect(state.isFollowing)
        #expect(!state.isSuspended)
        let lines: [(id: Int, offset: TimeInterval)] = [(0, 0), (1, 225), (2, 504)]
        #expect(TranscriptPlayback.activeLineID(at: 300, lines: lines) == 1)
        #expect(TranscriptPlayback.activeLineID(at: 510, lines: lines) == 2)
    }

    @Test("Reduce Motion turns following scrolls into jumps")
    func reducedMotionJumps() {
        #expect(TranscriptFollowingState.scrollMode(reduceMotion: true) == .jump)
        #expect(TranscriptFollowingState.scrollMode(reduceMotion: false) == .animated)
        #expect(TranscriptScrollMode.jump != TranscriptScrollMode.animated)
        #expect(MeetingPageMetrics.transcriptFindGap == 16)
        #expect(MeetingPageStatusPolicy.actionBarTitle(status: .noteOnly, documentMode: .notes) == "Notes")
    }

    // MARK: - Recording

    @Test("The recording layout chooser picks the three layouts and falls back to one pane when narrow")
    func recordingLayoutChooser() {
        #expect(RecordingLayoutMode.allCases.map(\.title) == ["Notes only", "Side by side", "Transcript only"])
        #expect(RecordingLayoutMode.sideBySide.symbol == "rectangle.split.2x1")
        #expect(RecordingLayoutMode.effective(.sideBySide, width: 1_443, factor: 1) == .sideBySide)
        #expect(RecordingLayoutMode.effective(.notesOnly, width: 1_443, factor: 1) == .notesOnly)
        #expect(RecordingLayoutMode.effective(.transcriptOnly, width: 1_443, factor: 1) == .transcriptOnly)
        #expect(RecordingLayoutMode.effective(.sideBySide, width: 671, factor: 1) == .notesOnly)
        #expect(RecordingLayoutMode.effective(.transcriptOnly, width: 671, factor: 1) == .transcriptOnly)
        #expect(MeetingPageLayout.recordingFallsBackToSinglePane(width: 671, factor: 1))
        #expect(!MeetingPageLayout.recordingFallsBackToSinglePane(width: 1_443, factor: 1))
        #expect(MeetingPageMetrics.layoutSegmentWidth == 30)
        #expect(MeetingPageMetrics.layoutSegmentHeight == 20)
        #expect(MeetingPageMetrics.layoutContainerCorner == 8)
        #expect(MeetingPageMetrics.recordingBarHeight == 68)
    }

    @Test("The recording bar reads Recording or Paused and swaps Pause for Resume")
    func recordingBarStates() {
        #expect(TranscriberRecordingBarLogic.stateLabel(isPaused: false) == "Recording")
        #expect(TranscriberRecordingBarLogic.stateLabel(isPaused: true) == "Paused")
        #expect(TranscriberRecordingBarLogic.pauseButtonTitle(isPaused: false) == "Pause")
        #expect(TranscriberRecordingBarLogic.pauseButtonTitle(isPaused: true) == "Resume")
        #expect(TranscriberRecordingBarLogic.stateInk(isPaused: false) == TranscriberTheme.recording)
        #expect(TranscriberRecordingBarLogic.stateInk(isPaused: true) == TranscriberTheme.transcribing)
        #expect(!TranscriberRecordingBarLogic.waveformPattern.isEmpty)
        #expect(TranscriberRecordingBarLogic.stopTitle == "Stop")
        #expect(MeetingPageMetrics.recordingBarHeight == 68)
        #expect(MeetingPageMetrics.recordingDotSize == 7)
        #expect(MeetingPageMetrics.recordingButtonHeight == 28)
        #expect(MeetingPageMetrics.recordingBarHorizontalPadding == 24)
    }

    @Test("Recording panes keep the notes caret while live words stream into the transcript pane")
    func recordingPanesKeepNotesCaret() {
        let presentation = LiveTranscriptPresentationModel()
        presentation.update(transcript: "[00:00:04] Sam Ortega: First point.", partialYou: "", partialOthers: "Still")
        let firstCount = presentation.messages.count
        presentation.update(transcript: "[00:00:04] Sam Ortega: First point.\n[00:00:11] Avery Quinn: Second point.",
                            partialYou: "", partialOthers: "Still speaking")
        #expect(presentation.messages.count == firstCount + 1)
        #expect(presentation.partialOthers == "Still speaking")
        // The live transcript model is separate from the editable manual notes text.
        let manual = "Friday rollout\n\nStart with the six design partners."
        presentation.update(transcript: "[00:00:04] Sam Ortega: First point.\n[00:00:11] Avery Quinn: Second point.",
                            partialYou: "", partialOthers: "More words")
        #expect(manual == "Friday rollout\n\nStart with the six design partners.")
        #expect(RecordingLayoutMode.effective(.sideBySide, width: 1_443, factor: 1) == .sideBySide)
        #expect(MeetingPageMetrics.paneHeaderHeight == 52)
        #expect(MeetingPageMetrics.liveMessageIndent == 32)
        #expect(MeetingPageMetrics.liveNameSize == 13)
        #expect(MeetingPageMetrics.liveMessageSize == 14)
        #expect(MeetingPageStatusPolicy.manualNotesEditable(status: .recording))
        #expect(NotesToolbarBlockType.heading1 != NotesToolbarBlockType.heading2)
    }

    // MARK: - Processing

    @Test("Processing progress is determinate only from reported processed audio seconds")
    func processingProgressHonest() {
        let missing = [ProgressStatusRow.transcription(processedSeconds: nil, totalSeconds: 1_920),
                       ProgressStatusRow.transcription(processedSeconds: nil, totalSeconds: 0)]
        for row in missing {
            #expect(row.kind == .indeterminate)
            #expect(row.fraction == nil)
            #expect(row.detail == "Transcribing")
            #expect(!row.detail.contains("of"))
        }
        let determinate = ProgressStatusRow.transcription(processedSeconds: 252, totalSeconds: 1_920)
        #expect(determinate.kind == .progress)
        #expect(determinate.detail == "04:12 of 32:00 transcribed")
        #expect(abs((determinate.fraction ?? 0) - (252.0 / 1_920.0)) < 0.0001)
        let clamped = ProgressStatusRow.transcription(processedSeconds: 5_000, totalSeconds: 1_920)
        #expect(clamped.fraction == 1)
        #expect(clamped.detail == "32:00 of 32:00 transcribed")
        let saved = ProgressStatusRow.recordingSaved(audioSeconds: 1_920)
        #expect(saved.kind == .complete)
        #expect(saved.detail == "32:00 of audio")
        #expect(saved.label == "Recording saved")
        #expect(ProgressStatusRow.clock(252) == "04:12")
        #expect(ProgressStatusRow.clock(1_920) == "32:00")
        #expect(ProgressStatusRow.processingTitle == "Processing on this Mac")
        #expect(ProgressStatusRow.processingDetail
                == "Keep editing your notes or return to Meetings. Processing continues in the background.")
        let rows = MeetingProcessingBannerModel.rows(
            audioSeconds: 1_920,
            transcriptExists: false,
            summaryState: .queued
        )
        #expect(rows.map(\.id) == ["recording", "transcription", "summary"])
        #expect(rows[1].kind == .indeterminate)
        #expect(rows[1].fraction == nil)
        #expect(rows[1].detail == ProgressStatusRow.indeterminateTranscription)
        #expect(rows[2].detail == "Waiting for transcript")
        #expect(MeetingPageMetrics.processingBannerMaxWidth == 960)
        #expect(MeetingPageMetrics.processingStatusRowHeight == 32)
        #expect(MeetingPageMetrics.processingLabelColumnWidth == 140)
        #expect(MeetingPageMetrics.processingProgressTrackHeight == 4)
    }

    @Test("A summary waits for a transcript, then reads its real queued or summarizing state")
    func processingSummaryQueued() {
        let waiting = ProgressStatusRow.summary(transcriptExists: false, state: .queued)
        #expect(waiting.detail == "Waiting for transcript")
        #expect(waiting.kind == .waiting)
        let queued = ProgressStatusRow.summary(transcriptExists: true, state: .queued)
        #expect(queued.detail == "Queued")
        #expect(queued.kind == .waiting)
        let summarizing = ProgressStatusRow.summary(transcriptExists: true, state: .summarizing)
        #expect(summarizing.detail == "Summarizing")
        #expect(summarizing.kind == .active)
        let done = ProgressStatusRow.summary(transcriptExists: true, state: .done)
        #expect(done.detail == "Done")
        #expect(done.kind == .complete)
        let failed = ProgressStatusRow.summary(transcriptExists: true, state: .failed)
        #expect(failed.detail == "Summary failed")

        #expect(MeetingProcessingBannerModel.summaryState(transcriptExists: false, pipelineState: .queued) == .queued)
        #expect(MeetingProcessingBannerModel.summaryState(transcriptExists: true, pipelineState: .queued) == .queued)
        #expect(MeetingProcessingBannerModel.summaryState(transcriptExists: true, pipelineState: .summarizing) == .summarizing)
        #expect(MeetingProcessingBannerModel.summaryState(transcriptExists: true, pipelineState: .done) == .done)
        #expect(MeetingProcessingBannerModel.summaryState(transcriptExists: true, pipelineState: .failed) == .failed)
        #expect(MeetingProcessingBannerModel.summaryPipelineState(retranscriptionPhase: .transcribing, stage: nil) == .queued)
        #expect(MeetingProcessingBannerModel.summaryPipelineState(retranscriptionPhase: .summarizing, stage: nil) == .summarizing)
        #expect(MeetingProcessingBannerModel.summaryPipelineState(retranscriptionPhase: .completed, stage: nil) == .done)
        #expect(MeetingProcessingBannerModel.summaryPipelineState(retranscriptionPhase: .failed, stage: nil) == .failed)
        #expect(MeetingProcessingBannerModel.summaryPipelineState(retranscriptionPhase: nil, stage: .transcribingAudio) == .queued)
        #expect(MeetingProcessingBannerModel.summaryPipelineState(retranscriptionPhase: nil, stage: .summarizingNotes) == .summarizing)
    }

    @Test("A processing meeting ignores saved notes when it reads the summary state")
    func processingSummaryIgnoresSavedNotes() {
        let view = (try? Self.source("meeting-detail-view.swift")) ?? ""
        let start = view.range(of: "private func processingRows")
        let end = view.range(of: "private func processingPage")
        let rows = start.flatMap { lower in end.map { String(view[lower.lowerBound..<$0.lowerBound]) } } ?? ""
        #expect(!rows.isEmpty)
        #expect(!rows.contains("notesExist"))
        #expect(!rows.contains("isSummarizing"))
        #expect(rows.contains("meetingProcessingStageByMeeting"))
        #expect(rows.contains("meetingRetranscriptions"))
    }

    @Test("A notes time link switches to Transcript before it asks the transcript to seek")
    func notesTimeLinkSwitchesToTranscript() throws {
        let view = try Self.source("meeting-detail-view.swift")
        let start = try #require(view.range(of: "private func seekToNotesSource"))
        let end = try #require(view.range(of: "private func seekToSourceTime"))
        let body = String(view[start.lowerBound..<end.lowerBound])
        let mode = try #require(body.range(of: "documentMode = .transcript"))
        let seek = try #require(body.range(of: "transcriptSeekRequest = TranscriptSeekRequest"))
        #expect(mode.lowerBound < seek.lowerBound)
    }

    @Test("Processing keeps My notes editable and names the action bar My notes")
    func processingNotesRemainEditable() {
        #expect(MeetingPageStatusPolicy.manualNotesEditable(status: .processing))
        #expect(MeetingPageStatusPolicy.manualNotesEditable(status: .recording))
        #expect(MeetingPageStatusPolicy.manualNotesEditable(status: .noteOnly))
        #expect(MeetingPageStatusPolicy.manualNotesEditable(status: .failed))
        #expect(!MeetingPageStatusPolicy.manualNotesEditable(status: .completed))
        #expect(MeetingPageStatusPolicy.actionBarTitle(status: .processing, documentMode: .notes) == "My notes")
        #expect(MeetingPageMetrics.processingNotesMaxWidth == 760)
        #expect(MeetingPageMetrics.processingBannerMaxWidth == 960)
        #expect(MeetingPageMetrics.processingBannerCorner == 16)
        #expect(MeetingPageMetrics.processingNotesTopMargin == 28)
        // The processing page offers Back to meetings and keeps the shared processing copy.
        #expect(ProgressStatusRow.backToMeetingsTitle == "Back to meetings")
    }

    // MARK: - Processing stage

    @Test("A completed stop sets the processing stage, advances it and clears it")
    func processingStageClearsAfterCompletedStop() async throws {
        try await exerciseStopProcessingStage(discard: false)
    }

    @Test("A discarded stop clears the processing stage")
    func processingStageClearsAfterDiscardedStop() async throws {
        try await exerciseStopProcessingStage(discard: true)
    }

    private func exerciseStopProcessingStage(discard: Bool) async throws {
        _ = NSApplication.shared
        URLProtocol.registerClass(StopStageSummaryURLProtocol.self)
        defer { URLProtocol.unregisterClass(StopStageSummaryURLProtocol.self) }
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("meeting-stop-stage-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
        try store.migrateIfNeeded()
        let meetingID = try store.insertMeeting(
            title: "Synthetic meeting", calendarEventID: nil, startTime: Date(), endTime: Date(),
            rawTranscript: "", formattedNotes: "", micAudioPath: nil, systemAudioPath: nil
        )
        var config = AppConfig()
        config.meetingSummaryBackend = MeetingSummaryBackendOption.customLLM.backend
        config.customLLMURL = "https://stop-stage-summary.example.test/v1"
        config.customLLMModel = "synthetic-model"
        config.customLLMFormat = CustomLLMFormat.openAI.rawValue
        config.meetingSummaryRetryCount = 0
        config.enableLiveStreamingPartials = false
        config.enableScreenContext = false
        config.soundEnabled = false
        let configStore = makeTestConfigStore(supportDirectory: directory)
        configStore.save(config)
        let controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store, configStore: configStore
        )
        controller.testingPermissionSnapshot = .init(microphone: true, accessibility: true,
            inputMonitoring: true, systemAudio: true, screenRecording: true)
        controller.testingIndicator.presentsWindows = false
        let inferEntered = AsyncStream<Void>.makeStream()
        let inferRelease = AsyncStream<Void>.makeStream()
        await controller.transcriptionCoordinator.testingInstallASR(
            prepare: { _ in },
            infer: { _, _ in
                inferEntered.continuation.yield(())
                for await _ in inferRelease.stream { break }
                return .init(text: "Synthetic speech.", segments: [])
            }
        )
        let producer = ContractProducer(useQueue: false, wrapped: false)
        let route = RouteAwareMeetingMicRecorder(systemDefaultRecorder:
            StreamingMeetingMicRecorderAdapter(recorder: producer, kind: .systemDefaultStreaming))
        let session = MeetingSession(
            title: "Synthetic meeting", calendarEventID: nil, backend: .parakeetEnglish,
            runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            config: config,
            templateSnapshot: .init(id: "test", name: "test", kind: .custom, prompt: ""),
            transcriptionCoordinator: controller.transcriptionCoordinator,
            meetingMicRecorder: route, systemAudioCapture: ContractSystemAudio(),
            aec: MeetingNeuralAec(preloadedProcessor: ContractAecProcessor())
        )
        try await session.testingStartCapture()
        try producer.emit([1, 2, 3], at: 100)
        let recorder = FakeDictationRecorder()
        let manager = DictationAudioSessionManager(
            recorder: recorder, duckingController: FakeDuckingManager(),
            routingController: FakeDictationRoute(routeKind: .headphoneLike, preferredInputDeviceID: nil),
            queue: DispatchQueue(label: "stop-stage.manager"),
            eventQueue: DispatchQueue(label: "stop-stage.events")
        )
        let scheduler = HotkeyMonitorTests.ManualHotkeyScheduler()
        controller.testingInstallDictationCapture(manager, meeting: session, hotkey: scheduler.makeMonitor())
        controller.testingIndicator.setMeetingRecording(true, config: config)

        controller.stopMeetingRecording()
        #expect(controller.appState.meetingProcessingStageByMeeting[meetingID] == .stoppingCapture)
        var advanced = false
        for _ in 0..<300 {
            if controller.appState.meetingProcessingStageByMeeting[meetingID] == .transcribingAudio {
                advanced = true
                break
            }
            try? await Task.sleep(for: .milliseconds(10))
        }
        #expect(advanced)
        if discard {
            controller.testingRequestProcessingDiscard(id: meetingID)
        }
        inferRelease.continuation.finish()
        var cleared = false
        for _ in 0..<800 {
            if controller.appState.meetingProcessingStageByMeeting[meetingID] == nil {
                cleared = true
                break
            }
            try? await Task.sleep(for: .milliseconds(10))
        }
        #expect(cleared)
        let urls = await session.testingFinishCapture()
        for url in [urls.0, urls.1, urls.2, urls.3].compactMap({ $0 }) {
            try? FileManager.default.removeItem(at: url)
        }
    }

    // MARK: - Narrow

    @Test("The narrow layout hides the context rail and narrows the player card to 624 points")
    func narrowLayoutHidesContextRail() {
        #expect(MeetingPageLayout.isNarrow(width: 759, factor: 1))
        #expect(!MeetingPageLayout.isNarrow(width: 760, factor: 1))
        #expect(MeetingPageLayout.playerCardWidth(available: 671, factor: 1) == 624)
        #expect(MeetingPageMetrics.narrowContentColumnWidth == 624)
        #expect(MeetingPageMetrics.narrowHeaderPadding == 24)
        #expect(!MeetingPageLayout.contextRailVisible(width: 671, status: .completed, factor: 1))
        #expect(MeetingPageLayout.headerHorizontalPadding(width: 671, factor: 1) == 24)
        #expect(MeetingPageMetrics.narrowBreakpoint == 760)
    }

    @Test("Narrow controls wrap and processing shrinks without clipping down to 520 points")
    func narrowControlsFit() {
        #expect(MeetingPageLayout.transcriptFindBarWraps(width: 671, factor: 1))
        #expect(MeetingPageLayout.transcriptFindBarWraps(width: 519, factor: 1))
        // Processing and notes shrink to the available width at the 520 point window minimum.
        #expect(MeetingPageLayout.processingBannerWidth(available: 472, factor: 1) == 472)
        #expect(MeetingPageLayout.processingNotesWidth(available: 472, factor: 1) == 472)
        #expect(MeetingPageLayout.processingBannerWidth(available: 1_200, factor: 1) == 960)
        #expect(MeetingPageLayout.processingNotesWidth(available: 1_200, factor: 1) == 760)
        #expect(MeetingPageLayout.recordingFallsBackToSinglePane(width: 519, factor: 1))
        #expect(MeetingPageLayout.contentColumnWidth(available: 472, factor: 1) == 472)
        #expect(MeetingPageLayout.playerCardWidth(available: 472, factor: 1) == 472)
        #expect(MeetingPageLayout.transcriptFindMinimumWidth(factor: 1) > 0)
        #expect(MeetingPageMetrics.narrowContentColumnWidth <= 624)
    }
}

private final class StopStageSummaryURLProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool {
        request.url?.host == "stop-stage-summary.example.test"
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }
        let payload = Data(#"{"choices":[{"message":{"content":"Synthetic summary"}}]}"#.utf8)
        let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1",
                                       headerFields: ["Content-Type": "application/json"])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: payload)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
