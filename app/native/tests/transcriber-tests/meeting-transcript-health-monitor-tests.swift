// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Transcript Health Monitor Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import FluidAudio
import Testing
import TranscriberCore
@testable import TranscriberApp

@Suite("MeetingTranscriptHealthMonitor")
struct MeetingTranscriptHealthMonitorTests {

    @Test("accepts healthy mic coverage without repair")
    func acceptsHealthyCoverage() {
        let mic = [
            SpeechSegment(start: 0.0, end: 2.8, text: "hello there"),
            SpeechSegment(start: 4.0, end: 6.7, text: "another point")
        ]
        let offline = [
            VadSegment(startTime: 0.0, endTime: 3.0),
            VadSegment(startTime: 4.0, endTime: 7.0)
        ]

        let snapshot = MeetingTranscriptHealthMonitor.evaluate(
            existingSegments: mic,
            offlineSpeechSegments: offline,
            chunkHealth: MeetingTranscriptChunkHealthSnapshot(
                successfulChunkCount: 2,
                emptyChunkCount: 0,
                failedChunkCount: 0
            )
        )

        #expect(snapshot.action == .accept)
        #expect(snapshot.speechCoverageRatio > 0.9)
    }

    @Test("call, in person, call: the second call part is found where it was said")
    func switchedMeetingComparesOnOneClock() {
        var trace = MeetingCaptureModeTrace(mode: .call)
        trace.start()
        trace.switchTo(.inPerson, at: 600)
        trace.switchTo(.call, at: 1200)
        trace.finish(at: 1800)
        let lines = [
            SpeechSegment(start: 100, end: 109, text: "before"),
            SpeechSegment(start: 1300, end: 1309, text: "after"),
        ]
        // In the file the second call part follows the first one directly.
        let file = [
            VadSegment(startTime: 100, endTime: 109), VadSegment(startTime: 700, endTime: 709),
            VadSegment(startTime: 598, endTime: 600),
        ]
        let heard = MeetingSession.speechOnMeetingClock(file, trace: trace)
        #expect(heard.map(\.startTime) == [100, 1300, 598])
        // It ends with the call and does not reach over the in-person stretch.
        #expect(heard.map(\.endTime) == [109, 1309, 600])
        let health = MeetingTranscriptHealthMonitor.evaluate(
            existingSegments: lines, offlineSpeechSegments: Array(heard.prefix(2)),
            chunkHealth: .init(successfulChunkCount: 2, emptyChunkCount: 0, failedChunkCount: 0)
        )
        #expect(health.action == .accept)

        let fallback = MeetingSession.linesOnMeetingClock(
            [SpeechSegment(start: 100, end: 109, text: "before"), SpeechSegment(start: 700, end: 709, text: "after")],
            trace: trace
        )
        #expect(fallback.map(\.start) == [100, 1300])
        #expect(fallback.map(\.end) == [109, 1309])
        // A meeting that never switched keeps its times, also past its own end.
        let call = MeetingCaptureModeTrace(mode: .call)
        #expect(MeetingSession.speechOnMeetingClock(file, trace: call).map(\.startTime) == [100, 700, 598])
    }

    // Fails when the text of a file that broke off replaces lines it never held.
    @Test("a system file that broke off replaces only the time it covers")
    func shortFileKeepsLaterLines() {
        let lines = [
            SpeechSegment(start: 100, end: 109, text: "live before"),
            SpeechSegment(start: 1_195, end: 1_225, text: "across the end"),
            SpeechSegment(start: 2_000, end: 2_009, text: "live after"),
        ]
        let file = [SpeechSegment(start: 100, end: 109, text: "from the file")]
        #expect(MeetingSession.replacement(for: lines, with: file, fileEnd: 1_200)?.map(\.text)
            == ["from the file", "across the end", "live after"])
        // A whole file replaces every line, and no answer replaces none.
        #expect(MeetingSession.replacement(for: lines, with: file, fileEnd: 2_100)?.map(\.text) == ["from the file"])
        #expect(MeetingSession.replacement(for: lines, with: [], fileEnd: 1_200) == nil)
    }

    @Test("returns selective repair for isolated uncovered speech")
    func selectiveRepairForIsolatedGap() {
        let mic = [
            SpeechSegment(start: 0.0, end: 2.9, text: "covered"),
            SpeechSegment(start: 8.0, end: 10.8, text: "covered later")
        ]
        let offline = [
            VadSegment(startTime: 0.0, endTime: 3.0),
            VadSegment(startTime: 4.0, endTime: 6.0),
            VadSegment(startTime: 8.0, endTime: 11.0)
        ]

        let snapshot = MeetingTranscriptHealthMonitor.evaluate(
            existingSegments: mic,
            offlineSpeechSegments: offline,
            chunkHealth: MeetingTranscriptChunkHealthSnapshot(
                successfulChunkCount: 2,
                emptyChunkCount: 0,
                failedChunkCount: 0
            )
        )

        switch snapshot.action {
        case .selectiveRepair(let segments):
            #expect(segments.count == 1)
            #expect(segments[0].startTime == 4.0)
            #expect(segments[0].endTime == 6.0)
        default:
            Issue.record("Expected selective repair action")
        }
    }

    @Test("falls back when mic coverage is broadly poor")
    func fallsBackWhenCoverageIsPoor() {
        let mic: [SpeechSegment] = []
        let offline = [
            VadSegment(startTime: 0.0, endTime: 4.0),
            VadSegment(startTime: 5.0, endTime: 8.0)
        ]

        let snapshot = MeetingTranscriptHealthMonitor.evaluate(
            existingSegments: mic,
            offlineSpeechSegments: offline,
            chunkHealth: MeetingTranscriptChunkHealthSnapshot(
                successfulChunkCount: 0,
                emptyChunkCount: 0,
                failedChunkCount: 3
            )
        )

        #expect(snapshot.action == .fullFallback(reason: "no_live_segments"))
    }
}
