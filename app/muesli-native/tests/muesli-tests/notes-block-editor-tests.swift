// ───────────────────────────────────────────────────────────────
// MODULE: Notes Block Editor Model Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import MuesliNativeApp

@Suite("Notes block editor")
struct NotesBlockEditorTests {
    private let threeParagraphs = "Alpha.\n\nBeta.\n\nGamma.\n"

    @Test("Drag reorder moves blocks in the model and keeps every source slice")
    func dragReorderOfBlocksInModel() throws {
        let document = NotesBlockDocument.parse(threeParagraphs)
        #expect(document.blocks.count == 3)
        let originalSources = document.blocks.map(\.source)
        let moved = NotesBlockInteractions.movingBlock(in: document, from: 0, to: 2)
        #expect(moved.blocks.map(\.source) == [originalSources[1], originalSources[2], originalSources[0]])
        #expect(moved.serialized() == "Beta.\n\nGamma.\n\nAlpha.\n")

        let back = NotesBlockInteractions.movingBlock(in: moved, blockID: moved.blocks[2].id, toIndex: 0)
        #expect(back.serialized() == threeParagraphs)

        let reparsed = NotesBlockDocument.parse(moved.serialized())
        #expect(reparsed.blocks.map(\.source) == moved.blocks.map(\.source))
        #expect(reparsed.serialized() == moved.serialized())
    }

