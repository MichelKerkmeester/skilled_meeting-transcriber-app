// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Slider
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// A short slider with no label row for a toolbar or status bar, as Finder puts the icon-size
// control in its status bar: the shared track between a small and a large dot that show the
// range. A drag or a click picks the nearest step. While it holds the keyboard Left and Down
// step down, Right and Up step up and Home and End jump to the ends, as React Aria's Slider
// does, and VoiceOver adjusts it.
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
    /// Told when the track takes or gives up the keyboard focus, so a page can leave the arrow
    /// keys to the slider while it holds them. A slider that leaves the screen gives it up too,
    /// so a page never keeps waiting on a control it no longer shows.
    var onFocusChange: ((Bool) -> Void)? = nil
    @FocusState private var isFocused: Bool

    private var index: Int? {
        values.firstIndex(of: selection)
    }

    var body: some View {
        HStack(spacing: rem(8)) {
            Circle()
                .fill(MuesliTheme.textTertiary)
                .frame(width: rem(4), height: rem(4))
                .accessibilityHidden(true)
            MuesliSliderTrack(count: values.count, index: index, isFocused: isFocused) { picked in
                if values[picked] != selection { selection = values[picked] }
            }
            .frame(width: rem(trackWidth), height: rem(22))
            .focusable()
            .focused($isFocused)
            .onKeyPress(.leftArrow) { step(-1) }
            .onKeyPress(.downArrow) { step(-1) }
            .onKeyPress(.rightArrow) { step(1) }
            .onKeyPress(.upArrow) { step(1) }
            .onKeyPress(.home) { jump(to: 0) }
            .onKeyPress(.end) { jump(to: values.count - 1) }
            .onChange(of: isFocused) { _, focused in onFocusChange?(focused) }
            .onDisappear { onFocusChange?(false) }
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

    private func step(_ offset: Int) -> KeyPress.Result {
        guard let next = MuesliSteppedSliderLogic.stepped(index, by: offset, count: values.count) else { return .ignored }
        return jump(to: next)
    }

    private func jump(to target: Int) -> KeyPress.Result {
        guard values.indices.contains(target) else { return .ignored }
        if values[target] != selection { selection = values[target] }
        return .handled
    }
}
