// ───────────────────────────────────────────────────────────────
// MODULE: Transcript Formatter
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import FluidAudio
import Foundation
import TranscriberCore

// MARK: - 2. TRANSCRIPT FORMATTER
enum TranscriptFormatter {
    /// Backward-compatible merge without diarization.
    static func merge(micSegments: [SpeechSegment], systemSegments: [SpeechSegment], meetingStart: Date) -> String {
        merge(micSegments: micSegments, systemSegments: systemSegments, diarizationSegments: nil, meetingStart: meetingStart)
    }

    /// Merge with optional speaker diarization for system audio and, for
    /// in-person meetings, for the microphone channel. The segments count recorded time, and
    /// `pauses` puts each line at its time on the clock.
    static func merge(
        micSegments: [SpeechSegment],
        systemSegments: [SpeechSegment],
        diarizationSegments: [TimedSpeakerSegment]?,
        micDiarizationSegments: [TimedSpeakerSegment]? = nil,
        meetingStart: Date,
        pauses: [MeetingPause] = [],
        conservativeSpeakerAttribution: Bool = false
    ) -> String {
        // The formatter is intentionally source-agnostic: upstream capture decides
        // which mic/system segments are valid, then this layer only labels/merges.
        let displayMicSegments = micSegments
        let taggedMic: [TaggedSegment]
        // A single mic voice is almost always the device owner on a call; only
        // split the mic channel when the room had several significant voices.
        // Same rule as the reconciler, so turns it kept apart get distinct labels.
        if let localDiarization = SpeakerAttribution.localDiarization(from: micDiarizationSegments) {
            let micSpeakerLabelMap = speakerLabelMap(for: localDiarization, prefix: "Local speaker")
            taggedMic = displayMicSegments.map { segment in
                let speaker = findSpeaker(
                    for: segment,
                    in: localDiarization,
                    labelMap: micSpeakerLabelMap,
                    fallback: "Local speaker"
                )
                return TaggedSegment(segment: segment, speaker: speaker)
            }
        } else {
            taggedMic = displayMicSegments.map { TaggedSegment(segment: $0, speaker: "You") }
        }

        let taggedSystem: [TaggedSegment]
        if let diarizationSegments, !diarizationSegments.isEmpty {
            let speakerLabelMap = speakerLabelMap(for: diarizationSegments, prefix: "Speaker")

            taggedSystem = systemSegments.map { segment in
                let speaker = conservativeSpeakerAttribution
                    ? recordedSpeaker(for: segment, in: diarizationSegments, labelMap: speakerLabelMap)
                    : findSpeaker(for: segment, in: diarizationSegments, labelMap: speakerLabelMap, fallback: "Others")
                return TaggedSegment(segment: segment, speaker: speaker)
            }
        } else {
            taggedSystem = systemSegments.map { TaggedSegment(segment: $0, speaker: "Others") }
        }

        let tagged = (taggedMic + taggedSystem).sorted { $0.segment.start < $1.segment.start }

        // Consolidate consecutive segments from the same speaker into single lines
        let consolidated = consolidate(tagged, pauses: pauses)

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "HH:mm:ss"

        return consolidated.map { taggedSegment in
            let timestamp = pauses.clockDate(recorded: taggedSegment.segment.start, from: meetingStart)
            let text = taggedSegment.segment.text.trimmingCharacters(in: .whitespaces)
            return "[\(formatter.string(from: timestamp))] \(taggedSegment.speaker): \(text)"
        }.joined(separator: "\n")
    }

    /// Raw diarizer ID → "<prefix> 1", "<prefix> 2", … in first-appearance order.
    static func speakerLabelMap(
        for diarizationSegments: [TimedSpeakerSegment],
        prefix: String
    ) -> [String: String] {
        var labelMap: [String: String] = [:]
        var nextSpeakerNumber = 1
        for seg in diarizationSegments.sorted(by: { $0.startTimeSeconds < $1.startTimeSeconds }) {
            if labelMap[seg.speakerId] == nil {
                labelMap[seg.speakerId] = "\(prefix) \(nextSpeakerNumber)"
                nextSpeakerNumber += 1
            }
        }
        return labelMap
    }

    /// Merge consecutive segments from the same speaker into single entries,
    /// but only when they're temporally close (within 2s). This prevents
    /// token-level fragmentation while preserving chronological ordering —
    /// segments from the same speaker that are far apart in time stay separate
    /// so they interleave correctly with other speakers. A pause leaves no gap in recorded
    /// time, and what is said after it still needs its own line with its own time.
    private static let consolidationGapThreshold: TimeInterval = 2.0
    private static let maxLineCharacters = 600
    private static let maxLineSeconds = 90.0

