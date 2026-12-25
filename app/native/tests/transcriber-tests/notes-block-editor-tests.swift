// ───────────────────────────────────────────────────────────────
// MODULE: Notes Block Editor Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import TranscriberCore
import SwiftUI
import Testing
@testable import TranscriberApp

@Suite("Notes block editor")
@MainActor
struct NotesBlockEditorTests {
    @Test("Divider markers survive display and Markdown copy", arguments: ["***", "---", "___"])
    func dividerRoundTrip(marker: String) {
        let source = "Before\n" + marker + "\nAfter\n"
        let document = NotesBlockDocument.parse(source)
        #expect(document.blocks.contains { $0.kind == .divider && $0.displayText == marker })
        #expect(document.serialized() == source)
    }

    @Test("A marker run of three or more after a text line loads as a divider, never a setext underline",
          arguments: ["---", "----", "-----", "***", "____"])
    func dividerRunAfterTextLineLoadsAsDivider(marker: String) {
        let source = "Some heading text\n" + marker + "\nAfter\n"
        let document = NotesBlockDocument.parse(source)
        #expect(document.blocks.map(\.kind) == [.paragraph, .divider, .paragraph])
        #expect(document.blocks.contains { $0.kind == .divider && $0.displayText == marker })
        #expect(!document.blocks.contains { $0.kind == .opaque(.setextHeading) })
        #expect(document.serialized() == source)
    }

    @Test("One and two character underlines and equals runs still load as setext headings", arguments: ["-", "--", "=", "=="])
    func shortUnderlinesStaySetext(underline: String) {
        let document = NotesBlockDocument.parse("Heading text\n" + underline + "\n")
        #expect(document.blocks.contains { $0.kind == .opaque(.setextHeading) })
    }

