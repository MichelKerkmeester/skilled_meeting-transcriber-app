// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Avatar Stack Reading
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
struct MuesliDecorativeAvatarStack: View {
    let names: [String]

    var body: some View {
        HStack(spacing: -rem(MuesliBrowserMetrics.overlap)) {
            ForEach(Array(names.prefix(MuesliBrowserMetrics.avatarLimit).enumerated()), id: \.offset) { _, name in
                MuesliAvatar(name: name, size: MuesliBrowserMetrics.avatar)
                    .overlay {
                        Circle().strokeBorder(MuesliTheme.backgroundRaised,
                                              lineWidth: MuesliListMetrics.actionPanelHairline)
                    }
            }
        }
        .accessibilityHidden(true)
    }
}
