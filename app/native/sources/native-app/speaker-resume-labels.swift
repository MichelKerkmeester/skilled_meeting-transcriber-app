// ───────────────────────────────────────────────────────────────
// MODULE: Speaker Resume Labels
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation
import TranscriberCore

// MARK: - 2. SPEAKER RESUME LABELS
/// Keeps the speaker labels of a resumed session apart from the labels its
/// earlier session already uses.
///
/// A resumed meeting is the earlier transcript joined with the new one, and each
/// session numbers its speakers from one again, while a person's name is stored
/// per label. A label both sessions share would put one person's name on another
/// person's words, so a new label keeps an earlier label only when its voice
/// print matches that label's stored print at the automatic floor with the
/// margin. Every other new label takes a number no earlier session uses, and
/// without voice memory no voices are compared.
enum SpeakerResumeLabels {
    // MARK: - 3. SET APART
    /// Returns the session with its speaker labels moved past the numbers the
    /// earlier transcript already uses, and its routes carrying the same moves.
    static func setApart(
        _ session: MeetingSessionResult,
        meetingID: Int64,
        prior: String,
        config: AppConfig,
        store: DictationStore
    ) -> MeetingSessionResult {
        let routes = SpeakerIdentityCapture.shownRoutes(session.speakerRoutePrints, in: session.rawTranscript)
        let rows = storedRows(meetingID: meetingID, store: store)
        let used = usedLabels(prior: prior, rows: rows)
        let newLabels = SpeakerIdentityCapture.transcriptLabels(in: session.rawTranscript)

        var sameVoice: [String: String] = [:]
        if config.speakerVoiceMemoryEnabled {
            sameVoice = matchedLabels(
                routes: routes,
                prints: rows.prints,
                limits: SpeakerIdentityCapture.thresholds(from: config)
            )
        }

        let mapping = labelMapping(priorLabels: used, newLabels: newLabels, sameVoice: sameVoice)
        let relabelled = routes.map { route -> SpeakerRoutePrints in
            var route = route
            route.relabels = mapping
            return route
        }
        return MeetingSessionResult(
            title: session.title,
            originalTitle: session.originalTitle,
            calendarEventID: session.calendarEventID,
            startTime: session.startTime,
            endTime: session.endTime,
            durationSeconds: session.durationSeconds,
            rawTranscript: rewritten(session.rawTranscript, mapping: mapping),
            formattedNotes: session.formattedNotes,
            retainedRecordingURL: session.retainedRecordingURL,
            retainedRecordingError: session.retainedRecordingError,
            systemRecordingURL: session.systemRecordingURL,
            templateSnapshot: session.templateSnapshot,
            visualContext: session.visualContext,
            speakerRoutePrints: relabelled,
            captureMode: session.captureMode,
            captureModeSegments: session.captureModeSegments,
            pausedSession: session.pausedSession
        )
    }

    /// Joins the transcript a final pass made of a resumed session with the earlier one. The
    /// new labels move past the numbers the earlier transcript shows, and the routes follow.
    static func join(prior: String, new: String, routes: inout [SpeakerRoutePrints]) -> String {
        let mapping = labelMapping(priorLabels: SpeakerIdentityCapture.transcriptLabels(in: prior),
                                   newLabels: SpeakerIdentityCapture.transcriptLabels(in: new), sameVoice: [:])
        routes = routes.map { route in
            var route = route
            route.relabels = mapping
            return route
        }
        return MeetingResumePolicy.combinedResumeTranscript(prior: prior, new: rewritten(new, mapping: mapping))
    }

    // MARK: - 4. STORED ROWS
    /// The rows the earlier session stored for this meeting.
    private struct StoredRows {
        var prints: [SpeakerVoiceprint] = []
        var assignmentLabels: Set<String> = []
        var rejectionLabels: Set<String> = []
    }

    /// A resumed session still joins its transcripts when the store cannot be
    /// read, so a failed read leaves every label without stored rows.
    private static func storedRows(meetingID: Int64, store: DictationStore) -> StoredRows {
        do {
            return StoredRows(
                prints: try store.speakerVoiceprints(meetingID: meetingID),
                assignmentLabels: Set(try store.speakerAssignments(meetingID: meetingID).map(\.speakerLabel)),
                rejectionLabels: Set(try store.speakerRejections(meetingID: meetingID).keys)
            )
        } catch {
            fputs(
                "[speaker-identity] resume labels without stored rows: \(ContentPrivacy.shared.logDescription(error))\n",
                stderr
            )
            return StoredRows()
        }
    }

    /// Every label a name could already sit on: the earlier transcript's labels
    /// plus every label the earlier session stored a print, assignment or
    /// rejection for.
    private static func usedLabels(prior: String, rows: StoredRows) -> Set<String> {
        var used = SpeakerIdentityCapture.transcriptLabels(in: prior)
        used.formUnion(rows.prints.map(\.speakerLabel))
        used.formUnion(rows.assignmentLabels)
        used.formUnion(rows.rejectionLabels)
        return used
    }

