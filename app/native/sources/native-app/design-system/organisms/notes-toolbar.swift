// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Notes Toolbar
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The persistent formatting toolbar above the notes document. Every control stays visible and
// clickable, and at the narrow column the hidden block commands move into the More formatting
// panel so no command is reachable only by a shortcut.
import SwiftUI

// MARK: - 1. COMMANDS AND MODEL

enum NotesToolbarBlockType: String, CaseIterable, Equatable, Sendable {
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

    var title: String {
        switch self {
        case .text: return "Text"
        case .heading1: return "Heading 1"
        case .heading2: return "Heading 2"
        case .heading3: return "Heading 3"
        case .bulletedList: return "Bulleted"
        case .numberedList: return "Numbered"
        case .todo: return "To-do"
        case .quote: return "Quote"
        case .callout: return "Callout"
        case .codeBlock: return "Code"
        case .toggle: return "Toggle"
        case .divider: return "Divider"
        }
    }

    var menuTitle: String {
        switch self {
        case .heading1: return "H1 Heading 1"
        case .heading2: return "H2 Heading 2"
        case .heading3: return "H3 Heading 3"
        case .bulletedList: return "Bulleted list"
        case .numberedList: return "Numbered list"
        case .codeBlock: return "Code block"
        default: return title
        }
    }

    var badge: String? {
        switch self {
        case .heading1: return "#"
        case .heading2: return "##"
        case .heading3: return "###"
        case .bulletedList: return "-"
        case .numberedList: return "1."
        case .todo: return "[]"
        case .codeBlock: return "```"
        case .divider: return "---"
        case .text, .quote, .callout, .toggle: return nil
        }
    }

    var symbol: String? {
        switch self {
        case .text: return "text"
        case .heading1, .heading2, .heading3: return "text"
        case .bulletedList: return "list.bullet"
        case .numberedList: return "list.number"
        case .todo: return "checklist"
        case .quote: return "text.quote"
        case .callout: return "exclamationmark.bubble"
        case .codeBlock: return "chevron.left.forwardslash.chevron.right"
        case .toggle: return "arrowtriangle.right"
        case .divider: return "minus"
        }
    }
}

enum NotesToolbarMark: String, CaseIterable, Equatable, Sendable {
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

    var shortcut: String? {
        switch self {
        case .bold: return "⌘B"
        case .italic: return "⌘I"
        case .underline: return "⌘U"
        case .strikethrough: return "⇧⌘S"
        case .inlineCode: return "⌘E"
        case .link: return "⌘K"
        }
    }
}

enum NotesToolbarCommand: Equatable, Hashable, Sendable {
    case undo
    case redo
    case blockType(NotesToolbarBlockType)
    case mark(NotesToolbarMark)
    case insertBlock(NotesToolbarBlockType)
    case insertTimestamp
    case improve
    case ask
    case moreFormatting

    var id: String {
        switch self {
        case .undo: return "undo"
        case .redo: return "redo"
        case .blockType: return "block-type"
        case .mark(let mark): return "mark-\(mark.rawValue)"
        case .insertBlock(let type): return "block-\(type.rawValue)"
        case .insertTimestamp: return "timestamp"
        case .improve: return "improve"
        case .ask: return "ask"
        case .moreFormatting: return "more-formatting"
        }
    }

    var accessibilityLabel: String {
        switch self {
        case .undo: return "Undo"
        case .redo: return "Redo"
        case .blockType(let type): return "Block type, \(type.title)"
        case .mark(let mark): return mark.title
        case .insertBlock(let type): return type.menuTitle
        case .insertTimestamp: return "Insert timestamp"
        case .improve: return "Improve"
        case .ask: return "Ask"
        case .moreFormatting: return "More formatting"
        }
    }
}

struct NotesToolbarModel: Equatable, Sendable {
    var blockType: NotesToolbarBlockType = .text
    var activeMarks: Set<NotesToolbarMark> = []
    var canUndo = true
    var canRedo = true
    var isCompact = false
    var isImproving = false
    var isAskEnabled = true

    static let hiddenWhenCompact: [NotesToolbarBlockType] = [.numberedList, .quote, .callout, .divider]

