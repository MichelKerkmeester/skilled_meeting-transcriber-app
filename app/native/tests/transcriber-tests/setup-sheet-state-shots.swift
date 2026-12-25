// ───────────────────────────────────────────────────────────────
// MODULE: Setup Sheet State Shots
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The pictures of the states of first run, the sheets and the stop dialogs, for the screenshot reference. Every
// name, title and address in them is invented.
import AppKit
import Foundation
import ScreenCaptureKit
import SwiftUI
import Testing
@testable import TranscriberCore
@testable import TranscriberApp

@MainActor
enum SetupSheetStateShots {
    typealias Shot = ScreenshotReferenceRenderTests.Shot

    static func screens() -> [Shot] {
        let others: [Shot] = [
            sheet("60c-discard-notes-kept",
                  "Stop and discard with the box on and the focus ring on Cancel: both lines say what stays and what is still deleted",
                  prepare: keyboardModality) {
                AnyView(discardCard(title: "Planning walk through", keepsNotes: true))
            },
            sheet("60e-discard-long-name",
                  "Stop and discard at 488 wide with the focus ring on Cancel and a meeting name long enough for two lines and a trailing ellipsis",
                  prepare: keyboardModality) {
                AnyView(discardCard(
                    title: "Quarterly planning walk through for the harbour lantern project and every remaining path still open after the Friday review for the regional team and their partners across the harbour",
                    keepsNotes: false, width: rem(488)))
            },
            invitation("61-tour-invitation",
                       "Feature tour invitation over the real Meetings window at 1225 by 800: the 380 point card, Skip bordered and Take the tour filled",
                       size: NSSize(width: 1225, height: 800)),
            invitation("61-tour-invitation-740",
                       "Feature tour invitation over the real Meetings window at 740 by 900",
                       size: NSSize(width: 740, height: 900)),
            sheet("63-split-recording",
                  "Split recording: three preview rows above the shared sheet footer with Split into 2 filled") {
                AnyView(MeetingSplitConfirmationView(plan: splitPlan, onCancel: {}, onConfirm: { false }))
            },
            sheet("64-screen-sources-empty",
                  "Choose what to record without windows: the empty state, the zoomed box and Record screen resting",
                  size: NSSize(width: 700, height: 540)) {
                AnyView(MeetingScreenSourcePicker(sources: [], complete: { _, _ in }))
            },
            sheet("64b-screen-sources-windows",
                  "Choose what to record with invented windows in the grid, one with a long title, none chosen",
                  size: NSSize(width: 700, height: 540)) {
                windowPicker()
            }
            .overSizedWindow { fixture, size in overMainWindow(fixture, size, sheet: windowPicker()) },
            sheet("64c-screen-sources-preview-unavailable",
                  "Choose what to record where one window has no preview, beside windows that have one",
                  size: NSSize(width: 700, height: 540)) {
                windowPicker(unavailable: [1])
            }
            .overSizedWindow { fixture, size in overMainWindow(fixture, size, sheet: windowPicker(unavailable: [1])) },
        ]
        return setup() + sheets() + sheetStates() + review() + others
    }

    static func components() -> [Shot] { [] }

    // MARK: - Setup window
    private static func onboarding(_ name: String, _ step: Int, _ state: String, size: NSSize = NSSize(width: 800, height: 560),
                                   canvas: ShotCanvas = .sheet, _ edit: (inout OnboardingRenderFixture) -> Void = { _ in }) -> Shot {
        var render = OnboardingRenderFixture()
        edit(&render)
        return Shot(name: name, state: state, size: size, prepare: { _ in
            TranscriberFocusModality.shared.setInput(.pointer)
        }, view: { fixture in
            AnyView(OnboardingView(controller: fixture.controller, appState: fixture.appState, initialStep: step,
                                   initialUserName: render.userName, initialUseCase: render.useCase, fixture: render))
        }, canvas: canvas)
    }

    private static func drawn(_ shot: Shot, under edit: (inout ShotTerms) -> Void) -> Shot {
        var shot = shot
        edit(&shot.terms)
        return shot
    }

    /// The same picture with more of the library set up before it draws.
    private static func seeded(_ shot: Shot, _ more: @escaping (Fixture) -> Void) -> Shot {
        var shot = shot
        let base = shot.prepare
        shot.prepare = { fixture in
            base(fixture)
            more(fixture)
        }
        return shot
    }

    private static func download(_ message: String? = nil) -> ModelDownloadProgress {
        ModelDownloadProgress(
            modelID: BackendOption.parakeetUnified.model, phase: .downloading, currentFile: nil,
            completedBytes: 350_000_000, totalBytes: 565_000_000, currentFileCompletedBytes: 0, currentFileTotalBytes: nil,
            bytesPerSecond: 15_000_000, estimatedSecondsRemaining: 18, retryCount: 0, completedFileCount: 0, totalFileCount: 0,
            message: message)
    }

