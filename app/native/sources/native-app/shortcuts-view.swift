// ───────────────────────────────────────────────────────────────
// MODULE: Shortcuts View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import SwiftUI
import AppKit
import TranscriberCore

// MARK: - 2. SHORTCUTS VIEW
/// Every shortcut of the app in one table, as Raycast's hotkey settings draw it: a plain search
/// bar that filters by action, area, scope or key, the rows grouped by area, the five global shortcuts
/// with a key-cap recorder, the fixed keys marked as fixed, and the switches and delays under
/// Options. A click or Return
/// records, Escape cancels and Delete clears; Command-K holds Reset to default and the rest.
struct ShortcutsView: View {
    let appState: AppState
    let controller: TranscriberController
    /// The dashboard sidebar the Command-K panel offers to show or hide. Absent outside the
    /// dashboard, so a page drawn on its own lists no sidebar row.
    @Environment(DashboardSidebarPresentation.self) private var dashboardSidebar: DashboardSidebarPresentation?
    @Environment(\.shortcutsRenderPreview) private var renderPreview
    @State private var presentationCatalog = SettingsPresentationCatalog()
    @State private var permissionMonitoringClientID = UUID()
    @State private var activationDelayResetRevision = 0
    @State private var recorder = HotkeyShortcutRecorder()
    @State private var messages: [ShortcutAssignment: String] = [:]
    @State private var pendingShortcut: PendingShortcut?
    @State private var list = ActivityListModel()
    @State private var panelChrome = MeetingsListChrome()
    @State private var search = ""
    /// The row to keep selected when the screen itself clears the search to show it.
    @State private var heldSelection: String?
    @State private var previewRecording: ShortcutsRenderPreview?
    @State private var settingError: String?
    @FocusState private var searchFocused: Bool

    private struct PendingShortcut: Equatable {
        let id = UUID()
        let target: ShortcutAssignment
        let config: HotkeyConfig
        static func == (lhs: Self, rhs: Self) -> Bool { lhs.id == rhs.id }
    }

    /// Everything the keys, the panel, the rows and the bar read from one render.
    private struct TableState {
        let sections: [ShortcutsTableSection]
        let order: [String]
        let selection: String?
        let entry: ShortcutsTableEntry?
        let conflicts: [ShortcutAssignment: String]
        let conflictSummary: ShortcutConflictSummary
        let root: [TranscriberActionSection]
        let showsOptions: Bool
        /// The settings definitions shared by the rows, the panel and the controls.
        let definitions: [TranscriberSetting]
    }

    private var menu: NSMenu? { ShortcutsMenuSource.mainMenu }

    private func tableState(definitions: [TranscriberSetting]) -> TableState {
        let config = appState.config
        let entries = ShortcutsTableLogic.entries(config: config, menu: menu)
        let sections = ShortcutsTableLogic.sections(entries, query: search, config: config)
        let order = sections.flatMap { $0.entries.map(\.id) }
        let selection = list.selection.flatMap { order.contains($0) ? $0 : nil } ?? order.first
        let entry = sections.lazy.flatMap(\.entries).first { $0.id == selection }
        var conflicts: [ShortcutAssignment: String] = [:]
        for assignment in ShortcutAssignment.tableOrder {
            conflicts[assignment] = ShortcutConflictLogic.note(for: assignment, config: config, menu: menu)
        }
        let showsOptions = optionTexts.contains(where: optionMatches)
        let conflictSummary = ShortcutConflictLogic.summary(config: config, menu: menu)
        return TableState(sections: sections, order: order, selection: selection, entry: entry,
                          conflicts: conflicts, conflictSummary: conflictSummary,
                          root: actionSections(entry, definitions: definitions),
                          showsOptions: showsOptions, definitions: definitions)
    }

    var body: some View {
        // Build once for this surface; Observation refreshes dynamic choices.
        let _ = appState.config
        let definitions = presentationCatalog.definitions(for: controller)
        let state = tableState(definitions: definitions)
        return content(state)
            .environment(\.transcriberSettingDefinitions, state.definitions)
            .alert("Setting could not be changed", isPresented: Binding(
                get: { settingError != nil }, set: { if !$0 { settingError = nil } })) {
                    Button("OK") { settingError = nil }
                } message: { Text(settingError ?? "") }
    }