    var primaryCommands: [NotesToolbarCommand] {
        var commands: [NotesToolbarCommand] = [.undo, .redo, .blockType(blockType)]
        commands += NotesToolbarMark.allCases.map { .mark($0) }
        commands.append(.insertBlock(.bulletedList))
        if !isCompact { commands.append(.insertBlock(.numberedList)) }
        commands.append(.insertBlock(.todo))
        if !isCompact {
            commands.append(.insertBlock(.quote))
            commands.append(.insertBlock(.callout))
            commands.append(.insertBlock(.divider))
        }
        commands.append(.insertTimestamp)
        if isCompact { commands.append(.moreFormatting) }
        commands.append(.improve)
        commands.append(.ask)
        return commands
    }

    var overflowCommands: [NotesToolbarCommand] {
        NotesToolbarModel.hiddenWhenCompact.map { .insertBlock($0) }
    }

    var allCommands: [NotesToolbarCommand] {
        primaryCommands + (isCompact ? overflowCommands : [])
    }

    func isEnabled(_ command: NotesToolbarCommand) -> Bool {
        switch command {
        case .undo: return canUndo
        case .redo: return canRedo
        case .ask: return isAskEnabled
        default: return true
        }
    }

    func isActive(_ command: NotesToolbarCommand) -> Bool {
        switch command {
        case .mark(let mark): return activeMarks.contains(mark)
        case .insertBlock(.bulletedList): return blockType == .bulletedList
        case .insertBlock(.numberedList): return blockType == .numberedList
        case .insertBlock(.todo): return blockType == .todo
        case .insertBlock(.quote): return blockType == .quote
        case .insertBlock(.callout): return blockType == .callout
        case .insertBlock(.divider): return blockType == .divider
        default: return false
        }
    }

    var blockTypeChoices: [NotesToolbarBlockType] {
        NotesToolbarBlockType.allCases.filter { $0 != .divider }
    }

    /// The sections of the More formatting panel, built for the shared TranscriberActionPanel.
    var overflowSections: [TranscriberActionSection] {
        let actions = overflowCommands.compactMap { command -> TranscriberAction? in
            guard case .insertBlock(let type) = command else { return nil }
            return TranscriberAction(id: "overflow-\(type.rawValue)", title: type.menuTitle,
                                symbol: type.symbol ?? "", badges: type.badge.map { [TranscriberActionBadge(text: $0)] } ?? [])
        }
        return [TranscriberActionSection(id: "more-formatting", title: "More formatting", actions: actions)]
    }
}

// MARK: - 2. TOOLBAR VIEW

