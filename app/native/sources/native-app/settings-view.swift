// ───────────────────────────────────────────────────────────────
// MODULE: Settings View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import AVFoundation
import SwiftUI
import TranscriberCore
import UniformTypeIdentifiers

private struct MicrophoneOption: Identifiable {
    let uid: String?
    let label: String

    var id: String { uid ?? "__automatic__" }
}

enum SettingsPermissionRefreshReason {
    case initialDisplay
    case permissionRequested
    case settingsSelected
    case appActivated

    var refreshesLaunchAtLogin: Bool {
        self == .appActivated
    }

    var refreshesSystemAudio: Bool {
        switch self {
        case .initialDisplay, .settingsSelected, .appActivated:
            true
        case .permissionRequested:
            false
        }
    }
}

struct ICloudLinkedDevicePresentation: Equatable {
    let name: String
    let platformLabel: String
    let systemImage: String

    init(name: String, platform: String?) {
        self.name = name
        switch platform?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "ipados":
            platformLabel = "iPad"
            systemImage = "ipad"
        case "ios":
            platformLabel = "iPhone"
            systemImage = "iphone.gen3"
        default:
            platformLabel = "Device"
            systemImage = "iphone.gen3"
        }
    }
}

/// The lines under the sync row's label: the status, then the last sync and the missing device.
/// Each takes a line of its own, so a row with more to say grows and its button moves to the top.
/// A failed sync draws its status as a warning of its own and passes no status here.
enum ICloudSyncRowCopy {
    /// The states a sync that could not go on ends in. Each waits for the person.
    static func isFailure(_ state: ICloudBridgeState) -> Bool {
        switch state {
        case .needsICloud, .needsReconnection, .needsAccountReplacement, .error: true
        case .notConfigured, .checkingICloud, .syncing, .active: false
        }
    }

    static func description(status: String?, lastSynced: String?, unlinkedDevice: String?) -> String {
        [status, lastSynced.map { "Last synced: \($0)" }, unlinkedDevice]
            .compactMap { $0 }
            .joined(separator: "\n")
    }
}

private struct ICloudLinkedDeviceRow: View {
    let device: ICloudLinkedDevicePresentation

    var body: some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            TranscriberStoredIcon(symbol: device.systemImage, size: TranscriberTheme.glyphLarge)
                .foregroundStyle(TranscriberTheme.accentText)
                .frame(width: SettingsViewMetrics.linkedDeviceTile, height: SettingsViewMetrics.linkedDeviceTile)
                .background(TranscriberTheme.accentSubtle)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: SettingsViewMetrics.linkedDeviceLineSpacing) {
                Text(device.name)
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .lineLimit(1)
                Text("\(device.platformLabel) · Linked")
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }

            TranscriberIcon(.checkCircle, size: TranscriberTheme.glyphMedium, weight: .state)
                .foregroundStyle(TranscriberTheme.successText)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, TranscriberTheme.spacing8)
        .padding(.vertical, TranscriberTheme.spacing6)
        .background(TranscriberStatusTone.success.fill)
        .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
        .overlay {
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                .strokeBorder(TranscriberStatusTone.success.border, lineWidth: 1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(device.platformLabel) \(device.name), linked")
    }
}

/// The heading of a Settings section, one role and one line height on every section, About too.
struct SettingsPaneTitle: View {
    static let height: CGFloat = 32

    let title: String

    var body: some View {
        Text(title)
            .font(TranscriberTheme.title2())
            .foregroundStyle(TranscriberTheme.textPrimary)
            .accessibilityAddTraits(.isHeader)
            .frame(minHeight: rem(Self.height), alignment: .leading)
    }
}

/// Hands a Jump to section panel the room from its top to the end of the surface behind it, so a
/// list too long for that room rests on whole rows over More below instead of leaving the window.
struct SettingsJumpPanelFit<Panel: View>: View {
    /// The named coordinate space the panel has to end in, or nil for the scroll view around it.
    private let surface: String?
    private let panel: (_ maximumHeight: CGFloat?) -> Panel
    /// How far under the panel's top the surface ends, in drawn points.
    @State private var below: CGFloat? = nil

    init(surface: String? = nil, @ViewBuilder panel: @escaping (_ maximumHeight: CGFloat?) -> Panel) {
        self.surface = surface
        self.panel = panel
    }

    var body: some View {
        let room = below.map { SettingsPageMetrics.jumpPanelRoom(below: $0, factor: TranscriberTheme.zoom.factor) }
        panel(room)
            // Drawn anew once the room is known, so a cut list opens with its selected row in view.
            .id(room == nil)
            .onGeometryChange(for: CGFloat?.self) { [surface] proxy in
                proxy.bounds(of: surface.map { NamedCoordinateSpace.named($0) } ?? .scrollView)?.maxY
            } action: { below = $0 }
    }
}

struct SettingsView: View {
    private enum Metrics {
        static let jumpPanelWidth: CGFloat = 260
        /// Clears the title row's top inset and its 32 point height, so the panel opens under the trigger.
        static let jumpPanelOffset: CGFloat = 52
    }

    let appState: AppState
    let controller: TranscriberController
    @ObservedObject private var cotypist = CotypistSetup.shared
    /// Keeps the count of one test's page apart from pages other tests draw at the same time.
    private let counterScope: String
    /// A pane counts as shown while the Settings page is the main window's open page.
    private var isShown: Bool { appState.selectedTab == .settings }

    fileprivate enum OpenAIConnectionTestState: Equatable {
        case idle
        case testing
        case success
        case failed(String)
    }

    @State private var chatGPTSignInError: String?
    @FocusState private var focusedIntegerLabel: String?
    @State private var isSigningInChatGPT = false
    @State private var claudeCodeAuthStatus: ClaudeCodeAuthenticationStatus?
    @State private var claudeCodeSignInError: String?
    @State private var isShowingInvalidClaudeCodeExecutableAlert = false
    @State private var isWaitingForClaudeCodeSignIn = false
    @State private var isShowingClaudeCodeAdvanced = false
    @State private var isShowingSummaryOutputAdvanced = false
    @State private var ownCalendarForms = CalendarEventForms()
    @Environment(\.settingsCalendarRenderState) private var calendarRender
    @State private var isShowingMeetingsJump = false
    @Environment(\.settingsMeetingsJumpRender) private var meetingsJumpRender
    @Environment(\.settingsKeyOwner) private var keyOwner
    @Environment(\.settingsFormRenderLoading) private var renderLoading
    @Environment(\.widgetsEditorRenderState) private var widgetsEditorRender

    /// Before the first model availability scan lands, rows would show guessed availability, so
    /// the form shows its loading placeholder under the section title instead.
    private var isLoadingForm: Bool {
        renderLoading || appState.awaitsFirstAvailabilityScan
    }
    @State private var meetingsJumpIndex = 0
    /// The section the jump panel last moved to, checked in the panel so the current place reads.
    @State private var meetingsJumpCurrent: String?
    @FocusState private var meetingsJumpTriggerFocused: Bool
    @State private var isShowingDictionaryAccessibilityPrompt = false
    @State private var isPreviewingClip = false
    @State private var selectedPane: SettingsPane
    private var downloadedBackendOptions: [BackendOption] { BackendOption.compatibleOptions().filter { appState.settingsModelAvailability.contains($0) } }
    private var downloadedPostProcOptions: [PostProcessorOption] { PostProcessorOption.all.filter { appState.settingsModelAvailability.postProcessorIDs.contains($0.id) } }
    private var downloadedMeetingLiveCaptionBackends: [MeetingLiveCaptionBackend] { MeetingLiveCaptionBackend.allCases.filter { appState.settingsModelAvailability.liveCaptionIDs.contains($0.rawValue) } }
    @State private var audioInputDevices: [AudioInputDeviceInfo] = []
    @State private var audioInputDeviceRefreshTask: Task<Void, Never>?
    @State private var permissionMonitoringClientID = UUID()
    @State private var isCleanupPromptManagerPresented = false
    @AppStorage("settings.pendingScreenContextEnable") private var pendingScreenContextEnable = false
    @AppStorage("settings.pendingScreenContextRequestedAt") private var pendingScreenContextRequestedAt = 0.0
    @State private var systemAudioGranted = false
    @State private var isCheckingSystemAudioPermission = false
    @State private var calendarPermission = CalendarPermissionState()
    @State private var calendarSourcesRefresh = CalendarSourceRefreshState()
    @State private var isShowingICloudSyncReconnectConfirmation = false
    @State private var isShowingICloudSyncResetConfirmation = false
    @State private var isShowingIPhoneBridgeQRCode = false
    @State private var openAIDictationAPIKey: String = ""
    @State private var openAITestState: OpenAIConnectionTestState = .idle
    @State private var stacksSettingsControls = false

    init(appState: AppState, controller: TranscriberController, counterScope: String = "") {
        self.appState = appState
        self.controller = controller
        self.counterScope = counterScope
        _selectedPane = State(initialValue: appState.selectedSettingsPane)
    }

    private var micGranted: Bool {
        appState.interactionPermissionSnapshot?.microphone ?? false
    }

    private var accessibilityGranted: Bool {
        appState.interactionPermissionSnapshot?.accessibility ?? false
    }

    private var inputMonitoringGranted: Bool {
        appState.interactionPermissionSnapshot?.inputMonitoring ?? false
    }

    private var screenRecordingGranted: Bool {
        appState.interactionPermissionSnapshot?.screenRecording ?? false
    }

    // Uniform width for menus and fields; switches use `settingsCompactRow`.
    @Environment(\.transcriberPageWidth) private var pageWidth
    @Environment(\.settingsTrailingRoom) private var trailingRoom
    private let controlWidth = SettingsLayout.controlWidth
    // Model/provider rows use the same default as every other settings control.
    private var meetingControlWidth: CGFloat { controlWidth }

    private var dictationBackendOptions: [BackendOption] {
        guard appState.dictationProvider.isHosted else {
            return backendOptions(including: appState.selectedBackend)
        }
        return downloadedBackendOptions.filter(\.supportsHostedDictationFallback)
    }

    private var displayedDictationBackend: BackendOption? {
        guard appState.dictationProvider.isHosted else { return appState.selectedBackend }
        return BackendOption.resolveHostedDictationFallback(
            selected: appState.selectedBackend,
            available: dictationBackendOptions
        )
    }

    private var disabledDictationBackendLabels: Set<String> {
        guard !appState.selectedPostProcessorBackend.isCompatible(with: .gemma4E2BLiteRT),
              dictationBackendOptions.contains(where: { $0.backend == "gemma4-litert" }) else { return [] }
        return Set(dictationBackendOptions.filter { $0.backend == "gemma4-litert" }.map(\.label))
    }

    private var meetingBackendOptions: [BackendOption] {
        downloadedBackendOptions.filter(\.supportsMeetingTranscription)
    }

    private var usesUnifiedMeetingTranscript: Bool {
        appState.config.enableLiveStreamingPartials
            && appState.config.resolvedMeetingLiveCaptionBackend.producesFinalTranscript
            && downloadedMeetingLiveCaptionBackends.contains(appState.config.resolvedMeetingLiveCaptionBackend)
    }

    private var meetingLiveTranscriptDescription: String {
        let selected = appState.config.resolvedMeetingLiveCaptionBackend
        if appState.config.enableLiveStreamingPartials, selected == .mistralRealtime { return MeetingModelCopy.hostedLiveEffect }
        guard appState.config.enableLiveStreamingPartials,
              downloadedMeetingLiveCaptionBackends.contains(selected) else {
            return "Shows completed transcript segments only."
        }
        if usesUnifiedMeetingTranscript {
            return "Creates the live and final transcript."
        }
        if selected == .selectedModelBuffered {
            guard appState.selectedMeetingTranscriptionBackend.supportsBufferedLiveTranscription else {
                return "Choose Parakeet or Whisper as the final model to enable this preview."
            }
            return "Previews the selected Parakeet or Whisper model while recording. Completed segments remain authoritative."
        }
        return "Adds a low-latency preview."
    }

    private var selectedMeetingBackendLabel: String {
        if meetingBackendOptions.contains(appState.selectedMeetingTranscriptionBackend) {
            return appState.selectedMeetingTranscriptionBackend.label
        }
        return meetingBackendOptions.first?.label ?? "No downloaded models"
    }

    private var cleanupPromptPresets: [TranscriptCleanupPromptPreset] {
        TranscriptCleanupPrompts.presets(custom: appState.config.customTranscriptCleanupPrompts)
    }

    private var cleanupBackendOptions: [TranscriptCleanupBackendOption] {
        TranscriptCleanupBackendOption.all.filter { !$0.isGemma4LiteRT }
    }

    private var selectedQuilBackend: TranscriptCleanupBackendOption {
        TranscriptCleanupBackendOption.resolved(appState.config.quilBackend)
    }

    private var selectedQuilModelSource: QuilModelSourceOption {
        QuilModelSourceOption.resolved(for: selectedQuilBackend)
    }

    private var quilLocalModels: [OnDeviceCleanupModel] {
        var models: [OnDeviceCleanupModel] = []
        for model in Gemma4LiteRTModel.generalPurpose where appState.settingsModelAvailability.gemmaIDs.contains(model.rawValue) {
            models.append(.gemma4(model))
        }
        return models
    }

    private var selectedQuilLocalModelLabel: String {
        if selectedQuilBackend == .gemma4LiteRT {
            return Gemma4LiteRTModel.resolved(appState.config.quilModel).label
        }
        return quilLocalModels.first(where: { $0.id == appState.config.quilModel })?.quilLabel
            ?? quilLocalModels.first?.quilLabel
            ?? "No compatible model"
    }

    private var selectedCleanupBackendLabel: String {
        appState.selectedPostProcessorBackend.isOnDevice
            ? TranscriptCleanupBackendOption.local.label
            : appState.selectedPostProcessorBackend.label
    }

    private var onDeviceCleanupModels: [OnDeviceCleanupModel] {
        var models = downloadedPostProcOptions
            .filter { $0.isCompatible(with: appState.selectedBackend) }
            .map(OnDeviceCleanupModel.gguf)
        if TranscriptCleanupBackendOption.gemma4LiteRT.isCompatible(with: appState.selectedBackend) {
            for model in Gemma4LiteRTModel.allCases where appState.settingsModelAvailability.gemmaIDs.contains(model.rawValue) {
                models.append(.gemma4(model))
            }
        }
        return models
    }

    private var selectedOnDeviceCleanupModelLabel: String {
        if appState.selectedPostProcessorBackend == .gemma4LiteRT {
            return Gemma4LiteRTModel.resolved(appState.config.postProcessorGemmaModel).label
        }
        let selectedID = appState.activePostProcessor.id
        return onDeviceCleanupModels.first(where: { $0.id == selectedID })?.label
            ?? onDeviceCleanupModels.first?.label
            ?? ""
    }

    private var selectedCleanupPromptName: String {
        cleanupPromptPresets.first { $0.id == appState.config.activeTranscriptCleanupPromptId }?.name
            ?? TranscriptCleanupPrompts.builtIns[0].name
    }

    private var cleanupModelUsesFixedPrompt: Bool {
        (appState.selectedPostProcessorBackend == .local
            && appState.activePostProcessor.inputFormat != .configurable)
            || (appState.selectedPostProcessorBackend == .gemma4LiteRT
                && Gemma4LiteRTModel.resolved(appState.config.postProcessorGemmaModel).isCleanupOnly)
    }

    private var gemmaCleanupIsUnavailable: Bool {
        !appState.settingsModelAvailability.gemmaIDs.isEmpty
            && !TranscriptCleanupBackendOption.gemma4LiteRT.isCompatible(with: appState.selectedBackend)
    }

    private var cleanupBackendDescription: String {
        if appState.selectedPostProcessorBackend.isOnDevice {
            return onDeviceCleanupModels.isEmpty
                ? "Download a cleanup model from Models to refine dictations on this Mac."
                : "Refines dictated text on this Mac."
        }
        return "Sends dictated text to \(appState.selectedPostProcessorBackend.label) and may add latency."
    }

    private var selectedCohereLanguage: CohereTranscribeLanguage {
        appState.config.resolvedCohereLanguage
    }

    private var selectedUpcomingMeetingsWindow: UpcomingMeetingsWindow {
        appState.config.upcomingMeetingsWindow
    }

    private var selectedBodhanLanguage: BodhanLanguage {
        appState.config.resolvedBodhanLanguage
    }

    private var selectedNemotron35Language: Nemotron35Language {
        appState.config.resolvedNemotron35Language
    }
    private var selectedWhisperLanguage: WhisperKitLanguage {
        appState.config.resolvedWhisperLanguage
    }

    private var dictationMicrophoneOptions: [MicrophoneOption] {
        microphoneOptions(selectedUID: appState.config.dictationInputDeviceUID)
    }

    private var selectedDictationMicrophoneLabel: String {
        let selectedUID = appState.config.dictationInputDeviceUID
        return dictationMicrophoneOptions.first(where: { $0.uid == selectedUID })?.label ?? "Automatic"
    }

    private var meetingMicrophoneOptions: [MicrophoneOption] {
        microphoneOptions(selectedUID: appState.config.meetingInputDeviceUID)
    }

    private var selectedMeetingMicrophoneLabel: String {
        let selectedUID = appState.config.meetingInputDeviceUID
        return meetingMicrophoneOptions.first(where: { $0.uid == selectedUID })?.label ?? "Automatic"
    }

    private func microphoneOptions(selectedUID: String?) -> [MicrophoneOption] {
        var options = [MicrophoneOption(uid: nil, label: "Automatic")]
        options += audioInputDevices.map { MicrophoneOption(uid: $0.uid, label: $0.name) }
        if let selectedUID, !options.contains(where: { $0.uid == selectedUID }) {
            options.append(MicrophoneOption(uid: selectedUID, label: "Selected microphone unavailable"))
        }
        return options
    }

    @State private var presentationCatalog = SettingsPresentationCatalog()

    private var activeFeatureTourTarget: FeatureTourTarget? {
        appState.activeFeatureTourTarget
    }

    var body: some View {
        // Geometry, hover and permission updates reuse the same catalog.
        settingsContent.environment(\.transcriberSettingDefinitions, presentationCatalog.definitions(for: controller))
    }

    private var settingsContent: some View {
        SettingsPageLayout {
            settingsForm
        }
    }

