// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Capture Mode Switch
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The one control that picks how a meeting listens, Live meeting or In person. Its `icon`
// style is the compact icon segment pair used on Today cards and headers. Its `named` style
// names both modes in the Meeting now overlay so the recording source is never left to an
// icon alone.
import MuesliCore
import SwiftUI

/// Component metrics of the capture mode switch. Lengths stay in points and scale through
/// the live or fixed metrics at the call site.
enum MeetingCaptureModeSwitchMetrics {
    static let inset: CGFloat = 2
    static let iconMiniSegment = CGSize(width: 20, height: 14)
    static let iconCompactSegment = CGSize(width: 26, height: 20)
    static let miniSymbolSize: CGFloat = 9
    static let compactSymbolSize: CGFloat = 11
    static let namedSpacing: CGFloat = 5
}

struct MeetingCaptureModeSwitch: View {
    /// How the two modes are drawn. `icon` keeps the compact glyph pair. `named` writes the
    /// mode labels beside the glyphs with fixed segment widths.
    enum Style: Equatable {
        case icon
        case named
    }

    enum Size {
        /// 18 points tall, for a Today card's time line.
        case mini
        /// 24 points tall, beside the compact segmented switch of a header.
        case compact
    }

    let mode: MeetingCaptureMode
    var size: Size = .compact
    var style: Style = .icon
    /// The modes the control offers. A no-link event offers In person alone, never a silent
    /// flip of a hidden Live meeting segment.
    var modes: [MeetingCaptureMode] = MeetingCaptureModeControl.order
    var notice: String? = nil
    let onSelect: (MeetingCaptureMode) -> Void
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.muesliZoomExempt) private var exempt
    private var m: MuesliMetrics { exempt ? .fixed : .live }

    private var inset: CGFloat { m.rem(MeetingCaptureModeSwitchMetrics.inset) }
    private var radius: CGFloat { size == .mini ? m.rem(4) : m.cornerSmall }
    private var segmentSize: CGSize {
        switch style {
        case .named:
            return m.rem(CGSize(width: MeetingCaptureModeControl.namedSegmentWidth(for: mode),
                                height: MeetingCaptureModeControl.namedSegmentHeight))
        case .icon:
            return m.rem(size == .mini ? MeetingCaptureModeSwitchMetrics.iconMiniSegment
                                       : MeetingCaptureModeSwitchMetrics.iconCompactSegment)
        }
    }
    private var symbolSize: CGFloat {
        m.rem(size == .mini ? MeetingCaptureModeSwitchMetrics.miniSymbolSize
                            : MeetingCaptureModeSwitchMetrics.compactSymbolSize)
    }

    var body: some View {
        HStack(spacing: inset) {
            ForEach(modes, id: \.self) { option in
                segment(option)
            }
        }
        .padding(inset)
        .background {
            RoundedRectangle(cornerRadius: radius + inset).fill(MuesliTheme.surfacePrimary)
        }
        .overlay {
            RoundedRectangle(cornerRadius: radius + inset)
                .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: 1)
                .allowsHitTesting(false)
        }
        .fixedSize()
        .help(MeetingCaptureModeControl.controlHelp(current: mode, notice: notice))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Capture mode")
        .accessibilityValue(mode.label)
    }

    private func segment(_ option: MeetingCaptureMode) -> some View {
        let isSelected = option == mode
        return MeetingCaptureModeSegmentButton(
            title: MeetingCaptureModeControl.segmentTitle(for: option),
            help: MeetingCaptureModeControl.help(for: option),
            isSelected: isSelected,
            radius: radius
        ) {
            guard option != mode else { return }
            onSelect(option)
        } label: {
            Group {
                if style == .named {
                    HStack(spacing: m.rem(MeetingCaptureModeSwitchMetrics.namedSpacing)) {
                        MuesliStoredIcon(symbol: MeetingCaptureModeControl.symbol(for: option), size: m.glyphSmall)
                        Text(MeetingCaptureModeControl.segmentTitle(for: option))
                            .font(m.font(size: MeetingCaptureModeControl.namedLabelSize, weight: .medium))
                            .lineLimit(1)
                    }
                    .frame(width: namedWidth(for: option), height: segmentSize.height)
                } else {
                    MuesliStoredIcon(symbol: MeetingCaptureModeControl.symbol(for: option), size: MuesliTheme.glyphSmall)
                        .frame(width: segmentSize.width, height: segmentSize.height)
                }
            }
            .foregroundStyle(ink(selected: isSelected))
            .muesliSelectionOutline(isSelected, radius: radius)
            .contentShape(Rectangle())
        }
    }

    private func namedWidth(for option: MeetingCaptureMode) -> CGFloat {
        m.rem(MeetingCaptureModeControl.namedSegmentWidth(for: option))
    }

    private func ink(selected: Bool) -> Color {
        guard isEnabled else { return MuesliTheme.textTertiary }
        return selected ? MuesliTheme.accentText : MuesliTheme.textSecondary
    }
}
