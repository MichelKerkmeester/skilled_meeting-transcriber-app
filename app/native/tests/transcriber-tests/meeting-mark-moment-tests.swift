// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Mark Moment Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Testing
@testable import TranscriberApp

@Suite("Mark this moment")
struct MeetingMarkMomentTests {

    /// A fixed wall clock reading in the given zone, so the test never reads the current time.
    private func fixedDate(hour: Int, minute: Int, second: Int, timeZone: TimeZone) -> Date {
        var components = DateComponents()
        components.year = 2025
        components.month = 3
        components.day = 14
        components.hour = hour
        components.minute = minute
        components.second = second
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        guard let date = calendar.date(from: components) else {
            Issue.record("Could not build the fixed date")
            return Date(timeIntervalSince1970: 0)
        }
        return date
    }

    @Test("the prefix uses the transcript clock format")
    func prefixUsesClockFormat() {
        let utc = TimeZone(secondsFromGMT: 0) ?? .current
        let date = fixedDate(hour: 14, minute: 3, second: 20, timeZone: utc)

        #expect(MeetingMark.prefix(for: date, timeZone: utc) == "[14:03:20] ")
    }

    @Test("leading zeros are kept")
    func prefixKeepsLeadingZeros() {
        let utc = TimeZone(secondsFromGMT: 0) ?? .current
        let date = fixedDate(hour: 9, minute: 5, second: 7, timeZone: utc)

        #expect(MeetingMark.prefix(for: date, timeZone: utc) == "[09:05:07] ")
    }

    @Test("the prefix is read in the given time zone")
    func prefixHonoursTimeZone() {
        let utc = TimeZone(secondsFromGMT: 0) ?? .current
        let ahead = TimeZone(secondsFromGMT: 2 * 60 * 60) ?? utc
        let date = fixedDate(hour: 14, minute: 3, second: 20, timeZone: utc)

        #expect(MeetingMark.prefix(for: date, timeZone: ahead) == "[16:03:20] ")
    }

    @Test("an empty document takes the prefix alone")
    func insertionAtEmptyText() {
        #expect(MeetingMark.insertion(prefix: "[14:03:20] ", textBeforeCursor: "") == "[14:03:20] ")
    }

    @Test("a line that already ended takes the prefix alone")
    func insertionAfterNewline() {
        #expect(MeetingMark.insertion(prefix: "[14:03:20] ", textBeforeCursor: "Agenda\n") == "[14:03:20] ")
    }

    /// The caller once put the text to insert in place of the notes, so every earlier note was gone.
    @Test("a mark without an editor on the page comes back with all of the notes", arguments: ["", "Agenda", "Agenda\nDecision\n"])
    @MainActor
    func markKeepsNotesWithoutEditor(notes: String) {
        let marked = NotesEditorHandle().addMark("[14:03:20] ", to: notes)
        #expect(marked == notes + (notes == "Agenda" ? "\n" : "") + "[14:03:20] ")
    }

    @Test("a mark in the editor keeps the notes, takes the caret and is one undo step")
    @MainActor
    func markInEditorIsOneUndoStep() {
        let session = NotesBlockEditorSession(markdown: "Agenda\nDecision\n", width: 720, hidesChapterLines: false)
        var saved: [String] = []
        session.onMarkdownChange = { saved.append($0) }
        let handle = NotesEditorHandle()
        handle.session = session
        let textView = session.controller.textView
        // The caret stands inside the notes, where the mark may not go.
        textView.setSelectedRange(NSRange(location: 6, length: 0))
        textView.insertText("!", replacementRange: textView.selectedRange())
        #expect(handle.addMark("[14:03:20] ", to: "Agenda!\nDecision\n") == nil)
        #expect(saved.last == "Agenda!\nDecision\n[14:03:20] \n")
        #expect(textView.selectedRange() == NSRange(location: textView.string.utf16.count, length: 0))
        textView.insertText("B", replacementRange: textView.selectedRange())
        #expect(saved.last == "Agenda!\nDecision\n[14:03:20] B\n")
        session.controller.undo()
        #expect(saved.last == "Agenda!\nDecision\n[14:03:20] \n")
        session.controller.undo()
        #expect(saved.last == "Agenda!\nDecision\n")
    }

    /// These blocks keep a new line as their own text, so the mark once became part of them.
    @Test("a mark below a quote or code stands outside it, as one undo step", arguments: ["> Said\n", "```\nlet a = 1\n```\n"])
    @MainActor
    func markLeavesTheLastBlock(notes: String) {
        let session = NotesBlockEditorSession(markdown: notes, width: 720, hidesChapterLines: false)
        var saved: [String] = []
        session.onMarkdownChange = { saved.append($0) }
        let textView = session.controller.textView
        session.controller.addMark("[14:03:20] ")
        #expect(textView.selectedRange() == NSRange(location: textView.string.utf16.count, length: 0))
        textView.insertText("B", replacementRange: textView.selectedRange())
        #expect(saved.last == notes + "\n[14:03:20] B\n")
        session.controller.undo()
        session.controller.undo()
        #expect(saved.last == notes)
    }

    /// Without an editor on the page the letters after the mark went nowhere.
    @Test("the editor that opens for a mark takes the keyboard behind it, once")
    @MainActor
    func openedEditorTakesKeyboard() async throws {
        _ = NSApplication.shared
        let handle = NotesEditorHandle()
        let marked = try #require(handle.addMark("[14:03:20] ", to: ""))
        let session = NotesBlockEditorSession(markdown: marked, width: 720, hidesChapterLines: false)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 760, height: 500), styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        window.contentView = session.controller.scrollView
        let textView = session.controller.textView
        handle.show(session)
        #expect(!handle.hasNewMark)
        for _ in 0..<50 where window.firstResponder !== textView { try await Task.sleep(for: .milliseconds(10)) }
        #expect(window.firstResponder === textView)
        #expect(textView.selectedRange() == NSRange(location: textView.string.utf16.count, length: 0))
    }

    /// The keyboard comes one pass after the editor, and the note may have gone out of sight by then.
    @Test("an editor that gets the keyboard shows the note in its own order")
    @MainActor
    func keyboardBringsTheNoteIntoSight() async throws {
        _ = NSApplication.shared
        let handle = NotesEditorHandle()
        #expect(!handle.bringsKeyboard)
        let marked = try #require(handle.addMark("[14:03:20] ", to: "- [ ] Budget\n"))
        #expect(handle.bringsKeyboard)
        let session = NotesBlockEditorSession(markdown: marked, width: 720, hidesChapterLines: false)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 760, height: 500), styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        window.contentView = session.controller.scrollView
        handle.show(session)
        #expect(!handle.bringsKeyboard)
        session.showTasks(byOwner: true)
        let textView = session.controller.textView
        for _ in 0..<50 where window.firstResponder !== textView { try await Task.sleep(for: .milliseconds(10)) }
        #expect(window.firstResponder === textView)
        #expect(!session.grouped)
    }

    @Test("mid line the mark starts a new line")
    func insertionMidLine() {
        #expect(MeetingMark.insertion(prefix: "[14:03:20] ", textBeforeCursor: "Agenda") == "\n[14:03:20] ")
    }
}
