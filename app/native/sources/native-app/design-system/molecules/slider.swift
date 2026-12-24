// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Slider
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The shared slider, in two forms. The step form is a short slider with no label row for a
// toolbar or status bar, as Finder puts the icon-size control in its status bar: the shared
// track between a small and a large dot that show the range, snapping to an ordered set of
// values. The range form lifts the Dictionary's threshold control out of the page: a continuous
// value between bounds, with optional named marks at the presets and an adjustable value for
// VoiceOver. A drag or a click picks the nearest step or value. While it holds the keyboard Left
// and Down step down, Right and Up step up and Home and End jump to the ends, as React Aria's
// Slider does, and VoiceOver adjusts it.
// MARK: - 1. IMPORTS
import SwiftUI

// MARK: - 2. MARK
/// The slider's own lengths, outside the generic view, which cannot hold stored statics.
private enum TranscriberSliderMetrics {
    /// The dots at the two ends of a track, small for the low end and large for the high one.
    static let lowDotSide: CGFloat = 4
    static let highDotSide: CGFloat = 8
    static let thumbSide: CGFloat = 14
}

/// A named point on a range slider, such as the Loose, Default and Strict presets of the
/// matching threshold. The mark draws at its value along the track, and the title is for callers
/// that list the presets beside it.
struct TranscriberSliderMark: Equatable {
    let value: Double
    let title: String
}

// MARK: - 3. SLIDER
struct TranscriberSlider<Value: Hashable>: View {
    private enum Mode {
        case steps(values: [Value], selection: Binding<Value>)
        case range(bounds: ClosedRange<Double>, value: Binding<Double>, marks: [TranscriberSliderMark], step: Double)
    }

    private let mode: Mode
    /// What VoiceOver names the control.
    private let label: String
    /// What VoiceOver reads for a step in the step form.
    private let stepsValueLabel: (Value) -> String
    /// What VoiceOver reads for the current value in the range form.
    private let rangeValueLabel: (Double) -> String
    /// The track's width in points at 100 percent zoom.
    private let trackWidth: CGFloat
    /// Told when the track takes or gives up the keyboard focus, so a page can leave the arrow
    /// keys to the slider while it holds them. A slider that leaves the screen gives it up too,
    /// so a page never keeps waiting on a control it no longer shows.
    private let onFocusChange: ((Bool) -> Void)?
    @FocusState private var isFocused: Bool

    init(
        values: [Value],
        selection: Binding<Value>,
        label: String,
        valueLabel: @escaping (Value) -> String,
        trackWidth: CGFloat = 96,
        onFocusChange: ((Bool) -> Void)? = nil
    ) {
        self.mode = .steps(values: values, selection: selection)
        self.label = label
        self.stepsValueLabel = valueLabel
        self.rangeValueLabel = { _ in "" }
        self.trackWidth = trackWidth
        self.onFocusChange = onFocusChange
    }

    var body: some View {
        switch mode {
        case .steps(let values, let selection):
            stepsBody(values: values, selection: selection)
        case .range(let bounds, let value, let marks, let step):
            rangeBody(bounds: bounds, value: value, marks: marks, step: step)
        }
    }

