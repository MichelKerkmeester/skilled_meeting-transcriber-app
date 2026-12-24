// ───────────────────────────────────────────────────────────────
// MODULE: Status Bar Controller
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import QuartzCore
import Foundation
import TranscriberCore

// MARK: - 2. CALENDAR MENU MEETING PAYLOAD
final class CalendarMenuMeetingPayload: NSObject {
    let event: UnifiedCalendarEvent
    let title: String
    let calendarOccurrence: CalendarOccurrenceReference
    let endDate: Date
    let autoStopSource: MeetingAutoStopSource?

    init(event: UnifiedCalendarEvent) {
        self.event = event
        self.title = event.title
        self.calendarOccurrence = event.resolvedCalendarOccurrence
        self.endDate = event.endDate
        self.autoStopSource = event.meetingURL.flatMap { MeetingAutoStopSource(meetingURL: $0) }
    }
}

// MARK: - 3. CLEANUP MENU SELECTION
/// Stable setting IDs are revalidated by the shared settings executor on selection.
final class CleanupMenuSelection: NSObject {
    let setting: String
    let value: String
    let backend: TranscriptCleanupBackendOption?

    init(setting: String, value: String, backend: TranscriptCleanupBackendOption? = nil) {
        self.setting = setting
        self.value = value
        self.backend = backend
    }
}

// MARK: - 4. STATUS BAR CONTROLLER
@MainActor
final class StatusBarController: NSObject {
    private let controller: TranscriberController
    private let runtime: RuntimePaths
    private let statusItem: NSStatusItem
    private var countdownOverride: String?
    private var panelRequestID: UUID?

    init(controller: TranscriberController, runtime: RuntimePaths) {
        self.controller = controller
        self.runtime = runtime
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()
        build()
    }

    func setStatus(_ text: String) {}

    /// Opening the panel builds its rows from scratch, so they are built here only for a panel
    /// that is open now. Building them reads the library and looks through the model folders.
    func refresh() {
        if isStatusPanelOpen { TranscriberMenuPanelHost.shared.replaceRootSections(makeRootSections()) }
        updateMenuBarTitle()
    }

    func setCountdownOverride(_ text: String?) {
        countdownOverride = text
        updateMenuBarTitle()
    }

    func refreshIcon() {
        statusItem.button?.image = MenuBarIconRenderer.make(choice: controller.config.menuBarIcon)
        updateMenuBarTitle()
    }

    func updateMenuBarTitle() {
        let detail: String?
        if let countdownOverride {
            detail = countdownOverride
        } else if controller.config.showNextMeetingInMenuBar {
            let now = Date()
            let endOfToday = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: now)) ?? now
            let nextEvent = controller.appState.visibleUpcomingCalendarEvents
                .filter { $0.startDate > now && $0.startDate < endOfToday }
                .sorted { $0.startDate < $1.startDate }
                .first

