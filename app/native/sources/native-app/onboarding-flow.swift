// ───────────────────────────────────────────────────────────────
// MODULE: Onboarding Flow
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

enum OnboardingFlow {
    struct UseCaseSelectionState: Equatable {
        let selectedUseCase: OnboardingUseCase
        let selectionBeforeEverything: OnboardingUseCase?
    }

    enum PermissionAdvanceAction: Equatable {
        case restartForDictationTest
        case finish
        case next
    }

    enum DictationTestMonitorAction: Equatable {
        case start
        case stop(cancelTestDictation: Bool)
        case none
    }

    enum ViewKind: Equatable {
        case welcome
        case model
        case hotkey
        case access
        case tryIt
        case calendar
        case finish
    }

    enum Step: Int, CaseIterable {
        case welcome = 0
        case model = 1
        case hotkey = 2
        case permissions = 3
        case meetings = 4
        case dictationTest = 5
        case calendar = 6
        case finish = 7
    }

    static let modelStep = Step.model.rawValue
    static let permissionsStep = Step.permissions.rawValue
    static let meetingsStep = Step.meetings.rawValue
    static let dictationTestStep = Step.dictationTest.rawValue
    static let calendarStep = Step.calendar.rawValue
    static let finishStep = Step.finish.rawValue

    /// Reconfirm a restored model whenever sanitization replaces it, without skipping
    /// earlier setup steps or discarding the permission gate for unchanged selections.
    static func modelGatedResumeStep(
        requestedStep: Int,
        initialBackend: BackendOption,
        resolvedBackend: BackendOption,
        currentOSVersion: OperatingSystemVersion = BackendOption.currentOSVersion
    ) -> Int {
        let mustChooseModel = resolvedBackend != initialBackend
            || !initialBackend.isCompatible(currentOSVersion: currentOSVersion)
        return mustChooseModel && requestedStep > Step.model.rawValue
            ? Step.model.rawValue : requestedStep
    }

    static func hasCompletedPermissionsStep(resumingAt step: Int) -> Bool {
        step > Step.meetings.rawValue
    }

    static func toggling(
        _ capability: OnboardingCapability,
        in state: UseCaseSelectionState
    ) -> UseCaseSelectionState {
        UseCaseSelectionState(
            selectedUseCase: state.selectedUseCase.toggling(capability),
            selectionBeforeEverything: nil
        )
    }

    static func togglingEverything(in state: UseCaseSelectionState) -> UseCaseSelectionState {
        if state.selectedUseCase == .everything {
            guard let previousSelection = state.selectionBeforeEverything else { return state }
            return UseCaseSelectionState(
                selectedUseCase: previousSelection,
                selectionBeforeEverything: nil
            )
        }
        return UseCaseSelectionState(
            selectedUseCase: .everything,
            selectionBeforeEverything: state.selectedUseCase
        )
    }

    static func permissionAdvanceAction(
        for useCase: OnboardingUseCase,
        currentStepIndex: Int,
        orderedStepCount: Int,
        hasCompletedPermissionsStep: Bool = false
    ) -> PermissionAdvanceAction {
        if hasCompletedPermissionsStep {
            return currentStepIndex == orderedStepCount - 1 ? .finish : .next
        }
        if useCase.includesPushToTalk { return .restartForDictationTest }
        if currentStepIndex == orderedStepCount - 1 { return .finish }
        return .next
    }

    static func shouldReclassifyVoiceNotesAsDictation(
        previousUseCase: OnboardingUseCase,
        permissions: OnboardingPermissionSnapshot
    ) -> Bool {
        previousUseCase == .voiceNotes
            && OnboardingPermissionGate.hasRequiredDictationPermissions(permissions)
    }

    static func shouldStartDictationTestMonitor(
        currentStep: Int,
        dictationTestStep: Int,
        modelReady: Bool
    ) -> Bool {
        modelReady && currentStep >= dictationTestStep
    }

