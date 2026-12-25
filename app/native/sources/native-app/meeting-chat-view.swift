// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Chat View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import SwiftUI
import UniformTypeIdentifiers
import TranscriberCore

extension PerformanceCounters.Name {
    /// The chat's body ran, rebuilding the composer and its setting definitions.
    static let chatBodyRuns = PerformanceCounters.Name(rawValue: "chatBodyRuns")
}

// MARK: - 2. MEETING CHAT VIEW
struct MeetingChatView: View {
    /// The floating panel's conversation, above its composer.
    private static let dockedConversationHeight: CGFloat = 260
    /// The recent chats menu, in unzoomed points.
    private static let historyMenuWidth: CGFloat = 280
    /// The match count of find in chat, so the field keeps its width while the count changes.
    private static let findCountWidth: CGFloat = 64
    private static let historyRowRadius: CGFloat = 7
    /// The room between the lines of a sent question.
    private static let questionLineSpacing: CGFloat = 4
    /// The strip of attached files: with a page or image preview, and with names only.
    private static let previewStripHeight: CGFloat = 180
    private static let fileStripHeight: CGFloat = 76

    let appState: AppState
    let controller: TranscriberController
    @Bindable var coordinator: MeetingChatCoordinator
    var docked = false
    /// Changes when the composer is opened on demand, which puts the caret in it.
    var focusRequest = 0
    /// Changes when the chat window asks find in chat to open.
    var findRequest = 0
    /// Closes the floating panel or the chat window with Escape, once the composer has no menu
    /// of its own open to dismiss first.
    var onEscape: (() -> Void)? = nil
    /// Which surface draws this view: the floating panel or the separate chat window.
    var surface: ChatPresentationSurface = .panel
    /// The window's sidebar visibility, so its header carries the toggle.
    var windowSidebarVisible = true
    /// Toggles the window's sidebar from the header's leading control.
    var onWindowSidebarToggle: (() -> Void)? = nil
    /// True while the composer floats as the panel over the action bar, whose card is the field.
    var floats = false
    /// True while the dashboard folds this composer away at height zero. The fold sits outside
    /// this view, so the geometry inside keeps its natural size and cannot see it. While folded
    /// no measured size is stored, so a width step runs no body, and the geometry writes hand
    /// nil until the pass that shows the composer again hands the size of now.
    var isFoldedAway = false
    /// Changes when the chat window asks an open find bar to close, before Escape closes the window.
    var closeFindRequest = 0
    /// Tells the chat window whether find is open, so Escape closes find first.
    var onFindOpenChange: ((Bool) -> Void)? = nil
    /// Changes when the chat window asks an open chat settings inspector to close.
    var closeInspectorRequest = 0
    /// Tells the chat window whether the inspector is open, so Escape closes it before the window.
    var onInspectorOpenChange: ((Bool) -> Void)? = nil
    /// The window's full width when the chat view sits inside the window, so the inspector's
    /// docking rule is measured against the window rather than the remaining column.
    var hostWidth: CGFloat? = nil
    @Environment(\.chatPanelRenderExpanded) private var renderExpanded
    @Environment(\.chatSettingsRenderOpen) private var renderSettingsOpen
    @Environment(\.chatRenderComposerDraft) private var renderComposerDraft
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The window the floating panel stands in, which bounds its height.
    /// The height alone. The whole size would run this body on every width step of a resize, also
    /// while the composer is folded away.
    @Environment(\.zoomPresentingContentSize?.height) private var windowContentHeight
    @State private var expanded = false
    @State private var showHistory = false
    @State private var skillIndex = 0
    /// The width the composer offers the "/" list, so the list never pushes the column wider.
    @State private var slashRoom: CGFloat = 0
    /// The height of everything the composer draws under an open "/" or "@" list, so the list takes
    /// what is left of the window and never pushes the header or the composer.
    @State private var composerBodyHeight: CGFloat = 0
    /// The whole composer with its open list and paddings, which the floating conversation gives way to.
    @State private var composerHeight: CGFloat = 0
    @FocusState private var skillsTriggerFocused: Bool
    @FocusState private var focusSettingsTrigger: Bool
    private enum SkillsManagerOpener { case menu, composer }
    @State private var skillsManagerOpener: SkillsManagerOpener = .menu
    @State private var dismissedSkill: TranscriberSkillQuery?
    @State private var skillEditor: SkillEditorDraft?
    private var catalog: [TranscriberHistoryTask] { TranscriberHistoryTask.catalog(custom: appState.config.customMeetingTemplates) }
    @State private var showSkillsManager = false
    @State private var skillsMenuOpen = false
    /// The "/" rows in the order the arrow keys walk them, ranked title prefixes first.
    private func slashMatches(_ query: TranscriberSkillQuery) -> [TranscriberHistoryTask] {
        ChatSkillsMenu.slashMatches(query.query, catalog: catalog, order: appState.config.chatSkillOrder,
                                    hidden: appState.config.chatHiddenSkillIDs)
    }
    private var skillQuery: TranscriberSkillQuery? {
        guard !coordinator.isBusy, !coordinator.isUpdatingChat,
              let query = TranscriberSkillQuery.find(in: coordinator.composerDraft, selection: composerSelection),
              query != dismissedSkill else { return nil }
        return query
    }
    @State private var showScope = false
    /// True while the model picker, the plus menu or an inspector menu is open, so the folded
    /// panel stays drawn under its anchored Menu panel.
    @State private var menuOpen = false
    @State private var showInspector = false
    @State private var surfaceWidth: CGFloat = 0
    @State private var surfaceHeight: CGFloat = 0
    /// Where the last message ends, measured from the top of the visible conversation, and the
    /// height of what is visible.
    @State private var conversationEnd: CGFloat = 0
    @State private var conversationViewport: CGFloat = 0
    @State private var showFilePicker = false
    @State private var citation: MeetingChatCitation?
    @State private var deletingChat: UUID?
    @State private var renamingChat: UUID?
    @State private var newTitle = ""
    @State private var isFinding = false
    @State private var findQuery = ""
    @FocusState private var findFocused: Bool
    private var scrollAnchor: Binding<UUID?> {
        Binding(get: { coordinator.selectedSessionID.flatMap { coordinator.scrollAnchors[$0] } },
                set: { if let session = coordinator.selectedSessionID { coordinator.scrollAnchors[session] = $0 } })
    }
    @State private var participantPrompt = false
    @State private var participantName = ""
    @State private var preparedIsDraft = false
    @State private var composerSelection = NSRange(location: 0, length: 0)
    @State private var mentionIndex = 0
    @State private var dismissedMention: MeetingChatMentionQuery?
    @State private var composerFocused = false
    @State private var composerFocusRequest = UUID()
    @State private var hasRequestedComposerFocus = false
    private var mention: MeetingChatMentionQuery? {
        guard !coordinator.isBusy, !coordinator.isUpdatingChat,
              let query = MeetingChatMentionQuery.find(in: coordinator.composerDraft, selection: composerSelection),
              query != dismissedMention else { return nil }
        return query
    }
    private var mentionMatches: [MeetingChatSourceChoice] {
        guard let mention else { return [] }
        return coordinator.sourceChoices.filter {
            mention.query.isEmpty || $0.title.localizedCaseInsensitiveContains(mention.query)
        }
    }
    /// An open "/" or "@" list with a row to choose owns Return and the send. With nothing to
    /// choose the text is an ordinary question, for example "lunch @ noon?", and can be sent.
    private var suggestionsOwnSend: Bool {
        if let skillQuery, !slashMatches(skillQuery).isEmpty { return true }
        return !mentionMatches.isEmpty
    }
    private var attachedMeetingIDs: [Int64]? {
        if case .meetings(let ids) = coordinator.scope.selection { return ids }
        return nil
    }
    /// The chat's own settings over the chat default over the summary settings, for this chat only.
    private var requestConfig: AppConfig {
        ChatRequestOverlay.config(base: appState.config, session: coordinator.currentSettings)
    }
    private var requestProvider: MeetingSummaryBackendOption {
        MeetingSummaryBackendOption.resolved(requestConfig.meetingSummaryBackend)
    }
    private var thinkingLabel: String? {
        guard [MeetingSummaryBackendOption.chatGPT.backend, MeetingSummaryBackendOption.openAI.backend].contains(requestConfig.meetingSummaryBackend) else { return nil }
        return ReasoningEffortPolicy.resolvedEffort(for: MeetingTextGenerationClient.model(requestConfig), preferred: requestConfig.meetingSummaryReasoningEffort)?.label
    }
    private var scopeLabel: String {
        switch coordinator.scope.selection {
        case .all: return "All saved meetings"
        case .folder(let id): return "\(appState.folders.first { $0.id == id }?.name ?? "Folder") · This folder only"
        case .meetings(let ids):
            if ids.isEmpty { return coordinator.scopeForRecentMeetingRequest.selection == .all ? "Saved history" : "Choose meetings" }
            if ids.count == 1, let source = coordinator.sourceChoices.first(where: { $0.id == ids[0] }) { return source.title }
            return "\(ids.count) selected meeting\(ids.count == 1 ? "" : "s")"
        }
    }
    private var suggestedScope: MeetingChatScope {
        guard docked else { return MeetingChatScopePolicy.empty }
        return MeetingChatScopePolicy.suggestedScope(tab: appState.selectedTab,
            navigation: appState.meetingsNavigationState,
            searchActive: appState.isSearchActive, folderID: appState.selectedFolderID)
    }
    private var modelName: String {
        ChatModelCatalog.displayName(provider: requestProvider, model: MeetingTextGenerationClient.model(requestConfig),
                                     config: requestConfig)
    }
    private var headerTitle: String {
        selectedSessionTitle ?? "New chat"
    }
    private var headerModelText: String {
        ChatPopoverMetrics.modelLine(model: modelName, thinking: thinkingLabel)
    }
    /// The open find query's words, which the questions and answers tint; none while find is closed.
    private var findTerms: [String] {
        guard isFinding else { return [] }
        return TranscriberSearchHighlightLogic.terms(in: findQuery)
    }
    var body: some View {
        let _ = PerformanceCounters.count(.chatBodyRuns)
        // Share one canonical catalog across every setting control on this surface.
        let _ = appState.config
        return chatWithInspector.environment(\.transcriberSettingDefinitions, controller.settingsDefinitions())
            .chatTheme(TranscriberTheme.metrics.chatElements)
            .font(TranscriberTheme.body())
    }

    private var showsHeader: Bool {
        surface == .window || expanded || (!composerIsCompact && coordinator.selectedSessionID != nil)
    }

    /// A key that names this surface, so the panel and the window anchor their own menus.
    private var surfaceID: String { surface == .window ? "window" : "panel" }
    private var modelChipID: String { "chat.modelChip." + surfaceID }
    private var effectiveSurfaceWidth: CGFloat { surface == .window ? (hostWidth ?? surfaceWidth) : surfaceWidth }
    private var inspectorDocks: Bool { ChatPopoverMetrics.live.inspectorDocks(surface: surface, width: effectiveSurfaceWidth) }

    // MARK: - MODEL PICKER
    private var pickerContext: ChatModelPickerContext {
        let base = appState.config
        let defaultConfig = ChatRequestOverlay.config(base: base, session: nil)
        let defaultProvider = MeetingSummaryBackendOption.resolved(defaultConfig.meetingSummaryBackend)
        return ChatModelPickerContext(
            groups: ChatModelCatalog.groups(config: base,
                                            isConnected: { provider in
                                                provider == requestProvider || controller.canUseSummaryProvider(provider)
                                            }),
            currentKey: ChatModelCatalog.key(provider: requestProvider, model: MeetingTextGenerationClient.model(requestConfig)),
            defaultKey: ChatModelCatalog.key(provider: defaultProvider, model: MeetingTextGenerationClient.model(defaultConfig)),
            effort: requestConfig.meetingSummaryReasoningEffort,
            creativity: requestConfig.chatCreativity)
    }

    private var pickerActions: ChatModelPickerActions {
        ChatModelPickerActions(
            choose: { choice in setChatSettings(ChatRequestOverlay.choosing(choice, in: coordinator.currentSettings)) },
            makeDefault: { choice in setChatDefault(model: choice) },
            setEffort: { choice, effort in
                var next = ChatRequestOverlay.choosing(choice, in: coordinator.currentSettings)
                next.reasoningEffort = effort.rawValue
                setChatSettings(next)
            },
            setCreativity: { choice, value in
                setChatSettings(ChatRequestOverlay.choosing(choice, creativity: value, in: coordinator.currentSettings))
            },
            openChatSettings: { setInspector(true) },
            connectProvider: { openSettings() })
    }

    private var pickerSections: [TranscriberActionSection] {
        ChatModelPickerSections.make(pickerContext, actions: pickerActions)
    }

    private func setChatSettings(_ settings: MeetingChatSettings?) {
        Task { await coordinator.setSettings(settings) }
    }

    /// Makes a model the one new chats start from. Meeting summaries keep their own model.
    private func setChatDefault(model choice: ChatModelChoice) {
        var next = appState.config.chatDefault ?? MeetingChatSettings()
        next.backend = choice.provider.backend
        next.model = choice.modelID
        controller.updateConfig { $0.chatDefault = next }
    }

    /// Saves this chat's settings in force as the default for new chats.
    private func saveChatDefault(_ settings: MeetingChatSettings?) {
        let next = ChatRequestOverlay.defaultForNewChats(session: settings, chatDefault: appState.config.chatDefault,
                                                         provider: requestProvider,
                                                         model: MeetingTextGenerationClient.model(requestConfig))
        controller.updateConfig { $0.chatDefault = next }
    }