    private func content(_ state: TableState) -> some View {
        VStack(spacing: 0) {
            // The action bar is the page's first row, joined to the search row under it.
            actionBar(state)
            searchRow(state)
            tableScroll(state)
                .overlay(alignment: .bottomTrailing) {
                    if list.panel.isOpen {
                        TranscriberActionPanelOverlay(
                            pageTitle: list.panel.pageTitle,
                            sections: list.panel.visibleSections(root: state.root),
                            selectedID: list.panel.selectedID(root: state.root),
                            query: Binding(get: { list.panel.query }, set: { list.panel.query = $0 }),
                            onQueryChanged: { list.panel.selection = nil },
                            onRun: { list.run($0) },
                            onDismiss: { list.panel.close() }
                        )
                    }
                }
        }
        .background(TranscriberTheme.backgroundBase)
        .transcriberKeyMonitor(isActive: recordingTarget == nil) { command, focus in
            handle(command, focus: focus, state: state)
        }
        .onChange(of: search) { _, _ in
            list.selection = ShortcutsTableLogic.selectionAfterSearchEdit(
                current: list.selection, held: heldSelection, capturing: recorder.target != nil)
            heldSelection = nil
        }
        .onChange(of: list.panel.isOpen) { _, open in
            if !open { searchFocused = true }
        }
        .onAppear {
            controller.beginInteractionPermissionMonitoring(clientID: permissionMonitoringClientID)
            reconcilePushToTalkState()
            reconcileIndependentShortcutState()
            // A drawn search shows its words at rest rather than selected in a focused field.
            searchFocused = (renderPreview?.query ?? "").isEmpty
            if let renderPreview {
                search = renderPreview.query
                list.selection = renderPreview.selection
                previewRecording = renderPreview.recording == nil ? nil : renderPreview
            }
        }
        .onChange(of: appState.interactionPermissionSnapshot) { _, snapshot in
            guard let snapshot else { return }
            reconcilePushToTalkState(permissions: snapshot.onboardingSnapshot)
            reconcileIndependentShortcutState()
        }
        .onChange(of: appState.config.enablePushToTalk) { _, enabled in
            if !enabled, recordingTarget == .dictation { stopRecording() }
        }
        .onChange(of: appState.config.enableComputerUseHotkey) { _, enabled in
            reconcileIndependentShortcutState()
            if !enabled, recordingTarget == .computerUse { stopRecording() }
        }
        .onChange(of: appState.config.enableQuilMode) { _, enabled in
            reconcileIndependentShortcutState()
            if !enabled, recordingTarget == .quil { stopRecording() }
        }
        .onChange(of: appState.config.enableMeetingRecordingHotkey) { _, enabled in
            reconcileIndependentShortcutState()
            if !enabled, recordingTarget == .meetingRecording { stopRecording() }
        }
        .onDisappear {
            controller.endInteractionPermissionMonitoring(clientID: permissionMonitoringClientID)
            stopRecording()
            list.panel.close()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in stopRecording() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { notification in
            recorder.windowDidResignKey(notification.object as? NSWindow)
        }
    }

    // MARK: - 3. SEARCH BAR AND HEADER

    private func searchRow(_ state: TableState) -> some View {
        TranscriberSearchBar("Search shortcuts…", text: $search, isFocused: $searchFocused,
                        count: ShortcutsTableLogic.filteredCountLabel(state.order.count, hasQuery: !search.isEmpty),
                        accessibilityLabel: "Search shortcuts by action, area, scope or key",
                        accessibilityIdentifier: "shortcuts.search") {
            if let first = state.conflictSummary.firstAssignment {
                Button {
                    showRow(first)
                } label: {
                    HStack(spacing: TranscriberTheme.spacing6) {
                        TranscriberIcon(.warning, size: TranscriberTheme.glyphSmall, weight: .state)
                            .foregroundStyle(TranscriberTheme.warningText)
                        Text(state.conflictSummary.label)
                            .font(TranscriberTheme.captionMedium())
                            .foregroundStyle(TranscriberTheme.warningText)
                        TranscriberIcon(.caretRight, size: TranscriberTheme.glyphSmall)
                            .foregroundStyle(TranscriberTheme.warningText)
                    }
                    .padding(.horizontal, TranscriberTheme.spacing8)
                    .frame(minHeight: rem(22))
                    .background(TranscriberTheme.warningText.opacity(TranscriberTheme.warningTintRest), in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
                    .overlay {
                        RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall).strokeBorder(TranscriberTheme.warningBorder, lineWidth: 1)
                    }
                }
                .buttonStyle(.plain)
                .fixedSize()
                .help("Select the first shortcut whose keys are already taken")
                .accessibilityLabel("Select the first conflict, \(state.conflictSummary.label)")
                .accessibilityIdentifier("shortcuts.conflicts")
            }
        }
    }

    private var columnHeader: some View {
        ShortcutsColumnHeader()
    }

    private struct ShortcutsColumnHeader: View {
        var body: some View {
            HStack(spacing: rem(ShortcutsTableMetrics.columnGap)) {
                label("Action")
                    .frame(width: rem(ShortcutsTableMetrics.actionWidth), alignment: .leading)
                label("Shortcut")
                    .frame(width: rem(ShortcutsTableMetrics.shortcutWidth), alignment: .leading)
                label("Scope")
                    .frame(width: rem(ShortcutsTableMetrics.scopeWidth), alignment: .leading)
                label("Availability")
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .padding(.horizontal, rem(ShortcutsTableMetrics.horizontalInset))
            .frame(height: rem(ShortcutsTableMetrics.headerHeight))
            .background(TranscriberTheme.backgroundBase)
            .overlay(alignment: .bottom) {
                Rectangle().fill(TranscriberTheme.listHairline).frame(height: 1).allowsHitTesting(false)
            }
            .accessibilityHidden(true)
        }

        private func label(_ text: String) -> some View {
            Text(text)
                .font(TranscriberTheme.metadata())
                .foregroundStyle(TranscriberTheme.textTertiary)
                .lineLimit(1)
        }
    }

    // MARK: - 4. TABLE

    private func tableScroll(_ state: TableState) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                // The column header rides in the scroll view so it shares the rows' width when a
                // scroller takes room, and stays pinned at the top as the rows scroll under it.
                LazyVStack(alignment: .leading, spacing: 0, pinnedViews: [.sectionHeaders]) {
                    Section {
                        tableRows(state)
                            .padding(.horizontal, TranscriberTheme.spacing6)
                            .padding(.top, TranscriberTheme.spacing4)
                            .padding(.bottom, TranscriberTheme.spacing12)
                    } header: {
                        columnHeader
                    }
                }
            }
            .onAppear { scrollToFeatureTourTarget(using: proxy) }
            .onChange(of: appState.activeFeatureTourTarget) { _, _ in scrollToFeatureTourTarget(using: proxy) }
            .onChange(of: list.scrollTarget) { _, target in
                guard let target else { return }
                withAnimation(.easeInOut(duration: 0.15)) { proxy.scrollTo(target) }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func tableRows(_ state: TableState) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if state.sections.isEmpty && !state.showsOptions {
                VStack(spacing: TranscriberTheme.spacing12) {
                    Text("No shortcut matches “\(search)”")
                        .font(TranscriberTheme.callout())
                        .foregroundStyle(TranscriberTheme.textTertiary)
                    Button("Clear search") {
                        search = ""
                        searchFocused = true
                    }
                    .buttonStyle(.transcriber(.secondary))
                }
                .frame(maxWidth: .infinity)
                .padding(.top, ShortcutsViewMetrics.emptyStateTopInset)
            }
            ForEach(state.sections) { section in
                TranscriberListSectionHeader(title: section.area.rawValue)
                ForEach(section.entries) { entry in
                    row(entry, state: state)
                        .id(entry.id)
                }
            }
            if state.showsOptions {
                optionsSection(definitions: state.definitions)
            }
        }
    }

