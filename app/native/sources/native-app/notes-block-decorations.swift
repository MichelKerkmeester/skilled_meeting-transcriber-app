// ───────────────────────────────────────────────────────────────
// MODULE: Notes Block Decorations
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The values and actions of the small views drawn beside the notes text. Position stays with the
// editor overlay, so moving a row does not rebuild the contents of its controls.
import AppKit
import SwiftUI
import TranscriberCore

/// The frames and the width that produced them, published as one value by the text controller.
struct NotesEditorGeometry: Equatable {
    let frames: [UUID: CGRect]
    let width: CGFloat
    let scale: CGFloat
    let firstLines: [UUID: NotesBlockFirstLine]
    let textBoxes: [UUID: CGRect]
    let pairMiddles: [UUID: CGFloat]
    let blockBottoms: [UUID: CGFloat]
    let addRowTop: CGFloat?
    let drawnBlockIDs: Set<UUID>
    let chipPlacement: NotesEditorLayout.ChipPlacement
    let tasksHaveTime: Bool
    let taskHeadingID: UUID?
    let taskHeadingAccessoryBelow: Bool
    let addRowBlockID: UUID?

    init(frames: [UUID: CGRect] = [:], width: CGFloat = 0, scale: CGFloat = 1,
         firstLines: [UUID: NotesBlockFirstLine] = [:], textBoxes: [UUID: CGRect] = [:],
         pairMiddles: [UUID: CGFloat] = [:], blockBottoms: [UUID: CGFloat] = [:],
         addRowTop: CGFloat? = nil, drawnBlockIDs: Set<UUID> = [],
         chipPlacement: NotesEditorLayout.ChipPlacement = .trailing, tasksHaveTime: Bool = false,
         taskHeadingID: UUID? = nil, taskHeadingAccessoryBelow: Bool = false,
         addRowBlockID: UUID? = nil) {
        self.frames = frames
        self.width = width
        self.scale = scale
        self.firstLines = firstLines
        self.textBoxes = textBoxes
        self.pairMiddles = pairMiddles
        self.blockBottoms = blockBottoms
        self.addRowTop = addRowTop
        self.drawnBlockIDs = drawnBlockIDs
        self.chipPlacement = chipPlacement
        self.tasksHaveTime = tasksHaveTime
        self.taskHeadingID = taskHeadingID
        self.taskHeadingAccessoryBelow = taskHeadingAccessoryBelow
        self.addRowBlockID = addRowBlockID
    }

    /// The middle of a block's first line, for the handle. Under drawn Markdown the text itself is
    /// squeezed, so its line says nothing about what the reader sees.
    func firstLineMiddle(_ id: UUID) -> CGFloat? {
        guard drawnBlockIDs.contains(id), let box = textBoxes[id] else { return firstLines[id]?.middle }
        return box.minY + min(box.height, rem(NotesEditorMetrics.bodyLineHeight)) / 2
    }
}

/// Every value drawn by one of the equatable decoration parts. Frames, offsets and clip heights
/// deliberately do not appear here. The decoration layout applies those outside the equatable rows.
struct NotesBlockDecorationInput: Equatable {
    let blockID: UUID
    let kind: NotesBlockKind
    let task: NotesTaskMetadata?
    let number: Int?
    let isChecked: Bool
    let ownerDisplayName: String?
    let dueLabel: String?
    let timestamp: NotesTimestampLink?
    let reservesTime: Bool
    let playsTimes: Bool
    let isReadOnly: Bool
    let forcedPictureState: TranscriberPictureState?
    let zoomFactor: CGFloat
}

/// Actions are intentionally not compared. Each closure asks the session for the current block
/// when it runs, rather than retaining the metadata from an earlier drawing.
struct NotesBlockDecorationActions {
    let toggleTask: (UUID) -> Void
    let openOwner: (UUID) -> Void
    let openDue: (UUID) -> Void
    let seek: (UUID) -> Void
}