    private func setInspector(_ open: Bool) {
        guard showInspector != open else { return }
        showInspector = open
        if open, surface == .panel, docked { expanded = true }
        if !open {
            // Dismissing the settings overlay returns keyboard focus to the trigger that opened it.
            DispatchQueue.main.async { focusSettingsTrigger = true }
        }
        onInspectorOpenChange?(open)
    }

    private var modelChip: some View {
        let context = pickerContext
        let currentName = ChatModelPickerSections.currentName(context) ?? modelName
        return TranscriberMenuTrigger(itemID: modelChipID,
                          title: ChatPopoverMetrics.modelChipLabel(model: modelName, thinking: thinkingLabel),
                          sections: pickerSections, keepsSectionTitles: true,
                          placeholder: ChatModelPickerSections.placeholder, footer: ChatModelPickerSections.footer,
                          width: TranscriberListMetrics.pickerPanelWidth, notice: nil,
                          selectedID: ChatModelPickerSections.rowID(modelKey: context.currentKey),
                          header: AnyView(TranscriberModelPickerHeader(label: ChatModelPickerSections.currentLabel, name: currentName)),
                          help: ChatPopoverCopy.modelHelp,
                          onOpen: { menuOpen = true }, onClose: { menuOpen = false }) {
            TranscriberMenuChipLabel(glyph: ChatModelCatalog.glyph(for: requestProvider), text: headerModelText)
        }
        .accessibilityIdentifier(ChatPopoverIdentifiers.modelChip)
        .accessibilityHint(ChatPopoverMetrics.dimmedControlHint(isStreaming: coordinator.isBusy) ?? "")
    }

    private var inspector: some View {
        let session = coordinator.selectedSessionID
        return ChatSettingsInspector(
            settings: coordinator.currentSettings,
            requestConfig: requestConfig,
            modelText: headerModelText,
            modelGlyph: ChatModelCatalog.glyph(for: requestProvider),
            pickerSections: pickerSections,
            pickerContext: pickerContext,
            surfaceID: surfaceID,
            scopeLabel: scopeLabel,
            scopeGlyph: MeetingChatScopePresentation.fieldGlyph(coordinator.scope),
            docks: inspectorDocks,
            onChange: { next in Task { await coordinator.setSettings(next, for: session) } },
            onSaveDefault: saveChatDefault,
            onChooseScope: { showScope = true },
            onPickerOpenChange: { menuOpen = $0 },
            onClose: { setInspector(false) })
        .id(coordinator.selectedSessionID)
        .focusSection()
    }

    /// The conversation with the chat settings inspector: docked beside it in a wide chat window,
    /// over it in the floating panel and a narrow window, where Escape closes it first.
    private var chatWithInspector: some View {
        let metrics = ChatPopoverMetrics.live
        let inspectorInLayout = showInspector && (inspectorDocks || surface == .window)
        return HStack(spacing: 0) {
            ZStack(alignment: .trailing) {
                chatContent
                if metrics.showsInspectorScrim(surface: surface, width: effectiveSurfaceWidth,
                                               inspectorOpen: showInspector) {
                    TranscriberTheme.scrim
                        .contentShape(Rectangle())
                        .onTapGesture { setInspector(false) }
                        .accessibilityHidden(true)
                }
            }
            if inspectorInLayout {
                inspector.frame(width: metrics.inspectorWidth(surface: effectiveSurfaceWidth))
            }
        }
        // The measured height is the room offered, never what a tall child asked for, so the
        // suggestion lists are capped by the window.
        .frame(minHeight: 0, maxHeight: .infinity, alignment: .top)
        .overlay(alignment: .trailing) {
            if showInspector && !inspectorInLayout {
                inspector.frame(width: metrics.inspectorWidth(surface: effectiveSurfaceWidth))
            }
        }
        .onGeometryChange(for: CGSize?.self) { isFoldedAway ? nil : $0.size } action: { size in
            // Folded away the value is nil, so a width step stores nothing and runs no body.
            // The pass that shows the composer again changes the value from nil to the size of
            // now and fires the action in the same layout pass, so nothing drawn ever reads a
            // size from before the fold. Shown, both sizes are stored as before.
            guard let size else { return }
            if surfaceHeight != size.height { surfaceHeight = size.height }
            if surfaceWidth != size.width { surfaceWidth = size.width }
        }
        .transcriberKeyMonitor(isActive: showsHeader || showInspector, editorShortcuts: ChatPopoverKeys.surfaceKeys) { command, _ in
            if TranscriberContextMenuCoordinator.isAnyOpen { return false }
            // Find closes before the inspector or a running answer inside the panel.
            if command == .escape, isFinding { closeFind(); return true }
            // The chat window orders Escape itself. The panel closes an open inspector first.
            if command == .escape, showInspector, surface == .panel { setInspector(false); return true }
            if command == .shortcut(ChatPopoverKeys.modelPicker), showsHeader, !coordinator.isBusy {
                menuOpen = true
                if !TranscriberSecondaryClickRegistry.shared.trigger(itemID: modelChipID) { menuOpen = false }
                return true
            }
            if command == .shortcut(ChatPopoverKeys.chatSettings) { setInspector(!showInspector); return true }
            return false
        }
        .onChange(of: closeInspectorRequest) { _, _ in setInspector(false) }
        .onAppear {
            // A rebuilt view starts with both closed, as after a visit to Terminal. The window hears
            // that, or it would keep the history hidden for an inspector that is gone.
            onInspectorOpenChange?(showInspector)
            onFindOpenChange?(isFinding)
            if renderSettingsOpen { setInspector(true) }
            if let draft = renderComposerDraft {
                coordinator.composerDraft = draft
                composerSelection = NSRange(location: (draft as NSString).length, length: 0)
            }
        }
    }

