// ───────────────────────────────────────────────────────────────
// MODULE: Chat Popover Chrome
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The shared chat chrome: one 44 point header, the question pill and streaming answer, one
// 44 point composer row, and the history sidebar of the separate chat window. The panel and
// the window draw these same views so neither can drift from the other.
import SwiftUI
import TranscriberCore

// MARK: - 1. HEADER CONTROL
/// A 32 point rounded square control of the chat header. Like the app's other bar icons it is
/// unfilled at rest, takes the hover fill under the pointer and the selected fill while
/// pressed; `filled` keeps the soft chip fill at rest for a control that must read as a plate.
struct ChatHeaderIconButton<Label: View>: View {
    let help: String
    let accessibilityLabel: String
    var identifier: String? = nil
    var filled = false
    let action: () -> Void
    @ViewBuilder let label: () -> Label
    @State private var hovering = false
    @Environment(\.transcriberLooksEnabled) private var isEnabled

    var body: some View {
        let metrics = ChatPopoverMetrics.live
        Button(action: action) {
            label()
                .foregroundStyle(isEnabled ? TranscriberTheme.textSecondary : TranscriberTheme.textTertiary)
                .frame(width: metrics.controlSize, height: metrics.controlSize)
                .contentShape(Rectangle())
        }
        .buttonStyle(ChatHeaderIconButtonStyle(hovering: hovering && isEnabled, filled: filled))
        .onHover { hovering = $0 }
        .help(help)
        .accessibilityLabel(accessibilityLabel)
        .chatAccessibilityIdentifier(identifier)
    }
}

extension View {
    /// Applies an accessibility identifier only when one is named, so optional controls stay quiet.
    @ViewBuilder
    func chatAccessibilityIdentifier(_ identifier: String?) -> some View {
        if let identifier, !identifier.isEmpty {
            accessibilityIdentifier(identifier)
        } else {
            self
        }
    }
}

// MARK: - 2. HEADER BAR
/// The 44 point header of both chat surfaces: history or the sidebar toggle, New chat, the
/// two line title (chat title over the model and scope buttons), find, and one grouped
/// Skills and Settings control.
struct ChatHeaderBar<Leading: View, ModelChip: View, Skills: View, Trailing: View>: View {
    let title: String
    let isBusy: Bool
    /// True while the chat settings inspector is open, so its button reads as pressed.
    var settingsOpen = false
    var settingsFocus: FocusState<Bool>.Binding? = nil
    let onNewChat: () -> Void
    let onSearch: () -> Void
    let onSettings: () -> Void
    let leading: Leading
    let modelChip: ModelChip
    let skills: Skills
    let trailing: Trailing

    /// The hairline between the two buttons of the plate, in unzoomed points.
    private static var plateDividerHeight: CGFloat { 16 }

    init(
        title: String,
        isBusy: Bool,
        settingsOpen: Bool = false,
        settingsFocus: FocusState<Bool>.Binding? = nil,
        onNewChat: @escaping () -> Void,
        onSearch: @escaping () -> Void,
        onSettings: @escaping () -> Void,
        @ViewBuilder leading: () -> Leading,
        @ViewBuilder modelChip: () -> ModelChip,
        @ViewBuilder skills: () -> Skills,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.title = title
        self.isBusy = isBusy
        self.settingsOpen = settingsOpen
        self.settingsFocus = settingsFocus
        self.onNewChat = onNewChat
        self.onSearch = onSearch
        self.onSettings = onSettings
        self.leading = leading()
        self.modelChip = modelChip()
        self.skills = skills()
        self.trailing = trailing()
    }

