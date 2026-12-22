// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Recording Player View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AVFoundation
import CryptoKit
import SwiftUI

// MARK: - 2. RECORDING WAVEFORM DATA
private struct RecordingWaveformData: Equatable {
    static let defaultBucketCount = 512
    private static let cacheMagic = Data("MWF1".utf8)
    private static let cacheVersion: UInt16 = 1

    let peaks: [UInt8]
    let duration: TimeInterval

    static func load(from url: URL, bucketCount: Int = defaultBucketCount) throws -> RecordingWaveformData {
        let file = try AVAudioFile(forReading: url)
        let frameTotal = max(Int(file.length), 1)
        let format = file.processingFormat
        let channelCount = max(Int(format.channelCount), 1)
        let capacity: AVAudioFrameCount = 8_192
        var peaks = Array(repeating: Double(0), count: bucketCount)
        var globalFrame = 0

        while file.framePosition < file.length {
            let remaining = Int(file.length - file.framePosition)
            let framesToRead = AVAudioFrameCount(min(Int(capacity), remaining))
            guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: framesToRead) else {
                break
            }
            try file.read(into: buffer, frameCount: framesToRead)
            guard buffer.frameLength > 0 else { break }

            if let channelData = buffer.floatChannelData {
                for frame in 0..<Int(buffer.frameLength) {
                    var samplePeak = Float(0)
                    for channel in 0..<channelCount {
                        samplePeak = max(samplePeak, abs(channelData[channel][frame]))
                    }
                    let bucket = min(
                        Int((Double(globalFrame + frame) / Double(frameTotal)) * Double(bucketCount)),
                        bucketCount - 1
                    )
                    peaks[bucket] = max(peaks[bucket], Double(samplePeak))
                }
            } else if let channelData = buffer.int16ChannelData {
                for frame in 0..<Int(buffer.frameLength) {
                    var samplePeak = Float(0)
                    for channel in 0..<channelCount {
                        samplePeak = max(samplePeak, Float(abs(Int(channelData[channel][frame]))) / Float(Int16.max))
                    }
                    let bucket = min(
                        Int((Double(globalFrame + frame) / Double(frameTotal)) * Double(bucketCount)),
                        bucketCount - 1
                    )
                    peaks[bucket] = max(peaks[bucket], Double(samplePeak))
                }
            }
            globalFrame += Int(buffer.frameLength)
        }

        let maxPeak = max(peaks.max() ?? 0, 0.01)
        let normalized = peaks.map { peak in
            UInt8(min(max(Int((peak / maxPeak * 255).rounded()), 10), 255))
        }
        let duration = Double(file.length) / max(format.sampleRate, 1)
        return RecordingWaveformData(peaks: normalized, duration: duration)
    }

    func encodedCacheData() -> Data {
        var data = Self.cacheMagic
        data.appendLittleEndian(Self.cacheVersion)
        data.appendLittleEndian(UInt16(min(peaks.count, Int(UInt16.max))))
        data.appendLittleEndian(duration.bitPattern)
        data.append(contentsOf: peaks)
        return data
    }

    static func decodeCacheData(_ data: Data) -> RecordingWaveformData? {
        var cursor = data.startIndex
        guard data.count >= cacheMagic.count + 2 + 2 + 8 else { return nil }
        guard data[cursor..<data.index(cursor, offsetBy: cacheMagic.count)] == cacheMagic else { return nil }
        cursor = data.index(cursor, offsetBy: cacheMagic.count)
        guard let version = data.readLittleEndian(UInt16.self, cursor: &cursor),
              version == cacheVersion,
              let count = data.readLittleEndian(UInt16.self, cursor: &cursor),
              let durationBits = data.readLittleEndian(UInt64.self, cursor: &cursor) else {
            return nil
        }
        let peakCount = Int(count)
        guard peakCount > 0, data.distance(from: cursor, to: data.endIndex) >= peakCount else { return nil }
        let peaks = Array(data[cursor..<data.index(cursor, offsetBy: peakCount)])
        return RecordingWaveformData(peaks: peaks, duration: Double(bitPattern: durationBits))
    }
}

