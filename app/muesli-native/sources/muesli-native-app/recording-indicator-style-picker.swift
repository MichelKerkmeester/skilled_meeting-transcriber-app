// ───────────────────────────────────────────────────────────────
// MODULE: Recording Indicator Style Picker
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The row models, the dark preview fields and the selectable radio row of the recording
// indicator style picker. The picker container is the shared design-system organism; this file
// keeps the style preference mapping and the row drawing.
import SwiftUI

enum RecordingIndicatorStyleLogic {
    /// What one preview field draws: the floating capsule, the quiet bar or the notch housing.
    enum PreviewKind: Equatable, Sendable {
        case capsuleAtRest
        case capsuleRecording
        case barAtRest
        case notchAtRest
        case notchRecording
    }

    struct Row: Equatable, Sendable {
        let style: RecordingIndicatorStyle
        let title: String
        let detail: String
        let atRest: PreviewKind
        let recording: PreviewKind
    }

    static let title = "Recording indicator"
    static let headers = ["Style", "At rest", "Recording"]
    static let rowHeight: CGFloat = 166
    static let rowRadius: CGFloat = 12
    static let previewFieldSize = CGSize(width: 150, height: 124)
    static let previewSpacing: CGFloat = 12
    static let labelColumnWidth: CGFloat = 160
    static let selectedBorderWidth: CGFloat = 2
    static let focusRingWidth: CGFloat = 2
    static let focusRingOffset: CGFloat = 2

    /// The three rows in order: Classic, Minimal and Notch, with the approved descriptions.
    static let rows: [Row] = [
        Row(style: .classic, title: "Classic", detail: "A compact floating capsule.",
            atRest: .capsuleAtRest, recording: .capsuleRecording),
        Row(style: .minimal, title: "Minimal", detail: "A quiet bar until you start recording.",
            atRest: .barAtRest, recording: .capsuleRecording),
        Row(style: .notch, title: "Notch", detail: "Activity around your camera notch.",
            atRest: .notchAtRest, recording: .notchRecording),
    ]

    static func row(for style: RecordingIndicatorStyle) -> Row {
        rows.first { $0.style == style } ?? rows[0]
    }

    static func title(for style: RecordingIndicatorStyle) -> String { row(for: style).title }
    static func detail(for style: RecordingIndicatorStyle) -> String { row(for: style).detail }
    static func atRestPreview(for style: RecordingIndicatorStyle) -> PreviewKind { row(for: style).atRest }
    static func recordingPreview(for style: RecordingIndicatorStyle) -> PreviewKind { row(for: style).recording }
}

enum RecordingIndicatorStyle: String, CaseIterable {
    case classic, minimal, notch

    var title: String { RecordingIndicatorStyleLogic.title(for: self) }
    var description: String { RecordingIndicatorStyleLogic.detail(for: self) }
}

/// Component metrics of the recording indicator preview fields and their drawn controls.
enum RecordingIndicatorStyleMetrics {
    static let capsuleWidth: CGFloat = 52
    static let capsuleHeight: CGFloat = 24
    static let recordingCapsuleWidth: CGFloat = 112
    static let recordingCapsuleHeight: CGFloat = 26
    static let quietBarWidth: CGFloat = 64
    static let quietBarHeight: CGFloat = 5
    static let barWidth: CGFloat = 3
    static let barSpacing: CGFloat = 3
    static let barHeights: [CGFloat] = [6, 11, 15, 11, 6]
    static let notchHeight: CGFloat = 22
    static let notchListeningWidth: CGFloat = 58
    static let notchBarsWidth: CGFloat = 44
    static let notchGlyphWidth: CGFloat = 26
    static let notchClearWidth: CGFloat = 128
    static let listeningFontSize: CGFloat = 9
}

extension AppConfig {
    // Interpret existing preferences without resetting anyone's selection.
    var recordingIndicatorStyle: RecordingIndicatorStyle {
        if indicatorAnchor == .notch { return .notch }
        return indicatorHoverStyle == .shortcutPill ? .minimal : .classic
    }

