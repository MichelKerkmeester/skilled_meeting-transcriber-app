// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Side Panel
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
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
    /// An optional short badge beside the title, such as the live scope This chat.
    var badge: String? = nil
    /// An optional key cap before the close button, such as the Escape key that dismisses the panel.
    var keyCap: String? = nil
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
            .focusSection()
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
            if let badge, !badge.isEmpty {
                MuesliBadge(text: badge, tone: .neutral, neutralInk: MuesliTheme.textSecondary)
            }
            Spacer(minLength: 0)
            if let keyCap, !keyCap.isEmpty {
                MuesliKeyCap(glyph: keyCap)
                    .accessibilityHidden(true)
            }
            Button(action: onClose) {
                MuesliMenuIconLabel(size: MuesliTheme.spacing32, icon: .x)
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