    private var chatContent: some View {
        // Lazy rows can outlive the render that created them during navigation.
        // Read neighboring turns from that same snapshot, never a newer list.
        let turns = coordinator.turns
        let scope = coordinator.scope
        return VStack(spacing: 0) {
            if showsHeader {
                header
                    .zIndex(1)
                Rectangle()
                    .fill(TranscriberTheme.surfaceBorder)
                    .frame(height: TranscriberTheme.hairline)
                    .allowsHitTesting(false)
            }
            if isFinding { findBar }
            if surface == .window || (expanded && (!turns.isEmpty || coordinator.isLoadingConversation)) {
                conversation(turns: turns, scope: scope)
            }
            composer.layoutPriority(1)
                .onGeometryChange(for: CGFloat?.self) { isFoldedAway ? nil : $0.size.height } action: { height in
                    if let height, composerHeight != height { composerHeight = height }
                }
        }
        .transcriberKeyMonitor(isActive: (surface == .panel && docked && expanded) || isFinding,
                          editorShortcuts: [ChatPopoverKeys.find]) { command, _ in
            if TranscriberContextMenuCoordinator.isAnyOpen { return false }
            // Escape closes an open find bar first; the next Escape stops or closes as before.
            if command == .escape && isFinding { closeFind(); return true }
            guard case .shortcut(let shortcut) = command, shortcut == ChatPopoverKeys.find else { return false }
            openFind()
            return true
        }
        .sheet(item: $skillEditor) { draft in
            MeetingTemplatesManagerView(appState: appState, controller: controller, onClose: { skillEditor = nil },
                initialDraft: draft, onSaved: { id in
                    let updated = TranscriberHistoryTask.catalog(custom: controller.customMeetingTemplates())
                    if let skill = updated.first(where: { $0.id == "template-" + id }) {
                        tagSkill(skill, draft: skillQuery?.removing(from: coordinator.composerDraft) ?? coordinator.composerDraft)
                    }
                    skillEditor = nil
                })
        }
        .sheet(isPresented: $showSkillsManager, onDismiss: restoreFocusAfterSkillsManager) {
            ChatSkillsManagerView(appState: appState, controller: controller, onClose: { showSkillsManager = false })
        }
        .sheet(isPresented: $showScope) { MeetingChatScopePicker(scope: coordinator.scope, folders: appState.folders, meetings: coordinator.sourceChoices) { scope in Task { await coordinator.setScope(scope) } } }
        .popover(item: $citation) { source in
            MeetingChatCitationView(citation: source, coordinator: coordinator) {
                guard let sessionID = coordinator.selectedSessionID else { return }
                citation = nil; controller.showMeetingChatSource(.init(citation: source, sessionID: sessionID))
            }
        }
        .alert("Delete this chat?", isPresented: Binding(get: { deletingChat != nil }, set: { if !$0 { deletingChat = nil } })) {
            Button("Delete", role: .destructive) { if let id = deletingChat { Task { await coordinator.deleteChat(id: id) } }; deletingChat = nil }
            Button("Cancel", role: .cancel) { deletingChat = nil }
        }
        .alert("Rename chat", isPresented: Binding(get: { renamingChat != nil }, set: { if !$0 { renamingChat = nil } })) {
            TextField("Chat title", text: $newTitle)
            Button("Save") { if let id = renamingChat, !newTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { let title = newTitle; Task { await coordinator.renameChat(id: id, title: title) } }; renamingChat = nil }
            Button("Cancel", role: .cancel) { renamingChat = nil }
        }
        .alert("Whose next steps?", isPresented: $participantPrompt) {
            TextField("Participant name", text: $participantName)
            Button("Prepare question") { let name = participantName; Task { await prepare(.myNextSteps, name: name) } }.disabled(participantName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            Button("Cancel", role: .cancel) { }
        }
        .onChange(of: coordinator.selectedSessionID) { _, _ in citation = nil; preparedIsDraft = false }
        .onChange(of: coordinator.composerDraft) { _, _ in dismissedMention = nil }
        .fileImporter(isPresented: $showFilePicker, allowedContentTypes: ChatFileReader.supportedContentTypes, allowsMultipleSelection: true) { result in
            if case let .success(urls) = result {
                let session = coordinator.selectedSessionID
                Task {
                    guard coordinator.selectedSessionID == session else { return }
                    await coordinator.attachFiles(urls)
                    guard coordinator.selectedSessionID == session else { return }
                    focusComposer()
                }
            } else if case let .failure(error) = result { coordinator.errorMessage = error.localizedDescription }
        }
        .onChange(of: mention) { _, _ in mentionIndex = 0 }
        .onChange(of: skillQuery) { _, _ in skillIndex = 0 }
        .onChange(of: coordinator.selectedSessionID) { _, _ in dismissedSkill = nil; skillIndex = 0 }
        .onChange(of: coordinator.turns.count) { _, _ in
            if let activeID = coordinator.activeTurnID, coordinator.turns.contains(where: { $0.id == activeID }) {
                scrollAnchor.wrappedValue = activeID
            }
        }
        .onChange(of: coordinator.sourceMutationVersion) { _, _ in
            if let source = citation, !coordinator.turns.flatMap(\.citations).contains(where: { $0.meetingID == source.meetingID && $0.revision == source.revision }) { citation = nil }
        }
        .task { await coordinator.refreshChoices() }
        .onChange(of: focusRequest) { _, _ in focusComposer() }
        // Ask brings words with it, so the caret goes to the question about them.
        .onChange(of: coordinator.composerQuote, initial: true) { _, quote in if quote != nil { focusComposer() } }
        .onChange(of: findRequest) { _, _ in openFind() }
        .onChange(of: closeFindRequest) { _, _ in if isFinding { closeFind() } }
        .onChange(of: isFinding) { _, open in onFindOpenChange?(open) }
        .onAppear { if renderExpanded && surface == .panel { expanded = true } }
        .onChange(of: findFocused) { _, focused in if !focused && isFinding { focusComposer() } }
        .onChange(of: suggestedScope, initial: true) { _, scope in
            guard scope == suggestedScope else { return }
            coordinator.prepareContextualDraft(scope: scope)
        }
    }

    @ViewBuilder
    private func conversation(turns: [MeetingChatTurn], scope: MeetingChatScope) -> some View {
        let metrics = ChatPopoverMetrics.live
        if surface == .window && turns.isEmpty && !coordinator.isLoadingConversation {
            let showsGlyph = metrics.emptyStateShowsGlyph(availableHeight: surfaceHeight)
            // The empty state takes only the room the composer and its open list leave. It drops
            // whole parts, the questions first, so nothing is cut and the composer never moves.
            ViewThatFits(in: .vertical) {
                emptyChat(showsGlyph: showsGlyph,
                          showsQuestions: metrics.emptyStateShowsQuestions(availableHeight: surfaceHeight))
                    .padding(.vertical, TranscriberTheme.spacing16)
                emptyChat(showsGlyph: showsGlyph, showsQuestions: false)
                    .padding(.vertical, TranscriberTheme.spacing16)
                emptyChat(showsGlyph: false, showsQuestions: false)
                    .padding(.vertical, TranscriberTheme.spacing16)
                emptyChat(showsGlyph: false, showsQuestions: false, showsDetail: false)
                    .padding(.vertical, TranscriberTheme.spacing16)
                Color.clear
            }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: metrics.messageSpacing) {
                    if coordinator.isLoadingConversation {
                        HStack(spacing: TranscriberTheme.spacing8) {
                            ProgressView().transcriberSpinner()
                            Text("Loading conversation…").font(TranscriberTheme.callout()).foregroundStyle(TranscriberTheme.textSecondary)
                        }.accessibilityElement(children: .combine)
                    }
                    ForEach(Array(turns.enumerated()), id: \.element.id) { index, turn in
                        if (index == 0 && turn.scope != scope) ||
                            (index > 0 && turns[index - 1].scope != turn.scope) {
                            Text(turn.scopeLabel ?? "Meeting context changed")
                                .font(TranscriberTheme.font(.caption)).foregroundStyle(TranscriberTheme.textSecondary)
                        }
                        turnView(turn, isNewest: index == turns.count - 1).id(turn.id)
                    }
                }
                .scrollTargetLayout()
                .onGeometryChange(for: CGFloat?.self) { isFoldedAway ? nil : $0.frame(in: .scrollView(axis: .vertical)).maxY } action: { end in
                    if let end, conversationEnd != end { conversationEnd = end }
                }
                .padding(metrics.messagePadding)
                .frame(maxWidth: metrics.messageColumnMaximumWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .scrollPosition(id: scrollAnchor)
            .frame(height: surface == .panel && docked ? floatingConversationHeight : nil)
            .contentShape(Rectangle())
            .clipped()
            .onGeometryChange(for: CGFloat?.self) { isFoldedAway ? nil : $0.size.height } action: { height in
                if let height, conversationViewport != height { conversationViewport = height }
            }
            .overlay(alignment: .bottom) {
                if MeetingChatConversationFade.continues(contentMaxY: conversationEnd, viewportHeight: conversationViewport) {
                    // A floating panel is a raised card, so the fade ends in that.
                    MeetingChatConversationFade(surface: floats ? TranscriberTheme.backgroundRaised : TranscriberTheme.backgroundBase)
                }
            }
        }
    }

    /// The most the chat may take inside the floating panel, nil before the window is measured.
    /// A meeting page keeps its action bar under the panel.
    private var panelMaximumHeight: CGFloat? {
        guard surface == .panel, let window = windowContentHeight else { return nil }
        let below = TranscriberTheme.spacing16 + (appState.showsMeetingDocument ? rem(TranscriberActionBar.height) : 0)
        return ChatPopoverMetrics.live.floatingPanelMaximumHeight(windowHeight: window, belowPanel: below)
    }

    private var floatingConversationHeight: CGFloat {
        let metrics = ChatPopoverMetrics.live
        return metrics.floatingConversationHeight(
            usual: rem(Self.dockedConversationHeight), panelMaximum: panelMaximumHeight,
            aroundConversation: metrics.headerHeight * (isFinding ? 2 : 1) + composerHeight)
    }

    private func emptyChat(showsGlyph: Bool, showsQuestions: Bool, showsDetail: Bool = true) -> some View {
        TranscriberEmptyState(symbol: "bubble.left.and.bubble.right", title: ChatPopoverCopy.emptyChatsTitle,
                              detail: showsDetail ? ChatPopoverCopy.emptyChatsDetail : nil, showsGlyph: showsGlyph) {
            if showsQuestions { preparedQuestions }
        }
    }

    /// The first step of a new chat: the four prepared questions as buttons. A press puts the
    /// question in the composer for review and never sends it.
    private var preparedQuestions: some View {
        ChatQuestionGridLayout(spacing: TranscriberTheme.spacing8) {
            ForEach(MeetingChatQuickAction.allCases) { action in
                Button { Task { await prepare(action, name: appState.config.userName) } } label: {
                    TranscriberButtonLabel(action.label).frame(maxWidth: .infinity)
                }
                .buttonStyle(.transcriber(.secondary, size: .regular))
            }
        }
        .padding(.horizontal, TranscriberTheme.spacing16)
        .disabled(footerControlsDisabled)
    }

    private var header: some View {
        let metrics = ChatPopoverMetrics.live
        return ChatHeaderBar(
            title: headerTitle,
            isBusy: coordinator.isBusy || coordinator.isUpdatingChat,
            settingsOpen: showInspector,
            settingsFocus: $focusSettingsTrigger,
            onNewChat: { startNewChat() },
            onSearch: { openFind() },
            onSettings: { setInspector(!showInspector) },
            leading: { headerLeading },
            modelChip: { modelChip },
            skills: { skillsMenuButton(metrics: metrics) },
            trailing: { headerTrailing(metrics: metrics) }
        )
    }

    @ViewBuilder
    private var headerLeading: some View {
        if surface == .window && !ChatPopoverMetrics.live.historyGivesWay(width: effectiveSurfaceWidth) {
            ChatHeaderIconButton(help: ChatPopoverCopy.sidebarLabel, accessibilityLabel: ChatPopoverCopy.sidebarLabel,
                                 action: { onWindowSidebarToggle?() }) {
                TranscriberIcon(.sidebarSimple, size: TranscriberTheme.glyphMedium)
            }
        } else {
            TranscriberMenuTrigger(itemID: "chat.history." + surfaceID, title: ChatPopoverCopy.historyLabel,
                              sections: historySections, keepsSectionTitles: true,
                              placeholder: ChatPopoverCopy.searchChatsPlaceholder, width: Self.historyMenuWidth,
                              help: ChatPopoverCopy.historyLabel, variant: .listWithField) {
                TranscriberIcon(.clock, size: TranscriberTheme.glyphMedium)
            }
        }
    }

    private func skillsMenuButton(metrics: ChatPopoverMetrics) -> some View {
        // The app's Menu panel with its filter field, not a native menu: search, the arrow keys,
        // Return, Escape and VoiceOver come from the shared panel.
        let skillsFooter = AnyView(
            HStack(spacing: TranscriberTheme.spacing8) {
                Spacer(minLength: 0)
                TranscriberTextButton(ChatSkillsMenu.manageTitle) {
                    skillsManagerOpener = .menu
                    showSkillsManager = true
                }
            }
            .padding(.horizontal, TranscriberTheme.spacing8)
        )
        return TranscriberMenuTrigger(itemID: "chat.skills." + surfaceID, title: ChatPopoverCopy.skillsLabel,
                          sections: skillsMenuSections, keepsSectionTitles: true,
                          placeholder: ChatSkillsMenu.placeholder, footer: nil, footerActions: skillsFooter,
                          width: TranscriberListMetrics.describedPanelWidth,
                          notice: skillsTip, queryLabel: ChatSkillsMenu.queryLabel,
                          emptyMessage: ChatSkillsMenu.emptyMessage, help: ChatPopoverCopy.skillsLabel,
                          onOpen: { menuOpen = true; skillsMenuOpen = true },
                          onClose: { menuOpen = false; skillsMenuOpen = false }) {
            ChatSkillsButtonLabel(isOpen: skillsMenuOpen)
        }
        .disabled(coordinator.isBusy)
        .focused($skillsTriggerFocused)
        .accessibilityIdentifier(ChatPopoverIdentifiers.historyTasks)
    }

    private func restoreFocusAfterSkillsManager() {
        switch skillsManagerOpener {
        // Without Keyboard navigation a button takes no focus, and SwiftUI would select the first
        // text field of the page instead, such as the meeting title.
        case .menu: skillsTriggerFocused = NSApp.isFullKeyboardAccessEnabled
        case .composer: focusComposer()
        }
    }

    /// The first-run tip, until the person closes it once.
    private var skillsTip: TranscriberActionPanelNotice? {
        guard !UserDefaults.standard.bool(forKey: ChatSkillsMenu.tipDefaultsKey) else { return nil }
        return TranscriberActionPanelNotice(title: ChatSkillsMenu.tipTitle, message: ChatSkillsMenu.tipMessage) {
            UserDefaults.standard.set(true, forKey: ChatSkillsMenu.tipDefaultsKey)
        }
    }

    /// The skills menu: one group per source with a description line per row, the hidden skills
    /// kept for a search only, then New skill and Import. Manage skills lives in the fixed footer.
    private var skillsMenuSections: [TranscriberActionSection] {
        let hidden = Set(appState.config.chatHiddenSkillIDs)
        var sections = ChatSkillsMenu.groups(catalog, order: appState.config.chatSkillOrder,
                                             hidden: appState.config.chatHiddenSkillIDs, includeHidden: true).map { group in
            TranscriberActionSection(id: "skills." + group.id, title: group.title, actions: group.skills.map { skill in
                TranscriberAction(id: "skill:" + skill.id, title: skill.title, symbol: skill.icon,
                             badges: ChatSkillsMenu.badges(skill, isHidden: hidden.contains(skill.id)),
                             subtitle: skill.summary, preview: ChatSkillsMenu.preview(skill),
                             isSearchOnly: hidden.contains(skill.id), highlightsQuery: true) {
                    tagSkill(skill, draft: coordinator.composerDraft)
                }
            }, note: group.note)
        }
        sections.append(TranscriberActionSection(id: "skills.manage", actions: [
            TranscriberAction(id: "skill:new", title: "New skill…", symbol: "plus") { skillEditor = SkillEditorDraft() },
            TranscriberAction(id: "skill:import", title: "Import SKILL.md…", symbol: "square.and.arrow.down") { importSkill() },
        ]))
        return sections
    }

    @ViewBuilder
    private func headerTrailing(metrics: ChatPopoverMetrics) -> some View {
        if surface == .panel {
            ChatHeaderIconButton(help: ChatPopoverCopy.openWindowLabel, accessibilityLabel: ChatPopoverCopy.openWindowLabel,
                                 action: { controller.showMeetingChatWindow() }) {
                TranscriberIcon(.arrowUpRight, size: TranscriberTheme.glyphMedium)
            }
            if expanded {
                ChatHeaderIconButton(help: ChatPopoverCopy.hideLabel, accessibilityLabel: ChatPopoverCopy.hideLabel,
                                     action: { expanded = false }) {
                    TranscriberIcon(.caretDown, size: TranscriberTheme.glyphMedium)
                }
            } else if coordinator.selectedSessionID != nil {
                ChatHeaderIconButton(help: ChatPopoverCopy.showLabel, accessibilityLabel: ChatPopoverCopy.showLabel,
                                     action: { expanded = true }) {
                    TranscriberIcon(.caretUp, size: TranscriberTheme.glyphMedium)
                }
            }
        }
    }

    /// Chat's AI settings live under Meeting summaries on the Settings page.
    private func openSettings() {
        controller.openSettings(.pane(.meetings), anchor: SettingsSearchIndex.anchor("Meeting summaries"), source: "Chat")
    }

    private var findBar: some View {
        let metrics = ChatPopoverMetrics.live
        let matches = ChatPopoverFind.matchingTurnIDs(turns: coordinator.turns, query: findQuery)
        return HStack(spacing: TranscriberTheme.spacing8) {
            TranscriberSearchField(ChatPopoverCopy.findPlaceholder, text: $findQuery, isFocused: $findFocused,
                              accessibilityLabel: ChatPopoverCopy.searchLabel,
                              accessibilityIdentifier: ChatPopoverIdentifiers.find,
                              onSubmit: { advanceFind() },
                              onEmptyEscape: { closeFind() })
            if !findQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(TranscriberMatchCount.label(matches.count))
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(TranscriberTheme.listAsh)
                    .monospacedDigit()
                    .frame(minWidth: rem(Self.findCountWidth), alignment: .trailing)
                    .fixedSize()
                    .accessibilityLabel(TranscriberMatchCount.label(matches.count))
            }
            ChatHeaderIconButton(help: ChatPopoverCopy.closeFindLabel, accessibilityLabel: ChatPopoverCopy.closeFindLabel,
                                 filled: false, action: { closeFind() }) {
                TranscriberIcon(.x, size: TranscriberTheme.glyphSmall)
            }
        }
        .padding(.horizontal, metrics.headerHorizontalPadding)
        .padding(.vertical, TranscriberTheme.spacing6)
        .background(TranscriberTheme.backgroundBase)
    }

    private func openFind() {
        isFinding = true
        findFocused = true
    }

    private func closeFind() {
        isFinding = false
        findQuery = ""
        focusComposer()
    }

    private func advanceFind() {
        let matches = ChatPopoverFind.matchingTurnIDs(turns: coordinator.turns, query: findQuery)
        scrollAnchor.wrappedValue = ChatPopoverFind.next(after: scrollAnchor.wrappedValue, in: matches)
    }

    private var selectedSessionTitle: String? {
        coordinator.sessions.first { $0.id == coordinator.selectedSessionID }?.title
    }

    private func startNewChat() {
        coordinator.startDraft()
        coordinator.prepareContextualDraft(scope: suggestedScope)
        if surface == .panel { expanded = false }
        focusComposer()
    }

    /// The compact chat's history page: conversations newest first, the current one marked,
    /// filtered by the field and showing a pending change in place of the date.
    private var historySections: [TranscriberActionSection] {
        let sessions = coordinator.sessions.sorted { $0.updatedAt > $1.updatedAt }
        var sections = [TranscriberActionSection(id: "chat-history", actions: sessions.map { session in
            let pending = coordinator.pendingChatMutations[session.id]
            return TranscriberAction(id: "chat-session-\(session.id.uuidString)", title: session.title,
                                symbol: "bubble.left", isEnabled: pending == nil,
                                subtitle: pending.map(Self.pendingLabel)
                                    ?? session.updatedAt.formatted(.dateTime.month(.abbreviated).day()),
                                mark: coordinator.selectedSessionID == session.id ? .on : .off) {
                coordinator.selectChat(id: session.id)
                expanded = true
            }
        }, kind: .radio)]
        // A window shows this menu only when it has no room for the history column, so the open
        // chat keeps its rename and delete here.
        if surface == .window, let chat = sessions.first(where: { $0.id == coordinator.selectedSessionID }) {
            sections += historyActions(chat)
        }
        return sections
    }