    @ViewBuilder
    private func row(_ entry: ShortcutsTableEntry, state: TableState) -> some View {
        let selected = state.selection == entry.id
        let assignment = entry.assignment
        let permissions = appState.interactionPermissionSnapshot?.onboardingSnapshot
            ?? controller.liveOnboardingPermissionSnapshot()
        let competitor = assignment.flatMap {
            ShortcutConflictLogic.fixedCompetitor(for: $0, config: appState.config, menu: menu)
        }
        let rowState = ShortcutRowStateLogic.state(
            for: entry, config: appState.config, definitions: state.definitions, permissions: permissions,
            conflictNote: assignment.flatMap { displayedRecording == $0 ? nil : state.conflicts[$0] },
            replacementTitle: competitor == nil ? nil : "Replace shortcut")
        let detail: ShortcutsRowDetail? = {
            if let line = assignment.flatMap({ detailLine(for: $0, definitions: state.definitions) }) { return line }
            guard selected, let competitor, let assignment, displayedRecording == nil else { return nil }
            return ShortcutsRowDetail(text: competitor.sentence, isWarning: true,
                                      replacementTitle: rowState.replacementTitle,
                                      onReplace: { startRecording(assignment) })
        }()
        let accessory: AnyView? = assignment.map { target in
            AnyView(TranscriberSettingControl(controller: controller, id: target.enableSettingID,
                                         showsUnavailableReason: false)
                .fixedSize())
        }
        let reviewAccess: (() -> Void)? = {
            guard rowState.offersRecovery, let assignment else { return nil }
            return permissionRequest(for: assignment, definitions: state.definitions)
        }()
        let line = ShortcutsTableRow(
            title: entry.title,
            scope: entry.scope,
            availability: rowState.availability,
            availabilityKind: rowState.kind,
            availabilityHelp: rowState.reason,
            isSelected: selected,
            note: rowState.conflictNote,
            detail: detail,
            rowAccessory: accessory,
            reviewAccess: reviewAccess,
            reviewAccessTitle: rowState.recoveryTitle,
            searchTerms: TranscriberSearchHighlightLogic.terms(in: search),
            onSelect: { list.selection = entry.id },
            onActivate: {
                list.selection = entry.id
                runPrimary(entry)
            },
            shortcut: { shortcutCell(entry) }
        )
        let itemSections = actionSections(entry, definitions: state.definitions).filter { $0.id == "shortcut" }
        let menuLine = line.transcriberItemContextMenu(
            itemID: entry.id,
            title: entry.title,
            sections: itemSections,
            isEnabled: !itemSections.isEmpty,
            onSelect: { list.selection = entry.id },
            onClose: { searchFocused = true }
        )
        if assignment == .computerUse {
            menuLine
                .id(FeatureTourTarget.computerUseShortcut.rawValue)
                .featureTourTarget(.computerUseShortcut)
        } else {
            menuLine
        }
    }