    private static func setup() -> [Shot] {
        let access = OnboardingFlow.permissionsStep
        let practice = OnboardingFlow.dictationTestStep
        let finish = OnboardingFlow.finishStep
        let key = OnboardingFlow.Step.hotkey.rawValue
        func practising(_ phase: OnboardingPracticePhase) -> (inout OnboardingRenderFixture) -> Void {
            { $0.practicePhase = phase }
        }
        return [
            onboarding("36b-onboarding-dictation-only", OnboardingFlow.Step.welcome.rawValue, "Welcome with Dictation chosen alone") { $0.useCase = .dictation },
            // The canvas grows with the zoom, so the large window draws whole and zoomed at 150
            // instead of showing only what the small window holds.
            onboarding("36-onboarding-welcome-1200", OnboardingFlow.Step.welcome.rawValue, "Welcome in the large setup window", size: NSSize(width: 1200, height: 840), canvas: .window)
                .growingCanvas(),
            onboarding("37b-onboarding-model-cannot-run", OnboardingFlow.modelStep, "A model this Mac cannot run, with its reason in two lines") {
                // Both speech models ask for macOS 14.2, so only a Mac older than that is turned away.
                let version = OperatingSystemVersion(majorVersion: 14, minorVersion: 1, patchVersion: 0)
                $0.osVersion = version
                $0.modelDownloadError = BackendOption.parakeetUnified.incompatibilityReason(currentOSVersion: version)
                $0.modelReady = false
            },
            onboarding("37c-onboarding-model-paused", OnboardingFlow.modelStep, "A paused download of the speech model") {
                $0.modelDownloadSnapshot = download()
                $0.isModelPaused = true
                $0.modelReady = false
            },
            onboarding("37d-onboarding-model-failed", OnboardingFlow.modelStep, "A failed download of the speech model with its reason") {
                $0.modelDownloadError = "The download stopped because the connection was lost."
                $0.modelReady = false
            },
            onboarding("38b-onboarding-shortcut-waiting", key, "The shortcut step before a key is held"),
            onboarding("38c-onboarding-shortcut-saved", key, "The shortcut step after a key was saved") { $0.shortcutCaptured = true },
            onboarding("38d-onboarding-shortcut-left-option", key, "The shortcut step with Left Option held") { $0.pressedShortcutKeyCode = 58 },
            onboarding("38e-onboarding-shortcut-shift", key, "The shortcut step with Shift held") { $0.pressedShortcutKeyCode = 56 },
            onboarding("39i-onboarding-access-waiting", access, "The access step while macOS waits for an answer") {
                $0.isWaitingForPermission = .microphone
                $0.permissions.microphone = false
                $0.permissionContinueEnabled = false
            },
            onboarding("39-onboarding-access-capped", access, "The access step in the capped window of 1200 by 787", size: NSSize(width: 1200, height: 787), canvas: .window),
            onboarding("39c-onboarding-done-meetings", finish, "The last step for meetings alone") { $0.useCase = .meetings },
            onboarding("39c-onboarding-done-dictation", finish, "The last step for dictation alone") { $0.useCase = .dictation },
            onboarding("39c-onboarding-done-voice-notes", finish, "The last step for voice notes alone") { $0.useCase = .voiceNotes },
            onboarding("39c-onboarding-done-loading", finish, "The last step while the model still loads") {
                $0.modelReady = false
                $0.modelDownloadSnapshot = download()
            },
            onboarding("39c-onboarding-done-capped", finish, "The last step in the capped window of 1200 by 787", size: NSSize(width: 1200, height: 787), canvas: .window),
            drawn(onboarding("39-onboarding-access-capped-end", access, "The access step in the capped window of 1200 by 787, scrolled to its end", size: NSSize(width: 1200, height: 787), canvas: .window)) {
                $0.scrollsToEnd = true
            },
            drawn(onboarding("39c-onboarding-done-capped-end", finish, "The last step in the capped window of 1200 by 787, scrolled to its end", size: NSSize(width: 1200, height: 787), canvas: .window)) {
                $0.scrollsToEnd = true
            },
            onboarding("38f-onboarding-shortcut-fn", key, "The shortcut step with fn held") { $0.pressedShortcutKeyCode = 63 },
            drawn(onboarding("36h-onboarding-welcome-hover", OnboardingFlow.Step.welcome.rawValue, "Welcome with every control under the pointer")) {
                $0.forced = .hover
            },
            drawn(onboarding("36h-onboarding-welcome-focus", OnboardingFlow.Step.welcome.rawValue, "Welcome with every control holding the keyboard focus")) {
                $0.forced = .focused
            },
            drawn(onboarding("37h-onboarding-model-hover", OnboardingFlow.modelStep, "The speech model step with every control under the pointer")) {
                $0.forced = .hover
            },
            drawn(onboarding("37h-onboarding-model-focus", OnboardingFlow.modelStep, "The speech model step with every control holding the keyboard focus")) {
                $0.forced = .focused
            },
            drawn(onboarding("36h-onboarding-welcome-pressed", OnboardingFlow.Step.welcome.rawValue, "Welcome with every control pressed")) {
                $0.forced = .pressed
            },
            drawn(onboarding("37h-onboarding-model-pressed", OnboardingFlow.modelStep, "The speech model step with every control pressed")) {
                $0.forced = .pressed
            },
            onboarding("39d-onboarding-calendar-allowed", OnboardingFlow.calendarStep, "The calendar step after access was given") { $0.calendarGranted = true },
            onboarding("39e-onboarding-try-ready", practice, "The practice card at rest", practising(.idle)),
            onboarding("39f-onboarding-try-downloading", practice, "The practice step while the model still downloads") {
                $0.practicePhase = .unavailable("Downloading Parakeet Unified...")
                $0.modelReady = false
                $0.modelDownloadSnapshot = download()
            },
            onboarding("39g-onboarding-try-success", practice, "The practice card with the finished text and four seconds on its clock") {
                $0.practicePhase = .success("Let\u{2019}s move the design review to Friday.")
                $0.practiceElapsedSeconds = 4
            },
            onboarding("39h-onboarding-try-no-microphone", practice, "The practice card without a microphone",
                       practising(.unavailable(OnboardingView.noMicrophoneMessage))),
            onboarding("39b-long", practice, "The practice card listening beside a microphone name of 40 characters") {
                $0.practicePhase = .listening
                $0.practiceElapsedSeconds = 4
                $0.practiceTranscript = "Let\u{2019}s move the design review to Friday"
                $0.microphoneDeviceName = "Lantern Studio Wireless Conference Array"
            },
            longFinish("39c-long", "The last step with a name of 40 letters in the title and the longest summary service name"),
        ]
    }