    private var settingsForm: some View {
        ScrollViewReader { scrollProxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // Meetings draws its own title beside its Jump to section trigger.
                    if selectedPane != .meetings || isLoadingForm {
                        paneTitle(SettingsTab(selectedPane).title)
                            .settingsFormColumn()
                    }
                    if isLoadingForm {
                        SettingsFormSkeleton()
                    } else {
                        SettingsPaneShell(inputs: paneInputs, counterScope: counterScope) { inputs in
                            paneContent(inputs)
                        }
                        .equatable()
                    }
                }
                .background {
                    // One page-level breakpoint; individual rows do not measure themselves.
                    GeometryReader { proxy in
                        Color.clear
                            .onAppear { updateSettingsControlStacking(contentWidth: proxy.size.width) }
                            .onChange(of: proxy.size.width) { _, width in
                                updateSettingsControlStacking(contentWidth: width)
                            }
                            // The breakpoint scales with zoom, so a zoom step can cross it at an unchanged width.
                            .onChange(of: TranscriberTheme.zoom.factor) { _, _ in
                                updateSettingsControlStacking(contentWidth: proxy.size.width)
                            }
                    }
                }
                .environment(\.settingsStacksControls, stacksSettingsControls)
                // The Settings page draws each group's rows in one card, in a centred column
                // that stops growing on wide windows so rows stay a readable length.
                .environment(\.settingsGroupStyle, .formCard)
                .disclosureGroupStyle(TranscriberDisclosureStyle(metric: { rem($0) }))
                .frame(maxWidth: SettingsPageMetrics.formWidth)
                .padding(.horizontal, TranscriberFluidLength.pageGutter.points(width: pageWidth))
                .padding(.top, rem(SettingsFormMetrics.formTopInset))
                .padding(.bottom, TranscriberTheme.spacing32)
                .frame(maxWidth: .infinity)
                .coordinateSpace(name: SettingsFormArea.name)
                // The scroll view runs to the window's edge. The form stays by the side list and
                // only the Widgets editor reaches into this margin.
                .padding(.trailing, trailingRoom)
            }
            .background(TranscriberTheme.backgroundBase)
            .onAppear {
                refreshDownloadedModelOptions(force: true)
                refreshAudioInputDevices()
                startPermissionMonitoring()
            }
            .onDisappear {
                SoundController.stopMaraudersMapClip()
                isPreviewingClip = false
                audioInputDeviceRefreshTask?.cancel()
                audioInputDeviceRefreshTask = nil
                stopPermissionMonitoring()
            }
            .onChange(of: appState.selectedTab) { _, tab in
                if tab != .settings { appState.requestsPermissionsSettings = false }
                if tab == .settings {
                    selectedPane = appState.selectedSettingsPane
                    refreshDownloadedModelOptions(force: true)
                    refreshAudioInputDevices()
                    refreshPermissionStatuses(for: .settingsSelected)
                }
            }
            .onChange(of: appState.selectedSettingsPane) { _, pane in
                selectedPane = pane
            }
            .onChange(of: selectedPane) { _, pane in
                if pane != .general { appState.requestsPermissionsSettings = false }
                appState.selectedSettingsPane = pane
                calendarPermission.refresh()
                if pane == .dictation || pane == .meetings {
                    loadCachedAudioInputDevices()
                }
            }
            .task(id: appState.requestsPermissionsSettings && selectedPane == .general && isShown) {
                guard appState.requestsPermissionsSettings, selectedPane == .general,
                      isShown else { return }
                await Task.yield()
                guard !Task.isCancelled, selectedPane == .general,
                      isShown else { return }
                var transaction = Transaction()
                transaction.disablesAnimations = true
                withTransaction(transaction) { scrollProxy.scrollTo("settings.permissions", anchor: .top) }
                appState.requestsPermissionsSettings = false
            }
            .task(id: SettingsSearchScrollRequest(anchor: appState.settingsSearchAnchor, pane: selectedPane)) {
                // A search result opens its pane first; scroll once that pane has laid out.
                guard let anchor = appState.settingsSearchAnchor,
                      appState.selectedSettingsPane == selectedPane else { return }
                await Task.yield()
                guard !Task.isCancelled else { return }
                var transaction = Transaction()
                transaction.disablesAnimations = true
                withTransaction(transaction) { scrollProxy.scrollTo(anchor, anchor: .top) }
                appState.settingsSearchAnchor = nil
            }
            .task(id: SettingsTourScrollRequest(target: activeFeatureTourTarget, pane: selectedPane)) {
                let request = SettingsTourScrollRequest(target: activeFeatureTourTarget, pane: selectedPane)
                // Give the destination pane one layout pass. Cancellation prevents an old
                // step from scrolling a newer pane after rapid Next/Back navigation.
                await Task.yield()
                guard !Task.isCancelled, let target = request.scrollTarget else { return }
                var transaction = Transaction()
                transaction.disablesAnimations = true
                withTransaction(transaction) {
                    scrollProxy.scrollTo(target.rawValue, anchor: .center)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                guard isShown else { return }
                refreshAudioInputDevices()
                refreshPermissionStatuses(for: .appActivated)
                if selectedPane == .meetings {
                    if appState.selectedMeetingSummaryBackend == .claudeCode {
                        Task { await refreshClaudeCodeAuthStatus() }
                    }
                }
                if selectedPane == .general || selectedPane == .meetings {
                    refreshCalendarSources(reconcileAccess: true)
                }
            }
            .onChange(of: appState.selectedBackend) { _, _ in
                refreshDownloadedModelOptions()
            }
            .onChange(of: appState.selectedMeetingTranscriptionBackend) { _, _ in
                refreshDownloadedModelOptions()
            }
            .onChange(of: appState.selectedMeetingSummaryBackend) { _, backend in
                if backend == .claudeCode {
                    Task { await refreshClaudeCodeAuthStatus() }
                }
            }
            .alert(
                "Enable Accessibility?",
                isPresented: $isShowingDictionaryAccessibilityPrompt
            ) {
                Button("Cancel", role: .cancel) {
                    controller.cancelDictionaryCorrectionAccessibilityEnableRequest()
                }
                Button("Enable") {
                    controller.requestDictionaryCorrectionAccessibilityEnable()
                }
            } message: {
                Text("Dictionary suggestions briefly read focused app text via Accessibility after dictation. Grant access, then relaunch the app to turn suggestions on.")
            }
            .alert("Reconnect iCloud sync?", isPresented: $isShowingICloudSyncReconnectConfirmation) {
                Button("Cancel", role: .cancel) {}
                Button("Reconnect") {
                    controller.reconnectICloudSyncToCurrentAccount()
                }
            } message: {
                Text("Reconnect with this iCloud account. Local history and audio stay on this Mac.")
            }
            .alert("Reset iCloud sync?", isPresented: $isShowingICloudSyncResetConfirmation) {
                Button("Cancel", role: .cancel) {}
                Button("Reset sync", role: .destructive) {
                    controller.resetICloudSync()
                }
            } message: {
                Text("Clear this Mac's sync connection and set it up again. Local history, audio, and CloudKit data won't be deleted.")
            }
            .sheet(isPresented: $isShowingIPhoneBridgeQRCode, onDismiss: {
                controller.cancelIPhoneBridgeDeviceDiscovery()
            }) {
                IPhoneBridgeQRCodeSheet(
                    deepLinkURL: IPhoneBridgeLinks.iOSSyncDeepLinkURL,
                    isWaitingForDevice: appState.iCloudBridgeCompanionDiscoveryState == .waiting
                )
            }
            .onChange(of: syncQRCodePresentationPhase) { _, phase in
                guard phase == .dismiss else { return }
                isShowingIPhoneBridgeQRCode = false
            }
            .sheet(isPresented: $isCleanupPromptManagerPresented) {
                TranscriptCleanupPromptsManagerView(
                    appState: appState,
                    controller: controller,
                    onClose: { isCleanupPromptManagerPresented = false }
                )
            }
        }

    }

    private func updateSettingsControlStacking(contentWidth: CGFloat) {
        let stacks = SettingsLayout.stacksControls(contentWidth: contentWidth)
        if stacksSettingsControls != stacks { stacksSettingsControls = stacks }
    }

    private func refreshDownloadedModelOptions(force: Bool = false) {
        controller.refreshSettingsModelAvailability(force: force)
    }

    private func refreshAudioInputDevices() {
        loadCachedAudioInputDevices()
        audioInputDeviceRefreshTask?.cancel()
        audioInputDeviceRefreshTask = Task { @MainActor in
            let devices = await controller.refreshDictationInputDevices()
            guard !Task.isCancelled else { return }
            audioInputDevices = devices
        }
    }

    private func loadCachedAudioInputDevices() {
        audioInputDevices = controller.cachedDictationInputDevices()
    }

    private func backendOptions(including selection: BackendOption) -> [BackendOption] {
        var options = downloadedBackendOptions
        if !options.contains(where: { $0 == selection }) {
            options.insert(selection, at: 0)
        }
        return options
    }

    private func screenContextDescription(includesScreenOCR: Bool) -> String {
        if !accessibilityGranted {
            return "Grant Accessibility, then toggle again if needed."
        }
        if includesScreenOCR, !screenRecordingGranted {
            return "Adds nearby app text for post-processing. Screen Recording enables OCR context."
        }
        if includesScreenOCR {
            return "Adds nearby app text and OCR context."
        }
        return "Adds nearby app text for post-processing."
    }

    private var dictationOCRContextDescription: String {
        if appState.config.enableScreenContext, !screenRecordingGranted {
            return "Grant Screen Recording to add frontmost-window OCR text."
        }
        return "Adds frontmost-window OCR text. Cloud cleanup may send this text to the selected provider."
    }

    private func screenContextRow(_ title: String, includesScreenOCR: Bool = false) -> some View {
        settingsCompactRow(title, description: screenContextDescription(includesScreenOCR: includesScreenOCR)) {
            screenContextControl()
        }
    }

    private var dictationOCRContextRow: some View {
        // With App context off, the definition's one reason stands under the label. With it on,
        // the missing Screen Recording grant has its Grant button instead.
        settingsCompactRow("Screen OCR context", description: dictationOCRContextDescription,
                           availability: appState.config.enableScreenContext ? nil : settingAvailability("ocr_context")) {
            dictationOCRContextControl()
        }
    }

    private let customIndicatorPositionLabel = "Custom (drag to reposition)"

    /// What the open pane reads from the page's own value, compared before the pane is described
    /// again. A width step changes none of these, so the pane takes its new size in layout without
    /// being described again. What the pane reads from an observed object, such as the config or
    /// the zoom, stays out and reaches the shell directly.
    private var paneInputs: SettingsPaneInputs {
        let cotypistState: SettingsCotypistState
        switch cotypist.state {
        case .off: cotypistState = .off
        case .on: cotypistState = .on
        case .addingInputSource: cotypistState = .addingInputSource
        }
        let cotypistModelState: SettingsCotypistModelState
        switch cotypist.modelState {
        case .ready: cotypistModelState = .ready
        case .missing: cotypistModelState = .missing
        case .unavailable: cotypistModelState = .unavailable
        case .downloading(let fraction): cotypistModelState = .downloading(fraction)
        case .failed(let message): cotypistModelState = .failed(message)
        }
        let calendarInputs = calendarRender.map { state in
            SettingsCalendarRenderInputs(macAccess: state.macAccess,
                                         setupExpanded: state.setupExpanded,
                                         pendingConsent: state.pendingConsent,
                                         forms: ObjectIdentifier(state.forms),
                                         jumpSection: state.jumpSection)
        }
        let widgetsInputs = widgetsEditorRender.map { state in
            SettingsWidgetsEditorRenderInputs(startsMoving: state.startsMoving, loading: state.loading,
                                              initialHover: state.initialHover, initialConflict: state.initialConflict,
                                              initialVisit: state.initialVisit,
                                              refusedColumns: state.initialRefusedStep?.columns,
                                              refusedRows: state.initialRefusedStep?.rows,
                                              selected: state.selected, screen: state.screen?.rawValue,
                                              now: state.now, usesSamples: state.usesSamples,
                                              calendarAllowed: state.calendarAllowed)
        }
        return SettingsPaneInputs(
            selectedPane: selectedPane,
            controlWidth: controlWidth,
            stacksSettingsControls: stacksSettingsControls,
            chatGPTSignInError: chatGPTSignInError,
            focusedIntegerLabel: focusedIntegerLabel,
            isSigningInChatGPT: isSigningInChatGPT,
            claudeCodeAuthStatus: claudeCodeAuthStatus,
            claudeCodeSignInError: claudeCodeSignInError,
            isShowingInvalidClaudeCodeExecutableAlert: isShowingInvalidClaudeCodeExecutableAlert,
            isWaitingForClaudeCodeSignIn: isWaitingForClaudeCodeSignIn,
            isShowingClaudeCodeAdvanced: isShowingClaudeCodeAdvanced,
            isShowingSummaryOutputAdvanced: isShowingSummaryOutputAdvanced,
            ownCalendarForms: ObjectIdentifier(ownCalendarForms),
            calendarRender: calendarInputs,
            isShowingMeetingsJump: isShowingMeetingsJump,
            meetingsJumpRender: meetingsJumpRender,
            keyOwner: keyOwner,
            widgetsEditorRender: widgetsInputs,
            meetingsJumpIndex: meetingsJumpIndex,
            meetingsJumpCurrent: meetingsJumpCurrent,
            meetingsJumpTriggerFocused: meetingsJumpTriggerFocused,
            isPreviewingClip: isPreviewingClip,
            systemAudioGranted: systemAudioGranted,
            isCheckingSystemAudioPermission: isCheckingSystemAudioPermission,
            calendarPermission: ObjectIdentifier(calendarPermission),
            calendarSourcesRefresh: SettingsCalendarSourcesRefreshInputs(pendingCount: calendarSourcesRefresh.pendingCount,
                                                                       hasLoaded: calendarSourcesRefresh.hasLoaded),
            openAITestState: openAITestState,
            presentationCatalog: ObjectIdentifier(presentationCatalog),
            anthropicWorkspaceIDDescription: anthropicWorkspaceIDDescription,
            cotypistState: cotypistState,
            cotypistModelState: cotypistModelState,
            cotypistSuggestsRelogin: cotypist.suggestsRelogin
        )
    }

    @ViewBuilder
    private func paneContent(_ inputs: SettingsPaneInputs) -> some View {
        switch inputs.selectedPane {
        case .general:
            generalSettingsPane
        case .dictation:
            dictationSettingsPane
        case .meetings:
            meetingsSettingsPane
        case .appearance:
            appearanceSettingsPane
        case .experimental:
            experimentalSettingsPane
        }
    }

    private var generalSettingsPane: some View {
        VStack(alignment: .leading, spacing: 0) {
            settingsSection("Startup") {
                settingsCompactRow("Launch at login") {
                    settingsControl("launch_at_login")
                }
                if appState.launchAtLoginRegistrationState == .requiresApproval {
                    launchAtLoginApprovalPrompt
                }
                SettingsDivider()
                settingsCompactRow("Open dashboard on launch") {
                    settingsControl("open_dashboard")
                }
            }

            syncSettingsPane

            permissionsSection

            settingsSection("Local storage") {
                LocalStorageUsageView()
            }

            settingsSection("Data") {
                settingsCompactRow("Dictation history", description: SettingsGeneralCopy.clearDictationsScope) {
                    SettingsClearHistoryButton(history: .dictations, controller: controller)
                }
                SettingsDivider()
                settingsCompactRow(
                    "Meeting history", description: SettingsGeneralCopy.clearMeetingsScope,
                    availability: SettingsHistory.meetings.blockedReason(controller)
                        .map { TranscriberSettingAvailability(reason: $0) }
                ) {
                    SettingsClearHistoryButton(history: .meetings, controller: controller)
                }
            }
        }
    }

    private var launchAtLoginApprovalPrompt: some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            TranscriberIcon(.warningCircle, size: TranscriberTheme.glyphSmall, weight: .state)
                .foregroundStyle(TranscriberTheme.destructiveText)
            SettingsNote("Requires approval in System Settings")
            Spacer(minLength: TranscriberTheme.spacing12)
            formButton("Open") {
                controller.openLaunchAtLoginSettings()
            }
            .help("Open Login Items in System Settings")
        }
        .padding(.bottom, TranscriberTheme.spacing12)
    }

    private var syncSettingsPane: some View {
        VStack(alignment: .leading, spacing: 0) {
            settingsSection("iCloud sync") {
                // The shared form row, so the card follows its content and the stacked form keeps
                // the card's padding. The control takes a width only when stacked, because a row
                // without one never stacks and the button keeps its own width beside the label.
                SettingsRow(label: "Sync with iPhone or iPad",
                            description: syncHasFailed ? nil : syncRowLines(status: syncStatusText),
                            controlWidth: stacksSettingsControls ? controlWidth : nil) {
                    syncFlowControls
                }
                if syncHasFailed {
                    syncFailureNote
                }
                if let linkedDevice = syncLinkedDevice {
                    ICloudLinkedDeviceRow(device: linkedDevice)
                        .padding(.bottom, TranscriberTheme.spacing12)
                }
            }
        }
    }

    private var syncHasFailed: Bool {
        ICloudSyncRowCopy.isFailure(displayedICloudBridgeState)
    }

    private func syncRowLines(status: String?) -> String {
        ICloudSyncRowCopy.description(
            status: status, lastSynced: syncLastSyncedText,
            unlinkedDevice: syncLinkedDevice == nil ? syncUnlinkedDeviceText : nil)
    }

    /// Stands under the row like the approval prompt of Launch at login. The last sync and the
    /// missing device follow in helper ink, so only the failure reads as a warning.
    private var syncFailureNote: some View {
        let details = syncRowLines(status: nil)
        return VStack(alignment: .leading, spacing: rem(SettingsFormMetrics.descriptionSpacing)) {
            HStack(spacing: TranscriberTheme.spacing8) {
                TranscriberIcon(.warningCircle, size: TranscriberTheme.glyphSmall, weight: .state)
                    .foregroundStyle(TranscriberTheme.warningText)
                    .accessibilityHidden(true)
                SettingsNote(syncStatusText, tone: .warning)
            }
            if !details.isEmpty {
                SettingsNote(details)
            }
        }
        .padding(.bottom, TranscriberTheme.spacing12)
    }

    @ViewBuilder
    private var syncFlowControls: some View {
        VStack(alignment: stacksSettingsControls ? .leading : .trailing, spacing: TranscriberTheme.spacing8) {
            switch syncFlowAction {
            case .setUp:
                formButton("Set up sync") {
                    showSyncSetupQRCode(source: "macos_settings_setup")
                    controller.enableIPhoneBridgeSync()
                }
            case .continueSetup:
                formButton("Continue setup") {
                    showSyncSetupQRCode(source: "macos_settings_continue")
                    controller.enableIPhoneBridgeSync()
                }
            case .connectDevice:
                formButton("Connect device") {
                    showSyncSetupQRCode(source: "macos_settings")
                }
            case .waitingForDevice:
                formButton("Checking…") {}
                    .disabled(true)
            case .syncNow:
                formButton("Sync now") {
                    controller.performICloudSync()
                }
            case .reconnect:
                formButton("Reconnect") {
                    isShowingICloudSyncReconnectConfirmation = true
                }
            case .reset:
                formButton("Reset sync") {
                    isShowingICloudSyncResetConfirmation = true
                }
            case .retry:
                formButton("Try again") {
                    controller.enableIPhoneBridgeSync()
                }
            case .working:
                formButton("Working…") {}
                    .disabled(true)
            }

            if shouldOfferICloudSyncReset {
                formButton("Reset sync") {
                    isShowingICloudSyncResetConfirmation = true
                }
            }
        }
    }

    private func showSyncSetupQRCode(source: String) {
        isShowingIPhoneBridgeQRCode = true
        controller.beginIPhoneBridgeDeviceDiscovery()
    }

    private var syncFlowAction: ICloudSyncFlowAction {
        ICloudSyncFlowPolicy.action(
            for: displayedICloudBridgeState,
            isEnabled: appState.config.iCloudSyncEnabled,
            hasCompanionDevice: appState.iCloudBridgeCompanionDeviceName != nil,
            companionDiscoveryState: appState.iCloudBridgeCompanionDiscoveryState
        )
    }

    private var syncQRCodePresentationPhase: ICloudSyncQRCodePresentationPhase {
        ICloudSyncQRCodePresentationPolicy.phase(
            isPresented: isShowingIPhoneBridgeQRCode,
            hasCompanionDevice: appState.iCloudBridgeCompanionDeviceName != nil
        )
    }

    private var displayedICloudBridgeState: ICloudBridgeState {
        appState.iCloudBridgeState
    }

    private var syncStatusText: String {
        // An explicit status line wins over the bridge state.
        if let status = appState.iCloudSyncStatus, !status.isEmpty { return status }
        switch displayedICloudBridgeState {
        case .checkingICloud:
            return "Checking iCloud…"
        case .syncing:
            if appState.isICloudBridgeActivationPending {
                return appState.iCloudBridgeCompanionDeviceName == nil
                    ? "Setting up sync…"
                    : "Device linked. Finishing sync…"
            }
            return "Syncing…"
        case .needsICloud:
            return "Sign in to iCloud to sync."
        case .needsReconnection:
            if ICloudSyncRecoveryPolicy.action(for: appState.iCloudBridgeState) == .resetAccountLink {
                return "Reset sync to start again."
            }
            return "Reconnect to keep syncing."
        case .needsAccountReplacement:
            return "Reset sync to use this iCloud account."
        case .error:
            return appState.iCloudBridgeCompanionDeviceName == nil
                ? "Setup was interrupted. Continue to pair your device."
                : "Sync couldn't finish. Try again."
        case .active:
            guard appState.config.iCloudSyncEnabled else { return "Sync is off." }
            if appState.iCloudBridgeCompanionDeviceName != nil {
                return "Sync is on. Audio stays on this Mac."
            }
            switch appState.iCloudBridgeCompanionDiscoveryState {
            case .waiting:
                return "Finishing device setup…"
            case .timedOut:
                return "Couldn't find your device. Open \(AppIdentity.displayName) there, then try again."
            case .idle:
                return "Ready to connect. Audio stays on this Mac."
            }
        case .notConfigured:
            return "Set up private iCloud text sync."
        }
    }

    private var syncLastSyncedText: String? {
        guard let date = appState.iCloudLastSyncedAt else { return nil }
        return DateFormatter.localizedString(from: date, dateStyle: .medium, timeStyle: .short)
    }

    private var syncLinkedDevice: ICloudLinkedDevicePresentation? {
        guard let remoteDeviceName = appState.iCloudBridgeCompanionDeviceName else { return nil }
        return ICloudLinkedDevicePresentation(
            name: remoteDeviceName,
            platform: appState.iCloudBridgeRemoteDevicePlatform
        )
    }

    private var syncUnlinkedDeviceText: String? {
        // While active, `syncStatusText` already describes device discovery.
        guard appState.config.iCloudSyncEnabled, displayedICloudBridgeState != .active else { return nil }
        switch appState.iCloudBridgeCompanionDiscoveryState {
        case .waiting:
            return "Waiting for iPhone or iPad…"
        case .timedOut:
            return "No device found yet."
        case .idle:
            return "No linked device yet."
        }
    }

    private var shouldOfferICloudSyncReset: Bool {
        appState.config.iCloudSyncEnabled
            && displayedICloudBridgeState == .active
            && (syncFlowAction == .syncNow || syncFlowAction == .connectDevice)
    }

    /// A pending question about sending audio says so on the row that raised it.
    private func consentWaitingDescription(for settingID: String, fallback: String?) -> String? {
        if appState.meetingModels.consentSettingID == settingID { return MistralSettingsCopy.consentWaiting }
        return fallback
    }

    private var providerRowDescription: String? {
        consentWaitingDescription(for: "dictation_provider",
                                  fallback: appState.dictationProvider == .mistral ? MistralSettingsCopy.dictationEffect : nil)
    }

    private var dictationModelSettingsSection: some View {
        settingsSection("Speech recognition") {
            settingsRow("Provider", description: providerRowDescription,
                        descriptionTone: providerRowDescription == MistralSettingsCopy.consentWaiting ? .warning : .helper,
                        controlWidth: meetingControlWidth) {
                settingsControl("dictation_provider")
            }
            .id(FeatureTourTarget.dictationProviderSetting.rawValue)
            .featureTourTarget(.dictationProviderSetting)
            MistralConsentRow(settingID: "dictation_provider", controller: controller, appState: appState)
            SettingsDivider()
            if appState.dictationProvider == .openAI {
                openAIDictationSettingsRows
                SettingsDivider()
            }
            settingsRow(
                appState.dictationProvider.isHosted ? "Fallback model" : "Dictation model",
                description: dictationModelDescription,
                controlWidth: meetingControlWidth
            ) {
                if displayedDictationBackend != nil {
                    settingsControl(appState.dictationProvider.isHosted ? "dictation_fallback_model" : "dictation_model")
                } else {
                    VStack(alignment: .trailing, spacing: TranscriberTheme.spacing4) {
                        Text("No compatible model installed")
                            .font(TranscriberTheme.callout())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                        TranscriberSettingControl.AvailabilitySlots(
                            reason: SettingsDictationCopy.lockedModelRoute,
                            recoveryTitle: MistralSettingsCopy.downloadTitle,
                            recovery: { controller.showModels(category: .dictation) })
                    }
                }
            }
            if appState.dictationProvider == .local,
               displayedDictationBackend?.supportsBufferedLiveTranscription == true {
                SettingsDivider()
                settingsCompactRow(
                    "Watch text appear during hands-free mode",
                    description: "Preview as you speak. Cleanup runs when you stop.",
                    availability: settingAvailability("buffered_live_dictation"),
                    newFeature: .liveDictation
                ) {
                    settingsControl("buffered_live_dictation", showsUnavailableReason: false)
                }
                .id(FeatureTourTarget.liveDictation.rawValue)
                .featureTourTarget(.liveDictation)
            }
            if displayedDictationBackend?.backend == BackendOption.cohereTranscribe.backend {
                SettingsDivider()
                settingsRow("Cohere language", controlWidth: meetingControlWidth) {
                    cohereLanguageMenu
                }
            }
            if displayedDictationBackend?.backend == BackendOption.bodhanFlex.backend {
                SettingsDivider()
                settingsRow("Bodhan language", controlWidth: meetingControlWidth) {
                    indicLanguageMenu(model: displayedDictationBackend?.model ?? "")
                }
                bodhanOutputMenu(model: displayedDictationBackend?.model ?? "")
            }
            if displayedDictationBackend?.supportsWhisperLanguageSelection == true {
                SettingsDivider()
                settingsRow("Whisper language", controlWidth: meetingControlWidth) {
                    whisperLanguageMenu(model: displayedDictationBackend?.model ?? appState.config.sttModel)
                }
            }
        }
    }

    private var dictationModelDescription: String? {
        var notes: [String] = []
        if appState.dictationProvider.isHosted {
            notes.append(displayedDictationBackend == nil
                ? "Download a non-streaming local model to enable automatic fallback."
                : "Used automatically if \(appState.dictationProvider.label) transcription fails.")
        }
        if !disabledDictationBackendLabels.isEmpty {
            notes.append("Gemma 4 dictation is unavailable while Gemma 4 cleans up your text.")
        }
        return notes.isEmpty ? nil : notes.joined(separator: " ")
    }

    @ViewBuilder
    private var openAIDictationSettingsRows: some View {
        settingsRow("API key", controlWidth: meetingControlWidth) {
            PastableSecureField(
                text: appState.config.openAIAPIKey,
                placeholder: "sk…",
                commitsOnEndEditing: true,
                onChange: { val in
                    openAITestState = .idle
                    controller.setOpenAIDictationAPIKey(val)
                },
                drawsBezel: false
            )
            .settingsFieldChrome()
        }
        if controller.hostedDictationModelVisibility.shows(.openAI) {
            SettingsDivider()
            settingsRow("Model", controlWidth: meetingControlWidth) {
                settingsControl("openai_dictation_model")
            }
            SettingsDivider()
            settingsRow("Connection", controlWidth: meetingControlWidth) {
                openAITestControl
            }
            if case .failed(let message) = openAITestState {
                SettingsNote(message, tone: .error)
                    .padding(.bottom, TranscriberTheme.spacing4)
            }
        }
    }

    private var openAIDictationModelPresets: [SummaryModelPreset] {
        OpenAITranscriptionClient.modelPresets.map { SummaryModelPreset(id: $0, label: $0) }
    }

    @ViewBuilder
    private var openAITestControl: some View {
        switch openAITestState {
        case .idle:
            HStack {
                Spacer()
                formButton("Test connection") {
                    testOpenAIConnection()
                }
            }
        case .testing:
            HStack(spacing: TranscriberTheme.spacing8) {
                Spacer()
                ProgressView()
                    .transcriberSpinner()
                Text("Testing…")
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
        case .success:
            HStack(spacing: TranscriberTheme.spacing6) {
                Spacer()
                Circle()
                    .fill(TranscriberTheme.success)
                    .frame(width: SettingsViewMetrics.statusDot, height: SettingsViewMetrics.statusDot)
                Text("Connected")
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.successText)
                formButton("Test again") {
                    testOpenAIConnection()
                }
            }
        case .failed:
            // The failure message is shown in full beneath the row.
            HStack(spacing: TranscriberTheme.spacing6) {
                Spacer()
                Text("Failed")
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.destructiveText)
                formButton("Try again") {
                    testOpenAIConnection()
                }
            }
        }
    }

    private func testOpenAIConnection() {
        openAITestState = .testing
        Task {
            do {
                try await controller.testOpenAIConnection()
                await MainActor.run { openAITestState = .success }
            } catch {
                await MainActor.run { openAITestState = .failed(error.localizedDescription) }
            }
        }
    }

    private var meetingTranscriptionSettingsSection: some View {
        settingsSection("Transcription") {
            settingsRow(
                "Microphone",
                description: "Only affects the app. Changes apply immediately.",
                controlWidth: meetingControlWidth
            ) {
                settingsControl("meeting_microphone")
                .frame(height: TranscriberTheme.controlHeight)
            }
            SettingsDivider()
            let finalTranscriptDescription = consentWaitingDescription(
                for: "meeting_model",
                fallback: appState.config.meetingFinalHostedModel.isEmpty ? nil : MeetingModelCopy.hostedFinalEffect)
            settingsRow("Final transcript",
                        description: finalTranscriptDescription,
                        descriptionTone: finalTranscriptDescription == MistralSettingsCopy.consentWaiting ? .warning : .helper,
                        controlWidth: meetingControlWidth) {
                if usesUnifiedMeetingTranscript, appState.config.meetingFinalHostedModel.isEmpty {
                    Text("\(appState.config.resolvedMeetingLiveCaptionBackend.label) (same model)")
                        .font(TranscriberTheme.callout())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                } else {
                    settingsControl("meeting_model")
                }
            }
            MistralConsentRow(settingID: "meeting_model", controller: controller, appState: appState)
            if usesUnifiedMeetingTranscript {
                SettingsDivider()
                settingsRow("Language", controlWidth: meetingControlWidth) {
                    if appState.config.resolvedMeetingLiveCaptionBackend == .nemotron35 {
                        nemotron35LanguageMenu
                    } else {
                        Text("Set in Models → Apple Speech")
                            .font(TranscriberTheme.callout())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                }
            } else if appState.selectedMeetingTranscriptionBackend.backend == BackendOption.cohereTranscribe.backend {
                SettingsDivider()
                settingsRow("Cohere language", controlWidth: meetingControlWidth) {
                    cohereLanguageMenu
                }
            } else if appState.selectedMeetingTranscriptionBackend.backend == BackendOption.bodhanFlex.backend {
                SettingsDivider()
                settingsRow("Bodhan language", controlWidth: meetingControlWidth) {
                    indicLanguageMenu(model: appState.selectedMeetingTranscriptionBackend.model)
                }
                bodhanOutputMenu(model: appState.selectedMeetingTranscriptionBackend.model)
            } else if appState.selectedMeetingTranscriptionBackend.supportsWhisperLanguageSelection {
                SettingsDivider()
                settingsRow("Whisper language", controlWidth: meetingControlWidth) {
                    whisperLanguageMenu(model: appState.selectedMeetingTranscriptionBackend.model)
                }
            }
            SettingsDivider()
            let liveTranscriptRowDescription = consentWaitingDescription(for: "live_transcript",
                                                                          fallback: meetingLiveTranscriptDescription)
            settingsRow(
                "Live transcript model",
                description: liveTranscriptRowDescription,
                descriptionTone: liveTranscriptRowDescription == MistralSettingsCopy.consentWaiting ? .warning : .helper,
                controlWidth: meetingControlWidth
            ) {
                settingsControl("live_transcript")
            }
            .id(FeatureTourTarget.liveCaptionsSetting.rawValue)
            .featureTourTarget(.liveCaptionsSetting)
            MistralConsentRow(settingID: "live_transcript", controller: controller, appState: appState)
            SettingsDivider()
            settingsCompactRow(
                "Show transcript on hover",
                description: "Over the recording pill or notch."
            ) {
                settingsControl("meeting_hover_transcript")
            }
            SettingsDivider()
            settingsCompactRow(
                "Identify in-room speakers",
                description: "Playback through speakers can repeat labels. Headphones help."
            ) {
                settingsControl("diarize_microphone")
            }
            SettingsDivider()
            settingsCompactRow(
                "Remember voices",
                description: "Keeps one voice sample per speaker on this Mac to recognize people later."
            ) {
                settingsControl("speaker_voice_memory")
            }
            SettingsDivider()
            settingsCompactRow(
                "Name speakers automatically",
                description: "Applies a name only when a voice clearly matches a known person."
            ) {
                settingsControl("speaker_auto_naming")
            }
            SettingsDivider()
            settingsCompactRow(
                "Show live speaker names",
                description: "Shows a provisional name while the meeting runs."
            ) {
                settingsControl("speaker_live_names")
            }
            SettingsDivider()
            settingsCompactRow(
                "Filter speaker bleed from microphone lines",
                description: "Drops microphone sentences whose words repeat the call audio in the same moment."
            ) {
                settingsControl("microphone_bleed_filter")
            }
            if appState.config.microphoneBleedFilterEnabled {
                SettingsDivider()
                settingsRow(
                    "Microphone bleed overlap threshold",
                    description: SettingsMeetingsCopy.bleedThresholdExplanation,
                    controlWidth: meetingControlWidth
                ) {
                    settingsControl("microphone_bleed_filter_threshold")
                }
            }
        }
    }

    private var dictationCleanupSettingsSection: some View {
        settingsSection("Dictation cleanup") {
            settingsCompactRow("AI transcript cleanup") {
                settingsControl("transcript_cleanup")
            }
            if appState.config.enablePostProcessor {
                SettingsDivider()
                if cleanupModelUsesFixedPrompt {
                    fixedCleanupPromptNotice
                } else {
                    cleanupPromptSettings
                }
                SettingsDivider()
                settingsRow(
                    "Cleanup source",
                    description: cleanupBackendDescription,
                    controlWidth: meetingControlWidth
                ) {
                    settingsControl("cleanup_source")
                }
                .id(FeatureTourTarget.cloudCleanupSetting.rawValue)
                .featureTourTarget(.cloudCleanupSetting)
                if appState.selectedPostProcessorBackend.isOnDevice {
                    SettingsDivider()
                    settingsRow(
                        "Cleanup model",
                        description: gemmaCleanupIsUnavailable
                            ? "Gemma 4 is unavailable for cleanup while a Gemma 4 model is selected for dictation."
                            : nil,
                        controlWidth: meetingControlWidth
                    ) {
                        if onDeviceCleanupModels.isEmpty {
                            formButton("View cleanup models") {
                                controller.showModels(category: .postProcessing)
                            }
                        } else {
                            settingsControl("cleanup_on_device_model")
                            .frame(height: TranscriberTheme.controlHeight)
                        }
                    }
                } else {
                    hostedCleanupSettings(for: appState.selectedPostProcessorBackend)
                }
            }
        }
    }

    private var quilSettingsSection: some View {
        settingsSection("Quill", icon: QuillIcon.image()) {
            settingsCompactRow(
                "Rewrite selected text",
                description: "Highlight text to transform it. With no selection, Quill generates and pastes at the cursor.",
                availability: settingAvailability("quill")
            ) {
                settingsControl("quill", showsUnavailableReason: false)
            }
            Group {
                SettingsDivider()
                settingsCompactRow("Play Quill sounds") {
                    settingsControl("quill_sound")
                }
                SettingsDivider()
                settingsRow("Writing model source", description: quillWritingModelSourceDescription, controlWidth: meetingControlWidth) {
                    settingsControl("quill_source", showsUnavailableReason: false)
                }
                if selectedQuilBackend.isOnDevice {
                    SettingsDivider()
                    settingsRow("Writing model", controlWidth: meetingControlWidth) {
                        if quilLocalModels.isEmpty {
                            formButton("View local models") {
                                controller.showModels(category: .quill)
                            }
                        } else {
                            settingsControl("quill_local_model")
                            .frame(height: TranscriberTheme.controlHeight)
                        }
                    }
                } else {
                    hostedQuilSettings(for: selectedQuilBackend)
                }
            }
        }
        .id(FeatureTourTarget.quillSettings.rawValue)
        .featureTourTarget(.quillSettings)
    }

    @ViewBuilder
    private func hostedQuilSettings(for backend: TranscriptCleanupBackendOption) -> some View {
        if backend == .hosted(.chatGPT) {
            SettingsDivider()
            settingsRow("Account", controlWidth: meetingControlWidth) {
                chatGPTAccountControl(selectMeetingSummaryBackend: false)
            }
        } else if backend == .hosted(.openAI) {
            SettingsDivider()
            settingsRow("API key", controlWidth: meetingControlWidth) {
                PastableSecureField(
                    text: appState.config.openAIAPIKey,
                    placeholder: "sk…",
                    commitsOnEndEditing: true,
                    onChange: { value in controller.updateConfig { $0.openAIAPIKey = value } },
                    drawsBezel: false
                ).settingsFieldChrome()
            }
        } else if backend == .hosted(.anthropic) {
            SettingsDivider()
            settingsRow("API key", controlWidth: meetingControlWidth) {
                PastableSecureField(
                    text: appState.config.anthropicAPIKey,
                    placeholder: "sk-ant-api…",
                    commitsOnEndEditing: true,
                    onChange: { value in controller.updateConfig { $0.anthropicAPIKey = value } },
                    drawsBezel: false
                ).settingsFieldChrome()
            }
            SettingsDivider()
            settingsRow("Workspace ID", description: anthropicWorkspaceIDDescription, controlWidth: meetingControlWidth) {
                PastableTextField(
                    text: appState.config.anthropicWorkspaceID,
                    placeholder: "Optional workspace ID",
                    commitsOnEndEditing: true,
                    onChange: { value in controller.updateConfig { $0.anthropicWorkspaceID = value } },
                    drawsBezel: false
                ).settingsFieldChrome()
            }
        } else if backend == .hosted(.ollama) {
            SettingsDivider()
            settingsRow("Ollama URL", controlWidth: meetingControlWidth) {
                PastableTextField(
                    text: appState.config.ollamaURL,
                    placeholder: "http://localhost:11434",
                    commitsOnEndEditing: true,
                    onChange: { value in controller.updateConfig { $0.ollamaURL = value } },
                    drawsBezel: false
                ).settingsFieldChrome()
            }
        } else if backend == .hosted(.lmStudio) {
            SettingsDivider()
            settingsRow("LM Studio URL", controlWidth: meetingControlWidth) {
                PastableTextField(
                    text: appState.config.lmStudioURL,
                    placeholder: "http://localhost:1234",
                    commitsOnEndEditing: true,
                    onChange: { value in controller.updateConfig { $0.lmStudioURL = value } },
                    drawsBezel: false
                ).settingsFieldChrome()
            }
        } else if backend == .hosted(.customLLM) {
            SettingsDivider()
            customLLMSettingsRows(model: appState.config.quilModel) { value in
                controller.updateConfig { $0.quilModel = value }
            }
        }
        if backend != .hosted(.customLLM) {
            SettingsDivider()
            settingsRow("Writing model", controlWidth: meetingControlWidth) {
                settingsModelTextField(
                    currentModel: appState.config.quilModel,
                    placeholder: TranscriptCleanupClient.defaultModel(for: backend)
                ) { value in controller.updateConfig { $0.quilModel = value } }
            }
        }
    }

    private let anthropicWorkspaceIDDescription = "For keys not scoped to one workspace."

    private var cohereLanguageMenu: some View {
        settingsControl("cohere_language")
    }

    private var nemotron35LanguageMenu: some View {
        settingsControl("nemotron_language")
    }

    private func whisperLanguageMenu(model: String) -> some View {
        TranscriberSettingControl(controller: controller, id: "whisper_language",
            allowedChoiceIDs: Set(WhisperKitLanguage.choices(for: model).map(\.rawValue)))
    }

    @ViewBuilder
    private func bodhanOutputMenu(model: String) -> some View {
        if BodhanModel(rawValue: model)?.isCore == false {
            settingsRow("Bodhan output", controlWidth: meetingControlWidth) {
                settingsControl("bodhan_output")
            }
        }
    }

    private func indicLanguageMenu(model: String) -> some View {
        return TranscriberSettingControl(controller: controller, id: "bodhan_language",
            allowedChoiceIDs: Set(BodhanLanguage.choices(for: model).map(\.rawValue)))
        .frame(height: TranscriberTheme.controlHeight)
    }

    @ViewBuilder
    private func hostedCleanupSettings(for backend: TranscriptCleanupBackendOption) -> some View {
        switch backend.llmBackend {
        case .some(.chatGPT):
            SettingsDivider()
            settingsRow("Account", controlWidth: meetingControlWidth) {
                chatGPTAccountControl(selectMeetingSummaryBackend: false)
            }
            SettingsDivider()
            settingsRow("Cleanup model", controlWidth: meetingControlWidth) {
                settingsControl("cleanup_chatgpt_model")
            }
            let model = TranscriptCleanupClient.configuredModel(for: backend, config: appState.config)
            if !ReasoningEffortPolicy.selectableEfforts(for: model).isEmpty {
                SettingsDivider()
                settingsRow("Thinking", controlWidth: meetingControlWidth) {
                    settingsControl("cleanup_thinking")
                }
            }
        case .some(.openAI):
            SettingsDivider()
            settingsRow("API key", controlWidth: meetingControlWidth) {
                VStack(alignment: .trailing, spacing: TranscriberTheme.spacing4) {
                    PastableSecureField(
                        text: appState.config.openAIAPIKey,
                        placeholder: "sk…",
                        commitsOnEndEditing: true,
                        onChange: { val in controller.updateConfig { $0.openAIAPIKey = val } },
                        drawsBezel: false
                    )
                    .settingsFieldChrome()
                    keyStatusRow(key: appState.config.openAIAPIKey)
                }
            }
            SettingsDivider()
            settingsRow("Cleanup model", controlWidth: meetingControlWidth) {
                settingsControl("cleanup_openai_model")
            }
            let model = TranscriptCleanupClient.configuredModel(for: backend, config: appState.config)
            if !ReasoningEffortPolicy.selectableEfforts(for: model).isEmpty {
                SettingsDivider()
                settingsRow("Thinking", controlWidth: meetingControlWidth) {
                    settingsControl("cleanup_thinking")
                }
            }
        case .some(.anthropic):
            SettingsDivider()
            settingsRow("API key", controlWidth: meetingControlWidth) {
                VStack(alignment: .trailing, spacing: TranscriberTheme.spacing4) {
                    PastableSecureField(
                        text: appState.config.anthropicAPIKey,
                        placeholder: "sk-ant-api…",
                        commitsOnEndEditing: true,
                        onChange: { val in controller.updateConfig { $0.anthropicAPIKey = val } },
                        drawsBezel: false
                    )
                    .settingsFieldChrome()
                    keyStatusRow(key: MeetingSummaryClient.resolvedAnthropicAPIKey(config: appState.config))
                }
            }
            SettingsDivider()
            settingsRow("Cleanup model", controlWidth: meetingControlWidth) {
                settingsControl("cleanup_anthropic_model")
            }
            SettingsDivider()
            settingsRow("Custom model ID", controlWidth: meetingControlWidth) {
                settingsModelTextField(
                    currentModel: appState.config.postProcessorAnthropicModel,
                    placeholder: "Optional model ID"
                ) { controller.updatePostProcessorModel($0, for: backend) }
            }
            SettingsDivider()
            settingsRow("Workspace ID", description: anthropicWorkspaceIDDescription, controlWidth: meetingControlWidth) {
                PastableTextField(
                    text: appState.config.anthropicWorkspaceID,
                    placeholder: "Optional workspace ID",
                    commitsOnEndEditing: true,
                    onChange: { val in controller.updateConfig { $0.anthropicWorkspaceID = val } },
                    drawsBezel: false
                )
                .settingsFieldChrome()
            }
        case .some(.ollama):
            SettingsDivider()
            settingsRow("Ollama URL", controlWidth: meetingControlWidth) {
                PastableTextField(
                    text: appState.config.ollamaURL,
                    placeholder: "http://localhost:11434",
                    commitsOnEndEditing: true,
                    onChange: { val in controller.updateConfig { $0.ollamaURL = val } },
                    drawsBezel: false
                )
                .settingsFieldChrome()
            }
            SettingsDivider()
            settingsRow("Cleanup model", controlWidth: meetingControlWidth) {
                settingsModelTextField(
                    currentModel: appState.config.postProcessorOllamaModel,
                    placeholder: TranscriptCleanupClient.defaultModel(for: backend)
                ) { controller.updatePostProcessorModel($0, for: backend) }
            }
        case .some(.lmStudio):
            SettingsDivider()
            settingsRow("LM Studio URL", controlWidth: meetingControlWidth) {
                PastableTextField(
                    text: appState.config.lmStudioURL,
                    placeholder: "http://localhost:1234",
                    commitsOnEndEditing: true,
                    onChange: { val in controller.updateConfig { $0.lmStudioURL = val } },
                    drawsBezel: false
                )
                .settingsFieldChrome()
            }
            SettingsDivider()
            settingsRow("Cleanup model", controlWidth: meetingControlWidth) {
                settingsModelTextField(
                    currentModel: appState.config.postProcessorLMStudioModel,
                    placeholder: "Loaded LM Studio model"
                ) { controller.updatePostProcessorModel($0, for: backend) }
            }
        case .some(.customLLM):
            SettingsDivider()
            customLLMSettingsRows(model: appState.config.postProcessorCustomLLMModel) {
                controller.updatePostProcessorModel($0, for: backend)
            }
        default:
            EmptyView()
        }
    }

    private var cleanupPromptSettings: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            settingsRow("Cleanup preset", controlWidth: meetingControlWidth) {
                settingsControl("cleanup_preset")
                .frame(height: TranscriberTheme.controlHeight)
            }

            Text(appState.config.postProcessorSystemPrompt)
                .font(TranscriberTheme.font(size: SettingsViewMetrics.codeSampleSize, design: .monospaced))
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(4)
                .padding(SettingsViewMetrics.promptPreviewInset)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(TranscriberTheme.surfacePrimary.opacity(0.7))
                .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
                .overlay(
                    RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                        .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1)
                )

            HStack {
                Spacer()
                formButton("Manage presets…") {
                    isCleanupPromptManagerPresented = true
                }
            }
        }
    }

    private var fixedCleanupPromptNotice: some View {
        settingsRow(
            "Cleanup prompt",
            description: appState.selectedPostProcessorBackend == .gemma4LiteRT
                ? "Pro Cleanup uses its trained cleanup instructions. Custom presets do not apply."
                : (appState.activePostProcessor.inputFormat.isTrainedV12 ? "This model uses its trained cleanup instructions. Custom presets do not apply." : "S1-mini uses Superwhisper’s built-in normalization instructions."),
            controlWidth: meetingControlWidth
        ) {
            Text("Built in")
                .font(TranscriberTheme.callout())
                .foregroundStyle(TranscriberTheme.textSecondary)
        }
    }

    private var meetingSummarySettingsSection: some View {
        settingsSection("Meeting summaries") {
            let disclosure = SettingsMeetingsCopy.summaryDisclosure(
                provider: appState.selectedMeetingSummaryBackend.label,
                screenContextOn: appState.config.enableScreenContext)
            SettingsCardBlock(inset: SettingsFormMetrics.cardBlockCompactInset) {
                TranscriberNotice(style: .warning, title: disclosure.title, message: disclosure.message)
                    .accessibilityIdentifier("settings.meetings.disclosure")
            }
            SettingsDivider()
            settingsRow(
                // The notice above is the one data warning. Ollama, LM Studio and custom endpoints
                // can be on another machine, so it never says the text stays on this Mac.
                "Summary provider",
                controlWidth: meetingControlWidth
            ) {
                VStack(alignment: .trailing, spacing: TranscriberTheme.spacing4) {
                    settingsControl("summary_source")
                        .id(FeatureTourTarget.meetingSummaryProvider.rawValue)
                        .featureTourTarget(.meetingSummaryProvider)
                    if !appState.settingsModelAvailability.claudeCodeAvailable,
                       appState.selectedMeetingSummaryBackend != .claudeCode {
                        Button { pickExistingClaudeCodeExecutable() } label: {
                            TranscriberButtonLabel("Locate existing Claude Code…")
                        }
                            .buttonStyle(.transcriber(.secondary, size: .regular))
                            .fixedSize()
                            .alert("Couldn't Use Claude Code", isPresented: $isShowingInvalidClaudeCodeExecutableAlert) {
                                Button("OK", role: .cancel) {}
                            } message: {
                                Text("The selected file isn't executable. Choose the installed Claude Code CLI.")
                            }
                    }
                }
            }
            SettingsDivider()
            settingsRow(
                "Chat default model",
                description: ChatDefaultSettingsCopy.description,
                controlWidth: meetingControlWidth
            ) {
                HStack(spacing: TranscriberTheme.spacing8) {
                    Text(ChatDefaultSettingsCopy.label(config: appState.config))
                        .font(TranscriberTheme.callout())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    if appState.config.chatDefault != nil {
                        Button(ChatDefaultSettingsCopy.resetLabel) { controller.updateConfig { $0.chatDefault = nil } }
                            .buttonStyle(.transcriber(.quiet))
                    }
                }
            }
            SettingsDivider()

            if appState.selectedMeetingSummaryBackend == .chatGPT {
                settingsRow("Account", controlWidth: meetingControlWidth) {
                    chatGPTAccountControl()
                }
                SettingsDivider()
                settingsRow("Model", controlWidth: meetingControlWidth) {
                    settingsControl("summary_chatgpt_model")
                }
                let model = appState.config.chatGPTModel.isEmpty
                    ? (SummaryModelPreset.chatGPTModels.first?.id ?? "")
                    : appState.config.chatGPTModel
                if !ReasoningEffortPolicy.selectableEfforts(for: model).isEmpty {
                    SettingsDivider()
                    settingsRow("Thinking", controlWidth: meetingControlWidth) {
                        settingsControl("summary_thinking")
                    }
                }
            } else if appState.selectedMeetingSummaryBackend == .openAI {
                settingsRow("API key", controlWidth: meetingControlWidth) {
                    VStack(alignment: .trailing, spacing: TranscriberTheme.spacing4) {
                        PastableSecureField(
                            text: appState.config.openAIAPIKey,
                            placeholder: "sk…",
                            commitsOnEndEditing: true,
                            onChange: { val in controller.updateConfig { $0.openAIAPIKey = val } },
                            drawsBezel: false
                        )
                        .settingsFieldChrome()
                        keyStatusRow(key: appState.config.openAIAPIKey)
                    }
                }
                SettingsDivider()
                settingsRow("Model", controlWidth: meetingControlWidth) {
                    settingsControl("summary_openai_model")
                }
                let model = appState.config.openAIModel.isEmpty
                    ? (SummaryModelPreset.openAIModels.first?.id ?? "")
                    : appState.config.openAIModel
                if !ReasoningEffortPolicy.selectableEfforts(for: model).isEmpty {
                    SettingsDivider()
                    settingsRow("Thinking", controlWidth: meetingControlWidth) {
                        settingsControl("summary_thinking")
                    }
                }
            } else if appState.selectedMeetingSummaryBackend == .anthropic {
                settingsRow("API key", description: "Use an Anthropic API key from the Claude Console.", controlWidth: meetingControlWidth) {
                    VStack(alignment: .trailing, spacing: TranscriberTheme.spacing4) {
                        PastableSecureField(
                            text: appState.config.anthropicAPIKey,
                            placeholder: "sk-ant-api…",
                            commitsOnEndEditing: true,
                            onChange: { val in controller.updateConfig { $0.anthropicAPIKey = val } },
                            drawsBezel: false
                        )
                        .settingsFieldChrome()
                        keyStatusRow(key: MeetingSummaryClient.resolvedAnthropicAPIKey(config: appState.config))
                    }
                }
                SettingsDivider()
                settingsRow("Model", controlWidth: meetingControlWidth) {
                    settingsControl("summary_anthropic_model")
                }
                SettingsDivider()
                settingsRow("Custom model ID", description: "For Claude API models not in the list.", controlWidth: meetingControlWidth) {
                    settingsModelTextField(
                        currentModel: appState.config.anthropicModel,
                        placeholder: "Optional model ID"
                    ) { val in controller.updateConfig { $0.anthropicModel = val } }
                }
                SettingsDivider()
                settingsRow("Workspace ID", description: anthropicWorkspaceIDDescription, controlWidth: meetingControlWidth) {
                    PastableTextField(
                        text: appState.config.anthropicWorkspaceID,
                        placeholder: "Optional workspace ID",
                        commitsOnEndEditing: true,
                        onChange: { val in controller.updateConfig { $0.anthropicWorkspaceID = val } },
                        drawsBezel: false
                    )
                    .settingsFieldChrome()
                }
            } else if appState.selectedMeetingSummaryBackend == .gemmaMLX {
                settingsRow("Model", description: "Runs entirely on this Mac. Uses downloaded Gemma 4 models and supports meeting and document text.", controlWidth: meetingControlWidth) {
                    settingsControl("summary_gemma_model")
                }
            } else if appState.selectedMeetingSummaryBackend == .claudeCode {
                settingsRow("Account", description: "Uses the Claude Code sign-in on this Mac.", controlWidth: meetingControlWidth) {
                    claudeCodeAccountControl()
                }
                SettingsDivider()
                settingsRow("Model", description: "Uses your Claude Code model preference, or your account's default.", controlWidth: meetingControlWidth) {
                    claudeCodeModelControl()
                }
                SettingsDivider()
                SettingsCardBlock(inset: SettingsFormMetrics.cardBlockCompactInset) {
                DisclosureGroup(isExpanded: $isShowingClaudeCodeAdvanced) {
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
                        settingsRow("Custom executable path", description: "Override the detected Claude Code CLI", controlWidth: meetingControlWidth) {
                            PastableTextField(
                                text: appState.config.claudeCodeExecutablePath,
                                placeholder: "Optional path",
                                commitsOnEndEditing: true,
                                onChange: { val in controller.updateConfig { $0.claudeCodeExecutablePath = val } },
                                drawsBezel: false
                            )
                            .settingsFieldChrome()
                        }
                        settingsRow("Custom model ID", controlWidth: meetingControlWidth) {
                            settingsModelTextField(
                                currentModel: appState.config.claudeCodeModel,
                                placeholder: "Optional model ID"
                            ) { val in controller.updateConfig { $0.claudeCodeModel = val } }
                        }
                    }
                    .padding(.top, TranscriberTheme.spacing12)
                } label: {
                    disclosureTitle("Advanced", font: TranscriberTheme.captionMedium())
                }
                .disclosureGroupStyle(settingsDisclosureStyle(ink: TranscriberTheme.textSecondary))
                }
            } else if appState.selectedMeetingSummaryBackend == .ollama {
                settingsRow("Ollama URL", controlWidth: meetingControlWidth) {
                    PastableTextField(
                        text: appState.config.ollamaURL,
                        placeholder: "http://localhost:11434",
                        commitsOnEndEditing: true,
                        onChange: { val in controller.updateConfig { $0.ollamaURL = val } },
                        drawsBezel: false
                    )
                    .settingsFieldChrome()
                }
                SettingsDivider()
                settingsRow("Model", controlWidth: meetingControlWidth) {
                    settingsModelTextField(
                        currentModel: appState.config.ollamaModel,
                        placeholder: "qwen3.5"
                    ) { val in controller.updateConfig { $0.ollamaModel = val } }
                }
            } else if appState.selectedMeetingSummaryBackend == .lmStudio {
                settingsRow("LM Studio URL", controlWidth: meetingControlWidth) {
                    PastableTextField(
                        text: appState.config.lmStudioURL,
                        placeholder: "http://localhost:1234",
                        commitsOnEndEditing: true,
                        onChange: { val in controller.updateConfig { $0.lmStudioURL = val } },
                        drawsBezel: false
                    )
                    .settingsFieldChrome()
                }
                SettingsDivider()
                settingsRow("Model", controlWidth: meetingControlWidth) {
                    settingsModelTextField(
                        currentModel: appState.config.lmStudioModel,
                        placeholder: "Select a loaded LM Studio model"
                    ) { val in controller.updateConfig { $0.lmStudioModel = val } }
                }
            } else if appState.selectedMeetingSummaryBackend == .customLLM {
                customLLMSettingsRows(model: appState.config.customLLMModel) {
                    val in controller.updateConfig { $0.customLLMModel = val }
                }
            }
            if ![MeetingSummaryBackendOption.chatGPT, .claudeCode].contains(appState.selectedMeetingSummaryBackend) {
                SettingsDivider()
                SettingsCardBlock(inset: SettingsFormMetrics.cardBlockCompactInset) {
                DisclosureGroup(isExpanded: $isShowingSummaryOutputAdvanced) {
                    settingsRow(
                        "Output token limit",
                        description: "No added limit lets the model finish naturally. Provider and model limits still apply.",
                        controlWidth: meetingControlWidth
                    ) {
                        settingsControl("summary_output_limit")
                    }
                    .padding(.top, TranscriberTheme.spacing8)
                } label: {
                    disclosureTitle("Advanced", font: TranscriberTheme.captionMedium())
                }
                .disclosureGroupStyle(settingsDisclosureStyle(ink: TranscriberTheme.textSecondary))
                }
            }
        }
    }

    @ViewBuilder
    private func customLLMSettingsRows(model: String, onModelChange: @escaping (String) -> Void) -> some View {
        settingsRow("API format", controlWidth: meetingControlWidth) {
            settingsControl("custom_llm_format")
        }
        SettingsDivider()
        settingsRow("Endpoint", description: CustomLLMConnectionGuidance.endpointHelp, controlWidth: meetingControlWidth) {
            PastableTextField(
                text: appState.config.customLLMURL,
                placeholder: appState.config.customLLMFormat == CustomLLMFormat.anthropic.rawValue
                    ? "https://api.anthropic.com"
                    : "http://localhost:8080/v1",
                commitsOnEndEditing: true,
                onChange: { val in controller.updateConfig { $0.customLLMURL = val } },
                drawsBezel: false
            )
            .settingsFieldChrome()
        }
        settingsDetails("HTTPS setup") {
            SettingsNote("Use HTTPS with a certificate trusted by your Mac. Enable TLS on the server or use a reverse proxy such as Caddy. Localhost means a server running on this Mac.")
        }
        SettingsDivider()
        settingsRow("API key", controlWidth: meetingControlWidth) {
            PastableSecureField(
                text: appState.config.customLLMAPIKey,
                placeholder: appState.config.customLLMFormat == CustomLLMFormat.anthropic.rawValue
                    ? "Required for Anthropic API"
                    : "Optional for local servers",
                commitsOnEndEditing: true,
                onChange: { val in controller.updateConfig { $0.customLLMAPIKey = val } },
                drawsBezel: false
            )
            .settingsFieldChrome()
        }
        SettingsDivider()
        settingsRow(
            "API key command",
            description: "Runs shell code with your permissions before each request. Failures use the saved API key.",
            controlWidth: meetingControlWidth
        ) {
            PastableTextField(
                text: appState.config.customLLMAPIKeyCommand,
                placeholder: "e.g. /opt/homebrew/bin/vault print token",
                commitsOnEndEditing: true,
                onChange: { val in controller.updateConfig { $0.customLLMAPIKeyCommand = val } },
                drawsBezel: false
            )
            .settingsFieldChrome()
        }
        settingsDetails("API key command setup") {
            SettingsNote("Use an absolute executable path. Commands run through /bin/sh. Any output replaces the saved API key.")
        }
        SettingsDivider()
        settingsRow(
            "Headers",
            description: "Optional authentication or routing headers.",
            controlWidth: meetingControlWidth
        ) {
            VStack(alignment: .trailing, spacing: TranscriberTheme.spacing8) {
                ForEach(appState.config.customLLMHeaders) { header in
                    HStack(spacing: TranscriberTheme.spacing6) {
                        PastableTextField(
                            text: header.name,
                            placeholder: "Header name",
                            commitsOnEndEditing: true,
                            onChange: { updateCustomLLMHeader(id: header.id, name: $0) },
                            drawsBezel: false
                        )
                        .settingsFieldChrome()
                        .frame(maxWidth: .infinity)
                        PastableTextField(
                            text: header.value,
                            placeholder: "Value",
                            commitsOnEndEditing: true,
                            onChange: { updateCustomLLMHeader(id: header.id, value: $0) },
                            drawsBezel: false
                        )
                        .settingsFieldChrome()
                        .frame(maxWidth: .infinity)
                        Button {
                            removeCustomLLMHeader(id: header.id)
                        } label: {
                            TranscriberIcon(.trash, size: TranscriberTheme.glyphSmall)
                                .foregroundStyle(TranscriberTheme.textSecondary)
                        }
                        .buttonStyle(.transcriberIcon(size: .regular, tone: .quiet))
                        .accessibilityLabel("Remove header")
                        .help("Remove header")
                    }
                }
                formButton("Add header") {
                    controller.updateConfig {
                        $0.customLLMHeaders.append(CustomLLMRequestHeader())
                    }
                }
                .help("Stored in the owner-only config file and never logged. App-managed HTTP headers cannot be overridden.")
                .disabled(appState.config.customLLMHeaders.count >= CustomLLMRequestHeaders.maximumCount)
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .padding(.vertical, SettingsViewMetrics.headerListVerticalInset)
        }
        if let message = customLLMHeadersValidationMessage {
            SettingsNote(message, tone: .error)
                .padding(.bottom, TranscriberTheme.spacing4)
        }
        SettingsDivider()
        settingsRow("Model", controlWidth: meetingControlWidth) {
            settingsModelTextField(
                currentModel: model,
                placeholder: appState.config.customLLMFormat == CustomLLMFormat.anthropic.rawValue
                    ? "claude-3-5-sonnet-20241022"
                    : "custom-model-id"
            ) { val in onModelChange(val) }
        }
    }

    private var customLLMHeadersValidationMessage: String? {
        do {
            _ = try CustomLLMRequestHeaders.validated(appState.config.customLLMHeaders)
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    private func updateCustomLLMHeader(id: String, name: String? = nil, value: String? = nil) {
        controller.updateConfig { config in
            guard let index = config.customLLMHeaders.firstIndex(where: { $0.id == id }) else { return }
            if let name { config.customLLMHeaders[index].name = name }
            if let value { config.customLLMHeaders[index].value = value }
        }
    }

    private func removeCustomLLMHeader(id: String) {
        controller.updateConfig {
            $0.customLLMHeaders.removeAll { $0.id == id }
        }
    }

    private var dictationSettingsPane: some View {
        VStack(alignment: .leading, spacing: 0) {
            dictationModelSettingsSection
            MistralConnectionSettings(controller: controller, appState: appState)

            settingsSection("Transcription") {
                settingsRow(
                    "Microphone",
                    description: "Automatic uses system input, or Mac mic with AirPods."
                ) {
                    settingsControl("dictation_microphone")
                    .frame(height: TranscriberTheme.controlHeight)
                }
                SettingsDivider()
                settingsCompactRow(
                    "Dictionary suggestions",
                    description: "Suggests words from your corrections. Briefly reads focused app text via Accessibility after dictation."
                ) {
                    settingsControl("dictionary_suggestions")
                }
            }

            dictationCleanupSettingsSection

            VStack(alignment: .leading, spacing: 0) {
                settingsSection("App formatting", newFeature: .appFormatting) {
                    DictationFormattingSettingsView(appState: appState, controller: controller)
                }
                DictationFormattingFootnote(rules: appState.config.dictationAppFormattingRules)
            }
            .id(FeatureTourTarget.appFormatting.rawValue)
            .featureTourTarget(.appFormatting)

            settingsSection("Advanced") {
                settingsRow(
                    "Paste shortcut",
                    description: "Uses your keyboard layout. Re-record a custom shortcut after changing layouts.",
                    controlWidth: meetingControlWidth
                ) {
                    PasteShortcutControl(controller: controller, appState: appState)
                        .help("Custom applies to keyboard paste in Dictation, Quill, and Computer Use. Browser Paste commands and live streaming are unchanged. Re-record custom shortcuts after changing keyboard layouts.")
                }
                SettingsDivider()
                settingsCompactRow("Pause media during dictation") {
                    settingsControl("pause_media")
                }
                SettingsDivider()
                settingsCompactRow("Mute system audio during dictation") {
                    settingsControl("mute_audio")
                }
                SettingsDivider()
                screenContextRow("App context")
                SettingsDivider()
                dictationOCRContextRow
            }
        }
    }

    /// Cotypist (experimental, dev builds): on means its input source is active. Turning it on
    /// selects it, or opens Keyboard settings with a guide until the user has added it.
    private var cotypistSettingsSection: some View {
        settingsSection("Cotypist", newFeature: .cotypist) {
            settingsCompactRow("Typeahead suggestions", description: cotypistStatus) {
                settingsControl("cotypist_enabled")
            }
            if cotypist.state == .addingInputSource {
                formButton("Show setup guide") {
                    cotypist.showGuide()
                }
                .padding(.bottom, TranscriberTheme.spacing12)
            }
            if cotypist.modelState != .ready {
                cotypistModelRow
                    .padding(.bottom, TranscriberTheme.spacing12)
            }
            if cotypist.state == .on {
                cotypistKeyHints
                    .padding(.bottom, TranscriberTheme.spacing12)
                cotypistOptions
            }
        }
        .id(FeatureTourTarget.cotypistSettings.rawValue)
        .featureTourTarget(.cotypistSettings)
    }

    /// Shown only while Cotypist is on: off, none of them do anything.
    @ViewBuilder
    private var cotypistOptions: some View {
        SettingsDivider()
        cotypistModelLine
        SettingsDivider()
        settingsRow("Suggestion length") {
            settingsControl("cotypist_length")
        }
        SettingsDivider()
        settingsRow("How often to suggest", description: "Fewer shows only suggestions the model is sure of.") {
            settingsControl("cotypist_frequency")
        }
        SettingsDivider()
        settingsCompactRow("Finish half-typed words", description: appState.config.cotypistCompleteWords
            ? "Pause inside a word to see the rest of it."
            : "Off: suggestions appear only after a space or punctuation.") {
            settingsControl("cotypist_complete_words")
        }
        if appState.config.cotypistCompleteWords {
            cotypistSubRow("Pause before completing") {
                settingsControl("cotypist_word_pause")
            }
        }
        SettingsDivider()
        settingsCompactRow("Use on-screen text", description: "Reads the window around the text field. Off while a meeting records.") {
            settingsControl("cotypist_screen_context")
        }
        SettingsDivider()
        cotypistQuietApps
            .padding(.top, TranscriberTheme.spacing4)
    }

    private var cotypistStatus: String {
        switch cotypist.state {
        case .on:
            "Suggests the next words as you type, in any app."
        case .addingInputSource:
            cotypist.suggestsRelogin
                ? "\(CotypistSetup.displayName) isn't listed yet. Log out and back in, then turn this on again."
                : "Add \(CotypistSetup.displayName) in Keyboard settings. It turns on as soon as it's added."
        case .off:
            "Local typeahead in every app, running on this Mac."
        }
    }

    /// The selected typeahead model, until it's on this Mac: its size, download progress, or what
    /// went wrong. Models › Cotypist has the full choice.
    private var cotypistModelRow: some View {
        let model = appState.config.cotypistModel
        return HStack(spacing: TranscriberTheme.spacing12) {
            TranscriberIcon(.cpu, size: TranscriberTheme.glyphMedium)
                .foregroundStyle(TranscriberTheme.accentText)
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                Text("Typeahead model: \(model.label)")
                    .font(TranscriberTheme.calloutMedium())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                switch cotypist.modelState {
                case .downloading(let fraction):
                    TranscriberProgressBar(fraction: fraction, label: "Download")
                    SettingsNote("Downloading… \(Int(fraction * 100))% of \(model.sizeLabel)")
                case .failed(let message):
                    SettingsNote("Download failed: \(message)", tone: .error)
                case .unavailable:
                    SettingsNote("Coming soon. Choose another model in Models.")
                default:
                    SettingsNote("\(model.sizeLabel). Runs on this Mac. Downloads when you turn Cotypist on.")
                }
            }
            Spacer(minLength: 0)
            switch cotypist.modelState {
            case .missing, .failed:
                formButton("Download") { cotypist.downloadModelIfNeeded() }
            default:
                formButton("Models") { controller.showModels(category: .cotypist) }
            }
        }
        .padding(TranscriberTheme.spacing12)
        .background(TranscriberTheme.surfacePrimary.opacity(0.4))
        .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
    }

    /// The model in use, with a way to change it, once Cotypist is set up.
    private var cotypistModelLine: some View {
        settingsCompactRow("Model") {
            HStack(spacing: TranscriberTheme.spacing8) {
                Text(appState.config.cotypistModel.label)
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                formButton("Change") { controller.showModels(category: .cotypist) }
            }
        }
    }

    /// The keys, shown once Cotypist is on.
    private var cotypistKeyHints: some View {
        HStack(spacing: TranscriberTheme.spacing16) {
            cotypistKeyHint(["Tab"], "Accept")
            cotypistKeyHint(["⌥", "→"], "Accept one word")
            Text("Keep typing to ignore")
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
            Spacer(minLength: 0)
        }
    }

    private func cotypistKeyHint(_ keys: [String], _ action: String) -> some View {
        HStack(spacing: TranscriberTheme.spacing6) {
            HStack(spacing: SettingsViewMetrics.keycapGroupSpacing) {
                ForEach(keys, id: \.self) { key in
                    Text(key)
                        .font(TranscriberTheme.metadata())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .padding(.horizontal, TranscriberTheme.spacing6)
                        .frame(minWidth: SettingsViewMetrics.keycapSide, minHeight: SettingsViewMetrics.keycapSide)
                        .background(TranscriberTheme.surfacePrimary)
                        .clipShape(RoundedRectangle(cornerRadius: SettingsViewMetrics.keycapCorner))
                        .overlay(RoundedRectangle(cornerRadius: SettingsViewMetrics.keycapCorner).strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1))
                }
            }
            Text(action)
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
        }
        .accessibilityElement(children: .combine)
    }

    /// A setting that refines the row above it: indented, without its own divider.
    private func cotypistSubRow(_ label: String, @ViewBuilder control: () -> some View) -> some View {
        settingsRow(label, control: control)
            .padding(.leading, TranscriberTheme.spacing16)
            .padding(.bottom, TranscriberTheme.spacing4)
    }

    // MARK: - 1. COTYPIST QUIET APPS

    private var cotypistQuietApps: some View {
        let quiet = appState.config.cotypistDisabledApps
        let recommended = CotypistQuietApps.recommended(excluding: quiet)
        return VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            settingsCompactRow("Quiet in these apps", description: "Cotypist won't suggest anything in apps you add here.") {
                cotypistAddAppMenu(excluding: quiet)
            }
            if quiet.isEmpty {
                cotypistQuietAppsEmptyState
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: SettingsViewMetrics.quietAppColumn), spacing: TranscriberTheme.spacing8)],
                          alignment: .leading, spacing: TranscriberTheme.spacing8) {
                    ForEach(quiet, id: \.self) { bundleID in
                        cotypistQuietAppChip(bundleID)
                    }
                }
            }
            if !recommended.isEmpty {
                HStack(spacing: TranscriberTheme.spacing8) {
                    Text("Suggested")
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                    ForEach(recommended, id: \.self) { bundleID in
                        cotypistRecommendedAppButton(bundleID)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(.bottom, TranscriberTheme.spacing4)
    }

    private var cotypistQuietAppsEmptyState: some View {
        HStack(spacing: TranscriberTheme.spacing12) {
            TranscriberIcon(.checkCircle, size: TranscriberTheme.glyphLarge, weight: .state)
                .foregroundStyle(TranscriberTheme.accentText)
            VStack(alignment: .leading, spacing: SettingsViewMetrics.emptyStateTextSpacing) {
                Text("On in every app")
                    .font(TranscriberTheme.calloutMedium())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                SettingsNote("Add password managers, or apps with their own autocomplete like code editors.")
            }
            Spacer(minLength: 0)
        }
        .padding(TranscriberTheme.spacing12)
        .background(TranscriberTheme.surfacePrimary.opacity(0.4))
        .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
        .overlay(
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                // The dash pattern belongs to the unscaled hairline stroke, so it stays fixed too.
                .strokeBorder(TranscriberTheme.surfaceBorder, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
        )
    }

    private func cotypistQuietAppChip(_ bundleID: String) -> some View {
        let name = CotypistQuietApps.name(of: bundleID)
        return HStack(spacing: TranscriberTheme.spacing8) {
            cotypistAppIcon(bundleID, size: TranscriberTheme.glyphLarge)
            Text(name)
                .font(TranscriberTheme.callout())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .lineLimit(1)
            Spacer(minLength: TranscriberTheme.spacing4)
            Button {
                controller.setSettingFromUI(CotypistQuietApps.settingID(bundleID), value: "off")
            } label: {
                TranscriberIcon(.x, size: TranscriberTheme.glyphSmall)
                    .frame(width: TranscriberTheme.controlHeight, height: TranscriberTheme.controlHeight)
            }
            .buttonStyle(.transcriber(.secondary, shape: .circle))
            .help("Turn Cotypist back on in \(name)")
            .accessibilityLabel("Remove \(name)")
        }
        .padding(.leading, SettingsViewMetrics.quietAppChipLeadingInset)
        .padding(.trailing, TranscriberTheme.spacing8)
        .frame(height: TranscriberTheme.largeControlHeight)
        .background(TranscriberTheme.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
        .overlay(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall).strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1))
    }

    private func cotypistRecommendedAppButton(_ bundleID: String) -> some View {
        let name = CotypistQuietApps.name(of: bundleID)
        return Button {
            controller.setSettingFromUI(CotypistQuietApps.settingID(bundleID), value: "on")
        } label: {
            HStack(spacing: SettingsViewMetrics.recommendedAppButtonSpacing) {
                cotypistAppIcon(bundleID, size: TranscriberTheme.glyphSmall)
                Text(name).lineLimit(1)
                TranscriberIcon(.plus, size: TranscriberTheme.glyphSmall)
            }
            .font(TranscriberTheme.captionMedium())
            .padding(.horizontal, TranscriberTheme.spacing8)
            .frame(minHeight: TranscriberTheme.controlHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.secondary))
        .help("Keep Cotypist quiet in \(name)")
    }

    /// Open apps first, A to Z, then any app from the Applications folder. A List with field,
    /// because the running apps can be many.
    private func cotypistAddAppMenu(excluding quiet: [String]) -> some View {
        let running = CotypistQuietApps.running(excluding: quiet)
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        var sections: [TranscriberActionSection] = []
        if !running.isEmpty {
            sections.append(TranscriberActionSection(id: "cotypist-open-apps", title: "Open apps",
                                                actions: running.map { app in
                TranscriberAction(id: "cotypist-add-" + app.bundleID, title: app.name, symbol: "app-window") {
                    controller.setSettingFromUI(CotypistQuietApps.settingID(app.bundleID), value: "on")
                }
            }))
        }
        sections.append(TranscriberActionSection(id: "cotypist-choose-app", actions: [
            TranscriberAction(id: "cotypist-choose-app-row", title: "Choose from Applications…", symbol: "folder") {
                chooseCotypistQuietApp(excluding: quiet)
            },
        ]))
        return TranscriberMenuTrigger(itemID: "cotypist.add-app", title: "Add app", sections: sections,
                                 keepsSectionTitles: true, placeholder: "Search apps…", variant: .listWithField,
                                 kind: .secondary) {
            HStack(spacing: TranscriberTheme.spacing6) {
                TranscriberIcon(.plus, size: TranscriberTheme.glyphSmall)
                Text("Add app")
            }
            .font(TranscriberTheme.captionMedium())
            .padding(.horizontal, SettingsViewMetrics.addAppTriggerHorizontalInset)
            .frame(minHeight: TranscriberTheme.controlHeight)
        }
        .fixedSize()
    }

    private func chooseCotypistQuietApp(excluding quiet: [String]) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.applicationBundle]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowsMultipleSelection = true
        panel.prompt = "Add"
        panel.message = "Cotypist won't suggest anything in the apps you choose."
        panel.begin { response in
            guard response == .OK else { return }
            let chosen = panel.urls.compactMap { Bundle(url: $0)?.bundleIdentifier }.filter { !quiet.contains($0) }
            CotypistQuietApps.chosen.append(contentsOf: chosen)
            for bundleID in chosen { controller.setSettingFromUI(CotypistQuietApps.settingID(bundleID), value: "on") }
        }
    }

    @ViewBuilder
    private func cotypistAppIcon(_ bundleID: String, size: CGFloat) -> some View {
        if let icon = CotypistQuietApps.icon(of: bundleID) {
            Image(nsImage: icon).resizable().scaledToFit().frame(width: size, height: size)
        } else {
            TranscriberIcon(.selection, size: size)
                .foregroundStyle(TranscriberTheme.textTertiary)
        }
    }


    private var experimentalSettingsPane: some View {
        VStack(alignment: .leading, spacing: 0) {
            computerUseSettingsPane
            quilSettingsSection
            if appState.settingsModelAvailability.cotypistAvailable {
                cotypistSettingsSection
            }
        }
    }

    private var computerUseSettingsPane: some View {
        VStack(alignment: .leading, spacing: 0) {
            settingsSection("Computer Use") {
                settingsCompactRow("Enable planner") {
                    settingsControl("cua_planner")
                }
                SettingsDivider()
                let plannerModel = ComputerUsePlannerClient.plannerModel(for: appState.config)
                let isLocalPlanner = ComputerUseLocalPlanner.isLocal(plannerModel)
                // One reason per row stands in the label column, so the readiness words
                // leave while the availability reason is there.
                let plannerProviderAvailability = settingAvailability("cua_backend")
                settingsRow("Planner provider",
                            description: plannerProviderAvailability == nil
                                ? SettingsExperimentalCopy.plannerReadiness(
                                    isLocal: isLocalPlanner,
                                    localModelReady: appState.settingsModelAvailability.localPlannerIDs.contains(plannerModel),
                                    isSignedIn: appState.isChatGPTAuthenticated)
                                : nil,
                            availability: plannerProviderAvailability,
                            controlWidth: meetingControlWidth) {
                    settingsControl("cua_backend", showsUnavailableReason: false)
                }
                SettingsDivider()
                if !isLocalPlanner {
                    settingsRow("Account", controlWidth: meetingControlWidth) {
                        chatGPTAccountControl(selectMeetingSummaryBackend: false)
                    }
                    SettingsDivider()
                }
                let plannerModelAvailability = settingAvailability("cua_model")
                settingsRow(
                    "Planner model",
                    description: plannerModelAvailability == nil
                        ? (isLocalPlanner
                            ? "Planning runs on this Mac. No ChatGPT sign-in is needed."
                            : (!appState.settingsModelAvailability.localPlannerIDs.isEmpty
                                ? nil
                                : "Download Gemma in Models to plan on this Mac."))
                        : nil,
                    availability: plannerModelAvailability,
                    controlWidth: meetingControlWidth
                ) {
                    // The stored model stays listed when it is not downloaded, so the menu names
                    // it. The identifier is left to the hover help and VoiceOver.
                    settingsControl("cua_model", showsUnavailableReason: false,
                        allowedChoiceIDs: (isLocalPlanner
                            ? appState.settingsModelAvailability.localPlannerIDs
                            : Set(SummaryModelPreset.computerUsePlannerModels.map(\.id)))
                            .union([plannerModel]))
                        .help(plannerModel)
                }
                if !isLocalPlanner, !ReasoningEffortPolicy.selectableEfforts(for: plannerModel).isEmpty {
                    SettingsDivider()
                    settingsRow("Thinking", controlWidth: meetingControlWidth) {
                        settingsControl("cua_thinking")
                    }
                }
                SettingsDivider()
                settingsRow(
                    "Execution timeout",
                    description: "Limits desktop observation and actions. Model thinking and time spent answering questions are excluded.",
                    controlWidth: meetingControlWidth
                ) {
                    integerInput(
                        label: "Computer use execution timeout",
                        value: Binding(
                            get: { max(appState.config.computerUseTimeoutSeconds, 1) },
                            set: { newValue in
                                controller.updateConfig { $0.computerUseTimeoutSeconds = max(newValue, 1) }
                            }
                        ),
                        range: 1...600,
                        step: 15,
                        unit: { $0 == 1 ? "second" : "seconds" }
                    )
                }
            }
        }
    }

    private var meetingsSettingsPane: some View {
        VStack(alignment: .leading, spacing: 0) {
            meetingsJumpHeader
                // The open jump panel hangs over the cards below, so it draws above them.
                .zIndex(1)
            meetingTranscriptionSettingsSection

            settingsSection("Meeting context") {
                screenContextRow(SettingsMeetingsCopy.contextRowTitle, includesScreenOCR: true)
            }

            meetingSummarySettingsSection

            settingsSection("Meeting notes") {
                settingsRow("Default template", controlWidth: meetingControlWidth) {
                    settingsControl("meeting_template")
                }
                SettingsDivider()
                settingsRow(
                    "Summary retries",
                    description: "Tries again when the provider fails to answer.",
                    controlWidth: meetingControlWidth
                ) {
                    integerInput(
                        label: "Summary retries",
                        value: Binding(
                            get: {
                                MeetingSummaryRetryPolicy.clampedRetryCount(appState.config.meetingSummaryRetryCount)
                            },
                            set: { newValue in
                                controller.updateConfig {
                                    $0.meetingSummaryRetryCount = MeetingSummaryRetryPolicy.clampedRetryCount(newValue)
                                }
                            }
                        ),
                        range: 0...MeetingSummaryRetryPolicy.maximumRetryCount,
                        unit: { $0 == 1 ? "retry" : "retries" }
                    )
                }
                SettingsDivider()
                settingsRow("Templates", controlWidth: meetingControlWidth) {
                    formButton("Manage templates…") {
                        controller.showMeetingTemplatesManager()
                    }
                }
            }

            settingsSection("Recording") {
                settingsCompactRow("Auto-record calendar meetings") {
                    settingsControl("auto_record_meetings")
                }
                SettingsDivider()
                settingsRow("Capture mode", description: appState.config.meetingCaptureModeDefault.detail) {
                    settingsControl("meeting_capture_mode")
                }
                SettingsDivider()
                settingsCompactRow("Stop recording when a meeting ends", description: SettingsRowCopy.stopRecordingWhenMeetingEnds) {
                    settingsControl("meeting_auto_stop")
                }
                if appState.config.meetingAutoStopEnabled {
                    SettingsDivider()
                    settingsRow("Countdown before stopping", description: SettingsRowCopy.callEndCountdown) {
                        settingsControl("call_end_countdown_seconds")
                    }
                    SettingsDivider()
                    settingsRow("Silence safety net", description: SettingsRowCopy.silenceSafetyNet) {
                        settingsControl("call_end_silence_threshold_seconds")
                    }
                    SettingsDivider()
                    settingsDetails("Advanced call-end timing") {
                        VStack(alignment: .leading, spacing: 0) {
                            settingsRow("Wait before stopping", description: SettingsRowCopy.callEndGrace) {
                                settingsControl("call_end_grace_seconds")
                            }
                            SettingsDivider()
                            settingsRow("Merge short gaps", description: SettingsRowCopy.callEndMergeFloor) {
                                settingsControl("call_end_merge_floor_seconds")
                            }
                            SettingsDivider()
                            settingsRow("Start a new meeting after a gap", description: SettingsRowCopy.callEndSplitThreshold) {
                                settingsControl("call_end_split_threshold_seconds")
                            }
                        }
                    }
                }
                SettingsDivider()
                settingsRow("Save meeting recording") {
                    settingsControl("recording_policy")
                }
                if appState.config.meetingRecordingSavePolicy != .never {
                    SettingsDivider()
                    settingsRow(
                        "Recording format",
                        description: "WAV is lossless and keeps your side and the other side on separate channels. M4A uses less storage."
                    ) {
                        settingsControl("recording_format")
                    }
                    SettingsDivider()
                    settingsCompactRow(
                        "Re-transcribe after each meeting",
                        description: "When a meeting ends, the saved recording is transcribed again in full and replaces the live transcript. An edit you make in the meantime is kept."
                    ) {
                        settingsControl("auto_full_pass")
                    }
                }
            }

            settingsSection("Auto export") {
                settingsCompactRow("Auto-export meetings") {
                    settingsControl("auto_export_meetings")
                }
                if appState.config.autoExportMarkdownEnabled {
                    SettingsDivider()
                    settingsRow("Destination folder") {
                        autoExportFolderPicker
                    }
                    SettingsDivider()
                    settingsRow("Content") {
                        settingsControl("export_content")
                    }
                    SettingsDivider()
                    settingsRow("File format") {
                        settingsControl("export_format")
                    }
                }
            }

            settingsSection("Meeting notifications") {
                settingsCompactRow("Scheduled meetings", description: "For calendar events with a join link.") {
                    settingsControl("meeting_reminders")
                }

                if appState.config.showScheduledMeetingNotifications {
                    SettingsDivider()

                    settingsRow("Reminder timing") {
                        settingsControl("meeting_reminder_time")
                    }
                }

                SettingsDivider()

                settingsCompactRow("Meeting overlay", description: "Covers the whole screen when a calendar meeting is about to start.") {
                    settingsControl("meeting_now_overlay")
                }

                if appState.config.showMeetingNowOverlay {
                    SettingsDivider()

                    settingsRow("Overlay lead time") {
                        settingsControl("meeting_now_lead_time")
                    }
                }

                SettingsDivider()

                settingsRow("Default action", description: meetingJoinActionDescription) {
                    settingsControl("meeting_join_action")
                }

                SettingsDivider()

                settingsCompactRow(
                    "Auto-detected meetings",
                    description: "Detects calls from browser, camera, microphone, or app audio activity."
                ) {
                    settingsControl("meeting_detection")
                }

                if appState.config.showMeetingDetectionNotification {
                    SettingsDivider()
                    SettingsCardBlock(inset: SettingsFormMetrics.cardBlockCompactInset) {
                        mutedMeetingDetectionAppsControl
                    }
                }

            }

            settingsSection("Calendars") {
                HStack(spacing: TranscriberTheme.spacing8) {
                    Text(controller.calendarWriteTargets().isEmpty
                         ? CalendarAccountsPresentation.addEventNeedsEditing
                         : "Choose which calendars supply upcoming meetings.")
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                    Spacer(minLength: TranscriberTheme.spacing8)
                    if !calendarForms.isOpen {
                        CalendarNewEventButton(
                            isWriteConsented: !controller.calendarWriteTargets().isEmpty,
                            day: { Date() },
                            targets: { controller.calendarWriteTargets() },
                            client: { controller.calendarRoutingEditingClient() },
                            onOpen: { model in
                                model.onChange = { controller.calendarEventChanged($0) }
                                calendarForms.open(model)
                            }
                        )
                    }
                }
                .frame(minHeight: CalendarCardMetrics.setupRowHeight)
                SettingsDivider()
                settingsCompactRow("Calendar reminder on Meetings", description: "Says under Today when no calendar can be read.") {
                    settingsControl("calendar_access_row")
                }
                SettingsDivider()
                settingsRow(
                    "Upcoming meetings",
                    description: "How far ahead to show meetings and check reminders.",
                    controlWidth: meetingControlWidth
                ) {
                    settingsControl("upcoming_meetings")
                }
                SettingsDivider()
                settingsCompactRow("Only show events with a meeting link") {
                    settingsControl("calendar_meeting_links_only")
                }
            }

            // The accounts and calendar cards stand under the group, not inside it, so each
            // has one outline.
            Group {
                if calendarForms.isOpen {
                    CalendarEventFormCard(forms: calendarForms)
                } else {
                    calendarSourcesControl
                }
            }
            .padding(.top, TranscriberTheme.spacing16)

            settingsSection("Advanced") {
                settingsCompactRow(
                    "Enable post-meeting hook",
                    description: "Runs your chosen executable with your user permissions after each completed meeting. It receives the meeting ID and completion time as JSON on stdin."
                ) {
                    settingsControl("meeting_hook")
                }
                settingsDetails("Hook details") {
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                        SettingsNote("The app runs the file directly, not through a shell, so it must already be runnable on its own. Runs, failures and their stderr are logged to meeting-hook.log in the app's support folder. The hook is stopped after the timeout.")
                        Text(verbatim: #"{"schemaVersion":1,"event":"meeting.completed","kind":"meeting","id":42,"completedAt":"2026-01-01T12:00:00Z"}"#)
                            .font(TranscriberTheme.font(size: SettingsViewMetrics.codeSampleSize, design: .monospaced))
                            .foregroundStyle(TranscriberTheme.textSecondary)
                            .textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                SettingsDivider()
                settingsRow("Hook script", controlWidth: meetingControlWidth) {
                    meetingHookPathPicker
                }
                SettingsDivider()
                settingsRow("Timeout", controlWidth: meetingControlWidth) {
                    meetingHookTimeoutControl
                }
            }
        }
        .onAppear {
            refreshMeetingCalendarSourcesIfNeeded(); controller.refreshCalendarAccounts()
            if let section = calendarRender?.jumpSection,
               let index = SettingsMeetingsCopy.jumpSections.firstIndex(of: section) {
                // The fixture reopens the panel on the section an earlier jump picked, as a person
                // does after scrolling back to the top. The panel hangs from the page header, so
                // the page keeps its top: a scroll anchor here would carry the open panel out of
                // the window.
                meetingsJumpIndex = index
                meetingsJumpCurrent = section
                isShowingMeetingsJump = true
            }
        }
    }

    /// The Meetings page header with one Jump to section trigger opening the shared action
    /// panel of section headings. Picking a section scrolls to its heading, and Escape closes
    /// the panel and restores the trigger.
    private var meetingsJumpHeader: some View {
        let title = SettingsPaneTitle(title: SettingsTab.meetings.title)
        let jumpButton = Button {
            meetingsJumpIndex = meetingsJumpCurrent.flatMap(SettingsMeetingsCopy.jumpSections.firstIndex(of:)) ?? 0
            isShowingMeetingsJump.toggle()
        } label: {
            // A choice of where to go, so it wears the header chip like every other one.
            Text(SettingsMeetingsCopy.jumpTitle)
                .font(TranscriberTheme.captionMedium())
                .transcriberPanelChip()
                .environment(\.transcriberTriggerIsOpen, isShowingMeetingsJump)
        }
        .transcriberTriggerPress()
        .fixedSize()
        .disabled(SettingsMeetingsCopy.jumpSections.isEmpty)
        .focused($meetingsJumpTriggerFocused)
        .help("Move the page to a section heading")
        .accessibilityIdentifier("settings.meetings.jump")
        // A column too narrow for both wraps the button to its own line instead of cutting it.
        return ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: TranscriberTheme.spacing12) {
                title
                Spacer(minLength: TranscriberTheme.spacing8)
                jumpButton
            }
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                title
                jumpButton
            }
        }
        .onAppear {
            guard let meetingsJumpRender else { return }
            meetingsJumpCurrent = meetingsJumpRender
            meetingsJumpIndex = SettingsMeetingsCopy.jumpSections.firstIndex(of: meetingsJumpRender) ?? 0
            isShowingMeetingsJump = true
        }
        .frame(minHeight: rem(SettingsPaneTitle.height))
        .padding(.top, TranscriberTheme.spacing16)
        .overlay(alignment: .topTrailing) {
            if isShowingMeetingsJump {
                SettingsJumpPanelFit { maximumHeight in
                    TranscriberActionPanel(
                        sections: [SettingsMeetingsCopy.sectionActions(current: meetingsJumpCurrent)],
                        selectedID: meetingsJumpSelectedID,
                        query: .constant(""),
                        width: Metrics.jumpPanelWidth,
                        showsFilterField: false,
                        maximumHeight: maximumHeight,
                        onHover: { id in
                            if let index = SettingsMeetingsCopy.jumpSections.firstIndex(of: id) {
                                meetingsJumpIndex = index
                            }
                        },
                        onRun: { action in
                            runMeetingsJumpSection(action.id)
                        }
                    )
                }
                .onExitCommand { closeMeetingsJump(restoreFocus: true) }
                .offset(y: rem(Metrics.jumpPanelOffset))
            }
        }
        .onChange(of: keyOwner) { _, owner in
            // The page's Actions panel and its search never open over this panel.
            if owner != .section { isShowingMeetingsJump = false }
        }
        .onChange(of: appState.settingsSearchFocusRequest) { _, _ in
            // Find moves the keyboard to the search, so this panel stops taking the arrows.
            isShowingMeetingsJump = false
        }
        .transcriberKeyMonitor(isActive: isShowingMeetingsJump && keyOwner == .section) { command, _ in
            handleMeetingsJumpKey(command)
        }
    }

    /// The highlighted section of the open jump panel, or nil when the list is empty.
    private var meetingsJumpSelectedID: String? {
        guard SettingsMeetingsCopy.jumpSections.indices.contains(meetingsJumpIndex) else { return nil }
        return SettingsMeetingsCopy.jumpSections[meetingsJumpIndex]
    }

    /// Keys while the jump panel is open: the arrows move the highlight, Return runs the
    /// highlighted section and Escape closes the panel back to its trigger.
    private func handleMeetingsJumpKey(_ command: TranscriberListCommand) -> Bool {
        guard isShowingMeetingsJump else { return false }
        switch command {
        case .moveUp, .moveDown:
            meetingsJumpIndex = SettingsMeetingsCopy.jumpMoved(from: meetingsJumpIndex, by: command == .moveUp ? -1 : 1)
            return true
        case .activate:
            if let id = meetingsJumpSelectedID {
                runMeetingsJumpSection(id)
            }
            return true
        case .escape:
            closeMeetingsJump(restoreFocus: true)
            return true
        case .itemMenu, .shortcut:
            return false
        }
    }

    private func runMeetingsJumpSection(_ id: String) {
        isShowingMeetingsJump = false
        guard let index = SettingsMeetingsCopy.jumpSections.firstIndex(of: id) else { return }
        meetingsJumpIndex = index
        meetingsJumpCurrent = id
        appState.settingsSearchAnchor = SettingsMeetingsCopy.jumpAnchor(forSection: id)
    }

    private func closeMeetingsJump(restoreFocus: Bool) {
        isShowingMeetingsJump = false
        // Without Keyboard navigation a button takes no focus, and SwiftUI would select the first
        // text field of the page instead.
        if restoreFocus, NSApp.isFullKeyboardAccessEnabled {
            meetingsJumpTriggerFocused = true
        }
    }

    private var meetingJoinActionDescription: String {
        appState.config.meetingJoinDefaultAction == .recordOnly
            ? "Used in notifications and on Today's upcoming meetings."
            : "Used in notifications and on Today's upcoming meetings. Joining in another browser? Choose Transcribe only."
    }

    private var appearanceSettingsPane: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                settingsSection("Menu bar and sounds") {
                    settingsRow("Menu bar icon") {
                        menuBarIconPicker
                    }
                    SettingsDivider()
                    settingsCompactRow("Show hotkey in menu bar") {
                        settingsControl("show_hotkey_menu")
                    }
                    SettingsDivider()
                    settingsCompactRow("Play sound effects") {
                        settingsControl("sound")
                    }
                    SettingsDivider()
                    settingsCompactRow("Show next meeting in menu bar") {
                        settingsControl("show_next_meeting")
                    }
                }

                settingsSection("Recording indicator") {
                    SettingsCardBlock {
                        RecordingIndicatorStylePicker(selection: appState.config.recordingIndicatorStyle,
                            accent: Color(nsColor: RecordingIndicatorPalette.accent), showsTitle: false) { style in
                            controller.setSettingFromUI("indicator_style", value: style.rawValue)
                        }
                        .id(FeatureTourTarget.recordingIndicatorStyle.rawValue)
                        if appState.config.recordingIndicatorStyle == .notch {
                            SettingsNote("Shows during recording and processing. Click the logo or status to open the app. On external displays, it appears at the top center.")
                                .padding(.top, TranscriberTheme.spacing8)
                        }
                    }
                    if appState.config.recordingIndicatorStyle != .notch {
                        SettingsDivider()
                        settingsCompactRow(
                            "Keep visible when idle",
                            description: "When off, appears only during recording and processing."
                        ) {
                            settingsControl("show_floating_indicator")
                        }
                        SettingsDivider()
                        settingsRow("Position") {
                            settingsControl("indicator_position")
                        }
                        SettingsDivider()
                        settingsCompactRow("Show keyboard shortcut on hover",
                                           availability: settingAvailability("show_hotkey_hover")) {
                            settingsControl("show_hotkey_hover", showsUnavailableReason: false)
                        }
                    }
                }

                settingsSection("Themes") {
                    SettingsCardBlock { AppearanceThemesView() }
                }
            }
            .settingsFormColumn()

            // The editor carries its own heading and surfaces, so it stands without a card and
            // keeps the anchor that Edit widgets scrolls to.
            SettingsWidgetsOverhang {
                WidgetSettingsSection(
                    events: appState.upcomingCalendarEvents,
                    calendarAllowed: CalendarAccountsPresentation.suppliesMeetings(
                        macAccess: calendarPermission.granted, accounts: appState.calendarAccounts),
                    onReviewCalendar: requestCalendarPermission,
                    screen: appState.widgetsPageScreen,
                    revealInspector: { appState.settingsSearchAnchor = "widget-inspector" },
                    onOpenPage: controller.openWidgetsPage,
                    renderState: widgetsEditorRender
                )
                .padding(.top, rem(SettingsFormMetrics.cardHeadingTopSpacing))
                .id(SettingsSearchIndex.anchor("Widgets"))
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Widgets")
            }

            if appState.config.maraudersMapUnlocked {
                settingsSection("Marauder\u{2019}s Map") {
                    settingsRow("Meeting countdown audio") {
                        maraudersMapControl
                    }
                    SettingsDivider()
                    settingsRow("") {
                        TranscriberTextButton("Mischief Managed") {
                            SoundController.stopMaraudersMapClip()
                            isPreviewingClip = false
                            controller.resetMaraudersMap()
                        }
                    }
                }
                .settingsFormColumn()
            }
        }
    }

    /// The menu bar icon options in even rows, so no option stands alone on a ragged line. Every option keeps its own focus ring, help and accessible name.
    private var menuBarIconPicker: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(TranscriberTheme.controlHeight), spacing: TranscriberTheme.spacing4),
                                 count: SettingsAppearanceCopy.iconGridColumns),
                  alignment: .leading, spacing: TranscriberTheme.spacing4) {
            ForEach(MenuBarIconRenderer.options, id: \.id) { option in
                let isSelected = appState.config.menuBarIcon == option.id
                Button {
                    controller.setSettingFromUI("menu_icon", value: option.id)
                } label: {
                    Group {
                        if option.id == "transcriber",
                           let img = MenuBarIconRenderer.make(choice: "transcriber") {
                            Image(nsImage: img)
                                .resizable()
                                .scaledToFit()
                                .frame(width: TranscriberTheme.glyphSmall, height: TranscriberTheme.glyphSmall)
                        } else {
                            TranscriberStoredIcon(symbol: option.id, size: TranscriberTheme.glyphSmall)
                        }
                    }
                    .foregroundStyle(isSelected ? TranscriberTheme.accentText : TranscriberTheme.textSecondary)
                    .frame(width: TranscriberTheme.controlHeight, height: TranscriberTheme.controlHeight)
                    .overlay(
                        RoundedRectangle(cornerRadius: SettingsViewMetrics.menuBarIconCorner)
                            .strokeBorder(
                                isSelected ? TranscriberTheme.accentText.opacity(0.6) : TranscriberTheme.surfaceBorder,
                                lineWidth: 1
                            )
                    )
                }
                .buttonStyle(.transcriber(isSelected ? .tinted : .quiet, shape: .rounded(SettingsViewMetrics.menuBarIconCorner)))
                .help(option.label)
                .accessibilityLabel(option.label)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityIdentifier("settings.appearance.iconGrid")
    }

    private func claudeCodeAccountControl() -> some View {
        VStack(alignment: .center, spacing: SettingsViewMetrics.accountControlSpacing) {
            switch claudeCodeAuthStatus {
            case .signedIn:
                Label { Text("Connected to Claude Code") } icon: { TranscriberIcon(.checkCircle, size: TranscriberTheme.glyphMedium, weight: .state) }
                    .foregroundStyle(TranscriberTheme.successText)
            case .unavailable:
                Label { Text("Claude Code unavailable") } icon: { TranscriberIcon(.warningCircle, size: TranscriberTheme.glyphMedium) }
                    .foregroundStyle(TranscriberTheme.textSecondary)
            case .signedOut, .unknown:
                if isWaitingForClaudeCodeSignIn {
                    HStack(spacing: TranscriberTheme.spacing6) {
                        ProgressView().transcriberSpinner()
                        Text("Finish sign-in in Terminal or your browser")
                    }
                    .foregroundStyle(TranscriberTheme.textSecondary)
                } else {
                    ClaudeCodeSignInButton(compact: true) { beginClaudeCodeSignIn() }
                }
                TranscriberTextButton("Check again", color: TranscriberTheme.textPrimary) { Task { await refreshClaudeCodeAuthStatus() } }
            case nil:
                HStack(spacing: TranscriberTheme.spacing6) {
                    ProgressView().transcriberSpinner()
                    Text("Checking Claude Code…")
                }
                .foregroundStyle(TranscriberTheme.textSecondary)
            }
            if let claudeCodeSignInError {
                SettingsNote(claudeCodeSignInError, tone: .error)
            }
        }
        .font(TranscriberTheme.caption())
        .frame(maxWidth: .infinity, alignment: .center)
        .task(id: appState.config.claudeCodeExecutablePath) {
            await refreshClaudeCodeAuthStatus()
        }
        .task(id: isWaitingForClaudeCodeSignIn) {
            guard isWaitingForClaudeCodeSignIn else { return }
            for _ in 0..<90 {
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                guard !Task.isCancelled else { return }
                await refreshClaudeCodeAuthStatus()
                if claudeCodeAuthStatus == .signedIn || claudeCodeAuthStatus == .unavailable {
                    isWaitingForClaudeCodeSignIn = false
                    return
                }
            }
            isWaitingForClaudeCodeSignIn = false
        }
    }

    private func claudeCodeModelControl() -> some View {
        settingsControl("summary_claude_code_model")
    }

    @MainActor
    private func refreshClaudeCodeAuthStatus() async {
        claudeCodeAuthStatus = await ClaudeCodeSummarizer.authenticationStatus(
            executablePath: appState.config.claudeCodeExecutablePath
        )
    }

    @MainActor
    private func beginClaudeCodeSignIn() {
        claudeCodeSignInError = nil
        do {
            try ClaudeCodeSignInLauncher.start(executablePath: appState.config.claudeCodeExecutablePath)
            isWaitingForClaudeCodeSignIn = true
        } catch {
            claudeCodeSignInError = error.localizedDescription
        }
    }

    @ViewBuilder
    private func chatGPTAccountControl(selectMeetingSummaryBackend: Bool = true) -> some View {
        if appState.isChatGPTAuthenticated {
            HStack(spacing: SettingsViewMetrics.signedInRowSpacing) {
                Label { Text("Signed in") } icon: { TranscriberIcon(.checkCircle, size: TranscriberTheme.glyphMedium, weight: .state) }
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.successText)
                Spacer(minLength: TranscriberTheme.spacing8)
                TranscriberTextButton("Sign out") { controller.signOutChatGPT() }
                    .padding(.trailing, rem(-8))
                    .help("Sign out of ChatGPT")
            }
            .frame(minHeight: TranscriberTheme.controlHeight)
        } else if isSigningInChatGPT {
            HStack(spacing: TranscriberTheme.spacing6) {
                ProgressView()
                    .transcriberSpinner()
                Text("Signing in…")
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
            // Occupies the sign-in button's frame so the row does not jump.
            .frame(maxWidth: .infinity)
            .frame(height: rem(TranscriberControlSize.regular.height))
        } else {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                Button {
                    isSigningInChatGPT = true
                    chatGPTSignInError = nil
                    Task {
                        let error = await controller.signInWithChatGPT(selectMeetingSummaryBackend: selectMeetingSummaryBackend)
                        isSigningInChatGPT = false
                        chatGPTSignInError = error
                    }
                } label: {
                    HStack(spacing: SettingsViewMetrics.signInButtonSpacing) {
                        OpenAILogoShape()
                            .fill(.foreground)
                            .frame(width: TranscriberTheme.glyphMicro, height: TranscriberTheme.glyphMicro)
                        Text("Sign in with ChatGPT")
                            .font(TranscriberTheme.captionMedium())
                            .lineLimit(1)
                    }
                    .padding(.horizontal, SettingsViewMetrics.buttonHorizontalInset)
                }
                .buttonStyle(.transcriber(.primary, size: .regular))
                .fixedSize()

                if let chatGPTSignInError {
                    SettingsNote(chatGPTSignInError, tone: .error)
                }
            }
        }
    }

    private var maraudersMapControl: some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            settingsControl("marauders_audio")
            formButton("Custom…") { pickCustomAudioFile() }
            Button {
                if isPreviewingClip {
                    SoundController.stopMaraudersMapClip()
                    isPreviewingClip = false
                } else {
                    SoundController.playMaraudersMapClip(
                        id: appState.config.maraudersMapAudioClip,
                        customPath: appState.config.maraudersMapCustomAudioPath
                    ) {
                        isPreviewingClip = false
                    }
                    isPreviewingClip = true
                }
            } label: {
                TranscriberIcon((isPreviewingClip) ? .stop : .play, size: TranscriberTheme.glyphSmall, weight: .state)
                    .foregroundColor(TranscriberTheme.textSecondary)
                    .frame(width: TranscriberTheme.controlHeight, height: TranscriberTheme.controlHeight)
            }
            .buttonStyle(.transcriber(.quiet))
            .help(isPreviewingClip ? "Stop preview" : "Preview sound")
            .accessibilityLabel(isPreviewingClip ? "Stop preview" : "Preview sound")
        }
    }

    // MARK: - 2. MARAUDER'S MAP

    private func pickCustomAudioFile() {
        let panel = NSOpenPanel()
        panel.title = "Choose an audio clip"
        panel.allowedContentTypes = [.mp3, .mpeg4Audio, .wav, .aiff]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false

        guard panel.runModal() == .OK, let url = panel.url else { return }

        guard let appSupportBase = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            fputs("[transcriber-native] Could not resolve Application Support directory\n", stderr)
            return
        }

        do {
            let supportDir = appSupportBase
                .appendingPathComponent(AppIdentity.supportDirectoryName)
            let destPath = try SoundController.importCustomClip(from: url, supportDir: supportDir)
            controller.updateConfig {
                $0.maraudersMapAudioClip = SoundController.customClipID
                $0.maraudersMapCustomAudioPath = destPath
            }
            controller.updateMaraudersMapAudioClip()
        } catch {
            fputs("[transcriber-native] Failed to import custom audio: \(error)\n", stderr)
        }
    }

    private func pickMeetingHookFile() {
        let panel = NSOpenPanel()
        panel.title = "Choose a hook script"
        panel.prompt = "Choose Script"
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.directoryURL = preferredMeetingHookDirectoryURL()

        presentOpenPanel(panel) { url in
            controller.updateConfig { $0.meetingHookPath = url.standardizedFileURL.path }
        }
    }

    private func pickExistingClaudeCodeExecutable() {
        let panel = NSOpenPanel()
        panel.title = "Choose your existing Claude Code executable"
        panel.prompt = "Use Claude Code"
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.showsHiddenFiles = true
        panel.directoryURL = FileManager.default.homeDirectoryForCurrentUser

        presentOpenPanel(panel) { url in
            let path = url.standardizedFileURL.path
            guard ClaudeCodeSummarizer.executableURL(configuredPath: path) != nil else {
                isShowingInvalidClaudeCodeExecutableAlert = true
                return
            }
            controller.updateConfig {
                $0.claudeCodeExecutablePath = path
                $0.meetingSummaryBackend = MeetingSummaryBackendOption.claudeCode.backend
            }
        }
    }

    private func pickAutoExportFolder() {
        let panel = NSOpenPanel()
        panel.title = "Choose a folder for exported notes"
        panel.prompt = "Choose Folder"
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.directoryURL = preferredAutoExportDirectoryURL()

        presentOpenPanel(panel) { url in
            controller.updateConfig { $0.autoExportMarkdownFolderPath = url.standardizedFileURL.path }
        }
    }

    private func preferredAutoExportDirectoryURL() -> URL {
        let configuredPath = appState.config.autoExportMarkdownFolderPath.trimmingCharacters(in: .whitespacesAndNewlines)
        if !configuredPath.isEmpty {
            let configuredURL = URL(fileURLWithPath: configuredPath).standardizedFileURL
            if FileManager.default.fileExists(atPath: configuredURL.path) {
                return configuredURL
            }
        }
        return FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Documents", isDirectory: true)
    }

    private func preferredMeetingHookDirectoryURL() -> URL {
        let configuredPath = appState.config.meetingHookPath.trimmingCharacters(in: .whitespacesAndNewlines)
        if !configuredPath.isEmpty {
            let configuredURL = URL(fileURLWithPath: configuredPath).standardizedFileURL
            let parentDirectory = configuredURL.deletingLastPathComponent()
            if FileManager.default.fileExists(atPath: parentDirectory.path) {
                return parentDirectory
            }
        }
        return FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Desktop", isDirectory: true)
    }

    private func presentOpenPanel(_ panel: NSOpenPanel, onPick: @escaping (URL) -> Void) {
        NSApp.activate()
        if let window = NSApp.keyWindow ?? NSApp.mainWindow {
            panel.beginSheetModal(for: window) { response in
                guard response == .OK, let url = panel.url else { return }
                onPick(url)
            }
        } else {
            panel.begin { response in
                guard response == .OK, let url = panel.url else { return }
                onPick(url)
            }
        }
    }

    // MARK: - 3. PERMISSIONS

    private var permissionsSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            permissionsCard
            // Always there: a grant changed in System Settings can read as unchanged until the
            // app restarts.
            permissionRestartLine
        }
        .id("settings.permissions")
    }

    private var permissionRestartLine: some View {
        HStack(spacing: TranscriberTheme.spacing12) {
            SettingsNote(SettingsGeneralCopy.restartExplanation)
            formButton("Restart app…") { controller.confirmPermissionRestart() }
                .fixedSize()
        }
        .padding(.horizontal, rem(SettingsFormMetrics.cardHeadingInset))
        .padding(.top, TranscriberTheme.spacing8)
    }

    private var permissionsCard: some View {
        settingsSection("Permissions") {
            permissionStatusRow(
                "Microphone",
                granted: micGranted,
                action: FeaturePermission.microphone.request,
                pane: "Privacy_Microphone"
            )
            SettingsDivider()
            permissionStatusRow(
                "Accessibility",
                granted: accessibilityGranted,
                action: FeaturePermission.accessibility.request,
                pane: "Privacy_Accessibility"
            )
            SettingsDivider()
            permissionStatusRow(
                "Input Monitoring",
                granted: inputMonitoringGranted,
                action: FeaturePermission.inputMonitoring.request,
                pane: "Privacy_ListenEvent"
            )
            SettingsDivider()
            permissionStatusRow(
                "Screen Recording",
                granted: screenRecordingGranted,
                action: FeaturePermission.screenRecording.request,
                pane: "Privacy_ScreenCapture"
            )
            if appState.config.useCoreAudioTap {
                SettingsDivider()
                permissionStatusRow(
                    "System Audio",
                    granted: systemAudioGranted,
                    action: {
                        guard !isCheckingSystemAudioPermission else { return }
                        if CoreAudioSystemRecorder.isRefused {
                            CoreAudioSystemRecorder.openSystemAudioSettings()
                            return
                        }
                        isCheckingSystemAudioPermission = true
                        Task { @MainActor in
                            defer { isCheckingSystemAudioPermission = false }
                            systemAudioGranted = await CoreAudioSystemRecorder.requestSystemAudioAccess()
                        }
                    },
                    pane: "Privacy_ScreenCapture",
                    isBusy: isCheckingSystemAudioPermission
                )
            }
            SettingsDivider()
            permissionStatusRow(
                "Calendars",
                granted: calendarPermission.granted,
                action: requestCalendarPermission,
                pane: "Privacy_Calendars",
                isBusy: calendarPermission.requesting,
                actionTitle: calendarPermission.canRequest ? "Grant" : "Open System Settings"
            )
            if let errorMessage = calendarPermission.errorMessage {
                SettingsNote(errorMessage, tone: .error)
                    .padding(.bottom, TranscriberTheme.spacing4)
            }
        }
    }

    @ViewBuilder
    private func permissionStatusRow(
        _ name: String,
        granted: Bool,
        action: @escaping () -> Void,
        pane: String,
        isBusy: Bool = false,
        actionTitle: String = "Grant"
    ) -> some View {
        // The status sits flush right as in the form, with the System Settings link always beside it.
        settingsCompactRow(name, description: SettingsGeneralCopy.permissionExplanations.first { $0.permission == name }?.usedBy) {
            HStack(spacing: TranscriberTheme.spacing8) {
                Button {
                    openPrivacyPane(pane)
                } label: {
                    TranscriberIcon(.arrowSquareOut, size: TranscriberTheme.glyphSmall)
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .frame(width: TranscriberTheme.controlHeight, height: TranscriberTheme.controlHeight)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.transcriber(.quiet))
                .help("Open in System Settings")
                .accessibilityLabel("Open \(name) in System Settings")
                permissionStatusControl(granted: granted, actionTitle: actionTitle, isBusy: isBusy, action: action)
            }
        }
    }

    /// Shared by Permissions and Calendars so the same permission reads the same way in both places.
    @ViewBuilder
    private func permissionStatusControl(
        granted: Bool,
        actionTitle: String,
        isBusy: Bool,
        action: @escaping () -> Void
    ) -> some View {
        SettingsPermissionStatus(granted: granted, actionTitle: actionTitle, isBusy: isBusy, action: action)
    }

    private func openPrivacyPane(_ pane: String) {
        if let permission = [FeaturePermission.accessibility, .inputMonitoring, .screenRecording]
            .first(where: { $0.privacyPane == pane }) {
            permission.openSettings()
            return
        }
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)") {
            NSWorkspace.shared.open(url)
        }
    }

    private func requestCalendarPermission() {
        calendarPermission.refresh()
        guard calendarPermission.canRequest else {
            CalendarIntegration.openPrivacy()
            return
        }
        Task { @MainActor in
            await calendarPermission.requestAccess()
            if calendarPermission.granted {
                refreshCalendarSources(reconcileAccess: true)
            }
        }
    }

    @ViewBuilder
    private func screenContextControl() -> some View {
        if accessibilityGranted {
            settingsControl("app_context")
        } else {
            formButton("Grant") {
                handleScreenContextToggle(true)
            }
        }
    }

    @ViewBuilder
    private func dictationOCRContextControl() -> some View {
        if !appState.config.enableScreenContext {
            settingsControl("ocr_context", showsUnavailableReason: false)
                .disabled(true)
        } else if screenRecordingGranted {
            settingsControl("ocr_context", showsUnavailableReason: false)
        } else {
            formButton("Grant") {
                FeaturePermission.screenRecording.request()
                refreshPermissionStatuses(for: .permissionRequested)
            }
        }
    }

    @discardableResult
    private func handleScreenContextToggle(_ enabled: Bool) -> Bool {
        guard enabled else {
            clearPendingScreenContextEnable()
            controller.updateConfig {
                $0.enableScreenContext = false
                $0.enableDictationOCRContext = false
            }
            return false
        }

        guard accessibilityGranted else {
            pendingScreenContextEnable = true
            pendingScreenContextRequestedAt = Date().timeIntervalSince1970
            let granted = controller.requestScreenContextEnable()
            controller.refreshInteractionPermissionSnapshot()
            if granted {
                clearPendingScreenContextEnable()
            }
            return granted
        }

        clearPendingScreenContextEnable()
        return controller.requestScreenContextEnable()
    }

    private func startPermissionMonitoring() {
        controller.beginInteractionPermissionMonitoring(clientID: permissionMonitoringClientID)
        refreshPermissionStatuses(for: .initialDisplay)
    }

    private func stopPermissionMonitoring() {
        controller.endInteractionPermissionMonitoring(clientID: permissionMonitoringClientID)
    }

    private func refreshPermissionStatuses(for reason: SettingsPermissionRefreshReason) {
        calendarPermission.refresh()
        if reason.refreshesLaunchAtLogin {
            controller.refreshLaunchAtLoginState()
        }
        controller.refreshInteractionPermissionSnapshot()
        if reason.refreshesSystemAudio {
            refreshSystemAudioPermissionIfNeeded()
        }
    }

    private func clearPendingScreenContextEnable() {
        pendingScreenContextEnable = false
        pendingScreenContextRequestedAt = 0
    }

    private func refreshSystemAudioPermissionIfNeeded() {
        guard appState.config.useCoreAudioTap, !isCheckingSystemAudioPermission else { return }
        isCheckingSystemAudioPermission = true

        Task {
            let granted = await Task.detached(priority: .utility) {
                CoreAudioSystemRecorder.checkSystemAudioPermission()
            }.value
            await MainActor.run {
                self.systemAudioGranted = granted
                self.isCheckingSystemAudioPermission = false
            }
        }
    }

    // MARK: - 4. LAYOUT PRIMITIVES

    /// The open section's name over its groups, the same name the section navigation shows.
    private func paneTitle(_ title: String) -> some View {
        SettingsPaneTitle(title: title)
            .padding(.top, TranscriberTheme.spacing16)
    }

    private func settingsSection(
        _ title: String,
        icon: NSImage? = nil,
        newFeature: NewFeature? = nil,
        showsHeading: Bool = true,
        @ViewBuilder content: () -> some View
    ) -> some View {
        SettingsGroup(title: title, icon: icon, newFeature: newFeature,
                      anchor: SettingsSearchIndex.anchor(title), showsHeading: showsHeading, content: content)
    }

    /// Menus, fields and compound controls: a bounded trailing column that stacks in narrow windows.
    private func settingsRow(
        _ label: String,
        description: String? = nil,
        descriptionTone: SettingsNote.Tone = .helper,
        availability: TranscriberSettingAvailability? = nil,
        controlWidth rowControlWidth: CGFloat? = nil,
        @ViewBuilder control: () -> some View
    ) -> some View {
        SettingsRow(label: label, description: description, descriptionTone: descriptionTone, availability: availability,
                    controlWidth: rowControlWidth ?? controlWidth, control: control)
    }

    /// Switches and small buttons: intrinsic width, so the label keeps the remaining space.
    private func settingsCompactRow(
        _ label: String,
        description: String? = nil,
        availability: TranscriberSettingAvailability? = nil,
        newFeature: NewFeature? = nil,
        @ViewBuilder control: () -> some View
    ) -> some View {
        SettingsRow(label: label, description: description, availability: availability,
                    controlWidth: nil, newFeature: newFeature, control: control)
    }

    /// The availability slots a setting definition reports for its label column.
    private func settingAvailability(_ id: String) -> TranscriberSettingAvailability? {
        TranscriberSettingControl.availability(forSettingID: id,
            definitions: presentationCatalog.definitions(for: controller),
            config: appState.config)
    }

    /// The writing model source row's label copy, with the Quill prerequisite beside the label.
    private var quillWritingModelSourceDescription: String {
        var parts = ["Shared by Quill and Computer Use writing tasks."]
        if let prerequisite = SettingsExperimentalCopy.prerequisiteReason(
            feature: "Quill", isAvailable: !quilLocalModels.isEmpty) {
            parts.append(prerequisite)
        }
        return parts.joined(separator: " ")
    }

    /// Optional setup reference, kept out of the way but available without hovering.
    private func settingsDetails(_ title: String, @ViewBuilder content: @escaping () -> some View) -> some View {
        DisclosureGroup {
            content()
                .padding(.top, TranscriberTheme.spacing4)
        } label: {
            disclosureTitle(title, font: TranscriberTheme.captionMedium())
        }
        .disclosureGroupStyle(settingsDisclosureStyle(ink: TranscriberTheme.textSecondary))
        .padding(.bottom, TranscriberTheme.spacing8)
    }

    /// The trigger of a fold on this page. It takes the row's width, so the caret stands at the
    /// right edge, and leaves its ink to the style, which brightens it under the pointer.
    private func disclosureTitle(_ title: String, font: Font) -> some View {
        HStack {
            Text(title)
                .font(font)
            Spacer(minLength: 0)
        }
    }

    private func settingsDisclosureStyle(ink: Color) -> TranscriberDisclosureStyle {
        TranscriberDisclosureStyle(metric: { rem($0) }, labelInk: ink)
    }

    // MARK: - 5. CONTROLS

    /// A menu draws its status line here, so the word and its button end on the control's right
    /// edge. A switch and a slider place their own.
    @ViewBuilder
    private func settingsControl(_ id: String, showsUnavailableReason: Bool = true,
                                 allowedChoiceIDs: Set<String>? = nil) -> some View {
        let setting = presentationCatalog.definitions(for: controller).first { $0.id == id }
        if showsUnavailableReason, let setting, setting.presentation != .discreteSlider,
           Set(setting.choices.map(\.id)) != ["on", "off"] {
            // A grant changes what is available without changing the saved config.
            let _ = appState.interactionPermissionSnapshot
            VStack(alignment: .trailing, spacing: TranscriberTheme.spacing6) {
                TranscriberSettingControl(controller: controller, id: id, allowedChoiceIDs: allowedChoiceIDs,
                                          showsUnavailableReason: false)
                if let availability = settingAvailability(id) {
                    TranscriberSettingControl.AvailabilitySlots(availability: availability)
                }
            }
        } else {
            TranscriberSettingControl(controller: controller, id: id, allowedChoiceIDs: allowedChoiceIDs,
                                      showsUnavailableReason: showsUnavailableReason)
        }
    }

    private var mutedMeetingDetectionAppsControl: some View {
        let muted = Set(appState.config.mutedMeetingDetectionAppBundleIDs)
        return DisclosureGroup {
            VStack(alignment: .leading, spacing: SettingsViewMetrics.mutedAppsSectionSpacing) {
                Text(SettingsMeetingsCopy.mutedAppsSelection(count: muted.count))
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                LazyVGrid(columns: [
                    GridItem(.flexible(), spacing: TranscriberTheme.spacing8),
                    GridItem(.flexible(), spacing: TranscriberTheme.spacing8),
                ], alignment: .leading, spacing: TranscriberTheme.spacing8) {
                    ForEach(TranscriberSettings.meetingDetectionAppOptions) { app in
                        mutedDetectionAppButton(app, isMuted: muted.contains(app.bundleID))
                    }
                }
            }
            .padding(.top, TranscriberTheme.spacing8)
        } label: {
            disclosureTitle(SettingsMeetingsCopy.mutedAppsTitle(count: muted.count), font: TranscriberTheme.body())
        }
        .disclosureGroupStyle(settingsDisclosureStyle(ink: TranscriberTheme.textPrimary))
        .padding(.leading, TranscriberTheme.spacing16)
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(TranscriberTheme.surfaceBorder)
                .frame(width: SettingsViewMetrics.disclosureRule)
        }
        .accessibilityIdentifier("settings.meetings.mutedApps")
    }

    private func mutedDetectionAppButton(_ app: MeetingDetectionAppOption, isMuted: Bool) -> some View {
        Button {
            updateMutedMeetingDetectionApp(app.bundleID, isMuted: !isMuted)
        } label: {
            HStack(spacing: TranscriberTheme.spacing8) {
                TranscriberIcon((isMuted) ? .checkSquare : .square, size: TranscriberTheme.glyphMedium, weight: (isMuted) ? .state : .line)
                    .foregroundStyle(isMuted ? TranscriberTheme.accentText : TranscriberTheme.textTertiary)
                    .frame(width: SettingsViewMetrics.mutedCheckColumn)
                TranscriberStoredIcon(symbol: app.icon, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .frame(width: SettingsViewMetrics.mutedIconColumn)
                Text(app.name)
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, TranscriberTheme.spacing8)
            .frame(height: TranscriberTheme.controlHeight)
            .overlay {
                if isMuted {
                    RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                        .strokeBorder(TranscriberTheme.accent.opacity(0.35), lineWidth: 1)
                }
            }
        }
        .buttonStyle(.transcriber(isMuted ? .tinted : .secondary, bordered: !isMuted))
        .accessibilityAddTraits(isMuted ? .isSelected : [])
    }

    private func updateMutedMeetingDetectionApp(_ bundleID: String, isMuted: Bool) {
        controller.setSettingFromUI("mute_meeting_detection_" + bundleID, value: isMuted ? "on" : "off")
    }

    // MARK: - 6. CALENDARS

    private struct CalendarToggleItem: Identifiable, Equatable {
        let id: String
        let title: String
        let colorHex: String?
        let isEnabled: Bool
    }

    private struct CalendarSourceGroup: Identifiable, Equatable {
        let id: String
        let title: String
        let subtitle: String
        let items: [CalendarToggleItem]
    }

    private var calendarSourceGroups: [CalendarSourceGroup] {
        let disabled = Set(appState.config.disabledCalendarIDs)
        var groups: [CalendarSourceGroup] = []

        let ekBySource = Dictionary(grouping: appState.availableEventKitCalendars) { $0.sourceTitle }
        for sourceTitle in ekBySource.keys.sorted() {
            let items = (ekBySource[sourceTitle] ?? [])
                .sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
                .map { cal in
                    CalendarToggleItem(
                        id: cal.id,
                        title: cal.title,
                        colorHex: cal.colorHex,
                        isEnabled: !disabled.contains(cal.id)
                    )
                }
            groups.append(CalendarSourceGroup(
                id: "ek::\(sourceTitle)",
                title: sourceTitle,
                subtitle: calendarSourceSubtitle(for: sourceTitle),
                items: items
            ))
        }

        return groups
    }

    private var calendarForms: CalendarEventForms { calendarRender?.forms ?? ownCalendarForms }

    private var calendarSourcesControl: some View {
        let sourceGroups = calendarSourceGroups
        return VStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
            calendarAccountsControl
            // macOS access and the provider accounts above are separate permissions, so a
            // denied Mac block never hides or disables the account controls.
            CalendarMacCard(granted: calendarRender?.macAccess ?? calendarPermission.granted,
                            canRequest: calendarRender == nil && calendarPermission.canRequest,
                            isRequesting: calendarPermission.requesting, errorMessage: calendarPermission.errorMessage,
                            onReview: requestCalendarPermission) {
                if sourceGroups.isEmpty {
                    SettingsNote(calendarSourcesRefresh.isLoading ? "Loading calendars…" : "No calendars on this Mac.")
                } else {
                    ForEach(sourceGroups) { group in
                        CalendarCardRule()
                        calendarSourceGroupView(group)
                    }
                }
            }
            CalendarAccountEvents(events: calendarAccountEvents) { event, editing in
                calendarForms.open(controller.makeCalendarEventEditorModel(for: event), editing: editing)
            }
        }
    }

    /// Upcoming events that a connected account can open, not the ones read from macOS.
    private var calendarAccountEvents: [UnifiedCalendarEvent] {
        let ids = Set(appState.calendarAccounts.map(\.id))
        return appState.visibleUpcomingCalendarEvents.filter { $0.accountID.map(ids.contains) ?? false }
    }

    /// One macOS source on one line with its calendars beside it, or below it when they are many.
    private func calendarSourceGroupView(_ group: CalendarSourceGroup) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: TranscriberTheme.spacing16) {
                calendarSourceTitle(group).fixedSize()
                Spacer(minLength: 0)
                ForEach(group.items) { item in calendarCheck(item).fixedSize() }
            }
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                calendarSourceTitle(group)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: SettingsViewMetrics.calendarColumn), alignment: .leading)],
                          alignment: .leading, spacing: TranscriberTheme.spacing4) {
                    ForEach(group.items) { item in calendarCheck(item) }
                }
            }
        }
    }

    private func calendarSourceTitle(_ group: CalendarSourceGroup) -> some View {
        VStack(alignment: .leading, spacing: SettingsViewMetrics.calendarSourceTitleSpacing) {
            Text(group.title)
                .font(TranscriberTheme.body())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .lineLimit(1)
            Text(group.subtitle)
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(1)
        }
    }

    private func calendarSourceSubtitle(for sourceTitle: String) -> String {
        let normalized = sourceTitle.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if normalized == "icloud" {
            return "iCloud account in macOS Calendar"
        }
        if normalized == "subscribed calendars" {
            return "Subscribed in macOS Calendar"
        }
        if normalized == "other" {
            return "System calendars from macOS"
        }
        return "Calendar account in macOS"
    }

    private func calendarCheck(_ item: CalendarToggleItem) -> some View {
        CalendarCheck(title: item.title, isOn: item.isEnabled,
                      dot: item.colorHex.map { TranscriberTheme.calendarColor(hexString: $0) } ?? TranscriberTheme.textTertiary) {
            updateDisabledCalendar(item.id, isDisabled: item.isEnabled)
        }
        .accessibilityLabel(item.title)
        .accessibilityValue(item.isEnabled ? "Included" : "Hidden")
    }

    private func refreshMeetingCalendarSourcesIfNeeded() {
        guard calendarSourcesRefresh.needsInitialRefresh else { return }
        refreshCalendarSources()
    }

    private func refreshCalendarSources(reconcileAccess: Bool = false) {
        calendarSourcesRefresh.begin()
        Task { @MainActor in
            defer { calendarSourcesRefresh.finish(completed: !Task.isCancelled) }
            if reconcileAccess {
                await controller.calendarAccessDidChange()
            } else {
                await controller.refreshAvailableEventKitCalendars()
            }
        }
    }

    private func updateDisabledCalendar(_ calendarID: String, isDisabled: Bool) {
        controller.setSettingFromUI("calendar_" + calendarID, value: isDisabled ? "off" : "on")
    }

    @ViewBuilder
    private var autoExportFolderPicker: some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            HStack(spacing: TranscriberTheme.spacing8) {
                TranscriberIcon(.folderSimple, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textTertiary)

                if appState.config.autoExportMarkdownFolderPath.isEmpty {
                    Text("Choose a folder…")
                        .font(TranscriberTheme.callout())
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .lineLimit(1)
                } else {
                    Text(appState.config.autoExportMarkdownFolderPath)
                        .font(TranscriberTheme.callout())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, SettingsViewMetrics.pathFieldHorizontalInset)
            .frame(height: TranscriberTheme.controlHeight)
            .background(TranscriberTheme.surfacePrimary)
            .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
            .overlay(
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                    .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1)
            )
            .help(appState.config.autoExportMarkdownFolderPath.isEmpty ? "No destination folder selected" : appState.config.autoExportMarkdownFolderPath)

            if !appState.config.autoExportMarkdownFolderPath.isEmpty {
                Button {
                    controller.updateConfig { $0.autoExportMarkdownFolderPath = "" }
                } label: {
                    TranscriberIcon(.x, size: TranscriberTheme.glyphSmall)
                        .frame(width: TranscriberTheme.controlHeight, height: TranscriberTheme.controlHeight)
                }
                .buttonStyle(.transcriber(.secondary))
                .accessibilityLabel("Clear destination folder")
                .help("Clear destination folder")
            }

            Button {
                pickAutoExportFolder()
            } label: {
                TranscriberIcon(.folderSimplePlus, size: TranscriberTheme.glyphSmall)
                    .frame(width: TranscriberTheme.controlHeight, height: TranscriberTheme.controlHeight)
            }
            .buttonStyle(.transcriber(.secondary))
            .accessibilityLabel("Choose destination folder")
            .help("Choose destination folder")
        }
    }

    @ViewBuilder
    private var meetingHookPathPicker: some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            HStack(spacing: TranscriberTheme.spacing8) {
                TranscriberIcon(.fileText, size: TranscriberTheme.glyphSmall, badge: .gear)
                    .foregroundStyle(TranscriberTheme.textTertiary)

                if appState.config.meetingHookPath.isEmpty {
                    Text("Choose a script…")
                        .font(TranscriberTheme.callout())
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .lineLimit(1)
                } else {
                    Text(appState.config.meetingHookPath)
                        .font(TranscriberTheme.callout())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, SettingsViewMetrics.pathFieldHorizontalInset)
            .frame(height: TranscriberTheme.controlHeight)
            .background(TranscriberTheme.surfacePrimary)
            .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
            .overlay(
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                    .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1)
            )
            .frame(maxWidth: .infinity)
            .help(appState.config.meetingHookPath.isEmpty ? "No hook script selected" : appState.config.meetingHookPath)

            if !appState.config.meetingHookPath.isEmpty {
                Button {
                    controller.updateConfig { $0.meetingHookPath = "" }
                } label: {
                    TranscriberIcon(.x, size: TranscriberTheme.glyphSmall)
                        .frame(width: TranscriberTheme.controlHeight, height: TranscriberTheme.controlHeight)
                }
                .buttonStyle(.transcriber(.secondary))
                .accessibilityLabel("Clear hook script")
                .help("Clear hook script")
            }

            Button {
                pickMeetingHookFile()
            } label: {
                TranscriberIcon(.folderSimple, size: TranscriberTheme.glyphSmall)
                    .frame(width: TranscriberTheme.controlHeight, height: TranscriberTheme.controlHeight)
            }
            .buttonStyle(.transcriber(.secondary))
            .accessibilityLabel("Choose hook script")
            .help("Choose hook script")
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
    }

    private var meetingHookTimeoutControl: some View {
        integerInput(
            label: "Meeting hook timeout",
            value: Binding(
                get: { max(appState.config.meetingHookTimeoutSeconds, 1) },
                set: { newValue in
                    controller.updateConfig { $0.meetingHookTimeoutSeconds = max(newValue, 1) }
                }
            ),
            range: 1...600,
            unit: { $0 == 1 ? "second" : "seconds" }
        )
    }

    private func integerInput(
        label: String,
        value: Binding<Int>,
        range: ClosedRange<Int>,
        step: Int = 1,
        unit: @escaping (Int) -> String
    ) -> some View {
        let clampedValue = min(max(value.wrappedValue, range.lowerBound), range.upperBound)
        let clampedBinding = Binding(
            get: { min(max(value.wrappedValue, range.lowerBound), range.upperBound) },
            set: { value.wrappedValue = min(max($0, range.lowerBound), range.upperBound) }
        )

        return HStack(spacing: TranscriberTheme.spacing8) {
            TextField("", value: clampedBinding, format: .number)
                .textFieldStyle(.plain)
                .focused($focusedIntegerLabel, equals: label)
                .transcriberField(nil, value: clampedValue.formatted(.number), isFocused: focusedIntegerLabel == label,
                             trailingAligned: true, font: TranscriberTheme.body().monospacedDigit(), accessibilityLabel: label)
                .multilineTextAlignment(.trailing)
                .frame(width: SettingsViewMetrics.integerFieldWidth)

            Text(unit(clampedValue))
                .font(TranscriberTheme.callout())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .frame(width: SettingsViewMetrics.integerUnitWidth, alignment: .leading)

            // The native stepper keeps its size at every zoom, so two buttons of the design
            // system step the value and repeat while held.
            HStack(spacing: TranscriberTheme.spacing4) {
                stepButton(.minusCircle, label: "Decrease \(label)", enabled: clampedValue > range.lowerBound) {
                    clampedBinding.wrappedValue = clampedValue - step
                }
                stepButton(.plusCircle, label: "Increase \(label)", enabled: clampedValue < range.upperBound) {
                    clampedBinding.wrappedValue = clampedValue + step
                }
            }
            .buttonRepeatBehavior(.enabled)
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
    }

    private func stepButton(_ glyph: TranscriberPhosphorName, label: String, enabled: Bool,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            TranscriberIcon(glyph, size: TranscriberTheme.glyphMedium)
        }
        .buttonStyle(.transcriberIcon(size: .regular, tone: .secondary))
        .disabled(!enabled)
        .accessibilityLabel(label)
        .help(label)
    }

    @ViewBuilder
    private func settingsModelTextField(
        currentModel: String,
        placeholder: String,
        onBeginEditing: (() -> Void)? = nil,
        onChange: @escaping (String) -> Void
    ) -> some View {
        SettingsModelTextField(
            text: currentModel,
            placeholder: placeholder,
            onBeginEditing: onBeginEditing,
            onChange: onChange
        )
    }

    @ViewBuilder
    private func keyStatusRow(key: String) -> some View {
        HStack(spacing: TranscriberTheme.spacing6) {
            Spacer()
            Circle()
                .fill(key.isEmpty ? TranscriberTheme.textTertiary : TranscriberTheme.success)
                .frame(width: SettingsViewMetrics.statusDot, height: SettingsViewMetrics.statusDot)
            Text(key.isEmpty ? "No API key configured" : "Key configured")
                .font(TranscriberTheme.captionMedium())
                .foregroundStyle(key.isEmpty ? TranscriberTheme.textSecondary : TranscriberTheme.successText)
        }
        .frame(minHeight: SettingsViewMetrics.keyStatusHeight)
    }

    /// The one button of the form: 28 points high, 12 point medium, at its own width.
    private func formButton(_ title: String, role: ButtonRole? = nil, action: @escaping () -> Void) -> some View {
        Button(action: action) { TranscriberButtonLabel(title) }
            .buttonStyle(.transcriber(role == .destructive ? .destructive : .secondary, size: .regular))
            .fixedSize()
    }

}