    @ViewBuilder
    private func shortcutCell(_ entry: ShortcutsTableEntry) -> some View {
        switch entry.binding {
        case .fixed(let shortcut):
            HStack(spacing: TranscriberTheme.spacing8) {
                TranscriberShortcutHint(shortcut: shortcut)
                Text("Fixed")
                    .font(TranscriberTheme.metadataRegular())
                    .foregroundStyle(TranscriberTheme.listAsh)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(shortcut.label), fixed")
        case .editable(let assignment):
            ShortcutRecorderCell(
                capText: displayedHotkey(for: assignment).capText,
                state: recorderCellState(for: assignment),
                isEnabled: appState.config[keyPath: assignment.enableKeyPath],
                accessibilityName: assignment.label,
                onPress: { toggleRecording(assignment) }
            )
            .disabled(pendingShortcut != nil && pendingShortcut?.target != assignment)
        }
    }

    private func recorderCellState(for assignment: ShortcutAssignment) -> ShortcutRecorderCell.CellState {
        if pendingShortcut?.target == assignment { return .saving }
        if recorder.target == assignment { return .recording(held: recorder.heldModifiers) }
        if recorder.target == nil, let previewRecording, previewRecording.recording == assignment {
            return .recording(held: previewRecording.held)
        }
        return .idle
    }

    /// The gray or amber line under a global shortcut: what to press while it records, a
    /// refused chord, or the message the last change left.
    private func detailLine(for assignment: ShortcutAssignment, definitions: [TranscriberSetting]) -> ShortcutsRowDetail? {
        if displayedRecording == assignment {
            if assignment == .dictation, recorder.requiresCombination {
                return .init(text: recorder.rejectedChord
                    ? "Toggle needs a modifier and another key. Try a different combination, or press Escape."
                    : "Press a modifier and another key to turn on Toggle. Escape cancels; your current setup stays.",
                             isWarning: recorder.rejectedChord)
            }
            if assignment == .dictation, recorder.rejectedChord {
                return .init(text: ShortcutHotkeyPolicy.dictationShortcutMessage, isWarning: true)
            }
            return .init(text: recordingPrompt(for: assignment), isWarning: false)
        }
        if let message = messages[assignment] {
            return .init(text: message, isWarning: true,
                         reviewAccess: permissionRequest(for: assignment, definitions: definitions))
        }
        if assignment == .dictation, !appState.config.enablePushToTalk {
            return .init(text: pushToTalkDisabledMessageText, isWarning: false)
        }
        return nil
    }

    private func permissionRequest(for assignment: ShortcutAssignment, definitions: [TranscriberSetting]) -> (() -> Void)? {
        TranscriberSettingControl.recoveryAction(forSettingID: assignment.enableSettingID,
                                            definitions: definitions, config: appState.config)
    }

    // MARK: - 5. OPTIONS

    private static let dictationModeDetail = "Dictation: hold to talk, or press once to start and again to stop"
    private static let handsFreeDetail = "Double-tap dictation, Quill or Computer Use to start; tap again to stop"
    private static let resetTitle = "Reset all shortcuts to defaults"

    /// The words each Options row is found by: its label and its gray detail.
    private var optionTexts: [String] {
        ["Recording mode " + Self.dictationModeDetail, "Hands-free mode " + Self.handsFreeDetail]
            + activationDelays.map { "Activation delay " + $0.title } + [Self.resetTitle]
    }

    /// Whether an Options row shows under the current search, by the same every-word rule as the table.
    private func optionMatches(_ text: String) -> Bool {
        search.split(whereSeparator: \.isWhitespace).allSatisfy {
            text.range(of: String($0), options: [.caseInsensitive, .diacriticInsensitive]) != nil
        }
    }

    private func optionsSection(definitions: [TranscriberSetting]) -> some View {
        // Permission grants can change availability without changing saved config.
        let _ = appState.interactionPermissionSnapshot
        return VStack(alignment: .leading, spacing: 0) {
            TranscriberListSectionHeader(title: "Options")
            if optionMatches("Recording mode " + Self.dictationModeDetail) {
            optionRow("Recording mode", detail: Self.dictationModeDetail) {
                TranscriberSettingControl(controller: controller, id: "dictation_activation",
                                     onShortcutCapture: prepareRecordingModeShortcut)
                    .frame(width: rem(200))
                    .help("Choose Press to toggle to record a modifier + key shortcut when needed.")
                    .disabled(!appState.config.enablePushToTalk || recordingTarget != nil || pendingShortcut != nil)
                    .opacity(appState.config.enablePushToTalk ? 1 : 0.55)
            }
            .id(FeatureTourTarget.dictationRecordingMode.rawValue)
            .featureTourTarget(.dictationRecordingMode)
            }
            if optionMatches("Hands-free mode " + Self.handsFreeDetail) {
                optionRow("Hands-free mode", detail: Self.handsFreeDetail) {
                    TranscriberSettingControl(controller: controller, id: "double_tap_dictation")
                        .fixedSize()
                }
            }
            ForEach(activationDelays.filter { optionMatches("Activation delay " + $0.title) }, id: \.title) { delay in
                optionRow("Activation delay", detail: delay.title) {
                    thresholdInput(value: delay.value, onChange: delay.onChange)
                }
            }
            if optionMatches(Self.resetTitle) {
                optionRow(Self.resetTitle, detail: nil) {
                    Button("Reset", action: resetAll)
                        .buttonStyle(.transcriber(.secondary))
                        .controlSize(TranscriberTheme.controlSize(.small))
                        .disabled(resetDisabled)
                }
            }
        }
        .environment(\.settingsGroupStyle, .form)
    }

    private struct ActivationDelay {
        let title: String
        let value: Int
        let onChange: (Int) -> Void
    }

    /// One delay per hold shortcut that is on; a toggle dictation has no hold to wait for.
    private var activationDelays: [ActivationDelay] {
        let config = appState.config
        var delays: [ActivationDelay] = []
        if config.enablePushToTalk, !config.isDictationCombinationToggle {
            delays.append(.init(title: "Dictation", value: config.hotkeyTriggerThresholdMS) { value in
                controller.updateConfig { $0.hotkeyTriggerThresholdMS = value }
            })
        }
        if config.enableQuilMode {
            delays.append(.init(title: "Quill", value: config.quilHotkeyTriggerThresholdMS) { value in
                controller.updateConfig { $0.quilHotkeyTriggerThresholdMS = value }
            })
        }
        if config.enableComputerUseHotkey {
            delays.append(.init(title: "Computer use command", value: config.computerUseHotkeyTriggerThresholdMS) { value in
                controller.updateConfig { $0.computerUseHotkeyTriggerThresholdMS = value }
            })
        }
        if config.enableMeetingRecordingHotkey {
            delays.append(.init(title: "Meeting recording", value: config.meetingRecordingHotkeyTriggerThresholdMS) { value in
                controller.updateConfig { $0.meetingRecordingHotkeyTriggerThresholdMS = value }
            })
        }
        return delays
    }

    private func optionRow(_ title: String, detail: String?, @ViewBuilder control: () -> some View) -> some View {
        HStack(spacing: ShortcutsViewMetrics.optionRowSpacing) {
            HStack(spacing: TranscriberTheme.spacing8) {
                Text(title)
                    .font(TranscriberTheme.font(size: TranscriberListMetrics.titleSize))
                    .foregroundStyle(TranscriberTheme.textPrimary)
                if let detail {
                    Text(detail)
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.listAsh)
                        .truncationMode(.tail)
                        .help(detail)
                }
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(minHeight: rem(ShortcutsTableMetrics.rowHeight))
            control()
                .padding(.vertical, TranscriberTheme.spacing6)
        }
        .padding(.horizontal, ShortcutsViewMetrics.rowHorizontalInset)
        .frame(minHeight: rem(ShortcutsTableMetrics.rowHeight))
    }

    private func thresholdInput(value: Int, onChange: @escaping (Int) -> Void) -> some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            ActivationDelayField(value: value, resetRevision: $activationDelayResetRevision, onCommit: onChange)
                .textFieldStyle(.plain)
                .font(TranscriberTheme.font(size: ShortcutsViewMetrics.delayFieldSize, weight: .medium, design: .monospaced))
                .foregroundStyle(TranscriberTheme.textPrimary)
                .multilineTextAlignment(.trailing)
                .frame(width: rem(56))
                .padding(.horizontal, TranscriberTheme.spacing8)
                .frame(height: rem(ShortcutsTableMetrics.recorderHeight))
                .background(TranscriberTheme.surfacePrimary)
                .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
                .overlay(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall).strokeBorder(TranscriberTheme.listBorder, lineWidth: 1))
            Text("ms")
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.listAsh)
        }
        .help("How long to hold the shortcut before it activates (\(HotkeyTriggerTiming.minThresholdMilliseconds)–\(HotkeyTriggerTiming.maxThresholdMilliseconds) ms).")
    }

    // MARK: - 6. ACTIONS, KEYS AND BAR

    private func actionBar(_ state: TableState) -> some View {
        let recording = displayedRecording
        let selectedIsConflict = state.entry?.id == state.conflictSummary.firstRowID
        let replacementTitle = selectedIsConflict ? state.conflictSummary.replacementTitle : nil
        // The footer counts the listed shortcut rows, not match occurrences, so its wording names
        // the rows it counts.
        return TranscriberActionBar(
            title: "Shortcuts",
            detail: recording != nil ? "Recording: press the new keys" : "\(state.order.count) shortcuts",
            toast: list.toast,
            // The Recording mode toggle capture keeps the current setup on Delete, so it offers no Clear.
            secondaryLabel: recording != nil && !recorder.requiresCombination ? "Clear" : nil,
            secondaryShortcut: recording != nil && !recorder.requiresCombination ? TranscriberShortcut(key: .delete) : nil,
            onSecondary: { if let recording { clearShortcut(recording) } },
            primaryLabel: recording == nil && state.entry?.assignment != nil ? (replacementTitle ?? "Record shortcut") : nil,
            onPrimary: { if let entry = state.entry { runPrimary(entry) } },
            onActions: {
                stopRecording()
                list.togglePanel(chrome: panelChrome)
            },
            onClose: recording != nil ? { stopRecording() } : nil,
            closeLabel: "Cancel",
            actionsShortcut: recording == nil ? MeetingsBottomEdge.actionsShortcut : nil
        )
    }

    private func handle(_ command: TranscriberListCommand, focus: TranscriberKeyRouting.Focus, state: TableState) -> Bool {
        if TranscriberContextMenuCoordinator.isAnyOpen { return false }
        if list.panel.isOpen {
            return list.handle(command, focus: focus, order: state.order, root: state.root,
                               chrome: panelChrome, query: $search) { _ in }
        }
        switch command {
        case .moveUp, .moveDown:
            guard !state.order.isEmpty else { return false }
            let next = TranscriberListSelection.moved(state.selection, in: state.order, by: command == .moveUp ? -1 : 1)
            list.selection = next
            list.scrollTarget = next
            return true
        case .activate:
            guard let entry = state.entry else { return false }
            runPrimary(entry)
            return true
        case .escape:
            switch ShortcutsEscapeOrder.action(isCapturing: recorder.target != nil, hasSearch: !search.isEmpty) {
            case .cancelCapture:
                stopRecording()
                return true
            case .clearSearch:
                search = ""
                return true
            case .none:
                return false
            }
        case .itemMenu:
            guard let entry = state.entry else { return false }
            list.selection = entry.id
            return TranscriberSecondaryClickRegistry.shared.trigger(itemID: entry.id)
        case .shortcut(let shortcut):
            if shortcut == MeetingsBottomEdge.actionsShortcut {
                list.togglePanel(chrome: panelChrome)
                return true
            }
            guard let action = TranscriberActionPanelLogic.action(for: shortcut, in: state.root) else { return false }
            list.run(action)
            return true
        }
    }

    /// Return or a click: a global shortcut starts recording; a fixed one says why it cannot.
    private func runPrimary(_ entry: ShortcutsTableEntry) {
        guard let assignment = entry.assignment else {
            list.showToast("\(entry.title) is a fixed shortcut")
            return
        }
        toggleRecording(assignment)
    }

    private func actionSections(_ entry: ShortcutsTableEntry?, definitions: [TranscriberSetting]) -> [TranscriberActionSection] {
        var sections: [TranscriberActionSection] = []
        if let entry, let assignment = entry.assignment {
            let config = appState.config
            let isOn = config[keyPath: assignment.enableKeyPath]
            var actions = [
                TranscriberAction(id: "record", title: "Record new shortcut", symbol: "record.circle", shortcut: .returnKey,
                             isEnabled: pendingShortcut == nil) { startRecording(assignment) },
                TranscriberAction(id: "reset", title: "Reset to default", symbol: "arrow.counterclockwise",
                             isEnabled: pendingShortcut == nil && config[keyPath: assignment.keyPath] != assignment.defaultHotkey) {
                    resetToDefault(assignment)
                },
                TranscriberAction(id: "enable", title: isOn ? "Turn off" : "Turn on", symbol: isOn ? "pause.circle" : "play.circle",
                             isEnabled: pendingShortcut == nil) { setEnabled(assignment, !isOn) },
            ]
            if let review = permissionRequest(for: assignment, definitions: definitions) {
                actions.append(TranscriberAction(id: "review-access", title: TranscriberSettingControl.reviewAccessTitle,
                                            symbol: "lock.shield", perform: review))
            }
            sections.append(TranscriberActionSection(id: "shortcut", title: entry.title, actions: actions))
        }
        let config = appState.config
        var screen = optionActions(config: config, definitions: definitions)
        if let conflict = ShortcutAssignment.tableOrder.first(where: {
            ShortcutConflictLogic.note(for: $0, config: config, menu: menu) != nil
        }) {
            screen.append(TranscriberAction(id: "show-conflict", title: "Show first conflict",
                                       symbol: "exclamationmark.triangle") { showRow(conflict) })
        }
        screen.append(TranscriberAction(id: "reset-all", title: "Reset all to defaults", symbol: "arrow.counterclockwise.circle",
                                   isEnabled: !resetDisabled, perform: resetAll))
        sections.append(TranscriberActionSection(id: "screen", title: "Shortcuts", actions: screen))
        sections.append(contentsOf: DashboardSidebarCommand.panelSections(dashboardSidebar))
        return sections
    }

    /// The Options rows that have no shortcut row of their own, so Command-K reaches them too:
    /// the dictation recording mode as a two-choice page and the hands-free switch.
    private func optionActions(config: AppConfig, definitions: [TranscriberSetting]) -> [TranscriberAction] {
        let idle = recordingTarget == nil && pendingShortcut == nil
        var actions: [TranscriberAction] = []
        if let mode = definitions.first(where: { $0.id == "dictation_activation" }) {
            let current = config.dictationCombinationActivation.rawValue
            let choices = mode.snapshot(config: config, source: .manualUI).choices.map { choice in
                TranscriberAction(id: "recording-mode-\(choice.id)", title: choice.label,
                             symbol: "keyboard", mark: choice.id == current ? .on : .off) {
                    pickRecordingMode(choice.id, setting: mode)
                }
            }
            actions.append(TranscriberAction(id: "recording-mode", title: "Recording mode", symbol: "record.circle",
                                        isEnabled: config.enablePushToTalk && idle,
                                        children: [TranscriberActionSection(id: "recording-mode", title: "Recording mode",
                                                                       actions: choices, kind: .radio)]))
        }
        let handsFree = config.enableDoubleTapDictation
        actions.append(TranscriberAction(id: "hands-free", title: handsFree ? "Turn off hands-free mode" : "Turn on hands-free mode",
                                    symbol: "hand.tap", isEnabled: idle) {
            applyOption("double_tap_dictation", value: handsFree ? "off" : "on")
        })
        return actions
    }

    /// The same path as the Recording mode menu: Press to toggle first records a modifier and a
    /// key when the dictation shortcut has none, and every other choice applies at once.
    private func pickRecordingMode(_ value: String, setting: TranscriberSetting) {
        guard value != appState.config.dictationCombinationActivation.rawValue else { return }
        if let target = setting.shortcutCapturePreparation(value) {
            prepareRecordingModeShortcut(target, value)
        } else {
            applyOption(setting.id, value: value)
        }
    }

    private func applyOption(_ id: String, value: String) {
        Task { @MainActor in
            do { try await controller.applySetting(id, value: value) }
            catch is CancellationError { return }
            catch { settingError = error.localizedDescription }
        }
    }

    // MARK: - 7. RECORDING

    private var recordingTarget: ShortcutAssignment? { recorder.target }

    /// The row drawn as recording: the recorder's, or the one a screenshot preview names.
    private var displayedRecording: ShortcutAssignment? { recorder.target ?? previewRecording?.recording }

    private func toggleRecording(_ target: ShortcutAssignment) {
        if recordingTarget == target {
            stopRecording()
        } else {
            startRecording(target)
        }
    }

    private func prepareRecordingModeShortcut(_ target: ShortcutAssignment, _ value: String) {
        guard target == .dictation, value == HotkeyMonitor.CombinationActivation.toggle.rawValue else { return }
        startRecording(.dictation, activateToggle: true)
    }

    /// Selects a global shortcut's row and scrolls to it. A search that hides the row is cleared
    /// first, and the row stays selected through that edit.
    private func showRow(_ target: ShortcutAssignment) {
        let rowID = "global-\(target.rawValue)"
        let config = appState.config
        let entry = ShortcutsTableLogic.entries(config: config, menu: menu).first { $0.id == rowID }
        let words = search.split(whereSeparator: \.isWhitespace).map(String.init)
        if let entry, !ShortcutsTableLogic.matches(entry, words: words, config: config) {
            heldSelection = rowID
            search = ""
        }
        list.selection = rowID
        list.scrollTarget = nil
        DispatchQueue.main.async { list.scrollTarget = rowID }
    }

    private func startRecording(_ target: ShortcutAssignment, activateToggle: Bool = false) {
        guard pendingShortcut == nil else { return }
        stopRecording()
        list.panel.close()
        // A capture started from Options may target a row a search hides or the page scrolled
        // past; show the row, since its cell and the line under it guide the capture.
        showRow(target)
        previewRecording = nil
        clearShortcutMessage(for: target)
        let failure = recorder.start(
            target,
            requiresCombination: activateToggle,
            acquire: { controller.beginShortcutCapture() },
            release: { controller.endShortcutCapture() },
            clear: activateToggle ? nil : { clearShortcut(target) },
            commit: { commitShortcut($0, for: target, activateToggle: activateToggle) }
        )
        if let failure {
            setShortcutMessage(failure, for: target)
        }
    }

    /// The captured shortcut shows immediately as "Saving…" and blocks further captures and
    /// Reset until the verified setter finishes; errors stay beside the shortcut.
    private func commitShortcut(_ config: HotkeyConfig, for target: ShortcutAssignment, activateToggle: Bool = false) {
        let commit = PendingShortcut(target: target, config: config)
        pendingShortcut = commit
        Task { @MainActor in
            defer { if pendingShortcut == commit { pendingShortcut = nil } }
            do {
                if activateToggle {
                    try await controller.applySetting("dictation_activation", value: "toggle", dictationToggleShortcut: config)
                } else {
                    try await controller.applySetting(target.settingID, value: ShortcutAssignment.value(for: config))
                }
                // A shortcut that is on shows the same fact as its conflict note; keep one.
                let isOn = appState.config[keyPath: target.enableKeyPath]
                setShortcutMessage(isOn ? nil : ShortcutHotkeyPolicy.commonGlobalShortcutWarning(for: config), for: target)
            } catch {
                setShortcutMessage(error.localizedDescription, for: target)
            }
        }
    }

    /// Reset to default saves the shipped key through the same verified setter as a recording.
    private func resetToDefault(_ target: ShortcutAssignment) {
        guard pendingShortcut == nil else { return }
        stopRecording()
        clearShortcutMessage(for: target)
        commitShortcut(target.defaultHotkey, for: target)
    }

    /// Delete while recording: a global shortcut cannot be left without keys, so clearing it
    /// turns it off, as its switch does.
    private func clearShortcut(_ target: ShortcutAssignment) {
        stopRecording()
        setEnabled(target, false)
    }

    private func setEnabled(_ target: ShortcutAssignment, _ enabled: Bool) {
        guard appState.config[keyPath: target.enableKeyPath] != enabled else { return }
        if enabled, let setting = presentationCatalog.definitions(for: controller).first(where: { $0.id == target.enableSettingID }),
           setting.snapshot(config: appState.config, source: .manualUI).unavailable["on"] != nil {
            if let request = setting.requestPermission { request() } else { settingError = setting.snapshot(config: appState.config, source: .manualUI).unavailable["on"] }
            return
        }
        Task { @MainActor in
            do { try await controller.applySetting(target.enableSettingID, value: enabled ? "on" : "off") }
            catch is CancellationError { return }
            catch { settingError = error.localizedDescription }
        }
    }

    private func displayedHotkey(for target: ShortcutAssignment) -> HotkeyConfig {
        if let pendingShortcut, pendingShortcut.target == target { return pendingShortcut.config }
        return appState.config[keyPath: target.keyPath]
    }

    private func recordingPrompt(for target: ShortcutAssignment) -> String {
        switch target {
        case .meetingRecording: "Press a key or modifier. Escape cancels, Delete clears."
        case .quil: "Press one key or a two-key shortcut. Escape cancels, Delete clears."
        case .dictation: "Press a modifier for Hold to talk, or a modifier and a key for Toggle. Escape cancels, Delete clears."
        case .computerUse: "Press a modifier key. Escape cancels, Delete clears."
        }
    }

    private func stopRecording() {
        recorder.cancel()
        previewRecording = nil
    }

    private func scrollToFeatureTourTarget(using proxy: ScrollViewProxy) {
        guard let target = appState.activeFeatureTourTarget,
              target == .computerUseShortcut || target == .dictationRecordingMode else { return }
        DispatchQueue.main.async {
            withAnimation(.easeInOut(duration: 0.2)) {
                proxy.scrollTo(target.rawValue, anchor: .center)
            }
        }
    }

    // MARK: - 8. MESSAGES AND RESET

    private var pushToTalkPermissionMessage: String {
        PushToTalkEnablementPolicy.PermissionProfile.resolved(
            for: appState.config.resolvedOnboardingUseCase
        ).missingPermissionsMessage
    }

    private var pushToTalkDisabledMessageText: String {
        appState.config.resolvedOnboardingUseCase.includesPushToTalk
            ? "Push to Talk is turned off."
            : "Dictation wasn’t enabled during setup."
    }

    private func reconcilePushToTalkState(
        permissions: OnboardingPermissionSnapshot? = nil
    ) {
        if let result = controller.reconcilePendingPushToTalkEnableIfReady(permissions: permissions) {
            switch result {
            case .alreadyEnabled, .enabled, .disabled:
                messages[.dictation] = nil
            case .needsPermissions:
                messages[.dictation] = pushToTalkPermissionMessage
            }
            return
        }

        guard appState.config.enablePushToTalk, let permissions else { return }
        let profile = PushToTalkEnablementPolicy.PermissionProfile.resolved(
            for: appState.config.resolvedOnboardingUseCase
        )
        if profile.hasRequiredPermissions(permissions) {
            if messages[.dictation] == profile.missingPermissionsMessage {
                messages[.dictation] = nil
            }
        } else if messages[.dictation] == nil
                    || messages[.dictation] == profile.missingPermissionsMessage {
            messages[.dictation] = profile.missingPermissionsMessage
        }
    }

    private func reconcileIndependentShortcutState() {
        let permissionMessage = ShortcutFeatureEnablementPolicy.missingPermissionsMessage
        let checks: [(ShortcutAssignment, Bool)] = [
            (.meetingRecording, appState.config.enableMeetingRecordingHotkey),
            (.computerUse, appState.config.enableComputerUseHotkey),
            (.quil, appState.config.enableQuilMode),
        ]
        for (target, isEnabled) in checks {
            if let message = controller.independentShortcutPermissionMessageIfNeeded(isEnabled: isEnabled) {
                messages[target] = message
            } else if messages[target] == permissionMessage {
                messages[target] = nil
            }
        }
    }

    private func clearShortcutMessage(for target: ShortcutAssignment) {
        setShortcutMessage(nil, for: target)
    }

    /// A message belongs to one shortcut. Clearing one clears them all, since a new recording
    /// makes the earlier results stale.
    private func setShortcutMessage(_ message: String?, for target: ShortcutAssignment) {
        if let message {
            messages[target] = message
        } else {
            messages = [:]
        }
    }

    private var resetDisabled: Bool {
        let config = appState.config
        return pendingShortcut != nil ||
            config.dictationHotkey == .default
                && config.dictationCombinationActivation == .pushToTalk
                && config.computerUseHotkey == .computerUseDefault
                && !config.enableComputerUseHotkey
                && config.quilHotkey == .quilDefault
                && !config.enableQuilMode
                && config.meetingRecordingHotkey == .meetingRecordingDefault
                && !config.enableMeetingRecordingHotkey
                && config.hotkeyTriggerThresholdMS == HotkeyTriggerTiming.defaultThresholdMilliseconds
                && config.computerUseHotkeyTriggerThresholdMS == HotkeyTriggerTiming.defaultThresholdMilliseconds
                && config.quilHotkeyTriggerThresholdMS == HotkeyTriggerTiming.defaultThresholdMilliseconds
                && config.meetingRecordingHotkeyTriggerThresholdMS == HotkeyTriggerTiming.defaultMeetingThresholdMilliseconds
    }

    private func resetAll() {
        activationDelayResetRevision += 1
        controller.resetShortcutDefaults()
        messages = [:]
    }
}