    // MARK: - 5. LABEL NUMBERS
    /// The two label forms a session numbers from one.
    private struct NumberedLabel {
        var prefix: String
        var number: Int
    }

    private static let labelPrefixes = ["Speaker", "Local speaker"]

    private static func numberedLabel(_ label: String) -> NumberedLabel? {
        for prefix in labelPrefixes {
            let head = prefix + " "
            guard label.hasPrefix(head) else { continue }
            let digits = label.dropFirst(head.count)
            guard !digits.isEmpty, digits.allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
            guard let number = Int(digits), number > 0 else { return nil }
            return NumberedLabel(prefix: prefix, number: number)
        }
        return nil
    }

    // MARK: - 6. VOICE MATCH
    /// A fresh label kept for an earlier label, with the score that decided it.
    private struct VoiceMatch {
        var newLabel: String
        var earlierLabel: String
        var score: Float
    }

    /// Fresh label to the earlier label whose voice it shares.
    private static func matchedLabels(
        routes: [SpeakerRoutePrints],
        prints: [SpeakerVoiceprint],
        limits: SpeakerVoiceprintMatcher.Thresholds
    ) -> [String: String] {
        let earlier = earlierVoicePrints(prints, minimumSeconds: limits.minimumSuggestSeconds)
        guard !earlier.isEmpty else { return [:] }

        var pairs: [VoiceMatch] = []
        for route in routes {
            let labelsByRawID = SpeakerIdentityCapture.labelMap(for: route)
            for rawID in route.prints.keys.sorted() {
                guard let print = route.prints[rawID], let label = labelsByRawID[rawID] else { continue }
                guard let numbered = numberedLabel(label) else { continue }
                guard print.speechSeconds >= limits.minimumSuggestSeconds else { continue }
                guard let best = bestEarlierLabel(
                    embedding: print.embedding,
                    prefix: numbered.prefix,
                    earlier: earlier,
                    limits: limits
                ) else { continue }
                pairs.append(VoiceMatch(newLabel: label, earlierLabel: best.label, score: best.score))
            }
        }

        // One earlier label holds one voice, so the strongest pair keeps the label
        // and every other candidate for it is numbered afresh.
        var mapping: [String: String] = [:]
        var takenNew: Set<String> = []
        var takenEarlier: Set<String> = []
        for pair in pairs.sorted(by: { left, right in
            left.score == right.score ? left.newLabel < right.newLabel : left.score > right.score
        }) {
            guard takenNew.insert(pair.newLabel).inserted else { continue }
            guard takenEarlier.insert(pair.earlierLabel).inserted else { continue }
            mapping[pair.newLabel] = pair.earlierLabel
        }
        return mapping
    }

    /// The stored embeddings of each earlier label that may be compared: same
    /// model, and enough speech for its vector to carry a voice.
    private static func earlierVoicePrints(
        _ prints: [SpeakerVoiceprint],
        minimumSeconds: Double
    ) -> [String: [[Float]]] {
        var earlier: [String: [[Float]]] = [:]
        for print in prints {
            guard numberedLabel(print.speakerLabel) != nil else { continue }
            guard print.modelKey == SpeakerVoiceprintModel.currentKey else { continue }
            guard print.speechSeconds >= minimumSeconds else { continue }
            earlier[print.speakerLabel, default: []].append(print.embedding)
        }
        return earlier
    }

    private static func bestEarlierLabel(
        embedding: [Float],
        prefix: String,
        earlier: [String: [[Float]]],
        limits: SpeakerVoiceprintMatcher.Thresholds
    ) -> (label: String, score: Float)? {
        var scores: [(label: String, score: Float)] = []
        for (label, embeddings) in earlier {
            guard let numbered = numberedLabel(label), numbered.prefix == prefix else { continue }
            var best: Float?
            for stored in embeddings {
                guard let score = SpeakerVoiceprintMatcher.cosineSimilarity(embedding, stored) else { continue }
                if let current = best {
                    best = max(current, score)
                } else {
                    best = score
                }
            }
            guard let best else { continue }
            scores.append((label, best))
        }
        scores.sort { left, right in
            left.score == right.score ? left.label < right.label : left.score > right.score
        }
        guard let top = scores.first, top.score >= limits.autoSimilarity else { return nil }
        guard scores.count > 1 else { return top }
        // A close second label cannot say which earlier voice spoke, so the floor
        // alone is not enough.
        guard top.score - scores[1].score >= limits.margin else { return nil }
        return top
    }

    // MARK: - 7. LABEL MAPPING
    /// Fresh label to the label its line shows after the join. A prefix the
    /// earlier transcript never numbered leaves its fresh labels untouched.
    private static func labelMapping(
        priorLabels: Set<String>,
        newLabels: Set<String>,
        sameVoice: [String: String]
    ) -> [String: String] {
        var highest: [String: Int] = [:]
        for label in priorLabels {
            guard let numbered = numberedLabel(label) else { continue }
            highest[numbered.prefix] = max(highest[numbered.prefix] ?? 0, numbered.number)
        }

        var mapping: [String: String] = [:]
        for prefix in labelPrefixes {
            let fresh = newLabels.compactMap { label -> (label: String, number: Int)? in
                guard let numbered = numberedLabel(label), numbered.prefix == prefix else { return nil }
                return (label, numbered.number)
            }.sorted { $0.number < $1.number }
            guard let last = highest[prefix], !fresh.isEmpty else { continue }
            var next = last + 1
            for entry in fresh {
                if let earlier = sameVoice[entry.label] {
                    mapping[entry.label] = earlier
                } else {
                    mapping[entry.label] = "\(prefix) \(next)"
                    next += 1
                }
            }
        }
        return mapping
    }

