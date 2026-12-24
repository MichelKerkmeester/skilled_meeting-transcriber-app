// ───────────────────────────────────────────────────────────────
// MODULE: Onboarding Progress Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import TranscriberApp

@Suite("OnboardingProgress")
struct OnboardingProgressTests {

    @Test("missing Cohere language defaults to english")
    func missingCohereLanguageDefaultsToEnglish() throws {
        let json = """
        {
          "schemaVersion": 2,
          "currentStep": 3,
          "userName": "Test User",
          "selectedBackendKey": "cohere",
          "selectedModelKey": "\(BackendOption.cohereTranscribe.model)",
          "hotkeyKeyCode": 55,
          "hotkeyLabel": "Left Cmd",
          "systemAudioRequested": true
        }
        """

        let progress = try JSONDecoder().decode(OnboardingProgress.self, from: Data(json.utf8))

        #expect(progress.selectedBackendKey == BackendOption.cohereTranscribe.backend)
        #expect(progress.selectedModelKey == BackendOption.cohereTranscribe.model)
        #expect(progress.selectedCohereLanguageCode == CohereTranscribeLanguage.english.rawValue)
    }

    @Test("unsupported Cohere language is normalized")
    func unsupportedCohereLanguageFallsBackToEnglish() throws {
        let json = """
        {
          "schemaVersion": 3,
          "currentStep": 1,
          "userName": "Test User",
          "selectedBackendKey": "cohere",
          "selectedModelKey": "\(BackendOption.cohereTranscribe.model)",
          "selectedCohereLanguageCode": "xx",
          "hotkeyKeyCode": 55,
          "hotkeyLabel": "Left Cmd"
        }
        """

        let progress = try JSONDecoder().decode(OnboardingProgress.self, from: Data(json.utf8))

        #expect(progress.selectedCohereLanguageCode == CohereTranscribeLanguage.english.rawValue)
    }

    @Test("missing onboarding use case defaults to dictation")
    func missingOnboardingUseCaseDefaultsToDictation() throws {
        let json = """
        {
          "schemaVersion": 3,
          "currentStep": 1,
          "userName": "Test User",
          "selectedBackendKey": "fluidaudio",
          "selectedModelKey": "FluidInference/parakeet-tdt-0.6b-v3-coreml",
          "hotkeyKeyCode": 55,
          "hotkeyLabel": "Left Cmd"
        }
        """

        let progress = try JSONDecoder().decode(OnboardingProgress.self, from: Data(json.utf8))

        #expect(progress.onboardingUseCaseRawValue == OnboardingUseCase.dictation.rawValue)
    }

    @Test("current schema is five and old schema steps migrate to the six-view flow")
    func schemaMigration() throws {
        #expect(OnboardingProgress.currentSchemaVersion == 5)
        #expect(OnboardingProgress.migratedStep(from: 0) == 0)
        #expect(OnboardingProgress.migratedStep(from: 1) == 1)
        #expect(OnboardingProgress.migratedStep(from: 2) == 2)
        #expect(OnboardingProgress.migratedStep(from: 3) == 3)
        #expect(OnboardingProgress.migratedStep(from: 4) == OnboardingFlow.dictationTestStep)
        #expect(OnboardingProgress.migratedStep(from: 5) == OnboardingFlow.finishStep)
        #expect(OnboardingProgress.migratedStep(from: 6) == OnboardingFlow.finishStep)
        let json = """
        {
          "schemaVersion": 4,
          "currentStep": 4,
          "userName": "Test User",
          "selectedBackendKey": "fluidaudio",
          "selectedModelKey": "FluidInference/parakeet-tdt-0.6b-v3-coreml",
          "hotkeyKeyCode": 61,
          "hotkeyLabel": "Right Option",
          "systemAudioRequested": true,
          "onboardingUseCaseRawValue": "dictation_and_meetings",
          "modelDownloadProgress": 0.62,
          "modelDownloadStatus": "350 of 565 MB"
        }
        """
        let progress = try JSONDecoder().decode(OnboardingProgress.self, from: Data(json.utf8))
        #expect(progress.currentStep == OnboardingFlow.dictationTestStep)
        #expect(progress.hotkey == HotkeyConfig(keyCode: 61, label: "Right Option"))
        #expect(progress.systemAudioRequested)
        #expect(progress.onboardingUseCaseRawValue == OnboardingUseCase.dictationAndMeetings.rawValue)
        #expect(progress.modelDownloadProgress == 0.62)
        #expect(progress.modelDownloadStatus == "350 of 565 MB")
        #expect(progress.meetingStartChoice == .askMe)
    }