    private var history: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            Text("Conversations").font(TranscriberTheme.metadata())
                .foregroundStyle(TranscriberTheme.textSecondary).padding(.horizontal, TranscriberTheme.spacing12).padding(.top, TranscriberTheme.spacing16)
            ScrollView {
                LazyVStack(spacing: TranscriberTheme.spacing4) {
                    ForEach(coordinator.sessions) { session in
                        let pending = coordinator.pendingChatMutations[session.id]
                        Button { coordinator.selectChat(id: session.id); showHistory = false; expanded = true } label: {
                            HStack(spacing: TranscriberTheme.spacing8) {
                                VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                                    Text(session.title).font(TranscriberTheme.caption()).lineLimit(2)
                                        .foregroundStyle(coordinator.selectedSessionID == session.id ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
                                    Text(pending.map(Self.pendingLabel) ?? session.updatedAt.formatted(.dateTime.month(.abbreviated).day()))
                                        .font(TranscriberTheme.metadataRegular()).foregroundStyle(TranscriberTheme.textTertiary)
                                }
                                Spacer(minLength: 0)
                                if pending != nil { ProgressView().transcriberSpinner() }
                            }.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, TranscriberTheme.spacing8).padding(.vertical, TranscriberTheme.spacing8)
                                .contentShape(Rectangle())
                        }.buttonStyle(.transcriber(coordinator.selectedSessionID == session.id ? .raised : .quiet, shape: .rounded(rem(Self.historyRowRadius)), bordered: false, compresses: false))
                            .disabled(pending != nil)
                            .accessibilityAddTraits(coordinator.selectedSessionID == session.id ? .isSelected : [])
                            .transcriberItemContextMenu(
                                itemID: "chat-history-\(session.id.uuidString)",
                                title: session.title,
                                sections: historyActions(session),
                                isEnabled: pending == nil,
                                onSelect: { coordinator.selectChat(id: session.id) }
                            )
                    }
                }.padding(.horizontal, TranscriberTheme.spacing6).padding(.bottom, TranscriberTheme.spacing12)
            }
        }.frame(maxWidth: .infinity).background(TranscriberTheme.backgroundDeep.opacity(TranscriberTheme.opacityStrong))
    }

    private func historyActions(_ session: MeetingChatSession) -> [TranscriberActionSection] {
        let pending = coordinator.pendingChatMutations[session.id]
        return [
            TranscriberActionSection(id: "chat", title: session.title, actions: [
                TranscriberAction(id: "rename", title: "Rename…", symbol: "pencil", isEnabled: pending == nil) {
                    renamingChat = session.id
                    newTitle = session.title
                },
            ]),
            TranscriberActionSection(id: "chat-delete", actions: [
                TranscriberAction(id: "delete", title: "Delete chat…", symbol: "trash", role: .destructive, isEnabled: pending == nil) {
                    deletingChat = session.id
                },
            ]),
        ]
    }


    static func pendingLabel(_ mutation: MeetingChatPendingMutation) -> String {
        switch mutation {
        case .renaming: "Renaming…"
        case .deleting: "Deleting…"
        }
    }

    private var footerControlsDisabled: Bool { coordinator.isBusy || coordinator.isUpdatingChat || coordinator.isPreparingFiles }

    /// Only the floating panel folds to one line; the window keeps its header and its full row
    /// drawn, as the panel does once expanded.
    private var composerIsCompact: Bool {
        surface == .panel && docked && !composerFocused && coordinator.composerDraft.isEmpty && coordinator.composerFiles.isEmpty && !coordinator.isPreparingFiles
            && coordinator.composerQuote == nil
            && !coordinator.isBusy && !expanded && !showScope && !menuOpen && !showInspector
            && coordinator.errorMessage == nil
    }

    private var sendDisabled: Bool {
        footerControlsDisabled || (coordinator.composerDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && coordinator.composerFiles.isEmpty)
    }

    private var composer: some View {
        let metrics = ChatPopoverMetrics.live
        return VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
            if let skillQuery { skillSuggestions(skillQuery) }
            else if let mention { mentionSuggestions(mention) }
            composerBody(metrics)
                .onGeometryChange(for: CGSize?.self) { isFoldedAway ? nil : $0.size } action: { size in
                    // The probe sits on the composer body, a sibling the capped list cannot widen,
                    // so the room it reports is the column's own width. Folded away the value is
                    // nil, so a width step stores no room, and the pass that shows the composer
                    // again stores the room of now.
                    guard let size else { return }
                    composerBodyHeight = size.height
                    slashRoom = size.width
                }
        }
        // The lists, the chips and the field share one left and one right line, also in a wide window.
        .frame(maxWidth: metrics.composerMaximumWidth)
        .padding(.horizontal, metrics.composerHorizontalPadding)
        .frame(maxWidth: .infinity)
        .padding(.top, metrics.composerTopPadding)
        .padding(.bottom, metrics.composerBottomPadding)
    }

    /// What went wrong, in one sentence, with the step that repairs it.
    private func errorNotice(_ message: String) -> some View {
        let repair = ChatNoticeRepair.repair(for: message)
        return TranscriberNotice(style: .warning, message: message, actionTitle: repair?.title,
                            action: repair.map { step in { run(step) } },
                            dismissHelp: ChatPopoverCopy.dismissNotice,
                            onDismiss: { coordinator.errorMessage = nil })
            .textSelection(.enabled)
    }

    private func run(_ repair: ChatNoticeRepair) {
        switch repair {
        case .openSettings: openSettings()
        case .chooseMeetings: showScope = true
        case .reload:
            coordinator.errorMessage = nil
            coordinator.reload()
        }
    }

    /// Everything of the composer under an open suggestion list: the notice, the chips and the field.
    private func composerBody(_ metrics: ChatPopoverMetrics) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
            if let error = coordinator.errorMessage { errorNotice(error) }
            if coordinator.isBusy && coordinator.activeTurnID == nil {
                if reduceMotion {
                    Text(coordinator.phase.isEmpty ? "Saving question" : coordinator.phase)
                        .font(TranscriberTheme.font(.callout)).foregroundStyle(TranscriberTheme.textSecondary)
                        .padding(.horizontal, TranscriberTheme.spacing4).padding(.bottom, TranscriberTheme.spacing4)
                } else {
                    TranscriberShimmer(coordinator.phase.isEmpty ? "Saving question" : coordinator.phase)
                        .padding(.horizontal, TranscriberTheme.spacing4).padding(.bottom, TranscriberTheme.spacing4)
                }
            }
            if let ids = attachedMeetingIDs, !ids.isEmpty { attachmentChips(ids) }
            if !coordinator.composerFiles.isEmpty { fileChips }
            if let quote = coordinator.composerQuote { quoteChip(quote) }
            if coordinator.isPreparingFiles {
                HStack(spacing: TranscriberTheme.spacing8) {
                    ProgressView().transcriberSpinner()
                    Text("Checking attachments…").font(TranscriberTheme.callout()).foregroundStyle(TranscriberTheme.textSecondary)
                }
                .accessibilityElement(children: .combine)
            }
            ChatComposerBar(
                isFocused: composerFocused,
                isBusy: coordinator.isBusy,
                canSend: !sendDisabled && !suggestionsOwnSend,
                showsPlaceholder: coordinator.composerDraft.isEmpty,
                drawsField: !floats,
                onSend: { send() },
                onStop: { coordinator.stop() },
                leading: { composerPlusMenu(metrics: metrics) },
                editor: {
                    MeetingChatComposerEditor(catalog: catalog, text: $coordinator.composerDraft, selection: $composerSelection, zoom: TranscriberTheme.zoom.factor,
                                              focusRequest: hasRequestedComposerFocus ? composerFocusRequest : nil, undoIdentity: coordinator.composerUndoIdentity, onFocus: { composerFocused = $0 }, onKey: handleComposerKey)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityLabel("Question about saved meetings. Type @ to attach a meeting or / to choose a skill.")
                }
            )
            if !coordinator.composerFiles.isEmpty {
                Text(requestProvider == .gemmaMLX
                    ? "Originals stay in place. Gemma reads requested document text entirely on this Mac."
                    : "Originals stay in place. Your selected AI provider receives images and the document pages it requests. PDF page images need a vision-capable model.")
                    .font(TranscriberTheme.caption()).foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(nil).layoutPriority(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func composerPlusMenu(metrics: ChatPopoverMetrics) -> some View {
        // A real 24 point button, as Send is, that opens the app's Menu panel: a borderless
        // SwiftUI Menu drew only its small glyph, bottom aligned and lower than Send.
        TranscriberMenuTrigger(itemID: "chat.plus." + surfaceID, title: ChatPopoverCopy.plusMenuLabel,
                          sections: plusMenuSections, help: ChatPopoverCopy.plusMenuLabel,
                          onOpen: { menuOpen = true }, onClose: { menuOpen = false }) {
            ChatComposerPlusLabel(size: metrics.plusButtonSize)
        }
        // The glyph mutes itself, so the button adds no second dimming.
        .disabled(footerControlsDisabled)
        .accessibilityHint(ChatPopoverMetrics.dimmedControlHint(isStreaming: coordinator.isBusy) ?? "")
        .accessibilityIdentifier(ChatPopoverIdentifiers.plus)
    }

    /// The plus menu's rows: attach, choose meetings, @ a meeting, and the prepared questions
    /// and skills as pages of their own.
    private var plusMenuSections: [TranscriberActionSection] {
        let prepare = MeetingChatQuickAction.allCases.map { action in
            TranscriberAction(id: "prepare:" + action.id, title: action.label, symbol: "text.bubble") {
                Task { await prepare(action, name: appState.config.userName) }
            }
        }
        // The same groups and order as the skills menu, without the hidden ones.
        var skills = ChatSkillsMenu.groups(catalog, order: appState.config.chatSkillOrder,
                                           hidden: appState.config.chatHiddenSkillIDs).map { group in
            TranscriberActionSection(id: "skills." + group.id, title: group.title, actions: group.skills.map { skill in
                TranscriberAction(id: "skill:" + skill.id, title: skill.title, symbol: skill.icon) {
                    tagSkill(skill, draft: coordinator.composerDraft)
                }
            })
        }
        skills.append(TranscriberActionSection(id: "skills.manage", actions: [
            TranscriberAction(id: "skill:new", title: "New skill…", symbol: "plus") { skillEditor = SkillEditorDraft() },
            TranscriberAction(id: "skill:import", title: "Import SKILL.md…", symbol: "square.and.arrow.down") { importSkill() },
            TranscriberAction(id: "skill:manage", title: ChatSkillsMenu.manageTitle, symbol: "slider.horizontal.3") { showSkillsManager = true },
        ]))
        return [TranscriberActionSection(id: "plus", actions: [
            TranscriberAction(id: "attach-files", title: "Attach files…", symbol: "paperclip",
                         identifier: ChatPopoverIdentifiers.attachFiles) { showFilePicker = true },
            TranscriberAction(id: "choose-meetings", title: "Choose meetings…", symbol: "checklist") { showScope = true },
            TranscriberAction(id: "mention", title: "@ Attach a meeting…", symbol: "at") { insertMentionTrigger() },
            TranscriberAction(id: "prepare", title: "Prepare a question…", symbol: "wrench.adjustable",
                         children: [TranscriberActionSection(id: "prepare", actions: prepare)]),
            TranscriberAction(id: "skills", title: "Skills…", symbol: "text.book.closed",
                         children: skills),
        ])]
    }

    /// The words the next question is about, removable until the question is sent.
    private func quoteChip(_ quote: MeetingChatQuote) -> some View {
        TranscriberAttachment(title: quote.chipTitle, icon: .quotes, onRemove: {
            coordinator.setComposerQuote(nil)
            focusComposer()
        })
        .help(quote.text)
        .disabled(footerControlsDisabled)
        .accessibilityHint(ChatPopoverMetrics.dimmedControlHint(isStreaming: coordinator.isBusy) ?? "")
    }

    private var fileChips: some View {
        filePreviews(coordinator.composerFiles, editable: true)
    }
    private func filePreviews(_ files: [ChatFileReference], editable: Bool, allowsPreview: Bool = true) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(alignment: .top, spacing: TranscriberTheme.spacing8) {
                ForEach(files) { file in
                    MeetingChatAttachmentPreview(file: file, coordinator: coordinator, allowsPreview: allowsPreview,
                        onRemove: editable ? { Task { await coordinator.removeFile(file.id) } } : nil)
                        .disabled(editable && footerControlsDisabled)
                }
            }
        }.frame(height: rem(files.contains(where: { $0.kind == .pdf || $0.kind == .image })
                           ? Self.previewStripHeight : Self.fileStripHeight))
    }

    private func attachmentChips(_ ids: [Int64]) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            if !ids.isEmpty {
                HStack(alignment: .center, spacing: TranscriberTheme.spacing8) {
                    // A floating composer is a raised card, so the strip fades into that.
                    MeetingChatChipStrip(surface: floats ? TranscriberTheme.backgroundRaised : TranscriberTheme.backgroundBase) {
                        HStack(spacing: TranscriberTheme.spacing6) {
                            ForEach(ids, id: \.self) { id in
                                let source = coordinator.sourceChoices.first { $0.id == id }
                                TranscriberAttachment(title: source?.title ?? "Unavailable meeting", icon: .waveform, maximumTitleWidth: 240, onRemove: {
                                    let sessionID = coordinator.selectedSessionID
                                    Task {
                                        guard coordinator.selectedSessionID == sessionID else { return }
                                        _ = await coordinator.removeMeetingFromScope(id: id)
                                    }
                                })
                                .help(source?.title ?? "This meeting is no longer available")
                                .disabled(coordinator.isBusy || coordinator.isUpdatingChat)
                                .accessibilityHint(ChatPopoverMetrics.dimmedControlHint(isStreaming: coordinator.isBusy) ?? "")
                            }
                        }
                    }
                    .frame(height: rem(TranscriberControlSize.regular.height))
                    if requestConfig.chatSearchesLibrary {
                        HStack(spacing: TranscriberTheme.spacing4) {
                            TranscriberIcon(.magnifyingGlass, size: TranscriberTheme.glyphSmall)
                                .foregroundStyle(TranscriberTheme.textSecondary)
                                .accessibilityHidden(true)
                            Text(ChatPopoverCopy.canSearchAllMeetings)
                                .font(TranscriberTheme.caption())
                                .foregroundStyle(TranscriberTheme.textSecondary)
                                .lineLimit(1)
                        }
                        .fixedSize()
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel(ChatPopoverCopy.canSearchAllMeetings)
                    }
                }
            }
        }
    }

    private func skillActions(_ skill: TranscriberHistoryTask) -> [TranscriberAction] {
        var actions: [TranscriberAction] = []
        if skill.personal {
            actions.append(TranscriberAction(id: "edit", title: "Edit…", symbol: "pencil") {
                editSkill(skill, duplicate: false)
            })
        }
        actions.append(TranscriberAction(id: "duplicate", title: "Duplicate…", symbol: "plus.square.on.square") {
            editSkill(skill, duplicate: true)
        })
        return actions
    }

    /// The width the composer column offers the "/" and "@" lists, in unzoomed points. It derives
    /// from the surface width the window fixes, so the list can never widen what caps it.
    private var slashOfferedWidth: CGFloat {
        let metrics = ChatPopoverMetrics.live
        let drawn = min(effectiveSurfaceWidth - 2 * metrics.composerHorizontalPadding, metrics.composerMaximumWidth)
        return max(0, drawn) / metrics.scale
    }

    /// The height the "/" and "@" lists may take. The floating panel grows with its list, up to
    /// what its window holds.
    private var suggestionMaximumHeight: CGFloat? {
        guard let height = surface == .window ? surfaceHeight : panelMaximumHeight else { return nil }
        return ChatPopoverMetrics.live.suggestionMaximumHeight(windowHeight: height, belowList: composerBodyHeight,
                                                               isFinding: isFinding)
    }

    /// The title row of the "/" and "@" lists: what a pick does, the typed words Escape keeps and the esc key.
    private func suggestionHeader(icon: TranscriberPhosphorName, title: String, keep: String) -> AnyView {
        AnyView(
            VStack(spacing: 0) {
                HStack(spacing: TranscriberTheme.spacing8) {
                    TranscriberIcon(icon, size: TranscriberTheme.glyphSmall)
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .accessibilityHidden(true)
                    Text(title)
                        .font(TranscriberTheme.callout().weight(.semibold))
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .lineLimit(1)
                        .layoutPriority(1)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: TranscriberTheme.spacing8)
                    Text(keep)
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    TranscriberKeyCap(glyph: "esc")
                        .accessibilityHidden(true)
                }
                .padding(.horizontal, TranscriberTheme.spacing12)
                .frame(height: rem(ChatPopoverMetrics.suggestionHeaderHeight))
                Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberListMetrics.actionPanelHairline)
            }
        )
    }

    /// The word and the key at the left of the foot that say what Return does.
    private func suggestionReturnHint(_ title: String) -> some View {
        HStack(spacing: TranscriberTheme.spacing4) {
            Text(title)
                .font(TranscriberTheme.metadata())
                .foregroundStyle(TranscriberTheme.textPrimary)
            TranscriberKeyCap(glyph: "↵")
                .accessibilityHidden(true)
        }
        .fixedSize()
    }

    /// The "/" list: the shared TranscriberActionPanel anchored above the composer, with the Insert
    /// skill header keeping /sum, ranked rows that mark their matches with the shared highlight,
    /// a fixed footer of clickable actions and a list that scrolls between the two fixed rows.
    private func skillSuggestions(_ query: TranscriberSkillQuery) -> some View {
        let matches = slashMatches(query)
        let hidden = Set(appState.config.chatHiddenSkillIDs)
        let highlight = TranscriberSearchHighlightLogic.terms(in: query.query)
        let actions = matches.map { skill in
            TranscriberAction(id: "skill:" + skill.id, title: skill.title, symbol: skill.icon,
                         badges: ChatSkillsMenu.badges(skill, isHidden: hidden.contains(skill.id)),
                         subtitle: skill.summary,
                         valueText: ChatSkillsMenu.slashSourceLabel(skill),
                         highlightTerms: highlight) {
                chooseSkill(skill, query: query)
            }
        }
        let selected = matches.indices.contains(skillIndex) ? "skill:" + matches[skillIndex].id : nil
        let width = ChatPopoverMetrics.live.slashListWidth(room: slashRoom, offered: slashOfferedWidth)
        let header = suggestionHeader(icon: .book, title: ChatSkillsMenu.slashHeaderTitle,
                                      keep: ChatSkillsMenu.slashKeep(query.query))
        let footer = AnyView(
            HStack(spacing: TranscriberTheme.spacing8) {
                suggestionReturnHint(ChatSkillsMenu.slashInsert)
                if ChatPopoverMetrics.slashListShowsReviewNote(width: width) {
                    Text(ChatSkillsMenu.slashReview)
                        .font(TranscriberTheme.metadata())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .fixedSize()
                }
                Spacer(minLength: 0)
                TranscriberTextButton(ChatSkillsMenu.slashNew) { skillEditor = SkillEditorDraft(name: query.query) }
                TranscriberTextButton(ChatSkillsMenu.slashImport) { importSkill() }
                TranscriberTextButton(ChatSkillsMenu.slashManage) {
                    skillsManagerOpener = .composer
                    showSkillsManager = true
                }
                .accessibilityLabel(ChatSkillsMenu.manageTitle)
            }
            .padding(.leading, TranscriberTheme.spacing12)
            .padding(.trailing, TranscriberTheme.spacing8)
        )
        return TranscriberActionPanel(
            sections: [TranscriberActionSection(id: "slash", actions: actions)],
            selectedID: selected,
            query: .constant(""),
            placeholder: "",
            footer: nil,
            footerActions: footer,
            showsRowReturnHint: false,
            width: width,
            header: header,
            emptyMessage: ChatSkillsMenu.emptyMessage,
            showsFilterField: false,
            maximumHeight: suggestionMaximumHeight,
            onRun: { action in action.perform() }
        )
        .accessibilityElement(children: .contain)
        .accessibilityLabel(ChatPopoverCopy.skillsLabel)
        .accessibilityIdentifier(ChatPopoverIdentifiers.skillSuggestions)
    }

    private func editSkill(_ skill: TranscriberHistoryTask, duplicate: Bool) {
        do {
            skillEditor = try ChatSkillsMenu.editorDraft(for: skill, duplicate: duplicate,
                                                         custom: appState.config.customMeetingTemplates)
        } catch { coordinator.errorMessage = error.localizedDescription }
    }

    private func importSkill() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [UTType(filenameExtension: "md") ?? .plainText]
        panel.allowsMultipleSelection = false
        panel.prompt = "Review skill"
        panel.begin { result in
            guard result == .OK, let url = panel.url else { return }
            do { skillEditor = try SkillEditorDraft(importing: url) }
            catch { coordinator.errorMessage = error.localizedDescription }
        }
    }

    private func chooseSkill(_ skill: TranscriberHistoryTask, query: TranscriberSkillQuery) {
        guard skillQuery == query, slashMatches(query).contains(skill) else { return }
        // Like @ attachments, the edit goes through the native text sync/undo path.
        // Picking a skill never sends a chat turn or invokes a provider.
        tagSkill(skill, draft: query.removing(from: coordinator.composerDraft))
    }

    private func tagSkill(_ skill: TranscriberHistoryTask, draft: String) {
        let prompt = TranscriberSkillInvocation(draft: draft, catalog: catalog)?.prompt ?? draft
        let text = "$" + skill.id + " " + prompt
        coordinator.composerDraft = text
        composerSelection = NSRange(location: (text as NSString).length, length: 0)
        dismissedSkill = nil
        focusComposer()
    }

    /// The "@" list: the same panel as the "/" list, with the saved meetings as its rows.
    private func mentionSuggestions(_ mention: MeetingChatMentionQuery) -> some View {
        let matches = mentionMatches
        let attached = Set(attachedMeetingIDs ?? [])
        let highlight = TranscriberSearchHighlightLogic.terms(in: mention.query)
        let actions = matches.map { meeting in
            TranscriberAction(id: "mention:\(meeting.id)", title: meeting.title, symbol: "waveform",
                         badges: attached.contains(meeting.id)
                             ? [TranscriberActionBadge(text: ChatMentionCopy.attached, symbol: "checkmark")] : [],
                         subtitle: meeting.startDate.formatted(.dateTime.month(.abbreviated).day().year()),
                         highlightTerms: highlight) {
                attachMeeting(meeting, mention: mention)
            }
        }
        let footer = AnyView(
            HStack(spacing: TranscriberTheme.spacing8) {
                suggestionReturnHint(ChatMentionCopy.attach)
                Spacer(minLength: TranscriberTheme.spacing8)
                if attachedMeetingIDs == nil {
                    ViewThatFits(in: .horizontal) {
                        Text(ChatMentionCopy.narrows).fixedSize()
                        Text(ChatMentionCopy.narrowsShort).fixedSize()
                    }
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .help(ChatMentionCopy.narrows)
                    .accessibilityLabel(ChatMentionCopy.narrows)
                }
            }
            .padding(.leading, TranscriberTheme.spacing12)
            .padding(.trailing, TranscriberTheme.spacing8)
        )
        return TranscriberActionPanel(
            sections: actions.isEmpty ? [] : [TranscriberActionSection(id: "mention", actions: actions)],
            selectedID: matches.indices.contains(mentionIndex) ? "mention:\(matches[mentionIndex].id)" : nil,
            query: .constant(""),
            placeholder: "",
            footer: nil,
            footerActions: footer,
            showsRowReturnHint: false,
            width: ChatPopoverMetrics.live.slashListWidth(room: slashRoom, offered: slashOfferedWidth),
            header: suggestionHeader(icon: .at, title: ChatMentionCopy.title, keep: ChatMentionCopy.keep(mention.query)),
            emptyMessage: ChatMentionCopy.noMatch(mention.query),
            showsFilterField: false,
            maximumHeight: suggestionMaximumHeight,
            onRun: { action in action.perform() }
        )
        .accessibilityElement(children: .contain)
        .accessibilityLabel(ChatMentionCopy.title)
        .accessibilityIdentifier(ChatPopoverIdentifiers.mentionSuggestions)
    }

    private func focusComposer() {
        hasRequestedComposerFocus = true
        composerFocused = true
        composerFocusRequest = UUID()
    }

    private func insertMentionTrigger() {
        let text = coordinator.composerDraft
        let ns = text as NSString
        let location = min(max(0, composerSelection.location), ns.length)
        let prefix = ns.substring(to: location)
        let trigger = prefix.isEmpty || prefix.last?.isWhitespace == true ? "@" : " @"
        coordinator.composerDraft = ns.replacingCharacters(in: NSRange(location: location, length: 0), with: trigger)
        composerSelection = NSRange(location: location + (trigger as NSString).length, length: 0)
        dismissedMention = nil; focusComposer()
    }

    private func attachMeeting(_ meeting: MeetingChatSourceChoice, mention: MeetingChatMentionQuery) {
        let original = coordinator.composerDraft
        let sessionID = coordinator.selectedSessionID
        Task {
            guard coordinator.selectedSessionID == sessionID else { return }
            guard await coordinator.addMeetingToScope(id: meeting.id) else { return }
            if coordinator.composerDraft == original {
                coordinator.composerDraft = mention.removing(from: original)
                composerSelection = NSRange(location: mention.range.location, length: 0)
            }
            dismissedMention = nil; focusComposer()
        }
    }

    private func handleComposerKey(_ key: MeetingChatComposerEditor.Key) -> Bool {
        if let query = skillQuery,
           MeetingChatComposerKeys.handlesSuggestionList(key, hasMatches: !slashMatches(query).isEmpty) {
            switch key {
            case .up: skillIndex = max(0, skillIndex - 1)
            case .down: skillIndex = min(max(0, slashMatches(query).count - 1), skillIndex + 1)
            case .escape: dismissedSkill = query
            case .choose, .send, .tab:
                if slashMatches(query).indices.contains(skillIndex) { chooseSkill(slashMatches(query)[skillIndex], query: query) }
            }
            return true
        }
        if let mention, MeetingChatComposerKeys.handlesSuggestionList(key, hasMatches: !mentionMatches.isEmpty) {
            switch key {
            case .up:
                mentionIndex = max(0, mentionIndex - 1); return true
            case .down:
                mentionIndex = min(max(0, mentionMatches.count - 1), mentionIndex + 1); return true
            case .escape:
                dismissedMention = mention; return true
            case .choose, .send, .tab:
                if mentionMatches.indices.contains(mentionIndex) { attachMeeting(mentionMatches[mentionIndex], mention: mention) }
                return true
            }
        }
        if key == .send { send(); return true }
        if key == .escape {
            if isFinding { closeFind(); return true }
            if showInspector { setInspector(false); return true }
            switch MeetingChatComposerKeys.escapeAction(isAnswering: coordinator.isBusy, closesPanel: onEscape != nil) {
            case .stopAnswer: coordinator.stop(); focusComposer(); return true
            case .closePanel: onEscape?(); return true
            case .none: return false
            }
        }
        // Return on its own types a new line.
        return false
    }

    private var modelContextWindow: Int? {
        let model = MeetingTextGenerationClient.model(requestConfig)
        return requestProvider.summaryModels(config: requestConfig).first { $0.id == model }?.contextWindowTokens
    }

    private func send() {
        if let query = skillQuery, !slashMatches(query).isEmpty {
            if slashMatches(query).indices.contains(skillIndex) { chooseSkill(slashMatches(query)[skillIndex], query: query) }
            return
        }
        // An open "@" list with a meeting to choose owns the send, as it owns Return.
        if let mention, !mentionMatches.isEmpty {
            if mentionMatches.indices.contains(mentionIndex) { attachMeeting(mentionMatches[mentionIndex], mention: mention) }
            return
        }
        guard !coordinator.isBusy, !coordinator.isUpdatingChat else { return }
        guard controller.canUseSummaryProvider(MeetingSummaryBackendOption.resolved(requestConfig.meetingSummaryBackend)) else {
            coordinator.errorMessage = ChatPopoverCopy.connectProvider; return
        }
        if let run = TranscriberSkillInvocation(draft: coordinator.composerDraft, catalog: catalog) {
            guard !run.skill.requiresQuery || !run.prompt.isEmpty else {
                coordinator.errorMessage = "Add a project or topic after the skill tag."
                focusComposer()
                return
            }
        } else if coordinator.composerDraft.trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix("$template-") {
            coordinator.errorMessage = "This template is no longer available. Choose another skill or remove its tag."
            return
        }
        let question = coordinator.composerDraft; let config = requestConfig; let draft = preparedIsDraft; let sessionID = coordinator.selectedSessionID
        Task {
            guard coordinator.selectedSessionID == sessionID else { return }
            await coordinator.send(question: question, config: config, isDraft: draft, contextWindowTokens: modelContextWindow)
            if coordinator.selectedSessionID == sessionID { scrollAnchor.wrappedValue = coordinator.turns.last?.id }
            else if let turnID = coordinator.activeTurnID, coordinator.turns.contains(where: { $0.id == turnID }) { scrollAnchor.wrappedValue = turnID }
        }
        preparedIsDraft = false
        if docked && surface == .panel { expanded = true }
    }

    @ViewBuilder private func turnView(_ turn: MeetingChatTurn, isNewest: Bool) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            let questionText = turn.skillTitle.map { title in
                ([title] + turn.question.split(maxSplits: 1, whereSeparator: { $0.isWhitespace }).dropFirst().map(String.init)).joined(separator: " ")
            } ?? turn.question
            HoverMessageActions(alignment: .trailing) {
                ChatMessageView(role: .user) {
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
                        if let files = turn.fileAttachments, !files.isEmpty {
                            filePreviews(files, editable: false, allowsPreview: turn.state != .sourceDeleted)
                        }
                        questionBody(questionText)
                    }
                }
            } actions: { focus in
                MeetingChatCopyButton(text: questionText)
                    .focused(focus, equals: .copy)
            }
            HoverMessageActions(alignment: .leading, isPinned: isNewest && !turn.state.isPending) {
                let isActiveTurn = turn.id == coordinator.activeTurnID
                let isActivityTurn = turn.id == coordinator.activityTurnID
                let pending = turn.state.isPending
                let phase = ChatPopoverMetrics.pendingPhase(isActiveTurn ? coordinator.phase : "",
                                                             turnIsFinding: turn.state == .finding)
                ChatMessageView(role: .assistant) {
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
                        if pending {
                            VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
                                // Streaming reasoning already provides its own thinking indicator.
                                if !(isActiveTurn && coordinator.reasoningIsStreaming && !visibleReasoningSummaries.isEmpty) {
                                    if ChatPopoverStreaming.usesWaitingPhrases(phase: phase) {
                                        MeetingChatWaitingLabel(phase: phase)
                                            .font(TranscriberTheme.font(.callout)).foregroundStyle(TranscriberTheme.textSecondary)
                                    } else {
                                        Text(phase)
                                            .font(TranscriberTheme.font(.callout))
                                            .foregroundStyle(TranscriberTheme.textSecondary)
                                    }
                                }
                                if isActiveTurn && !coordinator.activities.isEmpty {
                                    TranscriberDisclosure(title: "\(coordinator.activities.count) research steps", icon: .magnifyingGlass) {
                                        activityRows
                                    }
                                }
                            }.padding(.vertical, TranscriberTheme.spacing4).frame(maxWidth: .infinity, alignment: .leading)
                        }
                        if isActivityTurn {
                            if !pending && !coordinator.activities.isEmpty {
                                TranscriberDisclosure(title: "Research · \(coordinator.activities.count) steps", icon: .magnifyingGlass) {
                                    activityRows
                                }
                            }
                            if !visibleReasoningSummaries.isEmpty {
                                TranscriberReasoning(summary: visibleReasoningSummaries.joined(separator: "\n\n"),
                                            state: coordinator.reasoningIsStreaming ? .streaming : .completed)
                            }
                        }
                        if let answer = turn.originalAnswer {
                            MeetingChatAnswerView(answer: answer, citations: turn.citations, highlightTerms: findTerms)
                                .chatStreamingFade(isStreaming: pending && isActiveTurn)
                                .environment(\.openURL, OpenURLAction { url in
                                    let key = String(url.path.dropFirst())
                                    guard MeetingChatView.isCitation(url), let source = turn.citations.first(where: { $0.sourceKey == key }) else { return .discarded }
                                    ProductAnalytics.event(.chat, .result_action, fields: [.action: .citation_open])
                                    citation = source; return .handled
                                })
                            if !turn.citations.isEmpty {
                                MeetingChatSourcesView(citations: turn.citations, databaseURL: coordinator.store.databaseURL) {
                                    ProductAnalytics.event(.chat, .result_action, fields: [.action: .citation_open])
                                    citation = $0
                                }
                            }
                            if let documents = turn.documentCoverage, !documents.isEmpty {
                                ForEach(documents, id: \.fileID) { document in
                                    let name = turn.fileAttachments?.first { $0.id == document.fileID }?.name ?? "PDF"
                                    Text("\(name): all \(document.totalPages) pages inspected."
                                         + (document.wasCondensed ? " Answer uses condensed notes." : "")
                                         + (document.pagesWithoutText > 0 ? " \(document.pagesWithoutText) pages had no recoverable text." : ""))
                                        .font(TranscriberTheme.font(.caption)).foregroundStyle(TranscriberTheme.textSecondary)
                                        .textSelection(.enabled)
                                }
                            }
                        } else if turn.state == .sourceDeleted {
                            Label { Text(turn.error ?? "Answer removed because a source meeting was deleted") } icon: { TranscriberIcon(.fileText, size: TranscriberTheme.glyphMedium) }
                                .font(TranscriberTheme.font(.callout)).foregroundStyle(TranscriberTheme.textSecondary)
                        } else if !pending {
                            Label { Text(turn.error ?? (turn.state == .stopped ? "Request stopped" : "Request interrupted")) } icon: { TranscriberIcon(.warningCircle, size: TranscriberTheme.glyphMedium) }
                                .font(TranscriberTheme.font(.callout)).foregroundStyle(TranscriberTheme.textSecondary)
                            Button {
                                let config = requestConfig; Task { await coordinator.retry(turnID: turn.id, config: config, contextWindowTokens: modelContextWindow) }
                            } label: { TranscriberButtonLabel(ChatPopoverCopy.tryAgain) }
                                .buttonStyle(.transcriber(.secondary, size: .regular))
                                .fixedSize()
                                .disabled(coordinator.isBusy || coordinator.isUpdatingChat)
                        }
                    }
                }
            } actions: { focus in
                if turn.originalAnswer != nil { answerActions(turn, focus: focus) }
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    /// What the person typed first and, apart and quieter, the meeting's words it is about.
    @ViewBuilder
    private func questionBody(_ text: String) -> some View {
        if let asked = MeetingChatQuotedQuestion(sent: text) {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                questionLabel(asked.typed)
                ChatQuotedWords(moment: asked.moment, words: asked.words, terms: findTerms)
            }
        } else {
            questionLabel(text)
        }
    }

    @ViewBuilder
    private func questionLabel(_ text: String) -> some View {
        if !findTerms.isEmpty {
            TranscriberSearchHighlight(text, terms: findTerms, font: TranscriberTheme.body())
                .lineSpacing(rem(Self.questionLineSpacing)).textSelection(.enabled)
        } else {
            Text(text).font(TranscriberTheme.body()).lineSpacing(rem(Self.questionLineSpacing)).textSelection(.enabled)
        }
    }

    private var visibleReasoningSummaries: [String] {
        coordinator.reasoningSummaries.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    private var activityRows: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            ForEach(coordinator.activities) { activity in
                TranscriberTool(title: activity.title, state: toolState(activity.state),
                       input: activity.detail.isEmpty ? nil : activity.detail,
                       output: activity.output, error: activity.error)
            }
        }
    }

    private func toolState(_ state: MeetingChatActivity.State) -> TranscriberToolState {
        switch state {
        case .running: .running
        case .completed: .completed
        case .failed: .failed
        case .cancelled: .cancelled
        }
    }

    @ViewBuilder private func answerActions(_ turn: MeetingChatTurn, focus: FocusState<ChatMessageActionFocus?>.Binding) -> some View {
        if let session = coordinator.sessions.first(where: { $0.id == turn.sessionID }) {
            HStack(spacing: TranscriberTheme.spacing4) {
                MeetingChatCopyButton(text: MeetingChatExporter.clipboardText(turn: turn))
                    .focused(focus, equals: .copy)
                TranscriberMenuTrigger(itemID: "chat.answer.export", title: "Export answer",
                                  sections: answerExportSections(turn: turn, session: session),
                                  keepsSectionTitles: true,
                                  width: ChatPopoverMetrics.answerExportPanelWidth,
                                  help: "Export", variant: .list, face: .bare) {
                    ChatMessageActionLabel(title: "Export", icon: .downloadSimple)
                }
                .focused(focus, equals: .export)
                .fixedSize()
                if turn.editableDraft != nil { TranscriberIcon(.check, size: TranscriberTheme.glyphMedium).foregroundStyle(TranscriberTheme.textSecondary).help("Edited draft saved").accessibilityLabel("Edited draft saved") }
            }
            // The first glyph stands on the answer's left line and its hover plate reaches past it.
            .padding(.leading, -TranscriberTheme.spacing8)
        }
    }
    /// The answer export menu: Copy edited draft apart first when an edited draft exists, then
    /// the answer and the edited draft, each as PDF and as Markdown.
    private func answerExportSections(turn: MeetingChatTurn, session: MeetingChatSession) -> [TranscriberActionSection] {
        var sections: [TranscriberActionSection] = []
        if turn.editableDraft != nil {
            sections.append(TranscriberActionSection(id: "chat-draft-copy", actions: [
                TranscriberAction(id: "chat-copy-edited-draft", title: "Copy edited draft", symbol: "doc.on.doc") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(MeetingChatExporter.clipboardText(turn: turn, useEditedDraft: true), forType: .string)
                },
            ]))
        }
        let exportRows = MeetingChatExporter.exportChoices(hasEditedDraft: turn.editableDraft != nil).map { choice in
            TranscriberAction(id: choice.id, title: choice.title,
                         symbol: choice.format == .pdf ? "doc.richtext" : "doc.text") {
                MeetingChatExporter.export(turn: turn, session: session, useEditedDraft: choice.useEditedDraft,
                                           format: choice.format, databaseURL: coordinator.store.databaseURL)
            }
        }
        sections.append(TranscriberActionSection(id: "chat-export", actions: exportRows))
        return sections
    }

    private func prepare(_ action: MeetingChatQuickAction, name: String?) async {
        let prompt = action.prepare(scope: coordinator.scope, now: Date(), calendar: .current, userDisplayName: name)
        if prompt.needsParticipantName { participantName = ""; participantPrompt = true; return }
        guard await coordinator.applyPreparedPrompt(prompt) else { return }
        // The editor keeps the caret it had in the empty field, so it is moved past the new words.
        composerSelection = NSRange(location: (coordinator.composerDraft as NSString).length, length: 0)
        preparedIsDraft = prompt.isDraft; focusComposer()
    }

}

