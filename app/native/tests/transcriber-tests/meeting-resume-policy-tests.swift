// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Resume Policy Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
import TranscriberCore
@testable import TranscriberApp

@Suite("Meeting resume policy")
struct MeetingResumePolicyTests {
    @Test("a completed meeting can be resumed regardless of age")
    func completedCanResumeRegardlessOfAge() {
        #expect(MeetingResumePolicy.canResume(status: .completed))
    }

    @Test("non-completed meetings cannot be resumed")
    func nonCompletedCannotResume() {
        for status in [MeetingStatus.recording, .processing, .noteOnly, .failed] {
            #expect(!MeetingResumePolicy.canResume(status: status))
        }
    }

    @Test("combined transcript keeps the prior text and appends the new with a separator")
    func combinedTranscriptAppends() {
        let combined = MeetingResumePolicy.combinedResumeTranscript(prior: "first half", new: "second half")
        #expect(combined == "first half\(MeetingResumePolicy.resumeSeparator)second half")
        #expect(combined.contains("first half"))
        #expect(combined.contains("second half"))
    }

    @Test("combined transcript returns the prior unchanged when nothing new was captured")
    func combinedTranscriptNoNewContent() {
        #expect(MeetingResumePolicy.combinedResumeTranscript(prior: "only half", new: "   \n ") == "only half")
        #expect(MeetingResumePolicy.combinedResumeTranscript(prior: "only half", new: "") == "only half")
    }

    @Test("combined transcript returns new content without a separator when prior is empty")
    func combinedTranscriptEmptyPrior() {
        #expect(MeetingResumePolicy.combinedResumeTranscript(prior: "", new: "new segment") == "new segment")
        #expect(MeetingResumePolicy.combinedResumeTranscript(prior: "   \n", new: "new segment") == "new segment")
    }

    private let budget = "[10:00:00] You: we go through the budget of next year and move the training money to spring"
    private let garden = "[15:00:00] You: the garden needs a new fence before the summer and somebody has to paint it"

    @Test("the stored place of a recording decides, whatever its words say")
    func recordingOfAKnownSession() {
        let sessions = [budget, garden]
        #expect(MeetingResumePolicy.sessionIndex(of: "een heel andere taal dan eerst", in: sessions, recorded: .at(0)) == 0)
        #expect(MeetingResumePolicy.sessionIndex(of: budget, in: sessions, recorded: .at(1)) == 1)
        #expect(MeetingResumePolicy.sessionIndex(of: budget, in: [budget], recorded: .missing) == nil)
        #expect(MeetingResumePolicy.sessionIndex(of: garden, in: [budget], recorded: .at(1)) == nil)
    }

    /// The old code took the last session when no words decided, and its text could be the only copy.
    @Test("without a stored place only a clear match is replaced")
    func recordingOfAnUnknownSession() {
        let sessions = [budget, garden]
        let again = "[00:00:00] Speaker 1: we go through the budget for next year and move the training money to the spring"
        #expect(MeetingResumePolicy.sessionIndex(of: again, in: sessions, recorded: .unknown) == 0)
        #expect(MeetingResumePolicy.sessionIndex(of: garden, in: sessions, recorded: .unknown) == 1)
        #expect(MeetingResumePolicy.sessionIndex(of: "something else was heard here", in: sessions, recorded: .unknown) == nil)
        #expect(MeetingResumePolicy.sessionIndex(of: "", in: sessions, recorded: .unknown) == nil)
        #expect(MeetingResumePolicy.sessionIndex(of: budget, in: [budget, budget], recorded: .unknown) == nil)
        #expect(MeetingResumePolicy.sessionIndex(of: garden, in: [budget], recorded: .unknown) == nil)
        #expect(MeetingResumePolicy.sessionIndex(of: again, in: [budget], recorded: .unknown) == 0)
    }

    /// The words of one part match half of the joined text, which the old code took for the whole of it.
    @Test("a session that an edit made of two is not replaced by one of them")
    func joinedSessionsAreNotReplaced() {
        func talk(_ name: String, _ count: Int) -> String {
            (0..<count).map { "\(name)\($0)" }.joined(separator: " ")
        }
        let long = talk("budget", 200)
        for other in [talk("garden", 200), talk("garden", 50)] {
            for joined in ["\(long)\n\(other)", "\(other)\n\(long)"] {
                #expect(MeetingResumePolicy.sessionIndex(of: long, in: [joined], recorded: .unknown) == nil)
                #expect(MeetingResumePolicy.sessionIndex(of: long, in: [joined, talk("fence", 80)], recorded: .unknown) == nil)
            }
        }
        #expect(MeetingResumePolicy.sessionIndex(of: long, in: [long, talk("garden", 50)], recorded: .unknown) == 0)

        var routes: [SpeakerRoutePrints] = []
        let placed = SpeakerResumeLabels.replacingSession(
            in: budget + "\n" + garden, with: budget, recorded: .unknown, routes: &routes)
        #expect(placed.transcript.hasPrefix(budget + "\n" + garden))
        #expect(placed.notice == MeetingResumePolicy.unknownSessionNotice)

        // Ten words are too few to tell by, but the store knows that the transcript had two sessions.
        let short = "\(long)\n\(talk("garden", 10))"
        let added = SpeakerResumeLabels.replacingSession(in: short, with: long, recorded: .joined, routes: &routes)
        #expect(added.transcript.hasPrefix(short))
        #expect(added.notice == MeetingResumePolicy.unknownSessionNotice)
    }

