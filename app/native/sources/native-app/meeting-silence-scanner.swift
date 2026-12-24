// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Silence Scanner
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AVFoundation
import Foundation

// MARK: - 2. MEETING SILENCE GAP
struct MeetingSilenceGap: Equatable {
    let start: TimeInterval
    let end: TimeInterval

    var duration: TimeInterval { max(0, end - start) }
    var midpoint: TimeInterval { (start + end) / 2 }
}

// MARK: - 3. MEETING SILENCE SCAN RESULT
struct MeetingSilenceScanResult: Equatable {
    let duration: TimeInterval
    let gaps: [MeetingSilenceGap]
    let cuts: [TimeInterval]

    static let empty = MeetingSilenceScanResult(duration: 0, gaps: [], cuts: [])
}

// MARK: - 4. MEETING SILENCE SCANNER
public struct MeetingSilenceScanner {
    var minimumSilence: TimeInterval = 90
    var minimumSegment: TimeInterval = 60
    var silenceThreshold: Float = 0.01
    var windowSeconds: TimeInterval = 0.25

    public init(
        minimumSilence: TimeInterval = 90,
        minimumSegment: TimeInterval = 60,
        silenceThreshold: Float = 0.01,
        windowSeconds: TimeInterval = 0.25
    ) {
        self.minimumSilence = minimumSilence
        self.minimumSegment = minimumSegment
        self.silenceThreshold = silenceThreshold
        self.windowSeconds = windowSeconds
    }

    /// The length of an audio file, or nil when it cannot be read.
    static func duration(of url: URL) -> TimeInterval? {
        guard let file = try? AVAudioFile(forReading: url), file.length > 0 else { return nil }
        let sampleRate = file.processingFormat.sampleRate
        return sampleRate > 0 ? Double(file.length) / sampleRate : nil
    }

    func scan(url: URL, minimumSilence: TimeInterval? = nil, minimumSegment: TimeInterval? = nil) throws -> MeetingSilenceScanResult {
        let file = try AVAudioFile(forReading: url)
        let format = file.processingFormat
        let sampleRate = format.sampleRate
        guard sampleRate > 0, file.length > 0 else { return .empty }
        let framesPerWindow = max(1, Int((sampleRate * windowSeconds).rounded()))
        let bufferCapacity: AVAudioFrameCount = 4096
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: bufferCapacity) else {
            return .empty
        }
        let duration = Double(file.length) / sampleRate
        var amplitudes: [Float] = []
        var windowSum: Double = 0
        var windowFrames = 0
        var chunksRead: AVAudioFramePosition = 0
        while chunksRead < file.length {
            let remaining = AVAudioFrameCount(min(AVAudioFramePosition(bufferCapacity), file.length - chunksRead))
            try file.read(into: buffer, frameCount: remaining)
            let count = Int(buffer.frameLength)
            guard count > 0 else { break }
            if let data = buffer.floatChannelData {
                let channels = Int(format.channelCount)
                for index in 0..<count {
                    var value: Float = 0
                    for channel in 0..<channels { value += data[channel][index] }
                    value /= Float(max(1, channels))
                    windowSum += Double(value) * Double(value)
                    windowFrames += 1
                    if windowFrames >= framesPerWindow {
                        amplitudes.append(Float(sqrt(windowSum / Double(windowFrames))))
                        windowSum = 0
                        windowFrames = 0
                    }
                }
            }
            chunksRead += AVAudioFramePosition(count)
        }
        if windowFrames > 0 {
            amplitudes.append(Float(sqrt(windowSum / Double(windowFrames))))
        }
        return scan(
            amplitudes: amplitudes,
            windowSeconds: windowSeconds,
            duration: duration,
            minimumSilence: minimumSilence ?? self.minimumSilence,
            minimumSegment: minimumSegment
        )
    }

    /// Pure scan over window RMS amplitudes. A quiet run becomes a gap only
    /// when it lasts at least the minimum silence. A cut that would leave a part under the minimum
    /// segment is dropped, so silence at the start or the end does not cost the good cuts.
    func scan(
        amplitudes: [Float],
        windowSeconds: TimeInterval = 0.25,
        duration: TimeInterval? = nil,
        minimumSilence: TimeInterval? = nil,
        minimumSegment: TimeInterval? = nil
    ) -> MeetingSilenceScanResult {
        let totalDuration = duration ?? Double(amplitudes.count) * windowSeconds
        let minimum = minimumSilence ?? self.minimumSilence
        var gaps: [MeetingSilenceGap] = []
        var quietStart: Int?
        for (index, amplitude) in amplitudes.enumerated() {
            if amplitude < silenceThreshold {
                if quietStart == nil { quietStart = index }
            } else if let start = quietStart {
                appendGap(&gaps, startIndex: start, endIndex: index, windowSeconds: windowSeconds)
                quietStart = nil
            }
        }
        if let start = quietStart {
            appendGap(&gaps, startIndex: start, endIndex: amplitudes.count, windowSeconds: windowSeconds)
        }
        let qualifying = gaps.filter { $0.duration >= minimum }
        let segment = minimumSegment ?? self.minimumSegment
        var cuts: [TimeInterval] = []
        for cut in qualifying.map(\.midpoint) where cut > 0 && cut < totalDuration {
            if cut - (cuts.last ?? 0) >= segment, totalDuration - cut >= segment { cuts.append(cut) }
        }
        return MeetingSilenceScanResult(duration: totalDuration, gaps: qualifying, cuts: cuts)
    }

    private func appendGap(
        _ gaps: inout [MeetingSilenceGap],
        startIndex: Int,
        endIndex: Int,
        windowSeconds: TimeInterval
    ) {
        guard endIndex > startIndex else { return }
        gaps.append(MeetingSilenceGap(
            start: Double(startIndex) * windowSeconds,
            end: Double(endIndex) * windowSeconds
        ))
    }
}

