// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Card
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// The two card radii of the design system. `raised` is the large card radius for reading
/// blocks and panels, `inset` is the medium radius for settings and grouped rows.
enum MuesliCardStyle: Equatable {
    case raised, inset

    var radius: CGFloat {
        switch self {
        case .raised: return MuesliTheme.cornerLarge
        case .inset: return MuesliTheme.cornerMedium
        }
    }
}

/// The one card chrome: a rounded fill with a hairline edge around a block of content. A stateful
/// card can pass its own fill and border roles while keeping the same shape and hairline rule.
struct MuesliCard<Content: View>: View {
    var style: MuesliCardStyle = .raised
    var inset: CGFloat = MuesliTheme.spacing16
    var fill: Color? = nil
    var border: Color? = nil
    var showsBorder = true
    var accentSheen: LinearGradient? = nil
    @ViewBuilder let content: Content

    init(style: MuesliCardStyle = .raised,
         inset: CGFloat = MuesliTheme.spacing16,
         fill: Color? = nil,
         border: Color? = nil,
         showsBorder: Bool = true,
         accentSheen: LinearGradient? = nil,
         @ViewBuilder content: () -> Content) {
        self.style = style
        self.inset = inset
        self.fill = fill
        self.border = border
        self.showsBorder = showsBorder
        self.accentSheen = accentSheen
        self.content = content()
    }

    var body: some View {
        content
            .padding(inset)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: style.radius).fill(fill ?? MuesliTheme.backgroundRaised)
                    if let accentSheen {
                        RoundedRectangle(cornerRadius: style.radius).fill(accentSheen)
                    }
                }
            }
            .overlay {
                if showsBorder {
                    RoundedRectangle(cornerRadius: style.radius)
                        .strokeBorder(border ?? MuesliTheme.surfaceBorder, lineWidth: 1)
                        .allowsHitTesting(false)
                }
            }
    }
}