// MARK: - 7. PASTABLE SECURE FIELD (NSViewRepresentable)

/// The rect a pasted field draws one line of text in. It keeps the leading edge and width the
/// system cell gives it and takes the height of one line of the field font, centred in the drawn
/// bounds. The face around the field already pads its sides, so the cell adds no leading room of
/// its own and the value starts where a select field beside it starts. The font already carries
/// the zoom, so its line height is taken as drawn and is not scaled again.
enum CentredFieldCellRect {
    static func centred(_ rect: NSRect, in bounds: NSRect, font: NSFont?) -> NSRect {
        let lineHeight = font.map { ceil($0.ascender - $0.descender + $0.leading) } ?? rect.height
        let height = min(rect.height, lineHeight)
        return NSRect(x: rect.minX, y: bounds.midY - height / 2, width: rect.width, height: height)
    }
}

/// The cell of a secure field. Its text rect, drawing rect and the rects AppKit derives from
/// them for editing and selection all stand centred in the field, so the value, its prompt and
/// the secure dots sit on the middle of the face and the caret sits on the text while editing.
final class VerticallyCentredSecureTextFieldCell: NSSecureTextFieldCell {
    override func titleRect(forBounds rect: NSRect) -> NSRect {
        CentredFieldCellRect.centred(super.titleRect(forBounds: rect), in: rect, font: font)
    }

