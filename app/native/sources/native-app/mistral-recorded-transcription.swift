// ───────────────────────────────────────────────────────────────
// MODULE: Mistral Recorded Transcription
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AVFoundation
import FluidAudio
import Foundation
import TranscriberCore

// MARK: - 2. CHANNEL AUDIO
/// One side of a saved recording as the 16 kHz mono PCM WAV the service documents. Each side
/// goes out on its own, so local and remote speech keep their labels as in a local pass.
enum MistralChannelAudio {
    static let sampleRate = 16_000
    /// Below this peak, about -60 dBFS, a channel holds only electrical silence. A side that was
    /// never captured is then not sent, and not paid for.
    static let silencePeak: Float = 0.001

    struct Extracted: Sendable {
        let url: URL
        let isSilent: Bool
    }

    static func extract(from recording: URL, channel: Int?, directory: URL) throws -> Extracted {
        let reader = try DiarizationPCMWindowReader(url: recording, channel: channel)
        let url = directory.appendingPathComponent("audio-\(channel.map(String.init) ?? "mixed").wav")
        guard FileManager.default.createFile(atPath: url.path, contents: nil, attributes: [.posixPermissions: 0o600]) else {
            throw CocoaError(.fileWriteUnknown)
        }
        let handle = try FileHandle(forWritingTo: url)
        defer { try? handle.close() }
        try handle.write(contentsOf: header(dataBytes: 0))
        var bytes = 0
        var peak: Float = 0
        while let window = try reader.next() {
            for sample in window.samples { peak = max(peak, abs(sample)) }
            let pcm = MistralRealtimeProtocol.pcm16(window.samples)
            try handle.write(contentsOf: pcm)
            bytes += pcm.count
        }
        guard Int64(bytes) + 44 <= MistralTranscription.maximumFileBytes else {
            throw MistralTranscriptionError.fileTooLarge
        }
        try handle.seek(toOffset: 0)
        try handle.write(contentsOf: header(dataBytes: bytes))
        return Extracted(url: url, isSilent: peak < silencePeak)
    }

    static func header(dataBytes: Int) -> Data {
        var data = Data()
        func append<Value: FixedWidthInteger>(_ value: Value) {
            withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) }
        }
        data.append(contentsOf: Array("RIFF".utf8)); append(UInt32(36 + dataBytes)); data.append(contentsOf: Array("WAVE".utf8))
        data.append(contentsOf: Array("fmt ".utf8)); append(UInt32(16)); append(UInt16(1)); append(UInt16(1))
        append(UInt32(sampleRate)); append(UInt32(sampleRate * 2)); append(UInt16(2)); append(UInt16(16))
        data.append(contentsOf: Array("data".utf8)); append(UInt32(dataBytes))
        return data
    }
}

// MARK: - 3. FINISHED CHANNEL STORE
/// Keeps the answers of a pass that did not finish, so Retry continues after the last answered
/// channel instead of sending and paying for the same audio twice. Memory only.
actor MistralFinishedChannels {
    static let shared = MistralFinishedChannels()
    private static let limit = 8
    private var transcripts: [(key: String, transcript: MistralTranscript)] = []

    func transcript(for key: String) -> MistralTranscript? { transcripts.last { $0.key == key }?.transcript }

    func store(_ transcript: MistralTranscript, for key: String) {
        transcripts.removeAll { $0.key == key }
        transcripts.append((key, transcript))
        if transcripts.count > Self.limit { transcripts.removeFirst(transcripts.count - Self.limit) }
    }

    func forget(recording: URL) { transcripts.removeAll { $0.key.hasPrefix(recording.path + "|") } }
}

// MARK: - 4. RECORDED TRANSCRIBER
/// Runs one saved recording through Mistral in the two steps a local pass has, text and then
/// speakers, so both kinds of pass share everything after them.
struct MistralRecordedTranscriber: Sendable {
    typealias Progress = @Sendable (_ fraction: Double, _ message: String) async -> Void
    /// Turns a short clip of one speaker into a voice print, on this Mac.
    typealias Embed = @Sendable (URL) async throws -> [Float]?

