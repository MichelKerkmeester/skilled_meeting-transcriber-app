// ───────────────────────────────────────────────────────────────
// MODULE: Notes Block Editor Random Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Testing
@testable import TranscriberApp

/// The rules that keep every word are checked on the page alone, in `notes-page-run.swift`. The real
/// editor then runs beside such a page and has to show, save and undo the same after every step.
///
/// `NOTES_EDIT_SEEDS=50 NOTES_EDIT_FIRST_SEED=1000 NOTES_EDIT_STEPS=20000` runs more than the gate does.
@Suite("Notes block editor random edits")
@MainActor
struct NotesBlockEditorRandomTests {
    private static let environment = ProcessInfo.processInfo.environment
    private static let seeds = environment["NOTES_EDIT_SEEDS"].flatMap(UInt64.init) ?? 60
    private static let firstSeed = environment["NOTES_EDIT_FIRST_SEED"].flatMap(UInt64.init) ?? 1
    // 120 steps per seed let the run exercise every known action, Strikethrough included. At 80
    // the default seeds never apply a strikethrough mark, so the action check below proves nothing.
    private static let stepsPerSeed = environment["NOTES_EDIT_STEPS"].flatMap(Int.init) ?? 120

    @Test("Random edits and commands on the page lose no word, save what it shows and load back the same")
    func randomEditsKeepEveryWord() {
        let run = NotesPageRandomRun(seeds: Self.firstSeed..<(Self.firstSeed + Self.seeds), stepsPerSeed: Self.stepsPerSeed)
        print("notes page run: \(run.summary)")
        #expect(run.failures.isEmpty, "\(run.failures.prefix(25).joined(separator: "\n"))")
        // An edit that completes or breaks a mark may show other signs. That has to stay the
        // exception, or the text comparison would prove little.
        #expect(run.exactSteps * 100 > run.textSteps * 90, "\(run.summary)")
        if run.failures.isEmpty { #expect(run.actionNames == NotesPageRandomRun.knownActions) }
        #expect(run.slashMenusUsed > 0)
    }

    @Test("An edit or command that once changed other notes saves as expected and undoes", arguments: NotesPageCase.all)
    func foundCaseHolds(_ found: NotesPageCase) {
        if let problem = found.problem() { Issue.record("\(problem)") }
    }

    @Test("The editor shows, saves and undoes the same as the page alone after random keys and menu commands")
    func editorFollowsThePage() {
        var failures: [String] = []
        var steps = 0
        var seen: Set<EditorRun.Command> = []
        for seed in Self.firstSeed..<(Self.firstSeed + Self.seeds) {
            var random = SeededGenerator(seed: seed)
            var step = 0
            var failed = false
            while step < Self.stepsPerSeed, !failed {
                autoreleasepool {
                    let run = EditorRun(source: NotesRandomText.randomNotes(using: &random))
                    for _ in 0..<min(NotesPageRandomRun.stepsPerNotes, Self.stepsPerSeed - step) {
                        if let problem = run.randomStep(using: &random) {
                            failures.append("seed \(seed) step \(step): \(problem)")
                            failed = true
                            break
                        }
                        step += 1
                    }
                    seen.formUnion(run.commandsRun)
                    run.close()
                }
            }
            steps += step
        }
        print("notes editor run: seeds \(Self.firstSeed) to \(Self.firstSeed + Self.seeds - 1), \(steps) steps, \(failures.count) seeds failed")
        #expect(failures.isEmpty, "\(failures.prefix(25).joined(separator: "\n"))")
        // Every command of the tables has to run, or the test above says nothing about it.
        let missed = EditorRun.Command.all.filter { !seen.contains($0) }
        if failures.isEmpty { #expect(missed.isEmpty, "never run: \(missed)") }
    }

    @Test("A heading with a pipe over a delimiter row stays a heading, and an address is one word")
    func headingsAndBrokenLinksLoadAsTheyAre() {
        #expect(NotesBlockDocument.parse("### a | b\n|---|---|\n").blocks.first?.kind == .heading(level: 3))
        for text in ["[Doc](one\ntwo)", "[Doc](one two)", "[](one)", "[Doc](one[two](three"] {
            #expect(NotesInlineParser.parse(text).plainText == text)
        }
        #expect(NotesInlineParser.parse("[Doc](one \"two\")").plainText == "Doc")
        #expect(NotesInlineParser.parse("[a [Doc](one)").plainText == "[a Doc")
    }

    @Test("A command never replaces the text of the block it was opened on")
    func menusKeepTheBlockTheyOpenOn() throws {
        let session = NotesBlockEditorSession(markdown: "Alpha\n\nBeta\n", width: 720)
        let beta = session.document.blocks[1].id
        session.openSlash(for: beta)
        session.runSlashAction(TranscriberAction(id: "slash-h2", title: "", symbol: ""))
        #expect(session.controller.document.serialized() == "Alpha\n\nBeta\n\n## \n")
        session.controller.undo()
        // The menu of one block can be open while the caret stands in another.
        session.controller.placeCaret(inBlockAt: 0)
        session.runBlockMenuAction("turn-into-quote", blockID: beta)
        #expect(session.controller.document.serialized() == "Alpha\n\n> Beta\n")
        #expect(session.suggestionTarget(blockID: beta)?.text == "Beta")
        session.controller.acceptSuggestion(blockID: beta, range: nil, replacement: "Other", original: "Gone")
        #expect(session.controller.document.serialized() == "Alpha\n\n> Beta\n\nOther\n")
    }

    @Test("A command takes text still in composition with it and works on the line it stands in")
    func commandKeepsComposition() {
        let run = EditorRun(source: "Alpha\n\nBeta\n")
        let view = run.controller.textView
        view.setMarkedText("にほん", selectedRange: NSRange(location: 3, length: 0), replacementRange: NSRange(location: 5, length: 0))
        #expect(view.hasMarkedText())
        run.controller.convertSelectedBlock(to: .heading2)
        #expect(run.controller.document.serialized() == "## Alphaにほん\n\nBeta\n")
    }
}

/// One set of notes in a real editor session, with the page alone beside it. It needs no window, so
/// a long run puts no load on the screen.
@MainActor
final class EditorRun {
    let session: NotesBlockEditorSession
    var controller: NotesBlockEditorController { session.controller }
    private(set) var model: NotesPageRun
    private(set) var commandsRun: Set<Command> = []

    init(source: String) {
        session = NotesBlockEditorSession(markdown: source, width: 720)
        session.people = ["Ada Vale", "Sam Reed"]
        session.playheadSeconds = { 720 }
        model = NotesPageRun(source: source)
        controller.textView.clipboard = NSPasteboard.withUniqueName()
    }

    func close() { controller.textView.clipboard.releaseGlobally() }

    // MARK: Commands

    /// Every command a person can reach, read from the tables the bar and the menus are built from.
    enum Command: Hashable, CustomStringConvertible {
        case toolbar(NotesToolbarCommand)
        case blockMenu(String)
        case slash(String)
        case bubble(SelectionBubbleSkill)
        case row(Row)

        /// The controls that stand beside a line instead of in a menu.
        enum Row: String, CaseIterable { case check, owner, noOwner, due, noDue, addTask, moveTo, noColor }

        @MainActor static let all: [Command] = {
            func ids(_ sections: [TranscriberActionSection]) -> [String] {
                sections.flatMap(\.actions).flatMap { [$0.id] + ids($0.children ?? []) }
            }
            let toolbar = NotesToolbarModel().allCommands + [.undo, .redo] + NotesToolbarBlockType.allCases.map { .insertBlock($0) }
            let slash = TranscriberSlashInserterModel.leftSections(timeLabel: "12:00", people: ["Ada Vale"]) + TranscriberSlashInserterModel.rightSections()
            var seen: Set<Command> = []
            return (toolbar.map { .toolbar($0) } + ids(TranscriberBlockActionMenu.rootSections()).map { .blockMenu($0) }
                + ids(slash).map { .slash($0) } + SelectionBubbleSkill.allCases.map { .bubble($0) }
                + Row.allCases.map { .row($0) }).filter { seen.insert($0).inserted }
        }()

        var description: String {
            switch self {
            case .toolbar(let command): return "toolbar \(command)"
            case .blockMenu(let id), .slash(let id): return id
            case .bubble(let skill): return "bubble \(skill)"
            case .row(let row): return "row \(row)"
            }
        }
    }

    /// What a command of the menus has to do to the page.
    private enum Meaning {
        /// Opens a menu or acts outside the notes.
        case nothing
        case undo, redo
        case edit(NotesBlockCommand)
        /// Accepts a suggestion for the selection, or for the whole block when nothing is selected.
        case suggest(UUID)
    }

    private static let link = "https://example.com/q"
    private static let kinds: [String: NotesBlockTypeTarget] = [
        "text": .text, "heading1": .heading1, "heading2": .heading2, "heading3": .heading3, "h1": .heading1, "h2": .heading2,
        "h3": .heading3, "bulleted": .bulletedList, "numbered": .numberedList, "todo": .todo, "quote": .quote, "callout": .callout,
        "codeBlock": .codeBlock, "code": .codeBlock, "toggle": .toggle, "divider": .divider,
    ]

    /// Nil for a command nobody wrote down here, which fails the run.
    private func meaning(of command: Command, menu: NotesBlock, caret: NotesBlock, pick: Int) -> Meaning? {
        switch command {
        case .toolbar(let command):
            switch command {
            case .undo: return .undo
            case .redo: return .redo
            case .blockType, .ask, .moreFormatting: return .nothing
            case .mark(let mark):
                switch mark {
                case .bold: return .edit(.mark(.bold))
                case .italic: return .edit(.mark(.italic))
                case .underline: return .edit(.mark(.underline))
                case .strikethrough: return .edit(.mark(.strikethrough))
                case .inlineCode: return .edit(.mark(.inlineCode))
                // The address field opens for text selected in the block the selection starts in.
                case .link: return model.page.selectedPart(controller.textView.selectedRange()).map { $0.selection.length > 0 } == true
                    ? .edit(.link(Self.link)) : .nothing
                }
            case .insertBlock(let type): return .edit(.turnSelectionInto(NotesBlockTypeTarget(type)))
            case .insertTimestamp:
                let part = model.page.selectedPart(controller.textView.selectedRange())
                return .edit(.insertTimestamp(caret.id, NotesTimestampLink(seconds: 720, display: "12:00"), caret: part.map { NSMaxRange($0.selection) } ?? 0))
            case .improve: return .suggest(caret.id)
            case .skill(let skill): return skill.writingSkill == nil ? .edit(.makeActionItem(inheritedOwnerSlug: nil)) : .suggest(caret.id)
            }
        case .blockMenu(let id):
            if id.hasPrefix("color-"), let color = NotesTextColor(rawValue: String(id.dropFirst("color-".count))) { return .edit(.color(menu.id, color)) }
            if id.hasPrefix("turn-into-"), let kind = Self.kinds[String(id.dropFirst("turn-into-".count))] { return .edit(.turnInto(menu.id, kind)) }
            switch id {
            case TranscriberBlockActionMenu.turnIntoID, TranscriberBlockActionMenu.moreTypesID, TranscriberBlockActionMenu.colorID,
                 TranscriberBlockActionMenu.moveToID, TranscriberBlockActionMenu.askID: return .nothing
            case TranscriberBlockActionMenu.duplicateID: return .edit(.duplicate(menu.id))
            case TranscriberBlockActionMenu.copyLinkID: return .edit(.addAnchor(menu.id))
            case TranscriberBlockActionMenu.deleteID: return .edit(.delete(menu.id))
            case TranscriberBlockActionMenu.improveID: return .suggest(menu.id)
            default: return nil
            }
        case .slash(let id):
            func insert(_ command: NotesSlashCommand) -> Meaning { .edit(.insertBlock(command, menu.id, playheadSeconds: 720)) }
            switch id {
            case "slash-timestamp": return insert(.timestamp)
            case "slash-action-item": return insert(.actionItem)
            case "slash-transcript": return insert(.transcript)
            case "slash-owner-ada-vale": return insert(.actionItemFor("ada-vale"))
            default: return Self.kinds[String(id.dropFirst("slash-".count))].map { insert(.block($0)) }
            }
        case .bubble(let skill):
            switch skill {
            case .improveWriting, .proofread, .shorten: return .suggest(caret.id)
            case .makeActionItem: return .edit(.makeActionItem(inheritedOwnerSlug: nil))
            }
        case .row(let row):
            switch row {
            case .check: return .edit(.toggleTask(menu.id))
            case .owner: return .edit(.setOwner(menu.id, "sam-reed"))
            case .noOwner: return .edit(.setOwner(menu.id, nil))
            case .due: return .edit(.setDueDate(menu.id, "2025-10-10"))
            case .noDue: return .edit(.setDueDate(menu.id, nil))
            case .addTask:
                return .edit(.addTask(after: model.page.document.taskItems().last { $0.ownerSlug == "ada-vale" }?.blockID, ownerSlug: "ada-vale"))
            case .noColor: return .edit(.color(menu.id, nil))
            case .moveTo:
                let targets = NotesBlockInteractions.moveTargets(in: model.page.document, blockID: menu.id, people: session.people)
                return .edit(.move(menu.id, targets[pick % targets.count]))
            }
        }
    }

    // MARK: Steps

    /// Runs one random step and returns what went wrong, if anything did.
    func randomStep(using random: inout SeededGenerator) -> String? {
        let before = model.page
        let name: String
        let problem: String?
        if random.chance(3), !before.visibleBlocks.isEmpty {
            let command = Command.all.randomElement(using: &random)!
            let selection = model.randomSelection(using: &random)
            let block = Int.random(in: 0..<before.visibleBlocks.count, using: &random)
            name = "\(command) on block \(block), selection \(selection)"
            problem = run(command, selection: selection, block: block, pick: Int.random(in: 0..<100, using: &random))
        } else {
            var step = model.randomStep(using: &random)
            if case .command = step { step = .undo }
            name = "\(step)"
            problem = run(step, asKeys: random.chance(2))
        }
        guard let failure = problem ?? difference() else { return nil }
        return "\(failure)\n    step   \(name)\n    notes  \(before.document.serialized().debugDescription)"
            + "\n    shown  \(before.shownText.debugDescription)\n    now    \(controller.textView.string.debugDescription)"
            + "\n    saves  \(controller.document.serialized().debugDescription)"
    }

    /// Does a step in the text view and on the page alone. `asKeys` takes the way of the keyboard and
    /// the clipboard where there is one.
    private func run(_ step: NotesPageRun.Step, asKeys: Bool) -> String? {
        let view = controller.textView
        switch step {
        case .undo: controller.undo()
        case .redo: controller.redo()
        case .reload: controller.loadMarkdown(controller.markdown)
        case .chapterLines(let hidden): controller.setHidesChapterLines(hidden)
        case .command: return "commands run through the menus"
        case .type: return "only the named cases type at the caret"
        case .slashMenu(let choice):
            guard let line = session.slashBlockID else { return "the slash menu is not open" }
            let letters = session.slashLetters
            session.closeSlash()
            controller.insertSlashCommand(choice, blockID: line, letters: letters, playheadSeconds: 720)
        case .compose(let range, let first, let final):
            view.setSelectedRange(range)
            view.setMarkedText(first, selectedRange: NSRange(location: first.utf16.count, length: 0), replacementRange: range)
            view.insertText(final, replacementRange: NSRange(location: NSNotFound, length: 0))
        case .edit(let changes, let selection, let lastFirst):
            guard changes.count > 1 else {
                guard let change = changes.first else { return nil }
                return type(change, selection: selection, asKeys: asKeys)
            }
            view.setSelectedRange(selection)
            var moved = 0
            for change in changes.sorted(by: { ($0.range.location > $1.range.location) == lastFirst }) {
                let place = NSRange(location: change.range.location + (lastFirst ? 0 : moved), length: change.range.length)
                moved += change.insertedText.utf16.count - change.range.length
                guard view.shouldChangeText(in: place, replacementString: change.insertedText) else { continue }
                view.textStorage?.replaceCharacters(in: place, with: change.insertedText)
            }
            view.didChangeText()
        }
        return model.step(step)
    }

    private func type(_ change: NotesTextChange, selection: NSRange, asKeys: Bool) -> String? {
        let view = controller.textView
        var start = selection
        if asKeys, change.insertedText.isEmpty, change.range.length == 1 {
            start = NSRange(location: NSMaxRange(change.range), length: 0)
            view.setSelectedRange(start)
            view.deleteBackward(nil)
        } else if asKeys, !change.insertedText.isEmpty {
            view.setSelectedRange(change.range)
            start = change.range
            view.clipboard.clearContents()
            view.clipboard.setString(change.insertedText, forType: .string)
            view.paste(nil)
        } else {
            view.setSelectedRange(selection)
            view.insertText(change.insertedText, replacementRange: change.range)
        }
        if let problem = model.step(.edit([change], selection: start)) { return problem }
        return view.selectedRange() == model.selection ? nil : "caret at \(view.selectedRange()), wanted \(model.selection)"
    }

    private func run(_ command: Command, selection: NSRange, block: Int, pick: Int) -> String? {
        model.leaveSlashMenu()
        let rows = controller.visibleBlocks
        guard rows.count == model.page.visibleBlocks.count else { return "the editor shows \(rows.count) blocks" }
        controller.textView.setSelectedRange(selection)
        session.selectedRange = selection
        let row = rows[block].id
        let menu = model.page.visibleBlocks[block]
        guard let caret = model.page.block(at: selection.location) else { return nil }
        guard let meaning = meaning(of: command, menu: menu, caret: caret, pick: pick) else { return "nothing says what \(command) does" }
        commandsRun.insert(command)
        if case .suggest(let id) = meaning {
            guard id == menu.id || id == caret.id,
                  let target = session.suggestionTarget(blockID: command == .blockMenu(TranscriberBlockActionMenu.improveID) ? row : nil) else { return nil }
            session.acceptSuggestion(NotesSuggestionProposal(skillTitle: "", providerLabel: "", originalText: target.text, proposedText: "Better",
                                                             blockID: target.blockID, range: target.range, isSummaryPreview: false, previousNotes: nil))
            return model.step(.command(.acceptSuggestion(id, range: target.range, replacement: "Better", original: target.text), selection: selection))
        }

        var start = selection
        switch command {
        case .toolbar(.mark(.link)):
            session.beginLinkEntry()
            session.linkURL = Self.link
            if session.linkEntryRequested { session.commitLinkEntry() }
        case .toolbar(let other): session.run(other)
        case .blockMenu(let id): session.runBlockMenuAction(id, blockID: row)
        case .slash(let id):
            session.openSlash(for: row)
            start = controller.textView.selectedRange()
            session.runSlashAction(TranscriberAction(id: id, title: "", symbol: ""))
        case .bubble: controller.makeActionItemFromSelection()
        case .row(let kind):
            switch kind {
            case .check: controller.toggleTask(blockID: row)
            case .owner: session.setOwner(blockID: row, person: "Sam Reed")
            case .noOwner: session.setOwner(blockID: row, person: nil)
            case .due: session.setDue(blockID: row, isoDate: "2025-10-10")
            case .noDue: session.setDue(blockID: row, isoDate: nil)
            case .addTask: session.addTask(forGroup: "ada-vale")
            case .noColor: controller.setColor(blockID: row, color: nil)
            case .moveTo:
                let targets = NotesBlockInteractions.moveTargets(in: controller.document, blockID: row, people: session.people)
                session.commitDrag(blockID: row, target: targets[pick % targets.count])
            }
        }
        session.panel = nil
        switch meaning {
        case .nothing, .suggest: return nil
        case .undo: return model.step(.undo)
        case .redo: return model.step(.redo)
        case .edit(let edit): return model.step(.command(edit, selection: start))
        }
    }

    /// Where the editor and the page alone went apart. The blocks have other ids in the two.
    private func difference() -> String? {
        let page = model.page
        if controller.document.serialized() != page.document.serialized() {
            return "the editor saves other notes than the page: \(page.document.serialized().debugDescription)"
        }
        if !controller.textView.string.isIdentical(to: page.shownText) { return "the editor shows other text than the page: \(page.shownText.debugDescription)" }
        if !controller.page.shownText.isIdentical(to: page.shownText) { return "the text view shows other text than the editor holds" }
        if controller.canUndo != model.canUndo || controller.canRedo != model.canRedo { return "undo or redo is offered at the wrong time" }
        return nil
    }
}