    private static func consolidate(_ segments: [TaggedSegment], pauses: [MeetingPause]) -> [TaggedSegment] {
        guard !segments.isEmpty else { return [] }

        var result: [TaggedSegment] = []
        var current: TaggedSegment?

        for raw in segments {
            for seg in splitToFit(raw) {
                if var active = current {
                    let gap = max(0, seg.segment.start - active.segment.end)
                    let samePart = pauses.pausedSeconds(beforeRecorded: seg.segment.start)
                        == pauses.pausedSeconds(beforeRecorded: active.segment.start)
                    if seg.speaker == active.speaker && gap <= consolidationGapThreshold && samePart {
                        let combinedText = appendText(active.segment.text, seg.segment.text, gap: gap)
                        let combinedEnd = max(active.segment.end, seg.segment.end)
                        if combinedText.count <= characterBudget(for: active.speaker),
                           combinedEnd - active.segment.start <= maxLineSeconds {
                            active = TaggedSegment(
                                segment: SpeechSegment(
                                    start: active.segment.start,
                                    end: combinedEnd,
                                    text: combinedText
                                ),
                                speaker: active.speaker
                            )
                            current = active
                            continue
                        }
                    }
                    result.append(active)
                }
                current = seg
            }
        }
        if let current {
            result.append(current)
        }

        return result
    }

    /// The timestamp, speaker label and separator share the line budget with the text.
    private static func characterBudget(for speaker: String) -> Int {
        max(1, maxLineCharacters - 13 - speaker.count)
    }

    private static func splitToFit(_ tagged: TaggedSegment) -> [TaggedSegment] {
        let budget = characterBudget(for: tagged.speaker)
        let trimmed = tagged.segment.text.trimmingCharacters(in: .whitespaces)
        guard trimmed.count > budget || tagged.segment.end - tagged.segment.start > maxLineSeconds else {
            return [tagged]
        }

        let pieces = SentenceTimeline.split(
            text: tagged.segment.text,
            start: tagged.segment.start,
            end: max(tagged.segment.end, tagged.segment.start + 0.1)
        )
        var result: [TaggedSegment] = []
        for piece in pieces {
            let text = piece.text.trimmingCharacters(in: .whitespaces)
            let cleaned = SpeechSegment(start: piece.start, end: piece.end, text: text)
            if text.count <= budget && cleaned.end - cleaned.start <= maxLineSeconds {
                result.append(TaggedSegment(segment: cleaned, speaker: tagged.speaker))
            } else {
                result.append(contentsOf: chunkToFit(cleaned, speaker: tagged.speaker, budget: budget))
            }
        }
        return result.isEmpty ? [tagged] : result
    }

    /// A single run-on sentence longer than the cap has no sentence boundary left to split on,
    /// so it falls back to word chunks with proportional times to keep the cap absolute.
    private static func chunkToFit(
        _ segment: SpeechSegment,
        speaker: String,
        budget: Int
    ) -> [TaggedSegment] {
        let words = segment.text.split(whereSeparator: \.isWhitespace).map(String.init)
        guard !words.isEmpty else { return [] }

        var chunks: [String] = []
        var current = ""
        for word in words {
            var remaining = word
            while remaining.count > budget {
                let head = String(remaining.prefix(budget))
                remaining = String(remaining.dropFirst(budget))
                if !current.isEmpty {
                    chunks.append(current)
                    current = ""
                }
                chunks.append(head)
            }
            if remaining.isEmpty { continue }
            if current.isEmpty {
                current = remaining
            } else if current.count + 1 + remaining.count <= budget {
                current += " " + remaining
            } else {
                chunks.append(current)
                current = remaining
            }
        }
        if !current.isEmpty {
            chunks.append(current)
        }
        guard !chunks.isEmpty else { return [] }

        let totalDuration = max(segment.end - segment.start, 0.1)
        // Split the longest chunk while its proportional time still exceeds the duration cap.
        var iterations = 0
        while iterations < 256 {
            iterations += 1
            let weights = chunks.map { max($0.count, 1) }
            let totalWeight = max(weights.reduce(0, +), 1)
            let longest = chunks.indices.max { lhs, rhs in
                Double(weights[lhs]) / Double(totalWeight) < Double(weights[rhs]) / Double(totalWeight)
            }
            guard let longest else { break }
            let duration = totalDuration * (Double(weights[longest]) / Double(totalWeight))
            guard duration > maxLineSeconds, let halves = splitChunk(chunks[longest]) else { break }
            chunks.replaceSubrange(longest...longest, with: halves)
        }

        let weights = chunks.map { max($0.count, 1) }
        let totalWeight = max(weights.reduce(0, +), 1)
        var cursor = segment.start
        var result: [TaggedSegment] = []
        for (index, chunk) in chunks.enumerated() {
            let end: TimeInterval
            if index == chunks.count - 1 {
                end = max(segment.end, cursor)
            } else {
                let duration = totalDuration * (Double(weights[index]) / Double(totalWeight))
                end = min(segment.end, cursor + max(duration, 0.05))
            }
            let clampedEnd = max(end, cursor)
            result.append(TaggedSegment(
                segment: SpeechSegment(start: cursor, end: clampedEnd, text: chunk),
                speaker: speaker
            ))
            cursor = clampedEnd
        }
        return result
    }