// MARK: - 3. RECORDING WAVEFORM CACHE FILES
enum RecordingWaveformCacheFiles {
    enum SweepResult: Equatable {
        case completed(removed: Int)
        case skipped
    }

    static func cacheURL(
        for recordingURL: URL,
        supportDirectory: URL = AppIdentity.supportDirectoryURL,
        fileManager: FileManager = .default,
        createDirectory: Bool = true
    ) throws -> URL {
        let cacheKey = try cacheKey(for: recordingURL, fileManager: fileManager)
        return try cacheURL(
            for: cacheKey,
            supportDirectory: supportDirectory,
            fileManager: fileManager,
            createDirectory: createDirectory
        )
    }

    static func removeCachedWaveform(
        for recordingURL: URL,
        supportDirectory: URL = AppIdentity.supportDirectoryURL,
        fileManager: FileManager = .default
    ) throws {
        let url = try cacheURL(
            for: recordingURL,
            supportDirectory: supportDirectory,
            fileManager: fileManager,
            createDirectory: false
        )
        try removeCachedWaveform(at: url, fileManager: fileManager)
    }

    static func removeCachedWaveform(at url: URL, fileManager: FileManager = .default) throws {
        guard fileManager.fileExists(atPath: url.path) else { return }
        try fileManager.removeItem(at: url)
    }

    static func removeAllCachedWaveforms(
        supportDirectory: URL = AppIdentity.supportDirectoryURL,
        fileManager: FileManager = .default
    ) throws {
        let directory = cacheDirectory(supportDirectory: supportDirectory)
        guard fileManager.fileExists(atPath: directory.path) else { return }
        try fileManager.removeItem(at: directory)
    }

    @discardableResult
    static func removeLegacyJSONWaveformCaches(
        supportDirectory: URL = AppIdentity.supportDirectoryURL,
        fileManager: FileManager = .default,
        logger: ((String) -> Void)? = { fputs("\($0)\n", stderr) }
    ) -> SweepResult {
        let directory = cacheDirectory(supportDirectory: supportDirectory)
        guard let entries = try? fileManager.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        ) else {
            return .completed(removed: 0)
        }

