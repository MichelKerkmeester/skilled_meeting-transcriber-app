// ───────────────────────────────────────────────────────────────
// MODULE: Core Audio System Recorder Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import CoreAudio
import Foundation
import os
import Testing
import TranscriberCore
@testable import TranscriberApp

@Suite("CoreAudioSystemRecorder")
struct CoreAudioSystemRecorderTests {

    @Test("the stored answer of macOS is read as it is meant")
    func accessAnswers() {
        #expect(CoreAudioSystemRecorder.access(preflight: 0) == .allowed)
        #expect(CoreAudioSystemRecorder.access(preflight: 1) == .refused)
        #expect(CoreAudioSystemRecorder.access(preflight: 2) == .unknown)
    }

    @Test("a question nobody answered is not a grant, whatever a tap says")
    func unansweredIsNotGranted() {
        for stored in [SystemAudioAccess.unknown, .refused, .allowed] {
            #expect(CoreAudioSystemRecorder.permission(stored: stored, opensTap: { true }) == stored)
        }
        // Only where macOS does not give the answer does the tap decide.
        #expect(CoreAudioSystemRecorder.permission(stored: nil, opensTap: { true }) == .allowed)
        #expect(CoreAudioSystemRecorder.permission(stored: nil, opensTap: { false }) == .unknown)
    }

