// ───────────────────────────────────────────────────────────────
// MODULE: Recording Indicator Style Picker
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Three full-width radio rows under one shared header row. The approved board aligns every
// style's At rest and Recording previews in columns so Classic and Minimal can be compared
// directly, including where they match while recording. The row models, component metrics,
// selectable row and dark preview fields live here with the picker they implement.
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
    static let rowHeight: CGFloat = 166
    static let rowRadius: CGFloat = 12
    static let previewFieldSize = CGSize(width: 150, height: 124)
    static let previewSpacing: CGFloat = 12
    static let labelColumnWidth: CGFloat = 160
    static let selectedBorderWidth: CGFloat = 2
    static let focusRingWidth: CGFloat = 2
    static let focusRingOffset: CGFloat = 2
    static let rowTitleFontSize: CGFloat = 14
    static let rowDetailFontSize: CGFloat = 12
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

struct RecordingIndicatorStylePicker: View {
    let selection: RecordingIndicatorStyle
    var accent: Color = TranscriberTheme.accent
    let onSelect: (RecordingIndicatorStyle) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            Text(RecordingIndicatorStyleLogic.title)
                .font(TranscriberTheme.title3())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            headerRow
            VStack(spacing: TranscriberTheme.spacing12) {
                ForEach(RecordingIndicatorStyleLogic.rows, id: \.style) { row in
                    RecordingIndicatorStyleRow(row: row, selection: selection, accent: accent, onSelect: onSelect)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .environment(\.transcriberZoomExempt, true)
    }

    /// The one shared header row: Style, At rest and Recording. The state labels appear here
    /// and never inside every preview.
    private var headerRow: some View {
        HStack(spacing: TranscriberTheme.spacing16) {
            Text(RecordingIndicatorStyleLogic.headers[0])
                .frame(width: RecordingIndicatorStyleMetrics.labelColumnWidth, alignment: .leading)
            HStack(spacing: RecordingIndicatorStyleMetrics.previewSpacing) {
                Text(RecordingIndicatorStyleLogic.headers[1])
                    .frame(width: RecordingIndicatorStyleMetrics.previewFieldSize.width)
                Text(RecordingIndicatorStyleLogic.headers[2])
                    .frame(width: RecordingIndicatorStyleMetrics.previewFieldSize.width)
            }
            Spacer(minLength: 0)
        }
        .font(TranscriberTheme.caption())
        .foregroundStyle(TranscriberTheme.textSecondary)
        .accessibilityHidden(true)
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
    var accent: Color = TranscriberTheme.accent
    let onSelect: (RecordingIndicatorStyle) -> Void
    @FocusState private var isFocused: Bool

    private var isSelected: Bool { selection == row.style }

    var body: some View {
        Button {
            onSelect(row.style)
        } label: {
            HStack(alignment: .center, spacing: TranscriberTheme.spacing16) {
                HStack(alignment: .top, spacing: TranscriberTheme.spacing12) {
                    TranscriberIcon(isSelected ? .radioButton : .circle, size: TranscriberTheme.glyphMedium,
                               weight: isSelected ? .state : .line)
                        .foregroundStyle(isSelected ? TranscriberTheme.accentText : TranscriberTheme.textSecondary)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                        Text(row.title)
                            .font(TranscriberTheme.font(size: RecordingIndicatorStyleMetrics.rowTitleFontSize, weight: .semibold))
                            .foregroundStyle(TranscriberTheme.textPrimary)
                        Text(row.detail)
                            .font(TranscriberTheme.font(size: RecordingIndicatorStyleMetrics.rowDetailFontSize))
                            .foregroundStyle(TranscriberTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: TranscriberTheme.spacing8)
                }
                .frame(width: RecordingIndicatorStyleMetrics.labelColumnWidth, alignment: .leading)
                HStack(spacing: RecordingIndicatorStyleMetrics.previewSpacing) {
                    RecordingIndicatorPreview(style: row.style, preview: row.atRest, accent: accent)
                        .frame(width: RecordingIndicatorStyleMetrics.previewFieldSize.width,
                               height: RecordingIndicatorStyleMetrics.previewFieldSize.height)
                    RecordingIndicatorPreview(style: row.style, preview: row.recording, accent: accent)
                        .frame(width: RecordingIndicatorStyleMetrics.previewFieldSize.width,
                               height: RecordingIndicatorStyleMetrics.previewFieldSize.height)
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            .padding(.horizontal, TranscriberTheme.spacing16)
            .frame(maxWidth: .infinity, minHeight: RecordingIndicatorStyleMetrics.rowHeight, alignment: .leading)
            .background(TranscriberTheme.surfacePrimary)
            .clipShape(RoundedRectangle(cornerRadius: RecordingIndicatorStyleMetrics.rowRadius))
            .overlay {
                RoundedRectangle(cornerRadius: RecordingIndicatorStyleMetrics.rowRadius)
                    .strokeBorder(isSelected ? TranscriberTheme.defaultAccent : TranscriberTheme.surfaceBorder,
                                  lineWidth: isSelected ? RecordingIndicatorStyleMetrics.selectedBorderWidth : 1)
                    .allowsHitTesting(false)
            }
            .overlay {
                RoundedRectangle(cornerRadius: RecordingIndicatorStyleMetrics.rowRadius)
                    .strokeBorder(TranscriberTheme.accentText, lineWidth: RecordingIndicatorStyleMetrics.focusRingWidth)
                    .padding(-RecordingIndicatorStyleMetrics.focusRingOffset)
                    .opacity(isFocused ? 1 : 0)
                    .allowsHitTesting(false)
            }
            .contentShape(RoundedRectangle(cornerRadius: RecordingIndicatorStyleMetrics.rowRadius))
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
    var accent: Color = TranscriberTheme.accent

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                .fill(LinearGradient(colors: [TranscriberTheme.listIron, TranscriberTheme.surfaceSelected],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                .strokeBorder(TranscriberTheme.listBorder, lineWidth: 1)
            content
        }
        .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
    }

    @ViewBuilder private var content: some View {
        switch preview {
        case .capsuleAtRest:
            HStack(spacing: TranscriberTheme.spacing6) {
                bars(TranscriberTheme.textPrimary)
            }
            .frame(width: RecordingIndicatorStyleMetrics.capsuleWidth,
                   height: RecordingIndicatorStyleMetrics.capsuleHeight)
            .background(TranscriberTheme.backgroundRaised, in: Capsule())
            .overlay { Capsule().strokeBorder(TranscriberTheme.borderStrong, lineWidth: 1) }
        case .capsuleRecording:
            recordingCapsule(width: RecordingIndicatorStyleMetrics.recordingCapsuleWidth)
        case .barAtRest:
            Capsule()
                .fill(TranscriberTheme.textPrimary.opacity(TranscriberTheme.opacityStrong))
                .frame(width: RecordingIndicatorStyleMetrics.quietBarWidth,
                       height: RecordingIndicatorStyleMetrics.quietBarHeight)
        case .notchAtRest, .notchRecording:
            VStack(spacing: 0) {
                notchHousing(active: preview == .notchRecording)
                Spacer(minLength: 0)
            }
            .padding(.top, TranscriberTheme.spacing12)
        }
    }

    private func recordingCapsule(width: CGFloat) -> some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            TranscriberIcon(.x, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(TranscriberTheme.textPrimary)
            bars(TranscriberTheme.recording)
            TranscriberIcon(.stop, size: TranscriberTheme.glyphSmall, weight: .state)
                .foregroundStyle(TranscriberTheme.textPrimary)
        }
        .frame(width: width, height: RecordingIndicatorStyleMetrics.recordingCapsuleHeight)
        .background(TranscriberTheme.backgroundRaised, in: Capsule())
        .overlay { Capsule().strokeBorder(TranscriberTheme.borderStrong, lineWidth: 1) }
    }

    private func notchHousing(active: Bool) -> some View {
        HStack(spacing: 0) {
            if active {
                Text("Listening")
                    .font(TranscriberTheme.font(size: RecordingIndicatorStyleMetrics.listeningFontSize, weight: .medium))
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .frame(width: RecordingIndicatorStyleMetrics.notchListeningWidth, alignment: .trailing)
                bars(TranscriberTheme.recording)
                    .frame(width: RecordingIndicatorStyleMetrics.notchBarsWidth)
                TranscriberIcon(.x, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .frame(width: RecordingIndicatorStyleMetrics.notchGlyphWidth)
            } else {
                Color.clear.frame(width: RecordingIndicatorStyleMetrics.notchClearWidth)
            }
        }
        .frame(height: RecordingIndicatorStyleMetrics.notchHeight)
        .background(TranscriberTheme.backgroundDeep, in: UnevenRoundedRectangle(bottomLeadingRadius: TranscriberTheme.cornerSmall,
                                                                          bottomTrailingRadius: TranscriberTheme.cornerSmall))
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
