// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Model Use List
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// The one list of every feature sharing a downloaded model file. One row names the feature with
/// its glyph, and its state reads in words beside it: an active feature takes the success badge,
/// a downloaded or absent one stays quiet text. The list lives in the Models inspector so a model
/// file that serves several features names all of them before anyone switches or removes it.
struct MuesliModelUseList: View {
    enum UseState: String, Equatable {
        case active
        case downloaded
        case notDownloaded
    }

    struct Use: Identifiable, Equatable {
        let id: String
        let title: String
        let symbol: String
        let state: UseState

        init(id: String, title: String, symbol: String, state: UseState) {
            self.id = id
            self.title = title
            self.symbol = symbol
            self.state = state
        }

        /// The word the row prints beside the feature name.
        var stateLabel: String {
            switch state {
            case .active: return "Active"
            case .downloaded: return "Downloaded"
            case .notDownloaded: return "Not downloaded"
            }
        }
    }

    let uses: [Use]
    /// Runs when a row is activated, so a use can switch the active feature from its own row.
    var onSelect: ((Use) -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(uses.enumerated()), id: \.element.id) { index, use in
                if index > 0 {
                    Rectangle()
                        .fill(MuesliTheme.listHairline)
                        .frame(height: MuesliTheme.hairline)
                        .accessibilityHidden(true)
                }
                row(use)
            }
        }
    }

    @ViewBuilder
    private func row(_ use: Use) -> some View {
        let content = HStack(spacing: MuesliTheme.spacing8) {
            MuesliStoredIcon(symbol: use.symbol, size: MuesliTheme.glyphSmall)
                .foregroundStyle(MuesliTheme.textSecondary)
                .frame(width: MuesliTheme.spacing16)
                .accessibilityHidden(true)
            Text(use.title)
                .font(MuesliTheme.body())
                .foregroundStyle(MuesliTheme.textPrimary)
                .lineLimit(1)
            Spacer(minLength: MuesliTheme.spacing8)
            stateMark(use)
        }
        .padding(.vertical, MuesliTheme.spacing8)
        .frame(maxWidth: .infinity, alignment: .leading)

        if let onSelect {
            Button { onSelect(use) } label: { content }
                .buttonStyle(.muesli(.quiet, compresses: false))
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(use.title), \(use.stateLabel)")
                .accessibilityHint("Switches the active feature")
        } else {
            content
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(use.title), \(use.stateLabel)")
        }
    }

    @ViewBuilder
    private func stateMark(_ use: Use) -> some View {
        switch use.state {
        case .active:
            MuesliBadge(text: use.stateLabel, tone: .success)
        case .downloaded:
            Text(use.stateLabel)
                .font(MuesliTheme.caption())
                .foregroundStyle(MuesliTheme.textSecondary)
                .lineLimit(1)
        case .notDownloaded:
            Text(use.stateLabel)
                .font(MuesliTheme.caption())
                .foregroundStyle(MuesliTheme.textTertiary)
                .lineLimit(1)
        }
    }
}
