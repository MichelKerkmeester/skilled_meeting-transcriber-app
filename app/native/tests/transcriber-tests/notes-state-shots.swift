// ───────────────────────────────────────────────────────────────
// MODULE: Notes State Shots
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The pictures of the states of the notes editor, for the screenshot reference. Every
// name, title and address in them is invented.
import AppKit
import Testing
import TranscriberCore
@testable import TranscriberApp

@MainActor
enum NotesStateShots {
    typealias Shot = ScreenshotReferenceRenderTests.Shot

    static func screens() -> [Shot] {
        [
            note("05a-notes-150", "Notes at 150 percent zoom in the 1225 point window: rows with a rule under each, air above every heading, and the count, meter and By owner on the Action items heading", zoom: .percent150),
            note("05b-notes-200", "Notes at 200 percent zoom: the chips of every task on a line below its words", zoom: .percent200),
            note("05c-notes-select-200", "Selected words at 200 percent zoom: the floating bar above them, inside the text column", notes: withoutChapters(Fixture.decisionsAndTasksNotes), zoom: .percent200) {
                var render = NotesEditorRenderState(selectedBlockIndex: 2)
                render.selectionBubbleIndex = 2
                render.selectionBubbleRange = NSRange(location: 0, length: 12)
                return render
            },
            note("05d-notes-review-summary", "A suggestion on the Summary: the card under its paragraph, and Decisions and Action items whole below the card") {
                review(block: 1)
            },
            note("05f-notes-tasks-rest", "Action items by owner with the rest of the note: the summary and the decisions stay above, and In order goes back") {
                NotesEditorRenderState(grouped: true)
            },
            note("05g-notes-drawn-markdown", "Markdown the editor keeps as source, shown drawn: a table, a nested list and a hard break, and a list written as 1. on every line that counts 01, 02, 03", notes: drawnNotes),
            note("05h-notes-handle-narrow", "The block handle in a narrow window: the plus and the grip beside the first line of its block", size: NSSize(width: 740, height: 900)) {
                NotesEditorRenderState(selectedBlockIndex: 4, hoveredBlockIndex: 4)
            },
            note("05i-notes-long-task", "Tasks with long words: every line ends before the chips, and a finished task is struck through", notes: longTaskNotes),
            note("05j-notes-tasks-200", "Action items by owner at 200 percent zoom: the words on the whole width and the chips of every task on a line below", zoom: .percent200) {
                NotesEditorRenderState(grouped: true)
            },
        ] + editingStates() + menuStates() + narrowPages()
    }

    /// The states someone meets while writing: long lists, an empty page, the caret and a drag.
    private static func editingStates() -> [Shot] {
        [
            note("05k-notes-chips-mixed", "Tasks with an owner, a date and a time set or missing, a time of three parts and a name of 40 letters: every chip keeps its column", notes: mixedChipNotes),
            note("05l-notes-many-rows", "Sixty tasks and thirty decisions, scrolled to the end: the last row stands free above the edge", notes: manyRowNotes) {
                NotesEditorRenderState(scrollsToEnd: true)
            },
            note("05o-notes-suggestion-waiting", "A suggestion on its way from a hosted model, with Stop at the right") {
                var render = suggestion(block: 1)
                render.suggestionWaits = true
                return render
            },
            note("05p-notes-suggestion-failed", "A suggestion that did not come: one plain reason, Discard and Retry") {
                var render = suggestion(block: 1)
                render.suggestionFailure = "This Mac is offline."
                return render
            },
            note("05q-notes-drag-in-order", "A task on its way in the note's own order: its row fades, the line shows its place, the tilted card lies over the line and the label names the new owner", notes: dragNotes) {
                var render = NotesEditorRenderState()
                render.dragBlockIndex = 1
                render.dragTargetBlockIndex = 3
                render.dragAssignName = "Sam Ortega"
                return render
            },
            note("05q-notes-drag-paragraph", "A paragraph on its way, without a tick or chips on its card") {
                var render = NotesEditorRenderState()
                render.dragBlockIndex = 1
                render.dragTargetBlockIndex = 3
                return render
            },
            note("05r-notes-wide-table", "A table with more columns than the page is wide: the columns keep their readable width, the cut side fades and more follows", notes: wideTableNotes),
            note("05r-notes-wide-table-scrolled", "The wide table scrolled sideways: the leading columns have slid out under the fade and the trailing fade shows more follows", notes: wideTableNotes) {
                var render = NotesEditorRenderState()
                render.tableScrollIndex = 1
                render.tableScrollOffset = 120
                return render
            },
            emptyNote("05s-notes-empty", "A written note that is still empty: the caret in it and the one grey line that says how to start"),
            note("05t-notes-empty-task", "A task just added in the note's own order, with the caret in its row, its handle and its plate", notes: emptyTaskNotes) {
                NotesEditorRenderState(caretBlockIndex: 2)
            },
            note("05t-notes-empty-task-owner", "A task just added by owner, with the caret in its row", notes: emptyTaskNotes) {
                var render = NotesEditorRenderState(grouped: true)
                render.groupedEditIndex = 2
                return render
            },
            note("05u-notes-hover", "A row under the pointer with its handle") {
                var render = NotesEditorRenderState(hoveredBlockIndex: 8)
                render.scrollsToEnd = true
                render.forcedControlIndices = [8]
                render.forcedControlState = .hover
                return render
            },
            // The rows with the forced focus lie below the fold at a larger zoom, so the page scrolls to them.
            note("05v-notes-focus", "The keyboard looks of a tick, the chips of its row and By owner") {
                var render = NotesEditorRenderState()
                render.forcedControlIndices = [6, 7]
                render.forcedControlState = .focused
                render.revealsBlockIndex = 6
                return render
            },
            note("05y-notes-caret-block", "The quiet handle beside the block with the caret, without a pointer") {
                NotesEditorRenderState(caretBlockIndex: 4)
            },
        ]
    }