    /// The last step under a title of two lines, with the longest summary service name the app can show.
    private static func longFinish(_ name: String, _ state: String) -> Shot {
        seeded(onboarding(name, OnboardingFlow.finishStep, state) {
            $0.userName = "Alexandria-Catherine-Quillfeather-Holten"
        }) { fixture in
            fixture.controller.updateConfig { $0.meetingSummaryBackend = MeetingSummaryBackendOption.gemmaMLX.backend }
        }
    }

    // MARK: - Sheets
    private static func keyboardModality(_ fixture: Fixture) {
        TranscriberFocusModality.shared.setInput(.keyboard)
    }

    private static func dialog(_ kind: MeetingDiscardSheet.Kind) -> AnyView {
        let discard = MeetingDiscardSheet(kind: kind, meetingTitle: "Planning walk through", hasWrittenNotes: kind == .live)
        let message = kind == .live ? MeetingDiscardSheet.liveMessage : MeetingDiscardSheet.processingMessage
        return AnyView(TranscriberConfirmationCard(
            content: TranscriberConfirmationContent.make(header: .init(title: discard.title, message: message), actions: .discard(discard)),
            width: rem(520), keepsNotes: false, drawnFocus: .cancel, onChoose: { _ in }))
    }

    private static func sheets() -> [Shot] {
        [
            sheet("45b-iphone-waiting", "The pairing sheet while it waits, before anything was copied") {
                AnyView(IPhoneBridgeQRCodeSheet(deepLinkURL: URL(string: "transcriber://pair?code=FIXTURE")!, isWaitingForDevice: true))
            },
            sheet("45c-iphone-expired", "The pairing sheet after the code ran out") {
                AnyView(IPhoneBridgeQRCodeSheet(deepLinkURL: URL(string: "transcriber://pair?code=FIXTURE")!, isWaitingForDevice: true,
                                                onRetry: {}, initialElapsedSeconds: 3_600))
            },
            sheet("60-stop-warning", "Stop recording: Stop and process, Cancel with the focus ring and the quiet Discard recording, which acts at once",
                  prepare: keyboardModality) {
                let warning = StopRecordingWarning(meetingTitle: "Planning walk through")
                return AnyView(TranscriberConfirmationCard(
                    content: TranscriberConfirmationContent.make(header: .init(title: StopRecordingWarning.title, message: warning.message), actions: .stop(warning)),
                    width: rem(520), keepsNotes: false, drawnFocus: .cancel, onChoose: { _ in }))
            },
            sheet("60b-discard-live", "Stop and discard with the box off and the focus ring on Cancel", prepare: keyboardModality) { dialog(.live) },
            sheet("60d-discard-processing", "Discard while the meeting processes: two buttons in one row, the focus ring on Cancel", prepare: keyboardModality) {
                dialog(.processing)
            },
            tour("61b-tour-step", "A step in the middle of the feature tour beside its spotlight", step: 1, size: NSSize(width: 1225, height: 800))
                .opening { _, window in showLastSidebarRows(in: window) },
            tour("61c-tour-last-step", "The last step of the feature tour over Models, Cleanup: the cleanup models row spotlit",
                 step: FeatureTourCatalog.latest.steps.count - 1, size: NSSize(width: 1225, height: 800)) {
                $0.showModels(.postProcessing)
            },
            tour("61d-tour-step-740", "A step of the feature tour in a window of 740", step: 1, size: NSSize(width: 740, height: 900))
                .opening { _, window in showLastSidebarRows(in: window) },
        ]
    }

