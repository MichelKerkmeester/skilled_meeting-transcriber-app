// ───────────────────────────────────────────────────────────────
// MODULE: Global Search Match Text Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import SQLite3
import Testing
@testable import TranscriberCore

@Suite("Global search match counts and excerpts")
struct GlobalSearchMatchTextTests {
    private static func marked(_ text: String) -> String {
        text.replacingOccurrences(of: "[[", with: "\u{1}").replacingOccurrences(of: "]]", with: "\u{2}")
    }

    @Test("A count adds the title and the text and leaves out the attendee lines")
    func countsTitleAndTextWithoutAttendees() {
        let text = Self.marked("""
            [00:00:05] You: Ask [[Alex]] about the budget.
            [00:00:09] Speaker 1: [[Alex]] agreed, and [[Alex]] will send it.

            ## Summary
            [[Alex]] owns the budget.
            [[Alex]] Stone alex@example.test
            Sam Ortega
            """)
        let summary = GlobalSearchMatchText.summary(title: Self.marked("Sync with [[Alex]]"), text: text, attendeeLines: 2)
        #expect(summary.count == 5)
        #expect(GlobalSearchMatchText.summary(title: nil, text: text, attendeeLines: 2).count == 4)
        #expect(GlobalSearchMatchText.summary(title: nil, text: text, attendeeLines: 0).count == 5)
    }

    @Test("The excerpt is the notes sentence that holds the match, without its list mark")
    func excerptPrefersNotesSentence() {
        let text = Self.marked("""
            [00:00:05] You: The goal today is to agree on the [[beta]] date.
            ## Summary
            The team met on Monday. They agreed to ship the [[beta]] on Friday. Feedback runs two weeks.
            - Ship the [[beta]] to partners first.
            """)
        #expect(GlobalSearchMatchText.summary(title: nil, text: text).excerpt == "They agreed to ship the beta on Friday.")
    }

    @Test("A transcript match gives its sentence without the time and the speaker")
    func excerptFromTranscriptLine() {
        let text = Self.marked("[00:01:15] Speaker 2: I can take that one. The [[beta]] build is on my machine.")
        #expect(GlobalSearchMatchText.summary(title: nil, text: text).excerpt == "The beta build is on my machine.")
    }

    @Test("A long sentence is centred on the match, removing opening words first so details after the match survive")
    func excerptCentresOnTheMatch() {
        let text = Self.marked("The planning notes from the launch team say the partners should confirm the budget and then ship the [[beta]] on Friday, 10 Oct.")
        let excerpt = GlobalSearchMatchText.summary(title: nil, text: text).excerpt
        #expect(excerpt.hasPrefix("… "))
        #expect(excerpt.contains("beta on Friday, 10 Oct."))
        #expect(excerpt.hasSuffix("."))
    }

    @Test("A hit near the start keeps as much text after it as the window holds")
    func excerptHitNearTheStart() {
        let after = Array(repeating: "detail", count: 40).joined(separator: " ")
        let text = Self.marked("[[beta]] opens the " + after + ".")
        let excerpt = GlobalSearchMatchText.summary(title: nil, text: text).excerpt
        #expect(excerpt.hasPrefix("beta opens the detail"))
        #expect(excerpt.hasSuffix(" …"))
    }

    @Test("A hit near the end still shows the match and the words before it")
    func excerptHitNearTheEnd() {
        let before = Array(repeating: "context", count: 40).joined(separator: " ")
        let text = Self.marked(before + " closes the [[beta]].")
        let excerpt = GlobalSearchMatchText.summary(title: nil, text: text).excerpt
        #expect(excerpt.hasPrefix("… "))
        #expect(excerpt.hasSuffix("closes the beta."))
    }

    @Test("Attendee, recipient and email lines never give the excerpt")
    func excerptSkipsListLines() {
        let text = Self.marked("""
            Attendees: [[Alex]] Stone, Sam Ortega
            [[alex]]@example.test, sam@example.test
            To: [[Alex]] Stone
            """)
        let summary = GlobalSearchMatchText.summary(title: nil, text: text)
        #expect(summary.excerpt.isEmpty)
        #expect(summary.count == 3)
    }

    @Test("A match only in the speaker's name gives no excerpt but still counts")
    func speakerNameOnly() {
        let summary = GlobalSearchMatchText.summary(title: nil, text: Self.marked("[00:00:05] [[Alex]]: Thanks for joining."))
        #expect(summary.count == 1)
        #expect(summary.excerpt.isEmpty)
    }

