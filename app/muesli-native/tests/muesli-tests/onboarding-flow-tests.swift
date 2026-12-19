// ───────────────────────────────────────────────────────────────
// MODULE: Onboarding Flow Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import MuesliCore
import Testing
@testable import MuesliNativeApp

@Suite("OnboardingFlow")
struct OnboardingFlowTests {
    @Test("Steps scroll above actual size and the shared access view always scrolls for four rows")
    func stepsScrollOnlyWhenZoomed() {
        let accessSteps = [OnboardingFlow.permissionsStep, OnboardingFlow.meetingsStep]
        for step in 0...6 {
            let expectedAtActualSize = accessSteps.contains(step)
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
        #expect(OnboardingFlow.orderedSteps(for: .voiceNotes) == [0, 1, 2, 3, 5, 6])
    }

    @Test("dictation orders the six step dictation-only flow")
    func dictationOrderedSteps() {
        #expect(OnboardingFlow.orderedSteps(for: .dictation) == [0, 1, 2, 3, 5, 6])
    }

    @Test("meetings orders the five step meetings-only flow with the shared access pair")
    func meetingsOrderedSteps() {
        #expect(OnboardingFlow.orderedSteps(for: .meetings) == [0, 1, 3, 4, 6])
    }

    @Test("dictation and meetings orders all seven steps in six views")
    func dictationAndMeetingsOrderedSteps() {
        #expect(OnboardingFlow.orderedSteps(for: .dictationAndMeetings) == [0, 1, 2, 3, 4, 5, 6])
    }

    @Test("multi-select unions include every required workflow step")
    func multiSelectUnionOrderedSteps() {
        #expect(OnboardingFlow.orderedSteps(for: .voiceNotesAndMeetings) == [0, 1, 2, 3, 4, 5, 6])
        #expect(OnboardingFlow.orderedSteps(for: .voiceNotesAndDictation) == [0, 1, 2, 3, 5, 6])
        #expect(OnboardingFlow.orderedSteps(for: .everything) == [0, 1, 2, 3, 4, 5, 6])
    }

    @Test("seven steps map to six views and the shared access view covers both rows")
    func sevenStepsInSixViews() {
        let kinds = Set((0...6).map { OnboardingFlow.view(for: $0) })
        #expect(kinds.count == 6)
        #expect(OnboardingFlow.view(for: OnboardingFlow.permissionsStep) == .access)
        #expect(OnboardingFlow.view(for: OnboardingFlow.meetingsStep) == .access)
        #expect(OnboardingFlow.view(for: OnboardingFlow.dictationTestStep) == .tryIt)
        #expect(OnboardingFlow.view(for: OnboardingFlow.finishStep) == .finish)
    }

    @Test("the shared Permissions and Meetings view counts as 4–5 of 7")
    func sharedViewCount() {
        let model = OnboardingFlow.setupStepsModel(for: .dictationAndMeetings, currentStep: OnboardingFlow.permissionsStep)
        #expect(model.countLabel == "4–5 of 7")
        #expect(model.status(for: .permissions) == .current)
        #expect(model.status(for: .meetings) == .current)
        #expect(model.status(for: .shortcut) == .completed)
        #expect(model.status(for: .dictationTest) == .upcoming)
        let meetingsStepModel = OnboardingFlow.setupStepsModel(for: .dictationAndMeetings, currentStep: OnboardingFlow.meetingsStep)
        #expect(meetingsStepModel.countLabel == "4–5 of 7")
        #expect(meetingsStepModel.status(for: .permissions) == .current)
        #expect(meetingsStepModel.status(for: .meetings) == .current)
    }

    @Test("meetings-only steps count 3–4 of 5 on the shared view")
    func meetingsOnlySharedCount() {
        let model = OnboardingFlow.setupStepsModel(for: .meetings, currentStep: OnboardingFlow.permissionsStep)
        #expect(model.activeSteps == [.welcome, .model, .permissions, .meetings, .finish])
        #expect(model.countLabel == "3–4 of 5")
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
        #expect(OnboardingFlow.normalizedStep(99, for: .dictation) == 6)
        #expect(OnboardingFlow.normalizedStep(5, for: .voiceNotes) == 5)
    }

    @Test("advancing past the shared view skips both rows and Back returns to it")
    func advanceAndBackAcrossSharedView() {
        #expect(OnboardingFlow.nextStep(after: OnboardingFlow.permissionsStep, for: .dictationAndMeetings) == OnboardingFlow.dictationTestStep)
        #expect(OnboardingFlow.nextStep(after: OnboardingFlow.meetingsStep, for: .dictationAndMeetings) == OnboardingFlow.dictationTestStep)
        #expect(OnboardingFlow.nextStep(after: OnboardingFlow.permissionsStep, for: .meetings) == OnboardingFlow.finishStep)
        #expect(OnboardingFlow.previousStep(before: OnboardingFlow.dictationTestStep, for: .dictationAndMeetings) == OnboardingFlow.meetingsStep)
    }

    @Test("Set up later continues to the next active step or Finish without ending setup")
    func setUpLaterDestination() {
        #expect(OnboardingFlow.setUpLaterDestination(from: OnboardingFlow.permissionsStep, for: .dictationAndMeetings) == OnboardingFlow.dictationTestStep)
        #expect(OnboardingFlow.setUpLaterDestination(from: OnboardingFlow.meetingsStep, for: .meetings) == OnboardingFlow.finishStep)
        #expect(OnboardingFlow.setUpLaterDestination(from: OnboardingFlow.permissionsStep, for: .dictation) == OnboardingFlow.dictationTestStep)
    }

    @Test("Back stays available from every step after Welcome, even after the test succeeds")
    func canGoBack() {
        #expect(!OnboardingFlow.canGoBack(from: OnboardingFlow.Step.welcome.rawValue, useCase: .dictationAndMeetings))
        #expect(OnboardingFlow.canGoBack(from: OnboardingFlow.finishStep, useCase: .dictationAndMeetings))
        #expect(OnboardingFlow.canGoBack(
            from: OnboardingFlow.Step.dictationTest.rawValue,
            useCase: .dictation,
            dictationTestSucceeded: true
        ))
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

