// ───────────────────────────────────────────────────────────────
// MODULE: Notes Template Layout Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The output layout is stored text a model follows, so the document editor must never change a
// byte of it by being opened or looked at, and an edit must change only what was edited.
import AppKit
import Foundation
import Testing
import TranscriberCore
@testable import TranscriberApp

@Suite("Template layout document")
@MainActor
struct NotesTemplateLayoutTests {

    nonisolated static let layouts: [String] = [
        "# {{title}}\n\nDate: {{date}}\nAttendees: {{attendees}}\n\n## Summary\n{{summary}}\n\n## Actions\n{{action_items}}\n\n## Decisions\n{{decisions}}\n",
        "Write {{{{summary}}}} as it stands, then {{summary}}\nAnd a closing }}}} pair",
        "```\n{{summary}}\n  indented code  \n```\nAfter the block",
        "| Owner | Due |\n| --- | --- |\n| {{attendees}} | {{date}} |\n",
        "- One\n  - Two {{action_items}}\n    - Three\n1. First\n2. Second\n- [ ] Task for {{title}}",
        "\n\n## Gaps\n\n\n\nText after blank lines\n\n\n",
        "Trailing spaces   \n{{summary}}   \n## Heading   \n",
        "Two_words and {{action_items}} and __these__ stay as typed",
        "Windows line\r\n{{summary}}\r\nLast\r\n",
        "> Quote {{date}}\n\n---\n\n<details>\n<summary>More</summary>\n{{decisions}}\n</details>",
        "Unknown {{owner}} and unclosed {{deci",
        "",
    ]

    private static func layoutSession(_ text: String, isReadOnly: Bool = false,
                                      published: @escaping (String) -> Void = { _ in }) -> NotesBlockEditorSession {
        let session = NotesBlockEditorSession(markdown: text, width: 640, hidesChapterLines: false)
        session.editAsLayout(NotesLayoutDocument(isReadOnly: isReadOnly, emptyHint: "Empty"))
        let former = session.controller.onMarkdownChange
        session.controller.onMarkdownChange = { markdown in
            former?(markdown)
            published(markdown)
        }
        return session
    }

