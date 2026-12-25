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
/// deliberately do not appear here. The editor applies those outside the equatable view.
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

enum NotesBlockDecorationPart: Equatable {
    case taskCheckbox
    case taskChips
    case decisionNumber
    case decisionTime
    case bullet
    case divider
    case rule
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
        return content.transcriberPictureState(input.forcedPictureState)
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
}