    // MARK: - 8. TRANSCRIPT REWRITE
    private static func rewritten(_ transcript: String, mapping: [String: String]) -> String {
        guard !mapping.isEmpty else { return transcript }
        let lines = transcript.split(separator: "\n", omittingEmptySubsequences: false)
        let mapped = lines.map { line -> String in
            guard let range = labelRange(in: line) else { return String(line) }
            guard let label = mapping[String(line[range])] else { return String(line) }
            return String(line[line.startIndex..<range.lowerBound]) + label + String(line[range.upperBound...])
        }
        return mapped.joined(separator: "\n")
    }

    // MARK: - 9. ONE SESSION TRANSCRIBED AGAIN
    /// Puts the new text of one recording in the place of the session it holds. The other sessions
    /// of a resumed meeting keep their text, because no recording of them is read. The new labels
    /// move past the numbers those sessions show, and the routes follow. A voice that matches the
    /// stored print of a kept label takes that label, as it does when a resumed meeting stops, so one
    /// person keeps one label and name.
    /// - Parameters:
    ///   - prints: The stored prints of the meeting, empty when voice memory is off.
    ///   - limits: The match limits, nil when voice memory is off.
    /// - Returns: The whole transcript, the place of the new text in it, the labels of the sessions
    ///   that kept their text, and a notice for the person when the text was added for want of a place.
    static func replacingSession(
        in stored: String,
        with new: String,
        recorded: RecordedSession,
        prints: [SpeakerVoiceprint] = [],
        limits: SpeakerVoiceprintMatcher.Thresholds? = nil,
        routes: inout [SpeakerRoutePrints]
    ) -> (transcript: String, session: Int, keptLabels: Set<String>, notice: String?) {
        var sessions = RecordedSession.count(in: stored) == 0 ? [] : TranscriptTimeBase.sessions(of: stored)
        let index = MeetingResumePolicy.sessionIndex(of: new, in: sessions, recorded: recorded)
        let kept = sessions.indices.filter { $0 != index }.map { sessions[$0] }
        guard !kept.isEmpty else { return (new, 0, [], nil) }

        let keptLabels = SpeakerIdentityCapture.transcriptLabels(in: kept.joined(separator: "\n"))
        let shown = SpeakerIdentityCapture.shownRoutes(routes, in: new)
        let sameVoice = limits.map {
            matchedLabels(routes: shown, prints: prints.filter { keptLabels.contains($0.speakerLabel) }, limits: $0)
        } ?? [:]
        let mapping = labelMapping(
            priorLabels: keptLabels,
            newLabels: SpeakerIdentityCapture.transcriptLabels(in: new),
            sameVoice: sameVoice
        )
        // A voice without a line here could otherwise land on the same number of another session.
        routes = shown.map { route in
            var route = route
            route.relabels = mapping
            return route
        }
        let text = rewritten(new, mapping: mapping)
        if let index { sessions[index] = text } else { sessions.append(text) }
        return (
            sessions.joined(separator: MeetingResumePolicy.resumeSeparator), index ?? sessions.count - 1, keptLabels,
            index == nil && recorded != .missing ? MeetingResumePolicy.unknownSessionNotice : nil
        )
    }

    /// The stored pauses of the sessions that kept their text. The new text counts its own recording,
    /// where a pause takes no time, so the pauses of the session it replaces go. The last one listed
    /// can only be the first when no other session paused. A session in the middle cannot be told from
    /// the others, because only sessions with a pause are listed, so then all of them stay.
    static func keptPauses(
        _ stored: MeetingPauses, replacing session: Int, of count: Int, meetingStart: Date?
    ) -> MeetingPauses {
        guard let meetingStart else { return MeetingPauses() }
        let withoutFirst = stored.removing(sessionStartingAt: meetingStart)
        if session == 0 { return withoutFirst }
        guard session == count - 1, let last = withoutFirst.sessions.last else { return stored }
        return stored.removing(sessionStartingAt: last.start)
    }

    /// The label span of a "[time] Label: text" line, the shape the label reader
    /// takes for the same transcript.
    private static func labelRange(in line: Substring) -> Range<Substring.Index>? {
        guard line.first == "[" else { return nil }
        guard let bracket = line.firstIndex(of: "]") else { return nil }
        let afterBracket = line.index(after: bracket)
        guard line[afterBracket...].hasPrefix(" ") else { return nil }
        let start = line.index(after: afterBracket)
        guard let separator = line.range(of: ": ", range: start..<line.endIndex) else { return nil }
        return start..<separator.lowerBound
    }
}
