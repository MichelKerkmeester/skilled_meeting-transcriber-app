// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Stepped Slider
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: MIT
// A slider over a few named steps, such as None, Low, Medium, High and Maximum. The anatomy
// follows Untitled UI's slider and React Aria's Slider (label, value, track, fill, thumb and
// marks), with Base UI's part names, translated into theme roles and rem steps. It may hold
// no value at all, which reads as the given unset label, so a setting can fall back to a
// provider's own default. A disabled slider says why under its track.
// MARK: - 1. IMPORTS
import SwiftUI

// MARK: - 2. LOGIC
/// The pure rules of a stepped slider, kept apart so the keys and the drag are testable.
enum MuesliSteppedSliderLogic {
    /// The step a key moves to. An unset slider starts from its middle step.
    static func stepped(_ index: Int?, by offset: Int, count: Int) -> Int? {
        guard count > 0 else { return nil }
        guard let index else { return count / 2 }
        return min(max(index + offset, 0), count - 1)
    }

    /// The step nearest a point along a track of `width`, with the first step at 0.
    static func index(at x: CGFloat, width: CGFloat, count: Int) -> Int {
        guard count > 1, width > 0 else { return 0 }
        let fraction = min(max(x / width, 0), 1)
        return Int((fraction * CGFloat(count - 1)).rounded())
    }

    /// Where a step sits along a track of `width`.
    static func offset(of index: Int, width: CGFloat, count: Int) -> CGFloat {
        guard count > 1 else { return 0 }
        return width * CGFloat(index) / CGFloat(count - 1)
    }
}

// MARK: - 3. VIEW
/// The stepped slider: a label and its value on one line, a 4 point track with a mark per step,
/// a neutral fill to the thumb and a 14 point thumb. Left and Right step, Home and End jump to
/// the ends, and VoiceOver adjusts it and reads the step's name.
struct MuesliSteppedSlider<Value: Hashable>: View {
    struct Step: Hashable {
        let value: Value
        let title: String
    }

    let label: String
    let steps: [Step]
    @Binding var selection: Value?
    /// What the value reads while nothing is chosen, such as "Provider default".
    var unsetTitle = "Default"
    /// Why the slider is off; a non-nil reason disables it and shows under the track.
    var disabledReason: String? = nil
    @State private var width: CGFloat = 0
    @FocusState private var focused: Bool

    private var index: Int? { selection.flatMap { value in steps.firstIndex { $0.value == value } } }
    private var valueTitle: String { index.map { steps[$0].title } ?? unsetTitle }
    private var isEnabled: Bool { disabledReason == nil }

    var body: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing6) {
            HStack(alignment: .firstTextBaseline) {
                Text(label)
                    .font(MuesliTheme.captionMedium())
                    .foregroundStyle(MuesliTheme.textPrimary)
                Spacer(minLength: MuesliTheme.spacing8)
                Text(isEnabled ? valueTitle : "Off")
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textSecondary)
            }
            .accessibilityHidden(true)
            track
                .frame(height: rem(16))
                .opacity(isEnabled ? 1 : MuesliSwitchStyle.disabledOpacity)
            HStack {
                Text(steps.first?.title ?? "")
                Spacer()
                Text(steps.last?.title ?? "")
            }
            .font(MuesliTheme.metadata())
            .foregroundStyle(MuesliTheme.textTertiary)
            .accessibilityHidden(true)
            if let disabledReason {
                Text(disabledReason)
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .focusable(isEnabled)
        .focused($focused)
        .onKeyPress(.leftArrow) { step(by: -1) }
        .onKeyPress(.rightArrow) { step(by: 1) }
        .onKeyPress(.home) { jump(to: 0) }
        .onKeyPress(.end) { jump(to: steps.count - 1) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(isEnabled ? valueTitle : "Off. " + (disabledReason ?? ""))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: _ = step(by: 1)
            case .decrement: _ = step(by: -1)
            @unknown default: break
            }
        }
    }

    private var track: some View {
        GeometryReader { proxy in
            let thumb = rem(14)
            let usable = max(0, proxy.size.width - thumb)
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(MuesliTheme.surfacePrimary)
                    .frame(height: rem(4))
                    .padding(.horizontal, thumb / 2)
                if let index {
                    Capsule()
                        .fill(MuesliTheme.textSecondary)
                        .frame(width: MuesliSteppedSliderLogic.offset(of: index, width: usable, count: steps.count), height: rem(4))
                        .padding(.leading, thumb / 2)
                }
                ForEach(steps.indices, id: \.self) { mark in
                    Circle()
                        .fill(index.map { mark <= $0 } == true ? MuesliTheme.textSecondary : MuesliTheme.borderStrong)
                        .frame(width: rem(4), height: rem(4))
                        .offset(x: thumb / 2 + MuesliSteppedSliderLogic.offset(of: mark, width: usable, count: steps.count) - rem(2))
                }
                if index == nil, !steps.isEmpty {
                    // Unset: a hollow thumb at the middle step says the value is the fallback's.
                    Circle()
                        .strokeBorder(focused ? MuesliTheme.accentText : MuesliTheme.borderStrong,
                                      lineWidth: focused ? 2 : MuesliTheme.hairline * 2)
                        .background(Circle().fill(MuesliTheme.backgroundBase))
                        .frame(width: thumb, height: thumb)
                        .offset(x: MuesliSteppedSliderLogic.offset(of: steps.count / 2, width: usable, count: steps.count))
                }
                if let index {
                    Circle()
                        .fill(MuesliTheme.textPrimary)
                        .overlay {
                            Circle().strokeBorder(focused ? MuesliTheme.accentText : MuesliTheme.borderStrong,
                                                  lineWidth: focused ? 2 : MuesliTheme.hairline)
                        }
                        .frame(width: thumb, height: thumb)
                        .offset(x: MuesliSteppedSliderLogic.offset(of: index, width: usable, count: steps.count))
                }
            }
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                guard isEnabled else { return }
                let picked = MuesliSteppedSliderLogic.index(at: drag.location.x - thumb / 2, width: usable, count: steps.count)
                if steps.indices.contains(picked) { selection = steps[picked].value }
            })
        }
    }

    private func step(by offset: Int) -> KeyPress.Result {
        guard isEnabled, let next = MuesliSteppedSliderLogic.stepped(index, by: offset, count: steps.count) else { return .ignored }
        selection = steps[next].value
        return .handled
    }

    private func jump(to target: Int) -> KeyPress.Result {
        guard isEnabled, steps.indices.contains(target) else { return .ignored }
        selection = steps[target].value
        return .handled
    }
}