// MARK: - 2b. MENTION COPY
/// The words of the "@" list, in the shape of the "/" list's.
enum ChatMentionCopy {
    static let title = "Attach a meeting"
    static let attach = "Attach"
    static let attached = "Attached"
    static func keep(_ query: String) -> String { "Keep @\(query)" }
    static let narrows = "Narrows this chat to attached meetings and clears date filters"
    static let narrowsShort = "Narrows this chat to attached meetings"
    static func noMatch(_ query: String) -> String {
        query.isEmpty ? "No saved meetings" : "No saved meetings match “\(query)”"
    }
}

// MARK: - 3. MEETING CHAT MENTION QUERY
/// Caret-aware UTF-16 ranges match NSTextView, including titles after emoji.
struct MeetingChatMentionQuery: Equatable {
    let range: NSRange
    let query: String

    static func find(in text: String, selection: NSRange) -> Self? {
        let ns = text as NSString
        guard selection.length == 0, selection.location >= 0, selection.location <= ns.length else { return nil }
        let prefix = ns.substring(to: selection.location)
        guard let at = prefix.lastIndex(of: "@"), at == prefix.startIndex || prefix[prefix.index(before: at)].isWhitespace else { return nil }
        let query = String(prefix[prefix.index(after: at)...])
        guard query.count <= 80, !query.contains(where: \.isNewline) else { return nil }
        return .init(range: NSRange(at..<prefix.endIndex, in: prefix), query: query)
    }

