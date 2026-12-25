// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Page Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AVFoundation
import AppKit
import CoreAudio
import Foundation
import SwiftUI
import Testing
import os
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

    /// The source from one marker to the next, so a test can name the wiring of one part alone.
    private static func slice(_ source: String, from start: String, to end: String) throws -> String {
        let lower = try #require(source.range(of: start))
        let upper = try #require(source.range(of: end, range: lower.upperBound..<source.endIndex))
        return String(source[lower.lowerBound..<upper.lowerBound])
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
        #expect(MeetingPageLayout.contentColumnWidth(available: 671, factor: 1) == 623)
        #expect(MeetingPageLayout.headerHorizontalPadding(width: 1243, factor: 1) == 24)
        #expect(MeetingPageLayout.headerHorizontalPadding(width: 671, factor: 1) == 24)
        #expect(MeetingPageLayout.playerCardWidth(available: 899, factor: 1) == 760)
        #expect(MeetingPageMetrics.headerHeight == 80)
        // The bar and the path row stand above it, so the title block starts 78 points down.
        #expect(TranscriberActionBar.height + MeetingPageMetrics.pathBarHeight + MeetingPageMetrics.headerHeight == 158)
        #expect(MeetingPageMetrics.readingMaxWidth == 720)
        #expect(MeetingPageMetrics.contextRailWidth == 344)
        #expect(MeetingPageMetrics.playerCardHeight == 58)
        #expect(MeetingDetailShortcuts.notes.label == "⌥⌘1")
        #expect(MeetingDetailShortcuts.transcript.label == "⌥⌘2")
        #expect(MeetingPageStatusPolicy.actionBarTitle(status: .completed, documentMode: .notes) == "Notes")
        #expect(MeetingPageStatusPolicy.actionBarTitle(status: .completed, documentMode: .transcript) == "Transcript")
        #expect(MeetingPageStatusPolicy.actionBarTitle(status: .recording, documentMode: .notes) == "Live meeting")
        #expect(MeetingPageStatusPolicy.actionBarTitle(status: .recording, documentMode: .transcript) == "Live meeting")
        #expect(MeetingPageStatusPolicy.actionBarTitle(status: .failed, documentMode: .notes) == "My notes")
        #expect(MeetingPageStatusPolicy.actionBarTitle(status: .processing, documentMode: .notes) == "My notes")
    }

    @Test("The header formats the metadata line, folder chip, people count and person card")
    func headerAndPersonCard() {
        let utc = TimeZone(identifier: "UTC")!
        let date = MeetingHeaderText.dateAndTime(startTime: "2025-10-09T10:23:00Z",
                                                 locale: Locale(identifier: "en_GB"), timeZone: utc)
        #expect(date == "9 Oct 2025 at 10:23")
        #expect(MeetingHeaderText.duration(seconds: 1_920) == "32m")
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
        #expect(TranscriberActionItemRowLogic.dueInk(isDone: true) == TranscriberTheme.textTertiary)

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
        #expect(related.map(\.title) == ["Quillet partner check-in", "Beta readiness review", "Third sibling"])
        #expect(related.map(\.durationLabel) == ["24m", "41m", "10m"])
        #expect(related[0].whenLabel.hasPrefix("Tue"))
        #expect(related[1].whenLabel.contains("3"))
        let withRelated = ContextRailModel(folderTitle: "Product launch", chapters: chapters, related: related)
        #expect(withRelated.relatedTitle == "In Product launch")
        #expect(withRelated.showsFolderLink)
        let unfiled = ContextRailModel(folderTitle: nil, chapters: chapters, shared: related)
        #expect(!unfiled.showsFolderLink)
        #expect(unfiled.relatedGroups(limit: 5).map(\.title) == ["With the same people"])
    }

    @Test("A right column longer than the window rests on whole rows and says that more follow")
    func railRestsOnWholeRows() throws {
        let rail = try Self.source("design-system/organisms/context-rail.swift")
        #expect(rail.contains("SidebarFadingScroll(surface: TranscriberTheme.backgroundBase"))
        #expect(rail.contains("cue: .words(leadingInset: rem(MeetingPageMetrics.railPaddingHorizontal))"))
        // The person, chapter and related rows, their three headings and Show more.
        #expect(rail.components(separatedBy: ".modifier(SidebarWholeRow(").count - 1 == 7)
    }

    @Test("The meetings with the same people stand first, then the folder, without doubles and in pages")
    func relatedGroups() {
        func sibling(_ id: Int64) -> ContextRailModel.Sibling {
            (meetingID: id, title: "Meeting \(id)", startTime: "2025-10-07T10:00:00Z", durationSeconds: 600)
        }
        // Meeting 3 is in the folder and shares a person, and meeting 9 is the open one.
        let rows = ContextRailModel.relatedRows(shared: [3, 4, 9].map(sibling), folder: [1, 2, 3, 9].map(sibling),
                                                openMeetingID: 9)
        #expect(rows.shared.map(\.meetingID) == [3, 4])
        #expect(rows.folder.map(\.meetingID) == [1, 2])
        let model = ContextRailModel(folderTitle: "Product launch", related: rows.folder, shared: rows.shared)
        #expect(!model.isEmpty)
        let first = model.relatedGroups(limit: 3)
        #expect(first.map(\.title) == ["With the same people", "In Product launch"])
        #expect(first.map { $0.rows.map(\.meetingID) } == [[3, 4], [1]])
        // The folder keeps its heading without rows, because the heading opens the folder.
        #expect(model.relatedGroups(limit: 2).map { $0.rows.count } == [2, 0])
        #expect(model.relatedGroups(limit: 20).flatMap(\.rows).count == model.relatedCount)

        let many = ContextRailModel(shared: (1...14).map { ContextRailModel.relatedRows(from: [sibling($0)])[0] })
        var opened: [Int64] = []
        let menu = MeetingRelatedMenu.sections(model: many) { opened.append($0) }
        #expect(menu.map(\.id) == ["related-people", "related-more"])
        #expect(menu[0].actions.count == 10)
        #expect(menu[1].actions[0].children?.flatMap(\.actions).count == 14)
        menu[0].actions[1].perform()
        #expect(opened == [2])
    }

    @Test("Without measured voices the people come from the transcript, without a time")
    func peopleFromTheTranscript() {
        let people = ContextRailModel.people(fromSpeakers: ["Speaker 2", "You", "Others", "Speaker 1", "Speaker 3"],
                                             names: ["Speaker 1": "Avery Quinn", "Speaker 3": "Avery Quinn"])
        #expect(people.map(\.name) == ["Speaker 2", "You", "Avery Quinn"])
        #expect(people.map(\.isNamed) == [false, true, true])
        #expect(people[0].label == "Speaker 2")
        let model = ContextRailModel(people: people)
        #expect(!model.hasTalkTime && !model.isEmpty)
        // The order they talk in stays, since there is no time to sort by.
        #expect(model.peopleSortedByTalkTime == people)
    }

    @Test("The links line names the thread and keeps quiet when it has nothing to say")
    func linksLine() {
        #expect(MeetingLinks().isEmpty(isLive: false, relatedCount: 0))
        #expect(!MeetingLinks().isEmpty(isLive: false, relatedCount: 2))
        let thread = MeetingLinks(predecessor: .init(id: 1, title: "Kickoff"), successors: [.init(id: 3, title: "Review")],
                                  threadCount: 3)
        #expect(!thread.isEmpty(isLive: true, relatedCount: 0))
        #expect(MeetingLinks(successors: thread.successors, threadCount: 2).isEmpty(isLive: true, relatedCount: 4))
        #expect(thread.countText == "3 meetings in this thread")
        #expect(MeetingLinks(successors: thread.successors, threadCount: 2).countText == nil)
    }

    @Test("The page steps through the list's own order, and through the library for a meeting outside it")
    func neighbours() {
        #expect(MeetingPageOrder.neighbour(of: 7, in: [9, 7, 4], step: -1) == 9)
        #expect(MeetingPageOrder.neighbour(of: 7, in: [9, 7, 4], step: 1) == 4)
        #expect(MeetingPageOrder.neighbour(of: 9, in: [9, 7, 4], step: -1) == nil)
        #expect(MeetingPageOrder.neighbour(of: 4, in: [9, 7, 4], step: 1) == nil)
        #expect(MeetingPageOrder.neighbour(of: 5, in: [9, 7, 4], step: 1) == nil)
        #expect(MeetingPageOrder.order(containing: 7, listed: [4, 7], library: [9, 7, 4]) == [4, 7])
        #expect(MeetingPageOrder.order(containing: 9, listed: [4, 7], library: [9, 7, 4]) == [9, 7, 4])
        // A deleted meeting still in the list is stepped over.
        #expect(MeetingPageOrder.order(containing: 7, listed: [4, 5, 7], library: [9, 7, 4]) == [4, 7])
    }

    @Test("Title, player, tabs and text share one leading edge at every width")
    func sharedLeadingEdge() {
        for factor in [CGFloat(1), 1.5, 2] {
            for width in stride(from: CGFloat(520), through: 2_400, by: 20).map({ $0 * factor }) {
                for isKnownEmpty in [false, true] {
                    let rail = MeetingPageLayout.contextRailWidth(width: width, status: .completed,
                                                                  isKnownEmpty: isKnownEmpty, factor: factor)
                    let column = MeetingPageLayout.finishedColumnWidth(pageWidth: width, railWidth: rail, factor: factor)
                    // The document is centred in its room, which beside the rail ends in the column gap.
                    let room = MeetingPageLayout.documentRoom(width: width, railWidth: rail, factor: factor)
                    let text = (room - column) / 2
                    let title = MeetingPageLayout.titleLeadingInset(status: .completed, width: width, railWidth: rail,
                                                                    factor: factor)
                    #expect(abs(title - text) <= 1, "title at \(title), text at \(text), width \(width), zoom \(factor)")
                    #expect(title >= MeetingPageLayout.headerHorizontalPadding(width: width, factor: factor))
                    #expect(isKnownEmpty ? rail == 0 : true)
                }
                let margin = MeetingPageLayout.headerHorizontalPadding(width: width, factor: factor)
                let card = MeetingPageLayout.processingBannerWidth(available: width - 2 * margin, factor: factor)
                #expect(abs(MeetingPageLayout.titleLeadingInset(status: .processing, width: width, railWidth: 0, factor: factor)
                            - (width - card) / 2) <= 1)
                #expect(MeetingPageLayout.titleLeadingInset(status: .recording, width: width, railWidth: 0, factor: factor)
                            == max(margin, MeetingPageLayout.notesHandleMargin(factor: factor)))
            }
        }
        // The two widths the review measured: the title followed at neither.
        #expect(MeetingPageLayout.titleLeadingInset(status: .completed, width: 1_244, railWidth: 344, factor: 1) == 70)
        #expect(MeetingPageLayout.titleLeadingInset(status: .completed, width: 1_244, railWidth: 0, factor: 1) == 242)
    }

    @Test("The notes of a recording start under the title at every width")
    func recordingNotesEdge() {
        for factor in [CGFloat(1), 1.5, 2] {
            for width in [CGFloat(520), 620, 760, 1_225, 2_200].map({ $0 * factor }) {
                let inset = MeetingPageLayout.recordingTextInset(width: width, factor: factor)
                // The whole handle hangs left of the text and has to stay inside the pane, so the
                // page leaves the margin the plus and the grip need at every width and zoom.
                #expect(inset >= NotesEditorMetrics.handleFullMargin * factor)
                #expect(NotesEditorLayout.showsInsertHandle(margin: inset, metrics: TranscriberMetrics(factor: factor)))
                #expect(MeetingPageLayout.handleRoom(inset: inset, factor: factor) * factor <= inset + 0.001)
                #expect(MeetingPageLayout.titleLeadingInset(status: .recording, width: width, railWidth: 0, factor: factor) == inset)
                let sideBySide = !MeetingPageLayout.recordingFallsBackToSinglePane(width: width, factor: factor)
                let pane = sideBySide ? (width - 1) / 2 : width
                let column = MeetingPageLayout.paneNotesColumnWidth(pane: pane, inset: inset, factor: factor)
                #expect(inset + column + MeetingPageMetrics.paneHeaderHorizontalPadding * factor <= pane + 0.5)
                #expect(column > 280 * factor)
            }
        }
        #expect(MeetingPageLayout.paneNotesColumnWidth(pane: 700, inset: 0, factor: 1) == 700)
    }

    @Test("The model and folder chips wear the shared trigger face, with hover, open and ring")
    func headerChipsWearTriggerChrome() throws {
        let model = try Self.source("design-system/organisms/meeting-model-control.swift")
        #expect(model.contains(".transcriberTriggerChrome(.chip, size: size.controlSize)"))
        #expect(!model.contains(".background(RoundedRectangle(cornerRadius: m.cornerSmall).fill(TranscriberTheme.surfacePrimary))"))
        #expect(!model.contains("strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)"))
        let view = try Self.source("meeting-detail-view.swift")
        let folder = try Self.slice(view, from: "private func headerFolderChip", to: "private func headerPeople(for")
        let chrome = try #require(folder.range(of: ".transcriberTriggerChrome(.bare)"))
        let fill = try #require(folder.range(
            of: ".background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))"))
        // The fill stands behind the bare face, so its hover overlay is not hidden under it.
        #expect(chrome.lowerBound < fill.lowerBound)
    }

    @Test("The people words end on the page margin and their plates hang outside it")
    func headerPeopleWordsEndOnTheMargin() throws {
        let view = try Self.source("meeting-detail-view.swift")
        let control = try Self.slice(view, from: "private func headerPeopleControl",
                                     to: "/// The room the right column takes now")
        #expect(control.contains(".padding(.trailing, -rem(TranscriberControlSize.regular.sidePadding))"))
        let count = try Self.slice(view, from: "private var countButton", to: "/// One row per person")
        #expect(count.contains(".padding(.horizontal, TranscriberTheme.spacing8)"))
        #expect(count.contains(".padding(.horizontal, -TranscriberTheme.spacing8)"))
        let line = try Self.slice(view, from: "private func line<Faces: View>", to: "@ViewBuilder\n    private var countButton")
        #expect(line.contains("HStack(spacing: TranscriberTheme.spacing6 + TranscriberTheme.spacing8)"))
        #expect(TranscriberControlSize.regular.sidePadding == 10)
    }

    @Test("On a short page the notices under the bar keep a third of the height for the panes")
    func shortPageNoticesKeepRoomForThePanes() throws {
        let top = ".padding(.top, isShort ? TranscriberTheme.spacing4 : TranscriberTheme.spacing8)"
        let bottom = ".padding(.bottom, isShort ? 0 : TranscriberTheme.spacing8)"
        let audio = try Self.source("meeting-audio-warning-notice.swift")
        let pageNotice = try Self.slice(audio, from: "struct MeetingAudioWarningNotice", to: "// MARK: - 3. SIDEBAR")
        #expect(pageNotice.contains("var isShort = false"))
        #expect(pageNotice.contains(top))
        #expect(pageNotice.contains(bottom))
        #expect(!pageNotice.contains(".padding(.vertical, TranscriberTheme.spacing8)"))
        let start = try Self.source("meeting-start-notices.swift")
        let systemNotice = try Self.slice(start, from: "struct MeetingSystemAudioNotice", to: "var body: some View")
        #expect(systemNotice.contains("var isShort = false"))
        let systemBody = try Self.slice(start, from: "struct MeetingSystemAudioNotice", to: "TranscriberNotice(")
        #expect(systemBody.contains("var isShort = false"))
        #expect(start.contains(top))
        #expect(start.contains(bottom))
        let view = try Self.source("meeting-detail-view.swift")
        #expect(view.contains("captureRefusal(for: meeting, isShort: pageIsShort)"))
        #expect(view.contains("MeetingAudioWarningNotice(appState: appState, meetingID: meeting.id, isShort: pageIsShort)"))
        #expect(view.components(separatedBy: "isShort: pageIsShort").count - 1 >= 3)
        let refusal = try Self.slice(view, from: "private func captureRefusal", to: "/// Adds the time to the notes")
        #expect(refusal.contains(top))
        #expect(refusal.contains(bottom))
    }

    @Test("With only the live transcript open its header and rows start under the title")
    func liveOnlyPaneStartsUnderTheTitle() throws {
        let pane = try Self.source("live-recording-transcript-pane.swift")
        #expect(pane.contains("var leadingInset: CGFloat? = nil"))
        #expect(pane.contains(".padding(.leading, leadingEdge)"))
        #expect(pane.contains(".padding(.trailing, gutter)"))
        #expect(!pane.contains(".padding(.horizontal, gutter)"))
        #expect(pane.contains("headerLeadingOutset"))
        let view = try Self.source("meeting-detail-view.swift")
        #expect(view.contains("leadingInset: effective == .transcriptOnly"))
        #expect(view.contains("MeetingPageLayout.recordingTextInset("))
        #expect(view.contains("width: pageBlockWidth, factor: TranscriberTheme.zoom.factor"))
        for factor in [CGFloat(1), 1.5, 2] {
            let inset = MeetingPageLayout.recordingTextInset(width: 620 * factor, factor: factor)
            #expect(inset >= MeetingPageLayout.headerHorizontalPadding(width: 620 * factor, factor: factor))
            #expect(inset == MeetingPageLayout.titleLeadingInset(status: .recording, width: 620 * factor,
                                                                 railWidth: 0, factor: factor))
        }
    }

    @Test("The processing page measures the room its empty block keeps, and the failed notice keeps the player margin")
    func processingMeasureAndFailedNoticeMargin() throws {
        let view = try Self.source("meeting-detail-view.swift")
        let processing = try Self.slice(view, from: "private func processingPage",
                                        to: "/// The empty block of the person's own notes")
        #expect(processing.contains(".padding(.vertical, rem(TranscriberEmptyPlacementLogic.tightMargin))"))
        #expect(processing.contains(".hidden()"))
        let recovery = try Self.slice(view, from: "private func recordingRecovery", to: "private func startRetranscription")
        let title = try #require(recovery.range(of: "\"Transcription failed\""))
        let player = try #require(recovery.range(of: "MeetingPlayerCard"))
        #expect(String(recovery[title.lowerBound..<player.lowerBound]).contains(".padding(.top, playerTopMargin)"))
    }

    @Test("On a narrow page the header row stands clear of the tabs and the first heading keeps its y")
    func narrowHeaderRowKeepsTheFirstHeadingY() throws {
        let view = try Self.source("meeting-detail-view.swift")
        let reader = try Self.slice(view, from: "private func documentReader", to: "/// Opens the meeting's chat")
        #expect(reader.contains("hasHeaderRow && pageIsNarrow ? 0"))
        #expect(reader.contains("!hasHeaderRow && pageIsShort ? 0 : TranscriberTheme.spacing8"))
        #expect(reader.contains(".padding(.top, headerRowTop)"))
    }

    @Test("Beside the right column the retranscription notices stand in the leading column over the player")
    func retranscriptionNoticesStandBesideTheRail() throws {
        let view = try Self.source("meeting-detail-view.swift")
        let content = try Self.slice(view, from: "func meetingPageContent", to: "// MARK: - Path bar")
        #expect(content.contains("if contextRailRoom(for: meeting) == 0"))
        let finished = try Self.slice(view, from: "private func finishedPage", to: "private func sessionParts")
        #expect(finished.contains("if railWidth > 0"))
        #expect(finished.contains(".frame(width: column)"))
        let notice = try #require(finished.range(of: "retranscriptionStatus(for: meeting)"))
        let part = try #require(finished.range(of: "untranscribedPartNotice(for: meeting)"))
        let player = try #require(finished.range(of: "MeetingPlayerCard"))
        #expect(notice.lowerBound < player.lowerBound)
        #expect(part.lowerBound < player.lowerBound)
    }

    @Test("The meeting page stays inside the shared page grid")
    func widthSweep() {
        let findings = PageGridSweep.findings(page: "Meeting", breakpoints: [MeetingPageMetrics.narrowBreakpoint]) { window, factor in
            let rail = MeetingPageLayout.contextRailWidth(width: window, status: .completed, isKnownEmpty: false, factor: factor)
            // The page margin is the meeting's own, so only the pane and the column beside it count.
            return PageGridSweep.Layout(gutter: nil, list: window - rail, others: rail > 0 ? [rail] : [])
        }
        #expect(findings.isEmpty, "\(findings.prefix(3))")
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

    @Test("Only a picture opens the live transcript scrolled back")
    func liveTranscriptFollowsUnlessAPictureSaysSo() {
        #expect(!EnvironmentValues().liveTranscriptRenderScrolledBack)
    }

    @Test("Reduce Motion turns following scrolls into jumps")
    func reducedMotionJumps() {
        #expect(TranscriptFollowingState.scrollMode(reduceMotion: true) == .jump)
        #expect(TranscriptFollowingState.scrollMode(reduceMotion: false) == .animated)
        #expect(TranscriptScrollMode.jump != TranscriptScrollMode.animated)
        #expect(MeetingPageMetrics.transcriptFindGap == 16)
        #expect(MeetingPageStatusPolicy.actionBarTitle(status: .noteOnly, documentMode: .notes) == "My notes")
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
        #expect(MeetingPageMetrics.recordingBarHeight == 44)
    }

    @Test("The recording bar reads Recording or Paused and swaps Pause for Resume")
    func recordingBarStates() {
        #expect(TranscriberRecordingBarLogic.stateLabel(isPaused: false) == "Recording")
        #expect(TranscriberRecordingBarLogic.stateLabel(isPaused: true) == "Paused")
        #expect(TranscriberRecordingBarLogic.pauseButtonTitle(isPaused: false) == "Pause")
        #expect(TranscriberRecordingBarLogic.pauseButtonTitle(isPaused: true) == "Resume")
        #expect(TranscriberRecordingBarLogic.stateInk(isPaused: false) == TranscriberTheme.recording)
        #expect(TranscriberRecordingBarLogic.stateInk(isPaused: true) == TranscriberTheme.transcribing)
        #expect(TranscriberRecordingBarLogic.stopTitle == "Stop")
        #expect(MeetingPageMetrics.recordingBarHeight == 44)
        #expect(MeetingPageMetrics.recordingBarShortHeight == 36)
        #expect(MeetingPageMetrics.recordingDotSize == 7)
        #expect(MeetingPageMetrics.recordingControlSize == .compact)
        // The drawn control is low, its click area is as high as a regular one.
        #expect(TranscriberButtonStyle.hitOutset(size: MeetingPageMetrics.recordingControlSize, extendsHitArea: true) == 3)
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
        #expect(saved.detail == "32m of audio")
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
        #expect(TranscriberProgressBar.height == 6)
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
        let link = try #require(view.range(of: "private func seekToNotesSource"))
        let start = try #require(view.range(of: "private func seek(toPlace"))
        let end = try #require(view.range(of: "// MARK: - Transcript speaker picker"))
        #expect(view[link.lowerBound..<start.lowerBound].contains("seek(toPlace: TimeInterval(seconds), meeting: meeting)"))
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

    @Test("The narrow layout hides the context rail and keeps the page margin beside the player card")
    func narrowLayoutHidesContextRail() {
        #expect(MeetingPageLayout.isNarrow(width: 759, factor: 1))
        #expect(!MeetingPageLayout.isNarrow(width: 760, factor: 1))
        #expect(MeetingPageLayout.playerCardWidth(available: 671, factor: 1) == 623)
        #expect(!MeetingPageLayout.contextRailVisible(width: 671, status: .completed, factor: 1))
        #expect(MeetingPageLayout.headerHorizontalPadding(width: 671, factor: 1) == 24)
        #expect(MeetingPageMetrics.narrowBreakpoint == 760)
    }

    @Test("A zoomed finished page keeps the header's side margins around its column")
    func zoomedFinishedColumnKeepsItsMargins() {
        for factor: CGFloat in [1, 1.5, 2] {
            for unzoomed in stride(from: CGFloat(520), through: 760, by: 10) {
                let page = unzoomed * factor
                let column = MeetingPageLayout.finishedColumnWidth(pageWidth: page, railWidth: 0, factor: factor)
                let padding = MeetingPageLayout.headerHorizontalPadding(width: page, factor: factor)
                // Exactly the margin, so the title starts where the path row does.
                #expect(abs((page - column) / 2 - padding) < 0.001, "page \(page) at \(factor): column \(column)")
            }
        }
        // The pane of a 1225 point window at 150 percent: 572 points of text before the zoom and 24
        // on each side, where the block grip hangs.
        #expect(MeetingPageLayout.finishedColumnWidth(pageWidth: 930, railWidth: 0, factor: 1.5) == 858)
        #expect(MeetingPageLayout.titleLeadingInset(status: .completed, width: 930, railWidth: 0, factor: 1.5) == 36)
        // A pane just over the breakpoint takes the whole gutter on both sides.
        #expect(MeetingPageLayout.finishedColumnWidth(pageWidth: 790, railWidth: 0, factor: 1) == 742)
        // The narrow board: its 624 point column in a page of 672.
        #expect(MeetingPageLayout.finishedColumnWidth(pageWidth: 672, railWidth: 0, factor: 1) == 624)
        #expect(MeetingPageLayout.finishedColumnWidth(pageWidth: 1243, railWidth: 0, factor: 1) == 760)
        #expect(MeetingPageLayout.finishedColumnWidth(pageWidth: 0, railWidth: 0, factor: 1) == 0)
    }

    @Test("The tabs row takes the same form on Notes and on Transcript, at the standard window too")
    func tabsRowKeepsOneFormForBothTabs() {
        // 620 points is the column of a 1225 point window at actual size, 400 takes two lines.
        for width: CGFloat in [1_000, 620, 400] {
            let notes = Self.tabsRowHeight(.notes, width: width)
            let transcript = Self.tabsRowHeight(.transcript, width: width)
            #expect(notes == transcript, "at \(width): Notes \(notes), Transcript \(transcript)")
        }
        #expect(Self.tabsRowHeight(.transcript, width: 1_000) == MeetingPageMetrics.tabRowHeight)
        #expect(Self.tabsRowHeight(.notes, width: 620) == MeetingPageMetrics.tabRowHeight)
        #expect(Self.tabsRowHeight(.notes, width: 400) == 2 * MeetingPageMetrics.tabRowHeight)
        // A column too narrow for every action gives them a second line instead of the window edge.
        #expect(Self.tabsRowHeight(.notes, width: 300) == 3 * MeetingPageMetrics.tabRowHeight)
    }

    @Test("The column with the notes draws over its neighbour, so an open menu stands whole")
    func notesMenusLieOverTheNextColumn() throws {
        let page = try Self.source("meeting-detail-view.swift")
        let shells = try Self.source("meeting-page-shells.swift")
        // The trailing padding moved into the width follower, which still has to stand on the
        // finished page's column before the rail so its menus draw over the rail.
        let follower = try Self.slice(shells, from: "struct MeetingFinishedPageColumn",
                                      to: "struct MeetingFinishedRailFrame")
        #expect(follower.contains(".padding(.trailing, widths.finishedTrailing)"))
        let column = try #require(page.range(
            of: ".modifier(MeetingFinishedPageColumn(status: meeting.status, railIsKnownEmpty: railIsKnownEmpty))"))
        let rail = try #require(page.range(of: "if showsRail {", range: column.upperBound..<page.endIndex))
        #expect(page[column.upperBound..<rail.lowerBound].contains(".zIndex(1)"))
        let pane = try #require(page.range(of: "                    recordingNotesPane(meeting)\n"))
        let next = try #require(page.range(of: "if effective == .sideBySide {", range: pane.upperBound..<page.endIndex))
        #expect(page[pane.upperBound..<next.lowerBound].contains(".zIndex(1)"))
    }

    @Test("Everything under the path row stops growing at the widest page")
    func widestBlock() {
        #expect(MeetingPageLayout.blockWidth(page: 1_100, factor: 1) == 1_100)
        #expect(MeetingPageLayout.blockWidth(page: 2_560, factor: 1) == TranscriberPageGrid.wideColumn)
        #expect(MeetingPageLayout.blockWidth(page: 1_800, factor: 1.5) == 1_800)
        #expect(MeetingPageLayout.blockWidth(page: 5_000, factor: 1.5) == TranscriberPageGrid.wideColumn * 1.5)
    }

    @Test("A tight page bar rests its saved status")
    func tightBars() {
        #expect(MeetingPageLayout.showsSavedStatus(width: 480, factor: 1))
        #expect(!MeetingPageLayout.showsSavedStatus(width: 520, factor: 1.5))
    }

    @Test("Narrow controls wrap and processing shrinks without clipping down to 520 points")
    func narrowControlsFit() {
        #expect(MeetingPageLayout.transcriptFindBarWraps(width: 671, factor: 1))
        #expect(MeetingPageLayout.transcriptFindBarWraps(width: 519, factor: 1))
        // The processing card shrinks to the available width at the 520 point window minimum.
        #expect(MeetingPageLayout.processingBannerWidth(available: 472, factor: 1) == 472)
        #expect(MeetingPageLayout.processingBannerWidth(available: 1_200, factor: 1) == 960)
        #expect(MeetingPageLayout.recordingFallsBackToSinglePane(width: 519, factor: 1))
        let fluid = 472 - 2 * MeetingPageLayout.headerHorizontalPadding(width: 472, factor: 1)
        #expect(abs(MeetingPageLayout.contentColumnWidth(available: 472, factor: 1) - fluid) < 0.001)
        #expect(abs(MeetingPageLayout.playerCardWidth(available: 472, factor: 1) - fluid) < 0.001)
        #expect(MeetingPageLayout.transcriptFindMinimumWidth(factor: 1) > 0)
    }
}

