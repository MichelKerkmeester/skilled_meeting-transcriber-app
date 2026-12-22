// ───────────────────────────────────────────────────────────────
// MODULE: Folder Sections Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import TranscriberCore
import Testing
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
}
