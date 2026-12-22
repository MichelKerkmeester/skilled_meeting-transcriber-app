// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Screen Control Styles
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The control styles that one screen or one shared chrome uses. They live beside the atoms
// so every ButtonStyle in the app sits in the design system, with the same focus, hover and
// press treatment as the shared buttons.
import SwiftUI

/// The fill of a header control: pressed over hover over rest, each a step of the surface ladder.
struct ChatHeaderIconButtonStyle: ButtonStyle {
    let hovering: Bool
    let filled: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(fill(pressed: configuration.isPressed), in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
    }

    private func fill(pressed: Bool) -> Color {
        if pressed { return TranscriberTheme.surfaceSelected }
        if hovering { return TranscriberTheme.backgroundHover }
        return filled ? TranscriberTheme.surfacePrimary : Color.clear
    }
}


struct InsightsStatButtonStyle: ButtonStyle {
    let reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        InsightsStatTile(configuration: configuration, reduceMotion: reduceMotion)
    }
}

struct InsightsStatTile: View {
    let configuration: ButtonStyleConfiguration
    let reduceMotion: Bool
    @Environment(\.isFocused) private var isFocused

    var body: some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.1), value: configuration.isPressed)
            .overlay {
                if isFocused {
                    RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                        .strokeBorder(TranscriberTheme.accentText, lineWidth: rem(2))
                        .allowsHitTesting(false)
                }
            }
    }
}

// MARK: - 6. SIDEBAR ROW BUTTON STYLE
/// Navigation uses fills for selection and pointer feedback. Only keyboard focus gets a ring.
struct SidebarRowButtonStyle: ButtonStyle {
    var isSelected = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .modifier(SidebarRowFeedback(isSelected: isSelected, isPressed: configuration.isPressed))
    }
}

// MARK: - 7. SIDEBAR HEADER BUTTON STYLE
/// For a row's primary button when the row also hosts sibling actions: the row draws one
/// shared fill (`SidebarRowFeedback`), so this style only reports the press and focus.
struct SidebarHeaderButtonStyle: ButtonStyle {
    @Binding var isPressed: Bool

    func makeBody(configuration: Configuration) -> some View {
        SidebarHeaderButtonBody(configuration: configuration, isPressed: $isPressed)
    }
}

// MARK: - 8. SIDEBAR HEADER BUTTON BODY
struct SidebarHeaderButtonBody: View {
    let configuration: ButtonStyleConfiguration
    @Binding var isPressed: Bool
    @Environment(\.isFocused) private var isFocused

    var body: some View {
        configuration.label
            .overlay {
                if isFocused {
                    RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                        .strokeBorder(TranscriberTheme.accentText, lineWidth: rem(2))
                        .allowsHitTesting(false)
                }
            }
            .onChange(of: configuration.isPressed) { _, pressed in isPressed = pressed }
    }
}


// MARK: - 10. SIDEBAR ROW FEEDBACK
/// Flat by design: navigation rows acknowledge a press with an immediate fill, not a scale.
struct SidebarRowFeedback: ViewModifier {
    var isSelected: Bool
    var isPressed = false
    @Environment(\.isFocused) private var isFocused
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    func body(content: Content) -> some View {
        content
            .background {
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                    .fill(isSelected ? TranscriberTheme.surfaceSelected :
                          (isEnabled && (isHovered || isPressed) ? TranscriberTheme.backgroundHover : .clear))
                    .overlay {
                        if isEnabled && isPressed {
                            RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                                .fill(TranscriberTheme.textPrimary.opacity(TranscriberTheme.opacityFaint))
                        }
                    }
                    .allowsHitTesting(false)
                    .animation(TranscriberMotion.animation(TranscriberMotion.feedback, reduceMotion: reduceMotion), value: isHovered)
            }
            .overlay {
                if isFocused && isEnabled {
                    RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                        .strokeBorder(TranscriberTheme.accentText, lineWidth: rem(2))
                        .allowsHitTesting(false)
                }
            }
            .contentShape(Rectangle())
            .onHover { isHovered = $0 }
    }
}

/// A plain tab with the app's 2 point Mist focus ring when the keyboard reaches it.
struct TranscriberUnderlineTabButtonStyle: ButtonStyle {
    @Environment(\.isFocused) private var isFocused

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, TranscriberTheme.spacing4)
            .overlay {
                if isFocused {
                    RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                        .strokeBorder(TranscriberTheme.accentText, lineWidth: rem(2))
                        .padding(.bottom, TranscriberTheme.spacing4)
                        .allowsHitTesting(false)
                }
            }
            .padding(.horizontal, rem(-4))
    }
}

struct TranscriberTriggerButtonStyle: ButtonStyle {
    var isOpen: Bool
    var isFocused: Bool
    var isHovering: Bool
    var height: CGFloat
    var corner: CGFloat
    var isEnabled: Bool

    func makeBody(configuration: Configuration) -> some View {
        let raised = configuration.isPressed || isOpen || isFocused
        return configuration.label
            .background {
                // The hover fill replaces the rest fill rather than sitting behind it, because the
                // rest fill is opaque and would hide it.
                RoundedRectangle(cornerRadius: rem(corner))
                    .fill(backgroundColor(raised: raised))
            }
            .overlay {
                if raised {
                    RoundedRectangle(cornerRadius: rem(corner))
                        .fill(TranscriberTheme.surfaceSelected)
                        .allowsHitTesting(false)
                }
            }
            .frame(minHeight: rem(height))
    }

    private func backgroundColor(raised: Bool) -> Color {
        if raised { return .clear }
        return isHovering && isEnabled ? TranscriberTheme.backgroundHover : TranscriberTheme.surfacePrimary
    }
}

