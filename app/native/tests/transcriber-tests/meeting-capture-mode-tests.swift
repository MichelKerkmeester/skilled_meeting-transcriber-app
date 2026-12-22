// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Capture Mode Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import TranscriberCore
import Testing
@testable import TranscriberApp

@Suite("MeetingCaptureMode")
struct MeetingCaptureModeTests {

    @Test("an event with a meeting link records the call")
    func linkDefaultsToCall() {
        #expect(MeetingCaptureMode.defaultForEvent(hasMeetingLink: true) == .call)
    }

    @Test("an event without a meeting link records the room")
    func noLinkDefaultsToInPerson() {
        #expect(MeetingCaptureMode.defaultForEvent(hasMeetingLink: false) == .inPerson)
    }

    @Test("automatic follows the link rule for every event kind")
    func automaticFollowsTheLink() {
        #expect(MeetingCaptureModeDefault.automatic.resolve(hasMeetingLink: true) == .call)
        #expect(MeetingCaptureModeDefault.automatic.resolve(hasMeetingLink: false) == .inPerson)
    }

    @Test("a configured mode overrides the link rule in both directions")
    func configuredModeOverridesTheLink() {
        #expect(MeetingCaptureModeDefault.call.resolve(hasMeetingLink: false) == .call)
        #expect(MeetingCaptureModeDefault.inPerson.resolve(hasMeetingLink: true) == .inPerson)
    }

    @Test("only the call opens the system tap")
    func onlyTheCallOpensTheTap() {
        #expect(MeetingCaptureMode.call.usesSystemAudio)
        #expect(!MeetingCaptureMode.inPerson.usesSystemAudio)
    }

    @Test("a stored value reads back, and unknown text reads as no mode")
    func storedValuesRoundTrip() {
        #expect(MeetingCaptureMode.stored("call") == .call)
        #expect(MeetingCaptureMode.stored("in_person") == .inPerson)
        #expect(MeetingCaptureMode.stored(nil) == nil)
        #expect(MeetingCaptureMode.stored("room") == nil)
    }

    @Test("a manual recording keeps the pre-setting call capture")
    func manualStartRecordsTheCall() {
        #expect(MeetingCaptureMode.manualStart == .call)
        #expect(MeetingCaptureMode.manualStart.usesSystemAudio)
    }

    @Test("In person capture defaults mic diarization on while the stored global setting stays unchanged")
    func inPersonDefaultsMicDiarizationOn() {
        let storedOff = AppConfig()
        #expect(!storedOff.diarizeMicrophoneAudio)
        let resolution = MeetingMicDiarizationResolution.resolve(
            storedToggle: storedOff.diarizeMicrophoneAudio,
            captureMode: MeetingCaptureMode.inPerson
        )
        #expect(resolution.captureMode == .inPerson)
        #expect(resolution.diarizeMicrophone)
        #expect(resolution.appliedInPersonDefault)
        #expect(!resolution.storedSetting)
        #expect(!storedOff.diarizeMicrophoneAudio)

        let call = MeetingMicDiarizationResolution.resolve(storedToggle: false, captureMode: .call)
        #expect(!call.diarizeMicrophone)
        #expect(!call.appliedInPersonDefault)

        let enabled = MeetingMicDiarizationResolution.resolve(storedToggle: true, captureMode: .inPerson)
        #expect(enabled.diarizeMicrophone)
        #expect(!enabled.appliedInPersonDefault)
    }
}

@Suite("MeetingCaptureModeTrace")
struct MeetingCaptureModeTraceTests {

    @Test("a meeting that never switches stores no ledger")
    func unswitchedMeetingHasNoLedger() {
        var trace = MeetingCaptureModeTrace(mode: .call)
        trace.start()
        trace.finish(at: 120)
        #expect(trace.storedSegments == [MeetingCaptureModeSegment(mode: .call, start: 0, end: 120)])
        #expect(trace.jsonString == nil)
    }