    override func drawingRect(forBounds rect: NSRect) -> NSRect {
        guard !isBezeled, !drawsBackground else { return super.drawingRect(forBounds: rect) }
        return CentredFieldCellRect.centred(super.drawingRect(forBounds: rect), in: rect, font: font)
    }
}

/// NSSecureTextField subclass that handles Cmd+V/C/X/A without needing a standard Edit menu.
/// Required because the app runs as .accessory (no menu bar), so key equivalents
/// don't route to text fields by default.
class EditableNSSecureTextField: NSSecureTextField {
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

/// Lets a button beside a field end its edit, which a click on a button does not do by itself.
final class SecureFieldHandle {
    fileprivate weak var field: NSTextField?

    @MainActor func endEditing() {
        guard let field, field.currentEditor() != nil else { return }
        field.window?.makeFirstResponder(nil)
    }
}

private extension NSTextField {
    /// The hint in the resting ink of the design system. The system's own placeholder ink reads as
    /// typed text on the dark field.
    func setPlaceholder(_ text: String) {
        var attributes: [NSAttributedString.Key: Any] = [.foregroundColor: NSColor(TranscriberTheme.textPlaceholder)]
        if let font { attributes[.font] = font }
        placeholderAttributedString = NSAttributedString(string: text, attributes: attributes)
    }
}

/// A text field that supports Cmd+V paste and masks the value when not focused.
struct PastableSecureField: NSViewRepresentable {
    let text: String
    let placeholder: String
    var commitsOnEndEditing = false
    let onChange: (String) -> Void
    /// False where the host draws the field's box, so the two never stack.
    var drawsBezel = true
    /// Hears every keystroke of a field that commits later, so a button beside it can be live.
    var onDraft: ((String) -> Void)? = nil
    /// What Return does while the field holds text. Without it Return ends the edit.
    var onSubmit: (() -> Void)? = nil
    var handle: SecureFieldHandle? = nil
    // A stored property, read when the parent builds this value, so Observation tracks the zoom there.
    var zoom: CGFloat = TranscriberTheme.zoom.factor

