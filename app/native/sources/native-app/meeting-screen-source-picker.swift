// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Screen Source Picker
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import SwiftUI
import ScreenCaptureKit

@MainActor
struct MeetingScreenSource: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let filter: SCContentFilter
    let isDisplay: Bool
    let icon: NSImage?
}

/// What a thumbnail draws in place of a capture, for a render that has no window to capture.
enum MeetingScreenPreviewRender {
    case picture(NSImage)
    case unavailable
}

/// The height of a source thumbnail in the grid.
enum MeetingScreenSourcePickerLogic {
    /// The thumbnail gives up height first, so one whole card stands in a short window. Until
    /// the grid is measured it takes its full height.
    static func thumbnailHeight(viewport: CGFloat, besideThumbnail: CGFloat,
                                range: ClosedRange<CGFloat>) -> CGFloat {
        guard viewport > 0 else { return range.upperBound }
        return min(max(viewport - besideThumbnail, range.lowerBound), range.upperBound)
    }
}

@MainActor
struct MeetingScreenSourcePicker: View {
    let sources: [MeetingScreenSource]
    /// Only renders set this, by source id. A source named here is never captured.
    var previewRenders: [String: MeetingScreenPreviewRender] = [:]
    let complete: (MeetingScreenSource?, Bool) -> Void
    @Environment(\.zoomPresentingContentSize) private var presentingContentSize
    @State private var selectedID: String?
    @State private var displays = false
    @State private var announce = false
    /// The room the grid has, cue band included, and the height of a card's two lines of words.
    @State private var gridHeight: CGFloat = 0
    @State private var labelsHeight: CGFloat = 0

    private var visibleSources: [MeetingScreenSource] { sources.filter { $0.isDisplay == displays } }

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
            Text("Choose what to record").font(TranscriberTheme.font(.title2))
            Text("Screen and meeting audio are saved on this Mac.").foregroundStyle(TranscriberTheme.textSecondary)
            // Keep the filter in a small track beside its name: the settled switch row is 28 high.
            HStack(spacing: TranscriberTheme.spacing8) {
                Text("Source").accessibilityHidden(true)
                TranscriberSegmentedControl(
                    options: [false, true],
                    selection: $displays,
                    accessibilityLabel: "Source",
                    selectedKind: .tinted,
                    size: .control(.regular),
                    title: { $0 ? "Entire displays" : "Windows" }
                )
            }
            if visibleSources.isEmpty {
                TranscriberEmptyState(
                    symbol: "macwindow",
                    title: "No windows to record",
                    detail: "Choose an entire display instead."
                )
                .transcriberEmptyPlacement()
            } else {
                SidebarFadingScroll(surface: TranscriberTheme.backgroundBase,
                                    cue: .words(leadingInset: MeetingScreenSourcePickerMetrics.gridInset),
                                    keepsSystemScroller: true,
                                    bottomInset: MeetingScreenSourcePickerMetrics.gridInset) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: MeetingScreenSourcePickerMetrics.sourceColumnMinimum), spacing: TranscriberTheme.spacing12)], spacing: TranscriberTheme.spacing12) {
                        ForEach(visibleSources) { source in
                            sourceCard(source)
                                .modifier(SidebarWholeRow())
                        }
                    }.padding(MeetingScreenSourcePickerMetrics.gridInset)
                }
                // The grid keeps its ring padding inside, so the scroll gives it back and the
                // cards and the cue start and end on the sheet inset.
                .padding(.horizontal, -MeetingScreenSourcePickerMetrics.gridInset)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { gridHeight = $0 }
            }
            TranscriberDivider(tone: .surface)
            Toggle("Play ‘This meeting is being recorded’", isOn: $announce)
                .toggleStyle(ZoomedCheckboxStyle(showsLabel: true))
            Text("Let participants know before recording. Playback on this Mac may not reach remote participants.")
                .font(TranscriberTheme.font(.caption)).foregroundStyle(TranscriberTheme.textSecondary)
                // The description starts where the label does, past the box and its gap.
                .padding(.leading, MeetingScreenSourcePickerMetrics.checkLabelInset)
            }
            .padding(TranscriberTheme.spacing24)
            .frame(maxHeight: .infinity, alignment: .top)

            TranscriberSheetFooter(height: 60) {
                Spacer(minLength: TranscriberTheme.spacing8)
                Button { complete(nil, false) } label: { TranscriberSheetActionLabel("Cancel") }
                    .buttonStyle(.transcriber(.secondary))
                    .keyboardShortcut(.cancelAction)
                Button {
                    complete(sources.first { $0.id == selectedID }, announce)
                } label: {
                    TranscriberSheetActionLabel("Record screen")
                }
                .keyboardShortcut(.defaultAction)
                .disabled(selectedID == nil)
                .buttonStyle(.transcriber(.primary))
            }
        }
        .foregroundStyle(TranscriberTheme.textPrimary)
        .frame(width: sheetSize.width, height: sheetSize.height)
        .background(TranscriberTheme.backgroundBase)
        .font(TranscriberTheme.body())
        .onChange(of: displays) { _, _ in selectedID = nil }
    }

    private func sourceCard(_ source: MeetingScreenSource) -> some View {
        Button { selectedID = source.id } label: {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                MeetingScreenThumbnail(source: source, render: previewRenders[source.id])
                    .frame(height: thumbnailHeight).frame(maxWidth: .infinity)
                    .background(.black.opacity(TranscriberTheme.opacityLight))
                    .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                    HStack(spacing: TranscriberTheme.spacing6) {
                        if let icon = source.icon { Image(nsImage: icon).resizable()
                            .frame(width: MeetingScreenSourcePickerMetrics.sourceIconSide,
                                   height: MeetingScreenSourcePickerMetrics.sourceIconSide) }
                        Text(source.title).font(TranscriberTheme.font(.headline)).lineLimit(1)
                    }
                    Text(source.subtitle).font(TranscriberTheme.font(.caption)).transcriberCardInk(TranscriberTheme.textSecondary).lineLimit(1)
                }
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { labelsHeight = $0 }
            }
            .padding(TranscriberTheme.spacing8)
        }
        .buttonStyle(TranscriberSelectableCardStyle(isSelected: selectedID == source.id))
        .accessibilityLabel("\(source.title), \(source.subtitle)")
        .accessibilityAddTraits(selectedID == source.id ? .isSelected : [])
    }

    private var thumbnailHeight: CGFloat {
        // The grid inset, the card's two paddings and gap, its words, and under the card the
        // cue band and the fade over the list's end.
        let beside = MeetingScreenSourcePickerMetrics.gridInset + 3 * TranscriberTheme.spacing8 + labelsHeight
            + 2 * TranscriberTheme.spacing24
        return MeetingScreenSourcePickerLogic.thumbnailHeight(
            viewport: gridHeight, besideThumbnail: beside,
            range: MeetingScreenSourcePickerMetrics.thumbnailRange)
    }

    /// The zoomed sheet, capped to the window that presents it and to the screen. The base is the
    /// size at actual size and below, so those steps lay out exactly as before.
    private var sheetSize: CGSize {
        TranscriberZoomWindowSizing.sheetContentSize(
            base: CGSize(width: 700, height: 540), factor: TranscriberTheme.zoom.factor,
            screen: NSScreen.main?.visibleFrame.size, presenting: presentingContentSize
        )
    }
}

