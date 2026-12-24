// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Notes Toolbar
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The compact formatting bar that floats over a text selection in the notes document. It shows
// only while text is selected, so empty and unfocused notes carry no chrome. It keeps the order of
// the first row of the two-row bar, and the writing skills lead its More formatting panel, where
// each stands with its word. It never draws past its column: when room is short, tools move into
// that panel one step at a time, so every command stays visible or one click away there.
import AppKit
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
        case .text: return "textformat"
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

    /// The key that runs the mark on selected text, with Command. The notes answer it and the help text
    /// names it from here, so the two never differ.
    private var keys: (letter: String, isShifted: Bool) {
        switch self {
        case .bold: return ("b", false)
        case .italic: return ("i", false)
        case .underline: return ("u", false)
        case .strikethrough: return ("s", true)
        case .inlineCode: return ("e", false)
        case .link: return ("k", false)
        }
    }

    /// The key a row or a help text names. Command-K opens Actions everywhere else on the page, so
    /// the link names none, although it still answers the key on selected text.
    var shortcut: String? {
        self == .link ? nil : (keys.isShifted ? "⇧" : "") + "⌘" + keys.letter.uppercased()
    }

    /// The mark a key press asks for, if it asks for one.
    init?(keysOf event: NSEvent) {
        let flags = event.modifierFlags.intersection([.command, .control, .option, .shift])
        guard flags.contains(.command), flags.isDisjoint(with: [.control, .option]),
              let letter = event.charactersIgnoringModifiers?.lowercased(),
              let mark = Self.allCases.first(where: { $0.keys.letter == letter && $0.keys.isShifted == flags.contains(.shift) }) else { return nil }
        self = mark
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
    /// A writing skill in the More formatting panel of a narrow bar.
    case skill(SelectionBubbleSkill)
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
        case .skill(let skill): return "skill-\(skill.rawValue)"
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
        case .improve: return SelectionBubbleSkill.improveWriting.title
        case .skill(let skill): return skill.title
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
    /// Set on a compact page. No word leaves the bar there: a word goes only with its control, into
    /// More formatting, which writes it out.
    var isCompact = false
    var isImproving = false
    var isAskEnabled = true
    /// How many further commands a short column moved into More, from the front of `overflowOrder`.
    var overflowStep = 0
    /// False under a bar that shows the writing skills in a row of their own.
    var listsSkillsInMore = true
    /// False for a template layout, which has no meeting to ask about, to improve against or to time.
    var showsMeetingActions = true

    /// The order tools leave the bar for More where the column is too narrow for all of them. The
    /// block type, More formatting and Ask stay on the bar in every column the page can draw.
    static let overflowOrder: [NotesToolbarCommand] = [
        .insertBlock(.numberedList), .insertBlock(.bulletedList), .mark(.link), .mark(.inlineCode),
        .mark(.strikethrough), .mark(.underline), .mark(.italic), .mark(.bold),
    ]

    /// The bars a column can hold, widest first.
    var fittingSteps: [NotesToolbarModel] {
        (overflowStep...Self.overflowOrder.count).map { count in
            var step = self
            step.overflowStep = count
            return step
        }
    }

    /// The floating bar's groups in drawing order: block type, inline marks, the lists with More
    /// formatting, Ask. Undo and redo stay on the keyboard and the Edit menu, so the bar stays one
    /// short row.
    var groups: [[NotesToolbarCommand]] {
        let moved = Self.overflowOrder.prefix(overflowStep)
        let every: [[NotesToolbarCommand]] = [
            [.blockType(blockType)],
            NotesToolbarMark.allCases.map { .mark($0) },
            [.insertBlock(.bulletedList), .insertBlock(.numberedList), .moreFormatting],
            showsMeetingActions ? [.ask] : [],
        ]
        return every
            .map { group in group.filter { !moved.contains($0) } }
            .filter { !$0.isEmpty }
    }

    var primaryCommands: [NotesToolbarCommand] {
        groups.flatMap { $0 }
    }

    /// The block commands the bar folds into More formatting, so each one stays one click away.
    var overflowCommands: [NotesToolbarCommand] {
        skillCommands + Array(Self.overflowOrder.prefix(overflowStep))
            + [.insertBlock(.todo), .insertBlock(.quote), .insertBlock(.callout), .insertBlock(.divider)]
            + (showsMeetingActions ? [.insertTimestamp] : [])
    }

    /// The writing skills, which lead More formatting. Improve writing has a command of its own. A
    /// bar with a row of skills draws them there instead.
    private var skillCommands: [NotesToolbarCommand] {
        guard listsSkillsInMore, showsMeetingActions else { return [] }
        return [.improve] + SelectionBubbleSkill.allCases.filter { $0 != .improveWriting }.map { .skill($0) }
    }

    var allCommands: [NotesToolbarCommand] {
        primaryCommands + overflowCommands
    }

    func isEnabled(_ command: NotesToolbarCommand) -> Bool {
        switch command {
        case .undo: return canUndo
        case .redo: return canRedo
        case .ask: return isAskEnabled
        // One suggestion at a time. A new action item asks no model.
        case .improve: return !isImproving
        case .skill(let skill): return skill.writingSkill == nil || !isImproving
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
        func action(_ command: NotesToolbarCommand) -> TranscriberAction {
            if case .insertBlock(let type) = command {
                return TranscriberAction(id: Self.overflowID(command), title: type.menuTitle,
                                    symbol: type.symbol ?? "", badges: type.badge.map { [TranscriberActionBadge(text: $0)] } ?? [])
            }
            var badges: [TranscriberActionBadge] = []
            if case .mark(let mark) = command, let shortcut = mark.shortcut {
                badges = [TranscriberActionBadge(text: shortcut)]
            }
            return TranscriberAction(id: Self.overflowID(command), title: command.accessibilityLabel,
                                symbol: Self.overflowSymbol(command), isEnabled: isEnabled(command), badges: badges)
        }
        let skills = skillCommands
        let formatting = overflowCommands.filter { !skills.contains($0) }
        return (skills.isEmpty ? [] : [TranscriberActionSection(id: "writing", title: "Writing", actions: skills.map(action))])
            + [TranscriberActionSection(id: "more-formatting", title: "More formatting", actions: formatting.map(action))]
    }

    static func overflowID(_ command: NotesToolbarCommand) -> String {
        if case .insertBlock(let type) = command { return "overflow-\(type.rawValue)" }
        return "overflow-\(command.id)"
    }

    private static func overflowSymbol(_ command: NotesToolbarCommand) -> String {
        switch command {
        case .insertTimestamp: return "clock"
        case .improve, .skill(.improveWriting): return "sparkle"
        case .skill(.proofread): return "checkmark.circle"
        case .skill(.shorten): return "scissors"
        case .skill(.makeActionItem): return "checkmark.square"
        case .mark(.bold): return "bold"
        case .mark(.italic): return "italic"
        case .mark(.underline): return "underline"
        case .mark(.strikethrough): return "strikethrough"
        case .mark(.inlineCode): return "chevron.left.forwardslash.chevron.right"
        case .mark(.link): return "link"
        default: return "ellipsis"
        }
    }
}

// MARK: - 2. TOOLBAR VIEW

struct TranscriberNotesToolbar: View {
    let model: NotesToolbarModel
    /// Runs before More opens, with the model of the row on screen, whose hidden commands the panel lists.
    var onMore: (NotesToolbarModel) -> Void = { _ in }
    let onCommand: (NotesToolbarCommand) -> Void

    var body: some View {
        // The first bar that fits is drawn. The narrowest stays when none does.
        ViewThatFits(in: .horizontal) {
            ForEach(Array(model.fittingSteps.enumerated()), id: \.offset) { _, step in
                row(step)
            }
        }
        .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.toolbarCorner)))
        .overlay {
            RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.toolbarCorner))
                .strokeBorder(TranscriberTheme.listBorder, lineWidth: TranscriberTheme.hairline)
                .allowsHitTesting(false)
        }
        .transcriberElevation(.floating)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Notes formatting")
    }

    private func row(_ step: NotesToolbarModel) -> some View {
        HStack(spacing: 0) {
            ForEach(Array(step.groups.enumerated()), id: \.offset) { index, group in
                if index > 0 {
                    Rectangle()
                        .fill(TranscriberTheme.listBorder)
                        .frame(width: TranscriberTheme.hairline, height: rem(NotesEditorMetrics.toolbarSeparatorHeight))
                        .padding(.horizontal, rem(NotesEditorMetrics.toolbarSeparatorGap / 2))
                        .accessibilityHidden(true)
                }
                HStack(spacing: TranscriberTheme.spacing2) {
                    ForEach(group, id: \.self) { command in
                        button(for: command, in: step)
                    }
                }
            }
        }
        .padding(.horizontal, rem(NotesEditorMetrics.toolbarPaddingX))
        .frame(height: rem(NotesEditorMetrics.toolbarHeight))
        .fixedSize()
    }

    private func button(for command: NotesToolbarCommand, in step: NotesToolbarModel) -> some View {
        let enabled = step.isEnabled(command)
        let active = step.isActive(command)
        let ink: Color = enabled ? (active ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary) : TranscriberTheme.textTertiary
        return Button {
            if command == .moreFormatting { onMore(step) }
            onCommand(command)
        } label: {
            HStack(spacing: TranscriberTheme.spacing4) {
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
            .frame(minWidth: rem(NotesEditorMetrics.toolbarButtonMinimumWidth))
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
            case .numberedList: TranscriberStoredIcon(symbol: "list.number", size: rem(NotesEditorMetrics.toolbarIconSize))
            case .todo: TranscriberIcon(.listChecks, size: rem(NotesEditorMetrics.toolbarIconSize))
            case .quote: TranscriberIcon(.quotes, size: rem(NotesEditorMetrics.toolbarIconSize))
            case .callout: TranscriberIcon(.chatText, size: rem(NotesEditorMetrics.toolbarIconSize))
            case .divider: TranscriberStoredIcon(symbol: "minus", size: rem(NotesEditorMetrics.toolbarIconSize))
            default: TranscriberIcon(.textAa, size: rem(NotesEditorMetrics.toolbarIconSize))
            }
        case .insertTimestamp:
            TranscriberIcon(.clock, size: rem(NotesEditorMetrics.toolbarIconSize))
        // The skills stand in More formatting, which draws its own rows.
        case .improve, .skill:
            EmptyView()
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
            Text("</>").lineLimit(1).fixedSize().font(TranscriberTheme.font(size: NotesEditorMetrics.dueChipFontSize, weight: .medium, design: .monospaced))
        case .link:
            TranscriberIcon(.linkSimple, size: rem(NotesEditorMetrics.toolbarIconSize))
        }
    }

    private func textLabel(for command: NotesToolbarCommand) -> String? {
        command == .ask ? "Ask" : nil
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
