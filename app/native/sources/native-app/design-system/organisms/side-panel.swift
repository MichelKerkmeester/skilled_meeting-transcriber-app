// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Side Panel
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. SIDE PANEL
/// The host owns Escape ordering so a nested search or menu can dismiss first.
struct TranscriberSidePanel<Content: View, Footer: View>: View {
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
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing20, content: content)
                    .padding(TranscriberTheme.spacing16)
            }
            .focusSection()
            divider
            footer()
                .padding(.horizontal, TranscriberTheme.spacing16)
                .frame(height: rem(Self.barHeightPoints))
        }
        .frame(maxWidth: rem(Self.widthPoints))
        .frame(maxHeight: .infinity)
        .background {
            // Only the sheet casts a shadow. The fields must stay flat on the raised surface.
            Rectangle()
                .fill(docks ? TranscriberTheme.backgroundBase : TranscriberTheme.backgroundRaised)
                .shadow(color: TranscriberTheme.shadow.opacity(docks ? 0 : 0.45),
                        radius: rem(18), x: -TranscriberTheme.spacing4)
        }
        .overlay(alignment: .leading) {
            Rectangle().fill(TranscriberTheme.surfaceBorder).frame(width: TranscriberTheme.hairline).accessibilityHidden(true)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
    }

    private var divider: some View {
        Rectangle().fill(TranscriberTheme.surfaceBorder).frame(height: TranscriberTheme.hairline).accessibilityHidden(true)
    }

    private var header: some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            Text(title)
                .font(TranscriberTheme.callout().weight(.semibold))
                .foregroundStyle(TranscriberTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            if let badge, !badge.isEmpty {
                TranscriberBadge(text: badge, tone: .neutral, neutralInk: TranscriberTheme.textSecondary)
            }
            Spacer(minLength: 0)
            if let keyCap, !keyCap.isEmpty {
                TranscriberKeyCap(glyph: keyCap)
                    .accessibilityHidden(true)
            }
            Button(action: onClose) {
                TranscriberMenuIconLabel(size: TranscriberTheme.spacing32, icon: .x)
            }
            .buttonStyle(.plain)
            .help(closeLabel + " (esc)")
            .accessibilityLabel(closeLabel)
        }
        .padding(.leading, TranscriberTheme.spacing16)
        .padding(.trailing, TranscriberTheme.spacing12)
        .frame(height: rem(Self.barHeightPoints))
    }
}