@MainActor
private struct MeetingScreenThumbnail: View {
    let source: MeetingScreenSource
    let render: MeetingScreenPreviewRender?
    @State private var image: NSImage?
    @State private var failed = false

    private var shownImage: NSImage? {
        if case .picture(let picture)? = render { return picture }
        return image
    }

    private var showsFailure: Bool {
        if case .unavailable? = render { return true }
        return failed
    }

    var body: some View {
        Group {
            if let shownImage { Image(nsImage: shownImage).resizable().scaledToFit() }
            else if showsFailure { Label { Text("Preview unavailable") } icon: { TranscriberIcon(.cards, size: TranscriberTheme.glyphMedium) }.font(TranscriberTheme.font(.caption)).foregroundStyle(TranscriberTheme.textSecondary) }
            else { ProgressView().transcriberSpinner() }
        }
        .task(id: source.id) {
            guard render == nil else { return }
            let config = SCStreamConfiguration()
            let rect = source.filter.contentRect
            // Capture pixels for the thumbnail bitmap, not a layout length, so it stays fixed.
            config.width = 440
            config.height = max(2, Int(440 * rect.height / max(1, rect.width)))
            config.showsCursor = false
            config.scalesToFit = true
            config.ignoreShadowsSingleWindow = true
            do {
                let captured = try await SCScreenshotManager.captureImage(contentFilter: source.filter, configuration: config)
                guard !Task.isCancelled else { return }
                image = NSImage(cgImage: captured, size: .zero)
            } catch { if !Task.isCancelled { failed = true } }
        }
    }
}

// MARK: - 4. MEETING SCREEN SOURCE PICKER METRICS
/// The grid inset beside the shared theme roles. The theme applies the
/// window zoom when it reads a length.
private enum MeetingScreenSourcePickerMetrics {
    static var gridInset: CGFloat { rem(2) }
    /// The check box's side and the gap to its label.
    static var checkLabelInset: CGFloat { rem(16) + TranscriberTheme.spacing8 }
    static var thumbnailRange: ClosedRange<CGFloat> { rem(64)...rem(120) }
    static var sourceColumnMinimum: CGFloat { rem(200) }
    static var sourceIconSide: CGFloat { rem(18) }
}