    private static func splitChunk(_ chunk: String) -> [String]? {
        let words = chunk.split(whereSeparator: \.isWhitespace).map(String.init)
        if words.count > 1 {
            let middle = words.count / 2
            return [
                words[..<middle].joined(separator: " "),
                words[middle...].joined(separator: " "),
            ]
        }
        guard chunk.count > 1 else { return nil }
        let middle = chunk.index(chunk.startIndex, offsetBy: chunk.count / 2)
        return [String(chunk[..<middle]), String(chunk[middle...])]
    }

    /// Find the best-matching speaker for an ASR segment by time overlap with diarization segments.
    private static func recordedSpeaker(
        for segment: SpeechSegment,
        in diarizationSegments: [TimedSpeakerSegment],
        labelMap: [String: String]
    ) -> String {
        // File ASR may only provide window-level timestamps. Do not invent word
        // alignment or assign a mixed-speaker window entirely to its loudest voice.
        let speakers = Set(diarizationSegments.filter {
            min(Double($0.endTimeSeconds), segment.end) > max(Double($0.startTimeSeconds), segment.start)
        }.map(\.speakerId))
        if speakers.count > 1 { return "Multiple speakers" }
        guard let id = speakers.first else { return "Unknown speaker" }
        return labelMap[id] ?? "Unknown speaker"
    }

    private static func findSpeaker(
        for segment: SpeechSegment,
        in diarizationSegments: [TimedSpeakerSegment],
        labelMap: [String: String],
        fallback: String
    ) -> String {
        if labelMap.count == 1 {
            return labelMap.values.first ?? fallback
        }
        guard let speakerID = SpeakerAttribution.speakerID(for: segment, in: diarizationSegments) else {
            return fallback
        }
        return labelMap[speakerID] ?? fallback
    }

    private static func appendText(_ lhs: String, _ rhs: String, gap: TimeInterval) -> String {
        if shouldConcatenateDirectly(lhs, rhs, gap: gap) {
            return lhs + rhs
        }
        return joinText(lhs, rhs)
    }

    private static func shouldConcatenateDirectly(_ lhs: String, _ rhs: String, gap: TimeInterval) -> Bool {
        guard gap <= 0.35 else { return false }
        guard !lhs.isEmpty, !rhs.isEmpty else { return false }
        guard !rhs.contains(where: \.isWhitespace) else { return false }
        guard let lhsLast = lhs.last, let rhsFirst = rhs.first else { return false }
        guard !lhsLast.isWhitespace, !rhsFirst.isWhitespace, !rhsFirst.isPunctuation else { return false }

        let lhsLastToken = lhs.split(whereSeparator: \.isWhitespace).last.map(String.init) ?? lhs
        guard !lhsLastToken.contains(where: \.isWhitespace) else { return false }

        let lhsVisibleLength = visibleLength(of: lhsLastToken)
        let rhsVisibleLength = visibleLength(of: rhs)
        return lhsVisibleLength + rhsVisibleLength <= 8
    }

    private static func joinText(_ lhs: String, _ rhs: String) -> String {
        guard !lhs.isEmpty else { return rhs }
        guard !rhs.isEmpty else { return lhs }
        guard let lhsLast = lhs.last, let rhsFirst = rhs.first else {
            return lhs + rhs
        }

        if lhsLast.isWhitespace || rhsFirst.isWhitespace || rhsFirst.isPunctuation {
            return lhs + rhs
        }

        if lhsLast.isPunctuation {
            return lhs + " " + rhs
        }

        return lhs + " " + rhs
    }

    private static func visibleLength(of text: String) -> Int {
        text.unicodeScalars.reduce(0) { partialResult, scalar in
            partialResult + (CharacterSet.whitespacesAndNewlines.contains(scalar) ? 0 : 1)
        }
    }

}

// MARK: - 3. TAGGED SEGMENT
private struct TaggedSegment {
    let segment: SpeechSegment
    let speaker: String
}
