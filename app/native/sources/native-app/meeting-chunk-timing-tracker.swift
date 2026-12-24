// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Chunk Timing Tracker
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

struct MeetingChunkTimingSnapshot: Equatable, Sendable {
    let startSampleIndex: Int64
    let sampleCount: Int64

    var startTimeSeconds: TimeInterval {
        Double(startSampleIndex) / Double(MeetingChunkTimingTracker.sampleRate)
    }

    var durationSeconds: TimeInterval {
        Double(sampleCount) / Double(MeetingChunkTimingTracker.sampleRate)
    }
}

struct MeetingChunkTimingTracker: Sendable {
    static let sampleRate = 16_000

    private var currentChunkStartSampleIndex: Int64?
    private var currentChunkSampleCount: Int64 = 0

    /// Whether the open chunk is running and holds no audio yet.
    var isAtChunkStart: Bool { currentChunkStartSampleIndex != nil && currentChunkSampleCount == 0 }

    mutating func start() {
        currentChunkStartSampleIndex = 0
        currentChunkSampleCount = 0
    }

    mutating func append(sampleCount: Int) {
        guard sampleCount > 0, currentChunkStartSampleIndex != nil else { return }
        currentChunkSampleCount += Int64(sampleCount)
    }

    /// Where the next sample falls on the recorded clock, nil while nothing records.
    var endSampleIndex: Int64? { currentChunkStartSampleIndex.map { $0 + currentChunkSampleCount } }

    /// Moves an empty chunk forward, for a source that returns after a stretch without audio.
    /// A chunk that holds audio stays: its file has no room for the difference.
    mutating func advance(to sampleIndex: Int64) {
        guard isAtChunkStart, let start = currentChunkStartSampleIndex, sampleIndex > start else { return }
        currentChunkStartSampleIndex = sampleIndex
    }

    mutating func rotate() -> MeetingChunkTimingSnapshot? {
        guard let currentChunkStartSampleIndex else { return nil }
        let snapshot = MeetingChunkTimingSnapshot(
            startSampleIndex: currentChunkStartSampleIndex,
            sampleCount: currentChunkSampleCount
        )
        self.currentChunkStartSampleIndex = currentChunkStartSampleIndex + currentChunkSampleCount
        currentChunkSampleCount = 0
        return snapshot
    }

    mutating func finish() -> MeetingChunkTimingSnapshot? {
        guard let startSampleIndex = currentChunkStartSampleIndex else { return nil }
        let snapshot = MeetingChunkTimingSnapshot(
            startSampleIndex: startSampleIndex,
            sampleCount: currentChunkSampleCount
        )
        currentChunkStartSampleIndex = nil
        currentChunkSampleCount = 0
        return snapshot
    }

    mutating func discard() {
        currentChunkStartSampleIndex = nil
        currentChunkSampleCount = 0
    }
}
