// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Slider
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: MIT
// A short track with a thumb that snaps to a small ordered set of steps, as Finder puts the
// icon-size control in its status bar. A drag or a click picks the nearest step, Left and Right
// step while it holds the keyboard, Home and End jump to the ends, and VoiceOver adjusts it.
// MARK: - 1. IMPORTS
import SwiftUI

// MARK: - 2. SLIDER
struct MuesliSlider<Value: Hashable>: View {
    let values: [Value]
    @Binding var selection: Value
    /// What VoiceOver names the control.
    var label: String
    /// What VoiceOver reads for the current step, such as "Medium".
    let valueLabel: (Value) -> String
    /// The track's width in points at 100 percent zoom.
    var trackWidth: CGFloat = 96
    /// Told when the track takes or gives up the keyboard focus, so a page can leave the side
    /// arrows to the slider while it holds them.
    var onFocusChange: ((Bool) -> Void)? = nil
    @FocusState private var isFocused: Bool

    private var index: Int {
        values.firstIndex(of: selection) ?? 0
    }

    var body: some View {
        HStack(spacing: rem(8)) {
            Circle()
                .fill(MuesliTheme.textTertiary)
                .frame(width: rem(4), height: rem(4))
                .accessibilityHidden(true)
            track
            Circle()
                .fill(MuesliTheme.textTertiary)
                .frame(width: rem(8), height: rem(8))
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label))
        .accessibilityValue(Text(valueLabel(selection)))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: _ = step(1)
            case .decrement: _ = step(-1)
            @unknown default: break
            }
        }
    }

    private var track: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            let thumb = rem(14)
            let usable = max(width - thumb, 1)
            let fraction = values.count > 1 ? CGFloat(index) / CGFloat(values.count - 1) : 0
            let thumbX = thumb / 2 + usable * fraction
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(MuesliTheme.surfacePrimary)
                    .frame(width: width, height: rem(4))
                    .position(x: width / 2, y: height / 2)
                Capsule()
                    .fill(MuesliTheme.textSecondary)
                    .frame(width: max(thumbX, rem(2)), height: rem(4))
                    .position(x: max(thumbX, rem(2)) / 2, y: height / 2)
                ForEach(values.indices, id: \.self) { step in
                    let x = values.count > 1
                        ? thumb / 2 + usable * CGFloat(step) / CGFloat(values.count - 1)
                        : width / 2
                    Circle()
                        .fill(MuesliTheme.textTertiary)
                        .frame(width: rem(4), height: rem(4))
                        .position(x: x, y: height / 2)
                }
                Circle()
                    .fill(MuesliTheme.textPrimary)
                    .frame(width: thumb, height: thumb)
                    .position(x: thumbX, y: height / 2)
                if isFocused {
                    Circle()
                        .strokeBorder(MuesliTheme.accentText, lineWidth: 2)
                        .frame(width: thumb + rem(6), height: thumb + rem(6))
                        .position(x: thumbX, y: height / 2)
                        .allowsHitTesting(false)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        let x = min(max(drag.location.x - thumb / 2, 0), usable)
                        let stepIndex = values.count > 1
                            ? Int((x / usable * CGFloat(values.count - 1)).rounded())
                            : 0
                        let clamped = min(max(stepIndex, 0), values.count - 1)
                        if values.indices.contains(clamped), values[clamped] != selection {
                            selection = values[clamped]
                        }
                    }
            )
        }
        .frame(width: rem(trackWidth), height: rem(22))
        .focusable()
        .focused($isFocused)
        .onKeyPress(.leftArrow) { step(-1) }
        .onKeyPress(.rightArrow) { step(1) }
        .onKeyPress(.home) { jump(to: 0) }
        .onKeyPress(.end) { jump(to: values.count - 1) }
        .onChange(of: isFocused) { _, focused in onFocusChange?(focused) }
    }

    private func step(_ offset: Int) -> KeyPress.Result {
        jump(to: index + offset)
    }

    private func jump(to target: Int) -> KeyPress.Result {
        guard !values.isEmpty else { return .ignored }
        let clamped = min(max(target, 0), values.count - 1)
        if values[clamped] != selection { selection = values[clamped] }
        return .handled
    }
}
