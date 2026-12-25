// ───────────────────────────────────────────────────────────────
// MODULE: Drag Hand Cursor Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import TranscriberApp

@MainActor
@Suite("Drag hand cursor", .serialized)
struct DragHandCursorTests {
    @Test("hover and drag write only changed pointer states")
    func pointerStatesCoalesce() {
        var writes: [DragHandCursorPointer] = []
        let owner = DragHandCursorOwner(setPointer: { writes.append($0) })
        #expect(writes.isEmpty)

        owner.setHovered(true, for: "grip")
        owner.setHovered(true, for: "grip")
        #expect(writes == [.openHand])

        owner.setDragging(true, for: "grip")
        owner.setDragging(true, for: "grip")
        #expect(writes == [.openHand, .closedHand])

        owner.setDragging(false, for: "grip")
        #expect(writes == [.openHand, .closedHand, .arrow])
    }

    @Test("cursor updates can reassert the open and held hands after AppKit changes them")
    func handsCanBeReasserted() {
        var writes: [DragHandCursorPointer] = []
        let owner = DragHandCursorOwner(setPointer: { writes.append($0) })
        owner.setHovered(true, for: "grip")
        writes.removeAll()
        owner.reassert(identifier: "grip")
        #expect(writes == [.openHand])

        owner.setDragging(true, for: "grip")
        writes.removeAll()
        owner.reassert(identifier: "grip")
        #expect(writes == [.closedHand])
    }

    @Test("drop and cancel restore the arrow")
    func dropAndCancelRestoreArrow() {
        var dropWrites: [DragHandCursorPointer] = []
        let drop = DragHandCursorOwner(setPointer: { dropWrites.append($0) })
        drop.setHovered(true, for: "grip")
        drop.setDragging(true, for: "grip")
        drop.setDragging(false, for: "grip")
        #expect(dropWrites.last == .arrow)

        var cancelWrites: [DragHandCursorPointer] = []
        let cancel = DragHandCursorOwner(setPointer: { cancelWrites.append($0) })
        cancel.setHovered(true, for: "grip")
        cancel.setDragging(true, for: "grip")
        cancel.cancel(identifier: "grip")
        #expect(cancelWrites.last == .arrow)
    }

    @Test("a vanished view and a hidden handle restore the arrow")
    func disappearanceAndHidingRestoreArrow() {
        var removedWrites: [DragHandCursorPointer] = []
        let removed = DragHandCursorOwner(setPointer: { removedWrites.append($0) })
        removed.setHovered(true, for: "grip")
        removed.remove(identifier: "grip")
        #expect(removedWrites.last == .arrow)

        var hiddenWrites: [DragHandCursorPointer] = []
        let hidden = DragHandCursorOwner(setPointer: { hiddenWrites.append($0) })
        hidden.setHovered(true, for: "grip")
        hidden.setDragging(true, for: "grip")
        hidden.setVisible(false, for: "grip")
        #expect(hiddenWrites.last == .arrow)
    }

    @Test("a window without the keyboard cannot keep a hand")
    func lostKeyWindowRestoresArrow() {
        var writes: [DragHandCursorPointer] = []
        let owner = DragHandCursorOwner(setPointer: { writes.append($0) })
        owner.setHovered(true, for: "grip")
        owner.setDragging(true, for: "grip")
        owner.setWindowKey(false, for: "grip")

        #expect(writes.last == .arrow)
        #expect(owner.pointer(for: "grip") == .arrow)
    }

    @Test("one held handle cannot be stolen by another handle")
    func heldHandleKeepsOwnership() {
        var writes: [DragHandCursorPointer] = []
        let owner = DragHandCursorOwner(setPointer: { writes.append($0) })
        owner.setHovered(true, for: "first")
        owner.setDragging(true, for: "first")
        writes.removeAll()

        owner.setHovered(true, for: "second")
        owner.reassert(identifier: "second")
        owner.remove(identifier: "second")

        #expect(writes.isEmpty)
        #expect(owner.pointer(for: "first") == .closedHand)
        #expect(owner.pointer(for: "second") == .arrow)

        owner.cancel(identifier: "first")
        #expect(writes == [.arrow])
    }