    func removing(from text: String) -> String {
        let ns = text as NSString
        guard range.location >= 0, range.length >= 0, range.location <= ns.length,
              range.length <= ns.length - range.location,
              ns.substring(with: range) == "@" + query else { return text }
        return ns.replacingCharacters(in: range, with: "")
    }
}

// MARK: - 4. MEETING CHAT COMPOSER EDITOR
/// AppKit supplies reliable caret/IME handling on the app's macOS 14 deployment target.
private struct MeetingChatComposerEditor: NSViewRepresentable {
    typealias Key = MeetingChatComposerKeys.Key
    var catalog: [TranscriberHistoryTask]
    @Binding var text: String
    @Binding var selection: NSRange
    // Read when the parent builds this value so a zoom change reaches updateNSView.
    var zoom: CGFloat = TranscriberTheme.zoom.factor
    var focusRequest: UUID?
    var undoIdentity: UUID
    let onFocus: (Bool) -> Void
    let onKey: (Key) -> Bool

    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSScrollView()
        let editor = Editor()
        editor.identifier = NSUserInterfaceItemIdentifier("meeting-chat-editor")
        editor.delegate = context.coordinator
        context.coordinator.editor = editor
        editor.catalog = catalog
        editor.onKey = onKey
        editor.onFocus = onFocus
        editor.zoom = zoom
        context.coordinator.appliedZoom = zoom
        editor.isRichText = false
        editor.allowsUndo = true
        editor.insertionPointColor = TranscriberTheme.nsHex(TranscriberTheme.textPrimaryHex)
        editor.minSize = NSSize(width: 0, height: 34 * zoom)
        editor.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        editor.isAutomaticQuoteSubstitutionEnabled = false
        editor.isAutomaticDashSubstitutionEnabled = false
        editor.font = AppFonts.font(size: TranscriberTheme.textSize(14, factor: zoom))
        editor.textColor = .labelColor
        editor.drawsBackground = false
        editor.textContainerInset = NSSize(width: 0, height: ChatPopoverMetrics(scale: zoom).composerTextInset)
        editor.textContainer?.lineFragmentPadding = ChatPopoverMetrics.editorLineFragmentPadding
        editor.isVerticallyResizable = true
        editor.isHorizontallyResizable = false
        editor.autoresizingMask = [.width]
        editor.textContainer?.widthTracksTextView = true
        editor.textContainer?.containerSize = NSSize(width: 0, height: CGFloat.greatestFiniteMagnitude)
        editor.setAccessibilityLabel("Question about saved meetings. Type @ to attach a meeting or / to choose a skill.")
        editor.string = SkillTagPresentation.displayText(text, catalog: catalog)
        editor.styleSkillTag(in: text, accent: NSColor(TranscriberTheme.accentText))
        scroll.documentView = editor
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        return scroll
    }
    func sizeThatFits(_ proposal: ProposedViewSize, nsView: NSScrollView, context: Context) -> CGSize? {
        let width = max(100 * zoom, proposal.width ?? 400 * zoom)
        return CGSize(width: width, height: MeetingChatComposerLayout.height(for: text, width: width, catalog: catalog, zoom: zoom))
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        guard let editor = scroll.documentView as? Editor else { return }
        context.coordinator.parent = self
        context.coordinator.isUpdating = true
        defer { context.coordinator.isUpdating = false }
        editor.catalog = catalog
        editor.onKey = onKey
        editor.onFocus = onFocus
        guard !editor.hasMarkedText() else { return }
        // A zoom change restyles the existing text in place; the draft, selection and undo stack stay.
        if context.coordinator.appliedZoom != zoom {
            editor.applyZoom(zoom)
            context.coordinator.appliedZoom = zoom
        }
        MeetingChatComposerTextSync.apply(SkillTagPresentation.displayText(text, catalog: catalog), to: editor, resetUndo: context.coordinator.undoIdentity != undoIdentity, zoom: zoom)
        editor.styleSkillTag(in: text, accent: NSColor(TranscriberTheme.accentText))
        context.coordinator.undoIdentity = undoIdentity
        let length = (text as NSString).length
        let safe = NSRange(location: min(selection.location, length), length: min(selection.length, max(0, length - selection.location)))
        let visible = SkillTagPresentation(draft: text, catalog: catalog)?.displayRange(for: safe) ?? safe
        if editor.selectedRange() != visible { editor.setSelectedRange(visible) }
        // A nil request means no automatic focus, not a request to resign focus.
        // Pointer focus must survive the idle-to-editing layout change.
        if let focusRequest, context.coordinator.lastFocusRequest != focusRequest {
            context.coordinator.lastFocusRequest = focusRequest
            editor.requestComposerFocus()
        }
    }
    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: MeetingChatComposerEditor
        var isUpdating = false
        var lastFocusRequest: UUID?
        var appliedZoom: CGFloat = 1
        var undoIdentity: UUID
        weak var editor: NSTextView?
        init(_ parent: MeetingChatComposerEditor) {
            self.parent = parent
            lastFocusRequest = nil
            undoIdentity = parent.undoIdentity
            super.init()
            for name in [Notification.Name.NSUndoManagerDidUndoChange, Notification.Name.NSUndoManagerDidRedoChange] {
                NotificationCenter.default.addObserver(self, selector: #selector(undoManagerDidChange(_:)), name: name, object: nil)
            }
        }
        deinit { NotificationCenter.default.removeObserver(self) }

        @objc private func undoManagerDidChange(_ notification: Notification) {
            guard !isUpdating, let editor,
                  let manager = notification.object as? UndoManager,
                  manager === editor.undoManager else { return }
            // Native undo can update storage without the ordinary typing delegate callback.
            // Scope the notification to this editor's manager and avoid duplicate publications.
            publishEdit(editor)
        }

        func textDidChange(_ notification: Notification) {
            guard !isUpdating, let editor = notification.object as? NSTextView else { return }
            publishEdit(editor)
        }
        private func publishEdit(_ editor: NSTextView) {
            let draft = SkillTagPresentation.draft(from: editor.attributedString(), catalog: parent.catalog)
            if parent.text != draft { parent.text = draft }
            parent.selection = draft == editor.string ? editor.selectedRange() :
                (SkillTagPresentation(draft: draft, catalog: parent.catalog)?.draftRange(for: editor.selectedRange()) ?? editor.selectedRange())
        }
        func textViewDidChangeSelection(_ notification: Notification) {
            guard !isUpdating, let editor = notification.object as? NSTextView else { return }
            let draft = SkillTagPresentation.draft(from: editor.attributedString(), catalog: parent.catalog)
            parent.selection = draft == editor.string ? editor.selectedRange() :
                (SkillTagPresentation(draft: draft, catalog: parent.catalog)?.draftRange(for: editor.selectedRange()) ?? editor.selectedRange())
        }
    }
    final class Editor: NSTextView {
        var catalog: [TranscriberHistoryTask] = [] {
            didSet { if oldValue != catalog { styledAccent = nil } }
        }
        var zoom: CGFloat = 1
        private var styledDraft = ""
        private var styledAccent: NSColor?
        private var styledZoom: CGFloat?
        private var hadSkillTag = false

        /// Rescales the composer's metrics and every font run without touching the text or the undo stack.
        func applyZoom(_ zoom: CGFloat) {
            self.zoom = zoom
            minSize = NSSize(width: 0, height: 34 * zoom)
            textContainerInset = NSSize(width: 0, height: ChatPopoverMetrics(scale: zoom).composerTextInset)
            let font = AppFonts.font(size: TranscriberTheme.textSize(14, factor: zoom))
            if let storage = textStorage, storage.length > 0 {
                storage.beginEditing()
                storage.addAttribute(.font, value: font, range: NSRange(location: 0, length: storage.length))
                storage.endEditing()
            }
            typingAttributes[.font] = font
            // The plain font pass above cleared any bold skill tag; force the next styling pass to restore it.
            styledZoom = nil
        }

        func styleSkillTag(in draft: String, accent: NSColor) {
            guard !hasMarkedText(), let storage = textStorage,
                  styledDraft != draft || styledAccent != accent || styledZoom != zoom else { return }
            styledDraft = draft
            styledAccent = accent
            styledZoom = zoom
            let tag = SkillTagPresentation(draft: draft, catalog: catalog)
            guard tag != nil || hadSkillTag else { return }
            hadSkillTag = tag != nil
            let body: [NSAttributedString.Key: Any] = [.font: AppFonts.regular(TranscriberTheme.textSize(14, factor: zoom)), .foregroundColor: TranscriberTheme.systemLabelNSColor]
            storage.beginEditing()
            storage.addAttributes(body, range: NSRange(location: 0, length: storage.length))
            let fullRange = NSRange(location: 0, length: storage.length)
            storage.removeAttribute(SkillTagPresentation.attribute, range: fullRange)
            storage.removeAttribute(.underlineStyle, range: fullRange)
            if let tag {
                storage.addAttributes([.font: AppFonts.bold(TranscriberTheme.textSize(14, factor: zoom)), .foregroundColor: accent,
                    .underlineStyle: NSUnderlineStyle.single.rawValue, SkillTagPresentation.attribute: tag.skill.id],
                    range: tag.visibleRange)
            }
            storage.endEditing()
            typingAttributes.merge(body) { _, new in new }
            typingAttributes.removeValue(forKey: SkillTagPresentation.attribute)
            typingAttributes.removeValue(forKey: .underlineStyle)
        }

        override func writeSelection(to pasteboard: NSPasteboard, type: NSPasteboard.PasteboardType) -> Bool {
            let draft = SkillTagPresentation.draft(from: attributedString(), catalog: catalog)
            if type == .string, draft != string, let tag = SkillTagPresentation(draft: draft, catalog: catalog),
               NSIntersectionRange(selectedRange(), tag.visibleRange) == tag.visibleRange {
                let selected = (draft as NSString).substring(with: tag.draftRange(for: selectedRange()))
                return pasteboard.setString(selected, forType: type)
            }
            return super.writeSelection(to: pasteboard, type: type)
        }

        private var pendingFocus = false
        func requestComposerFocus() {
            pendingFocus = true
            applyPendingFocus()
        }
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            applyPendingFocus()
        }
        private func applyPendingFocus() {
            guard pendingFocus, let window else { return }
            if window.makeFirstResponder(self) { pendingFocus = false }
        }
        var onKey: ((Key) -> Bool)?
        var onFocus: ((Bool) -> Void)?
        override func becomeFirstResponder() -> Bool {
            let result = super.becomeFirstResponder()
            if result { DispatchQueue.main.async { [weak self] in self?.onFocus?(true) } }
            return result
        }
        override func resignFirstResponder() -> Bool {
            let result = super.resignFirstResponder()
            if result { DispatchQueue.main.async { [weak self] in self?.onFocus?(false) } }
            return result
        }
        override func keyDown(with event: NSEvent) {
            guard !hasMarkedText() else { super.keyDown(with: event); return }
            if let key = MeetingChatComposerKeys.key(keyCode: event.keyCode, flags: event.modifierFlags), onKey?(key) == true { return }
            super.keyDown(with: event)
        }
    }
}


