// ───────────────────────────────────────────────────────────────
// MODULE: Onboarding View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AVFoundation
import ApplicationServices
import EventKit
import SwiftUI
import TranscriberCore

// MARK: - 1. ONBOARDING VIEW
/// The arrow keys choose between the two speech models, unless a modifier turns the press into
/// another command the person expects.
enum OnboardingModelArrowLogic {
    static let blockingModifiers: NSEvent.ModifierFlags = [.command, .option, .control, .shift]

    static func target(for direction: MoveCommandDirection,
                       modifiers: NSEvent.ModifierFlags) -> BackendOption? {
        guard modifiers.intersection(blockingModifiers).isEmpty else { return nil }
        switch direction {
        case .left, .up: return .parakeetUnified
        case .right, .down: return .parakeetMultilingual
        @unknown default: return nil
        }
    }
}

struct OnboardingView: View {
    let controller: TranscriberController
    let appState: AppState
    private let fixture: OnboardingRenderFixture?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var analytics: AnalyticsAttempt?
    @State private var currentStep: Int
    @State private var userName: String
    @FocusState private var nameFieldFocused: Bool
    @State private var selectedUseCase: OnboardingUseCase
    @State private var selectedBackend: BackendOption
    @State private var selectedCohereLanguage: CohereTranscribeLanguage
    @State private var selectionBeforeEverything: OnboardingUseCase?
    @State private var meetingStartChoice: OnboardingMeetingStartChoice
    @State private var calendarPermission: CalendarPermissionState

    // Permission states
    @State private var micGranted: Bool
    @State private var accessibilityGranted: Bool
    @State private var inputMonitoringGranted: Bool
    @State private var screenRecordingGranted: Bool
    @State private var systemAudioGranted: Bool
    @State private var systemAudioPermission = SystemAudioPermissionCheck()
    @State private var permissionPollTimer: Timer?
    @State private var grantingPermissionKind: OnboardingPermissionRowModel.Kind?
    @State private var waitingPermissionKind: OnboardingPermissionRowModel.Kind?
    @State private var hasCompletedPermissionsStep: Bool
    /// The access step's height at the usual gaps, and the room the step area has for it.
    @State private var accessRegularHeight: CGFloat = 0
    @State private var stepAreaHeight: CGFloat = 0

    // Shortcut recorder
    @State private var selectedHotkey: HotkeyConfig
    @State private var hotkeyCaptureState: HotkeyShortcutCaptureState
    @State private var shortcutPressedKeyCodes: Set<UInt16> = []
    @State private var shortcutPreviewKeyCode: UInt16?
    @State private var recordingHotkey = false
    @State private var hasCapturedShortcut: Bool
    @State private var hotkeyEventMonitor: Any?

    // Model download
    @State private var isModelStillDownloading = false
    @State private var modelReadyBackend: BackendOption?
    @State private var modelDownloadBackend: BackendOption?
    @State private var modelDownloadTask: Task<Void, Never>?
    @State private var modelDownloadGeneration = UUID()
    @State private var modelDownloadProgress: Double?
    @State private var modelDownloadSnapshot: ModelDownloadProgress?
    @State private var isModelPreparingAfterDownload = false
    @State private var modelDownloadStatus: String?
    @State private var modelDownloadError: String?
    @State private var isModelPaused = false

    // Practice dictation
    @State private var practicePhase: OnboardingPracticePhase = .idle
    @State private var practiceElapsed = 0
    @State private var practiceTranscript = ""
    @State private var practicePartial = ""
    @State private var practiceWaveformLevels: [Double] = []
    @State private var practiceTimer: Timer?
    @State private var practiceStartedAt: Date?
    @State private var microphoneDeviceName: String
    @State private var isDictationTesting = false
    @State private var isDictationTestMonitorActive = false
    @State private var hasFinishedOnboarding = false

    static let permissionsStep = OnboardingFlow.permissionsStep
    static let dictationTestStep = OnboardingFlow.dictationTestStep

    private var isFixture: Bool { fixture != nil }

    /// What decides which speech models this Mac can run.
    private var modelOSVersion: OperatingSystemVersion {
        fixture?.osVersion ?? BackendOption.currentOSVersion
    }

    private var orderedSteps: [Int] {
        OnboardingFlow.orderedSteps(for: selectedUseCase)
    }

    private var currentStepIndex: Int {
        OnboardingFlow.stepIndex(currentStep, for: selectedUseCase)
    }

    private var totalSteps: Int {
        orderedSteps.count
    }

    private var viewKind: OnboardingFlow.ViewKind {
        OnboardingFlow.view(for: currentStep)
    }

    private var welcomeCanContinue: Bool {
        OnboardingSetupState.canContinueFromWelcome(name: userName)
    }

    private var selectedModelReady: Bool {
        modelReadyBackend == selectedBackend && !isModelStillDownloading && modelDownloadError == nil
    }

    private var currentPermissionSnapshot: OnboardingPermissionSnapshot {
        OnboardingPermissionSnapshot(
            microphone: micGranted,
            accessibility: accessibilityGranted,
            inputMonitoring: inputMonitoringGranted,
            systemAudio: systemAudioGranted,
            screenRecording: screenRecordingGranted
        )
    }

    private var requiredPermissionsGranted: Bool {
        guard !systemAudioPermission.isChecking else { return false }
        return OnboardingPermissionGate.hasRequiredPermissions(
            currentPermissionSnapshot,
            for: selectedUseCase,
            useCoreAudioTap: appState.config.useCoreAudioTap
        )
    }

    private var accessContinueEnabled: Bool {
        fixture?.permissionContinueEnabled ?? requiredPermissionsGranted
    }

    init(
        controller: TranscriberController,
        appState: AppState,
        initialStep: Int = 0,
        initialUserName: String = "",
        initialBackend: BackendOption = BackendOption.onboardingDefault,
        initialCohereLanguage: CohereTranscribeLanguage = CohereTranscribeLanguage.defaultLanguage,
        initialHotkey: HotkeyConfig = .default,
        initialSystemAudioRequested: Bool = false,
        initialUseCase: OnboardingUseCase = .dictation,
        initialMeetingStartChoice: OnboardingMeetingStartChoice = .askMe,
        initialModelDownloadProgress: Double? = nil,
        initialModelDownloadStatus: String? = nil,
        fixture: OnboardingRenderFixture? = nil
    ) {
        self.controller = controller
        self.appState = appState
        self.fixture = fixture
        let deviceName = fixture?.microphoneDeviceName
            ?? AVCaptureDevice.default(for: .audio)?.localizedName
            ?? "Microphone"

        if let fixture {
            let effectiveStep = OnboardingFlow.normalizedStep(initialStep, for: fixture.useCase)
            let model = OnboardingSetupState.resolvedOnboardingModel(fixture.backend)
            _currentStep = State(initialValue: effectiveStep)
            _hasCompletedPermissionsStep = State(initialValue: OnboardingFlow.hasCompletedPermissionsStep(resumingAt: effectiveStep))
            _userName = State(initialValue: fixture.userName)
            _selectedUseCase = State(initialValue: fixture.useCase)
            _selectedBackend = State(initialValue: model)
            _selectedCohereLanguage = State(initialValue: fixture.cohereLanguage)
            _selectedHotkey = State(initialValue: fixture.hotkey)
            _meetingStartChoice = State(initialValue: fixture.meetingStartChoice)
            let calendarStatus: EKAuthorizationStatus = fixture.calendarGranted ? .fullAccess : .notDetermined
            _calendarPermission = State(initialValue: CalendarPermissionState(
                readStatus: { calendarStatus }, requestFullAccess: { false }
            ))
            _micGranted = State(initialValue: fixture.permissions.microphone)
            _accessibilityGranted = State(initialValue: fixture.permissions.accessibility)
            _inputMonitoringGranted = State(initialValue: fixture.permissions.inputMonitoring)
            _screenRecordingGranted = State(initialValue: fixture.permissions.screenRecording)
            _systemAudioGranted = State(initialValue: fixture.permissions.systemAudio)
            _modelDownloadSnapshot = State(initialValue: fixture.modelDownloadSnapshot)
            _modelDownloadProgress = State(initialValue: fixture.modelDownloadFallbackProgress)
            _modelDownloadStatus = State(initialValue: fixture.modelDownloadFallbackStatus)
            _modelDownloadError = State(initialValue: fixture.modelDownloadError)
            _isModelPaused = State(initialValue: fixture.isModelPaused)
            _modelReadyBackend = State(initialValue: fixture.modelReady ? model : nil)
            _isModelStillDownloading = State(initialValue: false)
            _practicePhase = State(initialValue: fixture.practicePhase ?? .idle)
            _practiceElapsed = State(initialValue: fixture.practiceElapsedSeconds)
            _practiceTranscript = State(initialValue: fixture.practiceTranscript)
            _practicePartial = State(initialValue: fixture.practiceTranscript)
            if let levels = fixture.waveformLevels {
                _practiceWaveformLevels = State(initialValue: levels)
            } else if fixture.practicePhase == .listening {
                _practiceWaveformLevels = State(initialValue: OnboardingSetupState.fixtureWaveformLevels())
            } else {
                _practiceWaveformLevels = State(initialValue: [])
            }
            _microphoneDeviceName = State(initialValue: deviceName)
            _shortcutPreviewKeyCode = State(initialValue: fixture.pressedShortcutKeyCode)
            _recordingHotkey = State(initialValue: fixture.pressedShortcutKeyCode != nil)
            _hasCapturedShortcut = State(initialValue: fixture.shortcutCaptured)
            _waitingPermissionKind = State(initialValue: fixture.isWaitingForPermission)
            _hotkeyCaptureState = State(initialValue: HotkeyShortcutCaptureState(target: .dictation))
            return
        }

        let initialMicGranted = AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
        let initialAccessibilityGranted = AXIsProcessTrusted()
        let initialInputMonitoringGranted = CGPreflightListenEventAccess()
        let initialScreenRecordingGranted = CGPreflightScreenCaptureAccess()
        let initialPermissions = OnboardingPermissionSnapshot(
            microphone: initialMicGranted,
            accessibility: initialAccessibilityGranted,
            inputMonitoring: initialInputMonitoringGranted,
            systemAudio: initialSystemAudioRequested,
            screenRecording: initialScreenRecordingGranted
        )
        let permissionGatedInitialStep = OnboardingPermissionGate.resumeStep(
            requestedStep: initialStep,
            permissions: initialPermissions,
            useCase: initialUseCase,
            permissionsStep: Self.permissionsStep,
            dictationTestStep: Self.dictationTestStep,
            useCoreAudioTap: appState.config.useCoreAudioTap
        )
        let sanitizedInitialBackend = OnboardingSetupState.resolvedOnboardingModel(initialBackend)
        let modelGatedInitialStep = OnboardingFlow.modelGatedResumeStep(
            requestedStep: permissionGatedInitialStep,
            initialBackend: initialBackend,
            resolvedBackend: sanitizedInitialBackend
        )
        let effectiveInitialStep = OnboardingFlow.normalizedStep(modelGatedInitialStep, for: initialUseCase)

        _currentStep = State(initialValue: effectiveInitialStep)
        _hasCompletedPermissionsStep = State(initialValue: OnboardingFlow.hasCompletedPermissionsStep(resumingAt: effectiveInitialStep))
        _userName = State(initialValue: initialUserName.isEmpty
            ? OnboardingSetupState.initialName(stored: appState.config.userName, macFullName: NSFullUserName())
            : initialUserName)
        _selectedUseCase = State(initialValue: initialUseCase)
        _selectedBackend = State(initialValue: sanitizedInitialBackend)
        _selectedCohereLanguage = State(initialValue: initialCohereLanguage)
        _selectedHotkey = State(initialValue: initialHotkey)
        _hotkeyCaptureState = State(initialValue: HotkeyShortcutCaptureState(target: .dictation))
        _hasCapturedShortcut = State(initialValue: false)
        _meetingStartChoice = State(initialValue: initialMeetingStartChoice)
        _calendarPermission = State(initialValue: CalendarPermissionState())
        _micGranted = State(initialValue: initialMicGranted)
        _accessibilityGranted = State(initialValue: initialAccessibilityGranted)
        _inputMonitoringGranted = State(initialValue: initialInputMonitoringGranted)
        _screenRecordingGranted = State(initialValue: initialScreenRecordingGranted)
        _systemAudioGranted = State(initialValue: initialSystemAudioRequested)
        _modelDownloadProgress = State(initialValue: sanitizedInitialBackend == initialBackend ? initialModelDownloadProgress : nil)
        _modelDownloadStatus = State(initialValue: sanitizedInitialBackend == initialBackend ? initialModelDownloadStatus : nil)
        _microphoneDeviceName = State(initialValue: deviceName)
    }

    /// The shared Permissions and Meetings view can carry four permission rows for a full use
    /// case, so it always scrolls to keep the Meeting setup card and footer reachable. Other
    /// steps scroll only above actual size, when the screen can cap the window while content grows.
    static func stepContentScrolls(zoomFactor: CGFloat, step: Int) -> Bool {
        zoomFactor > 1
            || step == OnboardingFlow.permissionsStep
            || step == OnboardingFlow.meetingsStep
            || step == OnboardingFlow.finishStep
    }