enum NotesBlockDecorationPart: Hashable {
    case taskCheckbox
    case taskChips
    case decisionNumber
    case decisionTime
    case bullet
    case divider
    case rule
}

/// The content and the parts of one block. The part order is the drawing order of the old stack.
struct NotesDecorationRow: Equatable {
    let input: NotesBlockDecorationInput
    let parts: [NotesBlockDecorationPart]
}

/// The stable identity of one decoration, independent of where the current geometry puts it.
struct NotesDecorationKey: Hashable {
    let blockID: UUID
    let part: NotesBlockDecorationPart
}

private struct NotesDecorationKeyValue: LayoutValueKey {
    static let defaultValue: NotesDecorationKey? = nil
}

/// A position, an anchor and the size proposal that produced the old frame for one part.
struct NotesDecorationPlacement: Equatable {
    let point: CGPoint
    let anchor: UnitPoint
    let proposal: ProposedViewSize
}

/// Places every decoration from one geometry snapshot. Only this value follows a width change.
struct NotesDecorationLayout: Layout {
    let placements: [NotesDecorationKey: NotesDecorationPlacement]
    let containerSize: CGSize

    init(geometry: NotesEditorGeometry, width: CGFloat, clipHeight: CGFloat,
         rows: [NotesDecorationRow], ruleTargets: [UUID: UUID]) {
        containerSize = CGSize(width: width, height: clipHeight)
        var placements: [NotesDecorationKey: NotesDecorationPlacement] = [:]
        for row in rows {
            for part in row.parts {
                let key = NotesDecorationKey(blockID: row.input.blockID, part: part)
                placements[key] = Self.placement(for: part, input: row.input, geometry: geometry,
                                                 width: width, clipHeight: clipHeight,
                                                 ruleTargets: ruleTargets)
            }
        }
        self.placements = placements
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        CGSize(width: proposal.width ?? containerSize.width,
               height: proposal.height ?? containerSize.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for subview in subviews {
            guard let key = subview[NotesDecorationKeyValue.self], let placement = placements[key] else { continue }
            // The place call applies the anchor after the child answers the proposal. A separate
            // measurement here would only repeat that work.
            subview.place(at: CGPoint(x: bounds.minX + placement.point.x,
                                      y: bounds.minY + placement.point.y),
                          anchor: placement.anchor, proposal: placement.proposal)
        }
    }

    private static func placement(for part: NotesBlockDecorationPart, input: NotesBlockDecorationInput,
                                  geometry: NotesEditorGeometry, width: CGFloat, clipHeight: CGFloat,
                                  ruleTargets: [UUID: UUID]) -> NotesDecorationPlacement {
        let id = input.blockID
        guard let frame = geometry.frames[id] else { return hiddenPlacement(clipHeight: clipHeight) }
        let metrics = TranscriberMetrics(factor: geometry.scale)
        let line = geometry.firstLines[id]
        let middle = line?.middle ?? frame.midY
        let text = geometry.textBoxes[id] ?? frame
        let boxSize = metrics.rem(NotesEditorMetrics.taskCheckboxSize)
        let chipHeight = metrics.rem(NotesEditorMetrics.chipHeight)

        switch part {
        case .taskCheckbox:
            let tapSize = metrics.rem(NotesEditorMetrics.taskCheckboxTapSize)
            let controlMiddle = geometry.pairMiddles[id] ?? middle
            return NotesDecorationPlacement(
                point: CGPoint(x: -metrics.rem(NotesEditorMetrics.taskCheckboxTapSize
                                               - NotesEditorMetrics.taskCheckboxSize) / 2,
                               y: controlMiddle - tapSize / 2),
                anchor: .topLeading,
                proposal: ProposedViewSize(width: tapSize, height: tapSize))
        case .taskChips:
            let controlMiddle = geometry.pairMiddles[id] ?? middle
            if geometry.chipPlacement == .trailing {
                return NotesDecorationPlacement(
                    point: CGPoint(x: width, y: controlMiddle - chipHeight / 2),
                    anchor: .topTrailing,
                    proposal: ProposedViewSize(width: width, height: nil))
            }
            let inset = metrics.rem(NotesEditorMetrics.taskTextInset)
            return NotesDecorationPlacement(
                point: CGPoint(x: inset, y: text.maxY + metrics.spacing8),
                anchor: .topLeading,
                proposal: ProposedViewSize(width: max(width - inset, 0), height: nil))
        case .decisionNumber:
            return NotesDecorationPlacement(
                point: CGPoint(x: 0, y: middle - boxSize / 2),
                anchor: .topLeading,
                proposal: ProposedViewSize(width: nil, height: boxSize))
        case .decisionTime:
            return NotesDecorationPlacement(
                point: CGPoint(x: width, y: middle - chipHeight / 2),
                anchor: .topTrailing,
                proposal: ProposedViewSize(width: width, height: nil))
        case .bullet:
            let font = AppFonts.font(size: TranscriberTheme.textSize(NotesEditorMetrics.bodySize,
                                                                     factor: geometry.scale))
            return NotesDecorationPlacement(
                point: CGPoint(x: 0, y: line.map { $0.baseline - font.ascender } ?? frame.minY),
                anchor: .topLeading,
                proposal: .unspecified)
        case .divider:
            return NotesDecorationPlacement(
                point: CGPoint(x: 0, y: text.midY),
                anchor: .topLeading,
                proposal: ProposedViewSize(width: width, height: TranscriberTheme.hairline))
        case .rule:
            let under = ruleTargets[id] ?? id
            let bottom = geometry.blockBottoms[under]
            guard let bottom, rowRuleIsVisible(
                frame: geometry.frames[under], bottom: bottom, clipHeight: clipHeight)
            else { return hiddenPlacement(clipHeight: clipHeight) }
            return NotesDecorationPlacement(
                point: CGPoint(x: 0, y: bottom - TranscriberTheme.hairline),
                anchor: .topLeading,
                proposal: ProposedViewSize(width: width, height: TranscriberTheme.hairline))
        }
    }

    /// A row outside the clip keeps no rule that could stand alone above the next visible row.
    static func rowRuleIsVisible(frame: CGRect?, bottom: CGFloat?, clipHeight: CGFloat) -> Bool {
        guard let bottom, bottom > 0 else { return false }
        guard frame.map({ $0.maxY > 0 && $0.minY < clipHeight }) ?? true else { return false }
        return bottom - TranscriberTheme.hairline < clipHeight
    }

    /// An invisible rule keeps its identity without leaving a hairline or an accessibility frame.
    private static func hiddenPlacement(clipHeight: CGFloat) -> NotesDecorationPlacement {
        NotesDecorationPlacement(
            point: CGPoint(x: 0, y: clipHeight + 1_000_000),
            anchor: .topLeading,
            proposal: .zero)
    }
}

/// Describes all decoration content once. Geometry stays in the layout around this equatable view.
struct NotesDecorationRows: View, Equatable {
    let rows: [NotesDecorationRow]
    let isReadOnly: Bool
    let isLayoutDocument: Bool
    let counterScope: String
    let actions: NotesBlockDecorationActions