    /// The menus of a row and the link field, at the zoom where the page has the least room for them.
    private static func menuStates() -> [Shot] {
        [
            note("05z-notes-more-formatting", "More formatting beside the selection bar of a narrow window: what the bar has no room for", size: NSSize(width: 740, height: 900)) {
                var render = NotesEditorRenderState(selectedBlockIndex: 1)
                render.selectionBubbleIndex = 1
                render.selectionBubbleRange = NSRange(location: 0, length: 12)
                render.overflowOpen = true
                return render
            },
            note("05m-notes-owner-menu-last-row", "The owner menu of the last row, inside the window with the row on its plate", notes: longTaskNotes) {
                NotesEditorRenderState(ownerMenuIndex: 3)
            },
            note("05n-notes-block-menu-last-row", "The block menu of the last row, inside the window with a marked row", notes: longTaskNotes) {
                NotesEditorRenderState(activeBlockMenuIndex: 3)
            },
            note("05w-notes-due-menu", "The due menu: three short choices, the month and Remove date", notes: longTaskNotes) {
                NotesEditorRenderState(dueMenuIndex: 1)
            },
            note("05w-notes-due-menu-remove", "The due menu with Remove date marked: the list has scrolled and the row stands whole", notes: longTaskNotes) {
                var render = NotesEditorRenderState(dueMenuIndex: 1)
                render.dueMenuMarksRemoval = true
                return render
            },
            note("05x-notes-link-entry", "The link field over selected words with a right address") { link("https://example.com/plan") },
            note("05x-notes-link-entry-wrong", "The link field with a wrong address: no row is marked, so Return does nothing") { link("not an address") },
        ]
    }

    /// Windows of a fixed size, each at the one zoom it is about.
    private static func narrowPages() -> [Shot] {
        [
            note("04-520", "Notes in a window of 520 by 600", size: NSSize(width: 520, height: 600)),
            note("04-520-last-row", "Notes in a window of 520 by 600, scrolled to their end by the editor: the last row and Add action item stand whole above the edge",
                 size: NSSize(width: 520, height: 600)) {
                NotesEditorRenderState(scrollsToEnd: true)
            },
            note("04-690", "Notes in the low window of 1410 by 690 at 150 percent zoom", size: NSSize(width: 1410, height: 690), zoom: .percent150),
        ]
    }

    private static func suggestion(block: Int) -> NotesEditorRenderState {
        var render = NotesEditorRenderState()
        render.suggestionTitle = "Improve writing"
        render.suggestionProvider = "Ask · ChatGPT"
        render.suggestionBlockIndex = block
        return render
    }

    private static func link(_ address: String) -> NotesEditorRenderState {
        var render = NotesEditorRenderState(selectedBlockIndex: 1)
        render.selectionBubbleIndex = 1
        render.selectionBubbleRange = NSRange(location: 0, length: 12)
        render.linkURL = address
        return render
    }

    static func components() -> [Shot] { [] }

    // MARK: - 1. SHOT BUILDER

    private static func note(_ name: String, _ state: String, notes: String? = nil,
                             size: NSSize = NSSize(width: 1225, height: 900), zoom: TranscriberZoomStep? = nil,
                             render: @escaping () -> NotesEditorRenderState = { NotesEditorRenderState() }) -> Shot {
        Shot(name: name, state: state, size: size, zoom: zoom, prepare: { fixture in
            // Chapter lines leave the text only where the rail lists them, so a note that had them would
            // differ between a wide picture and a zoomed one.
            _ = try? fixture.prepareBoardNotesMeeting(notes: notes ?? withoutChapters(Fixture.boardNotes))
            // The player reads the length the meeting stores, so the date line and the player agree.
            fixture.pinPlayerToStoredLength()
            fixture.meetingNotesEditorRender = render()
        }, view: { $0.dashboard })
    }

