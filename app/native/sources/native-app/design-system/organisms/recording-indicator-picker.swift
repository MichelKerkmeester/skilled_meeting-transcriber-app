// ───────────────────────────────────────────────────────────────
// MODULE: Recording Indicator Style Picker
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Three full-width radio rows under one shared header row. The approved board aligns every
// style's At rest and Recording previews in columns so Classic and Minimal can be compared
// directly, including where they match while recording. The row models, component metrics,
// selectable row and dark preview fields live here with the picker they implement. The picker is
// content of the Settings page, so it follows the window zoom like the rows around it: metrics
// are plain points and go through `rem`. Where the columns do not fit, each row stacks its
// previews under its name.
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
    /// The Mac's menu bar strip and the camera housing in it, both flush with the top edge.
    static let menuBarHeight: CGFloat = 22
    static let housingSize = CGSize(width: 64, height: 19)
    /// The bar that hangs directly below the housing while recording.
    static let notchBarSize = CGSize(width: 136, height: 30)
    static let notchRadius: CGFloat = 6
    static let listeningFontSize: CGFloat = 11
}

struct RecordingIndicatorStylePicker: View {
    let selection: RecordingIndicatorStyle
    var accent: Color = TranscriberTheme.accent
    /// False where the page already carries the same heading over the picker.
    var showsTitle = true
    let onSelect: (RecordingIndicatorStyle) -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            layout(stacked: false)
            layout(stacked: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func layout(stacked: Bool) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            if showsTitle {
                Text(RecordingIndicatorStyleLogic.title)
                    .font(TranscriberTheme.title3())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
            }
            headerRow(stacked: stacked)
            VStack(spacing: TranscriberTheme.spacing12) {
                ForEach(RecordingIndicatorStyleLogic.rows, id: \.style) { row in
                    RecordingIndicatorStyleRow(row: row, selection: selection, accent: accent,
                                               stacked: stacked, onSelect: onSelect)
                }
            }
        }
    }

    /// The one shared header row: Style, At rest and Recording. The state labels appear here
    /// and never inside every preview. It keeps the rows' own inset, so each label stands over
    /// its preview.
    private func headerRow(stacked: Bool) -> some View {
        HStack(spacing: TranscriberTheme.spacing16) {
            if !stacked {
                Text(RecordingIndicatorStyleLogic.headers[0])
                    .frame(width: rem(RecordingIndicatorStyleMetrics.labelColumnWidth), alignment: .leading)
            }
            HStack(spacing: rem(RecordingIndicatorStyleMetrics.previewSpacing)) {
                Text(RecordingIndicatorStyleLogic.headers[1])
                    .frame(maxWidth: rem(RecordingIndicatorStyleMetrics.previewFieldSize.width))
                Text(RecordingIndicatorStyleLogic.headers[2])
                    .frame(maxWidth: rem(RecordingIndicatorStyleMetrics.previewFieldSize.width))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .font(TranscriberTheme.caption())
        .foregroundStyle(TranscriberTheme.textSecondary)
        .padding(.horizontal, TranscriberTheme.spacing16)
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
    /// Puts the previews under the name, for a page too narrow for the columns.
    var stacked = false
    let onSelect: (RecordingIndicatorStyle) -> Void
    @FocusState private var isFocused: Bool
    @State private var isHovered = false

    private var isSelected: Bool { selection == row.style }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: rem(RecordingIndicatorStyleMetrics.rowRadius))
    }

    var body: some View {
        Button {
            onSelect(row.style)
        } label: {
            columns
                .padding(.horizontal, TranscriberTheme.spacing16)
                .padding(.vertical, stacked ? TranscriberTheme.spacing16 : 0)
                .frame(maxWidth: .infinity, minHeight: rem(RecordingIndicatorStyleMetrics.rowHeight), alignment: .leading)
                .background(TranscriberTheme.surfacePrimary, in: shape)
                .overlay {
                    shape.fill(TranscriberTheme.textPrimary.opacity(isHovered ? TranscriberTheme.stateOverlayHover : 0))
                        .allowsHitTesting(false)
                }
                .overlay {
                    shape
                        .strokeBorder(isSelected ? TranscriberTheme.defaultAccent : TranscriberTheme.surfaceBorder,
                                      lineWidth: isSelected ? rem(RecordingIndicatorStyleMetrics.selectedBorderWidth) : 1)
                        .allowsHitTesting(false)
                }
                .transcriberFocusRing(shape, isFocused: isFocused)
                .contentShape(shape)
        }
        .featureTourTarget(row.style == .notch ? .recordingIndicatorStyle : nil)
        .buttonStyle(.plain)
        .focused($isFocused)
        .onHover { isHovered = $0 }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.title)
        .accessibilityValue(isSelected ? "Selected" : "Not selected")
        .accessibilityHint(row.detail)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}

