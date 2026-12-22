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

@MainActor
struct MeetingScreenSourcePicker: View {
    let sources: [MeetingScreenSource]
    let complete: (MeetingScreenSource?, Bool) -> Void
    @Environment(\.zoomPresentingContentSize) private var presentingContentSize
    @State private var selectedID: String?
    @State private var displays = false
    @State private var announce = false

    private var visibleSources: [MeetingScreenSource] { sources.filter { $0.isDisplay == displays } }

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
            Text("Choose what to record").font(TranscriberTheme.font(.title2))
            Text("Screen and meeting audio are saved on this Mac.").foregroundStyle(TranscriberTheme.textSecondary)
            // Tinted and compact: a list filter in a sheet whose Record Screen button is primary.
            HStack(spacing: TranscriberTheme.spacing8) {
                Text("Source").accessibilityHidden(true)
                TranscriberSegmentedControl(
                    options: [false, true],
                    selection: $displays,
                    accessibilityLabel: "Source",
                    selectedKind: .tinted,
                    size: .compact,
                    title: { $0 ? "Entire displays" : "Windows" }
                )
            }
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: rem(200)), spacing: TranscriberTheme.spacing12)], spacing: TranscriberTheme.spacing12) {
                    ForEach(visibleSources) { source in
                        Button { selectedID = source.id } label: {
                            VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                                MeetingScreenThumbnail(source: source)
                                    .frame(height: rem(120)).frame(maxWidth: .infinity)
                                    .background(.black.opacity(TranscriberTheme.opacityLight))
                                    .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
                                HStack(spacing: TranscriberTheme.spacing6) {
                                    if let icon = source.icon { Image(nsImage: icon).resizable().frame(width: rem(18), height: rem(18)) }
                                    Text(source.title).font(TranscriberTheme.font(.headline)).lineLimit(1)
                                }
                                Text(source.subtitle).font(TranscriberTheme.font(.caption)).foregroundStyle(TranscriberTheme.textSecondary).lineLimit(1)
                            }
                            .padding(TranscriberTheme.spacing8)
                            .background(selectedID == source.id ? TranscriberTheme.accentSubtle : TranscriberTheme.surfacePrimary)
                            .clipShape(RoundedRectangle(cornerRadius: MeetingScreenSourcePickerMetrics.cardCorner))
                            .overlay(RoundedRectangle(cornerRadius: MeetingScreenSourcePickerMetrics.cardCorner).strokeBorder(selectedID == source.id ? TranscriberTheme.accentText : TranscriberTheme.surfaceBorder, lineWidth: selectedID == source.id ? rem(2) : 1))
                        }.buttonStyle(.plain)
                        .accessibilityLabel("\(source.title), \(source.subtitle)")
                        .accessibilityAddTraits(selectedID == source.id ? .isSelected : [])
                    }
                }.padding(MeetingScreenSourcePickerMetrics.gridInset)
                if visibleSources.isEmpty { Text("No available windows. Choose an entire display instead.").foregroundStyle(TranscriberTheme.textSecondary).padding() }
            }
            Divider()
            Toggle("Play ‘This meeting is being recorded’", isOn: $announce)
            Text("Let participants know before recording. Playback on this Mac may not reach remote participants.")
                .font(TranscriberTheme.font(.caption)).foregroundStyle(TranscriberTheme.textSecondary)
            HStack {
                Button("Cancel") { complete(nil, false) }.keyboardShortcut(.cancelAction)
                Spacer()
                Button {
                    complete(sources.first { $0.id == selectedID }, announce)
                } label: {
                    Text("Record Screen")
                        .font(TranscriberTheme.captionSemibold())
                        .padding(.horizontal, TranscriberTheme.spacing12)
                        .frame(minHeight: rem(28))
                }
                .keyboardShortcut(.defaultAction)
                .disabled(selectedID == nil)
                .buttonStyle(.transcriber(.primary))
            }
        }
        .padding(TranscriberTheme.spacing24).frame(width: sheetSize.width, height: sheetSize.height)
        .background(TranscriberTheme.backgroundBase)
        .font(TranscriberTheme.body())
        .onChange(of: displays) { _, _ in selectedID = nil }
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
    @State private var image: NSImage?
    @State private var failed = false

    var body: some View {
        Group {
            if let image { Image(nsImage: image).resizable().scaledToFit() }
            else if failed { Label { Text("Preview unavailable") } icon: { TranscriberIcon(.cards, size: TranscriberTheme.glyphMedium) }.font(TranscriberTheme.font(.caption)).foregroundStyle(TranscriberTheme.textSecondary) }
            else { ProgressView().controlSize(TranscriberTheme.controlSize(.small)) }
        }
        .task(id: source.id) {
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
/// The source card corner and grid inset beside the shared theme roles. The theme applies the
/// window zoom when it reads a length.
private enum MeetingScreenSourcePickerMetrics {
    static var cardCorner: CGFloat { rem(12) }
    static var gridInset: CGFloat { rem(2) }
}
