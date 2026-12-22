// ───────────────────────────────────────────────────────────────
// MODULE: Attachment
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// A compact removable context attachment. Removal semantics belong to the host.
public struct TranscriberAttachment: View {
    private let title: String
    private let icon: TranscriberPhosphorName
    private let onRemove: () -> Void
    @Environment(\.chatTheme) private var theme

    public init(title: String, icon: TranscriberPhosphorName = .fileText, onRemove: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.onRemove = onRemove
    }

    public var body: some View {
        HStack(spacing: theme.metric(6)) {
            TranscriberPhosphorIcon(icon, size: 12).foregroundStyle(theme.muted).accessibilityHidden(true)
            Text(title).font(theme.font(size: 12)).lineLimit(1)
            Button(action: onRemove) {
                TranscriberPhosphorIcon(.x, size: 11).foregroundStyle(theme.muted).frame(width: 18, height: 18)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Remove \(title)")
        }
        .padding(.leading, theme.metric(9))
        .padding(.trailing, theme.metric(5))
        .padding(.vertical, theme.metric(4))
        .background(theme.surface, in: RoundedRectangle(cornerRadius: theme.metric(7)))
        .overlay(RoundedRectangle(cornerRadius: theme.metric(7)).stroke(theme.border, lineWidth: 1))
    }
}