    var body: some View {
        let metrics = ChatPopoverMetrics.live
        HStack(spacing: metrics.headerSpacing) {
            leading
            ChatHeaderIconButton(help: "Start a new conversation", accessibilityLabel: ChatPopoverCopy.newChat, action: onNewChat) {
                TranscriberIcon(.notePencil, size: TranscriberTheme.glyphMedium)
            }
            .disabled(isBusy)
            VStack(alignment: .leading, spacing: metrics.titleSpacing) {
                Text(title)
                    .font(TranscriberTheme.font(size: metrics.titleLineSize, weight: .semibold))
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .lineLimit(1)
                    .accessibilityAddTraits(.isHeader)
                modelChip
                    .disabled(isBusy)
            }
            .layoutPriority(1)
            Spacer(minLength: TranscriberTheme.spacing4)
            ChatHeaderIconButton(help: "Find in chat (⇧⌘F)", accessibilityLabel: ChatPopoverCopy.searchLabel,
                                 identifier: ChatPopoverIdentifiers.find, action: onSearch) {
                TranscriberIcon(.magnifyingGlass, size: TranscriberTheme.glyphMedium)
            }
            // The plate keeps the two buttons inset by the ring's gap and width, so the focus
            // ring draws whole inside the plate instead of being clipped flush at its edges.
            HStack(spacing: 0) {
                skills
                    .frame(width: metrics.controlSize, height: metrics.controlSize)
                Rectangle()
                    .fill(TranscriberTheme.listHairline)
                    .frame(width: TranscriberTheme.hairline, height: metrics.rem(Self.plateDividerHeight))
                    .accessibilityHidden(true)
                settingsControl
            }
            .padding(TranscriberTheme.focusRingGap + TranscriberTheme.focusRingWidth)
            .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
            .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
            trailing
        }
        .padding(.horizontal, metrics.headerHorizontalPadding)
        .frame(height: metrics.headerHeight)
    }

    @ViewBuilder
    private var settingsControl: some View {
        let button = ChatHeaderIconButton(help: ChatPopoverCopy.settingsHelp, accessibilityLabel: ChatPopoverCopy.settingsLabel,
                                          filled: settingsOpen, action: onSettings) {
            TranscriberIcon(.slidersHorizontal, size: TranscriberTheme.glyphMedium)
        }
        .accessibilityValue(settingsOpen ? "Open" : "Closed")
        if let settingsFocus {
            button.focused(settingsFocus)
        } else {
            button
        }
    }
}

// MARK: - 2A. SKILLS BUTTON
/// The Skills book in the header's grouped control. It is the label of a Menu panel trigger, so it
/// draws the header button's hover and pressed fills itself, and stays filled while the skills
/// menu is open, as the settings button does while its panel is open.
struct ChatSkillsButtonLabel: View {
    var isOpen = false
    @State private var hovering = false
    @Environment(\.isFocused) private var isFocused
    @Environment(\.transcriberLooksEnabled) private var isEnabled

    var body: some View {
        let metrics = ChatPopoverMetrics.live
        let shape = RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
        // A book of instructions. The sparkle stands for the hosted model beside it.
        TranscriberIcon(.book, size: TranscriberTheme.glyphMedium)
            .foregroundStyle(isEnabled ? TranscriberTheme.textSecondary : TranscriberTheme.textTertiary)
            .frame(width: metrics.controlSize, height: metrics.controlSize)
            .background(isOpen ? TranscriberTheme.surfaceSelected : (hovering && isEnabled ? TranscriberTheme.backgroundHover : Color.clear),
                        in: shape)
            .transcriberFocusRing(shape, isFocused: isFocused)
            .contentShape(Rectangle())
            .onHover { hovering = $0 }
    }
}

// MARK: - 3. MESSAGE VIEW
enum ChatMessageRole: Equatable {
    case user
    case assistant
}

/// One chat message: the user's question as a right aligned gray pill capped at 70 percent of
/// the width and the assistant's answer as plain text. The streaming fade belongs to the
/// growing answer text alone (`chatStreamingFade`), never to the status rows around it.
struct ChatMessageView<Content: View>: View {
    let role: ChatMessageRole
    @ViewBuilder let content: () -> Content
    @State private var containerWidth: CGFloat = 0

    var body: some View {
        let metrics = ChatPopoverMetrics.live
        Group {
            if role == .user {
                HStack(alignment: .top, spacing: 0) {
                    Spacer(minLength: 0)
                    content()
                        .padding(.horizontal, metrics.userPillHorizontalPadding)
                        .padding(.vertical, metrics.userPillVerticalPadding)
                        .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
                        .frame(maxWidth: containerWidth > 0 ? metrics.userPillMaximumWidth(in: containerWidth) : .infinity,
                               alignment: .trailing)
                }
                .background(GeometryReader { proxy in
                    Color.clear
                        .onAppear { containerWidth = proxy.size.width }
                        .onChange(of: proxy.size.width) { _, width in containerWidth = width }
                })
                .accessibilityElement(children: .contain)
            } else {
                content()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityElement(children: .contain)
            }
        }
    }
}

