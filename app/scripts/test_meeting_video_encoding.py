#!/usr/bin/env python3
# ───────────────────────────────────────────────────────────────
# MODULE: Test Meeting Video Encoding
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0
"""macOS regression: exercise production AAC settings and PCM sample construction.
Uses only synthetic audio; does not capture the screen or microphone.
"""
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "muesli-native/sources/muesli-native-app/screen-video-recorder.swift"
HARNESS = r"""
final class StalledAudioInput: AVAssetWriterInput, @unchecked Sendable {
 let blocked = OSAllocatedUnfairLock(initialState: false)
 let blockAfterAppend = OSAllocatedUnfairLock(initialState: false)
 override func append(_ sampleBuffer: CMSampleBuffer) -> Bool {
  let appended = super.append(sampleBuffer)
  if blockAfterAppend.withLock({ $0 }) { blocked.withLock { $0 = true } }
  return appended
 }
 override var isReadyForMoreMediaData: Bool {
  !blocked.withLock { $0 } && super.isReadyForMoreMediaData
 }
}
extension ScreenVideoRecorder {
 static func probe() async throws {
  let url = URL(fileURLWithPath: CommandLine.arguments[1])
  let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
  let input = AVAssetWriterInput(mediaType: .audio, outputSettings: audioOutputSettings)
  writer.add(input)
  precondition(writer.startWriting())
  writer.startSession(atSourceTime: .zero)
  for i in 0..<20 {
   while !input.isReadyForMoreMediaData && writer.status == .writing { try await Task.sleep(for: .milliseconds(5)) }
   let sample = try audioBuffer([Int16](repeating: 100, count: 1600), time: CMTime(value:Int64(i*1600),timescale:16000))
   if !input.append(sample) { throw writer.error ?? error("Audio append failed") }
  }
  if writer.status == .writing { input.markAsFinished(); await writer.finishWriting() }
  guard writer.status == .completed else { throw writer.error ?? error("Writer did not finish") }
  let asset = AVURLAsset(url: url)
  let tracks = try await asset.loadTracks(withMediaType: .audio)
  let duration = try await asset.load(.duration)
  precondition(tracks.count == 1 && CMTimeGetSeconds(duration) >= 1.9)
  print("PASS: production meeting AAC settings encode a two-second audio track")
 }
 static func probeDelayedFinalization() async throws {
  let url = URL(fileURLWithPath: CommandLine.arguments[1] + ".delayed.mp4")
  let recorder = ScreenVideoRecorder(url: url)
  let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
  let input = AVAssetWriterInput(mediaType: .audio, outputSettings: audioOutputSettings)
  writer.add(input)
  precondition(writer.startWriting())
  let start = CMClockGetTime(CMClockGetHostTimeClock())
  writer.startSession(atSourceTime: start)
  while !input.isReadyForMoreMediaData { try await Task.sleep(for: .milliseconds(5)) }
  let sample = try audioBuffer([Int16](repeating: 100, count: 1600), time: start)
  precondition(input.append(sample))
  recorder.writer = writer; recorder.audioInput = input
  recorder.firstTime = start; recorder.audioSamples = 1600
  let resultCount = OSAllocatedUnfairLock(initialState: 0)
  recorder.onFinalizationResult = { result in
   if case .success = result { resultCount.withLock { $0 += 1 } }
  }
  let finalized = OSAllocatedUnfairLock(initialState: false)
  recorder.onFinalized = { finalized.withLock { $0 = true } }
  recorder.queue.suspend()
  DispatchQueue.global().asyncAfter(deadline: .now() + 0.15) { recorder.queue.resume() }
  do { _ = try await recorder.stop(timeout: 0.01); preconditionFailure("Expected waiter timeout") }
  catch { precondition(!finalized.withLock { $0 }) }
  for _ in 0..<200 {
   if finalized.withLock({ $0 }) { break }
   try await Task.sleep(for: .milliseconds(10))
  }
  precondition(finalized.withLock { $0 })
  precondition(writer.status == .completed)
  precondition(resultCount.withLock { $0 } == 1)
  let tracks = try await AVURLAsset(url: url).loadTracks(withMediaType: .audio)
  precondition(tracks.count == 1)
  print("PASS: timed-out waiter allows delayed writer completion and playable media")
 }

 static func probeStalledAudioDrain() async throws {
  let url = URL(fileURLWithPath: CommandLine.arguments[1] + ".stalled.mp4")
  let recorder = ScreenVideoRecorder(url: url)
  let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
  let input = StalledAudioInput(mediaType: .audio, outputSettings: audioOutputSettings)
  writer.add(input)
  precondition(writer.startWriting())
  let start = CMClockGetTime(CMClockGetHostTimeClock()) - CMTime(seconds: 1, preferredTimescale: 16000)
  writer.startSession(atSourceTime: start)
  while !input.isReadyForMoreMediaData { try await Task.sleep(for: .milliseconds(5)) }
  let sample = try audioBuffer([Int16](repeating: 100, count: 1600), time: start)
  precondition(input.append(sample))
  recorder.writer = writer; recorder.audioInput = input
  recorder.firstTime = start; recorder.audioSamples = 1600
  input.blocked.withLock { $0 = true }
  let finalized = OSAllocatedUnfairLock(initialState: 0)
  recorder.onFinalized = { finalized.withLock { $0 += 1 } }
  let began = ContinuousClock.now
  _ = try await recorder.stop(timeout: 5)
  precondition(ContinuousClock.now - began < .seconds(5))
  precondition(finalized.withLock { $0 } == 1)
  precondition(recorder.audioSamples == 1600)
  precondition(writer.status == .completed)
  let asset = AVURLAsset(url: url)
  let tracks = try await asset.loadTracks(withMediaType: .audio)
  let duration = try await asset.load(.duration)
  precondition(tracks.count == 1 && CMTimeGetSeconds(duration) > 0)
  print("PASS: permanently stalled audio input finalizes existing media within the drain deadline")
 }

 static func probeFirstAcceptedVideoFrame() async throws {
  let url = URL(fileURLWithPath: CommandLine.arguments[1] + ".first-frame.mp4")
  let recorder = ScreenVideoRecorder(url: url)
  let writer = try recorder.makeWriter()
  let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
   AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: 64, AVVideoHeightKey: 64])
  let sound = AVAssetWriterInput(mediaType: .audio, outputSettings: audioOutputSettings)
  writer.add(input); writer.add(sound)
  recorder.writer = writer; recorder.videoInput = input; recorder.audioInput = sound
  var pixel: CVPixelBuffer?
  precondition(CVPixelBufferCreate(kCFAllocatorDefault, 64, 64, kCVPixelFormatType_32BGRA, nil, &pixel) == kCVReturnSuccess)
  var format: CMVideoFormatDescription?
  precondition(CMVideoFormatDescriptionCreateForImageBuffer(allocator: kCFAllocatorDefault, imageBuffer: pixel!, formatDescriptionOut: &format) == noErr)
  let frame = OSAllocatedUnfairLock<Int64?>(initialState: nil)
  recorder.onFirstVideoFrame = { value in frame.withLock { $0 = value } }
  for i in 0..<30 {
   var timing = CMSampleTimingInfo(duration: CMTime(value: 1, timescale: 15),
    presentationTimeStamp: CMTime(value: Int64(150 + i), timescale: 15), decodeTimeStamp: .invalid)
   var sample: CMSampleBuffer?
   precondition(CMSampleBufferCreateReadyWithImageBuffer(allocator: kCFAllocatorDefault, imageBuffer: pixel!,
    formatDescription: format!, sampleTiming: &timing, sampleBufferOut: &sample) == noErr)
   recorder.appendVideoFrame(sample!)
   if let accepted = frame.withLock({ $0 }) {
    precondition(accepted == Int64((CMTimeGetSeconds(timing.presentationTimeStamp) * 16000).rounded()))
    precondition(recorder.firstTime == timing.presentationTimeStamp)
    break
   }
   try await Task.sleep(for: .milliseconds(5))
  }
  precondition(frame.withLock { $0 } != nil)
  let first = recorder.firstTime!
  let cutoff = first + CMTime(value: 3200, timescale: 16000)
  recorder.requestStop(at: cutoff)
  let acceptedLast = recorder.lastTime
  var lateTiming = CMSampleTimingInfo(duration: CMTime(value: 1, timescale: 15),
   presentationTimeStamp: cutoff + CMTime(seconds: 1, preferredTimescale: 16000), decodeTimeStamp: .invalid)
  var late: CMSampleBuffer?
  precondition(CMSampleBufferCreateReadyWithImageBuffer(allocator: kCFAllocatorDefault, imageBuffer: pixel!,
   formatDescription: format!, sampleTiming: &lateTiming, sampleBufferOut: &late) == noErr)
  recorder.appendVideoFrame(late!)
  precondition(recorder.lastTime == acceptedLast) // Finish rejects frames before writer closure.
  try await Task.sleep(for: .milliseconds(100)) // A slow microphone producer is still draining.
  recorder.appendAudio([Int16](repeating: 1234, count: 3200), microphone: true,
   startFrame: Int64((CMTimeGetSeconds(first) * 16000).rounded()))
  let duration = try await recorder.stop()
  precondition(abs(duration - 0.2) < 0.001)
  precondition(recorder.audioSamples == 3200 && writer.status == .completed)
  let asset = AVURLAsset(url: url)
  let saved = try await asset.load(.duration)
  precondition(CMTimeGetSeconds(saved) < 0.3)
  print("PASS: first-frame anchor and Finish cutoff reject later video, drain delayed PCM and bound saved duration")
 }
}
@main struct Probe { static func main() async throws { try await ScreenVideoRecorder.probe(); try await ScreenVideoRecorder.probeDelayedFinalization(); try await ScreenVideoRecorder.probeStalledAudioDrain(); try await ScreenVideoRecorder.probeFirstAcceptedVideoFrame() } }
"""

with tempfile.TemporaryDirectory(prefix="muesli-meeting-encoding-") as directory:
    folder = Path(directory)
    source = folder / "Probe.swift"
    source.write_text(SOURCE.read_text().replace("import MuesliCore", "") + (ROOT / "muesli-native/sources/muesli-core/meeting-video-audio.swift").read_text() + (ROOT / "muesli-native/sources/muesli-native-app/wav-writer.swift").read_text() + (ROOT / "muesli-native/sources/muesli-native-app/meeting-recording-writer.swift").read_text() + HARNESS)
    executable = folder / "probe"
    subprocess.run(["swiftc", "-j4", "-parse-as-library", str(source), "-o", str(executable)], check=True)
    subprocess.run([str(executable), str(folder / "audio.mp4")], check=True, timeout=30)