    @Test("resume summary regeneration is skipped when transcript is unchanged")
    func hasNewTranscriptContentOnlyWhenResumeAddsText() {
        #expect(!MeetingResumePolicy.hasNewTranscriptContent(prior: "only half", new: "   \n "))
        #expect(!MeetingResumePolicy.hasNewTranscriptContent(prior: "", new: ""))
        #expect(MeetingResumePolicy.hasNewTranscriptContent(prior: "first half", new: "second half"))
        #expect(MeetingResumePolicy.hasNewTranscriptContent(prior: "", new: "new segment"))
    }

    @Test("combined visual context keeps both sides with a separator")
    func combinedVisualContextAppends() {
        let combined = MeetingResumePolicy.combinedResumeVisualContext(
            prior: "[10:00:00] Safari:\nfirst capture",
            new: "[10:30:00] Zoom:\nsecond capture"
        )
        #expect(combined == "[10:00:00] Safari:\nfirst capture\(MeetingResumePolicy.resumeSeparator)[10:30:00] Zoom:\nsecond capture")
    }

    @Test("combined visual context preserves the surviving side when the other is missing")
    func combinedVisualContextOneSided() {
        #expect(MeetingResumePolicy.combinedResumeVisualContext(prior: "prior capture", new: nil) == "prior capture")
        #expect(MeetingResumePolicy.combinedResumeVisualContext(prior: "prior capture", new: "  \n") == "prior capture")
        #expect(MeetingResumePolicy.combinedResumeVisualContext(prior: nil, new: "new capture") == "new capture")
        #expect(MeetingResumePolicy.combinedResumeVisualContext(prior: "", new: "new capture") == "new capture")
    }

    @Test("combined visual context is nil when neither side captured anything")
    func combinedVisualContextBothEmpty() {
        #expect(MeetingResumePolicy.combinedResumeVisualContext(prior: nil, new: nil) == nil)
        #expect(MeetingResumePolicy.combinedResumeVisualContext(prior: " ", new: "") == nil)
    }

    @Test("combined visual context is capped by dropping the oldest prior content")
    func combinedVisualContextCapped() {
        let prior = String(repeating: "p", count: MeetingResumePolicy.combinedVisualContextLimit)
        let new = String(repeating: "n", count: 5000)
        let combined = MeetingResumePolicy.combinedResumeVisualContext(prior: prior, new: new)
        #expect(combined?.count == MeetingResumePolicy.combinedVisualContextLimit)
        #expect(combined?.hasSuffix(new) == true)
        #expect(combined?.hasPrefix("p") == true)
    }

    @Test("the parts of a recording are the files on disk, oldest first and each once")
    func recordingParts() {
        let dates = ["/b": Date(timeIntervalSince1970: 20), "/a": Date(timeIntervalSince1970: 10)]
        let parts = MeetingRecordingPart.parts(paths: ["/b", " /a ", "/gone", "", "/b"]) { dates[$0] }
        #expect(parts.map(\.path) == ["/a", "/b"])
    }

    private func makeResult(start: Date, end: Date) -> MeetingSessionResult {
        MeetingSessionResult(
            title: "M",
            originalTitle: "M",
            calendarEventID: nil,
            startTime: start,
            endTime: end,
            durationSeconds: end.timeIntervalSince(start),
            rawTranscript: "new segment",
            formattedNotes: "notes",
            retainedRecordingURL: nil,
            retainedRecordingError: nil,
            systemRecordingURL: nil,
            templateSnapshot: MeetingTemplates.auto.snapshot
        )
    }

    @Test("resume override preserves the original start and accumulates recorded duration")
    func resumeOverridePreservesOriginalStartAndAccumulatedDuration() {
        let originalStart = Date(timeIntervalSince1970: 1_000_000)
        // Resumed 1h later
        let resumeStart = originalStart.addingTimeInterval(3600)
        // Recorded 30s
        let resumeEnd = resumeStart.addingTimeInterval(30)
        let resumed = makeResult(start: resumeStart, end: resumeEnd)

        let merged = resumed.overriding(
            startTime: originalStart,
            durationSeconds: 180 + resumed.durationSeconds,
            rawTranscript: "old\(MeetingResumePolicy.resumeSeparator)new",
            formattedNotes: "merged"
        )

        // Original date preserved, not the resume moment
        #expect(merged.startTime == originalStart)
        // End is the resumed stop
        #expect(merged.endTime == resumeEnd)
        // Recorded duration, not wall-clock gap
        #expect(merged.durationSeconds == 210)
        #expect(merged.rawTranscript == "old\(MeetingResumePolicy.resumeSeparator)new")
        #expect(merged.formattedNotes == "merged")
    }

    @Test("override without a start time leaves timing untouched")
    func overrideWithoutStartKeepsTiming() {
        let start = Date(timeIntervalSince1970: 2_000_000)
        let result = makeResult(start: start, end: start.addingTimeInterval(45))

        let overridden = result.overriding(rawTranscript: "z", formattedNotes: "w")

        #expect(overridden.startTime == start)
        #expect(overridden.durationSeconds == 45)
        #expect(overridden.rawTranscript == "z")
    }
}