private extension RecordingIndicatorStyleRow {
    @ViewBuilder var columns: some View {
        if stacked {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
                name
                previews
            }
        } else {
            HStack(alignment: .center, spacing: TranscriberTheme.spacing16) {
                name.frame(width: rem(RecordingIndicatorStyleMetrics.labelColumnWidth), alignment: .leading)
                previews
            }
        }
    }

    var name: some View {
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
            Spacer(minLength: 0)
        }
    }

    var previews: some View {
        HStack(spacing: rem(RecordingIndicatorStyleMetrics.previewSpacing)) {
            ForEach([row.atRest, row.recording], id: \.self) { preview in
                RecordingIndicatorPreview(style: row.style, preview: preview, accent: accent)
                    // At most the board's width. A narrow window shares what there is.
                    .frame(maxWidth: rem(RecordingIndicatorStyleMetrics.previewFieldSize.width))
                    .frame(height: rem(RecordingIndicatorStyleMetrics.previewFieldSize.height))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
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
            bars(TranscriberTheme.textPrimary)
                .modifier(PreviewPill(width: RecordingIndicatorStyleMetrics.capsuleWidth,
                                      height: RecordingIndicatorStyleMetrics.capsuleHeight))
        case .capsuleRecording:
            recordingCapsule
        case .barAtRest:
            RoundedRectangle(cornerRadius: rem(RecordingIndicatorStyleMetrics.quietBarHeight / 2))
                .fill(TranscriberTheme.textPrimary.opacity(TranscriberTheme.opacityStrong))
                .frame(width: rem(RecordingIndicatorStyleMetrics.quietBarWidth),
                       height: rem(RecordingIndicatorStyleMetrics.quietBarHeight))
        case .notchAtRest, .notchRecording:
            notch(active: preview == .notchRecording)
        }
    }

    private var recordingCapsule: some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            TranscriberStoredIcon(symbol: MeetingDiscardCopy.symbol, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(TranscriberTheme.textPrimary)
            bars(TranscriberTheme.recording)
            TranscriberIcon(.stop, size: TranscriberTheme.glyphSmall, weight: .state)
                .foregroundStyle(TranscriberTheme.textPrimary)
        }
        .modifier(PreviewPill(width: RecordingIndicatorStyleMetrics.recordingCapsuleWidth,
                              height: RecordingIndicatorStyleMetrics.recordingCapsuleHeight))
    }

    /// The top of a Mac display: the menu bar strip with the camera housing in it, both flush
    /// with the edge. Recording adds the listening bar directly below the housing and changes
    /// nothing else, so the two fields explain the style by their one difference.
    private func notch(active: Bool) -> some View {
        VStack(spacing: 0) {
            hardware(radius: active ? 0 : RecordingIndicatorStyleMetrics.notchRadius)
                .frame(width: rem(RecordingIndicatorStyleMetrics.housingSize.width),
                       height: rem(RecordingIndicatorStyleMetrics.housingSize.height))
            if active {
                HStack(spacing: TranscriberTheme.spacing8) {
                    Text("Listening")
                        .font(TranscriberTheme.font(size: RecordingIndicatorStyleMetrics.listeningFontSize, weight: .medium))
                    bars(TranscriberTheme.textPrimary)
                    // Listening is a dictation, which the notch cancels with a plain cross. The
                    // trash glyph is for a recording.
                    TranscriberIcon(.x, size: TranscriberTheme.glyphSmall)
                }
                .foregroundStyle(TranscriberTheme.textPrimary)
                .frame(width: rem(RecordingIndicatorStyleMetrics.notchBarSize.width),
                       height: rem(RecordingIndicatorStyleMetrics.notchBarSize.height))
                .background(hardware(radius: RecordingIndicatorStyleMetrics.notchRadius))
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
        .background(alignment: .top) {
            Rectangle()
                .fill(TranscriberTheme.textPrimary.opacity(TranscriberTheme.opacitySubtle))
                .frame(height: rem(RecordingIndicatorStyleMetrics.menuBarHeight))
        }
    }

    private func hardware(radius: CGFloat) -> some View {
        UnevenRoundedRectangle(bottomLeadingRadius: rem(radius), bottomTrailingRadius: rem(radius))
            .fill(TranscriberTheme.hardwareBlack)
    }

    private func bars(_ color: Color) -> some View {
        HStack(spacing: rem(RecordingIndicatorStyleMetrics.barSpacing)) {
            ForEach(0..<RecordingIndicatorStyleMetrics.barHeights.count, id: \.self) { index in
                RoundedRectangle(cornerRadius: rem(RecordingIndicatorStyleMetrics.barWidth / 2)).fill(color)
                    .frame(width: rem(RecordingIndicatorStyleMetrics.barWidth),
                           height: rem(RecordingIndicatorStyleMetrics.barHeights[index]))
            }
        }
    }
}

/// The raised pill of the floating styles. Its radius is half its height, so fill and edge share
/// one continuous outline.
private struct PreviewPill: ViewModifier {
    let width: CGFloat
    let height: CGFloat

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: rem(height / 2))
        content
            .frame(width: rem(width), height: rem(height))
            .background(TranscriberTheme.backgroundRaised, in: shape)
            .overlay { shape.strokeBorder(TranscriberTheme.borderStrong, lineWidth: 1) }
    }
}