    func makeNSView(context: Context) -> EditableNSSecureTextField {
        let field = EditableNSSecureTextField()
        field.cell = VerticallyCentredSecureTextFieldCell(textCell: "")
        field.font = AppFonts.font(size: TranscriberTheme.textSize(13, factor: zoom))
        field.setPlaceholder(placeholder)
        context.coordinator.appliedZoom = zoom
        field.isBordered = drawsBezel
        field.isBezeled = drawsBezel
        field.drawsBackground = drawsBezel
        if drawsBezel { field.bezelStyle = .roundedBezel }
        field.delegate = context.coordinator
        field.stringValue = text
        context.coordinator.onDraft = onDraft
        context.coordinator.onSubmit = onSubmit
        handle?.field = field
        return field
    }

    func updateNSView(_ nsView: EditableNSSecureTextField, context: Context) {
        if context.coordinator.appliedZoom != zoom {
            nsView.font = AppFonts.font(size: TranscriberTheme.textSize(13, factor: zoom))
            nsView.setPlaceholder(placeholder)
            context.coordinator.appliedZoom = zoom
        }
        context.coordinator.onChange = onChange
        context.coordinator.onDraft = onDraft
        context.coordinator.onSubmit = onSubmit
        handle?.field = nsView
        context.coordinator.synchronize(nsView, text: text)
    }

