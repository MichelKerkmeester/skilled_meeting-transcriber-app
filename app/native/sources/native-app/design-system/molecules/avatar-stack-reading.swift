// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Avatar Stack Reading
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The decorative reading variant of the shared Avatar stack: overlapping initials on the shared
// browser metrics for a static card that already names its people.
// MARK: - 1. IMPORTS
import SwiftUI

// MARK: - 2. DECORATIVE AVATAR STACK
/// Up to three overlapping initials on the shared browser metrics, with a raised ring, no person
/// triggers and no count. It stays hidden from accessibility because the same line names every
/// attendee.
struct TranscriberDecorativeAvatarStack: View {
    let names: [String]

    var body: some View {
        HStack(spacing: -rem(TranscriberBrowserMetrics.overlap)) {
            ForEach(Array(names.prefix(TranscriberBrowserMetrics.avatarLimit).enumerated()), id: \.offset) { _, name in
                TranscriberAvatar(name: name, size: TranscriberBrowserMetrics.avatar)
                    .overlay {
                        Circle().strokeBorder(TranscriberTheme.backgroundRaised,
                                              lineWidth: TranscriberListMetrics.actionPanelHairline)
                    }
            }
        }
        .accessibilityHidden(true)
    }
}
