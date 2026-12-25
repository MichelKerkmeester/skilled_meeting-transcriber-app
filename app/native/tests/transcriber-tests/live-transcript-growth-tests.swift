// ───────────────────────────────────────────────────────────────
// MODULE: Live Transcript Growth Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

@MainActor
@Suite("Live transcript growth")
struct LiveTranscriptGrowthTests {
    private let meetingStart = Calendar(identifier: .gregorian)
        .startOfDay(for: Date(timeIntervalSince1970: 1_775_000_000))

    /// A full parse from an empty cache, the answer every grown row has to equal.
    private func readFull(_ transcript: String, start: Date?, pauses: MeetingPauses = MeetingPauses(),
                          calendar: Calendar = .current) -> LiveTranscriptRows.Rows {
        LiveTranscriptRows.Cache(scope: "live-growth-full-\(UUID().uuidString)")
            .rows(from: transcript, meetingStart: start, pauses: pauses, calendar: calendar)
    }

    private func fixedCalendar(_ zone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }

    private func parsedCharacters(_ scope: String) -> Int {
        PerformanceCounters.value(.liveTranscriptParsedCharacters, scope: scope)
    }

    @discardableResult
    private func expectMatchesFull(_ cache: LiveTranscriptRows.Cache, scope: String, _ transcript: String,
                                   start: Date?, pauses: MeetingPauses = MeetingPauses(),
                                   calendar: Calendar = .current) -> LiveTranscriptRows.Rows {
        let rows = cache.rows(from: transcript, meetingStart: start, pauses: pauses, calendar: calendar)
        let full = readFull(transcript, start: start, pauses: pauses, calendar: calendar)
        #expect(rows == full, "grown rows differ at \(transcript.count) characters")
        return rows
    }

