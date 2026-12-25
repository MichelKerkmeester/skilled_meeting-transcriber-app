// ───────────────────────────────────────────────────────────────
// MODULE: Recording State Shots
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The pictures of the states of a running recording in the window, for the screenshot reference. Every
// name, title and address in them is invented.
import SwiftUI
import TranscriberCore
@testable import TranscriberApp

@MainActor
enum RecordingStateShots {
    typealias Shot = ScreenshotReferenceRenderTests.Shot

    static func screens() -> [Shot] {
        [
            Shot(name: "07-meeting-recording-scrolled-back",
                 state: "The live transcript after the reader scrolled up in a long meeting: the newest lines stand below the pane and the header offers Resume following where Following live stands",
                 size: NSSize(width: 1_225, height: 790), prepare: { fixture in
                     fixture.controller.meetingScreenRecording.items = []
                     fixture.controller.meetingScreenRecording.recordingMeetingID = nil
                     fixture.startRecording()
                     fixture.meetingRecordingElapsedText = "21:09"
                     longTranscript(fixture)
                 }, view: { fixture in
                     AnyView(fixture.dashboard
                        .environment(\.meetingRecordingRenderLevels, TranscriberRecordingBarLogic.sampleSpeech)
                        .environment(\.meetingRecordingRenderPane, .transcriptOnly)
                        .environment(\.liveTranscriptRenderScrolledBack, true))
                 }),
        ]
    }

    /// Thirty turns of two voices and one still being spoken, more than any window shows at once.
    private static func longTranscript(_ fixture: Fixture) {
        guard let meeting = fixture.meeting(fixture.recordingMeetingID),
              let start = MeetingBrowserLogic.parseDate(meeting.startTime) else { return }
        let clock = DateFormatter()
        clock.locale = Locale(identifier: "en_US_POSIX")
        clock.dateFormat = "HH:mm:ss"
        fixture.appState.liveMeetingTranscript = (0..<30).map { index in
            let stamp = clock.string(from: start.addingTimeInterval(Double(index) * 9))
            return "[\(stamp)] " + (index % 2 == 0 ? "You: We keep the old exporter until the move is done."
                                                   : "Others: Then the partners can compare both files on Friday.")
        }.joined(separator: "\n")
        fixture.appState.liveMeetingPartialOthers = "And the release note goes out once both exports match"
    }

    static func components() -> [Shot] {
        [
            Shot(name: "recording-bar-narrow", state: "The recording bar heard, silent and paused at 620 points, then at 520 points and on two lines at 460, heard and silent: the wave stays at its floor or above while gaps close, then words go in order, and on two lines it stands between Pause and Stop", fitWidth: 620) { _ in
                AnyView(VStack(alignment: .leading, spacing: rem(8)) {
                    bar(levels: TranscriberRecordingBarLogic.sampleSpeech)
                    bar(levels: Array(repeating: 0, count: 120))
                    bar(levels: TranscriberRecordingBarLogic.sampleSpeech, isPaused: true)
                    bar(levels: TranscriberRecordingBarLogic.sampleSpeech).frame(width: rem(520))
                    bar(levels: TranscriberRecordingBarLogic.sampleSpeech).frame(width: rem(460))
                    bar(levels: Array(repeating: 0, count: 120)).frame(width: rem(460))
                }
                .background(TranscriberTheme.backgroundBase))
            },
            Shot(name: "transcript-first-line", state: "Saved turns with a one line and a two line name, and a live turn still being spoken whose words wrap", fitWidth: 520) { _ in
                AnyView(VStack(alignment: .leading, spacing: 0) {
                    TranscriberTranscriptTurn(time: "00:05", speaker: "Avery Quinn", text: "The list goes out this afternoon.")
                    TranscriberTranscriptTurn(time: "1:02:03", speaker: "Jordan Alexander Vale of the second team",
                                              text: "Then the notes follow, and the open points stay with the two of us until Friday.")
                    TranscriberTranscriptTurn(time: "24:18", speaker: "Others",
                                              text: "And while that runs we can look at the second list, which is longer than the first one by far",
                                              layout: .live, isPartial: true)
                        .padding(rem(12))
                }
                // The shared dark ground, so the picture reads as this node's other pictures do.
                .background(TranscriberTheme.backgroundBase))
            },
            Shot(name: "floating-transcript-running-time", state: "Floating live transcript with a turn still being spoken at the recorded time 24:18 beside its speaker", fitWidth: 400, view: { _ in
                AnyView(runningTranscript.padding(20).background(TranscriberTheme.backgroundBase))
            }, canvas: .actualSize),
            Shot(name: "meeting-screen-recording-row", state: "Pause screen and Stop screen at the recording bar compact size, with the hit area of a regular control, under the bar they belong to", fitWidth: 620, prepare: { fixture in
                fixture.controller.meetingScreenRecording.recordingMeetingID = 1
                fixture.controller.meetingScreenRecording.sourceName = "Built-in display"
            }, view: { fixture in
                AnyView(VStack(alignment: .leading, spacing: rem(8)) {
                    bar(levels: TranscriberRecordingBarLogic.sampleSpeech)
                    MeetingScreenRecordingRow(meetingID: 1, controller: fixture.controller, appState: fixture.appState)
                }
                .background(TranscriberTheme.backgroundBase))
            }),
        ]
    }

    /// The recorded time stands still from the pause on, so every run draws the same time.
    private static var runningTranscript: some View {
        let start = SampleLibrary.base
        var recorded = MeetingRecordedTime(startedAt: start)
        recorded.setPaused(true, at: start.addingTimeInterval(1_458))
        let model = FloatingMeetingTranscriptModel()
        model.isPresented = true
        model.captureMode = MeetingCaptureModePresentation(mode: .call)
        model.timeline = { LiveTranscriptTimeline(meetingStart: start, recorded: recorded) }
        model.update(transcript: "", partialYou: "", partialOthers: "And the release note goes out")
        return FloatingMeetingTranscriptPanelView(model: model, usesNotchBackground: false, onHoverChanged: { _ in },
                                                  onOpenNotes: {}, onDismiss: {}, onTogglePause: {},
                                                  onSetCaptureMode: { _ in })
    }

    private static func bar(levels: [CGFloat], isPaused: Bool = false) -> some View {
        let symbol = MeetingCaptureModeControl.symbol(for: .call)
        let mode = TranscriberAction(id: "mode", title: "Live meeting", symbol: symbol) {}
        return TranscriberRecordingBar(elapsed: "24:18", isPaused: isPaused, captureMode: "Live meeting",
                                captureSymbol: symbol,
                                captureSections: [TranscriberActionSection(id: "mode", actions: [mode])],
                                onMark: {}, onTogglePause: {}, onStop: {})
            .environment(\.meetingRecordingRenderLevels, levels)
    }
}
