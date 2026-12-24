// ───────────────────────────────────────────────────────────────
// MODULE: Notes Block Interactions
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit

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
        guard let index = document.blockIndex(id: blockID), document.blocks[index].kind == .task,
              var metadata = document.blocks[index].task else { return document }
        // A name without Latin letters or digits gives no owner a load could read back.
        guard metadata.ownerSlug != ownerSlug, ownerSlug.map(NotesTaskMetadata.isValidOwnerSlug) ?? true else { return document }
        metadata.ownerSlug = ownerSlug
        var updated = document
        updated.blocks[index].task = metadata
        updated.blocks[index].isDirty = true
        return updated
    }

    static func settingDueDate(in document: NotesBlockDocument, blockID: UUID, dueDate: String?) -> NotesBlockDocument {
        guard let index = document.blockIndex(id: blockID), document.blocks[index].kind == .task,
              var metadata = document.blocks[index].task else { return document }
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
        let copy = blocks[index].identified(as: UUID())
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
        if block.kind == .toggle, var payload = block.toggle {
            // The body stands on the page as it is saved, so the anchor is an attribute of the toggle.
            // One that already names itself is linked by that name.
            if let own = payload.opening.range(of: #"(?<= id=")[A-Za-z0-9_-]+(?=")"#, options: .regularExpression) {
                return (document, String(payload.opening[own]))
            }
            payload.opening = payload.opening.trimmingCharacters(in: .whitespaces).dropLast() + " id=\"\(anchor)\">"
            updated.blocks[index].toggle = payload
            updated.blocks[index].isDirty = true
            return (updated, anchor)
        }
        if block.takesMarks {
            updated.blocks[index].setInline(NotesInlineParser.parse(prefix + (block.inline?.canonicalMarkdown ?? block.text)))
            if updated.blocks[index].loadsShowing(block, lineEnding: document.lineEnding) { return (updated, anchor) }
            updated = document
        }
        // A divider and lines of code have no place for the tag that stays out of their text, so the
        // anchor sits in its own paragraph directly above them.
        updated.blocks.insert(newBlock(kind: .paragraph, markdown: prefix, lineEnding: document.lineEnding), at: index)
        updated.gaps.insert("", at: min(index, updated.gaps.count))
        return (updated, anchor)
    }

    static func existingAnchorIDs(in document: NotesBlockDocument) -> [String] {
        var ids: [String] = []
        let pattern = try? NSRegularExpression(pattern: #"<(?:a|details[^>\n]*) id="([A-Za-z0-9_-]+)">"#)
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

    var kind: NotesBlockKind {
        switch self {
        case .text: return .paragraph
        case .heading1: return .heading(level: 1)
        case .heading2: return .heading(level: 2)
        case .heading3: return .heading(level: 3)
        case .bulletedList: return .bulletedList
        case .numberedList: return .numberedList
        case .todo: return .task
        case .quote: return .quote
        case .callout: return .callout
        case .codeBlock: return .codeBlock
        case .toggle: return .toggle
        case .divider: return .divider
        }
    }

    /// Whether a block of this kind holds one line, so several lines become several blocks.
    var holdsOneLine: Bool {
        switch self {
        case .heading1, .heading2, .heading3, .bulletedList, .numberedList, .todo: return true
        case .text, .quote, .callout, .codeBlock, .toggle, .divider: return false
        }
    }
}

/// The keys of the block menu that also work while the notes have the keyboard. Move to is not one,
/// because its key moves the meeting or marks the moment of a recording. Delete stays a key of the
/// text, and Command-J stays Ask for the page.
enum NotesBlockKey: CaseIterable, Equatable, Sendable {
    case duplicate
    case copyLink

    var actionID: String {
        switch self {
        case .duplicate: return TranscriberBlockActionMenu.duplicateID
        case .copyLink: return TranscriberBlockActionMenu.copyLinkID
        }
    }

    init?(keysOf event: NSEvent) {
        let flags = event.modifierFlags.intersection([.command, .control, .option, .shift])
        let letter = event.charactersIgnoringModifiers?.lowercased()
        if letter == "d", flags == [.command] {
            self = .duplicate
        } else if letter == "l", flags == [.command, .option] {
            self = .copyLink
        } else {
            return nil
        }
    }
}

enum NotesSlashCommand: Equatable, Sendable {
    case timestamp
    case actionItem
    case actionItemFor(String)
    case transcript
    case transcriptQuote(text: String, seconds: Int)
    case block(NotesBlockTypeTarget)
}

/// Every command that changes the notes, apart from typing, paste, cut, dragged text and undo. The
/// editor has no other way to change them, so a new command stands here and in the random test.
enum NotesBlockCommand: Equatable, Sendable {
    /// Marks and links work on the selected text, in every block it reaches.
    case mark(NotesInlineStyle)
    case link(String)
    /// Turns the lines the selection touches into another kind, and leaves the other lines of their
    /// block as they are.
    case turnSelectionInto(NotesBlockTypeTarget)
    /// Makes an action item of every line the selection touches.
    case makeActionItem(inheritedOwnerSlug: String?)
    /// Turns one whole block into another kind, from the menu beside it.
    case turnInto(UUID, NotesBlockTypeTarget)
    /// A time at the end of the line with the caret, which counts in the text shown for the block.
    case insertTimestamp(UUID, NotesTimestampLink, caret: Int)
    /// `letters` stand behind the slash of the line, where they narrowed the menu.
    case insertBlock(NotesSlashCommand, UUID, playheadSeconds: Int, letters: String = "")
    /// Text on a line of its own below a block.
    case addLine(below: UUID, String)
    case toggleTask(UUID)
    case setOwner(UUID, String?)
    case setDueDate(UUID, String?)
    case duplicate(UUID)
    case delete(UUID)
    case move(UUID, NotesBlockInteractions.MoveTarget)
    case dropTask(UUID, ownerSlug: String?, index: Int)
    case color(UUID, NotesTextColor?)
    case addAnchor(UUID)
    case addTask(after: UUID?, ownerSlug: String?)
    case acceptSuggestion(UUID, range: NSRange?, replacement: String, original: String?)
    /// The words of one block, typed in its row by owner.
    case editText(UUID, String)

    /// The kind the touched lines take, for a command that works on lines and not on blocks.
    var lineTarget: NotesBlockTypeTarget? {
        switch self {
        case .turnSelectionInto(let target): return target
        case .makeActionItem: return .todo
        default: return nil
        }
    }

    /// The name of the undo step.
    var actionName: String {
        switch self {
        case .mark(let style): return style.title
        case .link: return "Link"
        case .turnInto, .turnSelectionInto: return "Turn Into"
        case .makeActionItem: return "Make Action Item"
        case .insertTimestamp: return "Insert Timestamp"
        case .insertBlock: return "Insert Block"
        case .addLine: return "Add Line"
        case .toggleTask: return "Toggle Task"
        case .setOwner: return "Change Owner"
        case .setDueDate: return "Change Due Date"
        case .duplicate: return "Duplicate Block"
        case .delete: return "Delete Block"
        case .move: return "Move Block"
        case .dropTask: return "Move Task"
        case .color: return "Color"
        case .addAnchor: return "Copy Link to Block"
        case .addTask: return "Add Action Item"
        case .acceptSuggestion: return "Accept Suggestion"
        case .editText: return "Typing"
        }
    }

    /// The blocks the command wants. They become notes through `NotesBlockPage.edit` alone. For a
    /// command with a `lineTarget` the selected parts are the blocks of the touched lines.
    func applied(to document: NotesBlockDocument, selectedParts: [(id: UUID, range: NSRange)]) -> NotesBlockDocument {
        typealias Edits = NotesBlockInteractions
        switch self {
        case .mark(let style):
            return Edits.togglingMark(in: document, parts: selectedParts, mark: style)
        case .link(let url):
            return selectedParts.reduce(document) { Edits.wrappingLink(in: $0, blockID: $1.id, range: $1.range, url: url) }
        case .turnInto(let id, let target): return Edits.convertingBlock(in: document, blockID: id, to: target)
        case .turnSelectionInto(let target): return Edits.convertingBlocks(selectedParts.map(\.id), in: document, to: target)
        case .makeActionItem(let owner):
            return selectedParts.reduce(document) { Edits.makingActionItem(in: $0, blockID: $1.id, inheritedOwnerSlug: owner) }
        case .insertTimestamp(let id, let time, let caret): return Edits.insertingTime(time, in: document, blockID: id, caret: caret)
        case .insertBlock(let slash, let id, let seconds, let letters):
            return Edits.insertingSlashCommand(slash, in: document, blockID: id, letters: letters, playheadSeconds: seconds)
        case .addLine(let id, let text): return Edits.addingLine(text, in: document, below: id)
        case .toggleTask(let id): return Edits.togglingTask(in: document, blockID: id)
        case .setOwner(let id, let owner): return Edits.settingOwner(in: document, blockID: id, ownerSlug: owner)
        case .setDueDate(let id, let date): return Edits.settingDueDate(in: document, blockID: id, dueDate: date)
        case .duplicate(let id): return Edits.duplicateBlock(in: document, blockID: id)
        case .delete(let id): return Edits.deleteBlock(in: document, blockID: id)
        case .move(let id, let target): return Edits.moveTo(in: document, blockID: id, target: target)
        case .dropTask(let id, let owner, let index):
            return Edits.crossOwnerTaskDrop(in: document, taskID: id, targetOwnerSlug: owner, insertionIndex: index)
        case .color(let id, let color): return Edits.settingColor(in: document, blockID: id, color: color)
        case .addAnchor(let id): return Edits.addingBlockAnchor(in: document, blockID: id).document
        case .addTask(let after, let owner): return Edits.insertingTask(in: document, taskBlockID: after, ownerSlug: owner).document
        case .acceptSuggestion(let id, let range, let replacement, let original):
            return Edits.acceptingSuggestion(in: document, blockID: id, range: range, replacement: replacement, original: original)
        case .editText(let id, let text): return Edits.editingText(in: document, blockID: id, to: text)
        }
    }
}

extension NotesBlockInteractions {

    // MARK: Conversions

    /// Converts a block in place, keeping its text, marks and task details in one document edit.
    static func convertingBlock(in document: NotesBlockDocument, blockID: UUID,
                                to target: NotesBlockTypeTarget) -> NotesBlockDocument {
        guard let index = document.blockIndex(id: blockID) else { return document }
        let block = document.blocks[index]
        // A block that already is of that kind keeps its number, language or callout label.
        guard block.kind != target.kind else { return document }
        let moved = block.transfer
        let details = moved.task?.suffix ?? ""
        if target == .divider {
            // A divider holds no text, so a line with text keeps it and the divider goes below.
            guard moved.markdown.isEmpty, details.isEmpty else {
                return inserting(newBlock(kind: .divider, markdown: "---", lineEnding: document.lineEnding), in: document, after: index)
            }
        }
        var updated = document
        var converted = newBlock(kind: target.kind, markdown: "", lineEnding: document.lineEnding)
            .ending(with: block.trailingTerminator).identified(as: block.id)
        if target == .todo {
            converted.task = moved.task ?? NotesTaskMetadata()
            converted.setInline(NotesInlineParser.parse(moved.markdown))
        } else {
            // Kinds without task details take them over as text, so the way back finds them again.
            var lines = moved.markdown.components(separatedBy: "\n")
            if !details.isEmpty { lines[0] += lines[0].isEmpty ? details : " " + details }
            converted.setMarkdown(lines.joined(separator: "\n"))
        }
        // A tag in the text can end the toggle early, and its own tags would then show on the page.
        if target == .toggle, !converted.loadsShowing(converted, lineEnding: document.lineEnding) { return document }
        updated.blocks[index] = converted
        return updated
    }

    /// Converts several blocks. The items of a numbered list count on from the first one.
    static func convertingBlocks(_ ids: [UUID], in document: NotesBlockDocument, to target: NotesBlockTypeTarget) -> NotesBlockDocument {
        var updated = document
        var number = 1
        for id in ids {
            let old = updated.blocks.first { $0.id == id }
            updated = convertingBlock(in: updated, blockID: id, to: target)
            guard target == .numberedList, let index = updated.blockIndex(id: id),
                  case .numbered(let own, let delimiter)? = updated.blocks[index].listMarker else { continue }
            if old?.kind == .numberedList {
                number = own
            } else {
                updated.blocks[index].listMarker = .numbered(number: number, delimiter: delimiter)
            }
            number += 1
        }
        return updated
    }

    /// A block of a kind with the fields that kind needs.
    static func newBlock(kind: NotesBlockKind, markdown: String, ownerSlug: String? = nil, lineEnding: String) -> NotesBlock {
        var block = NotesBlock(id: UUID(), kind: kind, source: "", trailingTerminator: lineEnding, text: "", isDirty: true)
        switch kind {
        case .bulletedList: block.listMarker = .bullet("-")
        case .numberedList: block.listMarker = .numbered(number: 1, delimiter: ".")
        case .task:
            block.listMarker = .bullet("-")
            block.task = NotesTaskMetadata(ownerSlug: ownerSlug)
        case .callout: block.calloutKind = "NOTE"
        case .codeBlock: block.code = NotesCodePayload(fence: "```", info: "", bodyLines: [""], closingFenceLine: "```")
        case .toggle: block.toggle = NotesTogglePayload(summary: "", bodyLines: [])
        case .paragraph, .heading, .quote, .divider, .opaque: break
        }
        block.setMarkdown(markdown)
        return block
    }

    /// Puts a block below another one, with a blank line between them.
    private static func inserting(_ block: NotesBlock, in document: NotesBlockDocument, after index: Int) -> NotesBlockDocument {
        var updated = document
        updated.blocks.insert(block, at: index + 1)
        updated.gaps.insert(document.lineEnding, at: index)
        normalizeTerminators(of: &updated.blocks, lineEnding: document.lineEnding,
                             finalTerminator: document.blocks.last?.trailingTerminator ?? "")
        return updated
    }

    static func settingColor(in document: NotesBlockDocument, blockID: UUID, color: NotesTextColor?) -> NotesBlockDocument {
        guard let index = document.blockIndex(id: blockID) else { return document }
        let length = document.blocks[index].fullInline.plainUTF16Length
        return changingRuns(in: document, blockID: blockID, range: NSRange(location: 0, length: length)) { $0.color = color?.rawValue }
    }

    // MARK: Marks and links

    /// Puts a mark on all of the selected text, or takes it off when all of it has the mark. The answer
    /// is one for the whole selection, so text that is partly bold turns bold and not the other way round.
    static func togglingMark(in document: NotesBlockDocument, parts: [(id: UUID, range: NSRange)],
                             mark: NotesInlineStyle) -> NotesBlockDocument {
        func changed(_ change: (inout NotesInlineRun) -> Void) -> NotesBlockDocument {
            parts.reduce(document) { changingRuns(in: $0, blockID: $1.id, range: $1.range, change) }
        }
        if !hasMark(mark, in: document, parts: parts) {
            // Code saves without any other mark, so it takes the place of them. Kept, they would split it in parts.
            let marked = changed { run in
                if mark == .inlineCode { run.styles = mark } else { run.styles.formUnion(mark) }
            }
            // Text that cannot take the mark does not keep the rest from losing it.
            if marked.serialized() != document.serialized() { return marked }
        }
        return changed { $0.styles.subtract(mark) }
    }

    /// Whether all of the selected text has a mark. Spaces, line ends, code in a line and blocks that
    /// take no marks do not count, because the mark never stands on them.
    static func hasMark(_ mark: NotesInlineStyle, in document: NotesBlockDocument, parts: [(id: UUID, range: NSRange)]) -> Bool {
        var isMarked = false
        for part in parts {
            guard let block = document.blocks.first(where: { $0.id == part.id }), block.takesMarks else { continue }
            var location = 0
            for run in block.fullInline.runs {
                let text = run.text as NSString
                let inside = NSIntersectionRange(NSRange(location: location, length: text.length), part.range)
                let start = inside.location - location
                location += text.length
                guard inside.length > 0, !text.substring(with: NSRange(location: start, length: inside.length)).isBlankText else { continue }
                if run.styles.contains(mark) {
                    isMarked = true
                } else if !run.styles.contains(.inlineCode) {
                    return false
                }
            }
        }
        return isMarked
    }

    static func wrappingLink(in document: NotesBlockDocument, blockID: UUID, range: NSRange,
                             url: String) -> NotesBlockDocument {
        let trimmed = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return document }
        // A bracket in the address would end the link early, so it is written in its encoded form.
        let address = trimmed.replacingOccurrences(of: "(", with: "%28").replacingOccurrences(of: ")", with: "%29")
        return changingRuns(in: document, blockID: blockID, range: range) { $0.link = address }
    }

    /// Changes the marks of the characters in a range of a block's plain text. Bold, links and
    /// colors all go through here, so each of them saves in the form it loads back in.
    private static func changingRuns(in document: NotesBlockDocument, blockID: UUID, range: NSRange,
                                     _ change: (inout NotesInlineRun) -> Void) -> NotesBlockDocument {
        guard let index = document.blockIndex(id: blockID), document.blocks[index].takesMarks else { return document }
        let content = document.blocks[index].fullInline
        guard range.length > 0, range.location >= 0, NSMaxRange(range) <= content.plainUTF16Length else { return document }
        var runs: [NotesInlineRun] = []
        var location = 0
        for run in content.runs {
            let text = run.text as NSString
            let inside = NSIntersectionRange(NSRange(location: location, length: text.length), range)
            defer { location += text.length }
            guard inside.length > 0 else {
                runs.append(run)
                continue
            }
            let start = inside.location - location
            var before = run
            before.text = text.substring(to: start)
            var changed = run
            changed.text = text.substring(with: NSRange(location: start, length: inside.length))
            change(&changed)
            var after = run
            after.text = text.substring(from: start + inside.length)
            runs += [before, changed, after]
        }
        var updated = document
        updated.blocks[index].setInline(NotesInlineContent(runs: mergedRuns(runs), anchors: content.anchors))
        // Signs typed in the text can make a mark unreadable. Such a mark is not set, because the
        // page would show its signs in place of the text that was selected.
        guard updated.blocks[index].loadsShowing(document.blocks[index], lineEnding: document.lineEnding) else { return document }
        return updated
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

    /// Replaces only the selected UTF16 range of plain text, which the suggestion Accept and
    /// Discard rules use to replace a selection without touching the rest of the block.
    static func replacingPlainText(in text: String, range: NSRange, with replacement: String) -> String {
        let ns = text as NSString
        let clampedLocation = min(max(0, range.location), ns.length)
        let clampedLength = min(max(0, range.length), ns.length - clampedLocation)
        return ns.replacingCharacters(in: NSRange(location: clampedLocation, length: clampedLength), with: replacement)
    }

    /// Where the text an answer was made from stands in the block now. Nil when it was changed, or
    /// stands there more than once or inside a longer word.
    static func placeOfSuggestion(from original: String, range: NSRange?, in shown: String) -> NSRange? {
        let text = shown as NSString
        if let range, range.location >= 0, NSMaxRange(range) <= text.length, text.substring(with: range) == original {
            return range
        }
        if shown == original { return NSRange(location: 0, length: text.length) }
        let place = text.range(of: original, options: .literal)
        guard place.location != NSNotFound,
              text.range(of: original, options: [.literal, .backwards]).location == place.location else { return nil }
        let neighbours = [place.location - 1, NSMaxRange(place)].filter { $0 >= 0 && $0 < text.length }
        let continuesAWord = neighbours.contains { index in
            Unicode.Scalar(text.character(at: index)).map(CharacterSet.alphanumerics.contains) == true
        }
        return continuesAWord ? nil : place
    }

    /// Puts an answer in place of the text it was made from. The notes can have changed since, so an
    /// answer whose text is not there any more goes below its block and replaces nothing, or below
    /// the last one when that block is gone. Without the original all of the range is replaced.
    static func acceptingSuggestion(in document: NotesBlockDocument, blockID: UUID, range: NSRange?,
                                    replacement: String, original: String? = nil) -> NotesBlockDocument {
        let answer = NotesBlockPage.normalizedLineEndings(replacement)
        guard let index = document.blockIndex(id: blockID) else {
            return document.blocks.isEmpty ? document : addingParagraph(answer, below: document.blocks.count - 1, in: document)
        }
        let block = document.blocks[index]
        let shown = block.renderedText as NSString
        var place: NSRange? = range ?? NSRange(location: 0, length: shown.length)
        if let original { place = placeOfSuggestion(from: original, range: range, in: block.renderedText) }
        guard block.kind != .divider, let place, place.location >= 0, NSMaxRange(place) <= shown.length else {
            return addingParagraph(answer, below: index, in: document)
        }
        var updated = document
        let text = replacingPlainText(in: block.renderedText, range: place, with: answer)
        let kept = NotesKeptText(start: place.location, end: shown.length - NSMaxRange(place))
        updated.blocks[index] = block.settingRenderedText(text, lineEnding: document.lineEnding,
                                                          edited: block.drawnInline.edited(to: text, keeping: kept))
        return updated
    }

    /// Puts new words in a block of one line. The marks and links of the words that stay are kept, so
    /// the change is read as what differs between the two texts.
    static func editingText(in document: NotesBlockDocument, blockID: UUID, to newText: String) -> NotesBlockDocument {
        guard let index = document.blockIndex(id: blockID), document.blocks[index].isText else { return document }
        let block = document.blocks[index]
        let shown = Array(block.renderedText.utf16)
        let text = NotesBlockPage.normalizedLineEndings(newText).replacingOccurrences(of: "\n", with: " ")
        let wanted = Array(text.utf16)
        guard shown != wanted else { return document }
        var start = zip(shown, wanted).prefix { $0 == $1 }.count
        // Two emoji can share their first half, which is no whole character.
        if start > 0, UTF16.isLeadSurrogate(shown[start - 1]) { start -= 1 }
        let rest = min(shown.count, wanted.count) - start
        var end = zip(shown.reversed(), wanted.reversed()).prefix(rest).prefix { $0 == $1 }.count
        if end > 0, UTF16.isTrailSurrogate(shown[shown.count - end]) { end -= 1 }
        var updated = document
        updated.blocks[index] = block.settingRenderedText(
            text, lineEnding: document.lineEnding,
            edited: block.drawnInline.edited(to: text, keeping: NotesKeptText(start: start, end: end)))
        return updated
    }

    // MARK: Action items and timestamps

    /// Converts a block into a task block in one edit, inheriting the owner of an owner group when it
    /// names none itself. The whole block keeps its text, so nothing of it is deleted.
    static func makingActionItem(in document: NotesBlockDocument, blockID: UUID,
                                 inheritedOwnerSlug: String? = nil) -> NotesBlockDocument {
        guard document.blockIndex(id: blockID) != nil else { return document }
        let updated = convertingBlock(in: document, blockID: blockID, to: .todo)
        guard let inheritedOwnerSlug, let index = updated.blockIndex(id: blockID), updated.blocks[index].task?.ownerSlug == nil else {
            return updated
        }
        return settingOwner(in: updated, blockID: blockID, ownerSlug: inheritedOwnerSlug)
    }

    /// Puts a time at the end of the line that holds the caret, given in the text the page shows for the
    /// block. A task without a time takes it as its time, and one that has a time keeps both. Below a
    /// block that holds no times it gets a line of its own.
    static func insertingTime(_ time: NotesTimestampLink, in document: NotesBlockDocument, blockID: UUID,
                              caret: Int) -> NotesBlockDocument {
        guard let index = document.blockIndex(id: blockID) else { return document }
        let block = document.blocks[index]
        guard block.isText else { return addingParagraph(time.markdown, below: index, in: document) }
        // The page leaves out signs and the time of a numbered line, but every line of it is a line here too.
        let line = block.line(at: caret)
        func adding(to text: String) -> String {
            var lines = text.components(separatedBy: "\n")
            let place = min(line, lines.count - 1)
            if let last = lines[place].last, !last.isWhitespace { lines[place] += " " }
            lines[place] += time.markdown
            return lines.joined(separator: "\n")
        }
        var updated = document
        if block.takesMarks {
            updated.blocks[index].setInline(NotesInlineParser.parse(adding(to: block.inline?.closingMarksAtLineEnds.canonicalMarkdown ?? block.text)))
        } else {
            updated.blocks[index].setSourceLines(adding(to: block.sourceLines), lineEnding: document.lineEnding)
        }
        return updated
    }

    static func addingLine(_ text: String, in document: NotesBlockDocument, below blockID: UUID) -> NotesBlockDocument {
        guard let index = document.blockIndex(id: blockID) else { return document }
        return addingParagraph(text, below: index, in: document)
    }

    static func addingParagraph(_ text: String, below index: Int, in document: NotesBlockDocument) -> NotesBlockDocument {
        inserting(newBlock(kind: .paragraph, markdown: text, lineEnding: document.lineEnding), in: document, after: index)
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

    /// Puts the block a slash command names in place of the line that asked for it, which is empty
    /// or holds the slash and the letters that narrowed the menu alone. A row that also has an owner,
    /// a date or a time stays without them. Below that row and any other block the new one gets a line
    /// of its own.
    static func insertingSlashCommand(_ command: NotesSlashCommand, in document: NotesBlockDocument,
                                      blockID: UUID, letters: String = "", people: [String] = [], playheadSeconds: Int = 0,
                                      timestampLabel: String? = nil) -> NotesBlockDocument {
        guard let index = document.blockIndex(id: blockID) else { return document }
        let label = timestampLabel ?? NotesTimestampLink.format(seconds: playheadSeconds)
        func added(_ kind: NotesBlockKind, _ markdown: String = "", ownerSlug: String? = nil) -> NotesBlock {
            newBlock(kind: kind, markdown: markdown, ownerSlug: ownerSlug, lineEnding: document.lineEnding)
        }
        let block: NotesBlock
        switch command {
        case .timestamp:
            block = added(.paragraph, "[\(label)](#t=\(playheadSeconds))")
        case .actionItem:
            block = added(.task)
        case .actionItemFor(let slug):
            block = added(.task, ownerSlug: slug)
        case .transcript:
            block = added(.quote, "[\(NotesTimestampLink.format(seconds: playheadSeconds))](#t=\(playheadSeconds))")
        case .transcriptQuote(let text, let seconds):
            block = added(.quote, "\(text) [\(NotesTimestampLink.format(seconds: seconds))](#t=\(seconds))"
                .trimmingCharacters(in: .whitespaces))
        case .block(let target):
            block = added(target.kind, target == .divider ? "---" : "")
        }
        var updated = document
        guard document.blocks[index].isSlashLine(letters: letters) else {
            if document.blocks[index].showsSlash(letters: letters) {
                updated.blocks[index] = document.blocks[index].settingRenderedText("", lineEnding: document.lineEnding)
            }
            return inserting(block, in: updated, after: index)
        }
        updated.blocks[index] = block.ending(with: document.blocks[index].trailingTerminator).identified(as: blockID)
        return updated
    }

    // MARK: Task summaries

    static func taskSummaryText(for document: NotesBlockDocument, task: NotesTaskItem) -> String {
        _ = document
        return task.text
    }
}

extension NotesBlock {
    /// Whether the text of the block is the sign for the slash menu, with the letters that narrowed
    /// it. A slash that is a link is not.
    func showsSlash(letters: String = "") -> Bool { renderedText == "/" + letters && !drawnInline.runs.contains { $0.link != nil } }

    /// Whether the block is lines of text, where a time can stand as a link.
    var isText: Bool {
        switch kind {
        case .paragraph, .heading, .bulletedList, .numberedList, .task, .quote, .callout,
             .opaque(.unmodeledInline), .opaque(.deepHeading): return true
        case .divider, .codeBlock, .toggle, .opaque: return false
        }
    }

    /// The line that holds a place in the text of the block, counted from zero.
    func line(at place: Int) -> Int {
        let shown = renderedText as NSString
        return shown.substring(to: min(max(0, place), shown.length)).components(separatedBy: "\n").count - 1
    }
}

private extension NotesBlock {
    /// Whether the saved block loads with the text another one shows. A backslash or a tag typed in
    /// the text leaves a line shown as its source, and so would every sign a mark or an anchor adds.
    func loadsShowing(_ block: NotesBlock, lineEnding: String) -> Bool {
        func lines(_ text: String) -> [String] { text.components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) } }
        let loaded = NotesBlockDocument.parse(serializedSource(lineEnding: lineEnding)).blocks
        return lines(loaded.map(\.renderedText).joined(separator: "\n")) == lines(block.renderedText)
    }

    /// The parsed text with everything the marks apply to, the time of a numbered line included.
    var fullInline: NotesInlineContent { inline ?? drawnInline }

    /// Whether the line is one a slash command replaces, because nothing on it would be lost.
    func isSlashLine(letters: String) -> Bool {
        guard kind != .divider, (task?.suffix ?? "").isEmpty, chipTime == nil else { return false }
        return renderedText.isEmpty || showsSlash(letters: letters)
    }

    /// Fills a block with Markdown lines in the way its kind holds them.
    mutating func setMarkdown(_ markdown: String) {
        switch kind {
        case .divider:
            text = markdown
        case .codeBlock:
            code?.bodyLines = markdown.components(separatedBy: "\n")
            text = markdown
        case .toggle:
            toggle?.setDisplayText(markdown)
            text = markdown
        default:
            setInline(NotesInlineParser.parse(markdown))
        }
        isDirty = true
    }
}
