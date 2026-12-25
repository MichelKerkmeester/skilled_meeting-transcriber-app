// ───────────────────────────────────────────────────────────────
// MODULE: Notes Editor Look Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The places and sizes of the notes page. They extend the notes editor suite, so the release gate
// runs them with it. Every name in them is invented.
import AppKit
import Foundation
import Testing
@testable import TranscriberApp

extension NotesBlockEditorTests {
    private func font(_ metrics: TranscriberMetrics) -> NSFont {
        AppFonts.font(size: metrics.rem(NotesEditorMetrics.decisionTextSize))
    }

    /// The whole height of a row that is not the first of its page: the room above it, the line
    /// spacing the text system adds over a first line, the line and the room below it.
    private func rowHeight(_ kind: NotesBlockKind, metrics: TranscriberMetrics) -> CGFloat {
        let room = NotesEditorLayout.room(for: kind, after: .task, font: font(metrics), metrics: metrics)
        return room.before + metrics.rem(NotesEditorMetrics.bodyLineSpacing)
            + NotesEditorLayout.lineHeight(of: font(metrics)) + room.after
    }

    // MARK: - 1. SIZES

    /// Guards against rows that scale twice or drift apart, so lists look packed or uneven.
    @Test("Tasks and decisions are 40 point rows at every zoom", arguments: [1, 1.5, 2] as [CGFloat])
    func rowsShareOneHeight(scale: CGFloat) {
        let metrics = TranscriberMetrics(factor: scale)
        #expect(abs(rowHeight(.task, metrics: metrics) - 40 * scale) < 0.01)
        #expect(abs(rowHeight(.numberedList, metrics: metrics) - 40 * scale) < 0.01)
    }

    /// Guards against sections that run into each other, and against a gap added to the room a
    /// paragraph already leaves.
    @Test("Every heading but the first has the same air above it", arguments: [1, 1.5, 2] as [CGFloat])
    func headingsHaveAir(scale: CGFloat) {
        let metrics = TranscriberMetrics(factor: scale)
        func gap(after previous: NotesBlockKind) -> CGFloat {
            NotesEditorLayout.room(for: previous, after: .paragraph, font: font(metrics), metrics: metrics).after
                + NotesEditorLayout.room(for: .heading(level: 2), after: previous, font: font(metrics), metrics: metrics).before
        }
        #expect(gap(after: .paragraph) == 20 * scale)
        #expect(gap(after: .bulletedList) == 20 * scale)
        #expect(NotesEditorLayout.room(for: .heading(level: 2), after: .task, font: font(metrics), metrics: metrics).before == 20 * scale)
        #expect(NotesEditorLayout.room(for: .heading(level: 2), after: nil, font: font(metrics), metrics: metrics).before == 0)
    }

