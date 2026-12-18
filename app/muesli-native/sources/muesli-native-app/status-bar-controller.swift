// ───────────────────────────────────────────────────────────────
// MODULE: Status Bar Controller
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import QuartzCore
import Foundation
import MuesliCore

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
    private let controller: MuesliController
    private let runtime: RuntimePaths
    private let statusItem: NSStatusItem
    private var countdownOverride: String?
    private let captureDot = NSView(frame: .zero)
    private var captureIndicatorTimer: Timer?
    private var panelRequestID: UUID?

    deinit { captureIndicatorTimer?.invalidate() }

    init(controller: MuesliController, runtime: RuntimePaths) {
        self.controller = controller
        self.runtime = runtime
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()
        build()
        installCaptureIndicator()
    }

    func setStatus(_ text: String) {}

    func refresh() {
        let sections = makeRootSections()
        if let id = panelRequestID, MuesliMenuPanelHost.shared.isOpen,
           MuesliMenuPanelHost.shared.currentRequestID == id {
            MuesliMenuPanelHost.shared.replaceRootSections(sections)
        }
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

    private func installCaptureIndicator() {
        guard let button = statusItem.button else { return }
        captureDot.wantsLayer = true
        captureDot.layer?.backgroundColor = NSColor.muesliHex(MuesliTheme.successTextHex).cgColor
        captureDot.layer?.cornerRadius = 4
        captureDot.layer?.borderWidth = 1
        captureDot.layer?.borderColor = NSColor.black.withAlphaComponent(0.65).cgColor
        captureDot.translatesAutoresizingMaskIntoConstraints = false
        captureDot.isHidden = true
        button.addSubview(captureDot)
        NSLayoutConstraint.activate([
            captureDot.widthAnchor.constraint(equalToConstant: 8),
            captureDot.heightAnchor.constraint(equalToConstant: 8),
            captureDot.leadingAnchor.constraint(equalTo: button.leadingAnchor, constant: 24),
            captureDot.topAnchor.constraint(equalTo: button.topAnchor, constant: 2)
        ])
        controller.visualMemory.onAmbientCaptureActivity = { [weak self] captured in
            guard let self else { return }
            self.updateCaptureIndicator()
            guard captured, !self.captureDot.isHidden,
                  !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
            let pulse = CABasicAnimation(keyPath: "opacity")
            pulse.fromValue = 0.3
            pulse.toValue = 1
            pulse.duration = 0.7
            self.captureDot.layer?.add(pulse, forKey: "capturePulse")
        }
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.updateCaptureIndicator() }
        }
        RunLoop.main.add(timer, forMode: .common)
        captureIndicatorTimer = timer
        updateCaptureIndicator()
    }

    private func updateCaptureIndicator() {
        let active = controller.visualMemory.ambientIndicatorActive
        captureDot.isHidden = !active
        if !active { captureDot.layer?.removeAnimation(forKey: "capturePulse") }
    }

    // MARK: - 5. STATUS PANEL
    @objc private func toggleStatusPanel(_ sender: Any?) {
        if let id = panelRequestID, MuesliMenuPanelHost.shared.isOpen,
           MuesliMenuPanelHost.shared.currentRequestID == id {
            MuesliMenuPanelHost.shared.close(notify: true)
            return
        }
        openStatusPanel()
    }

    private func openStatusPanel() {
        guard let button = statusItem.button, let window = button.window else { return }
        let sections = makeRootSections()
        let buttonRect = window.convertToScreen(button.convert(button.bounds, to: nil))
        let anchorRect = CGRect(x: buttonRect.minX, y: window.frame.minY, width: buttonRect.width, height: buttonRect.height)
        var request = MuesliMenuPanelRequest(title: AppIdentity.displayName, sections: sections, variant: .list,
                                             keepsSectionTitles: true)
        request.onClose = { [weak self] in self?.statusPanelDidClose() }
        panelRequestID = request.id
        button.highlight(true)
        MuesliMenuPanelHost.shared.present(request, anchor: .statusButton(button: anchorRect), parent: nil)
    }

    private func statusPanelDidClose() {
        panelRequestID = nil
        statusItem.button?.highlight(false)
    }

    /// Whether the status panel is the open Menu panel.
    private var isStatusPanelOpen: Bool {
        guard let id = panelRequestID else { return false }
        return MuesliMenuPanelHost.shared.isOpen && MuesliMenuPanelHost.shared.currentRequestID == id
    }

    private func makeRootSections() -> [MuesliActionSection] {
        let rows = StatusBarRecordingRow.rows(
            isRecording: controller.isMeetingRecording(),
            isPaused: controller.isMeetingRecordingPaused(),
            isCallEndCountdownActive: controller.isCallEndCountdownActive,
            screen: controller.visualMemory.recordingMeetingID == nil ? .idle(preparing: controller.visualMemory.isPreparing)
                : .recording(paused: controller.visualMemory.pauseState.userPaused),
            canDiscardProcessing: controller.latestDiscardableStopMeetingID != nil
        )
        let vidshotActive = controller.feedbackCaptureOwnsMicrophone
        var content = StatusPanelMenuContent()
        content.upcomingSections = upcomingSections(controller.appState.visibleUpcomingCalendarEvents)
        content.recordingRows = rows
        content.isRecordingRowEnabled = { [weak self] row in
            guard let self else { return true }
            if row == .recordScreen || row == .preparingScreen {
                return !self.controller.isMeetingRecordingPaused() && !self.controller.visualMemory.isPreparing
                    && !self.controller.visualMemory.isFinalizing
            }
            return true
        }
        content.performRecordingRow = { [weak self] row in
            guard let self, let selector = row.action else { return }
            self.performMenuItem(selector)
        }
        content.open = { [weak self] in
            guard let self else { return }
            self.performMenuItem(#selector(MuesliController.openHistoryWindow as (MuesliController) -> () -> Void))
        }
        content.recentActions = recentActions()
        content.dictationModelSections = dictationModelSections()
        content.cleanupModelSections = makeCleanupModelSections()
        content.meetingBackendSections = meetingBackendSections()
        content.timeTurnerSections = timeTurnerSections()
        content.vidshotTitle = controller.config.enableFeedbackCapture
            ? (vidshotActive ? "Finish Vidshot" : "Start Vidshot") : nil
        content.vidshot = { [weak self] in
            guard let self else { return }
            self.performMenuItem(vidshotActive ? #selector(MuesliController.finishFeedbackCapture)
                                               : #selector(MuesliController.toggleFeedbackCapture))
        }
        content.settings = { [weak self] in
            self?.performMenuItem(#selector(MuesliController.openSettingsTab))
        }
        content.whatsNew = { [weak self] in
            self?.performMenuItem(#selector(MuesliController.showWhatsNew))
        }
        content.checkForUpdates = controller.updaterController == nil ? nil : { [weak self] in
            self?.performMenuItem(#selector(MuesliController.checkForUpdates))
        }
        content.quit = { [weak self] in
            self?.performMenuItem(#selector(MuesliController.quitApp))
        }
        return StatusPanelMenu.sections(content)
    }

    private func performMenuItem(_ selector: Selector, represented: Any? = nil) {
        let item = NSMenuItem(title: "", action: selector, keyEquivalent: "")
        item.target = controller
        item.representedObject = represented
        NSApp.sendAction(selector, to: controller, from: item)
    }

    private func recentActions() -> [MuesliAction] {
        controller.recentDictations().enumerated().map { index, row in
            MuesliAction(id: "recent-\(index)", title: controller.truncate(row.rawText, limit: 54),
                         symbol: "doc.on.doc") { [weak self] in
                self?.performMenuItem(#selector(MuesliController.copyRecentDictation(_:)), represented: row.rawText)
            }
        }
    }

    private func dictationModelSections() -> [MuesliActionSection] {
        var sections: [MuesliActionSection] = []
        let local = BackendOption.downloaded.sorted {
            $0.label.localizedCaseInsensitiveCompare($1.label) == .orderedAscending
        }
        sections.append(MuesliActionSection(id: "dictation-local", title: "On This Mac", actions: local.map { option in
            let isSelected = controller.selectedDictationProvider == .local && controller.selectedBackend == option
            return MuesliAction(id: "dictation-local-\(option.label)", title: option.label, symbol: "cpu",
                                mark: isSelected ? .on : .off) { [weak self] in
                self?.performMenuItem(#selector(MuesliController.selectLocalDictationModelFromMenu(_:)),
                                      represented: option.label)
            }
        }, kind: .radio))

        let hostedVisibility = controller.hostedDictationModelVisibility
        if hostedVisibility.shows(.openAI) {
            var openAIModels = OpenAITranscriptionClient.modelPresets
            let configuredOpenAIModel = controller.config.openaiDictationModel
            if !openAIModels.contains(configuredOpenAIModel) { openAIModels.append(configuredOpenAIModel) }
            openAIModels.sort { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
            sections.append(MuesliActionSection(id: "dictation-openai", title: "OpenAI", actions: openAIModels.map { model in
                let isSelected = controller.selectedDictationProvider == .openAI && configuredOpenAIModel == model
                return MuesliAction(id: "dictation-openai-\(model)", title: model, symbol: "cloud",
                                    mark: isSelected ? .on : .off) { [weak self] in
                    self?.performMenuItem(#selector(MuesliController.selectOpenAIDictationModelFromMenu(_:)),
                                          represented: model)
                }
            }, kind: .radio))
        }
        if hostedVisibility.shows(.openRouter) {
            controller.loadOpenRouterModels(.transcription)
            let presets = OpenRouterModelSelection.presetsIncludingConfiguredModel(
                controller.appState.openRouterTranscriptionModels,
                configuredModel: controller.config.openRouterDictationModel
            ).sorted { $0.label.localizedCaseInsensitiveCompare($1.label) == .orderedAscending }
            let rows: [MuesliAction]
            if presets.isEmpty {
                rows = [MuesliAction(id: "dictation-openrouter-empty", title: "Choose a model in Settings…",
                                     symbol: "cloud", isEnabled: false)]
            } else {
                rows = presets.map { preset in
                    let isSelected = controller.selectedDictationProvider == .openRouter
                        && controller.config.openRouterDictationModel == preset.id
                    return MuesliAction(id: "dictation-openrouter-\(preset.id)", title: preset.label, symbol: "cloud",
                                        mark: isSelected ? .on : .off) { [weak self] in
                        self?.performMenuItem(#selector(MuesliController.selectOpenRouterDictationModelFromMenu(_:)),
                                              represented: preset.id)
                    }
                }
            }
            sections.append(MuesliActionSection(id: "dictation-openrouter", title: "OpenRouter", actions: rows, kind: .radio))
        }
        sections.append(MuesliActionSection(id: "dictation-configure", actions: [
            MuesliAction(id: "dictation-configure-row", title: "Configure in Settings…", symbol: "gearshape") { [weak self] in
                self?.performMenuItem(#selector(MuesliController.openSettingsTab))
            },
        ]))
        return sections
    }

    private func makeCleanupModelSections() -> [MuesliActionSection] {
        let config = controller.config
        if !config.enablePostProcessor {
            return [
                MuesliActionSection(id: "cleanup-enable", actions: [
                    MuesliAction(id: "cleanup-toggle-on", title: "Turn on cleanup", symbol: "sparkles") { [weak self] in
                        self?.toggleCleanup(turnOn: true)
                    },
                ]),
                MuesliActionSection(id: "cleanup-settings-off", actions: [
                    MuesliAction(id: "cleanup-settings-row-off", title: "Cleanup settings…", symbol: "gearshape") { [weak self] in
                        self?.performMenuItem(#selector(MuesliController.openSettingsTab))
                    },
                ]),
            ]
        }
        var sections: [MuesliActionSection] = []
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
                sections.append(MuesliActionSection(id: "cleanup-local", title: "On This Mac", actions: choices.map { choice in
                    let reason = local.availability(choice.id, source: .manualUI)
                    let selected = selectedBackend.isOnDevice && local.read(config) == choice.id
                    return MuesliAction(id: "cleanup-local-\(choice.id)", title: choice.label, symbol: "cpu",
                                        isEnabled: reason == nil, subtitle: reason,
                                        mark: selected ? .on : .off) { [weak self] in
                        self?.performMenuItem(#selector(MuesliController.selectCleanupModelFromMenu(_:)),
                                              represented: CleanupMenuSelection(setting: local.id, value: choice.id))
                    }
                }, kind: .radio))
            }
        }
        let hosted = TranscriptCleanupBackendOption.all.filter { !$0.isOnDevice }
            .sorted { $0.label.localizedCaseInsensitiveCompare($1.label) == .orderedAscending }
        sections.append(MuesliActionSection(id: "cleanup-hosted", title: "Hosted and server models", actions: hosted.map { backend in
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
            var modelRows: [MuesliAction] = choices.map { choice in
                let isPreset = definition?.choices.contains(where: { $0.id == choice.id }) == true
                let ready = TranscriptCleanupClient.hasRequiredSettings(for: backend, config: config,
                    isChatGPTAuthenticated: controller.appState.isChatGPTAuthenticated, modelOverride: choice.id)
                let reason = ready ? definition?.availability(choice.id, source: .manualUI) : "Configure \(backend.label) in Settings first."
                let selection = CleanupMenuSelection(setting: isPreset ? settingID : "cleanup_source",
                                                     value: isPreset ? choice.id : backend.backend, backend: backend)
                return MuesliAction(id: "cleanup-model-\(backend.backend)-\(choice.id)", title: choice.label, symbol: "sparkles",
                                    isEnabled: reason == nil, subtitle: reason,
                                    mark: selectedBackend == backend && current == choice.id ? .on : .off) { [weak self] in
                    self?.performMenuItem(#selector(MuesliController.selectCleanupModelFromMenu(_:)), represented: selection)
                }
            }
            if modelRows.isEmpty {
                modelRows = [MuesliAction(id: "cleanup-empty-\(backend.backend)", title: "Choose a model in Settings…",
                                          symbol: "sparkles", isEnabled: false)]
            }
            let configure = MuesliAction(id: "cleanup-configure-\(backend.backend)", title: "Configure in Settings…",
                                         symbol: "gearshape") { [weak self] in
                self?.performMenuItem(#selector(MuesliController.openSettingsTab))
            }
            return MuesliAction(id: "cleanup-provider-\(backend.backend)", title: backend.label, symbol: "cloud",
                                children: [
                                    MuesliActionSection(id: "cleanup-provider-models-\(backend.backend)", actions: modelRows, kind: .radio),
                                    MuesliActionSection(id: "cleanup-provider-configure-\(backend.backend)", actions: [configure]),
                                ],
                                mark: selectedBackend == backend ? .on : .off,
                                valueText: current.isEmpty ? nil : current)
        }))
        sections.append(MuesliActionSection(id: "cleanup-settings", actions: [
            MuesliAction(id: "cleanup-settings-row", title: "Cleanup settings…", symbol: "gearshape") { [weak self] in
                self?.performMenuItem(#selector(MuesliController.openSettingsTab))
            },
        ]))
        sections.append(MuesliActionSection(id: "cleanup-disable", actions: [
            MuesliAction(id: "cleanup-toggle-off", title: "Turn off cleanup", symbol: "power") { [weak self] in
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
                        MuesliMenuPanelHost.shared.showPage(title: StatusPanelMenu.cleanupModelTitle,
                                                            sections: makeCleanupModelSections())
                    }
                } else {
                    refresh()
                    if isStatusPanelOpen, MuesliMenuPanelHost.shared.currentPageTitle == StatusPanelMenu.cleanupModelTitle {
                        MuesliMenuPanelHost.shared.replaceCurrentSections(makeCleanupModelSections())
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

    private func meetingBackendSections() -> [MuesliActionSection] {
        let options = MeetingSummaryBackendOption.selectable(config: controller.config,
                                                             selected: controller.selectedMeetingSummaryBackend)
        let localFirst = options.filter { $0.backend == MeetingSummaryBackendOption.gemmaMLX.backend }
        let rest = options.filter { $0.backend != MeetingSummaryBackendOption.gemmaMLX.backend }
            .sorted { $0.label.localizedCaseInsensitiveCompare($1.label) == .orderedAscending }
        let ordered = localFirst + rest
        return [MuesliActionSection(id: "meeting-backend", actions: ordered.map { option in
            let isSelected = controller.selectedMeetingSummaryBackend == option
            return MuesliAction(id: "meeting-backend-\(option.backend)", title: option.label, symbol: "cloud",
                                mark: isSelected ? .on : .off) { [weak self] in
                self?.performMenuItem(#selector(MuesliController.selectMeetingSummaryBackendFromMenu(_:)),
                                      represented: option.label)
            }
        }, kind: .radio)]
    }

    private func timeTurnerSections() -> [MuesliActionSection] {
        var sections: [MuesliActionSection] = []
        if controller.config.timeTurnerEnabled {
            let paused = controller.visualMemory.ambientPaused
            var recording = [MuesliAction(id: "tt-pause", title: paused ? "Resume capture" : "Pause capture",
                                          symbol: paused ? "play.fill" : "pause.fill") { [weak self] in
                self?.toggleTimeTurnerPause()
            }]
            if let app = NSWorkspace.shared.frontmostApplication,
               let bundle = app.bundleIdentifier, bundle != Bundle.main.bundleIdentifier {
                let excluded = controller.config.timeTurnerExcludedApps.split(separator: ",").contains {
                    $0.trimmingCharacters(in: .whitespacesAndNewlines) == bundle
                }
                if !excluded {
                    recording.append(MuesliAction(id: "tt-exclude", title: "Exclude “\(app.localizedName ?? bundle)”",
                                                  symbol: "minus.circle") { [weak self] in
                        self?.excludeTimeTurnerApp(bundle)
                    })
                }
            }
            sections.append(MuesliActionSection(id: "tt-recording", actions: recording))
            sections.append(MuesliActionSection(id: "tt-settings", actions: [
                MuesliAction(id: "tt-settings-row", title: "Time Turner settings…", symbol: "gearshape") { [weak self] in
                    self?.openTimeTurnerSettings()
                },
            ]))
            sections.append(MuesliActionSection(id: "tt-off", actions: [
                MuesliAction(id: "tt-off-row", title: "Turn off Time Turner", symbol: "power") { [weak self] in
                    self?.disableTimeTurner()
                },
            ]))
        } else {
            sections.append(MuesliActionSection(id: "tt-enable", actions: [
                MuesliAction(id: "tt-enable-row", title: "Enable Time Turner…", symbol: "play.circle") { [weak self] in
                    self?.setupTimeTurner()
                },
            ]))
            sections.append(MuesliActionSection(id: "tt-settings", actions: [
                MuesliAction(id: "tt-settings-row", title: "Time Turner settings…", symbol: "gearshape") { [weak self] in
                    self?.openTimeTurnerSettings()
                },
            ]))
        }
        return sections
    }

    private func upcomingSections(_ events: [UnifiedCalendarEvent]) -> [MuesliActionSection] {
        let now = Date()
        let calendar = Calendar.current
        let timeFormatter = DateFormatter()
        timeFormatter.dateFormat = "HH:mm"
        let futureEvents = events.filter { $0.startDate > now }.sorted { $0.startDate < $1.startDate }
        let nextUpEvents = futureEvents.filter { $0.startDate.timeIntervalSince(now) <= 3600 }
        let laterEvents = futureEvents.filter { $0.startDate.timeIntervalSince(now) > 3600 }
        var sections: [MuesliActionSection] = []
        var groupIndex = 0

        func addGroup(title: String, events: [UnifiedCalendarEvent], limit: Int? = nil) {
            guard !events.isEmpty else { return }
            let shown = limit.map { Array(events.prefix($0)) } ?? events
            let rows = shown.enumerated().map { index, event in
                let timeStr = "\(timeFormatter.string(from: event.startDate)) – \(timeFormatter.string(from: event.endDate))"
                let payload = CalendarMenuMeetingPayload(event: event)
                let record = MuesliAction(id: "event-record-\(groupIndex)-\(index)", title: "Record meeting",
                                          symbol: "record.circle") { [weak self] in
                    self?.performMenuItem(#selector(MuesliController.startMeetingFromCalendarMenuItem(_:)), represented: payload)
                }
                let hide = MuesliAction(id: "event-hide-\(groupIndex)-\(index)", title: "Hide from Today",
                                        symbol: "eye.slash") { [weak self] in
                    self?.performMenuItem(#selector(MuesliController.hideCalendarEventFromMenuItem(_:)), represented: payload)
                }
                return MuesliAction(id: "event-\(groupIndex)-\(index)", title: event.title, symbol: "calendar",
                                    children: [
                                        MuesliActionSection(id: "event-record-section-\(groupIndex)-\(index)", actions: [record]),
                                        MuesliActionSection(id: "event-hide-section-\(groupIndex)-\(index)", actions: [hide]),
                                    ],
                                    subtitle: timeStr)
            }
            groupIndex += 1
            sections.append(MuesliActionSection(id: "upcoming-\(groupIndex)", title: title, actions: rows))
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

    private func toggleTimeTurnerPause() { controller.visualMemory.toggleAmbientPause(); refresh() }
    private func disableTimeTurner() { controller.setSettingFromUI("time_turner_enabled", value: "off") }
    private func setupTimeTurner() {
        controller.appState.requestsTimeTurnerSetup = true
        openTimeTurnerSettings()
    }
    private func openTimeTurnerSettings() {
        controller.openSettings(.pane(.experimental), anchor: SettingsSearchIndex.anchor("Time Turner"))
    }
    private func excludeTimeTurnerApp(_ bundle: String) {
        controller.updateConfig { config in
            var bundles = Set(config.timeTurnerExcludedApps.split(separator: ",").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) })
            bundles.insert(bundle)
            config.timeTurnerExcludedApps = bundles.sorted().joined(separator: ",")
        }
        refresh()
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
        case .keepRecording: return #selector(MuesliController.keepRecordingFromCallEndCountdown)
        case .stop: return #selector(MuesliController.toggleMeetingRecording)
        case .pause, .resume: return #selector(MuesliController.toggleMeetingRecordingPause)
        case .recordScreen, .preparingScreen: return #selector(MuesliController.startMeetingScreenRecording)
        case .pauseScreen, .resumeScreen: return #selector(MuesliController.toggleMeetingScreenPause)
        case .stopScreen: return #selector(MuesliController.stopMeetingScreenRecording)
        case .discard: return #selector(MuesliController.discardMeetingWithConfirmation)
        case .start: return #selector(MuesliController.startMeetingRecordingFromMenuBar)
        case .discardProcessing: return #selector(MuesliController.discardLatestProcessingMeetingWithConfirmation)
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