// MARK: - 2b. TABLE ROW
/// One 36 point line of the table: the action name, the shortcut cell with its amber note and
/// the scope, with an optional gray or amber line under it.
/// The line under a row: a hint while it records, or the message its last change left.
struct ShortcutsRowDetail {
    let text: String
    let isWarning: Bool
    var reviewAccess: (() -> Void)? = nil
    var replacementTitle: String? = nil
    var onReplace: (() -> Void)? = nil
}

struct ShortcutsTableRow<Shortcut: View>: View {

    let title: String
    let scope: String
    var availability: String = ""
    var availabilityKind: ShortcutAvailabilityKind = .off
    var availabilityHelp: String? = nil
    let isSelected: Bool
    let note: String?
    let detail: ShortcutsRowDetail?
    var rowAccessory: AnyView? = nil
    var reviewAccess: (() -> Void)? = nil
    var reviewAccessTitle: String? = nil
    var searchTerms: [String] = []
    let onSelect: () -> Void
    let onActivate: () -> Void
    @ViewBuilder let shortcut: () -> Shortcut
    @State private var isHovering = false

    /// The availability word's ink: the quiet list ink for Fixed and Off, primary for On, and
    /// the warning ink only when access blocks the shortcut.
    private var availabilityInk: Color {
        switch availabilityKind {
        case .fixed, .off: return TranscriberTheme.listAsh
        case .on: return TranscriberTheme.textPrimary
        case .blocked: return TranscriberTheme.warningText
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: rem(ShortcutsTableMetrics.columnGap)) {
                TranscriberSearchHighlight(title, terms: searchTerms)
                    .font(TranscriberTheme.font(size: TranscriberListMetrics.titleSize))
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(width: rem(ShortcutsTableMetrics.actionWidth), alignment: .leading)
                HStack(spacing: TranscriberTheme.spacing8) {
                    shortcut()
                    if let note {
                        Text("▲ \(note)")
                            .font(TranscriberTheme.metadataRegular())
                            .foregroundStyle(TranscriberTheme.warningText)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .help(note)
                            .accessibilityLabel("Conflict: \(note)")
                    }
                }
                .frame(width: rem(ShortcutsTableMetrics.shortcutWidth), alignment: .leading)
                Text(scope)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.listAsh)
                    .lineLimit(1)
                    .frame(width: rem(ShortcutsTableMetrics.scopeWidth), alignment: .leading)
                HStack(spacing: TranscriberTheme.spacing8) {
                    if !availability.isEmpty {
                        Text(availability)
                            .font(TranscriberTheme.caption())
                            .foregroundStyle(availabilityInk)
                            .lineLimit(1)
                            .help(availabilityHelp ?? availability)
                    }
                    if let reviewAccess {
                        TranscriberSettingControl.InlineRecoveryAction(
                            title: reviewAccessTitle ?? TranscriberSettingControl.reviewAccessTitle,
                            help: "Review access opens the missing permission for this shortcut", action: reviewAccess)
                    }
                    if let rowAccessory { rowAccessory }
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .frame(minHeight: rem(ShortcutsTableMetrics.rowHeight))
            if let detail {
                HStack(spacing: TranscriberTheme.spacing8) {
                    Text(detail.text)
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(detail.isWarning ? TranscriberTheme.warningText : TranscriberTheme.textSecondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    if let review = detail.reviewAccess {
                        TranscriberSettingControl.InlineRecoveryAction(
                            title: TranscriberSettingControl.reviewAccessTitle,
                            help: "Review access opens the missing permission for this shortcut", action: review)
                    }
                    Spacer(minLength: 0)
                    if let title = detail.replacementTitle, let onReplace = detail.onReplace {
                        Button(title, action: onReplace)
                            .buttonStyle(.transcriber(.secondary))
                            .controlSize(TranscriberTheme.controlSize(.small))
                            .fixedSize()
                    }
                }
                .padding(.bottom, TranscriberTheme.spacing8)
            }
        }
        .padding(.horizontal, ShortcutsViewMetrics.rowHorizontalInset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TranscriberSelectionPlate(isSelected: isSelected, isHovering: isHovering, radius: rem(7)))
        .contentShape(Rectangle())
        .onTapGesture(count: 2, perform: onActivate)
        .simultaneousGesture(TapGesture().onEnded { onSelect() })
        .onHover { isHovering = $0 }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}

// MARK: - 2c. RECORDER CELL
/// The key-cap recorder of a global shortcut, Raycast's hotkey field: one cap at rest, a
/// bordered field with a coral dot and the held modifiers while recording, a spinner while the
/// new keys save. A shortcut that is off keeps its keys, drawn dimmed and marked Off.
struct ShortcutRecorderCell: View {
    enum CellState: Equatable {
        case idle
        case recording(held: NSEvent.ModifierFlags)
        case saving
    }

    let capText: String
    let state: CellState
    let isEnabled: Bool
    let accessibilityName: String
    let onPress: () -> Void
    @State private var isHovering = false

    var body: some View {
        Button(action: onPress) {
            label
                .frame(height: rem(ShortcutsTableMetrics.recorderHeight))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
        .help(state == .idle ? "Click or press Return to record a new shortcut" : "Escape cancels, Delete clears")
        .accessibilityLabel(accessibilityName)
        .accessibilityValue(accessibilityValue)
        .accessibilityHint("Records a new shortcut")
    }

    @ViewBuilder
    private var label: some View {
        switch state {
        case .idle:
            HStack(spacing: TranscriberTheme.spacing8) {
                TranscriberKeyCap(glyph: capText)
                    .opacity(isEnabled ? 1 : 0.45)
                    .padding(ShortcutsViewMetrics.keyCapInset)
                    .background {
                        RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                            .fill(isHovering ? TranscriberTheme.backgroundHover : Color.clear)
                    }

            }
        case .recording(let held):
            HStack(spacing: TranscriberTheme.spacing6) {
                Circle()
                    .fill(TranscriberTheme.recording)
                    .frame(width: rem(7), height: rem(7))
                Text("Press keys…")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                ForEach(Self.glyphs(held), id: \.self) { glyph in
                    TranscriberKeyCap(glyph: glyph)
                }
            }
            .padding(.horizontal, TranscriberTheme.spacing8)
            .frame(height: rem(ShortcutsTableMetrics.recorderHeight))
            .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
            .overlay {
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall).strokeBorder(TranscriberTheme.textSecondary, lineWidth: 1)
            }
        case .saving:
            HStack(spacing: TranscriberTheme.spacing6) {
                ProgressView().controlSize(TranscriberTheme.controlSize(.mini))
                TranscriberKeyCap(glyph: capText)
                Text("Saving…")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
        }
    }

    /// The held modifiers as caps, in the macOS order.
    static func glyphs(_ flags: NSEvent.ModifierFlags) -> [String] {
        var glyphs: [String] = []
        if flags.contains(.function) { glyphs.append("fn") }
        if flags.contains(.control) { glyphs.append("⌃") }
        if flags.contains(.option) { glyphs.append("⌥") }
        if flags.contains(.shift) { glyphs.append("⇧") }
        if flags.contains(.command) { glyphs.append("⌘") }
        return glyphs
    }

    private var accessibilityValue: String {
        switch state {
        case .idle: isEnabled ? capText : "\(capText), off"
        case .recording: "Recording"
        case .saving: "Saving"
        }
    }
}

// MARK: - 2d. MENU SOURCE AND RENDER PREVIEW
/// The menu bar the table lists and checks for conflicts: the app's own when it is installed,
/// else the same menus built fresh, so a window drawn without the app still lists them.
@MainActor
enum ShortcutsMenuSource {
    private static let built = AppDelegate().standardMenus().mainMenu

    static var mainMenu: NSMenu {
        if let menu = NSApp?.mainMenu, !menu.items.isEmpty { return menu }
        return built
    }
}

/// A state the screenshot reference draws the page in: a search, a selection and a row shown
/// recording with some modifiers held. The app always starts with none.
struct ShortcutsRenderPreview: Equatable {
    var query = ""
    var selection: String?
    var recording: ShortcutAssignment?
    var held: NSEvent.ModifierFlags = []
}

private struct ShortcutsRenderPreviewKey: EnvironmentKey {
    static let defaultValue: ShortcutsRenderPreview? = nil
}

extension EnvironmentValues {
    var shortcutsRenderPreview: ShortcutsRenderPreview? {
        get { self[ShortcutsRenderPreviewKey.self] }
        set { self[ShortcutsRenderPreviewKey.self] = newValue }
    }
}

// MARK: - 3. ACTIVATION DELAY DRAFT
/// Keep an editable draft so intermediate values (including an empty field)
/// never change the saved shortcut timing.
struct ActivationDelayDraft {
    var text: String

    private(set) var resetRevision: Int

    init(value: Int, resetRevision: Int = 0) {
        text = String(value)
        self.resetRevision = resetRevision
    }

    mutating func commit(fallback: Int, resetRevision: Int = 0) -> Int {
        // A reset may remove this field before its onChange callback runs.
        // Never let a late blur/disappearance commit undo that reset.
        guard self.resetRevision == resetRevision else {
            self = Self(value: fallback, resetRevision: resetRevision)
            return fallback
        }
        let value = HotkeyTriggerTiming.clampedMilliseconds(
            Int(text.trimmingCharacters(in: .whitespacesAndNewlines)) ?? fallback
        )
        text = String(value)
        return value
    }
}

// MARK: - 4. ACTIVATION DELAY FIELD
private struct ActivationDelayField: View {
    let value: Int
    let onCommit: (Int) -> Void
    @Binding var resetRevision: Int
    @State private var draft: ActivationDelayDraft
    @FocusState private var focused: Bool

    init(value: Int, resetRevision: Binding<Int>, onCommit: @escaping (Int) -> Void) {
        self.value = value
        self.onCommit = onCommit
        _resetRevision = resetRevision
        _draft = State(initialValue: ActivationDelayDraft(value: value, resetRevision: resetRevision.wrappedValue))
    }

    var body: some View {
        TextField("", text: $draft.text)
            .focused($focused)
            // A focused field shows only its caret, never a focus ring.
            .focusEffectDisabled()
            .accessibilityLabel("Activation delay in milliseconds")
            .onSubmit(commit)
            .onChange(of: focused) { _, focused in
                if !focused { commit() }
            }
            .onChange(of: value) { _, value in
                if !focused { draft = ActivationDelayDraft(value: value, resetRevision: resetRevision) }
            }
            .onChange(of: resetRevision) { _, revision in
                draft = ActivationDelayDraft(value: value, resetRevision: revision)
            }
            .onDisappear { commit() }
    }

    private func commit() {
        let committed = draft.commit(fallback: value, resetRevision: resetRevision)
        if committed != value { onCommit(committed) }
    }
}
// MARK: - SHORTCUTS VIEW METRICS
/// Unzoomed lengths and the monospaced delay field size for the shortcuts page. The theme applies
/// the window zoom when it builds a font or reads a length.
private enum ShortcutsViewMetrics {
    static let delayFieldSize: CGFloat = 12

    static var emptyStateTopInset: CGFloat { rem(40) }
    static var optionRowSpacing: CGFloat { rem(10) }
    static var rowHorizontalInset: CGFloat { rem(10) }
    static var keyCapInset: CGFloat { rem(2) }
}
