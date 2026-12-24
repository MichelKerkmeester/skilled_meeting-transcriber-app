// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Capture Gap
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

/// Finds the time a source did not deliver, from the capture time of its blocks. Everything behind
/// it counts samples, so a gap has to be filled or all later audio stands too early.
struct MeetingCaptureGap {
    /// A quarter of a second. Smaller differences are the jitter of device clocks.
    static let smallest: Int64 = 4000

    /// One second. The last block of a source that runs is younger than this, also when it is late.
    static let smallestOpen: Int64 = 16_000

    private var expected: Int64?

    /// Starts over, at a pause for example. With a frame the source is due from then on, so a tap
    /// that stays quiet until somebody speaks gets the time before it too.
    mutating func restart(at frame: Int64? = nil) {
        expected = frame
    }

    /// The meeting counts from this frame on. A source that already delivered, or that is due since
    /// the other one came first, keeps its place.
    mutating func beginIfNew(at frame: Int64) {
        expected = expected ?? frame
    }

    /// The source is due from this frame on, unless a block already reached beyond it.
    mutating func begin(at frame: Int64) {
        expected = max(expected ?? frame, frame)
    }

    /// Frames missing until `frame` when no block ended the gap yet. The source is due from `frame` on.
    mutating func close(at frame: Int64) -> Int {
        guard let due = expected, frame - due >= Self.smallestOpen else { return 0 }
        expected = frame
        return Int(frame - due)
    }

    /// Frames missing before a block of `count` frames. A block without a capture time follows the
    /// one before it. Time never runs back, so overlapping blocks of two devices leave no gap.
    mutating func frames(before start: Int64?, count: Int) -> Int {
        guard let start = start ?? expected else { return 0 }
        let due = expected ?? start
        expected = max(due, start + Int64(count))
        return start - due >= Self.smallest ? Int(start - due) : 0
    }
}
