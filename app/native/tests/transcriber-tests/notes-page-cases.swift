// ───────────────────────────────────────────────────────────────
// MODULE: Notes Page Cases
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Edits and commands that once lost or changed notes, each with the notes it has to save. They need
// no view, so `scripts/checks/check_notes_page.sh` runs them without the app.
import Foundation
#if canImport(TranscriberApp)
@testable import TranscriberApp
#endif

struct NotesPageCase: CustomStringConvertible, Sendable {
    typealias Step = @Sendable (NotesBlockPage) -> NotesPageRun.Step

    let name: String
    let source: String
    let steps: [Step]
    let saved: String
    /// False for notes a person typed, where no rail lists the lines that start with a clock.
    let hidesChapterLines: Bool

    init(_ name: String, _ source: String, hidesChapterLines: Bool = true, _ steps: [Step], saves saved: String) {
        self.name = name
        self.source = source
        self.steps = steps
        self.saved = saved
        self.hidesChapterLines = hidesChapterLines
    }

    var description: String { name }

    /// What went wrong, if anything did. The steps also pass every check of the random run, and as
    /// many undo steps give the notes back exactly.
    func problem() -> String? {
        var run = NotesPageRun(source: source, hidesChapterLines: hidesChapterLines)
        for step in steps {
            if let problem = run.step(step(run.page)) { return "\(name): \(problem)" }
        }
        let after = run.page.document.serialized()
        if after != saved { return "\(name): saves \(after.debugDescription), wanted \(saved.debugDescription)" }
        for _ in steps { if let problem = run.step(.undo) { return "\(name): undo, \(problem)" } }
        let undone = run.page.document.serialized()
        return undone == source ? nil : "\(name): undo gave \(undone.debugDescription)"
    }

    private static func edit(_ location: Int, _ length: Int, _ text: String) -> Step {
        { _ in
            let range = NSRange(location: location, length: length)
            return .edit([NotesTextChange(range: range, insertedText: text)], selection: range)
        }
    }

    /// A command on one of the blocks, with nothing selected.
    private static func command(_ index: Int, _ make: @escaping @Sendable (UUID) -> NotesBlockCommand) -> Step {
        { page in .command(make(page.document.blocks[index].id), selection: NSRange(location: 0, length: 0)) }
    }

    /// A command on all of the text.
    private static func onAll(_ command: NotesBlockCommand) -> Step {
        { page in .command(command, selection: NSRange(location: 0, length: page.shownText.utf16.count)) }
    }

    /// A choice in the menu that the slash typed just before opened.
    private static func slash(_ kind: NotesBlockTypeTarget) -> Step { slash(.block(kind)) }
    private static func slash(_ choice: NotesSlashCommand) -> Step { { _ in .slashMenu(choice) } }

    /// A kind chosen in the bar for this selection.
    private static func bar(_ kind: NotesBlockTypeTarget, _ location: Int, _ length: Int = 0) -> Step {
        { _ in .command(.turnSelectionInto(kind), selection: NSRange(location: location, length: length)) }
    }

    /// The timestamp button with this selection, or with the caret at the end of the text.
    private static func timestamp(_ location: Int? = nil, _ length: Int = 0) -> Step {
        { page in
            let selection = NSRange(location: location ?? page.shownText.utf16.count, length: length)
            let part = page.selectedPart(selection)
            return .command(.insertTimestamp(part?.block.id ?? page.document.blocks[0].id, time, caret: part.map { NSMaxRange($0.selection) } ?? 0),
                            selection: selection)
        }
    }

    /// Text typed where the step before left the caret.
    private static func type(_ text: String) -> Step { { _ in .type(text) } }

    private static let details = "<details>\n<summary>More</summary>\n\nBody\n</details>\n"
    private static let three = "Budget\nCall them\nTimeline\n"
    private static let time = NotesTimestampLink(seconds: 720, display: "12:00")

    static let all: [NotesPageCase] = edits + commands

    // MARK: - 1. TEXT

