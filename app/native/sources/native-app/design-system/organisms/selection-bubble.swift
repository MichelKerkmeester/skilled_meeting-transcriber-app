// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Selection Bubble
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The bar over selected notes text in a column with room for it: the block type, the inline marks,
// both lists, More formatting and Ask in one row, and the four writing skills in a second one. A
// narrower column takes `TranscriberNotesToolbar`: the first row in the same order, with Ask and its
// word at the end, and the skills with their words at the head of its More formatting.
import SwiftUI

// MARK: - 1. MODEL

enum SelectionBubbleMark: String, CaseIterable, Equatable, Sendable {
    case bold
    case italic
    case underline
    case strikethrough
    case inlineCode
    case link

    var title: String {
        switch self {
        case .bold: return "Bold"
        case .italic: return "Italic"
        case .underline: return "Underline"
        case .strikethrough: return "Strikethrough"
        case .inlineCode: return "Inline code"
        case .link: return "Link"
        }
    }

    var notesStyle: NotesInlineStyle {
        switch self {
        case .bold: return .bold
        case .italic: return .italic
        case .underline: return .underline
        case .strikethrough: return .strikethrough
        case .inlineCode: return .inlineCode
        case .link: return []
        }
    }
}

enum SelectionBubbleSkill: String, CaseIterable, Equatable, Sendable {
    case improveWriting
    case proofread
    case shorten
    case makeActionItem

    var title: String {
        switch self {
        case .improveWriting: return "Improve writing"
        case .proofread: return "Proofread"
        case .shorten: return "Shorten"
        case .makeActionItem: return "Make action item"
        }
    }

    var writingSkill: NotesWritingSkill? {
        switch self {
        case .improveWriting: return .improveWriting
        case .proofread: return .proofread
        case .shorten: return .shorten
        case .makeActionItem: return nil
        }
    }
}

struct SelectionBubbleModel: Equatable, Sendable {
    var blockType: NotesToolbarBlockType = .text
    var activeMarks: Set<SelectionBubbleMark> = []
    var skills: [SelectionBubbleSkill] = SelectionBubbleSkill.allCases
    var isVisible = false
    var isPending = false
    var reduceMotion = false

    var blockTypeTitle: String { blockType.title }
    var width: CGFloat { NotesEditorMetrics.selectionBubbleWidth }
    var showsSkills: Bool { !skills.isEmpty }
}

// MARK: - 2. SELECTION BUBBLE VIEW