    @Test("meeting start choice defaults to Ask me and round-trips Manual")
    func meetingStartChoiceRoundTrip() throws {
        let manual = OnboardingProgress(
            currentStep: 4,
            userName: "Test User",
            selectedBackendKey: BackendOption.parakeetUnified.backend,
            selectedModelKey: BackendOption.parakeetUnified.model,
            hotkey: .default,
            meetingStartChoice: .manual
        )
        let decoded = try JSONDecoder().decode(OnboardingProgress.self, from: JSONEncoder().encode(manual))
        #expect(decoded.meetingStartChoice == .manual)
        #expect(decoded.meetingStartChoiceRawValue == OnboardingMeetingStartChoice.manual.rawValue)
        #expect(OnboardingMeetingStartChoice.askMe.showsMeetingPrompt)
        #expect(!OnboardingMeetingStartChoice.manual.showsMeetingPrompt)
        #expect(OnboardingMeetingStartChoice.resolved("unknown") == .askMe)
    }

    @Test("model download display progress round-trips")
    func modelDownloadDisplayProgressRoundTrips() throws {
        let progress = OnboardingProgress(
            currentStep: 4,
            userName: "Test User",
            selectedBackendKey: "fluidaudio",
            selectedModelKey: "FluidInference/parakeet-tdt-0.6b-v3-coreml",
            hotkey: HotkeyConfig(keyCode: 55, label: "Left Cmd"),
            modelDownloadProgress: 0.42,
            modelDownloadStatus: "189 MB of 450 MB"
        )

        let data = try JSONEncoder().encode(progress)
        let decoded = try JSONDecoder().decode(OnboardingProgress.self, from: data)

        #expect(decoded.modelDownloadProgress == 0.42)
        #expect(decoded.modelDownloadStatus == "189 MB of 450 MB")
    }

    @Test("combination dictation shortcut survives onboarding progress round trip")
    func combinationDictationShortcutRoundTrips() throws {
        let chord = HotkeyConfig.combination(modifiers: [.control, .option], keyCode: 49)
        let progress = OnboardingProgress(
            currentStep: OnboardingFlow.dictationTestStep,
            userName: "Test User",
            selectedBackendKey: "fluidaudio",
            selectedModelKey: "FluidInference/parakeet-tdt-0.6b-v3-coreml",
            hotkey: chord
        )

        let decoded = try JSONDecoder().decode(OnboardingProgress.self, from: JSONEncoder().encode(progress))

        #expect(decoded.hotkey == chord)
        #expect(decoded.hotkey.label == "⌃⌥Space")
    }

    @Test("legacy and invalid onboarding shortcuts resume with a live hotkey")
    func legacyAndInvalidOnboardingShortcuts() throws {
        let legacy = try JSONDecoder().decode(OnboardingProgress.self, from: Data("""
        {
          "schemaVersion": 4,
          "currentStep": 2,
          "userName": "Test User",
          "selectedBackendKey": "fluidaudio",
          "selectedModelKey": "FluidInference/parakeet-tdt-0.6b-v3-coreml",
          "hotkeyKeyCode": 55,
          "hotkeyLabel": "Left Cmd"
        }
        """.utf8))
        #expect(legacy.hotkey == HotkeyConfig(keyCode: 55, label: "Left Cmd"))

        // A combination saved without its key code would otherwise register nothing.
        let truncated = try JSONDecoder().decode(OnboardingProgress.self, from: Data("""
        {
          "schemaVersion": 4,
          "currentStep": 2,
          "userName": "Test User",
          "selectedBackendKey": "fluidaudio",
          "selectedModelKey": "FluidInference/parakeet-tdt-0.6b-v3-coreml",
          "hotkeyKeyCode": 65535,
          "hotkeyLabel": "⌘⇧D",
          "hotkeyCombinationModifiers": 1179648
        }
        """.utf8))
        #expect(truncated.hotkey == .default)
    }

    @Test("dictation test resume threshold persists through decode and round trip")
    func dictationTestResumeThresholdPersists() throws {
        let threshold = OnboardingFlow.dictationTestStep
        #expect(threshold == 5)

        let json = """
        {
          "schemaVersion": 3,
          "currentStep": 4,
          "userName": "Test User",
          "selectedBackendKey": "fluidaudio",
          "selectedModelKey": "FluidInference/parakeet-tdt-0.6b-v3-coreml",
          "hotkeyKeyCode": 55,
          "hotkeyLabel": "Left Cmd"
        }
        """
        let decoded = try JSONDecoder().decode(OnboardingProgress.self, from: Data(json.utf8))
        #expect(decoded.currentStep == threshold)

        for step in [threshold - 1, threshold, threshold + 1] {
            let progress = OnboardingProgress(
                currentStep: step,
                userName: "Test User",
                selectedBackendKey: "fluidaudio",
                selectedModelKey: "FluidInference/parakeet-tdt-0.6b-v3-coreml",
                hotkey: HotkeyConfig(keyCode: 55, label: "Left Cmd")
            )
            let roundTripped = try JSONDecoder().decode(
                OnboardingProgress.self,
                from: JSONEncoder().encode(progress)
            )
            #expect(roundTripped.currentStep == step)
        }
    }