    static func == (left: Self, right: Self) -> Bool {
        left.rows == right.rows && left.isReadOnly == right.isReadOnly
            && left.isLayoutDocument == right.isLayoutDocument
    }

    var body: some View {
        let _ = PerformanceCounters.count(.notesDecorationRowsRuns, scope: counterScope)
        return ForEach(rows, id: \.input.blockID) { row in
            ForEach(row.parts, id: \.self) { part in
                decoration(part: part, input: row.input)
            }
        }
    }

    @ViewBuilder
    private func decoration(part: NotesBlockDecorationPart, input: NotesBlockDecorationInput) -> some View {
        if part == .taskChips, isLayoutDocument, let task = input.task,
           task.ownerSlug == nil, task.dueDate == nil, task.timestamp == nil {
            // A task of a template has no owner or date to assign, so its empty chips stay away.
            EmptyView()
        } else {
            NotesBlockDecorationView(part: part, input: input, actions: actions)
                .equatable()
                .transcriberPictureState(input.forcedPictureState)
                .allowsHitTesting(hitTests(part))
                .accessibilityHidden(part == .rule || part == .divider)
                .layoutValue(key: NotesDecorationKeyValue.self,
                             value: NotesDecorationKey(blockID: input.blockID, part: part))
        }
    }

    private func hitTests(_ part: NotesBlockDecorationPart) -> Bool {
        guard !isReadOnly else { return false }
        switch part {
        case .taskCheckbox, .taskChips, .decisionTime: return true
        case .decisionNumber, .bullet, .divider, .rule: return false
        }
    }
}

/// One cheap-to-compare piece of a block's overlay. The parent owns its placement and identity.
struct NotesBlockDecorationView: View, Equatable {
    let part: NotesBlockDecorationPart
    let input: NotesBlockDecorationInput
    let actions: NotesBlockDecorationActions

