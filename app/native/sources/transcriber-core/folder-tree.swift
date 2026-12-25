// ───────────────────────────────────────────────────────────────
// MODULE: Folder Tree
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

/// The depth-first folder order the sidebar and the command line share. A folder missing
/// from the saved order stands last by id, and a broken tree never hides a row.
public enum FolderTree {
    public static func ordered(_ folders: [MeetingFolder], order: [Int64]) -> [MeetingFolder] {
        let orderedFolders = folders.sorted { a, b in
            let ai = order.firstIndex(of: a.id) ?? Int.max
            let bi = order.firstIndex(of: b.id) ?? Int.max
            if ai != bi { return ai < bi }
            return a.id < b.id
        }
        var childrenMap: [Int64?: [MeetingFolder]] = [:]
        for folder in folders {
            childrenMap[folder.parentID, default: []].append(folder)
        }
        for key in childrenMap.keys {
            childrenMap[key]?.sort { a, b in
                let ai = order.firstIndex(of: a.id) ?? Int.max
                let bi = order.firstIndex(of: b.id) ?? Int.max
                if ai != bi { return ai < bi }
                return a.id < b.id
            }
        }
        var result: [MeetingFolder] = []
        var visited: Set<Int64> = []
        func visit(_ parentID: Int64?) {
            for folder in childrenMap[parentID] ?? [] {
                guard visited.insert(folder.id).inserted else { continue }
                result.append(folder)
                visit(folder.id)
            }
        }
        visit(nil)
        for folder in orderedFolders where !visited.contains(folder.id) {
            visited.insert(folder.id)
            result.append(folder)
            visit(folder.id)
        }
        return result
    }

    /// Moves a folder and its descendants before or after a sibling's whole branch.
    public static func moving(
        _ id: Int64,
        over target: Int64,
        in folders: [MeetingFolder],
        after: Bool
    ) -> [Int64]? {
        guard id != target,
              let source = branch(id, in: folders),
              let destination = branch(target, in: folders),
              folders[source.lowerBound].parentID == folders[destination.lowerBound].parentID
        else { return nil }
        var ids = folders.map(\.id)
        let group = Array(ids[source])
        ids.removeSubrange(source)
        let adjustment = source.lowerBound < destination.lowerBound ? source.count : 0
        let targetStart = destination.lowerBound - adjustment
        let targetEnd = destination.upperBound - adjustment
        ids.insert(contentsOf: group, at: after ? targetEnd : targetStart)
        return ids
    }

    private static func branch(_ id: Int64, in folders: [MeetingFolder]) -> Range<Int>? {
        guard let start = folders.firstIndex(where: { $0.id == id }) else { return nil }
        var members: Set<Int64> = [id]
        var end = start + 1
        while end < folders.count, let parent = folders[end].parentID, members.contains(parent) {
            members.insert(folders[end].id)
            end += 1
        }
        return start..<end
    }
}