    var body: some View {
        HStack(spacing: 0) {
            TranscriberSetupSteps(model: OnboardingFlow.setupStepsModel(for: selectedUseCase, currentStep: currentStep))
            VStack(alignment: .leading, spacing: 0) {
                stepArea
                    .frame(width: TranscriberTheme.setupContentWidth)
                // The bar's buttons keep the content column, its ground runs to the window's edge.
                footerBar
                    .frame(width: TranscriberTheme.setupContentWidth)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background {
                        ZStack(alignment: .top) {
                            TranscriberTheme.backgroundRaised
                            Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberTheme.hairline)
                        }
                    }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(TranscriberTheme.backgroundBase)
        .preferredColorScheme(.dark)
        .onAppear {
            guard !isFixture else { return }
            if analytics == nil { analytics = AnalyticsAttempt(.onboarding) }
            saveProgress(atStep: currentStep)
        }
        .onDisappear {
            analytics?.finish(controller.appState.config.hasCompletedOnboarding ? .success : .cancelled)
            analytics = nil
        }
        .onChange(of: currentStep) { previous, step in
            guard !isFixture else { return }
            if step > previous {
                let stage: AnalyticsValue
                switch OnboardingFlow.Step(rawValue: previous) {
                case .welcome: stage = .welcome
                case .model: stage = .models
                case .permissions, .meetings, .calendar: stage = .permission
                case .hotkey: stage = .setup
                case .dictationTest: stage = .capture
                case .finish: stage = .generation
                case nil: stage = .unknown
                }
                ProductAnalytics.event(.onboarding, .step_finished, outcome: .success, fields: [.stage: stage])
            }
            saveProgress(atStep: step)
        }
        .onChange(of: userName) { _, _ in
            guard !isFixture else { return }
            saveProgress(atStep: currentStep)
        }
        .onChange(of: selectedUseCase) { previousUseCase, newUseCase in
            if previousUseCase != newUseCase {
                hasCompletedPermissionsStep = false
            }
            if !orderedSteps.contains(currentStep) {
                currentStep = OnboardingFlow.normalizedStep(currentStep, for: selectedUseCase)
            }
            guard !isFixture else { return }
            resetModelDownloadForBackendChange()
            saveProgress(atStep: currentStep)
        }
        .onChange(of: selectedBackend) { _, _ in
            guard !isFixture else { return }
            resetModelDownloadForBackendChange()
            if viewKind == .model {
                ensureModelDownloadStarted()
            }
            saveProgress(atStep: currentStep)
        }
        .onChange(of: selectedCohereLanguage) { _, _ in
            guard !isFixture else { return }
            saveProgress(atStep: currentStep)
        }
        .onChange(of: selectedHotkey) { _, _ in
            guard !isFixture else { return }
            saveProgress(atStep: currentStep)
        }
        .onChange(of: meetingStartChoice) { _, choice in
            guard !isFixture else { return }
            controller.updateConfig { config in
                config.showMeetingDetectionNotification = choice.showsMeetingPrompt
            }
            saveProgress(atStep: currentStep)
        }
        .onChange(of: modelReadyBackend) { _, _ in
            startDictationTestMonitorIfReady()
            resetPracticeAvailabilityIfReady()
        }
        .onChange(of: isModelStillDownloading) { _, _ in
            startDictationTestMonitorIfReady()
            resetPracticeAvailabilityIfReady()
        }
        .font(TranscriberTheme.body())
    }

    // MARK: - 3. CONTENT AND FOOTER

    @ViewBuilder
    private var currentStepContent: some View {
        switch viewKind {
        case .welcome: welcomeView
        case .model: modelView
        case .hotkey: shortcutView
        case .access: accessView
        case .tryIt: tryItView
        case .calendar: calendarView
        case .finish: finishView
        }
    }

    @ViewBuilder
    private var stepArea: some View {
        if Self.stepContentScrolls(zoomFactor: TranscriberTheme.zoom.factor, step: currentStep) {
            GeometryReader { proxy in
                // Rows rest whole above the fixed footer, and a band says when more wait below.
                SidebarFadingScroll(surface: TranscriberTheme.backgroundBase,
                                    cue: .words(leadingInset: TranscriberTheme.spacing32),
                                    keepsSystemScroller: true) {
                    framedStepContent
                        .frame(minHeight: proxy.size.height, alignment: .topLeading)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { stepAreaHeight = $0 }
        } else {
            framedStepContent
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    private var framedStepContent: some View {
        currentStepContent
            .padding(.top, TranscriberTheme.setupContentTopPadding)
            // The last card never rests against the footer's line, also scrolled to its end.
            .padding(.bottom, TranscriberTheme.spacing8)
            .padding(.horizontal, TranscriberTheme.spacing32)
            .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    private func stepHeader(_ title: String, _ subtitle: String) -> some View {
        TranscriberPaneHeader(
            title: title,
            subtitle: subtitle,
            subtitleInk: TranscriberTheme.textSecondary,
            style: .setup
        )
    }

    private var returnRunsPrimary: Bool {
        OnboardingSetupState.returnRunsPrimary(
            view: viewKind,
            holdingShortcutKey: shortcutPreviewKeyCode != nil || !shortcutPressedKeyCodes.isEmpty
        )
    }

    @ViewBuilder
    private var footerBar: some View {
        switch viewKind {
        case .welcome:
            TranscriberActionBar(
                title: "Welcome",
                style: .setup,
                setupPrimaryLabel: "Continue",
                setupPrimaryEnabled: welcomeCanContinue,
                onSetupPrimary: { goToNextStep() },
                setupPrimaryIsDefault: returnRunsPrimary
            )
        case .model:
            TranscriberActionBar(
                title: "Speech model",
                style: .setup,
                setupLeadingLabel: "Back",
                onSetupLeading: { goToPreviousStep() },
                setupPrimaryLabel: "Continue",
                setupPrimaryEnabled: selectedBackend.isCompatible(currentOSVersion: modelOSVersion),
                onSetupPrimary: { goToNextStep() },
                setupPrimaryIsDefault: returnRunsPrimary
            )
        case .hotkey:
            TranscriberActionBar(
                title: "Shortcut",
                style: .setup,
                setupLeadingLabel: "Back",
                onSetupLeading: { goToPreviousStep() },
                setupPrimaryLabel: "Continue",
                onSetupPrimary: { goToNextStep() },
                setupPrimaryIsDefault: returnRunsPrimary
            )
        case .access:
            TranscriberActionBar(
                title: "Access",
                style: .setup,
                setupLeadingLabel: "Back",
                onSetupLeading: { goToPreviousStep() },
                setupQuietLabel: "Set up later",
                onSetupQuiet: { skipPermissions() },
                setupPrimaryLabel: "Continue",
                setupPrimaryEnabled: accessContinueEnabled,
                onSetupPrimary: { advancePastPermissions() },
                setupPrimaryIsDefault: returnRunsPrimary
            )
        case .tryIt:
            let footer = OnboardingSetupState.practiceFooter(for: effectivePracticePhase)
            TranscriberActionBar(
                title: "Try dictation",
                style: .setup,
                setupLeadingLabel: "Back",
                onSetupLeading: { goToPreviousStep() },
                setupPrimaryLabel: footer.label,
                onSetupPrimary: { goToNextStep() },
                setupPrimaryKind: footer.kind,
                setupPrimaryIsDefault: returnRunsPrimary
            )
        case .calendar:
            let footer = OnboardingSetupState.calendarFooter(granted: calendarPermission.granted)
            TranscriberActionBar(
                title: "Calendar",
                style: .setup,
                setupLeadingLabel: "Back",
                onSetupLeading: { goToPreviousStep() },
                setupPrimaryLabel: footer.label,
                onSetupPrimary: { goToNextStep() },
                setupPrimaryKind: footer.kind,
                setupPrimaryIsDefault: returnRunsPrimary
            )
        case .finish:
            TranscriberActionBar(
                title: "Finish",
                style: .setup,
                setupLeadingLabel: "Back",
                onSetupLeading: { goToPreviousStep() },
                setupPrimaryLabel: completionButtonTitle,
                setupPrimaryShowsArrow: false,
                onSetupPrimary: { finishOnboarding() },
                setupPrimaryIsDefault: returnRunsPrimary
            )
        }
    }

    // MARK: - 4. NAVIGATION AND PROGRESS

    private func goToNextStep() {
        if let next = OnboardingFlow.nextStep(after: currentStep, for: selectedUseCase) {
            TranscriberMotion.perform(TranscriberMotion.navigation) {
                currentStep = next
            }
        }
    }

    private func goToPreviousStep() {
        if let previous = OnboardingFlow.previousStep(before: currentStep, for: selectedUseCase) {
            TranscriberMotion.perform(TranscriberMotion.navigation) {
                currentStep = previous
            }
        }
    }

    private func goToStep(_ step: Int) {
        TranscriberMotion.perform(TranscriberMotion.navigation) {
            currentStep = OnboardingFlow.normalizedStep(step, for: selectedUseCase)
        }
    }

    private func saveProgress(atStep step: Int? = nil) {
        guard !hasFinishedOnboarding else { return }
        let progress = OnboardingProgress(
            currentStep: step ?? currentStep,
            userName: userName,
            selectedBackendKey: selectedBackend.backend,
            selectedModelKey: selectedBackend.model,
            selectedCohereLanguageCode: selectedCohereLanguage.rawValue,
            hotkey: selectedHotkey,
            systemAudioRequested: systemAudioGranted,
            onboardingUseCaseRawValue: selectedUseCase.rawValue,
            meetingStartChoice: meetingStartChoice,
            modelDownloadProgress: modelDownloadProgress,
            modelDownloadStatus: modelDownloadStatus
        )
        OnboardingProgress.save(progress)
    }

    private func saveProgressAndRestart() {
        controller.confirmPermissionRestart(onboarding: true, beforeRestart: {
            saveProgress(atStep: Self.dictationTestStep)
        }, onLater: {
            hasCompletedPermissionsStep = false
        })
    }

    // MARK: - 5. WELCOME

    private var welcomeView: some View {
        VStack(alignment: .leading, spacing: 0) {
            stepHeader(
                "Welcome to \(AppIdentity.displayName)",
                "Turn conversations into notes and dictate into any app on your Mac."
            )
            Color.clear.frame(height: TranscriberTheme.spacing32)
            Text("Your name")
                .font(TranscriberTheme.captionSemibold())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .modifier(SidebarWholeRow(room: TranscriberTheme.spacing8 + rem(TranscriberFieldStyle.SetupMetrics.fieldHeight)))
            Color.clear.frame(height: TranscriberTheme.spacing8)
            TextField("", text: $userName)
                .textFieldStyle(.plain)
                .focused($nameFieldFocused)
                .transcriberField(
                    "Enter your name",
                    value: userName,
                    isFocused: nameFieldFocused,
                    leadingSymbol: "person",
                    font: TranscriberTheme.bodyMedium(),
                    accessibilityLabel: "Your name",
                    leadingSymbolSize: TranscriberFieldStyle.SetupMetrics.leadingSymbolSize,
                    leadingSymbolInk: TranscriberTheme.textSecondary,
                    contentSpacing: TranscriberFieldStyle.SetupMetrics.contentSpacing,
                    minHeight: TranscriberFieldStyle.SetupMetrics.fieldHeight,
                    horizontalPadding: TranscriberFieldStyle.SetupMetrics.horizontalPadding
                )
                .modifier(SidebarWholeRow())
            Color.clear.frame(height: TranscriberTheme.spacing24)
            HStack(spacing: TranscriberTheme.spacing8) {
                Text("What will you use it for?")
                    .font(TranscriberTheme.headline())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                Spacer(minLength: 0)
                Text("Select all that apply")
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.listAsh)
            }
            .modifier(SidebarWholeRow())
            Color.clear.frame(height: TranscriberTheme.spacing12)
            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: TranscriberTheme.spacing12),
                    GridItem(.flexible(), spacing: TranscriberTheme.spacing12),
                ],
                spacing: TranscriberTheme.spacing12
            ) {
                ForEach(OnboardingSetupState.welcomeCards) { card in
                    welcomeCard(card)
                        .modifier(SidebarWholeRow())
                }
            }
        }
        .onAppear { nameFieldFocused = true }
    }

    private func welcomeCard(_ card: OnboardingWelcomeCard) -> some View {
        let selected = card.isSelected(for: selectedUseCase)
        return Button {
            toggleWelcomeCard(card)
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center, spacing: TranscriberTheme.spacing8) {
                    TranscriberIcon(card.icon, size: TranscriberTheme.glyphLarge)
                        .transcriberCardInk(selected ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
                    Spacer(minLength: 0)
                    welcomeCheckbox(selected: selected)
                }
                Color.clear.frame(height: TranscriberTheme.spacing12)
                Text(card.title)
                    .font(TranscriberTheme.headline())
                    .transcriberCardInk(TranscriberTheme.textPrimary)
                Color.clear.frame(height: TranscriberTheme.spacing4)
                Text(card.subtitle)
                    .font(TranscriberTheme.caption())
                    .transcriberCardInk(TranscriberTheme.textSecondary)
            }
            .padding(.vertical, TranscriberTheme.setupCardVerticalPadding)
            .padding(.horizontal, TranscriberTheme.spacing16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(TranscriberSelectableCardStyle(isSelected: selected))
        .accessibilityAddTraits(selected ? [.isSelected] : [])
        .accessibilityValue(selected ? "Selected" : "Not selected")
    }

    private func welcomeCheckbox(selected: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: TranscriberTheme.setupCheckboxCorner)
                .fill(selected ? TranscriberTheme.accent : TranscriberTheme.backgroundBase)
            RoundedRectangle(cornerRadius: TranscriberTheme.setupCheckboxCorner)
                .strokeBorder(selected ? TranscriberTheme.accent : TranscriberTheme.borderStrong,
                              lineWidth: TranscriberTheme.hairline)
            if selected {
                TranscriberIcon(.check, size: TranscriberTheme.setupCheckboxCheckSize, weight: .line)
                    .foregroundStyle(TranscriberTheme.onAccent)
            }
        }
        .frame(width: TranscriberTheme.setupCheckboxSize, height: TranscriberTheme.setupCheckboxSize)
        .accessibilityHidden(true)
    }

    private func toggleWelcomeCard(_ card: OnboardingWelcomeCard) {
        switch card.kind {
        case .voiceNotes:
            toggleCapability(.voiceNotes)
        case .dictation:
            toggleCapability(.dictation)
        case .meetings:
            toggleCapability(.meetings)
        case .everything:
            toggleEverything()
        }
    }

    private func toggleCapability(_ capability: OnboardingCapability) {
        applyUseCaseSelection(OnboardingFlow.toggling(
            capability,
            in: OnboardingFlow.UseCaseSelectionState(
                selectedUseCase: selectedUseCase,
                selectionBeforeEverything: selectionBeforeEverything
            )
        ))
    }

    private func toggleEverything() {
        applyUseCaseSelection(OnboardingFlow.togglingEverything(
            in: OnboardingFlow.UseCaseSelectionState(
                selectedUseCase: selectedUseCase,
                selectionBeforeEverything: selectionBeforeEverything
            )
        ))
    }

    private func applyUseCaseSelection(_ state: OnboardingFlow.UseCaseSelectionState) {
        selectedUseCase = state.selectedUseCase
        selectionBeforeEverything = state.selectionBeforeEverything
    }

    // MARK: - 6. SPEECH MODEL

    private var modelDownloadPresentation: OnboardingModelDownloadPresentation {
        OnboardingSetupState.downloadPresentation(
            modelName: selectedBackend.label,
            snapshot: modelDownloadSnapshot,
            fallbackProgress: modelDownloadProgress,
            fallbackStatus: modelDownloadStatus,
            error: modelDownloadError,
            isReady: selectedModelReady,
            isPaused: isModelPaused,
            isPreparing: isModelPreparingAfterDownload
        )
    }

    private var modelView: some View {
        VStack(alignment: .leading, spacing: 0) {
            stepHeader(
                "Choose a speech model",
                "The same model transcribes your meetings and dictation on this Mac."
            )
            Color.clear.frame(height: TranscriberTheme.spacing32)
            HStack(alignment: .top, spacing: TranscriberTheme.spacing12) {
                ForEach(OnboardingSetupState.modelCards(selected: selectedBackend, currentOSVersion: modelOSVersion),
                        id: \.option.model) { card in
                    modelCard(card)
                        .modifier(SidebarWholeRow())
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            Color.clear.frame(height: TranscriberTheme.spacing32)
            downloadBlock
        }
        .onAppear {
            guard !isFixture else { return }
            ensureModelDownloadStarted()
        }
    }

    private func modelCard(_ card: OnboardingModelCardPresentation) -> some View {
        let selected = card.isSelected
        let incompatible = card.incompatibilityReason != nil
        return Button {
            guard !incompatible else { return }
            selectBackend(card.option)
        } label: {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                HStack(alignment: .center, spacing: TranscriberTheme.spacing8) {
                    modelRadio(selected: selected, disabled: incompatible)
                    Text(card.name)
                        .font(TranscriberTheme.headline())
                        .transcriberCardInk(TranscriberTheme.textPrimary)
                    Spacer(minLength: TranscriberTheme.spacing8)
                    Text(card.sizeLabel)
                        .font(TranscriberTheme.captionMedium())
                        .transcriberCardInk(TranscriberTheme.textSecondary)
                }
                if let maker = card.option.maker {
                    Text(maker)
                        .font(TranscriberTheme.caption())
                        .transcriberCardInk(TranscriberTheme.textSecondary)
                        .padding(.leading, TranscriberTheme.setupRadioSize + TranscriberTheme.spacing8)
                }
                Color.clear.frame(height: TranscriberTheme.spacing20)
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                    ForEach(card.features, id: \.text) { feature in
                        HStack(spacing: TranscriberTheme.spacing8) {
                            TranscriberIcon(feature.icon, size: TranscriberTheme.glyphMedium)
                                .transcriberCardInk(TranscriberTheme.textSecondary)
                            Text(feature.text)
                                .font(TranscriberTheme.calloutMedium())
                                .transcriberCardInk(TranscriberTheme.textPrimary)
                        }
                    }
                }
                Color.clear.frame(height: TranscriberTheme.spacing16)
                modelCardFoot(card)
                    .frame(minHeight: rem(OnboardingViewMetrics.modelFootHeight), alignment: .leading)
            }
            .padding(TranscriberTheme.spacing16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .buttonStyle(TranscriberSelectableCardStyle(isSelected: selected))
        .onMoveCommand { direction in
            let modifiers = NSApp.currentEvent?.modifierFlags ?? []
            guard let option = OnboardingModelArrowLogic.target(for: direction, modifiers: modifiers) else { return }
            selectBackend(option)
        }
        .disabled(incompatible)
        .help(card.incompatibilityReason ?? card.name)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
        .accessibilityValue(selected ? "Selected" : "Not selected")
    }

    /// The badge is taller than a footnote line, so both sit in a row of one height.
    @ViewBuilder
    private func modelCardFoot(_ card: OnboardingModelCardPresentation) -> some View {
        if let reason = card.incompatibilityReason {
            Text(reason)
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.destructiveText)
                .fixedSize(horizontal: false, vertical: true)
                .transcriberKeepsInkOnDisabledCard()
        } else if let badge = card.badge {
            TranscriberBadge(text: badge, tone: .neutral, neutralInk: TranscriberTheme.accent)
        } else if let footnote = card.footnote {
            Text(footnote)
                .font(TranscriberTheme.caption())
                .transcriberCardInk(TranscriberTheme.textSecondary)
        }
    }

    private func modelRadio(selected: Bool, disabled: Bool = false) -> some View {
        let mark = disabled ? TranscriberTheme.textTertiary : TranscriberTheme.accent
        return ZStack {
            Circle()
                .strokeBorder(selected ? mark : TranscriberTheme.textTertiary,
                              lineWidth: TranscriberTheme.hairline)
            if selected {
                Circle()
                    .fill(mark)
                    .frame(width: TranscriberTheme.setupRadioDotSize,
                           height: TranscriberTheme.setupRadioDotSize)
            }
        }
        .frame(width: TranscriberTheme.setupRadioSize, height: TranscriberTheme.setupRadioSize)
        .accessibilityHidden(true)
    }

    private func selectBackend(_ option: BackendOption) {
        guard option != selectedBackend else { return }
        selectedBackend = option
    }

    @ViewBuilder
    private var downloadBlock: some View {
        let presentation = modelDownloadPresentation
        switch presentation.phase {
        case .ready:
            HStack(spacing: TranscriberTheme.spacing8) {
                TranscriberIcon(.checkCircle, size: TranscriberTheme.glyphMedium, weight: .state)
                    .foregroundStyle(TranscriberTheme.successText)
                Text(presentation.title)
                    .font(TranscriberTheme.headline())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                Spacer(minLength: 0)
            }
            .modifier(SidebarWholeRow())
        case .failed:
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
                TranscriberNotice(
                    style: .failure,
                    title: presentation.title,
                    message: Self.downloadFailureMessage(
                        detail: presentation.detailLine,
                        incompatibility: selectedBackend.incompatibilityReason(currentOSVersion: modelOSVersion)),
                    actionTitle: "Try again",
                    action: { retryModelDownload() }
                )
                .modifier(SidebarWholeRow())
            }
        case .downloading, .preparing, .paused:
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: TranscriberTheme.spacing8) {
                    TranscriberIcon(.downloadSimple, size: TranscriberTheme.setupDownloadGlyphSize)
                        .foregroundStyle(TranscriberTheme.textSecondary)
                    Text(presentation.title)
                        .font(TranscriberTheme.headline())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                    Spacer(minLength: TranscriberTheme.spacing8)
                    if let percentage = presentation.percentageText {
                        Text(percentage)
                            .font(TranscriberTheme.headline())
                            .foregroundStyle(TranscriberTheme.textPrimary)
                            .monospacedDigit()
                    }
                    if presentation.showsPauseControl {
                        pauseButton(presentation)
                    }
                }
                .modifier(SidebarWholeRow())
                if presentation.phase != .preparing {
                    Color.clear.frame(height: TranscriberTheme.spacing12)
                    downloadProgressLine(presentation)
                }
                Color.clear.frame(height: TranscriberTheme.spacing20)
                Text(presentation.detailLine ?? presentation.title)
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// A model this Mac cannot run states its reason on its card, so the notice under the cards
    /// does not say it again.
    static func downloadFailureMessage(detail: String?, incompatibility: String?) -> String {
        if let detail, detail == incompatibility { return "This Mac cannot run the selected model." }
        return detail ?? "Check your connection and retry."
    }

    /// The track with its bytes and time left, shared by the model step and the Try it card.
    private func downloadProgressLine(_ presentation: OnboardingModelDownloadPresentation,
                                      showsPercentage: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            TranscriberProgressBar(fraction: presentation.fraction ?? 0, label: "Model download")
            Color.clear.frame(height: TranscriberTheme.spacing8)
            HStack(spacing: TranscriberTheme.spacing8) {
                if showsPercentage, let percentage = presentation.percentageText {
                    Text(percentage)
                        .font(TranscriberTheme.captionMedium())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .monospacedDigit()
                }
                Text(presentation.byteProgressLine ?? "")
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .monospacedDigit()
                Spacer(minLength: TranscriberTheme.spacing8)
                Text(presentation.timeLeftLine ?? "")
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .monospacedDigit()
            }
        }
    }

    private func pauseButton(_ presentation: OnboardingModelDownloadPresentation) -> some View {
        Button {
            toggleModelPause()
        } label: {
            HStack(spacing: TranscriberTheme.spacing6) {
                TranscriberIcon(presentation.isPaused ? .play : .pause,
                           size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                if presentation.isPaused, let title = presentation.primaryActionTitle {
                    Text(title)
                        .font(TranscriberTheme.captionSemibold())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                }
            }
            .padding(.horizontal, TranscriberTheme.spacing12)
            .frame(height: TranscriberTheme.controlHeight)
        }
        .buttonStyle(.transcriber(.secondary))
        .help(presentation.isPaused ? "Resume download" : "Pause download")
        .accessibilityLabel(presentation.isPaused ? "Resume download" : "Pause download")
    }

    private func toggleModelPause() {
        if isModelPaused {
            resumeModelDownload()
        } else {
            pauseModelDownload()
        }
    }

    private func pauseModelDownload() {
        isModelPaused = true
        modelDownloadGeneration = UUID()
        modelDownloadTask?.cancel()
        modelDownloadTask = nil
        modelDownloadBackend = nil
        cancelModelDownload(for: selectedBackend)
        isModelStillDownloading = false
        isModelPreparingAfterDownload = false
        if let snapshot = modelDownloadSnapshot {
            modelDownloadSnapshot = snapshot.replacing(phase: .paused, message: "Download paused")
        } else {
            modelDownloadStatus = "Download paused"
        }
    }

    private func resumeModelDownload() {
        isModelPaused = false
        ensureModelDownloadStarted()
    }

    private func retryModelDownload() {
        modelDownloadError = nil
        modelDownloadSnapshot = nil
        isModelPaused = false
        ensureModelDownloadStarted()
    }

    private func ensureModelDownloadStarted() {
        if let reason = selectedBackend.incompatibilityReason() {
            modelDownloadError = reason
            return
        }
        if modelReadyBackend == selectedBackend && modelDownloadBackend != selectedBackend {
            isModelStillDownloading = false
            modelDownloadProgress = 1.0
            isModelPreparingAfterDownload = false
            modelDownloadStatus = "\(selectedBackend.label) ready"
            modelDownloadError = nil
            publishModelPreparationStatus(
                title: "\(selectedBackend.label) ready",
                detail: "Ready for transcription",
                progress: 1.0,
                isPreparing: false,
                isComplete: true
            )
            return
        }

        if modelDownloadTask != nil {
            guard modelDownloadBackend != selectedBackend else {
                isModelStillDownloading = true
                return
            }
            cancelModelDownload(for: modelDownloadBackend)
            modelDownloadGeneration = UUID()
            modelDownloadTask?.cancel()
            modelDownloadTask = nil
            modelDownloadBackend = nil
        }

        let backend = selectedBackend
        let useCase = selectedUseCase
        let generation = UUID()
        let alreadyDownloaded = backend.isDownloaded
        modelDownloadGeneration = generation
        modelDownloadBackend = backend
        isModelStillDownloading = true
        modelDownloadProgress = alreadyDownloaded ? nil : (modelDownloadProgress ?? 0.02)
        isModelPreparingAfterDownload = alreadyDownloaded
        modelDownloadStatus = alreadyDownloaded
            ? "Warming up \(backend.label)..."
            : (modelDownloadStatus ?? initialDownloadStatus(for: backend))
        modelDownloadError = nil
        modelDownloadSnapshot = nil
        publishModelPreparationStatus(
            title: "Preparing \(backend.label)",
            detail: modelDownloadStatus,
            progress: modelDownloadProgress,
            isPreparing: isModelPreparingAfterDownload,
            isComplete: false
        )

        modelDownloadTask = Task {
            defer {
                Task { @MainActor in
                    if modelDownloadGeneration == generation, modelDownloadBackend == backend {
                        modelDownloadTask = nil
                        modelDownloadBackend = nil
                    }
                }
            }
            do {
                try await controller.downloadModelForOnboarding(backend, onboardingUseCase: useCase) { progress, status in
                    Task { @MainActor in
                        guard modelDownloadGeneration == generation,
                              modelDownloadBackend == backend,
                              selectedBackend == backend else { return }
                        applyModelPreparationProgress(progress, status: status, backend: backend, generation: generation)
                    }
                } progressSnapshot: { snapshot in
                    Task { @MainActor in
                        guard modelDownloadGeneration == generation,
                              modelDownloadBackend == backend,
                              selectedBackend == backend else { return }
                        applyModelDownloadSnapshot(snapshot, backend: backend, generation: generation)
                    }
                }
                await MainActor.run {
                    guard modelDownloadGeneration == generation,
                          modelDownloadBackend == backend,
                          selectedBackend == backend else { return }
                    modelReadyBackend = backend
                    modelDownloadProgress = 1.0
                    modelDownloadSnapshot = nil
                    isModelPreparingAfterDownload = false
                    modelDownloadStatus = "\(backend.label) ready"
                    modelDownloadError = nil
                    TranscriberMotion.perform(TranscriberMotion.navigation) { isModelStillDownloading = false }
                    publishModelPreparationStatus(
                        title: "\(backend.label) ready",
                        detail: "Ready for transcription",
                        progress: 1.0,
                        isPreparing: false,
                        isComplete: true
                    )
                    controller.notifyOnboardingModelReady()
                    saveProgress(atStep: currentStep)
                }
            } catch is CancellationError {
                // Backend changes cancel the old task, and the new selection owns the download UI.
            } catch {
                await MainActor.run {
                    guard modelDownloadGeneration == generation,
                          modelDownloadBackend == backend,
                          selectedBackend == backend else { return }
                    modelDownloadError = modelPreparationFailureMessage(for: backend)
                    modelDownloadStatus = backend.isDownloaded ? "Model setup paused" : "Download paused"
                    modelDownloadProgress = nil
                    if let snapshot = modelDownloadSnapshot {
                        modelDownloadSnapshot = snapshot.replacing(phase: .failed, message: modelDownloadError)
                    }
                    isModelPreparingAfterDownload = false
                    isModelStillDownloading = false
                    publishModelPreparationStatus(
                        title: backend.isDownloaded ? "Model setup paused" : "Download paused",
                        detail: modelDownloadError,
                        progress: nil,
                        isPreparing: false,
                        isComplete: false
                    )
                }
                fputs("[transcriber-native] onboarding model download failed: \(error)\n", stderr)
            }
        }
    }

    private func applyModelDownloadSnapshot(
        _ snapshot: ModelDownloadProgress,
        backend: BackendOption,
        generation: UUID
    ) {
        guard modelDownloadGeneration == generation,
              modelDownloadBackend == backend,
              selectedBackend == backend else { return }
        modelDownloadSnapshot = snapshot
        modelDownloadError = nil
        switch snapshot.phase {
        case .downloading:
            isModelStillDownloading = true
            isModelPreparingAfterDownload = false
            if let fraction = snapshot.fractionCompleted {
                modelDownloadProgress = max(modelDownloadProgress ?? 0.02, fraction)
            }
            modelDownloadStatus = OnboardingSetupState.downloadPresentation(
                modelName: backend.label,
                snapshot: snapshot
            ).detailLine
        case .preparing:
            isModelStillDownloading = true
            isModelPreparingAfterDownload = true
            modelDownloadProgress = nil
            modelDownloadStatus = snapshot.message ?? "Preparing \(backend.label)..."
        case .ready:
            modelReadyBackend = backend
            isModelStillDownloading = false
            isModelPreparingAfterDownload = false
            modelDownloadProgress = 1.0
            modelDownloadStatus = snapshot.message ?? "\(backend.label) ready"
        case .paused:
            isModelStillDownloading = false
            isModelPreparingAfterDownload = false
            modelDownloadStatus = snapshot.message ?? "Download paused"
        case .failed:
            isModelStillDownloading = false
            isModelPreparingAfterDownload = false
            modelDownloadError = snapshot.message
            modelDownloadStatus = snapshot.message ?? "Download failed"
        }
        publishModelPreparationStatus(
            title: modelDownloadStatusTitle,
            detail: modelDownloadStatus,
            progress: modelDownloadProgress,
            isPreparing: isModelPreparingAfterDownload,
            isComplete: snapshot.phase == .ready
        )
    }

    private func applyModelPreparationProgress(
        _ progress: Double,
        status: String?,
        backend: BackendOption,
        generation: UUID
    ) {
        guard modelDownloadGeneration == generation,
              modelDownloadBackend == backend,
              selectedBackend == backend else { return }
        let detail = status ?? "Preparing \(backend.label)..."
        let lowercasedDetail = detail.lowercased()
        let isPreparing = lowercasedDetail.contains("compiling")
            || lowercasedDetail.contains("warming")
            || lowercasedDetail.contains("readying")

        modelDownloadError = nil
        isModelStillDownloading = true
        if isPreparing {
            isModelPreparingAfterDownload = true
            modelDownloadStatus = "Optimizing \(backend.label) for this Mac..."
            publishModelPreparationStatus(
                title: "Preparing \(backend.label)",
                detail: modelDownloadStatus,
                progress: nil,
                isPreparing: true,
                isComplete: false
            )
            saveProgress(atStep: currentStep)
            return
        }
        isModelPreparingAfterDownload = false
        let clampedProgress = min(max(progress, 0), 1)
        let currentProgress = modelDownloadProgress ?? 0
        let isZeroReset = clampedProgress <= 0.001 && currentProgress > 0.03
        guard !isZeroReset else { return }
        modelDownloadProgress = max(currentProgress, max(clampedProgress, 0.02))
        modelDownloadStatus = detail
        publishModelPreparationStatus(
            title: "Preparing \(backend.label)",
            detail: detail,
            progress: modelDownloadProgress,
            isPreparing: false,
            isComplete: false
        )
        saveProgress(atStep: currentStep)
    }

    private func resetModelDownloadForBackendChange() {
        cancelModelDownload(for: modelDownloadBackend)
        modelDownloadGeneration = UUID()
        modelDownloadTask?.cancel()
        modelDownloadTask = nil
        modelReadyBackend = nil
        modelDownloadBackend = nil
        modelDownloadProgress = nil
        modelDownloadSnapshot = nil
        isModelPreparingAfterDownload = false
        modelDownloadStatus = nil
        modelDownloadError = nil
        isModelStillDownloading = false
        isModelPaused = false
    }

    private func cancelModelDownload(for backend: BackendOption?) {
        guard let backend else { return }
        Task {
            await ManagedASRModelDownloader.cancel(modelID: backend.model)
        }
    }

    private func initialDownloadStatus(for backend: BackendOption) -> String {
        let size = backend.sizeLabel
            .replacingOccurrences(of: "~", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !size.isEmpty {
            return "0 MB of \(size)"
        }
        return "Starting \(backend.label) download..."
    }

    private func modelPreparationFailureMessage(for backend: BackendOption) -> String {
        backend.isDownloaded
            ? "Model setup failed. Restart \(AppIdentity.displayName) or retry from Models."
            : "Download failed. Check your connection and retry."
    }

    private var modelDownloadStatusTitle: String {
        if modelDownloadError != nil { return "Download failed" }
        if isModelPreparingAfterDownload { return "Preparing \(selectedBackend.label)" }
        if isModelPaused || modelDownloadSnapshot?.phase == .paused { return "Download paused" }
        if modelReadyBackend == selectedBackend { return "\(selectedBackend.label) ready" }
        return "Downloading \(selectedBackend.label)"
    }

    private func publishModelPreparationStatus(
        title: String,
        detail: String?,
        progress: Double?,
        isPreparing: Bool,
        isComplete: Bool
    ) {
        appState.modelPreparationTitle = title
        appState.modelPreparationDetail = detail
        appState.modelPreparationProgress = progress.map { min(max($0, 0), 1) }
        appState.isModelPreparingAfterDownload = isPreparing
        appState.modelPreparationIsComplete = isComplete
        if isComplete {
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(5))
                guard appState.modelPreparationTitle == title,
                      appState.modelPreparationIsComplete else { return }
                appState.modelPreparationTitle = nil
                appState.modelPreparationDetail = nil
                appState.modelPreparationProgress = nil
                appState.isModelPreparingAfterDownload = false
                appState.modelPreparationIsComplete = false
            }
        } else if !isPreparing && progress == nil {
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(12))
                guard appState.modelPreparationTitle == title,
                      appState.modelPreparationProgress == nil,
                      !appState.isModelPreparingAfterDownload,
                      !appState.modelPreparationIsComplete else { return }
                appState.modelPreparationTitle = nil
                appState.modelPreparationDetail = nil
            }
        }
    }

    // MARK: - 7. SHORTCUT

    private var shortcutView: some View {
        VStack(alignment: .leading, spacing: 0) {
            stepHeader(
                "Set your dictation shortcut",
                "Hold a key to dictate. Release it to insert the text at your cursor."
            )
            Color.clear.frame(height: TranscriberTheme.spacing32)
            shortcutRecorderPanel
            Color.clear.frame(height: TranscriberTheme.spacing24)
            Text("Supported keys")
                .font(TranscriberTheme.captionSemibold())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .modifier(SidebarWholeRow(room: TranscriberTheme.setupChipRowGap + TranscriberTheme.compactControlHeight))
            Color.clear.frame(height: TranscriberTheme.setupChipRowGap)
            HStack(spacing: TranscriberTheme.spacing8) {
                ForEach(OnboardingSetupState.supportedKeyChips, id: \.self) { key in
                    TranscriberKeyCap(glyph: key, style: .chip)
                }
            }
            .modifier(SidebarWholeRow())
        }
        .onAppear { startHotkeyRecordingIfNeeded() }
        .onDisappear { stopHotkeyRecording() }
    }

    /// The held key, else the current one. A combination is no single cap, so it marks none.
    private var shortcutCapKeyCode: UInt16? {
        shortcutPreviewKeyCode ?? (selectedHotkey.isCombination ? nil : selectedHotkey.keyCode)
    }

    private var pressedCapIndex: Int? {
        OnboardingSetupState.pressedCapIndex(for: shortcutPreviewKeyCode)
    }

    /// The current or saved key, marked by its edge while no key is held.
    private var chosenCapIndex: Int? {
        guard shortcutPreviewKeyCode == nil else { return nil }
        return OnboardingSetupState.pressedCapIndex(for: shortcutCapKeyCode)
    }

    private var shortcutFace: OnboardingShortcutFace {
        OnboardingSetupState.shortcutFace(
            previewKeyCode: shortcutPreviewKeyCode,
            hasCapturedShortcut: hasCapturedShortcut,
            hotkey: selectedHotkey
        )
    }

    private var shortcutRecorderPanel: some View {
        let face = shortcutFace
        return TranscriberCard(style: .inset, inset: TranscriberTheme.spacing20) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: TranscriberTheme.spacing8) {
                    if face.showsRecordingDot {
                        Circle()
                            .fill(TranscriberTheme.recording)
                            .frame(width: TranscriberTheme.setupLiveDotSize, height: TranscriberTheme.setupLiveDotSize)
                    }
                    if face.showsCheck {
                        TranscriberIcon(.check, size: TranscriberTheme.glyphSmall, weight: .state)
                            .foregroundStyle(TranscriberTheme.successText)
                    }
                    Text(face.title)
                        .font(TranscriberTheme.captionSemibold())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                    Spacer(minLength: 0)
                    if face.showsEscapeHint {
                        Text("Esc to cancel")
                            .font(TranscriberTheme.captionMedium())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                }
                Color.clear.frame(height: TranscriberTheme.spacing32)
                HStack(alignment: .center, spacing: TranscriberTheme.spacing6) {
                    ForEach(Array(OnboardingSetupState.shortcutCaps(for: shortcutCapKeyCode).enumerated()), id: \.offset) { index, cap in
                        TranscriberKeyCap(
                            glyph: cap.glyph,
                            name: cap.name.isEmpty ? nil : cap.name,
                            width: cap.width,
                            style: .preview,
                            isPressed: pressedCapIndex == index,
                            isChosen: chosenCapIndex == index
                        )
                    }
                }
                .frame(maxWidth: .infinity, alignment: .center)
                .modifier(SidebarWholeRow())
                Color.clear.frame(height: TranscriberTheme.spacing24)
                Text(face.keyName)
                    .font(TranscriberTheme.title2Semibold())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .center)
                Color.clear.frame(height: TranscriberTheme.spacing6)
                Text(face.detail)
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
        }
    }

    private func startHotkeyRecordingIfNeeded() {
        guard !isFixture else {
            recordingHotkey = shortcutPreviewKeyCode != nil
            return
        }
        guard !recordingHotkey else { return }
        recordingHotkey = true
        hasCapturedShortcut = false
        hotkeyCaptureState = HotkeyShortcutCaptureState(target: .dictation)
        shortcutPressedKeyCodes = []
        shortcutPreviewKeyCode = nil
        hotkeyEventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp, .flagsChanged]) { event in
            handleShortcutEvent(event)
        }
    }

    private func stopHotkeyRecording() {
        recordingHotkey = false
        shortcutPressedKeyCodes = []
        shortcutPreviewKeyCode = nil
        if let monitor = hotkeyEventMonitor {
            NSEvent.removeMonitor(monitor)
            hotkeyEventMonitor = nil
        }
    }

    private func handleShortcutEvent(_ event: NSEvent) -> NSEvent? {
        guard event.window?.delegate is OnboardingWindowController else { return event }
        switch event.type {
        case .keyDown:
            if event.keyCode == 53 {
                shortcutPressedKeyCodes = []
                shortcutPreviewKeyCode = nil
                hotkeyCaptureState = HotkeyShortcutCaptureState(target: .dictation)
                return nil
            }
            let captured = hotkeyCaptureState.keyDown(keyCode: event.keyCode, flags: event.modifierFlags, isRepeat: event.isARepeat)
            updateShortcutCombinationPreview(flags: event.modifierFlags)
            return captured ? nil : event
        case .keyUp:
            if event.keyCode == 53 { return nil }
            let captured = hotkeyCaptureState.keyUp(keyCode: event.keyCode, flags: event.modifierFlags)
            if let completed = hotkeyCaptureState.completed {
                storeCapturedShortcut(completed)
            }
            return captured ? nil : event
        case .flagsChanged:
            let isDown = HotkeyConfig.isModifierKeyDown(keyCode: event.keyCode, flags: event.modifierFlags)
            if isDown {
                shortcutPressedKeyCodes.insert(event.keyCode)
                if HotkeyConfig.label(for: event.keyCode) != nil {
                    shortcutPreviewKeyCode = event.keyCode
                }
            } else {
                shortcutPressedKeyCodes.remove(event.keyCode)
                if shortcutPreviewKeyCode == event.keyCode {
                    shortcutPreviewKeyCode = OnboardingSetupState.preferredPreviewKeyCode(in: shortcutPressedKeyCodes)
                }
            }
            hotkeyCaptureState.flagsChanged(keyCode: event.keyCode, flags: event.modifierFlags)
            if let completed = hotkeyCaptureState.completed {
                storeCapturedShortcut(completed)
            }
            return event
        default:
            return event
        }
    }

    private func storeCapturedShortcut(_ completed: HotkeyConfig) {
        selectedHotkey = completed
        hotkeyCaptureState = HotkeyShortcutCaptureState(target: .dictation)
        shortcutPressedKeyCodes = []
        shortcutPreviewKeyCode = nil
        hasCapturedShortcut = true
        let saved = OnboardingSetupState.shortcutFace(
            previewKeyCode: nil, hasCapturedShortcut: true, hotkey: completed
        )
        if let announcement = saved.announcement {
            AccessibilityNotification.Announcement(announcement).post()
        }
    }

    private func updateShortcutCombinationPreview(flags: NSEvent.ModifierFlags) {
        let preview = OnboardingSetupState.reconciledShortcutPreview(
            pressedKeyCodes: shortcutPressedKeyCodes,
            previewKeyCode: shortcutPreviewKeyCode,
            flags: flags
        )
        shortcutPressedKeyCodes = preview.pressedKeyCodes
        shortcutPreviewKeyCode = preview.previewKeyCode
    }

    // MARK: - 8. PERMISSIONS AND MEETINGS

    private var permissionRows: [OnboardingPermissionRowModel] {
        if let override = fixture?.permissionRowsOverride {
            return override
        }
        var waiting = Set<OnboardingPermissionRowModel.Kind>()
        if let waitingPermissionKind {
            waiting.insert(waitingPermissionKind)
        }
        return OnboardingSetupState.permissionRows(
            for: selectedUseCase,
            useCoreAudioTap: appState.config.useCoreAudioTap,
            snapshot: currentPermissionSnapshot,
            waitingKinds: waiting
        )
    }

    private var accessView: some View {
        let compact = OnboardingSetupState.accessTakesCompactRhythm(
            regularHeight: accessRegularHeight, availableHeight: stepAreaHeight)
        let headerGap = compact ? TranscriberTheme.spacing16 : TranscriberTheme.spacing32
        let groupGap = compact ? TranscriberTheme.spacing16 : TranscriberTheme.spacing24
        // What the shorter gaps take off, added back so the measure is the same in both rhythms
        // and the choice cannot swing between them.
        let saved = compact
            ? TranscriberTheme.spacing32 - headerGap
                + (selectedUseCase.includesMeetings ? TranscriberTheme.spacing24 - groupGap : 0)
            : 0
        // The room above and under the stack counts, so the gaps close before the page overflows.
        let outsideStack = TranscriberTheme.setupContentTopPadding + TranscriberTheme.spacing8 + saved
        return VStack(alignment: .leading, spacing: 0) {
            stepHeader(
                "Set up access on your Mac",
                "You can change these permissions later in System Settings."
            )
            Color.clear.frame(height: headerGap)
            permissionsCard
            if selectedUseCase.includesMeetings {
                Color.clear.frame(height: groupGap)
                Text("Meeting setup")
                    .font(TranscriberTheme.headline())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    // The heading never stands alone over the card it names.
                    .modifier(SidebarWholeRow(room: TranscriberTheme.spacing12
                        + rem(TranscriberListMetrics.setupControlRowHeight)))
                Color.clear.frame(height: TranscriberTheme.spacing12)
                meetingSetupCard
                    .modifier(SidebarWholeRow())
            }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.height + outsideStack } action: { accessRegularHeight = $0 }
        .onAppear {
            guard !isFixture else { return }
            startPermissionPolling()
            refreshSystemAudioPermission()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            guard !isFixture else { return }
            refreshPermissions()
            refreshSystemAudioPermission()
        }
        .onDisappear {
            guard !isFixture else { return }
            stopPermissionPolling()
            systemAudioPermission.cancel()
            controller.dismissSystemPermissionGuide()
        }
    }

    private var permissionsCard: some View {
        TranscriberCard(style: .inset, inset: 0, fill: TranscriberTheme.backgroundRaised, border: TranscriberTheme.surfaceBorder) {
            VStack(spacing: 0) {
                ForEach(Array(permissionRows.enumerated()), id: \.element.id) { index, row in
                    if index > 0 {
                        Rectangle()
                            .fill(TranscriberTheme.listHairline)
                            .frame(height: TranscriberTheme.hairline)
                            .padding(.horizontal, rem(TranscriberListMetrics.setupHorizontalPadding))
                            .accessibilityHidden(true)
                    }
                    permissionRowView(row)
                        .modifier(SidebarWholeRow())
                }
            }
        }
        .animation(TranscriberMotion.animation(TranscriberMotion.reveal, reduceMotion: reduceMotion), value: permissionRows)
    }

    private func permissionRowView(_ row: OnboardingPermissionRowModel) -> some View {
        TranscriberListRow(
            icon: .symbol(row.icon),
            title: row.title,
            subtitle: row.purpose,
            accessories: permissionAccessories(row),
            rowHeight: Self.setupCardRowHeight(rowCount: permissionRows.count),
            isSelected: false,
            layout: .setup,
            onAccessoryAction: row.actionTitle == nil ? nil : { handlePermissionAction(row) },
            onSelect: {},
            onActivate: {}
        )
    }

    private func permissionAccessories(_ row: OnboardingPermissionRowModel) -> [TranscriberListAccessory] {
        let grantedSymbol: String? = row.granted ? "checkmark" : nil
        let status = TranscriberListAccessory.status(
            row.statusText ?? "",
            symbol: grantedSymbol,
            tone: row.granted ? .success : .neutral
        )
        if let actionTitle = row.actionTitle {
            return [status, .action(actionTitle)]
        }
        return [status]
    }

    private var meetingSetupCard: some View {
        TranscriberCard(style: .inset, inset: 0, fill: TranscriberTheme.backgroundRaised, border: TranscriberTheme.surfaceBorder) {
            TranscriberListRow(
                icon: .symbol("person.2"),
                title: "When a call starts",
                subtitle: "Choose when to start taking notes.",
                isSelected: false,
                layout: .setup,
                trailing: AnyView(
                    TranscriberSegmentedControl(
                        options: OnboardingMeetingStartChoice.allCases,
                        selection: $meetingStartChoice,
                        accessibilityLabel: "When a call starts",
                        selectedKind: .primary,
                        size: .regular,
                        style: .switch,
                        title: { $0.label }
                    )
                ),
                onSelect: {},
                onActivate: {}
            )
            .frame(height: rem(TranscriberListMetrics.setupControlRowHeight))
        }
    }

    private func handlePermissionAction(_ row: OnboardingPermissionRowModel) {
        guard !row.granted else { return }
        if row.isWaiting || grantingPermissionKind == row.kind
            || (row.kind == .systemAudio && CoreAudioSystemRecorder.isRefused) {
            openSystemSettingsForPermission(row.kind)
            return
        }
        grantingPermissionKind = row.kind
        saveProgress(atStep: currentStep)
        switch row.kind {
        case .microphone:
            beginWaitingPermission(.microphone, timeoutSeconds: 15)
            AVCaptureDevice.requestAccess(for: .audio) { _ in
                DispatchQueue.main.async {
                    refreshPermissions()
                    if waitingPermissionKind == .microphone, micGranted {
                        notePermissionGranted(.microphone)
                    } else if waitingPermissionKind == .microphone {
                        waitingPermissionKind = nil
                    }
                }
            }
        case .accessibility:
            beginWaitingPermission(.accessibility, timeoutSeconds: 6)
            requestAccessibilityPermission()
        case .inputMonitoring:
            beginWaitingPermission(.inputMonitoring, timeoutSeconds: 15)
            controller.beginSystemPermissionGuide(for: .inputMonitoring)
            if !CGRequestListenEventAccess() {
                openSystemSettings(
                    "Privacy_ListenEvent",
                    yieldBehavior: OnboardingSystemSettingsYieldPolicy.behavior(for: .inputMonitoring)
                )
            }
        case .systemAudio:
            beginWaitingPermission(.systemAudio, timeoutSeconds: 15)
            refreshSystemAudioPermission(request: true)
        case .screenRecording:
            beginWaitingPermission(.screenRecording, timeoutSeconds: 15)
            controller.beginSystemPermissionGuide(for: .screenRecording)
            _ = CGRequestScreenCaptureAccess()
        }
    }

    private func requestAccessibilityPermission() {
        controller.beginSystemPermissionGuide(for: .accessibility)
        controller.prepareOnboardingForNativePermissionPrompt()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary
            AXIsProcessTrustedWithOptions(opts)
        }
    }

    private func beginWaitingPermission(_ kind: OnboardingPermissionRowModel.Kind, timeoutSeconds: Double) {
        waitingPermissionKind = kind
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(Int(timeoutSeconds * 1_000)))
            if waitingPermissionKind == kind, !isPermissionGranted(kind) {
                waitingPermissionKind = nil
            }
        }
    }

    private func openSystemSettingsForPermission(_ kind: OnboardingPermissionRowModel.Kind) {
        grantingPermissionKind = kind
        waitingPermissionKind = nil
        saveProgress(atStep: currentStep)
        let guidePermission = PermissionDragGuidePermission(permissionName: OnboardingSetupState.permissionTitle(kind))
        if let guidePermission {
            controller.beginSystemPermissionGuide(for: guidePermission)
        }
        openSystemSettings(
            systemSettingsPane(for: kind),
            yieldBehavior: OnboardingSystemSettingsYieldPolicy.behavior(for: guidePermission)
        )
    }

    private func systemSettingsPane(for kind: OnboardingPermissionRowModel.Kind) -> String {
        switch kind {
        case .microphone: return "Privacy_Microphone"
        case .accessibility: return "Privacy_Accessibility"
        case .inputMonitoring: return "Privacy_ListenEvent"
        case .systemAudio, .screenRecording: return "Privacy_ScreenCapture"
        }
    }

    private func openSystemSettings(
        _ pane: String,
        yieldBehavior: OnboardingSystemSettingsYieldBehavior
    ) {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)") {
            if NSWorkspace.shared.open(url) {
                controller.yieldOnboardingFocusToSystemSettings(using: yieldBehavior)
            }
        }
    }

    private func refreshSystemAudioPermission(request: Bool = false) {
        guard viewKind == .access, selectedUseCase.includesMeetings,
              appState.config.useCoreAudioTap else { return }
        systemAudioPermission.check(request: request) { granted in
            guard viewKind == .access, !hasFinishedOnboarding else { return }
            systemAudioGranted = granted
            if granted {
                if waitingPermissionKind == .systemAudio {
                    waitingPermissionKind = nil
                }
                if grantingPermissionKind == .systemAudio || waitingPermissionKind == .systemAudio {
                    notePermissionGranted(.systemAudio)
                } else {
                    saveProgress(atStep: currentStep)
                }
            } else {
                saveProgress(atStep: currentStep)
            }
        }
    }

    private func refreshPermissions() {
        micGranted = AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
        accessibilityGranted = AXIsProcessTrusted()
        inputMonitoringGranted = CGPreflightListenEventAccess()
        screenRecordingGranted = CGPreflightScreenCaptureAccess()
        if let waitingPermissionKind, isPermissionGranted(waitingPermissionKind) {
            notePermissionGranted(waitingPermissionKind)
        }
    }

    private func isPermissionGranted(_ kind: OnboardingPermissionRowModel.Kind) -> Bool {
        OnboardingSetupState.isGranted(kind, in: currentPermissionSnapshot)
    }

    private func notePermissionGranted(_ kind: OnboardingPermissionRowModel.Kind) {
        if PermissionDragGuidePermission(permissionName: OnboardingSetupState.permissionTitle(kind)) != nil {
            controller.dismissSystemPermissionGuide()
        }
        if waitingPermissionKind == kind {
            waitingPermissionKind = nil
        }
        grantingPermissionKind = nil
        saveProgress(atStep: currentStep)
        controller.bringOnboardingToFront()
    }

    private func startPermissionPolling() {
        refreshPermissions()
        permissionPollTimer?.invalidate()
        let timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            refreshPermissions()
            refreshSystemAudioPermission()
        }
        RunLoop.main.add(timer, forMode: .common)
        permissionPollTimer = timer
    }

    private func stopPermissionPolling() {
        permissionPollTimer?.invalidate()
        permissionPollTimer = nil
    }

    private func advancePastPermissions() {
        controller.dismissSystemPermissionGuide()
        let action = OnboardingFlow.permissionAdvanceAction(
            for: selectedUseCase,
            currentStepIndex: currentStepIndex,
            orderedStepCount: orderedSteps.count,
            hasCompletedPermissionsStep: hasCompletedPermissionsStep
        )
        hasCompletedPermissionsStep = true
        switch action {
        case .restartForDictationTest:
            saveProgressAndRestart()
        case .finish:
            finishOnboarding()
        case .next:
            goToNextStep()
        }
    }

    private func skipPermissions() {
        controller.dismissSystemPermissionGuide()
        hasCompletedPermissionsStep = true
        let destination = OnboardingFlow.setUpLaterDestination(from: currentStep, for: selectedUseCase)
        goToStep(destination)
    }

    // MARK: - 9. TRY IT

    static let noMicrophoneMessage = "No microphone is available."

    /// The device the practice card names. Without a microphone it says so, or the card would name
    /// a device over its own notice that there is none.
    static func practiceDeviceLabel(_ deviceName: String, phase: OnboardingPracticePhase) -> String {
        phase == .unavailable(noMicrophoneMessage) ? "No microphone" : deviceName
    }

    private var practiceAvailabilityMessage: String? {
        if !selectedModelReady {
            if let modelDownloadError { return modelDownloadError }
            if isModelPreparingAfterDownload {
                return "Preparing \(selectedBackend.label) for this Mac."
            }
            if isModelStillDownloading {
                return "Downloading \(selectedBackend.label)..."
            }
            return "Preparing \(selectedBackend.label) for your first test."
        }
        if !micGranted {
            return "Microphone access is needed to try dictation."
        }
        if AVCaptureDevice.default(for: .audio) == nil {
            return Self.noMicrophoneMessage
        }
        return nil
    }

    private var effectivePracticePhase: OnboardingPracticePhase {
        if let fixture {
            return fixture.practicePhase ?? .idle
        }
        if let message = practiceAvailabilityMessage {
            return .unavailable(message)
        }
        return practicePhase
    }

    private var effectivePracticePresentation: OnboardingPracticePresentation {
        let elapsed = isFixture ? (fixture?.practiceElapsedSeconds ?? 0) : practiceElapsed
        let provisional = isFixture ? (fixture?.practiceTranscript ?? "") : (practicePartial.isEmpty ? practiceTranscript : practicePartial)
        let final = isFixture ? (fixture?.practiceTranscript ?? "") : practiceTranscript
        return OnboardingSetupState.practicePresentation(
            phase: effectivePracticePhase,
            elapsedSeconds: elapsed,
            provisionalTranscript: provisional,
            finalTranscript: final,
            hotkey: selectedHotkey
        )
    }

    private var tryItView: some View {
        let presentation = effectivePracticePresentation
        return VStack(alignment: .leading, spacing: 0) {
            stepHeader(
                "Try dictation",
                OnboardingSetupState.practiceSubtitle(for: selectedHotkey)
            )
            Color.clear.frame(height: TranscriberTheme.spacing32)
            practiceCard(presentation)
            Color.clear.frame(height: TranscriberTheme.spacing16)
            TranscriberNotice(
                style: .info,
                presentation: .bar,
                message: presentation.discardNotice,
                symbol: "lock"
            )
            .modifier(SidebarWholeRow())
        }
        .onAppear { startPracticeIfNeeded() }
        .onDisappear { stopPracticeLifecycle() }
    }

    private func practiceCard(_ presentation: OnboardingPracticePresentation) -> some View {
        TranscriberCard(style: .inset, inset: TranscriberTheme.spacing24) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center, spacing: TranscriberTheme.spacing8) {
                    Circle()
                        .fill(practiceStatusColor(presentation))
                        .frame(width: TranscriberTheme.setupLiveDotSize, height: TranscriberTheme.setupLiveDotSize)
                    Text(presentation.statusLabel)
                        .font(TranscriberTheme.calloutSemibold())
                        .foregroundStyle(practiceStatusColor(presentation))
                    if !practiceIsUnavailable(presentation) {
                        Text(presentation.elapsedText)
                            .font(TranscriberTheme.captionMedium())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                            .monospacedDigit()
                    }
                    Spacer(minLength: TranscriberTheme.spacing8)
                    TranscriberIcon(.microphone, size: TranscriberTheme.glyphMedium)
                        .foregroundStyle(TranscriberTheme.textSecondary)
                    Text(Self.practiceDeviceLabel(microphoneDeviceName, phase: presentation.phase))
                        .font(TranscriberTheme.captionMedium())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .lineLimit(1)
                }
                Color.clear.frame(height: TranscriberTheme.spacing24)
                if practiceIsUnavailable(presentation) {
                    // The download takes the wave's place, so the slot is as high as the wave.
                    VStack(spacing: 0) {
                        if practiceShowsDownload(presentation) {
                            downloadProgressLine(modelDownloadPresentation, showsPercentage: true)
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: TranscriberTheme.setupWaveformHeight)
                } else {
                    practiceWaveform(active: presentation.waveformActive)
                }
                Color.clear.frame(height: TranscriberTheme.spacing20)
                Rectangle()
                    .fill(TranscriberTheme.surfaceBorder)
                    .frame(height: TranscriberTheme.hairline)
                    .accessibilityHidden(true)
                Color.clear.frame(height: TranscriberTheme.spacing20)
                practiceTextSlot(presentation)
                Color.clear.frame(height: TranscriberTheme.spacing24)
                practiceBottomRow(presentation)
                    .modifier(SidebarWholeRow())
            }
        }
    }

    private func practiceIsUnavailable(_ presentation: OnboardingPracticePresentation) -> Bool {
        if case .unavailable(_) = presentation.phase { return true }
        return false
    }

    private func practiceShowsDownload(_ presentation: OnboardingPracticePresentation) -> Bool {
        OnboardingSetupState.practiceShowsDownload(
            phase: presentation.phase,
            modelReady: selectedModelReady,
            download: modelDownloadPresentation.phase
        )
    }

    private func practiceStatusColor(_ presentation: OnboardingPracticePresentation) -> Color {
        switch presentation.phase {
        case .listening: return TranscriberTheme.recording
        case .success(_): return TranscriberTheme.successText
        case .failure(_): return TranscriberTheme.destructiveText
        case .unavailable(_): return TranscriberTheme.warningText
        case .processing, .idle: return TranscriberTheme.textSecondary
        }
    }

    private func practiceWaveform(active: Bool) -> some View {
        GeometryReader { proxy in
            let count = max(1, Int((proxy.size.width + TranscriberTheme.spacing2) / TranscriberTheme.setupWaveformPitch))
            let levels = waveformLevels(count: count, active: active)
            HStack(alignment: .center, spacing: TranscriberTheme.setupWaveformPitch - TranscriberTheme.setupWaveformBarWidth) {
                ForEach(0..<count, id: \.self) { index in
                    RoundedRectangle(cornerRadius: TranscriberTheme.setupWaveformCorner)
                        .fill(active ? TranscriberTheme.recording : TranscriberTheme.textTertiary)
                        .frame(width: TranscriberTheme.setupWaveformBarWidth,
                               height: max(TranscriberTheme.setupWaveformMinHeight,
                                           proxy.size.height * CGFloat(levels[index])))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        }
        .frame(height: TranscriberTheme.setupWaveformHeight)
        .accessibilityHidden(true)
    }

    private func waveformLevels(count: Int, active: Bool) -> [Double] {
        let source: [Double]
        if reduceMotion {
            source = OnboardingSetupState.fixtureWaveformLevels()
        } else if isFixture {
            source = fixture?.waveformLevels ?? OnboardingSetupState.fixtureWaveformLevels()
        } else if active {
            source = practiceWaveformLevels.isEmpty
                ? OnboardingSetupState.fixtureWaveformLevels().map { $0 * 0.12 }
                : practiceWaveformLevels
        } else {
            source = OnboardingSetupState.fixtureWaveformLevels().map { $0 * 0.12 }
        }
        guard !source.isEmpty else { return Array(repeating: 0.08, count: count) }
        return (0..<count).map { index in
            source[index % source.count] * (active ? 1 : 0.35)
        }
    }

    /// One line of words and a one line notice differ in height, so the slot always holds room for
    /// both and the card keeps its height from state to state. Longer words still grow it.
    private func practiceTextSlot(_ presentation: OnboardingPracticePresentation) -> some View {
        ZStack(alignment: .leading) {
            ZStack {
                Text(verbatim: " ").font(TranscriberTheme.title2())
                TranscriberNotice(style: .warning, message: " ")
            }
            .hidden()
            .accessibilityHidden(true)
            practiceTranscriptView(presentation)
        }
    }

    @ViewBuilder
    private func practiceTranscriptView(_ presentation: OnboardingPracticePresentation) -> some View {
        switch presentation.phase {
        case .unavailable(let message):
            Group {
                if Self.practiceShowsPlainDownloadMessage(showsDownload: practiceShowsDownload(presentation),
                                                          download: modelDownloadPresentation.phase) {
                    Text(message)
                        .font(TranscriberTheme.captionMedium())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                } else {
                    TranscriberNotice(style: .warning, message: message)
                }
            }
        case .failure(let message):
            TranscriberNotice(style: .failure, message: message)
        default:
            Text(practiceTranscriptText(presentation))
                .font(TranscriberTheme.title2())
                .foregroundStyle(practiceTranscriptInk(presentation))
                .lineSpacing(TranscriberTheme.spacing6)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func practiceTranscriptText(_ presentation: OnboardingPracticePresentation) -> String {
        if !presentation.transcript.isEmpty { return presentation.transcript }
        switch presentation.phase {
        case .idle:
            return "Hold \(OnboardingSetupState.shortcutName(of: selectedHotkey)) to start."
        case .listening:
            return "Listening..."
        case .processing:
            return "Processing..."
        default:
            return ""
        }
    }

    private func practiceTranscriptInk(_ presentation: OnboardingPracticePresentation) -> Color {
        switch presentation.phase {
        case .idle, .unavailable(_), .failure(_): return TranscriberTheme.textTertiary
        case .success(_): return TranscriberTheme.textPrimary
        case .listening, .processing: return presentation.transcript.isEmpty ? TranscriberTheme.textTertiary : TranscriberTheme.textPrimary
        }
    }

    /// A download that is running needs no new try, only a paused one or a fault does.
    static func practiceShowsRetry(canRetry: Bool, showsDownload: Bool,
                                   download: OnboardingModelDownloadPresentation.Phase) -> Bool {
        canRetry && !(showsDownload && download == .downloading)
    }

    /// A download that is running reads as a plain line under its own progress bar, so it does
    /// not look like a fault. Paused and failed downloads and a missing microphone keep the warning.
    static func practiceShowsPlainDownloadMessage(showsDownload: Bool,
                                                  download: OnboardingModelDownloadPresentation.Phase) -> Bool {
        showsDownload && download == .downloading
    }

    private func practiceBottomRow(_ presentation: OnboardingPracticePresentation) -> some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            if let held = presentation.heldKeyLabel {
                if presentation.showsHeld || presentation.phase == .idle {
                    TranscriberKeyCap(glyph: held, style: .chip)
                    Text(presentation.showsHeld ? "Held" : "Hold")
                        .font(TranscriberTheme.captionMedium())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                }
            }
            Spacer(minLength: 0)
            if presentation.showsCancel {
                Text("Esc to cancel")
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
            if case .success(_) = presentation.phase {
                Button { retryPractice() } label: { TranscriberButtonLabel("Try again", size: .compact) }
                    .buttonStyle(.transcriber(.quiet, size: .compact, extendsHitArea: true))
            }
            if Self.practiceShowsRetry(canRetry: presentation.canRetry,
                                       showsDownload: practiceShowsDownload(presentation),
                                       download: modelDownloadPresentation.phase) {
                Button { retryPractice() } label: { TranscriberButtonLabel("Try again") }
                    .buttonStyle(.transcriber(.secondary, size: .regular))
            }
        }
        .frame(minHeight: TranscriberTheme.controlHeight)
    }

    private func startPracticeIfNeeded() {
        guard !isFixture else { return }
        ensureModelDownloadStarted()
        controller.dictationTestBackend = selectedBackend
        controller.dictationTestCohereLanguage = selectedCohereLanguage
        controller.dictationTestRecordingStarted = {
            guard currentStep == OnboardingFlow.dictationTestStep else { return }
            practiceElapsed = 0
            practiceStartedAt = Date()
            practiceTranscript = ""
            practicePartial = ""
            practiceWaveformLevels = []
            isDictationTesting = true
            practicePhase = .listening
            startPracticeTimer()
        }
        controller.dictationTestRecordingStopped = {
            guard currentStep == OnboardingFlow.dictationTestStep else { return }
            isDictationTesting = false
            stopPracticeTimer()
            if case .listening = practicePhase {
                practicePhase = .processing
            }
        }
        controller.dictationTestCallback = { text in
            guard currentStep == OnboardingFlow.dictationTestStep else { return }
            isDictationTesting = false
            stopPracticeTimer()
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty {
                practicePhase = .failure("No speech detected. Try again.")
            } else {
                practiceTranscript = trimmed
                practicePhase = .success(trimmed)
            }
        }
        controller.dictationTestFailureCallback = { message in
            guard currentStep == OnboardingFlow.dictationTestStep else { return }
            isDictationTesting = false
            stopPracticeTimer()
            practicePhase = .failure(message)
        }
        startDictationTestMonitorIfReady()
    }

    private func stopPracticeLifecycle() {
        guard !isFixture else { return }
        stopPracticeTimer()
        controller.cancelTestDictation()
        controller.clearDictationTestLifecycle()
        if !hasFinishedOnboarding {
            controller.stopHotkeyMonitor()
        }
        isDictationTestMonitorActive = false
        isDictationTesting = false
    }

    private func startDictationTestMonitorIfReady() {
        guard !isFixture else { return }
        let action = OnboardingFlow.dictationTestMonitorAction(
            currentStep: currentStep,
            dictationTestStep: Self.dictationTestStep,
            modelReady: selectedModelReady,
            monitorActive: isDictationTestMonitorActive,
            dictationTesting: isDictationTesting
        )
        switch action {
        case .none:
            return
        case .stop(let cancelTestDictation):
            if cancelTestDictation {
                controller.cancelTestDictation()
                isDictationTesting = false
            }
            controller.stopHotkeyMonitor()
            isDictationTestMonitorActive = false
        case .start:
            controller.dictationTestBackend = selectedBackend
            controller.dictationTestCohereLanguage = selectedCohereLanguage
            controller.startHotkeyMonitor(hotkey: selectedHotkey)
            isDictationTestMonitorActive = true
        }
    }

    private func resetPracticeAvailabilityIfReady() {
        guard !isFixture, viewKind == .tryIt else { return }
        if selectedModelReady, case .unavailable(_) = practicePhase {
            practicePhase = .idle
        }
    }

    private func startPracticeTimer() {
        stopPracticeTimer()
        let timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
            guard currentStep == OnboardingFlow.dictationTestStep, isDictationTesting else { return }
            if let started = practiceStartedAt {
                practiceElapsed = max(0, Int(Date().timeIntervalSince(started)))
            }
            if !reduceMotion {
                let level = OnboardingSetupState.normalizedPowerLevel(controller.onboardingDictationTestPowerLevel())
                var levels = practiceWaveformLevels
                levels.append(level)
                if levels.count > 160 {
                    levels.removeFirst(levels.count - 160)
                }
                practiceWaveformLevels = levels
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        practiceTimer = timer
    }

    private func stopPracticeTimer() {
        practiceTimer?.invalidate()
        practiceTimer = nil
    }

    private func retryPractice() {
        controller.cancelTestDictation()
        stopPracticeTimer()
        isDictationTesting = false
        practiceElapsed = 0
        practiceTranscript = ""
        practicePartial = ""
        practiceWaveformLevels = []
        practicePhase = .idle
        ensureModelDownloadStarted()
        startDictationTestMonitorIfReady()
    }

    // MARK: - 9b. CALENDAR

    private var calendarView: some View {
        VStack(alignment: .leading, spacing: 0) {
            stepHeader(OnboardingSetupState.calendarTitle, OnboardingSetupState.calendarSubtitle)
            Color.clear.frame(height: TranscriberTheme.spacing32)
            TranscriberCard(style: .inset, inset: 0, fill: TranscriberTheme.backgroundRaised, border: TranscriberTheme.surfaceBorder) {
                VStack(spacing: 0) {
                    calendarAccessSetupRow
                        .modifier(SidebarWholeRow())
                    Rectangle()
                        .fill(TranscriberTheme.listHairline)
                        .frame(height: TranscriberTheme.hairline)
                        .padding(.horizontal, rem(TranscriberListMetrics.setupHorizontalPadding))
                        .accessibilityHidden(true)
                    calendarAccountsRow
                        .modifier(SidebarWholeRow())
                }
            }
            if let message = calendarPermission.errorMessage {
                Color.clear.frame(height: TranscriberTheme.spacing12)
                Text(message)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.destructiveText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .onAppear {
            guard !isFixture else { return }
            refreshCalendarPermission()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            guard !isFixture else { return }
            refreshCalendarPermission()
        }
    }

    private var calendarAccessSetupRow: some View {
        let row = OnboardingSetupState.calendarAccessRow(
            granted: calendarPermission.granted,
            canRequest: calendarPermission.canRequest,
            requesting: calendarPermission.requesting
        )
        var accessories: [TranscriberListAccessory] = [
            .status(row.statusText, symbol: row.granted ? "checkmark" : nil, tone: row.granted ? .success : .neutral)
        ]
        if let actionTitle = row.actionTitle {
            accessories.append(.action(actionTitle))
        }
        return TranscriberListRow(
            icon: .symbol("calendar"),
            title: "Calendar access",
            subtitle: "Reads your upcoming events on this Mac.",
            accessories: accessories,
            isSelected: false,
            layout: .setup,
            onAccessoryAction: row.actionTitle == nil ? nil : { handleCalendarAccess() },
            onSelect: {},
            onActivate: {}
        )
    }

    private var calendarAccountsRow: some View {
        TranscriberListRow(
            icon: .symbol("person.crop.circle"),
            title: "Google or Exchange",
            subtitle: "Add the account in macOS and turn on Calendars.",
            accessories: [.action("Open accounts")],
            isSelected: false,
            layout: .setup,
            onAccessoryAction: {
                CalendarIntegration.openAccounts()
                controller.yieldOnboardingFocusToSystemSettings(using: .orderedBehind)
            },
            onSelect: {},
            onActivate: {}
        )
    }

    /// The only place the step asks macOS, and only after a click.
    private func handleCalendarAccess() {
        calendarPermission.refresh()
        guard calendarPermission.canRequest else {
            CalendarIntegration.openPrivacy()
            controller.yieldOnboardingFocusToSystemSettings(using: .orderedBehind)
            return
        }
        controller.prepareOnboardingForNativePermissionPrompt()
        Task { @MainActor in
            await calendarPermission.requestAccess()
            controller.bringOnboardingToFront()
            if calendarPermission.granted { await controller.calendarAccessDidChange() }
        }
    }

    private func refreshCalendarPermission() {
        let wasGranted = calendarPermission.granted
        calendarPermission.refresh()
        guard !wasGranted, calendarPermission.granted, !calendarPermission.requesting else { return }
        Task { @MainActor in await controller.calendarAccessDidChange() }
    }

    // MARK: - 10. FINISH

    /// A card of four rows draws them compact, so what stands under it stays in sight in the small
    /// window. Nil keeps the standard setup row.
    static func setupCardRowHeight(rowCount: Int) -> CGFloat? {
        rowCount >= 4 ? TranscriberListMetrics.setupCompactRowHeight : nil
    }

    private var finishRows: [OnboardingQuickReferenceRow] {
        OnboardingSetupState.quickReferenceRows(for: selectedUseCase, hotkey: selectedHotkey)
    }

    private var completionButtonTitle: String {
        OnboardingFlow.completionTab(for: selectedUseCase) == .meetings ? "Open Meetings" : "Open Dictations"
    }

    private var finishView: some View {
        VStack(alignment: .leading, spacing: 0) {
            stepHeader(
                OnboardingSetupState.finishTitle(name: userName),
                OnboardingSetupState.finishSubtitle(for: selectedUseCase)
            )
            Color.clear.frame(height: TranscriberTheme.spacing32)
            HStack(spacing: TranscriberTheme.spacing8) {
                Text("Quick reference")
                    .font(TranscriberTheme.captionSemibold())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                Spacer(minLength: 0)
                Text("Shortcuts")
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.listAsh)
            }
            .modifier(SidebarWholeRow())
            Color.clear.frame(height: TranscriberTheme.spacing12)
            TranscriberCard(style: .inset, inset: 0, fill: TranscriberTheme.backgroundRaised, border: TranscriberTheme.surfaceBorder) {
                VStack(spacing: 0) {
                    ForEach(Array(finishRows.enumerated()), id: \.element.id) { index, row in
                        if index > 0 {
                            Rectangle()
                                .fill(TranscriberTheme.listHairline)
                                .frame(height: TranscriberTheme.hairline)
                                .padding(.horizontal, rem(TranscriberListMetrics.setupHorizontalPadding))
                                .accessibilityHidden(true)
                        }
                        quickReferenceRow(row)
                            .modifier(SidebarWholeRow())
                    }
                }
            }
            Color.clear.frame(height: TranscriberTheme.spacing20)
            finishFacts
                .modifier(SidebarWholeRow())
        }
    }

    /// The model and, for meetings, who writes the summaries. They share a line where both fit.
    @ViewBuilder
    private var finishFacts: some View {
        if selectedUseCase.includesMeetings {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: TranscriberTheme.spacing16) {
                    modelStatusRow
                    Spacer(minLength: 0)
                    summaryLine
                }
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                    modelStatusRow
                    summaryLine
                }
            }
            .frame(minHeight: TranscriberTheme.controlHeight)
        } else {
            modelStatusRow
        }
    }

    /// Who writes the summaries, with the way to choose another service.
    private var summaryLine: some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            Text(OnboardingSetupState.summaryLine(
                serviceName: MeetingSummaryBackendOption.resolved(appState.config.meetingSummaryBackend).label
            ))
            .font(TranscriberTheme.captionMedium())
            .foregroundStyle(TranscriberTheme.textSecondary)
            .lineLimit(1)
            Button { finishOnboarding(showingSummarySettings: true) } label: {
                TranscriberButtonLabel("Choose", size: .compact)
            }
            .buttonStyle(.transcriber(.secondary, size: .compact, extendsHitArea: true))
            .help(OnboardingSetupState.summaryHint)
            .accessibilityHint(OnboardingSetupState.summaryHint)
        }
    }

    /// The Finish page's model row: the success mark and the ready claim only when the selected
    /// model is ready on this Mac, and the real download state without the success mark otherwise.
    @ViewBuilder
    private var modelStatusRow: some View {
        switch OnboardingFinishModelRow.row(isModelReady: selectedModelReady, presentation: modelDownloadPresentation) {
        case .ready:
            HStack(spacing: TranscriberTheme.spacing8) {
                TranscriberIcon(.check, size: TranscriberTheme.glyphMedium)
                    .foregroundStyle(TranscriberTheme.successText)
                Text(OnboardingSetupState.modelReadyLine(for: selectedBackend))
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
        case .pending(let title, let detail, let showsFailure):
            // One line keeps the summaries row beside it above the footer at the base window
            // height. The reason stays reachable as the tooltip and the VoiceOver hint.
            HStack(spacing: TranscriberTheme.spacing8) {
                TranscriberIcon(showsFailure ? .warning : .downloadSimple, size: TranscriberTheme.glyphMedium,
                           weight: showsFailure ? .state : .line)
                    .foregroundStyle(showsFailure ? TranscriberTheme.destructiveText : TranscriberTheme.textSecondary)
                Text(title)
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(1)
            }
            .frame(height: TranscriberTheme.controlHeight)
            .help(detail ?? title)
            .accessibilityElement(children: .combine)
            .accessibilityHint(detail == title ? "" : (detail ?? ""))
        }
    }

    private func quickReferenceRow(_ row: OnboardingQuickReferenceRow) -> some View {
        TranscriberListRow(
            icon: .symbol(row.icon),
            title: row.title,
            subtitle: row.detail,
            rowHeight: Self.setupCardRowHeight(rowCount: finishRows.count),
            isSelected: false,
            layout: .setup,
            trailing: AnyView(quickReferenceTrailing(row)),
            onSelect: {},
            onActivate: {}
        )
    }

    @ViewBuilder
    private func quickReferenceTrailing(_ row: OnboardingQuickReferenceRow) -> some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            if let hint = row.hint {
                Text(hint)
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
            if let shortcut = row.shortcut {
                TranscriberShortcutHint(shortcut: shortcut, style: .chip, spaced: true)
            } else {
                TranscriberKeyCap(glyph: row.capLabel, style: .chip)
            }
        }
    }

    private func finishOnboarding(showingSummarySettings: Bool = false) {
        guard !hasFinishedOnboarding else { return }
        hasFinishedOnboarding = true
        OnboardingProgress.clear()
        let shouldContinueModelPreparation = modelDownloadTask != nil && modelReadyBackend != selectedBackend
        if shouldContinueModelPreparation {
            modelDownloadGeneration = UUID()
            modelDownloadTask?.cancel()
            modelDownloadTask = nil
            modelDownloadBackend = nil
            controller.continueModelPreparationAfterOnboarding(
                selectedBackend,
                onboardingUseCase: selectedUseCase,
                initialProgress: modelDownloadProgress,
                initialStatus: modelDownloadStatus,
                isPreparing: isModelPreparingAfterDownload
            )
        } else if isModelStillDownloading || modelReadyBackend == selectedBackend {
            publishModelPreparationStatus(
                title: modelReadyBackend == selectedBackend ? "\(selectedBackend.label) ready" : "Preparing \(selectedBackend.label)",
                detail: modelReadyBackend == selectedBackend ? "Ready for transcription" : modelDownloadStatus,
                progress: modelReadyBackend == selectedBackend ? 1.0 : modelDownloadProgress,
                isPreparing: isModelPreparingAfterDownload,
                isComplete: modelReadyBackend == selectedBackend
            )
        }
        controller.completeOnboarding(
            userName: userName.trimmingCharacters(in: .whitespaces),
            backend: selectedBackend,
            cohereLanguage: selectedCohereLanguage,
            hotkey: selectedHotkey,
            onboardingUseCase: selectedUseCase,
            // Nil keeps the stored service. A first run has the default, ChatGPT.
            summaryBackend: nil,
            apiKey: nil,
            anthropicWorkspaceID: nil,
            meetingStartChoice: meetingStartChoice,
            completionTab: OnboardingFlow.completionTab(for: selectedUseCase)
        )
        if showingSummarySettings {
            controller.openSettings(.pane(.meetings), anchor: SettingsSearchIndex.anchor("Meeting summaries"))
        }
    }
}