    private static let edits: [NotesPageCase] = [
        .init("a pasted null character goes and the text on both sides of it stays", "Top\n\nBelow\n", [edit(3, 0, " one\0two")], saves: "Top onetwo\n\nBelow\n"),
        .init("null characters in two places at once go", "One\n\nTwo\n",
              [{ _ in .edit([NotesTextChange(range: NSRange(location: 3, length: 0), insertedText: "a\0"), NotesTextChange(range: NSRange(location: 7, length: 0), insertedText: "\0b")],
                            selection: NSRange(location: 3, length: 0)) }], saves: "Onea\n\nTwob\n"),
        .init("deleting the last line of a nested list keeps the heading below, with carriage returns", "  - a\r\n  - b\r\n\r\n## Next\r\n",
              [edit(6, 6, "")], saves: "  - a\r\n\r\n## Next\r\n"),
        .init("deleting the last line of a nested list keeps the task below, with carriage returns", "  - a\r\n  - b\r\n- [x] Send it @owner(sam)\r\n",
              [edit(6, 6, "")], saves: "  - a\r\n- [x] Send it @owner(sam)\r\n"),
        .init("deleting the last row of a table keeps the heading below, with carriage returns", "| a |\r\n|---|\r\n| 1 |\r\n\r\n## Next\r\n",
              [edit(12, 6, "")], saves: "| a |\r\n|---|\r\n\r\n## Next\r\n"),
        .init("a line typed into a nested list takes the line ending of the notes", "  - a\r\n  - b\r\n",
              [edit(5, 0, "\n  - x")], saves: "  - a\r\n  - x\r\n  - b\r\n"),
        .init("a second line under a bullet takes the line ending of the notes", "- a\r\n- b\r\n",
              [edit(1, 0, "\nx")], saves: "- a\r\nx\r\n- b\r\n"),
        .init("text dropped with carriage returns gets line feeds", "One\n",
              [edit(3, 0, "a\r\nb")], saves: "Onea\nb\n"),
        .init("an emoji replaced by one that shares half its code stays whole inside a mark", "Go **👍bold**\n",
              [edit(3, 2, "👎")], saves: "Go **👎bold**\n"),
        .init("text over the end of a link keeps the rest of the link and stays out of it", "See [Doc](https://example.com) now\n",
              [edit(5, 4, "X")], saves: "See [D](https://example.com)Xow\n"),
        .init("text over a whole link and the words after it is no link", "See [Doc](https://example.com) now\n",
              [edit(3, 6, "abcdef")], saves: "Seeabcdefow\n"),
        .init("text typed before a mark stays plain", "See **bold**\n",
              [edit(4, 0, "x")], saves: "See x**bold**\n"),
        .init("text typed before a link at the start of a line stays out of the link", "[Doc](https://example.com)\n",
              [edit(0, 0, "x")], saves: "x[Doc](https://example.com)\n"),
        .init("a mark split over two lines of a heading closes on each line", "### **Deep**\n",
              [edit(0, 0, "One\nTwo")], saves: "### **One**\n**TwoDeep**\n"),
        .init("a link pasted into a quote loads as a link", "> One\n> Two\n",
              [edit(5, 0, "[Doc](https://example.com)")], saves: "> One\n> T[Doc](https://example.com)wo\n"),
        .init("a line typed after a summary goes into the open toggle", details,
              [edit(4, 0, "\nTail")], saves: "<details>\n<summary>More</summary>\n\nTail\nBody\n</details>\n"),
        .init("a toggle joined to another keeps one summary line and both bodies", details + details,
              [edit(9, 1, "")], saves: "<details>\n<summary>More</summary>\n\nBodyMore\nBody\n</details>\n"),
        .init("Return at the start of a toggle opens a line above it", details,
              [edit(0, 0, "\n")], saves: "\n" + details),
        .init("a second owner in a task stays in its text", "- [ ] Draft @owner(ada) @owner(sam)\n",
              [edit(0, 0, "x")], saves: "- [ ] xDraft @owner(ada) @owner(sam)\n"),
        .init("an owner that is no slug stays in the text", "- [ ] Draft @owner(Ada)\n",
              [edit(0, 0, "x")], saves: "- [ ] xDraft @owner(Ada)\n"),
        .init("text beside the tags of a toggle is not dropped", "<details>\nIntro\n<summary>More</summary>\nBody</details>\n",
              [edit(10, 0, "x")], saves: "<details>\nxIntro\n<summary>More</summary>\nBody</details>\n"),
        .init("an emptied numbered line keeps its time", "1. Ship [03:45](#t=225)\n",
              [edit(0, 4, "")], saves: "1. [03:45](#t=225)\n"),
        .init("a fence typed above other lines closes", "Alpha\n\n- [x] Send it\n",
              [edit(5, 0, "\n```")], saves: "Alpha\n```\n\n```\n\n- [x] Send it\n"),
        .init("a fence typed in code gets a longer fence around it", "```\na\n```\n",
              [edit(1, 0, "\n```\nb")], saves: "````\na\n```\nb\n````\n"),
        .init("a heading that ends in a sign keeps it", "# Learn C\n",
              [edit(7, 0, " #")], saves: "# Learn C # #\n"),
        .init("two callouts that meet stay two callouts", "> [!NOTE]\n> One\n\na\n> [!NOTE]\n> Two\n",
              [edit(3, 1, "")], saves: "> [!NOTE]\n> Onea\n\n> [!NOTE]\n> Two\n"),
        .init("a table below new text stays a table", "- a\n| a | b |\n|---|---|\n",
              [edit(1, 0, "\nTail")], saves: "- a\nTail\n\n| a | b |\n|---|---|\n"),
        .init("an emptied bullet under a line of text stays a bullet", "Intro\n- a\n",
              [edit(6, 1, "")], saves: "Intro\n- \n"),
        .init("a link pasted between loose stars loads as it is shown", "- a***\n",
              [edit(3, 0, "[Doc](https://example.com)")], saves: "- a*[*Doc*](https://example.com)\n"),
        .init("three dashes typed in a bullet stay its text", "- \n",
              [edit(0, 0, "---")], saves: "- ---\n"),
        .init("a timed line joined to a task gives the task its time", "- [ ] Draft @owner(ada)\n1. Ship [03:45](#t=225)\n",
              [edit(5, 1, " ")], saves: "- [ ] Draft Ship @owner(ada) [03:45](#t=225)\n"),
        .init("a task joined to a task keeps its own owner and the other one as text", "- [ ] Draft @owner(ada)\n- [x] Send @owner(sam)\n",
              [edit(5, 1, " ")], saves: "- [ ] Draft Send @owner(sam) @owner(ada)\n"),
        .init("Return and Backspace at the start of a toggle give back the same toggle", details,
              [edit(0, 0, "\n"), edit(0, 1, "")], saves: details),
        .init("Backspace below an emptied nested line keeps the line there, with carriage returns",
              "  - a\r\n  - b\r\n- [x] Send it @owner(sam)\r\n", [edit(6, 5, ""), edit(6, 1, "")],
              saves: "  - a\r\n- [x] Send it @owner(sam)\r\n"),
        .init("a bracket typed before an address without a text shows the address", "](a/b) now\n", [edit(0, 0, "[")],
              saves: "[](a/b) now\n"),
        .init("a bracket typed before a link does not take it in", "a [Doc](https://example.com)\n", [edit(0, 0, "[")],
              saves: "[a [Doc](https://example.com)\n"),
        .init("a character typed at a block link stays whole", "<a id=\"b1\"></a>**Bold** x<a id=\"b2\"></a>\n", [edit(4, 0, "😀")],
              saves: "<a id=\"b1\"></a>**Bold**😀 x<a id=\"b2\"></a>\n"),
        .init("a tag left open above another one does not take in the text between them",
              "> <a id=\"b1></a>) here\n\n- [ ] <a id=\"b2\"></a>n\n", [edit(20, 1, "")], saves: "> <a id=\"b1></a>) here<a id=\"b2\"></a>n\n"),
        .init("deleting the line above an empty task keeps its owner", "- a\n- [ ] @owner(sam)\n- b\n",
              [edit(0, 2, "")], saves: "- [ ] @owner(sam)\n- b\n"),
        .init("dashes that are the text of a link stay a link", "a\n\n> b\n> [---](#t=720)\n",
              [edit(1, 2, "x")], saves: "ax\n[---](#t=720)\n"),
        .init("a time that ends its row after one deletion stays when the rest of the row goes", "Alpha\n\n1. Ship [12:00](#t=720) now\n",
              [{ _ in .edit([NotesTextChange(range: NSRange(location: 0, length: 10), insertedText: ""), NotesTextChange(range: NSRange(location: 16, length: 4), insertedText: "")],
                            selection: NSRange(location: 0, length: 10)) }], saves: "1. [12:00](#t=720)\n"),
        .init("a letter between several places deleted at once stays when a sign above it hides",
              "1. `Shp [03](#t=225)\n- [ ] <span data-color=\"amber\">`にほん`</span>\n",
              [{ _ in .edit([(0, 2), (3, 2), (7, 1)].map { NotesTextChange(range: NSRange(location: $0.0, length: $0.1), insertedText: "") },
                            selection: NSRange(location: 0, length: 2)) }], saves: "1. `h[03](#t=225)<span data-color=\"amber\">`にほん`</span>\n"),
        .init("a line under a tag in a list item stays a quote", "* star\n\n<details>\nIntro\n<summary>Late</summary>\nTail</details>\na\n> Quote\n",
              [edit(4, 1, "")], saves: "* star<details>\nIntro\n<summary>Late</summary>\nTail</details>\na\n\n> Quote\n"),
        .init("the letter left of a link keeps the address of its own link", "1. New [03:45](#t=225)\n1. [03:45](#t=225) [12:00](#t=720)\n",
              [edit(0, 14, "x")], saves: "1. x[0](#t=720) [03:45](#t=225)\n"),
        .init("a time that ends up last in a joined numbered line stays", "1. Ship [03:45](#t=225)\n1. Then [04:10](#t=250) [12:00](#t=720)\n",
              [edit(4, 11, "")], saves: "1. Ship [12:00](#t=720) [03:45](#t=225)\n"),
        .init("a word after a name in brackets stays apart from it", "- [ ] Two @owner(ada) @owner(sam) [01:02](#t=62) [03:04](#t=184)\nTail\n",
              [edit(28, 6, "")], saves: "- [ ] Two @owner(ada) @owner(sam) Tail [03:04](#t=184)\n"),
        .init("a fence left at the start of a line by a deletion closes", "\tx ~~~q\n\n2. Keep it\n", [edit(0, 3, "")],
              saves: "~~~\nq\n~~~\n\n2. Keep it\n"),
        .init("a broken tag of a toggle does not take in the lines below it",
              "<details>\nIntro\n</details>\n\n- a\n\n> </details>\n", [edit(17, 0, "x")],
              saves: "<details>\nIntro\n<x/details>\n\n- a\n\n> </details>\n"),
    ]

