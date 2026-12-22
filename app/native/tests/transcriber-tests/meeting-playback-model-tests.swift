// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Playback Model Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Testing
@testable import TranscriberApp

@Suite("Meeting playback")
@MainActor
struct MeetingPlaybackModelTests {
    @Test("skip clamps to the recording bounds")
    func skipClampsToRecordingBounds() {
        #expect(MeetingPlaybackModel.skipTarget(current: 10, delta: -15, duration: 100) == 0)
        #expect(MeetingPlaybackModel.skipTarget(current: 50, delta: 15, duration: 100) == 65)
        #expect(MeetingPlaybackModel.skipTarget(current: 95, delta: 15, duration: 100) == 100)
        // A recording that has not reported its length yet cannot move anywhere.
        #expect(MeetingPlaybackModel.skipTarget(current: 50, delta: 15, duration: 0) == 0)
    }

    @Test("rates stay in the offered order and label without trailing zeros")
    func ratesAndLabels() {
        #expect(MeetingPlaybackModel.rates == [1, 1.25, 1.5, 2])
        #expect(MeetingPlaybackModel.rateLabel(1) == "1×")
        #expect(MeetingPlaybackModel.rateLabel(1.25) == "1.25×")
        #expect(MeetingPlaybackModel.rateLabel(1.5) == "1.5×")
        #expect(MeetingPlaybackModel.rateLabel(2) == "2×")
    }

    @Test("space belongs to text views and toggles playback everywhere else")
    func spaceOwnershipFollowsFirstResponder() {
        // A text view is what AppKit puts behind the caret, including the field editor of
        // every text field, so space there must type rather than toggle.
        #expect(MeetingPlaybackModel.spaceTogglesPlayback(firstResponder: NSTextView()) == false)
        #expect(MeetingPlaybackModel.spaceTogglesPlayback(firstResponder: nil))
        #expect(MeetingPlaybackModel.spaceTogglesPlayback(firstResponder: NSView()))
    }

    @Test("an unloaded model ignores transport calls")
    func unloadedModelIgnoresTransportCalls() {
        let model = MeetingPlaybackModel()
        #expect(model.rate == 1)
        #expect(model.isLoaded == false)

        model.toggle()
        model.skip(by: 15)
        model.setRate(1.5)
        model.tick()
        model.seek(toFraction: 0.5)
        model.seek(toTime: 10)

        #expect(model.isPlaying == false)
        #expect(model.currentTime == 0)
        #expect(model.duration == 0)
        #expect(model.isLoaded == false)
    }

    @Test("The player row splits played from unplayed bars at the playhead and keeps the pointer inside the waveform")
    func playerRowLayout() {
        #expect(MeetingPlayerLayout.isPlayed(barX: 40, width: 100, progress: 0.4))
        #expect(!MeetingPlayerLayout.isPlayed(barX: 41, width: 100, progress: 0.4))
        #expect(!MeetingPlayerLayout.isPlayed(barX: 0, width: 0, progress: 1))
        #expect(MeetingPlayerLayout.fraction(x: 50, width: 200) == 0.25)
        #expect(MeetingPlayerLayout.fraction(x: -10, width: 200) == 0)
        #expect(MeetingPlayerLayout.fraction(x: 400, width: 200) == 1)
        #expect(MeetingPlayerLayout.formatTime(12) == "0:12")
        #expect(MeetingPlayerLayout.formatTime(3_725) == "1:02:05")
        #expect(MeetingPlayerLayout.formatTime(.nan) == "0:00")
    }

    @Test("The player's colors hold: unplayed bars 3:1 on the well, neutral played bars apart from them, a legible play glyph")
    func playerRowContrast() {
        let well = TranscriberTheme.backgroundRaisedHex
        let unplayed = TranscriberContrast.composite(0xFFFFFF, opacity: MeetingPlayerLayout.unplayedOpacity, over: well)
        let preview = TranscriberContrast.composite(0xFFFFFF, opacity: MeetingPlayerLayout.previewOpacity, over: well)
        #expect(TranscriberContrast.ratio(unplayed, well) >= 3)
        // The player carries no hue: played bars, playhead and play button are the primary Mist.
        #expect(MeetingPlayerLayout.playedInkHex == TranscriberTheme.defaultAccentHex)
        #expect(MeetingPlayerLayout.playedInkHex != TranscriberTheme.infoHex)
        #expect(MeetingPlayerLayout.playGlyphInkHex == TranscriberTheme.onAccentHex)
        // The played bars stand apart from the unplayed and the previewed ones by luminance alone.
        #expect(TranscriberContrast.ratio(MeetingPlayerLayout.playedInkHex, unplayed) >= 3)
        #expect(TranscriberContrast.ratio(MeetingPlayerLayout.playedInkHex, preview) >= 2)
        #expect(TranscriberContrast.ratio(preview, unplayed) > 1)
        #expect(TranscriberContrast.ratio(MeetingPlayerLayout.playedInkHex, well) >= 3)
        // The Iron glyph reads on the Mist play button, at rest and shaded.
        #expect(TranscriberContrast.ratio(MeetingPlayerLayout.playGlyphInkHex, MeetingPlayerLayout.playedInkHex) >= 4.5)
    }
}
