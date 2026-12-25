// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Block Handle
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The hover and keyboard-focus strip at the left of a notes block: `+` opens the block
// inserter and the six-dot grip opens the block action menu or starts a drag.
import SwiftUI

// MARK: - 1. HANDLE LOGIC

enum NotesBlockHandleLogic {
    static let insertLabel = "Insert block"
    static let actionsLabel = "Block actions"

    static func showsStrip(isHovering: Bool, isFocused: Bool, isPanelOpen: Bool) -> Bool {
        isHovering || isFocused || isPanelOpen
    }

    static func accessibilityLabel(for action: String, blockName: String) -> String {
        let trimmed = blockName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? action : "\(action), \(trimmed)"
    }
}

// MARK: - 2. BLOCK HANDLE VIEW

struct TranscriberBlockHandle: View {
    var blockName: String = ""
    var isVisible = true
    var isActive = false
    /// Off where the margin holds the grip alone.
    var showsInsert = true
    /// True beside the block with the caret, where the handle stands all the time and stays in the
    /// background. Under the pointer it is one step brighter.
    var isQuiet = false
    let onInsert: () -> Void
    let onActions: () -> Void
    var onGripDragChanged: ((CGSize) -> Void)? = nil
    var onGripDragEnded: ((CGSize) -> Void)? = nil
    var reduceMotion: Bool = false
    @State private var isGripDragging = false

    init(blockName: String = "", isVisible: Bool = true, isActive: Bool = false,
         showsInsert: Bool = true, isQuiet: Bool = false,
         onInsert: @escaping () -> Void, onActions: @escaping () -> Void,
         onGripDragChanged: ((CGSize) -> Void)? = nil,
         onGripDragEnded: ((CGSize) -> Void)? = nil,
         reduceMotion: Bool = false) {
        self.blockName = blockName
        self.isVisible = isVisible
        self.isActive = isActive
        self.showsInsert = showsInsert
        self.isQuiet = isQuiet
        self.onInsert = onInsert
        self.onActions = onActions
        self.onGripDragChanged = onGripDragChanged
        self.onGripDragEnded = onGripDragEnded
        self.reduceMotion = reduceMotion
    }

    var body: some View {
        HStack(spacing: 0) {
            if showsInsert { insertButton }
            gripButton
        }
        .padding(.vertical, rem(NotesEditorMetrics.handlePaddingY))
        .frame(width: rem(showsInsert ? NotesEditorMetrics.handleStripWidth : NotesEditorMetrics.handleGripWidth))
        .opacity(isVisible ? 1 : 0)
        .allowsHitTesting(isVisible)
        .animation(.easeOut(duration: NotesBlockMotion.revealDuration(reduceMotion: reduceMotion)), value: isVisible)
        .accessibilityElement(children: .contain)
    }

    private var restInk: Color { isQuiet ? TranscriberTheme.textTertiary : TranscriberTheme.textSecondary }

    private var insertButton: some View {
        Button(action: onInsert) {
            TranscriberIcon(.plus, size: rem(NotesEditorMetrics.handleIconSize))
                .foregroundStyle(restInk)
                .frame(width: rem(NotesEditorMetrics.handleStripWidth / 2),
                       height: rem(NotesEditorMetrics.handleControlSize))
                .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet))
        .help(NotesBlockHandleLogic.insertLabel)
        .accessibilityLabel(NotesBlockHandleLogic.accessibilityLabel(
            for: NotesBlockHandleLogic.insertLabel, blockName: blockName))
    }

    private var gripButton: some View {
        Button(action: onActions) {
            TranscriberGripDots()
                .foregroundStyle(isActive ? TranscriberTheme.textPrimary : restInk)
                .frame(width: rem(showsInsert ? NotesEditorMetrics.handleStripWidth / 2 : NotesEditorMetrics.handleGripWidth),
                       height: rem(NotesEditorMetrics.handleControlSize))
                .background(isActive ? TranscriberTheme.surfaceSelected : Color.clear,
                            in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.handleCorner)))
                .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet))
        .help(NotesBlockHandleLogic.actionsLabel)
        .accessibilityLabel(NotesBlockHandleLogic.accessibilityLabel(
            for: NotesBlockHandleLogic.actionsLabel, blockName: blockName))
        .highPriorityGesture(
            DragGesture(minimumDistance: 2)
                .onChanged { value in
                    isGripDragging = true
                    onGripDragChanged?(value.translation)
                }
                .onEnded { value in
                    isGripDragging = false
                    onGripDragEnded?(value.translation)
                }
        )
        .dragHandCursor(isDragging: $isGripDragging, isVisible: isVisible)
    }
}

// MARK: - 3. GRIP GLYPH

/// The six dots that say a thing can be dragged, on a notes block or a sidebar row.
struct TranscriberGripDots: View {
    var body: some View {
        VStack(spacing: rem(NotesEditorMetrics.handleGripDotSize)) {
            ForEach(0..<3, id: \.self) { _ in
                HStack(spacing: rem(NotesEditorMetrics.handleGripDotSize)) {
                    Circle().frame(width: rem(NotesEditorMetrics.handleGripDotSize),
                                   height: rem(NotesEditorMetrics.handleGripDotSize))
                    Circle().frame(width: rem(NotesEditorMetrics.handleGripDotSize),
                                   height: rem(NotesEditorMetrics.handleGripDotSize))
                }
            }
        }
        .accessibilityHidden(true)
    }
}