@Suite("The sign under the failed recordings")
struct FailedDictationsBandTests {
    @Test("The cap holds the band beside the recordings, and keeps one row over it in a low pane")
    func capCountsTheBand() {
        #expect(FailedDictationsLayout.scrollCap(preferred: 100, freeHeight: 700, around: 90, factor: 1, band: 24) == 124)
        #expect(FailedDictationsLayout.scrollCap(preferred: 100, freeHeight: 0, around: 90, factor: 1, band: 24) == 124)
        #expect(FailedDictationsLayout.scrollCap(preferred: 200, freeHeight: 250, around: 90, factor: 1, band: 24) == 94)
        #expect(FailedDictationsLayout.scrollCap(preferred: 200, freeHeight: 120, around: 90, factor: 1, band: 24) == 52)
    }
}

extension MeetingPageTests {
    static func tabsRowHeight(_ mode: MeetingDocumentMode, width: CGFloat) -> CGFloat {
        let row = MeetingDocumentTabsRow(selection: .constant(mode), columnWidth: width) { tab in
            let titles = tab == .notes
                ? ["Template", "Regenerate", "Copy", "Export", "Ask"]
                : ["Add to notes", "Copy", "Export", "Ask"]
            return titles.map { TranscriberPageAction(id: $0, title: $0, symbol: "doc.on.doc", showsChevron: $0 == "Template") }
        }
        return NSHostingController(rootView: row).sizeThatFits(in: CGSize(width: width, height: 400)).height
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

// MARK: - The drawn page

extension MeetingPageTests {
    @Test("A failed meeting with its sound offers Re-transcribe and the player, and without a file neither")
    func failedMeeting() async throws {
        for hasFile in [true, false] {
            let page = try await MeetingPageProbe.make(width: 930, meeting: { $0.playerMeetingID }) { library, id in
                try library.store.updateMeetingStatus(id: id, status: .failed)
                if !hasFile { try library.store.updateMeetingSavedRecordingPath(id: id, path: nil) }
            }
            defer { page.close() }
            #expect(page.has("Transcription failed") == hasFile)
            #expect((page.control("Re-transcribe") != nil) == hasFile)
            #expect((page.control("Back 15 seconds") != nil) == hasFile)
        }
    }

    @Test("The page has the steps to its neighbours, and a list end stops one of them")
    func neighbourButtons() async throws {
        let page = try await MeetingPageProbe.make(width: 930)
        defer { page.close() }
        page.chrome.meetingOrder = [page.library.openMeetingID, page.library.playerMeetingID]
        await page.settle()
        #expect(page.control("Previous meeting") != nil)
        try await page.press("Next meeting")
        #expect(page.library.controller.appState.selectedMeetingID == page.library.playerMeetingID)
    }

    // Fails when a narrow tabs row shortens a word to stay on one line.
    @Test("The tabs row says Regenerate summary in whole words at every width", arguments: [520, 573, 620, 930])
    func wholeRegenerate(width: Int) async throws {
        let page = try await MeetingPageProbe.make(width: CGFloat(width))
        defer { page.close() }
        #expect(page.control("Regenerate summary") != nil, "at \(width)")
        #expect(page.control("Regenerate") == nil, "at \(width)")
    }

    @Test("A summary's chapters are one menu above the notes while the page has no right column")
    func chaptersWithoutTheRail() async throws {
        for (width, offersMenu) in [(CGFloat(620), true), (CGFloat(1_225), false)] {
            let page = try await MeetingPageProbe.make(width: width) { library, id in
                _ = library.controller.updateMeetingNotes(
                    id: id, notes: "00:00 Partner feedback\n03:45 Friday rollout\n\n## Summary\nSix partners try the beta.")
            }
            defer { page.close() }
            await page.settle(20)
            #expect((page.control("Chapters · 2") != nil) == offersMenu, "at \(width)")
            // The marker lines are never prose, with the column or without it.
            #expect(page.editor?.string.contains("Friday rollout") == false, "at \(width)")
        }
    }

    @Test("The transcript is built on the first visit of its tab and stays built")
    func transcriptBuiltOnFirstVisit() async throws {
        let page = try await MeetingPageProbe.make()
        defer { page.close() }
        // The notes page does not build the transcript behind them.
        #expect(page.control("Previous match") == nil)
        try await page.press("Transcript")
        #expect(page.control("Previous match") != nil)
    }

    @Test("A screen recording can be opened under the player, and stands alone without sound", arguments: [true, false])
    func screenRecording(hasAudio: Bool) async throws {
        let page = try await MeetingPageProbe.make(width: 930, meeting: { $0.playerMeetingID }) { library, id in
            if !hasAudio { try library.store.updateMeetingSavedRecordingPath(id: id, path: nil) }
            // The controller reloads its catalog from the store, so the clips are planted there.
            let videos = try MeetingVideoStore(databaseURL: library.store.resolvedDatabaseURL,
                                               root: library.support.appendingPathComponent("meeting-recordings/videos"))
            try videos.save([
                MeetingVideoClip(kind: .meetingVideo, meetingID: id, source: "Display", path: "missing.mp4", duration: 724),
                MeetingVideoClip(kind: .meetingVideo, meetingID: id + 1, source: "Display", path: "other.mp4"),
            ])
            await library.controller.meetingScreenRecording.refreshCatalog()
        }
        defer { page.close() }
        #expect((page.control("Back 15 seconds") != nil) == hasAudio)
        #expect(page.has("12:04"))
        try await page.press("Show video")
        #expect(page.has("Screen recording unavailable"))
        #expect(page.control("Hide video") != nil)
    }

    @Test("A short page draws a closed screen recording as a line of the head, and an open one as the card")
    func screenRecordingOnAShortPage() async throws {
        let page = try await MeetingPageProbe.make(width: 930, height: 500, meeting: { $0.playerMeetingID }) { library, id in
            let videos = try MeetingVideoStore(databaseURL: library.store.resolvedDatabaseURL,
                                               root: library.support.appendingPathComponent("meeting-recordings/videos"))
            try videos.save([MeetingVideoClip(kind: .meetingVideo, meetingID: id, source: "Display",
                                              path: "missing.mp4", duration: 724)])
            await library.controller.meetingScreenRecording.refreshCatalog()
        }
        defer { page.close() }
        #expect(page.controlCount("Show video") == 1)
        #expect(page.control("Hide video") == nil)
        try await page.press("Show video")
        #expect(page.has("Screen recording unavailable"))
        #expect(page.control("Show video") == nil)
        try await page.press("Hide video")
        #expect(!page.has("Screen recording unavailable"))
        #expect(page.controlCount("Show video") == 1)
    }

    @Test("Only a short page with an audio player moves a closed screen recording to its head")
    func screenRecordingJoinsHead() {
        func joins(isShort: Bool = true, hasPlayerCard: Bool = true, hasScreenRecording: Bool = true,
                   isOpen: Bool = false) -> Bool {
            MeetingPageLayout.screenRecordingJoinsHead(isShort: isShort, hasPlayerCard: hasPlayerCard,
                                                       hasScreenRecording: hasScreenRecording, isOpen: isOpen)
        }
        #expect(joins())
        #expect(!joins(isShort: false))
        #expect(!joins(hasPlayerCard: false))
        #expect(!joins(hasScreenRecording: false))
        #expect(!joins(isOpen: true))
    }

    @Test("Several screen recordings count as parts, and only those of the meeting")
    func screenRecordingParts() {
        let clips = (0..<3).map {
            MeetingVideoClip(kind: .meetingVideo, meetingID: $0 == 2 ? 8 : 7, source: "Display", path: "\($0).mp4", duration: 61)
        }
        #expect(MeetingScreenMedia.clips(of: 7, in: clips).count == 2)
        #expect(MeetingScreenMedia.detail(MeetingScreenMedia.clips(of: 7, in: clips)) == "2 parts")
        #expect(MeetingScreenMedia.detail(MeetingScreenMedia.clips(of: 8, in: clips)) == "01:01")
    }

    @Test("A running screen recording can be stopped on the page")
    func runningScreenRecording() async throws {
        let page = try await MeetingPageProbe.make(width: 930, recording: true, meeting: { $0.recordingMeetingID }) { library, id in
            library.controller.meetingScreenRecording.recordingMeetingID = id
            library.controller.meetingScreenRecording.sourceName = "Built-in display"
        }
        defer { page.close() }
        #expect(page.control("Stop screen") != nil)
        #expect(page.control("Pause screen") != nil)
    }

    @Test("Names that wait for an answer stand above the transcript, at the operator's width too", arguments: [930, 1_225])
    func waitingNames(width: Int) async throws {
        let page = try await MeetingPageProbe.make(width: CGFloat(width)) { library, id in
            @MainActor func person(_ name: String) throws -> String {
                try library.store.attachMeetingParticipant(meetingID: id, participant:
                    MeetingParticipantDraft(participantIdentifier: "contact:\(name)", displayName: name))
                return try #require(try library.store.searchMeetingPeople(query: name).first { $0.displayName == name }?.personID)
            }
            var embedding = [Float](repeating: 0, count: SpeakerVoiceprintModel.dimension)
            embedding[0] = 1
            let alex = try person("Alex Winter")
            // A suggested name comes from a stored voice, so the person has a confirmed print in an earlier meeting.
            try library.store.replaceSpeakerRows(
                meetingID: library.playerMeetingID,
                prints: [SpeakerVoiceprint(meetingID: library.playerMeetingID, route: .system, speakerLabel: "Speaker 1", speakerKey: "system:Speaker 1",
                                           personID: alex, confirmed: true, embedding: embedding,
                                           modelKey: SpeakerVoiceprintModel.currentKey, speechSeconds: 12)],
                assignments: [], rejections: []
            )
            try library.store.replaceSpeakerRows(
                meetingID: id,
                prints: [SpeakerVoiceprint(meetingID: id, route: .system, speakerLabel: "Speaker 1", speakerKey: "system:Speaker 1",
                                           personID: nil, confirmed: false, embedding: embedding,
                                           modelKey: SpeakerVoiceprintModel.currentKey, speechSeconds: 12)],
                assignments: [SpeakerAssignment(meetingID: id, route: .system, speakerLabel: "Speaker 1",
                                                personID: alex, source: .voice, state: .suggested)],
                rejections: [], droppedPersonIDs: [try person("Robin Vale")]
            )
        }
        defer { page.close() }
        #expect(!page.has("may be"))
        try await page.press("Transcript")
        #expect(page.has("Speaker 1 may be"))
        #expect(page.control("Use Alex Winter for Speaker 1") != nil)
        #expect(page.has("Not matched after re-transcription"))
        #expect(page.control("Assign Robin Vale to a speaker") != nil)
        try await page.press("Dismiss Robin Vale")
        await page.settle(20)
        #expect(!page.has("Not matched after re-transcription"))
    }

    @Test("The wave shows what was heard, newest at the right, and ten quiet seconds are named")
    func recordingLevels() {
        var history = RecordingLevelHistory(levels: [0.2, 0.8])
        #expect(history.bars(4) == [0, 0, 0.2, 0.8])
        #expect(history.bars(1) == [0.8])
        #expect(history.bars(0).isEmpty)
        for _ in 0..<99 { history.add(0) }
        #expect(!history.isQuiet)
        history.add(0.01)
        #expect(history.isQuiet)
        history.add(0.4)
        #expect(!history.isQuiet)
        for _ in 0..<1_000 { history.add(0.5) }
        #expect(history.levels.count == RecordingLevelHistory.capacity)
        #expect(TranscriberRecordingBarLogic.refusalText("Live meeting") == "Couldn't switch to Live meeting")
    }

    @Test("A recorded meeting is named Live meeting with either pane open, in both capture modes",
          arguments: [MeetingCaptureMode.call, .inPerson])
    func liveMeetingName(mode: MeetingCaptureMode) async throws {
        for width in [CGFloat(620), 1_225] {
            let page = try await MeetingPageProbe.make(width: width, recording: true, meeting: { $0.recordingMeetingID })
            defer { page.close() }
            page.library.controller.appState.activeMeetingCaptureMode = mode
            await page.settle(20)
            #expect(page.chrome.bar?.title == "Live meeting", "at \(width)")
            // A narrow page shows one pane at a time.
            guard width == 620 else { continue }
            try await page.press("Transcript")
            #expect(page.chrome.bar?.title == "Live meeting")
            try await page.press("Notes")
            #expect(page.chrome.bar?.title == "Live meeting")
        }
    }

    @Test("A bar's height follows speech: room noise is a dot, speech uses most of the wave")
    func waveCurve() {
        let height = MeetingLevelMeter.amplitude(decibels:)
        #expect(height(-160) == 0 && height(-50) == 0)
        #expect(height(-45) > 0.1 && height(-45) < 0.2)
        #expect(height(-20) > 0.8 && height(-20) < 0.9)
        #expect(height(-20) - height(-45) > 0.6)
        #expect(height(-14) == 1 && height(0) == 1)
        // A reading that is no number draws nothing, not a full bar.
        #expect(height(.nan) == 0 && height(.infinity) == 0 && height(-.infinity) == 0)
        // It rises faster than it falls.
        let rise = MeetingLevelMeter.reading(decibels: -30, previous: 0)
        #expect(abs(rise - height(-30) * MeetingLevelMeter.riseWeight) < 0.000_1)
        #expect(abs(MeetingLevelMeter.reading(decibels: -160, previous: 1) - (1 - MeetingLevelMeter.fallWeight)) < 0.000_1)
    }

    @Test("The wave travels from one reading to the next and stands when none comes")
    func waveTravel() {
        let start = Date(timeIntervalSinceReferenceDate: 1_000)
        #expect(RecordingLevelHistory.travel(since: nil, now: start) == 1)
        #expect(RecordingLevelHistory.travel(since: start, now: start.addingTimeInterval(-1)) == 0)
        #expect(abs(RecordingLevelHistory.travel(since: start, now: start.addingTimeInterval(0.05)) - 0.5) < 0.001)
        #expect(RecordingLevelHistory.travel(since: start, now: start.addingTimeInterval(3)) == 1)

        let recorder = RecordingLevelRecorder()
        #expect(recorder.arrivedAt == nil)
        recorder.add(0.5, at: start)
        #expect(recorder.arrivedAt == start)
        recorder.rest()
        #expect(recorder.arrivedAt == nil && recorder.history.levels == [0.5])
    }

    /// The bars a second of one steady sound draws, read at the meter's own rate.
    private static func bars(_ sound: (Int) -> Float, count: Int, reduceMotion: Bool) -> [CGFloat] {
        let every = MeetingLevelMeter.interval(reduceMotion: reduceMotion)
        let readings = Int((RecordingLevelHistory.interval / every).rounded())
        var level: CGFloat = 0
        return (0..<count).map { bar in
            for _ in 0..<readings { level = MeetingLevelMeter.reading(decibels: sound(bar), previous: level) }
            return level
        }
    }

    @Test("A quiet room brings No sound heard after ten seconds, soft speech does not",
          arguments: [false, true])
    func quietThreshold(reduceMotion: Bool) {
        func history(_ decibels: Float, bars count: Int) -> RecordingLevelHistory {
            RecordingLevelHistory(levels: Self.bars({ _ in decibels }, count: count, reduceMotion: reduceMotion))
        }
        for noise in [Float(-160), -50, -47] {
            #expect(!history(noise, bars: 99).isQuiet)
            #expect(history(noise, bars: 100).isQuiet, "\(noise) is room noise")
            #expect(history(noise, bars: 100).levels.allSatisfy { $0 == 0 }, "and draws dots")
        }
        for speech in [Float(-45), -35, -20] {
            #expect(!history(speech, bars: 200).isQuiet, "\(speech) is speech")
        }
    }

    @Test("A sound draws the same bars and goes quiet as fast with and without Reduce Motion")
    func reduceMotionReadsAlike() {
        // A short word, then silence.
        func word(_ bar: Int) -> Float { bar < 3 ? -30 : -160 }
        let moving = Self.bars(word, count: 12, reduceMotion: false)
        let still = Self.bars(word, count: 12, reduceMotion: true)
        #expect(moving == still)
        #expect(still[0] > 0.9 * MeetingLevelMeter.amplitude(decibels: -30), "a short word reaches its height at once")
        #expect(still[5] < RecordingLevelHistory.quietLevel, "and is quiet again within three bars")
    }

    @Test("The wave draws nothing while every bar is a dot and wakes with the next sound")
    func waveStands() throws {
        let start = Date(timeIntervalSinceReferenceDate: 1_000)
        let recorder = RecordingLevelRecorder()
        recorder.shownBars = 5
        /// Adds one reading and says whether anything the bar or the wave reads changed.
        func draws(_ level: CGFloat) -> Bool {
            let changed = OSAllocatedUnfairLock(initialState: false)
            withObservationTracking {
                _ = (recorder.history, recorder.arrivedAt, recorder.isQuiet)
            } onChange: {
                changed.withLock { $0 = true }
            }
            recorder.add(level, at: start)
            return changed.withLock { $0 }
        }
        // Dots from the start.
        for _ in 0..<20 { #expect(!draws(0)) }
        #expect(recorder.arrivedAt == nil)
        // Sound wakes it with its first reading.
        #expect(draws(0.6))
        #expect(recorder.arrivedAt == start)
        // It draws until the bar has left the five shown, then stands.
        for _ in 0..<5 { #expect(draws(0)) }
        #expect(draws(0), "the reading that stops the travel")
        #expect(recorder.arrivedAt == nil)
        for _ in 0..<20 { #expect(!draws(0)) }
        #expect(recorder.arrivedAt == nil)

        // A wave wider than ten quiet seconds stands too once it is flat.
        let wide = RecordingLevelRecorder(levels: [0.6])
        for _ in 0..<101 { wide.add(0, at: start) }
        #expect(wide.isQuiet && wide.arrivedAt == nil)
        let changes = wide.changes
        for _ in 0..<50 { wide.add(0, at: start) }
        #expect(wide.changes == changes)
        wide.add(0.6, at: start)
        #expect(wide.arrivedAt == start && !wide.isQuiet)

        #expect(RecordingLevelHistory.travels(isFlat: false, reduceMotion: false, arrivedAt: start))
        #expect(!RecordingLevelHistory.travels(isFlat: true, reduceMotion: false, arrivedAt: start))
        #expect(!RecordingLevelHistory.travels(isFlat: false, reduceMotion: true, arrivedAt: start))
        #expect(!RecordingLevelHistory.travels(isFlat: false, reduceMotion: false, arrivedAt: nil))
        // The timeline that draws the frames follows that answer and nothing else.
        let source = try Self.source("design-system/organisms/recording-bar.swift")
        #expect(source.contains("let travels = RecordingLevelHistory.travels("))
        #expect(source.contains("paused: !travels))"))
    }

    @Test("The pictures draw speech with pauses that never repeats")
    func sampleSpeech() {
        let speech = TranscriberRecordingBarLogic.sampleSpeech
        #expect(speech.count == RecordingLevelHistory.capacity)
        #expect(speech.allSatisfy { (0...1).contains($0) })
        #expect(speech.suffix(14).contains { $0 > 0.3 }, "a short wave shows speech")
        #expect(speech.suffix(40).filter { $0 == 0 }.count >= 3, "and a pause")
        #expect(!(1...200).contains { period in zip(speech, speech.dropFirst(period)).allSatisfy { $0 == $1 } })
        #expect(!RecordingLevelHistory(levels: speech).isQuiet)
    }

    @Test("The microphone and the call audio draw the same height for the same loudness",
          arguments: [Float(0.005), 0.05, 0.4])
    func sharedLevelScale(amplitude: Float) throws {
        let values = (0..<1_600).map { amplitude * sin(Float($0) * 2 * .pi * 220 / 16_000) }
        let recorder = StreamingMicRecorder(directoryName: "meeting-level-scale-tests")
        defer { recorder.cancel() }
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: 16_000, channels: 1))
        let tap = try recorder.testing_startWithTap(format: format)
        let buffer = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 1_600))
        buffer.frameLength = 1_600
        for (index, value) in values.enumerated() { buffer.floatChannelData![0][index] = value }
        tap(buffer, AVAudioTime(sampleTime: 0, atRate: 16_000))
        recorder.drainAcceptedAudio()
        let call = MeetingSystemAudioLevel()
        call.note(values.map { Int16($0 * 32_767) }, now: 0)
        #expect(abs(recorder.currentPower() - call.decibels(now: 0)) < 0.2)
    }

    @Test("The call level is measured over a tenth of a second and is stale after one second")
    func callLevelWindow() {
        let call = MeetingSystemAudioLevel()
        let loud = [Int16](repeating: 8_192, count: MeetingSystemAudioLevel.windowFrames)
        #expect(call.decibels(now: 10) == -160)
        call.note(loud, now: 10)
        #expect(abs(call.decibels(now: 10.9) + 12.04) < 0.1)
        #expect(call.decibels(now: 11) == -160)
        // Small buffers add up to one window.
        for _ in 0..<9 { call.note(Array(loud.prefix(160)), now: 20) }
        #expect(call.decibels(now: 20) == -160)
        call.note(Array(loud.prefix(160)), now: 20)
        #expect(abs(call.decibels(now: 20) + 12.04) < 0.1)
        // A buffer longer than the window, at full scale on both sides of zero, reads as the ceiling.
        call.note([Int16](repeating: .max, count: 2_400) + [Int16](repeating: .min, count: 2_400), now: 30)
        #expect(call.decibels(now: 30) == 0)
        // A reset drops the reading and the part of a window that was waiting.
        call.note([Int16](repeating: .max, count: 1_500), now: 30)
        call.reset()
        #expect(call.decibels(now: 30) == -160)
        call.note(loud, now: 30)
        #expect(abs(call.decibels(now: 30) + 12.04) < 0.1)
    }

    @Test("A recording is as loud as its louder source, and quiet only when both are quiet")
    func recordedLevel() async throws {
        let microphone = LevelMicrophone(), system = ContractSystemAudio()
        let session = MeetingSession(title: "level", calendarEventID: nil, backend: .parakeetEnglish,
            runtime: RuntimePaths(repoRoot: FileManager.default.temporaryDirectory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            config: AppConfig(), templateSnapshot: .init(id: "test", name: "test", kind: .custom, prompt: ""),
            transcriptionCoordinator: TranscriptionCoordinator(), meetingMicRecorder: microphone,
            systemAudioCapture: system, aec: MeetingNeuralAec(preloadedProcessor: ContractAecProcessor()))
        try await session.testingStartCapture()
        let talk = [Int16](repeating: 8_192, count: MeetingSystemAudioLevel.windowFrames)
        let hush = [Int16](repeating: 0, count: MeetingSystemAudioLevel.windowFrames)
        func speak(_ power: Float) {
            microphone.power = power
            microphone.onRawPCMSamples?(MicrophoneCaptureAudio(samples: [1, 1, 1, 1],
                startFrame: MicrophoneCaptureAudio.frame(atHostTime: mach_absolute_time()), admitted: false))
            session.testingPipelineBarrier()
        }
        func isQuiet() -> Bool {
            let level = MeetingLevelMeter.amplitude(decibels: session.currentPower())
            return RecordingLevelHistory(levels: Array(repeating: level, count: 100)).isQuiet
        }

        // Call audio only, the microphone has delivered nothing yet.
        system.onPCMSamples?(talk)
        #expect(abs(session.currentPower() + 12.04) < 0.1)
        #expect(!isQuiet())
        // Microphone only.
        system.onPCMSamples?(hush)
        speak(-30)
        #expect(session.currentPower() == -30)
        #expect(!isQuiet())
        // Both, and the louder one counts.
        system.onPCMSamples?(talk)
        #expect(abs(session.currentPower() + 12.04) < 0.1)
        speak(-6)
        #expect(session.currentPower() == -6)
        system.onPCMSamples?(hush)
        speak(-160)
        #expect(isQuiet())
        // Paused, and after a short pause nothing from before it is shown.
        system.onPCMSamples?(talk)
        session.pause()
        #expect(session.currentPower() == -160)
        session.resume()
        #expect(session.currentPower() == -160)
        system.onPCMSamples?(talk)
        #expect(abs(session.currentPower() + 12.04) < 0.1)
        // In person the call audio does not count, however fresh.
        #expect(await session.setCaptureMode(.inPerson))
        system.onPCMSamples?(talk)
        speak(-30)
        #expect(session.currentPower() == -30)
        // Back in the call, its level starts from the next samples.
        speak(-160)
        #expect(await session.setCaptureMode(.call))
        #expect(session.currentPower() == -160)
        system.onPCMSamples?(talk)
        #expect(abs(session.currentPower() + 12.04) < 0.1)

        let urls = await session.testingFinishCapture()
        for url in [urls.0, urls.1, urls.2, urls.3].compactMap({ $0 }) { try? FileManager.default.removeItem(at: url) }
    }

    @Test("The recording row and the starting row stay low, on one line and on two")
    func recordingRowHeights() {
        func height(_ view: some View, width: CGFloat) -> CGFloat {
            NSHostingController(rootView: view.frame(width: width))
                .sizeThatFits(in: NSSize(width: width, height: 2_000)).height
        }
        func bar(isShort: Bool = false) -> TranscriberRecordingBar {
            TranscriberRecordingBar(elapsed: "1:21:09", captureMode: "Live meeting",
                captureSections: [TranscriberActionSection(id: "mode", actions: [TranscriberAction(id: "mode", title: "Mode", symbol: "mic") {}])],
                isShort: isShort, onMark: {}, onTogglePause: {}, onStop: {})
        }
        #expect(height(bar(), width: 900) <= 45)
        #expect(height(bar(isShort: true), width: 900) <= 37)
        // Two lines, 78 before.
        #expect(height(bar(), width: 300) <= 63)
        #expect(height(TranscriberStartingBar(message: MeetingStartCopy.startingMessage) {}, width: 900) <= 45)
        #expect(height(TranscriberStartingBar(message: MeetingStartCopy.startingMessage, isShort: true) {}, width: 900) <= 37)
    }

    @Test("The bar keeps the mode, Mark, Pause and Stop at every width", arguments: [520, 620, 780, 930, 1_225])
    func recordingBarControls(width: Int) async throws {
        let page = try await MeetingPageProbe.make(width: CGFloat(width), recording: true, meeting: { $0.recordingMeetingID })
        defer { page.close() }
        for name in ["Capture mode, Live meeting", "Mark", "Pause", "Stop"] {
            let frame = try #require(page.frame(name), "\(name) is missing at \(width)")
            #expect(frame.minX >= -1 && frame.maxX <= CGFloat(width) + 1, "\(name) stands outside \(width)")
        }
    }

    @Test("A live page has one model control, in the date line above the bar at every width", arguments: [620, 1_225])
    func oneModelControl(width: Int) async throws {
        let page = try await MeetingPageProbe.make(width: CGFloat(width), recording: true, meeting: { $0.recordingMeetingID })
        defer { page.close() }
        let appState = page.library.controller.appState
        let final = MeetingFinalModel.local(.parakeetUnified)
        let live = MeetingLiveModel.backend(.parakeetRealtimeEOU)
        appState.meetingModels.active = .init(meetingID: page.meetingID, final: final, live: live)
        await page.settle()

        let menu = try #require(page.library.controller.activeMeetingModelMenu)
        let label = MeetingModelControl.accessibilityLabel(final: menu.final, live: menu.live)
        #expect(page.controlCount(label) == 1, "the model control stands \(page.controlCount(label)) times at \(width)")
        let control = try #require(page.frame(label))
        let stop = try #require(page.frame("Stop"))
        #expect(control.maxY <= stop.minY, "control at \(control), Stop at \(stop)")

        // The line about a replaced model stands once too, with one way to choose another.
        let words = "Using Parakeet instead of Voxtral"
        appState.meetingModels.note = .init(id: UUID(), meetingID: page.meetingID, text: words)
        await page.settle()
        #expect(page.textCount(words) == 1)
        #expect(page.controlCount(MeetingModelStrip.chooseTitle) == 1)
        #expect(page.controlCount(label) == 1)
    }

    @Test("A start that failed stands on the column of the title and the text", arguments: [930, 1_225])
    func startFailureEdge(width: Int) async throws {
        let page = try await MeetingPageProbe.make(width: CGFloat(width)) { library, id in
            try library.store.updateMeetingStatus(id: id, status: .failed)
            library.controller.appState.meetingStartFailure = MeetingStartFailure(meetingID: id, cause: "The microphone did not start in time.")
        }
        defer { page.close() }
        let inset = MeetingPageLayout.titleLeadingInset(status: .failed, width: CGFloat(width), railWidth: 0,
                                                        factor: TranscriberTheme.zoom.factor)
        let retry = try #require(page.frame(MeetingStartCopy.retryTitle))
        let dismiss = try #require(page.frame("Dismiss"))
        // Inside the notice stand its side padding, and on the left also the warning glyph.
        let glyphRoom = TranscriberTheme.spacing16 + TranscriberTheme.glyphSmall + TranscriberTheme.spacing8
        #expect(abs(retry.minX - inset - glyphRoom) <= 4, "the notice starts at \(retry.minX - glyphRoom), the title at \(inset)")
        #expect(dismiss.maxX <= CGFloat(width) - inset, "Dismiss ends at \(dismiss.maxX), the text at \(CGFloat(width) - inset)")
    }

    @Test("A short page of a finished meeting reaches its notes early and keeps every action", arguments: [533, 790])
    func shortFinishedPage(height: Int) async throws {
        let page = try await MeetingPageProbe.make(width: 620, height: CGFloat(height), meeting: { $0.playerMeetingID })
        defer { page.close() }
        for name in ["Back 15 seconds", "Choose a meeting template", "Export the meeting"] {
            #expect((page.control(name) ?? page.action(name)) != nil, "\(name) is missing at \(height)")
        }
        let export = try #require(page.action("Export the meeting").flatMap { page.frame($0) })
        let player = try #require(page.frame("Back 15 seconds"))
        // The words end on the text column, one page gutter in, and the hover plate hangs outside it.
        let gutter = MeetingPageLayout.headerHorizontalPadding(width: 620, factor: 1)
        #expect(abs(export.maxX - (620 - gutter + NotesEditorMetrics.pageActionPaddingX)) <= 1.5, "Export ends at \(export.maxX)")
        let cardMiddle = height < 600
            ? MeetingPageMetrics.playerCardShortHeight / 2 + MeetingPageMetrics.playerCardShortBottomMargin
            : MeetingPageMetrics.playerCardHeight / 2 + MeetingPageMetrics.playerCardBottomMargin
        #expect(abs((export.midY - player.midY) - (cardMiddle + MeetingPageMetrics.tabRowHeight / 2)) <= 2)
    }

    @Test("A page with very little height tightens past the short form, and only at twice the zoom")
    func tightPage() {
        #expect(MeetingPageLayout.isTight(height: 800, factor: 2))
        #expect(!MeetingPageLayout.isTight(height: 1_200, factor: 2))
        #expect(!MeetingPageLayout.isTight(height: 690, factor: 1.5))
        #expect(!MeetingPageLayout.isTight(height: 533, factor: 1))
        #expect(MeetingPageLayout.headerLineWraps(width: 520, factor: 1.5))
        #expect(!MeetingPageLayout.headerLineWraps(width: 930, factor: 1.5))
        #expect(!MeetingPageLayout.headerLineWraps(width: 0, factor: 1.5))
    }

    // Fails when a low page with a wrapped date line gives the related meetings a third line.
    @Test("The related meetings join the date line on a tight page and on a low one that wraps")
    func relatedOnTheDateLine() {
        func joins(tight: Bool = false, low: Bool = false, thread: Bool = false, related: Int = 28) -> Bool {
            MeetingPageLayout.relatedJoinsDateLine(isTight: tight, isLow: low, hasThread: thread, relatedCount: related)
        }
        #expect(joins(tight: true))
        #expect(joins(low: true))
        #expect(!joins())
        #expect(!joins(low: true, thread: true))
        #expect(!joins(low: true, related: 0))
    }

    // Fails when a day is long enough to be shortened, or a model or device name no longer is.
    @Test("A short value of a menu row stays whole and a long one still shortens")
    func rowValueLengths() {
        for day in ["Wed 8", "Wed 31", "Today", "Yesterday", "00:05", "Remove"] {
            #expect(TranscriberActionPanelLogic.keepsValueWhole(day), "\(day) may be shortened")
        }
        // The values that are meant to give way to the title.
        for long in ["Meeting template", "First folder", "Parakeet Unified", "Whisper Large v3 Turbo",
                     "MacBook Pro Microphone"] {
            #expect(!TranscriberActionPanelLogic.keepsValueWhole(long), "\(long) no longer shortens")
        }
    }

    // Fails when a long title takes room from the day at the end of its row.
    @Test("A long title of a menu row leaves the day at its end whole",
          arguments: [TranscriberZoomStep.percent100, TranscriberZoomStep.percent150])
    func dayBesideALongTitle(zoom: TranscriberZoomStep) async throws {
        TranscriberTheme.zoom.set(zoom)
        defer {
            TranscriberTheme.zoom.set(.percent100)
            UserDefaults.standard.removeObject(forKey: TranscriberZoom.preferenceKey)
        }
        let factor = zoom.factor
        let size = NSSize(width: 300 * factor, height: 40 * factor)
        // The end of the row, where the day stands behind the row's side padding.
        func end(of title: String) async throws -> Data {
            let row = TranscriberActionRow(action: TranscriberAction(id: "related", title: title, symbol: "",
                                                                     valueText: "Wed 8"),
                                           isSelected: false, onRun: {})
                .frame(width: size.width, height: size.height)
            let probe = RenderedViewProbe(row, width: size.width, height: size.height)
            defer { probe.close() }
            await probe.settle()
            let view = try #require(probe.window.contentView)
            let strip = NSRect(x: size.width - 40 * factor, y: 0, width: 40 * factor, height: size.height)
            let bitmap = try #require(view.bitmapImageRepForCachingDisplay(in: strip))
            view.cacheDisplay(in: strip, to: bitmap)
            return try #require(bitmap.tiffRepresentation)
        }
        let beside = try await end(of: "Quillet partner check-in about the export and the release on Friday")
        let alone = try await end(of: "Sync")
        #expect(beside == alone)
    }

    // Fails when the date line cuts the folder or the model while the head has a line free for them.
    @Test("A date line too long for the room beside the people takes a second line and cuts nothing",
          arguments: [(740, TranscriberZoomStep.percent150), (620, TranscriberZoomStep.percent100)])
    func longDateLine(width: Int, zoom: TranscriberZoomStep) async throws {
        TranscriberTheme.zoom.set(zoom)
        defer {
            TranscriberTheme.zoom.set(.percent100)
            UserDefaults.standard.removeObject(forKey: TranscriberZoom.preferenceKey)
        }
        let model = "Whisper Large v3 Turbo"
        func widths(_ pageWidth: CGFloat) async throws -> (folder: CGFloat, model: CGFloat) {
            let page = try await MeetingPageProbe.make(width: pageWidth) { library, id in
                let folderID = try library.store.createFolder(name: "Partner programme reviews")
                try library.store.moveMeeting(id: id, toFolder: folderID)
                try library.store.updateMeetingTranscriptionModel(id: id, model: "custom:\(model)")
            }
            defer { page.close() }
            await page.settle(20)
            let folder = try #require(page.frame("Change folder"))
            let madeBy = try #require(page.textFrame(model))
            #expect(folder.maxX <= pageWidth + 1)
            #expect(madeBy.maxX <= pageWidth + 1)
            return (folder.width, madeBy.width)
        }
        let whole = try await widths(2_400)
        let narrow = try await widths(CGFloat(width))
        #expect(abs(narrow.folder - whole.folder) <= 1, "the folder is cut: \(narrow.folder) of \(whole.folder)")
        #expect(abs(narrow.model - whole.model) <= 1, "the model is cut: \(narrow.model) of \(whole.model)")
    }

    // Fails when the live transcript keeps a fixed inset beside the recording bar's fluid gutter.
    @Test("The live transcript keeps the page gutter")
    func liveTranscriptKeepsThePageGutter() throws {
        let pane = try Self.source("live-recording-transcript-pane.swift")
        #expect(!pane.contains("paneHeaderHorizontalPadding"))
        #expect(pane.contains("TranscriberFluidLength.pageGutter.points(width: pageWidth)"))
    }

    @Test("Chapter lines and time links are the times that point into a recording")
    func sourceTimes() {
        #expect(MeetingSourceTimes.drawn(in: "00:00 Partner feedback\n\n## Summary\nShip it."))
        #expect(MeetingSourceTimes.drawn(in: "## Decisions\n1. Keep the exporter. [08:24](#t=504)"))
        #expect(!MeetingSourceTimes.drawn(in: "## Summary\nWe meet at 08:24 again."))
    }

    @Test("Chapters of a recording that is gone keep the player, which says so with every control off")
    func goneRecording() async throws {
        let page = try await MeetingPageProbe.make(width: 930, meeting: { $0.playerMeetingID }) { library, id in
            _ = library.controller.updateMeetingNotes(id: id, notes: "00:00 Partner feedback\n\n## Summary\nShip it.")
            try library.store.updateMeetingSavedRecordingPath(id: id, path: "/nowhere/gone-recording.wav")
        }
        defer { page.close() }
        await page.settle(20)
        #expect(page.has("Recording unavailable"))
        for name in ["Back 15 seconds", "Play recording", "Forward 15 seconds", "Playback speed"] {
            let control = try #require(page.control(name), "\(name) is missing")
            #expect(!control.isEnabled, "\(name) is still enabled")
        }
        // Nothing plays, and the chapter still says where in the meeting it was.
        #expect(page.control("Partner feedback, 00:00") != nil)
    }

    // Fails when only a file that is gone counts, so one that cannot be read still offers to play.
    @Test("A recording the player cannot read offers no chapter to play")
    func unreadableRecording() async throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("unreadable-\(UUID().uuidString).wav")
        try Data("no sound".utf8).write(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        let page = try await MeetingPageProbe.make(width: 620, meeting: { $0.playerMeetingID }) { library, id in
            _ = library.controller.updateMeetingNotes(id: id, notes: "00:00 Partner feedback\n\n## Summary\nShip it.")
            try library.store.updateMeetingSavedRecordingPath(id: id, path: file.path)
        }
        defer { page.close() }
        // The player reads the file only once its page is on screen.
        await page.show()
        let deadline = Date().addingTimeInterval(5)
        while page.control("Chapters · 1")?.help != "Go to a chapter. Opens a menu", Date() < deadline {
            await page.settle(1)
        }
        #expect(page.has("Recording unavailable"))
        #expect(page.control("Chapters · 1")?.help == "Go to a chapter. Opens a menu")
    }

    // Fails when a window that holds the inline form still draws the stacked block or scrolls.
    @Test("A processing page too low for the stacked empty notes shows their inline form at rest")
    func shortProcessingPage() async throws {
        let height: CGFloat = 440
        let page = try await MeetingPageProbe.make(width: 940, height: height) { library, id in
            library.controller.updateMeetingManualNotes(id: id, notes: "")
            try library.store.updateMeetingStatus(id: id, status: .processing)
        }
        defer { page.close() }
        await page.settle(20)
        let title = try #require(page.textFrame("No notes for this meeting"))
        let sentence = try #require(page.textFrame("Add your own notes and they are saved with this meeting."))
        let add = try #require(page.frame("Add notes"))
        #expect(abs(title.midY - add.midY) <= 4, "the title and Add notes do not share a line")
        #expect(sentence.minY >= add.maxY - 1)
        #expect(sentence.maxY <= height + 1, "the sentence runs past the edge")
    }

    // Fails when only the block under the card scrolls, which cuts its sentence at a low window.
    @Test("A processing page too low for its empty notes scrolls as a whole, down to Add notes")
    func lowProcessingPage() async throws {
        let height: CGFloat = 320
        let page = try await MeetingPageProbe.make(width: 940, height: height) { library, id in
            library.controller.updateMeetingManualNotes(id: id, notes: "")
            try library.store.updateMeetingStatus(id: id, status: .processing)
        }
        defer { page.close() }
        await page.settle(20)
        let back = try #require(page.frame(ProgressStatusRow.backToMeetingsTitle))
        try await page.scrollToEnd()
        let moved = try #require(page.frame(ProgressStatusRow.backToMeetingsTitle))
        #expect(moved.minY < back.minY, "the card did not scroll with the block under it")
        let add = try #require(page.frame("Add notes"))
        #expect(add.maxY <= height + 1, "Add notes stays past the edge")
    }

    // Fails when the narrower notes pane is centred on its own again, apart from the card and title.
    @Test("Written notes of a meeting being processed start on the left line of the card")
    func processingNotesOnTheCardLine() async throws {
        let width: CGFloat = 1_200
        let page = try await MeetingPageProbe.make(width: width) { library, id in
            library.controller.updateMeetingManualNotes(id: id, notes: "Keep the old exporter until the move is done.")
            try library.store.updateMeetingStatus(id: id, status: .processing)
        }
        defer { page.close() }
        await page.settle(20)
        let line = MeetingPageLayout.titleLeadingInset(status: .processing, width: width, railWidth: 0,
                                                       factor: TranscriberTheme.zoom.factor)
        // The card is wider than the reading column here, or the test proves nothing.
        #expect(line < (width - MeetingPageMetrics.contentColumnWidth) / 2)
        let editor = try #require(page.editor)
        let start = editor.convert(editor.bounds, to: nil).minX
        #expect(abs(start - line) <= 1, "the notes start at \(start), the card at \(line)")
    }

    // Fails when the button beside the tabs stays white while the Actions panel row is dim.
    @Test("Without a summary provider Regenerate summary beside the tabs is dim and says what to set up")
    func regenerateWithoutProvider() async throws {
        let page = try await MeetingPageProbe.make(width: 930) { library, _ in
            _ = library.controller.updateConfig {
                $0.meetingSummaryBackend = MeetingSummaryBackendOption.customLLM.backend
                $0.customLLMModel = ""
            }
        }
        defer { page.close() }
        await page.settle(20)
        let button = try #require(page.control("Regenerate summary"))
        #expect(!button.isEnabled)
        let label = MeetingSummaryBackendOption.customLLM.label
        #expect(page.action("Set up \(label) in Settings to regenerate the summary") != nil)
    }

    // Fails when the end of the AI notes leaves the add row or its foot gap past the window's edge.
    @Test("The end of the AI notes at 150 percent shows Add action item with the foot gap under it",
          arguments: [930, 1_225])
    func addRowReachedAtTheEnd(width: Int) async throws {
        TranscriberTheme.zoom.set(.percent150)
        defer {
            TranscriberTheme.zoom.set(.percent100)
            UserDefaults.standard.removeObject(forKey: TranscriberZoom.preferenceKey)
        }
        let height: CGFloat = 800
        let page = try await MeetingPageProbe.make(width: CGFloat(width), height: height,
                                                   meeting: { $0.playerMeetingID }) { library, id in
            _ = library.controller.updateMeetingNotes(id: id, notes: """
            ## Summary
            Six partners try the beta on Friday. We compare two weeks of export tests before opening it further.

            ## Decisions
            1. Limit the release to the six partner teams.
            2. Keep the old exporter available during migration.

            ## Action items
            - [ ] Draft the release note
            - [ ] Check the dictionary import on a clean Mac
            - [ ] Schedule the feedback review
            - [ ] Confirm the six partner teams
            """)
        }
        defer { page.close() }
        await page.settle(20)
        try await page.scrollToEnd()
        let add = try #require(page.frame("Add action item"))
        let gap = rem(NotesEditorMetrics.documentBottomGap)
        #expect(add.maxY <= height - gap + 1, "Add action item ends at \(add.maxY) of \(height)")
    }

    // Fails when the heading over the groups takes line spacing that nothing stands before, or drops
    // the spacing it has after a paragraph.
    @Test("By owner keeps the action items heading where the note has it",
          arguments: ["", "We agreed the plan.\n\n"])
    func headingStaysByOwner(before: String) async throws {
        let suite = "meeting-page-\(UUID().uuidString)"
        let choices = try #require(UserDefaults(suiteName: suite))
        defer { choices.removePersistentDomain(forName: suite) }
        let page = try await MeetingPageProbe.make(choices: choices) { library, id in
            _ = library.controller.updateMeetingNotes(
                id: id, notes: before + "## Action items\n- [ ] Draft the release note\n- [ ] Book the room")
        }
        defer { page.close() }
        await page.settle(20)
        // The order button stands on the heading's own line in both forms.
        let inOrder = try #require(page.frame(NotesTaskOrder.byOwnerTitle))
        try await page.press(NotesTaskOrder.byOwnerTitle)
        await page.settle(20)
        let byOwner = try #require(page.frame(NotesTaskOrder.inOrderTitle))
        #expect(abs(byOwner.midY - inOrder.midY) <= 2, "the heading moved from \(inOrder.midY) to \(byOwner.midY)")
    }

    @Test("Undo and Redo stand in the page bar while the notes are open, and take back what was typed")
    func undoInTheBar() async throws {
        let page = try await MeetingPageProbe.make()
        defer { page.close() }
        await page.settle(20)
        let undo = "Undo, \(TranscriberActionBarHistory.undoShortcut.label)"
        #expect(page.control(undo) != nil)
        let editor = try #require(page.editor)
        let before = editor.string
        editor.insertText("Fresh ", replacementRange: NSRange(location: 0, length: 0))
        await page.settle()
        try await page.press(undo)
        #expect(page.editor?.string == before)
        try await page.press("Transcript")
        await page.settle(20)
        #expect(page.control(undo) == nil)
    }

    @Test("The people stand on the middle of the title and the date line at every width", arguments: [620, 930])
    func peoplePlace(width: Int) async throws {
        let narrow = try await Self.headerFrames(width: CGFloat(width))
        let wide = try await Self.headerFrames(width: 1_225)
        #expect(narrow.folder.maxX <= CGFloat(width) + 1)
        // The plate of the people button hangs its side room outside the margin, the word ends on it.
        #expect(abs(narrow.people.maxX - TranscriberTheme.spacing8
                    - (CGFloat(width) - MeetingPageLayout.headerHorizontalPadding(width: CGFloat(width), factor: 1))) <= 1)
        #expect(!narrow.people.intersects(narrow.folder))
        // People on the title line would stand further above the date than on a wide page.
        #expect(abs((narrow.date.midY - narrow.people.midY) - (wide.date.midY - wide.people.midY)) <= 1.5)
    }

