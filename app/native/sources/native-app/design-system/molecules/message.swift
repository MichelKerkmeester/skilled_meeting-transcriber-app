// ───────────────────────────────────────────────────────────────
// MODULE: Message
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

public enum TranscriberMessageRole: Equatable, Sendable {
    case user
    case assistant
}

/// A message layout: a restrained surface for the user and flat assistant content.
/// Content, markdown parsing, identity labels, and message actions belong to the host.
public struct TranscriberMessage<Content: View>: View {
    public let role: TranscriberMessageRole
    private let content: Content
    @Environment(\.chatTheme) private var theme

    public init(role: TranscriberMessageRole, @ViewBuilder content: () -> Content) {
        self.role = role
        self.content = content()
    }

    public var body: some View {
        Group {
            if role == .user {
                HStack(alignment: .top, spacing: 0) {
                    Spacer(minLength: theme.metric(24))
                    content
                        .padding(.horizontal, theme.metric(14))
                        .padding(.vertical, theme.metric(10))
                        .background(theme.surface, in: RoundedRectangle(cornerRadius: theme.metric(14)))
                }
            } else {
                content.frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .accessibilityElement(children: .contain)
    }
}