struct TranscriberSelectionBubble: View {
    let model: SelectionBubbleModel
    let onBlockType: () -> Void
    let onMark: (SelectionBubbleMark) -> Void
    let onAsk: () -> Void
    let onSkill: (SelectionBubbleSkill) -> Void
    /// Turns the selected lines into a bulleted or a numbered list.
    var onList: (NotesToolbarBlockType) -> Void = { _ in }
    var onMore: () -> Void = {}

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: rem(NotesEditorMetrics.bubbleGlyphGap)) {
                blockTypeButton
                bubbleDivider
                ForEach(SelectionBubbleMark.allCases, id: \.self) { mark in
                    markButton(mark)
                }
                bubbleDivider
                listButton(.bulletedList)
                listButton(.numberedList)
                moreButton
                Spacer(minLength: 0)
                bubbleDivider
                askButton
            }
            .padding(.horizontal, rem(NotesEditorMetrics.selectionBubblePaddingX))
            .frame(height: rem(NotesEditorMetrics.selectionBubbleRowHeight))
            if model.showsSkills {
                Rectangle()
                    .fill(TranscriberTheme.listHairline)
                    .frame(height: TranscriberTheme.hairline)
                    .accessibilityHidden(true)
                HStack(spacing: 0) {
                    ForEach(Array(model.skills.enumerated()), id: \.element) { index, skill in
                        if index > 0 { Spacer(minLength: 0) }
                        skillButton(skill)
                    }
                }
                .padding(.horizontal, rem(NotesEditorMetrics.selectionBubblePaddingX))
                .frame(height: rem(NotesEditorMetrics.selectionBubbleSkillsRowHeight))
            }
        }
        .padding(.vertical, rem(NotesEditorMetrics.selectionBubblePaddingY))
        .frame(width: rem(NotesEditorMetrics.selectionBubbleWidth))
        .background(TranscriberTheme.backgroundRaised,
                    in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.selectionBubbleCorner)))
        .overlay {
            RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.selectionBubbleCorner))
                .strokeBorder(TranscriberTheme.listBorder, lineWidth: TranscriberTheme.hairline)
                .allowsHitTesting(false)
        }
        .transcriberElevation(.floating)
        .opacity(model.isVisible ? 1 : 0)
        .allowsHitTesting(model.isVisible)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Selection formatting")
    }

    private var bubbleDivider: some View {
        Rectangle()
            .fill(TranscriberTheme.listBorder)
            .frame(width: TranscriberTheme.hairline, height: TranscriberTheme.spacing16)
            .accessibilityHidden(true)
    }

    private var blockTypeButton: some View {
        Button(action: onBlockType) {
            HStack(spacing: TranscriberTheme.spacing4) {
                Text(model.blockTypeTitle)
                    .font(TranscriberTheme.font(size: NotesEditorMetrics.toolbarFontSize, weight: .medium))
                TranscriberIcon(.caretDown, size: rem(NotesEditorMetrics.dueChipGlyphSize))
            }
            .foregroundStyle(TranscriberTheme.textPrimary)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, rem(NotesEditorMetrics.toolbarPaddingX))
            .frame(height: rem(NotesEditorMetrics.bubbleButtonHeight))
            .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet))
        .help("Turn this block into another type")
        .accessibilityLabel("Block type, \(model.blockTypeTitle)")
        .accessibilityIdentifier("selection-bubble-block-type")
    }

    private func markButton(_ mark: SelectionBubbleMark) -> some View {
        let shortcut = NotesToolbarMark(rawValue: mark.rawValue)?.shortcut
        return glyphButton(id: mark.rawValue, title: mark.title, help: shortcut.map { "\(mark.title) (\($0))" },
                           isActive: model.activeMarks.contains(mark), action: { onMark(mark) }) { markGlyph(mark) }
    }

    private func listButton(_ type: NotesToolbarBlockType) -> some View {
        glyphButton(id: type.rawValue, title: type.menuTitle, isActive: model.blockType == type, action: { onList(type) }) {
            TranscriberStoredIcon(symbol: type.symbol ?? "", size: rem(NotesEditorMetrics.toolbarIconSize))
        }
    }

    private var moreButton: some View {
        glyphButton(id: "more", title: "More formatting", isActive: false, action: onMore) {
            TranscriberStoredIcon(symbol: "ellipsis", size: rem(NotesEditorMetrics.toolbarIconSize))
        }
    }

    private func glyphButton<Glyph: View>(id: String, title: String, help: String? = nil, isActive: Bool,
                                          action: @escaping () -> Void, @ViewBuilder glyph: () -> Glyph) -> some View {
        Button(action: action) {
            glyph()
                .foregroundStyle(isActive ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
                .frame(width: rem(NotesEditorMetrics.bubbleGlyphButtonWidth), height: rem(NotesEditorMetrics.bubbleButtonHeight))
                .background(isActive ? TranscriberTheme.surfaceSelected : Color.clear,
                            in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.bubbleButtonCorner)))
                .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet))
        .help(help ?? title)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isActive ? .isSelected : [])
        .accessibilityIdentifier("selection-bubble-\(id)")
    }

    @ViewBuilder
    private func markGlyph(_ mark: SelectionBubbleMark) -> some View {
        switch mark {
        case .bold:
            Text("B").font(TranscriberTheme.font(size: NotesEditorMetrics.toolbarFontSize, weight: .semibold))
        case .italic:
            Text("I").font(TranscriberTheme.font(size: NotesEditorMetrics.toolbarFontSize, weight: .medium)).italic()
        case .underline:
            Text("U").font(TranscriberTheme.font(size: NotesEditorMetrics.toolbarFontSize, weight: .medium)).underline()
        case .strikethrough:
            Text("S").font(TranscriberTheme.font(size: NotesEditorMetrics.toolbarFontSize, weight: .medium)).strikethrough()
        case .inlineCode:
            Text("</>").lineLimit(1).fixedSize().font(TranscriberTheme.font(size: NotesEditorMetrics.dueChipFontSize, weight: .medium, design: .monospaced))
        case .link:
            TranscriberIcon(.linkSimple, size: rem(NotesEditorMetrics.toolbarIconSize))
        }
    }

    private var askButton: some View {
        Button(action: onAsk) {
            HStack(spacing: TranscriberTheme.spacing4) {
                TranscriberIcon(.chatCircleDots, size: rem(NotesEditorMetrics.toolbarIconSize))
                Text("Ask")
                    .font(TranscriberTheme.font(size: NotesEditorMetrics.toolbarFontSize, weight: .medium))
            }
            .foregroundStyle(TranscriberTheme.textSecondary)
            .padding(.horizontal, rem(NotesEditorMetrics.bubbleButtonPaddingX))
            .frame(height: rem(NotesEditorMetrics.bubbleButtonHeight))
            .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet))
        .help("Ask about the selected text")
        .accessibilityLabel("Ask")
        .accessibilityIdentifier("selection-bubble-ask")
    }

    private func skillButton(_ skill: SelectionBubbleSkill) -> some View {
        Button {
            onSkill(skill)
        } label: {
            HStack(spacing: TranscriberTheme.spacing4) {
                if skill == .improveWriting {
                    TranscriberIcon(.sparkle, size: rem(NotesEditorMetrics.dueChipGlyphSize))
                }
                if skill == .makeActionItem {
                    TranscriberIcon(.checkSquare, size: rem(NotesEditorMetrics.dueChipGlyphSize))
                }
                Text(skill.title)
                    .lineLimit(1)
                    .fixedSize()
                    .font(TranscriberTheme.font(size: NotesEditorMetrics.suggestionTitleSize, weight: .medium))
            }
            .foregroundStyle(TranscriberTheme.textSecondary)
            .padding(.horizontal, rem(NotesEditorMetrics.bubbleButtonPaddingX))
            .frame(height: rem(NotesEditorMetrics.bubbleButtonHeight))
            .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet))
        .disabled(model.isPending)
        .help(skill.title)
        .accessibilityLabel(skill.title)
        .accessibilityIdentifier("selection-bubble-skill-\(skill.rawValue)")
    }
}