    /// Guards against a page whose drawn rows differ from the rule the numbers promise.
    @Test("The drawn page keeps the row height the layout promises")
    func drawnRowsKeepTheirHeight() throws {
        let controller = NotesBlockEditorSession(
            markdown: "- [ ] One\n- [ ] Two\n- [ ] Three\n\n1. First\n2. Second\n3. Third\n", width: 720).controller
        let middles = try controller.document.blocks.map { try #require(controller.blockFirstLines[$0.id]).middle }
        let height = rem(40)
        #expect(abs(middles[2] - middles[1] - height) < 1)
        #expect(abs(middles[5] - middles[4] - height) < 1)
    }

    /// Guards against decision rows that stand shorter by owner than in the note, which moved
    /// the Action items list when the order changed.
    @Test("Decision rows are as high by owner as in the note")
    func decisionRowsMatchByOwner() throws {
        let controller = NotesBlockEditorSession(
            markdown: "## Action items\n- [ ] Draft it\n\n## Decisions\n1. Ship in May\n2. Hold the price\n", width: 720).controller
        let decisions = controller.document.blocks.filter { $0.kind == .numberedList }
        #expect(decisions.count == 2)
        let middles = try decisions.map { try #require(controller.blockFirstLines[$0.id]).middle }
        let inOrder = middles[1] - middles[0]
        for decision in decisions {
            let font = controller.font(for: decision)
            let room = NotesEditorLayout.room(for: .numberedList, after: .task, font: font)
            // The reading row takes the full line height before its room, as the row does here.
            let byOwner = room.before + rem(NotesEditorMetrics.bodyLineSpacing)
                + NotesEditorLayout.lineHeight(of: font) + room.after
            #expect(abs(byOwner - inOrder) < 1)
        }
    }

    /// Guards against a rule that cuts a numbered item from the lines indented under it, so
    /// they read as separate paragraphs. A nested list keeps its own rows and its own rule.
    @Test("The rule of a numbered row stands under its last indented line")
    func ruleStandsUnderTheLastIndentation() {
        let item = NotesBlock(id: UUID(), kind: .numberedList, source: "1. Freeze the build.\n", trailingTerminator: "\n", text: "Freeze the build.")
        let continuation = NotesBlock(id: UUID(), kind: .opaque(.looseList), source: "   Hold every merge.\n", trailingTerminator: "\n", text: "Hold every merge.")
        let second = NotesBlock(id: UUID(), kind: .numberedList, source: "1. Send it.\n", trailingTerminator: "\n", text: "Send it.")
        let code = NotesBlock(id: UUID(), kind: .codeBlock, source: "   ```\n   Run the list.\n   ```\n", trailingTerminator: "\n", text: "Run the list.")
        let third = NotesBlock(id: UUID(), kind: .numberedList, source: "1. Count them.\n", trailingTerminator: "\n", text: "Count them.")
        let nested = NotesBlock(id: UUID(), kind: .opaque(.nestedList), source: "  - [ ] Nested.\n", trailingTerminator: "\n", text: "Nested.")
        let targets = NotesEditorLayout.ruleTargets(in: [item, continuation, second, code, third, nested])
        #expect(targets[item.id] == continuation.id)
        #expect(targets[second.id] == code.id)
        #expect(targets[third.id] == third.id)
    }

    /// Guards the way from the text to the handle: the block under the pointer stays found while the
    /// pointer crosses the room between two lines, where no frame holds its height.
    @Test("The pointer keeps its block across the gap between two lines")
    func pointerKeepsItsBlockAcrossGaps() {
        let upper = UUID(), lower = UUID()
        let frames = [
            upper: CGRect(x: 0, y: 0, width: 720, height: 20),
            lower: CGRect(x: 0, y: 32, width: 720, height: 20),
        ]
        // Inside a frame the block is the one under the pointer, edges included.
        #expect(NotesEditorLayout.blockUnderPointer(10, over: frames) == upper)
        #expect(NotesEditorLayout.blockUnderPointer(20, over: frames) == upper)
        #expect(NotesEditorLayout.blockUnderPointer(32, over: frames) == lower)
        #expect(NotesEditorLayout.blockUnderPointer(40, over: frames) == lower)
        // In the room between the frames the nearest block keeps the handle, and a tie goes up.
        #expect(NotesEditorLayout.blockUnderPointer(24, over: frames) == upper)
        #expect(NotesEditorLayout.blockUnderPointer(28, over: frames) == lower)
        #expect(NotesEditorLayout.blockUnderPointer(26, over: frames) == upper)
        // Above the first frame and below the last there is no block, and no frames means none either.
        #expect(NotesEditorLayout.blockUnderPointer(-4, over: frames) == nil)
        #expect(NotesEditorLayout.blockUnderPointer(60, over: frames) == nil)
        #expect(NotesEditorLayout.blockUnderPointer(10, over: [:]) == nil)
    }

    /// Guards the step from one line to the next: running text and list rows share one step, rows
    /// keep their settled height, and an empty paragraph keeps no room of its own, so blank lines
    /// between lines add one line each and never stack the gap of the blocks around them.
    @Test("Lines step one line apart and empty paragraphs keep no room")
    func linesStepOneLineApart() {
        for factor in [CGFloat(1), 1.5, 2] {
            let metrics = TranscriberMetrics(factor: factor)
            let body = AppFonts.font(size: NotesEditorMetrics.bodySize * factor)
            func pitch(_ kind: NotesBlockKind, after previous: NotesBlockKind) -> CGFloat {
                let above = NotesEditorLayout.room(for: previous, after: nil, font: body, metrics: metrics)
                let below = NotesEditorLayout.room(for: kind, after: previous, font: body, metrics: metrics)
                return above.after + below.before + metrics.rem(NotesEditorMetrics.bodyLineSpacing)
                    + NotesEditorLayout.lineHeight(of: body)
            }
            // Running text and list rows share one step: their gap, the line spacing over the first
            // line and the line itself.
            #expect(pitch(.paragraph, after: .paragraph) == pitch(.bulletedList, after: .bulletedList))
            #expect(pitch(.paragraph, after: .paragraph)
                    == metrics.rem(NotesEditorMetrics.blockGap + NotesEditorMetrics.bodyLineSpacing)
                    + NotesEditorLayout.lineHeight(of: body))
            // Rows keep their settled height, wider than the step of running text.
            #expect(pitch(.task, after: .task) == metrics.rem(NotesEditorMetrics.taskRowHeight))
            #expect(pitch(.numberedList, after: .numberedList) == metrics.rem(NotesEditorMetrics.decisionRowHeight))
            #expect(pitch(.paragraph, after: .paragraph) < pitch(.task, after: .task))
        }
        // An empty paragraph keeps no room of its own, whatever stands around it, and a row keeps
        // its row even with no words yet.
        let metrics = TranscriberMetrics(factor: 1)
        let font = AppFonts.font(size: NotesEditorMetrics.bodySize)
        let empty = NotesBlock(id: UUID(), kind: .paragraph, source: "\n", trailingTerminator: "\n", text: "")
        let filled = NotesBlock(id: UUID(), kind: .paragraph, source: "Alpha.\n", trailingTerminator: "\n", text: "Alpha.")
        let emptyTask = NotesBlock(id: UUID(), kind: .task, source: "- [ ] \n", trailingTerminator: "\n", text: "")
        #expect(NotesEditorLayout.plannedRoom(for: empty, after: .paragraph, font: font, metrics: metrics)
                == NotesEditorLayout.Room(before: 0, after: 0))
        #expect(NotesEditorLayout.plannedRoom(for: empty, after: .task, font: font, metrics: metrics)
                == NotesEditorLayout.Room(before: 0, after: 0))
        #expect(NotesEditorLayout.plannedRoom(for: filled, after: .paragraph, font: font, metrics: metrics)
                == NotesEditorLayout.room(for: .paragraph, after: .paragraph, font: font, metrics: metrics))
        #expect(NotesEditorLayout.plannedRoom(for: emptyTask, after: .task, font: font, metrics: metrics)
                == NotesEditorLayout.room(for: .task, after: .task, font: font, metrics: metrics))
    }

    // MARK: - 2. CHIPS

    /// Guards against words that run under the owner and due chips.
    @Test("Task text ends before its chips, and chips go below in a narrow column", arguments: [1, 1.5, 2] as [CGFloat])
    func chipsLeaveRoomForTheWords(scale: CGFloat) {
        let metrics = TranscriberMetrics(factor: scale)
        #expect(NotesEditorLayout.chipPlacement(columnWidth: 720 * scale, times: [nil, "08:41"], metrics: metrics) == .trailing)
        #expect(NotesEditorLayout.chipPlacement(columnWidth: 430 * scale, times: [nil, "08:41"], metrics: metrics) == .below)
        // The time keeps its column, so a task without one leaves its words the same room.
        #expect(NotesEditorLayout.taskChipsWidth(time: "08:41", metrics: metrics)
            == NotesEditorLayout.taskChipsWidth(time: nil, metrics: metrics))
        // A list without any time ends on its dates.
        #expect(NotesEditorLayout.taskChipsWidth(time: nil, reservesTime: false, metrics: metrics)
            < NotesEditorLayout.taskChipsWidth(time: nil, metrics: metrics))
    }

    /// Guards against running text as wide as the rows, and against rows that end before the title does.
    @Test("Rows take the whole column and running text ends earlier")
    func proseEndsBeforeTheRows() throws {
        let words = Array(repeating: "Check the release notes with the partner teams", count: 8).joined(separator: " ")
        let controller = NotesBlockEditorSession(markdown: "\(words)\n\n1. \(words)\n", width: rem(NotesEditorMetrics.contentWidth)).controller
        let blocks = controller.document.blocks
        let prose = try #require(controller.blockTextBoxes[blocks[0].id])
        let row = try #require(controller.blockTextBoxes[blocks[1].id])
        #expect(prose.maxX <= rem(NotesEditorMetrics.proseWidth) + 1)
        #expect(row.minX >= rem(NotesEditorMetrics.taskTextInset) - 1)
        #expect(NotesEditorLayout.proseTail(columnWidth: rem(500)) == 0)
    }

    /// Guards against a new task without its tick until the first letter is typed.
    @Test("An empty task at the end of the note has a row and a first line at once")
    func emptyLastTaskHasItsRow() throws {
        let session = NotesBlockEditorSession(markdown: "- [ ] One\n", width: 720)
        session.addTaskToList()
        let added = try #require(session.document.taskItems().last)
        #expect(added.text.isEmpty)
        let row = try #require(session.controller.rowFrame(added.blockID))
        let middle = try #require(session.controller.firstLineMiddle(added.blockID))
        #expect(row.height > 0)
        #expect(row.minY < middle && middle < row.maxY)
    }

    /// Guards against a tail indent that is computed but never reaches the text.
    @Test("No line of a long task reaches its chips")
    func longTaskStopsAtItsChips() throws {
        let words = Array(repeating: "Check the release notes with the partner teams", count: 5).joined(separator: " ")
        for width in [CGFloat(720), 420] {
            let controller = NotesBlockEditorSession(
                markdown: "- [ ] \(words) @owner(avery-quinn)\n- [ ] Next\n", width: rem(width)).controller
            let task = try #require(controller.document.blocks.first)
            let box = try #require(controller.blockTextBoxes[task.id])
            let bottom = try #require(controller.blockBottom(task.id))
            switch controller.chipPlacement {
            case .trailing:
                let chips = rem(width) - NotesEditorLayout.taskChipsWidth(time: nil, reservesTime: false)
                #expect(box.maxX <= chips)
            case .below:
                #expect(bottom - box.maxY >= NotesEditorLayout.chipLineHeight())
            }
        }
    }

    /// Guards against words by owner that break letter by letter beside chips that take the column.
    @Test("By owner puts the chips below the words in a narrow column, as the note does")
    func groupedChipsGoBelowInANarrowColumn() async throws {
        let words = "Compare the accented names with the workshop list"
        let source = "## Action items\n- [ ] \(words) @owner(avery-quinn) [08:41](#t=521)\n"
        var state = NotesEditorRenderState()
        state.grouped = true
        let probe = RenderedViewProbe(
            NotesBlockEditor(markdown: source, columnWidth: rem(430), hidesChapterLines: false, people: ["Avery Quinn"], renderState: state),
            width: rem(500), height: rem(700))
        await probe.settle()
        defer { probe.close() }
        // The row itself also carries the words, in a longer label.
        let text = try #require(probe.nodes.first { $0.text.contains(words) }).frame
        let chip = try #require(probe.node(label: "Owner, Avery Quinn")).frame
        // Screen coordinates count upwards.
        #expect(chip.maxY <= text.minY + 1)
        #expect(text.width > rem(NotesEditorMetrics.taskTextMinimumWidth))
        #expect(abs(chip.minX - text.minX) < 1)
    }

    /// Guards against a tick and chips that hang at the top of a task of two lines, and against ones
    /// that leave the first line of a longer task.
    @Test("A task of two lines holds its tick between them, any other on its first line")
    func twoLineTasksCentreTheirControls() throws {
        let words = "Check the release notes with the partner teams"
        let long = Array(repeating: words, count: 5).joined(separator: " ")
        let controller = NotesBlockEditorSession(
            markdown: "- [ ] \(words)\n- [ ] \(words) and \(words)\n- [ ] \(long)\n", width: rem(720)).controller
        let tasks = controller.document.blocks
        func drop(_ index: Int) throws -> CGFloat {
            let first = try #require(controller.blockFirstLines[tasks[index].id]).middle
            return try #require(controller.taskControlMiddle(tasks[index].id)) - first
        }
        let step = NotesEditorLayout.lineHeight(of: controller.font(for: tasks[1])) + rem(NotesEditorMetrics.bodyLineSpacing)
        #expect(try drop(0) == 0)
        #expect(abs(try drop(1) - step / 2) < 1)
        #expect(try drop(2) == 0)
    }

    /// Guards the same rule by owner, where the number of lines follows from the height of the words.
    @Test("By owner only words of two lines move the tick and chips down", arguments: [1, 1.5, 2] as [CGFloat])
    func groupedTwoLineDrop(scale: CGFloat) {
        let metrics = TranscriberMetrics(factor: scale)
        let line = NotesEditorLayout.lineHeight(of: font(metrics))
        let spacing = metrics.rem(NotesEditorMetrics.bodyLineSpacing)
        func drop(lines: Int) -> CGFloat {
            NotesEditorLayout.twoLineDrop(textHeight: CGFloat(lines) * line + CGFloat(lines - 1) * spacing,
                                          font: font(metrics), metrics: metrics)
        }
        #expect(drop(lines: 1) == 0)
        #expect(drop(lines: 2) == (line + spacing) / 2)
        #expect(drop(lines: 3) == 0)
    }

    // MARK: - 3. SUGGESTION CARD

    /// Guards against a card that covers the note, which is what Improve used to do.
    @Test("The room of the suggestion card moves the blocks below it and goes back")
    func cardRoomMovesTheNote() throws {
        let source = "First thought.\n\nSecond thought.\n\n- [ ] A task\n"
        let controller = NotesBlockEditorSession(markdown: source, width: 720).controller
        let blocks = controller.document.blocks
        let before = try #require(controller.blockTextBoxes[blocks[1].id]).minY
        controller.setCardRoom(NotesBlockEditorController.CardRoom(blockID: blocks[0].id, height: 120))
        #expect(abs(try #require(controller.blockTextBoxes[blocks[1].id]).minY - before - 120) < 1)
        #expect(controller.document.serialized() == source)
        controller.setCardRoom(nil)
        #expect(abs(try #require(controller.blockTextBoxes[blocks[1].id]).minY - before) < 1)
    }

    /// Guards against a card under the last line that nobody can scroll to, and against room
    /// below the last block that a short note in a tall pane does not need.
    @Test("A card under the last block can be scrolled to")
    func cardRoomBelowTheLastBlock() throws {
        let lines = (1...40).map { "Thought \($0).\n\n" }.joined()
        let controller = NotesBlockEditorSession(markdown: lines, width: 720).controller
        let block = try #require(controller.document.blocks.last)
        let before = controller.scrollView.contentInsets.bottom
        controller.setCardRoom(NotesBlockEditorController.CardRoom(blockID: block.id, height: 120))
        #expect(controller.scrollView.contentInsets.bottom == before + 120)
        // A short note whose last line already stands free in the pane keeps its first line.
        let short = NotesBlockEditorSession(markdown: "Only thought.\n", width: 720).controller
        let shortBlock = try #require(short.document.blocks.first)
        let shortBefore = short.scrollView.contentInsets.bottom
        short.setCardRoom(NotesBlockEditorController.CardRoom(blockID: shortBlock.id, height: 120))
        #expect(short.scrollView.contentInsets.bottom == shortBefore)
    }

    /// Guards against a note that rests with the room above its first line scrolled out of view.
    /// That room is an inset, so a scroll to zero hides it.
    @Test("A note at rest shows the room above its first line, also on a page that scrolls and after a zoom")
    func restKeepsTheRoomAboveTheFirstLine() throws {
        defer { TranscriberTheme.zoom.set(.percent100) }
        TranscriberTheme.zoom.set(.percent100)
        let lines = (1...40).map { "Thought \($0).\n\n" }.joined()
        let controller = NotesBlockEditorSession(markdown: lines, width: 720, topGap: 24).controller
        let clip = controller.scrollView.contentView
        controller.scrollView.frame.size.height = 240
        controller.fitRoomBelowLastBlock()
        #expect(controller.scrollView.contentInsets.top == rem(24))
        #expect(clip.bounds.minY == -rem(24))
        controller.scrollsWithPage = true
        #expect(clip.bounds.minY == -rem(24))
        controller.scrollsWithPage = false
        TranscriberTheme.zoom.set(.percent150)
        controller.fitRoomBelowLastBlock()
        #expect(clip.bounds.minY == -rem(24))
        // A note that is being read keeps its place.
        clip.scroll(to: NSPoint(x: 0, y: 100))
        TranscriberTheme.zoom.set(.percent100)
        controller.fitRoomBelowLastBlock()
        #expect(clip.bounds.minY == 100)
    }

    /// Guards against the empty hint standing on the well border and away from the text column,
    /// where typed words start one handle margin in and one top gap down.
    @Test("The empty hint stands at the first-line frame, in a plain note and in a layout box")
    func emptyHintStandsAtTheFirstLine() throws {
        let app = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent()
        let editor = try String(contentsOf: app.appendingPathComponent(
            "sources/native-app/notes-block-editor.swift"), encoding: .utf8)
        let hint = try #require(editor.range(of: "layout?.emptyHint"))
        let after = String(editor[hint.lowerBound...])
        #expect(after.contains(".offset(x: handleMargin, y: rem(topGap))"))
        // The layout box keeps its pullback, so the hint offset is what carries it below the
        // well border and onto the text column there as well.
        let box = try String(contentsOf: app.appendingPathComponent(
            "sources/native-app/meeting-templates-view.swift"), encoding: .utf8)
        #expect(box.contains(".padding(.top, -rem(barRoom))"))
        let offset = try #require(after.range(of: ".offset(x: handleMargin, y: rem(topGap))"))
        #expect(String(after[..<offset.lowerBound]).contains("Write a note, or type / for a list"))
    }

    /// Guards against a rule that stands alone in the pane for a row that has scrolled out,
    /// and against a drawn row losing the rule under it.
    @Test("A row rule draws only while its row stands in the visible clip")
    func rowRuleStandsOnlyInTheClip() {
        let clip: CGFloat = 200
        func visible(_ frame: CGRect?, _ bottom: CGFloat?) -> Bool {
            NotesBlockEditor.rowRuleIsVisible(frame: frame, bottom: bottom, clipHeight: clip)
        }
        // Whole and cut at the top while scrolling: the rule belongs to the visible part.
        #expect(visible(CGRect(x: 0, y: 80, width: 720, height: 40), 120))
        #expect(visible(CGRect(x: 0, y: -20, width: 720, height: 40), 20))
        #expect(visible(nil, 100))
        // Out of the clip at the top or the bottom, or with no bottom at all: no lone hairline.
        #expect(!visible(CGRect(x: 0, y: -40, width: 720, height: 40), 0))
        #expect(!visible(CGRect(x: 0, y: -50, width: 720, height: 40), -10))
        #expect(!visible(CGRect(x: 0, y: 220, width: 720, height: 40), 260))
        #expect(!visible(CGRect(x: 0, y: 190, width: 720, height: 40), 230))
        #expect(!visible(CGRect(x: 0, y: 80, width: 720, height: 40), nil))
    }

    /// Guards against a note that rests at its end with a task row sliced at the top edge, and
    /// against room taken while the reader stands in the middle of the note.
    @Test("At the end a cut task row leaves whole, and mid-note the room stays put")
    func endRestLeavesTheCutRowWhole() throws {
        let lines = (1...60).map { "- [ ] Task number \($0)\n" }.joined()
        let controller = NotesBlockEditorSession(markdown: lines, width: 720).controller
        controller.scrollView.frame.size.height = 240
        controller.fitRoomBelowLastBlock()
        let base = controller.scrollView.contentInsets.bottom
        let clip = controller.scrollView.contentView
        clip.scroll(to: NSPoint(x: 0, y: 500))
        controller.fitRoomBelowLastBlock()
        #expect(controller.scrollView.contentInsets.bottom == base)
        #expect(clip.bounds.minY == 500)
        controller.scrollToEnd()
        let extra = controller.scrollView.contentInsets.bottom - base
        #expect(extra >= 0 && extra < rem(NotesEditorMetrics.taskRowHeight) + 1)
        let maximum = controller.textView.frame.maxY + controller.scrollView.contentInsets.bottom
            - controller.scrollView.bounds.height
        #expect(abs(clip.bounds.minY - maximum) < 1)
        for block in controller.document.blocks {
            if let row = controller.rowFrame(block.id) {
                #expect(!(row.minY < -1 && row.maxY > 1), "a row stands cut at the top edge")
            }
        }
        // A note shorter than its pane never scrolls past the room above its first line.
        let short = NotesBlockEditorSession(markdown: "- [ ] Only task\n", width: 720).controller
        short.scrollView.frame.size.height = 600
        short.scrollToEnd()
        #expect(short.scrollView.contentView.bounds.minY == -rem(short.topGap))
        #expect(short.scrollView.contentInsets.bottom == 0)
    }

    /// Guards against a scroll near the end that asks for the room again and again until the stack
    /// runs out, and against a page that jumps back while it is scrolled through that room.
    @Test("Scrolling through the end of a note moves only as far as the reader scrolls")
    func endRestStaysPutWhileItIsWatched() throws {
        let lines = (1...40).map { number in
            "- [ ] Task number \(number)" + String(repeating: " with more words to wrap", count: number % 4 * 3) + "\n"
        }.joined()
        for height in stride(from: CGFloat(200), through: 296, by: 12) {
            let controller = NotesBlockEditorSession(markdown: lines, width: 480).controller
            controller.scrollView.frame.size.height = height
            controller.fitRoomBelowLastBlock()
            let clip = controller.scrollView.contentView
            let base = controller.scrollView.contentInsets.bottom
            clip.postsBoundsChangedNotifications = true
            var asked = 0
            // The page answers every scroll this way. The count ends a runaway before the stack does.
            let observer = NotificationCenter.default.addObserver(
                forName: NSView.boundsDidChangeNotification, object: clip, queue: .main) { _ in
                MainActor.assumeIsolated {
                    asked += 1
                    guard asked < 1000 else { return }
                    controller.fitRoomBelowLastBlock()
                    controller.measureBlockFrames()
                }
            }
            defer { NotificationCenter.default.removeObserver(observer) }
            controller.scrollToEnd()
            #expect(asked < 20, "one scroll to the end asked for the room \(asked) times")
            let end = clip.bounds.minY
            let whole = controller.scrollView.contentInsets.bottom
            let maximum = end - (whole - base)
            for y in stride(from: end, through: maximum, by: -3) {
                clip.scroll(to: NSPoint(x: 0, y: y))
                #expect(abs(clip.bounds.minY - y) < 1, "the pane jumped from \(y) to \(clip.bounds.minY)")
                #expect(abs(controller.scrollView.contentInsets.bottom - whole) < 0.5)
            }
            clip.scroll(to: NSPoint(x: 0, y: maximum - 40))
            #expect(abs(clip.bounds.minY - (maximum - 40)) < 1)
            #expect(abs(controller.scrollView.contentInsets.bottom - base) < 0.5)
            controller.scrollToEnd()
            #expect(abs(clip.bounds.minY - end) < 1)
            for block in controller.document.blocks {
                if let row = controller.rowFrame(block.id) {
                    #expect(!(row.minY < -1 && row.maxY > 1), "a row stands cut at the top edge")
                }
            }
        }
    }

    /// Guards against Improve by owner that shows the top of the note, without the task or its card.
    @Test("A task and its card come into view together")
    func revealShowsTheTaskAndItsCard() async throws {
        let lines = (1...40).map { "Thought \($0).\n\n" }.joined()
        let controller = NotesBlockEditorSession(markdown: lines + "- [ ] The last task\n", width: 720).controller
        let task = try #require(controller.document.blocks.last { $0.kind == .task })
        controller.revealWithCard(task.id)
        #expect(controller.scrollView.contentView.bounds.minY > 0)
        controller.setCardRoom(NotesBlockEditorController.CardRoom(blockID: task.id, height: 160))
        try await Task.sleep(for: .milliseconds(50))
        let row = try #require(controller.rowFrame(task.id))
        #expect(row.minY >= -1)
        #expect(row.maxY + 160 <= controller.scrollView.contentView.bounds.height + 1)
    }

    /// Guards against a card that jumps to another block when the caret moves.
    @Test("A suggestion stays with its block, and a summary preview belongs to none")
    func suggestionKeepsItsBlock() {
        let model = NotesSuggestionModel()
        let id = UUID()
        #expect(model.anchorBlockID == nil)
        model.setRenderProposal(NotesSuggestionProposal(
            skillTitle: "Improve", providerLabel: "Local", originalText: "a", proposedText: "b",
            blockID: id, range: nil, isSummaryPreview: false, previousNotes: nil))
        #expect(model.anchorBlockID == id)
        model.discard()
        #expect(model.anchorBlockID == nil)
    }

    /// Guards against an answer that opens a card after the reader stopped it.
    @Test("An answer that comes after Stop stays away")
    func stopDropsALateAnswer() async {
        let (started, start) = AsyncStream.makeStream(of: Void.self)
        let (answered, answer) = AsyncStream.makeStream(of: Void.self)
        let model = NotesSuggestionModel { _, _ in
            start.yield()
            for await _ in answered { break }
            return "Too late."
        }
        let asking = Task { await model.request(skill: .shorten, selection: "Some words", config: AppConfig()) }
        for await _ in started { break }
        #expect(model.isPending)
        model.discard()
        answer.yield()
        await asking.value
        #expect(model.state == .idle)
    }

    /// Guards against the words of the system or of a provider on the card.
    @Test("A failure says one plain sentence")
    func failuresAreInPlainWords() {
        let raw = NSError(domain: "Provider", code: 7, userInfo: [NSLocalizedDescriptionKey: "HTTP 500 upstream"])
        #expect(!NotesSuggestionProvider.plainReason(for: raw).contains("HTTP"))
        #expect(NotesSuggestionProvider.plainReason(for: URLError(.notConnectedToInternet)) == "This Mac is offline.")
        #expect(NotesSuggestionProvider.plainReason(for: MeetingTextGenerationError.failed(500)) != NotesSuggestionProvider.plainReason(for: raw))
    }

    // MARK: - 4. TASK HEADING AND OWNER ORDER

    /// Guards against a count on the wrong heading, or on a heading without tasks below it.
    @Test("The Action items heading carries the count")
    func taskHeadingIsTheNamedOne() throws {
        let named = NotesBlockDocument.parse("## Follow-up\n- [ ] A\n\n## Action items\n- [ ] B\n").blocks
        #expect(NotesEditorLayout.taskHeadingID(in: named) == named.first { $0.renderedText == "Action items" }?.id)
        let other = NotesBlockDocument.parse("## Summary\nText\n\n## Follow-up\n- [ ] A\n\n## Action items\nNone\n").blocks
        #expect(NotesEditorLayout.taskHeadingID(in: other) == other.first { $0.renderedText == "Follow-up" }?.id)
        #expect(NotesEditorLayout.taskHeadingID(in: NotesBlockDocument.parse("## Action items\nNone\n").blocks) == nil)
    }

    /// Guards against a grouped view that hides the summary and the decisions.
    @Test("Grouping by owner keeps the rest of the note and changes nothing in it")
    func groupingKeepsTheRestOfTheNote() throws {
        let source = "## Summary\nThe plan holds.\n\n## Action items\n- [ ] Draft it @owner(avery-quinn)\n\n## Decisions\n1. Ship in May\n"
        let session = NotesBlockEditorSession(markdown: source, width: 720)
        session.showTasks(byOwner: true)
        #expect(session.grouped)
        let rest = NotesEditorLayout.blocksAroundTasks(shown: session.visibleBlocks)
        #expect(rest.above.map(\.renderedText) == ["Summary", "The plan holds."])
        #expect(rest.below.map(\.renderedText) == ["Decisions", "Ship in May"])
        let below = try #require(rest.below.first)
        #expect(String(session.controller.readableText(of: below.id).characters) == "Decisions")
        session.editInOrder(below.id)
        #expect(!session.grouped)
        #expect(session.controller.currentBlockRange()?.block.id == below.id)
        #expect(session.document.serialized() == source)
    }

    /// Guards against typing by owner that loses the marks of a task, or takes one undo step a letter.
    @Test("Typing by owner keeps the marks and is one undo step")
    func typingByOwnerKeepsMarks() throws {
        let source = "- [ ] Send **the plan** today @owner(avery-quinn)\n"
        let session = NotesBlockEditorSession(markdown: source, width: 720)
        session.showTasks(byOwner: true)
        let task = try #require(session.document.taskItems().first)
        session.editInGroup(task.blockID)
        #expect(session.groupedEditID == task.blockID)
        session.editTask(task.blockID, to: "Send the plan today n", continuesStep: false)
        session.editTask(task.blockID, to: "Send the plan today now", continuesStep: true)
        #expect(session.document.serialized() == "- [ ] Send **the plan** today now @owner(avery-quinn)\n")
        #expect(session.grouped)
        session.controller.undo()
        #expect(session.document.serialized() == source)
    }

    /// Guards against a new item by owner that throws the reader back into the note.
    @Test("An item added by owner is typed in the group of that person")
    func addingByOwnerStaysThere() throws {
        let session = NotesBlockEditorSession(markdown: "- [ ] One @owner(avery-quinn)\n- [ ] Two\n", width: 720)
        session.showTasks(byOwner: true)
        session.addTask(forGroup: "avery-quinn")
        #expect(session.grouped)
        let added = try #require(session.groupedEditID)
        #expect(session.document.taskItems().first { $0.blockID == added }?.ownerSlug == "avery-quinn")
        session.leaveGroupEdit(added)
        #expect(session.groupedEditID == nil)
    }

    /// Guards against a page that opens grouped without a button to go back.
    @Test("The drawn heading offers the other order")
    func headingOffersTheOtherOrder() async {
        let source = "## Summary\nThe plan holds.\n\n## Action items\n- [ ] Draft it @owner(avery-quinn)\n- [x] Send it\n"
        for grouped in [false, true] {
            var state = NotesEditorRenderState()
            state.grouped = grouped
            let probe = RenderedViewProbe(
                NotesBlockEditor(markdown: source, columnWidth: 720, hidesChapterLines: false, people: ["Avery Quinn"], renderState: state),
                width: 800, height: 700)
            await probe.settle()
            #expect(probe.strings.contains("1 of 2 complete"))
            #expect(probe.strings.contains(grouped ? NotesTaskOrder.inOrderTitle : NotesTaskOrder.byOwnerTitle))
            if grouped { #expect(probe.strings.contains { $0.contains("The plan holds.") }) }
            probe.close()
        }
    }

    /// Guards against a search result that opens by owner, where nothing marks the words found.
    @Test("A note opened from a search or a citation shows its own order")
    func searchOpensTheNoteInOrder() {
        func opens(remembered: Bool = true, hasTasks: Bool = true, terms: [String] = [], citation: UUID? = nil) -> Bool {
            NotesTaskOrder.opensByOwner(remembered: remembered, hasTasks: hasTasks, searchTerms: terms, citationBlockID: citation)
        }
        #expect(opens())
        #expect(!opens(remembered: false))
        #expect(!opens(hasTasks: false))
        #expect(!opens(terms: ["launch"]))
        #expect(!opens(citation: UUID()))
    }

    /// Guards against an add row under the wrong list, or between a task and the lines it holds.
    @Test("The add row stands under the last task of the list, below the lines that belong to it")
    func addRowStandsUnderTheList() throws {
        func text(_ markdown: String) -> String? {
            let blocks = NotesBlockDocument.parse(markdown).blocks
            let id = NotesEditorLayout.addRowBlockID(in: blocks)
            return blocks.first { $0.id == id }?.source.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        #expect(text("## Follow-up\n- [ ] A\n\n## Action items\n- [ ] B\n- [ ] C\n\nText.\n\n## Later\n- [ ] D\n") == "- [ ] C")
        #expect(text("- [ ] A\n- [ ] B\n\nText.\n") == "- [ ] B")
        #expect(text("- [ ] A\n    more\n\nText.\n") == "more")
        #expect(text("## Action items\nNone\n") == nil)
    }

    /// Guards against a row that covers the next block, or pushes the rule of its task down.
    @Test("The add row has room of its own and adds a task without an owner")
    func addRowAddsATask() throws {
        let session = NotesBlockEditorSession(markdown: "- [ ] One @owner(avery-quinn)\n- [ ] Two\n\nAfter.\n", width: 720)
        let controller = session.controller
        let blocks = controller.document.blocks
        let top = try #require(controller.addRowTop)
        #expect(controller.addRowBlockID == blocks[1].id)
        #expect(abs(try #require(controller.rowFrame(blocks[1].id)).maxY - top) < 0.01)
        #expect(abs(try #require(controller.rowFrame(blocks[1].id)).height - rem(NotesEditorMetrics.taskRowHeight)) < 1)
        #expect(try #require(controller.blockTextBoxes[blocks[2].id]).minY >= top + rem(NotesEditorMetrics.groupAddRowHeight))
        controller.setCardRoom(NotesBlockEditorController.CardRoom(blockID: blocks[1].id, height: 120))
        #expect(abs(try #require(controller.addRowTop) - top - 120) < 1)
        controller.setCardRoom(nil)
        session.addTaskToList()
        let tasks = session.document.taskItems()
        #expect(tasks.map(\.text) == ["One", "Two", ""])
        #expect(tasks.last?.ownerSlug == nil)
        #expect(controller.currentBlockRange()?.block.id == tasks.last?.blockID)
    }

    /// Guards against keys that go into a note nobody sees: a menu that closes by owner once gave the
    /// keyboard to the note behind the items, and a new mark did the same.
    @Test("By owner no menu gives the keyboard to the note behind it, and a mark goes to the note")
    func groupedViewKeepsTheKeyboardOutOfTheNote() throws {
        let session = NotesBlockEditorSession(markdown: "Text.\n\n- [ ] One @owner(avery-quinn)\n", width: 720)
        let textView = session.controller.textView
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 760, height: 500),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = session.controller.scrollView
        defer {
            window.contentView = nil
            window.close()
        }
        let task = try #require(session.document.taskItems().first)
        session.controller.takeKeyboard()
        #expect(window.firstResponder === textView)
        session.showTasks(byOwner: true)
        #expect(window.firstResponder !== textView)
        session.openOwnerMenu(for: task.blockID)
        session.setOwner(blockID: task.blockID, person: "Jordan Vale")
        #expect(session.panel == nil)
        #expect(window.firstResponder !== textView)
        session.addMark("[14:03:20] ")
        #expect(!session.grouped)
        #expect(window.firstResponder === textView)
        #expect(session.document.serialized().contains("[14:03:20]"))
        #expect(session.document.taskItems().first?.ownerSlug == "jordan-vale")
    }

    /// Guards against a block that is inserted by owner and then typed nowhere.
    @Test("A block inserted by owner opens in the note, ready to type")
    func insertByOwnerGoesToTheNote() throws {
        let session = NotesBlockEditorSession(markdown: "- [ ] One\n", width: 720)
        session.showTasks(byOwner: true)
        session.openSlash(for: try #require(session.document.taskItems().first).blockID)
        session.slashQuery = "quote"
        session.runSelectedSlashAction()
        #expect(!session.grouped)
        #expect(session.slashBlockID == nil)
        #expect(session.controller.currentBlockRange()?.block.kind == .quote)
    }

    // MARK: - 5. ASK

    /// Guards against a chat that hears about the block when words were selected.
    @Test("Ask hands over exactly the selected text")
    func askQuotesTheSelection() throws {
        let session = NotesBlockEditorSession(markdown: "The **launch** moves to May.\n\nNobody objects.\n", width: 720)
        var quotes: [NotesAskQuote] = []
        session.onAskBlock = { quotes.append($0) }
        let block = try #require(session.document.blocks.first)
        session.controller.selectText(inBlock: block.id, range: NSRange(location: 4, length: 6))
        session.selectedBlockID = block.id
        #expect(session.askQuote()?.text == "launch")
        session.controller.textView.setSelectedRange(NSRange(location: 20, length: 13))
        let text = session.controller.textView.string as NSString
        #expect(session.askQuote()?.text == text.substring(with: NSRange(location: 20, length: 13)))
        session.runBlockMenuAction(TranscriberBlockActionMenu.askID, blockID: block.id)
        #expect(quotes == [NotesAskQuote(text: "The launch moves to May.")])
        // Words selected inside the block are what its menu asks about.
        session.controller.selectText(inBlock: block.id, range: NSRange(location: 4, length: 6))
        session.runBlockMenuAction(TranscriberBlockActionMenu.askID, blockID: block.id)
        #expect(quotes.last == NotesAskQuote(text: "launch"))
    }

    /// Guards against an empty quote in the question field.
    @Test("Ask about an empty block opens the chat without a quote")
    func askWithoutTextHasNoQuote() throws {
        let session = NotesBlockEditorSession(markdown: "", width: 720)
        var opened = 0
        session.onAskBlock = { _ in Issue.record("There is nothing to quote") }
        session.onRequestMeetingChat = { opened += 1 }
        session.runBlockMenuAction(TranscriberBlockActionMenu.askID, blockID: session.document.blocks.first?.id ?? UUID())
        #expect(opened == 1)
    }

    // MARK: - 6. HANDLE, BAR AND MENUS

    /// Guards against a bar that goes below the selected line and hides the line under it.
    @Test("A bar with no room above clears the line under the selection", arguments: [1, 1.5, 2] as [CGFloat])
    func barClearsTheNextLine(scale: CGFloat) {
        let metrics = TranscriberMetrics(factor: scale)
        let selection = CGRect(x: 0, y: 0, width: 40, height: 18 * scale)
        let next = CGRect(x: 0, y: 24 * scale, width: 200, height: 25 * scale)
        #expect(NotesEditorLayout.barTop(selection: selection, nextRow: next, metrics: metrics) > next.maxY)
        let low = CGRect(x: 0, y: 200 * scale, width: 40, height: 18 * scale)
        let after = low.offsetBy(dx: 0, dy: 24 * scale)
        #expect(NotesEditorLayout.barTop(selection: low, nextRow: after, metrics: metrics) < low.minY)
    }

    /// Guards against a bar that hides the second line of the selected paragraph, or that leaves the
    /// selection for words far below it.
    @Test("The line under a selection is the rest of its block or the next one, never one far below")
    func lineUnderTheSelection() {
        let metrics = TranscriberMetrics(factor: 1)
        let selection = CGRect(x: 0, y: 0, width: 40, height: 20)
        let ownTwoLines = CGRect(x: 0, y: 0, width: 200, height: 50)
        let ownRow = CGRect(x: 0, y: 0, width: 200, height: 20)
        let nextRow = CGRect(x: 0, y: 30, width: 200, height: 40)
        let farHeading = CGRect(x: 0, y: 80, width: 200, height: 20)
        #expect(NotesEditorLayout.lineUnder(selection, blocks: [ownTwoLines, farHeading], metrics: metrics) == ownTwoLines)
        #expect(NotesEditorLayout.lineUnder(selection, blocks: [ownRow, nextRow], metrics: metrics) == nextRow)
        #expect(NotesEditorLayout.lineUnder(selection, blocks: [ownRow, farHeading], metrics: metrics) == nil)
    }

    /// Guards against a slash menu that cuts its labels to keep two columns.
    @Test("The slash menu keeps two columns only while both hold their labels, else one list in order")
    func slashMenuColumns() {
        let columns = TranscriberSlashInserterModel.columns(timeLabel: "08:27", people: [])
        #expect(NotesEditorLayout.slashColumns(columns, panelWidth: NotesEditorMetrics.slashPanelWidth).count == 2)
        let one = NotesEditorLayout.slashColumns(columns, panelWidth: NotesEditorMetrics.slashTwoColumnWidth - 1)
        #expect(one.count == 1)
        #expect(one.flatMap { $0 }.flatMap(\.actions).map(\.id) == columns.flatMap { $0 }.flatMap(\.actions).map(\.id))
    }

    /// Guards against a reading view that renumbers bullets, or writes numbers another way than the editor.
    @Test("The reading view draws the mark each list line is written with")
    func readingViewKeepsTheListMarks() {
        #expect(NotesListSign.label(MeetingNotesView.listMark(.bullet)) == "\u{2022}")
        #expect(NotesListSign.label(MeetingNotesView.listMark(.task(checked: false))) == "\u{2022}")
        #expect(NotesListSign.label(MeetingNotesView.listMark(.ordered("1."))) == "01")
        #expect(NotesListSign.label(MeetingNotesView.listMark(.ordered("12)"))) == "12")
    }

    /// Guards against a handle cut off by the page's edge, and a bar that covers the next lines.
    @Test("A narrow margin shows the grip alone, and the bar stays above while it fits", arguments: [1, 1.5, 2] as [CGFloat])
    func handleAndBarFitThePage(scale: CGFloat) {
        let metrics = TranscriberMetrics(factor: scale)
        #expect(NotesEditorLayout.showsInsertHandle(margin: 44 * scale, metrics: metrics))
        #expect(!NotesEditorLayout.showsInsertHandle(margin: 43 * scale, metrics: metrics))
        let height = metrics.rem(NotesEditorMetrics.toolbarHeight + NotesEditorMetrics.toolbarSelectionGap)
        let low = CGRect(x: 0, y: 200 * scale, width: 40, height: 18)
        #expect(NotesEditorLayout.barTop(selection: low, metrics: metrics) == low.minY - height)
        // A short live page leaves less room above its first line.
        let near = CGRect(x: 0, y: 24 * scale, width: 40, height: 18)
        #expect(NotesEditorLayout.barTop(selection: near, metrics: metrics) < near.minY)
        #expect(NotesEditorLayout.barTop(selection: near, topGap: 12, metrics: metrics) > near.maxY)
        let top = CGRect(x: 0, y: 0, width: 40, height: 18)
        #expect(NotesEditorLayout.barTop(selection: top, metrics: metrics) > top.maxY)
        #expect(NotesEditorLayout.suggestionCardWidth(columnWidth: 300 * scale, metrics: metrics) <= 300 * scale)
        #expect(NotesEditorLayout.showsSkillRow(columnWidth: 460 * scale, metrics: metrics))
        #expect(!NotesEditorLayout.showsSkillRow(columnWidth: 459 * scale, metrics: metrics))
    }

    /// Guards against a menu that opens without a marked row, or leaves its page behind.
    @Test("A menu opens with a marked row, and closing the list closes the menu")
    func menusMarkARow() throws {
        let session = NotesBlockEditorSession(markdown: "One.\n\nTwo.\n", width: 720)
        let block = try #require(session.document.blocks.first)
        session.openBlockMenu(for: block.id)
        let root = session.blockMenuSections(for: block.id, insertsBelow: true)
        #expect(session.menu.isOpen)
        #expect(session.menu.selectedID(root: root) != nil)
        session.runBlockMenuAction(TranscriberBlockActionMenu.turnIntoID, blockID: block.id)
        #expect(session.menu.pageTitle == NotesBlockEditorSession.turnIntoTitle)
        #expect(session.panel == .blockMenu(block.id))
        session.menu.close()
        #expect(session.panel == nil)
        session.openBlockMenu(for: block.id)
        #expect(session.menu.pages.isEmpty)
        session.closeMenus()
        #expect(!session.menu.isOpen)
    }

    /// Guards against a narrow page on which a block can no longer be inserted.
    @Test("Insert below in the block menu opens the inserter")
    func insertBelowOpensTheInserter() throws {
        let session = NotesBlockEditorSession(markdown: "One.\n\nTwo.\n", width: 400)
        let block = try #require(session.document.blocks.first)
        session.openBlockMenu(for: block.id)
        session.runBlockMenuAction(NotesBlockEditorSession.insertBelowID, blockID: block.id)
        #expect(session.slashBlockID != nil)
    }

    // MARK: - 7. MARKDOWN AND NUMBERS

    /// Guards against a list written with 1. on every line that shows 01, 01, 01.
    @Test("Numbered rows count on in their list")
    func numbersCountOn() {
        func numbers(_ markdown: String) -> [Int] {
            let blocks = NotesBlockDocument.parse(markdown).blocks
            let all = NotesEditorLayout.numbers(in: blocks)
            return blocks.compactMap { all[$0.id] }
        }
        #expect(numbers("1. One\n1. Two\n1. Three\n") == [1, 2, 3])
        #expect(numbers("4. One\n5. Two\n") == [4, 5])
        #expect(numbers("1. One\n1. Two\n\nText.\n\n1. Again\n") == [1, 2, 1])
    }

    /// Guards against raw Markdown on the page, and against a drawn block that is saved changed.
    @Test("Markdown the editor keeps as source is drawn until the caret enters it")
    func sourceIsDrawnUntilTheCaretEnters() async throws {
        let source = "First.\n\n| Team | Date |\n| --- | --- |\n| Field | May |\n\nLast.\n"
        let session = NotesBlockEditorSession(markdown: source, width: 720)
        let controller = session.controller
        let table = try #require(controller.document.blocks.first { $0.kind == .opaque(.table) })
        #expect(controller.drawnBlockIDs == [table.id])
        controller.setDrawnHeight(96, for: table.id)
        controller.placeCaret(inBlock: table.id, offset: 2)
        try await Task.sleep(for: .milliseconds(50))
        #expect(controller.drawnBlockIDs.isEmpty)
        #expect(controller.currentBlockRange()?.block.id == table.id)
        controller.placeCaret(inBlock: try #require(controller.document.blocks.first).id)
        try await Task.sleep(for: .milliseconds(50))
        #expect(controller.drawnBlockIDs == [table.id])
        #expect(abs(try #require(controller.blockTextBoxes[table.id]).height - 96) < 2)
        #expect(controller.document.serialized() == source)
    }

    /// Guards against drawn Markdown that takes the click and the scroll wheel from the page, so the
    /// note does not scroll there and the caret lands at the end of the block.
    @Test("The pointer over drawn Markdown reaches the text of the page")
    func pointerReachesTheTextUnderDrawnMarkdown() async throws {
        let source = "| Team | Date |\n| --- | --- |\n| Field | May |\n| Support | June |\n"
        let probe = RenderedViewProbe(NotesBlockEditor(markdown: source, columnWidth: rem(720), hidesChapterLines: false), width: rem(800), height: rem(700))
        await probe.settle()
        defer { probe.close() }
        let textView = try #require(probe.scrollViews.compactMap { $0.documentView as? NotesEditorTextView }.first)
        let content = try #require(probe.window.contentView)
        let inWindow = textView.convert(NSPoint(x: rem(60), y: rem(30)), to: nil)
        let hit = content.hitTest(content.superview?.convert(inWindow, from: nil) ?? inWindow)
        #expect(hit?.isDescendant(of: textView) == true)
    }

    /// Guards against words that vanish while they are typed, when a line becomes Markdown the
    /// editor would show drawn.
    @Test("A line that becomes source under the caret stays readable")
    func sourceUnderTheCaretStaysReadable() throws {
        let controller = NotesBlockEditorSession(markdown: "- [ ] Task\n", width: 720).controller
        controller.placeCaret(inBlock: try #require(controller.document.blocks.first).id)
        controller.textView.insertText("\n    more", replacementRange: controller.textView.selectedRange())
        #expect(controller.document.blocks.map(\.kind) == [.task, .opaque(.looseList)])
        #expect(controller.drawnBlockIDs.isEmpty)
        let last = try #require(controller.document.blocks.last)
        let range = try #require(controller.displayRange(for: last.id))
        let font = controller.textView.textStorage?.attribute(.font, at: range.location, effectiveRange: nil) as? NSFont
        #expect((font?.pointSize ?? 0) > 10)
    }

    /// Guards against a strike that gets into the saved Markdown.
    @Test("A finished task is struck through on the page only")
    func finishedTaskIsStruckThrough() throws {
        let source = "- [x] Send it\n- [ ] Draft it\n"
        let controller = NotesBlockEditorSession(markdown: source, width: 720).controller
        let storage = try #require(controller.textView.textStorage)
        let ranges = try controller.document.blocks.map { try #require(controller.displayRange(for: $0.id)) }
        #expect(storage.attribute(.strikethroughStyle, at: ranges[0].location, effectiveRange: nil) != nil)
        #expect(storage.attribute(.strikethroughStyle, at: ranges[1].location, effectiveRange: nil) == nil)
        #expect(NotesTickFace.doneFill == TranscriberTheme.success)
        controller.applyStylesPreservingSelection()
        #expect(controller.document.serialized() == source)
    }

    /// Guards against a nested list that loses its depth, its ticks or its numbering when the page
    /// draws it, and against words that are left out of a block that holds more than items.
    @Test("An indented list keeps its levels, tasks and numbers when it is drawn")
    func nestedListKeepsItsShape() throws {
        let source = "  - [x] Ship the build @owner(riley-park)\n    1. First\n    1. Second\n  - Notes"
        let items = try #require(NotesNestedList.items(in: source))
        #expect(items.map(\.depth) == [1, 2, 2, 1])
        #expect(items.map(\.text) == ["Ship the build", "First", "Second", "Notes"])
        guard case .task(let metadata) = items[0].mark else {
            Issue.record("The first line is a task")
            return
        }
        #expect(metadata.isChecked)
        #expect(metadata.ownerSlug == "riley-park")
        #expect(items[1].mark == .number(1))
        #expect(items[2].mark == .number(2))
        #expect(items[3].mark == .bullet)
        #expect(NotesNestedList.items(in: "  - One\n  a second paragraph") == nil)
    }

    /// An indented rule after a nested item is no bullet: the block draws as Markdown, so the
    /// rule keeps its own line instead of reading as one more item of the list.
    @Test("An indented rule line ends the nested list instead of drawing as a bullet")
    func indentedRuleIsNotABullet() throws {
        #expect(NotesNestedList.items(in: "  - One\n  - - -") == nil)
        #expect(NotesNestedList.items(in: "  - One\n    * * *") == nil)
        #expect(NotesNestedList.items(in: "  - One\n  ___") == nil)
        #expect(NotesNestedList.items(in: "  - One\n  - Two") != nil)
    }

    // MARK: - 8. WIDE TABLES

    /// A table with more columns than the column is wide, and a paragraph after it.
    private static var wideTableNote: String {
        """
        ## Rollout
        | Team | Lead | Start | Review | Build | Region | Exporter | Budget | Open questions |
        | --- | --- | --- | --- | --- | --- | --- | --- | --- |
        | Field | Jordan Vale | 10 October | 24 October | 1204 | North | Old and new | 1204 and 1210 | Which laptops take part in the first week of the pilot |
        | Support | Sam Ortega | 24 October | 7 November | 1210 | South | New | None | None |

        The plan in one view.
        """
    }

    /// Guards against an offset that leaves its reach, so a table never scrolls past its first
    /// or last column, and against a table that fits taking any scroll at all.
    @Test("A wide table scrolls only inside its reach")
    func tableScrollClampsToItsReach() {
        #expect(NotesEditorTableScrollLogic.maxOffset(naturalWidth: 1000, columnWidth: 720) == 280)
        #expect(NotesEditorTableScrollLogic.maxOffset(naturalWidth: 600, columnWidth: 720) == 0)
        #expect(NotesEditorTableScrollLogic.clampedOffset(-40, reach: 280) == 0)
        #expect(NotesEditorTableScrollLogic.clampedOffset(120, reach: 280) == 120)
        #expect(NotesEditorTableScrollLogic.clampedOffset(400, reach: 280) == 280)
        #expect(NotesEditorTableScrollLogic.clampedOffset(400, reach: 0) == 0)
    }

    /// Guards against a coarse wheel delta that would move the table by pixels instead of lines.
    @Test("A coarse wheel delta counts lines and a precise one counts points")
    func wheelDeltaScalesToPoints() {
        #expect(NotesEditorTableScrollLogic.points(deltaX: 3, hasPreciseScrollingDeltas: true, lineHeight: 25) == 3)
        #expect(NotesEditorTableScrollLogic.points(deltaX: 3, hasPreciseScrollingDeltas: false, lineHeight: 25) == 75)
        #expect(NotesEditorTableScrollLogic.points(deltaX: -2, hasPreciseScrollingDeltas: false, lineHeight: 25) == -50)
    }

    /// Guards against the split of the wheel: a sideways delta over a drawn table moves the
    /// table and nothing else, the same delta over any other block moves nothing, and the page
    /// itself does not scroll.
    @Test("The wheel over a drawn table moves the table and nothing else")
    func wheelOverDrawnTableMovesOnlyTheTable() throws {
        let session = NotesBlockEditorSession(markdown: Self.wideTableNote, width: 720)
        let controller = session.controller
        let table = try #require(controller.document.blocks.first { $0.kind == .opaque(.table) })
        let paragraph = try #require(controller.document.blocks.first { $0.kind == .paragraph })
        #expect(controller.drawnBlockIDs.contains(table.id))
        let frame = try #require(controller.blockFrames[table.id])
        let paragraphFrame = try #require(controller.blockFrames[paragraph.id])
        let before = controller.document.serialized()
        let selection = controller.textView.selectedRange()
        session.setTableNaturalWidth(1000, for: table.id)
        let point = NSPoint(x: 40, y: frame.midY)
        #expect(session.scrollTable(at: point, deltaX: 120))
        #expect(session.tableScrollOffsets[table.id] == 120)
        #expect(session.scrollTable(at: point, deltaX: 400))
        #expect(session.tableScrollOffsets[table.id] == 280)
        #expect(session.scrollTable(at: point, deltaX: -1000))
        #expect(session.tableScrollOffsets[table.id] == 0)
        #expect(!session.scrollTable(at: NSPoint(x: 40, y: paragraphFrame.midY), deltaX: 120))
        #expect(session.tableScrollOffsets[paragraph.id] == nil)
        #expect(session.scrollOffset == 0)
        #expect(controller.document.serialized() == before)
        #expect(controller.textView.selectedRange() == selection)
    }

    /// Guards against the text view losing the wiring that carries a sideways delta over a drawn
    /// table to the session.
    @Test("The text view forwards a sideways delta over a drawn table to its offset")
    func textViewForwardsSidewaysDelta() throws {
        let session = NotesBlockEditorSession(markdown: Self.wideTableNote, width: 720)
        let textView = session.controller.textView
        let table = try #require(session.controller.document.blocks.first { $0.kind == .opaque(.table) })
        let frame = try #require(session.controller.blockFrames[table.id])
        session.setTableNaturalWidth(1000, for: table.id)
        let forward = try #require(textView.onSidewaysScroll)
        #expect(forward(NSPoint(x: 40, y: frame.midY), 60))
        #expect(session.tableScrollOffsets[table.id] == 60)
    }

    /// Guards against a scroll that edits the note: the offset only moves what is drawn, so the
    /// text, the saved Markdown and the caret stay as they were.
    @Test("Scrolling a wide table never changes the text of the note")
    func scrollingTableNeverChangesText() throws {
        let session = NotesBlockEditorSession(markdown: Self.wideTableNote, width: 720)
        let controller = session.controller
        let table = try #require(controller.document.blocks.first { $0.kind == .opaque(.table) })
        let frame = try #require(controller.blockFrames[table.id])
        let before = controller.document.serialized()
        let selection = controller.textView.selectedRange()
        session.setTableNaturalWidth(1000, for: table.id)
        let point = NSPoint(x: 40, y: frame.midY)
        let deltas: [CGFloat] = [40, 40, -15, 200, -500, 30]
        for delta in deltas {
            session.scrollTable(at: point, deltaX: delta)
        }
        #expect(controller.document.serialized() == before)
        #expect(controller.markdown == before)
        #expect(controller.textView.selectedRange() == selection)
    }

    /// Guards against a wide table whose view never reports its natural width, so the wheel
    /// could not scroll it, and against a scroll that moves the text under it. The rendered
    /// editor draws the table, so its view reports the width the clamp reads, and the offset
    /// stops exactly at the reach that width gives.
    @Test("The rendered wide table reports its width and scrolls without moving the text")
    func renderedWideTableReportsItsWidth() async throws {
        let handle = NotesEditorHandle()
        let probe = RenderedViewProbe(
            NotesBlockEditor(markdown: Self.wideTableNote, columnWidth: rem(720), hidesChapterLines: false,
                             handle: handle),
            width: rem(800), height: rem(700))
        await probe.settle()
        defer { probe.close() }
        let session = try #require(handle.session)
        let controller = session.controller
        let table = try #require(controller.document.blocks.first { $0.kind == .opaque(.table) })
        #expect(controller.drawnBlockIDs.contains(table.id))
        let columnWidth = controller.textContainer.size.width
        let naturalWidth = try #require(session.tableNaturalWidth(for: table.id))
        #expect(naturalWidth > columnWidth)
        let frame = try #require(controller.blockFrames[table.id])
        let before = controller.document.serialized()
        let point = NSPoint(x: 40, y: frame.midY)
        #expect(session.scrollTable(at: point, deltaX: 100_000))
        #expect(session.tableScrollOffsets[table.id]
            == NotesEditorTableScrollLogic.maxOffset(naturalWidth: naturalWidth, columnWidth: columnWidth))
        #expect(session.scrollTable(at: point, deltaX: -100_000))
        #expect(session.tableScrollOffsets[table.id] == 0)
        #expect(controller.document.serialized() == before)
    }

    // MARK: - 9. ROOM AND PLACE

    /// Guards against last rows that keep their ticks and chips and lose their words, because the
    /// text view stayed at its former height under an open card.
    @Test("The text view covers the last row while a suggestion card is open")
    func textViewCoversTheLastRowUnderACard() throws {
        let source = "## Summary\nOne thought.\n\n## Action items\n- [ ] First\n- [ ] Second\n- [ ] Last\n"
        let controller = NotesBlockEditorSession(markdown: source, width: 720).controller
        controller.scrollView.frame.size.height = 160
        let summary = try #require(controller.document.blocks.first { $0.kind == .paragraph })
        controller.setCardRoom(NotesBlockEditorController.CardRoom(blockID: summary.id, height: 240))
        let last = try #require(controller.document.blocks.last { $0.kind == .task })
        let box = try #require(controller.blockTextBoxes[last.id])
        #expect(controller.textView.frame.height >= box.maxY + controller.textView.visibleRect.minY - 0.5)
    }

    /// Guards against a scroll to the end that stops short and cuts the row at the edge.
    @Test("Scrolled to its end, the page keeps room under the last row")
    func endLeavesRoomUnderTheLastRow() throws {
        let tasks = (1...30).map { "- [ ] Task \($0)" }.joined(separator: "\n")
        let controller = NotesBlockEditorSession(markdown: "## Action items\n\(tasks)\n", width: 720).controller
        controller.scrollView.frame.size.height = 240
        controller.scrollToEnd()
        #expect(controller.scrollView.contentView.bounds.minY > 0)
        let foot = try #require(controller.addRowTop) + rem(NotesEditorMetrics.groupAddRowHeight)
        #expect(controller.scrollView.contentView.bounds.height - foot >= rem(NotesEditorMetrics.documentBottomGap) - 1)
    }

    /// Guards against a card that ends early and shows the time of the row beneath beside its own.
    @Test("The lifted card runs to the right edge of its column", arguments: [1, 1.5, 2] as [CGFloat])
    func liftedCardReachesTheColumnEdge(scale: CGFloat) {
        let metrics = TranscriberMetrics(factor: scale)
        let column = 760 * scale
        let width = NotesEditorLayout.dragCardWidth(columnWidth: column, metrics: metrics)
        #expect(abs(metrics.rem(NotesEditorMetrics.dragPreviewInset) + width - column) < 0.01)
    }

    /// Guards against a lifted card that hides the line showing where it lands.
    @Test("The tilted card of the widest column starts under its drop line")
    func liftedCardLeavesTheDropLineInSight() {
        let card = NotesEditorLayout.dragCardWidth(columnWidth: NotesEditorMetrics.contentWidth,
                                                   metrics: TranscriberMetrics(factor: 1))
        // The tilt turns the card about its middle, so one end rises by half its width.
        let rise = card / 2 * CGFloat(sin(NotesBlockMotion.dragTilt(reduceMotion: false) * .pi / 180))
        #expect(NotesEditorMetrics.dragPreviewDrop - rise > NotesEditorMetrics.dropIndicatorHeight)
    }

    /// Guards against a heading broken over three lines beside its count and meter.
    @Test("The count of the action items goes under a heading it would crowd")
    func headingAccessoryGoesBelow() {
        let source = "## Before we send invites\n- [ ] A task\n"
        #expect(!NotesBlockEditorSession(markdown: source, width: 720).controller.taskHeadingAccessoryBelow)
        #expect(NotesBlockEditorSession(markdown: source, width: 360).controller.taskHeadingAccessoryBelow)
    }

    /// Guards against a new task with a handle and a plate in one order and not in the other.
    @Test("A new action item takes the caret in either order", arguments: [false, true])
    func newTaskTakesTheCaret(byOwner: Bool) throws {
        let session = NotesBlockEditorSession(markdown: "## Action items\n- [ ] First\n", width: 720)
        session.showTasks(byOwner: byOwner)
        let former = Set(session.document.taskItems().map(\.blockID))
        if byOwner { session.addTask(forGroup: nil) } else { session.addTaskToList() }
        let added = try #require(session.document.taskItems().map(\.blockID).first { !former.contains($0) })
        #expect((byOwner ? session.groupedEditID : session.selectedBlockID) == added)
    }
}
