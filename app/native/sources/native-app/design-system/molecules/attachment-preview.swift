// ───────────────────────────────────────────────────────────────
// MODULE: Attachment Preview
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// A host-supplied, transient file preview. This component never reads files.
public struct TranscriberAttachmentPreview: View {
    /// The card's width and the height of its picture, in unzoomed points.
    private static let width: CGFloat = 160
    private static let pictureHeight: CGFloat = 96
    /// The remove button and its cross.
    private static let removeSide: CGFloat = 24
    private static let removeGlyph: CGFloat = 11

    private let title: String
    private let detail: String
    private let icon: TranscriberPhosphorName
    private let preview: Image?
    private let showsPreview: Bool
    private let onRemove: (() -> Void)?
    @Environment(\.chatTheme) private var theme

    public init(title: String, detail: String, icon: TranscriberPhosphorName = .fileText,
                preview: Image? = nil, showsPreview: Bool = true, onRemove: (() -> Void)? = nil) {
        self.title = title; self.detail = detail; self.icon = icon
        self.preview = preview; self.showsPreview = showsPreview; self.onRemove = onRemove
    }
    public var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing6) {
            if showsPreview {
                ZStack {
                    if let preview { preview.resizable().scaledToFit() }
                    else { TranscriberPhosphorIcon(icon, size: theme.glyphDisplay).foregroundStyle(theme.muted) }
                }
                .frame(width: theme.metric(Self.width), height: theme.metric(Self.pictureHeight))
                .background(theme.surface, in: RoundedRectangle(cornerRadius: theme.cornerSmall))
                .clipShape(RoundedRectangle(cornerRadius: theme.cornerSmall))
                .accessibilityHidden(true)
            }
            // The remove button centres on the two line title and subtitle block, not on the first line.
            HStack(alignment: .center, spacing: theme.spacing4) {
                VStack(alignment: .leading, spacing: theme.spacing2) {
                    Text(title).font(theme.callout()).lineLimit(2)
                    Text(detail).font(theme.caption()).foregroundStyle(theme.muted).lineLimit(1)
                }.frame(maxWidth: .infinity, alignment: .leading)
                if let onRemove {
                    Button(action: onRemove) {
                        TranscriberPhosphorIcon(.x, size: theme.metric(Self.removeGlyph))
                            .foregroundStyle(theme.muted)
                            .frame(width: theme.metric(Self.removeSide), height: theme.metric(Self.removeSide))
                    }
                        .buttonStyle(.transcriber(.quiet, compresses: false, disabledPlate: false))
                        .help("Remove \(title)")
                        .accessibilityLabel("Remove \(title)")
                }
            }
        }
        .frame(width: theme.metric(Self.width), alignment: .leading).padding(theme.spacing8)
        .background(theme.surface, in: RoundedRectangle(cornerRadius: theme.cornerMedium))
        .overlay(RoundedRectangle(cornerRadius: theme.cornerMedium).stroke(theme.border, lineWidth: 1).allowsHitTesting(false))
    }
}
