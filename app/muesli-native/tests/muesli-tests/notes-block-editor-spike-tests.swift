// ───────────────────────────────────────────────────────────────
// MODULE: Notes Block Editor Spike Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Testing
@testable import MuesliNativeApp

@Suite("Notes block editor spike")
@MainActor
struct NotesBlockEditorSpikeTests {
    private final class UndoHost: NSObject, NSWindowDelegate {
        let manager: UndoManager = {
            let manager = UndoManager()
            manager.groupsByEvent = false
            return manager
        }()

        func windowWillReturnUndoManager(_ window: NSWindow) -> UndoManager? {
            manager
        }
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

    private func makeHarness(
        source: String,
        onMarkdownChange: ((String) -> Void)? = nil
    ) -> Harness {
        _ = NSApplication.shared
        let document = NotesBlockDocument.parse(source)
        let controller = NotesBlockEditorController(document: document, onMarkdownChange: onMarkdownChange)
        let undoHost = UndoHost()
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 760, height: 500),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        window.delegate = undoHost
        window.contentView = controller.scrollView
        return Harness(controller: controller, window: window, undoHost: undoHost)
    }

    private func textViews(in view: NSView) -> [NSTextView] {
        var found: [NSTextView] = []
        if let textView = view as? NSTextView { found.append(textView) }
        for subview in view.subviews { found += textViews(in: subview) }
        return found
    }

    @Test("One TextKit 2 text view holds the whole blocks document")
    func singleTextViewUsesTextKit2() {
        let harness = makeHarness(source: "# Title\nBody.\n")
        defer { harness.tearDown() }
        let controller = harness.controller

        #expect(controller.textView.textLayoutManager === controller.textLayoutManager)
        #expect(controller.textView.textContentStorage === controller.contentStorage)
        #expect(controller.textLayoutManager.textContainer === controller.textContainer)
        #expect(controller.textView.isEditable)
        #expect(controller.textView.isSelectable)
        #expect(controller.textView.delegate === controller)
        #expect(textViews(in: controller.scrollView).count == 1)
        #expect(controller.scrollView.documentView === controller.textView)
    }

    @Test("Blocks style ranges and inline marks in the single text view")
    func blockStylingRangesAndInlineMarks() throws {
        let source = """
        ## Summary
        The team ships **Quillet beta** today.

        - [ ] Draft release note @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)
        """
        let harness = makeHarness(source: source)
        defer { harness.tearDown() }
        let controller = harness.controller
        let storage = try #require(controller.textView.textStorage)

        let headingRange = try #require(controller.displayRange(forBlockAt: 0))
        let bodyRange = try #require(controller.displayRange(forBlockAt: 1))
        let taskRange = try #require(controller.displayRange(forBlockAt: 2))
        #expect((controller.textView.string as NSString).substring(with: headingRange) == "Summary")
        #expect((controller.textView.string as NSString).substring(with: bodyRange) == "The team ships **Quillet beta** today.")
        #expect((controller.textView.string as NSString).substring(with: taskRange) == "Draft release note @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)")

        let headingFont = try #require(storage.attribute(.font, at: headingRange.location, effectiveRange: nil) as? NSFont)
        let bodyFont = try #require(storage.attribute(.font, at: bodyRange.location, effectiveRange: nil) as? NSFont)
        #expect(abs(headingFont.pointSize - 20) < 0.01)
        #expect(abs(bodyFont.pointSize - 16) < 0.01)

        let subject = controller.textView.string as NSString
        let boldLocation = subject.range(of: "Quillet beta").location
        let boldStyles = try #require(storage.attribute(.notesInlineStyles, at: boldLocation, effectiveRange: nil) as? NSNumber)
        #expect(NotesInlineStyle(rawValue: boldStyles.uint16Value).contains(.bold))
        let boldFont = try #require(storage.attribute(.font, at: boldLocation, effectiveRange: nil) as? NSFont)
        #expect(NSFontManager.shared.traits(of: boldFont).contains(.boldFontMask))

        #expect(storage.attribute(.notesBlockID, at: headingRange.location, effectiveRange: nil) as? String == controller.document.blocks[0].id.uuidString)
        #expect(storage.attribute(.notesBlockKind, at: taskRange.location, effectiveRange: nil) as? String == "task")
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
        #expect(controller.textView.selectedRange().length > (controller.document.blocks[0].displayText as NSString).length)

        controller.applyStylesPreservingSelection()
        #expect(controller.textView.selectedRange() == selection)
        #expect(controller.document.serialized() == source)
        #expect(controller.textView.string == "First block.\nSecond block with **bold**.\nThird block.")
    }