    /// Scrolls the sidebar to its end, so the Chat row the second step points at stands on screen
    /// in a window too short for every destination.
    private static func showLastSidebarRows(in window: NSWindow) {
        func scrollViews(_ view: NSView) -> [NSScrollView] {
            (view as? NSScrollView).map { [$0] } ?? view.subviews.flatMap(scrollViews)
        }
        let columns = window.contentView.map(scrollViews) ?? []
        guard let sidebar = columns.min(by: { $0.convert($0.bounds, to: nil).minX < $1.convert($1.bounds, to: nil).minX }),
              let document = sidebar.documentView else { return }
        let end = max(0, document.frame.height - sidebar.contentView.bounds.height)
        sidebar.contentView.scroll(to: NSPoint(x: 0, y: document.isFlipped ? end : 0))
        sidebar.reflectScrolledClipView(sidebar.contentView)
    }

    /// The tour over the real window, with the spotlight where the window puts it.
    private static func tour(_ name: String, _ state: String, step: Int, size: NSSize,
                             prepare: @escaping @MainActor (Fixture) -> Void = { $0.showToday() }) -> Shot {
        Shot(name: name, state: state, size: size, prepare: { fixture in
            TranscriberFocusModality.shared.setInput(.pointer)
            prepare(fixture)
            fixture.appState.activeFeatureTour = FeatureTourCatalog.latest
            fixture.appState.featureTourStepIndex = step
        }, view: { $0.dashboard })
    }

    /// The tour invitation over the real dashboard, centred in the window that asks it.
    private static func invitation(_ name: String, _ state: String, size: NSSize) -> Shot {
        Shot(name: name, state: state, size: size, prepare: { fixture in
            TranscriberFocusModality.shared.setInput(.pointer)
            fixture.showToday()
            fixture.appState.pendingFeatureTourInvitation = FeatureTourCatalog.latest
        }, view: { $0.dashboard })
    }

    /// A sheet is its own canvas: an intrinsic one by measuring with a zero fit width, or the
    /// explicit size a host gives it. The canvas then equals the sheet at every zoom.
    private static func sheet(_ name: String, _ state: String, size: NSSize? = nil,
                              prepare: ((Fixture) -> Void)? = nil,
                              view: @escaping () -> AnyView) -> Shot {
        fixtureSheet(name, state, size: size, prepare: prepare) { _ in view() }
    }

    /// The same canvas for a sheet whose view reads the fixture, such as its controller or app
    /// state, because the plain helper passes no fixture to its view closure.
    private static func fixtureSheet(_ name: String, _ state: String, size: NSSize? = nil,
                                     prepare: ((Fixture) -> Void)? = nil,
                                     view: @escaping (Fixture) -> AnyView) -> Shot {
        let shotPrepare: (Fixture) -> Void = { fixture in
            TranscriberFocusModality.shared.setInput(.pointer)
            prepare?(fixture)
        }
        if let size {
            return Shot(name: name, state: state, size: size, prepare: shotPrepare,
                        view: view, canvas: .sheet)
        }
        return Shot(name: name, state: state, fitWidth: 0, prepare: shotPrepare,
                    view: view, canvas: .sheet)
    }

    /// The sheet over the dimmed main window at the size a run names, as the app presents it:
    /// the dashboard, the scrim that dims it and the sheet centered at its top edge. The sheet
    /// reads the window size from the environment, so its own layout caps itself to the window.
    private static func overMainWindow(_ fixture: Fixture, _ size: NSSize, sheet: AnyView) -> AnyView {
        AnyView(
            ZStack(alignment: .top) {
                fixture.dashboard
                TranscriberTheme.scrim
                sheet
            }
            .frame(width: size.width, height: size.height)
            .environment(\.zoomPresentingContentSize, size)
        )
    }

    private static func discardCard(title: String, keepsNotes: Bool,
                                    width: CGFloat = rem(520)) -> some View {
        let discard = MeetingDiscardSheet(kind: .live, meetingTitle: title, hasWrittenNotes: true)
        let header = TranscriberRecordingConfirmation.Header(title: discard.title, message: MeetingDiscardSheet.liveMessage)
        return TranscriberConfirmationCard(
            content: TranscriberConfirmationContent.make(header: header, actions: .discard(discard)),
            width: width, keepsNotes: keepsNotes, drawnFocus: .cancel, onChoose: { _ in })
    }

    // MARK: - Sheet states

