// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Folder Sections
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// One folder list for every folder picker: the Command-K folder pages, the meeting pill and
// the row button all read these sections, so Unfiled, the folder paths and New folder… agree.
// MARK: - 1. IMPORTS
import Foundation
import TranscriberCore

// MARK: - 2. FOLDER SECTIONS
enum TranscriberFolderSections {
    /// Unfiled, a separator, the folders in tree order as paths, a separator, then New folder…
    /// A click on the current folder does nothing.
    static func sections(idPrefix: String, folders: [MeetingFolder], selected: Int64?,
                         includesUnfiled: Bool = true,
                         onPick: @escaping (Int64?, String) -> Void,
                         onNewFolder: (() -> Void)? = nil) -> [TranscriberActionSection] {
        func pick(_ id: Int64?, _ name: String) {
            guard id != selected else { return }
            onPick(id, name)
        }
        var sections: [TranscriberActionSection] = []
        if includesUnfiled {
            sections.append(TranscriberActionSection(id: idPrefix + "-unfiled", actions: [
                TranscriberAction(id: "folder-none", title: "Unfiled", symbol: "tray",
                             mark: selected == nil ? .on : .off) { pick(nil, "Unfiled") },
            ], kind: .radio))
        }
        let folderRows = folders.map { folder in
            let path = MeetingsListLogic.folderPath(folder.id, folders: folders) ?? folder.name
            return TranscriberAction(id: "folder-\(folder.id)", title: path, symbol: "folder",
                                mark: selected == folder.id ? .on : .off) { pick(folder.id, folder.name) }
        }
        sections.append(TranscriberActionSection(id: idPrefix + "-folders", actions: folderRows, kind: .radio))
        if let onNewFolder {
            sections.append(TranscriberActionSection(id: idPrefix + "-create", actions: [
                TranscriberAction(id: "folder-new", title: "New folder…", symbol: "folder.badge.plus", perform: onNewFolder),
            ]))
        }
        return sections
    }
}