        var removed = 0
        for entry in entries where entry.pathExtension.lowercased() == "json" {
            do {
                try fileManager.removeItem(at: entry)
                removed += 1
            } catch {
                continue
            }
        }
        if removed > 0 {
            logger?("[transcriber-native] cleaned up \(removed) legacy waveform JSON cache file\(removed == 1 ? "" : "s")")
        }
        return .completed(removed: removed)
    }

    @discardableResult
    static func sweepOrphanedCachedWaveforms(
        retainedRecordingURLs: [URL],
        supportDirectory: URL = AppIdentity.supportDirectoryURL,
        fileManager: FileManager = .default,
        logger: ((String) -> Void)? = { fputs("\($0)\n", stderr) }
    ) -> SweepResult {
        let directory = cacheDirectory(supportDirectory: supportDirectory)
        guard let entries = try? fileManager.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        ) else {
            return .completed(removed: 0)
        }
        guard let retainedCachePaths = retainedCachePaths(
            for: retainedRecordingURLs,
            supportDirectory: supportDirectory,
            fileManager: fileManager
        ) else {
            return .skipped
        }

        var removed = 0
        for entry in entries where entry.pathExtension.lowercased() == "mwf" {
            let cachePath = entry.standardizedFileURL.path
            guard !retainedCachePaths.contains(cachePath) else { continue }
            do {
                try fileManager.removeItem(at: entry)
                removed += 1
            } catch {
                continue
            }
        }
        if removed > 0 {
            logger?("[transcriber-native] cleaned up \(removed) orphaned waveform cache file\(removed == 1 ? "" : "s")")
        }
        return .completed(removed: removed)
    }

    static func cacheDirectory(supportDirectory: URL = AppIdentity.supportDirectoryURL) -> URL {
        supportDirectory.appendingPathComponent("waveform-cache", isDirectory: true)
    }

    private static func retainedCachePaths(
        for recordingURLs: [URL],
        supportDirectory: URL,
        fileManager: FileManager
    ) -> Set<String>? {
        var paths = Set<String>()
        for recordingURL in recordingURLs where fileManager.fileExists(atPath: recordingURL.path) {
            do {
                let cacheURL = try cacheURL(
                    for: recordingURL,
                    supportDirectory: supportDirectory,
                    fileManager: fileManager,
                    createDirectory: false
                )
                paths.insert(cacheURL.standardizedFileURL.path)
            } catch {
                return nil
            }
        }
        return paths
    }

    private static func cacheKey(for url: URL, fileManager: FileManager) throws -> String {
        let attributes = try fileManager.attributesOfItem(atPath: url.path)
        let size = (attributes[.size] as? NSNumber)?.uint64Value ?? 0
        let modified = (attributes[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0
        return "\(url.path)|\(size)|\(modified)"
    }

    private static func cacheURL(
        for cacheKey: String,
        supportDirectory: URL,
        fileManager: FileManager,
        createDirectory: Bool
    ) throws -> URL {
        let directory = cacheDirectory(supportDirectory: supportDirectory)
        if createDirectory {
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        let digest = SHA256.hash(data: Data(cacheKey.utf8))
        let filename = digest.map { String(format: "%02x", $0) }.joined() + ".mwf"
        return directory.appendingPathComponent(filename)
    }
}

// MARK: - 4. RECORDING WAVEFORM CACHE
private actor RecordingWaveformCache {
    static let shared = RecordingWaveformCache()

    private var memory: [String: RecordingWaveformData] = [:]
    private let fileManager = FileManager.default

    func waveform(for url: URL) throws -> RecordingWaveformData {
        let cacheURL = try RecordingWaveformCacheFiles.cacheURL(for: url, fileManager: fileManager)
        let cacheKey = cacheURL.path
        if let cached = memory[cacheKey] {
            return cached
        }

        if let data = try? Data(contentsOf: cacheURL),
           let cached = RecordingWaveformData.decodeCacheData(data) {
            memory[cacheKey] = cached
            return cached
        }

        let waveform = try RecordingWaveformData.load(from: url)
        memory[cacheKey] = waveform
        persist(waveform, to: cacheURL)
        return waveform
    }

    private func persist(_ waveform: RecordingWaveformData, to cacheURL: URL) {
        do {
            try waveform.encodedCacheData().write(to: cacheURL, options: .atomic)
        } catch {
            fputs("[meeting-recording-player] failed to persist waveform cache: \(error)\n", stderr)
        }
    }
}

// MARK: - 5. DATA EXTENSION
private extension Data {
    mutating func appendLittleEndian<T: FixedWidthInteger>(_ value: T) {
        var littleEndian = value.littleEndian
        Swift.withUnsafeBytes(of: &littleEndian) { bytes in
            append(contentsOf: bytes)
        }
    }

    func readLittleEndian<T: FixedWidthInteger>(_ type: T.Type, cursor: inout Index) -> T? {
        let byteCount = MemoryLayout<T>.size
        guard distance(from: cursor, to: endIndex) >= byteCount else { return nil }
        let next = index(cursor, offsetBy: byteCount)
        let value = self[cursor..<next].withUnsafeBytes { bytes in
            bytes.loadUnaligned(as: T.self)
        }
        cursor = next
        return T(littleEndian: value)
    }
}

// MARK: - 6. MEETING RECORDING PLAYER VIEW

/// Lets a caller hand in the playback model it already drives, and otherwise gives the player
/// a model of its own so call sites that pass only a path stay unchanged.
struct MeetingRecordingPlayerView: View {
    let recordingPath: String
    private let sharedPlayback: MeetingPlaybackModel?
    private let showsChrome: Bool
    private let showsControls: Bool

    @StateObject private var ownPlayback = MeetingPlaybackModel()

    init(recordingPath: String, playback: MeetingPlaybackModel? = nil, showsChrome: Bool = true,
         showsControls: Bool = true) {
        self.recordingPath = recordingPath
        self.sharedPlayback = playback
        self.showsChrome = showsChrome
        self.showsControls = showsControls
    }

    var body: some View {
        MeetingRecordingPlayerContent(recordingPath: recordingPath, playback: sharedPlayback ?? ownPlayback,
                                      showsChrome: showsChrome, showsControls: showsControls)
    }
}

private struct MeetingRecordingPlayerContent: View {
    let recordingPath: String
    @ObservedObject var playback: MeetingPlaybackModel
    let showsChrome: Bool
    var showsControls = true
    @Environment(\.meetingPlayerRenderPreview) private var preview: MeetingPlayerRenderPreview?

    @State private var waveform: RecordingWaveformData?
    @State private var loadFailed = false
    @State private var spaceMonitor: Any?

    private let timer = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()

    private var shownIsPlaying: Bool { preview?.isPlaying ?? playback.isPlaying }
    private var shownIsEnabled: Bool { preview != nil || playback.isLoaded }
    private var shownCurrentTime: TimeInterval { preview?.currentTime ?? playback.currentTime }
    private var shownRate: Float { preview?.rate ?? playback.rate }
    private var shownDuration: TimeInterval { preview?.duration ?? duration }
    private var shownPeaks: [UInt8] { preview?.peaks ?? waveform?.peaks ?? [] }
    private var showsWaveform: Bool { preview != nil || waveform != nil }

    var body: some View {
        HStack(spacing: TranscriberTheme.spacing12) {
            if showsControls {
                TranscriberPlayerControls(
                    isPlaying: shownIsPlaying,
                    isEnabled: shownIsEnabled,
                    onTogglePlayback: { playback.toggle() },
                    onSkipBack: { playback.skip(by: -15) },
                    onSkipForward: { playback.skip(by: 15) }
                )
            }

            Group {
                if showsWaveform {
                    RecordingWaveformView(
                        peaks: shownPeaks,
                        progress: progress,
                        duration: shownDuration,
                        onSeek: seek(to:)
                    )
                } else if loadFailed {
                    Text("Recording unavailable")
                        .font(TranscriberTheme.captionMedium())
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    HStack(spacing: TranscriberTheme.spacing8) {
                        ProgressView()
                            .controlSize(TranscriberTheme.controlSize(.small))
                        Text("Loading recording")
                            .font(TranscriberTheme.captionMedium())
                            .foregroundStyle(TranscriberTheme.textTertiary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .frame(height: rem(44))

            // The time where the playhead is, in white, and the length behind it in gray. A hidden
            // copy at the full length reserves the widest readout, so the waveform never shifts
            // when the current time gains a digit.
            ZStack(alignment: .trailing) {
                HStack(spacing: TranscriberTheme.spacing4) {
                    Text(MeetingPlayerLayout.paddedTime(shownDuration))
                        .font(TranscriberTheme.font(size: MeetingPageMetrics.playerTimeSize, weight: .semibold))
                    Text("/ \(MeetingPlayerLayout.paddedTime(shownDuration))")
                        .font(TranscriberTheme.font(size: MeetingPageMetrics.playerTimeSize, weight: .medium))
                }
                .hidden()
                .accessibilityHidden(true)
                HStack(spacing: TranscriberTheme.spacing4) {
                    Text(MeetingPlayerLayout.paddedTime(shownCurrentTime))
                        .font(TranscriberTheme.font(size: MeetingPageMetrics.playerTimeSize, weight: .semibold))
                        .foregroundStyle(TranscriberTheme.textPrimary)
                    Text("/ \(MeetingPlayerLayout.paddedTime(shownDuration))")
                        .font(TranscriberTheme.font(size: MeetingPageMetrics.playerTimeSize, weight: .medium))
                        .foregroundStyle(TranscriberTheme.textTertiary)
                }
            }
                .monospacedDigit()
                .lineLimit(1)
                .fixedSize()

            speedMenu

            // Space plays and pauses while no text field holds the keyboard.
            TranscriberKeyCap(glyph: "space")
                .help("Space plays or pauses the recording")
                .accessibilityHidden(true)
        }
        .playerChrome(showsChrome)
        .task(id: recordingPath) {
            guard preview == nil else { return }
            await loadRecording()
        }
        .onReceive(timer) { _ in
            playback.tick()
        }
        .onAppear {
            installSpaceMonitor()
        }
        .onChange(of: playback.isLoaded) { _, _ in
            installSpaceMonitor()
        }
        .onDisappear {
            removeSpaceMonitor()
            playback.unload()
        }
    }

    private var speedMenu: some View {
        let sections = [TranscriberActionSection(id: "playback-speed", actions: MeetingPlaybackModel.rates.map { value in
            TranscriberAction(id: "rate-\(value)", title: MeetingPlaybackModel.rateLabel(value), symbol: "gauge",
                         mark: value == shownRate ? .on : .off) {
                playback.setRate(value)
            }
        }, kind: .radio)]
        return TranscriberMenuTrigger(itemID: "player.speed", title: "Playback speed", sections: sections,
                                 keepsSectionTitles: true, help: "Playback speed", variant: .list) {
            TranscriberScopeChipLabel(title: MeetingPlaybackModel.rateLabel(shownRate))
                .monospacedDigit()
                .transcriberScopeChip()
        }
        .accessibilityLabel("Playback speed")
    }

    private var duration: TimeInterval {
        waveform?.duration ?? playback.duration
    }

    private var progress: CGFloat {
        guard shownDuration > 0 else { return 0 }
        return min(max(shownCurrentTime / shownDuration, 0), 1)
    }

    @MainActor
    private func loadRecording() async {
        playback.unload()
        waveform = nil
        loadFailed = false

        let url = URL(fileURLWithPath: recordingPath)
        do {
            let loadedWaveform = try await Task.detached(priority: .utility) {
                try await RecordingWaveformCache.shared.waveform(for: url)
            }.value
            try playback.load(url: url)
            waveform = loadedWaveform
        } catch {
            loadFailed = true
        }
    }

    /// Space is free for the transport only while the player is on screen with a recording
    /// loaded and no text view owns the keystroke. A local monitor is used because the player
    /// has no key focus of its own to receive one.
    private func installSpaceMonitor() {
        removeSpaceMonitor()
        guard playback.isLoaded else { return }
        spaceMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            let blocked: NSEvent.ModifierFlags = [.command, .option, .control, .shift]
            guard event.keyCode == 49,
                  event.modifierFlags.intersection(blocked).isEmpty else { return event }
            // The window is compared by identity value so no AppKit object is handed across
            // the boundary into the main actor work below.
            let eventWindow = event.window.map(ObjectIdentifier.init)
            let consumed = MainActor.assumeIsolated { () -> Bool in
                guard eventWindow == NSApp.keyWindow.map(ObjectIdentifier.init),
                      MeetingPlaybackModel.spaceTogglesPlayback(firstResponder: NSApp.keyWindow?.firstResponder)
                else { return false }
                playback.toggle()
                return true
            }
            return consumed ? nil : event
        }
    }

    private func removeSpaceMonitor() {
        guard let spaceMonitor else { return }
        NSEvent.removeMonitor(spaceMonitor)
        self.spaceMonitor = nil
    }

    private func seek(to progress: CGFloat) {
        playback.seek(toFraction: progress)
    }
}

private extension View {
    /// The card chrome the standalone player draws. The meeting page wraps the player in TranscriberCard instead.
    @ViewBuilder
    func playerChrome(_ active: Bool) -> some View {
        if active {
            self
                .padding(.leading, TranscriberTheme.spacing8)
                .padding(.trailing, TranscriberTheme.spacing12)
                .padding(.vertical, TranscriberTheme.spacing6)
                .background(TranscriberTheme.backgroundRaised)
                .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
                .overlay(
                    RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                        .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1)
                )
        } else {
            self
        }
    }
}

// MARK: - 7. PLAYER LAYOUT
/// The numbers and colors of the player row, kept out of the view so the tests read them.
enum MeetingPlayerLayout {
    static let playSize: CGFloat = 30
    /// Half the width of the hover time label, so it stays inside the waveform at either end.
    static let hoverLabelHalfWidth: CGFloat = 22

    /// Played bars, the playhead and the play button take Mist, the neutral fill of every primary
    /// action, so the player carries no hue; coral stays with live recording and destructive
    /// actions. The rest is white at 36 percent over the raised well, 3.32:1 against it, so the
    /// whole seek control reads, and the played bars read about 4:1 against the rest.
    static let playedInkHex = TranscriberTheme.defaultAccentHex
    static var playedInk: Color { TranscriberTheme.accent }
    static let unplayedOpacity: Double = 0.36
    /// Bars between the playhead and the pointer, brighter than the rest and still apart from the played hue.
    static let previewOpacity: Double = 0.5
    /// The glyph on the play button: Iron, the label of every Mist fill.
    static let playGlyphInkHex = TranscriberTheme.onAccentHex
    static var playGlyphInk: Color { TranscriberTheme.onAccent }

    /// Whether the bar starting at `x` lies behind the playhead.
    static func isPlayed(barX x: CGFloat, width: CGFloat, progress: CGFloat) -> Bool {
        width > 0 && x <= width * min(max(progress, 0), 1)
    }

    /// Where the pointer sits along the waveform, as a fraction kept inside it.
    static func fraction(x: CGFloat, width: CGFloat) -> CGFloat {
        guard width > 0 else { return 0 }
        return min(max(x / width, 0), 1)
    }

    static func formatTime(_ seconds: TimeInterval) -> String {
        let rounded = max(Int(seconds.isFinite ? seconds.rounded() : 0), 0)
        let hours = rounded / 3600
        let minutes = (rounded % 3600) / 60
        let secs = rounded % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return String(format: "%d:%02d", minutes, secs)
    }

    /// The meeting page player readout, with the minutes padded to two digits: `08:27 / 32:00`.
    static func paddedTime(_ seconds: TimeInterval) -> String {
        let rounded = max(Int(seconds.isFinite ? seconds.rounded() : 0), 0)
        let hours = rounded / 3600
        let minutes = (rounded % 3600) / 60
        let secs = rounded % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return String(format: "%02d:%02d", minutes, secs)
    }
}

// MARK: - 8. RECORDING WAVEFORM VIEW
struct RecordingWaveformView: View {
    let peaks: [UInt8]
    let progress: CGFloat
    var duration: TimeInterval = 0
    /// A pointer position to draw without a pointer, for a picture of the scrubbing state.
    var presetHover: CGFloat? = nil
    let onSeek: (CGFloat) -> Void
    @State private var hover: CGFloat?

    var body: some View {
        // Read in body so Observation tracks the zoom; a read inside the Canvas closure alone is not tracked.
        let m = TranscriberTheme.metrics
        let shownHover = presetHover ?? hover
        GeometryReader { proxy in
            Canvas { context, size in
                let sourceCount = peaks.count
                guard sourceCount > 0, size.width > 0, size.height > 0 else { return }
                let spacing: CGFloat = m.rem(2)
                let barCount = min(sourceCount, max(48, Int(size.width / m.rem(4))))
                let barWidth = max(1, (size.width - spacing * CGFloat(barCount - 1)) / CGFloat(barCount))
                let playedX = size.width * progress
                let hoverX = shownHover.map { size.width * $0 }

                for index in 0..<barCount {
                    let x = CGFloat(index) * (barWidth + spacing)
                    let peak = peakForVisibleBar(index, visibleCount: barCount, sourceCount: sourceCount)
                    let height = max(m.rem(4), size.height * peak)
                    let y = (size.height - height) / 2
                    let rect = CGRect(x: x, y: y, width: barWidth, height: height)
                    let played = MeetingPlayerLayout.isPlayed(barX: x, width: size.width, progress: progress)
                    // Bars between the playhead and the pointer brighten a little, so a click target reads.
                    let previewed = !played && hoverX.map { x <= $0 } == true
                    let color: Color = played ? MeetingPlayerLayout.playedInk
                        : TranscriberTheme.textPrimary.opacity(previewed ? MeetingPlayerLayout.previewOpacity : MeetingPlayerLayout.unplayedOpacity)
                    context.fill(
                        Path(roundedRect: rect, cornerRadius: barWidth / 2),
                        with: .color(color)
                    )
                }

                let playhead = CGRect(x: max(0, min(playedX - m.rem(1), size.width - m.rem(2))), y: 0, width: m.rem(2), height: size.height)
                context.fill(
                    Path(roundedRect: playhead, cornerRadius: m.rem(1)),
                    with: .color(MeetingPlayerLayout.playedInk)
                )
                if let hoverX {
                    let line = CGRect(x: max(0, min(hoverX, size.width - 1)), y: 0, width: 1, height: size.height)
                    context.fill(Path(line), with: .color(TranscriberTheme.textPrimary.opacity(MeetingRecordingPlayerMetrics.hoverLineOpacity)))
                }
            }
            .overlay {
                if let shownHover, duration > 0 {
                    // The time under the pointer, kept inside the waveform at either end.
                    let half = m.rem(MeetingPlayerLayout.hoverLabelHalfWidth)
                    Text(MeetingPlayerLayout.formatTime(duration * shownHover))
                        .font(TranscriberTheme.metadata())
                        .monospacedDigit()
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .padding(.horizontal, MeetingRecordingPlayerMetrics.timeLabelHorizontalInset)
                        .padding(.vertical, MeetingRecordingPlayerMetrics.timeLabelVerticalInset)
                        .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: MeetingRecordingPlayerMetrics.timeLabelCorner))
                        .overlay(RoundedRectangle(cornerRadius: MeetingRecordingPlayerMetrics.timeLabelCorner).strokeBorder(TranscriberTheme.listBorder, lineWidth: 1))
                        .fixedSize()
                        .position(x: min(max(proxy.size.width * shownHover, half), max(half, proxy.size.width - half)),
                                  y: m.rem(8))
                        .allowsHitTesting(false)
                }
            }
            .contentShape(Rectangle())
            .onContinuousHover { phase in
                switch phase {
                case .active(let point): hover = MeetingPlayerLayout.fraction(x: point.x, width: proxy.size.width)
                case .ended: hover = nil
                }
            }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard proxy.size.width > 0 else { return }
                        onSeek(MeetingPlayerLayout.fraction(x: value.location.x, width: proxy.size.width))
                    }
            )
        }
        .frame(minHeight: rem(36))
        .accessibilityLabel("Recording waveform")
    }

    private func peakForVisibleBar(_ index: Int, visibleCount: Int, sourceCount: Int) -> CGFloat {
        let start = index * sourceCount / visibleCount
        let end = max(start + 1, (index + 1) * sourceCount / visibleCount)
        let maxPeak = peaks[start..<min(end, sourceCount)].max() ?? 10
        return CGFloat(maxPeak) / 255
    }
}

// MARK: - 9. MEETING RECORDING PLAYER METRICS
/// The waveform hover line opacity and the hover time label's insets and corner. The theme
/// applies the window zoom when it reads a length.
private enum MeetingRecordingPlayerMetrics {
    static let hoverLineOpacity: Double = 0.5

    static var timeLabelHorizontalInset: CGFloat { rem(5) }
    static var timeLabelVerticalInset: CGFloat { rem(1) }
    static var timeLabelCorner: CGFloat { rem(4) }
}