    @discardableResult
    private func expectIncremental(_ cache: LiveTranscriptRows.Cache, scope: String, _ transcript: String,
                                   start: Date?, pauses: MeetingPauses = MeetingPauses(),
                                   calendar: Calendar = .current) -> LiveTranscriptRows.Rows {
        let before = parsedCharacters(scope)
        let rows = expectMatchesFull(cache, scope: scope, transcript, start: start, pauses: pauses, calendar: calendar)
        let parsed = parsedCharacters(scope) - before
        #expect(parsed > 0 && parsed < transcript.utf8.count,
                "parsed \(parsed) of \(transcript.utf8.count) bytes instead of less than the whole")
        return rows
    }

    @discardableResult
    private func expectFull(_ cache: LiveTranscriptRows.Cache, scope: String, _ transcript: String,
                            start: Date?, pauses: MeetingPauses = MeetingPauses(),
                            calendar: Calendar = .current) -> LiveTranscriptRows.Rows {
        let before = parsedCharacters(scope)
        let rows = expectMatchesFull(cache, scope: scope, transcript, start: start, pauses: pauses, calendar: calendar)
        let parsed = parsedCharacters(scope) - before
        #expect(parsed >= transcript.utf8.count, "parsed \(parsed) of \(transcript.utf8.count) bytes instead of the whole")
        return rows
    }

    @Test("grown transcripts equal a full parse at every line")
    func growthMatchesFullParse() {
        let start = meetingStart
        let scope = "live-growth-lines-\(UUID().uuidString)"
        let cache = LiveTranscriptRows.Cache(scope: scope)
        var transcript = ""

        transcript += "[10:00:00] You: First line.\n"
        expectFull(cache, scope: scope, transcript, start: start)
        transcript += "[10:00:04] Others: Second line.\n"
        expectFull(cache, scope: scope, transcript, start: start)
        transcript += "\n"
        expectIncremental(cache, scope: scope, transcript, start: start)
        transcript += "A line with no time and no label.\n"
        expectIncremental(cache, scope: scope, transcript, start: start)
        transcript += "[10:00:09] Others: Same speaker again.\n"
        expectIncremental(cache, scope: scope, transcript, start: start)
        transcript += "[10:00:12] Sam Lee: A named speaker arrives.\n"
        expectFull(cache, scope: scope, transcript, start: start)
        transcript += "Sam Lee: Untimed line from a known name.\n"
        expectIncremental(cache, scope: scope, transcript, start: start)
        transcript += "[10:00:18] You: We checked: two items. Remember: bring both.\n"
        expectIncremental(cache, scope: scope, transcript, start: start)
        transcript += "Note: a lone inline name stays words.\n"
        expectIncremental(cache, scope: scope, transcript, start: start)
        transcript += "— Resumed —\n"
        expectFull(cache, scope: scope, transcript, start: start)
        transcript += "[10:05:00] You: After the resume mark.\n"
        expectIncremental(cache, scope: scope, transcript, start: start)
        transcript += "[10:05:04] Speaker 2: A new numbered speaker.\n"
        expectFull(cache, scope: scope, transcript, start: start)
        transcript += "[10:05:09] Speaker 2: Another line.\n"
        expectIncremental(cache, scope: scope, transcript, start: start)
    }

    @Test("odd pieces, half lines, resume mark and middle edits match a full parse")
    func oddPiecesMatchFullParse() {
        let start = meetingStart
        let scope = "live-growth-odd-\(UUID().uuidString)"
        let cache = LiveTranscriptRows.Cache(scope: scope)
        let target = """
        [10:00:00] You: First sentence here.
        [10:00:03] Others: A reply arrives.

        [10:00:07] Others: Same speaker again.
        [10:00:11] Sam Lee: A new named speaker.
        Sam Lee: A line without a time.
        [10:00:16] You: One thing. Sam Lee: Two things. You: Three things.
        Note: a lone inline name stays in the words.
        — Resumed —
        [10:05:00] You: After the break.
        [10:05:04] Speaker 2: A numbered speaker arrives.
        """
        let characters = Array(target)
        let sizes = [1, 2, 3, 5, 4, 7, 11, 6, 9, 13]
        var built = ""
        var index = 0
        var step = 0
        while index < characters.count {
            let previous = built
            let end = min(index + sizes[step % sizes.count], characters.count)
            built += String(characters[index..<end])
            if previous.isEmpty || !previous.hasSuffix("\n") {
                expectFull(cache, scope: scope, built, start: start)
            } else {
                expectMatchesFull(cache, scope: scope, built, start: start)
            }
            index = end
            step += 1
        }

        // Close the last open line, then complete lines must stay incremental.
        built += "\n"
        expectFull(cache, scope: scope, built, start: start)
        built += "[10:06:00] You: A complete line after the pieces.\n"
        expectIncremental(cache, scope: scope, built, start: start)
        built += "[10:06:04] Others: Another complete line.\n"
        expectIncremental(cache, scope: scope, built, start: start)

        // An edit in the middle reads the whole transcript again.
        var edited = built
        if let range = edited.range(of: "A reply arrives.") {
            edited.replaceSubrange(range, with: "An edited reply with a colon: yes.")
        }
        expectFull(cache, scope: scope, edited, start: start)
        let deleted = edited.replacingOccurrences(of: "[10:00:07] Others: Same speaker again.\n", with: "")
        expectFull(cache, scope: scope, deleted, start: start)
        let inserted = deleted.replacingOccurrences(
            of: "[10:00:11] Sam Lee:",
            with: "[10:00:09] Others: Inserted in the middle.\n[10:00:11] Sam Lee:"
        )
        expectFull(cache, scope: scope, inserted, start: start)
    }

    @Test("half lines and CRLF reads match a full parse")
    func halfLinesAndCRLFMatchFullParse() {
        let start = meetingStart
        let scope = "live-growth-half-\(UUID().uuidString)"
        let cache = LiveTranscriptRows.Cache(scope: scope)
        var text = "[10:00:00] You: One full line.\n[10:00:04] Others: Another full line.\n"
        expectFull(cache, scope: scope, text, start: start)
        text += "[10:00:09] You: Half a"
        expectIncremental(cache, scope: scope, text, start: start)
        text += " sentence"
        expectFull(cache, scope: scope, text, start: start)
        text += " that grows.\n"
        expectFull(cache, scope: scope, text, start: start)
        text += "[10:00:12] Others: After the newline."
        expectIncremental(cache, scope: scope, text, start: start)
        text += " And it closes.\n"
        expectFull(cache, scope: scope, text, start: start)

        let windowsScope = "live-growth-crlf-\(UUID().uuidString)"
        let windows = LiveTranscriptRows.Cache(scope: windowsScope)
        let target = "One line.\r\n[10:00:05] You: Windows line.\r\n\r\n[10:00:08] Others: Another line.\r\n"
        let characters = Array(target)
        var built = ""
        var index = 0
        while index < characters.count {
            let end = min(index + 2, characters.count)
            built += String(characters[index..<end])
            expectFull(windows, scope: windowsScope, built, start: start)
            index = end
        }
    }

    @Test("an open last line reads fully when it grows and matches")
    func openLastLineReadsFully() {
        let start = meetingStart
        let scope = "live-growth-open-\(UUID().uuidString)"
        let cache = LiveTranscriptRows.Cache(scope: scope)
        let complete = "[10:00:00] You: First line.\n[10:00:04] Others: Second line.\n"
        expectFull(cache, scope: scope, complete, start: start)
        let open = complete + "[10:00:09] You: Half"
        expectIncremental(cache, scope: scope, open, start: start)
        let longer = open + " a sentence"
        let rows = expectFull(cache, scope: scope, longer, start: start)
        #expect(rows.turns.last?.text == "Half a sentence")
        let finished = longer + ".\n"
        expectFull(cache, scope: scope, finished, start: start)
        let next = finished + "[10:00:12] Others: After the newline.\n"
        expectIncremental(cache, scope: scope, next, start: start)
    }

    @Test("another start or pause list reads fully and matches")
    func otherStartOrPausesMatchFullParse() {
        let start = meetingStart
        let pauses = MeetingPauses(sessions: [
            MeetingPausedSession(start: start, end: nil, pauses: [MeetingPause(at: 5, seconds: 4)]),
        ])
        let otherStart = start.addingTimeInterval(90)
        let scope = "live-growth-offsets-\(UUID().uuidString)"
        let cache = LiveTranscriptRows.Cache(scope: scope)
        let transcript = "[00:00:03] You: First line.\n[00:00:07] Others: Second line.\n[00:00:12] You: Third line.\n"
        expectFull(cache, scope: scope, transcript, start: start, pauses: pauses)
        expectFull(cache, scope: scope, transcript, start: otherStart, pauses: pauses)
        expectFull(cache, scope: scope, transcript, start: otherStart)
        expectIncremental(cache, scope: scope, transcript + "[00:00:15] Others: Fourth line.\n", start: otherStart)
    }

    @Test("a changed time zone reads fully and matches")
    func timeZoneChangeMatchesFullParse() throws {
        let utc = fixedCalendar(try #require(TimeZone(secondsFromGMT: 0)))
        let ahead = fixedCalendar(try #require(TimeZone(secondsFromGMT: 3600)))
        var components = DateComponents()
        components.year = 2026
        components.month = 3
        components.day = 4
        components.hour = 14
        components.minute = 0
        components.second = 0
        let start = try #require(utc.date(from: components))
        let scope = "live-growth-zone-\(UUID().uuidString)"
        let cache = LiveTranscriptRows.Cache(scope: scope)
        let first = "[15:00:05] You: First line.\n[15:00:09] Others: Second line.\n"
        let utcRows = expectFull(cache, scope: scope, first, start: start, calendar: utc)
        let switched = first + "[15:00:14] You: Third line.\n"
        let aheadRows = expectFull(cache, scope: scope, switched, start: start, calendar: ahead)
        #expect(aheadRows == readFull(switched, start: start, calendar: ahead))
        #expect(aheadRows != readFull(switched, start: start, calendar: utc))
        #expect(utcRows != aheadRows)
        let next = switched + "[15:00:19] Others: Fourth line.\n"
        expectIncremental(cache, scope: scope, next, start: start, calendar: ahead)
        expectFull(cache, scope: scope, next, start: start, calendar: utc)
    }

    @Test("a second occurrence of an unknown inline name reads fully and matches")
    func secondUnknownInlineNameMatchesFullParse() {
        let start = meetingStart
        let scope = "live-growth-inline-\(UUID().uuidString)"
        let cache = LiveTranscriptRows.Cache(scope: scope)
        let first = "[10:00:00] You: Hello there.\n[10:00:04] You: Something. Note: bring the keys.\n"
        let firstRows = expectFull(cache, scope: scope, first, start: start)
        #expect(firstRows.turns.map(\.speaker) == ["You", "You"])
        #expect(firstRows.turns.last?.text == "Something. Note: bring the keys.")
        let second = first + "[10:00:08] You: Another. Note: call back.\n"
        let rows = expectFull(cache, scope: scope, second, start: start)
        #expect(rows.turns.map(\.speaker) == ["You", "You", "Note", "You", "Note"])
        #expect(rows.turns.map(\.text) == ["Hello there.", "Something.", "bring the keys.", "Another.", "call back."])
    }

    @Test("a new speaker name reads fully and matches")
    func newSpeakerNameMatchesFullParse() {
        let start = meetingStart
        let scope = "live-growth-speaker-\(UUID().uuidString)"
        let cache = LiveTranscriptRows.Cache(scope: scope)
        let first = "[10:00:00] You: First line.\nSam Lee: Untimed words before the name is known.\n"
        let firstRows = expectFull(cache, scope: scope, first, start: start)
        #expect(firstRows.turns.map(\.speaker) == ["You", nil])
        let next = first + "[10:00:04] You: A known speaker replies.\n"
        expectIncremental(cache, scope: scope, next, start: start)
        let withName = next + "[10:00:08] Sam Lee: Sam Lee speaks with a time.\n"
        let rows = expectFull(cache, scope: scope, withName, start: start)
        #expect(rows.turns.map(\.speaker) == ["You", "Sam Lee", "You", "Sam Lee"])
        #expect(rows.turns.map(\.text) == [
            "First line.",
            "Untimed words before the name is known.",
            "A known speaker replies.",
            "Sam Lee speaks with a time.",
        ])
        let afterName = withName + "[10:00:12] Sam Lee: Another timed line.\n"
        expectIncremental(cache, scope: scope, afterName, start: start)
    }

    @Test("a result handed out earlier stays unchanged by a later growth")
    func earlierRowsStayUnchanged() {
        let start = meetingStart
        let scope = "live-growth-kept-\(UUID().uuidString)"
        let cache = LiveTranscriptRows.Cache(scope: scope)
        let first = "[10:00:00] You: First line.\n[10:00:04] Others: Second line.\n"
        let earlier = expectFull(cache, scope: scope, first, start: start)
        let expectedEarlier = readFull(first, start: start)
        let next = first + "[10:00:08] You: Third line.\n"
        let before = parsedCharacters(scope)
        let later = cache.rows(from: next, meetingStart: start)
        let parsed = parsedCharacters(scope) - before
        #expect(parsed > 0 && parsed < next.count)
        #expect(earlier == expectedEarlier)
        #expect(later == readFull(next, start: start))
        #expect(later != earlier)
    }

    @Test("an appended sentence at 160,000 characters parses less than 2,000 characters")
    func appendedSentenceParsesLittle() {
        let start = meetingStart
        var lines: [String] = []
        var length = 0
        var index = 0
        while length < 160_000 {
            let speaker = index.isMultiple(of: 2) ? "You" : "Others"
            let stamp = String(format: "%02d:%02d:%02d", 10 + index / 3600, (index / 60) % 60, index % 60)
            let words = String(repeating: "word ", count: 8).trimmingCharacters(in: .whitespaces)
            let line = "[\(stamp)] \(speaker): \(words)"
            lines.append(line)
            length += line.utf8.count + 1
            index += 1
        }
        let transcript = lines.joined(separator: "\n") + "\n"
        #expect(transcript.count >= 160_000)

        let scope = "live-transcript-growth-\(UUID().uuidString)"
        let cache = LiveTranscriptRows.Cache(scope: scope)
        _ = cache.rows(from: transcript, meetingStart: start)
        #expect(PerformanceCounters.value(.liveTranscriptParsedCharacters, scope: scope) == transcript.utf8.count)

        let sentence = "[10:05:00] Others: The next sentence arrives after the long transcript ends.\n"
        let before = PerformanceCounters.value(.liveTranscriptParsedCharacters, scope: scope)
        let grown = cache.rows(from: transcript + sentence, meetingStart: start)
        let parsed = PerformanceCounters.value(.liveTranscriptParsedCharacters, scope: scope) - before
        #expect(parsed > 0 && parsed < 2_000 && parsed < transcript.utf8.count)
        #expect(parsed == sentence.count)
        let full = readFull(transcript + sentence, start: start)
        #expect(grown == full)
    }

    @Test("the live panel body does not build the copy text")
    func livePaneBodyDoesNotBuildCopyText() {
        let model = FloatingMeetingTranscriptModel()
        model.isPresented = true
        model.update(transcript: "[10:00:00] You: Committed words.", partialYou: "half spoken", partialOthers: "")
        let before = PerformanceCounters.value(.liveCopyTextBuilds)
        let view = FloatingMeetingTranscriptPanelView(
            model: model, usesNotchBackground: false, onHoverChanged: { _ in },
            onOpenNotes: {}, onDismiss: {}, onTogglePause: {}, onSetCaptureMode: { _ in }
        )
        _ = view.body
        #expect(PerformanceCounters.value(.liveCopyTextBuilds) == before)

        #expect(!LiveTranscriptCopyContent.isEmpty(
            transcript: model.presentation.transcript,
            partialYou: model.presentation.partialYou,
            partialOthers: model.presentation.partialOthers
        ))
        #expect(LiveTranscriptCopyContent.isEmpty(transcript: "  \n", partialYou: " ", partialOthers: ""))
        // A scoped call proves the counter moves without adding to the body path's scope.
        let copyScope = "live-growth-copy-\(UUID().uuidString)"
        _ = LiveTranscriptCopyContent.text(
            transcript: "x", partialYou: "", partialOthers: "", scope: copyScope
        )
        #expect(PerformanceCounters.value(.liveCopyTextBuilds, scope: copyScope) == 1)
        #expect(PerformanceCounters.value(.liveCopyTextBuilds) == before)
    }

    @Test("a resumed join keeps the policy text across partial updates")
    func joinedTranscriptMemoryMatchesPolicy() {
        let memory = MeetingResumePolicy.JoinedTranscriptMemory()
        let prior = "[10:00:00] You: Earlier session."
        #expect(memory.combined(prior: prior, new: "") == prior)
        #expect(memory.combined(prior: prior, new: "  \n") == prior)
        let new = "[10:05:00] You: New words."
        let joined = prior + MeetingResumePolicy.resumeSeparator + new
        #expect(memory.combined(prior: prior, new: new) == joined)
        #expect(memory.combined(prior: prior, new: new) == joined)
        #expect(MeetingResumePolicy.combinedResumeTranscript(prior: prior, new: new) == joined)
    }
}