            if let event = nextEvent {
                let minutesUntil = Int(ceil(event.startDate.timeIntervalSince(now) / 60))
                let truncatedTitle = event.title.count > 20
                    ? String(event.title.prefix(18)) + "…"
                    : event.title
                detail = minutesUntil <= 60
                    ? "\(truncatedTitle) · \(formatTimeUntil(minutesUntil))"
                    : truncatedTitle
            } else {
                detail = nil
            }
        } else {
            detail = nil
        }
        statusItem.button?.attributedTitle = MenuBarIconRenderer.statusTitle(
            hotkey: controller.config.dictationHotkey,
            showsHotkey: controller.config.showHotkeyInMenuBar,
            detail: detail
        )
    }

    private func build() {
        if let button = statusItem.button {
            button.image = MenuBarIconRenderer.make(choice: controller.config.menuBarIcon)
            button.imageScaling = .scaleProportionallyDown
            button.toolTip = AppIdentity.displayName
            button.target = self
            button.action = #selector(toggleStatusPanel(_:))
            button.sendAction(on: [.leftMouseDown])
        }
        updateMenuBarTitle()
    }

    // MARK: - 5. STATUS PANEL
    @objc private func toggleStatusPanel(_ sender: Any?) {
        if isStatusPanelOpen {
            TranscriberMenuPanelHost.shared.close(notify: true)
            return
        }
        openStatusPanel()
    }

    private func openStatusPanel() {
        guard let button = statusItem.button, let window = button.window else { return }
        let sections = makeRootSections()
        let buttonRect = window.convertToScreen(button.convert(button.bounds, to: nil))
        let anchorRect = CGRect(x: buttonRect.minX, y: window.frame.minY, width: buttonRect.width, height: buttonRect.height)
        var request = TranscriberMenuPanelRequest(title: AppIdentity.displayName, sections: sections, variant: .list,
                                             keepsSectionTitles: true)
        request.onClose = { [weak self] in self?.statusPanelDidClose() }
        panelRequestID = request.id
        button.highlight(true)
        TranscriberMenuPanelHost.shared.present(request, anchor: .statusButton(button: anchorRect), parent: nil)
    }

    private func statusPanelDidClose() {
        panelRequestID = nil
        statusItem.button?.highlight(false)
    }

    /// Whether the status panel is the open Menu panel.
    private var isStatusPanelOpen: Bool {
        guard let id = panelRequestID else { return false }
        return TranscriberMenuPanelHost.shared.isOpen && TranscriberMenuPanelHost.shared.currentRequestID == id
    }

    private func makeRootSections() -> [TranscriberActionSection] {
        let rows = StatusBarRecordingRow.rows(
            isRecording: controller.isMeetingRecording(),
            isPaused: controller.isMeetingRecordingPaused(),
            isCallEndCountdownActive: controller.isCallEndCountdownActive,
            screen: controller.meetingScreenRecording.recordingMeetingID == nil ? .idle(preparing: controller.meetingScreenRecording.isPreparing)
                : .recording(paused: controller.meetingScreenRecording.pauseState.userPaused),
            canDiscardProcessing: controller.latestDiscardableStopMeetingID != nil
        )
        var content = StatusPanelMenuContent()
        content.upcomingSections = upcomingSections(controller.appState.visibleUpcomingCalendarEvents)
        content.recordingRows = rows
        content.isRecordingRowEnabled = { [weak self] row in
            guard let self else { return true }
            if row == .recordScreen || row == .preparingScreen {
                return !self.controller.isMeetingRecordingPaused() && !self.controller.meetingScreenRecording.isPreparing
                    && !self.controller.meetingScreenRecording.isFinalizing
            }
            return true
        }
        content.performRecordingRow = { [weak self] row in
            guard let self, let selector = row.action else { return }
            self.performMenuItem(selector)
        }
        content.open = { [weak self] in
            guard let self else { return }
            self.performMenuItem(#selector(TranscriberController.openHistoryWindow as (TranscriberController) -> () -> Void))
        }
        content.recentActions = recentActions()
        content.dictationModelSections = dictationModelSections()
        content.cleanupModelSections = makeCleanupModelSections()
        content.meetingBackendSections = meetingBackendSections()
        content.settings = { [weak self] in
            self?.performMenuItem(#selector(TranscriberController.openSettingsTab))
        }
        content.whatsNew = { [weak self] in
            self?.performMenuItem(#selector(TranscriberController.showWhatsNew))
        }
        content.checkForUpdates = controller.updaterController == nil ? nil : { [weak self] in
            self?.performMenuItem(#selector(TranscriberController.checkForUpdates))
        }
        content.quit = { [weak self] in
            self?.performMenuItem(#selector(TranscriberController.quitApp))
        }
        return StatusPanelMenu.sections(content)
    }

    private func performMenuItem(_ selector: Selector, represented: Any? = nil) {
        let item = NSMenuItem(title: "", action: selector, keyEquivalent: "")
        item.target = controller
        item.representedObject = represented
        NSApp.sendAction(selector, to: controller, from: item)
    }

    private func recentActions() -> [TranscriberAction] {
        controller.recentDictations().enumerated().map { index, row in
            TranscriberAction(id: "recent-\(index)", title: controller.truncate(row.rawText, limit: 54),
                         symbol: "doc.on.doc") { [weak self] in
                self?.performMenuItem(#selector(TranscriberController.copyRecentDictation(_:)), represented: row.rawText)
            }
        }
    }

    private func dictationModelSections() -> [TranscriberActionSection] {
        var sections: [TranscriberActionSection] = []
        let local = BackendOption.downloaded.sorted {
            $0.label.localizedCaseInsensitiveCompare($1.label) == .orderedAscending
        }
        sections.append(TranscriberActionSection(id: "dictation-local", title: "On this Mac", actions: local.map { option in
            let isSelected = controller.selectedDictationProvider == .local && controller.selectedBackend == option
            return TranscriberAction(id: "dictation-local-\(option.label)", title: option.label, symbol: "cpu",
                                subtitle: option.maker, mark: isSelected ? .on : .off) { [weak self] in
                self?.performMenuItem(#selector(TranscriberController.selectLocalDictationModelFromMenu(_:)),
                                      represented: option.label)
            }
        }, kind: .radio))

        let hostedVisibility = controller.hostedDictationModelVisibility
        if hostedVisibility.shows(.openAI) {
            var openAIModels = OpenAITranscriptionClient.modelPresets
            let configuredOpenAIModel = controller.config.openaiDictationModel
            if !openAIModels.contains(configuredOpenAIModel) { openAIModels.append(configuredOpenAIModel) }
            openAIModels.sort { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
            sections.append(TranscriberActionSection(id: "dictation-openai", title: "OpenAI", actions: openAIModels.map { model in
                let isSelected = controller.selectedDictationProvider == .openAI && configuredOpenAIModel == model
                return TranscriberAction(id: "dictation-openai-\(model)", title: model, symbol: "cloud",
                                    subtitle: ModelMaker.of(modelID: model),
                                    mark: isSelected ? .on : .off) { [weak self] in
                    self?.performMenuItem(#selector(TranscriberController.selectOpenAIDictationModelFromMenu(_:)),
                                          represented: model)
                }
            }, kind: .radio))
        }
        if hostedVisibility.shows(.mistral), controller.config.mistralAudioConsent {
            sections.append(TranscriberActionSection(id: "dictation-mistral", title: MistralTranscription.providerLabel, actions: [
                TranscriberAction(id: "dictation-mistral-realtime", title: MistralTranscription.realtimeModelLabel, symbol: "cloud",
                                  subtitle: ModelMaker.line(ModelMaker.mistral, MistralSettingsCopy.sendsAudio),
                                  mark: controller.selectedDictationProvider == .mistral ? .on : .off) { [weak self] in
                    self?.controller.selectDictationProvider(.mistral)
                },
            ], kind: .radio))
        }
        sections.append(TranscriberActionSection(id: "dictation-configure", actions: [
            TranscriberAction(id: "dictation-configure-row", title: "Configure in Settings…", symbol: "gearshape") { [weak self] in
                self?.performMenuItem(#selector(TranscriberController.openSettingsTab))
            },
        ]))
        return sections
    }

    private func makeCleanupModelSections() -> [TranscriberActionSection] {
        let config = controller.config
        if !config.enablePostProcessor {
            return [
                TranscriberActionSection(id: "cleanup-enable", actions: [
                    TranscriberAction(id: "cleanup-toggle-on", title: "Turn on cleanup", symbol: "sparkles") { [weak self] in
                        self?.toggleCleanup(turnOn: true)
                    },
                ]),
                TranscriberActionSection(id: "cleanup-settings-off", actions: [
                    TranscriberAction(id: "cleanup-settings-row-off", title: "Cleanup settings…", symbol: "gearshape") { [weak self] in
                        self?.performMenuItem(#selector(TranscriberController.openSettingsTab))
                    },
                ]),
            ]
        }
        var sections: [TranscriberActionSection] = []
        let definitions = controller.cleanupModelDefinitions()
        let selectedBackend = TranscriptCleanupBackendOption.resolved(config.postProcessorBackend)
        let downloadedLocalIDs = PostProcessorOption.downloadedIDs.union(
            Gemma4LiteRTModel.allCases.filter { Gemma4LiteRTModelStore.isAvailableLocally(model: $0) }.map(\.repoID)
        )
        if let local = definitions.first(where: { $0.id == "cleanup_on_device_model" }) {
            let choices = local.choices.filter { downloadedLocalIDs.contains($0.id) }.sorted {
                $0.label.localizedCaseInsensitiveCompare($1.label) == .orderedAscending
            }
            if !choices.isEmpty {
                sections.append(TranscriberActionSection(id: "cleanup-local", title: "On this Mac", actions: choices.map { choice in
                    let reason = local.availability(choice.id, source: .manualUI)
                    let selected = selectedBackend.isOnDevice && local.read(config) == choice.id
                    return TranscriberAction(id: "cleanup-local-\(choice.id)", title: choice.label, symbol: "cpu",
                                        isEnabled: reason == nil, subtitle: reason,
                                        mark: selected ? .on : .off) { [weak self] in
                        self?.performMenuItem(#selector(TranscriberController.selectCleanupModelFromMenu(_:)),
                                              represented: CleanupMenuSelection(setting: local.id, value: choice.id))
                    }
                }, kind: .radio))
            }
        }
        let hosted = TranscriptCleanupBackendOption.all.filter { !$0.isOnDevice }
            .sorted { $0.label.localizedCaseInsensitiveCompare($1.label) == .orderedAscending }
        sections.append(TranscriberActionSection(id: "cleanup-hosted", title: "Hosted and server models", actions: hosted.map { backend in
            let settingID = "cleanup_\(backend.backend)_model"
            let definition = definitions.first { $0.id == settingID }
            let configured = TranscriptCleanupClient.configuredModel(for: backend, config: config)
            let current = definition?.read(config) ?? configured
            var choices = (definition?.choices ?? []).sorted {
                $0.label.localizedCaseInsensitiveCompare($1.label) == .orderedAscending
            }
            if !current.isEmpty && !choices.contains(where: { $0.id == current }) {
                choices.append(.init(id: current, label: current))
                choices.sort { $0.label.localizedCaseInsensitiveCompare($1.label) == .orderedAscending }
            }
            var modelRows: [TranscriberAction] = choices.map { choice in
                let isPreset = definition?.choices.contains(where: { $0.id == choice.id }) == true
                let ready = TranscriptCleanupClient.hasRequiredSettings(for: backend, config: config,
                    isChatGPTAuthenticated: controller.appState.isChatGPTAuthenticated, modelOverride: choice.id)
                let reason = ready ? definition?.availability(choice.id, source: .manualUI) : "Configure \(backend.label) in Settings first."
                let selection = CleanupMenuSelection(setting: isPreset ? settingID : "cleanup_source",
                                                     value: isPreset ? choice.id : backend.backend, backend: backend)
                return TranscriberAction(id: "cleanup-model-\(backend.backend)-\(choice.id)", title: choice.label, symbol: "sparkles",
                                    isEnabled: reason == nil, subtitle: reason,
                                    mark: selectedBackend == backend && current == choice.id ? .on : .off) { [weak self] in
                    self?.performMenuItem(#selector(TranscriberController.selectCleanupModelFromMenu(_:)), represented: selection)
                }
            }
            if modelRows.isEmpty {
                modelRows = [TranscriberAction(id: "cleanup-empty-\(backend.backend)", title: "Choose a model in Settings…",
                                          symbol: "sparkles", isEnabled: false)]
            }
            let configure = TranscriberAction(id: "cleanup-configure-\(backend.backend)", title: "Configure in Settings…",
                                         symbol: "gearshape") { [weak self] in
                self?.performMenuItem(#selector(TranscriberController.openSettingsTab))
            }
            return TranscriberAction(id: "cleanup-provider-\(backend.backend)", title: backend.label, symbol: "cloud",
                                children: [
                                    TranscriberActionSection(id: "cleanup-provider-models-\(backend.backend)", actions: modelRows, kind: .radio),
                                    TranscriberActionSection(id: "cleanup-provider-configure-\(backend.backend)", actions: [configure]),
                                ],
                                mark: selectedBackend == backend ? .on : .off,
                                valueText: current.isEmpty ? nil : current)
        }))
        sections.append(TranscriberActionSection(id: "cleanup-settings", actions: [
            TranscriberAction(id: "cleanup-settings-row", title: "Cleanup settings…", symbol: "gearshape") { [weak self] in
                self?.performMenuItem(#selector(TranscriberController.openSettingsTab))
            },
        ]))
        sections.append(TranscriberActionSection(id: "cleanup-disable", actions: [
            TranscriberAction(id: "cleanup-toggle-off", title: "Turn off cleanup", symbol: "power") { [weak self] in
                self?.toggleCleanup(turnOn: false)
            },
        ]))
        return sections
    }

    private func toggleCleanup(turnOn: Bool) {
        let value = turnOn ? "on" : "off"
        Task { @MainActor in
            do {
                try await controller.applySetting("transcript_cleanup", value: value)
                if turnOn, controller.config.enablePostProcessor {
                    if isStatusPanelOpen {
                        TranscriberMenuPanelHost.shared.showPage(title: StatusPanelMenu.cleanupModelTitle,
                                                            sections: makeCleanupModelSections())
                    }
                } else {
                    refresh()
                    if isStatusPanelOpen, TranscriberMenuPanelHost.shared.currentPageTitle == StatusPanelMenu.cleanupModelTitle {
                        TranscriberMenuPanelHost.shared.replaceCurrentSections(makeCleanupModelSections())
                    }
                }
            } catch {
                let alert = NSAlert()
                alert.messageText = "Cleanup could not be changed"
                alert.informativeText = error.localizedDescription
                alert.runModal()
            }
        }
    }

    private func meetingBackendSections() -> [TranscriberActionSection] {
        let options = MeetingSummaryBackendOption.selectable(config: controller.config,
                                                             selected: controller.selectedMeetingSummaryBackend)
        let localFirst = options.filter { $0.backend == MeetingSummaryBackendOption.gemmaMLX.backend }
        let rest = options.filter { $0.backend != MeetingSummaryBackendOption.gemmaMLX.backend }
            .sorted { $0.label.localizedCaseInsensitiveCompare($1.label) == .orderedAscending }
        let ordered = localFirst + rest
        return [TranscriberActionSection(id: "meeting-backend", actions: ordered.map { option in
            let isSelected = controller.selectedMeetingSummaryBackend == option
            return TranscriberAction(id: "meeting-backend-\(option.backend)", title: option.label, symbol: "cloud",
                                mark: isSelected ? .on : .off) { [weak self] in
                self?.performMenuItem(#selector(TranscriberController.selectMeetingSummaryBackendFromMenu(_:)),
                                      represented: option.label)
            }
        }, kind: .radio)]
    }

    private func upcomingSections(_ events: [UnifiedCalendarEvent]) -> [TranscriberActionSection] {
        let now = Date()
        let calendar = Calendar.current
        let timeFormatter = DateFormatter()
        timeFormatter.dateFormat = "HH:mm"
        let futureEvents = events.filter { $0.startDate > now }.sorted { $0.startDate < $1.startDate }
        let nextUpEvents = futureEvents.filter { $0.startDate.timeIntervalSince(now) <= 3600 }
        let laterEvents = futureEvents.filter { $0.startDate.timeIntervalSince(now) > 3600 }
        var sections: [TranscriberActionSection] = []
        var groupIndex = 0

        func addGroup(title: String, events: [UnifiedCalendarEvent], limit: Int? = nil) {
            guard !events.isEmpty else { return }
            let shown = limit.map { Array(events.prefix($0)) } ?? events
            let rows = shown.enumerated().map { index, event in
                let timeStr = "\(timeFormatter.string(from: event.startDate)) – \(timeFormatter.string(from: event.endDate))"
                let payload = CalendarMenuMeetingPayload(event: event)
                let record = TranscriberAction(id: "event-record-\(groupIndex)-\(index)", title: "Record meeting",
                                          symbol: "record.circle") { [weak self] in
                    self?.performMenuItem(#selector(TranscriberController.startMeetingFromCalendarMenuItem(_:)), represented: payload)
                }
                let hide = TranscriberAction(id: "event-hide-\(groupIndex)-\(index)", title: "Hide from Today",
                                        symbol: "eye.slash") { [weak self] in
                    self?.performMenuItem(#selector(TranscriberController.hideCalendarEventFromMenuItem(_:)), represented: payload)
                }
                return TranscriberAction(id: "event-\(groupIndex)-\(index)", title: event.title, symbol: "calendar",
                                    children: [
                                        TranscriberActionSection(id: "event-record-section-\(groupIndex)-\(index)", actions: [record]),
                                        TranscriberActionSection(id: "event-hide-section-\(groupIndex)-\(index)", actions: [hide]),
                                    ],
                                    subtitle: timeStr)
            }
            groupIndex += 1
            sections.append(TranscriberActionSection(id: "upcoming-\(groupIndex)", title: title, actions: rows))
        }

        if !nextUpEvents.isEmpty {
            let minutesUntil = Int(ceil(nextUpEvents[0].startDate.timeIntervalSince(now) / 60))
            addGroup(title: "Starts in \(formatTimeUntil(minutesUntil))", events: nextUpEvents)
        }
        let groupedEvents = Dictionary(grouping: laterEvents) { calendar.startOfDay(for: $0.startDate) }
        for day in groupedEvents.keys.sorted() {
            let dayEvents = (groupedEvents[day] ?? []).sorted { $0.startDate < $1.startDate }
            addGroup(title: upcomingMenuHeader(for: day, calendar: calendar), events: dayEvents, limit: 5)
        }
        return sections
    }

    private func upcomingMenuHeader(for day: Date, calendar: Calendar) -> String {
        if calendar.isDateInToday(day) { return "Today" }
        if calendar.isDateInTomorrow(day) { return "Tomorrow" }
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE, MMM d"
        return formatter.string(from: day)
    }

    private func formatTimeUntil(_ minutes: Int) -> String {
        if minutes < 60 { return "\(minutes)m" }
        let hours = minutes / 60
        let remainingMinutes = minutes % 60
        if remainingMinutes == 0 { return "\(hours)h" }
        return "\(hours)h \(remainingMinutes)m"
    }

}

// MARK: - RECORDING BLOCK
/// The status panel's recording rows in order, apart from the rows that draw them, so a test can
/// pin the order. Stop leads because it ends every recording. Discard sits alone after a
/// separator, two rows or more below Stop, so a slip from Stop never lands on it, and it is
/// never an Option alternate of Stop. The rows carry no key: the keys belong to the Meeting menu.
/// The status panel is the app's own surface, so its titles are sentence case.
enum StatusBarRecordingRow: Equatable {
    enum Screen: Equatable {
        case idle(preparing: Bool)
        case recording(paused: Bool)
    }

    case separator
    case keepRecording, stop, pause, resume
    case recordScreen, preparingScreen, pauseScreen, resumeScreen, stopScreen
    case discard
    case start
    case discardProcessing

    var title: String {
        switch self {
        case .separator: return ""
        case .keepRecording: return "Keep recording"
        case .stop: return "Stop meeting recording"
        case .pause: return "Pause meeting recording"
        case .resume: return "Resume meeting recording"
        case .recordScreen: return "Record screen…"
        case .preparingScreen: return "Preparing screen recording…"
        case .pauseScreen: return "Pause screen recording"
        case .resumeScreen: return "Resume screen recording"
        case .stopScreen: return "Stop screen recording"
        case .discard: return "Stop and discard recording…"
        case .start: return "Start meeting recording"
        case .discardProcessing: return "Discard and stop processing…"
        }
    }

    @MainActor
    var action: Selector? {
        switch self {
        case .separator: return nil
        case .keepRecording: return #selector(TranscriberController.keepRecordingFromCallEndCountdown)
        case .stop: return #selector(TranscriberController.toggleMeetingRecording)
        case .pause, .resume: return #selector(TranscriberController.toggleMeetingRecordingPause)
        case .recordScreen, .preparingScreen: return #selector(TranscriberController.startMeetingScreenRecording)
        case .pauseScreen, .resumeScreen: return #selector(TranscriberController.toggleMeetingScreenPause)
        case .stopScreen: return #selector(TranscriberController.stopMeetingScreenRecording)
        case .discard: return #selector(TranscriberController.discardMeetingWithConfirmation)
        case .start: return #selector(TranscriberController.startMeetingRecordingFromMenuBar)
        case .discardProcessing: return #selector(TranscriberController.discardLatestProcessingMeetingWithConfirmation)
        }
    }

    /// The rows between "Open" and Recent Dictations, both separators included.
    static func rows(isRecording: Bool, isPaused: Bool, isCallEndCountdownActive: Bool, screen: Screen,
                     canDiscardProcessing: Bool) -> [StatusBarRecordingRow] {
        var rows: [StatusBarRecordingRow] = [.separator]
        if isRecording {
            if isCallEndCountdownActive { rows.append(.keepRecording) }
            rows.append(.stop)
            rows.append(isPaused ? .resume : .pause)
            switch screen {
            case .recording(let paused): rows.append(contentsOf: [paused ? .resumeScreen : .pauseScreen, .stopScreen])
            case .idle(let preparing): rows.append(preparing ? .preparingScreen : .recordScreen)
            }
            rows.append(contentsOf: [.separator, .discard])
        } else {
            rows.append(.start)
            if canDiscardProcessing { rows.append(contentsOf: [.separator, .discardProcessing]) }
        }
        rows.append(.separator)
        return rows
    }
}
