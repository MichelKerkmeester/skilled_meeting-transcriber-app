// ───────────────────────────────────────────────────────────────
// MODULE: While Recording Performance Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// What a recording costs while nothing on screen changes. Two seconds of silence after the
// bars have settled draw no bars on either indicator. The recording bar takes its ten bars a
// second from the meter while the meter reads and takes none while it does not. The floating
// transcript panel takes no model update for texts that arrive while it is not shown, and the
// newest of those texts are in its model when it is shown. Every tick here is driven by a call
// rather than by waiting, and every sound and sentence is invented.
import AppKit
import Foundation
import Testing
import TranscriberCore
@testable import TranscriberApp

@Suite("While recording performance")
struct WhileRecordingPerformanceTests {
    @Test("Notch bars draw nothing in settled silence and draw at once on the next sound")
    @MainActor
    func notchBarsSettleInSilence() {
        let modes: [(NotchWaveformView.Style, Bool)] = [(.notch, true), (.notch, false), (.island, false)]
        for (style, scrolling) in modes {
            let view = NotchWaveformView(frame: CGRect(x: 0, y: 0, width: 160, height: 20))
            view.style = style
            var power: Float = -20
            view.configure(power: { power }, scrolling: scrolling, reduceMotion: false, accent: .white)
            defer { view.stop() }

            for _ in 0..<30 { view.tick() }
            let loud = PerformanceCounters.value(.notchBarDrawings, scope: view.counterScope)
            #expect(loud > 0, "the notch bars are not counted while they draw")

            power = -160
            for _ in 0..<60 { view.tick() }
            let settled = PerformanceCounters.value(.notchBarDrawings, scope: view.counterScope)
            for _ in 0..<60 { view.tick() }
            let silent = PerformanceCounters.value(.notchBarDrawings, scope: view.counterScope)
            #expect(silent - settled == 0, "settled silence at 30 ticks a second drew \(silent - settled) times")

            power = -20
            view.tick()
            let awake = PerformanceCounters.value(.notchBarDrawings, scope: view.counterScope)
            #expect(awake - silent == 1, "the first bar after silence was not drawn on its tick")
            view.stop()
        }
    }

    @Test("Floating bars draw nothing in settled silence and draw at once on the next sound")
    @MainActor
    func floatingBarsSettleInSilence() {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let indicator = FloatingIndicatorController(
            configStore: makeTestConfigStore(supportDirectory: directory))
        defer { indicator.close(); try? FileManager.default.removeItem(at: directory) }
        indicator.presentsWindows = false
        let contentView = HoverIndicatorView(frame: NSRect(x: 0, y: 0, width: 76, height: 22))
        contentView.wantsLayer = true
        indicator.contentView = contentView
        indicator.setupWaveformBars(in: NSSize(width: 76, height: 22))
        var power: Float = -20
        indicator.powerProvider = { power }
        let timer = Timer(timeInterval: 1, repeats: false) { _ in }

        for _ in 0..<30 { indicator.waveformTimerFired(timer) }
        let loud = PerformanceCounters.value(.floatingBarDrawings, scope: indicator.counterScope)
        #expect(loud > 0, "the floating bars are not counted while they draw")

        power = -160
        for _ in 0..<60 { indicator.waveformTimerFired(timer) }
        let settled = PerformanceCounters.value(.floatingBarDrawings, scope: indicator.counterScope)
        for _ in 0..<60 { indicator.waveformTimerFired(timer) }
        let silent = PerformanceCounters.value(.floatingBarDrawings, scope: indicator.counterScope)
        #expect(silent - settled == 0, "settled silence at 30 ticks a second drew \(silent - settled) times")

        power = -20
        indicator.waveformTimerFired(timer)
        let awake = PerformanceCounters.value(.floatingBarDrawings, scope: indicator.counterScope)
        #expect(awake - silent == 1, "the first bar after silence was not drawn on its tick")
    }

    @Test("The recording bar reads ten times a second while the meter reads and not at all while it does not")
    @MainActor
    func recordingBarReaderRuns() {
        let meter = MeetingLevelMeter()
        let recorder = RecordingLevelRecorder()
        meter.power = { -20 }
        meter.feedBars(recorder: recorder, isPaused: false)
        let reader = NSObject()
        defer {
            meter.stopFeedingBars(recorder: recorder)
            meter.stopReading(ObjectIdentifier(reader))
        }
        meter.startReading(ObjectIdentifier(reader), every: MeetingLevelMeter.interval(reduceMotion: false))

        // One simulated second at the meter rate. Three readings make each bar.
        for _ in 0..<30 { meter.read() }
        #expect(PerformanceCounters.value(.recordingBarReadings, scope: meter.counterScope) == 10)
        #expect(recorder.history.levels.count == 10)
        #expect(recorder.arrivedAt != nil)

        meter.stopReading(ObjectIdentifier(reader))
        #expect(!meter.isReading)
        #expect(recorder.arrivedAt == nil, "the wave was not rested when the meter stopped")
        let stopped = PerformanceCounters.value(.recordingBarReadings, scope: meter.counterScope)
        for _ in 0..<30 { meter.read() }
        let silent = PerformanceCounters.value(.recordingBarReadings, scope: meter.counterScope)
        #expect(silent - stopped == 0, "a second while the meter did not read ran \(silent - stopped) readings")
        #expect(recorder.history.levels.count == 10)

        // The feed goes on by itself when the meter reads again.
        meter.startReading(ObjectIdentifier(reader), every: MeetingLevelMeter.interval(reduceMotion: false))
        #expect(meter.isReading)
        for _ in 0..<3 { meter.read() }
        let resumed = PerformanceCounters.value(.recordingBarReadings, scope: meter.counterScope)
        #expect(resumed - silent == 1)
        #expect(recorder.history.levels.count == 11)
        #expect(recorder.arrivedAt != nil)
    }