    mutating func selectRecordingIndicatorStyle(_ style: RecordingIndicatorStyle) {
        if style == .notch {
            if indicatorAnchor != .notch { savedFloatingIndicatorAnchor = indicatorAnchor }
            indicatorAnchor = .notch
        } else {
            if indicatorAnchor == .notch {
                indicatorAnchor = savedFloatingIndicatorAnchor.flatMap { $0 == .notch ? nil : $0 } ?? .topCenter
            }
            indicatorHoverStyle = style == .minimal ? .shortcutPill : .classic
        }
    }
}

// MARK: - SELECTABLE ROW
/// One full-width selectable radio row: the radio, style name and description on the left and
/// two inert dark preview fields on the right. The selected row carries the 2 point
/// `defaultAccent` inset border; keyboard focus draws a separate 2 point `accentText` ring
/// outside the row so selection and focus never look the same.
struct RecordingIndicatorStyleRow: View {
    let row: RecordingIndicatorStyleLogic.Row
    let selection: RecordingIndicatorStyle
    var accent: Color = MuesliTheme.accent
    let onSelect: (RecordingIndicatorStyle) -> Void
    @FocusState private var isFocused: Bool

    private var isSelected: Bool { selection == row.style }

    var body: some View {
        Button {
            onSelect(row.style)
        } label: {
            HStack(alignment: .center, spacing: MuesliTheme.spacing16) {
                HStack(alignment: .top, spacing: MuesliTheme.spacing12) {
                    MuesliIcon(isSelected ? .radioButton : .circle, size: MuesliTheme.glyphMedium,
                               weight: isSelected ? .state : .line)
                        .foregroundStyle(isSelected ? MuesliTheme.accentText : MuesliTheme.textSecondary)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: MuesliTheme.spacing4) {
                        Text(row.title)
                            .font(MuesliTheme.font(size: 14, weight: .semibold))
                            .foregroundStyle(MuesliTheme.textPrimary)
                        Text(row.detail)
                            .font(MuesliTheme.font(size: 12))
                            .foregroundStyle(MuesliTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: MuesliTheme.spacing8)
                }
                .frame(width: RecordingIndicatorStyleLogic.labelColumnWidth, alignment: .leading)
                HStack(spacing: RecordingIndicatorStyleLogic.previewSpacing) {
                    RecordingIndicatorPreview(style: row.style, preview: row.atRest, accent: accent)
                        .frame(width: RecordingIndicatorStyleLogic.previewFieldSize.width,
                               height: RecordingIndicatorStyleLogic.previewFieldSize.height)
                    RecordingIndicatorPreview(style: row.style, preview: row.recording, accent: accent)
                        .frame(width: RecordingIndicatorStyleLogic.previewFieldSize.width,
                               height: RecordingIndicatorStyleLogic.previewFieldSize.height)
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            .padding(.horizontal, MuesliTheme.spacing16)
            .frame(maxWidth: .infinity, minHeight: RecordingIndicatorStyleLogic.rowHeight, alignment: .leading)
            .background(MuesliTheme.surfacePrimary)
            .clipShape(RoundedRectangle(cornerRadius: RecordingIndicatorStyleLogic.rowRadius))
            .overlay {
                RoundedRectangle(cornerRadius: RecordingIndicatorStyleLogic.rowRadius)
                    .strokeBorder(isSelected ? MuesliTheme.defaultAccent : MuesliTheme.surfaceBorder,
                                  lineWidth: isSelected ? RecordingIndicatorStyleLogic.selectedBorderWidth : 1)
                    .allowsHitTesting(false)
            }
            .overlay {
                RoundedRectangle(cornerRadius: RecordingIndicatorStyleLogic.rowRadius)
                    .strokeBorder(MuesliTheme.accentText, lineWidth: RecordingIndicatorStyleLogic.focusRingWidth)
                    .padding(-RecordingIndicatorStyleLogic.focusRingOffset)
                    .opacity(isFocused ? 1 : 0)
                    .allowsHitTesting(false)
            }
            .contentShape(RoundedRectangle(cornerRadius: RecordingIndicatorStyleLogic.rowRadius))
        }
        .featureTourTarget(row.style == .notch ? .recordingIndicatorStyle : nil)
        .buttonStyle(.plain)
        .focused($isFocused)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.title)
        .accessibilityValue(isSelected ? "Selected" : "Not selected")
        .accessibilityHint(row.detail)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}

// MARK: - PREVIEW FIELD
/// One dark preview field: 150 by 124 points drawn with the dark token roles, holding a crisp
/// white or recording-accent control for the style. It is inert and hidden from VoiceOver; the
/// shared column headers name the states once.
struct RecordingIndicatorPreview: View {
    let style: RecordingIndicatorStyle
    let preview: RecordingIndicatorStyleLogic.PreviewKind
    var accent: Color = MuesliTheme.accent

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                .fill(LinearGradient(colors: [MuesliTheme.listIron, MuesliTheme.surfaceSelected],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
            RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                .strokeBorder(MuesliTheme.listBorder, lineWidth: 1)
            content
        }
        .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
    }

    @ViewBuilder private var content: some View {
        switch preview {
        case .capsuleAtRest:
            HStack(spacing: MuesliTheme.spacing6) {
                bars(MuesliTheme.textPrimary)
            }
            .frame(width: RecordingIndicatorStyleMetrics.capsuleWidth,
                   height: RecordingIndicatorStyleMetrics.capsuleHeight)
            .background(MuesliTheme.backgroundRaised, in: Capsule())
            .overlay { Capsule().strokeBorder(MuesliTheme.borderStrong, lineWidth: 1) }
        case .capsuleRecording:
            recordingCapsule(width: RecordingIndicatorStyleMetrics.recordingCapsuleWidth)
        case .barAtRest:
            Capsule()
                .fill(MuesliTheme.textPrimary.opacity(MuesliTheme.opacityStrong))
                .frame(width: RecordingIndicatorStyleMetrics.quietBarWidth,
                       height: RecordingIndicatorStyleMetrics.quietBarHeight)
        case .notchAtRest, .notchRecording:
            VStack(spacing: 0) {
                notchHousing(active: preview == .notchRecording)
                Spacer(minLength: 0)
            }
            .padding(.top, MuesliTheme.spacing12)
        }
    }

    private func recordingCapsule(width: CGFloat) -> some View {
        HStack(spacing: MuesliTheme.spacing8) {
            MuesliIcon(.x, size: MuesliTheme.glyphSmall)
                .foregroundStyle(MuesliTheme.textPrimary)
            bars(MuesliTheme.recording)
            MuesliIcon(.stop, size: MuesliTheme.glyphSmall, weight: .state)
                .foregroundStyle(MuesliTheme.textPrimary)
        }
        .frame(width: width, height: RecordingIndicatorStyleMetrics.recordingCapsuleHeight)
        .background(MuesliTheme.backgroundRaised, in: Capsule())
        .overlay { Capsule().strokeBorder(MuesliTheme.borderStrong, lineWidth: 1) }
    }

    private func notchHousing(active: Bool) -> some View {
        HStack(spacing: 0) {
            if active {
                Text("Listening")
                    .font(MuesliTheme.font(size: RecordingIndicatorStyleMetrics.listeningFontSize, weight: .medium))
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .frame(width: RecordingIndicatorStyleMetrics.notchListeningWidth, alignment: .trailing)
                bars(MuesliTheme.recording)
                    .frame(width: RecordingIndicatorStyleMetrics.notchBarsWidth)
                MuesliIcon(.x, size: MuesliTheme.glyphSmall)
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .frame(width: RecordingIndicatorStyleMetrics.notchGlyphWidth)
            } else {
                Color.clear.frame(width: RecordingIndicatorStyleMetrics.notchClearWidth)
            }
        }
        .frame(height: RecordingIndicatorStyleMetrics.notchHeight)
        .background(MuesliTheme.backgroundDeep, in: UnevenRoundedRectangle(bottomLeadingRadius: MuesliTheme.cornerSmall,
                                                                          bottomTrailingRadius: MuesliTheme.cornerSmall))
    }

    private func bars(_ color: Color) -> some View {
        HStack(spacing: RecordingIndicatorStyleMetrics.barSpacing) {
            ForEach(0..<RecordingIndicatorStyleMetrics.barHeights.count, id: \.self) { index in
                Capsule().fill(color)
                    .frame(width: RecordingIndicatorStyleMetrics.barWidth,
                           height: RecordingIndicatorStyleMetrics.barHeights[index])
            }
        }
    }
}
