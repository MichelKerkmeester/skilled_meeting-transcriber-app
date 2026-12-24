// ───────────────────────────────────────────────────────────────
// MODULE: Attachment
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// A compact removable context attachment. Removal semantics belong to the host.
public struct TranscriberAttachment: View {
    /// The remove button and its cross, in unzoomed points.
    private static let removeSide: CGFloat = 24
    private static let removeGlyph: CGFloat = 12

    private let title: String
    private let icon: TranscriberPhosphorName
    private let maximumTitleWidth: CGFloat
    private let onRemove: () -> Void
    @Environment(\.chatTheme) private var theme
    @Environment(\.transcriberLooksEnabled) private var isEnabled

    /// `maximumTitleWidth`, in points at 100 percent, cuts a long title with an ellipsis in a row
    /// that scrolls. The title always stays inside the width the chip is offered.
    public init(title: String, icon: TranscriberPhosphorName = .fileText, maximumTitleWidth: CGFloat = .infinity,
                onRemove: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.maximumTitleWidth = maximumTitleWidth
        self.onRemove = onRemove
    }

    public var body: some View {
        HStack(spacing: theme.spacing6) {
            TranscriberPhosphorIcon(icon, size: theme.glyphSmall).foregroundStyle(ink).accessibilityHidden(true)
            AttachmentTitleLayout(maximum: theme.metric(maximumTitleWidth)) {
                Text(title).font(theme.caption()).lineLimit(1).truncationMode(.tail)
                    .foregroundStyle(isEnabled ? AnyShapeStyle(.primary) : AnyShapeStyle(ink))
            }
            Button(action: onRemove) {
                TranscriberPhosphorIcon(.x, size: theme.metric(Self.removeGlyph)).foregroundStyle(ink)
                    .frame(width: theme.metric(Self.removeSide), height: theme.metric(Self.removeSide))
            }
            .buttonStyle(.transcriber(.quiet, compresses: false, disabledPlate: false))
            .help("Remove \(title)")
            .accessibilityLabel("Remove \(title)")
        }
        .padding(.leading, theme.spacing8)
        .padding(.trailing, theme.spacing2)
        .padding(.vertical, theme.spacing2)
        .background(theme.surface, in: RoundedRectangle(cornerRadius: theme.cornerSmall))
        .overlay(RoundedRectangle(cornerRadius: theme.cornerSmall).stroke(theme.border, lineWidth: 1).allowsHitTesting(false))
    }

    /// A chip that cannot be removed now steps back once, by ink alone.
    private var ink: Color { isEnabled ? theme.muted : TranscriberTheme.textTertiary }
}

/// As wide as the title, and never wider than the offered width or the maximum.
private struct AttachmentTitleLayout: Layout {
    let maximum: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let title = subviews.first else { return .zero }
        let width = min(maximum, proposal.width ?? .infinity)
        return title.sizeThatFits(ProposedViewSize(width: width.isFinite ? width : nil, height: proposal.height))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
    }
}