// MARK: - 5. MEETING SILENCE AUTO STOP
enum MeetingSilenceNetDecision: Equatable, Sendable {
    case none
    case scheduleStop
}

/// Safety net for unreliable sources only. Both streams must stay quiet for the
/// whole threshold before one stop is scheduled.
struct MeetingSilenceAutoStopTracker: Equatable, Sendable {
    static let defaultThreshold: TimeInterval = 600
    static let thresholdRange: ClosedRange<TimeInterval> = 300...1800

    private(set) var threshold: TimeInterval = MeetingSilenceAutoStopTracker.defaultThreshold
    private(set) var bothQuietSince: Date?
    private(set) var isStopScheduled = false

    init(threshold: TimeInterval = MeetingSilenceAutoStopTracker.defaultThreshold) {
        self.threshold = Self.clamped(threshold)
    }

    static func clamped(_ value: TimeInterval) -> TimeInterval {
        min(max(value, thresholdRange.lowerBound), thresholdRange.upperBound)
    }

    mutating func configure(threshold: TimeInterval) {
        self.threshold = Self.clamped(threshold)
    }

    mutating func tick(
        now: Date,
        micQuiet: Bool,
        systemQuiet: Bool,
        isPaused: Bool,
        sourceClass: MeetingEndSourceClass
    ) -> MeetingSilenceNetDecision {
        guard sourceClass == .unreliable, !isPaused, micQuiet, systemQuiet else {
            bothQuietSince = nil
            isStopScheduled = false
            return .none
        }
        if bothQuietSince == nil { bothQuietSince = now }
        guard !isStopScheduled, let since = bothQuietSince,
              now.timeIntervalSince(since) >= threshold else { return .none }
        isStopScheduled = true
        return .scheduleStop
    }

    /// Keep recording leaves the same evidence quiet, while a later fresh
    /// silence run starts a new threshold and reports once again.
    mutating func keepRecording(now: Date, countdown: TimeInterval) {
        _ = now
        _ = countdown
        bothQuietSince = nil
        isStopScheduled = false
    }

    mutating func noteResume(now: Date) {
        _ = now
        bothQuietSince = nil
        isStopScheduled = false
    }

    /// A changed setting judges the standing quiet run again, without waiting for a new one.
    mutating func rejudge() {
        isStopScheduled = false
    }

    mutating func cancel() {
        bothQuietSince = nil
        isStopScheduled = false
    }
}