    @Test("IME composition survives styling and defers autosave until commit")
    func imeCompositionSurvivesStylingAndAutosave() {
        let source = "## Summary\nThe team agreed.\n"
        var published: [String] = []
        let harness = makeHarness(source: source) { published.append($0) }
        defer { harness.tearDown() }
        let controller = harness.controller
        let textView = controller.textView
        // Composition is not about registering undo here, and the test's manual undo manager only
        // accepts actions inside an explicit grouping.
        textView.allowsUndo = false

        controller.placeCaret(inBlockAt: 1, atEnd: true)
        let caret = textView.selectedRange().location
        textView.setMarkedText(
            "にほん",
            selectedRange: NSRange(location: 3, length: 0),
            replacementRange: NSRange(location: caret, length: 0)
        )
        controller.handleTextChange()

        #expect(textView.hasMarkedText())
        #expect(textView.markedRange().length == 3)
        #expect(textView.string.contains("にほん"))
        #expect(published.isEmpty)
        #expect(controller.publicationCount == 0)
        #expect(controller.document.serialized() == source)
        #expect(controller.isRestyleDeferred)

        controller.applyStylesPreservingSelection()
        #expect(textView.hasMarkedText())
        #expect(textView.string.contains("にほん"))
        #expect(controller.isRestyleDeferred)
        #expect(published.isEmpty)

        textView.unmarkText()
        controller.handleTextChange()

        #expect(!textView.hasMarkedText())
        #expect(!controller.isRestyleDeferred)
        #expect(published.count == 1)
        #expect(controller.publicationCount == 1)
        #expect(controller.lastPublishedMarkdown?.contains("にほん") == true)
        #expect(controller.document.serialized() == "## Summary\nThe team agreed.にほん\n")

        controller.handleTextChange()
        #expect(published.count == 1)
    }

    @Test("Typing unmodeled inline syntax keeps the edited text")
    func typingUnmodeledInlineKeepsEditedText() {
        let harness = makeHarness(source: "Forward.\n")
        defer { harness.tearDown() }
        let controller = harness.controller
        let textView = controller.textView
        textView.allowsUndo = false
        controller.placeCaret(inBlockAt: 0, atEnd: true)
        let caret = textView.selectedRange().location
        textView.insertText(" ![chart](https://example.com/a.png)", replacementRange: NSRange(location: caret, length: 0))
        controller.handleTextChange()

        #expect(controller.document.serialized() == "Forward. ![chart](https://example.com/a.png)\n")
        #expect(controller.document.blocks[0].kind == .opaque(.unmodeledInline))
    }

    @Test("Undo and redo across blocks restore order and selection in one step")
    func undoRedoAcrossBlocks() throws {
        let source = "Alpha.\n\nBeta.\n\nGamma.\n"
        let harness = makeHarness(source: source)
        defer { harness.tearDown() }
        let controller = harness.controller
        let manager = controller.activeUndoManager
        let selection = NSRange(location: 7, length: 4)
        controller.textView.setSelectedRange(selection)

        controller.performBlockEdit(actionName: "Move Block") {
            NotesBlockInteractions.movingBlock(in: $0, from: 0, to: 2)
        }
        #expect(controller.document.serialized() == "Beta.\n\nGamma.\n\nAlpha.\n")
        #expect(controller.textView.string == "Beta.\nGamma.\nAlpha.")
        #expect(manager.canUndo)

        manager.undo()
        #expect(controller.document.serialized() == source)
        #expect(controller.textView.string == "Alpha.\nBeta.\nGamma.")
        #expect(controller.textView.selectedRange() == selection)
        #expect(!manager.canUndo)
        #expect(manager.canRedo)

        manager.redo()
        #expect(controller.document.serialized() == "Beta.\n\nGamma.\n\nAlpha.\n")
        #expect(controller.textView.selectedRange() == selection)
    }

