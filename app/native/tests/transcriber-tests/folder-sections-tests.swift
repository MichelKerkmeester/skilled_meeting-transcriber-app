// ───────────────────────────────────────────────────────────────
// MODULE: Folder Sections Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import TranscriberCore
import Testing
import UniformTypeIdentifiers
@testable import TranscriberApp

@Suite("Folder sections")
struct FolderSectionsTests {
    private func folder(_ id: Int64, _ name: String, parent: Int64? = nil) -> MeetingFolder {
        MeetingFolder(id: id, name: name, parentID: parent, createdAt: "2026-01-01T00:00:00Z")
    }

    private func folders() -> [MeetingFolder] {
        [folder(1, "Clients"), folder(2, "Acme", parent: 1), folder(3, "Personal")]
    }

    @Test("Every folder picker lists Unfiled apart, the folders in tree order as paths, then New folder…")
    func sectionsOrder() {
        var picked: [(Int64?, String)] = []
        var created = 0
        let sections = TranscriberFolderSections.sections(idPrefix: "test", folders: folders(), selected: 2,
                                                      onPick: { picked.append(($0, $1)) }, onNewFolder: { created += 1 })
        #expect(sections.map(\.id) == ["test-unfiled", "test-folders", "test-create"])
        #expect(sections[0].actions.map(\.title) == ["Unfiled"])
        #expect(sections[1].actions.map(\.title) == ["Clients", "Clients / Acme", "Personal"])
        #expect(sections[1].actions.map { $0.mark == .on } == [false, true, false])
        #expect(sections[2].actions.map(\.title) == ["New folder…"])
        #expect(sections.map(\.kind) == [.radio, .radio, .plain])
        sections[0].actions[0].perform()
        sections[1].actions[0].perform()
        sections[1].actions[2].perform()
        sections[2].actions[0].perform()
        #expect(picked.count == 3)
        #expect(picked[0].0 == nil && picked[0].1 == "Unfiled")
        #expect(picked[1].0 == 1 && picked[1].1 == "Clients")
        #expect(picked[2].0 == 3 && picked[2].1 == "Personal")
        #expect(created == 1)
    }

    @Test("A click on the current folder does nothing, and omitting Unfiled or New folder drops those rows")
    func currentFolderDoesNothing() {
        var picked: [(Int64?, String)] = []
        let sections = TranscriberFolderSections.sections(idPrefix: "test", folders: folders(), selected: 1,
                                                      includesUnfiled: false, onPick: { picked.append(($0, $1)) },
                                                      onNewFolder: nil)
        #expect(sections.map(\.id) == ["test-folders"])
        sections[0].actions[0].perform()
        #expect(picked.isEmpty)
        // The chosen folder is marked, and clicking another folder reports it once.
        #expect(sections[0].actions.map { $0.mark == .on } == [true, false, false])
        sections[0].actions[2].perform()
        #expect(picked.count == 1 && picked[0].0 == 3)
    }

    @Test("Move omits the current location and preserves ancestry for duplicate leaves")
    func moveDestinations() {
        let tree = folders() + [folder(4, "Acme", parent: 3)]
        let sections = TranscriberFolderSections.sections(idPrefix: "move", folders: tree, selected: 2,
                                                          omittingCurrent: true, onPick: { _, _ in })
        #expect(sections.flatMap(\.actions).map(\.title) == ["Unfiled", "Clients", "Personal", "Personal / Acme"])
        let unfiled = TranscriberFolderSections.sections(idPrefix: "move", folders: tree, selected: nil,
                                                         omittingCurrent: true, onPick: { _, _ in })
        #expect(!unfiled.flatMap(\.actions).contains { $0.id == "folder-none" })
    }

    @Test("Reordering keeps both subtrees intact and rejects unrelated levels, self and stale targets")
    func siblingOrder() {
        let tree = folders() + [folder(4, "Design", parent: 3), folder(5, "Drafts", parent: 4)]
        #expect(FolderOrder.moved(1, over: 3, in: tree) == [3, 4, 5, 1, 2])
        #expect(FolderOrder.moved(3, over: 1, in: tree) == [3, 4, 5, 1, 2])
        for target: Int64 in [1, 2, 4, 5, 999] {
            #expect(FolderOrder.moved(1, over: target, in: tree) == nil)
        }
    }

