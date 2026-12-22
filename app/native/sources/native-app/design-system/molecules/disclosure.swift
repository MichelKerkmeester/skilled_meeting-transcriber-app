// ───────────────────────────────────────────────────────────────
// MODULE: Disclosure
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// Progressive disclosure for tool activity, provider summaries, or sources.
/// This component does not invent reasoning or infer execution state.
public struct TranscriberDisclosure<Content: View>: View {
    private let title: String
    private let icon: TranscriberPhosphorName?
    private let content: Content
    @State private var isExpanded: Bool
    @Environment(\.chatTheme) private var theme

    public init(
        title: String,
        icon: TranscriberPhosphorName? = nil,
        initiallyExpanded: Bool = false,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.icon = icon
        self.content = content()
        _isExpanded = State(initialValue: initiallyExpanded)
    }

    public var body: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            content.padding(.top, theme.metric(8))
        } label: {
            HStack(spacing: theme.metric(6)) {
                if let icon { TranscriberPhosphorIcon(icon, size: 13).accessibilityHidden(true) }
                Text(title).font(theme.font(size: 12, weight: .medium))
            }.foregroundStyle(theme.muted)
        }
        .disclosureGroupStyle(TranscriberDisclosureStyle())
    }
}

/// Shared disclosure trigger matching the upstream trailing-chevron disclosures.
struct TranscriberDisclosureStyle: DisclosureGroupStyle {
    @Environment(\.chatTheme) private var theme

    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                configuration.isExpanded.toggle()
            } label: {
                HStack(spacing: theme.metric(8)) {
                    configuration.label
                    TranscriberPhosphorIcon(.caretDown, size: 14)
                        .rotationEffect(.degrees(configuration.isExpanded ? 180 : 0))
                        .foregroundStyle(theme.muted)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(configuration.isExpanded ? "Expanded" : "Collapsed")
            if configuration.isExpanded { configuration.content }
        }
    }
}
