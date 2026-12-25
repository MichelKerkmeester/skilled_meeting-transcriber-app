// ───────────────────────────────────────────────────────────────
// MODULE: Shortcuts View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import SwiftUI
import AppKit
import TranscriberCore

// MARK: - 2. SHORTCUTS VIEW
/// Every shortcut of the app in one table, as Raycast's hotkey settings draw it: the Settings
/// page's search field filters it by action, area, scope or key, the rows are grouped by area, the
/// five global shortcuts have a key-cap recorder, the fixed keys are marked as fixed, and the
/// switches and delays stand under Options. A click or Return records, Escape cancels and Delete
/// clears, and Command-K holds Reset to default and the rest.
struct ShortcutsView: View {
    let appState: AppState
    let controller: TranscriberController
    var pageQuery: Binding<String>? = nil
    /// Puts the caret in the page's field, unless a recording holds the keys.
    var focusSearch: @MainActor () -> Void = {}
    /// The settings that match the page's query, listed under the matching shortcuts.
    var settingsMatches: SettingsSectionMatches? = nil
    /// The dashboard sidebar the Command-K panel offers to show or hide. Absent outside the
    /// dashboard, so a page drawn on its own lists no sidebar row.
    @Environment(DashboardSidebarPresentation.self) private var dashboardSidebar: DashboardSidebarPresentation?
    @Environment(\.shortcutsRenderPreview) private var renderPreview
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.settingsKeyOwner) private var keyOwner
    @Environment(\.settingsSectionFocusRequest) private var sectionFocusRequest
    @State private var presentationCatalog = SettingsPresentationCatalog()
    @State private var permissionMonitoringClientID = UUID()
    @State private var activationDelayResetRevision = 0
    @State private var recorder = HotkeyShortcutRecorder()
    @State private var messages: [ShortcutAssignment: String] = [:]
    @State private var pendingShortcut: PendingShortcut?
    @State private var list = ActivityListModel()
    /// What the table decides from the page width, kept so a resize step inside one class and
    /// one whole point writes nothing and builds no row again.
    @State private var widthDecisions = ShortcutsTableWidthDecisions.decided(width: 0)
    /// The query of a view drawn on its own, which brings its own field.
    @State private var ownQuery = ""
    private var search: String {
        get { queryBinding.wrappedValue }
        nonmutating set { queryBinding.wrappedValue = newValue }
    }
    private var queryBinding: Binding<String> { pageQuery ?? $ownQuery }
    /// The row to keep selected when the screen itself clears the search to show it.
    @State private var heldSelection: String?
    @State private var previewRecording: ShortcutsRenderPreview?
    @State private var settingError: String?
    /// The saved sidebar order. A drag renumbers the View menu, so the page reads the menu again.
    @AppStorage(SidebarOrder.preferenceKey) private var savedSidebarOrder = ""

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
        /// The row count without a search, or nil while nothing filters the table.
        let unfilteredCount: Int?
        /// The settings definitions shared by the rows, the panel and the controls.
        let definitions: [TranscriberSetting]
        /// The grants, read once for the page. Until the window has its own reading, each read
        /// asks the system, which every row would otherwise wait for.
        let permissions: OnboardingPermissionSnapshot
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
                          showsOptions: showsOptions,
                          unfilteredCount: search.allSatisfy(\.isWhitespace) ? nil : entries.count,
                          definitions: definitions,
                          permissions: appState.interactionPermissionSnapshot?.onboardingSnapshot
                              ?? controller.liveOnboardingPermissionSnapshot())
    }

    var body: some View {
        // Build once for this surface; Observation refreshes dynamic choices.
        let _ = appState.config
        let _ = savedSidebarOrder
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
        // As on Models, the page's one field filters the rows and only the chip is left above them.
        SettingsPageLayout(
            search: SettingsPageSearch(placeholder: "Search shortcuts…",
                                       accessibilityLabel: "Search shortcuts by action, area, scope or key",
                                       identifier: "shortcuts.search", text: queryBinding, scope: conflictChip(state))
        ) {
            if state.sections.isEmpty && !state.showsOptions {
                noResults
            } else {
                tableScroll(state, width: widthDecisions.width, narrow: widthDecisions.narrow,
                            compact: widthDecisions.compact, tight: widthDecisions.tight)
                    .onGeometryChange(for: ShortcutsTableWidthDecisions.self) { proxy in
                        ShortcutsTableWidthDecisions.decided(width: proxy.size.width)
                    } action: { decisions in
                        widthDecisions = decisions
                    }
                    // The breakpoints scale with the zoom, so a zoom step can cross one at an
                    // unchanged width.
                    .onChange(of: TranscriberTheme.zoom.factor) { _, factor in
                        widthDecisions = ShortcutsTableWidthDecisions.decided(width: widthDecisions.width, factor: factor)
                    }
            }
        }
        .preference(key: SettingsSectionMatchesNothingKey.self,
                    value: !search.isEmpty && state.sections.isEmpty && !state.showsOptions)
        .settingsSectionActions(state.root, capturesKeys: displayedRecording != nil)
        .settingsSectionBar(sectionBar(state))
        .transcriberKeyMonitor(isActive: recordingTarget == nil && keyOwner == .section) { command, focus in
            handle(command, focus: focus, state: state)
        }
        .onChange(of: search) { _, _ in
            list.selection = ShortcutsTableLogic.selectionAfterSearchEdit(
                current: list.selection, held: heldSelection, capturing: recorder.target != nil)
            heldSelection = nil
        }
        .onChange(of: sectionFocusRequest) { _, _ in focusSearch() }
        .onAppear {
            controller.beginInteractionPermissionMonitoring(clientID: permissionMonitoringClientID)
            // A reading that is already there is not reported as a change, so it is read here.
            reconcilePushToTalkState(permissions: appState.interactionPermissionSnapshot?.onboardingSnapshot)
            reconcileIndependentShortcutState()
            // A drawn search shows its words at rest rather than selected in a focused field.
            if renderPreview?.query.isEmpty ?? true { focusSearch() }
            if let renderPreview {
                if !renderPreview.query.isEmpty, renderPreview.query != search {
                    // Filling the field is an edit like any other, so the chosen row is held through it.
                    heldSelection = renderPreview.selection
                    search = renderPreview.query
                }
                list.selection = renderPreview.selection
                previewRecording = renderPreview.recording == nil && renderPreview.saving == nil ? nil : renderPreview
                // A drawn capture scrolls its row whole into view, so the prompt and the saving word show.
                if renderPreview.recording != nil || renderPreview.saving != nil, let selection = renderPreview.selection {
                    list.scrollTarget = selection
                }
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
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in stopRecording() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { notification in
            recorder.windowDidResignKey(notification.object as? NSWindow)
        }
    }

    // MARK: - 3. CONFLICT CHIP AND HEADER

    /// The count of taken keys. One starts its replacement, and several visit each row in turn.
    private func conflictChip(_ state: TableState) -> AnyView? {
        let summary = state.conflictSummary
        guard let target = ShortcutConflictLogic.nextConflict(
            after: state.entry?.assignment, in: summary.assignments
        ) else { return nil }
        let startsReplacement = summary.assignments.count == 1
        let title = target.tableTitle(dictationToggles: appState.config.isDictationCombinationToggle)
        // A search that matches nothing dims the chip: it would jump to rows the filter hides.
        let offersJump = search.isEmpty || !state.order.isEmpty
        let ink = offersJump ? TranscriberTheme.warningText : TranscriberTheme.textTertiary
        return AnyView(
            Button {
                if startsReplacement {
                    startRecording(target)
                } else {
                    showRow(target)
                }
            } label: {
                HStack(spacing: TranscriberTheme.spacing6) {
                    TranscriberIcon(.warning, size: TranscriberTheme.glyphSmall, weight: .state)
                        .foregroundStyle(ink)
                    Text(state.conflictSummary.label)
                        .font(TranscriberTheme.captionMedium())
                        .foregroundStyle(ink)
                    TranscriberIcon(.caretRight, size: TranscriberTheme.glyphSmall)
                        .foregroundStyle(ink)
                }
                .padding(.horizontal, TranscriberTheme.spacing8)
                .frame(minHeight: rem(TranscriberControlSize.compact.height))
                .background(ink.opacity(TranscriberTheme.warningTintRest), in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
                .overlay {
                    RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                        .strokeBorder(offersJump ? TranscriberTheme.warningBorder : TranscriberTheme.listBorder, lineWidth: 1)
                }
            }
            .buttonStyle(.plain)
            .fixedSize()
            .disabled(!offersJump)
            .help(startsReplacement ? "Replace shortcut for \(title)" : "Show the next shortcut whose keys are already taken")
            .accessibilityLabel(startsReplacement
                ? "Replace shortcut for \(title), \(summary.label)"
                : "Show next conflict, \(summary.label)")
            .accessibilityIdentifier("shortcuts.conflicts")
        )
    }

    /// No shortcut for this search, over the whole page and without column headings over nothing.
    private var noResults: some View {
        TranscriberEmptyState(symbol: "magnifyingglass", title: "No matching shortcuts",
                              detail: "Try the name of an action, its area or its keys.") {
            Button {
                search = ""
                focusSearch()
            } label: {
                TranscriberButtonLabel("Clear search")
            }
            .buttonStyle(.transcriber(.secondary, size: .regular))
        }
        .padding(.horizontal, rem(TranscriberPageGrid.gutter))
        .transcriberEmptyPlacement()
    }

    private struct ShortcutsColumnHeader: View {
        let narrow: Bool
        let compact: Bool
        let tight: Bool

        var body: some View {
            HStack(spacing: rem(ShortcutsTableMetrics.columnGap)) {
                label("Action")
                    .modifier(ShortcutsActionColumn(narrow: narrow, compact: compact))
                label("Shortcut")
                    .modifier(ShortcutsKeyColumn(tight: tight))
                // The compact row names its scope under the action, so the column has no heading.
                if !compact {
                    label("Scope")
                        .frame(width: narrow ? nil : rem(ShortcutsTableMetrics.scopeWidth), alignment: .leading)
                }
                // In the tight form the word is wider than the switch column and runs back into
                // the free room of the shortcut column rather than being cut.
                label("Availability")
                    .fixedSize()
                    .modifier(ShortcutsAvailabilityColumn(compact: compact, tight: tight))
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

    private func tableScroll(_ state: TableState, width: CGFloat, narrow: Bool, compact: Bool,
                             tight: Bool) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                // A plain stack: the whole table is one block of rows, so a lazy stack saves
                // nothing and leaves the page blank after a jump to its end.
                VStack(alignment: .leading, spacing: 0) {
                    tableBlock(state, narrow: narrow, compact: compact, tight: tight)
                    // Options have no columns and stand after the block, which takes the column
                    // headings away with it.
                    if state.showsOptions {
                        optionsSection(definitions: state.definitions, showsDivider: !state.sections.isEmpty)
                            .padding(.horizontal, TranscriberTheme.spacing6)
                            .padding(.bottom, TranscriberTheme.spacing16)
                    }
                    // Matching settings have no columns either, and follow in the same list.
                    if let settingsMatches {
                        settingsMatches.content(min(width, rem(TranscriberPageGrid.wideColumn))
                                                - 2 * TranscriberTheme.spacing16)
                            .padding(.horizontal, TranscriberTheme.spacing16)
                            .padding(.bottom, TranscriberTheme.spacing12)
                    }
                }
                // A wide window keeps a switch near its name: the table stops growing, centred.
                .frame(maxWidth: rem(TranscriberPageGrid.wideColumn))
                .frame(maxWidth: .infinity)
            }
            // One size of switch in the table and under Options, the size of the settings rows.
            .environment(\.settingsGroupStyle, .form)
            .onAppear { scrollToFeatureTourTarget(using: proxy) }
            .onChange(of: appState.activeFeatureTourTarget) { _, _ in scrollToFeatureTourTarget(using: proxy) }
            .onChange(of: list.scrollTarget) { _, target in
                guard let target else { return }
                withAnimation(TranscriberMotion.animation(TranscriberMotion.navigation, reduceMotion: reduceMotion)) {
                    proxy.scrollTo(target)
                }
            }
            .onChange(of: settingsMatches?.targetID) { _, target in
                if let target { proxy.scrollTo(target) } else if let row = state.selection { proxy.scrollTo(row) }
            }
            // A row picked with the pointer takes the keys back from the settings.
            .onChange(of: list.selection) { settingsMatches?.cursor.wrappedValue = nil }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// The rows under their column headings. The headings ride in the scroll view so they share
    /// the rows' width when a scroll bar takes room, stay at the top while the rows scroll under
    /// them, and leave with the last row.
    private func tableBlock(_ state: TableState, narrow: Bool, compact: Bool, tight: Bool) -> some View {
        let headerHeight = rem(ShortcutsTableMetrics.headerHeight)
        return tableRows(state, narrow: narrow, compact: compact, tight: tight)
            .padding(.horizontal, TranscriberTheme.spacing6)
            .padding(.top, headerHeight + TranscriberTheme.spacing4)
            .padding(.bottom, TranscriberTheme.spacing12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .top) {
                ShortcutsColumnHeader(narrow: narrow, compact: compact, tight: tight)
                    // As tall as the block, so the offset knows where the block starts and ends.
                    .frame(maxHeight: .infinity, alignment: .top)
                    .visualEffect { content, proxy in
                        content.offset(y: ShortcutsTableLogic.pinnedHeaderOffset(
                            blockTop: proxy.frame(in: .scrollView).minY,
                            blockHeight: proxy.size.height,
                            headerHeight: headerHeight))
                    }
            }
    }

    private func tableRows(_ state: TableState, narrow: Bool, compact: Bool, tight: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(state.sections.enumerated()), id: \.element.id) { index, section in
                TranscriberListSectionHeader(
                    title: section.area.rawValue, style: .prominent, showsDivider: index > 0
                )
                if ShortcutsTableLogic.showsPageNumberNote(section) {
                    Text(ShortcutsTableLogic.pageNumberNote)
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .padding(.horizontal, ShortcutsViewMetrics.rowHorizontalInset)
                        .padding(.bottom, TranscriberTheme.spacing4)
                }
                ForEach(section.entries) { entry in
                    row(entry, state: state, narrow: narrow, compact: compact, tight: tight)
                        .id(entry.id)
                }
            }
        }
    }

    @ViewBuilder
    private func row(_ entry: ShortcutsTableEntry, state: TableState, narrow: Bool, compact: Bool,
                     tight: Bool) -> some View {
        let selected = state.selection == entry.id && settingsMatches?.cursor.wrappedValue == nil
        let assignment = entry.assignment
        let competitor = assignment.flatMap {
            ShortcutConflictLogic.fixedCompetitor(for: $0, config: appState.config, menu: menu)
        }
        let rowState = ShortcutRowStateLogic.state(
            for: entry, config: appState.config, definitions: state.definitions, permissions: state.permissions,
            conflictNote: assignment.flatMap { displayedRecording == $0 ? nil : state.conflicts[$0] },
            replacementTitle: competitor == nil ? nil : "Replace shortcut")
        // The button joins the conflict sentence on the selected row.
        let offersReplace = selected && displayedRecording == nil && rowState.replacementTitle != nil
        let detail: ShortcutsRowDetail? = {
            // The conflict sentence stands under every conflicted row, selected or not, and never
            // yields to the explanation the row already carries.
            let sentence = assignment.flatMap { assignment -> String? in
                guard rowState.conflictNote != nil, displayedRecording != assignment else { return nil }
                return competitor.map({ competitor in competitor.sentence })
                    ?? ShortcutConflictLogic.sentence(for: assignment, config: appState.config, menu: menu)
            }
            let line = assignment.flatMap { detailLine(for: $0, definitions: state.definitions) }
            let gate = assignment.flatMap { assignment in
                state.definitions.first { $0.id == assignment.enableSettingID }?.permissionGate?(appState.config)
            }
            let repeatsWord = line.map {
                ShortcutsRowDetail.repeatsBlockedWord($0.text, state: rowState, gate: gate, permissions: state.permissions)
            } == true
            if !repeatsWord, var line {
                // The row itself already offers Review access.
                if rowState.offersRecovery { line.reviewAccess = nil }
                line.conflictSentence = sentence
                if offersReplace, sentence != nil, let assignment {
                    line.replacementTitle = rowState.replacementTitle
                    line.onReplace = { startRecording(assignment) }
                }
                return line
            }
            guard let sentence, let assignment else { return nil }
            return ShortcutsRowDetail(text: sentence, isWarning: true,
                                      replacementTitle: offersReplace ? rowState.replacementTitle : nil,
                                      onReplace: offersReplace ? { startRecording(assignment) } : nil)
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
            narrow: narrow,
            compact: compact,
            tight: tight,
            forceHover: renderPreview?.hover == entry.id,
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
            onClose: { focusSearch() }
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
            // The availability column says Fixed, so the key cap stands alone here.
            TranscriberShortcutHint(shortcut: shortcut)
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
        if let previewRecording, previewRecording.saving == assignment { return .saving }
        return .idle
    }

    /// The gray or amber line under a global shortcut: what to press while it records, a
    /// refused chord, or the message the last change left.
    private func detailLine(for assignment: ShortcutAssignment, definitions: [TranscriberSetting]) -> ShortcutsRowDetail? {
        if displayedRecording == assignment {
            if assignment == .dictation, recorder.requiresCombination {
                return .init(text: recorder.rejectedChord
                    ? "Toggle needs a modifier and another key. Try a different combination, or press Escape."
                    : "Press a modifier and another key to turn on Toggle. Escape cancels and keeps your current setup.",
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
    private static let handsFreeDetail = "Double-tap dictation, Quill or Computer Use to start, and tap again to stop"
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

    private func optionsSection(definitions: [TranscriberSetting], showsDivider: Bool) -> some View {
        // Permission grants can change availability without changing saved config.
        let _ = appState.interactionPermissionSnapshot
        return VStack(alignment: .leading, spacing: 0) {
            TranscriberListSectionHeader(title: "Options", style: .prominent, showsDivider: showsDivider)
            if optionMatches("Recording mode " + Self.dictationModeDetail) {
            optionRow("Recording mode", detail: Self.dictationModeDetail) {
                TranscriberSettingControl(controller: controller, id: "dictation_activation",
                                     onShortcutCapture: prepareRecordingModeShortcut)
                    .frame(width: rem(ShortcutsTableMetrics.optionControlWidth))
                    .help("Choose Press to toggle to record a modifier + key shortcut when needed.")
                    // The disabled control draws its own disabled ink, so it is not dimmed again.
                    .disabled(!appState.config.enablePushToTalk || recordingTarget != nil || pendingShortcut != nil)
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
                    Button(action: resetAll) { TranscriberButtonLabel("Reset") }
                        .buttonStyle(.transcriber(.secondary, size: .regular))
                        .disabled(resetDisabled)
                }
            }
        }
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
            // The explanation reads under its label, as in a settings row, and wraps whole.
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                Text(title)
                    .font(TranscriberTheme.font(size: TranscriberListMetrics.titleSize))
                    .foregroundStyle(TranscriberTheme.textPrimary)
                if let detail {
                    Text(detail)
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, TranscriberTheme.spacing6)
            control()
                .padding(.vertical, TranscriberTheme.spacing4)
        }
        .padding(.horizontal, ShortcutsViewMetrics.rowHorizontalInset)
        .frame(minHeight: rem(detail == nil ? ShortcutsTableMetrics.rowHeight : ShortcutsTableMetrics.optionRowHeight))
    }

    private func thresholdInput(value: Int, onChange: @escaping (Int) -> Void) -> some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            ActivationDelayField(value: value, resetRevision: $activationDelayResetRevision, onCommit: onChange)
                .textFieldStyle(.plain)
                .font(TranscriberTheme.font(size: ShortcutsViewMetrics.delayFieldSize, weight: .medium, design: .monospaced))
                .foregroundStyle(TranscriberTheme.textPrimary)
                .multilineTextAlignment(.trailing)
                .frame(width: rem(ShortcutsViewMetrics.delayFieldWidth))
                .padding(.horizontal, TranscriberTheme.spacing8)
                .frame(height: rem(TranscriberControlSize.regular.height))
                .background(TranscriberTheme.surfacePrimary)
                .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
                .overlay(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall).strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1))
            Text("ms")
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.listAsh)
        }
        .help("How long to hold the shortcut before it activates (\(HotkeyTriggerTiming.minThresholdMilliseconds)–\(HotkeyTriggerTiming.maxThresholdMilliseconds) ms).")
    }

    // MARK: - 6. ACTIONS, KEYS AND BAR

    /// What the Settings page draws in its one bar for this table: the row count, the selected
    /// shortcut's Record action, and Clear and Cancel while a key is being recorded.
    private func sectionBar(_ state: TableState) -> SettingsSectionBar {
        let recording = displayedRecording
        let selectedIsConflict = state.entry?.id == state.conflictSummary.firstRowID
        let replacementTitle = selectedIsConflict ? state.conflictSummary.replacementTitle : nil
        // With no row matched the bar still offers to record the first shortcut and show its row.
        let offersRecord = recording == nil && (state.entry == nil || state.entry?.assignment != nil)
        // The count is of the listed shortcut rows, not of match occurrences.
        return ShortcutsTableLogic.sectionBar(
            count: state.order.count,
            total: state.unfilteredCount,
            isRecording: recording != nil,
            // The Recording mode toggle capture keeps the current setup on Delete, so it offers no Clear.
            offersClear: recording != nil && !recorder.requiresCombination,
            primaryLabel: offersRecord ? (replacementTitle ?? "Record shortcut") : nil,
            toast: list.toast,
            perform: run
        )
    }

    /// A press on the page's bar. It reads the table as it is now, since an equal bar is not sent again.
    private func run(_ command: SettingsSectionBar.Command) {
        switch command {
        case .primary:
            let definitions = presentationCatalog.definitions(for: controller)
            let state = tableState(definitions: definitions)
            if let entry = state.entry {
                runPrimary(entry)
            } else if let first = ShortcutAssignment.tableOrder.first {
                // No row matches the search. Record starts the first shortcut and shows its row.
                startRecording(first)
            }
        case .secondary:
            if let recording = displayedRecording { clearShortcut(recording) }
        case .cancel:
            stopRecording()
        case .toastAction:
            break
        }
    }

    private func handle(_ command: TranscriberListCommand, focus: TranscriberKeyRouting.Focus, state: TableState) -> Bool {
        if TranscriberContextMenuCoordinator.isAnyOpen { return false }
        if command == .shortcut(MeetingsBottomEdge.askShortcut) {
            controller.showMeetingChatIndex()
            return true
        }
        // The Settings page owns the Actions key.
        if command == .shortcut(MeetingsBottomEdge.actionsShortcut) { return false }
        // Past the last shortcut the arrows go on into the settings listed under the table.
        if let settingsMatches,
           let step = settingsMatches.step(for: command, onLastRow: state.selection == state.order.last) {
            switch step {
            case .move(let index): settingsMatches.cursor.wrappedValue = index
            case .open(let index): settingsMatches.open(index)
            case .leave: return false
            }
            return true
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
        var screen = [MeetingsActivityActions.ask(scope: .meetings) { controller.showMeetingChatIndex() }]
            + optionActions(config: config, definitions: definitions)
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
        // A capture started from Options may target a row a search hides or the page scrolled
        // past; show the row, since its cell and the line under it guide the capture.
        showRow(target)
        previewRecording = nil
        clearShortcutMessage(for: target)
        let failure = recorder.start(
            target,
            requiresCombination: activateToggle,
            acquire: { [recorder] in controller.beginShortcutCapture(onCancel: { recorder.cancel() }) },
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
            withAnimation(TranscriberMotion.animation(TranscriberMotion.reveal, reduceMotion: reduceMotion)) {
                proxy.scrollTo(target.rawValue, anchor: .center)
            }
        }
    }

    // MARK: - 8. MESSAGES AND RESET

    /// Hold to dictate reads the sentence of the other global rows, over the grants its own
    /// profile needs. Without a missing one to name it names them all.
    private func pushToTalkPermissionMessage(for permissions: OnboardingPermissionSnapshot?) -> String {
        let profile = PushToTalkEnablementPolicy.PermissionProfile.resolved(
            for: appState.config.resolvedOnboardingUseCase
        )
        let grants = ShortcutPermissionGate.pushToTalk(feature: "Push to Talk", profile: profile).grants
        let none = OnboardingPermissionSnapshot(microphone: false, accessibility: false, inputMonitoring: false,
                                                systemAudio: false, screenRecording: false)
        return permissions.flatMap {
            ShortcutFeatureEnablementPolicy.missingPermissionsMessage(for: $0, grants: grants)
        } ?? ShortcutFeatureEnablementPolicy.missingPermissionsMessage(for: none, grants: grants) ?? ""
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
                messages[.dictation] = pushToTalkPermissionMessage(
                    for: permissions ?? appState.interactionPermissionSnapshot?.onboardingSnapshot)
            }
            return
        }

        guard appState.config.enablePushToTalk, let permissions else { return }
        let profile = PushToTalkEnablementPolicy.PermissionProfile.resolved(
            for: appState.config.resolvedOnboardingUseCase
        )
        let namesGrants = messages[.dictation].map(ShortcutFeatureEnablementPolicy.isMissingPermissionsMessage) ?? false
        if profile.hasRequiredPermissions(permissions) {
            if namesGrants { messages[.dictation] = nil }
        } else if messages[.dictation] == nil || namesGrants {
            messages[.dictation] = pushToTalkPermissionMessage(for: permissions)
        }
    }

    private func reconcileIndependentShortcutState() {
        let permissionMessage = appState.interactionPermissionSnapshot.flatMap {
            ShortcutFeatureEnablementPolicy.missingPermissionsMessage(for: $0.onboardingSnapshot)
        }
        let checks: [(ShortcutAssignment, Bool)] = [
            (.meetingRecording, appState.config.enableMeetingRecordingHotkey),
            (.computerUse, appState.config.enableComputerUseHotkey),
            (.quil, appState.config.enableQuilMode),
        ]
        for (target, isEnabled) in checks {
            if controller.independentShortcutPermissionMessageIfNeeded(isEnabled: isEnabled) != nil,
               let permissionMessage {
                messages[target] = permissionMessage
            } else if let shown = messages[target],
                      ShortcutFeatureEnablementPolicy.isMissingPermissionsMessage(shown) {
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
/// The line under a row: a hint while it records, or the message its last change left.
struct ShortcutsRowDetail {
    let text: String
    let isWarning: Bool
    var reviewAccess: (() -> Void)? = nil
    var replacementTitle: String? = nil
    var onReplace: (() -> Void)? = nil
    /// A conflict sentence that stands under the explanation, not instead of it.
    var conflictSentence: String? = nil

    /// With one grant missing, the blocked word beside Review access already names what the
    /// permission sentence would. A row that is off, or short of several grants, keeps it.
    static func repeatsBlockedWord(_ message: String, state: ShortcutRowState, gate: ShortcutPermissionGate?,
                                   permissions: OnboardingPermissionSnapshot) -> Bool {
        guard state.kind == .blocked, state.offersRecovery,
              ShortcutFeatureEnablementPolicy.isMissingPermissionsMessage(message),
              let gate else { return false }
        return gate.grants.filter { !$0.isHeld(in: permissions) }.count == 1
    }
}

/// One 36 point line of the table: the action name, the shortcut cell with its amber mark and
/// the scope, with an optional gray or amber line under it.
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
    /// A narrow page: a shorter action column, and a scope column as wide as its word.
    var narrow = false
    /// The narrowest page: the scope under the action, and the reason always on its own line.
    var compact = false
    /// A compact page with little width left: closer key and availability columns.
    var tight = false
    /// Draws the row as the pointer would leave it, for a picture. The app never sets it.
    var forceHover = false
    let onSelect: () -> Void
    let onActivate: () -> Void
    let shortcut: () -> Shortcut
    @State private var isHovering = false

    init(title: String, scope: String, availability: String = "", availabilityKind: ShortcutAvailabilityKind = .off,
         availabilityHelp: String? = nil, isSelected: Bool, note: String?, detail: ShortcutsRowDetail?,
         rowAccessory: AnyView? = nil, reviewAccess: (() -> Void)? = nil, reviewAccessTitle: String? = nil,
         searchTerms: [String] = [], narrow: Bool = false, compact: Bool = false, tight: Bool = false,
         forceHover: Bool = false, onSelect: @escaping () -> Void, onActivate: @escaping () -> Void,
         @ViewBuilder shortcut: @escaping () -> Shortcut) {
        self.title = title
        self.scope = scope
        self.availability = availability
        self.availabilityKind = availabilityKind
        self.availabilityHelp = availabilityHelp
        self.isSelected = isSelected
        self.note = note
        self.detail = detail
        self.rowAccessory = rowAccessory
        self.reviewAccess = reviewAccess
        self.reviewAccessTitle = reviewAccessTitle
        self.searchTerms = searchTerms
        self.narrow = narrow
        self.compact = compact
        self.tight = tight
        self.forceHover = forceHover
        self.onSelect = onSelect
        self.onActivate = onActivate
        self.shortcut = shortcut
    }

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
            if compact {
                columns(showsReason: !needsRoom)
                if needsRoom { reasonLine }
            } else if needsRoom {
                // The reason stays in its column while it fits, else it takes a line of its own
                // rather than being cut. Beside an open pane or a side list any page can be short.
                ViewThatFits(in: .horizontal) {
                    columns(showsReason: true)
                    VStack(alignment: .leading, spacing: 0) {
                        columns(showsReason: false)
                        reasonLine
                    }
                }
            } else {
                columns(showsReason: true)
            }
            if let detail {
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                    HStack(spacing: TranscriberTheme.spacing8) {
                        Text(detail.text)
                            .font(TranscriberTheme.caption())
                            .foregroundStyle(detail.isWarning ? TranscriberTheme.warningText : TranscriberTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                        if let review = detail.reviewAccess {
                            TranscriberSettingControl.InlineRecoveryAction(
                                title: TranscriberSettingControl.reviewAccessTitle,
                                help: "Review access opens the missing permission for this shortcut", action: review)
                        }
                        Spacer(minLength: 0)
                        if detail.conflictSentence == nil { replaceButton(detail) }
                    }
                    if let sentence = detail.conflictSentence {
                        HStack(spacing: TranscriberTheme.spacing8) {
                            Text(sentence)
                                .font(TranscriberTheme.caption())
                                .foregroundStyle(TranscriberTheme.warningText)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 0)
                            replaceButton(detail)
                        }
                    }
                }
                .padding(.bottom, TranscriberTheme.spacing8)
            }
        }
        .padding(.horizontal, ShortcutsViewMetrics.rowHorizontalInset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TranscriberSelectionPlate(isSelected: isSelected, isHovering: isHovering || forceHover, radius: rem(7)))
        .contentShape(Rectangle())
        .onTapGesture(count: 2, perform: onActivate)
        .simultaneousGesture(TapGesture().onEnded { onSelect() })
        .onHover { isHovering = $0 }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    @ViewBuilder
    private func replaceButton(_ detail: ShortcutsRowDetail) -> some View {
        if let title = detail.replacementTitle, let onReplace = detail.onReplace {
            Button(action: onReplace) { TranscriberButtonLabel(title) }
                .buttonStyle(.transcriber(.secondary, size: .compact))
                .controlSize(.small)
                .fixedSize()
        }
    }

    /// Whether the end of the row holds more than a word and a switch.
    private var needsRoom: Bool { availabilityKind == .blocked || reviewAccess != nil }

    private var reasonLine: some View {
        HStack(spacing: TranscriberTheme.spacing8) { reason }
            .padding(.bottom, TranscriberTheme.spacing8)
    }

    /// The blocked word and its Review access button, in the column or on the line under the row.
    @ViewBuilder
    private var reason: some View {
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
    }

    private func columns(showsReason: Bool) -> some View {
        HStack(spacing: rem(ShortcutsTableMetrics.columnGap)) {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                TranscriberSearchHighlight(title, terms: searchTerms)
                    .font(TranscriberTheme.font(size: TranscriberListMetrics.titleSize))
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    // The narrow form wraps the action to two lines rather than cutting it to a stem.
                    .lineLimit(tight ? 3 : narrow ? 2 : 1)
                    .truncationMode(.tail)
                    .fixedSize(horizontal: false, vertical: narrow)
                    .help(title)
                if compact { scopeText }
            }
            .padding(.vertical, compact ? TranscriberTheme.spacing6 : 0)
            .modifier(ShortcutsActionColumn(narrow: narrow, compact: compact))
            HStack(spacing: TranscriberTheme.spacing8) {
                shortcut()
                if let note {
                    // The sentence stands under the row, so the column holds the mark alone.
                    TranscriberIcon(.warning, size: TranscriberTheme.glyphSmall, weight: .state, label: "Conflict: \(note)")
                        .foregroundStyle(TranscriberTheme.warningText)
                        .help(note)
                }
            }
            .modifier(ShortcutsKeyColumn(tight: tight))
            if !compact {
                scopeText
                    .frame(width: narrow ? nil : rem(ShortcutsTableMetrics.scopeWidth), alignment: .leading)
            }
            HStack(spacing: TranscriberTheme.spacing8) {
                if showsReason { reason }
                if let rowAccessory { rowAccessory }
            }
            .modifier(ShortcutsAvailabilityColumn(compact: compact, tight: tight))
        }
        .frame(minHeight: rem(ShortcutsTableMetrics.rowHeight))
    }

    private var scopeText: some View {
        Text(scope)
            .font(TranscriberTheme.caption())
            .foregroundStyle(TranscriberTheme.listAsh)
            .lineLimit(1)
    }
}

