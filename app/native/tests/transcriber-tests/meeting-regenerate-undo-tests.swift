// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Regenerate Undo Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Testing
@testable import TranscriberApp

@Suite("Regenerate undo")
struct MeetingRegenerateUndoTests {

    @Test("Captured notes come back for the same meeting")
    func restoresCapturedNotes() {
        var undo = MeetingRegenerateUndo()
        undo.capture(meetingID: 1, notes: "old")
        #expect(undo.restorableNotes(for: 1, currentNotes: "new") == "old")
    }

    @Test("Notes of another meeting are not offered")
    func ignoresOtherMeetings() {
        var undo = MeetingRegenerateUndo()
        undo.capture(meetingID: 1, notes: "old")
        #expect(undo.restorableNotes(for: 2, currentNotes: "new") == nil)
    }

    @Test("Nothing is offered when the notes did not change")
    func skipsUnchangedNotes() {
        var undo = MeetingRegenerateUndo()
        undo.capture(meetingID: 1, notes: "old")
        #expect(undo.restorableNotes(for: 1, currentNotes: "old") == nil)
    }

    @Test("Blank notes leave nothing to restore")
    func skipsBlankNotes() {
        var undo = MeetingRegenerateUndo()
        undo.capture(meetingID: 1, notes: "   ")
        #expect(undo.restorableNotes(for: 1, currentNotes: "new") == nil)
    }

    @Test("A second capture replaces the first")
    func replacesEarlierNotes() {
        var undo = MeetingRegenerateUndo()
        undo.capture(meetingID: 1, notes: "old")
        undo.capture(meetingID: 1, notes: "newer")
        #expect(undo.restorableNotes(for: 1, currentNotes: "newest") == "newer")
    }

    /// A resumed meeting and a regenerated one can both have earlier notes at the same time.
    @Test("Each meeting keeps its own earlier notes")
    func keepsEveryMeetingApart() {
        var undo = MeetingRegenerateUndo()
        undo.capture(meetingID: 1, notes: "first")
        undo.capture(meetingID: 2, notes: "second")
        #expect(undo.restorableNotes(for: 1, currentNotes: "new") == "first")
        undo.clear(meetingID: 1)
        #expect(undo.restorableNotes(for: 1, currentNotes: "new") == nil)
        #expect(undo.restorableNotes(for: 2, currentNotes: "new") == "second")
    }

    @Test("A summary nobody touched does not push edited notes out")
    func untouchedSummaryLeavesTheEdit() {
        var undo = MeetingRegenerateUndo()
        undo.capture(meetingID: 1, notes: "edited")
        undo.noteGenerated(meetingID: 1, notes: "first summary")
        undo.capture(meetingID: 1, notes: "first summary")
        undo.noteGenerated(meetingID: 1, notes: "second summary")
        #expect(undo.restorableNotes(for: 1, currentNotes: "second summary") == "edited")
        // Without an edit the summary before the last one is what comes back.
        undo.noteGenerated(meetingID: 2, notes: "first summary")
        undo.capture(meetingID: 2, notes: "first summary")
        undo.noteGenerated(meetingID: 2, notes: "second summary")
        undo.capture(meetingID: 2, notes: "second summary")
        #expect(undo.restorableNotes(for: 2, currentNotes: "third summary") == "second summary")
    }

    @Test("Restore walks through every edited version and back to the start")
    func restoreReachesEveryEdit() {
        var undo = MeetingRegenerateUndo()
        undo.capture(meetingID: 1, notes: "first edit")
        undo.noteGenerated(meetingID: 1, notes: "summary")
        undo.capture(meetingID: 1, notes: "second edit")
        undo.noteGenerated(meetingID: 1, notes: "new summary")
        var shown = "new summary"
        var seen: [String] = []
        for _ in 0..<3 {
            shown = undo.restore(meetingID: 1, currentNotes: shown) ?? ""
            seen.append(shown)
        }
        #expect(seen == ["second edit", "first edit", "new summary"])
    }

    @Test("Clearing leaves nothing to restore")
    func clearDropsNotes() {
        var undo = MeetingRegenerateUndo()
        undo.capture(meetingID: 1, notes: "old")
        undo.clear()
        #expect(undo.restorableNotes(for: 1, currentNotes: "new") == nil)
    }
}