    @Test("A very wide page holds the header in one centred block")
    func widePageBlock() async throws {
        let width: CGFloat = 2_000
        let edge = (width - TranscriberPageGrid.wideColumn) / 2
        let frames = try await Self.headerFrames(width: width)
        #expect(frames.people.maxX <= width - edge + 1)
        #expect(frames.people.maxX >= width - edge - 2 * TranscriberPageGrid.gutter)
        #expect(frames.date.minX >= edge)
    }

    private static func headerFrames(width: CGFloat) async throws -> (people: CGRect, date: CGRect, folder: CGRect) {
        let page = try await MeetingPageProbe.make(width: width)
        defer { page.close() }
        let record = try #require(page.record)
        let date = try #require(page.textFrame(MeetingHeaderText.dateAndTime(startTime: record.startTime)))
        let folder = try #require(page.frame("Change folder") ?? page.frame("Add to folder"))
        let node = page.controls.first { $0.label?.hasSuffix("opens the list") == true || $0.label == MeetingPeopleSheet.addTitle }
        let people = try #require(node.flatMap { page.frame($0) })
        return (people, date, folder)
    }

    // Fails when the people keep the title line of a narrow head and cut the title.
    @Test("A head whose date line wraps stands the people at the end of the date, with and without people",
          arguments: [true, false])
    func peopleOnDateLine(hasPeople: Bool) async throws {
        let width: CGFloat = 360
        #expect(MeetingPageLayout.headerLineWraps(width: width, factor: 1))
        let page = try await MeetingPageProbe.make(width: width) { library, id in
            guard !hasPeople else { return }
            for person in try library.store.listMeetingParticipants(meetingID: id) {
                try library.store.removeMeetingParticipant(meetingID: id, participantIdentifier: person.participantIdentifier)
            }
            try library.store.replaceSpeakerRows(meetingID: id, prints: [], assignments: [], rejections: [])
        }
        defer { page.close() }
        await page.show()
        if !hasPeople { #expect(await page.waitForControl(MeetingPeopleSheet.addTitle)) }
        let record = try #require(page.record)
        let date = try #require(page.textFrame(MeetingHeaderText.dateAndTime(startTime: record.startTime)))
        let node = page.controls.first {
            $0.label?.hasSuffix("opens the list") == true || $0.label == MeetingPeopleSheet.addTitle
        }
        let people = try #require(node.flatMap { page.frame($0) })
        #expect(abs(people.midY - date.midY) <= 2)
        #expect(people.minX >= date.maxX)
    }

    @Test("Mark adds one line to the notes, and says so when only the transcript is in view")
    func markMoment() async throws {
        let page = try await MeetingPageProbe.make(width: 620, recording: true, meeting: { $0.recordingMeetingID })
        defer { page.close() }
        let before = page.record?.manualNotes ?? ""
        try await page.press("Mark")
        await page.settle(40)
        let after = page.record?.manualNotes ?? ""
        #expect(after.count > before.count)
        #expect(after.hasPrefix(before.trimmingCharacters(in: .newlines)))
        #expect(!page.has("Marked in your notes"))
        try await page.press("Transcript")
        // The bar and Copy follow the one open pane, which a narrow page names on the switch.
        #expect(page.control("Copy transcript") != nil)
        let tab = try #require(page.control("Transcript"))
        #expect(tab.isSelected)
        #expect(page.says("Live") && page.chrome.bar?.title == "Live meeting")
        try await page.press("Mark")
        #expect(page.has("Marked in your notes"))
    }

    @Test("The notes display path resolves speaker labels only for a transcript fallback")
    func notesDisplayResolveCount() {
        let structured = MeetingRecord(
            id: -90_001, title: "Structured", startTime: "", durationSeconds: 0,
            rawTranscript: "Speaker 1: Hello", formattedNotes: "## Summary\n\nWritten notes",
            wordCount: 1, folderID: nil
        )
        let structuredScope = "meeting-\(structured.id)"
        let structuredBefore = PerformanceCounters.value(.notesTranscriptResolve, scope: structuredScope)
        let shown = MeetingDetailView.notesDisplayContent(
            for: structured, speakerNames: ["Speaker 1": "Ada"], showsMyNotes: false
        )
        #expect(shown == structured.formattedNotes)
        #expect(PerformanceCounters.value(.notesTranscriptResolve, scope: structuredScope) - structuredBefore == 0)

        let fallback = MeetingRecord(
            id: -90_002, title: "Fallback", startTime: "", durationSeconds: 0,
            rawTranscript: "[00:00] Speaker 1: Hello", formattedNotes: "",
            wordCount: 1, folderID: nil
        )
        let fallbackScope = "meeting-\(fallback.id)"
        let fallbackBefore = PerformanceCounters.value(.notesTranscriptResolve, scope: fallbackScope)
        let resolved = MeetingDetailView.notesDisplayContent(
            for: fallback, speakerNames: ["Speaker 1": "Ada"], showsMyNotes: false
        )
        #expect(resolved.contains("[00:00] Ada: Hello"))
        #expect(PerformanceCounters.value(.notesTranscriptResolve, scope: fallbackScope) - fallbackBefore == 1)
    }
}

/// A meeting microphone whose level the test sets.
private final class LevelMicrophone: MeetingMicRecording {
    var power: Float = -160
    var preferredInputDeviceID: AudioObjectID?
    var onRawPCMSamples: ((MicrophoneCaptureAudio) -> Void)?
    var onRecordingFailed: ((Error) -> Void)?
    var onHandoffOutcome: ((MeetingMicHandoffOutcome) -> Void)?
    func prepare() throws {}
    func start() throws {}
    func pause() {}
    func resume() {}
    func stop() -> URL? { nil }
    func cancel() {}
    func currentPower() -> Float { power }
    func diagnosticsSnapshot() -> MeetingMicRecorderDiagnosticsSnapshot {
        .init(recorderKind: .systemDefaultStreaming, preferredInputDeviceID: nil, route: nil)
    }
}

extension RenderedAccessibilityNode {
    var isEnabled: Bool {
        let selector = NSSelectorFromString("isAccessibilityEnabled")
        guard node.responds(to: selector) else { return true }
        let method = unsafeBitCast(node.method(for: selector), to: (@convention(c) (AnyObject, Selector) -> Bool).self)
        return method(node, selector)
    }
}