    @Test("A long sentence is cut around the match at word breaks")
    func longSentenceIsShortened() throws {
        let words = Array(repeating: "planning", count: 30).joined(separator: " ")
        let text = Self.marked(words + " then the [[beta]] ships " + words + ".")
        let excerpt = GlobalSearchMatchText.summary(title: nil, text: text).excerpt
        #expect(excerpt.hasPrefix("… "))
        #expect(excerpt.hasSuffix("planning …"))
        #expect(excerpt.contains("beta ships planning"))
        #expect(excerpt.count <= 185)
    }

    @Test("An excerpt window keeps a hit deep in a long text visible and leaves a no-match text whole")
    func excerptWindowCentresOnTheHit() {
        let before = Array(repeating: "context", count: 60).joined(separator: " ")
        let after = Array(repeating: "detail", count: 60).joined(separator: " ")
        let text = before + " ships the Beta on Friday " + after
        let window = GlobalSearchMatchText.excerptWindow(text, terms: ["beta"])
        #expect(window.hasPrefix("… "))
        #expect(window.hasSuffix(" …"))
        #expect(window.lowercased().contains("beta"))
        #expect(window.count < text.count)
        #expect(GlobalSearchMatchText.excerptWindow("No match here", terms: ["beta"]) == "No match here")
        #expect(GlobalSearchMatchText.excerptWindow("Ship the beta", terms: []) == "Ship the beta")
    }

    @Test("Plain text is marked case and diacritic insensitively")
    func marking() {
        let marked = GlobalSearchMatchText.marked("Café notes, CAFE plan, cafeteria", terms: ["cafe"])
        #expect(GlobalSearchMatchText.markCount(marked) == 3)
        #expect(GlobalSearchMatchText.marked("nothing here", terms: ["cafe"]) == "nothing here")
    }

    @Test("A fast snippet leaves out the lines that list people")
    func snippetWithoutListLines() {
        #expect(GlobalSearchMatchText.withoutListLines("Alex owns the budget.\nAttendees: Alex Stone, Sam") == "Alex owns the budget.")
        #expect(GlobalSearchMatchText.withoutListLines("alex@example.test, sam@example.test") == "")
        #expect(GlobalSearchMatchText.withoutListLines("Ask Alex about it") == "Ask Alex about it")
    }

    // MARK: - Index

    private static func database() throws -> (url: URL, db: OpaquePointer?) {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("match-text-\(UUID())")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let url = root.appendingPathComponent("transcriber.db")
        var db: OpaquePointer?
        guard sqlite3_open(url.path, &db) == SQLITE_OK else { throw CocoaError(.fileWriteUnknown) }
        let schema = """
            CREATE TABLE dictations(id INTEGER PRIMARY KEY,timestamp TEXT,raw_text TEXT,source TEXT,target_app_name TEXT,target_app_bundle_id TEXT,deleted_at REAL);
            CREATE TABLE meetings(id INTEGER PRIMARY KEY,start_time TEXT,title TEXT,raw_transcript TEXT,manual_notes TEXT,formatted_notes TEXT,deleted_at REAL);
            CREATE TABLE meeting_participants(meeting_id INTEGER,participant_identifier TEXT,display_name TEXT,email_address TEXT,is_suppressed INTEGER NOT NULL DEFAULT 0);
            INSERT INTO meetings VALUES(1,'2026-11-01T10:00:00Z','Alex sync',
                '[00:00:05] You: Ask Alex about it.' || char(10) || '[00:00:09] Speaker 1: Alex said yes, Alex will send it.','',
                'Alex owns the budget. The team agreed.',NULL);
            INSERT INTO meeting_participants VALUES(1,'contact:1','Alex Stone','alex@example.test',0);
            INSERT INTO meeting_participants VALUES(1,'contact:2','Sam Ortega',NULL,0);
            INSERT INTO meetings VALUES(2,'2026-11-02T10:00:00Z','Planning','Nothing to see.','','',NULL);
            INSERT INTO meeting_participants VALUES(2,'contact:1','Alex Stone','alex@example.test',0);
            INSERT INTO dictations VALUES(7,'2026-11-03T10:00:00Z','Tell Alex the alex draft is ready','dictation','Notes','com.example.notes',NULL);
            """
        guard sqlite3_exec(db, schema, nil, nil, nil) == SQLITE_OK else { throw CocoaError(.fileWriteUnknown) }
        return (url, db)
    }

