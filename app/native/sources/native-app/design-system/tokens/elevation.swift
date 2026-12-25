// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Elevation
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// How far a surface floats above the page. Black is the only shadow color, so two panels of one
/// kind always sit at the same height. The numbers are plain points; the modifier scales them.
/// Glows of the overlay artwork, the switch knob and the guides that imitate System Settings are
/// drawings of their own and do not use these steps.
enum TranscriberElevation: CaseIterable, Equatable, Sendable {
    /// A card or row held by the pointer.
    case drag
    /// A bubble, a sheet inside the window or a side panel over its page.
    case floating
    /// A menu, a panel or a tour card in front of everything in the window.
    case overlay
    /// The global search panel alone.
    case spotlight

    var opacity: Double {
        switch self {
        case .drag: return 0.35
        case .floating: return 0.60
        case .overlay: return 0.80
        case .spotlight: return 0.90
        }
    }

    var radius: CGFloat {
        switch self {
        case .drag: return 7
        case .floating: return 18
        case .overlay: return 25
        case .spotlight: return 40
        }
    }

    var y: CGFloat {
        switch self {
        case .drag: return 3
        case .floating: return 10
        case .overlay: return 18
        case .spotlight: return 30
        }
    }
}

private struct TranscriberElevationModifier: ViewModifier {
    let level: TranscriberElevation?
    @Environment(\.transcriberZoomExempt) private var exempt
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    func body(content: Content) -> some View {
        // One shadow call for every case, so a surface that starts or stops floating keeps its
        // identity, focus and scroll offset. The group makes the surface's outline the one thing
        // that casts: without it every child casts its own, which haloes buttons, greys words and
        // darkens strips of a panel. A drawing group would stop AppKit backed views from drawing.
        content.compositingGroup()
            .shadow(color: level.map { TranscriberTheme.shadow.opacity($0.opacity) } ?? .clear,
                    radius: m.rem(level?.radius ?? 0),
                    y: m.rem(level?.y ?? 0))
    }
}

extension View {
    /// Floats a surface above the page. `nil` draws no shadow and keeps the view's identity, for
    /// a surface that floats only part of the time.
    func transcriberElevation(_ level: TranscriberElevation?) -> some View {
        modifier(TranscriberElevationModifier(level: level))
    }
}