    /// The remaining sheet states, each in the size the app gives its sheet: the view's own frame
    /// at the drawn zoom, on an intrinsic canvas like the base pictures of the same sheets. Every
    /// name, title and address in the fixtures is invented.
    private static func sheetStates() -> [Shot] {
        let pairingURL = URL(string: "transcriber://pair?code=FIXTURE")!
        let sixLong: (Fixture) -> Void = { fixture in
            fixture.controller.updateConfig {
                $0.customTranscriptCleanupPrompts = longCleanupPresets
                $0.activeTranscriptCleanupPromptId = longCleanupPresets[2].id
            }
        }
        return [
            cleanupSheet("41b-cleanup-presets-creating",
                         "Cleanup presets with the New preset form open: the empty name field carries the focus, the prompt is empty and Create preset rests dim beside Cancel",
                         previewState: CleanupPromptsEditorPreviewState(isCreating: true, forcesNameFocus: true)),
            cleanupSheet("41c-cleanup-presets-editing-errors",
                         "Cleanup presets editing a preset with both errors showing: the cleared name and the cleared prompt each carry their error sentence under the field and Save changes rests dim",
                         previewState: CleanupPromptsEditorPreviewState(
                             editingPromptID: "fixture-preset-interview",
                             nameValidationMessage: TranscriptCleanupPromptsManagerLogic.nameRequiredError,
                             showsPromptValidationError: true,
                             forcesNameFocus: true)),
            cleanupSheet("41d-cleanup-presets-six-long",
                         "Cleanup presets with six long custom presets, the third marked Active: three lines per prompt, Show full prompt only where the text is cut, every row's buttons on one right edge and More below over the footer",
                         prepare: sixLong),
            drawn(cleanupSheet("41d-cleanup-presets-six-long-end",
                               "The six long custom presets scrolled to the end: the sixth card stands whole above the footer",
                               prepare: sixLong)) { $0.scrollsToEnd = true },
            sheet("42b-new-contact-long-names",
                  "New contact filled with long invented names and a long email address: the hint is gone and Save contact stands enabled beside Cancel") {
                AnyView(NewMeetingContactView(previewState: NewContactPreviewState(draft: longContactDraft)) { _ in })
            },
            sheet("42c-new-contact-saving",
                  "New contact while it saves: the spinner and Saving to Contacts stand in the footer, the typed values stay, the fields and Cancel are dimmed, and no field keeps its focus ring") {
                AnyView(NewMeetingContactView(previewState: NewContactPreviewState(draft: longContactDraft, isSaving: true)) { _ in })
            },
            granolaSheet("44b-granola-import-one-meeting",
                         "Import from Granola with one meeting found: the subtitle reads 1 meeting found, the preview holds one row and the footer offers Import 1 meeting",
                         GranolaImportPreviewState(records: granolaRecords(1))),
            granolaSheet("44b-granola-import-128-meetings",
                         "Import from Granola with 128 meetings found: the preview rests on whole rows of the first 50 with More below, and the footer offers Import 128 meetings",
                         GranolaImportPreviewState(records: granolaRecords(128))),
            granolaSheet("44c-granola-import-busy",
                         "Import from Granola while the 128 meetings import: the progress line takes the place of Choose different files and both footer buttons are dimmed over the list",
                         GranolaImportPreviewState(records: granolaRecords(128), isBusy: true)),
            granolaSheet("44d-granola-import-result",
                         "Import from Granola after the run: Import finished in the header, the check with 128 meetings imported and Done in the footer",
                         GranolaImportPreviewState(report: GranolaImportReport(imported: 128, skipped: 0))),
            granolaSheet("44e-granola-import-error",
                         "Import from Granola after a failed run: an error long enough to wrap to three lines stands between the list and the footer, which offers the import again",
                         GranolaImportPreviewState(records: granolaRecords(3), errorMessage: granolaImportError)),
            drawn(sheet("45h-iphone-pairing-hover",
                        "The pairing sheet with every control under the pointer: the close button and Copy setup link show their hover face while the sheet waits for the device") {
                AnyView(IPhoneBridgeQRCodeSheet(deepLinkURL: pairingURL, isWaitingForDevice: true))
            }) { $0.forced = .hover },
            drawn(sheet("45h-iphone-pairing-focus",
                        "The pairing sheet with every control holding the keyboard focus: the ring stands around the close button and Copy setup link") {
                AnyView(IPhoneBridgeQRCodeSheet(deepLinkURL: pairingURL, isWaitingForDevice: true))
            }) { $0.forced = .focused },
        ]
    }

