// ───────────────────────────────────────────────────────────────
// MODULE: Models View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import FluidAudio
import Foundation
import TranscriberCore
import SwiftUI

struct ModelDownloadGenerationState: Equatable {
    private(set) var current: UUID?

    mutating func begin() -> UUID {
        let generation = UUID()
        current = generation
        return generation
    }

    func contains(_ generation: UUID) -> Bool {
        current == generation
    }

    @discardableResult
    mutating func clear(_ generation: UUID) -> Bool {
        guard current == generation else { return false }
        current = nil
        return true
    }
}

struct ModelsView: View {
    let appState: AppState
    let controller: TranscriberController
    /// The dashboard sidebar the Command-K panel offers to show or hide. Absent outside the
    /// dashboard, so a page drawn on its own lists no sidebar row.
    @Environment(DashboardSidebarPresentation.self) private var dashboardSidebar: DashboardSidebarPresentation?

    private var nemotron35UpdateAvailable: Bool {
        get { appState.modelLibrary.nemotron35UpdateAvailable }
        nonmutating set { appState.modelLibrary.nemotron35UpdateAvailable = newValue }
    }
    private var downloadingModels: Set<String> {
        get { appState.modelLibrary.downloadingModels }
        nonmutating set { appState.modelLibrary.downloadingModels = newValue }
    }
    private var downloadProgress: [String: Double] {
        get { appState.modelLibrary.downloadProgress }
        nonmutating set { appState.modelLibrary.downloadProgress = newValue }
    }
    private var downloadMessages: [String: String] {
        get { appState.modelLibrary.downloadMessages }
        nonmutating set { appState.modelLibrary.downloadMessages = newValue }
    }
    private var downloadSnapshots: [String: ModelDownloadProgress] {
        get { appState.modelLibrary.downloadSnapshots }
        nonmutating set { appState.modelLibrary.downloadSnapshots = newValue }
    }
    private var downloadGenerations: [String: UUID] {
        get { appState.modelLibrary.downloadGenerations }
        nonmutating set { appState.modelLibrary.downloadGenerations = newValue }
    }
    private var downloadedModels: Set<String> {
        get { appState.modelLibrary.downloadedModels }
        nonmutating set { appState.modelLibrary.downloadedModels = newValue }
    }
    private var downloadTasks: [String: Task<Void, Never>] {
        get { appState.modelLibrary.downloadTasks }
        nonmutating set { appState.modelLibrary.downloadTasks = newValue }
    }
    @State private var modelToDelete: BackendOption?
    @State private var selectedParakeetModel: String
    @State private var selectedWhisperModel: String
    @State private var selectedBodhanCoreModel: String
    @State private var selectedBodhanFlexModel: String
    @State private var appleSpeechLanguageOptions: [AppleSpeechLanguageOption] = [.system]
    private var isLiveCaptionModelDownloaded: Bool {
        get { appState.modelLibrary.isLiveCaptionModelDownloaded }
        nonmutating set { appState.modelLibrary.isLiveCaptionModelDownloaded = newValue }
    }
    private var isDownloadingLiveCaptionModel: Bool {
        get { appState.modelLibrary.isDownloadingLiveCaptionModel }
        nonmutating set { appState.modelLibrary.isDownloadingLiveCaptionModel = newValue }
    }
    private var isCancellingLiveCaptionModelDownload: Bool {
        get { appState.modelLibrary.isCancellingLiveCaptionModelDownload }
        nonmutating set { appState.modelLibrary.isCancellingLiveCaptionModelDownload = newValue }
    }
    private var liveCaptionDownloadProgress: Double {
        get { appState.modelLibrary.liveCaptionDownloadProgress }
        nonmutating set { appState.modelLibrary.liveCaptionDownloadProgress = newValue }
    }
    private var liveCaptionDownloadTask: Task<Void, Never>? {
        get { appState.modelLibrary.liveCaptionDownloadTask }
        nonmutating set { appState.modelLibrary.liveCaptionDownloadTask = newValue }
    }
    private var liveCaptionDownloadGeneration: ModelDownloadGenerationState {
        get { appState.modelLibrary.liveCaptionDownloadGeneration }
        nonmutating set { appState.modelLibrary.liveCaptionDownloadGeneration = newValue }
    }
    @State private var showDeleteLiveCaptionModelConfirmation = false

    // Post-processor state
    private var downloadingPostProcModels: Set<String> {
        get { appState.modelLibrary.downloadingPostProcModels }
        nonmutating set { appState.modelLibrary.downloadingPostProcModels = newValue }
    }
    private var downloadProgressPostProc: [String: Double] {
        get { appState.modelLibrary.downloadProgressPostProc }
        nonmutating set { appState.modelLibrary.downloadProgressPostProc = newValue }
    }
    private var downloadedPostProcModels: Set<String> {
        get { appState.modelLibrary.downloadedPostProcModels }
        nonmutating set { appState.modelLibrary.downloadedPostProcModels = newValue }
    }
    private var downloadTasksPostProc: [String: Task<Void, Never>] {
        get { appState.modelLibrary.downloadTasksPostProc }
        nonmutating set { appState.modelLibrary.downloadTasksPostProc = newValue }
    }
    @State private var postProcModelToDelete: PostProcessorOption?
    @State private var postProcModelToUpdate: PostProcessorOption?
    @State private var nemotronToUpdate: BackendOption?
    @State private var bodhanVariantToDownload: BackendOption?

    // Cotypist
    @ObservedObject private var cotypist = CotypistSetup.shared
    @State private var cotypistModelToDelete: CotypistModel?

    // List
    @State private var list = ActivityListModel()
    /// The list owns no chat composer; the shared key handling still asks for one.
    @State private var chrome = MeetingsListChrome()
    @State private var query = ""
    @State private var scope: ModelsCategory?
    /// A row the next scroll brings to the middle of the list rather than just into view.
    @State private var pendingCenteredScroll: String?
    @Environment(\.modelsListInitialSelection) private var initialSelection
    @Environment(\.meetingsListOpenPanel) private var openPanelOnAppear

    init(appState: AppState, controller: TranscriberController) {
        self.appState = appState
        self.controller = controller

        let active = appState.selectedBackend
        _selectedParakeetModel = State(initialValue: BackendOption.parakeetFamily.contains(active) ? active.model : BackendOption.parakeetUnified.model)
        _selectedWhisperModel = State(initialValue: BackendOption.whisperFamily.contains(active) ? active.model : BackendOption.whisperSmall.model)
        let bodhan = BodhanModel(rawValue: active.model)
        _selectedBodhanCoreModel = State(initialValue: bodhan?.isCore == true ? active.model : BodhanModel.coreInt8.rawValue)
        _selectedBodhanFlexModel = State(initialValue: bodhan?.isCore == false ? active.model : BodhanModel.flexInt8.rawValue)
    }

    @State private var presentationCatalog = SettingsPresentationCatalog()

    var body: some View {
        settingsContent.environment(\.transcriberSettingDefinitions, presentationCatalog.definitions(for: controller))
    }

    /// The Models page is a tab of the Settings window with its own search over the list:
    /// "Search models…" with the category menu as its scope chip.
    private var settingsContent: some View {
        SettingsPageLayout(
            search: SettingsPageSearch(placeholder: "Search models…", accessibilityLabel: "Search models",
                                       identifier: "models.search", text: $query, scope: AnyView(scopeMenu()))
        ) {
            modelsPage
        }
    }

    // MARK: - 1. LIST AND PANE

    /// Everything the keyboard, the panel, the pane and the bar read from one render.
    private struct ListState {
        let entries: [ModelsListEntry]
        let sections: [ModelsListLogic.Section]
        let order: [String]
        let selection: String?
        let entry: ModelsListEntry?
        let root: [TranscriberActionSection]
    }

    private var listState: ListState {
        let entries = listEntries
        let sections = ModelsListLogic.sections(entries, query: query, scope: scope)
        let order = ModelsListLogic.order(sections)
        let selection = list.selection.flatMap { order.contains($0) ? $0 : nil } ?? order.first
        let entry = ModelsListLogic.entry(selection, in: sections)
        return ListState(entries: entries, sections: sections, order: order, selection: selection, entry: entry,
                         root: actionSections(entry))
    }

    /// The narrowest the list may get beside the pane before the pane moves under it.
    private static let minimumListWidth: CGFloat = 260

    private var modelsPage: some View {
        dialogs(pageContent)
    }

