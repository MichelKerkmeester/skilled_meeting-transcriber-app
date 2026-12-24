// ───────────────────────────────────────────────────────────────
// MODULE: Source Passage
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// A passage within a source group. The caller supplies the original citation
/// number, readable metadata, a preview, and the action that opens the source.
public struct TranscriberSourcePassage: View {
    /// The arrow that says a passage opens, in unzoomed points.
    private static let openGlyph: CGFloat = 12

    private let number: Int
    private let metadata: String
    private let preview: String
    private let action: () -> Void
    @Environment(\.chatTheme) private var theme

    public init(number: Int, metadata: String, preview: String, action: @escaping () -> Void) {
        self.number = number
        self.metadata = metadata
        self.preview = preview
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(alignment: .center, spacing: theme.spacing10) {
                Text("\(number)").font(theme.codeFont(11))
                    .frame(minWidth: theme.compactControlHeight, minHeight: theme.compactControlHeight)
                    .background(theme.surface, in: RoundedRectangle(cornerRadius: theme.cornerTiny))
                    .overlay(RoundedRectangle(cornerRadius: theme.cornerTiny).stroke(theme.border, lineWidth: 1))
                VStack(alignment: .leading, spacing: theme.spacing4) {
                    Text(metadata).font(theme.metadata(.medium)).foregroundStyle(theme.muted)
                    Text(preview).font(theme.caption()).lineLimit(3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                TranscriberPhosphorIcon(.arrowUpRight, size: theme.metric(Self.openGlyph)).foregroundStyle(theme.muted).accessibilityHidden(true)
            }
            .padding(theme.spacing8)
            .contentShape(Rectangle())
        }
        // The hover plate reaches past the text, so the numbers stay on the line of the group.
        .buttonStyle(.transcriber(.quiet, compresses: false))
        .padding(.horizontal, -theme.spacing8)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Open source passage")
    }
}