/// The fade at the growing edge of a live stream: the answer's foot, about its newest line,
/// fades out while every line above it stays whole. It is only a mask, never a second surface,
/// and Reduce Motion removes it.
private struct ChatStreamingFade: ViewModifier {
    let isStreaming: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        if ChatPopoverStreaming.shouldFade(isStreaming: isStreaming, reduceMotion: reduceMotion) {
            let metrics = ChatPopoverMetrics.live
            content.mask(
                VStack(spacing: 0) {
                    Rectangle().fill(TranscriberTheme.backgroundBase)
                    LinearGradient(
                        colors: [TranscriberTheme.backgroundBase, TranscriberTheme.backgroundBase.opacity(TranscriberTheme.opacitySubtle)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: metrics.streamingFadeHeight)
                }
            )
        } else {
            content
        }
    }
}

extension View {
    /// Fades the foot of a streaming answer; a finished answer and the status rows stay plain.
    func chatStreamingFade(isStreaming: Bool) -> some View {
        modifier(ChatStreamingFade(isStreaming: isStreaming))
    }
}

// MARK: - 4. COMPOSER BAR
/// The single row composer: a 44 point rounded field with a hairline edge that shows focus with
/// its caret alone, so only a picture's forced focus draws the shared ring on it. It holds the
/// host's leading plus menu, the native editor with its placeholder, and one 24 point square send
/// or stop. The host supplies the editor and its handlers, so every text edit still runs through
/// the one native editor and its undo stack. Inside the floating panel the card is already the
/// field, so `drawsField` turns the composer's own fill and edge off and one edge remains.
struct ChatComposerBar<Leading: View, Editor: View>: View {
    let isFocused: Bool
    let isBusy: Bool
    let canSend: Bool
    let showsPlaceholder: Bool
    let placeholder: String
    let drawsField: Bool
    let showsSend: Bool
    let onSend: () -> Void
    let onStop: () -> Void
    let leading: Leading
    let editor: Editor

    init(
        isFocused: Bool,
        isBusy: Bool,
        canSend: Bool,
        showsPlaceholder: Bool,
        placeholder: String = ChatPopoverCopy.placeholder,
        drawsField: Bool = true,
        showsSend: Bool = true,
        onSend: @escaping () -> Void,
        onStop: @escaping () -> Void,
        @ViewBuilder leading: () -> Leading,
        @ViewBuilder editor: () -> Editor
    ) {
        self.isFocused = isFocused
        self.isBusy = isBusy
        self.canSend = canSend
        self.showsPlaceholder = showsPlaceholder
        self.placeholder = placeholder
        self.drawsField = drawsField
        self.showsSend = showsSend
        self.onSend = onSend
        self.onStop = onStop
        self.leading = leading()
        self.editor = editor()
    }