    // MARK: - 3a. STEP FORM
    @ViewBuilder
    private func stepsBody(values: [Value], selection: Binding<Value>) -> some View {
        let index = values.firstIndex(of: selection.wrappedValue)
        HStack(spacing: TranscriberTheme.spacing8) {
            Circle()
                .fill(TranscriberTheme.textTertiary)
                .frame(width: rem(TranscriberSliderMetrics.lowDotSide), height: rem(TranscriberSliderMetrics.lowDotSide))
                .accessibilityHidden(true)
            TranscriberSliderTrack(count: values.count, index: index, isFocused: isFocused) { picked in
                if values[picked] != selection.wrappedValue { selection.wrappedValue = values[picked] }
            }
            .frame(width: rem(trackWidth), height: TranscriberTheme.compactControlHeight)
            .focusable()
            .focused($isFocused)
            .onKeyPress(.leftArrow) { step(-1, values: values, selection: selection) }
            .onKeyPress(.downArrow) { step(-1, values: values, selection: selection) }
            .onKeyPress(.rightArrow) { step(1, values: values, selection: selection) }
            .onKeyPress(.upArrow) { step(1, values: values, selection: selection) }
            .onKeyPress(.home) { jump(to: 0, values: values, selection: selection) }
            .onKeyPress(.end) { jump(to: values.count - 1, values: values, selection: selection) }
            .onChange(of: isFocused) { _, focused in onFocusChange?(focused) }
            .onDisappear { onFocusChange?(false) }
            Circle()
                .fill(TranscriberTheme.textTertiary)
                .frame(width: rem(TranscriberSliderMetrics.highDotSide), height: rem(TranscriberSliderMetrics.highDotSide))
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label))
        .accessibilityValue(Text(stepsValueLabel(selection.wrappedValue)))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: _ = step(1, values: values, selection: selection)
            case .decrement: _ = step(-1, values: values, selection: selection)
            @unknown default: break
            }
        }
    }

    private func step(_ offset: Int, values: [Value], selection: Binding<Value>) -> KeyPress.Result {
        let index = values.firstIndex(of: selection.wrappedValue)
        guard let next = TranscriberSteppedSliderLogic.stepped(index, by: offset, count: values.count) else { return .ignored }
        return jump(to: next, values: values, selection: selection)
    }

    private func jump(to target: Int, values: [Value], selection: Binding<Value>) -> KeyPress.Result {
        guard values.indices.contains(target) else { return .ignored }
        if values[target] != selection.wrappedValue { selection.wrappedValue = values[target] }
        return .handled
    }

    // MARK: - 3b. RANGE FORM
    @ViewBuilder
    private func rangeBody(bounds: ClosedRange<Double>, value: Binding<Double>, marks: [TranscriberSliderMark], step: Double) -> some View {
        let clamped = Self.clamped(value.wrappedValue, in: bounds)
        let span = bounds.upperBound - bounds.lowerBound
        let fraction = span > 0 ? (clamped - bounds.lowerBound) / span : 0
        HStack(spacing: TranscriberTheme.spacing8) {
            Circle()
                .fill(TranscriberTheme.textTertiary)
                .frame(width: rem(TranscriberSliderMetrics.lowDotSide), height: rem(TranscriberSliderMetrics.lowDotSide))
                .accessibilityHidden(true)
            TranscriberRangeSliderTrack(fraction: fraction,
                                        marks: marks.map { mark in span > 0 ? (mark.value - bounds.lowerBound) / span : 0 },
                                        isFocused: isFocused) { picked in
                setRangeValue(bounds.lowerBound + picked * span, in: bounds, value: value, step: step)
            }
            .frame(width: rem(trackWidth), height: TranscriberTheme.compactControlHeight)
            .focusable()
            .focused($isFocused)
            .onKeyPress(.leftArrow) { stepRange(-step, in: bounds, value: value, step: step) }
            .onKeyPress(.downArrow) { stepRange(-step, in: bounds, value: value, step: step) }
            .onKeyPress(.rightArrow) { stepRange(step, in: bounds, value: value, step: step) }
            .onKeyPress(.upArrow) { stepRange(step, in: bounds, value: value, step: step) }
            .onKeyPress(.home) {
                setRangeValue(bounds.lowerBound, in: bounds, value: value, step: step)
                return .handled
            }
            .onKeyPress(.end) {
                setRangeValue(bounds.upperBound, in: bounds, value: value, step: step)
                return .handled
            }
            .onChange(of: isFocused) { _, focused in onFocusChange?(focused) }
            .onDisappear { onFocusChange?(false) }
            Circle()
                .fill(TranscriberTheme.textTertiary)
                .frame(width: rem(TranscriberSliderMetrics.highDotSide), height: rem(TranscriberSliderMetrics.highDotSide))
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label))
        .accessibilityValue(Text(rangeValueLabel(clamped)))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: _ = stepRange(step, in: bounds, value: value, step: step)
            case .decrement: _ = stepRange(-step, in: bounds, value: value, step: step)
            @unknown default: break
            }
        }
    }

    private func stepRange(_ offset: Double, in bounds: ClosedRange<Double>, value: Binding<Double>, step: Double) -> KeyPress.Result {
        _ = setRangeValue(Self.clamped(value.wrappedValue, in: bounds) + offset, in: bounds, value: value, step: step)
        return .handled
    }

    @discardableResult
    private func setRangeValue(_ raw: Double, in bounds: ClosedRange<Double>, value: Binding<Double>, step: Double) -> Bool {
        let snapped = step > 0 ? (raw / step).rounded() * step : raw
        let next = Self.clamped(snapped, in: bounds)
        if next != value.wrappedValue {
            value.wrappedValue = next
            return true
        }
        return false
    }

    private static func clamped(_ value: Double, in bounds: ClosedRange<Double>) -> Double {
        min(max(value, bounds.lowerBound), bounds.upperBound)
    }
}