/// The width of the action column: fixed beside a scope column, the free room on a compact page.
private struct ShortcutsActionColumn: ViewModifier {
    let narrow: Bool
    let compact: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if compact {
            content.frame(maxWidth: .infinity, alignment: .leading)
        } else {
            content.frame(width: narrow ? rem(ShortcutsTableMetrics.narrowActionWidth) : rem(ShortcutsTableMetrics.actionWidth),
                          alignment: .leading)
        }
    }
}

/// The key column: room for a cap with its caret, or closed up to that on the narrowest page.
private struct ShortcutsKeyColumn: ViewModifier {
    let tight: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if tight {
            content.frame(width: rem(ShortcutsTableMetrics.tightShortcutWidth), alignment: .leading)
        } else {
            content.frame(width: rem(ShortcutsTableMetrics.shortcutWidth), alignment: .leading)
        }
    }
}

/// The end column. A compact page gives it a fixed width, so the key caps stay in one column.
private struct ShortcutsAvailabilityColumn: ViewModifier {
    let compact: Bool
    let tight: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if compact {
            content.frame(width: rem(tight ? ShortcutsTableMetrics.tightAvailabilityWidth
                                           : ShortcutsTableMetrics.compactAvailabilityWidth),
                          alignment: .trailing)
        } else {
            content.frame(maxWidth: .infinity, alignment: .trailing)
        }
    }
}