    /// The field takes exactly its cell height, so the chrome centres the cell in the face
    /// instead of centring a taller box whose text stands near its top.
    func sizeThatFits(_ proposal: ProposedViewSize, nsView: EditableNSSecureTextField, context: Context) -> CGSize? {
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? nsView.fittingSize.width
        return CGSize(width: width, height: ceil(nsView.cell?.cellSize.height ?? nsView.fittingSize.height))
    }

    func makeCoordinator() -> PastableTextField.Coordinator {
        PastableTextField.Coordinator(text: text, commitsOnEndEditing: commitsOnEndEditing, showsFullValueOnHover: false,
                                     onBeginEditing: nil, onChange: onChange)
    }

    static func dismantleNSView(_ nsView: EditableNSSecureTextField, coordinator: PastableTextField.Coordinator) {
        coordinator.finishEditing(nsView, deferCommit: true)
        nsView.delegate = nil
    }
}

/// Model IDs stay local to the field editor until Return or focus loss.
struct SettingsModelTextField: View {
    let text: String
    let placeholder: String
    var onBeginEditing: (() -> Void)? = nil
    let onChange: (String) -> Void

    var body: some View {
        PastableTextField(
            text: text,
            placeholder: placeholder,
            onBeginEditing: onBeginEditing,
            commitsOnEndEditing: true,
            showsFullValueOnHover: true,
            onChange: { onChange($0.trimmingCharacters(in: .whitespacesAndNewlines)) },
            drawsBezel: false
        )
        .settingsFieldChrome()
    }
}

/// Plain text field with the same accessory-app edit shortcuts as secure fields.
struct PastableTextField: NSViewRepresentable {
    let text: String
    let placeholder: String
    let onBeginEditing: (() -> Void)?
    let commitsOnEndEditing: Bool
    let showsFullValueOnHover: Bool
    let onChange: (String) -> Void
    /// False where the host draws the field's box, so the two never stack.
    let drawsBezel: Bool
    // A stored property, read when the parent builds this value, so Observation tracks the zoom there.
    var zoom: CGFloat = TranscriberTheme.zoom.factor

