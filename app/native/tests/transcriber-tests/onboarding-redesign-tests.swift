// ───────────────────────────────────────────────────────────────
// MODULE: Onboarding Redesign Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import TranscriberCore
import Testing
@testable import TranscriberApp

@Suite("OnboardingRedesign")
struct OnboardingRedesignTests {
    private func snapshot(
        microphone: Bool = true,
        accessibility: Bool = true,
        inputMonitoring: Bool = true,
        systemAudio: Bool = true,
        screenRecording: Bool = true
    ) -> OnboardingPermissionSnapshot {
        OnboardingPermissionSnapshot(
            microphone: microphone,
            accessibility: accessibility,
            inputMonitoring: inputMonitoring,
            systemAudio: systemAudio,
            screenRecording: screenRecording
        )
    }

    // MARK: Welcome

    @Test("Welcome has the four approved cards with exact copy and selection")
    func welcomeCards() {
        let cards = OnboardingSetupState.welcomeCards
        #expect(cards.map(\.title) == ["Voice notes", "Dictation", "Meetings", "Everything"])
        #expect(cards.map(\.subtitle) == [
            "Record a thought in the app",
            "Speak into any text field",
            "Get transcripts and summaries",
            "Set up all three workflows",
        ])
        #expect(cards.map(\.icon) == [.waveform, .keyboard, .users, .squaresFour])
        let dictationAndMeetings = cards.map { $0.isSelected(for: .dictationAndMeetings) }
        #expect(dictationAndMeetings == [false, true, true, false])
        let everything = cards.map { $0.isSelected(for: .everything) }
        #expect(everything == [true, true, true, true])
        #expect(OnboardingSetupState.canContinueFromWelcome(name: "Avery"))
        #expect(!OnboardingSetupState.canContinueFromWelcome(name: "   "))
        #expect(!OnboardingSetupState.canContinueFromWelcome(name: ""))
    }

    @Test("Everything toggles all three choices and restores the prior selection")
    func welcomeEverythingToggle() {
        let prior = OnboardingFlow.UseCaseSelectionState(selectedUseCase: .dictationAndMeetings, selectionBeforeEverything: nil)
        let everything = OnboardingFlow.togglingEverything(in: prior)
        #expect(everything.selectedUseCase == .everything)
        #expect(OnboardingFlow.togglingEverything(in: everything).selectedUseCase == .dictationAndMeetings)
        let single = OnboardingFlow.toggling(.dictation, in: everything)
        #expect(single.selectedUseCase == .voiceNotesAndMeetings)
        #expect(single.selectionBeforeEverything == nil)
    }

    // MARK: Model

    @Test("Speech model shows the two approved compare cards")
    func modelCards() {
        let cards = OnboardingSetupState.modelCards(selected: .parakeetUnified)
        #expect(cards.count == 2)
        #expect(cards[0].name == "Parakeet Unified")
        #expect(cards[0].sizeLabel == "~565 MB")
        #expect(cards[0].features.map(\.text) == ["English", "Instant dictation"])
        #expect(cards[0].features.map(\.icon) == [.globe, .lightning])
        #expect(cards[0].badge == "Recommended")
        #expect(cards[0].footnote == nil)
        #expect(cards[0].isSelected)
        #expect(cards[1].name == "Parakeet v3")
        #expect(cards[1].sizeLabel == "~450 MB")
        #expect(cards[1].features.map(\.text) == ["25 languages", "Fast dictation"])
        #expect(cards[1].badge == nil)
        #expect(cards[1].footnote == "For multilingual meetings")
        #expect(!cards[1].isSelected)
        let v3 = OnboardingSetupState.modelCards(selected: .parakeetMultilingual)
        #expect(v3[0].isSelected == false && v3[1].isSelected)
        #expect(OnboardingSetupState.onboardingModels == [.parakeetUnified, .parakeetMultilingual])
    }

    private func downloadSnapshot(
        phase: ModelDownloadPhase = .downloading,
        completed: Int64 = 350_000_000,
        total: Int64? = 565_000_000,
        eta: Double? = 18,
        message: String? = nil
    ) -> ModelDownloadProgress {
        ModelDownloadProgress(
            modelID: BackendOption.parakeetUnified.model,
            phase: phase,
            currentFile: nil,
            completedBytes: completed,
            totalBytes: total,
            currentFileCompletedBytes: 0,
            currentFileTotalBytes: nil,
            bytesPerSecond: 15_000_000,
            estimatedSecondsRemaining: eta,
            retryCount: 0,
            completedFileCount: 0,
            totalFileCount: 0,
            message: message
        )
    }

    @Test("Download block formats the real snapshot as the board shows it")
    func downloadFormatting() {
        let presentation = OnboardingSetupState.downloadPresentation(
            modelName: "Parakeet Unified",
            snapshot: downloadSnapshot()
        )
        #expect(presentation.phase == .downloading)
        #expect(presentation.title == "Downloading Parakeet Unified")
        #expect(presentation.percentageText == "62%")
        #expect(presentation.byteProgressLine == "350 of 565 MB")
        #expect(presentation.timeLeftLine == "About 18 seconds left")
        #expect(presentation.detailLine == "The download will continue while you finish setup.")
        #expect(presentation.continueMessage == "The download will continue while you finish setup.")
        #expect(presentation.showsPauseControl)
        #expect(!presentation.isPaused)
        #expect(presentation.primaryActionTitle == nil)
        #expect(abs((presentation.fraction ?? 0) - 350.0 / 565.0) < 0.0001)
        #expect(OnboardingSetupState.byteLabel(350_000_000) == "350 MB")
        #expect(OnboardingSetupState.byteLabel(565_000_000) == "565 MB")
        #expect(OnboardingSetupState.byteLabel(1_500_000_000) == "1.5 GB")
        #expect(OnboardingSetupState.timeLeftLabel(1) == "About 1 second left")
        #expect(OnboardingSetupState.timeLeftLabel(18) == "About 18 seconds left")
        #expect(OnboardingSetupState.timeLeftLabel(120) == "About 2 minutes left")
        #expect(OnboardingSetupState.timeLeftLabel(.infinity) == nil)
    }

    @Test("Download block covers ready, paused, preparing, retry and fallback states")
    func downloadStates() {
        let ready = OnboardingSetupState.downloadPresentation(
            modelName: "Parakeet Unified",
            snapshot: nil,
            isReady: true
        )
        #expect(ready.phase == .ready)
        #expect(ready.title == "Parakeet Unified is ready")
        #expect(!ready.showsPauseControl)
        #expect(ready.continueMessage == nil)

        let paused = OnboardingSetupState.downloadPresentation(
            modelName: "Parakeet Unified",
            snapshot: downloadSnapshot(phase: .paused)
        )
        #expect(paused.phase == .paused)
        #expect(paused.title == "Download paused")
        #expect(paused.primaryActionTitle == "Resume")
        #expect(paused.detailLine == "Download paused")
        #expect(paused.continueMessage == nil)
        #expect(paused.isPaused)
        #expect(paused.percentageText == "62%")

        let pausedSetup = OnboardingSetupState.downloadPresentation(
            modelName: "Parakeet Unified",
            snapshot: nil,
            fallbackStatus: "Model setup paused",
            isPaused: true
        )
        #expect(pausedSetup.detailLine == "Model setup paused")
        #expect(pausedSetup.continueMessage == nil)

        let preparing = OnboardingSetupState.downloadPresentation(
            modelName: "Parakeet Unified",
            snapshot: downloadSnapshot(phase: .preparing, message: "Optimizing Parakeet Unified")
        )
        #expect(preparing.phase == .preparing)
        #expect(preparing.title == "Preparing Parakeet Unified")
        #expect(preparing.detailLine == "Optimizing Parakeet Unified")
        #expect(!preparing.showsPauseControl)

        let failed = OnboardingSetupState.downloadPresentation(
            modelName: "Parakeet Unified",
            snapshot: nil,
            error: "Download failed. Check your connection and retry."
        )
        #expect(failed.phase == .failed)
        #expect(failed.title == "Download failed")
        #expect(failed.primaryActionTitle == "Retry")
        #expect(failed.detailLine == "Download failed. Check your connection and retry.")

        let fallback = OnboardingSetupState.downloadPresentation(
            modelName: "Parakeet Unified",
            snapshot: nil,
            fallbackProgress: 0.5
        )
        #expect(fallback.phase == .downloading)
        #expect(fallback.percentageText == "50%")
        #expect(fallback.detailLine == "The download will continue while you finish setup.")
    }

    // MARK: Shortcut

    @Test("Shortcut capture leaves footer keys and Command-Q to AppKit")
    func shortcutEventConsumption() {
        var capture = HotkeyShortcutCaptureState(target: .dictation)
        for key: UInt16 in [49, 36, 48] {
            let down = capture.keyDown(keyCode: key, flags: [], isRepeat: false)
            let up = capture.keyUp(keyCode: key, flags: [])
            #expect(!down && !up)
        }
        capture.flagsChanged(keyCode: 55, flags: .command)
        let quitDown = capture.keyDown(keyCode: 12, flags: .command, isRepeat: false)
        let quitUp = capture.keyUp(keyCode: 12, flags: .command)
        capture.flagsChanged(keyCode: 55, flags: [])
        #expect(!quitDown && !quitUp)
        #expect(capture.completed == nil)

        let down = capture.keyDown(keyCode: 2, flags: .option, isRepeat: false)
        let repeated = capture.keyDown(keyCode: 2, flags: .option, isRepeat: true)
        let otherDown = capture.keyDown(keyCode: 3, flags: .option, isRepeat: false)
        let otherUp = capture.keyUp(keyCode: 3, flags: .option)
        let up = capture.keyUp(keyCode: 2, flags: [])
        #expect(down && repeated && up)
        #expect(!otherDown && !otherUp)
        #expect(capture.completed == .combination(modifiers: .option, keyCode: 2))
    }

    @Test("Shortcut preview caps match the board widths and content")
    func shortcutPreviewCaps() {
        let caps = OnboardingSetupState.shortcutCaps
        #expect(caps.map(\.kind) == [.commandLeft, .space, .commandRight, .option, .control])
        #expect(caps.map(\.width) == [76, 188, 76, 64, 60])
        #expect(caps.map(\.glyph) == ["⌘", "", "⌘", "⌥", "⌃"])
        #expect(caps.map(\.name) == ["command", "", "command", "option", "control"])
        #expect(OnboardingSetupState.supportedKeyChips == ["fn", "⌃ Control", "⌥ Option", "⇧ Shift", "⌘ Command"])
    }

    @Test("Keyboard preview fills the pressed cap and distinguishes left and right modifiers")
    func shortcutKeyMapping() {
        #expect(OnboardingSetupState.pressedCapIndex(for: 55) == 0)
        #expect(OnboardingSetupState.pressedCapIndex(for: 54) == 2)
        #expect(OnboardingSetupState.pressedCapIndex(for: 58) == 3)
        #expect(OnboardingSetupState.pressedCapIndex(for: 61) == 3)
        #expect(OnboardingSetupState.pressedCapIndex(for: 59) == 4)
        #expect(OnboardingSetupState.pressedCapIndex(for: 62) == 4)
        #expect(OnboardingSetupState.pressedCapIndex(for: 56) == nil)
        #expect(OnboardingSetupState.pressedCapIndex(for: 60) == nil)
        #expect(OnboardingSetupState.pressedCapIndex(for: 63) == nil)
        #expect(OnboardingSetupState.pressedCapIndex(for: nil) == nil)
        #expect(OnboardingSetupState.shortcutKeyName(for: 61) == "Right Option")
        #expect(OnboardingSetupState.shortcutKeyName(for: 58) == "Left Option")
        #expect(OnboardingSetupState.shortcutKeyName(for: 56) == "Left Shift")
        #expect(OnboardingSetupState.shortcutKeyName(for: 60) == "Right Shift")
        #expect(OnboardingSetupState.shortcutKeyName(for: 55) == "Left Cmd")
        #expect(OnboardingSetupState.shortcutKeyName(for: 54) == "Right Cmd")
        #expect(OnboardingSetupState.shortcutKeyName(for: 63) == "Fn")
        var preview = OnboardingShortcutPreviewState(pressedKeyCode: 61)
        #expect(preview.pressedCapIndex == 3)
        #expect(preview.pressedKeyName == "Right Option")
        preview.pressedKeyCode = 58
        #expect(preview.pressedCapIndex == 3)
        #expect(preview.pressedKeyName == "Left Option")
        #expect(OnboardingSetupState.shortcutCapLabel(for: .default) == "⌥ Right Option")
        #expect(OnboardingSetupState.shortcutCapLabel(for: HotkeyConfig(keyCode: 58, label: "Left Option")) == "⌥ Left Option")
        let chord = HotkeyConfig.combination(modifiers: [.control, .option], keyCode: 49)
        #expect(OnboardingSetupState.shortcutCapLabel(for: chord) == "⌃⌥Space")
        #expect(OnboardingSetupState.practiceSubtitle(for: .default) == "Hold Right Option and say a sentence. Release the key to finish.")
    }

    @Test("A held left modifier keeps its side and cap when a second key is pressed")
    func shortcutPreviewKeepsHeldLeftModifier() {
        let leftCommand = OnboardingSetupState.reconciledShortcutPreview(
            pressedKeyCodes: [55],
            previewKeyCode: 55,
            flags: .command
        )
        #expect(leftCommand.pressedKeyCodes == [55])
        #expect(leftCommand.previewKeyCode == 55)
        #expect(OnboardingSetupState.pressedCapIndex(for: leftCommand.previewKeyCode) == 0)
        #expect(OnboardingSetupState.shortcutKeyName(for: leftCommand.previewKeyCode) == "Left Cmd")

        let leftOption = OnboardingSetupState.reconciledShortcutPreview(
            pressedKeyCodes: [58],
            previewKeyCode: 58,
            flags: .option
        )
        #expect(leftOption.pressedKeyCodes == [58])
        #expect(leftOption.previewKeyCode == 58)
        #expect(OnboardingSetupState.pressedCapIndex(for: leftOption.previewKeyCode) == 3)
        #expect(OnboardingSetupState.shortcutKeyName(for: leftOption.previewKeyCode) == "Left Option")

        let leftShift = OnboardingSetupState.reconciledShortcutPreview(
            pressedKeyCodes: [56],
            previewKeyCode: 56,
            flags: .shift
        )
        #expect(leftShift.pressedKeyCodes == [56])
        #expect(leftShift.previewKeyCode == 56)
        #expect(OnboardingSetupState.pressedCapIndex(for: leftShift.previewKeyCode) == nil)
        #expect(OnboardingSetupState.shortcutKeyName(for: leftShift.previewKeyCode) == "Left Shift")
    }

    @Test("Reconciling the shortcut preview drops stale modifiers and never invents a right key")
    func shortcutPreviewReconciliation() {
        let stale = OnboardingSetupState.reconciledShortcutPreview(
            pressedKeyCodes: [55, 58],
            previewKeyCode: 58,
            flags: .command
        )
        #expect(stale.pressedKeyCodes == [55])
        #expect(stale.previewKeyCode == 55)

        let untrackedFlag = OnboardingSetupState.reconciledShortcutPreview(
            pressedKeyCodes: [55],
            previewKeyCode: 55,
            flags: [.command, .option]
        )
        #expect(untrackedFlag.pressedKeyCodes == [55])
        #expect(untrackedFlag.previewKeyCode == 55)

        let cleared = OnboardingSetupState.reconciledShortcutPreview(
            pressedKeyCodes: [55],
            previewKeyCode: 55,
            flags: []
        )
        #expect(cleared.pressedKeyCodes.isEmpty)
        #expect(cleared.previewKeyCode == nil)
    }

    // MARK: Permissions and Meetings

    @Test("Permission rows follow the real gate requirements for each use case")
    func permissionRowsPerUseCase() {
        let all = snapshot()
        let dictationAndMeetings = OnboardingSetupState.permissionRows(
            for: .dictationAndMeetings,
            useCoreAudioTap: true,
            snapshot: all
        )
        #expect(dictationAndMeetings.map(\.kind) == [.microphone, .accessibility, .systemAudio, .inputMonitoring])
        #expect(dictationAndMeetings[0].title == "Microphone")
        #expect(dictationAndMeetings[0].purpose == "Hear your voice for dictation and meetings.")
        #expect(dictationAndMeetings[1].title == "Accessibility")
        #expect(dictationAndMeetings[1].purpose == "Insert dictated text into other apps.")
        #expect(dictationAndMeetings[2].title == "System Audio")
        #expect(dictationAndMeetings[2].purpose == "Capture other speakers’ audio in calls.")
        #expect(dictationAndMeetings[3].title == "Input Monitoring")
        #expect(dictationAndMeetings.allSatisfy { $0.granted && $0.statusText == "Allowed" && $0.actionTitle == nil })

        let screenRecording = OnboardingSetupState.permissionRows(
            for: .dictationAndMeetings,
            useCoreAudioTap: false,
            snapshot: all
        )
        #expect(screenRecording.map(\.kind) == [.microphone, .accessibility, .screenRecording, .inputMonitoring])
        #expect(screenRecording[2].title == "Screen Recording")
        #expect(screenRecording[2].purpose == "Capture other speakers’ audio in calls.")

        let meetingsOnly = OnboardingSetupState.permissionRows(
            for: .meetings,
            useCoreAudioTap: true,
            snapshot: all
        )
        #expect(meetingsOnly.map(\.kind) == [.microphone, .systemAudio])
        let meetingsScreen = OnboardingSetupState.permissionRows(
            for: .meetings,
            useCoreAudioTap: false,
            snapshot: all
        )
        #expect(meetingsScreen.map(\.kind) == [.microphone, .screenRecording])
        let voiceNotes = OnboardingSetupState.permissionRows(
            for: .voiceNotes,
            useCoreAudioTap: true,
            snapshot: all
        )
        #expect(voiceNotes.map(\.kind) == [.microphone, .inputMonitoring])
        let dictation = OnboardingSetupState.permissionRows(
            for: .dictation,
            useCoreAudioTap: true,
            snapshot: all
        )
        #expect(dictation.map(\.kind) == [.microphone, .accessibility, .inputMonitoring])
    }

    @Test("Permission rows read Allowed, Off, Allow access and the waiting state")
    func permissionRowStates() {
        let missing = OnboardingSetupState.permissionRows(
            for: .dictationAndMeetings,
            useCoreAudioTap: false,
            snapshot: snapshot(microphone: true, accessibility: true, inputMonitoring: false,
                               systemAudio: false, screenRecording: false)
        )
        #expect(missing[2].statusText == "Off")
        #expect(missing[2].actionTitle == "Allow access")
        #expect(!missing[2].showsWaitingState)
        #expect(missing[3].statusText == "Off")
        #expect(missing[3].actionTitle == "Allow access")
        let waiting = OnboardingSetupState.permissionRows(
            for: .dictationAndMeetings,
            useCoreAudioTap: false,
            snapshot: snapshot(microphone: true, accessibility: true, inputMonitoring: false,
                               systemAudio: false, screenRecording: false),
            waitingKinds: [.screenRecording]
        )
        #expect(waiting[2].statusText == "Waiting for macOS")
        #expect(waiting[2].actionTitle == "Open Settings")
        #expect(waiting[2].showsWaitingState)
        let boardRows = [
            OnboardingSetupState.permissionRow(kind: .microphone, granted: true),
            OnboardingSetupState.permissionRow(kind: .accessibility, granted: true),
            OnboardingSetupState.permissionRow(kind: .screenRecording, granted: false),
        ]
        #expect(boardRows.map(\.statusText) == ["Allowed", "Allowed", "Off"])
        #expect(boardRows.map(\.actionTitle) == [nil, nil, "Allow access"])
    }

    @Test("Meeting setup offers Ask me and Manual and maps to the prompt preference")
    func meetingSetup() {
        #expect(OnboardingSetupState.meetingSetupOptions == [.askMe, .manual])
        #expect(OnboardingMeetingStartChoice.askMe.label == "Ask me")
        #expect(OnboardingMeetingStartChoice.manual.label == "Manual")
        #expect(OnboardingMeetingStartChoice.askMe.showsMeetingPrompt)
        #expect(!OnboardingMeetingStartChoice.manual.showsMeetingPrompt)
        #expect(OnboardingSetupState.meetingSetupTitle == "Meeting setup")
        #expect(OnboardingSetupState.meetingSetupRowTitle == "When a call starts")
        #expect(OnboardingSetupState.meetingSetupRowDetail == "Choose when to start taking notes.")
    }

    // MARK: Try it

    @Test("Practice covers idle, listening, processing, success, unavailable and error")
    func practiceStates() {
        let hotkey = HotkeyConfig.default
        let idle = OnboardingSetupState.practicePresentation(
            phase: .idle, elapsedSeconds: 0, provisionalTranscript: "", finalTranscript: "", hotkey: hotkey
        )
        #expect(idle.statusLabel == "Ready")
        #expect(idle.elapsedText == "00:00")
        #expect(!idle.showsHeld)
        #expect(!idle.waveformActive)
        #expect(!idle.canRetry && !idle.canSkip)

        let listening = OnboardingSetupState.practicePresentation(
            phase: .listening,
            elapsedSeconds: 4,
            provisionalTranscript: "Let’s move the Halvik design review to Friday",
            finalTranscript: "",
            hotkey: hotkey
        )
        #expect(listening.statusLabel == "Listening")
        #expect(listening.elapsedText == "00:04")
        #expect(listening.transcript == "Let’s move the Halvik design review to Friday")
        #expect(listening.heldKeyLabel == "⌥ Right Option")
        #expect(listening.showsHeld)
        #expect(listening.showsCancel)
        #expect(listening.waveformActive)
        #expect(listening.discardNotice == "This practice recording and transcript won’t be saved.")

        let processing = OnboardingSetupState.practicePresentation(
            phase: .processing, elapsedSeconds: 4, provisionalTranscript: "Draft", finalTranscript: "", hotkey: hotkey
        )
        #expect(processing.statusLabel == "Processing")
        #expect(!processing.waveformActive)
        #expect(processing.showsCancel)

        let success = OnboardingSetupState.practicePresentation(
            phase: .success("Let’s move the Halvik design review to Friday"),
            elapsedSeconds: 5,
            provisionalTranscript: "",
            finalTranscript: "",
            hotkey: hotkey
        )
        #expect(success.statusLabel == "Success")
        #expect(success.transcript == "Let’s move the Halvik design review to Friday")
        #expect(!success.showsHeld)

        let unavailable = OnboardingSetupState.practicePresentation(
            phase: .unavailable("No microphone is available."),
            elapsedSeconds: 0,
            provisionalTranscript: "",
            finalTranscript: "",
            hotkey: hotkey
        )
        #expect(unavailable.statusLabel == "Unavailable")
        #expect(unavailable.canRetry && unavailable.canSkip)
        #expect(unavailable.transcript == "No microphone is available.")

        let failure = OnboardingSetupState.practicePresentation(
            phase: .failure("No speech detected. Try again."),
            elapsedSeconds: 0,
            provisionalTranscript: "",
            finalTranscript: "",
            hotkey: hotkey
        )
        #expect(failure.statusLabel == "Error")
        #expect(failure.canRetry && failure.canSkip)
        #expect(OnboardingSetupState.formatElapsed(65) == "01:05")
        #expect(OnboardingSetupState.formatElapsed(0) == "00:00")
    }

    @Test("Waveform levels scale from the live microphone power and fixture heights")
    func waveformLevels() {
        #expect(OnboardingSetupState.normalizedPowerLevel(-160) == 0)
        #expect(OnboardingSetupState.normalizedPowerLevel(0) == 1)
        #expect(abs(OnboardingSetupState.normalizedPowerLevel(-30) - 0.5) < 0.0001)
        #expect(OnboardingSetupState.normalizedPowerLevel(.infinity) == 0)
        let levels = OnboardingSetupState.fixtureWaveformLevels()
        #expect(levels.count == OnboardingSetupState.fixtureWaveformHeights.count)
        #expect(levels.count == 98)
        #expect(levels.allSatisfy { $0 >= 0 && $0 <= 1 })
        #expect((levels.max() ?? 0) == 1)
    }

    // MARK: Finish

    @Test("Finish shows the trimmed name, quick reference rows per workflow and the model line")
    func finishRows() {
        #expect(OnboardingSetupState.finishTitle(name: "  Avery ") == "You’re ready, Avery")
        #expect(OnboardingSetupState.finishTitle(name: "   ") == "You’re ready")
        #expect(OnboardingSetupState.finishSubtitle == "Open Meetings to take notes, or switch to another app and start dictating.")
        #expect(OnboardingSetupState.modelReadyLine(for: .parakeetUnified) == "Parakeet Unified is ready on this Mac.")
        #expect(OnboardingSetupState.quickReferenceHeader == "Quick reference")
        #expect(OnboardingSetupState.quickReferenceTrailing == "Shortcuts")

        let both = OnboardingSetupState.quickReferenceRows(for: .dictationAndMeetings, hotkey: .default)
        #expect(both.map(\.kind) == [.dictate, .joinAndTranscribe, .askAboutMeeting, .openActions])
        #expect(both.map(\.title) == ["Dictate into any app", "Join and transcribe", "Ask about a meeting", "Open actions"])
        #expect(both.map(\.detail) == [
            "Hold to speak, then release to paste.",
            "Start your next scheduled meeting.",
            "Find answers in the transcript.",
            "See what you can do on the current page.",
        ])
        #expect(both.map(\.hint) == ["Hold", nil, nil, nil])
        #expect(both.map(\.capLabel) == ["⌥ Right Option", "⌘ T", "⌘ J", "⌘ K"])
        #expect(both.map(\.icon) == ["keyboard", "person.2", "text.bubble", "ellipsis"])
        #expect(both[0].shortcut == nil)
        #expect(both[1].shortcut == MeetingsBottomEdge.todayShortcut)
        #expect(both[2].shortcut == MeetingsBottomEdge.askShortcut)
        #expect(both[3].shortcut == MeetingsBottomEdge.actionsShortcut)

        let dictationOnly = OnboardingSetupState.quickReferenceRows(for: .dictation, hotkey: .default)
        #expect(dictationOnly.map(\.kind) == [.dictate])
        let meetingsOnly = OnboardingSetupState.quickReferenceRows(for: .meetings, hotkey: .default)
        #expect(meetingsOnly.map(\.kind) == [.joinAndTranscribe, .askAboutMeeting, .openActions])
        let voiceNotes = OnboardingSetupState.quickReferenceRows(for: .voiceNotes, hotkey: HotkeyConfig(keyCode: 58, label: "Left Option"))
        #expect(voiceNotes.map(\.kind) == [.dictate])
        #expect(voiceNotes.first?.capLabel == "⌥ Left Option")

        let choice = HotkeyConfig.combination(modifiers: [.control, .option], keyCode: 49)
        let chord = OnboardingSetupState.quickReferenceRows(for: .dictationAndMeetings, hotkey: choice)
        #expect(chord.first?.capLabel == "⌃⌥Space")
    }

    @Test("Finish claims the model is ready only when it is")
    func finishModelRowClaimsReadyOnlyWhenReady() {
        let downloading = OnboardingSetupState.downloadPresentation(modelName: "Parakeet Unified", snapshot: nil, fallbackProgress: 0.5)
        #expect(OnboardingFinishModelRow.row(isModelReady: false, presentation: downloading)
            == .pending(title: "Downloading Parakeet Unified",
                        detail: "The download will continue while you finish setup.",
                        showsFailure: false))
        let ready = OnboardingSetupState.downloadPresentation(modelName: "Parakeet Unified", snapshot: nil, isReady: true)
        #expect(OnboardingFinishModelRow.row(isModelReady: true, presentation: ready) == .ready)
        let readySnapshot = OnboardingSetupState.downloadPresentation(
            modelName: "Parakeet Unified",
            snapshot: downloadSnapshot(phase: .ready)
        )
        #expect(readySnapshot.phase == .ready)
        #expect(OnboardingFinishModelRow.row(isModelReady: false, presentation: readySnapshot) == .ready)
        let failed = OnboardingSetupState.downloadPresentation(modelName: "Parakeet Unified", snapshot: nil, error: "No connection.")
        #expect(OnboardingFinishModelRow.row(isModelReady: false, presentation: failed)
            == .pending(title: "Download failed", detail: "No connection.", showsFailure: true))
        let paused = OnboardingSetupState.downloadPresentation(modelName: "Parakeet Unified", snapshot: nil, isPaused: true)
        #expect(OnboardingFinishModelRow.row(isModelReady: false, presentation: paused)
            == .pending(title: "Download paused", detail: "Download paused", showsFailure: false))
    }

    // MARK: Metrics

    @Test("Window, rail, content and footer metrics match the approved boards")
    func windowAndRailMetrics() {
        #expect(OnboardingWindowController.baseContentSize == CGSize(width: 800, height: 560))
        #expect(TranscriberSetupStepsLogic.railWidth == 195)
        #expect(TranscriberSetupStepsLogic.railHairlineWidth == 1)
        #expect(TranscriberSetupStepsLogic.railWidth + TranscriberSetupStepsLogic.railHairlineWidth == 196)
        #expect(TranscriberTheme.setupContentWidth == 604)
        #expect(TranscriberTheme.setupContentWidth - 2 * TranscriberTheme.spacing32 == 540)
        #expect(TranscriberTheme.spacing32 == 32)
        #expect(TranscriberTheme.setupContentTopPadding == 40)
        #expect(TranscriberActionBar.SetupMetrics.barHeight == 71)
        #expect(TranscriberPaneHeaderSetupMetrics.titleSize == 24)
        #expect(TranscriberPaneHeaderSetupMetrics.subtitleSize == 14)
        #expect(TranscriberFieldStyle.SetupMetrics.fieldHeight == 36)
        #expect(TranscriberFieldStyle.SetupMetrics.leadingSymbolSize == 18)
        #expect(TranscriberListMetrics.setupControlRowHeight == 68)
    }
}