    @Test("The drag hint names the destination, the blocked level and the insertion side")
    func dragFeedbackCopy() {
        let tree = folders() + [folder(4, "Design", parent: 3), folder(5, "Drafts", parent: 4)]
        #expect(FolderDragFeedback.hint(source: .meeting(7, from: nil), target: 3, folders: tree) == "Move to Personal")
        #expect(FolderDragFeedback.hint(source: .meeting(7, from: 3), target: 3, folders: tree) == "Already in this folder")
        #expect(FolderDragFeedback.hint(source: .folder(3), target: 1, folders: tree) == "Place before Clients")
        #expect(FolderDragFeedback.hint(source: .folder(1), target: 3, folders: tree) == "Place after Personal")
        #expect(FolderDragFeedback.hint(source: .folder(2), target: 3, folders: tree)
            == "Only folders at the same level can swap places")
        #expect(FolderDragFeedback.hint(source: .folder(3), target: 3, folders: tree) == nil)
        #expect(FolderDragFeedback.hint(source: .folder(3), target: 999, folders: tree) == nil)
        #expect(FolderDragFeedback.hint(source: nil, target: 3, folders: tree) == nil)
        #expect(FolderDragFeedback.hint(source: .meeting(7, from: nil), target: nil, folders: tree) == nil)
    }

    @Test("The drag chip names what is dragged and nothing once it is gone")
    func dragChipTitle() {
        #expect(FolderDragFeedback.title(source: .folder(3), folders: folders(), meetings: []) == "Personal")
        #expect(FolderDragFeedback.title(source: .folder(999), folders: folders(), meetings: []) == nil)
        #expect(FolderDragFeedback.title(source: .meeting(7, from: nil), folders: folders(), meetings: []) == nil)
        #expect(FolderDragFeedback.title(source: nil, folders: folders(), meetings: []) == nil)
    }

    @Test("Moving the selected meeting out of a list selects the row that takes its place")
    func selectionFollowsMove() {
        let before: [FolderBrowserItem] = [.folder(1), .meeting(5), .meeting(6), .meeting(7)]
        #expect(FolderBrowserLogic.selectionAfterMove(5, stored: .meeting(5), from: before,
                                                      to: [.folder(1), .meeting(6), .meeting(7)]) == .meeting(6))
        #expect(FolderBrowserLogic.selectionAfterMove(7, stored: .meeting(7), from: before,
                                                      to: [.folder(1), .meeting(5), .meeting(6)]) == .meeting(6))
        #expect(FolderBrowserLogic.selectionAfterMove(6, stored: .meeting(5), from: before,
                                                      to: [.folder(1), .meeting(5), .meeting(7)]) == nil)
        #expect(FolderBrowserLogic.selectionAfterMove(nil, stored: .meeting(5), from: before, to: [.meeting(6)]) == nil)
        #expect(FolderBrowserLogic.selectionAfterMove(5, stored: .meeting(5), from: before, to: []) == nil)
    }

    @Test("A drag session holds its source and target until it clears")
    @MainActor
    func dragSessionLifecycle() {
        let session = FolderDragSession()
        #expect(session.source == nil && session.target == nil)
        let provider = session.begin(.meeting(7, from: 2))
        #expect(session.source == .meeting(7, from: 2))
        session.target = 3
        #expect(session.target == 3)
        session.clear()
        #expect(session.source == nil && session.target == nil)
        #expect(provider.hasItemConformingToTypeIdentifier(FolderDragSession.type.identifier))
    }

    @Test("every type a drag declares is exported by the app bundle and no drop target names a bare string")
    func dragTypesAreDeclared() throws {
        let native = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let script = try String(contentsOf: native.deletingLastPathComponent().appendingPathComponent("scripts/build_native_app.sh"), encoding: .utf8)
        let exported = #/exportedAs: "([^"]+)"/#
        let bare = #/onDrop\(of: \["([^"]+)"/#
        var types: Set<String> = []
        for (file, text) in try NativeDropdownGuardTests.sources() {
            types.formUnion(text.matches(of: exported).map { String($0.1) })
            for match in text.matches(of: bare) {
                #expect(UTType(String(match.1)) != nil, "\(file) drops an unknown type \(match.1)")
            }
        }
        #expect(types.contains(FolderDragSession.type.identifier))
        for type in types { #expect(script.contains("<string>\(type)</string>"), "\(type) is not exported") }
    }

    @Test("Undo restores the original folder and sibling order in the fixture store")
    @MainActor
    func undoFiling() throws {
        let fixture = try Fixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.support) }
        let controller = fixture.controller
        let state = fixture.appState
        let id = fixture.openMeetingID
        let original = try #require(try fixture.store.meeting(id: id))
        let destination = try fixture.store.createFolder(name: "Destination")
        controller.moveMeeting(id: id, toFolder: destination)
        #expect(try fixture.store.meeting(id: id)?.folderID == destination)
        let undo = try #require(state.filingNotice)
        #expect(!undo.failed)
        undo.perform()
        #expect(try fixture.store.meeting(id: id)?.folderID == original.folderID)
        let order = state.folders.map(\.id)
        let first = try #require(order.first)
        let moved = try #require(FolderOrder.moved(destination, over: first, in: state.folders))
        controller.reorderFolders(ids: moved, moved: destination)
        #expect(state.folders.map(\.id) == moved)
        let restore = try #require(state.filingNotice)
        restore.perform()
        #expect(state.folders.map(\.id) == order)
    }
}