    init(
        text: String,
        placeholder: String,
        onBeginEditing: (() -> Void)? = nil,
        commitsOnEndEditing: Bool = false,
        showsFullValueOnHover: Bool = false,
        onChange: @escaping (String) -> Void,
        drawsBezel: Bool = true
    ) {
        self.drawsBezel = drawsBezel
        self.text = text
        self.placeholder = placeholder
        self.onBeginEditing = onBeginEditing
        self.commitsOnEndEditing = commitsOnEndEditing
        self.showsFullValueOnHover = showsFullValueOnHover
        self.onChange = onChange
    }

    func makeNSView(context: Context) -> EditableNSTextField {
        let field = EditableNSTextField()
        field.cell = VerticallyCentredTextFieldCell(textCell: "")
        field.font = AppFonts.font(size: TranscriberTheme.textSize(13, factor: zoom))
        field.setPlaceholder(placeholder)
        context.coordinator.appliedZoom = zoom
        field.isBordered = drawsBezel
        field.isBezeled = drawsBezel
        field.drawsBackground = drawsBezel
        if drawsBezel { field.bezelStyle = .roundedBezel }
        field.delegate = context.coordinator
        field.stringValue = text
        if commitsOnEndEditing {
            field.cell?.usesSingleLineMode = true
            field.cell?.lineBreakMode = .byTruncatingMiddle
            if showsFullValueOnHover { field.toolTip = text.isEmpty ? nil : text }
        }
        return field
    }