    // MARK: - 2. COMMANDS

    private static let commands: [NotesPageCase] = [
        .init("a slash on a line below text saves as it was typed", "one\n", [edit(3, 0, "\n"), edit(4, 0, "/")], saves: "one\n/\n"),
        .init("Quote for a slash on the line below text", "one\n", [edit(3, 0, "\n"), edit(4, 0, "/"), slash(.quote)], saves: "one\n>\n"),
        .init("Toggle for a slash on the line below text", "one\n", [edit(3, 0, "\n"), edit(4, 0, "/"), slash(.toggle)],
              saves: "one\n<details>\n<summary></summary>\n</details>\n"),
        .init("Quote for a slash two lines below text", "one\n", [edit(3, 0, "\n"), edit(4, 0, "\n"), edit(5, 0, "/"), slash(.quote)],
              saves: "one\n\n>\n"),
        .init("Toggle for a slash two lines below text", "one\n", [edit(3, 0, "\n"), edit(4, 0, "\n"), edit(5, 0, "/"), slash(.toggle)],
              saves: "one\n\n<details>\n<summary></summary>\n</details>\n"),
        .init("Quote for a slash between two lines of bold text, with carriage returns", "**one**\r\ntwo\r\n",
              [edit(3, 0, "\n"), edit(4, 0, "/"), slash(.quote)], saves: "**one**\r\n>\r\ntwo\r\n"),
        .init("Heading for a slash above a line of the same text", "one\n", [edit(0, 0, "\n"), edit(0, 0, "/"), slash(.heading2)],
              saves: "## \none\n"),
        .init("To-do for a slash two lines below a list item", "- a\n", [edit(1, 0, "\n"), edit(2, 0, "\n"), edit(3, 0, "/"), slash(.todo)],
              saves: "- a\n\n- [ ] \n"),
        .init("To-do for a slash two lines below a task with an owner", "- [ ] a @owner(sam)\n",
              [edit(1, 0, "\n"), edit(2, 0, "\n"), edit(3, 0, "/"), slash(.todo)], saves: "- [ ] a @owner(sam)\n\n- [ ] \n"),
        .init("Quote for a slash in a task with an owner takes the slash and keeps the owner", "- [ ] @owner(sam)\n",
              [edit(0, 0, "/"), slash(.quote)], saves: "- [ ] @owner(sam)\n\n>\n"),
        .init("Quote for a slash below a line kept as its source", "a\\*b\n", [edit(4, 0, "\n"), edit(5, 0, "/"), slash(.quote)],
              saves: "a\\*b\n>\n"),
        .init("Quote for a slash with letters on the line below text takes the letters and nothing else", "one\n",
              [edit(3, 0, "\n"), edit(4, 0, "/"), edit(5, 0, "t"), edit(6, 0, "e"), slash(.quote)], saves: "one\n>\n"),
        .init("Quote for a slash with letters in a task with an owner keeps the owner", "- [ ] @owner(sam)\n",
              [edit(0, 0, "/"), edit(1, 0, "t"), slash(.quote)], saves: "- [ ] @owner(sam)\n\n>\n"),
        .init("letters behind a slash stay in the notes when nothing is chosen", "one\n",
              [edit(3, 0, "\n")] + "/text 2 people".enumerated().map { edit(4 + $0.offset, 0, String($0.element)) },
              saves: "one\n/text 2 people\n"),
        .init("lines with Windows endings put in behind typed text are an undo step of their own", "one\n",
              [edit(3, 0, "a"), edit(4, 0, "b\r\nc")], saves: "oneab\nc\n"),
        .init("a slash left over by Backspace opens no menu", "one\n/etc\n",
              [edit(7, 1, ""), edit(6, 1, ""), edit(5, 1, ""), edit(4, 1, "")], saves: "one\n\n"),
        .init("text typed after Insert timestamp stands behind the time", "\n",
              [edit(0, 0, "/"), slash(.timestamp), type(" Budget")], saves: "\n[12:00](#t=720) Budget\n"),
        .init("a letter typed right after Insert timestamp stays out of the time", "one\n",
              [edit(3, 0, "\n"), edit(4, 0, "/"), slash(.timestamp), type("B")], saves: "one\n[12:00](#t=720)B\n"),
        .init("text typed after Insert from transcript stands behind its time", "one\n",
              [edit(3, 0, "\n"), edit(4, 0, "/"), slash(.transcriptQuote(text: "Said it", seconds: 61)), type(" Budget")],
              saves: "one\n> Said it [01:01](#t=61) Budget\n"),
        .init("a mark goes below the notes and text goes on behind it", "Agenda\nDecision\n",
              [edit(15, 0, "\n[14:03:20] "), type("Budget")], saves: "Agenda\nDecision\n[14:03:20] Budget\n"),
        .init("text typed after the timestamp button stands behind the time", "Budget\n",
              [timestamp(), type(" agreed")], saves: "Budget [12:00](#t=720) agreed\n"),
        .init("text typed after the timestamp button on an empty line stands behind the time", "one\n\n",
              [edit(3, 0, "\n\n"), timestamp(), type(" agreed")], saves: "one\n\n[12:00](#t=720) agreed\n\n"),
        .init("To-do for a selected line changes that line alone", three, [bar(.todo, 7, 9)], saves: "Budget\n- [ ] Call them\nTimeline\n"),
        .init("To-do with the caret in a line changes that line alone", three, [bar(.todo, 9)], saves: "Budget\n- [ ] Call them\nTimeline\n"),
        .init("To-do for a line selected with its line break leaves the next line alone", three, [bar(.todo, 7, 10)],
              saves: "Budget\n- [ ] Call them\nTimeline\n"),
        .init("a bulleted list of three selected lines has three items", three, [bar(.bulletedList, 0, 25)],
              saves: "- Budget\n- Call them\n- Timeline\n"),
        .init("a numbered list of selected lines counts on, with carriage returns", "One\r\nTwo\r\nThree\r\n", [bar(.numberedList, 4, 9)],
              saves: "One\r\n1. Two\r\n2. Three\r\n"),
        .init("a numbered list of selected paragraphs counts on from the item above them", "3. One\n\nTwo\n\nThree\n", [bar(.numberedList, 0, 13)],
              saves: "3. One\n\n4. Two\n\n5. Three\n"),
        .init("a list of selected lines leaves the empty line between them", "One\n", [edit(3, 0, "\n\nTwo"), bar(.bulletedList, 0, 8)],
              saves: "- One\n\n- Two\n"),
        .init("a heading for the first of two lines leaves the second", "**One\nTwo**\n", [bar(.heading2, 1)], saves: "## **One**\n**Two**\n"),
        .init("a quote takes the selected lines together", "One\nTwo\nThree\nFour\n", [bar(.quote, 5, 5)], saves: "One\n> Two\n> Three\nFour\n"),
        .init("a callout takes the selected line alone", three, [bar(.callout, 7, 9)], saves: "Budget\n> [!NOTE]\n> Call them\nTimeline\n"),
        .init("code takes the selected lines together", three, [bar(.codeBlock, 0, 16)], saves: "```\nBudget\nCall them\n```\nTimeline\n"),
        .init("a toggle takes the selected lines together", three, [bar(.toggle, 7, 18)],
              saves: "Budget\n<details>\n<summary>Call them</summary>\n\nTimeline\n</details>\n"),
        .init("a divider goes below the line with the caret", three, [bar(.divider, 9)], saves: "Budget\nCall them\n\n---\nTimeline\n"),
        .init("a divider takes the empty line with the caret, and typing goes on below it", "One\n", [edit(3, 0, "\n"), bar(.divider, 4), type("N")],
              saves: "One\n---\nN\n"),
        .init("To-do for a line of a quote leaves the other lines in the quote", "> One\n> Two\n> Three\n", [bar(.todo, 4, 3)],
              saves: "> One\n- [ ] Two\n> Three\n"),
        .init("To-do for a line of code leaves the other lines in the code", "```\na\nb\nc\n```\n", [bar(.todo, 2)],
              saves: "```\na\n```\n- [ ] b\n```\nc\n```\n"),
        .init("Text for a line of a quote changes the whole quote", "> One\n> Two\n", [bar(.text, 4)], saves: "One\nTwo\n"),
        .init("To-do for lines kept as their source changes the selected line alone", "a\\*b\nTwo\nThree\n", [bar(.todo, 5, 3)],
              saves: "a\\*b\n- [ ] Two\nThree\n"),
        .init("a list of everything leaves a divider and a table alone", "One\n\n---\n\n| a |\n|---|\n\nTwo\n", [bar(.bulletedList, 0, 23)],
              saves: "- One\n\n---\n\n| a |\n|---|\n\n- Two\n"),
        .init("an action item of a selected line leaves the other lines, and typing goes on behind it", three,
              [{ _ in .command(.makeActionItem(inheritedOwnerSlug: "sam"), selection: NSRange(location: 7, length: 4)) }, type("x")],
              saves: "Budget\n- [ ] Call themx @owner(sam)\nTimeline\n"),
        .init("action items of two selected lines have the owner each", three,
              [{ _ in .command(.makeActionItem(inheritedOwnerSlug: "sam"), selection: NSRange(location: 0, length: 16)) }],
              saves: "- [ ] Budget @owner(sam)\n- [ ] Call them @owner(sam)\nTimeline\n"),
        .init("a time goes to the end of the line with the selection", "Budget\nCall them\nTimeline\n",
              [timestamp(0, 6), type(" agreed"), timestamp(35, 0)],
              saves: "Budget [12:00](#t=720) agreed\nCall them\nTimeline [12:00](#t=720)\n"),
        .init("a time goes to the end of the line with the caret in bold text, with carriage returns", "**One\r\nTwo**\r\n",
              [timestamp(1, 0), type("x")], saves: "**One** [12:00](#t=720)x\r\n**Two**\r\n"),
        .init("a time goes to the line with the caret in a quote", "> One\n> Two\n",
              [timestamp(1, 0)], saves: "> One [12:00](#t=720)\n> Two\n"),
        .init("a time goes to the line with the caret in lines kept as their source", "a\\*b\nTwo\n",
              [timestamp(1, 0), type("x")], saves: "a\\*b [12:00](#t=720)x\nTwo\n"),
        .init("text typed after a time that went below code stands behind the time", "```\na\n```\n\nEnd\n",
              [timestamp(0, 0), type("x")], saves: "```\na\n```\n\n[12:00](#t=720)x\n\nEnd\n"),
        .init("chapter lines come into view when the rail goes, and undo keeps them there", "one\n\n00:10 Topic\n",
              [edit(3, 0, " more"), { _ in .chapterLines(hidden: false) }, edit(20, 0, "s")], saves: "one more\n\n00:10 Topics\n"),
        .init("a typed line that starts with a clock is in view after a load", "one\n\n10:30 Call the supplier\n", hidesChapterLines: false,
              [edit(27, 0, " today")], saves: "one\n\n10:30 Call the supplier today\n"),
        .init("a slash that is a link is no menu sign", "[/](https://example.com)\n",
              [command(0) { .insertBlock(.block(.todo), $0, playheadSeconds: 0) }], saves: "[/](https://example.com)\n\n- [ ] \n"),
        .init("bold over a link on a space keeps the address", "a [ ](https://example.com) b\n",
              [onAll(.mark(.bold))], saves: "**a** [ ](https://example.com) **b**\n"),
        .init("Turn into takes the text a line kept as its source holds now", "#### Low\n",
              [edit(8, 0, " risk by Friday"), command(0) { .turnInto($0, .heading3) }], saves: "### Low risk by Friday\n"),
        .init("Turn into keeps the details of a task with an escape", "- [x] Read a\\*b @owner(ada)\n",
              [command(0) { .turnInto($0, .quote) }], saves: "> Read a\\*b @owner(ada)\n"),
        .init("Turn into Divider keeps the text and puts the divider below it", "- [ ] Send it @owner(sam)\n",
              [command(0) { .turnInto($0, .divider) }], saves: "- [ ] Send it @owner(sam)\n\n---\n"),
        .init("Turn into Divider replaces a line without text, and typing goes on below it", "- \n",
              [command(0) { .turnInto($0, .divider) }, type("Next")], saves: "---\nNext\n"),
        .init("text typed after Divider from a slash stands below the divider", "",
              [edit(0, 0, "/"), slash(.divider), type("N")], saves: "---\nN\n"),
        .init("Divider from a slash below text leaves the line under it alone", "one\ntwo\n",
              [edit(3, 0, "\n"), edit(4, 0, "/"), slash(.divider), type("N")], saves: "one\n---\nN\ntwo\n"),
        .init("Divider from a slash uses the empty line that is there", "one\n\n\ntwo\n",
              [edit(3, 0, "\n"), edit(4, 0, "\n"), edit(4, 0, "/"), slash(.divider), type("N")], saves: "one\n---\nN\n\n\ntwo\n"),
        .init("a mark below a quote stands outside it", "> Said\n",
              [command(0) { .addLine(below: $0, "[14:03:20] ") }, type("B")], saves: "> Said\n\n[14:03:20] B\n"),
        .init("a mark below a callout stands outside it", "> [!NOTE]\n> Mind\n",
              [command(0) { .addLine(below: $0, "[14:03:20] ") }, type("B")], saves: "> [!NOTE]\n> Mind\n\n[14:03:20] B\n"),
        .init("a mark below code stands outside it", "```\na\n```\n",
              [command(0) { .addLine(below: $0, "[14:03:20] ") }, type("B")], saves: "```\na\n```\n\n[14:03:20] B\n"),
        .init("a mark below a toggle stands outside it", details,
              [command(0) { .addLine(below: $0, "[14:03:20] ") }, type("B")], saves: details + "\n[14:03:20] B\n"),
        .init("a mark below a table stands outside it", "| a |\n|---|\n| 1 |\n",
              [command(0) { .addLine(below: $0, "[14:03:20] ") }, type("B")], saves: "| a |\n|---|\n| 1 |\n\n[14:03:20] B\n"),
        .init("a toggle turned into a divider and then into text keeps its text above the divider", "Limit Friday's release.\n",
              [command(0) { .turnInto($0, .toggle) }, command(0) { .turnInto($0, .divider) }, command(0) { .turnInto($0, .text) }],
              saves: "Limit Friday's release.\n\n---\n"),
        .init("a quote moved below a tag stays a quote, with an empty line above", "Alpha\n> Quote\n<div>\nRaw\n</div>\n",
              [edit(0, 5, ""), command(1) { .move($0, .init(title: "Position 3", index: 2, ownerSlug: nil)) }],
              saves: "\n<div>\nRaw\n</div>\n\n> Quote\n"),
        .init("Turn into Quote keeps every line of a nested list", "  - a\n  - b\n", [command(0) { .turnInto($0, .quote) }],
              saves: ">   - a\n>   - b\n"),
        .init("Turn into Code keeps every row of a table, with carriage returns", "| a |\r\n|---|\r\n| 1 |\r\n",
              [command(0) { .turnInto($0, .codeBlock) }], saves: "```\r\n| a |\r\n|---|\r\n| 1 |\r\n```\r\n"),
        .init("Turn into Text keeps the body of a toggle", details, [command(0) { .turnInto($0, .text) }], saves: "More\nBody\n"),
        .init("Turn into Toggle keeps the lines below the first in view", "One\nTwo\n", [command(0) { .turnInto($0, .toggle) }],
              saves: "<details>\n<summary>One</summary>\n\nTwo\n</details>\n"),
        .init("Bold on a line that is partly bold makes all of it bold", "See **bold** text\n", [onAll(.mark(.bold))], saves: "**See bold text**\n"),
        .init("a second Bold on that line takes it off", "See **bold** text\n", [onAll(.mark(.bold)), onAll(.mark(.bold))], saves: "See bold text\n"),
        .init("Bold over two blocks of which one is bold makes both bold", "**One**\n\nTwo\n", [onAll(.mark(.bold))], saves: "**One**\n\n**Two**\n"),
        .init("a second Bold over two blocks takes it off both", "**One**\n\nTwo\n", [onAll(.mark(.bold)), onAll(.mark(.bold))], saves: "One\n\nTwo\n"),
        .init("Bold leaves code in the line alone, and a second one takes it off the rest", "Read `code` **now**\n",
              [onAll(.mark(.bold)), onAll(.mark(.bold))], saves: "Read `code` now\n"),
        .init("Inline code on a line that is partly bold is one piece of code", "**a** b\n", [onAll(.mark(.inlineCode))], saves: "`a b`\n"),
        .init("Bold over two lines closes on each line", "- a\nx\n", [onAll(.mark(.bold))], saves: "- **a**\n**x**\n"),
        .init("Bold over a second line typed under a bullet closes on each line", "- a\n", [edit(1, 0, "\nx"), onAll(.mark(.bold))],
              saves: "- **a**\n**x**\n"),
        .init("Color over two lines of a quote closes on each line", "> One\n> Two\n", [command(0) { .color($0, .green) }],
              saves: "> <span data-color=\"green\">One</span>\n> <span data-color=\"green\">Two</span>\n"),
        .init("a mark over two lines closes when they become a heading and a line", "**One\nTwo**\n",
              [command(0) { .turnInto($0, .heading2) }], saves: "## **One**\n**Two**\n"),
        .init("a link over two lines closes on each, with brackets in the address", "One\nTwo\n",
              [onAll(.link("https://example.com/a_(b)"))],
              saves: "[One](https://example.com/a_%28b%29)\n[Two](https://example.com/a_%28b%29)\n"),
        .init("Bold leaves a line alone that would show its signs", "- a\n", [edit(1, 0, "</b>"), onAll(.mark(.bold)), command(0) { .duplicate($0) }],
              saves: "- a</b>\n\n- a</b>\n"),
        .init("Insert timestamp adds a time beside the one a task has", "- [ ] Send deck [08:41](#t=521)\n",
              [command(0) { .insertTimestamp($0, time, caret: 0) }], saves: "- [ ] Send deck [12:00](#t=720) [08:41](#t=521)\n"),
        .init("Insert timestamp gives a task its time", "- [ ] Send deck\n",
              [command(0) { .insertTimestamp($0, time, caret: 0) }], saves: "- [ ] Send deck [12:00](#t=720)\n"),
        .init("Insert timestamp reaches a line kept as its source", "#### Low\n",
              [command(0) { .insertTimestamp($0, time, caret: 0) }], saves: "#### Low [12:00](#t=720)\n"),
        .init("Insert timestamp goes below code", "```\na\n```\n",
              [command(0) { .insertTimestamp($0, time, caret: 0) }], saves: "```\na\n```\n\n[12:00](#t=720)\n"),
        .init("an answer keeps the line typed below its text meanwhile", "Point one\n",
              [edit(9, 0, "\nPoint two"), command(0) { .acceptSuggestion($0, range: nil, replacement: "Better", original: "Point one") }],
              saves: "Better\nPoint two\n"),
        .init("an answer to text that was changed goes below it", "Point one\n\nLast\n",
              [edit(0, 1, "J"), command(0) { .acceptSuggestion($0, range: nil, replacement: "Better", original: "Point one") }],
              saves: "Joint one\n\nBetter\n\nLast\n"),
        .init("an answer to a selection finds its text where it moved to", "Alpha beta gamma\n",
              [edit(0, 0, "New "), command(0) { .acceptSuggestion($0, range: NSRange(location: 6, length: 4), replacement: "delta", original: "beta") }],
              saves: "New Alpha delta gamma\n"),
        .init("an answer goes below text that holds its words twice", "a plan, a plan\n",
              [command(0) { .acceptSuggestion($0, range: nil, replacement: "Better", original: "plan") }], saves: "a plan, a plan\n\nBetter\n"),
        .init("an answer to a line that became a divider goes below it, with carriage returns", "One\r\n\r\n---\r\n",
              [command(1) { .acceptSuggestion($0, range: nil, replacement: "Better", original: "Two") }],
              saves: "One\r\n\r\n---\r\n\r\nBetter\r\n"),
        .init("an answer to a block that is gone goes to the end of the notes", "One\n\nTwo\n",
              [command(0) { _ in .acceptSuggestion(UUID(), range: nil, replacement: "Better", original: "Gone") }],
              saves: "One\n\nTwo\n\nBetter\n"),
        .init("a link to a code block stays out of the code", "```\na\n```\n", [command(0) { .addAnchor($0) }],
              saves: "<a id=\"b1\"></a>\n```\na\n```\n"),
    ]
}