    var body: some View {
        let metrics = ChatPopoverMetrics.live
        // The editor sets the row's height. The plus and Send sit the same inset above its
        // bottom, which centres them on a one-line draft and keeps them level with the last
        // line of a grown one. The placeholder takes the editor's own text inset and line
        // padding, so its line and the caret's are one line.
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .bottom, spacing: metrics.composerSpacing) {
                leading
                    .frame(width: metrics.plusButtonSize, height: metrics.plusButtonSize)
                    .padding(.bottom, metrics.composerButtonBottomInset)
                ZStack(alignment: .topLeading) {
                    if showsPlaceholder {
                        ViewThatFits(in: .horizontal) {
                            Text(placeholder).fixedSize()
                            Text(ChatPopoverCopy.placeholderShort).fixedSize()
                            Text(ChatPopoverCopy.placeholderMinimal)
                        }
                        .font(TranscriberTheme.body())
                        .foregroundStyle(TranscriberTheme.textPlaceholder)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .padding(.leading, metrics.placeholderLeading)
                        .padding(.top, metrics.placeholderTop)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                    }
                    editor
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                sendOrStop(metrics)
                    .padding(.bottom, metrics.composerButtonBottomInset)
            }
            .frame(minHeight: metrics.composerEditorRowHeight)
        }
        .padding(.horizontal, metrics.composerFieldHorizontalInset)
        .padding(.vertical, metrics.composerFieldVerticalInset)
        .background(
            drawsField ? TranscriberTheme.backgroundRaised : Color.clear,
            in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
        )
        .overlay(
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                .stroke(drawsField ? TranscriberTheme.surfaceBorder : Color.clear, lineWidth: 1)
                .allowsHitTesting(false)
        )
        // Never focused here, so the ring draws only where a picture forces it.
        .transcriberFocusRing(RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium), isFocused: false)
    }

    @ViewBuilder
    private func sendOrStop(_ metrics: ChatPopoverMetrics) -> some View {
        // SF Symbols, which every button style draws, rather than stroked paths. A Send with
        // nothing to send keeps its arrow on the soft chip fill instead of fading the whole tile.
        if !showsSend {
            // An open suggestion list owns Return, so the send control is suppressed until it closes.
            Color.clear
                .frame(width: metrics.sendButtonSize, height: metrics.sendButtonSize)
                .accessibilityHidden(true)
        } else if isBusy {
            HStack(spacing: TranscriberTheme.spacing4) {
                Text(ChatPopoverCopy.stopTitle)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(1)
                Button(action: onStop) {
                    TranscriberIcon(.stop, size: TranscriberTheme.glyphSmall, weight: .state)
                        .foregroundStyle(TranscriberTheme.onAccent)
                        .frame(width: metrics.sendButtonSize, height: metrics.sendButtonSize)
                }
                .buttonStyle(ChatComposerButtonStyle(fill: TranscriberTheme.accent))
                .help(ChatPopoverCopy.stopHelp)
                .accessibilityLabel(ChatPopoverCopy.stopLabel)
            }
        } else {
            Button(action: onSend) {
                TranscriberIcon(.arrowUp, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(canSend ? TranscriberTheme.onAccent : TranscriberTheme.textTertiary)
                    .frame(width: metrics.sendButtonSize, height: metrics.sendButtonSize)
            }
            .buttonStyle(ChatComposerButtonStyle(fill: canSend ? TranscriberTheme.accent : TranscriberTheme.surfacePrimary))
            .disabled(!canSend)
            .help(ChatPopoverCopy.sendHelp)
            .accessibilityLabel(ChatPopoverCopy.sendLabel)
            .accessibilityHint(ChatPopoverCopy.composerHint)
            .accessibilityIdentifier(ChatPopoverIdentifiers.send)
        }
    }
}

struct ChatComposerPlusLabel: View {
    let size: CGFloat

    var body: some View {
        TranscriberMenuIconLabel(size: size, icon: .plus)
    }
}

// MARK: - 5. HISTORY SIDEBAR
/// The chat window's history sidebar: the same sessions, search, day groups, row actions,
/// keys and action panel as the retired Chat index, inside the one frame of the window.
struct ChatHistorySidebar: View {
    @Bindable var coordinator: MeetingChatCoordinator
    var onFocusComposer: () -> Void = {}
    var onOpenChat: () -> Void = {}
    var onToggleWindow: () -> Void = {}

    @State private var index = ActivityListModel()
    @State private var indexChrome = MeetingsListChrome()
    @State private var indexSearch = ""
    @FocusState private var indexSearchFocused: Bool
    @State private var messageCounts: [UUID: Int] = [:]
    @State private var deletingChat: UUID?
    @State private var renamingChat: UUID?
    @State private var newTitle = ""
    @Environment(\.chatIndexPresetSearch) private var presetSearch
    @Environment(\.meetingsTodayNow) private var fixedNow

    private struct SidebarState {
        let sections: [ChatIndexSection]
        let order: [String]
        let selection: String?
        let chat: MeetingChatSession?
        let root: [TranscriberActionSection]
    }

    private var state: SidebarState {
        let sections = ChatIndexLogic.sections(coordinator.sessions, query: indexSearch, now: fixedNow ?? Date())
        let order = ChatIndexLogic.order(sections)
        let activeID = coordinator.selectedSessionID.map(ChatIndexLogic.itemID)
        let selection = ChatIndexLogic.effectiveSelection(index.selection ?? activeID, order: order)
        let id = ChatIndexLogic.chatID(selection)
        let chat = coordinator.sessions.first { $0.id == id }
        return SidebarState(sections: sections, order: order, selection: selection, chat: chat, root: indexActions(chat))
    }