    @Test("asking waits for the answer as long as the question is open")
    func waitsForTheAnswer() async {
        for (answer, isGranted) in [(SystemAudioAccess.allowed, true), (.refused, false)] {
            let reads = OSAllocatedUnfairLock(initialState: 0)
            let granted = await CoreAudioSystemRecorder.waitForAnswer(
                timeout: .milliseconds(3), pollInterval: .milliseconds(1),
                read: { reads.withLock { $0 += 1; return $0 > 20 ? answer : .unknown } }, isQuestionOpen: { true })
            #expect(granted == isGranted)
            #expect(reads.withLock { $0 } == 21)
        }
        #expect(await !CoreAudioSystemRecorder.waitForAnswer(
            timeout: .milliseconds(3), pollInterval: .milliseconds(1), read: { .unknown }, isQuestionOpen: { false }))
    }

    @Test("global tap description captures process mix except Skilled Transcriber")
    func globalTapDescriptionExcludesSelfAudio() {
        let tapDescription = CoreAudioSystemRecorder.makeGlobalTapDescription(
            excludingProcessID: 123,
            name: "Skilled Transcriber Global Test Tap"
        )

        #expect(tapDescription.name == "Skilled Transcriber Global Test Tap")
        #expect(tapDescription.deviceUID == nil)
        #expect(tapDescription.stream == nil)
        #expect(tapDescription.processes == [123])
        #expect(tapDescription.isPrivate)
        #expect(tapDescription.muteBehavior == .unmuted)
    }

    @Test("primary and fallback aggregates start explicitly without waiting for tap audio", arguments: [
        "com.skilled.transcriber.system-audio-tap",
        "com.skilled.transcriber.system-audio-tap-fallback",
    ])
    func aggregateDeviceDescriptionStartsIndependently(aggregateUID: String) throws {
        let description = CoreAudioSystemRecorder.makeAggregateDeviceDescription(
            tapUID: "tap-uid",
            aggregateUID: aggregateUID
        )

        #expect(description[kAudioAggregateDeviceNameKey] as? String == "Skilled Transcriber System Audio")
        #expect(description[kAudioAggregateDeviceUIDKey] as? String == aggregateUID)
        #expect(description[kAudioAggregateDeviceIsPrivateKey] as? Bool == true)
        // A present, explicit false prevents restoring HAL's tap-dependent
        // autostart path, which reproduced Zoom's AudioDeviceStart hang.
        #expect(description[kAudioAggregateDeviceTapAutoStartKey] as? Bool == false)
        #expect(description[kAudioAggregateDeviceSubDeviceListKey] == nil)

        let taps = try #require(description[kAudioAggregateDeviceTapListKey] as? [[String: Any]])
        #expect(taps.count == 1)
        let tap = try #require(taps.first)
        #expect(tap[kAudioSubTapUIDKey] as? String == "tap-uid")
        #expect(tap[kAudioSubTapDriftCompensationKey] as? Bool == true)
    }

    @Test("rebuild retry policy backs off then exhausts")
    func rebuildRetryPolicyBackoff() {
        let policy = RebuildRetryPolicy.default
        #expect(policy.nextDelay(afterFailures: 0) == 2)
        #expect(policy.nextDelay(afterFailures: 1) == 5)
        #expect(policy.nextDelay(afterFailures: 2) == nil)
        #expect(policy.nextDelay(afterFailures: 10) == nil)
    }

    @Test("route notifications never rebuild; they only timestamp the transition")
    func routeChangeIsRecordOnly() async throws {
        let recorder = CoreAudioSystemRecorder()
        recorder.testing_setRecording(true)
        var attempts = 0
        var routeChanges = 0
        recorder.onRouteChange = { routeChanges += 1 }
        recorder.createAndStartForTesting = { attempts += 1 }

        CoreAudioSystemRecorder.routeSettleDelay = 0.05
        defer { CoreAudioSystemRecorder.routeSettleDelay = 1.5 }

        #expect(!recorder.isRouteSettling)
        recorder.restartTapForDefaultOutputDeviceChange()
        recorder.restartTapForDefaultOutputDeviceChange()
        #expect(recorder.isRouteSettling)
        #expect(routeChanges == 2)

        // The tap is route-independent (global process mix): no rebuild ever.
        try await Task.sleep(for: .milliseconds(150))
        #expect(attempts == 0)
    }

    @Test("health recovery requested during route churn defers until settle, sharing one slot")
    func healthRecoveryDefersDuringRouteSettle() async throws {
        let recorder = CoreAudioSystemRecorder()
        recorder.testing_setRecording(true)
        var attempts = 0
        recorder.createAndStartForTesting = { attempts += 1 }

        CoreAudioSystemRecorder.routeSettleDelay = 0.08
        defer { CoreAudioSystemRecorder.routeSettleDelay = 1.5 }

        // Route notification lands, then the watchdog's health rebuild fires
        // inside the settle window: one shared slot, one attempt total.
        recorder.restartTapForDefaultOutputDeviceChange()
        #expect(recorder.rebuildForHealthRecovery(reason: "test"))
        // Deferred, not immediate
        #expect(attempts == 0)
        try await waitForCondition { attempts == 1 }
        try await Task.sleep(for: .milliseconds(120))
        #expect(attempts == 1)
    }

    @Test("capture-dead state requires positive recorder failure evidence")
    func captureDeadDefaultsToFalse() {
        #expect(!CoreAudioSystemRecorder().captureIsDead)
        #expect(!SystemAudioRecorder().captureIsDead)
        #expect(CoreAudioSystemRecorder().supportsFailureRecovery)
        #expect(!SystemAudioRecorder().supportsFailureRecovery)
    }

    @Test("failed rebuild retries then succeeds without a terminal failure")
    func rebuildRetriesThenSucceeds() async throws {
        let recorder = CoreAudioSystemRecorder()
        recorder.testing_setRecording(true)
        var attempts = 0
        recorder.createAndStartForTesting = {
            attempts += 1
            if attempts < 3 { throw NSError(domain: "test", code: 1) }
        }
        var failures = 0
        recorder.onCaptureFailure = { _ in failures += 1 }

        let fast = RebuildRetryPolicy(delays: [0.02, 0.05, 0.05])
        CoreAudioSystemRecorder.rebuildRetryPolicy = fast
        defer { CoreAudioSystemRecorder.rebuildRetryPolicy = .default }

        recorder.attemptTapRebuild(reason: "test")
        try await waitForCondition { attempts == 3 && !recorder.isRebuilding }

        #expect(attempts == 3)
        #expect(failures == 0)
        #expect(!recorder.captureIsDead)
    }

    @Test("exhausted rebuild stays recoverable: watchdog rebuild after terminal failure succeeds")
    func terminalFailureRemainsRecoverable() async throws {
        let recorder = CoreAudioSystemRecorder()
        recorder.testing_setRecording(true)
        var shouldFail = true
        var attempts = 0
        recorder.createAndStartForTesting = {
            attempts += 1
            if shouldFail { throw NSError(domain: "test", code: 1) }
        }
        var failures = 0
        recorder.onCaptureFailure = { _ in failures += 1 }

        let fast = RebuildRetryPolicy(delays: [0.02, 0.02, 0.02])
        CoreAudioSystemRecorder.rebuildRetryPolicy = fast
        defer { CoreAudioSystemRecorder.rebuildRetryPolicy = .default }

        recorder.attemptTapRebuild(reason: "test")
        try await waitForCondition { failures == 1 }
        #expect(recorder.captureIsDead)
        // Terminal state must remain recoverable (isRecording stays alive).
        #expect(recorder.rebuildForHealthRecovery(reason: "watchdog"))

        shouldFail = false
        try await waitForCondition { !recorder.captureIsDead && !recorder.isRebuilding }
        #expect(attempts >= 4)
    }

    @Test("a device event starts the first rebuild, and one during a pause waits for Resume", arguments: [false, true])
    func lostGraphRebuilds(paused: Bool) async throws {
        let recorder = CoreAudioSystemRecorder()
        recorder.testing_setRecording(true)
        var attempts = 0
        recorder.createAndStartForTesting = { attempts += 1 }
        if paused { recorder.pause() }
        recorder.noteCaptureGraphLost(reason: "aggregate_device_gone")
        if paused {
            try await Task.sleep(for: .milliseconds(60))
            #expect(attempts == 0)
            recorder.resume()
        }
        try await waitForCondition { attempts == 1 }
        // A second pause has nothing left to repair.
        recorder.pause()
        recorder.resume()
        try await Task.sleep(for: .milliseconds(60))
        #expect(attempts == 1)
        recorder.testing_setRecording(false)
    }

    @Test("a ScreenCaptureKit stream that ended is reported, and Resume starts a new one")
    func endedStreamRestarts() async throws {
        let recorder = SystemAudioRecorder()
        var failures = 0, starts = 0
        recorder.onCaptureFailure = { _ in failures += 1 }
        recorder.startStreamForTesting = { starts += 1 }
        // Outside a recording an end is no news.
        recorder.noteStreamEnded(CocoaError(.featureUnsupported))
        #expect(failures == 0)
        recorder.testing_setRecording(true)
        recorder.noteStreamEnded(CocoaError(.featureUnsupported))
        #expect(failures == 1)
        #expect(recorder.captureIsDead)
        recorder.pause()
        recorder.resume()
        try await waitForCondition { starts == 1 }
        #expect(!recorder.captureIsDead)
        recorder.testing_setRecording(false)
    }

    @Test("silence the session adds stands in the recorder's own file", arguments: [false, true])
    func silenceInTheSystemFile(tap: Bool) async throws {
        let recorder: SystemAudioCapturing
        if tap {
            let tapRecorder = CoreAudioSystemRecorder()
            tapRecorder.createAndStartForTesting = {}
            recorder = tapRecorder
        } else {
            let streamRecorder = SystemAudioRecorder()
            streamRecorder.startStreamForTesting = {}
            recorder = streamRecorder
        }
        try await recorder.start()
        recorder.pause()
        recorder.fillFile(to: 48_000)
        // Shorter or equal: the file has it already.
        recorder.fillFile(to: 48_000)
        recorder.fillFile(to: 16_000)
        // Stop right after it may not lose it.
        let url = try #require(recorder.stop())
        defer { try? FileManager.default.removeItem(at: url) }
        #expect(try Data(contentsOf: url).count == WavWriter.headerSize + 96_000)
    }

    @Test("a failure of the final header write hands the file out and is no capture failure")
    func finalHeaderFailureIsNoCaptureFailure() async throws {
        let writes = OSAllocatedUnfairLock(initialState: 0)
        let recorder = CoreAudioSystemRecorder(writeFile: { handle, data in
            let count = writes.withLock { $0 += 1; return $0 }
            // The init header and every append succeed; the final header rewrite fails.
            if data.count == WavWriter.headerSize && count > 1 { throw CocoaError(.fileWriteUnknown) }
            try handle.write(contentsOf: data)
        })
        recorder.createAndStartForTesting = {}
        var failures = 0
        recorder.onCaptureFailure = { _ in failures += 1 }
        try await recorder.start()
        recorder.fillFile(to: 16_000)
        let url = try #require(recorder.stop())
        defer { try? FileManager.default.removeItem(at: url) }
        #expect(failures == 0)
        // The file still holds the silence it took, behind its placeholder header.
        #expect(try Data(contentsOf: url).count == WavWriter.headerSize + 32_000)
    }

    @Test("a full disk that stopped an append is not a capture failure at stop")
    func fullDiskIsNotCaptureFailure() async throws {
        let appends = OSAllocatedUnfairLock(initialState: 0)
        let recorder = CoreAudioSystemRecorder(writeFile: { handle, data in
            if data.count != WavWriter.headerSize {
                let count = appends.withLock { $0 += 1; return $0 }
                if count > 1 { throw CocoaError(.fileWriteOutOfSpace) }
            }
            try handle.write(contentsOf: data)
        })
        recorder.createAndStartForTesting = {}
        var failures = 0
        recorder.onCaptureFailure = { _ in failures += 1 }
        try await recorder.start()
        recorder.fillFile(to: 16_000)
        recorder.fillFile(to: 48_000)
        let url = try #require(recorder.stop())
        defer { try? FileManager.default.removeItem(at: url) }
        // The append failure was logged when it happened; stop does not report it again.
        #expect(failures == 0)
        #expect(try Data(contentsOf: url).count == WavWriter.headerSize + 32_000)
    }

    @Test("the person is told once that the call audio is gone, until it returns")
    func lostCallAudioIsTold() async throws {
        let audio = LostSystemAudio()
        let session = MeetingSession(title: "lost call audio", calendarEventID: nil, backend: .parakeetEnglish,
            runtime: RuntimePaths(repoRoot: URL(fileURLWithPath: NSTemporaryDirectory()),
                                  menuIcon: nil, appIcon: nil, bundlePath: nil),
            config: AppConfig(), templateSnapshot: .init(id: "test", name: "test", kind: .custom, prompt: ""),
            transcriptionCoordinator: TranscriptionCoordinator(),
            meetingMicRecorder: RouteAwareMeetingMicRecorder(systemDefaultRecorder:
                StreamingMeetingMicRecorderAdapter(recorder: ContractProducer(useQueue: false), kind: .systemDefaultStreaming)),
            systemAudioCapture: audio, aec: MeetingNeuralAec(preloadedProcessor: ContractAecProcessor()))
        var raised: [MeetingCaptureNotice] = [], ended: [MeetingCaptureNotice] = []
        session.onCaptureNotice = { if $0 == .callAudioLost { raised.append($0) } }
        session.onCaptureNoticeEnded = { ended.append($0) }
        try await session.testingStartCapture()
        audio.onCaptureFailure?(CocoaError(.featureUnsupported))
        audio.onCaptureFailure?(CocoaError(.featureUnsupported))
        #expect(raised == [.callAudioLost])
        #expect(ended.isEmpty)
        for _ in 0..<2 { audio.onPCMSamples?([1, 2, 3, 4]) }
        session.testingPipelineBarrier()
        #expect(ended == [.callAudioLost])

        // Lost again: a last block of the ended stream changes nothing.
        audio.onCaptureFailure?(CocoaError(.featureUnsupported))
        #expect(raised.count == 2)
        audio.captureIsDead = true
        audio.onPCMSamples?([1, 2, 3, 4])
        session.testingPipelineBarrier()
        #expect(ended.count == 1)
        // In person nobody waits for call audio. Back in the call it still cannot start.
        #expect(await session.setCaptureMode(.inPerson))
        #expect(ended.count == 2)
        #expect(await session.setCaptureMode(.call))
        audio.onCaptureFailure?(CocoaError(.featureUnsupported))
        #expect(raised.count == 3)

        var notices = MeetingCaptureNotices()
        notices.raise(.recordingStopped)
        notices.raise(.callAudioLost)
        #expect(notices.message(microphone: nil) == MeetingCaptureNotice.callAudioLost.message)
        notices.clear(.callAudioLost)
        #expect(notices.standing == [.recordingStopped])
        session.discard()
        await session.testingWaitForDiscard()
    }

    private func waitForCondition(
        timeout: Duration = .seconds(60),
        condition: @escaping () -> Bool
    ) async throws {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: timeout)
        while !condition() {
            guard clock.now < deadline else {
                Issue.record("Timed out waiting for recorder state")
                return
            }
            try await Task.sleep(for: .milliseconds(5))
        }
    }
}

/// Call audio that can report its own end.
private final class LostSystemAudio: SystemAudioCapturing {
    var onPCMSamples: (([Int16]) -> Void)?
    var onCaptureFailure: ((Error) -> Void)?
    private(set) var isRecording = false
    var captureIsDead = false
    let isPaused = false
    func start() async throws { isRecording = true }
    func pause() {}
    func resume() {}
    func stop() -> URL? { isRecording = false; return nil }
}
