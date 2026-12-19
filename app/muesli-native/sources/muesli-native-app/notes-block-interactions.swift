// ───────────────────────────────────────────────────────────────
// MODULE: Notes Block Interactions
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

/// Pure document edits behind drag, Move to, checkbox toggles and block links. Each function
/// returns a whole new document so the view layer registers one undo step per user action.
enum NotesBlockInteractions {

    // MARK: - 1. MOVE AND DRAG

    /// Moves a block to a final index in the block array. Gaps stay at their positions so the
    /// document keeps the separator rhythm it had before the drag.
    static func movingBlock(in document: NotesBlockDocument, blockID: UUID, toIndex target: Int) -> NotesBlockDocument {
        guard let sourceIndex = document.blockIndex(id: blockID) else { return document }
        var blocks = document.blocks
        let block = blocks.remove(at: sourceIndex)
        let clamped = max(0, min(target, blocks.count))
        blocks.insert(block, at: clamped)
        normalizeTerminators(of: &blocks, lineEnding: document.lineEnding, finalTerminator: document.blocks.last?.trailingTerminator ?? "")
        return NotesBlockDocument(
            blocks: blocks,
            prefix: document.prefix,
            gaps: document.gaps,
            suffix: document.suffix,
            lineEnding: document.lineEnding
        )
    }

    static func movingBlock(in document: NotesBlockDocument, from source: Int, to target: Int) -> NotesBlockDocument {
        guard document.blocks.indices.contains(source) else { return document }
        return movingBlock(in: document, blockID: document.blocks[source].id, toIndex: target)
    }

    /// Drops a task into another owner group. The owner change and the position change belong to
    /// one returned document so the editor records one undo step. Due date and timestamp stay
    /// untouched unless the caller edits the metadata explicitly.
    static func crossOwnerTaskDrop(
        in document: NotesBlockDocument,
        taskID: UUID,
        targetOwnerSlug: String?,
        insertionIndex: Int
    ) -> NotesBlockDocument {
        guard let index = document.blockIndex(id: taskID),
              case .task = document.blocks[index].kind,
              var metadata = document.blocks[index].task else { return document }
        var updated = document
        if metadata.ownerSlug != targetOwnerSlug {
            metadata.ownerSlug = targetOwnerSlug
            updated.blocks[index].task = metadata
            updated.blocks[index].isDirty = true
        }
        return movingBlock(in: updated, blockID: taskID, toIndex: insertionIndex)
    }

    /// The keyboard alternative to dragging a block: every block boundary plus each owner group
    /// boundary is a named target.
    struct MoveTarget: Equatable, Sendable {
        let title: String
        let index: Int
        let ownerSlug: String?
    }

    static func moveTargets(in document: NotesBlockDocument, blockID: UUID, people: [String]) -> [MoveTarget] {
        guard document.blockIndex(id: blockID) != nil else { return [] }
        var targets: [MoveTarget] = []
        for index in 0..<document.blocks.count {
            targets.append(MoveTarget(title: "Position \(index + 1)", index: index, ownerSlug: nil))
        }
        for group in document.ownerGroups(people: people) {
            let index = group.tasks.first?.index ?? document.blocks.count - 1
            targets.append(MoveTarget(title: "Assign to \(group.displayName)", index: index, ownerSlug: group.slug))
        }
        return targets
    }

    static func moveTo(in document: NotesBlockDocument, blockID: UUID, target: MoveTarget) -> NotesBlockDocument {
        guard let index = document.blockIndex(id: blockID), case .task = document.blocks[index].kind, let owner = target.ownerSlug else {
            return movingBlock(in: document, blockID: blockID, toIndex: target.index)
        }
        return crossOwnerTaskDrop(in: document, taskID: blockID, targetOwnerSlug: owner, insertionIndex: target.index)
    }

    /// Keeps line separation intact after a block changes position. A block that used to be last
    /// may have had no trailing line ending, and the new last block must match the document's
    /// original final newline state.
    private static func normalizeTerminators(of blocks: inout [NotesBlock], lineEnding: String, finalTerminator: String) {
        guard !blocks.isEmpty else { return }
        for index in blocks.indices {
            let shouldTerminate = index < blocks.count - 1 || !finalTerminator.isEmpty
            if shouldTerminate {
                if blocks[index].trailingTerminator.isEmpty {
                    blocks[index].trailingTerminator = index == blocks.count - 1 ? finalTerminator : lineEnding
                    blocks[index].source += blocks[index].trailingTerminator
                }
            } else if !blocks[index].trailingTerminator.isEmpty {
                let old = blocks[index].trailingTerminator
                blocks[index].trailingTerminator = ""
                if blocks[index].source.hasSuffix(old) {
                    blocks[index].source.removeLast(old.count)
                }
            }
        }
    }

    // MARK: - 2. TASK EDITS

    static func togglingTask(in document: NotesBlockDocument, blockID: UUID) -> NotesBlockDocument {
        guard let index = document.blockIndex(id: blockID),
              case .task = document.blocks[index].kind,
              var metadata = document.blocks[index].task else { return document }
        metadata.isChecked.toggle()
        var updated = document
        updated.blocks[index].task = metadata
        updated.blocks[index].isDirty = true
        return updated
    }

    static func settingOwner(in document: NotesBlockDocument, blockID: UUID, ownerSlug: String?) -> NotesBlockDocument {
        guard let index = document.blockIndex(id: blockID), var metadata = document.blocks[index].task else { return document }
        guard metadata.ownerSlug != ownerSlug else { return document }
        metadata.ownerSlug = ownerSlug
        var updated = document
        updated.blocks[index].task = metadata
        updated.blocks[index].isDirty = true
        return updated
    }