// MARK: - 10b. METRICS
/// Local lengths in plain points, scaled where they are used.
private enum OnboardingViewMetrics {
    static let modelFootHeight: CGFloat = 20
}

// MARK: - 11. TEXT FIELD

/// The cell of a plain field. Its text rect, drawing rect and the rects AppKit derives from
/// them for editing and selection all stand centred in the field, so the value and its prompt
/// sit on the middle of the face and the caret sits on the text while editing.
final class VerticallyCentredTextFieldCell: NSTextFieldCell {
    override func titleRect(forBounds rect: NSRect) -> NSRect {
        CentredFieldCellRect.centred(super.titleRect(forBounds: rect), in: rect, font: font)
    }

    override func drawingRect(forBounds rect: NSRect) -> NSRect {
        guard !isBezeled, !drawsBackground else { return super.drawingRect(forBounds: rect) }
        return CentredFieldCellRect.centred(super.drawingRect(forBounds: rect), in: rect, font: font)
    }
}

/// NSTextField subclass that handles Cmd+V/C/X/A without needing a standard Edit menu.
class EditableNSTextField: NSTextField {
    // The field builds its own cell, so AppKit gives it the setup of an editable field. A cell set
    // from outside starts as a label that takes no typing.
    override class var cellClass: AnyClass? {
        get { VerticallyCentredTextFieldCell.self }
        set {}
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.modifierFlags.contains(.command) {
            switch event.charactersIgnoringModifiers {
            case "v":
                if NSApp.sendAction(#selector(NSText.paste(_:)), to: nil, from: self) { return true }
            case "c":
                if NSApp.sendAction(#selector(NSText.copy(_:)), to: nil, from: self) { return true }
            case "x":
                if NSApp.sendAction(#selector(NSText.cut(_:)), to: nil, from: self) { return true }
            case "a":
                if NSApp.sendAction(#selector(NSText.selectAll(_:)), to: nil, from: self) { return true }
            default:
                break
            }
        }
        return super.performKeyEquivalent(with: event)
    }
}

// MARK: - 12. OPENAI LOGO

struct OpenAILogoShape: Shape {
    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 24
        let sy = rect.height / 24
        var p = Path()
        p.move(to: CGPoint(x: 22.2819 * sx, y: 9.8211 * sy))
        p.addCurve(to: CGPoint(x: 21.7662 * sx, y: 4.9103 * sy), control1: CGPoint(x: 22.8248 * sx, y: 8.1862 * sy), control2: CGPoint(x: 22.6369 * sx, y: 6.3967 * sy))
        p.addCurve(to: CGPoint(x: 15.2564 * sx, y: 2.0103 * sy), control1: CGPoint(x: 20.4571 * sx, y: 2.6316 * sy), control2: CGPoint(x: 17.8260 * sx, y: 1.4595 * sy))
        p.addCurve(to: CGPoint(x: 4.9807 * sx, y: 4.1818 * sy), control1: CGPoint(x: 12.1364 * sx, y: -1.4602 * sy), control2: CGPoint(x: 6.4298 * sx, y: -0.2543 * sy))
        p.addCurve(to: CGPoint(x: 0.9830 * sx, y: 7.0818 * sy), control1: CGPoint(x: 3.2928 * sx, y: 4.5279 * sy), control2: CGPoint(x: 1.8360 * sx, y: 5.5847 * sy))
        p.addCurve(to: CGPoint(x: 1.7257 * sx, y: 14.1784 * sy), control1: CGPoint(x: -0.3404 * sx, y: 9.3568 * sy), control2: CGPoint(x: -0.0401 * sx, y: 12.2267 * sy))
        p.addCurve(to: CGPoint(x: 2.2367 * sx, y: 19.0891 * sy), control1: CGPoint(x: 1.1808 * sx, y: 15.8125 * sy), control2: CGPoint(x: 1.3670 * sx, y: 17.6022 * sy))
        p.addCurve(to: CGPoint(x: 8.7513 * sx, y: 21.9892 * sy), control1: CGPoint(x: 3.5475 * sx, y: 21.3686 * sy), control2: CGPoint(x: 6.1803 * sx, y: 22.5406 * sy))
        p.addCurve(to: CGPoint(x: 13.2599 * sx, y: 24.0000 * sy), control1: CGPoint(x: 9.8948 * sx, y: 23.2770 * sy), control2: CGPoint(x: 11.5377 * sx, y: 24.0097 * sy))
        p.addCurve(to: CGPoint(x: 19.0317 * sx, y: 19.7942 * sy), control1: CGPoint(x: 15.8937 * sx, y: 24.0024 * sy), control2: CGPoint(x: 18.2271 * sx, y: 22.3021 * sy))
        p.addCurve(to: CGPoint(x: 23.0294 * sx, y: 16.8941 * sy), control1: CGPoint(x: 20.7194 * sx, y: 19.4475 * sy), control2: CGPoint(x: 22.1760 * sx, y: 18.3908 * sy))
        p.addCurve(to: CGPoint(x: 22.2819 * sx, y: 9.8212 * sy), control1: CGPoint(x: 24.3368 * sx, y: 14.6231 * sy), control2: CGPoint(x: 24.0351 * sx, y: 11.7688 * sy))
        p.closeSubpath()
        p.move(to: CGPoint(x: 13.2599 * sx, y: 22.4292 * sy))
        p.addCurve(to: CGPoint(x: 10.3835 * sx, y: 21.3884 * sy), control1: CGPoint(x: 12.2086 * sx, y: 22.4309 * sy), control2: CGPoint(x: 11.1903 * sx, y: 22.0624 * sy))
        p.addLine(to: CGPoint(x: 10.5254 * sx, y: 21.3080 * sy))
        p.addLine(to: CGPoint(x: 15.3037 * sx, y: 18.5498 * sy))
        p.addCurve(to: CGPoint(x: 15.6964 * sx, y: 17.8685 * sy), control1: CGPoint(x: 15.5456 * sx, y: 18.4079 * sy), control2: CGPoint(x: 15.6949 * sx, y: 18.1490 * sy))
        p.addLine(to: CGPoint(x: 15.6964 * sx, y: 11.1316 * sy))
        p.addLine(to: CGPoint(x: 17.7164 * sx, y: 12.3002 * sy))
        p.addCurve(to: CGPoint(x: 17.7544 * sx, y: 12.3522 * sy), control1: CGPoint(x: 17.7367 * sx, y: 12.3105 * sy), control2: CGPoint(x: 17.7508 * sx, y: 12.3298 * sy))
        p.addLine(to: CGPoint(x: 17.7544 * sx, y: 17.9348 * sy))
        p.addCurve(to: CGPoint(x: 13.2599 * sx, y: 22.4292 * sy), control1: CGPoint(x: 17.7491 * sx, y: 20.4148 * sy), control2: CGPoint(x: 15.7399 * sx, y: 22.4240 * sy))
        p.closeSubpath()
        p.move(to: CGPoint(x: 3.5992 * sx, y: 18.3038 * sy))
        p.addCurve(to: CGPoint(x: 3.0646 * sx, y: 15.2901 * sy), control1: CGPoint(x: 3.0720 * sx, y: 17.3934 * sy), control2: CGPoint(x: 2.8827 * sx, y: 16.3263 * sy))
        p.addLine(to: CGPoint(x: 3.2066 * sx, y: 15.3753 * sy))
        p.addLine(to: CGPoint(x: 7.9896 * sx, y: 18.1335 * sy))
        p.addCurve(to: CGPoint(x: 8.7702 * sx, y: 18.1335 * sy), control1: CGPoint(x: 8.2306 * sx, y: 18.2749 * sy), control2: CGPoint(x: 8.5292 * sx, y: 18.2749 * sy))
        p.addLine(to: CGPoint(x: 14.6130 * sx, y: 14.7650 * sy))
        p.addLine(to: CGPoint(x: 14.6130 * sx, y: 17.0974 * sy))
        p.addCurve(to: CGPoint(x: 14.5798 * sx, y: 17.1589 * sy), control1: CGPoint(x: 14.6119 * sx, y: 17.1219 * sy), control2: CGPoint(x: 14.5997 * sx, y: 17.1445 * sy))
        p.addLine(to: CGPoint(x: 9.7400 * sx, y: 19.9502 * sy))
        p.addCurve(to: CGPoint(x: 3.5992 * sx, y: 18.3038 * sy), control1: CGPoint(x: 7.5893 * sx, y: 21.1891 * sy), control2: CGPoint(x: 4.8416 * sx, y: 20.4525 * sy))
        p.closeSubpath()
        p.move(to: CGPoint(x: 2.3408 * sx, y: 7.8956 * sy))
        p.addCurve(to: CGPoint(x: 4.7063 * sx, y: 5.9228 * sy), control1: CGPoint(x: 2.8717 * sx, y: 6.9794 * sy), control2: CGPoint(x: 3.7096 * sx, y: 6.2805 * sy))
        p.addLine(to: CGPoint(x: 4.7063 * sx, y: 11.6000 * sy))
        p.addCurve(to: CGPoint(x: 5.0942 * sx, y: 12.2765 * sy), control1: CGPoint(x: 4.7026 * sx, y: 11.8793 * sy), control2: CGPoint(x: 4.8513 * sx, y: 12.1386 * sy))
        p.addLine(to: CGPoint(x: 10.9086 * sx, y: 15.6308 * sy))
        p.addLine(to: CGPoint(x: 8.8885 * sx, y: 16.7993 * sy))
        p.addCurve(to: CGPoint(x: 8.8175 * sx, y: 16.7993 * sy), control1: CGPoint(x: 8.8663 * sx, y: 16.8111 * sy), control2: CGPoint(x: 8.8397 * sx, y: 16.8111 * sy))
        p.addLine(to: CGPoint(x: 3.9872 * sx, y: 14.0128 * sy))
        p.addCurve(to: CGPoint(x: 2.3408 * sx, y: 7.8720 * sy), control1: CGPoint(x: 1.8408 * sx, y: 12.7686 * sy), control2: CGPoint(x: 1.1047 * sx, y: 10.0230 * sy))
        p.closeSubpath()
        p.move(to: CGPoint(x: 18.9371 * sx, y: 11.7514 * sy))
        p.addLine(to: CGPoint(x: 13.1038 * sx, y: 8.3640 * sy))
        p.addLine(to: CGPoint(x: 15.1192 * sx, y: 7.2000 * sy))
        p.addCurve(to: CGPoint(x: 15.1902 * sx, y: 7.2000 * sy), control1: CGPoint(x: 15.1414 * sx, y: 7.1882 * sy), control2: CGPoint(x: 15.1680 * sx, y: 7.1882 * sy))
        p.addLine(to: CGPoint(x: 20.0205 * sx, y: 9.9913 * sy))
        p.addCurve(to: CGPoint(x: 19.3440 * sx, y: 18.0955 * sy), control1: CGPoint(x: 23.3136 * sx, y: 11.8915 * sy), control2: CGPoint(x: 22.9065 * sx, y: 16.7676 * sy))
        p.addLine(to: CGPoint(x: 19.3440 * sx, y: 12.4183 * sy))
        p.addCurve(to: CGPoint(x: 18.9370 * sx, y: 11.7513 * sy), control1: CGPoint(x: 19.3355 * sx, y: 12.1397 * sy), control2: CGPoint(x: 19.1808 * sx, y: 11.8863 * sy))
        p.closeSubpath()
        p.move(to: CGPoint(x: 20.9478 * sx, y: 8.7283 * sy))
        p.addLine(to: CGPoint(x: 20.8058 * sx, y: 8.6431 * sy))
        p.addLine(to: CGPoint(x: 16.0323 * sx, y: 5.8613 * sy))
        p.addCurve(to: CGPoint(x: 15.2469 * sx, y: 5.8613 * sy), control1: CGPoint(x: 15.7898 * sx, y: 5.7190 * sy), control2: CGPoint(x: 15.4894 * sx, y: 5.7190 * sy))
        p.addLine(to: CGPoint(x: 9.4090 * sx, y: 9.2297 * sy))
        p.addLine(to: CGPoint(x: 9.4090 * sx, y: 6.8974 * sy))
        p.addCurve(to: CGPoint(x: 9.4374 * sx, y: 6.8359 * sy), control1: CGPoint(x: 9.4065 * sx, y: 6.8732 * sy), control2: CGPoint(x: 9.4174 * sx, y: 6.8496 * sy))
        p.addLine(to: CGPoint(x: 14.2677 * sx, y: 4.0493 * sy))
        p.addCurve(to: CGPoint(x: 20.9479 * sx, y: 8.7093 * sy), control1: CGPoint(x: 17.5693 * sx, y: 2.1473 * sy), control2: CGPoint(x: 21.5928 * sx, y: 4.9539 * sy))
        p.closeSubpath()
        p.move(to: CGPoint(x: 8.3065 * sx, y: 12.8630 * sy))
        p.addLine(to: CGPoint(x: 6.2865 * sx, y: 11.6992 * sy))
        p.addCurve(to: CGPoint(x: 6.2485 * sx, y: 11.6425 * sy), control1: CGPoint(x: 6.2660 * sx, y: 11.6869 * sy), control2: CGPoint(x: 6.2521 * sx, y: 11.6661 * sy))
        p.addLine(to: CGPoint(x: 6.2485 * sx, y: 6.0742 * sy))
        p.addCurve(to: CGPoint(x: 13.6242 * sx, y: 2.6205 * sy), control1: CGPoint(x: 6.2535 * sx, y: 2.2647 * sy), control2: CGPoint(x: 10.6950 * sx, y: 0.1849 * sy))
        p.addLine(to: CGPoint(x: 13.4822 * sx, y: 2.7010 * sy))
        p.addLine(to: CGPoint(x: 8.7040 * sx, y: 5.4590 * sy))
        p.addCurve(to: CGPoint(x: 8.3113 * sx, y: 6.1403 * sy), control1: CGPoint(x: 8.4621 * sx, y: 5.6009 * sy), control2: CGPoint(x: 8.3128 * sx, y: 5.8598 * sy))
        p.closeSubpath()
        p.move(to: CGPoint(x: 9.4041 * sx, y: 10.4976 * sy))
        p.addLine(to: CGPoint(x: 12.0061 * sx, y: 8.9978 * sy))
        p.addLine(to: CGPoint(x: 14.6130 * sx, y: 10.4976 * sy))
        p.addLine(to: CGPoint(x: 14.6130 * sx, y: 13.4970 * sy))
        p.addLine(to: CGPoint(x: 12.0156 * sx, y: 14.9967 * sy))
        p.addLine(to: CGPoint(x: 9.4089 * sx, y: 13.4970 * sy))
        p.closeSubpath()
        return p
    }
}

// MARK: - 13. FINISH MODEL ROW

/// The model row on the Finish page. The success mark and the ready claim show only when the
/// selected model is ready on this Mac; any other download state reads as itself, so finishing
/// setup never claims a model that is still downloading, paused or failed.
enum OnboardingFinishModelRow: Equatable {
    case ready
    case pending(title: String, detail: String?, showsFailure: Bool)

    static func row(isModelReady: Bool, presentation: OnboardingModelDownloadPresentation) -> OnboardingFinishModelRow {
        guard !isModelReady && presentation.phase != .ready else { return .ready }
        return .pending(title: presentation.title, detail: presentation.detailLine,
                        showsFailure: presentation.phase == .failed)
    }
}