struct TranscriberNotesToolbar: View {
    let model: NotesToolbarModel
    let onCommand: (NotesToolbarCommand) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(groups.enumerated()), id: \.offset) { index, group in
                if index > 0 {
                    Rectangle()
                        .fill(TranscriberTheme.listBorder)
                        .frame(width: TranscriberTheme.hairline, height: rem(TranscriberTheme.spacing16))
                        .padding(.horizontal, rem(NotesEditorMetrics.toolbarSeparatorGap / 2))
                        .accessibilityHidden(true)
                }
                HStack(spacing: rem(TranscriberTheme.spacing2)) {
                    ForEach(group, id: \.self) { command in
                        button(for: command)
                    }
                }
            }
        }
        .padding(.horizontal, rem(NotesEditorMetrics.toolbarPaddingX))
        .frame(height: rem(NotesEditorMetrics.toolbarHeight))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.toolbarCorner)))
        .overlay {
            RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.toolbarCorner))
                .strokeBorder(TranscriberTheme.listBorder, lineWidth: TranscriberTheme.hairline)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Notes formatting")
    }

    private var groups: [[NotesToolbarCommand]] {
        let commands = model.primaryCommands
        var result: [[NotesToolbarCommand]] = []
        func choose(_ predicate: (NotesToolbarCommand) -> Bool) {
            let group = commands.filter(predicate)
            if !group.isEmpty { result.append(group) }
        }
        choose { $0 == .undo || $0 == .redo }
        choose { if case .blockType = $0 { return true }; return false }
        choose { if case .mark = $0 { return true }; return false }
        choose {
            switch $0 {
            case .insertBlock, .insertTimestamp, .moreFormatting: return true
            default: return false
            }
        }
        choose { $0 == .improve || $0 == .ask }
        return result
    }

    private func button(for command: NotesToolbarCommand) -> some View {
        let enabled = model.isEnabled(command)
        let active = model.isActive(command)
        let ink: Color = enabled ? (active ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary) : TranscriberTheme.textTertiary
        return Button {
            onCommand(command)
        } label: {
            HStack(spacing: rem(TranscriberTheme.spacing4)) {
                glyph(for: command)
                if let label = textLabel(for: command) {
                    Text(label)
                        .font(TranscriberTheme.font(size: NotesEditorMetrics.toolbarFontSize, weight: .medium))
                        .lineLimit(1)
                }
                if case .blockType = command {
                    TranscriberIcon(.caretDown, size: rem(NotesEditorMetrics.dueChipGlyphSize))
                }
            }
            .foregroundStyle(ink)
            .padding(.horizontal, rem(NotesEditorMetrics.toolbarButtonPaddingX))
            .frame(height: rem(NotesEditorMetrics.toolbarButtonHeight))
            .background(active ? TranscriberTheme.surfaceSelected : Color.clear,
                        in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.toolbarButtonCorner)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet))
        .disabled(!enabled)
        .help(helpText(for: command))
        .accessibilityLabel(command.accessibilityLabel)
        .accessibilityAddTraits(active ? .isSelected : [])
        .accessibilityIdentifier("notes-toolbar-\(command.id)")
    }

    @ViewBuilder
    private func glyph(for command: NotesToolbarCommand) -> some View {
        switch command {
        case .undo:
            TranscriberIcon(.arrowCounterClockwise, size: rem(NotesEditorMetrics.toolbarIconSize))
        case .redo:
            TranscriberIcon(.arrowClockwise, size: rem(NotesEditorMetrics.toolbarIconSize))
        case .blockType(let type):
            Text(type.title)
                .font(TranscriberTheme.font(size: NotesEditorMetrics.toolbarFontSize, weight: .medium))
        case .mark(let mark):
            markGlyph(mark)
        case .insertBlock(let type):
            switch type {
            case .bulletedList: TranscriberIcon(.listBullets, size: rem(NotesEditorMetrics.toolbarIconSize))
            case .numberedList: TranscriberIcon(.list, size: rem(NotesEditorMetrics.toolbarIconSize))
            case .todo: TranscriberIcon(.listChecks, size: rem(NotesEditorMetrics.toolbarIconSize))
            case .quote: TranscriberIcon(.quotes, size: rem(NotesEditorMetrics.toolbarIconSize))
            case .callout: TranscriberIcon(.chatText, size: rem(NotesEditorMetrics.toolbarIconSize))
            case .divider: TranscriberStoredIcon(symbol: "minus", size: rem(NotesEditorMetrics.toolbarIconSize))
            default: TranscriberIcon(.textAa, size: rem(NotesEditorMetrics.toolbarIconSize))
            }
        case .insertTimestamp:
            TranscriberIcon(.clock, size: rem(NotesEditorMetrics.toolbarIconSize))
        case .improve:
            TranscriberIcon(.sparkle, size: rem(NotesEditorMetrics.toolbarIconSize))
        case .ask:
            TranscriberIcon(.chatCircleDots, size: rem(NotesEditorMetrics.toolbarIconSize))
        case .moreFormatting:
            TranscriberStoredIcon(symbol: "ellipsis", size: rem(NotesEditorMetrics.toolbarIconSize))
        }
    }

    @ViewBuilder
    private func markGlyph(_ mark: NotesToolbarMark) -> some View {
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
            Text("</>").font(TranscriberTheme.font(size: NotesEditorMetrics.dueChipFontSize, weight: .medium, design: .monospaced))
        case .link:
            TranscriberIcon(.linkSimple, size: rem(NotesEditorMetrics.toolbarIconSize))
        }
    }

    private func textLabel(for command: NotesToolbarCommand) -> String? {
        switch command {
        case .improve: return "Improve"
        case .ask: return "Ask"
        default: return nil
        }
    }

    private func helpText(for command: NotesToolbarCommand) -> String {
        switch command {
        case .mark(let mark):
            return mark.shortcut.map { "\(mark.title) (\($0))" } ?? mark.title
        default:
            return command.accessibilityLabel
        }
    }
}
