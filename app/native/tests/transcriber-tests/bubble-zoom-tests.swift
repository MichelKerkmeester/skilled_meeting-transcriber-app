// ───────────────────────────────────────────────────────────────
// MODULE: Bubble Zoom Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI
import Testing
@testable import TranscriberApp

// The user message bubble takes its size mapping from the chat theme, so a bubble that ignored
// the host's zoom would keep design-sized padding and corners while the text around it grew,
// which reads as a cramped box at any zoom above actual size.

@MainActor
@Suite("Bubble zoom")
struct TranscriberBubbleZoomTests {
    private func size(of theme: TranscriberChatTheme) -> (width: CGFloat, height: CGFloat) {
        let renderer = ImageRenderer(content:
            TranscriberMessage(role: .user) { Text("Hi") }.chatTheme(theme)
        )
        guard let image = renderer.nsImage else { return (.zero, .zero) }
        return (image.size.width, image.size.height)
    }

    @Test("the default theme maps a design size to itself")
    func defaultMetricIsTheIdentity() {
        #expect(TranscriberChatTheme().metric(14) == 14)
        #expect(TranscriberChatTheme().metric(10) == 10)
    }

    @Test("doubling the metric adds the doubled padding to the user bubble")
    func doubledMetricGrowsTheBubble() {
        let plain = size(of: TranscriberChatTheme())
        let doubled = size(of: TranscriberChatTheme(metric: { $0 * 2 }))

        #expect(plain.width > 0)
        #expect(plain.height > 0)
        #expect(doubled.width >= plain.width + 2 * 14)
        #expect(doubled.height >= plain.height + 2 * 10)
    }
}