// MARK: - 4b. MEETING CHAT COMPOSER KEYS
/// The shortcuts the chat composer shows on its own controls.
enum MeetingChatShortcuts {
    /// Send. Return on its own types a new line.
    static let send = TranscriberShortcut(key: .returnKey, .command)
    /// Stop the answer that is streaming. Command-period belongs to Stop Recording.
    static let stop = TranscriberShortcut.escape
}

/// The keys the composer answers itself, read from one key press. Command-Return sends. Return
/// picks the highlighted skill or meeting while a suggestion list is open and otherwise types a
/// new line, as does Shift-Return; any other key with Command, Option or Control stays with the
/// text view and the menu bar.
enum MeetingChatComposerKeys {
    enum Key { case up, down, escape, choose, send, tab }

    /// Whether the open "/" or "@" list takes a key. Escape always closes the list first, even when it
    /// only says nothing matches, so it never reaches the panel or a running answer behind it.
    /// Every other key stays with the editor until a row matches.
    static func handlesSuggestionList(_ key: Key, hasMatches: Bool) -> Bool {
        key == .escape || hasMatches
    }

    static func key(keyCode: UInt16, flags: NSEvent.ModifierFlags) -> Key? {
        let modifiers = TranscriberShortcut.modifiers(from: flags)
        switch keyCode {
        case 36, 76:
            if modifiers == MeetingChatShortcuts.send.modifiers { return .send }
            return modifiers.isEmpty ? .choose : nil
        default:
            guard modifiers.intersection([.command, .option, .control]).isEmpty else { return nil }
            switch keyCode {
            case 126: return .up
            case 125: return .down
            case 53: return .escape
            case 48: return .tab
            default: return nil
            }
        }
    }

