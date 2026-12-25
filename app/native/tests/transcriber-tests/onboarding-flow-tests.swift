// ───────────────────────────────────────────────────────────────
// MODULE: Onboarding Flow Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import TranscriberCore
import Testing
@testable import TranscriberApp

@Suite("OnboardingFlow")
struct OnboardingFlowTests {
    @Test("Steps scroll above actual size, and the access and Finish views always scroll when tall")
    func stepsScrollOnlyWhenZoomed() {
        let tallSteps = [OnboardingFlow.permissionsStep, OnboardingFlow.meetingsStep, OnboardingFlow.finishStep]
        for step in 0...7 {
            let expectedAtActualSize = tallSteps.contains(step)
            #expect(OnboardingView.stepContentScrolls(zoomFactor: 1, step: step) == expectedAtActualSize,
                    "step \(step) at actual size")
            #expect(OnboardingView.stepContentScrolls(zoomFactor: 0.67, step: step) == expectedAtActualSize,
                    "step \(step) below actual size")
            #expect(OnboardingView.stepContentScrolls(zoomFactor: 2, step: step), "step \(step) at 200 percent")
        }
    }

    @Test("Restored supported models outside onboarding must be reconfirmed", arguments: [2, 3, 4, 5, 6])
    func replacedModelReturnsToSelection(_ requestedStep: Int) {
        let version = OperatingSystemVersion(majorVersion: 15, minorVersion: 0, patchVersion: 0)
        let initial = BackendOption.gemma4E2BLiteRT
        #expect(initial.isCompatible(currentOSVersion: version))
        let resolved = BackendOption.resolvedOnboardingBackend(initial, currentOSVersion: version)
        #expect(resolved != initial)
        #expect(OnboardingFlow.modelGatedResumeStep(
            requestedStep: requestedStep, initialBackend: initial,
            resolvedBackend: resolved, currentOSVersion: version
        ) == 1)
    }

    @Test("Unchanged supported onboarding models preserve the permission-gated step", arguments: [0, 1, 2, 3, 4, 5, 6])
    func unchangedModelPreservesResumeStep(_ requestedStep: Int) {
        let version = OperatingSystemVersion(majorVersion: 14, minorVersion: 8, patchVersion: 0)
        let initial = BackendOption.parakeetUnified
        #expect(OnboardingFlow.modelGatedResumeStep(
            requestedStep: requestedStep, initialBackend: initial,
            resolvedBackend: BackendOption.resolvedOnboardingBackend(initial, currentOSVersion: version),
            currentOSVersion: version
        ) == requestedStep)
    }

    @Test("OS-incompatible restored models return to selection without skipping welcome", arguments: [0, 1, 3, 4, 5, 6])
    func incompatibleModelRespectsEarlierSteps(_ requestedStep: Int) {
        let version = OperatingSystemVersion(majorVersion: 14, minorVersion: 8, patchVersion: 0)
        let initial = BackendOption.nemotron35Multilingual
        #expect(OnboardingFlow.modelGatedResumeStep(
            requestedStep: requestedStep, initialBackend: initial,
            resolvedBackend: BackendOption.resolvedOnboardingBackend(initial, currentOSVersion: version),
            currentOSVersion: version
        ) == min(requestedStep, 1))
    }

    @Test("Everything restores the prior capability union when toggled off")
    func everythingRestoresPriorSelection() {
        let prior = OnboardingFlow.UseCaseSelectionState(
            selectedUseCase: .voiceNotesAndMeetings,
            selectionBeforeEverything: nil
        )
        let everything = OnboardingFlow.togglingEverything(in: prior)

        #expect(everything.selectedUseCase == .everything)
        #expect(everything.selectionBeforeEverything == .voiceNotesAndMeetings)
        #expect(OnboardingFlow.togglingEverything(in: everything) == prior)
    }

    @Test("Everything remains selected after resume without an in-memory prior selection")
    func resumedEverythingDoesNotDiscardCapabilities() {
        let resumed = OnboardingFlow.UseCaseSelectionState(
            selectedUseCase: .everything,
            selectionBeforeEverything: nil
        )

        #expect(OnboardingFlow.togglingEverything(in: resumed) == resumed)
    }

    @Test("Individual capability changes clear the Everything restoration state")
    func capabilityToggleClearsEverythingHistory() {
        let everything = OnboardingFlow.UseCaseSelectionState(
            selectedUseCase: .everything,
            selectionBeforeEverything: .voiceNotesAndMeetings
        )
        let updated = OnboardingFlow.toggling(.voiceNotes, in: everything)

        #expect(updated.selectedUseCase == .dictationAndMeetings)
        #expect(updated.selectionBeforeEverything == nil)
    }

    @Test("voice notes orders the six step push-to-talk flow")
    func voiceNotesOrderedSteps() {
        #expect(OnboardingFlow.orderedSteps(for: .voiceNotes) == [0, 1, 2, 3, 5, 7])
    }

    @Test("dictation orders the six step dictation-only flow")
    func dictationOrderedSteps() {
        #expect(OnboardingFlow.orderedSteps(for: .dictation) == [0, 1, 2, 3, 5, 7])
    }

    @Test("meetings orders the six step meetings-only flow with Calendar before Finish")
    func meetingsOrderedSteps() {
        #expect(OnboardingFlow.orderedSteps(for: .meetings) == [0, 1, 3, 4, 6, 7])
    }

    @Test("dictation and meetings orders all eight steps in seven views")
    func dictationAndMeetingsOrderedSteps() {
        #expect(OnboardingFlow.orderedSteps(for: .dictationAndMeetings) == [0, 1, 2, 3, 4, 5, 6, 7])
    }

    @Test("multi-select unions include every required workflow step")
    func multiSelectUnionOrderedSteps() {
        #expect(OnboardingFlow.orderedSteps(for: .voiceNotesAndMeetings) == [0, 1, 2, 3, 4, 5, 6, 7])
        #expect(OnboardingFlow.orderedSteps(for: .voiceNotesAndDictation) == [0, 1, 2, 3, 5, 7])
        #expect(OnboardingFlow.orderedSteps(for: .everything) == [0, 1, 2, 3, 4, 5, 6, 7])
    }

    @Test("eight steps map to seven views and the shared access view covers both rows")
    func eightStepsInSevenViews() {
        let kinds = Set((0...7).map { OnboardingFlow.view(for: $0) })
        #expect(kinds.count == 7)
        #expect(OnboardingFlow.view(for: OnboardingFlow.calendarStep) == .calendar)
        #expect(OnboardingFlow.view(for: OnboardingFlow.permissionsStep) == .access)
        #expect(OnboardingFlow.view(for: OnboardingFlow.meetingsStep) == .access)
        #expect(OnboardingFlow.view(for: OnboardingFlow.dictationTestStep) == .tryIt)
        #expect(OnboardingFlow.view(for: OnboardingFlow.finishStep) == .finish)
    }

    @Test("the shared Permissions and Meetings view counts as 4–5 of 8")
    func sharedViewCount() {
        let model = OnboardingFlow.setupStepsModel(for: .dictationAndMeetings, currentStep: OnboardingFlow.permissionsStep)
        #expect(model.countLabel == "4–5 of 8")
        #expect(model.status(for: .permissions) == .current)
        #expect(model.status(for: .meetings) == .current)
        #expect(model.status(for: .shortcut) == .completed)
        #expect(model.status(for: .dictationTest) == .upcoming)
        let meetingsStepModel = OnboardingFlow.setupStepsModel(for: .dictationAndMeetings, currentStep: OnboardingFlow.meetingsStep)
        #expect(meetingsStepModel.countLabel == "4–5 of 8")
        #expect(meetingsStepModel.status(for: .permissions) == .current)
        #expect(meetingsStepModel.status(for: .meetings) == .current)
    }

    @Test("meetings-only steps count 3–4 of 6 on the shared view")
    func meetingsOnlySharedCount() {
        let model = OnboardingFlow.setupStepsModel(for: .meetings, currentStep: OnboardingFlow.permissionsStep)
        #expect(model.activeSteps == [.welcome, .model, .permissions, .meetings, .calendar, .finish])
        #expect(model.countLabel == "3–4 of 6")
        #expect(model.status(for: .permissions) == .current)
        #expect(model.status(for: .meetings) == .current)
    }

    @Test("normalized step advances over skipped steps")
    func normalizedStepAdvancesOverSkippedSteps() {
        #expect(OnboardingFlow.normalizedStep(2, for: .meetings) == 3)
        #expect(OnboardingFlow.normalizedStep(5, for: .meetings) == 6)
        #expect(OnboardingFlow.normalizedStep(4, for: .voiceNotes) == 5)
    }

    @Test("normalized step keeps valid steps and clamps after final step")
    func normalizedStepKeepsValidAndClampsAfterFinalStep() {
        #expect(OnboardingFlow.normalizedStep(3, for: .meetings) == 3)
        #expect(OnboardingFlow.normalizedStep(4, for: .meetings) == 4)
        #expect(OnboardingFlow.normalizedStep(99, for: .dictation) == 7)
        #expect(OnboardingFlow.normalizedStep(6, for: .meetings) == OnboardingFlow.calendarStep)
        #expect(OnboardingFlow.normalizedStep(6, for: .dictation) == OnboardingFlow.finishStep)
        #expect(OnboardingFlow.normalizedStep(5, for: .voiceNotes) == 5)
    }

    @Test("advancing past the shared view skips both rows and Back returns to it")
    func advanceAndBackAcrossSharedView() {
        #expect(OnboardingFlow.nextStep(after: OnboardingFlow.permissionsStep, for: .dictationAndMeetings) == OnboardingFlow.dictationTestStep)
        #expect(OnboardingFlow.nextStep(after: OnboardingFlow.meetingsStep, for: .dictationAndMeetings) == OnboardingFlow.dictationTestStep)
        #expect(OnboardingFlow.nextStep(after: OnboardingFlow.permissionsStep, for: .meetings) == OnboardingFlow.calendarStep)
        #expect(OnboardingFlow.previousStep(before: OnboardingFlow.dictationTestStep, for: .dictationAndMeetings) == OnboardingFlow.meetingsStep)
    }

    @Test("Back collapses the shared Permissions and Meetings view to the previous distinct view")
    func backSkipsDuplicateAccessStep() {
        #expect(OnboardingFlow.previousStep(before: OnboardingFlow.meetingsStep, for: .dictationAndMeetings) == OnboardingFlow.Step.hotkey.rawValue)
        #expect(OnboardingFlow.previousStep(before: OnboardingFlow.permissionsStep, for: .dictationAndMeetings) == OnboardingFlow.Step.hotkey.rawValue)
        #expect(OnboardingFlow.previousStep(before: OnboardingFlow.meetingsStep, for: .meetings) == OnboardingFlow.Step.model.rawValue)
        #expect(OnboardingFlow.previousStep(before: OnboardingFlow.permissionsStep, for: .meetings) == OnboardingFlow.Step.model.rawValue)
        #expect(OnboardingFlow.previousStep(before: OnboardingFlow.finishStep, for: .meetings) == OnboardingFlow.calendarStep)
        #expect(OnboardingFlow.previousStep(before: OnboardingFlow.calendarStep, for: .meetings) == OnboardingFlow.meetingsStep)
        #expect(OnboardingFlow.previousStep(before: OnboardingFlow.finishStep, for: .dictationAndMeetings) == OnboardingFlow.calendarStep)
        #expect(OnboardingFlow.previousStep(before: OnboardingFlow.finishStep, for: .dictation) == OnboardingFlow.dictationTestStep)
        #expect(OnboardingFlow.previousStep(before: OnboardingFlow.Step.welcome.rawValue, for: .dictationAndMeetings) == nil)
    }

    @Test("Set up later continues to the next active step or Finish without ending setup")
    func setUpLaterDestination() {
        #expect(OnboardingFlow.setUpLaterDestination(from: OnboardingFlow.permissionsStep, for: .dictationAndMeetings) == OnboardingFlow.dictationTestStep)
        #expect(OnboardingFlow.setUpLaterDestination(from: OnboardingFlow.meetingsStep, for: .meetings) == OnboardingFlow.calendarStep)
        #expect(OnboardingFlow.setUpLaterDestination(from: OnboardingFlow.permissionsStep, for: .dictation) == OnboardingFlow.dictationTestStep)
    }

    @Test("completion opens Meetings, or Dictations when the use case records no meetings")
    func completionTab() {
        for useCase: OnboardingUseCase in [.meetings, .dictationAndMeetings, .voiceNotesAndMeetings, .everything] {
            #expect(OnboardingFlow.completionTab(for: useCase) == .meetings)
        }
        for useCase: OnboardingUseCase in [.voiceNotes, .dictation, .voiceNotesAndDictation] {
            #expect(OnboardingFlow.completionTab(for: useCase) == .dictations)
        }
    }

    @Test("permission advancement restarts push-to-talk flows and advances meetings-only flows")
    func permissionAdvanceAction() {
        #expect(OnboardingFlow.permissionAdvanceAction(
            for: .dictation,
            currentStepIndex: 3,
            orderedStepCount: 6
        ) == .restartForDictationTest)
        #expect(OnboardingFlow.permissionAdvanceAction(
            for: .meetings,
            currentStepIndex: 2,
            orderedStepCount: 5
        ) == .next)
        #expect(OnboardingFlow.permissionAdvanceAction(
            for: .meetings,
            currentStepIndex: 4,
            orderedStepCount: 5
        ) == .finish)
        #expect(OnboardingFlow.permissionAdvanceAction(
            for: .dictation,
            currentStepIndex: 4,
            orderedStepCount: 6,
            hasCompletedPermissionsStep: true
        ) == .next)
    }

    @Test("completed permission steps are recognised on resume past the shared view")
    func completedPermissionStepRecognisedOnResume() {
        let resumedAfterPermissions = OnboardingFlow.hasCompletedPermissionsStep(
            resumingAt: OnboardingFlow.dictationTestStep
        )
        let resumedAtPermissions = OnboardingFlow.hasCompletedPermissionsStep(
            resumingAt: OnboardingFlow.permissionsStep
        )
        let resumedAtMeetings = OnboardingFlow.hasCompletedPermissionsStep(
            resumingAt: OnboardingFlow.meetingsStep
        )

        #expect(resumedAfterPermissions)
        #expect(!resumedAtPermissions)
        #expect(!resumedAtMeetings)
    }

    @Test("automatic dictation reclassification applies only to legacy Voice Notes")
    func voiceNoteReclassificationPolicy() {
        let granted = OnboardingPermissionSnapshot(
            microphone: true,
            accessibility: true,
            inputMonitoring: true,
            systemAudio: false,
            screenRecording: false
        )

        #expect(OnboardingFlow.shouldReclassifyVoiceNotesAsDictation(
            previousUseCase: .voiceNotes,
            permissions: granted
        ))
        #expect(!OnboardingFlow.shouldReclassifyVoiceNotesAsDictation(
            previousUseCase: .voiceNotesAndMeetings,
            permissions: granted
        ))

        var missingAccessibility = granted
        missingAccessibility.accessibility = false
        #expect(!OnboardingFlow.shouldReclassifyVoiceNotesAsDictation(
            previousUseCase: .voiceNotes,
            permissions: missingAccessibility
        ))
    }

    @Test("dictation monitor starts only on the Try it step")
    func dictationMonitorStartThreshold() {
        let threshold = OnboardingFlow.dictationTestStep
        #expect(!OnboardingFlow.shouldStartDictationTestMonitor(currentStep: threshold - 1, dictationTestStep: threshold, modelReady: true))
        #expect(OnboardingFlow.shouldStartDictationTestMonitor(currentStep: threshold, dictationTestStep: threshold, modelReady: true))
        #expect(!OnboardingFlow.shouldStartDictationTestMonitor(currentStep: threshold, dictationTestStep: threshold, modelReady: false))
    }

    @Test("dictation monitor stops and cancels active testing when readiness is lost")
    func dictationMonitorStopsWhenReadinessIsLost() {
        #expect(OnboardingFlow.dictationTestMonitorAction(
            currentStep: OnboardingFlow.dictationTestStep,
            dictationTestStep: OnboardingFlow.dictationTestStep,
            modelReady: false,
            monitorActive: true,
            dictationTesting: true
        ) == .stop(cancelTestDictation: true))
    }

    @Test("dictation monitor does not start twice for repeated ready updates")
    func dictationMonitorDoesNotDuplicateStarts() {
        #expect(OnboardingFlow.dictationTestMonitorAction(
            currentStep: OnboardingFlow.dictationTestStep,
            dictationTestStep: OnboardingFlow.dictationTestStep,
            modelReady: true,
            monitorActive: false,
            dictationTesting: false
        ) == .start)
        #expect(OnboardingFlow.dictationTestMonitorAction(
            currentStep: OnboardingFlow.dictationTestStep,
            dictationTestStep: OnboardingFlow.dictationTestStep,
            modelReady: true,
            monitorActive: true,
            dictationTesting: false
        ) == .none)
    }

    @Test("dictation monitor stops after the Try it step is left for Finish")
    func dictationMonitorStopsOnFinish() {
        #expect(OnboardingFlow.dictationTestMonitorAction(
            currentStep: OnboardingFlow.finishStep,
            dictationTestStep: OnboardingFlow.dictationTestStep,
            modelReady: true,
            monitorActive: false,
            dictationTesting: false
        ) == .none)
        #expect(OnboardingFlow.dictationTestMonitorAction(
            currentStep: OnboardingFlow.finishStep,
            dictationTestStep: OnboardingFlow.dictationTestStep,
            modelReady: true,
            monitorActive: true,
            dictationTesting: true
        ) == .stop(cancelTestDictation: true))
    }

    @Test("extreme ETA values are omitted instead of overflowing")
    func extremeETAReturnsUnknown() {
        #expect(ModelDownloadDisplayFormatting.eta(Double.greatestFiniteMagnitude) == nil)
        #expect(ModelDownloadDisplayFormatting.eta(.infinity) == nil)
        #expect(ModelDownloadDisplayFormatting.eta(3_600) == "1h 00m")
    }

    @Test("Indicator reports whole-download percentage and transfer ETA only")
    func indicatorDownloadProgress() {
        let progress = ModelDownloadProgress(modelID: "test", phase: .downloading,
            currentFile: "weights", completedBytes: 42, totalBytes: 100,
            currentFileCompletedBytes: 42, currentFileTotalBytes: 50,
            bytesPerSecond: 2, estimatedSecondsRemaining: 29, retryCount: 0,
            completedFileCount: 0, totalFileCount: 2, message: nil)
        #expect(ModelDownloadDisplayFormatting.indicatorMessage(progress, modelName: "Bodhan Core Lite")
            == "Downloading Bodhan Core Lite · 42% · ~29s left")
        let preparing = progress.replacing(phase: .preparing, message: "Warming up Bodhan Core Lite…")
        #expect(ModelDownloadDisplayFormatting.indicatorMessage(preparing, modelName: "Bodhan Core Lite")
            == "Warming up Bodhan Core Lite…")
        let unknown = ModelDownloadProgress(modelID: "test", phase: .downloading,
            currentFile: "weights", completedBytes: 42, totalBytes: nil,
            currentFileCompletedBytes: 42, currentFileTotalBytes: 50,
            bytesPerSecond: 2, estimatedSecondsRemaining: 4, retryCount: 0,
            completedFileCount: 0, totalFileCount: 2, message: nil)
        #expect(ModelDownloadDisplayFormatting.indicatorMessage(unknown, modelName: "Model") == "Downloading Model")
    }

    @Test("A running download on the practice step is a plain line and paused or failed cases keep the warning")
    func runningPracticeDownloadReadsPlain() {
        #expect(OnboardingView.practiceShowsPlainDownloadMessage(showsDownload: true, download: .downloading))
        #expect(!OnboardingView.practiceShowsPlainDownloadMessage(showsDownload: true, download: .paused))
        #expect(!OnboardingView.practiceShowsPlainDownloadMessage(showsDownload: true, download: .failed))
        #expect(!OnboardingView.practiceShowsPlainDownloadMessage(showsDownload: true, download: .preparing))
        #expect(!OnboardingView.practiceShowsPlainDownloadMessage(showsDownload: true, download: .ready))
        #expect(!OnboardingView.practiceShowsPlainDownloadMessage(showsDownload: false, download: .downloading))
    }

    @Test("The setup rail keeps the last step clear of the privacy line in a capped window")
    func setupRailKeepsPrivacyRoom() throws {
        let source = try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/design-system/molecules/setup-steps.swift"), encoding: .utf8)
        #expect(source.contains("Spacer(minLength: rem(Metrics.privacyLeastGap))"))
        #expect(source.contains("Color.clear.frame(minHeight: rem(Metrics.privacyLeastFoot), maxHeight: rem(Metrics.privacyFoot))"))
        #expect(source.contains("Color.clear.frame(height: rem(Metrics.brandToSetupSpacing))"))
        #expect(!source.contains("privacyBottomPadding"))
    }
}

