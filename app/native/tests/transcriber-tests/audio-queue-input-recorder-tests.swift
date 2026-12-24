// ───────────────────────────────────────────────────────────────
// MODULE: Audio Queue Input Recorder Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AudioToolbox
import Foundation
import os
import Testing
@testable import TranscriberApp

@Suite("AudioQueue callback lifetime")
struct AudioQueueInputRecorderTests {
    @Test("queue notifications ignore initial stopped/unknown and explicit stop, but report unexpected stop once")
    func runningNotifications() throws {
        let driver = CallbackQueueDriver()
        let recorder = AudioQueueInputRecorder(native: driver.operations)
        let failure = DispatchSemaphore(value: 0)
        recorder.onRecordingFailed = { error in
            #expect((error as? DictationMicrophoneStartupError) == .queueStoppedUnexpectedly)
            failure.signal()
        }
        try recorder.start()
        driver.running = false
        driver.notifyRunning()
        driver.running = nil
        driver.notifyRunning()
        #expect(failure.wait(timeout: .now() + 0.05) == .timedOut)
        driver.running = true
        driver.notifyRunning()
        driver.running = false
        driver.notifyRunning()
        #expect(failure.wait(timeout: .now() + 60) == .success)
        driver.notifyRunning()
        #expect(failure.wait(timeout: .now() + 0.05) == .timedOut)
        if let url = recorder.stop() { try? FileManager.default.removeItem(at: url) }
        driver.notifyRunning()
        #expect(failure.wait(timeout: .now() + 0.05) == .timedOut)
        recorder.cancel()
    }

    @Test("a delayed property read cannot fail a replacement capture on the same warm queue")
    func staleRunningRead() throws {
        let driver = CallbackQueueDriver()
        let recorder = AudioQueueInputRecorder(native: driver.operations)
        let failure = DispatchSemaphore(value: 0)
        recorder.onRecordingFailed = { _ in failure.signal() }
        try recorder.start()
        driver.running = true
        driver.notifyRunning()
        let entered = DispatchSemaphore(value: 0), gate = DispatchSemaphore(value: 0)
        let returned = DispatchSemaphore(value: 0)
        driver.running = false
        driver.onReadRunning = { entered.signal(); gate.wait() }
        Thread.detachNewThread { driver.notifyRunning(); returned.signal() }
        defer { gate.signal(); recorder.cancel() }
        #expect(entered.wait(timeout: .now() + 60) == .success)
        if let url = recorder.stop() { try? FileManager.default.removeItem(at: url) }
        driver.onReadRunning = nil
        driver.running = true
        try recorder.start()
        driver.notifyRunning()
        gate.signal()
        #expect(returned.wait(timeout: .now() + 60) == .success)
        #expect(failure.wait(timeout: .now() + 0.05) == .timedOut)
        driver.running = false
        driver.notifyRunning()
        #expect(failure.wait(timeout: .now() + 60) == .success)
    }

    @Test("startup failure or invalidation disposes without blocking native callbacks", arguments: [false, true])
    func startupCleanup(invalidate: Bool) throws {
        let driver = CallbackQueueDriver()
        var operations = driver.operations
        weak var owner: AudioQueueInputRecorder?
        operations.start = { _ in
            if invalidate { owner?.invalidateForTeardown() }
            return invalidate ? noErr : -50
        }
        let recorder = AudioQueueInputRecorder(native: operations)
        owner = recorder
        #expect(throws: Error.self) { try recorder.start() }
        driver.callbacks.wait()
        #expect(driver.disposals == 1)
        // Teardown callbacks must not re-enqueue.
        #expect(driver.enqueueCalls == 3)
        recorder.cancel()
        #expect(driver.disposals == 1)
    }

    @Test("failed disposal retains ownership and prevents a replacement queue")
    func failedDisposal() throws {
        let driver = CallbackQueueDriver()
        let recorder = AudioQueueInputRecorder(native: driver.operations)
        try recorder.start()
        driver.rejectDisposal = true
        recorder.cancel()
        #expect(throws: Error.self) { try recorder.prepare() }
        #expect(driver.creations == 1)
        driver.rejectDisposal = false
        recorder.cancel()
        try recorder.prepare()
        #expect(driver.creations == 2)
        recorder.cancel()
    }

    @Test("native callback context retains its owner until explicit disposal finishes")
    func callbackOwnerLifetime() throws {
        let driver = CallbackQueueDriver()
        weak var released: AudioQueueInputRecorder?
        do {
            let recorder = AudioQueueInputRecorder(native: driver.operations)
            released = recorder
            try recorder.prepare()
        }
        #expect(released != nil)
        released?.cancel()
        #expect(released == nil)
        #expect(driver.disposals == 1)
    }

    @Test("graceful stop delivers its final buffer before finalizing the file")
    func stopPreservesTail() throws {
        let driver = CallbackQueueDriver()
        let recorder = AudioQueueInputRecorder(native: driver.operations)
        try recorder.start()
        let url = try #require(recorder.stop())
        defer { try? FileManager.default.removeItem(at: url) }
        let data = try Data(contentsOf: url)
        // WAV header plus the callback's one Int16 sample.
        #expect(data.count == 46)
        #expect(driver.enqueueCalls == 3)
        recorder.cancel()
        #expect(driver.disposals == 1)
    }