// MARK: - 2c. RECORDER CELL
/// The key-cap recorder of a global shortcut, Raycast's hotkey field: one cap at rest, a
/// bordered field with a coral dot and the held modifiers while recording, a spinner while the
/// new keys save. A shortcut that is off keeps its keys in full ink: the word and the switch say Off.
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

    init(capText: String, state: CellState, isEnabled: Bool, accessibilityName: String, onPress: @escaping () -> Void) {
        self.capText = capText
        self.state = state
        self.isEnabled = isEnabled
        self.accessibilityName = accessibilityName
        self.onPress = onPress
    }

    var body: some View {
        Button(action: onPress) {
            label
                .frame(height: rem(ShortcutsTableMetrics.recorderHeight))
                .contentShape(Rectangle())
        }
        .buttonStyle(ShortcutRecorderButtonStyle())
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
                    .padding(ShortcutsViewMetrics.keyCapInset)
                    .background {
                        RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                            .fill(isHovering ? TranscriberTheme.backgroundHover : Color.clear)
                    }
                // The caret marks the four keys that can be changed.
                TranscriberIcon(.caretDown, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .accessibilityHidden(true)
            }
            // The hover plate reaches out, so the cap starts on the line of the fixed caps.
            .padding(.leading, -ShortcutsViewMetrics.keyCapInset)
        case .recording(let held):
            HStack(spacing: TranscriberTheme.spacing6) {
                if Self.showsRecordingPrompt(held: held) {
                    Circle()
                        .fill(TranscriberTheme.recording)
                        .frame(width: rem(ShortcutsViewMetrics.recordingDotSize),
                               height: rem(ShortcutsViewMetrics.recordingDotSize))
                    Text("Press keys…")
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                } else {
                    ForEach(Self.heldCaps(held), id: \.self) { glyph in
                        TranscriberKeyCap(glyph: glyph)
                    }
                }
            }
            .fixedSize()
            .padding(.horizontal, TranscriberTheme.spacing8)
            .frame(height: rem(ShortcutsTableMetrics.recorderHeight))
            .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
            .overlay {
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall).strokeBorder(TranscriberTheme.textSecondary, lineWidth: 1)
            }
        case .saving:
            // The old keys leave while the new ones save, so the word stands whole in the column.
            HStack(spacing: TranscriberTheme.spacing6) {
                ProgressView().transcriberSpinner()
                Text("Saving…")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
        }
    }

    /// The prompt shows until a modifier is held, then the caps take its room.
    static func showsRecordingPrompt(held: NSEvent.ModifierFlags) -> Bool {
        glyphs(held).isEmpty
    }

    /// What the recording field draws: a cap for each held modifier, and one cap for four or
    /// five of them, which would not fit the column side by side.
    static func heldCaps(_ flags: NSEvent.ModifierFlags) -> [String] {
        let all = glyphs(flags)
        guard all.count > 3 else { return all }
        return [all.map { $0 == "fn" ? "fn " : $0 }.joined()]
    }

    /// The held modifiers, in the macOS order.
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
        case .recording(let held): (["Recording"] + Self.glyphs(held)).joined(separator: ", ")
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

/// A state the screenshot reference draws the page in: a search, a selection, a row under the
/// pointer and a row shown recording with some modifiers held, or saving its new keys. The app always starts with none.
struct ShortcutsRenderPreview: Equatable {
    var query = ""
    var selection: String?
    var hover: String?
    var recording: ShortcutAssignment?
    var held: NSEvent.ModifierFlags = []
    var saving: ShortcutAssignment?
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
    static let delayFieldWidth: CGFloat = 56
    static let recordingDotSize: CGFloat = 7

    static var optionRowSpacing: CGFloat { rem(10) }
    static var rowHorizontalInset: CGFloat { rem(10) }
    static var keyCapInset: CGFloat { rem(2) }
}