    /// The cleanup sheet alone, and over a window of a named size at the least size the sheet
    /// asks for, capped to that window.
    private static func cleanupSheet(_ name: String, _ state: String,
                                     previewState: CleanupPromptsEditorPreviewState? = nil,
                                     prepare: ((Fixture) -> Void)? = nil) -> Shot {
        func manager(_ fixture: Fixture) -> TranscriptCleanupPromptsManagerView {
            TranscriptCleanupPromptsManagerView(appState: fixture.appState, controller: fixture.controller,
                                                onClose: {}, previewState: previewState)
        }
        return fixtureSheet(name, state, prepare: prepare) { AnyView(manager($0)) }
            .overSizedWindow { fixture, size in
                let capped = TranscriberZoomWindowSizing.sheetContentSize(
                    base: CGSize(width: 760, height: 560), factor: TranscriberTheme.zoom.factor,
                    screen: NSScreen.main?.visibleFrame.size, presenting: size)
                return overMainWindow(fixture, size,
                                      sheet: AnyView(manager(fixture).frame(width: capped.width, height: capped.height)))
            }
    }

    /// The import sheet alone, and over a window of a named size, where it caps itself.
    private static func granolaSheet(_ name: String, _ state: String, _ preview: GranolaImportPreviewState) -> Shot {
        func importSheet(_ fixture: Fixture) -> AnyView {
            AnyView(GranolaImportView(controller: fixture.controller, previewState: preview))
        }
        return fixtureSheet(name, state) { importSheet($0) }
            .overSizedWindow { fixture, size in overMainWindow(fixture, size, sheet: importSheet(fixture)) }
    }

    /// Six invented custom presets for the list picture: four with prompts long enough to clip at
    /// three lines and two short enough to need no Show full prompt. The third is the active one.
    private static var longCleanupPresets: [CustomTranscriptCleanupPrompt] {
        [
            CustomTranscriptCleanupPrompt(id: "fixture-preset-notes", name: "Meeting notes tidy",
                                          prompt: "Clean up this meeting transcription into readable notes.\nKeep every decision and every action item the speakers named.\nFix punctuation and paragraph breaks, never the words.\nMark a word you cannot hear with a question mark.\nEnd with a short list of open questions."),
            CustomTranscriptCleanupPrompt(id: "fixture-preset-punctuation", name: "Dictation punctuation",
                                          prompt: "Read this dictation and set the punctuation where the speaker pauses. Keep every word exactly as spoken, including repeated words and half sentences. Add a paragraph break after each new topic. Never correct a name, a number or a technical term, even when it looks wrong to you. If a phrase is unclear, leave it as it is and mark it with a question mark rather than guessing what was said, and never drop a sentence because it sounds odd."),
            CustomTranscriptCleanupPrompt(id: "fixture-preset-interview", name: "Interview filler words",
                                          prompt: "Transcribe this interview and remove only the filler words the speaker used as pauses, such as um and uh. Keep every answer whole and in the speaker's own words. Keep false starts when they carry meaning and mark them with a dash. Add a speaker label before each answer. Never summarize, never reorder the answers and never add a question that was not asked, even when the answer seems to invite one."),
            CustomTranscriptCleanupPrompt(id: "fixture-preset-voicemail", name: "Voicemail cleanup",
                                          prompt: "Turn this voicemail into a short note. Keep the caller's name, the callback number and the reason for the call exactly as spoken. Fix the punctuation and split the message into short paragraphs."),
            CustomTranscriptCleanupPrompt(id: "fixture-preset-standup", name: "Standup short form",
                                          prompt: "Fix the punctuation of this standup note and keep it under five lines."),
            CustomTranscriptCleanupPrompt(id: "fixture-preset-reading", name: "Reading list cleanup",
                                          prompt: "Clean up this reading list transcription. Keep every title and every author exactly as spoken. Put each book on its own line with a dash before the title. Fix obvious speech to text errors in common words only and leave names and foreign words untouched. If two titles sound alike, keep both and mark the second with a question mark. Never invent a book that was not named in the audio, however clear the recording sounds."),
        ]
    }

    /// A draft with long invented names, long enough to fill the fields of the narrow sheet.
    private static var longContactDraft: NewMeetingContactDraft {
        var draft = NewMeetingContactDraft()
        draft.givenName = "Alexandria-Catherine"
        draft.familyName = "Quillfeather-Holt"
        draft.emailAddress = "alexandria.catherine@example.com"
        return draft
    }

    /// Invented import records with pinned dates, so two runs of a picture give the same bytes.
    private static func granolaRecords(_ count: Int) -> [GranolaImportRecord] {
        let titles = ["Lantern planning", "Orchard budget review",
                      "Quarterly planning walk through for the harbour lantern project and its regional partners"]
        let workspaces = ["Lantern Studio", "Orchard Works"]
        return (0..<count).map { index in
            GranolaImportRecord(id: "fixture-granola-\(index)", title: titles[index % titles.count],
                                createdAt: Date(timeIntervalSince1970: 1_790_000_000 + Double(index * 5_400)),
                                summary: "", notes: "", transcript: "",
                                workspace: workspaces[index % workspaces.count],
                                ownerEmail: "avery@example.com")
        }
    }

    /// The error a failed import leaves over the list, long enough to wrap to three lines at the
    /// width the sheet gives the text.
    private static let granolaImportError = "Nothing was imported. The run stopped on a meeting whose notes hold a table the importer cannot read, and every row after it was skipped with it, so not one meeting was saved. No row reached the library. Choose the export again without that meeting and import once more."

