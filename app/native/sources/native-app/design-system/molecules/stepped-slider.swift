// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Stepped Slider
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// A slider over a few named steps, such as None, Low, Medium, High and Maximum. The anatomy
// follows Untitled UI's slider and React Aria's Slider (label, value, track, fill, thumb and
// marks), with Base UI's part names, translated into theme roles and rem steps. It may hold
// no value at all, which reads as the given unset label, so a setting can fall back to a
// provider's own default. A disabled slider says why under its track.
// MARK: - 1. IMPORTS
import SwiftUI

// MARK: - 2. LOGIC
/// The pure rules of a stepped slider, kept apart so the keys and the drag are testable.
enum TranscriberSteppedSliderLogic {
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
struct TranscriberSteppedSlider<Value: Hashable>: View {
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
    /// False in a form row, whose own label and value stand beside the track.
    var showsHeading = true
    @FocusState private var focused: Bool

    private var index: Int? { selection.flatMap { value in steps.firstIndex { $0.value == value } } }
    private var valueTitle: String { index.map { steps[$0].title } ?? unsetTitle }
    private var isEnabled: Bool { disabledReason == nil }

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
            if showsHeading {
                TranscriberFormSectionHeader(label) {
                    Text(isEnabled ? valueTitle : "Off")
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                }
                .accessibilityHidden(true)
            }
            TranscriberSliderTrack(count: steps.count, index: index, isFocused: focused, isEnabled: isEnabled) { picked in
                focused = true
                if picked != index { selection = steps[picked].value }
            }
                .frame(height: TranscriberTheme.spacing24)
                .opacity(isEnabled ? 1 : TranscriberTheme.disabledGraphic)
            if showsHeading {
                HStack {
                    Text(steps.first?.title ?? "")
                    Spacer()
                    Text(steps.last?.title ?? "")
                }
                .font(TranscriberTheme.metadata())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .accessibilityHidden(true)
            }
            if let disabledReason {
                Text(disabledReason)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .focusable(isEnabled)
        .focused($focused)
        .onKeyPress(.leftArrow) { step(by: -1) }
        .onKeyPress(.rightArrow) { step(by: 1) }
        .onKeyPress(.downArrow) { step(by: -1) }
        .onKeyPress(.upArrow) { step(by: 1) }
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

    private func step(by offset: Int) -> KeyPress.Result {
        guard isEnabled, let next = TranscriberSteppedSliderLogic.stepped(index, by: offset, count: steps.count) else { return .ignored }
        selection = steps[next].value
        return .handled
    }

    private func jump(to target: Int) -> KeyPress.Result {
        guard isEnabled, steps.indices.contains(target) else { return .ignored }
        selection = steps[target].value
        return .handled
    }
}

// MARK: - 4. TRACK PART
private enum TranscriberSteppedSliderMetrics {
    static let thumbSide: CGFloat = 14
    /// The edge of the hollow thumb an unset step shows.
    static let unsetRingWidth: CGFloat = 2
    /// The tick at each step, wider and taller than the track so it stands proud of it.
    static let markWidth: CGFloat = 2
    static let markHeight: CGFloat = 8
}

/// The track both sliders draw, so the form slider and the toolbar slider read as one
/// component: a 4 point `borderStrong` capsule inset by half the thumb, so the empty part shows
/// on a raised panel too, a `textSecondary` fill from the first step to the thumb, a
/// tick per step centred on the track and standing proud of it above and below, in
/// `textSecondary` up to the thumb and `textTertiary` beyond it,
/// and a 14 point `textPrimary` thumb with an `accentText` ring while the slider holds the
/// keyboard. With no step chosen it draws a hollow thumb at the middle step. A drag or a click
/// anywhere on it picks the nearest step. The parts follow React Aria's SliderTrack and
/// SliderThumb, which Untitled UI's slider styles.
struct TranscriberSliderTrack: View {
    let count: Int
    let index: Int?
    var isFocused = false
    var isEnabled = true
    let onPick: (Int) -> Void

    var body: some View {
        GeometryReader { proxy in
            let thumb = rem(TranscriberSteppedSliderMetrics.thumbSide)
            let tickWidth = rem(TranscriberSteppedSliderMetrics.markWidth)
            let tickHeight = rem(TranscriberSteppedSliderMetrics.markHeight)
            let usable = max(0, proxy.size.width - thumb)
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(TranscriberTheme.borderStrong)
                    .frame(height: TranscriberTheme.spacing4)
                    .padding(.horizontal, thumb / 2)
                if let index {
                    Capsule()
                        .fill(TranscriberTheme.textSecondary)
                        .frame(width: offset(index, usable: usable), height: TranscriberTheme.spacing4)
                        .padding(.leading, thumb / 2)
                }
                ForEach(0..<max(count, 0), id: \.self) { mark in
                    Capsule()
                        .fill(index.map { mark <= $0 } == true ? TranscriberTheme.textSecondary : TranscriberTheme.textTertiary)
                        .frame(width: tickWidth, height: tickHeight)
                        .offset(x: thumb / 2 + offset(mark, usable: usable) - tickWidth / 2)
                }
                if count > 0 {
                    // Unset reads as a hollow thumb at the middle step, the fallback's value.
                    handle
                        .frame(width: thumb, height: thumb)
                        .offset(x: offset(index ?? count / 2, usable: usable))
                }
            }
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                guard isEnabled else { return }
                let picked = TranscriberSteppedSliderLogic.index(at: drag.location.x - thumb / 2, width: usable, count: count)
                if (0..<count).contains(picked) { onPick(picked) }
            })
        }
    }

    private func offset(_ step: Int, usable: CGFloat) -> CGFloat {
        TranscriberSteppedSliderLogic.offset(of: step, width: usable, count: count)
    }

    private var handle: some View {
        Circle()
            .fill(index == nil ? TranscriberTheme.backgroundBase : TranscriberTheme.textPrimary)
            .overlay {
                Circle().strokeBorder(TranscriberTheme.borderStrong,
                                      lineWidth: index == nil ? rem(TranscriberSteppedSliderMetrics.unsetRingWidth)
                                          : TranscriberTheme.hairline)
            }
            .transcriberFocusRing(Circle(), isFocused: isFocused)
    }
}