    @Test("meeting permissions do not block dictation step resume")
    func meetingPermissionsDoNotBlockDictationResume() {
        let permissions = OnboardingPermissionSnapshot(
            microphone: true,
            accessibility: true,
            inputMonitoring: true,
            systemAudio: false,
            screenRecording: false
        )

        let step = OnboardingPermissionGate.resumeStep(
            requestedStep: OnboardingFlow.dictationTestStep,
            permissions: permissions,
            useCase: .dictation,
            permissionsStep: OnboardingFlow.permissionsStep,
            dictationTestStep: OnboardingFlow.dictationTestStep
        )

        #expect(OnboardingPermissionGate.hasRequiredDictationPermissions(permissions))
        #expect(step == OnboardingFlow.dictationTestStep)
    }

    @Test("missing core permission resumes at permissions step")
    func missingCorePermissionResumesAtPermissionsStep() {
        let permissions = OnboardingPermissionSnapshot(
            microphone: true,
            accessibility: true,
            inputMonitoring: false,
            systemAudio: true,
            screenRecording: true
        )

        let step = OnboardingPermissionGate.resumeStep(
            requestedStep: OnboardingFlow.dictationTestStep,
            permissions: permissions,
            useCase: .dictation,
            permissionsStep: OnboardingFlow.permissionsStep,
            dictationTestStep: OnboardingFlow.dictationTestStep
        )

        #expect(!OnboardingPermissionGate.hasRequiredDictationPermissions(permissions))
        #expect(step == OnboardingFlow.permissionsStep)
    }

    @Test("meetings-only resume requires microphone before leaving the shared view")
    func meetingsOnlyResumeRequiresMicrophone() {
        let permissions = OnboardingPermissionSnapshot(
            microphone: false,
            accessibility: false,
            inputMonitoring: false,
            systemAudio: false,
            screenRecording: false
        )

        let step = OnboardingPermissionGate.resumeStep(
            requestedStep: OnboardingFlow.finishStep,
            permissions: permissions,
            useCase: .meetings,
            permissionsStep: OnboardingFlow.permissionsStep,
            dictationTestStep: OnboardingFlow.dictationTestStep
        )

        #expect(!OnboardingPermissionGate.hasRequiredPermissions(permissions, for: .meetings))
        #expect(step == OnboardingFlow.permissionsStep)
    }

    @Test("a meetings-only resume on Calendar returns to permissions without them")
    func meetingsOnlyCalendarResumeIsGated() {
        let permissions = OnboardingPermissionSnapshot(
            microphone: true, accessibility: false, inputMonitoring: false,
            systemAudio: false, screenRecording: false
        )
        let step = OnboardingPermissionGate.resumeStep(
            requestedStep: OnboardingFlow.calendarStep,
            permissions: permissions,
            useCase: .meetings,
            permissionsStep: OnboardingFlow.permissionsStep,
            dictationTestStep: OnboardingFlow.dictationTestStep
        )
        #expect(step == OnboardingFlow.permissionsStep)
    }

    @Test("meetings-only requires system audio but not input monitoring")
    func meetingsOnlyRequiresSystemAudioButNotInputMonitoring() {
        let permissions = OnboardingPermissionSnapshot(
            microphone: true,
            accessibility: false,
            inputMonitoring: false,
            systemAudio: true,
            screenRecording: false
        )

        let step = OnboardingPermissionGate.resumeStep(
            requestedStep: OnboardingFlow.finishStep,
            permissions: permissions,
            useCase: .meetings,
            permissionsStep: OnboardingFlow.permissionsStep,
            dictationTestStep: OnboardingFlow.dictationTestStep
        )

        #expect(OnboardingPermissionGate.hasRequiredMeetingPermissions(permissions))
        #expect(OnboardingPermissionGate.hasRequiredPermissions(permissions, for: .meetings))
        #expect(step == OnboardingFlow.finishStep)
    }