    // MARK: - Review older meetings
    private static func review() -> [Shot] {
        let meetings = reviewMeetings
        let found = reviewReport(meetings, suggestions: 20)
        let nothing = reviewReport(meetings, suggestions: 0)
        let decisions = [found.suggestions[0].id: true, found.suggestions[1].id: false, found.suggestions[3].id: true]
        return [
            review("47b-speaker-backfill-meetings", "Review older meetings with 30 meetings: the list scrolls between the header and the footer", overWindow: true) {
                $0.pinForRender(phase: .idle, meetings: meetings)
            },
            review("47c-speaker-backfill-running", "Review older meetings while it runs, on meeting 12 of 30") {
                $0.pinForRender(phase: .running(done: 11, total: meetings.count), meetings: meetings)
            },
            review("47d-speaker-backfill-suggestions", "Review older meetings with 20 suggestions, two accepted and one rejected, under Accept all and Undo this review", overWindow: true) {
                $0.pinForRender(phase: .finished, meetings: meetings, report: found, decisions: decisions)
            },
            review("47e-speaker-backfill-nothing-found", "Review older meetings that matched no stored voice") {
                $0.pinForRender(phase: .finished, meetings: meetings, report: nothing)
            },
            review("47f-speaker-backfill-voice-memory-off", "Review older meetings with voice memory off and Start review resting", voiceMemory: false) {
                $0.pinForRender(phase: .idle, meetings: meetings)
            },
        ]
    }

    /// The review sheet as the People page presents it: as high as its content between the least
    /// and the largest height, with the same width. `overWindow` adds the form a run that names
    /// the window size draws: the sheet over the dimmed main window, capped to that window as
    /// the People page caps it, so the list scrolls in the room the window leaves.
    private static func review(_ name: String, _ state: String, voiceMemory: Bool = true,
                               overWindow: Bool = false,
                               pin: @escaping @MainActor (SpeakerBackfillReviewModel) -> Void) -> Shot {
        func model(for fixture: Fixture) -> SpeakerBackfillReviewModel {
            let model = SpeakerBackfillReviewModel(controller: fixture.controller)
            pin(model)
            return model
        }
        let shot = Shot(name: name, state: state, fitWidth: 0, prepare: { fixture in
            TranscriberFocusModality.shared.setInput(.pointer)
            if !voiceMemory { fixture.controller.setSpeakerVoiceMemoryEnabled(false) }
        }, view: { fixture in
            let card = PeopleReviewSheetLayout(width: rem(560),
                                               minimumHeight: rem(PeopleReviewSheetLayout.minimumHeight),
                                               maximumHeight: rem(520)) {
                SpeakerBackfillReviewView(model: model(for: fixture))
            }
            return AnyView(card.background(TranscriberTheme.backgroundBase))
        }, canvas: .sheet)
        guard overWindow else { return shot }
        return shot.overSizedWindow { fixture, size in
            let ideal = TranscriberZoomWindowSizing.sheetContentSize(
                base: CGSize(width: 560, height: 520), factor: TranscriberTheme.zoom.factor,
                screen: NSScreen.main?.visibleFrame.size, presenting: size)
            let largest = PeopleReviewSheetLayout.largest(ideal: ideal, presenting: size)
            let card = PeopleReviewSheetLayout(width: largest.width,
                                               minimumHeight: rem(PeopleReviewSheetLayout.minimumHeight),
                                               maximumHeight: largest.height) {
                SpeakerBackfillReviewView(model: model(for: fixture))
            }
            return overMainWindow(fixture, size, sheet: AnyView(card.background(TranscriberTheme.backgroundBase)))
        }
    }

    private static var reviewMeetings: [SpeakerBackfillIdleMeeting] {
        let titles = ["Lantern planning", "Orchard budget review",
                      "Quarterly planning walk through for the harbour lantern project and its regional partners"]
        return (0..<30).map { index in
            SpeakerBackfillIdleMeeting(
                id: Int64(index + 1), title: titles[index % titles.count],
                startTime: "2026-09-\(String(format: "%02d", 30 - index))T09:00:00Z",
                durationSeconds: Double(900 + index * 120))
        }
    }

    private static func reviewReport(_ meetings: [SpeakerBackfillIdleMeeting], suggestions: Int) -> SpeakerBackfillReport {
        let names = SampleLibrary.people
        return SpeakerBackfillReport(
            batchID: "fixture-review",
            suggestions: meetings.prefix(suggestions).enumerated().map { index, meeting in
                SpeakerBackfillSuggestion(
                    meetingID: meeting.id, meetingTitle: meeting.title, route: .system,
                    label: "Speaker \(index % names.count + 1)", personID: "fixture-person-\(index % names.count)",
                    displayName: names[index % names.count], score: 0.9)
            },
            reviewedMeetingIDs: meetings.map(\.id), skippedMeetingIDs: [], cancelled: false)
    }

