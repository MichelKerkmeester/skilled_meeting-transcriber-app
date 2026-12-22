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
        textView.allowsUndo = false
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
        #expect(MeetingActionBarPattern.savedStatusLabel == "Saved on this Mac")
        #expect(MeetingActionBarPattern.savingStatusLabel == "Saving")
    }

    @Test("Toolbar commands drive block conversions and marks")
    func toolbarCommandsDriveBlocks() {
        let model = NotesToolbarModel()
        let labels = model.primaryCommands.map(\.accessibilityLabel)
        for expected in ["Undo", "Redo", "Bold", "Italic", "Underline", "Strikethrough", "Inline code", "Link",
                         "Bulleted list", "Numbered list", "To-do", "Quote", "Callout", "Divider",
                         "Insert timestamp", "Improve", "Ask"] {
            #expect(labels.contains(expected), "missing toolbar command \(expected)")
        }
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

    @Test("Compact toolbar overflow keeps every command reachable")
    func compactToolbarOverflowKeepsAllCommands() {
        let full = NotesToolbarModel(isCompact: false)
        let compact = NotesToolbarModel(isCompact: true)
        let compactIDs = Set(compact.primaryCommands.map(\.id))
        #expect(compactIDs.contains("insertBlock-bulletedList") || compactIDs.contains("block-bulletedList"))
        #expect(compactIDs.contains("more-formatting"))
        #expect(!compactIDs.contains("block-numberedList"))
        #expect(!compactIDs.contains("block-quote"))
        #expect(!compactIDs.contains("block-callout"))
        #expect(!compactIDs.contains("block-divider"))
        let overflowIDs = Set(compact.overflowCommands.map(\.id))
        #expect(overflowIDs.contains("block-numberedList"))
        #expect(overflowIDs.contains("block-quote"))
        #expect(overflowIDs.contains("block-callout"))
        #expect(overflowIDs.contains("block-divider"))
        #expect(Set(compact.allCommands.filter { $0 != .moreFormatting }.map(\.id)) == Set(full.allCommands.map(\.id)))
        let sections = compact.overflowSections
        #expect(sections.first?.title == "More formatting")
        #expect(sections.first?.actions.count == 4)
        #expect(!full.primaryCommands.contains(.moreFormatting))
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
        #expect(NotesEditorMetrics.dragPreviewWidth == 660)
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
        #expect(titles.contains("Improve"))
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
        let improve = try #require(actions.first { $0.title == "Improve" })
        #expect(improve.shortcut == TranscriberShortcut("i", [.option, .command]))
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
        controller.convertSelectedBlock(to: .divider)
        #expect(controller.document.blocks[0].kind == .divider)
        controller.convertSelectedBlock(to: .text)
        #expect(controller.document.blocks[0].kind == .paragraph)
        #expect(harness.controller.canUndo)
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
        #expect(MeetingActionBarPattern.seekSeconds(timestamp: "08:24") == 504)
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
                                                              range: NSRange(location: 0, length: 5),
                                                              inheritedOwnerSlug: "jordan-vale")
        #expect(updated.serialized().contains("- [ ] Draft"))
        #expect(updated.blocks[0].task?.ownerSlug == "avery-quinn")
        let plain = NotesBlockDocument.parse("Check dictionary import on a clean Mac.\n")
        let unowned = NotesBlockInteractions.makingActionItem(in: plain, blockID: plain.blocks[0].id,
                                                              range: NSRange(location: 6, length: 17),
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

    @Test("Suggestions use the app Ask model and label on-device as Ask On this Mac")
    func suggestionUsesAskOnThisMacModel() async throws {
        var localConfig = AppConfig()
        localConfig.meetingSummaryBackend = MeetingSummaryBackendOption.gemmaMLX.backend
        #expect(NotesSuggestionProvider.label(config: localConfig) == "Ask · On this Mac")
        var hostedConfig = AppConfig()
        hostedConfig.meetingSummaryBackend = MeetingSummaryBackendOption.chatGPT.backend
        #expect(NotesSuggestionProvider.label(config: hostedConfig) == "Ask · ChatGPT")
        #expect(NotesSuggestionProvider.isOnDevice(.ollama))
        #expect(!NotesSuggestionProvider.isOnDevice(.anthropic))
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
        #expect(NotesWritingSkill.blockImprove.title == "Improve")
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
        #expect(MeetingActionBarPattern.seekSeconds(timestamp: "08:41") == 521)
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

    @Test("Page actions stay visible beside the tabs and shorten only Regenerate")
    func pageActionsStayVisibleBesideTabs() {
        #expect(MeetingActionBarPattern.notesPageActions == ["Template", "Regenerate summary", "Copy", "Export", "Ask"])
        #expect(MeetingActionBarPattern.notesCompactPageActions == ["Template", "Regenerate", "Copy", "Export", "Ask"])
        #expect(MeetingActionBarPattern.transcriptPageActions == ["Add to notes", "Copy", "Export", "Ask"])
        #expect(MeetingActionBarPattern.notesFooterTitle == "Notes")
        #expect(MeetingActionBarPattern.notesFooterActions == ["Copy notes", "Ask", "Actions"])
        #expect(MeetingActionBarPattern.notesFooterKeys == ["⇧⌘C", "⌘J", "⌘K"])
        #expect(MeetingActionBarPattern.savedStatusLabel == "Saved on this Mac")
        #expect(NotesEditorMetrics.pageActionsRowHeight == 48)
        #expect(NotesEditorMetrics.pageActionHeight == 28)
        #expect(NotesEditorMetrics.actionFooterHeight == 38)
        let action = TranscriberPageAction(id: "ask", title: "Ask", symbol: "bubble.left.and.bubble.right", emphasis: .tinted)
        #expect(action.emphasis == .tinted)
        _ = TranscriberPageActions(actions: [action])
    }

    @Test("Transcript tab follows the action bar pattern and Add to notes quote")
    func transcriptActionBarPattern() {
        #expect(MeetingActionBarPattern.transcriptCardWidth == 792)
        #expect(MeetingActionBarPattern.transcriptHeaderHeight == 48)
        #expect(MeetingActionBarPattern.transcriptFindRowHeight == 44)
        #expect(MeetingActionBarPattern.transcriptRowHeight == 42)
        #expect(MeetingActionBarPattern.transcriptSpeakerColumnWidth == 92)
        #expect(MeetingActionBarPattern.transcriptFooterTitle == "Transcript")
        #expect(MeetingActionBarPattern.transcriptFooterActions == ["Copy transcript", "Ask", "Actions"])
        #expect(MeetingActionBarPattern.transcriptFooterKeys == ["⇧⌘C", "⌘J", "⌘K"])
        #expect(MeetingActionBarPattern.transcriptFindPlaceholder == "Find in transcript")
        #expect(MeetingActionBarPattern.transcriptSpeakerFilter == "All speakers")
        #expect(MeetingActionBarPattern.transcriptFollowLabel == "Follow playback")
        let quote = MeetingActionBarPattern.transcriptQuoteBlock(excerpt: "Let's keep the old exporter available.", timestamp: "08:24", seconds: 504)
        #expect(quote == "> Let's keep the old exporter available. [08:24](#t=504)")
        let parsed = NotesBlockDocument.parse("## Summary\nShip Friday.\n\n\(quote)\n")
        #expect(parsed.serialized() == "## Summary\nShip Friday.\n\n\(quote)\n")
        #expect(parsed.blocks.contains { $0.kind == .quote && $0.timestampLink?.seconds == 504 })
        #expect(TranscriberMatchCount.findPosition(1, count: 4) == "2 of 4")
    }

    @Test("All meetings list follows the action bar pattern")
    func meetingsListActionBarPattern() {
        #expect(MeetingActionBarPattern.meetingsCardWidth == 792)
        #expect(MeetingActionBarPattern.meetingsHeaderHeight == 48)
        #expect(MeetingActionBarPattern.meetingsSearchRowHeight == 44)
        #expect(MeetingActionBarPattern.meetingsRowHeight == 42)
        #expect(MeetingActionBarPattern.meetingsFooterHeight == 38)
        #expect(MeetingActionBarPattern.allMeetingsPageActions == ["New folder", "Move", "Copy notes", "Export", "Ask"])
        #expect(MeetingActionBarPattern.allMeetingsFooterTitle == "All meetings")
        #expect(MeetingActionBarPattern.allMeetingsFooterActions == ["Open meeting", "Ask", "Actions"])
        #expect(MeetingActionBarPattern.allMeetingsFooterKeys == ["↵", "⌘J", "⌘K"])
        #expect(MeetingActionBarPattern.meetingsSearchPlaceholder == "Search meetings and folders…")
        #expect(MeetingActionBarPattern.meetingsSortLabel == "Last meeting")
        #expect(MeetingActionBarPattern.meetingsViewSegments == ["Grid", "List", "Panel"])
        let noteAction = TranscriberPageAction(id: "copy-notes", title: "Copy notes", symbol: "doc.on.doc")
        #expect(noteAction.help == nil)
    }

    // MARK: - Undo, IME, VoiceOver, Reduce Motion, narrow

    @Test("Undo and redo across blocks restore selection in one step")
    func undoRedoAcrossBlocks() throws {
        let harness = makeHarness(source: "Alpha.\n\nBeta.\n\nGamma.\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        let manager = controller.activeUndoManager
        let selection = NSRange(location: 7, length: 4)
        controller.textView.setSelectedRange(selection)
        controller.performBlockEdit(actionName: "Move Block") {
            NotesBlockInteractions.movingBlock(in: $0, from: 0, to: 2)
        }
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

    @Test("IME composition survives styling and autosave until commit")
    func imeCompositionSurvivesStylingAndAutosave() {
        var published: [String] = []
        let harness = makeHarness(source: "## Summary\nThe team agreed.\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        controller.onMarkdownChange = { published.append($0) }
        let textView = controller.textView
        textView.allowsUndo = false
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
        #expect(NotesEditorMetrics.toolbarHeight == 40)
        #expect(NotesEditorMetrics.toolbarWidth == 760)
        #expect(NotesEditorMetrics.toolbarCorner == 8)
        #expect(MeetingPageLayout.contentColumnWidth(available: 671, factor: 1) == 624)
        #expect(MeetingPageLayout.contentColumnWidth(available: 472, factor: 1) == 472)
        #expect(MeetingPageLayout.isNarrow(width: 740, factor: 1))
        let compact = NotesToolbarModel(isCompact: true)
        #expect(Set(compact.allCommands.filter { $0 != .moreFormatting }.map(\.id)) == Set(NotesToolbarModel(isCompact: false).allCommands.map(\.id)))
        #expect(compact.allCommands.contains(.insertBlock(.bulletedList)))
        #expect(compact.allCommands.contains(.insertBlock(.todo)))
        #expect(compact.allCommands.contains(.insertTimestamp))
        #expect(MeetingActionBarPattern.notesCompactPageActions.count == 5)
        #expect(MeetingActionBarPattern.notesCompactPageActions.first { $0 == "Regenerate" } != nil)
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
        let selection = NSColor(TranscriberTheme.surfaceSelected)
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
        #expect(MeetingDetailView.offersMyNotesSwitch(for: meeting))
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
        textView.allowsUndo = false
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
        textView.allowsUndo = false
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
        #expect(codeAnchored.document.serialized() == "```\n<a id=\"b1\"></a>let beta = 1\n```\n")
        #expect(NotesBlockDocument.parse(codeAnchored.document.serialized()).blocks[0].kind == .codeBlock)

        let toggleDoc = NotesBlockDocument.parse("<details>\n<summary>Details</summary>\n\nToggle body.\n</details>\n")
        let toggleAnchored = NotesBlockInteractions.addingBlockAnchor(in: toggleDoc, blockID: toggleDoc.blocks[0].id)
        let toggleReload = NotesBlockDocument.parse(toggleAnchored.document.serialized())
        #expect(toggleReload.blocks[0].kind == .toggle)
        #expect(toggleReload.blocks[0].toggle?.body.contains("<a id=\"b1\"></a>Toggle body.") == true)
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
        textView.allowsUndo = false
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
        textView.allowsUndo = false
        let alphaID = controller.document.blocks[0].id
        let betaID = controller.document.blocks[1].id
        controller.placeCaret(inBlock: alphaID, offset: 5)
        textView.insertText("!", replacementRange: textView.selectedRange())
        controller.handleTextChange()
        #expect(controller.displayRange(for: alphaID)?.length == 7)
        #expect(controller.displayRange(for: betaID) == NSRange(location: 8, length: 5))
        #expect(controller.document.serialized() == "Alpha!.\n\nBeta.\n")
    }

    @Test("Split block runs with one block id keep every fragment in storage order")
    func splitBlockRunsStayWhole() throws {
        let harness = makeHarness(source: "Alpha one two.\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        let textView = controller.textView
        textView.allowsUndo = false
        let storage = try #require(textView.textStorage)
        let whole = textView.string as NSString
        let middle = whole.range(of: "one ")
        #expect(middle.location != NSNotFound)
        storage.addAttribute(.notesBlockID, value: UUID().uuidString, range: middle)
        controller.handleTextChange()
        #expect(controller.document.blocks[0].plainText == "Alpha two.")
        #expect(controller.document.serialized() == "Alpha two.\n")
    }

    @Test("Replacing a block's characters with unattributed rich text keeps the block text")
    func unattributedReplacementKeepsBlock() throws {
        let harness = makeHarness(source: "Alpha.\n\nBeta.\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        let textView = controller.textView
        textView.allowsUndo = false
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
        textView.allowsUndo = false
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
        textView.allowsUndo = false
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
        textView.allowsUndo = false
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
        _ = NotesBlockEditor(markdown: "Alpha.\n", columnWidth: 720, config: localConfig)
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
        textView.allowsUndo = false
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
}