    enum EscapeAction: Equatable { case stopAnswer, closePanel, none }

    /// Whether a page key stops the answer: Escape, while one streams. The page's monitor asks
    /// this for keys outside the composer, which answers Escape itself.
    static func pageStopsAnswer(_ command: TranscriberListCommand, isAnswering: Bool) -> Bool {
        isAnswering && command == .escape
    }

    /// Escape stops an answer while it streams; otherwise it closes the floating panel, and on
    /// the page it does nothing.
    static func escapeAction(isAnswering: Bool, closesPanel: Bool) -> EscapeAction {
        if isAnswering { return .stopAnswer }
        return closesPanel ? .closePanel : .none
    }
}

// MARK: - 5. HOVER MESSAGE ACTIONS
/// The focusable controls of one message's action strip, so the strip can reveal itself when
/// any of them holds the keyboard, which a container of their own never does.
private enum ChatMessageActionFocus: Hashable { case copy, export }

/// Keep the action strip in layout so moving onto Copy never moves the message away.
private struct HoverMessageActions<Message: View, Actions: View>: View {
    let alignment: HorizontalAlignment
    /// True under the newest answer, whose actions show without a pointer.
    var isPinned = false
    @ViewBuilder let message: () -> Message
    @ViewBuilder let actions: (FocusState<ChatMessageActionFocus?>.Binding) -> Actions
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.accessibilityShowButtonShapes) private var showButtonShapes
    @State private var hovering = false
    @FocusState private var focusedAction: ChatMessageActionFocus?
    var body: some View {
        VStack(alignment: alignment, spacing: TranscriberTheme.spacing4) {
            message()
            actions($focusedAction)
                .focusSection()
                .opacity(isPinned || hovering || focusedAction != nil || voiceOver || showButtonShapes ? 1 : 0)
        }
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
    }
}

// MARK: - 5b. MESSAGE ACTION LABEL
/// One action under a message: a glyph and a word in the quiet ink, 24 points high.
private struct ChatMessageActionLabel: View {
    let title: String
    let icon: TranscriberPhosphorName
    /// The longest word the label ever shows, so a changed word moves nothing beside it.
    var widest: String? = nil

    var body: some View {
        HStack(spacing: TranscriberTheme.spacing6) {
            TranscriberIcon(icon, size: TranscriberTheme.glyphMedium)
                .id(icon)
                .transition(.opacity.combined(with: .scale(scale: 0.8)))
                .accessibilityHidden(true)
            ZStack(alignment: .leading) {
                if let widest { Text(widest).hidden().accessibilityHidden(true) }
                Text(title)
            }
            .lineLimit(1)
        }
        .font(TranscriberTheme.captionMedium())
        .foregroundStyle(TranscriberTheme.textSecondary)
        .padding(.horizontal, TranscriberTheme.spacing8)
        .frame(minHeight: rem(TranscriberListMetrics.caretHitSize))
    }
}

// MARK: - 5c. QUOTED WORDS
/// The words a sent question is about: behind a thin line, quieter than the question, four lines
/// until the person asks for all of them. Find in chat opens them, so no marked word hides.
private struct ChatQuotedWords: View {
    let moment: String?
    let words: String
    let terms: [String]
    @State private var showsAll = false
    @State private var shownHeight: CGFloat = 0
    @State private var fullHeight: CGFloat = 0

    private static let restingLines = 4
    private var isOpen: Bool { showsAll || !terms.isEmpty }

    private var text: some View {
        TranscriberSearchHighlight(words, terms: terms, font: TranscriberTheme.callout())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
            if let moment {
                Text(moment)
                    .font(TranscriberTheme.metadata())
                    .monospacedDigit()
            }
            text
                .lineLimit(isOpen ? nil : Self.restingLines)
                .textSelection(.enabled)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { shownHeight = $0 }
                .background(alignment: .top) {
                    text
                        .fixedSize(horizontal: false, vertical: true)
                        .hidden()
                        .accessibilityHidden(true)
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { fullHeight = $0 }
                }
            if terms.isEmpty, showsAll || fullHeight > shownHeight + 1 {
                TranscriberTextButton(showsAll ? "Show less" : "Show all") { showsAll.toggle() }
                    .padding(.leading, -TranscriberTheme.spacing8)
            }
        }
        .foregroundStyle(TranscriberTheme.textSecondary)
        .padding(.leading, TranscriberTheme.spacing10)
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(TranscriberTheme.borderStrong)
                .frame(width: TranscriberTheme.spacing2)
                .accessibilityHidden(true)
        }
    }
}

// MARK: - 5d. ATTACHED MEETING STRIP
/// The attached meetings in one line that scrolls sideways. While chips follow past its end it
/// fades out under a caret, as the tab strip does, so a cut chip reads as more to come.
private struct MeetingChatChipStrip<Chips: View>: View {
    let surface: Color
    @ViewBuilder let chips: () -> Chips
    @State private var chipsEnd: CGFloat = 0
    @State private var viewportWidth: CGFloat = 0

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            chips()
                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .scrollView(axis: .horizontal)).maxX } action: { chipsEnd = $0 }
                // Room past the last chip, so it scrolls clear of the fade.
                .padding(.trailing, rem(TranscriberTabStripLogic.fadeLength))
        }
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { viewportWidth = $0 }
        .overlay(alignment: .trailing) {
            if TranscriberTabStripLogic.showsTrailing(contentMaxX: chipsEnd, viewportWidth: viewportWidth) {
                LinearGradient(colors: [surface, Color.clear], startPoint: .trailing, endPoint: .leading)
                    .frame(width: rem(TranscriberTabStripLogic.fadeLength))
                    .overlay(alignment: .trailing) {
                        TranscriberIcon(.caretRight, size: TranscriberTheme.glyphSmall)
                            .foregroundStyle(TranscriberTheme.textTertiary)
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }
}

// MARK: - 5e. CONVERSATION FADE
/// The foot of a conversation that goes on below what shows: a fade and the line "More below", so a
/// cut line reads as more to come. It lies over the messages and moves none of them, and the wheel
/// reaches the list under it.
struct MeetingChatConversationFade: View {
    let surface: Color

    /// Whether words still lie below the visible edge.
    static func continues(contentMaxY: CGFloat, viewportHeight: CGFloat) -> Bool {
        viewportHeight > 0 && contentMaxY > viewportHeight + 0.5
    }

    var body: some View {
        VStack(spacing: 0) {
            LinearGradient(colors: [surface.opacity(0), surface], startPoint: .top, endPoint: .bottom)
                .frame(height: rem(TranscriberTabStripLogic.fadeLength))
            TranscriberActionPanelMore()
                .background(surface)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - 6. MEETING CHAT COPY BUTTON
private struct MeetingChatCopyButton: View {
    let text: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var copyID: UUID?

    /// How long the button reads Copied.
    private static let confirmation: Duration = .seconds(2)

    var body: some View {
        Button {
            NSPasteboard.general.clearContents()
            if NSPasteboard.general.setString(text, forType: .string) {
                ProductAnalytics.event(.chat, .result_action, fields: [.action: .copy])
                copyID = UUID()
            }
        } label: {
            ChatMessageActionLabel(title: copyID == nil ? "Copy" : "Copied", icon: copyID == nil ? .copy : .check,
                                   widest: "Copied")
        }
        .buttonStyle(.transcriber(.quiet, compresses: false))
        .animation(reduceMotion ? nil : TranscriberMotion.reveal, value: copyID == nil)
        .help(copyID == nil ? "Copy message" : "Message copied")
        .task(id: copyID) {
            guard copyID != nil else { return }
            do { try await Task.sleep(for: Self.confirmation) } catch { return }
            copyID = nil
        }
    }
}

// MARK: - 7. MEETING CHAT WAITING LABEL
/// Vary only a genuine provider-wait phase; retrieval/tool events retain their real labels.
private struct MeetingChatWaitingLabel: View {
    let phase: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var startedAt = Date()
    @State private var phrases = MeetingChatWaitingStatus.shufflesPhrases
        ? MeetingChatWaitingStatus.phrases.shuffled() : MeetingChatWaitingStatus.phrases
    var body: some View {
        if reduceMotion {
            Text(MeetingChatWaitingStatus.label(phase: phase, elapsed: 0, phrases: phrases))
        } else {
            SwiftUI.TimelineView(.periodic(from: startedAt, by: MeetingChatWaitingStatus.phraseSeconds)) { timeline in
                TranscriberShimmer(MeetingChatWaitingStatus.label(phase: phase, elapsed: timeline.date.timeIntervalSince(startedAt), phrases: phrases))
            }.onChange(of: phase) { _, _ in startedAt = Date() }
        }
    }
}

// MARK: - 8. MEETING CHAT WAITING STATUS
enum MeetingChatWaitingStatus {
    /// How long each waiting phrase stays before the next one.
    static let phraseSeconds: TimeInterval = 5
    static let phrases = ["Thinking", "Working through your question", "Preparing your answer", "Putting the answer together"]
    /// A picture run keeps the written order, so the same picture shows the same phrase each time.
    @MainActor static var shufflesPhrases = true
    static func label(phase: String, elapsed: TimeInterval, phrases: [String] = MeetingChatWaitingStatus.phrases) -> String {
        guard ["Contacting meeting AI", "Writing answer", "Preparing answer"].contains(phase), !phrases.isEmpty else { return phase }
        return phrases[Int(max(0, elapsed) / phraseSeconds) % phrases.count] + "…"
    }
}


// MARK: - 9. MEETING CHAT COMPOSER LAYOUT
/// Measure the native font at the available width and cap long drafts for scrolling.
enum MeetingChatComposerLayout {
    static func height(for text: String, width: CGFloat, catalog: [TranscriberHistoryTask] = TranscriberHistoryTask.allCases, zoom: CGFloat = 1) -> CGFloat {
        let content = NSMutableAttributedString(string: SkillTagPresentation.displayText(text, catalog: catalog) + "\u{200B}", attributes: [.font: AppFonts.regular(TranscriberTheme.textSize(14, factor: zoom))])
        if let range = SkillTagPresentation(draft: text, catalog: catalog)?.visibleRange {
            content.addAttribute(.font, value: AppFonts.bold(TranscriberTheme.textSize(14, factor: zoom)), range: range)
        }
        // The 10 is twice NSTextContainer's default line fragment padding, which does not zoom.
        let measured = content.boundingRect(with: NSSize(width: max(80 * zoom, width - 10), height: CGFloat.greatestFiniteMagnitude),
                          options: [.usesLineFragmentOrigin, .usesFontLeading])
        return min(144 * zoom, max(34 * zoom, ceil(measured.height) + 16 * zoom))
    }
}


// MARK: - 10. MEETING CHAT COMPOSER TEXT SYNC
/// Synchronize host-originated edits through NSTextView's undo registration.
/// A different draft identity (chat switch or accepted send) is a hard boundary,
/// including when the two drafts happen to contain identical text.
@MainActor
enum MeetingChatComposerTextSync {
    static func apply(_ text: String, to editor: NSTextView, resetUndo: Bool, zoom: CGFloat = 1) {
        guard resetUndo || editor.string != text else { return }
        // Direct text-storage replacements do not inherit NSTextView's typing attributes
        // when the composer is empty. Supply them explicitly for presets and restored drafts.
        var attributes = editor.typingAttributes
        attributes[.font] = AppFonts.font(size: TranscriberTheme.textSize(14, factor: zoom))
        attributes[.foregroundColor] = TranscriberTheme.systemLabelNSColor
        editor.typingAttributes = attributes
        if resetUndo {
            editor.breakUndoCoalescing()
            editor.undoManager?.removeAllActions()
            if editor.string != text {
                editor.textStorage?.setAttributedString(NSAttributedString(string: text, attributes: attributes))
            }
            return
        }
        guard editor.string != text else { return }
        let range = NSRange(location: 0, length: (editor.string as NSString).length)
        editor.breakUndoCoalescing()
        guard editor.shouldChangeText(in: range, replacementString: text) else { return }
        editor.textStorage?.replaceCharacters(in: range, with: NSAttributedString(string: text, attributes: attributes))
        editor.didChangeText()
        editor.breakUndoCoalescing()
    }
}

// MARK: - 11. MEETING CHAT SCOPE PRESENTATION
/// Keep active date restrictions visible independently of attachment chips.
enum MeetingChatScopePresentation {
    /// A field that names one meeting draws the meeting's glyph, as its chip below does.
    static func fieldGlyph(_ scope: MeetingChatScope) -> String {
        if case .meetings(let ids) = scope.selection, ids.count == 1 { return "waveform" }
        return "calendar"
    }

    static func dateLabel(_ scope: MeetingChatScope) -> String? {
        let start = scope.startDate?.formatted(date: .abbreviated, time: .omitted)
        let end = scope.endDateExclusive?.addingTimeInterval(-1).formatted(date: .abbreviated, time: .omitted)
        switch (start, end) {
        case let (.some(start), .some(end)): return "\(start) – \(end)"
        case let (.some(start), nil): return "From \(start)"
        case let (nil, .some(end)): return "Through \(end)"
        default: return nil
        }
    }
}

// MARK: - XCODE PREVIEW
#if DEBUG
#Preview("Chat", traits: .fixedLayout(width: 720, height: 620)) {
    let library = SampleLibrary.preview()
    return MeetingChatView(
        appState: library.controller.appState,
        controller: library.controller,
        coordinator: library.controller.meetingChatCoordinator,
        docked: true,
        surface: .window
    )
}
#endif