    @Test("A pasted marker run of three or more becomes a divider and copy keeps its characters",
          arguments: ["---", "----", "-----", "***", "___"])
    func pastedDividerRunKeepsCharacters(marker: String) throws {
        let harness = makeHarness(source: "Before\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        let textView = controller.textView
        let block = try #require(controller.document.blocks.first)
        // Paste replaces the selection through the same insertText path paste(_:) takes.
        controller.placeCaret(inBlock: block.id, offset: 0)
        textView.setSelectedRange(NSRange(location: 0, length: 6))
        textView.insertText(marker, replacementRange: textView.selectedRange())
        controller.handleTextChange()
        #expect(controller.document.blocks.map(\.kind) == [.divider])
        #expect(controller.document.blocks.first?.displayText == marker)
        let copied = controller.document.serialized()
        #expect(copied == marker + "\n")
        // The copied Markdown loads back to the same divider, so copy and export keep the run.
        let reloaded = NotesBlockDocument.parse(copied)
        #expect(reloaded.blocks.map(\.kind) == [.divider])
        #expect(reloaded.blocks.first?.displayText == marker)
    }

    @Test("Spaces after a marker run still load as a divider and the source keeps them", arguments: ["--- ", "----  ", "*** "])
    func dividerRunWithTrailingSpacesLoadsAsDivider(marker: String) {
        let source = "Some heading text\n" + marker + "\nAfter\n"
        let document = NotesBlockDocument.parse(source)
        #expect(document.blocks.map(\.kind) == [.paragraph, .divider, .paragraph])
        #expect(document.serialized() == source)
    }

    @Test("Pasting text with marker lines inside splits out divider blocks and keeps every character",
          arguments: ["---", "----", "***", "_____"])
    func pastedTextWithDividerLinesSplits(marker: String) throws {
        let harness = makeHarness(source: "Keep **bold** text\n\nLast\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        let textView = controller.textView
        controller.placeCaret(inBlock: try #require(controller.document.blocks.first).id)
        textView.insertText("\n\(marker)\nMiddle\n\(marker)\nEnd", replacementRange: textView.selectedRange())
        controller.handleTextChange()
        let expected = "Keep **bold** text\n\(marker)\nMiddle\n\(marker)\nEnd\n\nLast\n"
        #expect(controller.document.blocks.map(\.kind) == [.paragraph, .divider, .paragraph, .divider, .paragraph, .paragraph])
        #expect(controller.document.serialized() == expected)
        // The live blocks match a fresh load of the copied Markdown, and the caret stays after the paste.
        #expect(NotesBlockDocument.parse(expected).blocks.map(\.kind) == controller.document.blocks.map(\.kind))
        #expect(controller.blockID(at: textView.selectedRange().location) == controller.document.blocks[4].id)
    }

    @Test("A paste in the middle of marked text keeps the marks on both sides of the divider")
    func dividerPasteKeepsMarksOnBothSides() throws {
        let harness = makeHarness(source: "**Left** and **right**\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        let textView = controller.textView
        controller.placeCaret(inBlock: try #require(controller.document.blocks.first).id, offset: 9)
        textView.insertText("\n----\n", replacementRange: textView.selectedRange())
        #expect(controller.document.serialized() == "**Left** and \n----\n**right**\n")
    }

    @Test("Return after a typed divider keeps the divider and types into a new paragraph",
          arguments: ["Before\n", "## Title\n", "- Item\n"])
    func returnAfterTypedDividerKeepsIt(source: String) throws {
        let harness = makeHarness(source: source)
        defer { harness.tearDown() }
        let controller = harness.controller
        let textView = controller.textView
        let first = try #require(controller.document.blocks.first)
        controller.placeCaret(inBlock: first.id)
        for character in "\n---\nAfter" {
            textView.insertText(String(character), replacementRange: textView.selectedRange())
        }
        #expect(controller.document.blocks.map(\.kind) == [first.kind, .divider, .paragraph])
        #expect(controller.document.serialized() == source + "---\nAfter\n")
    }

    @Test("Undo takes a divider paste back in full and redo brings it back")
    func dividerPasteUndoesAndRedoes() throws {
        let source = "Before\n\nLast\n"
        let harness = makeHarness(source: source)
        defer { harness.tearDown() }
        let controller = harness.controller
        let textView = controller.textView
        controller.placeCaret(inBlock: try #require(controller.document.blocks.first).id)
        type("\n***\nB\n***\nC", into: controller)
        let pasted = "Before\n***\nB\n***\nC\n\nLast\n"
        #expect(controller.document.serialized() == pasted)
        controller.undo()
        #expect(textView.string == "Before\nLast")
        #expect(controller.document.serialized() == source)
        controller.redo()
        #expect(controller.document.serialized() == pasted)
        #expect(controller.document.blocks.filter { $0.kind == .divider }.count == 2)
    }

    @Test("Undo and redo of typing around a divider only ever show and save states that were typed")
    func typedDividerUndoKeepsMarkdownInStep() throws {
        let source = "Before\n\nLast\n"
        let harness = makeHarness(source: source)
        defer { harness.tearDown() }
        let controller = harness.controller
        controller.placeCaret(inBlock: try #require(controller.document.blocks.first).id)
        var states = [source]
        for character in "\n---\nAfter" {
            type(String(character), into: controller)
            states.append(controller.document.serialized())
        }
        #expect(states.last == "Before\n---\nAfter\n\nLast\n")
        var steps = 0
        var position = states.count - 1
        while controller.canUndo {
            controller.undo()
            steps += 1
            let state = controller.document.serialized()
            let earlier = try #require(states[..<position].lastIndex(of: state))
            position = earlier
            #expect(controller.lastPublishedMarkdown == state)
        }
        #expect(controller.document.serialized() == source)
        #expect(controller.textView.string == "Before\nLast")
        for _ in 0..<steps { controller.redo() }
        #expect(!controller.canRedo)
        #expect(controller.textView.string == "Before\n---\nAfter\nLast")
        #expect(controller.document.blocks.map(\.kind) == [.paragraph, .divider, .paragraph, .paragraph])
    }

    @Test("One undo takes a pasted divider with a time link, marks or a link back and never touches the next block",
          arguments: ["\n---\nKeep it [08:27](#t=507)", "\n---\n**Owner** Sam", "\n---\n[Doc](https://example.com) x",
                      "\n---\n10:30 Call\nBring the draft", "\n---\nSend to <team>", " **bold** [08:27](#t=507)"])
    func pasteUndoRestoresEveryCharacter(paste: String) throws {
        let source = "Before\n\nLast\n"
        let harness = makeHarness(source: source)
        defer { harness.tearDown() }
        let controller = harness.controller
        var published: [String] = []
        controller.onMarkdownChange = { published.append($0) }
        controller.placeCaret(inBlock: try #require(controller.document.blocks.first).id)
        type(paste, into: controller)
        let pasted = "Before" + paste + "\n\nLast\n"
        #expect(controller.document.serialized() == pasted)
        controller.undo()
        #expect(controller.document.serialized() == source)
        #expect(controller.textView.string == "Before\nLast")
        #expect(controller.textView.selectedRange() == NSRange(location: 6, length: 0))
        #expect(!controller.canUndo)
        controller.redo()
        #expect(controller.document.serialized() == pasted)
        #expect(published == [pasted, source, pasted])
    }

    @Test("Typing after a paste lands at its end, whatever marks the paste carried",
          arguments: ["\n---\n**Owner** Sam", "\n---\n[Doc](https://example.com/a)", "\n---\nKeep it [08:27](#t=507)",
                      "\n---\n10:30 Call", "\n---\n`code` and ~~old~~", " **bold**"])
    func caretStaysAfterThePaste(paste: String) throws {
        let harness = makeHarness(source: "A\n\nLast para\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        controller.placeCaret(inBlock: try #require(controller.document.blocks.first).id)
        type(paste, into: controller)
        type(" typed", into: controller)
        #expect(controller.document.serialized() == "A" + paste + " typed\n\nLast para\n")
    }

    @Test("Typing inline marks one key at a time formats them and saves exactly what was typed",
          arguments: ["**bold** then", "*soft* then", "~~old~~ then", "`code` then", "[Doc](https://example.com) then",
                      "a **b c** d", "2 * 3 * 4"])
    func typedMarksSaveAsTyped(text: String) throws {
        let harness = makeHarness(source: "")
        defer { harness.tearDown() }
        let controller = harness.controller
        for character in text { type(String(character), into: controller) }
        #expect(controller.document.serialized() == text + "\n")
        // The text on screen is the text the saved Markdown draws, so no later edit reads stale characters.
        #expect(controller.textView.string == NotesBlockDocument.parse(text).blocks[0].renderedText)
    }

    @Test("Typing syntax the editor does not model saves every character",
          arguments: ["\\*not soft\\* x", "1 < 2 <b> c", "![a](b.png) **x** y", "<u>under</u> x"])
    func typedUnmodeledSyntaxSavesAsTyped(text: String) {
        let harness = makeHarness(source: "")
        defer { harness.tearDown() }
        let controller = harness.controller
        for character in text { type(String(character), into: controller) }
        #expect(controller.document.serialized() == text + "\n")
    }

    @Test("A space at the end of a marked run moves outside the mark instead of showing the stars")
    func edgeSpacesLeaveTheMark() throws {
        let harness = makeHarness(source: "**a b** c\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        controller.textView.setSelectedRange(NSRange(location: 2, length: 1))
        type("", into: controller)
        #expect(controller.document.serialized() == "**a**  c\n")
        #expect(controller.textView.string == "a  c")
    }

    @Test("Text typed or pasted into empty notes is saved, undone and redone",
          arguments: ["Hello there", "One\n---\nTwo", "---", "**Bold** start"])
    func emptyNotesSaveTheirFirstText(text: String) {
        for source in ["", "\n"] {
            let harness = makeHarness(source: source)
            defer { harness.tearDown() }
            let controller = harness.controller
            var published: [String] = []
            controller.onMarkdownChange = { published.append($0) }
            type(text, into: controller)
            let saved = source + text + "\n"
            #expect(controller.document.serialized() == saved)
            #expect(published == [saved])
            #expect(controller.document.blocks.map(\.kind) == NotesBlockDocument.parse(saved).blocks.map(\.kind))
            controller.setWidth(600)
            #expect(controller.document.serialized() == saved)
            controller.undo()
            #expect(controller.document.serialized() == source)
            #expect(controller.textView.string.isEmpty)
            controller.redo()
            #expect(controller.document.serialized() == saved)
        }
    }

    @Test("Keys typed into empty notes all reach the saved Markdown")
    func emptyNotesSaveEveryKey() {
        let harness = makeHarness(source: "")
        defer { harness.tearDown() }
        let controller = harness.controller
        for character in "Hi you\n---\nNext" { type(String(character), into: controller) }
        #expect(controller.document.serialized() == "Hi you\n---\nNext\n")
        #expect(controller.lastPublishedMarkdown == "Hi you\n---\nNext\n")
    }

    @Test("Notes that hold only hidden chapter lines still take typed text")
    func chapterOnlyNotesTakeText() {
        for source in ["00:00 Opening", "00:00 Opening\n03:45 Plan\n"] {
            let harness = makeHarness(source: source)
            defer { harness.tearDown() }
            let controller = harness.controller
            #expect(controller.textView.string.isEmpty)
            type("First note", into: controller)
            #expect(controller.document.serialized() == source.trimmingCharacters(in: .newlines) + "\n\nFirst note\n")
            #expect(controller.textView.string == "First note")
            controller.undo()
            #expect(controller.document.serialized() == source)
        }
    }

    @Test("A line that starts with a clock stays in view while it is edited")
    func clockLinesStayVisibleWhileEditing() throws {
        let harness = makeHarness(source: "A\n\nLast\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        controller.placeCaret(inBlock: try #require(controller.document.blocks.first).id)
        type("\n---\n10:30 Call\nBring the draft", into: controller)
        #expect(controller.textView.string == "A\n---\n10:30 Call\nBring the draft\nLast")
        controller.setWidth(600)
        #expect(controller.textView.string == "A\n---\n10:30 Call\nBring the draft\nLast")
        controller.undo()
        controller.redo()
        #expect(controller.textView.string == "A\n---\n10:30 Call\nBring the draft\nLast")
    }

    @Test("List items and quotes that start with a clock are never hidden, because the rail does not list them",
          arguments: ["- 10:30 Call", "1. 10:30 Call", "- [ ] 10:30 Call", "> 10:30 Call"])
    func clockListItemsStayVisible(source: String) {
        #expect(!NotesBlockDocument.parse(source).blocks[0].isChapterMarker)
        #expect(ContextRailModel.chapters(fromNotes: source).isEmpty)
    }

    @Test("A dash run under a line with a pipe is a divider, while a real delimiter row still makes a table")
    func dividerUnderPipeLineIsNoTable() {
        for marker in ["---", "----"] {
            let source = "Budget | Q3\n\(marker)\nAfter\n"
            let document = NotesBlockDocument.parse(source)
            #expect(document.blocks.map(\.kind) == [.paragraph, .divider, .paragraph])
            #expect(document.serialized() == source)
        }
        let table = NotesBlockDocument.parse("Budget | Q3\n--- | ---\n1 | 2\n")
        #expect(table.blocks.map(\.kind) == [.opaque(.table)])
    }

    @Test("Dividers typed or pasted in a paragraph the editor keeps as source split like a load",
          arguments: ["Send to <team>", "A \\* star", "![chart](https://example.com/a.png)", "<team> sends"])
    func dividerSplitsOutOfOpaqueParagraph(line: String) throws {
        for (ending, isTyped) in [("", true), ("\n", true), ("\n", false)] {
            let harness = makeHarness(source: line + ending)
            defer { harness.tearDown() }
            let controller = harness.controller
            controller.placeCaret(inBlock: try #require(controller.document.blocks.first).id)
            let added = isTyped ? "\n---\nAfter" : "\n---\nAfter <b>"
            if isTyped {
                for character in added { type(String(character), into: controller) }
            } else {
                type(added, into: controller)
            }
            let saved = line + added + ending
            #expect(controller.document.serialized() == saved)
            #expect(controller.document.blocks.map(\.kind) == NotesBlockDocument.parse(saved).blocks.map(\.kind))
            #expect(controller.document.blocks.filter { $0.kind == .divider }.count == 1)
        }
    }

    @Test("Editing a decision keeps its time, and a second line leaves the time on the first")
    func decisionKeepsItsTime() throws {
        let harness = makeHarness(source: "1. Ship Friday. [03:45](#t=225)\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        let id = try #require(controller.document.blocks.first).id
        #expect(controller.textView.string == "Ship Friday.")
        controller.placeCaret(inBlock: id)
        type(" Then rest", into: controller)
        #expect(controller.document.serialized() == "1. Ship Friday. Then rest [03:45](#t=225)\n")
        #expect(controller.document.blocks[0].chipTime?.seconds == 225)
        type("\nWhy", into: controller)
        #expect(controller.document.serialized() == "1. Ship Friday. Then rest [03:45](#t=225)\nWhy\n")
        #expect(controller.textView.string == "Ship Friday. Then rest\nWhy")
        // The new line loads as text of its own, so it is a block of its own from the first key.
        let added = try #require(controller.document.blocks.last)
        #expect(controller.document.blocks.map(\.kind.identifier) == ["numberedList", "paragraph"])
        controller.selectText(inBlock: added.id, range: NSRange(location: 0, length: 3))
        controller.toggleMark(.bold)
        #expect(controller.document.serialized() == "1. Ship Friday. Then rest [03:45](#t=225)\n**Why**\n")
    }

    @Test("A time link outside a numbered line stays in the text, because only a numbered line has a time chip",
          arguments: ["Keep it [08:27](#t=507)", "- Keep it [08:27](#t=507)", "## Keep it [08:27](#t=507)"])
    func timeStaysVisibleWithoutChip(source: String) {
        let block = NotesBlockDocument.parse(source).blocks[0]
        #expect(block.chipTime == nil)
        #expect(block.renderedText == "Keep it 08:27")
    }

    @Test("Deleting the line break between two blocks saves one line, and undo parts them again")
    func deletedLineBreakJoinsBlocks() throws {
        let cases = [("Alpha\n\nBeta\n", "AlphaBeta\n"), ("## Head\n- **Item**\n", "## Head**Item**\n"),
                     ("1. One [03:45](#t=225)\n2. Two\n", "1. OneTwo [03:45](#t=225)\n"),
                     ("Alpha\n- [ ] Task @owner(avery-quinn)", "AlphaTask @owner(avery-quinn)")]
        for (source, joined) in cases {
            let harness = makeHarness(source: source)
            defer { harness.tearDown() }
            let controller = harness.controller
            let second = try #require(controller.displayRange(forBlockAt: 1))
            controller.textView.setSelectedRange(NSRange(location: second.location, length: 0))
            controller.textView.deleteBackward(nil)
            #expect(controller.document.serialized() == joined)
            #expect(controller.document.blocks.count == 1)
            #expect(controller.textView.selectedRange() == NSRange(location: second.location - 1, length: 0))
            controller.undo()
            #expect(controller.document.serialized() == source)
        }
    }

    @Test("Backspace in an emptied line removes the line")
    func deletingAnEmptyLineRemovesIt() throws {
        let harness = makeHarness(source: "Alpha\n\nBeta\n\nGamma\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        controller.textView.setSelectedRange(try #require(controller.displayRange(forBlockAt: 1)))
        type("", into: controller)
        #expect(controller.textView.string == "Alpha\n\nGamma")
        controller.textView.deleteBackward(nil)
        #expect(controller.textView.string == "Alpha\nGamma")
        #expect(controller.document.serialized() == "Alpha\n\nGamma\n")
    }

    @Test("Every selection replaced by any text shows that text, keeps the lines it did not touch and undoes in one step",
          arguments: ["", "x", "New\n", "\n", "One\nTwo", "Intro\n---\n", "Intro\n---\nMore", "---"])
    func replacingAnySelectionKeepsTheRest(replacement: String) throws {
        let source = "Alpha\n\n## Head\n- a\n- **b**\n- [x] Draft it @owner(sam) @due(2025-10-09)\n---\n1. Ship [03:45](#t=225)\n\n"
            + "00:10 Topic\n\nSee [Doc](https://example.com)\nEnd\n"
        let chips = " @owner(sam) @due(2025-10-09)"
        let harness = makeHarness(source: source)
        defer { harness.tearDown() }
        let controller = harness.controller
        let textView = controller.textView
        // The text view's own string changes with it, so the comparison needs a copy.
        let before = NSMutableString(string: textView.string).copy() as! NSString
        let blocks = controller.visibleBlocks
        let ranges = try blocks.map { try #require(controller.displayRange(for: $0.id)) }
        let places = Set(ranges.flatMap { [$0.location, $0.location + $0.length / 2, NSMaxRange($0)] }).sorted()
        for start in places {
            for end in places where end >= start {
                let selection = NSRange(location: start, length: end - start)
                textView.setSelectedRange(selection)
                type(replacement, into: controller)
                let expected = before.replacingCharacters(in: selection, with: replacement)
                let shown = textView.string as NSString
                #expect(shown.replacingOccurrences(of: chips, with: "")
                    .replacingOccurrences(of: " 03:45", with: "") == expected, "\(selection)")
                #expect(controller.document.blocks.contains { $0.source == "00:10 Topic\n" })
                #expect(controller.document.gaps.count == controller.document.blocks.count - 1)
                let drawn = try controller.visibleBlocks.map { shown.substring(with: try #require(controller.displayRange(for: $0.id))) }
                #expect(drawn.joined(separator: "\n") == textView.string, "\(selection)")
                let opensNewLine = replacement.hasSuffix("\n") || (replacement.isEmpty && ranges.contains { $0.location == start })
                for (block, range) in zip(blocks, ranges)
                where NSMaxRange(range) < start || range.location > end || (range.location == end && end > start && opensNewLine) {
                    #expect(controller.document.blocks.contains(block), "\(selection) \(block.source)")
                }
                if controller.document.serialized() != source {
                    controller.undo()
                    #expect(controller.document.serialized() == source, "\(selection)")
                    #expect(textView.string == before as String)
                }
                controller.forgetUndoSteps()
            }
        }
    }

    @Test("Deleting whole lines removes them, however many there are and however short the next line is")
    func deletingWholeLinesLeavesNoneBehind() throws {
        let harness = makeHarness(source: "Alpha\n\n- a\n- b\n- c\n- d\n- e\n\n---\nEnd\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        let first = try #require(controller.displayRange(forBlockAt: 1))
        let divider = try #require(controller.displayRange(forBlockAt: 6))
        controller.textView.setSelectedRange(NSRange(location: first.location, length: divider.location - first.location))
        controller.textView.deleteBackward(nil)
        #expect(controller.document.serialized() == "Alpha\n\n---\nEnd\n")
        #expect(controller.document.blocks.map(\.kind) == [.paragraph, .divider, .paragraph])
        controller.undo()
        // Without the last line break one empty line stays, where the caret is.
        controller.textView.setSelectedRange(NSRange(location: first.location, length: divider.location - 1 - first.location))
        type("", into: controller)
        #expect(controller.textView.string == "Alpha\n\n---\nEnd")
        #expect(controller.textView.selectedRange() == NSRange(location: first.location, length: 0))
        type("Typed", into: controller)
        #expect(controller.document.serialized() == "Alpha\n\n- Typed\n\n---\nEnd\n")
    }

    @Test("Deleting from inside one line to inside a later line leaves one line")
    func deletingAcrossLinesJoinsTheRests() throws {
        let harness = makeHarness(source: "Alpha\n\nBeta\n\nGamma\n\nDelta\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        controller.textView.setSelectedRange(NSRange(location: 2, length: 11))
        controller.textView.deleteBackward(nil)
        #expect(controller.document.serialized() == "Almma\n\nDelta\n")
        #expect(controller.textView.selectedRange() == NSRange(location: 2, length: 0))
    }

    @Test("Emptying the whole page leaves plain notes, not the first line's kind")
    func emptyingThePageLeavesPlainNotes() {
        let harness = makeHarness(source: "## Head\n- a\n- [ ] Task @owner(sam)\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        controller.textView.selectAll(nil)
        controller.textView.deleteBackward(nil)
        #expect(controller.document.serialized() == "\n")
        type("Fresh", into: controller)
        #expect(controller.document.serialized() == "Fresh\n")
    }

    @Test("Replacing a line and its line break never changes the line below",
          arguments: ["- [x] Draft it @owner(sam) @due(2025-10-09) [08:41](#t=521)", "## Head", "- **Item**",
                      "See [Doc](https://example.com)", "1. Ship [03:45](#t=225)", "> Quote"])
    func replacedLineKeepsTheLineBelow(next: String) throws {
        for (paste, saved) in [("New\n", "New\n\n"), ("Intro\n---\n", "Intro\n---\n\n"), ("---\n", "---\n\n")] {
            let harness = makeHarness(source: "Alpha\n\n\(next)\n")
            defer { harness.tearDown() }
            let controller = harness.controller
            let below = controller.document.blocks[1]
            controller.textView.setSelectedRange(NSRange(location: 0, length: 6))
            type(paste, into: controller)
            #expect(controller.document.serialized() == saved + next + "\n")
            #expect(controller.document.blocks.last == below)
        }
    }

    @Test("Lines pasted at the start of a marked line go above it and leave its marker and owner alone",
          arguments: ["- [x] Draft it @owner(sam)", "## Head", "- Item", "1. Ship [03:45](#t=225)"])
    func linesPastedAboveKeepTheMarkedLine(line: String) {
        for paste in ["Intro\n", "Intro\n---\n", "\n"] {
            let harness = makeHarness(source: line + "\n")
            defer { harness.tearDown() }
            let controller = harness.controller
            controller.textView.setSelectedRange(NSRange(location: 0, length: 0))
            type(paste, into: controller)
            #expect(controller.document.serialized() == paste + line + "\n")
            #expect(controller.textView.selectedRange().location == (paste as NSString).length)
        }
    }

    @Test("A paste that ends inside another line keeps that line's marks and joins its last line to it")
    func pasteAcrossLinesKeepsTheMarksItLeaves() {
        let harness = makeHarness(source: "Alpha\n\nSee [Doc](https://example.com) and **more**\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        controller.textView.setSelectedRange(NSRange(location: 2, length: 8))
        type("X\n---\nY ", into: controller)
        #expect(controller.document.serialized() == "AlX\n---\nY [Doc](https://example.com) and **more**\n")
    }

    @Test("Two halves of a marker run that meet become a divider")
    func joinedMarkersBecomeADivider() throws {
        for (source, saved) in [("--\n\n-\n", "---\n"), ("Text\n\n*\n\n**\n", "Text\n\n***\n")] {
            let harness = makeHarness(source: source)
            defer { harness.tearDown() }
            let controller = harness.controller
            let last = try #require(controller.displayRange(forBlockAt: controller.document.blocks.count - 1))
            controller.textView.setSelectedRange(NSRange(location: last.location, length: 0))
            controller.textView.deleteBackward(nil)
            #expect(controller.document.serialized() == saved)
            #expect(controller.document.blocks.last?.kind == .divider)
        }
    }

    @Test("Backspace after a hidden chapter line joins the lines on screen and keeps the chapter")
    func backspaceAcrossAHiddenChapterLine() throws {
        for (source, saved) in [("A\n\n00:10 Topic\n\nC\n", "AC\n\n00:10 Topic\n"),
                                ("A\n\n00:10 Topic\n\nC\n- D", "AC\n\n00:10 Topic\n\n- D")] {
            let harness = makeHarness(source: source)
            defer { harness.tearDown() }
            let controller = harness.controller
            #expect(controller.textView.string.hasPrefix("A\nC"))
            controller.textView.setSelectedRange(NSRange(location: 2, length: 0))
            controller.textView.deleteBackward(nil)
            #expect(controller.textView.string.hasPrefix("AC"))
            #expect(controller.document.serialized() == saved)
            #expect(controller.textView.selectedRange() == NSRange(location: 1, length: 0))
            controller.undo()
            #expect(controller.document.serialized() == source)
        }
    }

    @Test("A second line under a task leaves the owner, due date and time on the task")
    func taskKeepsItsMetadataAboveASecondLine() {
        let harness = makeHarness(source: "- [ ] Draft it @owner(sam) @due(2025-10-09)\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        controller.textView.setSelectedRange(NSRange(location: 8, length: 0))
        type("\nWhy", into: controller)
        let saved = controller.document.serialized()
        #expect(saved == "- [ ] Draft it @owner(sam) @due(2025-10-09)\nWhy\n")
        #expect(NotesBlockDocument.parse(saved).blocks.first?.task?.ownerSlug == "sam")
    }

    @Test("Deleting one of two equal lines removes the one that was selected")
    func deletingOneOfTwoEqualLines() throws {
        let harness = makeHarness(source: "- Same\n- [ ] Same\n## Same\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        controller.textView.setSelectedRange(NSRange(location: 5, length: 5))
        controller.textView.deleteBackward(nil)
        #expect(controller.document.serialized() == "- Same\n## Same\n")
    }

    @Test("Keys that follow on share one undo step, and moving the caret starts another")
    func typingCoalescesIntoOneStep() throws {
        let harness = makeHarness(source: "One\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        let id = try #require(controller.document.blocks.first).id
        controller.placeCaret(inBlock: id)
        for character in " two" { type(String(character), into: controller) }
        controller.placeCaret(inBlock: id, offset: 0)
        for character in "Now " { type(String(character), into: controller) }
        #expect(controller.document.serialized() == "Now One two\n")
        controller.undo()
        #expect(controller.document.serialized() == "One two\n")
        controller.undo()
        #expect(controller.document.serialized() == "One\n")
        #expect(!controller.canUndo)
    }

    @Test("The Edit menu's undo and redo reach the editor")
    func menuUndoReachesTheEditor() throws {
        let harness = makeHarness(source: "One\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        #expect(harness.window.makeFirstResponder(controller.textView))
        controller.placeCaret(inBlock: try #require(controller.document.blocks.first).id)
        let undoItem = NSMenuItem(title: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        #expect(!controller.textView.validateMenuItem(undoItem))
        type(" two", into: controller)
        #expect(controller.textView.validateMenuItem(undoItem))
        #expect(controller.textView.tryToPerform(Selector(("undo:")), with: nil))
        #expect(controller.document.serialized() == "One\n")
        #expect(controller.textView.tryToPerform(Selector(("redo:")), with: nil))
        #expect(controller.document.serialized() == "One two\n")
    }

    @Test("Undo never brings back notes that were replaced from outside the editor")
    func replacedNotesForgetTheirSteps() throws {
        let session = NotesBlockEditorSession(markdown: "Old\n", width: 720)
        let controller = session.controller
        controller.placeCaret(inBlock: try #require(controller.document.blocks.first).id)
        type(" text", into: controller)
        #expect(controller.canUndo)
        session.load(markdown: "New summary\n")
        #expect(!controller.canUndo)
        controller.undo()
        #expect(session.document.serialized() == "New summary\n")
    }

    @Test("A session reports the frames of a short note that never changes size after it opens")
    func settledNotesReportTheirFrames() {
        let session = NotesBlockEditorSession(markdown: "Launch checklist\n- Store page copy\n- Screenshots", width: 720)
        #expect(Set(session.blockFrames.keys) == Set(session.visibleBlocks.map(\.id)))
        #expect(session.visibleBlocks.map(\.kind) == [.paragraph, .bulletedList, .bulletedList])
    }

    @Test("Markers follow the text line of a row, also of the last row, whose frame is shorter")
    func markersFollowTheTextLine() throws {
        let controller = NotesBlockEditorSession(markdown: "- [ ] One\n- [ ] Two\n- [x] Three", width: 720).controller
        let rows = try controller.document.blocks.map { block in
            (try #require(controller.blockFrames[block.id]), try #require(controller.blockFirstLines[block.id]))
        }
        #expect(rows[2].0.height < rows[1].0.height)
        let offsets = rows.map { $0.1.middle - $0.0.minY }
        #expect(abs(offsets[2] - offsets[1]) < 0.5)
        #expect(rows.allSatisfy { $0.1.middle < $0.1.baseline && $0.1.baseline < $0.0.maxY })
    }

    /// One key or one paste, through the path the text view takes for both.
    private func type(_ text: String, into controller: NotesBlockEditorController) {
        controller.textView.insertText(text, replacementRange: controller.textView.selectedRange())
    }

    @Test("Pasted carriage returns become line feeds")
    func pastedLineEndingsNormalize() {
        #expect(NotesBlockPage.normalizedLineEndings("a\r\n---\r\nb\rc\n") == "a\n---\nb\nc\n")
    }

    /// SQLite ends a text at a null character, so one in the notes cost everything below it.
    @Test("A pasted null character never reaches the notes")
    func pastedNullCharacterStaysOut() {
        let harness = makeHarness(source: "Top\n\nBelow\n")
        defer { harness.tearDown() }
        let view = harness.controller.textView
        view.clipboard = NSPasteboard.withUniqueName()
        defer { view.clipboard.releaseGlobally() }
        view.clipboard.clearContents()
        view.clipboard.setString(" one\0two", forType: .string)
        view.setSelectedRange(NSRange(location: 3, length: 0))
        view.paste(nil)
        #expect(harness.controller.markdown == "Top onetwo\n\nBelow\n")
        #expect(view.string == "Top onetwo\nBelow")
        // Dropped text and text of a service come in without a paste.
        view.insertText("x\0y", replacementRange: NSRange(location: 0, length: 0))
        #expect(harness.controller.markdown == "xyTop onetwo\n\nBelow\n")
        #expect(NotesBlockDocument.parse("a\0b\n\n- [ ] c\0\n").serialized() == "ab\n\n- [ ] c\n")
    }

    /// Dropped text kept its own font, size and color until the notes were drawn again.
    @Test("Styled text that is dropped or sent by a service takes the look of the notes")
    func droppedStyledTextTakesTheLookOfTheNotes() throws {
        let harness = makeHarness(source: "Alpha beta\n")
        defer { harness.tearDown() }
        let view = harness.controller.textView
        #expect(view.readablePasteboardTypes == [.string])
        view.insertText(NSAttributedString(string: "big ", attributes: [.font: NSFont.systemFont(ofSize: 40), .foregroundColor: NSColor.systemRed]),
                        replacementRange: NSRange(location: 6, length: 0))
        #expect(harness.controller.markdown == "Alpha big beta\n")
        let storage = try #require(view.textStorage)
        let fonts = [0, 7].map { storage.attribute(.font, at: $0, effectiveRange: nil) as? NSFont }
        #expect(fonts[0] != nil && fonts[0] == fonts[1])
        #expect(storage.attribute(.foregroundColor, at: 7, effectiveRange: nil) as? NSColor != NSColor.systemRed)
    }

    private static func press(_ letter: String, _ flags: NSEvent.ModifierFlags) throws -> NSEvent {
        try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: 0, context: nil,
                                      characters: letter, charactersIgnoringModifiers: letter, isARepeat: false, keyCode: 0))
    }

    /// The help texts named keys that nothing answered.
    @Test("The keys in the help texts run their marks on selected text")
    func markKeysWork() throws {
        #expect(NotesToolbarMark.allCases.map(\.shortcut) == ["⌘B", "⌘I", "⌘U", "⇧⌘S", "⌘E", nil])
        let keys: [(letter: String, flags: NSEvent.ModifierFlags, saved: String)] = [
            ("b", .command, "**One** two\n"), ("i", .command, "*One* two\n"), ("u", .command, "<u>One</u> two\n"),
            ("S", [.command, .shift], "~~One~~ two\n"), ("e", .command, "`One` two\n"),
        ]
        for key in keys {
            try withKeyboard("One two\n") { session, window, field in
                let view = session.controller.textView
                let event = try Self.press(key.letter, key.flags)
                #expect(!view.performKeyEquivalent(with: event), "\(key.letter) without selected text")
                view.setSelectedRange(NSRange(location: 0, length: 3))
                window.makeFirstResponder(field)
                #expect(!view.performKeyEquivalent(with: event), "\(key.letter) while another field has the keyboard")
                window.makeFirstResponder(view)
                #expect(view.performKeyEquivalent(with: event))
                #expect(session.controller.markdown == key.saved)
                #expect(view.selectedRange() == NSRange(location: 0, length: 3))
                #expect(view.performKeyEquivalent(with: event))
                #expect(session.controller.markdown == "One two\n")
                let other = try Self.press(key.letter, key.flags.union(.option))
                #expect(!view.performKeyEquivalent(with: other))
            }
        }
        try withKeyboard("One two\n") { session, _, _ in
            session.controller.textView.setSelectedRange(NSRange(location: 0, length: 3))
            let link = try Self.press("k", .command)
            #expect(session.controller.textView.performKeyEquivalent(with: link))
            #expect(session.linkEntryRequested)
        }
    }

    @Test("The bar shows a mark as on only when all of the selected text has it")
    func barShowsTheMarksOfAllSelectedText() {
        let session = NotesBlockEditorSession(markdown: "See **bold** text\n\n**Two**\n", width: 720)
        let view = session.controller.textView
        for (selection, isOn) in [(NSRange(location: 0, length: 13), false), (NSRange(location: 4, length: 4), true),
                                  (NSRange(location: 3, length: 6), true), (NSRange(location: 0, length: 17), false), (NSRange(location: 5, length: 0), true)] {
            view.setSelectedRange(selection)
            #expect(session.activeMarks.contains(.bold) == isOn, "\(selection)")
        }
        view.setSelectedRange(NSRange(location: 0, length: 17))
        session.run(.mark(.bold))
        #expect(session.activeMarks == [.bold])
        #expect(session.controller.markdown == "**See bold text**\n\n**Two**\n")
    }

    @Test("A long text gets room for a long answer")
    func suggestionLeavesRoom() {
        func limit(_ text: String) -> Int { NotesSuggestionRequest(skill: .blockImprove, selection: text, context: "").maxOutputTokens }
        #expect(limit("Short") == 900)
        #expect(limit(String(repeating: "word ", count: 2_000)) == 5_000)
        #expect(limit(String(repeating: "word ", count: 100_000)) == 32_000)
    }

    private final class UndoHost: NSObject, NSWindowDelegate {
        let manager: UndoManager = {
            let manager = UndoManager()
            manager.groupsByEvent = false
            return manager
        }()

        func windowWillReturnUndoManager(_ window: NSWindow) -> UndoManager? { manager }
    }

    private struct Harness {
        let controller: NotesBlockEditorController
        let window: NSWindow
        let undoHost: UndoHost

        func tearDown() {
            window.contentView = nil
            window.close()
        }
    }

    private func makeHarness(source: String,
                             presentation: NotesBlockPresentation = .rendered) -> Harness {
        _ = NSApplication.shared
        let controller = NotesBlockEditorController(document: NotesBlockDocument.parse(source),
                                                    width: 720, presentation: presentation)
        let undoHost = UndoHost()
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 760, height: 500),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.delegate = undoHost
        window.contentView = controller.scrollView
        return Harness(controller: controller, window: window, undoHost: undoHost)
    }

    private let threeParagraphs = "Alpha.\n\nBeta.\n\nGamma.\n"

    /// Guards against a key cap of the block menu that runs nothing while the notes have the keyboard.
    @Test("Command-D and Option-Command-L run on the block with the caret")
    func blockMenuKeysRunFromTheNotes() throws {
        _ = NSApplication.shared
        let session = NotesBlockEditorSession(markdown: "Alpha.\n\nBeta.\n", width: 720)
        let textView = session.controller.textView
        textView.clipboard = NSPasteboard(name: NSPasteboard.Name("notes-block-keys-\(UUID().uuidString)"))
        defer { textView.clipboard.releaseGlobally() }
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 760, height: 500),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = session.controller.scrollView
        defer {
            window.contentView = nil
            window.close()
        }
        var messages: [String] = []
        session.onMessage = { messages.append($0) }
        session.controller.takeKeyboard(at: NSRange(location: 0, length: 0))

        func press(_ key: String, _ flags: NSEvent.ModifierFlags) throws -> Bool {
            let event = try #require(NSEvent.keyEvent(
                with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: window.windowNumber,
                context: nil, characters: key, charactersIgnoringModifiers: key, isARepeat: false, keyCode: 0))
            return textView.performKeyEquivalent(with: event)
        }

        #expect(try press("d", [.command]))
        #expect(session.controller.document.serialized().components(separatedBy: "Alpha.").count == 3)
        #expect(try press("l", [.command, .option]))
        #expect(messages == ["Copied a link to this block"])
        // Move to keeps no key here, because Shift-Command-M belongs to the page.
        #expect(try !press("m", [.command, .shift]))
    }

    private let boardNotes = """
    00:00 Partner feedback
    03:45 Friday rollout
    08:24 Export fallback
    14:10 Dictionary import
    20:36 Feedback window
    26:52 Owners and next steps

    ## Summary
    Six design partners will try the Quillet beta on Friday, 10 October.

    ## Decisions
    1. Limit Friday's release to the six partner teams. [03:45](#t=225)
    2. Keep the old exporter available during migration. [08:24](#t=504)
    3. Review partner feedback on 24 October. [20:36](#t=1236)

    ## Action items
    - [ ] Draft the release note @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)
    - [ ] Check dictionary import on a clean Mac @owner(jordan-vale) @due(2025-10-10) [09:12](#t=552)
    - [ ] Schedule the feedback review @owner(sam-ortega) @due(2025-10-24) [20:51](#t=1251)
    - [x] Confirm the six partner teams @owner(riley-park) @due(2025-10-08) [03:45](#t=225)
    """

    // MARK: - Board 1: always editable and autosave

    @Test("Click anywhere starts editing with no edit mode")
    func clickAnywhereStartsEditing() {
        let harness = makeHarness(source: boardNotes)
        defer { harness.tearDown() }
        let controller = harness.controller
        let textView = controller.textView
        #expect(textView.isEditable)
        #expect(textView.isSelectable)
        let visibleBlocks = controller.document.blocks.filter { !$0.isChapterMarker }
        let summaryIndex = visibleBlocks.firstIndex { $0.kind == .paragraph && $0.text.hasPrefix("Six design") }
        #expect(summaryIndex != nil)
        let range = controller.displayRange(forBlockAt: summaryIndex ?? 0)
        #expect((range.map { (textView.string as NSString).substring(with: $0) } ?? "").hasPrefix("Six design partners"))
        let blockID = visibleBlocks[summaryIndex ?? 0].id
        controller.placeCaret(inBlock: blockID, offset: 3)
        textView.insertText(" revised", replacementRange: textView.selectedRange())
        controller.handleTextChange()
        #expect(controller.document.serialized().contains("Six revised design partners"))
        #expect(controller.document.blocks.filter { $0.id != blockID }.allSatisfy { block in
            boardNotes.contains(block.source.trimmingCharacters(in: .newlines)) || block.source.isEmpty
        })
        #expect(MeetingNotesSource.summary != MeetingNotesSource.manual)
    }

    @Test("Local autosave shows Saving then Saved on this Mac after readback")
    func localAutosaveShowsSavedStatus() {
        #expect(NotesSavedStatus.saving.label == "Saving")
        #expect(NotesSavedStatus.saved.label == "Saved on this Mac")
        let session = NotesBlockEditorSession(markdown: "One.\n\nTwo.\n", width: 720)
        var published: [String] = []
        session.onMarkdownChange = { published.append($0) }
        session.savedStatus = .saved
        session.controller.insertTimestamp(seconds: 507)
        #expect(published.count == 1)
        #expect(session.savedStatus == .saving)
        session.confirmSaved()
        #expect(session.savedStatus == .saved)
        #expect(session.savedStatus.label == "Saved on this Mac")
    }

    @Test("Toolbar commands drive block conversions and marks")
    func toolbarCommandsDriveBlocks() {
        let model = NotesToolbarModel()
        let labels = model.allCommands.map(\.accessibilityLabel)
        for expected in ["Bold", "Italic", "Underline", "Strikethrough", "Inline code", "Link",
                         "Bulleted list", "Numbered list", "To-do", "Quote", "Callout", "Divider",
                         "Insert timestamp", "Improve writing", "Proofread", "Shorten", "Make action item", "Ask"] {
            #expect(labels.contains(expected), "missing toolbar command \(expected)")
        }
        #expect(!model.primaryCommands.contains(.undo) && !model.primaryCommands.contains(.redo))
        #expect(model.blockTypeChoices.contains(.heading1))
        #expect(model.isEnabled(.undo))
        var disabled = model
        disabled.canUndo = false
        #expect(!disabled.isEnabled(.undo))
        var active = model
        active.activeMarks = [.bold]
        #expect(active.isActive(.mark(.bold)))
        #expect(active.isActive(.insertBlock(.bulletedList)) == false)
        let harness = makeHarness(source: "First paragraph.\n")
        defer { harness.tearDown() }
        harness.controller.convertSelectedBlock(to: .heading2)
        #expect(harness.controller.document.serialized().hasPrefix("## First paragraph."))
        harness.controller.convertSelectedBlock(to: .todo)
        #expect(harness.controller.document.serialized().hasPrefix("- [ ] First paragraph."))
        harness.controller.convertSelectedBlock(to: .bulletedList)
        #expect(harness.controller.document.serialized().hasPrefix("- First paragraph."))
    }

    @Test("The one-row bar keeps the order of the two-row bar, and the skills lead More with their words")
    func floatingToolbarGroupsAndOverflow() throws {
        let model = NotesToolbarModel()
        let groups: [[NotesToolbarCommand]] = [
            [.blockType(.text)],
            NotesToolbarMark.allCases.map { .mark($0) },
            [.insertBlock(.bulletedList), .insertBlock(.numberedList), .moreFormatting],
            [.ask],
        ]
        #expect(model.groups == groups)
        let sections = model.overflowSections
        #expect(sections.map(\.title) == ["Writing", "More formatting"])
        #expect(sections.first?.actions.map(\.title) == SelectionBubbleSkill.allCases.map(\.title))
        #expect(sections.last?.actions.map(\.id) == ["overflow-todo", "overflow-quote", "overflow-callout",
                                                      "overflow-divider", "overflow-timestamp"])
        // A tool that leaves the bar stands in More, and Ask with its word never leaves.
        let narrowest = try #require(model.fittingSteps.last)
        #expect(narrowest.primaryCommands == [.blockType(.text), .moreFormatting, .ask])
        #expect(narrowest.overflowSections.first?.title == "Writing")
        // Under a bar with a row of skills the panel does not repeat them.
        var withRow = model
        withRow.listsSkillsInMore = false
        #expect(withRow.overflowSections.map(\.title) == ["More formatting"])
        // A compact page draws the same bar.
        #expect(NotesToolbarModel(isCompact: true).groups == model.groups)
        // A template layout has no meeting to ask about, so it has neither Ask nor the skills.
        let layout = NotesToolbarModel(showsMeetingActions: false)
        #expect(!layout.allCommands.contains(.ask) && !layout.allCommands.contains(.improve))
    }

    @Test("A column of 432 points holds the whole one-row bar, both list buttons and Ask with its word")
    func oneRowBarStaysWhole() {
        // Every length of the bar follows the zoom, so this is the column of 432 units it has at
        // 150 percent. The test under the process-wide zoom measures it there.
        func size(_ model: NotesToolbarModel, width: CGFloat) -> CGSize {
            NSHostingController(rootView: TranscriberNotesToolbar(model: model, onCommand: { _ in }))
                .sizeThatFits(in: CGSize(width: width, height: 400))
        }
        for type in NotesToolbarBlockType.allCases {
            let model = NotesToolbarModel(blockType: type, isCompact: true)
            let whole = size(model, width: 2_000).width
            #expect(size(model, width: 432).width == whole, "\(type.title) loses a tool at \(whole) points")
        }
    }

    @Test("Text wears one icon under Turn into and in the slash menu")
    func textWearsOneIcon() throws {
        let symbol = try #require(NotesToolbarBlockType.text.symbol)
        let turnInto = TranscriberBlockActionMenu.turnIntoSection().actions.first { $0.id == "turn-into-text" }
        #expect(turnInto?.symbol == symbol)
        for panelWidth in [NotesEditorMetrics.slashPanelWidth, NotesEditorMetrics.slashTwoColumnWidth - 1] {
            let rows = NotesEditorLayout.slashColumns(TranscriberSlashInserterModel.columns(timeLabel: "", people: []),
                                                      panelWidth: panelWidth).flatMap { $0 }.flatMap(\.actions)
            #expect(rows.first { $0.id == "slash-text" }?.symbol == symbol)
            #expect(rows.filter { $0.id.hasPrefix("slash-h") }.allSatisfy { $0.symbol.isEmpty })
        }
        let template = NotesEditorLayout.slashColumns(TemplateLayoutText.slashColumns(query: ""),
                                                      panelWidth: NotesEditorMetrics.slashPanelWidth)
        #expect(template.flatMap { $0 }.flatMap(\.actions).first { $0.id == "slash-text" }?.symbol == symbol)
    }

    // MARK: - Board 2: handles and drag

    @Test("Hover and focus reveal the block handles")
    func hoverAndFocusRevealBlockHandles() {
        #expect(!NotesBlockHandleLogic.showsStrip(isHovering: false, isFocused: false, isPanelOpen: false))
        #expect(NotesBlockHandleLogic.showsStrip(isHovering: true, isFocused: false, isPanelOpen: false))
        #expect(NotesBlockHandleLogic.showsStrip(isHovering: false, isFocused: true, isPanelOpen: false))
        #expect(NotesBlockHandleLogic.showsStrip(isHovering: false, isFocused: false, isPanelOpen: true))
        #expect(NotesBlockHandleLogic.accessibilityLabel(for: NotesBlockHandleLogic.insertLabel, blockName: "Summary") == "Insert block, Summary")
        #expect(NotesBlockHandleLogic.accessibilityLabel(for: NotesBlockHandleLogic.actionsLabel, blockName: "Summary") == "Block actions, Summary")
        #expect(NotesBlockHandleLogic.insertLabel == "Insert block")
        #expect(NotesBlockHandleLogic.actionsLabel == "Block actions")
        _ = TranscriberBlockHandle(blockName: "Summary", isVisible: true, isActive: false, onInsert: {}, onActions: {})
    }

    @Test("Drag shows the drop indicator and the Assign to label")
    func dragShowsDropIndicatorAndAssignLabel() {
        let source = """
        - [ ] Draft the release note @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)
        - [ ] Check dictionary import @owner(jordan-vale) @due(2025-10-10) [09:12](#t=552)
        """
        let document = NotesBlockDocument.parse(source)
        let first = document.taskItems().first!
        let targets = NotesBlockInteractions.moveTargets(in: document, blockID: first.blockID, people: ["Avery Quinn", "Jordan Vale"])
        #expect(targets.contains { $0.title == "Assign to Jordan Vale" })
        #expect(NotesBlockMotion.dropIndicatorHeight(reduceMotion: false) == 2)
        #expect(NotesBlockMotion.dropIndicatorHeight(reduceMotion: true) > 0)
        #expect(NotesBlockMotion.dragTilt(reduceMotion: false) == 1)
        #expect(NotesBlockMotion.dragTilt(reduceMotion: true) == 0)
        var render = NotesEditorRenderState()
        render.dragBlockIndex = 0
        render.dragTargetBlockIndex = 1
        render.dragAssignName = "Jordan Vale"
        #expect(render.dragAssignName == "Jordan Vale")
        #expect(NotesEditorMetrics.dropIndicatorHeight == 2)
        #expect(NotesEditorMetrics.dragSourceOpacity == 0.46)
    }

    @Test("Cross-owner task drop is one undo step keeping due date and timestamp")
    func crossOwnerTaskDropIsOneUndoStep() throws {
        let source = """
        - [ ] Draft release note @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)
        - [ ] Check dictionary import @owner(jordan-vale) @due(2025-10-10) [09:12](#t=552)
        """
        let harness = makeHarness(source: source)
        defer { harness.tearDown() }
        let controller = harness.controller
        let task = try #require(controller.document.taskItems().first { $0.ownerSlug == "avery-quinn" })
        controller.crossOwnerDrop(taskID: task.blockID, targetOwnerSlug: "jordan-vale", insertionIndex: 1)
        let tasks = controller.document.taskItems()
        #expect(tasks.map(\.ownerSlug) == ["jordan-vale", "jordan-vale"])
        let moved = try #require(tasks.first { $0.text == "Draft release note" })
        #expect(moved.dueDate == "2025-10-09")
        #expect(moved.timestamp?.seconds == 521)
        controller.undo()
        #expect(controller.document.serialized() == source)
        #expect(controller.document.taskItems().map(\.ownerSlug) == ["avery-quinn", "jordan-vale"])
        controller.redo()
        #expect(controller.document.taskItems().map(\.ownerSlug) == ["jordan-vale", "jordan-vale"])
        #expect(controller.document.taskItems().first { $0.text == "Draft release note" }?.dueDate == "2025-10-09")
    }

    @Test("Keyboard Move to moves a block and updates its owner in one step")
    func moveToKeyboardMovesBlock() throws {
        let source = """
        ## Action items
        - [ ] Draft release note @owner(avery-quinn)
        - [ ] Check dictionary import @owner(jordan-vale)
        """
        let harness = makeHarness(source: source)
        defer { harness.tearDown() }
        let controller = harness.controller
        let task = try #require(controller.document.taskItems().first)
        let targets = NotesBlockInteractions.moveTargets(in: controller.document, blockID: task.blockID,
                                                          people: ["Avery Quinn", "Jordan Vale"])
        let assign = try #require(targets.first { $0.title == "Assign to Jordan Vale" })
        controller.moveBlock(blockID: task.blockID, to: assign)
        #expect(controller.document.taskItems().map(\.ownerSlug) == ["jordan-vale", "jordan-vale"])
        #expect(controller.document.serialized().contains("- [ ] Draft release note @owner(jordan-vale)"))
        controller.undo()
        #expect(controller.document.taskItems().map(\.ownerSlug) == ["avery-quinn", "jordan-vale"])
        #expect(NotesBlockInteractions.moveTargets(in: controller.document, blockID: task.blockID,
                                                    people: ["Avery Quinn", "Jordan Vale"]).contains { $0.title.hasPrefix("Position ") })
    }

    // MARK: - Board 3: block action menu

    @Test("Block action menu builds TranscriberActionPanel sections with every row and key")
    func blockActionMenuUsesActionPanel() throws {
        let sections = TranscriberBlockActionMenu.rootSections()
        #expect(TranscriberBlockActionMenu.width == 268)
        #expect(TranscriberBlockActionMenu.searchPlaceholder == "Search actions")
        let actions = sections.flatMap(\.actions)
        let titles = actions.map(\.title)
        #expect(titles.prefix(2) == ["Turn into", "Color"])
        #expect(titles.contains("Duplicate"))
        #expect(titles.contains("Move to"))
        #expect(titles.contains("Copy link to block"))
        #expect(titles.contains("Delete"))
        #expect(titles.contains("Ask about this block"))
        #expect(titles.contains("Improve writing"))
        let duplicate = try #require(actions.first { $0.title == "Duplicate" })
        #expect(duplicate.shortcut == TranscriberShortcut("d", .command))
        let move = try #require(actions.first { $0.title == "Move to" })
        #expect(move.shortcut == TranscriberShortcut("m", [.shift, .command]))
        #expect(move.children != nil)
        let copyLink = try #require(actions.first { $0.title == "Copy link to block" })
        #expect(copyLink.shortcut == TranscriberShortcut("l", [.option, .command]))
        let delete = try #require(actions.first { $0.title == "Delete" })
        #expect(delete.role == .destructive)
        #expect(delete.shortcut == TranscriberShortcut(key: .delete))
        let ask = try #require(actions.first { $0.title == "Ask about this block" })
        #expect(ask.shortcut == TranscriberShortcut("j", .command))
        let improve = try #require(actions.first { $0.title == "Improve writing" })
        #expect(improve.shortcut == nil)
        let turnInto = try #require(actions.first { $0.title == "Turn into" })
        #expect(turnInto.children?.first?.actions.map(\.title) == [
            "Text", "H1 Heading 1", "H2 Heading 2", "H3 Heading 3", "Bulleted list", "Numbered list",
            "To-do", "Quote", "Callout", "More types",
        ])
        let color = try #require(actions.first { $0.title == "Color" })
        #expect(color.children?.first?.actions.count == NotesTextColor.allCases.count)
        let filtered = TranscriberActionPanelLogic.filtered(sections, query: "duplicate")
        #expect(TranscriberActionPanelLogic.flattened(filtered).map(\.title) == ["Duplicate"])
    }

    @Test("A page of the block menu names its field as the first page does")
    func blockMenuPagesNameTheirField() {
        var panel = TranscriberActionPanel(pageTitle: "Turn into", sections: [], selectedID: nil,
                                           query: .constant(""), onRun: { _ in })
        panel.pagePlaceholder = TranscriberBlockActionMenu.searchPlaceholder
        #expect(panel.fieldPrompt == "Search actions")
    }

    @Test("Turn into and More types convert a block in place in one undo step")
    func turnIntoAndMoreTypesConvertBlock() throws {
        let turnSection = TranscriberBlockActionMenu.turnIntoSection()
        let more = try #require(turnSection.actions.first { $0.title == "More types" })
        #expect(more.children?.first?.actions.map(\.title) == ["Code block", "Toggle", "Divider"])
        var visited: [String] = []
        let sections = TranscriberBlockActionMenu.rootSections(perform: { visited.append($0) })
        let turnInto = try #require(sections.flatMap(\.actions).first { $0.title == "Turn into" })
        #expect(turnInto.children?.first?.actions.contains { $0.title == "More types" } == true)
        let harness = makeHarness(source: "Limit Friday's release.\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        controller.convertSelectedBlock(to: .heading2)
        #expect(controller.document.blocks[0].kind == .heading(level: 2))
        #expect(controller.document.blocks[0].plainText == "Limit Friday's release.")
        controller.convertSelectedBlock(to: .callout)
        #expect(controller.document.blocks[0].kind == .callout)
        controller.convertSelectedBlock(to: .codeBlock)
        #expect(controller.document.blocks[0].kind == .codeBlock)
        controller.convertSelectedBlock(to: .toggle)
        #expect(controller.document.blocks[0].kind == .toggle)
        // A divider holds no text, so the line keeps its text and the divider goes below it.
        controller.convertSelectedBlock(to: .divider)
        #expect(controller.document.blocks.map(\.kind) == [.toggle, .divider])
        #expect(controller.document.serialized().contains("<summary>Limit Friday's release.</summary>"))
        controller.convertSelectedBlock(to: .text)
        #expect(controller.document.blocks.map(\.kind) == [.paragraph, .divider])
        #expect(controller.document.blocks[0].plainText == "Limit Friday's release.")
        #expect(harness.controller.canUndo)
    }

    @Test("Turn into Divider replaces a line without text and one undo brings it back")
    func turnIntoDividerReplacesAnEmptyLine() {
        let harness = makeHarness(source: "- \n")
        defer { harness.tearDown() }
        let controller = harness.controller
        controller.convertSelectedBlock(to: .divider)
        // The caret goes to a line below, because a letter behind the dashes would undo the divider.
        #expect(controller.document.blocks.map(\.kind) == [.divider, .paragraph])
        type("Next", into: controller)
        #expect(controller.document.serialized() == "---\nNext\n")
        controller.undo()
        controller.undo()
        #expect(controller.document.serialized() == "- \n")
    }

    // MARK: - Board 4: slash inserter

    @Test("Slash inserter builds the two-column TranscriberActionPanel groups")
    func slashInserterUsesActionPanel() {
        let columns = TranscriberSlashInserterModel.columns(timeLabel: "08:27", people: ["Avery Quinn", "Jordan Vale"])
        #expect(columns.count == 2)
        #expect(columns[0].map(\.title) == ["Meeting", "Text"])
        #expect(columns[1].map(\.title) == ["Lists", "Other blocks"])
        let left = columns[0].flatMap(\.actions).map(\.title)
        #expect(left == ["Insert timestamp", "Action item for…", "Insert from transcript",
                         "Text", "H1 Heading 1", "H2 Heading 2", "H3 Heading 3"])
        let right = columns[1].flatMap(\.actions).map(\.title)
        #expect(right == ["Bulleted list", "Numbered list", "To-do", "Quote", "Callout", "Code block", "Toggle", "Divider"])
        let timestamp = columns[0].flatMap(\.actions).first { $0.title == "Insert timestamp" }
        #expect(timestamp?.valueText == "08:27")
        let actionItem = columns[0].flatMap(\.actions).first { $0.title == "Action item for…" }
        #expect(actionItem?.children?.first?.actions.map(\.title) == ["Avery Quinn", "Jordan Vale"])
        let filtered = TranscriberSlashInserterModel.columns(timeLabel: "08:27", people: [], query: "code")
        #expect(filtered[1].flatMap(\.actions).map(\.title) == ["Code block"])
        #expect(TranscriberSlashInserterModel.width == 486)
        #expect(TranscriberSlashInserterModel.searchPlaceholder == "Search blocks")
        #expect(TranscriberSlashInserterModel.command(for: "slash-timestamp") == .timestamp)
        #expect(TranscriberSlashInserterModel.command(for: "slash-owner-avery-quinn") == .actionItemFor("avery-quinn"))
    }

    @Test("Slash insert commands place timestamps, owners and transcript quotes")
    func slashInsertTimestampAndTranscriptQuote() throws {
        var document = NotesBlockDocument.parse("Summary line.\n\n\n")
        let blockID = document.blocks[0].id
        let timestamped = NotesBlockInteractions.insertingSlashCommand(.timestamp, in: document, blockID: blockID, playheadSeconds: 507)
        #expect(timestamped.serialized().contains("[08:27](#t=507)"))
        let existing = NotesBlockDocument.parse("Existing.\n\nPlaceholder.\n")
        let quote = NotesBlockInteractions.insertingSlashCommand(
            .transcriptQuote(text: "Let's keep the old exporter available until the migration is done.", seconds: 504),
            in: existing, blockID: existing.blocks[1].id
        )
        #expect(quote.serialized().contains("> Let's keep the old exporter available until the migration is done. [08:24](#t=504)"))
        let taskSource = NotesBlockDocument.parse("Placeholder.\n")
        let taskDoc = NotesBlockInteractions.insertingSlashCommand(.actionItemFor("jordan-vale"),
                                                                   in: taskSource, blockID: taskSource.blocks[0].id)
        #expect(taskDoc.serialized().contains("- [ ] @owner(jordan-vale)"))
        let bodySource = NotesBlockDocument.parse("Body.\n")
        let calloutDoc = NotesBlockInteractions.insertingSlashCommand(.block(.callout), in: bodySource, blockID: bodySource.blocks[0].id)
        #expect(calloutDoc.serialized().contains("> [!NOTE]"))
        let codeDoc = NotesBlockInteractions.insertingSlashCommand(.block(.codeBlock), in: bodySource, blockID: bodySource.blocks[0].id)
        #expect(codeDoc.serialized().contains("```"))
        let dividerDoc = NotesBlockInteractions.insertingSlashCommand(.block(.divider), in: bodySource, blockID: bodySource.blocks[0].id)
        #expect(dividerDoc.serialized().contains("---"))
        let toggleDoc = NotesBlockInteractions.insertingSlashCommand(.block(.toggle), in: bodySource, blockID: bodySource.blocks[0].id)
        #expect(toggleDoc.serialized().contains("<details>"))
        let harness = makeHarness(source: "Alpha.\n\nBeta.\n")
        defer { harness.tearDown() }
        harness.controller.insertSlashCommand(.timestamp, blockID: harness.controller.document.blocks[0].id, playheadSeconds: 507)
        #expect(harness.controller.document.serialized().contains("[08:27](#t=507)"))
        harness.controller.undo()
        #expect(harness.controller.document.serialized() == "Alpha.\n\nBeta.\n")
    }

    // MARK: - Board 5: selection bubble

    @Test("Selection bubble shows block type, marks, Ask and the four skills")
    func selectionBubbleFormatsSelection() {
        var model = SelectionBubbleModel()
        model.blockType = .todo
        model.activeMarks = [.bold]
        model.isVisible = true
        #expect(model.blockTypeTitle == "To-do")
        #expect(model.width == 460)
        #expect(SelectionBubbleSkill.allCases.map(\.title) == ["Improve writing", "Proofread", "Shorten", "Make action item"])
        #expect(SelectionBubbleMark.allCases.map(\.title) == ["Bold", "Italic", "Underline", "Strikethrough", "Inline code", "Link"])
        #expect(model.activeMarks.contains(.bold))
        #expect(SelectionBubbleSkill.improveWriting.writingSkill == .improveWriting)
        #expect(SelectionBubbleSkill.proofread.writingSkill == .proofread)
        #expect(SelectionBubbleSkill.shorten.writingSkill == .shorten)
        #expect(SelectionBubbleSkill.makeActionItem.writingSkill == nil)
        _ = TranscriberSelectionBubble(model: model, onBlockType: {}, onMark: { _ in }, onAsk: {}, onSkill: { _ in })
        let harness = makeHarness(source: "Check dictionary import on a clean Mac\n")
        defer { harness.tearDown() }
        harness.controller.selectText(inBlock: harness.controller.document.blocks[0].id, range: NSRange(location: 6, length: 10))
        #expect(harness.controller.currentBlockRange()?.selection == NSRange(location: 6, length: 10))
    }

    @Test("Selection marks toggle in one undo step and keep the selection")
    func selectionMarksToggleInOneUndoStep() throws {
        let harness = makeHarness(source: "Owner: Priya today.\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        let blockID = controller.document.blocks[0].id
        controller.selectText(inBlock: blockID, range: NSRange(location: 7, length: 5))
        controller.toggleMark(.bold)
        #expect(controller.document.serialized() == "Owner: **Priya** today.\n")
        #expect(controller.textView.selectedRange() == NSRange(location: 7, length: 5))
        controller.toggleMark(.italic)
        #expect(controller.document.serialized() == "Owner: ***Priya*** today.\n")
        controller.undo()
        #expect(controller.document.serialized() == "Owner: **Priya** today.\n")
        controller.undo()
        #expect(controller.document.serialized() == "Owner: Priya today.\n")
        controller.selectText(inBlock: blockID, range: NSRange(location: 7, length: 5))
        controller.wrapSelectionInLink(url: "https://example.com")
        #expect(controller.document.serialized() == "Owner: [Priya](https://example.com) today.\n")
        controller.undo()
        #expect(controller.document.serialized() == "Owner: Priya today.\n")
        let inline = try #require(NotesBlockDocument.parse("A **bold** word\n").blocks.first?.inline)
        #expect(inline.runs.contains { $0.text == "bold" && $0.styles.contains(.bold) })
    }

    @Test("Make action item turns the selection into a task inheriting the owner")
    func makeActionItemFromSelection() {
        let source = "- [ ] Draft release note @owner(avery-quinn)\n"
        let document = NotesBlockDocument.parse(source)
        let task = document.blocks[0]
        let updated = NotesBlockInteractions.makingActionItem(in: document, blockID: task.id,
                                                              inheritedOwnerSlug: "jordan-vale")
        #expect(updated.serialized().contains("- [ ] Draft"))
        #expect(updated.blocks[0].task?.ownerSlug == "avery-quinn")
        let plain = NotesBlockDocument.parse("Check dictionary import on a clean Mac.\n")
        let unowned = NotesBlockInteractions.makingActionItem(in: plain, blockID: plain.blocks[0].id,
                                                              inheritedOwnerSlug: "jordan-vale")
        #expect(unowned.blocks[0].kind == .task)
        #expect(unowned.blocks[0].text == "Check dictionary import on a clean Mac.")
        #expect(unowned.blocks[0].task?.ownerSlug == "jordan-vale")
        #expect(unowned.serialized().contains("- [ ] Check dictionary import on a clean Mac. @owner(jordan-vale)"))
    }

    // MARK: - Board 6: Review card and Ask

    @Test("Suggestion Accept replaces only the selected text in one undo step")
    func suggestionAcceptReplacesSelectionOnly() async throws {
        let model = NotesSuggestionModel { _, _ in "clear" }
        let harness = makeHarness(source: "Check dictionary import on a clean Mac.\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        let blockID = controller.document.blocks[0].id
        await model.request(skill: .improveWriting, selection: "clean", blockID: blockID,
                            range: NSRange(location: 29, length: 5), config: AppConfig())
        let proposal = try #require(model.proposal)
        #expect(proposal.skillTitle == "Improve writing")
        #expect(proposal.proposedText == "clear")
        controller.acceptSuggestion(blockID: blockID, range: proposal.range, replacement: proposal.proposedText)
        #expect(controller.document.serialized() == "Check dictionary import on a clear Mac.\n")
        controller.undo()
        #expect(controller.document.serialized() == "Check dictionary import on a clean Mac.\n")
        #expect(NotesBlockInteractions.replacingPlainText(in: "Check dictionary import on a clean Mac.",
                                                          range: NSRange(location: 29, length: 5),
                                                          with: "clear") == "Check dictionary import on a clear Mac.")
    }

    /// Accept closed the card and changed nothing when the line was typed in meanwhile.
    @Test("An answer to a line typed in meanwhile keeps what was typed", arguments: [true, false])
    func suggestionAcceptAfterTyping(changesTheText: Bool) async throws {
        let model = NotesSuggestionModel { request, _ in "Improved " + request.selection }
        let session = NotesBlockEditorSession(markdown: "Point one\n", width: 720, hidesChapterLines: false, suggestionModel: model)
        let view = session.controller.textView
        session.requestSkill(.blockImprove, blockID: session.document.blocks[0].id)
        for _ in 0..<200 where model.proposal == nil { try await Task.sleep(for: .milliseconds(5)) }
        let proposal = try #require(model.proposal)
        view.insertText(changesTheText ? "J" : "\nPoint two", replacementRange: changesTheText ? NSRange(location: 0, length: 1) : NSRange(location: 9, length: 0))
        session.acceptSuggestion(proposal)
        #expect(model.proposal == nil)
        #expect(session.document.serialized() == (changesTheText ? "Joint one\n\nImproved Point one\n" : "Improved Point one\nPoint two\n"))
        session.controller.undo()
        #expect(session.document.serialized() == (changesTheText ? "Joint one\n" : "Point one\nPoint two\n"))
    }

    @Test("The place of an answer is only taken where its text stands once and alone")
    func placeOfAnAnswer() {
        func place(_ original: String, _ range: NSRange?, _ shown: String) -> NSRange? {
            NotesBlockInteractions.placeOfSuggestion(from: original, range: range, in: shown)
        }
        #expect(place("plan", NSRange(location: 4, length: 4), "The plan, a plan") == NSRange(location: 4, length: 4))
        #expect(place("plan", nil, "The plan stands") == NSRange(location: 4, length: 4))
        #expect(place("plan", NSRange(location: 0, length: 4), "The plan, a plan") == nil)
        #expect(place("plan", nil, "The planning") == nil)
        #expect(place("plan", NSRange(location: 40, length: 4), "Gone") == nil)
    }

    @Test("Suggestion Discard preserves the original text")
    func suggestionDiscardKeepsOriginal() async throws {
        let model = NotesSuggestionModel { _, _ in "clear" }
        let harness = makeHarness(source: "Check dictionary import on a clean Mac.\n")
        defer { harness.tearDown() }
        let blockID = harness.controller.document.blocks[0].id
        await model.request(skill: .proofread, selection: "clean", blockID: blockID,
                            range: NSRange(location: 29, length: 5), config: AppConfig())
        #expect(model.proposal != nil)
        model.discard()
        #expect(model.proposal == nil)
        #expect(model.state == .idle)
        #expect(harness.controller.document.serialized() == "Check dictionary import on a clean Mac.\n")
    }

    /// The card promised that the text stays here while it went to another computer in the network.
    @Test("Ollama and LM Studio count as this Mac only with a local address", arguments: [
        ("", true), ("http://localhost:4000", true), ("http://LOCALHOST:4000/v1", true), ("http://127.0.0.1:4000", true), ("http://[::1]:4000", true),
        ("http://192.168.1.20:4000", false), ("http://studio.local:4000", false), ("https://localhost.example.com", false),
        ("http://localhost@example.com", false), ("no address", false),
    ])
    func localServersNeedALocalAddress(address: String, isHere: Bool) {
        var config = AppConfig()
        config.ollamaURL = address
        config.lmStudioURL = address
        for provider in [MeetingSummaryBackendOption.ollama, .lmStudio] {
            config.meetingSummaryBackend = provider.backend
            let label = NotesSuggestionProvider.label(config: config)
            #expect(label == (isHere ? NotesSuggestionProvider.onThisMac : "Ask · \(provider.label)"))
            #expect(ChatModelCatalog.badges(provider: provider, model: "test", contextTokens: nil, config: config).contains(.onThisMac) == isHere)
        }
    }

    @Test("Suggestions use the app Ask model and label on-device as Ask On this Mac")
    func suggestionUsesAskOnThisMacModel() async throws {
        var localConfig = AppConfig()
        localConfig.meetingSummaryBackend = MeetingSummaryBackendOption.gemmaMLX.backend
        #expect(NotesSuggestionProvider.label(config: localConfig) == "Ask · On this Mac")
        var hostedConfig = AppConfig()
        hostedConfig.meetingSummaryBackend = MeetingSummaryBackendOption.chatGPT.backend
        #expect(NotesSuggestionProvider.label(config: hostedConfig) == "Ask · ChatGPT")
        #expect(!ChatModelCatalog.runsOnThisMac(.anthropic, config: hostedConfig))
        var captured: NotesSuggestionRequest?
        let model = NotesSuggestionModel { request, _ in
            captured = request
            return "Tightened text."
        }
        await model.request(skill: .shorten, selection: "This is a long sentence that can be shorter.",
                            context: "Decisions", blockID: UUID(), range: nil, config: localConfig)
        #expect(captured?.skill == .shorten)
        #expect(captured?.selection == "This is a long sentence that can be shorter.")
        #expect(model.proposal?.providerLabel == "Ask · On this Mac")
        #expect(model.proposal?.skillTitle == "Shorten")
        #expect(NotesWritingSkill.improveWriting.title == "Improve writing")
        #expect(NotesWritingSkill.blockImprove.title == "Improve writing")
        let failing = NotesSuggestionModel { _, _ in throw MeetingTextGenerationError.emptyResponse }
        await failing.request(skill: .proofread, selection: "x", config: localConfig)
        if case .failed(_, _, let message) = failing.state {
            #expect(!message.isEmpty)
        } else {
            Issue.record("Expected a failure state")
        }
    }

    @Test("Regenerated summaries preview in the same card before replacing notes")
    func regenerateSummaryPreviewsInCard() async throws {
        var config = AppConfig()
        config.meetingSummaryBackend = MeetingSummaryBackendOption.gemmaMLX.backend
        let model = NotesSuggestionModel { _, _ in "unused" }
        let previous = "## Summary\nOld summary.\n"
        let generated = "## Summary\nNew summary.\n"
        let proposal = model.previewSummaryRegeneration(generatedNotes: generated, previousNotes: previous, config: config)
        #expect(proposal.isSummaryPreview)
        #expect(proposal.skillTitle == "Regenerate summary")
        #expect(proposal.providerLabel == "Ask · On this Mac")
        #expect(proposal.proposedText == generated)
        #expect(model.proposal?.previousNotes == previous)
        let accepted = try #require(model.acceptSummary())
        #expect(accepted.generated == generated)
        #expect(accepted.previous == previous)
        #expect(model.state == .idle)
        let discarded = model.previewSummaryRegeneration(generatedNotes: generated, previousNotes: previous, config: config)
        #expect(discarded.originalText == previous)
        model.discardSummary()
        #expect(model.state == .idle)
    }

    // MARK: - Board 7: tasks and chips

    @Test("Action item chips edit owner, due and checkbox in place through the panel")
    func actionItemChipsEditInPlace() throws {
        let source = "- [ ] Draft release note @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)\n"
        let harness = makeHarness(source: source)
        defer { harness.tearDown() }
        let controller = harness.controller
        let task = try #require(controller.document.taskItems().first)
        controller.setOwner(blockID: task.blockID, ownerSlug: "jordan-vale")
        #expect(controller.document.serialized() == "- [ ] Draft release note @owner(jordan-vale) @due(2025-10-09) [08:41](#t=521)\n")
        controller.setDueDate(blockID: task.blockID, dueDate: "2025-10-10")
        #expect(controller.document.serialized().contains("@due(2025-10-10)"))
        controller.setDueDate(blockID: task.blockID, dueDate: "10/10/2025")
        #expect(controller.document.serialized().contains("@due(2025-10-10)"))
        controller.toggleTask(blockID: task.blockID)
        #expect(controller.document.serialized().hasPrefix("- [x] Draft release note"))
        #expect(controller.document.serialized().contains("[08:41](#t=521)"))
        let reference = MeetingBrowserLogic.parseDate("2025-10-09T10:23:00") ?? Date(timeIntervalSince1970: 1_759_993_380)
        let calendar = Calendar(identifier: .gregorian)
        #expect(TranscriberActionItemRowLogic.dueLabel(isoDate: "2025-10-09", reference: reference, calendar: calendar, locale: Locale(identifier: "en_150")) == "Today")
        #expect(TranscriberActionItemRowLogic.dueLabel(isoDate: "2025-10-10", reference: reference, calendar: calendar, locale: Locale(identifier: "en_150")) == "Fri 10 Oct")
        #expect(TranscriberActionItemRowLogic.dueLabel(isoDate: "2025-10-08", reference: reference, calendar: calendar, locale: Locale(identifier: "en_150")) == "8 Oct")
        #expect(NotesEditorMetrics.taskOwnerChipWidth == 120)
        #expect(NotesEditorMetrics.taskDueChipWidth == 90)
        #expect(NotesEditorMetrics.chipHeight == 22)
    }

    @Test("Owner groups derive from meeting people then first-seen task order")
    func ownerGroupsDeriveFromTasks() {
        let source = """
        - [ ] Triage the inbox
        - [ ] Book the room @owner(jordan-vale)
        - [x] Draft notes @owner(avery-quinn)
        - [ ] External follow-up @owner(casey-moreno)
        """
        let document = NotesBlockDocument.parse(source)
        #expect(document.taskItems().count == 4)
        #expect(document.taskProgress() == NotesTaskProgress(completed: 1, total: 4))
        #expect(document.taskProgress().label == "1 of 4 complete")
        let groups = document.ownerGroups(people: ["Avery Quinn", "Jordan Vale", "Sam Ortega"])
        #expect(groups.map(\.displayName) == ["Avery Quinn", "Jordan Vale", "Unassigned", "Casey Moreno"])
        #expect(groups[0].progress == NotesTaskProgress(completed: 1, total: 1))
        #expect(groups[2].slug == nil)
        #expect(NotesTaskMetadata.slug(for: "Avery Quinn") == "avery-quinn")
        #expect(NotesTaskMetadata.slug(for: "  Sam  Ortega-Smith ") == "sam-ortega-smith")
    }

    /// Guards against a nested task left out of the count, and against room put above it that
    /// separates it from the task it belongs to.
    @Test("A nested task counts, and stands under its task without a gap of its own")
    func nestedTasksCountWithoutAGap() {
        let source = """
        - [ ] One
        - [x] Two
          - [x] Nested done
          - [ ] Nested open
        """
        let document = NotesBlockDocument.parse(source)
        #expect(document.taskItems().count == 2)
        #expect(document.taskProgress() == NotesTaskProgress(completed: 2, total: 4))
        #expect(document.taskProgress().label == "2 of 4 complete")
        let font = AppFonts.font(size: NotesEditorMetrics.bodySize)
        #expect(NotesEditorLayout.room(for: .opaque(.nestedList), after: .task, font: font).before == 0)
        #expect(NotesEditorLayout.room(for: .opaque(.looseList), after: .task, font: font).before > 0)
    }

    @Test("Flat and grouped task presentations derive from tasks without changing Markdown")
    func flatAndGroupedTaskPresentations() {
        let source = """
        - [ ] Draft the release note @owner(avery-quinn)
        - [ ] Attach a sample export @owner(avery-quinn)
        - [ ] Check dictionary import on a clean Mac @owner(jordan-vale)
        - [x] Confirm the six partner teams @owner(riley-park)
        """
        let document = NotesBlockDocument.parse(source)
        let flat = document.taskItems().map(\.text)
        let groups = document.ownerGroups(people: ["Avery Quinn", "Jordan Vale", "Riley Park"])
        #expect(flat.count == 4)
        #expect(groups.map(\.displayName) == ["Avery Quinn", "Jordan Vale", "Riley Park"])
        #expect(groups.map { $0.tasks.count } == [2, 1, 1])
        #expect(document.serialized() == source)
        let session = NotesBlockEditorSession(markdown: source, width: 720)
        session.people = ["Avery Quinn", "Jordan Vale", "Riley Park"]
        session.grouped = true
        session.toggleGroup("avery-quinn")
        #expect(session.collapsedGroups.contains("avery-quinn"))
        session.toggleGroup("avery-quinn")
        #expect(!session.collapsedGroups.contains("avery-quinn"))
        #expect(session.document.serialized() == source)
        let added = NotesBlockInteractions.insertingTask(in: document, taskBlockID: document.blocks[0].id,
                                                         ownerSlug: "avery-quinn")
        #expect(added.document.serialized().contains("- [ ] @owner(avery-quinn)"))
        #expect(added.document.taskProgress().label == "1 of 5 complete")
    }

    @Test("Timestamp links seek the player and format clock labels")
    func timestampLinkSeeksPlayer() throws {
        #expect(NotesTimestampLink.format(seconds: 521) == "08:41")
        let link = try #require(NotesTimestampLink.parse(label: "08:41", destination: "#t=521"))
        #expect(link.seconds == 521)
        #expect(link.markdown == "[08:41](#t=521)")
        #expect(NotesTimestampLink.parse(label: "08:41", destination: "https://example.com") == nil)
        #expect(TranscriberTimeLinkLogic.accessibilityLabel(time: "08:41", verb: .seek) == "Seek from 08:41")
        #expect(TranscriberTimeLinkLogic.accessibilityLabel(time: "03:45", verb: .play) == "Play from 03:45")
        #expect(TranscriptPlayback.relativeOffset("08:24") == 504)
        let document = NotesBlockDocument.parse(self.boardNotes)
        let firstDecision = try #require(document.blocks.first { if case .numberedList = $0.kind { return true }; return false })
        #expect(firstDecision.timestampLink?.seconds == 225)
        #expect(firstDecision.timestampLink?.display == "03:45")
        let task = try #require(document.taskItems().first)
        #expect(task.timestamp?.seconds == 521)
        #expect(task.ownerSlug == "avery-quinn")
        #expect(task.dueDate == "2025-10-09")
    }

    // MARK: - Board 9: visible actions and action bars

    @Test("Each tab shows only its own actions, so Copy and Ask stay once in the header")
    func tabActionsBelongToTheirTab() {
        func titles(_ mode: MeetingDocumentMode, hasTemplateChange: Bool = false) -> [String] {
            MeetingTabAction.actions(for: mode).map { $0.title(hasTemplateChange: hasTemplateChange) }
        }
        #expect(titles(.notes) == ["Template", "Regenerate summary", "Export"])
        #expect(titles(.notes, hasTemplateChange: true) == ["Template", "Apply template", "Export"])
        #expect(titles(.transcript) == ["Add to notes", "Export"])
        #expect(NotesEditorMetrics.pageActionsRowHeight == 48)
        #expect(NotesEditorMetrics.pageActionHeight == 28)
        #expect(NotesEditorMetrics.actionFooterHeight == 38)
    }

    @Test("The meeting page builds its tab row from the tab actions and nothing else")
    func tabRowDrawsOnlyTabActions() throws {
        let source = try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/meeting-detail-view.swift"), encoding: .utf8)
        // The row draws the page actions on one line, or on two in a column too tight for one,
        // and no other view draws them. The one builder takes them from the enum.
        #expect(source.components(separatedBy: "TranscriberPageActions(").count == 4)
        #expect(source.components(separatedBy: "TranscriberPageAction(").count == 2)
        #expect(source.contains("return MeetingTabAction.actions(for: mode, offersAddNotes: offersAddNotes).map { action in"))
    }

    @Test("Add to notes writes the excerpt as a quote with its seek link")
    func transcriptExcerptQuote() {
        let quote = MeetingTranscriptExcerpt.quoteBlock(excerpt: "Let's keep the old exporter available.", timestamp: "08:24", seconds: 504)
        #expect(quote == "> Let's keep the old exporter available. [08:24](#t=504)")
        let parsed = NotesBlockDocument.parse("## Summary\nShip Friday.\n\n\(quote)\n")
        #expect(parsed.serialized() == "## Summary\nShip Friday.\n\n\(quote)\n")
        #expect(parsed.blocks.contains { $0.kind == .quote && $0.timestampLink?.seconds == 504 })
        #expect(TranscriberMatchCount.findPosition(1, count: 4) == "2 of 4")
    }

    // MARK: - Undo, IME, VoiceOver, Reduce Motion, narrow

    @Test("Undo and redo across blocks restore selection in one step")
    func undoRedoAcrossBlocks() throws {
        let harness = makeHarness(source: "Alpha.\n\nBeta.\n\nGamma.\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        let manager = controller.notesUndoManager
        let selection = NSRange(location: 7, length: 4)
        controller.textView.setSelectedRange(selection)
        controller.moveBlock(blockID: controller.document.blocks[0].id, to: .init(title: "Position 3", index: 2, ownerSlug: nil))
        #expect(controller.document.serialized() == "Beta.\n\nGamma.\n\nAlpha.\n")
        #expect(controller.canUndo)
        controller.undo()
        #expect(controller.document.serialized() == "Alpha.\n\nBeta.\n\nGamma.\n")
        #expect(controller.textView.selectedRange() == selection)
        #expect(controller.canRedo)
        _ = manager
        controller.redo()
        #expect(controller.document.serialized() == "Beta.\n\nGamma.\n\nAlpha.\n")
        #expect(controller.textView.selectedRange() == NSRange(location: 0, length: 4))
    }

    @Test("Undo in the notes never takes back a step of the window, such as a moved meeting")
    func undoStaysInTheNotes() {
        let harness = makeHarness(source: threeParagraphs)
        defer { harness.tearDown() }
        let controller = harness.controller
        var moved = true
        let shared = harness.undoHost.manager
        shared.beginUndoGrouping()
        shared.registerUndo(withTarget: harness.undoHost) { _ in moved = false }
        shared.endUndoGrouping()
        #expect(shared.canUndo)
        #expect(!controller.canUndo)
        controller.undo()
        #expect(moved)
        #expect(shared.canUndo)
    }

    @Test("IME composition survives styling and autosave until commit")
    func imeCompositionSurvivesStylingAndAutosave() {
        var published: [String] = []
        let harness = makeHarness(source: "## Summary\nThe team agreed.\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        controller.onMarkdownChange = { published.append($0) }
        let textView = controller.textView
        controller.placeCaret(inBlock: controller.document.blocks[1].id, offset: 16)
        let caret = textView.selectedRange().location
        textView.setMarkedText("にほん", selectedRange: NSRange(location: 3, length: 0),
                               replacementRange: NSRange(location: caret, length: 0))
        controller.handleTextChange()
        #expect(textView.hasMarkedText())
        #expect(published.isEmpty)
        #expect(controller.isRestyleDeferred)
        controller.applyStylesPreservingSelection()
        #expect(textView.hasMarkedText())
        #expect(controller.isRestyleDeferred)
        #expect(published.isEmpty)
        textView.unmarkText()
        controller.handleTextChange()
        #expect(!textView.hasMarkedText())
        #expect(!controller.isRestyleDeferred)
        #expect(published.count == 1)
        #expect(controller.document.serialized().contains("にほん"))
    }

    @Test("VoiceOver labels cover blocks, handles, chips and drag")
    func voiceOverLabelsCoverBlocksHandlesAndDrag() throws {
        let source = """
        ## Summary
        Body text.

        - [ ] Draft release note @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)

        ---
        """
        let harness = makeHarness(source: source)
        defer { harness.tearDown() }
        let controller = harness.controller
        let expectedRoles: [NotesBlockAccessibilityRole] = [.heading, .paragraph, .task, .divider]
        #expect(controller.document.blocks.count == expectedRoles.count)
        for index in controller.document.blocks.indices {
            #expect(controller.accessibilityRole(forBlockAt: index) == expectedRoles[index])
            let label = try #require(controller.accessibilityLabel(forBlockAt: index))
            let range = try #require(controller.displayRange(forBlockAt: index))
            if range.length > 0 {
                #expect(controller.accessibilityAttribute(at: range.location) == label)
            }
        }
        let taskLabel = try #require(controller.accessibilityLabel(forBlockAt: 2))
        #expect(taskLabel.contains("Task, unchecked, Draft release note"))
        #expect(taskLabel.contains("owner avery-quinn"))
        #expect(taskLabel.contains("due 2025-10-09"))
        #expect(taskLabel.contains("timestamp 08:41"))
        #expect(NotesBlockHandleLogic.accessibilityLabel(for: "Insert block", blockName: "Draft release note") == "Insert block, Draft release note")
        #expect(NotesBlockHandleLogic.accessibilityLabel(for: "Block actions", blockName: "Draft release note") == "Block actions, Draft release note")
        #expect(TranscriberActionItemRowLogic.accessibilityLabel(owner: "Avery Quinn", due: "Today", timestamp: "08:41") == "Owner Avery Quinn, Due Today, Seek from 08:41")
        #expect(controller.accessibilityLabel(forBlockAt: 3) == "Divider")
    }

    @Test("Reduce Motion snaps every editor transition without changing behaviour")
    func reduceMotionSkipsAnimations() {
        #expect(NotesBlockMotion.revealDuration(reduceMotion: true) == 0)
        #expect(NotesBlockMotion.panelDuration(reduceMotion: true) == 0)
        #expect(NotesBlockMotion.reorderDuration(reduceMotion: true) == 0)
        #expect(NotesBlockMotion.dragTilt(reduceMotion: true) == 0)
        #expect(NotesBlockMotion.dropIndicatorHeight(reduceMotion: true) > 0)
        #expect(NotesBlockMotion.revealDuration(reduceMotion: false) > 0)
        #expect(NotesBlockMotion.dragTilt(reduceMotion: false) == 1)
        #expect(NotesBlockMotion.dropIndicatorHeight(reduceMotion: false) == 2)
        var bubble = SelectionBubbleModel()
        bubble.reduceMotion = true
        #expect(bubble.reduceMotion)
        #expect(NotesBlockMotion.dropIndicatorHeight(reduceMotion: true) < NotesBlockMotion.dropIndicatorHeight(reduceMotion: false))
        let session = NotesBlockEditorSession(markdown: "Alpha.\n", width: 720)
        #expect(!session.controller.reduceMotion)
        session.reduceMotion = true
        #expect(session.reduceMotion)
        #expect(session.controller.reduceMotion)
        _ = TranscriberBlockHandle(blockName: "Summary", isVisible: true, isActive: false,
                              onInsert: {}, onActions: {}, reduceMotion: true)
    }

    @Test("Narrow layout fits without horizontal scroll and keeps all commands")
    func narrowLayoutFitsWithoutHorizontalScroll() {
        #expect(NotesEditorMetrics.narrowToolbarWidth == 624)
        #expect(NotesEditorMetrics.narrowContentWidth == 624)
        #expect(NotesEditorMetrics.proseWidth == 720)
        #expect(NotesEditorMetrics.toolbarHeight == 32)
        #expect(NotesEditorMetrics.toolbarWidth == 760)
        #expect(NotesEditorMetrics.toolbarCorner == 8)
        #expect(MeetingPageLayout.contentColumnWidth(available: 671, factor: 1) == 623)
        #expect(MeetingPageLayout.contentColumnWidth(available: 472, factor: 1) == 472 - 2 * MeetingPageLayout.headerHorizontalPadding(width: 472, factor: 1))
        #expect(MeetingPageLayout.isNarrow(width: 740, factor: 1))
        let compact = NotesToolbarModel(isCompact: true)
        #expect(Set(compact.allCommands.map(\.id)) == Set(NotesToolbarModel(isCompact: false).allCommands.map(\.id)))
        #expect(compact.allCommands.contains(.insertBlock(.bulletedList)))
        #expect(compact.allCommands.contains(.insertBlock(.todo)))
        #expect(compact.allCommands.contains(.insertTimestamp))
        #expect(compact.primaryCommands.contains(.ask))
        let session = NotesBlockEditorSession(markdown: "Narrow notes.\n", width: 624)
        session.isNarrow = true
        let model = session.toolbarModel(compact: true)
        #expect(model.isCompact)
        #expect(model.primaryCommands.contains(.moreFormatting))
    }

    // MARK: - Search highlight and previews

    @Test("Notes search target renders through the shared search highlight")
    func notesSearchUsesSharedHighlight() throws {
        let terms = TranscriberSearchHighlightLogic.terms(in: "beta")
        #expect(terms == ["beta"])
        let ranges = TranscriberSearchHighlightLogic.ranges(in: "The Quillet Beta ships.", terms: terms)
        #expect(ranges.count == 1)
        #expect(TranscriberSearchHighlightLogic.occurrenceCount(in: "Beta beta", terms: terms) == 2)
        #expect(TranscriberMatchCount.label(2) == "2 matches")
        #expect(TranscriberMatchCount.label(1) == "1 match")
        let harness = makeHarness(source: "The Quillet Beta ships Friday.\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        controller.searchTerms = terms
        let storage = try #require(controller.textView.textStorage)
        let location = (controller.textView.string as NSString).range(of: "Beta").location
        #expect(location != NSNotFound)
        let background = storage.attribute(.backgroundColor, at: location, effectiveRange: nil) as? NSColor
        #expect(background == NSColor(TranscriberSearchHighlightLogic.matchBackground))
        let foreground = storage.attribute(.foregroundColor, at: location, effectiveRange: nil) as? NSColor
        #expect(foreground == NSColor(TranscriberSearchHighlightLogic.matchInk))
        #expect(controller.document.serialized() == "The Quillet Beta ships Friday.\n")
    }

    @Test("Selection plate, citation and playback states stay separate from search highlight")
    func selectionPlateIsSeparateFromSearchHighlight() {
        let search = NSColor(TranscriberSearchHighlightLogic.matchBackground)
        let selection = NSColor(TranscriberTheme.textSelection)
        let citation = NSColor(TranscriberTheme.surfacePrimary)
        #expect(search != selection)
        #expect(selection != citation)
        #expect(TranscriberTheme.searchHighlightOpacity == TranscriberTheme.accentTintHover)
        #expect(TranscriberSearchHighlightLogic.matchInk == TranscriberTheme.textPrimary)
        let harness = makeHarness(source: "One cited block.\n\nTwo plain block.\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        controller.citationBlockID = controller.document.blocks[0].id
        let storage = controller.textView.textStorage
        let citationColor = storage?.attribute(.backgroundColor, at: 0, effectiveRange: nil) as? NSColor
        #expect(citationColor == citation)
        let selectedBackground = controller.textView.selectedTextAttributes[.backgroundColor] as? NSColor
        #expect(selectedBackground == selection)
        #expect(selectedBackground != search)
    }

    @Test("Read-only notes previews remain for lists and imports")
    func notesPreviewUsesRemain() {
        let view = MeetingNotesView(markdown: "## Summary\nRead-only preview.\n")
        _ = view.body
        let attributed = MeetingNotesView.inline("Shipped **today** as agreed")
        #expect(String(attributed.characters) == "Shipped today as agreed")
        #expect(attributed.runs.contains { $0.inlinePresentationIntent == .stronglyEmphasized })
        #expect(MeetingNotesCheckbox.toggled("- [ ] Draft", line: 0) == "- [x] Draft")
        let meeting = MeetingRecord(id: 1, title: "Fixture", startTime: "2025-10-09T10:23:00",
                                    durationSeconds: 1_920, rawTranscript: "[00:00] Speaker: hi",
                                    formattedNotes: "## Summary\nAI notes.\n", wordCount: 2, folderID: nil,
                                    status: .completed, manualNotes: "## My notes\nManual notes.\n")
        #expect(MeetingDetailView.showsNotesSwitch(for: meeting, showsMyNotes: false, summaryEdited: false))
        #expect(MeetingDetailView.notesContent(for: meeting, showsMyNotes: false).contains("AI notes"))
        #expect(MeetingDetailView.notesContent(for: meeting, showsMyNotes: true).contains("Manual notes"))
        #expect(MeetingDetailView.notesSource(for: meeting, showsMyNotes: true) == .manual)
    }

    @Test("Continuous selection crosses blocks and survives a style refresh")
    func continuousSelectionAcrossBlocks() {
        let source = "First block.\n\nSecond block with **bold**.\n\nThird block.\n"
        let harness = makeHarness(source: source)
        defer { harness.tearDown() }
        let controller = harness.controller
        let total = (controller.textView.string as NSString).length
        let selection = NSRange(location: 2, length: total - 4)
        controller.textView.setSelectedRange(selection)
        #expect(controller.textView.selectedRange().length > (controller.document.blocks[0].renderedText as NSString).length)
        controller.applyStylesPreservingSelection()
        #expect(controller.textView.selectedRange() == selection)
        #expect(controller.document.serialized() == source)
        #expect(controller.textView.string == "First block.\nSecond block with bold.\nThird block.")
    }

    @Test("Marked text survives block styling and is never serialized mid composition")
    func markedTextSurvivesBlockStyling() {
        var published: [String] = []
        let harness = makeHarness(source: "## Summary\nThe team agreed.\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        controller.onMarkdownChange = { published.append($0) }
        let textView = controller.textView
        controller.placeCaret(inBlock: controller.document.blocks[1].id, offset: 16)
        let caret = textView.selectedRange().location
        textView.setMarkedText("かな", selectedRange: NSRange(location: 2, length: 0),
                               replacementRange: NSRange(location: caret, length: 0))
        controller.handleTextChange()
        #expect(textView.hasMarkedText())
        #expect(textView.markedRange().length == 2)
        controller.applyStylesPreservingSelection()
        #expect(textView.hasMarkedText())
        #expect(textView.markedRange().length == 2)
        #expect(published.isEmpty)
        textView.unmarkText()
        controller.handleTextChange()
        #expect(!textView.hasMarkedText())
        #expect(published.count == 1)
        #expect(controller.document.serialized().contains("かな"))
    }

    // MARK: - Review fixes

    @Test("Copy link anchor lands inside modeled blocks and keeps pending edits")
    func blockAnchorKeepsKindAndPendingEdits() throws {
        let harness = makeHarness(source: "- [ ] Draft release note\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        let textView = controller.textView
        let taskID = controller.document.blocks[0].id
        controller.placeCaret(inBlock: taskID, offset: 18)
        textView.insertText(" today", replacementRange: textView.selectedRange())
        controller.handleTextChange()
        #expect(controller.document.blocks[0].isDirty)
        let anchored = NotesBlockInteractions.addingBlockAnchor(in: controller.document, blockID: taskID)
        let serialized = anchored.document.serialized()
        #expect(serialized == "- [ ] <a id=\"b1\"></a>Draft release note today\n")
        let reparsed = NotesBlockDocument.parse(serialized)
        #expect(reparsed.blocks[0].kind == .task)
        #expect(reparsed.blocks[0].inline?.anchors.contains { $0.id == "b1" } == true)
        #expect(reparsed.blocks[0].renderedText == "Draft release note today")

        let quoteDoc = NotesBlockDocument.parse("> Quoted line\n")
        let quoted = NotesBlockInteractions.addingBlockAnchor(in: quoteDoc, blockID: quoteDoc.blocks[0].id)
        #expect(quoted.document.serialized() == "> <a id=\"b1\"></a>Quoted line\n")
        let quoteReload = NotesBlockDocument.parse(quoted.document.serialized())
        #expect(quoteReload.blocks[0].kind == .quote)
        #expect(NotesBlockInteractions.existingAnchorIDs(in: quoteReload) == ["b1"])

        let calloutDoc = NotesBlockDocument.parse("> [!NOTE]\n> Body line\n")
        let calloutAnchored = NotesBlockInteractions.addingBlockAnchor(in: calloutDoc, blockID: calloutDoc.blocks[0].id)
        #expect(calloutAnchored.document.serialized() == "> [!NOTE]\n> <a id=\"b1\"></a>Body line\n")
        #expect(NotesBlockDocument.parse(calloutAnchored.document.serialized()).blocks[0].kind == .callout)

        let codeDoc = NotesBlockDocument.parse("```\nlet beta = 1\n```\n")
        let codeAnchored = NotesBlockInteractions.addingBlockAnchor(in: codeDoc, blockID: codeDoc.blocks[0].id)
        // A tag in the code would be code someone else reads or runs, so it stands above the block.
        #expect(codeAnchored.document.serialized() == "<a id=\"b1\"></a>\n```\nlet beta = 1\n```\n")
        #expect(NotesBlockDocument.parse(codeAnchored.document.serialized()).blocks.map(\.kind) == [.paragraph, .codeBlock])

        let toggleDoc = NotesBlockDocument.parse("<details>\n<summary>Details</summary>\n\nToggle body.\n</details>\n")
        let toggleAnchored = NotesBlockInteractions.addingBlockAnchor(in: toggleDoc, blockID: toggleDoc.blocks[0].id)
        let toggleReload = NotesBlockDocument.parse(toggleAnchored.document.serialized())
        #expect(toggleReload.blocks[0].kind == .toggle)
        #expect(toggleReload.blocks[0].toggle?.opening == "<details id=\"b1\">")
        #expect(toggleReload.blocks[0].toggle?.body == "Toggle body.")
        #expect(NotesBlockInteractions.addingBlockAnchor(in: toggleReload, blockID: toggleReload.blocks[0].id).anchorID == "b1")
        #expect(toggleReload.blocks[0].toggle?.summary == "Details")

        let dividerDoc = NotesBlockDocument.parse("Alpha.\n\n---\n")
        let dividerID = try #require(dividerDoc.blocks.last?.id)
        let dividerAnchored = NotesBlockInteractions.addingBlockAnchor(in: dividerDoc, blockID: dividerID)
        let dividerReload = NotesBlockDocument.parse(dividerAnchored.document.serialized())
        #expect(dividerReload.blocks.contains { $0.kind == .divider })
        #expect(NotesBlockInteractions.existingAnchorIDs(in: dividerReload) == ["b1"])
    }

    @Test("Adding a task at the end of a note without a trailing newline keeps the list intact")
    func insertingTaskAtEndWithoutTrailingNewline() {
        let document = NotesBlockDocument.parse("- [ ] a\n- [ ] b")
        let added = NotesBlockInteractions.insertingTask(in: document, taskBlockID: nil, ownerSlug: nil)
        #expect(added.document.serialized() == "- [ ] a\n- [ ] b\n- [ ] ")
        let reparsed = NotesBlockDocument.parse(added.document.serialized())
        #expect(reparsed.taskItems().count == 3)
        #expect(reparsed.taskItems().last?.text == "")
        let trailing = NotesBlockDocument.parse("- [ ] a\n- [ ] b\n")
        let addedWithNewline = NotesBlockInteractions.insertingTask(in: trailing, taskBlockID: nil, ownerSlug: nil)
        #expect(addedWithNewline.document.serialized() == "- [ ] a\n- [ ] b\n- [ ] \n")
    }

    @Test("Turn into Quote and Callout keeps inline marks")
    func turnIntoQuoteAndCalloutKeepsMarks() {
        let source = "Ship the **beta** on *Friday* with [notes](https://example.com).\n"
        let document = NotesBlockDocument.parse(source)
        let blockID = document.blocks[0].id
        let quote = NotesBlockInteractions.convertingBlock(in: document, blockID: blockID, to: .quote)
        #expect(quote.serialized() == "> Ship the **beta** on *Friday* with [notes](https://example.com).\n")
        let callout = NotesBlockInteractions.convertingBlock(in: document, blockID: blockID, to: .callout)
        #expect(callout.serialized() == "> [!NOTE]\n> Ship the **beta** on *Friday* with [notes](https://example.com).\n")
    }

    @Test("Deleting a block's whole text reaches the model and updates display ranges")
    func deletingWholeBlockTextUpdatesModel() throws {
        let harness = makeHarness(source: "Alpha.\n\nBeta.\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        let textView = controller.textView
        let betaID = controller.document.blocks[1].id
        let range = try #require(controller.displayRange(forBlockAt: 1))
        textView.textStorage?.replaceCharacters(in: range, with: "")
        controller.handleTextChange()
        #expect(controller.document.blocks[1].plainText == "")
        #expect(!controller.document.serialized().contains("Beta"))
        #expect(controller.blockID(at: range.location) == betaID)
        #expect(controller.displayRange(for: betaID)?.length == 0)
    }

    @Test("Rendered typing refreshes block display ranges")
    func renderedTypingRefreshesDisplayRanges() throws {
        let harness = makeHarness(source: "Alpha.\n\nBeta.\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        let textView = controller.textView
        let alphaID = controller.document.blocks[0].id
        let betaID = controller.document.blocks[1].id
        controller.placeCaret(inBlock: alphaID, offset: 5)
        textView.insertText("!", replacementRange: textView.selectedRange())
        controller.handleTextChange()
        #expect(controller.displayRange(for: alphaID)?.length == 7)
        #expect(controller.displayRange(for: betaID) == NSRange(location: 8, length: 5))
        #expect(controller.document.serialized() == "Alpha!.\n\nBeta.\n")
    }

    @Test("Characters that carry another block's identity still save with the text they stand in")
    func foreignBlockIdentityStillSaves() throws {
        let harness = makeHarness(source: "Alpha one two.\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        let textView = controller.textView
        let storage = try #require(textView.textStorage)
        let middle = (textView.string as NSString).range(of: "one ")
        storage.addAttribute(.notesBlockID, value: UUID().uuidString, range: middle)
        textView.setSelectedRange(NSRange(location: 14, length: 0))
        type(" three", into: controller)
        #expect(controller.document.serialized() == "Alpha one two. three\n")
        #expect(controller.document.serialized() == textView.string + "\n")
    }

    @Test("Replacing a block's characters with unattributed rich text keeps the block text")
    func unattributedReplacementKeepsBlock() throws {
        let harness = makeHarness(source: "Alpha.\n\nBeta.\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        let textView = controller.textView
        let betaID = controller.document.blocks[1].id
        let range = try #require(controller.displayRange(forBlockAt: 1))
        let pasted = NSAttributedString(string: "Pasted", attributes: [
            .font: NSFont.systemFont(ofSize: 20),
            .foregroundColor: NSColor.systemRed,
        ])
        textView.textStorage?.replaceCharacters(in: range, with: pasted)
        controller.handleTextChange()
        #expect(controller.document.blocks[1].id == betaID)
        #expect(controller.document.blocks[1].plainText == "Pasted")
        #expect(controller.document.serialized().contains("Pasted"))
        #expect(!controller.document.serialized().contains("Beta."))
        #expect(controller.displayRange(for: betaID)?.length == 6)
    }

    @Test("Pasting rich text into a block keeps the inserted text in that block")
    func richPasteStaysInItsBlock() throws {
        let harness = makeHarness(source: "Alpha beta.\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        let textView = controller.textView
        let blockID = controller.document.blocks[0].id
        controller.placeCaret(inBlock: blockID, offset: 6)
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        defer { pasteboard.clearContents() }
        let rich = NSAttributedString(string: "big ", attributes: [
            .font: NSFont.systemFont(ofSize: 28),
            .foregroundColor: NSColor.systemRed,
        ])
        let item = NSPasteboardItem()
        let rtf = try #require(rich.rtf(from: NSRange(location: 0, length: rich.length)))
        item.setData(rtf, forType: .rtf)
        item.setString("big ", forType: .string)
        #expect(pasteboard.writeObjects([item]))
        textView.paste(nil)
        controller.handleTextChange()
        #expect(controller.document.blocks[0].plainText == "Alpha big beta.")
        #expect(controller.document.serialized() == "Alpha big beta.\n")
    }

    @Test("Rendered edits shift inline marks with the edit delta")
    func renderedEditShiftsInlineMarks() throws {
        let harness = makeHarness(source: "hello **world**\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        let textView = controller.textView
        let blockID = controller.document.blocks[0].id
        controller.placeCaret(inBlock: blockID, offset: 0)
        textView.insertText("X", replacementRange: textView.selectedRange())
        controller.handleTextChange()
        #expect(controller.document.serialized() == "Xhello **world**\n")
        controller.placeCaret(inBlock: blockID, offset: 0)
        textView.insertText("Z", replacementRange: textView.selectedRange())
        controller.handleTextChange()
        #expect(controller.document.serialized() == "ZXhello **world**\n")
    }

    @Test("Rendered typing inside a styled span keeps the marks on its characters")
    func renderedMidSpanInsertionKeepsMarks() throws {
        let harness = makeHarness(source: "hello **world**\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        let textView = controller.textView
        let blockID = controller.document.blocks[0].id
        controller.placeCaret(inBlock: blockID, offset: 8)
        textView.insertText("X", replacementRange: textView.selectedRange())
        controller.handleTextChange()
        #expect(controller.document.serialized() == "hello **woXrld**\n")
    }

    @Test("Rendered deletions keep the marks on their remaining characters")
    func renderedDeletionKeepsMarks() throws {
        let inside = makeHarness(source: "hello **world**\n")
        defer { inside.tearDown() }
        let insideRange = (inside.controller.textView.string as NSString).range(of: "or")
        inside.controller.textView.textStorage?.replaceCharacters(in: insideRange, with: "")
        inside.controller.handleTextChange()
        #expect(inside.controller.document.serialized() == "hello **wld**\n")

        let crossing = makeHarness(source: "hello **world**\n")
        defer { crossing.tearDown() }
        let crossingRange = (crossing.controller.textView.string as NSString).range(of: "o wo")
        crossing.controller.textView.textStorage?.replaceCharacters(in: crossingRange, with: "")
        crossing.controller.handleTextChange()
        #expect(crossing.controller.document.serialized() == "hell**rld**\n")
    }

    @Test("Grip drag resolves drop targets and commits a cross-owner move")
    func gripDragMovesBlocks() throws {
        let session = NotesBlockEditorSession(markdown: "Alpha.\n\nBeta.\n\nGamma.\n", width: 720)
        let blocks = session.visibleBlocks
        let frames: [UUID: CGRect] = [
            blocks[0].id: CGRect(x: 0, y: 0, width: 720, height: 20),
            blocks[1].id: CGRect(x: 0, y: 28, width: 720, height: 20),
            blocks[2].id: CGRect(x: 0, y: 56, width: 720, height: 20),
        ]
        let resolved = try #require(NotesBlockDragLogic.resolve(
            draggedBlockID: blocks[0].id, pointerY: 90, orderedBlocks: blocks,
            frames: frames, document: session.document, people: []))
        #expect(resolved.previewBlockID == blocks[2].id)
        #expect(resolved.moveTarget.index == 2)
        #expect(resolved.moveTarget.title == "Position 3")
        session.endGripDrag(blockID: blocks[0].id, translation: CGSize(width: 0, height: 70),
                            orderedBlocks: blocks, frames: frames)
        #expect(session.document.serialized() == "Beta.\n\nGamma.\n\nAlpha.\n")
        #expect(session.dragPreviewBlockID == nil)
        #expect(session.dragTargetBlockID == nil)

        let tasks = NotesBlockEditorSession(markdown: "- [ ] Draft release note @owner(avery-quinn)\n- [ ] Check dictionary import @owner(jordan-vale)\n", width: 720)
        let taskBlocks = tasks.visibleBlocks
        let taskFrames: [UUID: CGRect] = [
            taskBlocks[0].id: CGRect(x: 0, y: 0, width: 720, height: 20),
            taskBlocks[1].id: CGRect(x: 0, y: 28, width: 720, height: 20),
        ]
        tasks.people = ["Avery Quinn", "Jordan Vale"]
        tasks.endGripDrag(blockID: taskBlocks[0].id, translation: CGSize(width: 0, height: 34),
                          orderedBlocks: taskBlocks, frames: taskFrames)
        #expect(tasks.document.taskItems().map(\.ownerSlug) == ["jordan-vale", "jordan-vale"])
        #expect(tasks.document.taskItems().map(\.text) == ["Check dictionary import", "Draft release note"])
        #expect(tasks.dragAssignName == nil)
    }

    @Test("Dropping a task onto an unassigned task or choosing Unassigned clears its owner")
    func dragAndMoveClearTaskOwner() throws {
        let source = "- [ ] Draft release note @owner(avery-quinn)\n- [ ] Unassigned follow-up\n"
        let document = NotesBlockDocument.parse(source)
        let blocks = document.blocks
        let frames: [UUID: CGRect] = [
            blocks[0].id: CGRect(x: 0, y: 0, width: 720, height: 20),
            blocks[1].id: CGRect(x: 0, y: 28, width: 720, height: 20),
        ]
        let resolved = try #require(NotesBlockDragLogic.resolve(
            draggedBlockID: blocks[0].id, pointerY: 36, orderedBlocks: blocks,
            frames: frames, document: document, people: ["Avery Quinn"]))
        #expect(resolved.assignName == "Unassigned")
        #expect(resolved.moveTarget.ownerSlug == nil)
        #expect(resolved.moveTarget.changesOwner)

        let session = NotesBlockEditorSession(markdown: source, width: 720)
        let sessionBlocks = session.visibleBlocks
        let sessionFrames: [UUID: CGRect] = [
            sessionBlocks[0].id: CGRect(x: 0, y: 0, width: 720, height: 20),
            sessionBlocks[1].id: CGRect(x: 0, y: 28, width: 720, height: 20),
        ]
        session.people = ["Avery Quinn"]
        session.endGripDrag(blockID: sessionBlocks[0].id, translation: CGSize(width: 0, height: 30),
                            orderedBlocks: sessionBlocks, frames: sessionFrames)
        #expect(session.document.taskItems().first { $0.blockID == sessionBlocks[0].id }?.ownerSlug == nil)
        #expect(session.document.taskItems().map(\.text) == ["Draft release note", "Unassigned follow-up"])

        let target = try #require(NotesBlockInteractions.moveTargets(
            in: document, blockID: blocks[0].id, people: ["Avery Quinn"]
        ).first { $0.title == "Assign to Unassigned" })
        let moved = NotesBlockInteractions.moveTo(in: document, blockID: blocks[0].id, target: target)
        #expect(moved.taskItems().first { $0.blockID == blocks[0].id }?.ownerSlug == nil)
    }

    @Test("A drag in flight survives a reload of the notes from outside")
    func dragSurvivesExternalReload() throws {
        let session = NotesBlockEditorSession(markdown: "Alpha.\n\nBeta.\n\nGamma.\n", width: 720)
        let blocks = session.visibleBlocks
        let frames: [UUID: CGRect] = [
            blocks[0].id: CGRect(x: 0, y: 0, width: 720, height: 20),
            blocks[1].id: CGRect(x: 0, y: 28, width: 720, height: 20),
            blocks[2].id: CGRect(x: 0, y: 56, width: 720, height: 20),
        ]
        session.updateGripDrag(blockID: blocks[0].id, translation: CGSize(width: 0, height: 70),
                               orderedBlocks: blocks, frames: frames)
        #expect(session.dragPreviewBlockID == blocks[0].id)
        // A live meeting reads its notes again while the transcript arrives: the same lines come
        // back as new blocks with new identities.
        session.load(markdown: "\nAlpha.\n\nBeta.\n\nGamma.\n")
        let reloaded = session.visibleBlocks
        #expect(reloaded.map(\.id) != blocks.map(\.id))
        #expect(session.dragPreviewBlockID == reloaded[0].id)
        #expect(session.dragTargetBlockID == reloaded[2].id)
        // The drop still lands where the pointer left it, on the new identities.
        let newFrames: [UUID: CGRect] = [
            reloaded[0].id: CGRect(x: 0, y: 0, width: 720, height: 20),
            reloaded[1].id: CGRect(x: 0, y: 28, width: 720, height: 20),
            reloaded[2].id: CGRect(x: 0, y: 56, width: 720, height: 20),
        ]
        session.endGripDrag(blockID: reloaded[0].id, translation: CGSize(width: 0, height: 70),
                            orderedBlocks: reloaded, frames: newFrames)
        #expect(session.document.blocks.map(\.renderedText) == ["Beta.", "Gamma.", "Alpha."])
        #expect(session.dragPreviewBlockID == nil)
        #expect(session.dragTargetBlockID == nil)
    }

    @Test("A drag whose line changed outside cancels cleanly")
    func dragCancelsWhenItsLineChanged() throws {
        let session = NotesBlockEditorSession(markdown: "Alpha.\n\nBeta.\n", width: 720)
        let blocks = session.visibleBlocks
        let frames: [UUID: CGRect] = [
            blocks[0].id: CGRect(x: 0, y: 0, width: 720, height: 20),
            blocks[1].id: CGRect(x: 0, y: 28, width: 720, height: 20),
        ]
        session.updateGripDrag(blockID: blocks[0].id, translation: CGSize(width: 0, height: 40),
                               orderedBlocks: blocks, frames: frames)
        #expect(session.dragPreviewBlockID == blocks[0].id)
        // The words of the dragged line changed outside, so the drag has no line to go on.
        session.load(markdown: "Alpha changed.\n\nBeta.\n")
        #expect(session.dragPreviewBlockID == nil)
        #expect(session.dragTargetBlockID == nil)
    }

    @Test("Link command opens URL entry and wraps the selection in one undo step")
    func linkEntryWrapsSelection() {
        #expect(NotesLinkEntryLogic.validURL("https://example.com") == "https://example.com")
        #expect(NotesLinkEntryLogic.validURL("not a url") == nil)
        #expect(NotesLinkEntryLogic.validURL("") == nil)
        let session = NotesBlockEditorSession(markdown: "Owner: Priya today.\n", width: 720)
        let blockID = session.document.blocks[0].id
        session.controller.selectText(inBlock: blockID, range: NSRange(location: 7, length: 5))
        session.run(.mark(.link))
        #expect(session.linkEntryRequested)
        session.linkURL = "not a url"
        session.commitLinkEntry()
        #expect(session.linkEntryRequested)
        #expect(session.document.serialized() == "Owner: Priya today.\n")
        session.linkURL = "https://example.com"
        session.commitLinkEntry()
        #expect(!session.linkEntryRequested)
        #expect(session.document.serialized() == "Owner: [Priya](https://example.com) today.\n")
        session.controller.undo()
        #expect(session.document.serialized() == "Owner: Priya today.\n")
    }

    @Test("Block type command opens the block type panel and converts the block")
    func blockTypeMenuOpensBlockTypes() {
        let session = NotesBlockEditorSession(markdown: "First paragraph.\n", width: 720)
        session.run(.blockType(.text))
        #expect(session.panel == .blockType)
        #expect(session.panel != .overflow)
        #expect(NotesToolbarModel().blockTypeChoices == NotesToolbarBlockType.allCases.filter { $0 != .divider })
        session.run(.moreFormatting)
        #expect(session.panel == .overflow)
        session.chooseBlockType(.heading1)
        #expect(session.panel == nil)
        #expect(session.document.serialized() == "# First paragraph.\n")
    }

    @Test("Notes editor suggestions use the supplied Ask configuration")
    func suggestionsUseSuppliedConfig() {
        var localConfig = AppConfig()
        localConfig.meetingSummaryBackend = MeetingSummaryBackendOption.gemmaMLX.backend
        let session = NotesBlockEditorSession(markdown: "Alpha.\n", width: 720, config: localConfig)
        #expect(session.config == localConfig)
        session.previewSummary(generatedNotes: "## Summary\nNew summary.\n")
        #expect(session.suggestionModel.proposal?.providerLabel == "Ask · On this Mac")
        #expect(session.suggestionModel.proposal?.isSummaryPreview == true)
        _ = NotesBlockEditor(markdown: "Alpha.\n", columnWidth: 720, hidesChapterLines: false, config: localConfig)
    }

    @Test("A short column takes a shorter floating bar on one line instead of squeezing it")
    func toolbarFitsAShortColumn() {
        func size(width: CGFloat) -> CGSize {
            let toolbar = TranscriberNotesToolbar(model: NotesToolbarModel(), onCommand: { _ in })
            return NSHostingController(rootView: toolbar).sizeThatFits(in: CGSize(width: width, height: 400))
        }
        for width: CGFloat in [900, 420, 280] {
            #expect(size(width: width).width <= width)
            #expect(size(width: width).height == NotesEditorMetrics.toolbarHeight)
        }
        #expect(size(width: 280).width < size(width: 900).width)
    }

    @Test("Retry re-runs the failed skill and keeps its block and range")
    func retryRerunsFailedSkill() async throws {
        actor Attempts {
            private var count = 0
            func next() -> Int {
                count += 1
                return count
            }
        }
        let attempts = Attempts()
        let model = NotesSuggestionModel { _, _ in
            if await attempts.next() == 1 { throw MeetingTextGenerationError.emptyResponse }
            return "Corrected text."
        }
        let blockID = UUID()
        let range = NSRange(location: 0, length: 3)
        await model.request(skill: .proofread, selection: "teh", context: "",
                            blockID: blockID, range: range, config: AppConfig())
        if case .failed(_, _, let message) = model.state {
            #expect(!message.isEmpty)
        } else {
            Issue.record("Expected a failure state")
        }
        await model.retry()
        let proposal = try #require(model.proposal)
        #expect(proposal.skillTitle == "Proofread")
        #expect(proposal.proposedText == "Corrected text.")
        #expect(proposal.blockID == blockID)
        #expect(proposal.range == range)
    }

    @Test("Typing a slash in an empty block opens the slash inserter")
    func slashInEmptyBlockOpensInserter() throws {
        _ = NSApplication.shared
        let session = NotesBlockEditorSession(markdown: "Alpha.\n\nBeta.\n", width: 720)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 760, height: 500),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = session.controller.scrollView
        defer {
            window.contentView = nil
            window.close()
        }
        let controller = session.controller
        let textView = controller.textView
        let betaID = try #require(controller.document.blocks.last?.id)
        let range = try #require(controller.displayRange(forBlockAt: 1))
        textView.textStorage?.replaceCharacters(in: range, with: "")
        controller.handleTextChange()
        #expect(controller.document.blocks.last?.plainText == "")
        controller.placeCaret(inBlock: betaID)
        textView.insertText("/", replacementRange: textView.selectedRange())
        controller.handleTextChange()
        #expect(session.slashBlockID == betaID)
        #expect(session.slashQuery == "")
    }

    /// Once only a block that was empty before the slash opened the menu, so a line below other text
    /// never did.
    @Test("Typing a slash on a new line below text opens the slash inserter for that line", arguments: [
        ("one\n", "\n/", "one\n>\n"), ("one\n", "\n\n/", "one\n\n>\n"), ("**Owner** Sam\n", "\n/", "**Owner** Sam\n>\n"),
        ("- a\n", "\n\n/", "- a\n\n>\n"), ("# a\n", "\n/", "# a\n>\n"),
    ])
    func slashBelowTextOpensInserter(source: String, keys: String, saved: String) throws {
        let session = NotesBlockEditorSession(markdown: source, width: 720)
        let textView = session.controller.textView
        textView.setSelectedRange(NSRange(location: textView.string.utf16.count, length: 0))
        for key in keys {
            #expect(session.slashBlockID == nil)
            textView.insertText(String(key), replacementRange: textView.selectedRange())
        }
        let line = try #require(session.slashBlockID)
        #expect(session.controller.document.blocks.first(where: { $0.id == line })?.renderedText == "/")
        #expect(textView.selectedRange() == NSRange(location: textView.string.utf16.count, length: 0))
        let typed = session.controller.document.serialized()
        #expect(typed == String(source.dropLast()) + keys + "\n")
        session.runSlashAction(TranscriberAction(id: "slash-quote", title: "", symbol: ""))
        #expect(session.controller.document.serialized() == saved)
        session.controller.undo()
        #expect(session.controller.document.serialized() == typed)
    }

    /// A session with its text view and another field in a window, so the keyboard has a place to be.
    private func withKeyboard(_ source: String, _ body: (NotesBlockEditorSession, NSWindow, NSView) throws -> Void) rethrows {
        _ = NSApplication.shared
        let session = NotesBlockEditorSession(markdown: source, width: 720)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 760, height: 540),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let undoHost = UndoHost()
        window.delegate = undoHost
        let content = NSView(frame: NSRect(x: 0, y: 0, width: 760, height: 540))
        let field = NSTextView(frame: NSRect(x: 0, y: 500, width: 200, height: 30))
        content.addSubview(session.controller.scrollView)
        content.addSubview(field)
        window.contentView = content
        window.makeFirstResponder(session.controller.textView)
        session.controller.textView.setSelectedRange(NSRange(location: session.controller.textView.string.utf16.count, length: 0))
        defer {
            window.contentView = nil
            window.delegate = nil
            window.close()
        }
        try body(session, window, field)
    }

    private func type(_ keys: String, in session: NotesBlockEditorSession) {
        let textView = session.controller.textView
        for key in keys { textView.insertText(String(key), replacementRange: textView.selectedRange()) }
    }

    /// The menu once took the keyboard as soon as it opened, so letters typed behind a slash never
    /// reached the notes and nothing but a choice closed it.
    @Test("Letters behind a slash stay in the notes and narrow the menu, and Return puts the block in their place")
    func slashLettersStayInNotes() {
        withKeyboard("one\n") { session, window, _ in
            let textView = session.controller.textView
            type("\n/quo", in: session)
            #expect(session.isSlashTyped)
            #expect(session.slashBlockID != nil)
            #expect(session.slashQuery == "quo")
            #expect(session.slashSelectedID == "slash-quote")
            #expect(session.controller.document.serialized() == "one\n/quo\n")
            textView.doCommand(by: #selector(NSResponder.insertNewline(_:)))
            #expect(session.slashBlockID == nil)
            #expect(window.firstResponder === textView)
            #expect(session.controller.document.serialized() == "one\n>\n")
            session.controller.undo()
            #expect(session.controller.document.serialized() == "one\n/quo\n")
            #expect(session.slashBlockID == nil)
            session.controller.redo()
            type("Agreed", in: session)
            #expect(session.controller.document.serialized() == "one\n> Agreed\n")
        }
    }

    @Test("The slash menu closes for text that names no block, and that text is saved",
          arguments: ["/usr/local", "/ 2 people", "/text 2 people"])
    func slashMenuClosesForText(line: String) {
        withKeyboard("one\n") { session, _, _ in
            type("\n" + line, in: session)
            #expect(session.slashBlockID == nil)
            #expect(session.controller.document.serialized() == "one\n" + line + "\n")
            session.controller.textView.doCommand(by: #selector(NSResponder.insertNewline(_:)))
            type("two", in: session)
            #expect(session.controller.document.serialized() == "one\n" + line + "\ntwo\n")
        }
    }

    /// The caret once stayed at its old offset, which put the next letter inside the time.
    @Test("Text typed after Insert timestamp from a slash stands behind the time")
    func typingGoesOnBehindInsertedTimestamp() {
        withKeyboard("one\n") { session, _, _ in
            session.playheadSeconds = { 507 }
            type("\n/", in: session)
            #expect(session.slashSelectedID == "slash-timestamp")
            session.controller.textView.doCommand(by: #selector(NSResponder.insertNewline(_:)))
            type("Budget", in: session)
            #expect(session.controller.document.serialized() == "one\n[08:27](#t=507)Budget\n")
        }
    }

    /// The editor once kept the time at which the page came on screen.
    @Test("Insert timestamp and the slash menu take the time at the press")
    func timestampOfThePress() {
        withKeyboard("one\n") { session, _, _ in
            var now = 0
            session.playheadSeconds = { now }
            now = 600
            session.run(.insertTimestamp)
            #expect(session.controller.markdown == "one [10:00](#t=600)\n")
            now = 660
            session.run(.insertTimestamp)
            #expect(session.controller.markdown == "one [10:00](#t=600) [11:00](#t=660)\n")
            type("\n/", in: session)
            now = 720
            #expect(session.slashColumns.flatMap { $0 }.flatMap(\.actions).first { $0.id == "slash-timestamp" }?.valueText == "12:00")
            now = 780
            session.controller.textView.doCommand(by: #selector(NSResponder.insertNewline(_:)))
            #expect(session.controller.markdown == "one [10:00](#t=600) [11:00](#t=660)\n[13:00](#t=780)\n")
        }
    }

    /// To-do once changed the first line of the paragraph, whatever line was selected.
    @Test("The bar changes the selected lines and leaves the others, as one undo step")
    func barChangesTheSelectedLines() {
        withKeyboard("") { session, _, _ in
            let view = session.controller.textView
            type("Budget\nCall them\nTimeline", in: session)
            let typed = session.controller.markdown
            view.setSelectedRange(NSRange(location: 7, length: 9))
            session.run(.insertBlock(.todo))
            #expect(session.controller.markdown == "Budget\n- [ ] Call them\nTimeline\n")
            #expect(view.selectedRange() == NSRange(location: 7, length: 9))
            session.controller.undo()
            #expect(session.controller.markdown == typed)
            view.selectAll(nil)
            session.run(.insertBlock(.bulletedList))
            #expect(session.controller.markdown == "- Budget\n- Call them\n- Timeline\n")
            session.controller.undo()
            #expect(session.controller.markdown == typed)
            view.setSelectedRange(NSRange(location: 17, length: 8))
            session.chooseBlockType(.heading2)
            #expect(session.controller.markdown == "Budget\nCall them\n## Timeline\n")
            session.controller.undo()
            view.setSelectedRange(NSRange(location: 7, length: 4))
            session.controller.makeActionItemFromSelection()
            type(" today", in: session)
            #expect(session.controller.markdown == "Budget\n- [ ] Call them today\nTimeline\n")
        }
    }

    /// The time once went behind the last line of the paragraph.
    @Test("Insert timestamp puts the time on the line with the caret or the selection")
    func timestampOnTheLineOfTheCaret() {
        withKeyboard("Budget\nCall them\nTimeline\n") { session, _, _ in
            session.playheadSeconds = { 507 }
            session.controller.textView.setSelectedRange(NSRange(location: 0, length: 6))
            session.run(.insertTimestamp)
            type(" agreed", in: session)
            #expect(session.controller.markdown == "Budget [08:27](#t=507) agreed\nCall them\nTimeline\n")
            session.controller.textView.setSelectedRange(NSRange(location: 22, length: 0))
            session.run(.insertTimestamp)
            #expect(session.controller.markdown == "Budget [08:27](#t=507) agreed\nCall them [08:27](#t=507)\nTimeline\n")
            session.controller.undo()
            #expect(session.controller.markdown == "Budget [08:27](#t=507) agreed\nCall them\nTimeline\n")
        }
    }

    /// A line that starts with a clock was taken for a chapter line on every page, also where no rail
    /// listed it, and was gone from view after the page was opened again.
    @Test("Chapter lines are in view without the rail, and undo leaves them there")
    func chapterLinesFollowTheRail() {
        let source = "One\n\n10:30 Call the supplier\n"
        #expect(NotesBlockEditorSession(markdown: source, width: 720, hidesChapterLines: false).controller.textView.string
                == "One\n10:30 Call the supplier")
        withKeyboard(source) { session, _, _ in
            let controller = session.controller
            #expect(controller.textView.string == "One")
            type(" more", in: session)
            controller.setHidesChapterLines(false)
            #expect(controller.textView.string == "One more\n10:30 Call the supplier")
            #expect(controller.textView.selectedRange() == NSRange(location: 8, length: 0))
            controller.undo()
            #expect(controller.textView.string == "One\n10:30 Call the supplier")
            #expect(controller.document.serialized() == source)
            controller.setHidesChapterLines(true)
            #expect(controller.textView.string == "One")
            #expect(controller.document.serialized() == source)
        }
    }

    /// A line put in while the menu is open belongs to the notes. A choice in a menu that stayed open
    /// would have taken it away with the letters behind the slash.
    @Test("A new line behind the slash closes the slash menu and stays in the notes", arguments: ["\n", "\r\n"])
    func newLineClosesSlashMenu(lineBreak: String) {
        withKeyboard("one\n") { session, _, _ in
            let textView = session.controller.textView
            type("\n/h", in: session)
            #expect(session.slashBlockID != nil)
            textView.insertText(lineBreak, replacementRange: textView.selectedRange())
            #expect(session.slashBlockID == nil)
            type("two", in: session)
            #expect(session.controller.document.serialized() == "one\n/h\ntwo\n")
        }
    }

    /// A Windows line ending was not taken for a line break, so one undo also took back the text
    /// typed before the lines.
    @Test("Undo takes back lines put in behind typed text and keeps that text", arguments: ["b\nc", "b\r\nc"])
    func undoKeepsTextBeforeNewLines(lines: String) {
        withKeyboard("one\n") { session, _, _ in
            let textView = session.controller.textView
            type(" a", in: session)
            textView.insertText(lines, replacementRange: textView.selectedRange())
            #expect(session.controller.document.serialized() == "one ab\nc\n")
            session.controller.undo()
            #expect(session.controller.document.serialized() == "one a\n")
            session.controller.undo()
            #expect(session.controller.document.serialized() == "one\n")
        }
    }

    @Test("Escape and a caret that leaves the line close the slash menu and keep the notes")
    func slashMenuClosesWithoutChoice() {
        let leaving: [(NotesBlockEditorSession) -> Void] = [
            { $0.controller.textView.doCommand(by: #selector(NSResponder.cancelOperation(_:))) },
            { $0.controller.textView.setSelectedRange(NSRange(location: 1, length: 0)) },
            { $0.controller.textView.setSelectedRange(NSRange(location: 0, length: 3)) },
            { $0.closeMenus() },
        ]
        for leave in leaving {
            withKeyboard("one\n") { session, window, _ in
                type("\n/h", in: session)
                #expect(session.slashBlockID != nil)
                leave(session)
                #expect(session.slashBlockID == nil)
                #expect(window.firstResponder === session.controller.textView)
                #expect(session.controller.document.serialized() == "one\n/h\n")
            }
        }
        // The plus beside a line gives the keyboard to the search field. Text typed in the notes closes it.
        withKeyboard("one\n") { session, _, _ in
            session.openSlash(for: session.document.blocks[0].id)
            session.slashQuery = "quo"
            #expect(session.slashSelectedID == "slash-quote")
            #expect(session.slashBlockID != nil)
            type(" two", in: session)
            #expect(session.slashBlockID == nil)
            #expect(session.controller.document.serialized() == "one two\n")
        }
    }

    @Test("The arrow keys move through the slash menu while the keyboard is in the notes")
    func slashMenuArrowKeys() {
        withKeyboard("") { session, _, _ in
            let textView = session.controller.textView
            type("/", in: session)
            #expect(session.slashSelectedID == "slash-timestamp")
            textView.doCommand(by: #selector(NSResponder.moveUp(_:)))
            #expect(session.slashSelectedID == "slash-divider")
            for _ in 0..<5 { textView.doCommand(by: #selector(NSResponder.moveDown(_:))) }
            #expect(session.slashSelectedID == "slash-h1")
            textView.doCommand(by: #selector(NSResponder.insertNewline(_:)))
            type("Plan", in: session)
            #expect(session.controller.document.serialized().hasPrefix("# Plan"))
        }
    }

    @Test("Backspace that leaves a slash alone on its line opens no menu")
    func backspaceToSlashOpensNoMenu() {
        withKeyboard("one\n/etc\n") { session, _, _ in
            for _ in 0..<3 {
                session.controller.textView.deleteBackward(nil)
                #expect(session.slashBlockID == nil)
            }
            #expect(session.controller.document.serialized() == "one\n/\n")
            session.controller.textView.deleteBackward(nil)
            #expect(session.controller.document.serialized() == "one\n\n")
        }
    }

    /// The search field of a menu leaves the window with it. Nothing gave the keyboard back, so what
    /// was typed next went nowhere.
    /// The editor compared a change with the notes published before the load, so emptying a new summary
    /// after emptying the old one counted as no change.
    @Test("An edit back to the notes from before a load is saved")
    func editAfterLoadIsPublished() {
        let harness = makeHarness(source: "Old\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        var saved: [String] = []
        controller.onMarkdownChange = { saved.append($0) }
        func clear() {
            controller.textView.selectAll(nil)
            controller.textView.deleteBackward(nil)
        }
        clear()
        #expect(saved.count == 1)
        controller.loadMarkdown("New\n")
        #expect(saved.count == 1)
        clear()
        #expect(saved.count == 2)
        #expect(saved.first == saved.last)
    }

    @Test("The keyboard goes back to the notes when a menu closes")
    func keyboardReturnsToNotes() throws {
        typealias Step = (NotesBlockEditorSession, UUID) -> Void
        let menus: [(open: Step, close: Step)] = [
            ({ $0.openSlash(for: $1) }, { session, _ in session.runSlashAction(TranscriberAction(id: "slash-quote", title: "", symbol: "")) }),
            ({ $0.openSlash(for: $1) }, { session, _ in session.closeMenus() }),
            ({ $0.openBlockMenu(for: $1) }, { $0.runBlockMenuAction("turn-into-quote", blockID: $1) }),
            ({ $0.openBlockMenu(for: $1) }, { session, _ in session.closeMenus() }),
            ({ $0.openOwnerMenu(for: $1) }, { $0.setOwner(blockID: $1, person: "Avery Quinn") }),
            ({ $0.openDueMenu(for: $1) }, { $0.setDue(blockID: $1, isoDate: "2025-10-10") }),
            ({ $0.openColorMenu(for: $1) }, { $0.runBlockMenuAction("color-green", blockID: $1) }),
            ({ session, _ in session.openBlockTypeMenu() }, { session, _ in session.chooseBlockType(.heading2) }),
            ({ session, _ in session.linkEntryRequested = true }, { session, _ in session.cancelLinkEntry() }),
        ]
        for (index, menu) in menus.enumerated() {
            try withKeyboard("- [ ] Send it\n") { session, window, field in
                let id = try #require(session.document.blocks.first?.id)
                menu.open(session, id)
                window.makeFirstResponder(field)
                menu.close(session, id)
                #expect(window.firstResponder === session.controller.textView, "menu \(index)")
            }
        }
        withKeyboard("one\n") { session, window, field in
            session.openSlash(for: session.document.blocks[0].id)
            window.makeFirstResponder(field)
            session.runSlashAction(TranscriberAction(id: "slash-quote", title: "", symbol: ""))
            type("two", in: session)
            #expect(session.controller.document.serialized() == "one\n\n> two\n")
        }
    }

    @Test("A slash on a line of a quote or of code stays its text")
    func slashInQuoteOrCodeStaysText() {
        for (source, saved) in [("> a\n", "> a\n> /\n"), ("```\na\n```\n", "```\na\n/\n```\n")] {
            let session = NotesBlockEditorSession(markdown: source, width: 720)
            let textView = session.controller.textView
            textView.setSelectedRange(NSRange(location: textView.string.utf16.count, length: 0))
            for key in "\n/" { textView.insertText(String(key), replacementRange: textView.selectedRange()) }
            #expect(session.slashBlockID == nil)
            #expect(session.controller.document.serialized() == saved)
        }
    }
}

// MARK: - ONE-ROW BAR UNDER ZOOM
extension TranscriberZoomGlobalTests {
    @Test("at 150 percent a column of 432 units holds the whole one-row bar, and 460 units still takes two rows")
    func oneRowBarStaysWholeWhenZoomed() {
        setGlobalZoom(.percent150)
        defer { setGlobalZoom(.actualSize) }
        let column = rem(432)
        func size(_ model: NotesToolbarModel, width: CGFloat) -> CGSize {
            NSHostingController(rootView: TranscriberNotesToolbar(model: model, onCommand: { _ in }))
                .sizeThatFits(in: CGSize(width: width, height: 900))
        }
        for type in [NotesToolbarBlockType.todo, .numberedList, .heading1] {
            let model = NotesToolbarModel(blockType: type, isCompact: true)
            #expect(size(model, width: column).width == size(model, width: 3_000).width)
        }
        #expect(!NotesEditorLayout.showsSkillRow(columnWidth: column))
        #expect(NotesEditorLayout.showsSkillRow(columnWidth: rem(NotesEditorMetrics.selectionBubbleWidth)))
        let bubble = NSHostingController(rootView: TranscriberSelectionBubble(
            model: SelectionBubbleModel(isVisible: true), onBlockType: {}, onMark: { _ in }, onAsk: {}, onSkill: { _ in }))
            .sizeThatFits(in: CGSize(width: 3_000, height: 900))
        #expect(bubble.width == rem(NotesEditorMetrics.selectionBubbleWidth))
        #expect(abs(bubble.height - rem(NotesEditorMetrics.selectionBubbleHeight)) <= 1)
    }
}