    // MARK: - Choose what to record
    /// The picker over invented windows. Every thumbnail is given, so no picture asks the system
    /// to capture the screen.
    private static func windowPicker(unavailable: Set<Int> = []) -> AnyView {
        let windows = [
            ("Lantern Meet", "Weekly planning"),
            ("Orchard Notes", "Budget and every open path still waiting for the regional team"),
            ("Quillet Board", "Design review"),
            ("Telodo Sheets", "Roadmap"),
            ("Brennix Mail", "Inbox"),
        ]
        let sources = windows.enumerated().map { index, window in
            MeetingScreenSource(id: "window-\(index)", title: window.0, subtitle: window.1,
                                filter: SCContentFilter(), isDisplay: false,
                                icon: drawnWindow(NSSize(width: 32, height: 32)))
        }
        let renders = Dictionary(uniqueKeysWithValues: sources.enumerated().map { index, source in
            (source.id, unavailable.contains(index)
                ? MeetingScreenPreviewRender.unavailable
                : .picture(drawnWindow(NSSize(width: 440, height: 275))))
        })
        return AnyView(MeetingScreenSourcePicker(sources: sources, previewRenders: renders, complete: { _, _ in }))
    }

    /// A flat grey window with a title bar, standing in for a captured one.
    private static func drawnWindow(_ size: NSSize) -> NSImage {
        NSImage(size: size, flipped: true) { rect in
            NSColor(white: 0.24, alpha: 1).setFill()
            rect.fill()
            NSColor(white: 0.4, alpha: 1).setFill()
            NSRect(x: 0, y: 0, width: rect.width, height: rect.height / 8).fill()
            return true
        }
    }

    private static var splitPlan: MeetingSplitPlan {
        let segments = (0..<2).map { index in
            MeetingSplitSegment(index: index, start: TimeInterval(index * 1_800), end: TimeInterval((index + 1) * 1_800),
                                title: "Lantern planning", transcript: "", lineCount: 40)
        }
        return MeetingSplitPlan(
            meetingID: 1, title: "Lantern planning", startTime: Date(timeIntervalSince1970: 1_790_000_000),
            originalDuration: 3_600, sourceFile: "planning.wav", cuts: [1_800], segments: segments,
            totalLineCount: 80, keptLineCount: 40, movedLineCount: 40, estimatedBytes: 1_000_000)
    }
}

@Suite("Setup sheet footers")
@MainActor
struct SetupSheetFooterStateTests {
    @Test("Speaker assignment uses the shared caption medium footer actions")
    func speakerAssignmentFooterUsesSharedActionLabel() throws {
        let file = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/meeting-speaker-assignment-view.swift")
        let source = try String(contentsOf: file, encoding: .utf8)
        let footer = try slice(source, from: "    private var footer: some View {", to: "    /// The name the Add row")
        #expect(footer.contains("TranscriberSheetFooter(height: 50, horizontalPadding: TranscriberTheme.spacing16)"))
        #expect(footer.contains("Button { onCancel() } label: { TranscriberSheetActionLabel(\"Cancel\") }"))
        #expect(footer.contains("Text(\"Assign\")\n                        .font(TranscriberTheme.captionMedium())"))
        #expect(footer.contains("TranscriberShortcutHint(shortcut: .returnKey)"))
        #expect(footer.contains(".padding(.horizontal, TranscriberTheme.spacing10)"))
        #expect(footer.contains(".frame(minHeight: TranscriberTheme.controlHeight)"))
        #expect(!footer.contains("TranscriberTheme.headline()"))
        #expect(!footer.contains("TranscriberTheme.spacing12"))
    }

    @Test("New contact dims fields and Cancel while saving and restores them after failure")
    func newContactSavingRestoresInputAfterFailure() throws {
        let file = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/new-meeting-contact-view.swift")
        let source = try String(contentsOf: file, encoding: .utf8)
        let grid = try slice(source, from: "            Grid(alignment: .leading",
                             to: "        }\n    }\n\n    private var footer")
        #expect(grid.contains(".disabled(isSaving)"))
        let cancel = try slice(source, from: "            Button { dismiss() }", to: "            Button { save() }")
        #expect(cancel.contains(".disabled(isSaving)"))
        let save = try slice(source, from: "    private func save()", to: "    private func openContactsPrivacyPane()")
        #expect(save.contains("defer { isSaving = false }"))
        let failure = try slice(save, from: "            } catch {", to: "        }\n    }")
        #expect(!failure.contains("draft ="))
    }

    private func slice(_ source: String, from start: String, to end: String) throws -> String {
        let lower = try #require(source.range(of: start))
        let upper = try #require(source.range(of: end, range: lower.upperBound..<source.endIndex))
        return String(source[lower.lowerBound..<upper.lowerBound])
    }
}