    static func dictationTestMonitorAction(
        currentStep: Int,
        dictationTestStep: Int,
        modelReady: Bool,
        monitorActive: Bool,
        dictationTesting: Bool
    ) -> DictationTestMonitorAction {
        guard currentStep >= dictationTestStep else { return .none }
        guard currentStep == dictationTestStep else {
            return monitorActive ? .stop(cancelTestDictation: dictationTesting) : .none
        }
        guard modelReady else {
            return .stop(cancelTestDictation: dictationTesting)
        }
        return monitorActive ? .none : .start
    }

    static func orderedSteps(for useCase: OnboardingUseCase) -> [Int] {
        var steps = [Step.welcome.rawValue, Step.model.rawValue]
        if useCase.includesPushToTalk {
            steps.append(Step.hotkey.rawValue)
        }
        if useCase.includesPushToTalk || useCase.includesMeetings {
            steps.append(Step.permissions.rawValue)
            if useCase.includesMeetings {
                steps.append(Step.meetings.rawValue)
            }
        }
        if useCase.includesPushToTalk {
            steps.append(Step.dictationTest.rawValue)
        }
        // After Try it, because the permission restart returns to that step.
        if useCase.includesMeetings {
            steps.append(Step.calendar.rawValue)
        }
        steps.append(Step.finish.rawValue)
        return steps
    }

    static func normalizedStep(_ step: Int, for useCase: OnboardingUseCase) -> Int {
        let steps = orderedSteps(for: useCase)
        if steps.contains(step) { return step }
        return steps.first { $0 > step } ?? steps.last ?? Step.welcome.rawValue
    }

    static func stepIndex(_ step: Int, for useCase: OnboardingUseCase) -> Int {
        orderedSteps(for: useCase).firstIndex(of: step) ?? 0
    }

    static func view(for step: Int) -> ViewKind {
        switch Step(rawValue: step) {
        case .welcome: return .welcome
        case .model: return .model
        case .hotkey: return .hotkey
        case .permissions, .meetings: return .access
        case .dictationTest: return .tryIt
        case .calendar: return .calendar
        case .finish: return .finish
        case nil: return .welcome
        }
    }

    static func setupStep(for step: Int) -> TranscriberSetupStep {
        switch Step(rawValue: step) {
        case .welcome: return .welcome
        case .model: return .model
        case .hotkey: return .shortcut
        case .permissions: return .permissions
        case .meetings: return .meetings
        case .dictationTest: return .dictationTest
        case .calendar: return .calendar
        case .finish: return .finish
        case nil: return .welcome
        }
    }

    static func setupSteps(for useCase: OnboardingUseCase) -> [TranscriberSetupStep] {
        orderedSteps(for: useCase).map(setupStep(for:))
    }

    static func setupStepsModel(for useCase: OnboardingUseCase, currentStep: Int) -> TranscriberSetupStepsModel {
        let normalized = normalizedStep(currentStep, for: useCase)
        return TranscriberSetupStepsModel(
            activeSteps: setupSteps(for: useCase),
            currentStep: setupStep(for: normalized)
        )
    }

    static func nextStep(after step: Int, for useCase: OnboardingUseCase) -> Int? {
        let steps = orderedSteps(for: useCase)
        if view(for: step) == .access {
            return steps.first { $0 > Step.meetings.rawValue }
        }
        guard let index = steps.firstIndex(of: step), index + 1 < steps.count else { return nil }
        return steps[index + 1]
    }

    static func previousStep(before step: Int, for useCase: OnboardingUseCase) -> Int? {
        let steps = orderedSteps(for: useCase)
        guard let index = steps.firstIndex(of: step), index > 0 else { return nil }
        let currentView = view(for: step)
        return steps[..<index].last { view(for: $0) != currentView }
    }

    static func setUpLaterDestination(from step: Int, for useCase: OnboardingUseCase) -> Int {
        let steps = orderedSteps(for: useCase)
        return steps.first { $0 > Step.meetings.rawValue } ?? Step.finish.rawValue
    }

    /// Meetings, which carries every activity in its scope menu, and Dictations when the use
    /// case records no meetings, so the first page holds what was set up.
    static func completionTab(for useCase: OnboardingUseCase) -> DashboardTab {
        useCase.includesMeetings ? .meetings : .dictations
    }
}