    private var pageContent: some View {
        let state = listState
        return VStack(spacing: 0) {
            // The action bar heads the page above both the list and the pane.
            actionBar(state)
            GeometryReader { proxy in
                let paneWidth = rem(MeetingsListLogic.detailPaneWidth)
                if proxy.size.width - paneWidth - 1 >= rem(Self.minimumListWidth) {
                    HStack(spacing: 0) {
                        listColumn(state, listWidth: max(proxy.size.width - paneWidth - 1, 0))
                        Rectangle().fill(TranscriberTheme.listHairline).frame(width: 1).accessibilityHidden(true)
                        pane(state.entry).frame(width: paneWidth)
                    }
                } else {
                    // Too narrow for the two side by side: the pane, which carries the model's
                    // options, sits under a shorter list instead of being dropped.
                    VStack(spacing: 0) {
                        listColumn(state, listWidth: proxy.size.width).frame(height: proxy.size.height * 0.45)
                        Rectangle().fill(TranscriberTheme.listHairline).frame(height: 1).accessibilityHidden(true)
                        pane(state.entry)
                    }
                }
            }
        }
        .background(TranscriberTheme.backgroundBase)
        .overlay(alignment: .topTrailing) {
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
                    // Under the header bar, so the panel drops from the Actions button.
                    .padding(.top, rem(TranscriberActionBar.height))
            }
        }
        .transcriberKeyMonitor(isActive: true) { command, focus in
            // The Models page has no chat composer, so Ask stays with the window.
            if command == .shortcut(MeetingsBottomEdge.askShortcut) { return false }
            return list.handle(command, focus: focus, order: state.order, root: state.root, chrome: chrome,
                               query: $query) { _ in runPrimary(state.entry) }
        }
        .onChange(of: state.order) { previous, current in
            list.selection = TranscriberListSelection.reconciled(state.selection, previousOrder: previous, newOrder: current)
        }
        .onChange(of: query) { _, _ in list.selection = nil }
        .onChange(of: scope) { _, _ in list.selection = nil }
        .onChange(of: state.selection) { _, selection in
            // The section list and a Settings search open Models on a category; the selected
            // row keeps that category in step, so returning to the page shows the same model.
            guard let entry = ModelsListLogic.entry(selection, in: state.sections),
                  appState.selectedModelsCategory != entry.category else { return }
            appState.selectedModelsCategory = entry.category
        }
        .onChange(of: appState.selectedModelsCategory) { _, category in open(category) }
        .task(id: ModelsTourScrollRequest(target: activeFeatureTourTarget, category: appState.selectedModelsCategory)) {
            let request = ModelsTourScrollRequest(target: activeFeatureTourTarget, category: appState.selectedModelsCategory)
            guard let target = request.scrollTarget,
                  let id = ModelsListLogic.entryID(for: target, entries: listEntries) else { return }
            await Task.yield()
            guard !Task.isCancelled else { return }
            scope = nil
            query = ""
            list.selection = id
            list.scrollTarget = id
            pendingCenteredScroll = id
        }
        .task { await controller.medASRTerms.refresh() }
        .onAppear {
            controller.refreshSettingsModelAvailability(force: true)
            syncSelectionsFromActiveBackend()
            checkNemotron35Update()
            controller.checkCleanupModelUpdates()
            loadAppleSpeechLanguageOptions()
            open(appState.selectedModelsCategory)
            if let kind = initialSelection,
               let entry = listEntries.first(where: { $0.kind == kind && $0.category == appState.selectedModelsCategory }) {
                list.selection = entry.id
                list.scrollTarget = entry.id
                pendingCenteredScroll = entry.id
            }
            if openPanelOnAppear == .actions { list.panel.open() }
        }
        .onDisappear { list.panel.close() }
        .onChange(of: appState.modelLibrary.downloadedModels) { _, _ in
            checkNemotron35Update()
        }
        .onChange(of: appState.selectedBackend.model) { _, _ in
            syncSelectionsFromActiveBackend()
        }
    }

    /// Selects the first model of a category, unless the selected one already belongs to it.
    private func open(_ category: ModelsCategory) {
        let state = listState
        if state.entry?.category == category { return }
        if scope != nil, scope != category { scope = nil }
        let sections = ModelsListLogic.sections(listEntries, query: "", scope: nil)
        guard let id = ModelsListLogic.firstEntryID(in: category, sections: sections) else { return }
        if !query.isEmpty { query = "" }
        list.selection = id
        list.scrollTarget = id
        pendingCenteredScroll = id
    }

    /// The category chip.
    private func scopeMenu() -> some View {
        var rows: [TranscriberAction] = [
            TranscriberAction(id: "category-all", title: "All categories", symbol: "square.grid.2x2",
                         mark: scope == nil ? .on : .off) { scope = nil },
        ]
        for category in visibleCategories {
            rows.append(TranscriberAction(id: "category-\(category.rawValue)", title: category.title, symbol: "square.grid.2x2",
                                     mark: scope == category ? .on : .off) { scope = category })
        }
        let sections = [TranscriberActionSection(id: "models-categories", actions: rows, kind: .radio)]
        return TranscriberMenuTrigger(itemID: "models.scope", title: "Category, \(scope?.title ?? "All categories")",
                                 sections: sections, keepsSectionTitles: true,
                                 help: "Show every category or one", variant: .list) {
            TranscriberScopeChipLabel(title: scope?.title ?? "All categories")
                .transcriberScopeChip()
        }
        .accessibilityLabel("Category, \(scope?.title ?? "All categories")")
        .accessibilityIdentifier("models.scope")
    }

    /// Cotypist shows only in builds that bundle it, from the availability the Settings check
    /// keeps; the open category always shows, so a link to it never lands on nothing.
    private var visibleCategories: [ModelsCategory] {
        ModelsCategory.allCases.filter {
            $0 != .cotypist || appState.settingsModelAvailability.cotypistAvailable || appState.selectedModelsCategory == .cotypist
        }
    }

    /// The settings definitions snapshots a Models row needs for its chip values.
    private func rowChipSettings(from definitions: [TranscriberSetting]) -> [String: ModelsRowChipResolver.SettingState] {
        var settings: [String: ModelsRowChipResolver.SettingState] = [:]
        for id in ModelsRowChipResolver.settingControlIDs {
            guard let definition = definitions.first(where: { $0.id == id }) else { continue }
            let snapshot = definition.snapshot(config: appState.config, source: .manualUI)
            settings[id] = ModelsRowChipResolver.SettingState(
                current: snapshot.current,
                choices: snapshot.choices.map { ModelsRowChipResolver.Choice(id: $0.id, label: $0.label) },
                unavailableIDs: Set(snapshot.unavailable.keys)
            )
        }
        return settings
    }

    /// The chips a row draws, with its current setting values and selected variant.
    private func rowChips(
        for entry: ModelsListEntry,
        settings: [String: ModelsRowChipResolver.SettingState]
    ) -> [ModelsRowChipResolver.Chip] {
        let option = entry.option ?? ModelsRowChipResolver.resolvedOption(for: entry)
        var context = ModelsRowChipResolver.Context(settings: settings)
        if let option {
            if option.backend == BackendOption.bodhanFlex.backend {
                let isCore = BodhanModel(rawValue: option.model)?.isCore ?? true
                context.selectedBodhanModel = isCore ? selectedBodhanCoreModel : selectedBodhanFlexModel
            }
            // Read after the variant is known, so a download of the selected variant also holds
            // the Precision chip.
            context.isDownloading = downloadingModels.contains(option.model)
                || (context.selectedBodhanModel.map { downloadingModels.contains($0) } ?? false)
            context.incompatibilityReason = option.incompatibilityReason()
        }
        return ModelsRowChipResolver.chips(for: entry, option: option, context: context)
    }

    /// The Bodhan variant a precision chip selects, mirroring the pane's Pickers. A variant on
    /// disk selects at once; a missing one waits for the download confirmation before it starts.
    private func chooseBodhanVariant(_ model: String) {
        guard let option = BackendOption.bodhanFamily.first(where: { $0.model == model }) else { return }
        let current = BodhanModel(rawValue: model)?.isCore == true ? selectedBodhanCoreModel : selectedBodhanFlexModel
        switch ModelsRowChipResolver.precisionChoice(for: model, currentSelection: current,
                                                     downloaded: downloadedModels) {
        case .unchanged:
            break
        case .select(let model):
            selectBodhanVariant(model)
        case .confirmDownload:
            bodhanVariantToDownload = option
        }
    }

    private func selectBodhanVariant(_ model: String) {
        if BodhanModel(rawValue: model)?.isCore == true {
            selectedBodhanCoreModel = model
        } else {
            selectedBodhanFlexModel = model
        }
    }

    private func listColumn(_ state: ListState, listWidth: CGFloat) -> some View {
        let definitions = presentationCatalog.definitions(for: controller)
        let chipSettings = rowChipSettings(from: definitions)
        return Group {
            if state.sections.isEmpty {
                VStack(spacing: TranscriberTheme.spacing12) {
                    TranscriberIcon(.magnifyingGlass, size: TranscriberTheme.glyphDisplay, weight: .display)
                        .foregroundStyle(TranscriberTheme.textTertiary)
                    Text("No matching models")
                        .font(TranscriberTheme.title3())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                    Text(scope == nil ? "Try another search" : "Try another search or show all categories")
                        .font(TranscriberTheme.callout())
                        .foregroundStyle(TranscriberTheme.textTertiary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 0) {
                            ForEach(state.sections) { section in
                                TranscriberListSectionHeader(title: section.title)
                                ForEach(section.entries) { entry in
                                    let actions = entryActions(entry)
                                    ModelsListRow(entry: entry, isSelected: state.selection == entry.id,
                                                  primaryLabel: primaryAction(for: entry)?.title,
                                                  chips: rowChips(for: entry, settings: chipSettings),
                                                  controller: controller,
                                                  onChooseBodhanVariant: { model in chooseBodhanVariant(model) },
                                                  onSelect: { list.selection = entry.id },
                                                  onActivate: {
                                                      list.selection = entry.id
                                                      runPrimary(entry)
                                                  },
                                                  showsRecommended: isRecommended(entry)
                                                      && ModelsRecommendedLogic.repeatsInRow(title: entry.title, width: listWidth))
                                    .transcriberItemContextMenu(
                                        itemID: entry.id,
                                        title: entry.title,
                                        sections: actions.isEmpty ? [] : [TranscriberActionSection(id: "model", title: entry.title, actions: actions)],
                                        isEnabled: !actions.isEmpty,
                                        onSelect: { list.selection = entry.id }
                                    )
                                    .id(entry.id)
                                    .featureTourTarget(tourTarget(for: entry, in: state.entries))
                                }
                            }
                        }
                        .padding(.horizontal, rem(6))
                        .padding(.top, rem(4))
                        .padding(.bottom, rem(12))
                    }
                    .onChange(of: list.scrollTarget) { _, target in
                        guard let target else { return }
                        // Arrow keys move the list as little as they must; a jump to a category or a
                        // tour step brings its row to the middle.
                        proxy.scrollTo(target, anchor: pendingCenteredScroll == target ? .center : nil)
                        pendingCenteredScroll = nil
                    }
                    .onAppear {
                        if let target = list.scrollTarget ?? state.selection { proxy.scrollTo(target, anchor: .center) }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    /// The tour steps that point at a model now point at its row: the step's card shows in the
    /// pane once the row is selected.
    private func tourTarget(for entry: ModelsListEntry, in entries: [ModelsListEntry]) -> FeatureTourTarget? {
        for target in [FeatureTourTarget.appleSpeechCard, .parakeetFamilyCard, .experimentalModels, .streamingModels, .cleanupModels]
        where ModelsListLogic.entryID(for: target, entries: entries) == entry.id {
            return target
        }
        return nil
    }

    @ViewBuilder
    private func pane(_ entry: ModelsListEntry?) -> some View {
        if let entry {
            PeoplePaneColumn {
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
                    TranscriberPaneHeader(
                        title: entry.title,
                        subtitle: ModelsListLogic.paneSubtitle(entry),
                        titleInk: entry.status == .incompatible || entry.status == .unavailable
                            ? TranscriberTheme.textTertiary : TranscriberTheme.textPrimary,
                        leading: { ModelsGlyph(logo: entry.logo, title: entry.title, size: 28) },
                        accessory: {
                            if isRecommended(entry) {
                                TranscriberBadge(text: ModelsRecommendedLogic.title, tone: .neutral,
                                            neutralInk: TranscriberTheme.textSecondary)
                            }
                        }
                    )
                    paneBody(entry)
                }
            }
            .id(entry.id)
        } else {
            Color.clear.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func isRecommended(_ entry: ModelsListEntry) -> Bool {
        switch entry.kind {
        case .backend(let model), .liveBackend(let model):
            return BackendOption.all.first { $0.model == model }?.recommended ?? false
        case .cotypist(let raw):
            return CotypistModel(rawValue: raw)?.isRecommended ?? false
        default:
            return false
        }
    }

    /// The full language name Apple Speech resolves for its System choice or a chosen locale.
    private var resolvedAppleSpeechLanguageName: String {
        let identifier = appState.config.resolvedAppleSpeechLanguage
        if identifier == AppleSpeechLanguageOption.systemIdentifier {
            let locale = Locale.current
            return locale.localizedString(forIdentifier: locale.identifier) ?? locale.identifier
        }
        return appleSpeechLanguageOptions.first { $0.id == identifier }?.label
            ?? Locale.current.localizedString(forIdentifier: identifier) ?? identifier
    }

    /// Size and state between two hairlines, as the People pane draws its facts.
    private func paneFacts(_ entry: ModelsListEntry, statusText: String? = nil, extra: [(String, String)] = []) -> some View {
        var state: String
        switch entry.status {
        case .active: state = "Active"
        case .update: state = "Downloaded, update available"
        case .activeUpdate: state = "Active, update available"
        case .downloading: state = "Downloading, \(entry.status.chipLabel)"
        case .downloaded: state = "Downloaded"
        case .available: state = "Available"
        case .download: state = "Not downloaded"
        case .incompatible: state = "Not supported on this Mac"
        case .unavailable: state = "Not available to download"
        }
        if let statusText, entry.status != .update, entry.status != .activeUpdate { state = statusText }
        return PeoplePaneFacts(rows: [("Size", entry.size), ("Status", state)] + extra)
    }

    @ViewBuilder
    private func paneBody(_ entry: ModelsListEntry) -> some View {
        switch entry.kind {
        case .backend(let model):
            if let option = BackendOption.all.first(where: { $0.model == model }) {
                dictationCard(option, entry: entry)
            }
        case .family(let family):
            switch family {
            case .parakeet:
                familyCard(
                    entry: entry,
                    subtitle: "The most responsive choices for everyday dictation, with multilingual and English-only options.",
                    defaultBadge: "Unified",
                    selection: $selectedParakeetModel,
                    options: BackendOption.compatibleOptions(BackendOption.parakeetFamily)
                )
                .id(FeatureTourTarget.parakeetFamilyCard.rawValue)
            case .whisper:
                familyCard(
                    entry: entry,
                    subtitle: "Dependable alternatives when you prefer Whisper's transcription style or need broader multilingual coverage.",
                    defaultBadge: "Small",
                    selection: $selectedWhisperModel,
                    options: BackendOption.compatibleOptions(BackendOption.whisperFamily)
                )
            case .bodhanCore:
                bodhanCard(entry: entry, selection: $selectedBodhanCoreModel, isCore: true)
            case .bodhanFlex:
                bodhanCard(entry: entry, selection: $selectedBodhanFlexModel, isCore: false)
                    .id(FeatureTourTarget.bodhanFlexCard.rawValue)
            }
        case .liveBackend(let model):
            if let option = BackendOption.all.first(where: { $0.model == model }) {
                liveBackendCard(option, entry: entry)
            }
        case .liveCaption:
            liveCaptionModelCard(entry: entry)
        case .gemma(let raw, let forQuill):
            if let model = Gemma4LiteRTModel(rawValue: raw) {
                gemmaCleanupModelCard(model, entry: entry, forQuill: forQuill)
            }
        case .postProcessor(let id):
            if let option = PostProcessorOption.all.first(where: { $0.id == id }) {
                postProcModelCard(option, entry: entry)
            }
        case .cotypist(let raw):
            if let model = CotypistModel(rawValue: raw) {
                cotypistModelCard(model, entry: entry)
            }
        case .comingSoon(let model):
            if let option = BackendOption.comingSoon.first(where: { $0.model == model }) {
                ModelsPaneText(option.description, muted: true)
                paneFacts(entry)
                ModelsPaneText("Coming soon", muted: true)
            }
        case .unavailableDownload(let model):
            if let option = BackendOption.incompatibleDownloadedOptions(downloadedModels).first(where: { $0.model == model }) {
                ModelsPaneText(option.incompatibilityReason() ?? "This Mac cannot run this model.", muted: true)
                paneFacts(entry)
                HStack(spacing: TranscriberTheme.spacing8) {
                    modelDeleteButton("Delete \(option.label)") { modelToDelete = option }
                        .disabled(!controller.canModifyModelFiles || appState.pendingModelFileOperations[option.model] != nil)
                }
                modelOperationFailure(for: option.model)
            }
        }
    }

    /// A dictation model with its own card: Apple Speech, Phonon, MedASR, Cohere and the
    /// experimental models.
    @ViewBuilder
    private func dictationCard(_ option: BackendOption, entry: ModelsListEntry) -> some View {
        if entry.isExperimental, !appState.selectedPostProcessorBackend.isCompatible(with: option) {
            modelCard(
                option: option,
                entry: entry,
                downloadedLabel: "Used for Cleanup",
                activationDisabledReason: "Unavailable while Gemma 4 is selected for cleanup. Choose another cleanup backend first."
            )
        } else if option.isSystemManaged {
            modelCard(option: option, entry: entry, downloadedLabel: "Available")
                .id(FeatureTourTarget.appleSpeechCard.rawValue)
        } else {
            modelCard(option: option, entry: entry)
        }
    }

    /// A Live meetings model: Apple Speech or a streaming backend, set active as the live
    /// caption backend rather than as the dictation model.
    @ViewBuilder
    private func liveBackendCard(_ option: BackendOption, entry: ModelsListEntry) -> some View {
        if let liveBackend = liveCaptionBackend(for: option) {
            modelCard(
                option: option,
                entry: entry,
                isActive: isLiveBackendActive(liveBackend),
                onSetActive: { setLiveBackend(liveBackend) },
                description: option.isSystemManaged
                    ? "Private, on-device streaming transcription on macOS 26. Finalized speech becomes your saved transcript; your meeting model recovers any audio the stream could not finish."
                    : nil,
                downloadedLabel: option.isSystemManaged ? "Available" : "Downloaded"
            )
        }
    }

    private func liveCaptionBackend(for option: BackendOption) -> MeetingLiveCaptionBackend? {
        option.isSystemManaged ? .appleSpeech : MeetingLiveCaptionBackend(rawValue: option.backend)
    }

    private func isLiveBackendActive(_ backend: MeetingLiveCaptionBackend) -> Bool {
        appState.config.enableLiveStreamingPartials && appState.config.resolvedMeetingLiveCaptionBackend == backend
    }

    private func setLiveBackend(_ backend: MeetingLiveCaptionBackend) {
        controller.updateConfig {
            $0.meetingLiveCaptionBackend = backend.rawValue
            $0.enableLiveStreamingPartials = true
        }
    }

    // MARK: - 2. ENTRIES

    /// Every model the page lists, read from the model library and the settings availability the
    /// controller keeps. Nothing here reads model files.
    private var listEntries: [ModelsListEntry] {
        var entries: [ModelsListEntry] = []
        func backendEntry(_ option: BackendOption, _ category: ModelsCategory, kind: ModelsListEntry.Kind,
                          title: String? = nil, isActive: Bool? = nil, experimental: Bool = false) -> ModelsListEntry {
            ModelsListEntry(category: category, kind: kind, title: title ?? option.label, size: option.sizeLabel,
                            logo: logoForBackend(option), summary: option.description,
                            status: backendStatus(option, isActive: isActive ?? (appState.selectedBackend == option)),
                            isExperimental: experimental, option: option)
        }

        // Dictation
        for option in BackendOption.compatibleOptions(BackendOption.systemManaged) {
            entries.append(backendEntry(option, .dictation, kind: .backend(option.model)))
        }
        // A family row shows the variant in use when there is one, so the list always marks the
        // active dictation model. The pane's facts follow the variant being browsed.
        let parakeet = BackendOption.compatibleOptions(BackendOption.parakeetFamily)
        if let selected = parakeet.first(where: { $0 == appState.selectedBackend })
            ?? parakeet.first(where: { $0.model == selectedParakeetModel }) ?? parakeet.first {
            entries.append(backendEntry(selected, .dictation, kind: .family(.parakeet), title: "Parakeet"))
        }
        let whisper = BackendOption.compatibleOptions(BackendOption.whisperFamily)
        if let selected = whisper.first(where: { $0 == appState.selectedBackend })
            ?? whisper.first(where: { $0.model == selectedWhisperModel }) ?? whisper.first {
            entries.append(backendEntry(selected, .dictation, kind: .family(.whisper), title: "Whisper"))
        }
        for option in [BackendOption.phonon25, .medASR, .cohereTranscribe] where option.isCompatible() {
            entries.append(backendEntry(option, .dictation, kind: .backend(option.model)))
        }
        for isCore in [true, false] {
            let variants = BackendOption.compatibleOptions(BackendOption.bodhanFamily).filter { BodhanModel(rawValue: $0.model)?.isCore == isCore }
            let selection = isCore ? selectedBodhanCoreModel : selectedBodhanFlexModel
            if let selected = variants.first(where: { $0 == appState.selectedBackend })
                ?? variants.first(where: { $0.model == selection }) ?? variants.first {
                entries.append(backendEntry(selected, .dictation, kind: .family(isCore ? .bodhanCore : .bodhanFlex),
                                            title: isCore ? "Bodhan Core" : "Bodhan Flex"))
            }
        }
        for option in BackendOption.compatibleOptions(BackendOption.experimental) {
            entries.append(backendEntry(option, .dictation, kind: .backend(option.model), experimental: true))
        }
        for option in BackendOption.comingSoon {
            entries.append(ModelsListEntry(category: .dictation, kind: .comingSoon(option.model), title: option.label,
                                           size: option.sizeLabel, logo: logoForBackend(option), summary: option.description,
                                           status: .unavailable))
        }
        for option in BackendOption.incompatibleDownloadedOptions(downloadedModels) {
            entries.append(ModelsListEntry(category: .dictation, kind: .unavailableDownload(option.model), title: option.label,
                                           size: option.sizeLabel, logo: logoForBackend(option), summary: option.description,
                                           status: .incompatible))
        }

        // Live meetings
        if BackendOption.systemManaged.contains(.appleSpeechAnalyzer) {
            let option = BackendOption.appleSpeechAnalyzer
            entries.append(backendEntry(option, .streaming, kind: .liveBackend(option.model),
                                        isActive: isLiveBackendActive(.appleSpeech)))
        }
        for option in BackendOption.compatibleOptions(BackendOption.streaming) {
            if let backend = MeetingLiveCaptionBackend(rawValue: option.backend) {
                entries.append(backendEntry(option, .streaming, kind: .liveBackend(option.model),
                                            isActive: isLiveBackendActive(backend)))
            }
        }
        entries.append(ModelsListEntry(
            category: .streaming, kind: .liveCaption, title: MeetingLiveCaptionModelStore.label,
            size: MeetingLiveCaptionModelStore.sizeLabel, logo: "nvidia-logo",
            summary: "Fast English captions during meetings.",
            status: ModelsListLogic.status(
                isActive: isLiveCaptionModelDownloaded && isLiveBackendActive(.parakeetRealtimeEOU),
                isDownloaded: isLiveCaptionModelDownloaded,
                isDownloading: isDownloadingLiveCaptionModel,
                progress: downloadSnapshots[MeetingLiveCaptionModelStore.modelID]?.fractionCompleted ?? liveCaptionDownloadProgress)
        ))

        // Cleanup: installed models with an update come first, so the action is easy to find.
        let updatable = PostProcessorOption.all.filter {
            downloadedPostProcModels.contains($0.id) && appState.modelLibrary.cleanupModelUpdates[$0.id] != nil
        }
        let gemmaModels = Gemma4LiteRTModel.allCases.filter { BackendOption.gemma4LiteRT($0).isCompatible() }
        for option in updatable { entries.append(postProcessorEntry(option)) }
        for model in gemmaModels { entries.append(gemmaEntry(model, forQuill: false)) }
        for option in PostProcessorOption.all where !updatable.contains(option) {
            entries.append(postProcessorEntry(option))
        }

        // Quill
        for model in Gemma4LiteRTModel.generalPurpose where BackendOption.gemma4LiteRT(model).isCompatible() {
            entries.append(gemmaEntry(model, forQuill: true))
        }

        // Cotypist
        if visibleCategories.contains(.cotypist) {
            for model in CotypistModel.allCases {
                entries.append(cotypistEntry(model))
            }
        }
        return entries
    }

    /// A family row's entry restated for the variant the pane is showing, so its facts name that
    /// variant's size and state while the list row keeps the variant in use.
    private func variantEntry(_ entry: ModelsListEntry, _ option: BackendOption) -> ModelsListEntry {
        ModelsListEntry(category: entry.category, kind: entry.kind, title: entry.title, size: option.sizeLabel,
                        logo: entry.logo, summary: option.description,
                        status: backendStatus(option, isActive: appState.selectedBackend == option),
                        isExperimental: entry.isExperimental, option: option)
    }

    private func backendStatus(_ option: BackendOption, isActive: Bool) -> ModelsListStatus {
        ModelsListLogic.status(
            isActive: isActive,
            isDownloaded: downloadedModels.contains(option.model),
            isDownloading: downloadingModels.contains(option.model),
            progress: downloadSnapshots[option.model]?.fractionCompleted ?? downloadProgress[option.model] ?? 0,
            hasUpdate: option.backend == BackendOption.nemotron35Multilingual.backend && nemotron35UpdateAvailable,
            isIncompatible: option.incompatibilityReason() != nil,
            isSystemManaged: option.isSystemManaged
        )
    }

    private func isGemmaActive(_ model: Gemma4LiteRTModel, forQuill: Bool) -> Bool {
        forQuill
            ? appState.config.quilBackend == TranscriptCleanupBackendOption.gemma4LiteRT.backend && appState.config.quilModel == model.repoID
            : appState.selectedPostProcessorBackend == .gemma4LiteRT && appState.config.postProcessorGemmaModel == model.repoID
    }

    private func gemmaEntry(_ model: Gemma4LiteRTModel, forQuill: Bool) -> ModelsListEntry {
        let option = BackendOption.gemma4LiteRT(model)
        return ModelsListEntry(
            category: forQuill ? .quill : .postProcessing, kind: .gemma(model.rawValue, forQuill: forQuill),
            title: model.label, size: model.sizeLabel,
            logo: model.isCleanupOnly ? "app_icon" : "google-logo",
            summary: forQuill ? "Rewriting and writing at the cursor with Quill" : "Transcript cleanup",
            status: backendStatus(option, isActive: isGemmaActive(model, forQuill: forQuill))
        )
    }

    private func isPostProcessorActive(_ option: PostProcessorOption) -> Bool {
        appState.selectedPostProcessorBackend == .local && appState.activePostProcessor.id == option.id
    }

    private func postProcessorEntry(_ option: PostProcessorOption) -> ModelsListEntry {
        let isDownloaded = downloadedPostProcModels.contains(option.id)
        let isDownloading = downloadingPostProcModels.contains(option.id)
        var status = ModelsListLogic.status(
            isActive: isPostProcessorActive(option),
            isDownloaded: isDownloaded,
            isDownloading: isDownloading,
            progress: downloadSnapshots[option.id]?.fractionCompleted ?? downloadProgressPostProc[option.id] ?? 0,
            hasUpdate: appState.modelLibrary.cleanupModelUpdates[option.id] != nil
        )
        if status == .download && !option.isDownloadable { status = .unavailable }
        return ModelsListEntry(category: .postProcessing, kind: .postProcessor(option.id), title: option.label,
                               size: option.sizeLabel, logo: option.logoResourceName, summary: option.description,
                               status: status)
    }

    private func cotypistEntry(_ model: CotypistModel) -> ModelsListEntry {
        let state = cotypist.state(of: model)
        let status: ModelsListStatus
        switch state {
        case .downloading(let fraction): status = .downloading(fraction)
        case .ready: status = appState.config.cotypistModel == model ? .active : .downloaded
        case .missing, .failed: status = .download
        case .unavailable: status = .unavailable
        }
        return ModelsListEntry(category: .cotypist, kind: .cotypist(model.rawValue), title: model.label,
                               size: model.sizeLabel, logo: model.logo, summary: model.summary, status: status)
    }

    // MARK: - 3. ACTIONS AND BAR

    private func actionSections(_ entry: ModelsListEntry?) -> [TranscriberActionSection] {
        var sections: [TranscriberActionSection] = []
        if let entry {
            sections.append(TranscriberActionSection(id: "model", title: entry.title, actions: entryActions(entry)))
        }
        sections.append(TranscriberActionSection(id: "screen", title: "Models", actions: screenActions()))
        sections.append(contentsOf: DashboardSidebarCommand.panelSections(dashboardSidebar))
        return sections
    }

    /// Return: the first of update, set active, download and pause the model offers. Pause stays
    /// the Return action while the download summary keeps it on Return.
    private func primaryAction(for entry: ModelsListEntry?) -> TranscriberAction? {
        guard let entry else { return nil }
        let actions = entryActions(entry)
        for id in ["update", "set-active", "download", "pause"] {
            if let action = actions.first(where: { $0.id == id && $0.isEnabled }) { return action }
        }
        return nil
    }

    private func runPrimary(_ entry: ModelsListEntry?) {
        if let action = primaryAction(for: entry) {
            action.perform()
        } else if let entry {
            list.showToast(entry.status == .active || entry.status == .activeUpdate ? "\(entry.title) is active" : "Nothing to do for \(entry.title)")
        }
    }

    /// The panel actions of one model, offered again on a right click. Each runs the same flow as
    /// the pane's button with that name.
    private func entryActions(_ entry: ModelsListEntry) -> [TranscriberAction] {
        switch entry.kind {
        case .backend(let model):
            guard let option = BackendOption.all.first(where: { $0.model == model }) else { return [] }
            let blocked = entry.isExperimental && !appState.selectedPostProcessorBackend.isCompatible(with: option)
            return backendActions(option, isActive: appState.selectedBackend == option,
                                  disabledReason: blocked ? "Unavailable while Gemma 4 is selected for cleanup." : nil)
        case .family(let family):
            let (options, selection) = familyOptions(family)
            guard let selected = options.first(where: { $0.model == selection.wrappedValue }) ?? options.first else { return [] }
            var actions = backendActions(selected, isActive: appState.selectedBackend == selected)
            if options.count > 1 {
                actions.append(TranscriberAction(
                    id: "variant", title: "Choose variant…", symbol: "square.stack",
                    isEnabled: !downloadingModels.contains(selected.model),
                    children: [TranscriberActionSection(id: "variants", actions: options.map { option in
                        TranscriberAction(id: "variant-\(option.model)", title: variantTitle(option, family: family),
                                     symbol: "circle", isChosen: option.model == selected.model) {
                            selection.wrappedValue = option.model
                        }
                    })]))
            }
            return actions
        case .liveBackend(let model):
            guard let option = BackendOption.all.first(where: { $0.model == model }),
                  let backend = liveCaptionBackend(for: option) else { return [] }
            return backendActions(option, isActive: isLiveBackendActive(backend), onSetActive: { setLiveBackend(backend) })
        case .liveCaption:
            return liveCaptionActions()
        case .gemma(let raw, let forQuill):
            guard let model = Gemma4LiteRTModel(rawValue: raw) else { return [] }
            let option = BackendOption.gemma4LiteRT(model)
            let compatible = forQuill || TranscriptCleanupBackendOption.gemma4LiteRT.isCompatible(with: appState.selectedBackend)
            return backendActions(option, isActive: isGemmaActive(model, forQuill: forQuill),
                                  title: forQuill ? "Use for Quill" : "Use for Cleanup",
                                  disabledReason: compatible ? nil : "Unavailable while Gemma 4 is selected for dictation.") {
                if forQuill {
                    selectQuillModel(backend: .gemma4LiteRT, model: model.repoID)
                } else {
                    controller.selectGemma4PostProcessor(model)
                }
            }
        case .postProcessor(let id):
            guard let option = PostProcessorOption.all.first(where: { $0.id == id }) else { return [] }
            return postProcessorActions(option)
        case .cotypist(let raw):
            guard let model = CotypistModel(rawValue: raw) else { return [] }
            return cotypistActions(model)
        case .comingSoon:
            return []
        case .unavailableDownload(let model):
            guard let option = BackendOption.incompatibleDownloadedOptions(downloadedModels).first(where: { $0.model == model }) else { return [] }
            return [deleteAction("Delete…", enabled: controller.canModifyModelFiles
                                    && canDeleteModel(option)
                                    && appState.pendingModelFileOperations[option.model] == nil) { modelToDelete = option }]
        }
    }

    private func familyOptions(_ family: ModelsFamily) -> ([BackendOption], Binding<String>) {
        switch family {
        case .parakeet: return (BackendOption.compatibleOptions(BackendOption.parakeetFamily), $selectedParakeetModel)
        case .whisper: return (BackendOption.compatibleOptions(BackendOption.whisperFamily), $selectedWhisperModel)
        case .bodhanCore, .bodhanFlex:
            let isCore = family == .bodhanCore
            let options = BackendOption.compatibleOptions(BackendOption.bodhanFamily).filter { BodhanModel(rawValue: $0.model)?.isCore == isCore }
            return (options, isCore ? $selectedBodhanCoreModel : $selectedBodhanFlexModel)
        }
    }

    private func variantTitle(_ option: BackendOption, family: ModelsFamily) -> String {
        switch family {
        case .bodhanCore, .bodhanFlex: return BodhanModel(rawValue: option.model)?.tierName ?? option.label
        case .parakeet, .whisper: return option.label
        }
    }

    private func deleteAction(_ title: String, enabled: Bool, perform: @escaping () -> Void) -> TranscriberAction {
        TranscriberAction(id: "delete", title: title, symbol: "trash", shortcut: ModelsShortcuts.delete, role: .destructive,
                     isEnabled: enabled, perform: perform)
    }

    private func pauseAction(cancelling: Bool, perform: @escaping () -> Void) -> TranscriberAction {
        TranscriberAction(id: "pause", title: cancelling ? "Pausing…" : "Pause download", symbol: "pause.circle",
                     isEnabled: !cancelling, perform: perform)
    }

    private func setActiveAction(_ title: String, enabled: Bool, perform: @escaping () -> Void) -> TranscriberAction {
        TranscriberAction(id: "set-active", title: title, symbol: "checkmark.circle", shortcut: ModelsShortcuts.setActive,
                     isEnabled: enabled, perform: perform)
    }

    /// The card actions of a downloadable transcription model, in the order the card offers them.
    private func backendActions(
        _ option: BackendOption,
        isActive: Bool,
        title: String = "Set Active",
        disabledReason: String? = nil,
        onSetActive: (() -> Void)? = nil
    ) -> [TranscriberAction] {
        guard appState.pendingModelFileOperations[option.model] == nil else { return [] }
        let incompatibility = option.incompatibilityReason()
        if downloadingModels.contains(option.model) {
            return [pauseAction(cancelling: appState.modelLibrary.cancellingDownloads.contains(option.model)) { cancelDownload(option) }]
        }
        guard downloadedModels.contains(option.model) else {
            return [TranscriberAction(id: "download", title: "Download", symbol: "arrow.down.circle",
                                 isEnabled: incompatibility == nil) { startDownload(option) }]
        }
        var actions: [TranscriberAction] = []
        if option.backend == BackendOption.nemotron35Multilingual.backend, nemotron35UpdateAvailable {
            actions.append(TranscriberAction(id: "update", title: "Update…", symbol: "arrow.triangle.2.circlepath",
                                        isEnabled: incompatibility == nil && controller.canModifyModelFiles) {
                nemotronToUpdate = option
            })
        }
        if !isActive {
            actions.append(setActiveAction(title, enabled: (incompatibility ?? disabledReason) == nil) {
                if let onSetActive { onSetActive() } else { controller.selectBackend(option) }
            })
        }
        if !option.isSystemManaged {
            actions.append(deleteAction("Delete…", enabled: controller.canModifyModelFiles && canDeleteModel(option)) {
                modelToDelete = option
            })
        }
        return actions
    }

    private func postProcessorActions(_ option: PostProcessorOption) -> [TranscriberAction] {
        guard appState.pendingModelFileOperations[option.id] == nil else { return [] }
        if downloadingPostProcModels.contains(option.id) {
            return [pauseAction(cancelling: appState.modelLibrary.cancellingDownloads.contains(option.id)) { cancelPostProcDownload(option) }]
        }
        guard downloadedPostProcModels.contains(option.id) else {
            guard option.isDownloadable else { return [] }
            return [TranscriberAction(id: "download", title: "Download", symbol: "arrow.down.circle") { startPostProcDownload(option) }]
        }
        var actions: [TranscriberAction] = []
        let update = appState.modelLibrary.cleanupModelUpdates[option.id]
        let notice = update.map { _ in
            ModelsUpdateNoticeLogic.notice(modelName: option.label, installedBuild: "Legacy",
                                           activeFeature: "Cleanup", updateActivates: isPostProcessorActive(option))
        }
        if update != nil, let notice {
            actions.append(TranscriberAction(id: "update", title: notice.updateTitle, symbol: "arrow.triangle.2.circlepath",
                                        isEnabled: controller.canModifyModelFiles) { postProcModelToUpdate = option })
        }
        if !isPostProcessorActive(option) {
            actions.append(setActiveAction(notice?.alternativeTitle ?? "Use for Cleanup", enabled: true) {
                controller.selectPostProcessor(option)
            })
        }
        actions.append(deleteAction("Delete…", enabled: true) { postProcModelToDelete = option })
        return actions
    }

    private func liveCaptionActions() -> [TranscriberAction] {
        let modelID = MeetingLiveCaptionModelStore.modelID
        guard appState.pendingModelFileOperations[modelID] == nil else { return [] }
        if isDownloadingLiveCaptionModel {
            return [pauseAction(cancelling: isCancellingLiveCaptionModelDownload) { pauseLiveCaptionModelDownload() }]
        }
        guard isLiveCaptionModelDownloaded else {
            return [TranscriberAction(id: "download", title: "Download", symbol: "arrow.down.circle") { startLiveCaptionModelDownload() }]
        }
        var actions: [TranscriberAction] = []
        if !isLiveBackendActive(.parakeetRealtimeEOU) {
            actions.append(setActiveAction("Set Active", enabled: true) { setLiveBackend(.parakeetRealtimeEOU) })
        }
        actions.append(deleteAction("Delete…", enabled: controller.canModifyModelFiles) {
            showDeleteLiveCaptionModelConfirmation = true
        })
        return actions
    }

    private func cotypistActions(_ model: CotypistModel) -> [TranscriberAction] {
        switch cotypist.state(of: model) {
        case .downloading:
            return [pauseAction(cancelling: false) { cotypist.cancelDownload(model) }]
        case .ready:
            guard appState.config.cotypistModel != model else { return [] }
            return [
                setActiveAction("Use for Cotypist", enabled: true) {
                    controller.setSettingFromUI("cotypist_model", value: model.rawValue)
                },
                deleteAction("Delete…", enabled: true) { cotypistModelToDelete = model },
            ]
        case .missing, .failed:
            return [TranscriberAction(id: "download", title: "Download", symbol: "arrow.down.circle") { cotypist.download(model) }]
        case .unavailable:
            return []
        }
    }

    private func screenActions() -> [TranscriberAction] {
        [
            TranscriberAction(id: "scope", title: "Show category…", symbol: "line.3.horizontal.decrease.circle",
                         children: [TranscriberActionSection(id: "scopes", actions:
                            [TranscriberAction(id: "scope-all", title: "All categories", symbol: "circle", isChosen: scope == nil) { scope = nil }]
                            + visibleCategories.map { category in
                                TranscriberAction(id: "scope-\(category.rawValue)", title: category.title,
                                             symbol: "circle", isChosen: scope == category) { scope = category }
                            })]),
            TranscriberAction(id: "check-updates", title: "Check for model updates", symbol: "arrow.clockwise") {
                controller.checkCleanupModelUpdates(force: true)
                checkNemotron35Update()
                list.showToast("Checking for model updates")
            },
        ]
    }

    /// The bar names Return's action and, when Return updates, Set Active with its own key.
    private func actionBar(_ state: ListState) -> some View {
        let primary = primaryAction(for: state.entry)
        let setActive = primary?.id == "update"
            ? state.entry.flatMap { entryActions($0).first { $0.id == "set-active" && $0.isEnabled } }
            : nil
        return TranscriberActionBar(
            title: "Models",
            detail: ModelsListLogic.countLabel(state.sections.flatMap(\.entries)),
            toast: list.toast,
            secondaryLabel: setActive?.title,
            secondaryShortcut: setActive == nil ? nil : ModelsShortcuts.setActive,
            onSecondary: { setActive?.perform() },
            primaryLabel: primary?.title,
            onPrimary: { runPrimary(state.entry) },
            onActions: {
                if list.panel.isOpen { list.panel.close() } else { list.panel.open() }
            },
            // The pane beside the list has no header row, so the bar closes the header itself.
            placement: .headerWithRule
        )
    }

    // MARK: - 4. DIALOGS

    /// The confirmations every delete and update waits for.
    private func dialogs(_ content: some View) -> some View {
        let sharedConfirmation = modelDeleteConfirmation
        return content
        .alert(
            sharedConfirmation?.title ?? "Delete \"\(modelToDelete?.label ?? "")\"?",
            isPresented: Binding(
                get: { modelToDelete != nil },
                set: { if !$0 { modelToDelete = nil } }
            )
        ) {
            Button("Cancel", role: .cancel) {
                modelToDelete = nil
            }
            Button(sharedConfirmation?.confirmLabel ?? "Delete", role: .destructive) {
                guard let option = modelToDelete, canDeleteModel(option) else {
                    modelToDelete = nil
                    return
                }
                deleteModel(option)
                modelToDelete = nil
            }
            .disabled(modelToDelete.map { !canDeleteModel($0) } ?? true)
        } message: {
            Text(sharedConfirmation?.message
                 ?? "The downloaded model files will be removed from this Mac. You can download the model again later.")
        }
        .alert(
            "Delete \"\(postProcModelToDelete?.label ?? "")\"?",
            isPresented: Binding(
                get: { postProcModelToDelete != nil },
                set: { if !$0 { postProcModelToDelete = nil } }
            )
        ) {
            Button("Cancel", role: .cancel) {
                postProcModelToDelete = nil
            }
            Button("Delete", role: .destructive) {
                guard let option = postProcModelToDelete else { return }
                deletePostProcModel(option)
                postProcModelToDelete = nil
            }
        } message: {
            Text(postProcessorDeleteMessage)
        }
        .alert(
            postProcessorUpdateTitle,
            isPresented: Binding(
                get: { postProcModelToUpdate != nil },
                set: { if !$0 { postProcModelToUpdate = nil } }
            )
        ) {
            Button("Cancel", role: .cancel) {
                postProcModelToUpdate = nil
            }
            Button("Update") {
                guard let option = postProcModelToUpdate else { return }
                startPostProcDownload(option)
                postProcModelToUpdate = nil
            }
        } message: {
            Text(postProcessorUpdateMessage)
        }
        .alert(
            "Update \(nemotronToUpdate?.label ?? "")?",
            isPresented: Binding(
                get: { nemotronToUpdate != nil },
                set: { if !$0 { nemotronToUpdate = nil } }
            )
        ) {
            Button("Cancel", role: .cancel) {
                nemotronToUpdate = nil
            }
            Button("Update", role: .destructive) {
                guard let option = nemotronToUpdate else { return }
                updateNemotron35(option)
                nemotronToUpdate = nil
            }
        } message: {
            Text("The installed files are removed first, then the new build downloads. Dictation with this model is unavailable until it finishes.")
        }
        .alert(
            "Download \(bodhanVariantToDownload?.label ?? "variant")?",
            isPresented: Binding(
                get: { bodhanVariantToDownload != nil },
                set: { if !$0 { bodhanVariantToDownload = nil } }
            )
        ) {
            Button("Cancel", role: .cancel) {
                bodhanVariantToDownload = nil
            }
            Button("Download") {
                guard let option = bodhanVariantToDownload else { return }
                selectBodhanVariant(option.model)
                startDownload(option)
                bodhanVariantToDownload = nil
            }
        } message: {
            Text(ModelsRowChipResolver.variantDownloadMessage(label: bodhanVariantToDownload?.label,
                                                              size: bodhanVariantToDownload?.sizeLabel))
        }
        .alert(
            "Delete \"\(MeetingLiveCaptionModelStore.label)\"?",
            isPresented: $showDeleteLiveCaptionModelConfirmation
        ) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                deleteLiveCaptionModel()
            }
        } message: {
            Text("Live meetings will fall back to standard chunk-by-chunk captions until this model is downloaded again.")
        }
        .alert("Delete \(cotypistModelToDelete?.label ?? "model")?", isPresented: Binding(
            get: { cotypistModelToDelete != nil },
            set: { if !$0 { cotypistModelToDelete = nil } }
        )) {
            Button("Delete", role: .destructive) {
                if let model = cotypistModelToDelete { cotypist.delete(model) }
                cotypistModelToDelete = nil
            }
            Button("Cancel", role: .cancel) { cotypistModelToDelete = nil }
        } message: {
            Text("Its files are removed from this Mac. You can download it again later.")
        }
    }

    private var postProcessorUpdateTitle: String {
        guard let option = postProcModelToUpdate else { return "" }
        return "Update \(option.label)?"
    }

    private var postProcessorUpdateMessage: String {
        guard let option = postProcModelToUpdate,
              let update = appState.modelLibrary.cleanupModelUpdates[option.id] else { return "" }
        let installed = appState.modelLibrary.installedCleanupReleases[option.id]
        let size = ByteCountFormatter.string(fromByteCount: update.downloadByteCount(replacing: installed), countStyle: .file)
        return (update.notes.map { $0 + "\n\n" } ?? "")
            + "\(size) download. Cleanup keeps using the current model until the update finishes."
    }

    private var postProcessorDeleteMessage: String {
        guard let option = postProcModelToDelete, !option.isDownloadable else {
            return "The downloaded model files will be removed from this Mac. You can download the model again later."
        }
        return "The downloaded model files will be removed from this Mac. This legacy model is no longer available to download, so deleting it is permanent."
    }

    private var activeFeatureTourTarget: FeatureTourTarget? {
        appState.activeFeatureTourTarget
    }

    private func liveCaptionModelCard(entry: ModelsListEntry) -> some View {
        let isActive = isLiveCaptionModelDownloaded
            && appState.config.enableLiveStreamingPartials
            && appState.config.resolvedMeetingLiveCaptionBackend == .parakeetRealtimeEOU

        return VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            ModelsPaneText("Fast English captions during meetings. A preview only; your meeting model creates the transcript you keep.")
            paneFacts(entry, extra: [("Languages", "English")])

            if isDownloadingLiveCaptionModel {
                downloadProgressView(
                    for: MeetingLiveCaptionModelStore.modelID,
                    fallbackProgress: liveCaptionDownloadProgress
                )
            }

            if let operation = appState.pendingModelFileOperations[MeetingLiveCaptionModelStore.modelID] {
                modelOperationStatus(operation)
            } else {
                liveCaptionActionButtons(isActive: isActive)
            }
            modelOperationFailure(for: MeetingLiveCaptionModelStore.modelID)
        }
        .modelFormGroup()
    }

    private func liveCaptionActionButtons(isActive: Bool) -> some View {
        var buttons: [ModelsInspectorButton] = []
        if isDownloadingLiveCaptionModel {
            let pauseTitle = downloadPauseTitle(for: MeetingLiveCaptionModelStore.modelID,
                                                isDownloading: true, fallbackProgress: liveCaptionDownloadProgress)
            buttons.append(ModelsInspectorButton(
                id: "pause", title: isCancellingLiveCaptionModelDownload ? "Pausing…" : pauseTitle,
                isEnabled: !isCancellingLiveCaptionModelDownload,
                perform: { pauseLiveCaptionModelDownload() }))
        } else if isLiveCaptionModelDownloaded {
            if !isActive {
                buttons.append(ModelsInspectorButton(
                    id: "set-active", title: "Set Active", prominent: true,
                    perform: {
                        controller.updateConfig {
                            $0.meetingLiveCaptionBackend = MeetingLiveCaptionBackend.parakeetRealtimeEOU.rawValue
                            $0.enableLiveStreamingPartials = true
                        }
                    }))
            }
            buttons.append(ModelsInspectorButton(
                id: "delete", title: "Delete live caption model",
                isEnabled: controller.canModifyModelFiles,
                perform: { showDeleteLiveCaptionModelConfirmation = true }))
        } else {
            buttons.append(ModelsInspectorButton(
                id: "download", title: "Download", prominent: true,
                perform: { startLiveCaptionModelDownload() }))
        }
        return inspectorActionGroups(buttons)
    }

    /// Pauses the live caption download; a later Download resumes it.
    private func pauseLiveCaptionModelDownload() {
        guard !isCancellingLiveCaptionModelDownload else { return }
        let task = liveCaptionDownloadTask
        task?.cancel()
        let cancellationGeneration = liveCaptionDownloadGeneration.begin()
        isCancellingLiveCaptionModelDownload = true
        Task {
            let shouldCancel = await MainActor.run {
                liveCaptionDownloadGeneration.contains(cancellationGeneration)
            }
            guard shouldCancel else { return }
            await ManagedASRModelDownloader.cancelAndWait(
                modelID: MeetingLiveCaptionModelStore.modelID
            )
            _ = await task?.value
            await MainActor.run {
                guard liveCaptionDownloadGeneration.clear(cancellationGeneration) else { return }
                liveCaptionDownloadTask = nil
                isDownloadingLiveCaptionModel = false
                isCancellingLiveCaptionModelDownload = false
                liveCaptionDownloadProgress = 0
            }
        }
        liveCaptionDownloadProgress = 0
        if let snapshot = downloadSnapshots[MeetingLiveCaptionModelStore.modelID] {
            downloadSnapshots[MeetingLiveCaptionModelStore.modelID] = snapshot.replacing(
                phase: .paused,
                message: "Paused. Select Download to resume."
            )
        }
    }

    private func startLiveCaptionModelDownload() {
        guard !isDownloadingLiveCaptionModel,
              appState.pendingModelFileOperations[MeetingLiveCaptionModelStore.modelID] == nil else { return }
        isCancellingLiveCaptionModelDownload = false
        isDownloadingLiveCaptionModel = true
        liveCaptionDownloadProgress = 0
        downloadSnapshots.removeValue(forKey: MeetingLiveCaptionModelStore.modelID)
        let generation = liveCaptionDownloadGeneration.begin()
        liveCaptionDownloadTask = Task {
            // Refresh once after files settle, including cancellation/failure races.
            // The controller coalesces requests and scans off the main actor.
            defer { controller.refreshSettingsModelAvailability(force: true) }
            do {
                try await MeetingLiveCaptionModelStore.download { progress in
                    Task { @MainActor in
                        guard liveCaptionDownloadGeneration.contains(generation) else { return }
                        liveCaptionDownloadProgress = progress
                    }
                } progressSnapshot: { snapshot in
                    Task { @MainActor in
                        guard liveCaptionDownloadGeneration.contains(generation) else { return }
                        downloadSnapshots[MeetingLiveCaptionModelStore.modelID] = snapshot
                        if let fraction = snapshot.fractionCompleted {
                            liveCaptionDownloadProgress = fraction
                        }
                    }
                }
                guard !Task.isCancelled,
                      liveCaptionDownloadGeneration.contains(generation)
                else { return }
                isLiveCaptionModelDownloaded = true
            } catch is CancellationError {
                // Cancellation is an expected user action.
            } catch {
                fputs("[transcriber-native] live caption model download failed: \(error)\n", stderr)
            }
            guard liveCaptionDownloadGeneration.clear(generation) else { return }
            isDownloadingLiveCaptionModel = false
            isCancellingLiveCaptionModelDownload = false
            liveCaptionDownloadProgress = 0
            liveCaptionDownloadTask = nil
            if isLiveCaptionModelDownloaded {
                downloadSnapshots.removeValue(forKey: MeetingLiveCaptionModelStore.modelID)
            }
        }
    }

    private func deleteLiveCaptionModel() {
        let modelID = MeetingLiveCaptionModelStore.modelID
        guard let mutation = controller.beginModelFileOperation(.deleting, modelID: modelID) else { return }
        Task {
            var failure: String?
            defer { controller.endModelFileOperation(mutation, modelID: modelID, failure: failure) }
            do {
                try await Task.detached(priority: .userInitiated) {
                    try MeetingLiveCaptionModelStore.delete()
                }.value
                isLiveCaptionModelDownloaded = false
                if appState.config.resolvedMeetingLiveCaptionBackend == .parakeetRealtimeEOU {
                    controller.updateConfig { $0.enableLiveStreamingPartials = false }
                }
            } catch {
                fputs("[transcriber-native] live caption model delete failed: \(error)\n", stderr)
                failure = "Couldn’t delete \(MeetingLiveCaptionModelStore.label): \(error.localizedDescription)"
                isLiveCaptionModelDownloaded = MeetingLiveCaptionModelStore.isDownloaded()
            }
        }
    }

    @ViewBuilder
    private func bodhanCard(entry: ModelsListEntry, selection: Binding<String>, isCore: Bool) -> some View {
        let variants = BackendOption.compatibleOptions(BackendOption.bodhanFamily).filter { BodhanModel(rawValue: $0.model)?.isCore == isCore }
        if let selected = variants.first(where: { $0.model == selection.wrappedValue }) ?? variants.first {
            modelCard(option: selected, entry: variantEntry(entry, selected), precisionSelection: selection)
        }
    }

    // MARK: - 5. CARDS

    private func cotypistModelCard(_ model: CotypistModel, entry: ModelsListEntry) -> some View {
        let state = cotypist.state(of: model)
        let isSelected = appState.config.cotypistModel == model

        return VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            ModelsPaneText(model.summary)
            paneFacts(entry)

            if case .downloading(let fraction) = state {
                downloadProgressView(for: "cotypist-" + model.rawValue, fallbackProgress: fraction,
                                     snapshot: cotypist.downloadSnapshots[model])
            }
            if case .failed(let message) = state {
                Text("Download failed: \(message)")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.destructiveText)
                    .lineLimit(2)
            }

            cotypistActionButtons(model: model, state: state, isSelected: isSelected)
        }
        .modelFormGroup()
    }

    private func cotypistActionButtons(model: CotypistModel, state: CotypistSetup.ModelState, isSelected: Bool) -> some View {
        if case .unavailable = state {
            return AnyView(Text("Coming soon")
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textTertiary))
        }
        var buttons: [ModelsInspectorButton] = []
        switch state {
        case .downloading(let fraction):
            let pauseTitle = downloadSummary(for: "cotypist-" + model.rawValue, variantID: model.rawValue,
                                             fallbackProgress: fraction, isDownloading: true,
                                             snapshot: cotypist.downloadSnapshots[model]).pauseTitle
            buttons.append(ModelsInspectorButton(
                id: "pause", title: pauseTitle,
                perform: { cotypist.cancelDownload(model) }))
        case .ready:
            if !isSelected {
                buttons.append(ModelsInspectorButton(
                    id: "set-active", title: "Use for Cotypist", prominent: true,
                    perform: { controller.setSettingFromUI("cotypist_model", value: model.rawValue) }))
                buttons.append(ModelsInspectorButton(
                    id: "delete", title: "Delete \(model.label)",
                    perform: { cotypistModelToDelete = model }))
            }
        case .missing, .failed:
            buttons.append(ModelsInspectorButton(
                id: "download", title: "Download", prominent: true,
                perform: { cotypist.download(model) }))
        case .unavailable:
            break
        }
        return AnyView(inspectorActionGroups(buttons))
    }

    /// The pane's buttons: the main action filled in Mist, the others bordered, each label inside
    /// its pill so the whole pill is clickable. Labels keep one line; a row too narrow for every
    /// button wraps to a second line instead.
    private func modelCardButton(_ title: String, prominent: Bool = true, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(TranscriberTheme.font(size: 12, weight: .medium))
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, rem(10))
                .frame(minHeight: rem(28))
        }
        .buttonStyle(.transcriber(prominent ? .primary : .secondary))
    }

    /// Delete in coral with a hairline edge; every delete waits for a confirmation.
    private func modelDeleteButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text("Delete")
                .font(TranscriberTheme.font(size: 12, weight: .medium))
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, rem(10))
                .frame(minHeight: rem(28))
        }
        .buttonStyle(.transcriber(.destructive))
        .help(title)
        .accessibilityLabel(title)
    }

    private func selectQuillModel(backend: TranscriptCleanupBackendOption, model: String) {
        controller.updateConfig {
            $0.quilBackend = backend.backend
            $0.quilModel = model
        }
        if appState.config.enableQuilMode {
            _ = controller.ensureQuilModelIsAvailable()
        }
    }

    private func gemmaCleanupModelCard(_ model: Gemma4LiteRTModel, entry: ModelsListEntry, forQuill: Bool = false) -> some View {
        let option = BackendOption.gemma4LiteRT(model)
        let isDownloaded = downloadedModels.contains(option.model)
        let isCompatible = forQuill || TranscriptCleanupBackendOption.gemma4LiteRT
            .isCompatible(with: appState.selectedBackend)

        return VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            modelCard(
                option: option,
                entry: entry,
                isActive: isDownloaded
                    && (forQuill
                        ? appState.config.quilBackend == TranscriptCleanupBackendOption.gemma4LiteRT.backend && appState.config.quilModel == model.repoID
                        : appState.selectedPostProcessorBackend == .gemma4LiteRT && appState.config.postProcessorGemmaModel == model.repoID),
                onSetActive: {
                    if forQuill {
                        selectQuillModel(backend: .gemma4LiteRT, model: model.repoID)
                    } else {
                        controller.selectGemma4PostProcessor(model)
                    }
                },
                description: model.isCleanupOnly ? option.description : forQuill
                    ? "An experimental local model for rewriting and generating text with Quill. Shares its download with dictation and cleanup."
                    : "An experimental local option for filler removal, formatting, and obvious transcript errors. It shares the \(model.label) download with dictation and Quill.",
                activeLabel: forQuill ? "Quill Selected" : "Cleanup Active",
                downloadedLabel: isCompatible ? "Downloaded" : "Used for Dictation",
                actionTitle: forQuill ? "Use for Quill" : "Use for Cleanup",
                activationDisabledReason: isCompatible
                    ? nil
                    : "Unavailable while Gemma 4 is selected for dictation. Choose another dictation model first."
            )
            gemmaModelUsesCard(model: model, isDownloaded: isDownloaded)
        }
    }

    /// Every feature sharing this Gemma download, drawn through the shared model use list, and
    /// the removal block naming the shared file and why Delete download stays disabled until
    /// every active feature switches away.
    private func gemmaUses(for model: Gemma4LiteRTModel, isDownloaded: Bool) -> [TranscriberModelUseList.Use] {
        let gemmaOption = BackendOption.gemma4LiteRT(model)
        return ModelsUseLogic.gemmaUses(
            isDownloaded: isDownloaded,
            quillIsActive: isGemmaActive(model, forQuill: true),
            dictationIsActive: appState.selectedBackend.backend == gemmaOption.backend
                && appState.selectedBackend.model == model.repoID,
            cleanupIsActive: isGemmaActive(model, forQuill: false))
    }

    /// The reason a shared Gemma file is blocked from deletion, or nil when every use has
    /// switched away or the file is not a shared Gemma model.
    private func deleteBlockedReason(for option: BackendOption) -> String? {
        guard let model = gemmaModel(for: option) else { return nil }
        return ModelsRemovalPolicy.blockedReason(
            uses: gemmaUses(for: model, isDownloaded: downloadedModels.contains(option.model)))
    }

    /// Whether a model delete may run, guarding every shared Gemma file through the same policy
    /// as its uses card.
    private func canDeleteModel(_ option: BackendOption) -> Bool {
        deleteBlockedReason(for: option) == nil
    }

    private func gemmaModel(for option: BackendOption) -> Gemma4LiteRTModel? {
        Gemma4LiteRTModel.allCases.first { BackendOption.gemma4LiteRT($0) == option }
    }

    private var modelDeleteConfirmation: ModelsRemovalConfirmation? {
        guard let option = modelToDelete, let model = gemmaModel(for: option) else { return nil }
        return ModelsUseLogic.removalConfirmation(title: option.label, size: option.sizeLabel,
                                                  uses: gemmaUses(for: model, isDownloaded: downloadedModels.contains(option.model)))
    }

    @ViewBuilder
    private func gemmaModelUsesCard(model: Gemma4LiteRTModel, isDownloaded: Bool) -> some View {
        let repo = model.repoID
        let uses = gemmaUses(for: model, isDownloaded: isDownloaded)
        let blocked = ModelsRemovalPolicy.blockedReason(uses: uses)
        TranscriberCard(style: .inset, inset: TranscriberTheme.spacing12, showsBorder: false) {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                Text("Shared download · features")
                    .font(TranscriberTheme.sectionHeading())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                TranscriberModelUseList(uses: uses)
                if ModelsQuillChangeLogic.showsPopup(for: model) {
                    changeQuillModelPopup(excluding: model)
                }
                SettingsDivider()
                Text(ModelsRemovalPolicy.removeTitle)
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                if let blocked {
                    Text(blocked)
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                modelDeleteButton(ModelsRemovalPolicy.blockedTitle) {
                    modelToDelete = BackendOption.gemma4LiteRT(model)
                }
                .disabled(blocked != nil || !isDownloaded || !controller.canModifyModelFiles || appState.pendingModelFileOperations[repo] != nil)
            }
        }
    }

    /// The full-width pop-up that switches Quill to another model, drawn under the shared uses
    /// so the removal block's switch-first instruction has its control in the same pane.
    private func changeQuillModelPopup(excluding model: Gemma4LiteRTModel) -> some View {
        TranscriberMenuTrigger(itemID: "models.change-quill-model", title: "Change Quill model",
                          sections: quillModelChangeSections(excluding: model),
                          keepsSectionTitles: true, help: "Switch Quill to another model") {
            HStack(spacing: TranscriberTheme.spacing8) {
                Text("Change Quill model")
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .lineLimit(1)
                Spacer(minLength: TranscriberTheme.spacing4)
                TranscriberIcon(.caretDown, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, TranscriberTheme.spacing8)
            .frame(height: TranscriberTheme.controlHeight)
            .frame(maxWidth: .infinity)
            .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
            .overlay {
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                    .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
                    .allowsHitTesting(false)
            }
            .contentShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
        }
        .accessibilityIdentifier("models.change-quill-model")
    }

    /// The picks the Change Quill model pop-up offers. Another installed general-purpose Gemma
    /// can take over from this download; when none is installed the pop-up offers the missing
    /// downloads instead, so nobody is told to switch to a model that is not on the Mac.
    private func quillModelChangeSections(excluding model: Gemma4LiteRTModel) -> [TranscriberActionSection] {
        let installed = ModelsQuillChangeLogic.installedAlternatives(excluding: model, downloaded: downloadedModels)
        if ModelsRemovalPolicy.pickerOffersDownloads(installedAlternatives: installed.count) {
            let downloads = ModelsQuillChangeLogic.downloadAlternatives(excluding: model, downloaded: downloadedModels).map { choice in
                TranscriberAction(id: "quill-download-\(choice.repoID)", title: "Download \(choice.label)",
                             symbol: "arrow.down.circle") {
                    startDownload(BackendOption.gemma4LiteRT(choice))
                }
            }
            return [TranscriberActionSection(id: "quill-model-downloads", title: "Download a model", actions: downloads)]
        }
        let rows = installed.map { choice in
            TranscriberAction(id: "quill-model-\(choice.repoID)", title: choice.label, symbol: "",
                         isChosen: appState.config.quilBackend == TranscriptCleanupBackendOption.gemma4LiteRT.backend
                             && appState.config.quilModel == choice.repoID) {
                selectQuillModel(backend: .gemma4LiteRT, model: choice.repoID)
            }
        }
        return [TranscriberActionSection(id: "quill-model-installed", title: "Installed models",
                                    actions: rows, kind: .radio)]
    }

    private func postProcModelCard(_ option: PostProcessorOption, entry: ModelsListEntry) -> some View {
        let isDownloaded = downloadedPostProcModels.contains(option.id)
        let isActive = isDownloaded && isPostProcessorActive(option)
        let isDownloading = downloadingPostProcModels.contains(option.id)
        let progress = downloadProgressPostProc[option.id] ?? 0
        let showsDownloadStatus = shouldShowDownloadStatus(for: option.id, isDownloading: isDownloading)
        let availableUpdate = isDownloaded ? appState.modelLibrary.cleanupModelUpdates[option.id] : nil
        let updateNotice = availableUpdate.map { _ in
            ModelsUpdateNoticeLogic.notice(modelName: option.label, installedBuild: "Legacy",
                                           activeFeature: "Cleanup", updateActivates: isActive)
        }

        return VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            ModelsPaneText(option.description)
            paneFacts(entry)

            if let availableUpdate, let updateNotice {
                let notes = availableUpdate.notes.map { " \($0)" } ?? ""
                TranscriberNotice(style: .info, message: "\(updateNotice.title). \(updateNotice.message)\(notes)")
            }

            if showsDownloadStatus {
                downloadProgressView(
                    for: option.id,
                    fallbackProgress: progress,
                    fallbackMessage: downloadMessages[option.id],
                    isDownloading: isDownloading
                )
            }

            if let operation = appState.pendingModelFileOperations[option.id] {
                modelOperationStatus(operation)
            } else {
                postProcActionButtons(option: option, isActive: isActive, isDownloaded: isDownloaded,
                                      isDownloading: isDownloading, progress: progress,
                                      availableUpdate: availableUpdate, updateNotice: updateNotice)
            }
            modelOperationFailure(for: option.id)
        }
        .modelFormGroup()
    }

    private func postProcActionButtons(option: PostProcessorOption, isActive: Bool, isDownloaded: Bool,
                                       isDownloading: Bool, progress: Double,
                                       availableUpdate: CleanupModelRelease?,
                                       updateNotice: ModelsUpdateResult?) -> some View {
        let pauseTitle = downloadPauseTitle(for: option.id, isDownloading: isDownloading,
                                            fallbackProgress: progress)
        let isPaused = downloadSnapshots[option.id]?.phase == .paused
        if isDownloading {
            let cancelling = appState.modelLibrary.cancellingDownloads.contains(option.id)
            return AnyView(inspectorActionGroups([ModelsInspectorButton(
                id: "pause", title: cancelling ? "Pausing…" : pauseTitle, isEnabled: !cancelling,
                perform: { cancelPostProcDownload(option) })]))
        }
        if isDownloaded {
            var buttons: [ModelsInspectorButton] = []
            if let availableUpdate, let updateNotice {
                buttons.append(ModelsInspectorButton(
                    id: "update", title: updateNotice.updateTitle,
                    prominent: true, isEnabled: controller.canModifyModelFiles,
                    help: availableUpdate.notes ?? "An improved version of this model is available.",
                    perform: { postProcModelToUpdate = option }))
            }
            if !isActive {
                // Until updated, choosing this card runs the older model.
                let alternativeTitle = updateNotice?.alternativeTitle ?? "Use for Cleanup"
                buttons.append(ModelsInspectorButton(
                    id: "set-active", title: alternativeTitle, prominent: updateNotice == nil,
                    perform: { controller.selectPostProcessor(option) }))
            }
            buttons.append(ModelsInspectorButton(
                id: "delete", title: "Delete \(option.label)",
                perform: { postProcModelToDelete = option }))
            return AnyView(inspectorActionGroups(buttons))
        }
        if option.isDownloadable {
            return AnyView(inspectorActionGroups([ModelsInspectorButton(
                id: "download", title: isPaused ? pauseTitle : "Download", prominent: true,
                perform: { startPostProcDownload(option) })]))
        }
        return AnyView(Text("No longer available")
            .font(TranscriberTheme.caption())
            .foregroundStyle(TranscriberTheme.textTertiary))
    }

    private func familyCard(
        entry: ModelsListEntry,
        subtitle: String,
        defaultBadge: String,
        selection: Binding<String>,
        options: [BackendOption]
    ) -> some View {
        let selectedOption = options.first(where: { $0.model == selection.wrappedValue }) ?? options[0]
        let isActive = appState.selectedBackend == selectedOption
        let isDownloaded = downloadedModels.contains(selectedOption.model)
        let isDownloading = downloadingModels.contains(selectedOption.model)
        let progress = downloadProgress[selectedOption.model] ?? 0
        let showsDownloadStatus = shouldShowDownloadStatus(for: selectedOption.model, isDownloading: isDownloading)
        let incompatibilityReason = selectedOption.incompatibilityReason()

        return VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            ModelsPaneText(selectedOption.description.isEmpty ? subtitle : selectedOption.description)
            paneFacts(variantEntry(entry, selectedOption), extra: [("Default", defaultBadge)])

            inspectorField("variant") {
                let variantChoices = options.map { option in
                    TranscriberAction(id: option.model, title: option.label, symbol: "cpu")
                }
                let variantIndex = options.firstIndex(where: { $0.model == selection.wrappedValue })
                TranscriberPopUpButton(itemID: paneControlID("variant"), label: "Variant", choices: variantChoices,
                                  selectedIndex: variantIndex, width: 220,
                                  isEnabled: incompatibilityReason == nil) { index in
                    guard options.indices.contains(index) else { return }
                    selection.wrappedValue = options[index].model
                }
                .frame(maxWidth: rem(220), alignment: .leading)
            }

            if selectedOption == .parakeetRedux {
                Text("[Moondream](https://huggingface.co/moondream/parakeet-redux) · [Core ML by FluidInference](https://huggingface.co/FluidInference/parakeet-redux-coreml) · [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
            }

            if selectedOption.supportsWhisperLanguageSelection {
                inspectorField("language") {
                    TranscriberSettingControl(controller: controller, id: "whisper_language",
                                        allowedChoiceIDs: Set(WhisperKitLanguage.choices(for: selectedOption.model).map(\.rawValue)))
                        .frame(maxWidth: rem(220), alignment: .leading)
                        .disabled(incompatibilityReason != nil)
                        .accessibilityIdentifier(paneControlID("language"))
                }
            }

            parakeetLanguageControls(for: selectedOption)

            if showsDownloadStatus, incompatibilityReason == nil {
                downloadProgressView(
                    for: selectedOption.model,
                    fallbackProgress: progress,
                    fallbackMessage: downloadMessages[selectedOption.model],
                    isDownloading: isDownloading
                )
            }

            if let incompatibilityReason {
                Label { Text(incompatibilityReason) } icon: { TranscriberIcon(.warning, size: TranscriberTheme.glyphMedium) }
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
            }

            actionButtons(
                for: selectedOption,
                isActive: isActive,
                isDownloaded: isDownloaded,
                isDownloading: isDownloading,
                incompatibilityReason: incompatibilityReason
            )
        }
        .modelFormGroup()
    }

    /// The one download presentation the list row, the pane and the Pause action read.
    private func downloadSummary(for modelID: String, variantID: String, fallbackProgress: Double,
                                 isDownloading: Bool,
                                 snapshot externalSnapshot: ModelDownloadProgress? = nil) -> ModelsDownloadSummary {
        let snapshot = externalSnapshot ?? downloadSnapshots[modelID]
        if let snapshot {
            return ModelsDownloadLogic.summary(modelID: modelID, variantID: variantID, phase: snapshot.phase,
                                               completedBytes: snapshot.completedBytes,
                                               totalBytes: snapshot.totalBytes)
        }
        let phase: ModelDownloadPhase = isDownloading ? .downloading : .failed
        return ModelsDownloadLogic.summary(modelID: modelID, variantID: variantID, phase: phase,
                                           fraction: fallbackProgress)
    }

    private func downloadPauseTitle(for modelID: String, isDownloading: Bool,
                                    fallbackProgress: Double = 0,
                                    snapshot externalSnapshot: ModelDownloadProgress? = nil) -> String {
        downloadSummary(for: modelID, variantID: modelID, fallbackProgress: fallbackProgress,
                        isDownloading: isDownloading, snapshot: externalSnapshot).pauseTitle
    }

    @ViewBuilder
    private func downloadProgressView(
        for modelID: String,
        fallbackProgress: Double,
        fallbackMessage: String? = nil,
        isDownloading: Bool = true,
        snapshot externalSnapshot: ModelDownloadProgress? = nil
    ) -> some View {
        let snapshot = externalSnapshot ?? downloadSnapshots[modelID]
        let summary = downloadSummary(for: modelID, variantID: modelID, fallbackProgress: fallbackProgress,
                                      isDownloading: isDownloading, snapshot: snapshot)
        // Downloads this view doesn't own (Cotypist's) pass their snapshot in.
        if let snapshot {
            VStack(alignment: .leading, spacing: rem(4)) {
                if summary.paneShowsProgress {
                    ProgressView(value: summary.fraction)
                        .tint(TranscriberTheme.accent)
                }

                if let currentFile = snapshot.currentFile?.split(separator: "/").last.map(String.init), !currentFile.isEmpty {
                    Text("\(downloadPhaseLabel(snapshot.phase)): \(currentFile)")
                        .font(TranscriberTheme.captionMedium())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                } else {
                    Text(snapshot.message ?? downloadPhaseLabel(snapshot.phase))
                        .font(TranscriberTheme.captionMedium())
                        .foregroundStyle(snapshot.phase == .failed ? TranscriberTheme.destructiveText : TranscriberTheme.textSecondary)
                }

                if let detail = downloadDetailText(snapshot, summary: summary), !detail.isEmpty {
                    Text(detail)
                        .font(TranscriberTheme.metadata())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                }
            }
        } else {
            VStack(alignment: .leading, spacing: rem(4)) {
                // Only show a moving bar while a download is actually in flight — a failure with
                // no snapshot (e.g. an instant OS-compatibility rejection) can leave a stale
                // message behind with nothing in progress to animate.
                if isDownloading, summary.paneShowsProgress {
                    ProgressView(value: summary.fraction)
                        .tint(TranscriberTheme.accent)
                }
                Text(fallbackMessage ?? "\(summary.percentText) downloading…")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
        }
    }

    private func downloadPhaseLabel(_ phase: ModelDownloadPhase) -> String {
        switch phase {
        case .downloading: return "Downloading"
        case .preparing: return "Preparing"
        case .ready: return "Ready"
        case .paused: return "Download paused"
        case .failed: return "Failed"
        }
    }

    private func downloadDetailText(_ snapshot: ModelDownloadProgress, summary: ModelsDownloadSummary) -> String? {
        var details: [String] = []
        if snapshot.totalFileCount > 0 {
            let completed = min(max(snapshot.completedFileCount, 0), snapshot.totalFileCount)
            let remaining = snapshot.totalFileCount - completed
            details.append("\(completed) of \(snapshot.totalFileCount) \(downloadFileNoun(snapshot.totalFileCount))")
            if remaining > 0 {
                details.append("\(remaining) \(downloadFileNoun(remaining)) left")
            }
        }
        if let total = snapshot.totalBytes, total > 0 {
            if !summary.transferredText.isEmpty { details.append(summary.transferredText) }
            if snapshot.completedBytes < total {
                details.append("\(ModelDownloadDisplayFormatting.bytes(total - snapshot.completedBytes)) left")
            }
        } else if let currentTotal = snapshot.currentFileTotalBytes, currentTotal > 0 {
            details.append("\(ModelDownloadDisplayFormatting.bytes(snapshot.currentFileCompletedBytes)) / \(ModelDownloadDisplayFormatting.bytes(currentTotal))")
            if snapshot.currentFileCompletedBytes < currentTotal {
                details.append("\(ModelDownloadDisplayFormatting.bytes(currentTotal - snapshot.currentFileCompletedBytes)) left in file")
            }
        }
        if snapshot.phase == .downloading {
            if snapshot.bytesPerSecond > 0 {
                details.append("\(ModelDownloadDisplayFormatting.rate(snapshot.bytesPerSecond))")
            }
            if let eta = snapshot.estimatedSecondsRemaining,
               let formattedETA = ModelDownloadDisplayFormatting.eta(eta) {
                details.append("\(formattedETA) left")
            }
            if snapshot.retryCount > 0 {
                details.append("retry \(snapshot.retryCount)/3")
            }
        } else if let message = snapshot.message, !message.isEmpty {
            details.append(message)
        }
        return details.isEmpty ? nil : details.joined(separator: " · ")
    }

    private func downloadFileNoun(_ count: Int) -> String {
        count == 1 ? "file" : "files"
    }

    private func shouldShowDownloadStatus(for modelID: String, isDownloading: Bool) -> Bool {
        guard let phase = downloadSnapshots[modelID]?.phase else {
            return isDownloading || downloadMessages[modelID] != nil
        }
        return isDownloading || phase == .paused || phase == .failed
    }

    private func logoForBackend(_ option: BackendOption) -> String? {
        if option == .phonon25 { return "fermion-logo" }
        switch option.backend {
        case "fluidaudio": return "nvidia-logo"
        case "parakeet-unified": return "nvidia-logo"
        case "whisper": return "openai-logo"
        case "medasr": return "google-logo"
        case "cohere": return "cohere-logo"
        case "qwen": return "qwen-logo"
        case "nemotron35": return "nvidia-logo"
        case "bodhan": return "bodhan-logo"
        case "sensevoice": return "qwen-logo"
        case "gemma4-litert": return "google-logo"
        case "apple-speech": return "apple-system-logo"
        default: return nil
        }
    }

    private struct ModelsInspectorButton: Identifiable {
        let id: String
        let title: String
        var prominent = false
        var isEnabled = true
        var help: String? = nil
        let perform: () -> Void
    }

    /// Draws the inspector actions in the shared group order, so switching controls stay in the
    /// action group and destructive actions sit in their own group below them.
    @ViewBuilder
    private func inspectorActionGroups(_ buttons: [ModelsInspectorButton]) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            ForEach(ModelsInspectorLayout.groupOrder, id: \.self) { group in
                let grouped = buttons.filter { ModelsInspectorLayout.group(for: $0.id) == group }
                if !grouped.isEmpty {
                    TranscriberWordFlowLayout(spacing: TranscriberTheme.spacing8) {
                        ForEach(grouped) { button in
                            if group == ModelsInspectorLayout.destructiveGroup {
                                modelDeleteButton(button.title, action: button.perform)
                                    .disabled(!button.isEnabled)
                                    .help(button.help ?? button.title)
                            } else {
                                modelCardButton(button.title, prominent: button.prominent, action: button.perform)
                                    .disabled(!button.isEnabled)
                                    .help(button.help ?? button.title)
                            }
                        }
                    }
                }
            }
        }
    }

    /// One field row of the inspector: its label in the one shared field column and its control beside it.
    @ViewBuilder
    private func inspectorField(_ fieldID: String, @ViewBuilder control: () -> some View) -> some View {
        let column = ModelsInspectorLayout.column(for: fieldID)
        HStack(alignment: .center, spacing: TranscriberTheme.spacing12) {
            Text(ModelsInspectorLayout.fieldTitles[fieldID] ?? fieldID.capitalized)
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textTertiary)
                .frame(width: rem(ModelsInspectorLayout.fieldColumnWidth), alignment: .leading)
            control()
        }
        .accessibilityIdentifier("models.inspector.\(column).\(fieldID)")
    }

    private func paneControlID(_ chipID: String) -> String {
        ModelsChipTargetLogic.paneEquivalentIDs(chipIDs: [chipID]).first ?? chipID
    }

    private func actionButtons(
        for option: BackendOption,
        isActive: Bool,
        isDownloaded: Bool,
        isDownloading: Bool,
        actionTitle: String = "Set Active",
        activationDisabledReason: String? = nil,
        incompatibilityReason: String? = nil,
        onSetActive: (() -> Void)? = nil
    ) -> some View {
        let operation = appState.pendingModelFileOperations[option.model]
        let buttons = operation == nil
            ? backendInspectorButtons(for: option, isActive: isActive, isDownloaded: isDownloaded,
                                      isDownloading: isDownloading, actionTitle: actionTitle,
                                      activationDisabledReason: activationDisabledReason,
                                      incompatibilityReason: incompatibilityReason, onSetActive: onSetActive)
            : []
        return VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            // A delete/update in flight replaces Set Active and Delete, so neither can select or
            // remove a model while its files are changing.
            if let operation {
                modelOperationStatus(operation)
            } else {
                inspectorActionGroups(buttons)
            }
            modelOperationFailure(for: option.model)
        }
    }

    private func backendInspectorButtons(
        for option: BackendOption,
        isActive: Bool,
        isDownloaded: Bool,
        isDownloading: Bool,
        actionTitle: String,
        activationDisabledReason: String?,
        incompatibilityReason: String?,
        onSetActive: (() -> Void)?
    ) -> [ModelsInspectorButton] {
        let progress = downloadProgress[option.model] ?? 0
        let pauseTitle = downloadPauseTitle(for: option.model, isDownloading: isDownloading,
                                            fallbackProgress: progress)
        var buttons: [ModelsInspectorButton] = []
        if isDownloading {
            let cancelling = appState.modelLibrary.cancellingDownloads.contains(option.model)
            buttons.append(ModelsInspectorButton(
                id: "pause", title: cancelling ? "Pausing…" : pauseTitle, isEnabled: !cancelling,
                perform: { cancelDownload(option) }))
        } else if isDownloaded {
            // The update is the one filled button while it is offered, as with cleanup models.
            let offersUpdate = option.backend == BackendOption.nemotron35Multilingual.backend && nemotron35UpdateAvailable
            if offersUpdate {
                buttons.append(ModelsInspectorButton(
                    id: "update", title: "Update…", prominent: true,
                    isEnabled: incompatibilityReason == nil && controller.canModifyModelFiles,
                    help: incompatibilityReason ?? "Update", perform: { nemotronToUpdate = option }))
            }
            if !isActive {
                let disabledReason = incompatibilityReason ?? activationDisabledReason
                buttons.append(ModelsInspectorButton(
                    id: "set-active", title: actionTitle, prominent: !offersUpdate,
                    isEnabled: disabledReason == nil, help: disabledReason ?? actionTitle,
                    perform: {
                        if let onSetActive { onSetActive() } else { controller.selectBackend(option) }
                    }))
            }
            if !option.isSystemManaged {
                let blockedDelete = deleteBlockedReason(for: option)
                buttons.append(ModelsInspectorButton(
                    id: "delete", title: "Delete \(option.label)",
                    isEnabled: controller.canModifyModelFiles && blockedDelete == nil,
                    help: blockedDelete ?? "Delete \(option.label)",
                    perform: { modelToDelete = option }))
            }
        } else {
            let pausedTitle = downloadSnapshots[option.model]?.phase == .paused ? pauseTitle : "Download"
            buttons.append(ModelsInspectorButton(
                id: "download", title: pausedTitle, prominent: true,
                isEnabled: incompatibilityReason == nil, help: incompatibilityReason ?? "Download",
                perform: { startDownload(option) }))
        }
        return buttons
    }

    private func modelOperationStatus(_ operation: ModelFileOperation) -> some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            ProgressView().controlSize(TranscriberTheme.controlSize(.small))
            Text(operation == .deleting ? "Deleting…" : "Updating…")
                .font(TranscriberTheme.font(size: 12, weight: .medium))
                .foregroundStyle(TranscriberTheme.textSecondary)
        }
        .frame(minHeight: rem(28))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func modelOperationFailure(for modelID: String) -> some View {
        if let failure = appState.modelFileOperationErrors[modelID] {
            Label { Text(failure) } icon: { TranscriberIcon(.warning, size: TranscriberTheme.glyphMedium) }
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.destructiveText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private func parakeetLanguageControls(for option: BackendOption) -> some View {
        if option.backend == BackendOption.parakeetMultilingual.backend {
            inspectorField("language") {
                TranscriberSettingControl(controller: controller, id: "parakeet_language")
                    .frame(maxWidth: rem(220), alignment: .leading)
                    .disabled(option.incompatibilityReason() != nil)
                    .accessibilityIdentifier(paneControlID("language"))
            }

            Text(option == .phonon25 ? "Filters writing script." : "Filters writing script; Parakeet v2 ignores this setting.")
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textTertiary)
        }
    }

    private func modelCard(
        option: BackendOption,
        entry: ModelsListEntry,
        precisionSelection: Binding<String>? = nil,
        isActive activeOverride: Bool? = nil,
        onSetActive: (() -> Void)? = nil,
        description: String? = nil,
        activeLabel: String = "Active",
        downloadedLabel: String = "Downloaded",
        actionTitle: String = "Set Active",
        activationDisabledReason: String? = nil
    ) -> some View {
        let isActive = activeOverride ?? (appState.selectedBackend == option)
        let isDownloaded = downloadedModels.contains(option.model)
        let isDownloading = downloadingModels.contains(option.model)
        let progress = downloadProgress[option.model] ?? 0
        let showsDownloadStatus = shouldShowDownloadStatus(for: option.model, isDownloading: isDownloading)
        let incompatibilityReason = option.incompatibilityReason()
        // The card's own words for its state, such as "Cleanup Active" or "Used for Cleanup".
        let statusText: String? = incompatibilityReason != nil ? "Incompatible"
            : isDownloading ? nil
            : isActive && isDownloaded ? activeLabel
            : isDownloaded ? downloadedLabel : nil

        return VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            ModelsPaneText(description ?? option.description, muted: incompatibilityReason != nil)
            paneFacts(entry, statusText: statusText)

            if option == .medASR {
                Text("[Google](https://huggingface.co/google/medasr) · English · [Model terms](https://developers.google.com/health-ai-developer-foundations/terms)")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                if isActive && !controller.medASRTerms.isAccepted {
                    Button("Review terms") {
                        controller.requestMedASRLicense {
                            if appState.selectedBackend == .medASR { controller.selectBackend(.medASR) }
                        }
                    }
                }
            }

            if option == .phonon25 {
                Text("[Fermion Research](https://huggingface.co/FermionResearch/Phonon-2.5) · Core ML conversion · [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
            }

            parakeetLanguageControls(for: option)

            if option.backend == BackendOption.cohereTranscribe.backend {
                inspectorField("language") {
                    TranscriberSettingControl(controller: controller, id: "cohere_language")
                        .frame(maxWidth: rem(220), alignment: .leading)
                        .disabled(incompatibilityReason != nil)
                        .accessibilityIdentifier(paneControlID("language"))
                }
            }

            if option.backend == BackendOption.bodhanFlex.backend {
                inspectorField("language") {
                    TranscriberSettingControl(controller: controller, id: "bodhan_language",
                                        allowedChoiceIDs: Set(BodhanLanguage.choices(for: option.model).map(\.rawValue)))
                        .frame(maxWidth: rem(220), alignment: .leading)
                        .disabled(incompatibilityReason != nil)
                        .accessibilityIdentifier(paneControlID("language"))
                }
                // Precision takes its own line under Language, in the same label column, so the
                // Language picker keeps its full width in a narrow pane.
                if let precisionSelection {
                    let precisionOptions = BackendOption.bodhanFamily.filter {
                        BodhanModel(rawValue: $0.model)?.isCore == BodhanModel(rawValue: option.model)?.isCore
                    }
                    let precisionIndex = precisionOptions.firstIndex(where: { $0.model == precisionSelection.wrappedValue })
                    let selectedVariant = precisionSelection.wrappedValue
                    let precisionBits = BodhanModel(rawValue: selectedVariant)?.isInt8 == true ? 8 : 16
                    inspectorField("precision") {
                        let precisionChoices = precisionOptions.map { variant in
                            TranscriberAction(id: variant.model,
                                         title: BodhanModel(rawValue: variant.model)?.tierName ?? "Pro",
                                         symbol: "cpu")
                        }
                        TranscriberPopUpButton(itemID: paneControlID("precision"), label: "Precision",
                                          choices: precisionChoices, selectedIndex: precisionIndex, width: 100,
                                          isEnabled: !(isDownloading || incompatibilityReason != nil)) { index in
                            guard precisionOptions.indices.contains(index) else { return }
                            precisionSelection.wrappedValue = precisionOptions[index].model
                        }
                        .frame(width: rem(100))
                        .help(isDownloading
                              ? (ModelsPrecisionPolicy.lockReason(precision: precisionBits, isLocked: true) ?? "")
                              : "Precision")
                    }
                }
                if BodhanModel(rawValue: option.model)?.isCore == false {
                    inspectorField("output") {
                        TranscriberSettingControl(controller: controller, id: "bodhan_output")
                            .frame(maxWidth: rem(220), alignment: .leading)
                            .featureTourTarget(.bodhanFlexCard)
                            .disabled(incompatibilityReason != nil)
                            .help("Native script, mixed Indic and English scripts, or all Latin letters.")
                            .accessibilityIdentifier(paneControlID("output"))
                    }
                }

            }

            if option.backend == BackendOption.qwen3Asr.backend {
                inspectorField("language") {
                    TranscriberSettingControl(controller: controller, id: "qwen_language")
                        .frame(maxWidth: rem(220), alignment: .leading)
                        .disabled(incompatibilityReason != nil)
                        .accessibilityIdentifier(paneControlID("language"))
                }
            }

            if option.backend == BackendOption.appleSpeechAnalyzer.backend {
                inspectorField("language") {
                    TranscriberSettingControl(controller: controller, id: "apple_speech_language")
                        .frame(maxWidth: rem(220), alignment: .leading)
                        .disabled(incompatibilityReason != nil)
                        .accessibilityIdentifier(paneControlID("language"))
                }
                let isSystemLanguage = appState.config.resolvedAppleSpeechLanguage
                    == AppleSpeechLanguageOption.systemIdentifier
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                    if isSystemLanguage {
                        Text(ModelsSystemLanguage.paneLine(resolved: resolvedAppleSpeechLanguageName))
                            .font(TranscriberTheme.caption())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                    Text(ModelsSystemLanguage.builtInStatus)
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textTertiary)
                    Text(ModelsSystemLanguage.explanation)
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if option.supportsWhisperLanguageSelection {
                inspectorField("language") {
                    TranscriberSettingControl(controller: controller, id: "whisper_language",
                                        allowedChoiceIDs: Set(WhisperKitLanguage.choices(for: option.model).map(\.rawValue)))
                        .frame(maxWidth: rem(220), alignment: .leading)
                        .accessibilityIdentifier(paneControlID("language"))
                }
            }

            if option.backend == BackendOption.nemotron35Multilingual.backend {
                inspectorField("language") {
                    TranscriberSettingControl(controller: controller, id: "nemotron_language")
                        .frame(maxWidth: rem(220), alignment: .leading)
                        .disabled(incompatibilityReason != nil)
                        .accessibilityIdentifier(paneControlID("language"))
                }

                if isDownloaded && nemotron35UpdateAvailable && !isDownloading
                    && appState.pendingModelFileOperations[option.model] == nil {
                    let notice = ModelsUpdateNoticeLogic.notice(
                        modelName: option.label, installedBuild: "the current build",
                        activeFeature: "Dictation", updateActivates: appState.selectedBackend == option)
                    TranscriberNotice(style: .info, message: "\(notice.title). \(notice.message)")
                }
            }

            if showsDownloadStatus, incompatibilityReason == nil {
                downloadProgressView(
                    for: option.model,
                    fallbackProgress: progress,
                    fallbackMessage: downloadMessages[option.model],
                    isDownloading: isDownloading
                )
            }

            if let incompatibilityReason {
                Label { Text(incompatibilityReason) } icon: { TranscriberIcon(.warning, size: TranscriberTheme.glyphMedium) }
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
            } else if let activationDisabledReason, isDownloaded, !isActive {
                Label { Text(activationDisabledReason) } icon: { TranscriberIcon(.lockKey, size: TranscriberTheme.glyphMedium, badge: .warning) }
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
            }

            actionButtons(
                for: option,
                isActive: isActive,
                isDownloaded: isDownloaded,
                isDownloading: isDownloading,
                actionTitle: actionTitle,
                activationDisabledReason: activationDisabledReason,
                incompatibilityReason: incompatibilityReason,
                onSetActive: onSetActive
            )
        }
        .modelFormGroup()
    }

    // MARK: - 2. POST-PROCESSOR ACTIONS

    private func startPostProcDownload(_ option: PostProcessorOption, forQuill: Bool = false) {
        guard option.isDownloadable, appState.modelLibrary.canStartDownload(option.id, kind: .postProcessor),
              appState.pendingModelFileOperations[option.id] == nil else { return }
        withAnimation { _ = downloadingPostProcModels.insert(option.id) }
        downloadProgressPostProc[option.id] = 0.02
        downloadMessages.removeValue(forKey: option.id)
        downloadSnapshots.removeValue(forKey: option.id)
        let generation = UUID()
        downloadGenerations[option.id] = generation

        let task = Task {
            // Refresh once after files settle, including cancellation/failure races.
            // The controller coalesces requests and scans off the main actor.
            defer { controller.refreshSettingsModelAvailability(force: true) }
            let fm = FileManager.default
            do {
                if option.cleanupSlot == nil {
                    try fm.createDirectory(at: option.cacheDirectory, withIntermediateDirectories: true)
                }

                let replacedInstalledModel = try await downloadPostProcModel(option, generation: generation)
                if replacedInstalledModel {
                    // Loaded engines hold the previous weights; the next request loads the new build.
                    // Unload even if paused meanwhile: the swap has already happened.
                    await controller.transcriptionCoordinator.invalidateLocalPostProcessor(modelDirectory: option.cacheDirectory)
                }
                try Task.checkCancellation()

                await MainActor.run {
                    guard downloadGenerations[option.id] == generation, !Task.isCancelled else { return }
                    withAnimation {
                        downloadingPostProcModels.remove(option.id)
                        downloadedPostProcModels.insert(option.id)
                        controller.refreshCleanupAvailability()
                        downloadProgressPostProc.removeValue(forKey: option.id)
                        downloadMessages.removeValue(forKey: option.id)
                        downloadSnapshots.removeValue(forKey: option.id)
                        if downloadGenerations[option.id] == generation {
                            downloadGenerations.removeValue(forKey: option.id)
                        }
                        downloadTasksPostProc.removeValue(forKey: option.id)
                    }
                    if !forQuill && appState.config.enablePostProcessor && !appState.activePostProcessor.isDownloaded {
                        controller.selectPostProcessor(option)
                        controller.preloadExperimentalTranscriptionFeatures()
                    } else if replacedInstalledModel && appState.config.enablePostProcessor
                                && appState.activePostProcessor.id == option.id {
                        controller.preloadExperimentalTranscriptionFeatures()
                    }
                }
            } catch {
                let isCancelled = error is CancellationError || (error as? URLError)?.code == .cancelled
                await MainActor.run {
                    guard downloadGenerations[option.id] == generation else { return }
                    withAnimation {
                        downloadingPostProcModels.remove(option.id)
                        downloadProgressPostProc.removeValue(forKey: option.id)
                        downloadMessages[option.id] = isCancelled
                            ? (option.isDownloaded ? "Paused. Select Update to resume." : "Paused. Select Download to resume.")
                            : error.localizedDescription
                        if let snapshot = downloadSnapshots[option.id] {
                            downloadSnapshots[option.id] = snapshot.replacing(
                                phase: isCancelled ? .paused : .failed,
                                message: downloadMessages[option.id]
                            )
                        }
                        if downloadGenerations[option.id] == generation {
                            downloadGenerations.removeValue(forKey: option.id)
                        }
                        downloadTasksPostProc.removeValue(forKey: option.id)
                    }
                }
                if !isCancelled {
                    fputs("[transcriber-native] Post-processor download failed: \(error)\n", stderr)
                }
            }
        }
        downloadTasksPostProc[option.id] = task
    }

    /// Returns true when an installed build was replaced by a newer one.
    private func downloadPostProcModel(_ option: PostProcessorOption, generation: UUID) async throws -> Bool {
        return try await AnalyticsAttempt.measure(.model_setup, fields: [.stage: .download], model: .catalog(provider: "local", model: option.id)) {

        if let slot = option.cleanupSlot {
            return try await installCleanupRelease(option,
                release: appState.modelLibrary.latestCleanupReleases[option.id] ?? slot.bundled, generation: generation)
        }
        let manifest = ModelDownloadManifest(
            id: option.id,
            version: "main",
            files: [ModelDownloadFile(relativePath: option.filename, remoteURL: option.downloadURL)],
            maximumConcurrency: 1
        )
        try await ModelDownloadCoordinator.shared.download(manifest, to: option.cacheDirectory) { snapshot in
            DispatchQueue.main.async {
                guard downloadGenerations[option.id] == generation else { return }
                downloadProgressPostProc[option.id] = max(snapshot.fractionCompleted ?? 0.02, 0.02)
                downloadSnapshots[option.id] = snapshot
            }
        }
        // The coordinator verifies every managed file's size and SHA-256 on its
        // own actor before returning. Do not rehash multi-GB weights on the UI actor.
        // Legacy GGUF downloads additionally need this four-byte format check.
        do {
            if option.modelURL.pathExtension == "gguf" {
                try validateGGUFHeader(at: option.modelURL)
            }
        } catch {
            try? FileManager.default.removeItem(at: option.modelURL)
            throw error
        }
        try Task.checkCancellation()
        return false
        }
    }

    /// Downloads a Transcriber cleanup build beside the live folder and swaps it in only
    /// after every file verifies, so the installed model keeps working until then.
    private func installCleanupRelease(_ option: PostProcessorOption, release: CleanupModelRelease,
                                       generation: UUID) async throws -> Bool {
        let live = option.cacheDirectory
        let staging = try await Task.detached(priority: .userInitiated) {
            try CleanupModelInstallation.prepareStaging(for: release, liveDirectory: live, installed: option.installedRelease)
        }.value
        try await ModelDownloadCoordinator.shared.download(release.artifact.manifest(id: option.id), to: staging) { snapshot in
            DispatchQueue.main.async {
                guard downloadGenerations[option.id] == generation else { return }
                downloadProgressPostProc[option.id] = max(snapshot.fractionCompleted ?? 0.02, 0.02)
                downloadSnapshots[option.id] = snapshot
            }
        }
        try Task.checkCancellation()
        // A load of this model still validating its files would fail mid-swap.
        await controller.transcriptionCoordinator.waitForLocalPostProcessorLoads(modelDirectory: live)
        // Pause may have been pressed while waiting; it must still win over the swap.
        try Task.checkCancellation()
        // The coordinator verified every size and SHA-256 before returning.
        return try await Task.detached(priority: .userInitiated) {
            let replaced = option.installedRelease != nil
            try CleanupModelInstallation.commit(release, staging: staging, liveDirectory: live)
            return replaced
        }.value
    }

    private func validateGGUFHeader(at url: URL) throws {
        let fh = try FileHandle(forReadingFrom: url)
        defer { try? fh.close() }
        let header = try fh.read(upToCount: 4) ?? Data()
        guard header == Data([0x47, 0x47, 0x55, 0x46]) else {
            throw NSError(domain: "PostProcDownload", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "Downloaded post-processor file is not a GGUF model",
            ])
        }
    }

    private func cancelPostProcDownload(_ option: PostProcessorOption) {
        appState.modelLibrary.pauseDownload(option.id, kind: .postProcessor) {
            await ModelDownloadCoordinator.shared.cancelAndWait(modelID: option.id)
        } completion: {
            controller.refreshSettingsModelAvailability(force: true)
        }
    }

    private func deletePostProcModel(_ option: PostProcessorOption) {
        guard let mutation = controller.beginModelFileOperation(.deleting, modelID: option.id) else { return }
        // Move cleanup off this model before its files start disappearing.
        if appState.activePostProcessor.id == option.id {
            let remainingDownloadedIDs = downloadedPostProcModels.subtracting([option.id])
            if let fallback = PostProcessorOption.firstDownloaded(excluding: option.id, downloadedIDs: remainingDownloadedIDs) {
                controller.selectPostProcessor(fallback)
            } else {
                controller.setPostProcessorEnabled(false)
            }
        }
        let directory = option.cacheDirectory
        let isManaged = option.cleanupSlot != nil
        Task {
            var failure: String?
            defer { controller.endModelFileOperation(mutation, modelID: option.id, failure: failure) }
            do {
                if isManaged { await ModelDownloadCoordinator.shared.cancelAndWait(modelID: option.id) }
                try await Task.detached(priority: .userInitiated) {
                    try Self.removeItemIfPresent(at: directory, fileManager: .default)
                    for auxiliary in CleanupModelInstallation.auxiliaryDirectories(of: directory) {
                        try? FileManager.default.removeItem(at: auxiliary)
                    }
                }.value
            } catch {
                fputs("[transcriber-native] cleanup model delete failed for \(option.id): \(error)\n", stderr)
                failure = "Couldn’t delete \(option.label): \(error.localizedDescription)"
            }
            // A partial failure keeps the card only if the model is still complete.
            if failure == nil || !option.isDownloaded {
                downloadedPostProcModels.remove(option.id)
            }
            controller.refreshCleanupAvailability()
            downloadSnapshots.removeValue(forKey: option.id)
            downloadGenerations.removeValue(forKey: option.id)
        }
    }

    // MARK: - 3. ACTIONS

    private func startDownload(_ option: BackendOption) {
        guard option.isCompatible(), appState.modelLibrary.canStartDownload(option.model, kind: .backend) else { return }
        if option == .medASR, !controller.medASRTerms.isAccepted {
            controller.requestMedASRLicense {
                startDownload(option)
            }
            return
        }
        withAnimation { _ = downloadingModels.insert(option.model) }
        // Show initial progress immediately
        downloadProgress[option.model] = 0.05
        downloadMessages.removeValue(forKey: option.model)
        downloadSnapshots.removeValue(forKey: option.model)
        let generation = UUID()
        downloadGenerations[option.model] = generation

        let startTime = Date()
        let task = Task {
            // Refresh once after files settle, including cancellation/failure races.
            // The controller coalesces requests and scans off the main actor.
            defer { controller.refreshSettingsModelAvailability(force: true) }
            do {
                try await controller.transcriptionCoordinator.preloadRequired(
                    backend: option,
                    includeMeetingHelpers: false,
                    meetingHelperTrigger: .modelLibrary,
                    appleSpeechLanguage: appState.config.resolvedAppleSpeechLanguage
                ) { progress, message in
                    DispatchQueue.main.async {
                        guard downloadGenerations[option.model] == generation else { return }
                        downloadProgress[option.model] = max(progress, 0.05)
                        if let message { downloadMessages[option.model] = message }
                    }
                } progressSnapshot: { snapshot in
                    DispatchQueue.main.async {
                        guard downloadGenerations[option.model] == generation else { return }
                        downloadSnapshots[option.model] = snapshot
                        if let fraction = snapshot.fractionCompleted {
                            downloadProgress[option.model] = max(fraction, 0.05)
                        }
                    }
                }
                guard !Task.isCancelled else {
                    await MainActor.run {
                        guard downloadGenerations[option.model] == generation else { return }
                        withAnimation {
                            downloadingModels.remove(option.model)
                            downloadProgress.removeValue(forKey: option.model)
                            downloadMessages[option.model] = "Paused. Select Download to resume."
                            if let snapshot = downloadSnapshots[option.model] {
                                downloadSnapshots[option.model] = snapshot.replacing(
                                    phase: .paused,
                                    message: "Paused. Select Download to resume."
                                )
                            }
                            downloadGenerations.removeValue(forKey: option.model)
                            downloadTasks.removeValue(forKey: option.model)
                        }
                    }
                    return
                }
                guard isModelDownloaded(option, fm: FileManager.default) else {
                    throw NSError(
                        domain: "TranscriberModelDownload",
                        code: 1,
                        userInfo: [NSLocalizedDescriptionKey: "\(option.label) was not downloaded successfully."]
                    )
                }
                guard !Task.isCancelled else {
                    await MainActor.run {
                        guard downloadGenerations[option.model] == generation else { return }
                        withAnimation {
                            downloadingModels.remove(option.model)
                            downloadProgress.removeValue(forKey: option.model)
                            downloadMessages[option.model] = "Paused. Select Download to resume."
                            if let snapshot = downloadSnapshots[option.model] {
                                downloadSnapshots[option.model] = snapshot.replacing(
                                    phase: .paused,
                                    message: "Paused. Select Download to resume."
                                )
                            }
                            downloadGenerations.removeValue(forKey: option.model)
                            downloadTasks.removeValue(forKey: option.model)
                        }
                    }
                    return
                }
                // Ensure the downloading state is visible for at least 1.5s
                let elapsed = Date().timeIntervalSince(startTime)
                if elapsed < 1.5 {
                    try? await Task.sleep(nanoseconds: UInt64((1.5 - elapsed) * 1_000_000_000))
                }
                await MainActor.run {
                    guard downloadGenerations[option.model] == generation, !Task.isCancelled else { return }
                    withAnimation {
                        downloadingModels.remove(option.model)
                        downloadedModels.insert(option.model)
                        downloadProgress.removeValue(forKey: option.model)
                        downloadMessages.removeValue(forKey: option.model)
                        downloadSnapshots.removeValue(forKey: option.model)
                        downloadGenerations.removeValue(forKey: option.model)
                        downloadTasks.removeValue(forKey: option.model)
                    }
                }
            } catch {
                let isCancelled = error is CancellationError || (error as? URLError)?.code == .cancelled
                await MainActor.run {
                    withAnimation {
                        guard downloadGenerations[option.model] == generation else { return }
                        downloadingModels.remove(option.model)
                        downloadProgress.removeValue(forKey: option.model)
                        if isCancelled {
                            if let snapshot = downloadSnapshots[option.model] {
                                downloadSnapshots[option.model] = snapshot.replacing(
                                    phase: .paused,
                                    message: "Paused. Select Download to resume."
                                )
                            }
                        } else {
                            downloadMessages[option.model] = error.localizedDescription
                            if let snapshot = downloadSnapshots[option.model] {
                                downloadSnapshots[option.model] = snapshot.replacing(
                                    phase: .failed,
                                    message: error.localizedDescription
                                )
                            }
                        }
                        downloadGenerations.removeValue(forKey: option.model)
                        downloadTasks.removeValue(forKey: option.model)
                    }
                }
                if !isCancelled {
                    fputs("[transcriber-native] model download failed for \(option.backend)/\(option.model): \(error)\n", stderr)
                }
            }
        }
        downloadTasks[option.model] = task
    }

    private func loadAppleSpeechLanguageOptions() {
        guard #available(macOS 26.0, *), AppleSpeechAnalyzerTranscriber.isSupportedOnCurrentSystem else {
            appleSpeechLanguageOptions = [.system]
            return
        }

        Task {
            var options = await AppleSpeechLanguageOption.supportedOptions()
            let selectedIdentifier = appState.config.resolvedAppleSpeechLanguage
            if selectedIdentifier != AppleSpeechLanguageOption.systemIdentifier,
               !options.contains(where: { $0.id == selectedIdentifier }) {
                options.append(.locale(Locale(identifier: selectedIdentifier)))
            }
            appleSpeechLanguageOptions = options
            controller.appState.settingsAppleSpeechLanguages = options
        }
    }

    private func cancelDownload(_ option: BackendOption) {
        appState.modelLibrary.pauseDownload(option.model, kind: .backend) {
            await ManagedASRModelDownloader.cancelAndWait(modelID: option.model)
        } completion: {
            controller.refreshSettingsModelAvailability(force: true)
        }
    }

    /// Re-download Nemotron 3.5 to pick up a newer upstream build: delete the cached
    /// files (so the download isn't skipped), then start a fresh download.
    private func updateNemotron35(_ option: BackendOption) {
        // Check before unloading or deleting the installed model: startDownload also
        // rejects incompatible backends, so otherwise no replacement would be started.
        guard option.isCompatible() else { return }
        // Reserved synchronously: the card shows "Updating…" and repeat clicks are refused.
        guard let mutation = controller.beginModelFileOperation(.updating, modelID: option.model) else { return }
        Task {
            var failure: String?
            defer { controller.endModelFileOperation(mutation, modelID: option.model, failure: failure) }
            do {
                await controller.transcriptionCoordinator.unloadNemotron35Transcriber()
                try await deleteModelFiles(option)
                await MainActor.run {
                    downloadedModels.remove(option.model)
                    nemotron35UpdateAvailable = false
                    startDownload(option)
                }
            } catch {
                fputs("[transcriber-native] model update cleanup failed for \(option.backend)/\(option.model): \(error)\n", stderr)
                failure = "Couldn’t update \(option.label): \(error.localizedDescription)"
            }
        }
    }

    private func deleteModel(_ option: BackendOption) {
        guard canDeleteModel(option) else { return }
        guard let mutation = controller.beginModelFileOperation(.deleting, modelID: option.model) else { return }
        if option == .nemotron35Multilingual,
           appState.config.resolvedMeetingLiveCaptionBackend == .nemotron35 {
            controller.updateConfig { $0.enableLiveStreamingPartials = false }
        }
        if appState.selectedPostProcessorBackend == .gemma4LiteRT,
           appState.config.postProcessorGemmaModel == option.model {
            controller.selectPostProcessorBackend(.local)
        }
        if let model = gemmaModel(for: option),
           appState.config.quilBackend == TranscriptCleanupBackendOption.gemma4LiteRT.backend,
           appState.config.quilModel == model.repoID {
            if let fallback = Gemma4LiteRTModel.generalPurpose.first(where: {
                $0 != model && downloadedModels.contains(BackendOption.gemma4LiteRT($0).model)
            }) {
                selectQuillModel(backend: .gemma4LiteRT, model: fallback.repoID)
            } else {
                controller.updateConfig {
                    $0.quilBackend = TranscriptCleanupBackendOption.local.backend
                    $0.quilModel = PostProcessorOption.defaultQuilOption.id
                }
                if appState.config.enableQuilMode { _ = controller.ensureQuilModelIsAvailable() }
            }
        }
        if appState.selectedBackend == option {
            let fallback = BackendOption.compatibleOptions().first {
                $0 != option && downloadedModels.contains($0.model)
            } ?? (option == .parakeetUnified ? .parakeetMultilingual : .parakeetUnified)
            controller.selectBackend(fallback)
        }
        let task = downloadTasks[option.model]
        task?.cancel()
        let deletionGeneration = UUID()
        downloadGenerations[option.model] = deletionGeneration
        downloadTasks.removeValue(forKey: option.model)

        // Stop any transfer before removing files so a late write cannot recreate
        // part of the model after the deletion has completed.
        Task {
            var failure: String?
            defer { controller.endModelFileOperation(mutation, modelID: option.model, failure: failure) }
            let deletionToken = await ManagedASRModelDownloader.beginDeletion(
                modelID: option.model
            )
            do {
                _ = await task?.value
                let shouldDelete = await MainActor.run {
                    downloadGenerations[option.model] == deletionGeneration
                }
                guard shouldDelete else {
                    await ManagedASRModelDownloader.endDeletion(deletionToken)
                    return
                }
                try await deleteModelFiles(option)
                await MainActor.run {
                    _ = downloadedModels.remove(option.model)
                    if appState.selectedMeetingTranscriptionBackend == option {
                        controller.refreshMeetingTranscriptionSelectionForAvailability()
                    }
                    downloadSnapshots.removeValue(forKey: option.model)
                    downloadMessages.removeValue(forKey: option.model)
                    downloadGenerations.removeValue(forKey: option.model)
                }
            } catch {
                fputs("[transcriber-native] model delete failed for \(option.backend)/\(option.model): \(error)\n", stderr)
                failure = "Couldn’t delete \(option.label): \(error.localizedDescription)"
            }
            await ManagedASRModelDownloader.endDeletion(deletionToken)
        }
    }

    /// Transcribers unload on their coordinator first; the file removal itself then runs
    /// off the main actor so deleting multi-GB weights cannot stall rendering.
    private func deleteModelFiles(_ option: BackendOption) async throws {
        switch option.backend {
        case "medasr":
            await controller.transcriptionCoordinator.unloadMedASRTranscriber()
        case "bodhan":
            if let model = BodhanModel(rawValue: option.model), model.localOverride == nil {
                await controller.transcriptionCoordinator.unloadBodhanTranscriber(ifLoadedModelID: model.rawValue)
            }
        case "gemma4-litert":
            await controller.transcriptionCoordinator.unloadGemma4LiteRTTranscriber()
        case "fluidaudio":
            await controller.transcriptionCoordinator.unloadFluidAudioTranscriber(ifLoadedModelID: option.model)
        case "parakeet-unified":
            await controller.transcriptionCoordinator.unloadParakeetUnifiedTranscriber()
        case "qwen":
            await controller.transcriptionCoordinator.unloadQwen3Transcriber()
        case "mlx-speech":
            await controller.transcriptionCoordinator.unloadMLXSpeechTranscriber()
        default:
            break
        }
        let backend = option.backend
        let model = option.model
        try await Task.detached(priority: .userInitiated) {
            try Self.removeModelFiles(backend: backend, model: model)
        }.value
    }

    /// Filesystem work only; no view or controller state.
    nonisolated private static func removeModelFiles(backend: String, model: String) throws {
        let fm = FileManager.default
        switch backend {
        case "whisper":
            WhisperKitTranscriber.deleteModel(model)
        case "nemotron35":
            try removeItemIfPresent(at: Nemotron35ModelStore.cacheDirectory(fileManager: fm), fileManager: fm)
        case "medasr":
            try MedASRModel.plan().delete(fileManager: fm)
        case "cohere":
            try removeItemIfPresent(at: CohereTranscribeModelStore.cacheDirectory(), fileManager: fm)
        case "bodhan":
            if let bodhan = BodhanModel(rawValue: model), bodhan.localOverride == nil {
                try removeItemIfPresent(at: bodhan.cacheDirectory, fileManager: fm)
            }
        case "sensevoice":
            SenseVoiceTranscriber.deleteModelFiles(fileManager: fm)
        case "gemma4-litert":
            try Gemma4LiteRTModelStore.deleteModelFiles(
                model: Gemma4LiteRTModel.resolved(model),
                fileManager: fm
            )
        case "fluidaudio":
            try FluidAudioModel.plan(for: model).delete(fileManager: fm)
        case "parakeet-unified":
            try ManagedASRModelPlans.parakeetUnified().delete(fileManager: fm)
        case "qwen":
            try Qwen3AsrModelStore.deleteModelFiles(fileManager: fm)
        case "mlx-speech":
            try MLXSpeechModel(rawValue: model)?.deleteModelFiles()
        default:
            break
        }
    }

    nonisolated private static func removeItemIfPresent(at url: URL, fileManager: FileManager) throws {
        guard fileManager.fileExists(atPath: url.path) else { return }
        try fileManager.removeItem(at: url)
    }

    // MARK: - 4. CHECK DOWNLOADED STATUS

    /// Background check: does FluidInference's repo have a newer commit than what's
    /// installed for Nemotron 3.5? Never auto-downloads — just surfaces a badge.
    private func checkNemotron35Update() {
        guard #available(macOS 15, *),
              downloadedModels.contains(BackendOption.nemotron35Multilingual.model) else { return }
        Task {
            let available = await Nemotron35StreamingTranscriber.updateAvailable()
            await MainActor.run { nemotron35UpdateAvailable = available }
        }
    }

    private func syncSelectionsFromActiveBackend() {
        let active = appState.selectedBackend
        if BackendOption.parakeetFamily.contains(active) {
            selectedParakeetModel = active.model
        }
        if BackendOption.whisperFamily.contains(active) {
            selectedWhisperModel = active.model
        }
        if let model = BodhanModel(rawValue: active.model) {
            if model.isCore { selectedBodhanCoreModel = active.model }
            else { selectedBodhanFlexModel = active.model }
        }
    }

    private func isModelDownloaded(_ option: BackendOption, fm: FileManager) -> Bool {
        switch option.backend {
        case "whisper":
            return WhisperKitTranscriber.isModelDownloaded(option.model)
        case "nemotron35":
            return Nemotron35ModelStore.isModelDownloaded(fileManager: fm)
        case "fluidaudio":
            let plan = FluidAudioModel.plan(for: option.model)
            return plan.isAvailableLocally(fileManager: fm)
        case "parakeet-unified":
            return ManagedASRModelPlans.parakeetUnified().isAvailableLocally(fileManager: fm)
        case "qwen":
            return Qwen3AsrModelStore.isModelDownloaded(fileManager: fm)
        case "mlx-speech":
            return MLXSpeechModel(rawValue: option.model)?.isDownloaded ?? false
        case "medasr":
            return MedASRModel.plan().isAvailableLocally(fileManager: fm)
        case "cohere":
            return CohereTranscribeModelStore.isAvailableLocally()
        case "bodhan":
            return BodhanModel(rawValue: option.model)?.isDownloaded ?? false
        case "sensevoice":
            return SenseVoiceTranscriber.isModelDownloaded(fileManager: fm)
        case "gemma4-litert":
            return Gemma4LiteRTModelStore.isAvailableLocally(
                model: Gemma4LiteRTModel.resolved(option.model),
                fileManager: fm
            )
        case "apple-speech":
            if #available(macOS 26.0, *) {
                return AppleSpeechAnalyzerTranscriber.isSupportedOnCurrentSystem
            }
            return false
        default:
            return false
        }
    }
}

/// The Change Quill model choices for one Gemma card. Only general-purpose models share the
/// file with Quill, and a card never offers to download or switch to itself.
enum ModelsQuillChangeLogic {
    static func showsPopup(for model: Gemma4LiteRTModel) -> Bool {
        !model.isCleanupOnly
    }

    static func installedAlternatives(excluding model: Gemma4LiteRTModel,
                                      downloaded: Set<String>) -> [Gemma4LiteRTModel] {
        Gemma4LiteRTModel.generalPurpose.filter {
            $0 != model && downloaded.contains(BackendOption.gemma4LiteRT($0).model)
        }
    }

    static func downloadAlternatives(excluding model: Gemma4LiteRTModel,
                                     downloaded: Set<String>) -> [Gemma4LiteRTModel] {
        Gemma4LiteRTModel.generalPurpose.filter {
            $0 != model && !downloaded.contains(BackendOption.gemma4LiteRT($0).model)
        }
    }
}

private extension View {
    /// A model's card in the detail pane: its lines at the pane's width, with no edge of its own.
    func modelFormGroup() -> some View {
        frame(maxWidth: .infinity, alignment: .leading)
    }
}
