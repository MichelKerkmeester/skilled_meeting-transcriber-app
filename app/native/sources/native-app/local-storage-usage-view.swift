// ───────────────────────────────────────────────────────────────
// MODULE: Local Storage Usage View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI
import TranscriberCore

struct LocalStorageUsageView: View {
    @State private var usage: LocalStorageUsage?
    @State private var refreshID = UUID()
    @State private var isScanning = false
    @State private var showModels = false
    @State private var showDetails = false

    /// Category tags of the usage bar: the four rationed hues first, then three grays, so the
    /// bar stays mostly achromatic and no category borrows the look of a control.
    private let categories: [(LocalStorageUsage.Category, String, String, Color)] = [
        (.models, "Downloaded models", "cpu", TranscriberTheme.info),
        (.meetingAudio, "Meeting audio", "waveform", TranscriberTheme.success),
        (.meetingVideo, "Meeting video", "video", TranscriberTheme.transcribing),
        (.database, "Notes, transcripts & app database", "externaldrive", TranscriberTheme.storageDatabase),
        (.waveformCache, "Audio waveform cache", "waveform.path", TranscriberTheme.storageWaveformCache),
        (.other, "Other app data", "folder", TranscriberTheme.storageOther)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
            // One form row: the label on the left, then the total, refresh and the caret. The
            // breakdown opens beneath it on demand, from anywhere on the row but refresh.
            HStack(alignment: .center, spacing: TranscriberTheme.spacing8) {
                Button(action: toggleDetails) {
                    HStack(spacing: TranscriberTheme.spacing8) {
                        Text("App data and downloaded models")
                            .font(TranscriberTheme.body())
                            .foregroundStyle(TranscriberTheme.textPrimary)
                        Spacer()
                        if isScanning { ProgressView().transcriberSpinner() }
                        Text(totalText)
                            .font(TranscriberTheme.body())
                            .monospacedDigit()
                            .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                    .frame(minHeight: rem(SettingsFormMetrics.rowHeight))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(usage == nil)
                .accessibilityLabel("App data and downloaded models")
                .accessibilityValue("\(totalText), \(showDetails ? "Expanded" : "Collapsed")")
                Button { refreshID = UUID() } label: {
                    TranscriberIcon(.arrowClockwise, size: TranscriberTheme.glyphMedium).frame(width: TranscriberTheme.controlHeight, height: TranscriberTheme.controlHeight)
                }
                    .buttonStyle(.transcriber(.quiet)).disabled(isScanning).help("Refresh storage usage")
                    .accessibilityLabel("Refresh storage usage")
                // The caret keeps its place while the first total is still being measured. The
                // row's button speaks for it.
                TranscriberIcon(showDetails ? .caretDown : .caretRight, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .frame(minHeight: rem(SettingsFormMetrics.rowHeight))
                    .contentShape(Rectangle())
                    .onTapGesture(perform: toggleDetails)
                    .opacity(usage == nil ? 0 : 1)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: rem(SettingsFormMetrics.rowHeight))
            if let usage, showDetails {
                GeometryReader { geometry in
                    HStack(spacing: 0) {
                        ForEach(categories, id: \.0) { category, _, _, color in
                            Rectangle().fill(color).frame(width: geometry.size.width * Double(usage.bytes[category, default: 0]) / Double(max(1, usage.totalBytes)))
                        }
                    }
                }
                .frame(height: LocalStorageUsageMetrics.barHeight).background(TranscriberTheme.chartTrack).clipShape(Capsule())
                .accessibilityHidden(true)

                ForEach(categories, id: \.0) { category, title, icon, color in
                    VStack(spacing: TranscriberTheme.spacing12) {
                        HStack(spacing: TranscriberTheme.spacing12) {
                            TranscriberStoredIcon(symbol: icon, size: TranscriberTheme.glyphMedium).foregroundStyle(color).frame(width: LocalStorageUsageMetrics.iconColumn)
                            if category == .models && !usage.models.isEmpty {
                                Button { showModels.toggle() } label: {
                                    HStack(spacing: TranscriberTheme.spacing6) {
                                        Text(title)
                                        TranscriberIcon(showModels ? .caretDown : .caretRight, size: TranscriberTheme.glyphSmall)
                                    }
                                    .contentShape(Rectangle())
                                }.buttonStyle(.plain)
                                .accessibilityValue(showModels ? "Expanded" : "Collapsed")
                            } else { Text(title) }
                            Spacer()
                            Text(formatted(usage.bytes[category, default: 0])).monospacedDigit().foregroundStyle(TranscriberTheme.textSecondary)
                        }
                        if category == .models && showModels {
                            ForEach(usage.models) { model in
                                HStack {
                                    Text(model.name).lineLimit(1).help(model.name)
                                    Spacer()
                                    Text(formatted(model.bytes)).monospacedDigit()
                                }.font(TranscriberTheme.font(.caption)).foregroundStyle(TranscriberTheme.textSecondary).padding(.leading, LocalStorageUsageMetrics.modelRowLeadingInset)
                            }
                        }
                    }
                }
                SettingsDivider()
                HStack {
                    Text("Includes shared model caches")
                        .help("Allocated file sizes in \(AppIdentity.displayName)'s app data and known model folders. Model caches may also be used by other \(AppIdentity.displayName) builds or apps. The database includes dictation history. APFS sharing and compression can affect physical disk usage. App binaries, temporary recordings and system-managed caches are excluded.")
                    Spacer()
                    if let free = usage.freeBytes { Text("\(formatted(free)) available") }
                }.font(TranscriberTheme.font(.caption)).foregroundStyle(TranscriberTheme.textSecondary)
                if usage.unavailableLocations > 0 {
                    Text("Some files could not be measured. Totals may be incomplete.").font(TranscriberTheme.font(.caption)).foregroundStyle(TranscriberTheme.textSecondary)
                }
            }
        }
        // Opened, the last line would stand on the card's edge.
        .padding(.bottom, showDetails && usage != nil ? rem(SettingsFormMetrics.cardBlockCompactInset) : 0)
        .task(id: refreshID) {
            isScanning = true
            let support = AppIdentity.supportDirectoryURL
            let home = FileManager.default.homeDirectoryForCurrentUser
            let roots = [support.appendingPathComponent("Models"), home.appendingPathComponent(".cache/transcriber/models"),
                         ManagedASRModelPlans.fluidAudioModelsRoot(),
                         home.appendingPathComponent("Documents/huggingface/models/argmaxinc/whisperkit-coreml")]
            let scan = Task.detached(priority: .utility) { LocalStorageUsage.scan(support: support, modelRoots: roots) }
            let snapshot = await withTaskCancellationHandler { await scan.value } onCancel: { scan.cancel() }
            guard !Task.isCancelled else { return }
            usage = snapshot
            isScanning = false
        }
    }

    private var totalText: String { usage.map { formatted($0.totalBytes) } ?? "Calculating…" }

    private func toggleDetails() {
        if usage != nil { showDetails.toggle() }
    }

    private func formatted(_ bytes: Int64) -> String { Self.sizeText(bytes) }

    /// Nothing reads as a figure like every other size, not as the word "Zero".
    static func sizeText(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        formatter.allowsNonnumericFormatting = false
        return formatter.string(fromByteCount: bytes)
    }
}

// MARK: - LOCAL STORAGE USAGE METRICS
/// The nested model row leading inset beside the shared theme spacing roles. The theme applies
/// the window zoom when it reads a length.
private enum LocalStorageUsageMetrics {
    static var modelRowLeadingInset: CGFloat { rem(30) }
    static var barHeight: CGFloat { rem(8) }
    static var iconColumn: CGFloat { rem(20) }
}
