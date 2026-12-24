// ───────────────────────────────────────────────────────────────
// MODULE: Cohere Chunk Schedule Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import TranscriberApp

/// The chunk schedule cuts one transcription into ranges with the borders it has always used.
/// The manager now slices one range at a time, so these tests pin the borders themselves.
@Suite("Cohere chunk schedule")
struct CohereChunkScheduleTests {

    @Test("a short input is one range over the whole input")
    func shortInputIsOneRange() {
        #expect(CohereTranscribeUtils.chunkRanges(sampleCount: 500, maxSamples: 1_000, overlapSamples: 100)
            == [0..<500])
        #expect(CohereTranscribeUtils.chunkRanges(sampleCount: 1_000, maxSamples: 1_000, overlapSamples: 100)
            == [0..<1_000])
        // An empty input still schedules one empty range, like the copy of it did before.
        #expect(CohereTranscribeUtils.chunkRanges(sampleCount: 0, maxSamples: 1_000, overlapSamples: 100)
            == [0..<0])
    }

    @Test("a long input walks in strides and stops at the end")
    func longInputWalksInStrides() {
        // Stride is max minus overlap, so 80 here.
        let ranges = CohereTranscribeUtils.chunkRanges(sampleCount: 260, maxSamples: 100, overlapSamples: 20)
        #expect(ranges == [0..<100, 80..<180, 160..<260])
    }

    @Test("the last range covers the tail even when it is short")
    func lastRangeCoversTail() {
        let ranges = CohereTranscribeUtils.chunkRanges(sampleCount: 101, maxSamples: 100, overlapSamples: 20)
        #expect(ranges == [0..<100, 80..<101])
        #expect(ranges.last?.upperBound == 101)
    }

    @Test("consecutive ranges overlap by the overlap and leave no gap")
    func overlapsAndCoverage() {
        let maxSamples = 1_000
        let overlap = 250
        let stride = maxSamples - overlap
        for sampleCount in [1, 999, 1_000, 1_001, 2_500, 10_000, 10_001] {
            let ranges = CohereTranscribeUtils.chunkRanges(
                sampleCount: sampleCount, maxSamples: maxSamples, overlapSamples: overlap)
            #expect(!ranges.isEmpty)
            #expect(ranges.first?.lowerBound == 0)
            #expect(ranges.last?.upperBound == sampleCount)
            for index in 0..<ranges.count {
                let range = ranges[index]
                #expect(range.upperBound > range.lowerBound)
                #expect(range.upperBound - range.lowerBound <= maxSamples)
                if index + 1 < ranges.count {
                    let next = ranges[index + 1]
                    // The next range starts one stride later and reaches back by the overlap.
                    #expect(next.lowerBound - range.lowerBound == stride)
                    #expect(range.upperBound - next.lowerBound == overlap)
                }
            }
        }
    }

    @Test("an invalid schedule refuses instead of walking forever")
    func invalidScheduleRefuses() {
        #expect(CohereTranscribeUtils.chunkRanges(sampleCount: 100, maxSamples: 0, overlapSamples: 0).isEmpty)
        #expect(CohereTranscribeUtils.chunkRanges(sampleCount: 100, maxSamples: 100, overlapSamples: 100).isEmpty)
        #expect(CohereTranscribeUtils.chunkRanges(sampleCount: 100, maxSamples: 100, overlapSamples: 200).isEmpty)
        #expect(CohereTranscribeUtils.chunkRanges(sampleCount: 100, maxSamples: 100, overlapSamples: -1).isEmpty)
    }
}
