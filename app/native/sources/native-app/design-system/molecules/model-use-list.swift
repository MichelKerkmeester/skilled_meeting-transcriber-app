// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Model Use List
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// The one list of every feature sharing a downloaded model file. One row names the feature with
/// its glyph, and its state reads in plain words beside it, as a Models row says it: an active
/// feature takes the dot and the success ink, a downloaded or absent one stays quiet. The list
/// lives in the Models inspector so a model file that serves several features names all of them
/// before anyone switches or removes it.
struct TranscriberModelUseList: View {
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
                        .fill(TranscriberTheme.listHairline)
                        .frame(height: TranscriberTheme.hairline)
                        .accessibilityHidden(true)
                }
                row(use)
            }
        }
    }

    @ViewBuilder
    private func row(_ use: Use) -> some View {
        let content = HStack(spacing: TranscriberTheme.spacing8) {
            TranscriberStoredIcon(symbol: use.symbol, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(TranscriberTheme.textSecondary)
                .frame(width: TranscriberTheme.spacing16)
                .accessibilityHidden(true)
            Text(use.title)
                .font(TranscriberTheme.body())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .lineLimit(1)
            Spacer(minLength: TranscriberTheme.spacing8)
            stateMark(use)
        }
        .padding(.vertical, TranscriberTheme.spacing8)
        .frame(maxWidth: .infinity, alignment: .leading)

        if let onSelect {
            Button { onSelect(use) } label: { content }
                .buttonStyle(.transcriber(.quiet, compresses: false))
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
            HStack(spacing: TranscriberTheme.spacing4) {
                Circle()
                    .fill(TranscriberTheme.success)
                    .frame(width: rem(ModelUseListMetrics.statusDot), height: rem(ModelUseListMetrics.statusDot))
                    .accessibilityHidden(true)
                Text(use.stateLabel)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.successText)
                    .lineLimit(1)
            }
        case .downloaded:
            Text(use.stateLabel)
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(1)
        case .notDownloaded:
            Text(use.stateLabel)
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textTertiary)
                .lineLimit(1)
        }
    }
}

/// Unzoomed lengths of the use list. The dot matches the one of a Models row.
private enum ModelUseListMetrics {
    static let statusDot: CGFloat = 6
}