@Suite("Setup sheet alignment")
struct SetupSheetAlignmentTests {
    private func source(_ relative: String) throws -> String {
        try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/" + relative), encoding: .utf8)
    }

    @Test("The source picker cards and its cue start on the sheet inset and its title takes the primary ink")
    func sourcePickerStartsOnTheSheetInset() throws {
        let source = try source("meeting-screen-source-picker.swift")
        #expect(source.contains(".padding(.horizontal, -MeetingScreenSourcePickerMetrics.gridInset)"))
        #expect(source.contains(".foregroundStyle(TranscriberTheme.textPrimary)"))
    }

    @Test("Show full prompt starts on the prompt text line and editing a preset names the change")
    func cleanupPromptStartsOnTheTextLine() throws {
        let source = try source("transcript-cleanup-prompts-manager-view.swift")
        #expect(source.contains(".padding(.leading, -TranscriberTheme.spacing8)"))
        #expect(source.contains("TranscriptCleanupPromptsManagerLogic.detail(editing: editingPromptID != nil)"))
        #expect(TranscriptCleanupPromptsManagerLogic.detail(editing: true)
            == "Change the name or the prompt of this preset.")
        #expect(TranscriptCleanupPromptsManagerLogic.detail(editing: false)
            == TranscriptCleanupPromptsManagerLogic.detail)
    }
}
