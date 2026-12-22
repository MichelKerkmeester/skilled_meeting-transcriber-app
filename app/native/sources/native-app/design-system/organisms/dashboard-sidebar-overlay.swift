// ───────────────────────────────────────────────────────────────
// MODULE: Dashboard Sidebar Overlay
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The compact-mode sidebar overlay: a theme scrim over the detail and the full sidebar on a
// raised surface with the floating shadow, above the rail and detail in the window's z order.
import AppKit
import SwiftUI

// MARK: - 1. METRICS
/// The overlay's own numbers. Every length is a theme role or a rem step, and the opacity and
/// shadow values reuse the theme's scales and the floating panel shadow.
enum DashboardSidebarOverlayMetrics {
    static let scrimOpacity = TranscriberTheme.opacityStrong
    static let shadowOpacity = TranscriberTheme.opacityHeavy
    static let shadowRadius: CGFloat = 25
    static let shadowOffsetY: CGFloat = 18
    static let edgeWidth: CGFloat = 1
    static var transition: AnyTransition { .move(edge: .leading).combined(with: .opacity) }
}

// MARK: - 2. OVERLAY VIEW
/// The compact overlay. Its scrim is visual only and hidden from accessibility. The panel is a
/// labelled modal region, and the reusable dismiss layer behind it handles outside interaction
/// and Escape. The motion is the theme navigation slide and fade, removed under Reduce Motion.
struct DashboardSidebarOverlay<SidebarContent: View>: View {
    let isOpen: Bool
    let titlebarHeight: CGFloat
    let protectedWidth: CGFloat
    let onDismiss: (TranscriberOverlayDismissTrigger) -> Void
    @ViewBuilder let content: () -> SidebarContent
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AccessibilityFocusState private var isRegionFocused: Bool

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                if isOpen {
                    TranscriberTheme.shadow.opacity(DashboardSidebarOverlayMetrics.scrimOpacity)
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                        .transition(.opacity)
                    panel
                        .transition(DashboardSidebarOverlayMetrics.transition)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .leading)
            .background(
                TranscriberOverlayDismissLayer(
                    isActive: isOpen,
                    protectedFrame: { size in
                        CGRect(x: 0, y: 0, width: protectedWidth, height: size.height)
                    },
                    onDismiss: onDismiss
                )
            )
            .animation(TranscriberMotion.animation(TranscriberMotion.navigation, reduceMotion: reduceMotion), value: isOpen)
        }
        .onChange(of: isOpen, initial: true) { _, open in
            if open { isRegionFocused = true }
        }
    }

    private var panel: some View {
        content()
            .padding(.top, titlebarHeight)
            .frame(width: rem(DashboardWindowLayout.sidebarWidth), alignment: .leading)
            .frame(maxHeight: .infinity, alignment: .leading)
            .clipped()
            .background(TranscriberTheme.backgroundRaised)
            .overlay(alignment: .trailing) {
                Rectangle()
                    .fill(TranscriberTheme.listBorder)
                    .frame(width: DashboardSidebarOverlayMetrics.edgeWidth)
                    .accessibilityHidden(true)
            }
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(TranscriberTheme.textPrimary.opacity(TranscriberListMetrics.topHighlightOpacity))
                    .frame(height: 1)
                    .allowsHitTesting(false)
            }
            .shadow(
                color: TranscriberTheme.shadow.opacity(DashboardSidebarOverlayMetrics.shadowOpacity),
                radius: rem(DashboardSidebarOverlayMetrics.shadowRadius),
                x: 0,
                y: rem(DashboardSidebarOverlayMetrics.shadowOffsetY)
            )
            .contentShape(Rectangle())
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Sidebar")
            .accessibilityAddTraits(.isModal)
            .accessibilityIdentifier("dashboard.sidebar.overlay")
            .accessibilityFocused($isRegionFocused)
    }
}