extension TranscriberSlider where Value == Double {
    /// The continuous form: a value between bounds, with optional named marks at the points a
    /// page offers as presets. Left and Right step by `step`, Home and End jump to the bounds
    /// and a drag or click sets the value at the pointer.
    init(
        value: Binding<Double>,
        in bounds: ClosedRange<Double>,
        marks: [TranscriberSliderMark] = [],
        label: String,
        valueLabel: @escaping (Double) -> String,
        step: Double = 0.01,
        trackWidth: CGFloat = 228,
        onFocusChange: ((Bool) -> Void)? = nil
    ) {
        self.mode = .range(bounds: bounds, value: value, marks: marks, step: step)
        self.label = label
        self.stepsValueLabel = { _ in "" }
        self.rangeValueLabel = valueLabel
        self.trackWidth = trackWidth
        self.onFocusChange = onFocusChange
    }
}

// MARK: - 4. CONTINUOUS TRACK
/// The continuous track: the same `surfacePrimary` capsule, `textSecondary` fill and 14 point
/// thumb as the shared slider track, with a small mark at each preset value. The thumb follows
/// the value between bounds and draws the `accentText` focus ring while the slider holds the
/// keyboard. Reference: React Aria's SliderTrack and SliderThumb with Marks, as Untitled UI
/// styles them.
struct TranscriberRangeSliderTrack: View {
    /// From 0 to 1.
    let fraction: CGFloat
    /// The mark positions, each from 0 to 1.
    let marks: [CGFloat]
    let isFocused: Bool
    let onPick: (CGFloat) -> Void

    var body: some View {
        GeometryReader { proxy in
            let thumb = rem(TranscriberSliderMetrics.thumbSide)
            let usable = max(0, proxy.size.width - thumb)
            let clamped = min(max(fraction, 0), 1)
            let position = usable * clamped
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(TranscriberTheme.surfacePrimary)
                    .frame(height: TranscriberTheme.spacing4)
                    .padding(.horizontal, thumb / 2)
                Capsule()
                    .fill(TranscriberTheme.textSecondary)
                    .frame(width: position, height: TranscriberTheme.spacing4)
                    .padding(.leading, thumb / 2)
                ForEach(Array(marks.enumerated()), id: \.offset) { _, mark in
                    Circle()
                        .fill(mark <= clamped ? TranscriberTheme.textSecondary : TranscriberTheme.borderStrong)
                        .frame(width: TranscriberTheme.spacing4, height: TranscriberTheme.spacing4)
                        .offset(x: thumb / 2 + usable * min(max(mark, 0), 1) - TranscriberTheme.spacing4 / 2)
                }
                Circle()
                    .fill(TranscriberTheme.textPrimary)
                    .overlay {
                        Circle().strokeBorder(TranscriberTheme.borderStrong, lineWidth: TranscriberTheme.hairline)
                    }
                    .transcriberFocusRing(Circle(), isFocused: isFocused)
                    .frame(width: thumb, height: thumb)
                    .offset(x: position)
            }
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                let raw = usable > 0 ? (drag.location.x - thumb / 2) / usable : 0
                onPick(min(max(raw, 0), 1))
            })
        }
    }
}
