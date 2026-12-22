// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Page Actions
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The always-visible action row beside a page title: a quiet 15 point title at the leading
// edge and labelled buttons at the trailing edge, each with its glyph and at least a 28 point
// hit target. A page uses it for the actions that must stay clickable without a shortcut menu.
import SwiftUI

// MARK: - 1. ACTION MODEL

enum PageActionEmphasis: Equatable, Sendable {
    case standard
    case tinted
}

struct TranscriberPageAction: Identifiable {
    let id: String
    let title: String
    var symbol: String? = nil
    var showsChevron = false
    var emphasis: PageActionEmphasis = .standard
    var isEnabled = true
    var help: String? = nil
    var action: () -> Void = {}

    init(id: String, title: String, symbol: String? = nil, showsChevron: Bool = false,
         emphasis: PageActionEmphasis = .standard, isEnabled: Bool = true, help: String? = nil,
         action: @escaping () -> Void = {}) {
        self.id = id
        self.title = title
        self.symbol = symbol
        self.showsChevron = showsChevron
        self.emphasis = emphasis
        self.isEnabled = isEnabled
        self.help = help
        self.action = action
    }
}

// MARK: - 2. PAGE ACTIONS VIEW

struct TranscriberPageActions: View {
    var title: String? = nil
    let actions: [TranscriberPageAction]
    /// A caller that places the row inside its own tab line passes that line's height.
    var rowHeight: CGFloat? = nil

    var body: some View {
        HStack(spacing: rem(NotesEditorMetrics.pageActionsGap)) {
            if let title, !title.isEmpty {
                Text(title)
                    .font(TranscriberTheme.font(size: NotesEditorMetrics.headingSize, weight: .semibold))
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .lineLimit(1)
                Spacer(minLength: rem(TranscriberTheme.spacing8))
            }
            ForEach(actions) { action in
                actionButton(action)
            }
        }
        .padding(.horizontal, rem(NotesEditorMetrics.pageActionsPaddingX))
        .frame(height: rem(rowHeight ?? (title == nil ? NotesEditorMetrics.pageActionHeight : NotesEditorMetrics.pageActionsRowHeight)))
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func actionButton(_ action: TranscriberPageAction) -> some View {
        let ink: Color = action.isEnabled
            ? (action.emphasis == .tinted ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
            : TranscriberTheme.textTertiary
        return Button(action: action.action) {
            HStack(spacing: rem(NotesEditorMetrics.pageActionGap)) {
                if let symbol = action.symbol {
                    TranscriberStoredIcon(symbol: symbol, size: rem(NotesEditorMetrics.pageActionGlyphSize))
                }
                Text(action.title)
                    .font(TranscriberTheme.font(size: NotesEditorMetrics.pageActionFontSize, weight: .medium))
                    .lineLimit(1)
                if action.showsChevron {
                    TranscriberIcon(.caretDown, size: rem(NotesEditorMetrics.dueChipGlyphSize))
                }
            }
            .foregroundStyle(ink)
            .padding(.horizontal, rem(NotesEditorMetrics.pageActionPaddingX))
            .frame(height: rem(NotesEditorMetrics.pageActionHeight))
            .background(
                action.emphasis == .tinted ? TranscriberTheme.surfacePrimary : Color.clear,
                in: RoundedRectangle(cornerRadius: rem(NotesEditorMetrics.pageActionCorner))
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet))
        .disabled(!action.isEnabled)
        .fixedSize()
        .help(action.help ?? action.title)
        .accessibilityLabel(action.help ?? action.title)
        .accessibilityIdentifier("page-action-\(action.id)")
    }
}
