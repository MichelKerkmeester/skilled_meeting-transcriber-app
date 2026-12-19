// ───────────────────────────────────────────────────────────────
// MODULE: Local Storage Usage View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI
import MuesliCore

struct LocalStorageUsageView: View {
    @State private var usage: LocalStorageUsage?
    @State private var refreshID = UUID()
    @State private var isScanning = false
    @State private var showModels = false
    @State private var showDetails = false

    /// Category tags of the usage bar: the four rationed hues first, then three grays, so the
    /// bar stays mostly achromatic and no category borrows the look of a control.
    private let categories: [(LocalStorageUsage.Category, String, String, Color)] = [
        (.models, "Downloaded models", "cpu", MuesliTheme.info),
        (.meetingAudio, "Meeting audio", "waveform", MuesliTheme.success),
        (.meetingVideo, "Meeting video", "video", MuesliTheme.transcribing),
        (.feedbackCaptures, "Vidshot captures", "camera.viewfinder", MuesliTheme.recording),
        (.database, "Notes, transcripts & app database", "externaldrive", MuesliTheme.storageDatabase),
        (.waveformCache, "Audio waveform cache", "waveform.path", MuesliTheme.storageWaveformCache),
        (.other, "Other app data", "folder", MuesliTheme.storageOther)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing16) {
            // One form row: the label on the left, the total and refresh on the right. The
            // breakdown opens beneath it on demand.
            HStack(alignment: .center, spacing: MuesliTheme.spacing8) {
                Button { showDetails.toggle() } label: {
                    HStack(spacing: MuesliTheme.spacing6) {
                        Text("\(AppIdentity.displayName) data and downloaded models")
                            .font(MuesliTheme.body())
                            .foregroundStyle(MuesliTheme.textPrimary)
                        if usage != nil {
                            MuesliIcon((showDetails) ? .caretDown : .caretRight, size: MuesliTheme.glyphSmall)
                                .foregroundStyle(MuesliTheme.textTertiary)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(usage == nil)
                .accessibilityLabel("\(AppIdentity.displayName) data and downloaded models")
                .accessibilityValue(showDetails ? "Expanded" : "Collapsed")
                Spacer()
                if isScanning { ProgressView().controlSize(MuesliTheme.controlSize(.small)) }
                Text(usage.map { formatted($0.totalBytes) } ?? "Calculating…")
                    .font(MuesliTheme.body())
                    .monospacedDigit()
                    .foregroundStyle(MuesliTheme.textSecondary)
                Button { refreshID = UUID() } label: {
                    MuesliIcon(.arrowClockwise, size: MuesliTheme.glyphMedium).frame(width: rem(24), height: rem(24))
                }
                    .buttonStyle(.muesli(.quiet)).disabled(isScanning).help("Refresh storage usage")
                    .accessibilityLabel("Refresh storage usage")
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
                .frame(height: rem(8)).background(.quaternary).clipShape(Capsule())
                .accessibilityHidden(true)

                ForEach(categories, id: \.0) { category, title, icon, color in
                    VStack(spacing: MuesliTheme.spacing12) {
                        HStack(spacing: MuesliTheme.spacing12) {
                            if category == .feedbackCaptures {
                                VidshotIcon().frame(width: rem(16), height: rem(16)).foregroundStyle(color).frame(width: rem(20))
                            } else {
                                MuesliStoredIcon(symbol: icon, size: MuesliTheme.glyphMedium).foregroundStyle(color).frame(width: rem(20))
                            }
                            if category == .models && !usage.models.isEmpty {
                                Button { showModels.toggle() } label: {
                                    HStack(spacing: MuesliTheme.spacing6) {
                                        Text(title)
                                        MuesliIcon(showModels ? .caretDown : .caretRight, size: MuesliTheme.glyphSmall)
                                    }
                                    .contentShape(Rectangle())
                                }.buttonStyle(.plain)
                                .accessibilityValue(showModels ? "Expanded" : "Collapsed")
                            } else { Text(title) }
                            Spacer()
                            Text(formatted(usage.bytes[category, default: 0])).monospacedDigit().foregroundStyle(MuesliTheme.textSecondary)
                        }
                        if category == .models && showModels {
                            ForEach(usage.models) { model in
                                HStack {
                                    Text(model.name).lineLimit(1).help(model.name)
                                    Spacer()
                                    Text(formatted(model.bytes)).monospacedDigit()
                                }.font(MuesliTheme.font(.caption)).foregroundStyle(MuesliTheme.textSecondary).padding(.leading, LocalStorageUsageMetrics.modelRowLeadingInset)
                            }
                        }
                    }
                }
                Divider()
                HStack {
                    Text("Includes shared model caches")
                        .help("Allocated file sizes in \(AppIdentity.displayName)'s app data and known model folders. Model caches may also be used by other \(AppIdentity.displayName) builds or apps. The database includes dictation history. APFS sharing and compression can affect physical disk usage. App binaries, temporary recordings and system-managed caches are excluded.")
                    Spacer()
                    if let free = usage.freeBytes { Text("\(formatted(free)) available") }
                }.font(MuesliTheme.font(.caption)).foregroundStyle(MuesliTheme.textSecondary)
                if usage.unavailableLocations > 0 {
                    Text("Some files could not be measured. Totals may be incomplete.").font(MuesliTheme.font(.caption)).foregroundStyle(MuesliTheme.textSecondary)
                }
            }
        }
        .task(id: refreshID) {
            isScanning = true
            let support = AppIdentity.supportDirectoryURL
            let home = FileManager.default.homeDirectoryForCurrentUser
            let roots = [support.appendingPathComponent("Models"), home.appendingPathComponent(".cache/muesli/models"),
                         ManagedASRModelPlans.fluidAudioModelsRoot(),
                         home.appendingPathComponent("Documents/huggingface/models/argmaxinc/whisperkit-coreml")]
            let scan = Task.detached(priority: .utility) { LocalStorageUsage.scan(support: support, modelRoots: roots) }
            let snapshot = await withTaskCancellationHandler { await scan.value } onCancel: { scan.cancel() }
            guard !Task.isCancelled else { return }
            usage = snapshot
            isScanning = false
        }
    }

    private func formatted(_ bytes: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }
}

// MARK: - LOCAL STORAGE USAGE METRICS
/// The nested model row leading inset beside the shared theme spacing roles. The theme applies
/// the window zoom when it reads a length.
private enum LocalStorageUsageMetrics {
    static var modelRowLeadingInset: CGFloat { rem(30) }
}