    @Test("completed permission steps do not auto-advance again on re-entry")
    func completedPermissionStepDoesNotAutoAdvanceAgain() {
        let resumedAfterPermissions = OnboardingFlow.hasCompletedPermissionsStep(
            resumingAt: OnboardingFlow.dictationTestStep
        )
        let resumedAtPermissions = OnboardingFlow.hasCompletedPermissionsStep(
            resumingAt: OnboardingFlow.permissionsStep
        )
        let resumedAtMeetings = OnboardingFlow.hasCompletedPermissionsStep(
            resumingAt: OnboardingFlow.meetingsStep
        )
        let schedulesAfterCompletion = OnboardingFlow.shouldSchedulePermissionAdvance(
            currentStep: OnboardingFlow.permissionsStep,
            requiredPermissionsGranted: true,
            hasCompletedPermissionsStep: true,
            hasScheduledTask: false
        )
        let schedulesInitialCompletion = OnboardingFlow.shouldSchedulePermissionAdvance(
            currentStep: OnboardingFlow.permissionsStep,
            requiredPermissionsGranted: true,
            hasCompletedPermissionsStep: false,
            hasScheduledTask: false
        )
        let schedulesOnMeetings = OnboardingFlow.shouldSchedulePermissionAdvance(
            currentStep: OnboardingFlow.meetingsStep,
            requiredPermissionsGranted: true,
            hasCompletedPermissionsStep: false,
            hasScheduledTask: false
        )

        #expect(resumedAfterPermissions)
        #expect(!resumedAtPermissions)
        #expect(!resumedAtMeetings)
        #expect(!schedulesAfterCompletion)
        #expect(schedulesInitialCompletion)
        #expect(schedulesOnMeetings)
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
}