    @Test("Cross-owner task drop updates owner and order in one document edit")
    func crossOwnerTaskDropUpdatesOwnerAndOrder() throws {
        let source = """
        - [ ] Draft release note @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)
        - [ ] Check dictionary import @owner(jordan-vale) @due(2025-10-10) [09:12](#t=552)
        """
        let document = NotesBlockDocument.parse(source)
        let first = try #require(document.taskItems().first)
        let dropped = NotesBlockInteractions.crossOwnerTaskDrop(
            in: document,
            taskID: first.blockID,
            targetOwnerSlug: "jordan-vale",
            insertionIndex: 1
        )
        #expect(dropped.serialized() == """
        - [ ] Check dictionary import @owner(jordan-vale) @due(2025-10-10) [09:12](#t=552)
        - [ ] Draft release note @owner(jordan-vale) @due(2025-10-09) [08:41](#t=521)
        """)
        let tasks = dropped.taskItems()
        #expect(tasks.map(\.ownerSlug) == ["jordan-vale", "jordan-vale"])
        #expect(tasks[1].dueDate == "2025-10-09")
        #expect(tasks[1].timestamp?.seconds == 521)
        #expect(tasks[1].text == "Draft release note")

        let groups = dropped.ownerGroups(people: ["Avery Quinn", "Jordan Vale"])
        #expect(groups.map(\.displayName) == ["Jordan Vale"])
        #expect(groups.first?.progress == NotesTaskProgress(completed: 0, total: 2))
    }

    @Test("Task chips edit owner, due and checkbox metadata and keep timestamp")
    func taskChipsEditMetadata() throws {
        let source = "- [ ] Draft release note @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)\n"
        let document = NotesBlockDocument.parse(source)
        let task = try #require(document.taskItems().first)

        let checked = NotesBlockInteractions.togglingTask(in: document, blockID: task.blockID)
        #expect(checked.serialized() == "- [x] Draft release note @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)\n")

        let moved = NotesBlockInteractions.settingOwner(in: checked, blockID: task.blockID, ownerSlug: "jordan-vale")
        #expect(moved.serialized() == "- [x] Draft release note @owner(jordan-vale) @due(2025-10-09) [08:41](#t=521)\n")

        let due = NotesBlockInteractions.settingDueDate(in: moved, blockID: task.blockID, dueDate: "2025-10-10")
        #expect(due.serialized() == "- [x] Draft release note @owner(jordan-vale) @due(2025-10-10) [08:41](#t=521)\n")

        let invalid = NotesBlockInteractions.settingDueDate(in: due, blockID: task.blockID, dueDate: "10/10/2025")
        #expect(invalid.serialized() == due.serialized())
    }

    @Test("Keyboard Move to targets every position and owner group")
    func keyboardMoveToMovesBlock() throws {
        let source = """
        ## Action items
        - [ ] Draft release note @owner(avery-quinn)
        - [ ] Check dictionary import @owner(jordan-vale)
        """
        let document = NotesBlockDocument.parse(source)
        let task = try #require(document.taskItems().first)
        let targets = NotesBlockInteractions.moveTargets(in: document, blockID: task.blockID, people: ["Avery Quinn", "Jordan Vale"])
        #expect(targets.contains { $0.title == "Position 3" })
        let target = try #require(targets.first { $0.title == "Assign to Jordan Vale" })
        let moved = NotesBlockInteractions.moveTo(in: document, blockID: task.blockID, target: target)
        #expect(moved.taskItems().map(\.ownerSlug) == ["jordan-vale", "jordan-vale"])
        #expect(moved.serialized().contains("- [ ] Draft release note @owner(jordan-vale)"))
    }

    @Test("Duplicate and delete keep block separators readable")
    func duplicateAndDeleteKeepGaps() throws {
        let document = NotesBlockDocument.parse(threeParagraphs)
        let duplicated = NotesBlockInteractions.duplicateBlock(in: document, blockID: document.blocks[0].id)
        #expect(duplicated.blocks.count == 4)
        #expect(duplicated.blocks[0].id != duplicated.blocks[1].id)
        #expect(duplicated.blocks[0].source == duplicated.blocks[1].source)
        #expect(duplicated.serialized() == "Alpha.\n\nAlpha.\n\nBeta.\n\nGamma.\n")

        let deleted = NotesBlockInteractions.deleteBlock(in: duplicated, blockID: duplicated.blocks[2].id)
        #expect(deleted.blocks.map(\.source) == ["Alpha.\n", "Alpha.\n", "Gamma.\n"])
        #expect(deleted.serialized() == "Alpha.\n\nAlpha.\n\nGamma.\n")
    }

    @Test("Owner groups follow meeting people, then first-seen task order")
    func ownerGroupsDeriveFromTasks() {
        let source = """
        - [ ] Triage the inbox
        - [ ] Book the room @owner(jordan-vale)
        - [x] Draft notes @owner(avery-quinn)
        - [ ] External follow-up @owner(casey-moreno)
        """
        let document = NotesBlockDocument.parse(source)
        let tasks = document.taskItems()
        #expect(tasks.count == 4)
        #expect(document.taskProgress() == NotesTaskProgress(completed: 1, total: 4))
        #expect(document.taskProgress().label == "1 of 4 complete")

        let groups = document.ownerGroups(people: ["Avery Quinn", "Jordan Vale", "Sam Ortega"])
        #expect(groups.map(\.displayName) == ["Avery Quinn", "Jordan Vale", "Unassigned", "Casey Moreno"])
        #expect(groups[0].progress == NotesTaskProgress(completed: 1, total: 1))
        #expect(groups[1].progress == NotesTaskProgress(completed: 0, total: 1))
        #expect(groups[2].slug == nil)
        #expect(NotesTaskMetadata.slug(for: "Avery Quinn") == "avery-quinn")
        #expect(NotesTaskMetadata.slug(for: "  Sam  Ortega-Smith ") == "sam-ortega-smith")
    }

    @Test("Timestamp links parse and format seek destinations")
    func timestampLinksParseSeekDestinations() throws {
        #expect(NotesTimestampLink.format(seconds: 521) == "08:41")
        let link = try #require(NotesTimestampLink.parse(label: "08:41", destination: "#t=521"))
        #expect(link.seconds == 521)
        #expect(link.markdown == "[08:41](#t=521)")
        #expect(NotesTimestampLink.parse(label: "08:41", destination: "https://example.com") == nil)
        #expect(NotesTimestampLink.parse(label: "8m", destination: "#t=521") == nil)
    }

    @Test("Block anchors are stable and unique")
    func blockAnchorsAreStableAndUnique() throws {
        let document = NotesBlockDocument.parse("First paragraph.\n\nSecond paragraph.\n")
        let first = NotesBlockInteractions.addingBlockAnchor(in: document, blockID: document.blocks[0].id)
        #expect(first.anchorID == "b1")
        #expect(first.document.serialized().hasPrefix("<a id=\"b1\"></a>First paragraph."))
        let second = NotesBlockInteractions.addingBlockAnchor(in: first.document, blockID: first.document.blocks[1].id)
        #expect(second.anchorID == "b2")
        #expect(NotesBlockInteractions.existingAnchorIDs(in: second.document) == ["b1", "b2"])
        #expect(NotesBlockDocument.parse(second.document.serialized()).serialized() == second.document.serialized())
    }

    @Test("Reduce Motion snaps every editor transition without changing behaviour")
    func reduceMotionSnapsMotion() {
        #expect(NotesBlockMotion.revealDuration(reduceMotion: true) == 0)
        #expect(NotesBlockMotion.panelDuration(reduceMotion: true) == 0)
        #expect(NotesBlockMotion.reorderDuration(reduceMotion: true) == 0)
        #expect(NotesBlockMotion.dragTilt(reduceMotion: true) == 0)
        #expect(NotesBlockMotion.dropIndicatorHeight(reduceMotion: true) > 0)
        #expect(NotesBlockMotion.revealDuration(reduceMotion: false) > 0)
        #expect(NotesBlockMotion.dragTilt(reduceMotion: false) == 1)
        #expect(NotesBlockMotion.dropIndicatorHeight(reduceMotion: false) == 2)
    }
}