    let recording: URL
    let client: MistralTranscriptionClient
    let options: @Sendable (_ diarize: Bool) -> MistralTranscriptionOptions
    /// Whether the microphone side holds a room with several voices.
    let diarizeMicrophone: Bool
    var finished = MistralFinishedChannels.shared
    var workDirectory = MistralWorkDirectory.app

    // MARK: TEXT
    func transcribe(channel: Int?, progress: @escaping Progress) async throws -> SpeechTranscriptionResult {
        let transcript = try await transcript(channel: channel, progress: progress)
        let segments = transcript.segments.map {
            SpeechSegment(start: $0.start, end: max($0.end, $0.start),
                          text: $0.text.trimmingCharacters(in: .whitespacesAndNewlines))
        }.filter { !$0.text.isEmpty }
        return SpeechTranscriptionResult(
            text: transcript.text.trimmingCharacters(in: .whitespacesAndNewlines), segments: segments
        )
    }

    // MARK: SPEAKERS
    /// The speakers the service heard, plus a voice print per speaker made on this Mac. A print
    /// is an extra for recognizing known people, so a failed one is left out.
    func speakers(
        channel: Int?, embed: Embed? = nil
    ) async throws -> (segments: [TimedSpeakerSegment], prints: [String: SpeakerPrint]) {
        let transcript = try await transcript(channel: channel, progress: { _, _ in })
        let segments = Self.speakerSegments(transcript)
        guard !segments.isEmpty || transcript.text.isEmpty else { throw MistralTranscriptionError.unreadableResponse }
        guard let embed else { return (segments, [:]) }
        return (segments, try await prints(for: segments, channel: channel, embed: embed))
    }

    static func speakerSegments(_ transcript: MistralTranscript) -> [TimedSpeakerSegment] {
        transcript.segments.compactMap { segment in
            guard let speaker = segment.speakerID, !speaker.isEmpty, segment.end > segment.start else { return nil }
            return TimedSpeakerSegment(speakerId: speaker, embedding: [], startTimeSeconds: Float(segment.start),
                                       endTimeSeconds: Float(segment.end), qualityScore: 1)
        }
    }

    private func prints(
        for segments: [TimedSpeakerSegment], channel: Int?, embed: Embed
    ) async throws -> [String: SpeakerPrint] {
        var result: [String: SpeakerPrint] = [:]
        for (speaker, own) in Dictionary(grouping: segments, by: \.speakerId) {
            try Task.checkCancellation()
            guard let longest = own.max(by: { $0.durationSeconds < $1.durationSeconds }) else { continue }
            let clip = workDirectory.appendingPathComponent("speaker-\(UUID().uuidString).wav")
            defer { try? FileManager.default.removeItem(at: clip) }
            do {
                try MistralWorkDirectory.prepare(workDirectory)
                try Self.writeClip(from: recording, channel: channel, start: Double(longest.startTimeSeconds),
                                   end: Double(longest.endTimeSeconds), to: clip)
                guard let embedding = try await embed(clip) else { continue }
                result[speaker] = SpeakerPrint(
                    embedding: embedding,
                    speechSeconds: own.reduce(0) { $0 + Double($1.durationSeconds) },
                    longestStart: Double(longest.startTimeSeconds), longestEnd: Double(longest.endTimeSeconds)
                )
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                fputs("[mistral] voice print skipped: \(ContentPrivacy.shared.logDescription(error))\n", stderr)
            }
        }
        return result
    }