    @Test("Cross-owner task drop is one undo step keeping due and timestamp")
    func crossOwnerTaskDropIsOneUndoStep() throws {
        let source = """
        - [ ] Draft release note @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)
        - [ ] Check dictionary import @owner(jordan-vale) @due(2025-10-10) [09:12](#t=552)
        """
        let harness = makeHarness(source: source)
        defer { harness.tearDown() }
        let controller = harness.controller
        let manager = controller.activeUndoManager
        let first = try #require(controller.document.taskItems().first)

        controller.performBlockEdit(actionName: "Move Task") {
            NotesBlockInteractions.crossOwnerTaskDrop(
                in: $0,
                taskID: first.blockID,
                targetOwnerSlug: "jordan-vale",
                insertionIndex: 1
            )
        }
        let moved = """
        - [ ] Check dictionary import @owner(jordan-vale) @due(2025-10-10) [09:12](#t=552)
        - [ ] Draft release note @owner(jordan-vale) @due(2025-10-09) [08:41](#t=521)
        """
        #expect(controller.document.serialized() == moved)
        #expect(controller.document.taskItems().map(\.ownerSlug) == ["jordan-vale", "jordan-vale"])

        manager.undo()
        #expect(controller.document.serialized() == source)
        #expect(!manager.canUndo)
        #expect(manager.canRedo)

        manager.redo()
        #expect(controller.document.serialized() == moved)
    }

    @Test("Typing and a block move share the one undo stack")
    func typingAndBlockMoveShareUndoStack() throws {
        let source = "First.\n\nSecond.\n"
        let harness = makeHarness(source: source)
        defer { harness.tearDown() }
        let controller = harness.controller
        let manager = controller.activeUndoManager
        let textView = controller.textView

        controller.placeCaret(inBlockAt: 0, atEnd: true)
        let caret = textView.selectedRange().location
        manager.beginUndoGrouping()
        textView.insertText(" More", replacementRange: NSRange(location: caret, length: 0))
        manager.endUndoGrouping()
        controller.handleTextChange()
        #expect(controller.document.serialized() == "First. More\n\nSecond.\n")

        controller.performBlockEdit(actionName: "Move Block") {
            NotesBlockInteractions.movingBlock(in: $0, from: 0, to: 1)
        }
        #expect(controller.document.serialized() == "Second.\n\nFirst. More\n")

        manager.undo()
        #expect(controller.document.serialized() == "First. More\n\nSecond.\n")
        manager.undo()
        controller.handleTextChange()
        #expect(controller.document.serialized() == source)
    }

    @Test("VoiceOver labels and custom attributes cover every block")
    func voiceOverLabelsCoverBlocks() throws {
        let source = """
        ## Summary
        - [ ] Draft release note @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)

        ```swift
        let beta = 1
        ```

        ---
        """
        let harness = makeHarness(source: source)
        defer { harness.tearDown() }
        let controller = harness.controller
        let storage = try #require(controller.textView.textStorage)

        let expectedRoles: [NotesBlockAccessibilityRole] = [.heading, .task, .code, .divider]
        #expect(controller.document.blocks.count == expectedRoles.count)
        for index in controller.document.blocks.indices {
            #expect(controller.accessibilityRole(forBlockAt: index) == expectedRoles[index])
            let label = try #require(controller.accessibilityLabel(forBlockAt: index))
            let range = try #require(controller.displayRange(forBlockAt: index))
            #expect(storage.attribute(.notesBlockAccessibility, at: range.location, effectiveRange: nil) as? String == label)
            #expect(controller.accessibilityAttribute(at: range.location) == label)
        }
        let taskLabel = try #require(controller.accessibilityLabel(forBlockAt: 1))
        #expect(taskLabel.contains("Task, unchecked, Draft release note"))
        #expect(taskLabel.contains("owner avery-quinn"))
        #expect(taskLabel.contains("due 2025-10-09"))
        #expect(taskLabel.contains("timestamp 08:41"))
        #expect(controller.accessibilityLabel(forBlockAt: 3) == "Divider")
    }

    @Test("TextKit 2 layout on the full fixture notes stays within the spike budget")
    func layoutOnFullMarkdownNotesIsFast() {
        let harness = makeHarness(source: SampleLibrary.fullMarkdownNotes)
        defer { harness.tearDown() }
        let controller = harness.controller
        let milliseconds = controller.measureLayoutMilliseconds()
        let longHarness = makeHarness(source: SampleLibrary.longNotes)
        defer { longHarness.tearDown() }
        let longMilliseconds = longHarness.controller.measureLayoutMilliseconds()
        let formatted = String(format: "%.2f", milliseconds)
        let longFormatted = String(format: "%.2f", longMilliseconds)
        print("SPIKE_LAYOUT_MS fullMarkdownNotes=\(formatted) longNotes=\(longFormatted)")
        #expect(milliseconds >= 0)
        #expect(milliseconds < 2000)
    }
}