    @Test("the mode in force follows each switch")
    func modeFollowsSwitches() {
        var trace = MeetingCaptureModeTrace(mode: .call)
        trace.start()
        #expect(trace.mode == .call)
        let switchedToInPerson = trace.switchTo(.inPerson, at: 30)
        #expect(switchedToInPerson)
        #expect(trace.mode == .inPerson)
        let switchedToCall = trace.switchTo(.call, at: 90)
        #expect(switchedToCall)
        #expect(trace.mode == .call)
    }

    @Test("both halves of a switched meeting are kept, in order")
    func switchKeepsBothHalves() {
        var trace = MeetingCaptureModeTrace(mode: .call)
        trace.start()
        trace.switchTo(.inPerson, at: 30)
        trace.switchTo(.call, at: 90)
        trace.finish(at: 120)
        #expect(trace.storedSegments == [
            MeetingCaptureModeSegment(mode: .call, start: 0, end: 30),
            MeetingCaptureModeSegment(mode: .inPerson, start: 30, end: 90),
            MeetingCaptureModeSegment(mode: .call, start: 90, end: 120),
        ])
    }

    @Test("switching to the mode already in force changes nothing")
    func sameModeSwitchIsIgnored() {
        var trace = MeetingCaptureModeTrace(mode: .call)
        trace.start()
        let switched = trace.switchTo(.call, at: 10)
        #expect(!switched)
        #expect(trace.storedSegments.isEmpty)
    }

    @Test("a switch before the recording starts cannot open a segment")
    func switchBeforeStartIsRefused() {
        var trace = MeetingCaptureModeTrace(mode: .call)
        let switched = trace.switchTo(.inPerson, at: 0)
        #expect(!switched)
        #expect(trace.mode == .call)
    }

    @Test("a repeated start keeps the first clock position")
    func repeatedStartIsIgnored() {
        var trace = MeetingCaptureModeTrace(mode: .call)
        trace.start()
        trace.start(at: 40)
        trace.finish(at: 60)
        #expect(trace.storedSegments.first?.start == 0)
    }

    @Test("a switch whose clock runs backwards lands on the previous boundary")
    func backwardsClockKeepsTheLedgerOrdered() {
        var trace = MeetingCaptureModeTrace(mode: .call)
        trace.start()
        trace.switchTo(.inPerson, at: 30)
        trace.switchTo(.call, at: 10)
        #expect(trace.storedSegments == [MeetingCaptureModeSegment(mode: .call, start: 0, end: 30)])
        #expect(trace.mode == .call)
    }

    @Test("finishing twice keeps one final segment")
    func finishIsIdempotent() {
        var trace = MeetingCaptureModeTrace(mode: .call)
        trace.start()
        trace.finish(at: 60)
        trace.finish(at: 90)
        #expect(trace.storedSegments == [MeetingCaptureModeSegment(mode: .call, start: 0, end: 60)])
    }

    @Test("the stored ledger merges neighbours in the same mode and drops empty ones")
    func storedSegmentsAreTidy() {
        var trace = MeetingCaptureModeTrace(mode: .call)
        trace.start()
        trace.switchTo(.inPerson, at: 20)
        trace.switchTo(.call, at: 20)
        trace.finish(at: 40)
        #expect(trace.storedSegments == [MeetingCaptureModeSegment(mode: .call, start: 0, end: 40)])
    }

    @Test("a switched meeting stores a ledger that decodes back")
    func ledgerEncodesAndDecodes() throws {
        var trace = MeetingCaptureModeTrace(mode: .call)
        trace.start()
        trace.switchTo(.inPerson, at: 30)
        trace.finish(at: 60)
        let json = try #require(trace.jsonString)
        #expect(MeetingCaptureModeTrace.decode(json) == [
            MeetingCaptureModeSegment(mode: .call, start: 0, end: 30),
            MeetingCaptureModeSegment(mode: .inPerson, start: 30, end: 60),
        ])
        #expect(MeetingCaptureModeTrace.decode(nil).isEmpty)
        #expect(MeetingCaptureModeTrace.decode("not json").isEmpty)
    }

    @Test("call audio after an in-person stretch returns to its place on the meeting clock")
    func systemTrackMapsBackToTheMeetingClock() {
        var trace = MeetingCaptureModeTrace(mode: .call)
        trace.start()
        trace.switchTo(.inPerson, at: 60)
        trace.switchTo(.call, at: 120)
        trace.finish(at: 180)
        // The file holds the first minute, then the second call minute: no room for the middle one.
        #expect(trace.meetingTime(forSystemTrack: 0) == 0)
        #expect(trace.meetingTime(forSystemTrack: 55) == 55)
        #expect(trace.meetingTime(forSystemTrack: 60) == 120)
        #expect(trace.meetingTime(forSystemTrack: 65) == 125)
    }

    @Test("a meeting that started in person maps its first call audio to the switch")
    func lateTapStartsAtTheSwitch() {
        var trace = MeetingCaptureModeTrace(mode: .inPerson)
        trace.start()
        trace.switchTo(.call, at: 40)
        trace.finish(at: 100)
        #expect(trace.meetingTime(forSystemTrack: 0) == 40)
        #expect(trace.meetingTime(forSystemTrack: 10) == 50)
    }

    @Test("an unswitched meeting leaves system times where they are")
    func unswitchedMappingIsIdentity() {
        var trace = MeetingCaptureModeTrace(mode: .call)
        trace.start()
        trace.finish(at: 100)
        #expect(trace.meetingTime(forSystemTrack: 42) == 42)
    }
}

