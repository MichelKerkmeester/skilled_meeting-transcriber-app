// ───────────────────────────────────────────────────────────────
// MODULE: Notes Block Interactions
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

/// Pure document edits behind drag, Move to, checkbox toggles and block links. Each function
/// returns a whole new document so the view layer registers one undo step per user action.
struct NotesBlockInteractions {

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
        /// Whether the target assigns an owner, so an unassigned target clears the current owner.
        var changesOwner: Bool = false
    }

    static func moveTargets(in document: NotesBlockDocument, blockID: UUID, people: [String]) -> [MoveTarget] {
        guard document.blockIndex(id: blockID) != nil else { return [] }
        var targets: [MoveTarget] = []
        for index in 0..<document.blocks.count {
            targets.append(MoveTarget(title: "Position \(index + 1)", index: index, ownerSlug: nil))
        }
        for group in document.ownerGroups(people: people) {
            let index = group.tasks.first?.index ?? document.blocks.count - 1
            targets.append(MoveTarget(title: "Assign to \(group.displayName)", index: index,
                                      ownerSlug: group.slug, changesOwner: true))
        }
        return targets
    }

    static func moveTo(in document: NotesBlockDocument, blockID: UUID, target: MoveTarget) -> NotesBlockDocument {
        guard let index = document.blockIndex(id: blockID), case .task = document.blocks[index].kind,
              target.changesOwner else {
            return movingBlock(in: document, blockID: blockID, toIndex: target.index)
        }
        return crossOwnerTaskDrop(in: document, taskID: blockID, targetOwnerSlug: target.ownerSlug,
                                  insertionIndex: target.index)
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
        if block.kind == .divider {
            // A divider line has no content slot for inline markup, so the anchor sits in its own
            // paragraph directly above it and the divider keeps its line.
            let anchorBlock = NotesBlock(
                id: UUID(), kind: .paragraph, source: "", trailingTerminator: document.lineEnding,
                text: prefix, inline: NotesInlineParser.parse(prefix), task: nil, listMarker: nil,
                calloutKind: nil, code: nil, toggle: nil, isDirty: true
            )
            updated.blocks.insert(anchorBlock, at: index)
            updated.gaps.insert("", at: min(index, updated.gaps.count))
            return (updated, anchor)
        }
        if block.kind == .codeBlock, var payload = block.code {
            if payload.bodyLines.isEmpty {
                payload.bodyLines = [prefix]
            } else {
                payload.bodyLines[0] = prefix + payload.bodyLines[0]
            }
            updated.blocks[index].code = payload
            updated.blocks[index].text = payload.bodyLines.joined(separator: "\n")
            updated.blocks[index].isDirty = true
            return (updated, anchor)
        }
        if block.kind == .toggle, var payload = block.toggle {
            payload.body = prefix + payload.body
            updated.blocks[index].toggle = payload
            updated.blocks[index].isDirty = true
            return (updated, anchor)
        }
        let newText = prefix + block.text
        updated.blocks[index].text = newText
        updated.blocks[index].inline = NotesInlineParser.parse(newText)
        updated.blocks[index].isDirty = true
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


// MARK: - 5. CONVERSIONS, MARKS AND SLASH COMMANDS

enum NotesBlockTypeTarget: String, CaseIterable, Equatable, Sendable {
    case text
    case heading1
    case heading2
    case heading3
    case bulletedList
    case numberedList
    case todo
    case quote
    case callout
    case codeBlock
    case toggle
    case divider

    init?(toolbarType: NotesToolbarBlockType) {
        self.init(rawValue: toolbarType.rawValue)
    }

    var toolbarType: NotesToolbarBlockType {
        NotesToolbarBlockType(rawValue: rawValue) ?? .text
    }
}

enum NotesSlashCommand: Equatable, Sendable {
    case timestamp
    case actionItem
    case actionItemFor(String)
    case transcript
    case transcriptQuote(text: String, seconds: Int)
    case block(NotesToolbarBlockType)
}

extension NotesBlockInteractions {

    // MARK: Conversions

    /// Converts a block in place, keeping its text and inline marks in one document edit.
    static func convertingBlock(in document: NotesBlockDocument, blockID: UUID,
                                to target: NotesBlockTypeTarget) -> NotesBlockDocument {
        guard let index = document.blockIndex(id: blockID) else { return document }
        var updated = document
        let block = updated.blocks[index]
        let content = block.kind == .divider ? "" : (block.inline?.canonicalMarkdown ?? block.text)
        let plain = block.kind == .divider ? "" : (block.inline?.plainText ?? block.text)
        var converted = block
        converted.isDirty = true
        converted.task = nil
        converted.listMarker = nil
        converted.calloutKind = nil
        converted.code = nil
        converted.toggle = nil
        switch target {
        case .text:
            converted.kind = .paragraph
            converted.text = content
            converted.inline = block.inline ?? NotesInlineParser.parse(content)
        case .heading1, .heading2, .heading3:
            let level = target == .heading1 ? 1 : (target == .heading2 ? 2 : 3)
            converted.kind = .heading(level: level)
            converted.text = content
            converted.inline = block.inline ?? NotesInlineParser.parse(content)
        case .bulletedList:
            converted.kind = .bulletedList
            converted.text = content
            converted.inline = block.inline ?? NotesInlineParser.parse(content)
            converted.listMarker = .bullet("-")
        case .numberedList:
            converted.kind = .numberedList
            converted.text = content
            converted.inline = block.inline ?? NotesInlineParser.parse(content)
            converted.listMarker = .numbered(number: 1, delimiter: ".")
        case .todo:
            converted.kind = .task
            converted.text = content
            converted.inline = block.inline ?? NotesInlineParser.parse(content)
            converted.listMarker = .bullet("-")
            converted.task = block.task ?? NotesTaskMetadata()
        case .quote:
            converted.kind = .quote
            converted.text = content
            converted.inline = nil
        case .callout:
            converted.kind = .callout
            converted.text = content
            converted.calloutKind = "NOTE"
            converted.inline = nil
        case .codeBlock:
            converted.kind = .codeBlock
            converted.text = plain
            let lines = plain.components(separatedBy: "\n")
            converted.code = NotesCodePayload(fence: "```", info: "", bodyLines: lines, closingFenceLine: "```")
        case .toggle:
            converted.kind = .toggle
            converted.text = plain
            converted.toggle = NotesTogglePayload(summary: plain, body: "")
        case .divider:
            converted.kind = .divider
            converted.text = "---"
            converted.inline = nil
        }
        updated.blocks[index] = converted
        return updated
    }

    static func settingColor(in document: NotesBlockDocument, blockID: UUID, color: NotesTextColor?) -> NotesBlockDocument {
        guard let index = document.blockIndex(id: blockID), document.blocks[index].kind.isModeled else { return document }
        var updated = document
        var block = updated.blocks[index]
        var inline = block.inline ?? NotesInlineParser.parse(block.text)
        inline.runs = inline.runs.map { run in
            var changed = run
            changed.color = color?.rawValue
            return changed
        }
        inline.spans = inline.derivedSpans
        block.inline = inline
        block.isDirty = true
        updated.blocks[index] = block
        return updated
    }

    // MARK: Marks and links

    static func togglingMark(in document: NotesBlockDocument, blockID: UUID, range: NSRange,
                             mark: NotesInlineStyle) -> NotesBlockDocument {
        guard let index = document.blockIndex(id: blockID), document.blocks[index].kind.isModeled,
              range.length > 0 else { return document }
        var updated = document
        var block = updated.blocks[index]
        let parsed = block.inline ?? NotesInlineParser.parse(block.text)
        let whole = parsed.plainUTF16Length
        guard range.location >= 0, range.location + range.length <= whole else { return document }
        let runs = applying(styles: mark, to: range, in: parsed.runs)
        var inline = NotesInlineContent(runs: runs, spans: [], anchors: parsed.anchors)
        inline.spans = inline.derivedSpans
        let markdown = inline.canonicalMarkdown
        let reparsed = NotesInlineParser.parse(markdown)
        block.inline = reparsed
        block.text = markdown
        block.isDirty = true
        updated.blocks[index] = block
        return updated
    }

    private static func applying(styles mark: NotesInlineStyle, to range: NSRange,
                                 in runs: [NotesInlineRun]) -> [NotesInlineRun] {
        let selectionEnd = range.location + range.length
        var result: [NotesInlineRun] = []
        var cursor = 0
        for run in runs {
            let length = (run.text as NSString).length
            let runStart = cursor
            let runEnd = cursor + length
            cursor = runEnd
            let overlapStart = max(runStart, range.location)
            let overlapEnd = min(runEnd, selectionEnd)
            guard overlapStart < overlapEnd else {
                result.append(run)
                continue
            }
            let localStart = overlapStart - runStart
            let localEnd = overlapEnd - runStart
            let ns = run.text as NSString
            if localStart > 0 {
                var before = run
                before.text = ns.substring(with: NSRange(location: 0, length: localStart))
                result.append(before)
            }
            var middle = run
            middle.text = ns.substring(with: NSRange(location: localStart, length: localEnd - localStart))
            middle.styles = middle.styles.contains(mark) ? middle.styles.subtracting(mark) : middle.styles.union(mark)
            result.append(middle)
            if localEnd < length {
                var after = run
                after.text = ns.substring(with: NSRange(location: localEnd, length: length - localEnd))
                result.append(after)
            }
        }
        return mergedRuns(result)
    }

    private static func mergedRuns(_ runs: [NotesInlineRun]) -> [NotesInlineRun] {
        var result: [NotesInlineRun] = []
        for run in runs where !run.text.isEmpty {
            if let last = result.indices.last,
               result[last].styles == run.styles, result[last].link == run.link, result[last].color == run.color {
                result[last].text += run.text
            } else {
                result.append(run)
            }
        }
        return result
    }

    static func wrappingLink(in document: NotesBlockDocument, blockID: UUID, range: NSRange,
                             url: String) -> NotesBlockDocument {
        let trimmed = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, range.length > 0, let index = document.blockIndex(id: blockID), document.blocks[index].kind.isModeled else { return document }
        var updated = document
        var block = updated.blocks[index]
        let parsed = block.inline ?? NotesInlineParser.parse(block.text)
        let whole = parsed.plainUTF16Length
        guard range.location >= 0, range.location + range.length <= whole else { return document }
        let selectionEnd = range.location + range.length
        var result: [NotesInlineRun] = []
        var cursor = 0
        for run in parsed.runs {
            let length = (run.text as NSString).length
            let runStart = cursor
            let runEnd = cursor + length
            cursor = runEnd
            let overlapStart = max(runStart, range.location)
            let overlapEnd = min(runEnd, selectionEnd)
            guard overlapStart < overlapEnd else {
                result.append(run)
                continue
            }
            let localStart = overlapStart - runStart
            let localEnd = overlapEnd - runStart
            let ns = run.text as NSString
            if localStart > 0 {
                var before = run
                before.text = ns.substring(with: NSRange(location: 0, length: localStart))
                result.append(before)
            }
            var middle = run
            middle.text = ns.substring(with: NSRange(location: localStart, length: localEnd - localStart))
            middle.link = trimmed
            result.append(middle)
            if localEnd < length {
                var after = run
                after.text = ns.substring(with: NSRange(location: localEnd, length: length - localEnd))
                result.append(after)
            }
        }
        var inline = NotesInlineContent(runs: mergedRuns(result), spans: [], anchors: parsed.anchors)
        inline.spans = inline.derivedSpans
        let markdown = inline.canonicalMarkdown
        block.inline = NotesInlineParser.parse(markdown)
        block.text = markdown
        block.isDirty = true
        updated.blocks[index] = block
        return updated
    }

    /// Replaces only the selected UTF16 range of plain text, which the suggestion Accept and
    /// Discard rules use to replace a selection without touching the rest of the block.
    static func replacingPlainText(in text: String, range: NSRange, with replacement: String) -> String {
        let ns = text as NSString
        let clampedLocation = min(max(0, range.location), ns.length)
        let clampedLength = min(max(0, range.length), ns.length - clampedLocation)
        return ns.replacingCharacters(in: NSRange(location: clampedLocation, length: clampedLength), with: replacement)
    }

    /// Accepts a selection suggestion by replacing only its range, or a block suggestion by
    /// replacing the whole target block.
    static func acceptingSuggestion(in document: NotesBlockDocument, blockID: UUID,
                                    range: NSRange?, replacement: String) -> NotesBlockDocument {
        guard let index = document.blockIndex(id: blockID) else { return document }
        var updated = document
        var block = updated.blocks[index]
        let plain = block.inline?.plainText ?? block.text
        let newPlain: String
        if let range {
            newPlain = replacingPlainText(in: plain, range: range, with: replacement)
        } else {
            newPlain = replacement
        }
        block.text = newPlain
        block.inline = NotesInlineParser.parse(newPlain)
        if case .task = block.kind {
            let parsed = NotesTaskMetadata.parseTaskContent(newPlain)
            block.text = parsed.body
            block.inline = NotesInlineParser.parse(parsed.body)
            var metadata = parsed.metadata
            metadata.isChecked = block.task?.isChecked ?? false
            metadata.ownerSlug = parsed.metadata.ownerSlug ?? block.task?.ownerSlug
            metadata.dueDate = parsed.metadata.dueDate ?? block.task?.dueDate
            metadata.timestamp = parsed.metadata.timestamp ?? block.task?.timestamp
            block.task = metadata
        }
        block.isDirty = true
        updated.blocks[index] = block
        return updated
    }

    // MARK: Action items

    /// Converts the block that holds the selection into a task block in one edit, inheriting the
    /// owner of an owner group when one is present. The whole block keeps its text so text outside
    /// the selection is never deleted.
    static func makingActionItem(in document: NotesBlockDocument, blockID: UUID, range: NSRange,
                                 inheritedOwnerSlug: String? = nil) -> NotesBlockDocument {
        guard let index = document.blockIndex(id: blockID) else { return document }
        var updated = document
        var block = updated.blocks[index]
        let content = block.inline?.canonicalMarkdown ?? block.text
        let owner = block.task?.ownerSlug ?? inheritedOwnerSlug
        var metadata = block.task ?? NotesTaskMetadata()
        metadata.ownerSlug = owner
        block.kind = .task
        block.listMarker = .bullet("-")
        block.task = metadata
        block.text = content
        block.inline = NotesInlineParser.parse(content)
        block.calloutKind = nil
        block.code = nil
        block.toggle = nil
        block.isDirty = true
        updated.blocks[index] = block
        return updated
    }

    static func insertingTask(in document: NotesBlockDocument, taskBlockID: UUID?, ownerSlug: String?,
                              body: String = "") -> (document: NotesBlockDocument, blockID: UUID?) {
        let metadata = NotesTaskMetadata(isChecked: false, ownerSlug: ownerSlug, dueDate: nil, timestamp: nil)
        let newBlock = NotesBlock(
            id: UUID(), kind: .task, source: "", trailingTerminator: document.lineEnding,
            text: body, inline: NotesInlineParser.parse(body), task: metadata,
            listMarker: .bullet("-"), calloutKind: nil, code: nil, toggle: nil, isDirty: true
        )
        var blocks = document.blocks
        var gaps = document.gaps
        let insertionIndex: Int
        if let taskBlockID, let index = document.blockIndex(id: taskBlockID) {
            insertionIndex = index + 1
        } else {
            insertionIndex = blocks.count
        }
        blocks.insert(newBlock, at: insertionIndex)
        if insertionIndex > 0, insertionIndex <= gaps.count {
            gaps.insert(document.gaps.isEmpty ? document.lineEnding : document.gaps[min(insertionIndex - 1, document.gaps.count - 1)], at: insertionIndex - 1)
        } else if insertionIndex == blocks.count - 1, gaps.count < blocks.count - 1 {
            gaps.append(document.gaps.last ?? document.lineEnding)
        }
        normalizeTerminators(of: &blocks, lineEnding: document.lineEnding,
                             finalTerminator: document.blocks.last?.trailingTerminator ?? "")
        return (NotesBlockDocument(blocks: blocks, prefix: document.prefix, gaps: gaps,
                                   suffix: document.suffix, lineEnding: document.lineEnding), newBlock.id)
    }

    // MARK: Slash insertions

    static func insertingSlashCommand(_ command: NotesSlashCommand, in document: NotesBlockDocument,
                                      blockID: UUID, people: [String] = [], playheadSeconds: Int = 0,
                                      timestampLabel: String? = nil) -> NotesBlockDocument {
        guard let index = document.blockIndex(id: blockID) else { return document }
        let label = timestampLabel ?? NotesTimestampLink.format(seconds: playheadSeconds)
        var updated = document
        var block = updated.blocks[index]
        let normalizedBody: String
        switch command {
        case .timestamp:
            normalizedBody = "[\(label)](#t=\(playheadSeconds))"
            block = replacementBlock(block, kind: .paragraph, text: normalizedBody)
        case .actionItem, .actionItemFor:
            let slug: String?
            if case .actionItemFor(let value) = command {
                slug = value
            } else {
                slug = nil
            }
            block = replacementBlock(block, kind: .task, text: "", ownerSlug: slug)
        case .transcript, .transcriptQuote:
            var excerpt = ""
            var seconds = playheadSeconds
            if case .transcriptQuote(let text, let value) = command {
                excerpt = text
                seconds = value
            }
            let linkLabel = NotesTimestampLink.format(seconds: seconds)
            let quoteText = excerpt.isEmpty ? "[\(linkLabel)](#t=\(seconds))" : "\(excerpt) [\(linkLabel)](#t=\(seconds))"
            block = replacementBlock(block, kind: .quote, text: quoteText)
        case .block(let type):
            let target = NotesBlockTypeTarget(toolbarType: type) ?? .text
            switch target {
            case .text: block = replacementBlock(block, kind: .paragraph, text: "")
            case .heading1: block = replacementBlock(block, kind: .heading(level: 1), text: "")
            case .heading2: block = replacementBlock(block, kind: .heading(level: 2), text: "")
            case .heading3: block = replacementBlock(block, kind: .heading(level: 3), text: "")
            case .bulletedList: block = replacementBlock(block, kind: .bulletedList, text: "")
            case .numberedList: block = replacementBlock(block, kind: .numberedList, text: "")
            case .todo: block = replacementBlock(block, kind: .task, text: "")
            case .quote: block = replacementBlock(block, kind: .quote, text: "")
            case .callout: block = replacementBlock(block, kind: .callout, text: "", calloutKind: "NOTE")
            case .codeBlock:
                block = replacementBlock(block, kind: .codeBlock, text: "")
                block.code = NotesCodePayload(fence: "```", info: "", bodyLines: [""], closingFenceLine: "```")
            case .toggle:
                block = replacementBlock(block, kind: .toggle, text: "")
                block.toggle = NotesTogglePayload(summary: "", body: "")
            case .divider:
                block = replacementBlock(block, kind: .divider, text: "---")
            }
        }
        updated.blocks[index] = block
        return updated
    }

    private static func replacementBlock(_ block: NotesBlock, kind: NotesBlockKind, text: String,
                                         ownerSlug: String? = nil, calloutKind: String? = nil) -> NotesBlock {
        var result = block
        result.kind = kind
        result.text = text
        result.inline = kind == .codeBlock || kind == .toggle || kind == .divider || kind == .quote || kind == .callout
            ? nil : NotesInlineParser.parse(text)
        result.task = nil
        result.listMarker = nil
        result.calloutKind = calloutKind
        result.code = nil
        result.toggle = nil
        result.isDirty = true
        switch kind {
        case .task:
            result.task = NotesTaskMetadata(isChecked: false, ownerSlug: ownerSlug, dueDate: nil, timestamp: nil)
            result.listMarker = .bullet("-")
        case .bulletedList:
            result.listMarker = .bullet("-")
        case .numberedList:
            result.listMarker = .numbered(number: 1, delimiter: ".")
        default:
            break
        }
        return result
    }

    // MARK: Task summaries

    static func taskSummaryText(for document: NotesBlockDocument, task: NotesTaskItem) -> String {
        _ = document
        return task.text
    }
}
