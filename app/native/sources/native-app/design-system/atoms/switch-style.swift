// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Switch Style
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// The one switch style of the app. A switch that is on fills its track with
/// `TranscriberTheme.toggleAccent`, the success green the theme gives the role, so an enabled setting
/// reads as a state; a switch that is off keeps a gray Slate track.
///
/// The switch is drawn here rather than by the system: the native switch ignores the tint while
/// its window is not key and draws every switch gray, so an enabled setting looked off. It draws
/// no visible label, as every switch in the app sits beside its own row label; the toggle's
/// label still names it for VoiceOver through a native toggle representation.
///
/// Sizes follow `controlSize`: mini is the settings form switch at Raycast's 30 by 18. The
/// compact size is the small Privacy switch of the Meetings stats line, whose off knob is Ash so the gray
/// line has no bright spot; every other size keeps the system's white knob in both states.
struct TranscriberSwitchStyle: ToggleStyle {
    enum Size: Equatable {
        /// Follows the environment's `controlSize`.
        case automatic
        case compact
    }

    struct Metrics: Equatable {
        let width: CGFloat
        let height: CGFloat
        let knob: CGFloat
        var inset: CGFloat { (height - knob) / 2 }
    }

    static let trackOnHex = TranscriberTheme.toggleAccentHex
    static let trackOffHex = TranscriberTheme.listBorderHex
    static let knobHex = TranscriberTheme.textPrimaryHex
    static let compactKnobOffHex = TranscriberTheme.listAshHex
    /// Opacity of a disabled switch, track and knob together.
    static let disabledOpacity: Double = 0.45

    var size: Size = .automatic

    static func metrics(size: Size, controlSize: ControlSize) -> Metrics {
        if size == .compact { return Metrics(width: 26, height: 15, knob: 11) }
        switch controlSize {
        case .mini: return Metrics(width: 30, height: 18, knob: 14)
        case .small: return Metrics(width: 36, height: 20, knob: 16)
        default: return Metrics(width: 44, height: 24, knob: 20)
        }
    }

    static func knobHex(isOn: Bool, size: Size) -> Int {
        size == .compact && !isOn ? compactKnobOffHex : knobHex
    }

    func makeBody(configuration: Configuration) -> some View {
        SwitchBody(configuration: configuration, size: size)
    }

    private struct SwitchBody: View {
        let configuration: Configuration
        let size: Size
        @Environment(\.controlSize) private var controlSize

        var body: some View {
            Button {
                configuration.isOn.toggle()
            } label: {
                EmptyView()
            }
            .buttonStyle(SwitchButtonStyle(
                isOn: configuration.isOn,
                size: size,
                metrics: TranscriberSwitchStyle.metrics(size: size, controlSize: controlSize)
            ))
            .focusEffectDisabled()
            .accessibilityRepresentation {
                // The system style here, so the representation never re-enters this style.
                Toggle(isOn: configuration.$isOn) { configuration.label }
                    .toggleStyle(.switch)
            }
        }
    }

    private struct SwitchButtonStyle: ButtonStyle {
        let isOn: Bool
        let size: Size
        let metrics: Metrics

        func makeBody(configuration: ButtonStyleConfiguration) -> some View {
            SwitchShape(isOn: isOn, size: size, metrics: metrics)
        }
    }

    private struct SwitchShape: View {
        let isOn: Bool
        let size: Size
        let metrics: Metrics
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.isEnabled) private var isEnabled
        @Environment(\.isFocused) private var isFocused
        @Environment(\.transcriberForcedInteractionState) private var forced

        private var isActive: Bool { isEnabled && forced != .disabled }
        private var showsFocus: Bool { isFocused || forced == .focused }

        var body: some View {
            Capsule()
                .fill(isOn ? TranscriberTheme.toggleAccent : TranscriberTheme.listBorder)
                .frame(width: rem(metrics.width), height: rem(metrics.height))
                .overlay {
                    if forced == .hover || forced == .pressed {
                        Capsule().fill(TranscriberTheme.textPrimary.opacity(forced == .pressed ? 0.11 : 0.06))
                            .allowsHitTesting(false)
                    }
                }
                .overlay(alignment: isOn ? .trailing : .leading) {
                    Circle()
                        .fill(size == .compact && !isOn ? TranscriberTheme.listAsh : TranscriberTheme.textPrimary)
                        .frame(width: rem(metrics.knob), height: rem(metrics.knob))
                        // A hairline of shade keeps the white knob apart from the green track,
                        // as the system knob's own shadow does.
                        .shadow(color: TranscriberTheme.shadow.opacity(size == .compact ? 0 : 0.3),
                                radius: rem(1), y: rem(0.5))
                        .padding(rem(metrics.inset))
                }
                .opacity(isActive ? 1 : TranscriberSwitchStyle.disabledOpacity)
                .padding(TranscriberTheme.spacing3)
                .overlay {
                    if showsFocus {
                        Capsule().strokeBorder(TranscriberTheme.accentText, lineWidth: rem(2))
                            .allowsHitTesting(false)
                    }
                }
                .padding(rem(-3))
                .contentShape(Capsule())
                .animation(TranscriberMotion.animation(TranscriberMotion.feedback, reduceMotion: reduceMotion), value: isOn)
        }
    }
}

extension ToggleStyle where Self == TranscriberSwitchStyle {
    /// The app's switch, sized by `controlSize`.
    static var transcriberSwitch: TranscriberSwitchStyle { TranscriberSwitchStyle() }

    /// The small switch of a statline.
    static var transcriberCompactSwitch: TranscriberSwitchStyle { TranscriberSwitchStyle(size: .compact) }
}
