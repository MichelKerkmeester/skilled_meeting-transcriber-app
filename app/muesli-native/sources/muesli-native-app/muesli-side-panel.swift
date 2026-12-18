// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Side Panel
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: MIT
import SwiftUI

// MARK: - 1. SIDE PANEL
/// The host owns Escape ordering so a nested search or menu can dismiss first.
struct MuesliSidePanel<Content: View, Footer: View>: View {
    /// The panel's width in unzoomed points, wide enough for a field row and a slider's labels.
    static var widthPoints: CGFloat { 300 }
    /// The header and footer bars in unzoomed points, matching the chat header so the two lines meet.
    static var barHeightPoints: CGFloat { 44 }

    let title: String
    let closeLabel: String
    let docks: Bool
    let onClose: () -> Void
    @ViewBuilder let content: () -> Content
    @ViewBuilder let footer: () -> Footer

    var body: some View {
        VStack(spacing: 0) {
            header
            divider
            ScrollView {
                VStack(alignment: .leading, spacing: MuesliTheme.spacing20, content: content)
                    .padding(MuesliTheme.spacing16)
            }
            divider
            footer()
                .padding(.horizontal, MuesliTheme.spacing16)
                .frame(height: rem(Self.barHeightPoints))
        }
        .frame(maxWidth: rem(Self.widthPoints))
        .frame(maxHeight: .infinity)
        .background {
            // Only the sheet casts a shadow. The fields must stay flat on the raised surface.
            Rectangle()
                .fill(docks ? MuesliTheme.backgroundBase : MuesliTheme.backgroundRaised)
                .shadow(color: Color(hex: MuesliTheme.darkInkHex).opacity(docks ? 0 : 0.45),
                        radius: rem(18), x: -MuesliTheme.spacing4)
        }
        .overlay(alignment: .leading) {
            Rectangle().fill(MuesliTheme.surfaceBorder).frame(width: MuesliTheme.hairline).accessibilityHidden(true)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
    }

    private var divider: some View {
        Rectangle().fill(MuesliTheme.surfaceBorder).frame(height: MuesliTheme.hairline).accessibilityHidden(true)
    }

    private var header: some View {
        HStack(spacing: MuesliTheme.spacing8) {
            Text(title)
                .font(MuesliTheme.callout().weight(.semibold))
                .foregroundStyle(MuesliTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            Button(action: onClose) {
                MuesliMenuIconLabel(size: MuesliTheme.spacing32, image: Image(systemName: "xmark"))
            }
            .buttonStyle(.plain)
            .help(closeLabel + " (esc)")
            .accessibilityLabel(closeLabel)
        }
        .padding(.leading, MuesliTheme.spacing16)
        .padding(.trailing, MuesliTheme.spacing12)
        .frame(height: rem(Self.barHeightPoints))
    }
}