    @Test("One index read counts every match a search makes and picks the sentence")
    func indexSummaries() throws {
        let (url, db) = try Self.database()
        defer { sqlite3_close(db); try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let index = try GlobalSearchIndex(databaseURL: url)
        let summaries = try index.matchSummaries(text: "alex", resultIDs: ["meeting:1", "meeting:2", "dictation:7", "meeting:99"])
        // Title once, transcript three times, notes once; the attendee line does not count.
        #expect(summaries["meeting:1"] == GlobalSearchMatchSummary(count: 5, excerpt: "Alex owns the budget."))
        // A meeting that has the name only in its attendee list counts nothing and shows no sentence.
        #expect(summaries["meeting:2"] == GlobalSearchMatchSummary(count: 0, excerpt: ""))
        // A dictation's title is the start of its text, so only the text counts.
        #expect(summaries["dictation:7"]?.count == 2)
        #expect(summaries["meeting:99"] == nil)
        #expect(try index.matchSummaries(text: "  ", resultIDs: ["meeting:1"]).isEmpty)
    }

    @Test("A search page returns before its counts, and the count pass adds the count and sentence")
    func serviceAddsCounts() throws {
        let (url, db) = try Self.database()
        defer { sqlite3_close(db); try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let service = try GlobalSearchService(databaseURL: url)
        let page = try service.searchResponse(.init(text: "alex", kinds: [.meeting, .dictation])).results
        #expect(!page.isEmpty)
        #expect(page.allSatisfy { $0.matchCount == nil })
        let results = try service.summarized(page, text: "alex")
        #expect(results.map(\.id) == page.map(\.id))
        let byID = Dictionary(uniqueKeysWithValues: results.map { ($0.id, $0) })
        #expect(byID["meeting:1"]?.matchCount == 5)
        #expect(byID["meeting:1"]?.excerpt == "Alex owns the budget.")
        #expect(byID["meeting:2"]?.matchCount == 0)
        #expect(byID["dictation:7"]?.matchCount == 2)
    }

    /// Times one search with counts over a large library. Runs only when TRANSCRIBER_SEARCH_BENCH is
    /// set, so the gate never depends on the speed of the machine it runs on.
    @Test("Counting stays within one read for a page of long transcripts",
          .enabled(if: ProcessInfo.processInfo.environment["TRANSCRIBER_SEARCH_BENCH"] != nil))
    func countingCost() throws {
        let (url, db) = try Self.database()
        defer { sqlite3_close(db); try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let line = "[00:00:05] Speaker 1: Alex walked through the plan and the open questions for the launch."
        let transcript = Array(repeating: line, count: 600).joined(separator: "\n")
        let insert = "INSERT INTO meetings SELECT 100+value,'2026-10-01T10:00:00Z','Weekly '||value,?,'','',NULL FROM generate_series(1,200)"
        var statement: OpaquePointer?
        if sqlite3_prepare_v2(db, insert, -1, &statement, nil) != SQLITE_OK {
            let fallback = "WITH RECURSIVE n(i) AS (VALUES(1) UNION ALL SELECT i+1 FROM n WHERE i<200) INSERT INTO meetings SELECT 100+i,'2026-10-01T10:00:00Z','Weekly '||i,?,'','',NULL FROM n"
            #expect(sqlite3_prepare_v2(db, fallback, -1, &statement, nil) == SQLITE_OK)
        }
        sqlite3_bind_text(statement, 1, transcript, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
        #expect(sqlite3_step(statement) == SQLITE_DONE)
        sqlite3_finalize(statement)
        let service = try GlobalSearchService(databaseURL: url)
        _ = try service.searchResponse(.init(text: "warmup", kinds: [.meeting]))
        let clock = ContinuousClock()
        let ids = try service.searchResponse(.init(text: "alex", kinds: [.meeting], limit: 100)).results.map(\.id)
        let index = try GlobalSearchIndex(databaseURL: url)
        var searching: Duration = .zero
        var counting: Duration = .zero
        for _ in 0..<5 {
            searching += clock.measure { _ = try? service.searchResponse(.init(text: "alex", kinds: [.meeting], limit: 100)) }
            counting += clock.measure { _ = try? index.matchSummaries(text: "alex", resultIDs: ids) }
        }
        let results = try service.summarized(service.searchResponse(.init(text: "alex", kinds: [.meeting], limit: 100)).results, text: "alex")
        #expect(results.count == 100)
        #expect(results.allSatisfy { $0.matchCount == 600 || $0.sourceID == "1" || $0.sourceID == "2" })
        print("SEARCH-BENCH 202 meetings, \(transcript.count) characters each, 100 results: the page shows after \(searching / 5), and the count pass adds \(counting / 5)")
    }
}