    /// A window of its own that holds the editor, so keys reach it as they do on screen.
    private static func window(holding session: NotesBlockEditorSession) -> NSWindow {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 640, height: 480), styleMask: [.borderless],
                              backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        window.contentView = session.controller.scrollView
        window.makeFirstResponder(session.controller.textView)
        return window
    }

    private static func key(_ characters: String, _ code: UInt16, in view: NSTextView) throws {
        view.keyDown(with: try #require(NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0,
            windowNumber: view.window?.windowNumber ?? 0, context: nil, characters: characters,
            charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code)))
    }

    @Test("Opening, restyling and selecting a layout publishes nothing and keeps every byte", arguments: layouts)
    func openingKeepsEveryByte(layout: String) {
        #expect(TemplateLayoutText.canEditAsDocument(layout))
        var published: [String] = []
        let session = Self.layoutSession(layout) { published.append($0) }
        let controller = session.controller
        controller.applyStylesPreservingSelection()
        controller.textView.selectAll(nil)
        controller.setWidth(480)
        controller.takeRemainingText()
        #expect(controller.markdown.utf8.elementsEqual(layout.utf8))
        #expect(published.isEmpty)
    }

    @Test("Every shipped starter opens as a document and is stored back byte for byte")
    func startersRoundTrip() {
        let skeletons = MeetingTemplates.builtIns.compactMap(\.skeleton).filter { !$0.isEmpty }
            + [MeetingTemplatesPageLogic.starterSkeleton()]
        for skeleton in skeletons {
            #expect(TemplateLayoutText.canEditAsDocument(skeleton), "\(skeleton)")
            let session = Self.layoutSession(skeleton)
            #expect(session.controller.markdown.utf8.elementsEqual(skeleton.utf8), "\(skeleton)")
        }
    }

    @Test("A text the editor would rewrite is not opened as a document")
    func unreadableTextStaysText() {
        #expect(!TemplateLayoutText.canEditAsDocument("Old line\rendings\r"))
        #expect(!TemplateLayoutText.canEditAsDocument("Mixed\r\nline\nendings"))
        #expect(!TemplateLayoutText.canEditAsDocument("A null\0 character"))
    }

    @Test("Typing on one line changes that line and no other byte")
    func anEditChangesOnlyItsLine() {
        let layout = "# {{title}}\n\n- One   \n  - Two {{action_items}}\n\n| A | B |\n| - | - |\n\nLast_line {{summary}}\n"
        let session = Self.layoutSession(layout)
        let view = session.controller.textView
        let place = (view.string as NSString).range(of: "Last_line")
        view.insertText(" edited", replacementRange: NSRange(location: NSMaxRange(place), length: 0))
        #expect(session.controller.markdown == layout.replacingOccurrences(of: "Last_line", with: "Last_line edited"))
    }

    @Test("An edit in each kind of line changes only its words, with either line ending",
          arguments: ["Summary", "said", "first", "send", "numbered", "value", "text", "togglebody",
                      "link", "html", "Owner"], [("\n", false), ("\n", true), ("\r\n", false), ("\r\n", true)])
    func eachKindOfLineKeepsTheRest(word: String, ending: (line: String, final: Bool)) {
        let (lineEnding, finalNewline) = ending
        // Heading, quote, bullet, task, numbered list, code, table, toggle, link, raw HTML, a
        // divider and a paragraph with a chip, so every kind of line is edited once, with and
        // without a final newline. The parser models no front matter: a dash line reads as a
        // divider and keeps its bytes.
        let lines = [
            "## Summary 🎯", "", "> said", "", "- first", "- [ ] send", "1. numbered", "",
            "```", "value", "```", "",
            "| Cell | Due |", "| --- | --- |", "| text | day |", "",
            "<details>", "<summary>More</summary>", "", "togglebody", "</details>", "",
            "[link](https://example.com)", "",
            "<div>html</div>", "",
            "---", "",
            "Owner {{date}}",
        ]
        let layout = lines.joined(separator: lineEnding) + (finalNewline ? lineEnding : "")
        let session = Self.layoutSession(layout)
        let view = session.controller.textView
        let place = (view.string as NSString).range(of: word)
        view.insertText(" more", replacementRange: NSRange(location: NSMaxRange(place), length: 0))
        // Words typed right behind a link stay out of it, or a line that ends in a link could
        // never go on as plain text.
        let edited = word == "link" ? "[link](https://example.com)" : word
        #expect(session.controller.markdown.utf8.elementsEqual(
            layout.replacingOccurrences(of: edited, with: edited + " more").utf8))
    }

    @Test("The insert menu writes over a typed slash, fills an empty item and else starts a line below")
    func insertMenuWritesPlaceholders() throws {
        let typed = Self.layoutSession("Owner /act")
        typed.controller.textView.setSelectedRange(NSRange(location: 10, length: 0))
        let first = try #require(typed.controller.document.blocks.first?.id)
        typed.insertSlashPlaceholder(.action_items, in: first, typed: true, letters: "act")
        #expect(typed.controller.markdown == "Owner {{action_items}}")

        let below = Self.layoutSession("Owner")
        below.insertSlashPlaceholder(.date, in: try #require(below.controller.document.blocks.first?.id),
                                     typed: false, letters: "")
        #expect(below.controller.markdown.components(separatedBy: "\n").filter { !$0.isEmpty }
            == ["Owner", "{{date}}"])
        below.controller.undo()
        #expect(below.controller.markdown == "Owner")

        let empty = Self.layoutSession("## Head\n\n- ")
        empty.insertSlashPlaceholder(.date, in: try #require(empty.controller.document.blocks.last?.id),
                                     typed: false, letters: "")
        #expect(empty.controller.markdown == "## Head\n\n- {{date}}")
    }

    @Test("Chips stand on exactly the placeholders that are filled")
    func chipsStandOnPlaceholders() {
        let session = Self.layoutSession("{{summary}} {{owner}} {{action_items}}")
        #expect(session.controller.chipRanges
            == [NSRange(location: 0, length: 11), NSRange(location: 22, length: 16)])
    }

    @Test("A chosen placeholder is stored as written, underscores included, and Undo takes it out")
    func placeholderInsertsAsWritten() {
        for placeholder in MeetingTemplatePlaceholder.allCases {
            let session = Self.layoutSession("Owner: ")
            let view = session.controller.textView
            session.controller.takeKeyboard(at: NSRange(location: view.string.utf16.count, length: 0))
            session.insertPlaceholder(placeholder)
            #expect(session.controller.markdown == "Owner: \(placeholder.token)")
            session.controller.undo()
            #expect(session.controller.markdown == "Owner: ")
        }
    }

    @Test("With no caret set a placeholder goes on a line of its own, and Undo takes only that")
    func placeholderWithoutACaretStartsALine() {
        let session = Self.layoutSession("## Summary")
        session.insertPlaceholder(.summary)
        let lines = session.controller.markdown.components(separatedBy: "\n").filter { !$0.isEmpty }
        #expect(lines == ["## Summary", "{{summary}}"])
        session.controller.undo()
        #expect(session.controller.markdown == "## Summary")
        let empty = Self.layoutSession("")
        empty.insertPlaceholder(.date)
        #expect(empty.controller.markdown == "{{date}}")
    }

    @Test("A chip covers the written placeholder, and a broken pair of braces has none")
    func tokensReadLineByLine() {
        let text = "{{summary}} {{owner}} {{{{date}}}}\n{{deci\n}} {{action_items}}"
        let tokens = TemplateLayoutText.tokens(in: text)
        let written = tokens.map { (text as NSString).substring(with: $0.range) }
        #expect(written == ["{{summary}}", "{{owner}}", "{{deci", "{{action_items}}"])
        #expect(tokens.map(\.placeholder) == [.summary, nil, nil, .action_items])
    }

    @Test("The caret steps over a chip, and a selection takes it whole")
    func caretStepsOverChips() {
        let chip = NSRange(location: 2, length: 11)
        func snapped(_ new: NSRange, from old: NSRange) -> NSRange {
            TemplateLayoutText.snapped(new, from: old, around: [chip])
        }
        let zero = NSRange(location: 2, length: 0), end = NSRange(location: 13, length: 0)
        #expect(snapped(NSRange(location: 3, length: 0), from: zero) == end)
        #expect(snapped(NSRange(location: 12, length: 0), from: end) == zero)
        #expect(snapped(NSRange(location: 4, length: 0), from: NSRange(location: 20, length: 0)) == zero)
        #expect(snapped(NSRange(location: 0, length: 4), from: NSRange(location: 0, length: 2))
            == NSRange(location: 0, length: 13))
        #expect(snapped(NSRange(location: 1, length: 0), from: zero) == NSRange(location: 1, length: 0))
    }

    @Test("A Delete key beside a chip takes the whole placeholder, as one Undo step", arguments: [false, true])
    func deleteTakesTheWholeChip(forward: Bool) throws {
        let session = Self.layoutSession("A {{summary}} B")
        let window = Self.window(holding: session)
        defer { window.close() }
        let view = session.controller.textView
        view.setSelectedRange(NSRange(location: forward ? 2 : 13, length: 0))
        try Self.key(forward ? "\u{F728}" : "\u{7f}", forward ? 117 : 51, in: view)
        #expect(session.controller.markdown == "A  B")
        session.controller.undo()
        #expect(session.controller.markdown == "A {{summary}} B")
    }

    @Test("Typing braces key by key makes a chip and stores what was typed")
    func typedBracesBecomeAChip() throws {
        let session = Self.layoutSession("A ")
        let window = Self.window(holding: session)
        defer { window.close() }
        let view = session.controller.textView
        view.setSelectedRange(NSRange(location: 2, length: 0))
        for character in "{{date}}" { try Self.key(String(character), 0, in: view) }
        #expect(session.controller.markdown == "A {{date}}")
        #expect(session.controller.chipRanges == [NSRange(location: 2, length: 8)])
    }

    @Test("Copy and cut give the stored Markdown, with its marks and blank lines")
    func copyAndCutKeepTheStoredText() {
        let layout = "## Summary\n\n{{summary}}\n\n- One\n- Two"
        let session = Self.layoutSession(layout)
        let window = Self.window(holding: session)
        defer { window.close() }
        let view = session.controller.textView
        view.clipboard = NSPasteboard.withUniqueName()
        view.selectAll(nil)
        view.copy(nil)
        #expect(view.clipboard.string(forType: .string) == layout)
        view.setSelectedRange((view.string as NSString).range(of: "Summary"))
        view.copy(nil)
        #expect(view.clipboard.string(forType: .string) == "## Summary")
        view.setSelectedRange((view.string as NSString).range(of: "Summ"))
        view.copy(nil)
        #expect(view.clipboard.string(forType: .string) == "Summ")

        // A whole heading cut takes its marker and the separator after it, so no empty heading
        // and no blank line are left behind, and Undo brings every byte back.
        let heading = Self.layoutSession("## Summary\n\n{{summary}}")
        let headingWindow = Self.window(holding: heading)
        defer { headingWindow.close() }
        let headingView = heading.controller.textView
        headingView.clipboard = NSPasteboard.withUniqueName()
        headingView.setSelectedRange((headingView.string as NSString).range(of: "Summary"))
        headingView.cut(nil)
        #expect(headingView.clipboard.string(forType: .string) == "## Summary")
        #expect(heading.controller.markdown == "{{summary}}")
        heading.controller.undo()
        #expect(heading.controller.markdown == "## Summary\n\n{{summary}}")

        // A whole paragraph of chips cut as the last block takes the separator before it.
        let chips = Self.layoutSession("## Summary\n\n{{summary}}")
        let chipsWindow = Self.window(holding: chips)
        defer { chipsWindow.close() }
        let chipsView = chips.controller.textView
        chipsView.clipboard = NSPasteboard.withUniqueName()
        chipsView.setSelectedRange((chipsView.string as NSString).range(of: "{{summary}}"))
        chipsView.cut(nil)
        #expect(chipsView.clipboard.string(forType: .string) == "{{summary}}")
        #expect(chips.controller.markdown == "## Summary")
        chips.controller.undo()
        #expect(chips.controller.markdown == "## Summary\n\n{{summary}}")

        // A cut of the whole page clears the blank lines around the text too, byte for byte.
        let outer = Self.layoutSession("\n\nOwner: {{date}}\n")
        let outerWindow = Self.window(holding: outer)
        defer { outerWindow.close() }
        let outerView = outer.controller.textView
        outerView.clipboard = NSPasteboard.withUniqueName()
        outerView.selectAll(nil)
        outerView.cut(nil)
        #expect(outerView.clipboard.string(forType: .string) == "\n\nOwner: {{date}}\n")
        #expect(outer.controller.markdown == "")
        outer.controller.undo()
        #expect(outer.controller.markdown == "\n\nOwner: {{date}}\n")

        // A selection that ends inside a block keeps the rendered deletion of its words alone.
        let partial = Self.layoutSession("## Summary\n\n{{summary}}")
        let partialWindow = Self.window(holding: partial)
        defer { partialWindow.close() }
        let partialView = partial.controller.textView
        partialView.clipboard = NSPasteboard.withUniqueName()
        partialView.setSelectedRange((partialView.string as NSString).range(of: "Summ"))
        partialView.cut(nil)
        #expect(partialView.clipboard.string(forType: .string) == "Summ")
        // The cut takes the four characters it copies, so the drawn word keeps its last three.
        #expect(partial.controller.markdown == "## ary\n\n{{summary}}")
        partial.controller.undo()
        #expect(partial.controller.markdown == "## Summary\n\n{{summary}}")

        view.selectAll(nil)
        view.cut(nil)
        #expect(view.clipboard.string(forType: .string) == layout)
        #expect(session.controller.markdown == "")
        session.controller.undo()
        #expect(session.controller.markdown == layout)
    }

    @Test("Pasted lines are stored as written, with one kind of line ending")
    func pasteStoresWhatWasCopied() {
        let session = Self.layoutSession("Start")
        let window = Self.window(holding: session)
        defer { window.close() }
        let view = session.controller.textView
        view.clipboard = NSPasteboard.withUniqueName()
        view.clipboard.clearContents()
        view.clipboard.setString("\r\n## Next_step\r\n{{action_items}}", forType: .string)
        view.setSelectedRange(NSRange(location: 5, length: 0))
        view.paste(nil)
        let stored = session.controller.markdown
        #expect(!stored.contains("\r"))
        #expect(stored.components(separatedBy: "\n").filter { !$0.isEmpty }
            == ["Start", "## Next_step", "{{action_items}}"])

        let windows = Self.layoutSession("One\r\n\r\nTwo")
        let other = windows.controller.textView
        other.clipboard = view.clipboard
        other.setSelectedRange(NSRange(location: other.string.utf16.count, length: 0))
        other.paste(nil)
        #expect(!windows.controller.markdown.replacingOccurrences(of: "\r\n", with: "").contains("\n"))
        #expect(windows.controller.markdown.contains("{{action_items}}"))
    }

    @Test("A starter's document takes no key, cut or paste")
    func readOnlyStaysUnchanged() throws {
        let layout = "## Summary\n{{summary}}"
        var published: [String] = []
        let session = Self.layoutSession(layout, isReadOnly: true) { published.append($0) }
        let window = Self.window(holding: session)
        defer { window.close() }
        let view = session.controller.textView
        view.clipboard = NSPasteboard.withUniqueName()
        view.setSelectedRange(NSRange(location: 0, length: 0))
        try Self.key("x", 7, in: view)
        try Self.key("\u{7f}", 51, in: view)
        view.selectAll(nil)
        view.cut(nil)
        view.clipboard.clearContents()
        view.clipboard.setString("Pasted", forType: .string)
        view.paste(nil)
        #expect(view.onMark == nil)
        #expect(!view.isEditable)
        #expect(session.controller.markdown == layout)
        #expect(published.isEmpty)
    }

    @Test("Remove line and a layout made from headings are steps Undo takes back and Redo brings again")
    func pageWritesCanBeUndone() {
        let layout = "{{owner}}\nOwner: {{date}}  "
        var published: [String] = []
        let session = Self.layoutSession(layout) { published.append($0) }
        session.replaceLayout(with: "Owner: {{date}}  ")
        #expect(published.last == "Owner: {{date}}  ")
        #expect(session.document.serialized() == "Owner: {{date}}  ")
        session.controller.undo()
        #expect(published.last == layout)
        #expect(session.controller.textView.selectedRange().location == 0)
        session.controller.redo()
        #expect(published.last == "Owner: {{date}}  ")
    }

    @Test("A replaced layout never leaves the caret inside a chip")
    func replacedLayoutKeepsTheCaretOutOfChips() {
        let session = Self.layoutSession("{{owner}}\nOwner: {{date}}")
        let view = session.controller.textView
        view.setSelectedRange(NSRange(location: 9, length: 0))
        session.replaceLayout(with: "Owner: {{date}}")
        session.insertPlaceholder(.summary)
        let lines = session.controller.markdown.components(separatedBy: "\n").filter { !$0.isEmpty }
        #expect(lines == ["Owner: {{date}}", "{{summary}}"])

        let kept = Self.layoutSession("{{owner}}\nOwner: {{date}}")
        kept.controller.textView.setSelectedRange(NSRange(location: 17, length: 0))
        kept.replaceLayout(with: "Owner: {{date}}")
        #expect(kept.controller.textView.selectedRange() == NSRange(location: 7, length: 0))
    }

    @Test("Typing after a save never joins the step before it")
    func saveEndsTheTypingRun() {
        let session = Self.layoutSession("Owner ")
        let view = session.controller.textView
        view.setSelectedRange(NSRange(location: 5, length: 0))
        view.insertText("A", replacementRange: view.selectedRange())
        session.adoptSavedLayout("OwnerA")
        view.insertText("B", replacementRange: view.selectedRange())
        #expect(session.controller.markdown == "OwnerAB")
        session.controller.undo()
        #expect(session.controller.markdown == "OwnerA")
    }

    @Test("Go to error opens a table and selects the broken placeholder, and the drawn form marks it")
    func errorInADrawnBlockIsReached() async throws {
        let layout = "Intro\n\n| Owner |\n| --- |\n| {{owner}} {{date}} |"
        let session = Self.layoutSession(layout)
        let window = Self.window(holding: session)
        defer { window.close() }
        let controller = session.controller
        let table = try #require(controller.document.blocks.first { NotesEditorLayout.isDrawn($0) })
        #expect(controller.drawnBlockIDs.contains(table.id))
        controller.selectFirstBrokenPlaceholder()
        let view = controller.textView
        #expect((view.string as NSString).substring(with: view.selectedRange()) == "{{owner}}")
        #expect(session.controller.markdown == layout)
        // The selection change opens the drawn table, so its source stands in sight and the
        // broken token carries the destructive mark in the text itself.
        for _ in 0..<5 { try? await Task.sleep(for: .milliseconds(20)) }
        #expect(!controller.drawnBlockIDs.contains(table.id))
        #expect(controller.blockID(at: view.selectedRange().location) == table.id)
        let token = (view.string as NSString).range(of: "{{owner}}")
        let storage = try #require(view.textStorage)
        #expect(storage.attribute(.foregroundColor, at: token.location, effectiveRange: nil) as? NSColor
            == NSColor(TranscriberTheme.destructiveText))
        #expect(storage.attribute(.notesTemplateBroken, at: token.location, effectiveRange: nil) != nil)
        // The drawn form marks the broken token with its destructive colors as well.
        let drawn = TemplateLayoutText.chipped(AttributedString("{{owner}} {{action_items}}"))
        #expect(String(drawn.characters) == "{{owner}} \u{00A0}Action items\u{00A0}")
        let broken = drawn.characters.startIndex..<drawn.characters.index(drawn.characters.startIndex, offsetBy: 9)
        #expect(drawn[broken].foregroundColor == TranscriberTheme.destructiveText)
        #expect(drawn[broken].backgroundColor != nil)
    }

    @Test("A diagnostic without a broken token still moves the caret to the place it counts")
    func diagnosticWithoutATokenMovesTheCaret() async throws {
        let session = Self.layoutSession("Intro\n\nOwner: {{date}}\nDone")
        let window = Self.window(holding: session)
        defer { window.close() }
        let view = session.controller.textView
        view.setSelectedRange(NSRange(location: view.string.utf16.count, length: 0))
        // No broken pair of braces exists, so the fallback range alone moves the caret there.
        session.controller.selectFirstBrokenPlaceholder(fallback: NSRange(location: 7, length: 0))
        #expect(view.selectedRange() == NSRange(location: 7, length: 0))
        #expect(window.firstResponder === view)
        for _ in 0..<5 { try? await Task.sleep(for: .milliseconds(20)) }
        #expect(session.controller.markdown == "Intro\n\nOwner: {{date}}\nDone")
    }

    @Test("A saved layout that lost its blank lines keeps the caret on its character")
    func savedLayoutKeepsTheCaret() {
        let session = Self.layoutSession("\n\nOwner: {{date}}\n")
        let view = session.controller.textView
        let before = (view.string as NSString).range(of: "Owner:")
        view.setSelectedRange(NSRange(location: NSMaxRange(before), length: 0))
        session.adoptSavedLayout("Owner: {{date}}")
        #expect(session.controller.markdown == "Owner: {{date}}")
        #expect(view.selectedRange().location == NSMaxRange((view.string as NSString).range(of: "Owner:")))
    }

    // Guards a band that covered one row of a wrapped line, so the broken words stood outside it.
    @Test("The band of a broken line covers every row the line wraps over, once for each line")
    func brokenLineBandCoversTheWholeLine() throws {
        let long = String(repeating: "words ", count: 40)
        let session = Self.layoutSession("Intro\n\n\(long){{owner}} {{mood}}\n\nDone")
        let window = Self.window(holding: session)
        defer { window.close() }
        let controller = session.controller
        _ = controller.documentHeight
        let frames = controller.brokenLineFrames
        #expect(frames.count == 1)
        let band = try #require(frames.first)
        let token = (controller.textView.string as NSString).range(of: "{{owner}}")
        let row = try #require(controller.frame(of: NSRange(location: token.location, length: 1)))
        let firstRow = try #require(controller.frame(of: (controller.textView.string as NSString).range(of: "words")))
        #expect(band.minY <= firstRow.minY + 0.5)
        #expect(band.maxY >= row.maxY - 0.5)
        #expect(band.height > firstRow.height * 1.5)
    }

    @Test("The insert menu offers the placeholders by name and no meeting rows")
    func insertMenuOffersPlaceholders() {
        let rows = TemplateLayoutText.slashColumns(query: "").flatMap { $0 }.flatMap(\.actions)
        for placeholder in MeetingTemplatePlaceholder.allCases {
            let row = rows.first { TemplateLayoutText.placeholder(forSlashID: $0.id) == placeholder }
            #expect(row?.title == placeholder.readableName)
        }
        #expect(!TemplateLayoutText.slashColumns(query: "").flatMap { $0 }.contains { $0.id == "slash.meeting" })
        let found = TemplateLayoutText.slashColumns(query: "action_items").flatMap { $0 }.flatMap(\.actions)
        #expect(found.contains { TemplateLayoutText.placeholder(forSlashID: $0.id) == .action_items })
    }
}