    @Test("a failure of the final header write hands the file out and is no microphone failure")
    func finalHeaderFailureIsNoMicrophoneFailure() throws {
        let driver = CallbackQueueDriver()
        let writes = OSAllocatedUnfairLock(initialState: 0)
        let recorder = AudioQueueInputRecorder(native: driver.operations, writeFile: { handle, data in
            let count = writes.withLock { $0 += 1; return $0 }
            // The init header and the sample append succeed; the final header rewrite fails.
            if data.count == WavWriter.headerSize && count > 1 { throw CocoaError(.fileWriteUnknown) }
            try handle.write(contentsOf: data)
        })
        let failure = DispatchSemaphore(value: 0)
        recorder.onRecordingFailed = { _ in failure.signal() }
        try recorder.start()
        let url = try #require(recorder.stop())
        defer { try? FileManager.default.removeItem(at: url) }
        #expect(failure.wait(timeout: .now() + 0.05) == .timedOut)
        // The file still holds the sample the callback delivered.
        #expect(try Data(contentsOf: url).count == 46)
        recorder.cancel()
    }

    @Test("a full disk in a meeting is not a microphone failure")
    func fullDiskInMeetingIsNotMicrophoneFailure() throws {
        let driver = CallbackQueueDriver()
        let appends = OSAllocatedUnfairLock(initialState: 0)
        let recorder = AudioQueueInputRecorder(native: driver.operations, keepsCapturingWithoutFile: true,
            writeFile: { handle, data in
                if data.count != WavWriter.headerSize {
                    let count = appends.withLock { $0 += 1; return $0 }
                    if count > 1 { throw CocoaError(.fileWriteOutOfSpace) }
                }
                try handle.write(contentsOf: data)
            })
        let failure = DispatchSemaphore(value: 0)
        recorder.onRecordingFailed = { _ in failure.signal() }
        try recorder.start()
        // The first take lands, the second meets a full disk.
        driver.deliver()
        recorder.drainAcceptedAudio()
        driver.deliver()
        recorder.drainAcceptedAudio()
        let url = try #require(recorder.stop())
        defer { try? FileManager.default.removeItem(at: url) }
        // The append failure was logged when it happened; finalizing does not report it again.
        #expect(failure.wait(timeout: .now() + 0.05) == .timedOut)
        #expect(try Data(contentsOf: url).count == 46)
        recorder.cancel()
    }
}

/// stop/dispose synchronously wait for a callback delivered on another thread,
/// as native AudioQueue disposal did in the captured failure. Buffers and user
/// data stay valid until all callbacks finish; no real audio device is opened.
private final class CallbackQueueDriver: @unchecked Sendable {
    let queue = AudioQueueRef(bitPattern: 1)!
    let callbacks = DispatchGroup()
    var callback: AudioQueueInputCallback?
    var userData: UnsafeMutableRawPointer?
    var buffers: [AudioQueueBufferRef] = []
    var enqueueCalls = 0
    var disposals = 0
    var creations = 0
    var rejectDisposal = false
    var running: Bool? = false
    var onReadRunning: (() -> Void)?
    var runningCallback: AudioQueuePropertyListenerProc?
    var runningUserData: UnsafeMutableRawPointer?
    func notifyRunning() { runningCallback?(runningUserData, queue, kAudioQueueProperty_IsRunning) }

    /// Delivers the first buffer once, as a native callback would between stops.
    func deliver() {
        guard let callback, let buffer = buffers.first else { return }
        var timestamp = AudioTimeStamp()
        callback(userData, queue, buffer, &timestamp, 0, nil)
    }

    var operations: AudioQueueInputRecorder.NativeOperations {
        var result = AudioQueueInputRecorder.NativeOperations()
        result.addRunningListener = { [self] _, callback, data in
            runningCallback = callback; runningUserData = data; return noErr
        }
        result.removeRunningListener = { [self] _, _, _ in runningCallback = nil }
        result.runningState = { [self] _ in
            let value = running
            onReadRunning?()
            return value
        }
        result.create = { [self] _, callback, userData, output in
            creations += 1
            self.callback = callback
            self.userData = userData
            output.pointee = queue
            return noErr
        }
        result.allocate = { [self] _, _, output in
            let data = UnsafeMutableRawPointer.allocate(byteCount: 4, alignment: 4)
            data.storeBytes(of: Float(0.25), as: Float.self)
            let buffer = AudioQueueBufferRef.allocate(capacity: 1)
            buffer.initialize(to: AudioQueueBuffer(mAudioDataBytesCapacity: 4, mAudioData: data,
                mAudioDataByteSize: 4, mUserData: nil, mPacketDescriptionCapacity: 0,
                mPacketDescriptions: nil, mPacketDescriptionCount: 0))
            buffers.append(buffer)
            output.pointee = buffer
            return noErr
        }
        result.enqueue = { [self] _, _ in enqueueCalls += 1; return noErr }
        result.start = { _ in noErr }
        result.stop = { [self] _, _ in deliverAndWait(); return noErr }
        result.dispose = { [self] _ in
            disposals += 1
            deliverAndWait()
            return rejectDisposal ? -50 : noErr
        }
        result.isRunning = { _ in false }
        return result
    }

    private func deliverAndWait() {
        guard let callback, let buffer = buffers.first else { return }
        let done = DispatchSemaphore(value: 0)
        callbacks.enter()
        // A native callback has its own thread; do not compete for the global
        // worker pool that the full test suite can occupy with synchronous waits.
        Thread.detachNewThread { [self] in
            var timestamp = AudioTimeStamp()
            callback(userData, queue, buffer, &timestamp, 0, nil)
            done.signal()
            callbacks.leave()
        }
        #expect(done.wait(timeout: .now() + 60) == .success)
    }

    deinit {
        for buffer in buffers {
            buffer.pointee.mAudioData.deallocate()
            buffer.deinitialize(count: 1)
            buffer.deallocate()
        }
    }
}