    func updateNSView(_ nsView: EditableNSTextField, context: Context) {
        if context.coordinator.appliedZoom != zoom {
            nsView.font = AppFonts.font(size: TranscriberTheme.textSize(13, factor: zoom))
            nsView.setPlaceholder(placeholder)
            context.coordinator.appliedZoom = zoom
        }
        context.coordinator.onBeginEditing = onBeginEditing
        context.coordinator.onChange = onChange
        context.coordinator.synchronize(nsView, text: text)
    }

    /// The field takes exactly its cell height, so the chrome centres the cell in the face
    /// instead of centring a taller box whose text stands near its top.
    func sizeThatFits(_ proposal: ProposedViewSize, nsView: EditableNSTextField, context: Context) -> CGSize? {
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? nsView.fittingSize.width
        return CGSize(width: width, height: ceil(nsView.cell?.cellSize.height ?? nsView.fittingSize.height))
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(text: text, commitsOnEndEditing: commitsOnEndEditing, showsFullValueOnHover: showsFullValueOnHover,
                    onBeginEditing: onBeginEditing, onChange: onChange)
    }

    static func dismantleNSView(_ nsView: EditableNSTextField, coordinator: Coordinator) {
        // AppKit does not guarantee an end-edit notification during removal.
        // Save outside SwiftUI's teardown transaction to avoid publishing into it.
        coordinator.finishEditing(nsView, deferCommit: true)
        nsView.delegate = nil
    }

    class Coordinator: NSObject, NSTextFieldDelegate {
        var onBeginEditing: (() -> Void)?
        var onChange: (String) -> Void
        var onDraft: ((String) -> Void)?
        var onSubmit: (() -> Void)?
        /// The zoom factor the field's font was last sized for; restyle only when it changes.
        var appliedZoom: CGFloat = 1
        private let commitsOnEndEditing: Bool
        private let showsFullValueOnHover: Bool
        private var configuredText: String
        private var editingStartText: String?
        private var draftText: String?
        private var isEditing = false
        private weak var editingField: NSTextField?

        init(text: String, commitsOnEndEditing: Bool, showsFullValueOnHover: Bool,
             onBeginEditing: (() -> Void)?, onChange: @escaping (String) -> Void) {
            self.configuredText = text
            self.commitsOnEndEditing = commitsOnEndEditing
            self.showsFullValueOnHover = showsFullValueOnHover
            self.onBeginEditing = onBeginEditing
            self.onChange = onChange
        }

        func controlTextDidBeginEditing(_ obj: Notification) {
            isEditing = true
            editingStartText = configuredText
            if let field = obj.object as? NSTextField {
                draftText = field.stringValue
                editingField = field
                if commitsOnEndEditing, let window = field.window {
                    NotificationCenter.default.addObserver(
                        self, selector: #selector(windowWillClose(_:)),
                        name: NSWindow.willCloseNotification, object: window
                    )
                    // A quit closes no window first, so a pasted key is saved on the way out.
                    NotificationCenter.default.addObserver(
                        self, selector: #selector(windowWillClose(_:)),
                        name: NSApplication.willTerminateNotification, object: nil
                    )
                }
            }
            onBeginEditing?()
        }

        func controlTextDidChange(_ obj: Notification) {
            guard let field = obj.object as? NSTextField else { return }
            if commitsOnEndEditing {
                draftText = field.stringValue
                if showsFullValueOnHover { field.toolTip = field.stringValue.isEmpty ? nil : field.stringValue }
                onDraft?(field.stringValue)
                return
            }
            onChange(field.stringValue)
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
            guard commandSelector == #selector(NSResponder.insertNewline(_:)), let onSubmit,
                  !textView.string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
            onSubmit()
            return true
        }

        func controlTextDidEndEditing(_ obj: Notification) {
            guard let field = obj.object as? NSTextField else { return }
            finishEditing(field)
        }

        @objc private func windowWillClose(_ notification: Notification) {
            guard let field = editingField else { return }
            finishEditing(field)
        }

        func finishEditing(_ field: NSTextField, deferCommit: Bool = false) {
            guard isEditing else { return }
            isEditing = false
            NotificationCenter.default.removeObserver(self, name: NSWindow.willCloseNotification, object: nil)
            NotificationCenter.default.removeObserver(self, name: NSApplication.willTerminateNotification, object: nil)
            editingField = nil
            let value = draftText ?? field.stringValue
            let changed = value != editingStartText
            editingStartText = nil
            draftText = nil
            guard commitsOnEndEditing else { return }
            if changed {
                configuredText = value
                let commit = onChange
                if deferCommit {
                    DispatchQueue.main.async { commit(value) }
                } else {
                    commit(value)
                }
            } else {
                // An external update may have arrived during an unchanged edit.
                field.stringValue = configuredText
            }
            if showsFullValueOnHover { field.toolTip = field.stringValue.isEmpty ? nil : field.stringValue }
        }

        func synchronize(_ field: NSTextField, text: String) {
            configuredText = text
            // SwiftUI can refresh from unrelated state while the user types.
            // Replacing stringValue here resets the live field editor/caret.
            guard !isEditing, field.currentEditor() == nil else { return }
            if field.stringValue != text { field.stringValue = text }
            if showsFullValueOnHover { field.toolTip = text.isEmpty ? nil : text }
        }
    }
}

private extension NSColor {
    func toHexString() -> String? {
        guard let rgb = usingColorSpace(.sRGB) else { return nil }
        let r = Int((rgb.redComponent   * 255).rounded())
        let g = Int((rgb.greenComponent * 255).rounded())
        let b = Int((rgb.blueComponent  * 255).rounded())
        return String(format: "%02x%02x%02x", r, g, b)
    }
}

// MARK: - SETTINGS VIEW METRICS
/// Unzoomed point sizes and local lengths for the settings controls, previews and field insets.
/// The theme applies the window zoom when it builds a font or reads a length.
private enum SettingsViewMetrics {
    static let codeSampleSize: CGFloat = 12

    static var linkedDeviceLineSpacing: CGFloat { rem(1) }
    static var promptPreviewInset: CGFloat { rem(10) }
    static var headerListVerticalInset: CGFloat { rem(2) }
    static var keycapGroupSpacing: CGFloat { rem(3) }
    static var keycapCorner: CGFloat { rem(5) }
    static var emptyStateTextSpacing: CGFloat { rem(2) }
    static var quietAppChipLeadingInset: CGFloat { rem(10) }
    static var recommendedAppButtonSpacing: CGFloat { rem(5) }
    static var addAppTriggerHorizontalInset: CGFloat { rem(10) }
    static var menuBarIconCorner: CGFloat { rem(5) }
    static var accountControlSpacing: CGFloat { rem(5) }
    static var signInButtonSpacing: CGFloat { rem(5) }
    static var signedInRowSpacing: CGFloat { rem(10) }
    static var buttonHorizontalInset: CGFloat { rem(10) }
    static var mutedAppsSectionSpacing: CGFloat { rem(10) }
    static var calendarSourceTitleSpacing: CGFloat { rem(2) }
    static var pathFieldHorizontalInset: CGFloat { rem(10) }
    static var linkedDeviceTile: CGFloat { rem(30) }
    static var statusDot: CGFloat { rem(6) }
    static var keycapSide: CGFloat { rem(20) }
    static var quietAppColumn: CGFloat { rem(168) }
    static var disclosureRule: CGFloat { rem(2) }
    static var mutedCheckColumn: CGFloat { rem(16) }
    static var mutedIconColumn: CGFloat { rem(14) }
    static var calendarColumn: CGFloat { rem(160) }
    static var integerFieldWidth: CGFloat { rem(72) }
    static var integerUnitWidth: CGFloat { rem(58) }
    static var keyStatusHeight: CGFloat { rem(20) }
}

private extension SettingsView {
    @ViewBuilder
    var calendarAccountsControl: some View {
        CalendarAccountsControl(
            accounts: appState.calendarAccounts,
            consent: appState.calendarAccountWriteConsent,
            microsoftConfigured: appState.microsoftCalendarConfigured,
            microsoftClientID: appState.microsoftCalendarClientID,
            onSetEnabled: { account, enabled in controller.setCalendarAccountEnabled(account.id, enabled) },
            onSetWriteConsent: { account, granted in controller.setCalendarAccountWriteConsent(account.id, granted) },
            onSetMicrosoftClientID: { controller.setMicrosoftCalendarClientID($0) },
            onConnectGoogle: { Task { await controller.connectGoogleCalendarAccount() } },
            onConnectMicrosoft: { Task { await controller.connectMicrosoftCalendarAccount() } },
            refreshing: appState.calendarProviderRequests > 0,
            setupExpanded: calendarRender?.setupExpanded ?? false,
            pendingConsent: calendarRender?.pendingConsent
        )
    }
}

// MARK: - 9. WIDGETS OVERHANG

/// The name of the form area the Widgets editor measures itself against.
private enum SettingsFormArea {
    static let name = "settings.formArea"
}

/// The Widgets editor alone grows past the form's column into the room the page leaves on its
/// right. It measures the form area and the overhang here, so a width step lays the editor out
/// again without describing the Appearance pane.
private struct SettingsWidgetsOverhang<Content: View>: View {
    @Environment(\.transcriberPageWidth) private var pageWidth
    @Environment(\.settingsTrailingRoom) private var trailingRoom
    /// The width the form is centred in, which places the editor.
    @State private var areaWidth: CGFloat = 0
    @ViewBuilder let content: Content

    var body: some View {
        let overhang = SettingsPageMetrics.widgetsOverhang(
            area: areaWidth, room: trailingRoom,
            gutter: TranscriberFluidLength.pageGutter.points(width: pageWidth),
            factor: TranscriberTheme.zoom.factor)
        content
            .padding(.leading, -overhang.leading)
            .padding(.trailing, -overhang.trailing)
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.bounds(of: .named(SettingsFormArea.name))?.width ?? 0
            } action: { width in
                if areaWidth != width { areaWidth = width }
            }
    }
}

// MARK: - 10. SETTINGS PANE SHELL

/// The typeahead state the Experimental pane reads, kept apart from the shared observable object
/// so the shell compares its value.
private enum SettingsCotypistState: Equatable {
    case off
    case on
    case addingInputSource
}

/// The typeahead model state the Cotypist rows draw, as a value the shell compares.
private enum SettingsCotypistModelState: Equatable {
    case ready
    case missing
    case unavailable
    case downloading(Double)
    case failed(String)
}

/// What the Calendars setting reads from the render fixture, compared by value so a change of
/// the fixture describes the Meetings pane again.
private struct SettingsCalendarRenderInputs: Equatable {
    let macAccess: Bool
    let setupExpanded: Bool
    let pendingConsent: CalendarAccount?
    let forms: ObjectIdentifier
    let jumpSection: String?
}

/// What the Widgets editor reads from the render fixture, compared by value so a change of the
/// fixture describes the Appearance pane again.
private struct SettingsWidgetsEditorRenderInputs: Equatable {
    let startsMoving: Bool
    let loading: Bool
    let initialHover: Int?
    let initialConflict: String?
    let initialVisit: Int?
    let refusedColumns: Int?
    let refusedRows: Int?
    let selected: Int?
    let screen: String?
    let now: Date?
    let usesSamples: Bool
    let calendarAllowed: Bool?
}

/// The calendar source refresh progress the Meetings pane draws, as a value the shell compares.
private struct SettingsCalendarSourcesRefreshInputs: Equatable {
    let pendingCount: Int
    let hasLoaded: Bool
}

/// Everything the open pane reads from the page's own value. A width step of the page moves only
/// the gutters, the trailing room and the frame around the pane, none of them here, so the pane
/// is not described again. A section change, a stacked control column, a disclosure, a question
/// the page keeps in its own state or a fixture change is an input, and there the pane follows.
/// What the pane reads from an observable object stays out and reaches the shell directly.
private struct SettingsPaneInputs: Equatable {
    let selectedPane: SettingsPane
    let controlWidth: CGFloat
    let stacksSettingsControls: Bool
    let chatGPTSignInError: String?
    let focusedIntegerLabel: String?
    let isSigningInChatGPT: Bool
    let claudeCodeAuthStatus: ClaudeCodeAuthenticationStatus?
    let claudeCodeSignInError: String?
    let isShowingInvalidClaudeCodeExecutableAlert: Bool
    let isWaitingForClaudeCodeSignIn: Bool
    let isShowingClaudeCodeAdvanced: Bool
    let isShowingSummaryOutputAdvanced: Bool
    let ownCalendarForms: ObjectIdentifier
    let calendarRender: SettingsCalendarRenderInputs?
    let isShowingMeetingsJump: Bool
    let meetingsJumpRender: String?
    let keyOwner: SettingsKeyOwner
    let widgetsEditorRender: SettingsWidgetsEditorRenderInputs?
    let meetingsJumpIndex: Int
    let meetingsJumpCurrent: String?
    let meetingsJumpTriggerFocused: Bool
    let isPreviewingClip: Bool
    let systemAudioGranted: Bool
    let isCheckingSystemAudioPermission: Bool
    let calendarPermission: ObjectIdentifier
    let calendarSourcesRefresh: SettingsCalendarSourcesRefreshInputs
    let openAITestState: SettingsView.OpenAIConnectionTestState
    let presentationCatalog: ObjectIdentifier
    let anthropicWorkspaceIDDescription: String
    let cotypistState: SettingsCotypistState
    let cotypistModelState: SettingsCotypistModelState
    let cotypistSuggestsRelogin: Bool

    static func == (left: Self, right: Self) -> Bool {
        left.selectedPane.rawValue == right.selectedPane.rawValue
            && left.controlWidth == right.controlWidth
            && left.stacksSettingsControls == right.stacksSettingsControls
            && left.chatGPTSignInError == right.chatGPTSignInError
            && left.focusedIntegerLabel == right.focusedIntegerLabel
            && left.isSigningInChatGPT == right.isSigningInChatGPT
            && left.claudeCodeAuthStatus == right.claudeCodeAuthStatus
            && left.claudeCodeSignInError == right.claudeCodeSignInError
            && left.isShowingInvalidClaudeCodeExecutableAlert == right.isShowingInvalidClaudeCodeExecutableAlert
            && left.isWaitingForClaudeCodeSignIn == right.isWaitingForClaudeCodeSignIn
            && left.isShowingClaudeCodeAdvanced == right.isShowingClaudeCodeAdvanced
            && left.isShowingSummaryOutputAdvanced == right.isShowingSummaryOutputAdvanced
            && left.ownCalendarForms == right.ownCalendarForms
            && left.calendarRender == right.calendarRender
            && left.isShowingMeetingsJump == right.isShowingMeetingsJump
            && left.meetingsJumpRender == right.meetingsJumpRender
            && left.keyOwner == right.keyOwner
            && left.widgetsEditorRender == right.widgetsEditorRender
            && left.meetingsJumpIndex == right.meetingsJumpIndex
            && left.meetingsJumpCurrent == right.meetingsJumpCurrent
            && left.meetingsJumpTriggerFocused == right.meetingsJumpTriggerFocused
            && left.isPreviewingClip == right.isPreviewingClip
            && left.systemAudioGranted == right.systemAudioGranted
            && left.isCheckingSystemAudioPermission == right.isCheckingSystemAudioPermission
            && left.calendarPermission == right.calendarPermission
            && left.calendarSourcesRefresh == right.calendarSourcesRefresh
            && left.openAITestState == right.openAITestState
            && left.presentationCatalog == right.presentationCatalog
            && left.anthropicWorkspaceIDDescription == right.anthropicWorkspaceIDDescription
            && left.cotypistState == right.cotypistState
            && left.cotypistModelState == right.cotypistModelState
            && left.cotypistSuggestsRelogin == right.cotypistSuggestsRelogin
    }
}

/// The open pane of the Settings page, described again only when an input changes. A step of a
/// resize moves the gutters, the trailing room and the frame around the pane and mostly none of
/// the inputs, so the pane takes its new size in layout and none of its rows is built again. The
/// closure runs in this shell's own body, which is how it reads the pane's observable sources
/// live and is not called at all while the inputs stand.
private struct SettingsPaneShell<Content: View>: View, Equatable {
    let inputs: SettingsPaneInputs
    let counterScope: String
    @ViewBuilder let content: (SettingsPaneInputs) -> Content

    nonisolated static func == (left: Self, right: Self) -> Bool {
        left.inputs == right.inputs
    }

    var body: some View {
        let _ = PerformanceCounters.count(.settingsPaneRuns, scope: counterScope)
        content(inputs)
    }
}

extension PerformanceCounters.Name {
    /// The open pane of the Settings page was described again.
    static let settingsPaneRuns = PerformanceCounters.Name(rawValue: "settingsPaneRuns")
}