    @Test("a system drag sets the hand at its boundaries and not on pointer events")
    func systemDragLeavesPointerEventsToTheSystem() {
        var writes: [DragHandCursorPointer] = []
        let owner = DragHandCursorOwner(setPointer: { writes.append($0) })
        owner.setHovered(true, for: "folder")
        owner.beginSystemDrag(identifier: "folder")
        #expect(writes == [.openHand, .closedHand])

        owner.setHovered(false, for: "folder")
        owner.reassert(identifier: "folder")
        #expect(writes == [.openHand, .closedHand])

        owner.endSystemDrag(identifier: "folder")
        #expect(writes == [.openHand, .closedHand, .arrow])
    }

    @Test("hiding a system drag handle releases its claim")
    func hiddenSystemDragHandleRestoresArrow() {
        var writes: [DragHandCursorPointer] = []
        let owner = DragHandCursorOwner(setPointer: { writes.append($0) })
        owner.setHovered(true, for: "folder")
        owner.beginSystemDrag(identifier: "folder")
        owner.setVisible(false, for: "folder")
        owner.endSystemDrag(identifier: "folder")

        #expect(writes == [.openHand, .closedHand, .arrow])
    }

    @Test("every requested surface uses the shared modifier and no cursor stack")
    func requestedSurfacesShareOneModifier() throws {
        let atom = try source("native/sources/native-app/design-system/atoms/drag-hand-cursor.swift")
        #expect(atom.contains("NSCursor.openHand"))
        #expect(atom.contains("NSCursor.closedHand"))
        #expect(!atom.contains("pointerStyle"))
        #expect(!atom.contains("NSCursor.push"))
        #expect(!atom.contains("NSCursor.pop"))
        #expect(!atom.contains("Timer"))

        let block = try source("native/sources/native-app/design-system/molecules/block-handle.swift")
        #expect(block.contains(".dragHandCursor(isDragging: $isGripDragging, isVisible: isVisible)"))
        #expect(block.components(separatedBy: ".dragHandCursor").count == 2)
        let insert = block.components(separatedBy: "private var gripButton").first ?? ""
        #expect(!insert.contains(".dragHandCursor"))

        let insights = try source("native/sources/native-app/insights-card-editing.swift")
        #expect(insights.contains("source: .grip"))
        #expect(insights.contains("source: .heading"))
        #expect(insights.contains("isDragging: gripDragging"))
        #expect(insights.contains("isDragging: headingDragging"))
        #expect(insights.components(separatedBy: ".dragHandCursor").count == 3)

        let sidebar = try source("native/sources/native-app/design-system/organisms/sidebar-view.swift")
        #expect(sidebar.contains(".dragHandCursor(identifier: cursorHandle)"))
        #expect(sidebar.contains("appState.folderDrag.begin(.folder(folder.id), cursorHandle: cursorHandle)"))
        #expect(sidebar.components(separatedBy: ".dragHandCursor").count == 2)
        let chip = sidebar.components(separatedBy: "struct FolderDragFeedbackOverlay").first ?? ""
        let chipBody = chip.components(separatedBy: "struct FolderDragChip").last ?? ""
        #expect(!chipBody.contains(".dragHandCursor"))

        let order = try source("native/sources/native-app/sidebar-order.swift")
        #expect(order.contains(".dragHandCursor(identifier: cursorHandle)"))
        #expect(order.contains("SidebarDragSession.begin(section: section, cursorHandle: cursorHandle)"))
        #expect(order.components(separatedBy: ".dragHandCursor").count == 2)
        let movableRow = order.components(separatedBy: "struct SidebarSectionDragSourceModifier").first ?? ""
        #expect(!movableRow.contains(".dragHandCursor"))
    }

    @Test("click first rows and control drags keep their existing pointer")
    func clickFirstRowsKeepTheArrow() throws {
        let paths = [
            "native/sources/native-app/meetings-row-shell.swift",
            "native/sources/native-app/meetings-view.swift",
            "native/sources/native-app/chat-skills-manager-view.swift",
            "native/sources/native-app/meeting-templates-view.swift",
            "native/sources/native-app/meeting-recording-player-view.swift",
            "native/sources/native-app/insights-view.swift",
            "native/sources/native-app/design-system/molecules/slider.swift",
            "native/sources/native-app/design-system/molecules/stepped-slider.swift"
        ]
        for path in paths {
            let text = try source(path)
            #expect(!text.contains(".dragHandCursor"), "\(path)")
        }
    }

    private func source(_ relativePath: String) throws -> String {
        let app = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        return try String(contentsOf: app.appendingPathComponent(relativePath), encoding: .utf8)
    }
}
