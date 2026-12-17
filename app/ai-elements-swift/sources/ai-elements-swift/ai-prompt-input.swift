// ───────────────────────────────────────────────────────────────
// MODULE: AI Prompt Input
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// A composition surface, independent of editor technology and request state.
/// Pass EmptyView for an unused header or footer. The host handles submission,
/// keyboard input, focus ownership, attachments, and text measurements. The host
/// may also set the corner radius and turn off the focus ring; both default to
/// the original 24 point corner and 2 point focused ring.
public struct AIPromptInput<Header: View, Editor: View, Footer: View>: View {
    private let isFocused: Bool
    private let isCompact: Bool
    private let cornerRadius: CGFloat
    private let showsFocusRing: Bool
    private let header: Header
    private let editor: Editor
    private let footer: Footer
    @Environment(\.aiElementsTheme) private var theme

    public init(
        isFocused: Bool = false,
        isCompact: Bool = false,
        cornerRadius: CGFloat = 24,
        showsFocusRing: Bool = true,
        @ViewBuilder header: () -> Header,
        @ViewBuilder editor: () -> Editor,
        @ViewBuilder footer: () -> Footer
    ) {
        self.isFocused = isFocused
        self.isCompact = isCompact
        self.cornerRadius = cornerRadius
        self.showsFocusRing = showsFocusRing
        self.header = header()
        self.editor = editor()
        self.footer = footer()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: isCompact ? 0 : 6) {
            if !isCompact { header }
            editor
            if !isCompact { footer }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, isCompact ? 4 : 14)
        .background(theme.surface, in: RoundedRectangle(cornerRadius: cornerRadius))
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius)
                .stroke(isFocused && showsFocusRing ? theme.focus : theme.border,
                        lineWidth: isFocused && showsFocusRing ? 2 : 1)
                .allowsHitTesting(false)
        )
    }
}