    /// A note someone started and has not written in. A finished meeting with no summary would show
    /// its transcript in the note's place, so the shot needs a meeting that is a note alone.
    private static func emptyNote(_ name: String, _ state: String) -> Shot {
        Shot(name: name, state: state, size: NSSize(width: 1225, height: 900), prepare: { fixture in
            guard let id = try? fixture.prepareBoardNotesMeeting(open: false, notes: "") else { return }
            try? fixture.store.updateMeetingStatus(id: id, status: .noteOnly)
            fixture.controller.syncAppState()
            fixture.open(meeting: id)
            fixture.pinPlayerToStoredLength()
            fixture.meetingManualNotesEditorRender = NotesEditorRenderState(caretBlockIndex: 0)
        }, view: { $0.dashboard })
        .opening { _, window in pressAddNotes(in: window) }
    }

    /// An empty note first shows the block that offers it, and Add notes opens the editor as a press
    /// by a person does.
    private static func pressAddNotes(in window: NSWindow) {
        NSApp.accessibilitySetValue(true, forAttribute: NSAccessibility.Attribute(rawValue: "AXEnhancedUserInterface"))
        let add = window.contentView.flatMap { content in
            RenderedAccessibilityNode.all(content).first { $0.label == "Add notes" && $0.role != "AXStaticText" }
        }
        if add?.press() != true { Issue.record("no Add notes button to press") }
    }

    private static func review(block: Int) -> NotesEditorRenderState {
        var render = NotesEditorRenderState()
        render.suggestionTitle = "Improve writing"
        render.suggestionProvider = "Ask · On this Mac"
        render.suggestionText = "Six design partners try the Quillet beta on Friday. After two weeks of export tests it opens to more teams."
        render.suggestionBlockIndex = block
        return render
    }

    // MARK: - 2. NOTES

    /// The note from its first heading on.
    private static func withoutChapters(_ notes: String) -> String {
        guard let heading = notes.range(of: "## ") else { return notes }
        return String(notes[heading.lowerBound...])
    }

    private static let dragNotes = """
    ## Action items
    - [ ] Draft the release note @owner(avery-quinn) @due(2025-10-09)
    - [ ] Check dictionary import on a clean Mac @owner(jordan-vale) @due(2025-10-10)
    - [ ] Schedule the feedback review @owner(sam-ortega) @due(2025-10-24)
    - [ ] Send beta invitations @owner(riley-park) @due(2025-10-10)
    """

    private static let drawnNotes = """
    ## Rollout
    The plan in one view.

    | Team | Start |
    | --- | --- |
    | Field | 10 October |
    | Support | 24 October |

    - Exports
      - Keep the old exporter
      - Compare two weeks

    ## Decisions
    1. Limit the release to six teams.
    1. Keep the old exporter available.
    1. Review the feedback on 24 October.
    """

    private static let mixedChipNotes = """
    ## Action items
    - [ ] Draft the release note @owner(jordan-vale) @due(2025-10-10) [09:12](#t=552)
    - [ ] Find a room for the review
    - [ ] Send the date to the partner teams @due(2025-10-24)
    - [ ] Listen to the closing part again @owner(sam-ortega) [1:02:03](#t=3723)
    - [ ] Order the badges @owner(maximiliana-featherstonehaugh-longbottom) @due(2025-10-08)
    """

    private static let manyRowNotes: String = {
        let decisions = (1...30).map { "\($0). Decision number \($0) stands." }
        let tasks = (1...60).map { "- [ ] Task number \($0) @owner(sam-ortega) @due(2025-10-10)" }
        return (["## Decisions"] + decisions + ["", "## Action items"] + tasks).joined(separator: "\n") + "\n"
    }()

    private static let wideTableNotes = """
    ## Rollout
    | Team | Lead | Start | Review | Build | Region | Exporter | Open questions |
    | --- | --- | --- | --- | --- | --- | --- | --- |
    | Field | Jordan Vale | 10 October | 24 October | 1204 | North | Old and new | Which laptops take part in the first week |
    | Support | Sam Ortega | 24 October | 7 November | 1210 | South | New | None |

    The plan in one view.
    """

    private static let emptyTaskNotes = """
    ## Action items
    - [ ] Draft the release note @owner(jordan-vale) @due(2025-10-10)
    - [ ] @owner(jordan-vale)
    """

    private static let longTaskNotes = """
    ## Action items
    - [ ] Check the dictionary import on a clean Mac, compare accented names with the workshop list and write down what is missing @owner(jordan-vale) @due(2025-10-10) [09:12](#t=552)
    - [ ] Schedule the feedback review @owner(sam-ortega) @due(2025-10-24)
    - [x] Confirm the six partner teams and send each of them the date, the build and the name of the person to ask @owner(riley-park) @due(2025-10-08) [03:45](#t=225)
    """
}