    static func settingDueDate(in document: NotesBlockDocument, blockID: UUID, dueDate: String?) -> NotesBlockDocument {
        guard let index = document.blockIndex(id: blockID), var metadata = document.blocks[index].task else { return document }
        if let dueDate, !NotesTaskMetadata.isValidDueDate(dueDate) { return document }
        guard metadata.dueDate != dueDate else { return document }
        metadata.dueDate = dueDate
        var updated = document
        updated.blocks[index].task = metadata
        updated.blocks[index].isDirty = true
        return updated
    }

    // MARK: - 3. BLOCK LIFECYCLE

    static func duplicateBlock(in document: NotesBlockDocument, blockID: UUID) -> NotesBlockDocument {
        guard let index = document.blockIndex(id: blockID) else { return document }
        var blocks = document.blocks
        var gaps = document.gaps
        var copy = blocks[index]
        copy = NotesBlock(
            id: UUID(),
            kind: copy.kind,
            source: copy.source,
            trailingTerminator: copy.trailingTerminator,
            text: copy.text,
            inline: copy.inline,
            task: copy.task,
            listMarker: copy.listMarker,
            calloutKind: copy.calloutKind,
            code: copy.code,
            toggle: copy.toggle,
            isDirty: copy.isDirty
        )
        blocks.insert(copy, at: index + 1)
        let separator: String
        if index < gaps.count {
            separator = gaps[index]
        } else {
            separator = document.gaps.last ?? document.lineEnding
        }
        if index < gaps.count {
            gaps.insert(separator, at: index)
        } else {
            gaps.append(separator)
        }
        normalizeTerminators(of: &blocks, lineEnding: document.lineEnding, finalTerminator: document.blocks.last?.trailingTerminator ?? "")
        return NotesBlockDocument(
            blocks: blocks,
            prefix: document.prefix,
            gaps: gaps,
            suffix: document.suffix,
            lineEnding: document.lineEnding
        )
    }

    static func deleteBlock(in document: NotesBlockDocument, blockID: UUID) -> NotesBlockDocument {
        guard let index = document.blockIndex(id: blockID) else { return document }
        var blocks = document.blocks
        var gaps = document.gaps
        blocks.remove(at: index)
        if !gaps.isEmpty {
            gaps.remove(at: min(index, gaps.count - 1))
        }
        normalizeTerminators(of: &blocks, lineEnding: document.lineEnding, finalTerminator: document.blocks.last?.trailingTerminator ?? "")
        return NotesBlockDocument(
            blocks: blocks,
            prefix: document.prefix,
            gaps: gaps,
            suffix: document.suffix,
            lineEnding: document.lineEnding
        )
    }

    /// Prepends the proposed stable block anchor to a text block and returns the anchor id so a
    /// local copy-link command can show feedback without touching a network.
    static func addingBlockAnchor(in document: NotesBlockDocument, blockID: UUID) -> (document: NotesBlockDocument, anchorID: String) {
        guard let index = document.blockIndex(id: blockID), document.blocks[index].kind.isModeled else {
            return (document, existingAnchorIDs(in: document).max() ?? "b0")
        }
        let next = (existingAnchorIDs(in: document).compactMap { Int($0.dropFirst()) }.max() ?? 0) + 1
        let anchor = "b\(next)"
        let block = document.blocks[index]
        if block.inline?.anchors.contains(where: { $0.id == anchor }) == true {
            return (document, anchor)
        }
        var updated = document
        let prefix = "<a id=\"\(anchor)\"></a>"
        if block.kind == .task || block.kind == .quote || block.kind == .callout || block.kind == .codeBlock || block.kind == .toggle || block.kind == .divider {
            var newBlock = block
            newBlock.source = prefix + newBlock.source
            newBlock.isDirty = false
            updated.blocks[index] = newBlock
        } else {
            let newText = prefix + block.text
            updated.blocks[index].text = newText
            updated.blocks[index].inline = NotesInlineParser.parse(newText)
            updated.blocks[index].isDirty = true
        }
        return (updated, anchor)
    }

    static func existingAnchorIDs(in document: NotesBlockDocument) -> [String] {
        var ids: [String] = []
        let pattern = try? NSRegularExpression(pattern: #"<a id="([A-Za-z0-9_-]+)"></a>"#)
        for block in document.blocks {
            guard let pattern else { continue }
            let effective = block.serializedSource(lineEnding: document.lineEnding)
            let range = NSRange(location: 0, length: (effective as NSString).length)
            for match in pattern.matches(in: effective, options: [], range: range) where match.numberOfRanges > 1 {
                ids.append((effective as NSString).substring(with: match.range(at: 1)))
            }
        }
        return ids
    }
}

// MARK: - 4. MOTION

/// Motion values for the editor overlays. Reduce Motion snaps every transition while keeping the
/// same state changes, so behaviour never depends on the animation setting.
enum NotesBlockMotion {
    static let revealSeconds: TimeInterval = 0.15
    static let panelSeconds: TimeInterval = 0.12
    static let reorderSeconds: TimeInterval = 0.2
    static let dragPreviewTiltDegrees: Double = 1

    static func revealDuration(reduceMotion: Bool) -> TimeInterval {
        reduceMotion ? 0 : revealSeconds
    }

    static func panelDuration(reduceMotion: Bool) -> TimeInterval {
        reduceMotion ? 0 : panelSeconds
    }

    static func reorderDuration(reduceMotion: Bool) -> TimeInterval {
        reduceMotion ? 0 : reorderSeconds
    }

    static func dragTilt(reduceMotion: Bool) -> Double {
        reduceMotion ? 0 : dragPreviewTiltDegrees
    }

    static func dropIndicatorHeight(reduceMotion: Bool) -> Double {
        reduceMotion ? 1 : 2
    }
}