@Suite("MeetingCaptureModeChoices")
struct MeetingCaptureModeChoicesTests {

    @Test("a choice is remembered for its own event only")
    func choiceIsPerEvent() {
        var choices = MeetingCaptureModeChoices()
        choices.set(.inPerson, forEventID: "event-a")
        #expect(choices.mode(forEventID: "event-a") == .inPerson)
        #expect(choices.mode(forEventID: "event-b") == nil)
        #expect(choices.mode(forEventID: nil) == nil)
    }

    @Test("starting the meeting takes the choice away")
    func consumeRemovesTheChoice() {
        var choices = MeetingCaptureModeChoices()
        choices.set(.inPerson, forEventID: "event-a")
        let consumed = choices.consume(forEventID: "event-a")
        #expect(consumed == .inPerson)
        #expect(choices.mode(forEventID: "event-a") == nil)
        let consumedAgain = choices.consume(forEventID: "event-a")
        #expect(consumedAgain == nil)
    }

    @Test("clearing a choice falls back to the default")
    func clearingFallsBackToTheDefault() {
        var choices = MeetingCaptureModeChoices()
        choices.set(.inPerson, forEventID: "event-a")
        choices.set(nil, forEventID: "event-a")
        #expect(choices.resolved(forEventID: "event-a", hasMeetingLink: true, fallback: .automatic) == .call)
    }

    @Test("the resolved mode prefers the choice, then the link rule")
    func resolutionPrefersTheChoice() {
        var choices = MeetingCaptureModeChoices()
        #expect(choices.resolved(forEventID: "event-a", hasMeetingLink: true, fallback: .automatic) == .call)
        #expect(choices.resolved(forEventID: "event-b", hasMeetingLink: false, fallback: .automatic) == .inPerson)
        #expect(choices.resolved(forEventID: "event-b", hasMeetingLink: false, fallback: .call) == .call)
        choices.set(.inPerson, forEventID: "event-a")
        #expect(choices.resolved(forEventID: "event-a", hasMeetingLink: true, fallback: .automatic) == .inPerson)
    }

    @Test("a recording with no event keeps the manual start mode")
    func manualRecordingIgnoresTheEventRule() {
        let choices = MeetingCaptureModeChoices()
        #expect(choices.resolved(forEventID: nil, hasMeetingLink: false, fallback: .inPerson) == .call)
    }
}