    var body: some View {
        let metrics = ChatPopoverMetrics.live
        VStack(spacing: 0) {
            TranscriberSearchField(ChatPopoverCopy.searchChatsPlaceholder, text: $indexSearch, isFocused: $indexSearchFocused,
                              accessibilityLabel: "Search chats",
                              accessibilityIdentifier: ChatPopoverIdentifiers.search)
                // The bare search field shows focus with its caret. The ring is for a picture's forced focus.
                .transcriberFocusRing(RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium), isFocused: false)
                .padding(.horizontal, TranscriberTheme.spacing12)
                .frame(height: metrics.historySearchHeight)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberTheme.hairline).allowsHitTesting(false)
                }
            listBody(state)
            actionBar(state)
        }
        .background(TranscriberTheme.backgroundBase)
        .alert("Delete this chat?", isPresented: Binding(get: { deletingChat != nil }, set: { if !$0 { deletingChat = nil } })) {
            Button("Delete", role: .destructive) { if let id = deletingChat { Task { await coordinator.deleteChat(id: id) } }; deletingChat = nil }
            Button("Cancel", role: .cancel) { deletingChat = nil }
        }
        .alert("Rename chat", isPresented: Binding(get: { renamingChat != nil }, set: { if !$0 { renamingChat = nil } })) {
            TextField("Chat title", text: $newTitle)
            Button("Save") { if let id = renamingChat, !newTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { let title = newTitle; Task { await coordinator.renameChat(id: id, title: title) } }; renamingChat = nil }
            Button("Cancel", role: .cancel) { renamingChat = nil }
        }
        .onChange(of: state.order) { _, current in
            guard let selection = index.selection else { return }
            index.selection = current.contains(selection) ? selection : coordinator.selectedSessionID.map(ChatIndexLogic.itemID)
        }
        .onChange(of: coordinator.selectedSessionID) { _, id in
            index.selection = id.map(ChatIndexLogic.itemID)
        }
        .onChange(of: indexSearch) { _, _ in
            index.selection = coordinator.selectedSessionID.map(ChatIndexLogic.itemID)
        }
        .onChange(of: index.panel.isOpen) { _, open in if !open && !indexSearchFocused { indexSearchFocused = true } }
        .task(id: coordinator.sessions.map(\.updatedAt)) { messageCounts = await coordinator.messageCounts() }
        .onAppear {
            index.selection = coordinator.selectedSessionID.map(ChatIndexLogic.itemID)
            if let presetSearch { indexSearch = presetSearch } else { indexSearchFocused = true }
        }
        .onDisappear { index.panel.close() }
    }

    private func listKeyMonitor(_ content: some View) -> some View {
        content.transcriberKeyMonitor(isActive: true, editorShortcuts: [ChatIndexShortcuts.ask]) { command, focus in
            if TranscriberContextMenuCoordinator.isAnyOpen { return false }
            if case .shortcut(let shortcut) = command, shortcut == ChatPopoverKeys.toggleWindow {
                index.panel.close()
                onToggleWindow()
                return true
            }
            return index.handle(command, focus: focus, order: state.order, root: state.root, chrome: indexChrome, query: $indexSearch) { _ in
                openIndexChat(state.chat)
            }
        }
    }

    @ViewBuilder
    private func listBody(_ state: SidebarState) -> some View {
        listKeyMonitor(
            Group {
                if coordinator.sessions.isEmpty {
                    // One plain line: the pane beside it draws the full empty state.
                    Text(ChatPopoverCopy.sidebarEmptyLine)
                        .font(TranscriberTheme.callout())
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .padding(.horizontal, TranscriberTheme.spacing16)
                        .padding(.top, TranscriberTheme.spacing8)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                } else if state.sections.isEmpty {
                    TranscriberEmptyState(symbol: "magnifyingglass", title: ChatPopoverCopy.noMatchTitle,
                                     detail: ChatPopoverCopy.noMatchDetail)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    indexScroll(state)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if index.panel.isOpen { TranscriberActionPanelOverlay(
                    pageTitle: index.panel.pageTitle,
                    sections: index.panel.visibleSections(root: state.root),
                    selectedID: index.panel.selectedID(root: state.root),
                    query: Binding(get: { index.panel.query }, set: { index.panel.query = $0 }),
                    onQueryChanged: { index.panel.selection = nil },
                    onRun: { index.run($0) },
                    onDismiss: { index.panel.close() },
                    placement: .footer
                ) }
            }
        )
    }

    private func indexScroll(_ state: SidebarState) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(state.sections) { section in
                        TranscriberListSectionHeader(title: section.title)
                        ForEach(section.chats) { chat in
                            indexRow(chat, selected: state.selection == ChatIndexLogic.itemID(chat.id))
                                .id(ChatIndexLogic.itemID(chat.id))
                        }
                    }
                }
                .padding(.horizontal, TranscriberTheme.spacing6)
                .padding(.top, TranscriberTheme.spacing4)
                .padding(.bottom, TranscriberTheme.spacing12)
            }
            .onChange(of: index.scrollTarget) { _, target in
                guard let target else { return }
                proxy.scrollTo(target)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func indexRow(_ chat: MeetingChatSession, selected: Bool) -> some View {
        let pending = coordinator.pendingChatMutations[chat.id]
        let terms = TranscriberSearchHighlightLogic.terms(in: indexSearch)
        return TranscriberListRow(
            icon: nil,
            title: chat.title,
            metaLine: ChatIndexLogic.metaLine(messages: messageCounts[chat.id], updatedAt: chat.updatedAt, pending: pending),
            titleHighlights: terms,
            titleWeight: .semibold,
            isSelected: selected,
            accessibilityHint: "Open chat",
            onRaisedSurface: true,
            onSelect: { index.selection = ChatIndexLogic.itemID(chat.id) },
            onActivate: {
                index.selection = ChatIndexLogic.itemID(chat.id)
                openIndexChat(chat)
            }
        )
        .disabled(pending != nil)
        .transcriberItemContextMenu(
            itemID: ChatIndexLogic.itemID(chat.id),
            title: chat.title,
            sections: chatActionSections(chat),
            isEnabled: pending == nil,
            onSelect: { index.selection = ChatIndexLogic.itemID(chat.id) },
            onClose: { indexSearchFocused = true }
        )
    }

    private func openIndexChat(_ chat: MeetingChatSession?) {
        guard let chat, coordinator.pendingChatMutations[chat.id] == nil else { return }
        index.panel.close()
        coordinator.selectChat(id: chat.id)
        onOpenChat()
    }

    private func startNewChat() {
        index.panel.close()
        coordinator.startDraft()
        onOpenChat()
        onFocusComposer()
    }

    private func indexActions(_ chat: MeetingChatSession?) -> [TranscriberActionSection] {
        var sections: [TranscriberActionSection] = []
        if let chat { sections.append(contentsOf: chatActionSections(chat)) }
        sections.append(TranscriberActionSection(id: "screen", title: "Chat", actions: [
            TranscriberAction(id: "new-chat", title: "New chat", symbol: "square.and.pencil") {
                startNewChat()
            },
            TranscriberAction(id: "ask", title: "Ask about meetings", symbol: "bubble.left.and.text.bubble.right",
                         shortcut: ChatIndexShortcuts.ask) {
                index.panel.close()
                onOpenChat()
                onFocusComposer()
            },
        ]))
        return sections
    }

    /// One chat's actions: Open chat and Rename…, then Delete chat… alone in its own last group.
    private func chatActionSections(_ chat: MeetingChatSession) -> [TranscriberActionSection] {
        let idle = coordinator.pendingChatMutations[chat.id] == nil && !coordinator.isBusy
        return [
            TranscriberActionSection(id: "chat", title: chat.title, actions: [
                TranscriberAction(id: "open", title: "Open chat", symbol: "bubble.left.and.bubble.right", shortcut: ChatIndexShortcuts.open,
                             isEnabled: idle) { openIndexChat(chat) },
                TranscriberAction(id: "rename", title: "Rename…", symbol: "pencil", shortcut: ChatIndexShortcuts.rename, isEnabled: idle) {
                    index.panel.close()
                    newTitle = chat.title
                    renamingChat = chat.id
                },
            ]),
            TranscriberActionSection(id: "chat-delete", actions: [
                TranscriberAction(id: "delete", title: "Delete chat…", symbol: "trash", shortcut: ChatIndexShortcuts.delete,
                             role: .destructive, isEnabled: idle) {
                    index.panel.close()
                    deletingChat = chat.id
                },
            ]),
        ]
    }

    /// The sidebar column is too narrow for the full bar, so it names the count and Actions
    /// only: Open chat answers Return and a click on the row, Ask is the composer beside it,
    /// and both stay in the action panel with their keys.
    private func actionBar(_ state: SidebarState) -> some View {
        TranscriberActionBar(
            title: "Chat",
            detail: ChatIndexLogic.chatCount(state.order.count),
            titleSymbol: DashboardTab.meetingChat.barSymbol,
            toast: index.toast,
            onActions: { index.togglePanel(chrome: indexChrome) },
            placement: .footer,
            // Actions is the column's only control, so a picture of its focus rings it.
            pictureFocusedSlot: .actions,
            barHeight: TranscriberChatLayout.historyFooterHeight
        )
    }
}