    @Test("The recording bar takes no readings while paused and takes them again on resume")
    @MainActor
    func recordingBarReaderPause() {
        let meter = MeetingLevelMeter()
        let recorder = RecordingLevelRecorder()
        meter.power = { -20 }
        meter.feedBars(recorder: recorder, isPaused: true)
        let reader = NSObject()
        defer {
            meter.stopFeedingBars(recorder: recorder)
            meter.stopReading(ObjectIdentifier(reader))
        }
        meter.startReading(ObjectIdentifier(reader), every: MeetingLevelMeter.interval(reduceMotion: false))
        for _ in 0..<30 { meter.read() }
        #expect(PerformanceCounters.value(.recordingBarReadings, scope: meter.counterScope) == 0)
        #expect(recorder.history.levels.isEmpty)

        // The first bar after a resume lands three readings later, as a tenth of a second.
        meter.feedBars(recorder: recorder, isPaused: false)
        for _ in 0..<2 { meter.read() }
        #expect(recorder.history.levels.isEmpty)
        meter.read()
        #expect(PerformanceCounters.value(.recordingBarReadings, scope: meter.counterScope) == 1)
        #expect(recorder.history.levels.count == 1)
    }

    @Test("A recording bar that leaves after its successor appeared does not stop the successor's wave")
    @MainActor
    func leavingBarKeepsTheNextFeed() {
        let meter = MeetingLevelMeter()
        let leaving = RecordingLevelRecorder()
        let next = RecordingLevelRecorder()
        meter.power = { -20 }
        let reader = NSObject()
        meter.startReading(ObjectIdentifier(reader), every: MeetingLevelMeter.interval(reduceMotion: false))
        defer { meter.stopReading(ObjectIdentifier(reader)) }

        meter.feedBars(recorder: leaving, isPaused: false)
        meter.feedBars(recorder: next, isPaused: false)
        meter.stopFeedingBars(recorder: leaving)
        for _ in 0..<3 { meter.read() }
        #expect(next.history.levels.count == 1, "the wave of the new bar stood still")
        #expect(leaving.history.levels.isEmpty)

        meter.stopFeedingBars(recorder: next)
        for _ in 0..<3 { meter.read() }
        #expect(next.history.levels.count == 1, "the wave went on after its own bar left")
    }

    @Test("A hidden floating transcript panel keeps only the newest texts and shows them when shown")
    @MainActor
    func hiddenTranscriptPanelKeepsNewestTexts() {
        let panel = FloatingMeetingTranscriptPanelController(
            onHoverChanged: { _ in },
            onOpenNotes: {},
            onDismiss: {},
            onTogglePause: {}
        )
        let container = NSView(frame: NSRect(x: 0, y: 0, width: 360, height: 320))
        let first = "You: First invented sentence about the agenda.\n"
        let second = first + "Other: Second invented sentence about timing.\n"
        let third = second + "You: Third invented sentence about owners.\n"
        let fourth = third + "Other: Fourth invented sentence about the date.\n"
        let fifth = fourth + "You: Fifth invented sentence about the follow-up.\n"

        #expect(!panel.isVisible)
        panel.update(transcript: first, partialYou: "fir", partialOthers: "")
        panel.update(transcript: second, partialYou: "", partialOthers: "tim")
        panel.update(transcript: third, partialYou: "own", partialOthers: "")
        #expect(PerformanceCounters.value(.floatingTranscriptModelUpdates, scope: panel.model.counterScope) == 0,
                "texts that arrived while hidden updated the model")
        #expect(panel.model.presentation.transcript.isEmpty)
        #expect(panel.model.presentation.partialYou.isEmpty)
        #expect(panel.model.presentation.partialOthers.isEmpty)

        panel.show(in: container, frame: container.bounds)
        #expect(panel.isVisible)
        #expect(panel.model.presentation.transcript == third)
        #expect(panel.model.presentation.partialYou == "own")
        #expect(panel.model.presentation.partialOthers.isEmpty)
        #expect(PerformanceCounters.value(.floatingTranscriptModelUpdates, scope: panel.model.counterScope) == 1,
                "the held back texts were not applied once on show")

        panel.update(transcript: fourth, partialYou: "", partialOthers: "dat")
        #expect(panel.model.presentation.transcript == fourth)
        #expect(panel.model.presentation.partialOthers == "dat")
        #expect(PerformanceCounters.value(.floatingTranscriptModelUpdates, scope: panel.model.counterScope) == 2)

        panel.hide()
        panel.update(transcript: fifth, partialYou: "fol", partialOthers: "")
        #expect(panel.model.presentation.transcript == fourth, "a hidden update reached the model")
        panel.show(in: container, frame: container.bounds)
        #expect(panel.model.presentation.transcript == fifth)
        #expect(panel.model.presentation.partialYou == "fol")

        // A reset forgets held back texts, so a later show cannot bring a stale text back.
        panel.hide()
        panel.update(transcript: fifth, partialYou: "stale", partialOthers: "")
        panel.reset()
        panel.show(in: container, frame: container.bounds)
        #expect(panel.model.presentation.transcript.isEmpty)
        #expect(panel.model.presentation.partialYou.isEmpty)
        panel.hide()
    }
}