    static func == (left: Self, right: Self) -> Bool {
        left.part == right.part && left.input == right.input
    }

    var body: some View {
        let _ = PerformanceCounters.count(.notesDecorationRuns)
        // The block scope attributes a run to its row while the unscoped count measures the overlay.
        let _ = PerformanceCounters.count(.notesDecorationRuns, scope: input.blockID.uuidString)
        return content
    }

    private var metrics: TranscriberMetrics { TranscriberMetrics(factor: input.zoomFactor) }
    private func scaled(_ points: CGFloat) -> CGFloat { metrics.rem(points) }

    @ViewBuilder
    private var content: some View {
        switch part {
        case .taskCheckbox:
            let checked = input.isChecked
            Button {
                actions.toggleTask(input.blockID)
            } label: {
                NotesTickFace(isOn: checked)
                    .frame(width: scaled(NotesEditorMetrics.taskCheckboxTapSize),
                           height: scaled(NotesEditorMetrics.taskCheckboxTapSize))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.transcriber(.quiet))
            .help(checked ? "Mark as not done" : "Mark as done")
            .accessibilityLabel(checked ? "Mark as not done" : "Mark as done")
        case .taskChips:
            TranscriberTaskChips(owner: input.ownerDisplayName,
                                 due: input.dueLabel,
                                 timestamp: input.timestamp?.display,
                                 isDone: input.isChecked,
                                 onOwner: { actions.openOwner(input.blockID) },
                                 onDue: { actions.openDue(input.blockID) },
                                 onTimestamp: { actions.seek(input.blockID) },
                                 reservesTime: input.reservesTime,
                                 playsTimes: input.playsTimes)
        case .decisionNumber:
            NotesListSign(mark: .number(input.number ?? 1))
                .frame(height: scaled(NotesEditorMetrics.taskCheckboxSize))
        case .decisionTime:
            if let timestamp = input.timestamp {
                TranscriberTimeLink(time: timestamp.display,
                                    verb: input.playsTimes ? .play : .seek,
                                    showsGlyph: input.playsTimes,
                                    isChip: true,
                                    action: { actions.seek(input.blockID) })
            } else {
                EmptyView()
            }
        case .bullet:
            NotesListSign(mark: .bullet)
        case .divider:
            Rectangle()
                .fill(TranscriberTheme.listBorder)
        case .rule:
            Rectangle()
                .fill(TranscriberTheme.listHairline)
        }
    }
}

extension PerformanceCounters.Name {
    /// The controller restyled the page because a width dependent style changed.
    static let notesEditorRestyles = PerformanceCounters.Name(rawValue: "notesEditorRestyles")
    /// One equatable block decoration described its content again.
    static let notesDecorationRuns = PerformanceCounters.Name(rawValue: "notesDecorationRuns")
    /// The single equatable list of decoration rows described its content again.
    static let notesDecorationRowsRuns = PerformanceCounters.Name(rawValue: "notesDecorationRowsRuns")
}