    @Test("meetings-only cannot leave permissions without system audio")
    func meetingsOnlyMissingSystemAudioResumesAtPermissionsStep() {
        let permissions = OnboardingPermissionSnapshot(
            microphone: true,
            accessibility: false,
            inputMonitoring: false,
            systemAudio: false,
            screenRecording: false
        )

        let step = OnboardingPermissionGate.resumeStep(
            requestedStep: OnboardingFlow.finishStep,
            permissions: permissions,
            useCase: .meetings,
            permissionsStep: OnboardingFlow.permissionsStep,
            dictationTestStep: OnboardingFlow.dictationTestStep
        )

        #expect(!OnboardingPermissionGate.hasRequiredMeetingPermissions(permissions))
        #expect(!OnboardingPermissionGate.hasRequiredPermissions(permissions, for: .meetings))
        #expect(OnboardingPermissionGate.hasRequiredStartupPermissions(permissions, for: .meetings))
        #expect(step == OnboardingFlow.permissionsStep)
    }

    @Test("ScreenCaptureKit meetings require Screen Recording instead of the CoreAudio permission")
    func screenCaptureKitMeetingsRequireScreenRecording() {
        let permissions = OnboardingPermissionSnapshot(
            microphone: true,
            accessibility: false,
            inputMonitoring: false,
            systemAudio: false,
            screenRecording: true
        )

        #expect(OnboardingPermissionGate.hasRequiredMeetingPermissions(
            permissions,
            useCoreAudioTap: false
        ))
        #expect(OnboardingPermissionGate.hasRequiredPermissions(
            permissions,
            for: .meetings,
            useCoreAudioTap: false
        ))
        #expect(!OnboardingPermissionGate.hasRequiredPermissions(permissions, for: .meetings))
    }

    @Test("voice notes require microphone and input monitoring")
    func voiceNotesRequireMicrophoneAndInputMonitoring() {
        let permissions = OnboardingPermissionSnapshot(
            microphone: true,
            accessibility: false,
            inputMonitoring: true,
            systemAudio: false,
            screenRecording: false
        )

        let step = OnboardingPermissionGate.resumeStep(
            requestedStep: OnboardingFlow.dictationTestStep,
            permissions: permissions,
            useCase: .voiceNotes,
            permissionsStep: OnboardingFlow.permissionsStep,
            dictationTestStep: OnboardingFlow.dictationTestStep
        )

        #expect(OnboardingPermissionGate.hasRequiredVoiceNotesPermissions(permissions))
        #expect(OnboardingPermissionGate.hasRequiredPermissions(permissions, for: .voiceNotes))
        #expect(step == OnboardingFlow.dictationTestStep)
    }

    @Test("voice notes cannot leave permissions without input monitoring")
    func voiceNotesMissingInputMonitoringResumesAtPermissionsStep() {
        let permissions = OnboardingPermissionSnapshot(
            microphone: true,
            accessibility: false,
            inputMonitoring: false,
            systemAudio: false,
            screenRecording: false
        )

        let step = OnboardingPermissionGate.resumeStep(
            requestedStep: OnboardingFlow.dictationTestStep,
            permissions: permissions,
            useCase: .voiceNotes,
            permissionsStep: OnboardingFlow.permissionsStep,
            dictationTestStep: OnboardingFlow.dictationTestStep
        )

        #expect(!OnboardingPermissionGate.hasRequiredVoiceNotesPermissions(permissions))
        #expect(step == OnboardingFlow.permissionsStep)
    }

    @Test("multi-select permission requirements use the strictest capability union")
    func multiSelectPermissionUnion() {
        let voiceAndMeetings = OnboardingPermissionSnapshot(
            microphone: true,
            accessibility: false,
            inputMonitoring: true,
            systemAudio: true,
            screenRecording: false
        )
        #expect(OnboardingPermissionGate.hasRequiredPermissions(voiceAndMeetings, for: .voiceNotesAndMeetings))

        var voiceAndMeetingsWithoutSystemAudio = voiceAndMeetings
        voiceAndMeetingsWithoutSystemAudio.systemAudio = false
        #expect(!OnboardingPermissionGate.hasRequiredPermissions(
            voiceAndMeetingsWithoutSystemAudio,
            for: .voiceNotesAndMeetings
        ))

        let everythingWithoutAccessibility = OnboardingPermissionSnapshot(
            microphone: true,
            accessibility: false,
            inputMonitoring: true,
            systemAudio: true,
            screenRecording: false
        )
        #expect(!OnboardingPermissionGate.hasRequiredPermissions(everythingWithoutAccessibility, for: .everything))

        var everythingGranted = everythingWithoutAccessibility
        everythingGranted.accessibility = true
        #expect(OnboardingPermissionGate.hasRequiredPermissions(everythingGranted, for: .everything))
    }
}