    /// Ten seconds is all the embedding model reads.
    static func writeClip(from recording: URL, channel: Int?, start: Double, end: Double, to url: URL) throws {
        let file = try AVAudioFile(forReading: recording, commonFormat: .pcmFormatFloat32, interleaved: false)
        let rate = file.processingFormat.sampleRate
        let first = min(max(0, AVAudioFramePosition(start * rate)), file.length)
        let count = AVAudioFrameCount(min(Double(file.length - first), min(end - start, 10) * rate))
        guard count > 0,
              let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: count),
              let mono = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1),
              let clip = AVAudioPCMBuffer(pcmFormat: mono, frameCapacity: count) else { throw CocoaError(.fileReadCorruptFile) }
        file.framePosition = first
        try file.read(into: buffer, frameCount: count)
        guard let source = buffer.floatChannelData, let destination = clip.floatChannelData?[0] else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let channels = Int(buffer.format.channelCount)
        for frame in 0..<Int(buffer.frameLength) {
            if let channel, channel < channels {
                destination[frame] = source[channel][frame]
            } else {
                destination[frame] = (0..<channels).reduce(Float(0)) { $0 + source[$1][frame] } / Float(channels)
            }
        }
        clip.frameLength = buffer.frameLength
        let writer = try AVAudioFile(forWriting: url, settings: mono.settings)
        try writer.write(from: clip)
    }

    // MARK: REQUEST
    private func transcript(channel: Int?, progress: @escaping Progress) async throws -> MistralTranscript {
        let diarize = channel != StereoRecordingFullPass.microphoneChannel || diarizeMicrophone
        let options = options(diarize)
        let key = try cacheKey(channel: channel, options: options)
        if let known = await finished.transcript(for: key) {
            await progress(1, "Sent to Mistral earlier")
            return known
        }
        try MistralWorkDirectory.prepare(workDirectory)
        let directory = workDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try MistralWorkDirectory.prepare(directory)
        defer { try? FileManager.default.removeItem(at: directory) }
        await progress(0, "Preparing audio for Mistral…")
        let audio = try MistralChannelAudio.extract(from: recording, channel: channel, directory: directory)
        guard !audio.isSilent else { return MistralTranscript(text: "") }

        let (updates, continuation) = AsyncStream<MistralTranscriptionProgress>.makeStream(bufferingPolicy: .bufferingNewest(1))
        let reporter = Task {
            for await update in updates { await progress(Self.fraction(update), Self.message(update)) }
        }
        // The last update lands before the answer or the error leaves, or it would write over it.
        let answer: Result<MistralTranscript, Error>
        do {
            answer = .success(try await client.transcribe(fileURL: audio.url, options: options) { continuation.yield($0) })
        } catch {
            answer = .failure(error)
        }
        continuation.finish()
        await reporter.value
        let transcript = try answer.get()
        await finished.store(transcript, for: key)
        return transcript
    }

    /// Changing the file or what is asked about it asks the service again.
    private func cacheKey(channel: Int?, options: MistralTranscriptionOptions) throws -> String {
        let attributes = try FileManager.default.attributesOfItem(atPath: recording.path)
        let size = (attributes[.size] as? NSNumber)?.int64Value ?? 0
        let changed = (attributes[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0
        let fields = options.formFields.map { "\($0.name)=\($0.value)" }.joined(separator: "&")
        return "\(recording.path)|\(channel ?? -1)|\(size)|\(changed)|\(fields)"
    }

    /// Sending fills most of the bar. The service reports nothing while it works, so the rest
    /// waits for its answer instead of pretending to move.
    static func fraction(_ update: MistralTranscriptionProgress) -> Double {
        switch update {
        case .sending(let share): return 0.8 * share
        case .transcribing: return 0.8
        case .waitingToRetry: return 0
        }
    }

    static func message(_ update: MistralTranscriptionProgress) -> String {
        switch update {
        case .sending(let share): return "Sending audio to Mistral · \(Int(share * 100))%"
        case .transcribing: return "Mistral is transcribing…"
        case .waitingToRetry(let seconds): return "Mistral is busy. Trying again in \(Int(seconds.rounded(.up))) s"
        }
    }
}
