// ───────────────────────────────────────────────────────────────
// MODULE: Chat Popover Chrome
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The shared chat chrome: one 44 point header, the question pill and streaming answer, one
// 44 point composer row, and the history sidebar of the separate chat window. The panel and
// the window draw these same views so neither can drift from the other.
import SwiftUI
import MuesliCore
import AIElementsSwift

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
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        let metrics = ChatPopoverMetrics.live
        Button(action: action) {
            label()
                .foregroundStyle(isEnabled ? MuesliTheme.textSecondary : MuesliTheme.textTertiary)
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

/// The fill of a header control: pressed over hover over rest, each a step of the surface ladder.
private struct ChatHeaderIconButtonStyle: ButtonStyle {
    let hovering: Bool
    let filled: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(fill(pressed: configuration.isPressed), in: RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
    }

    private func fill(pressed: Bool) -> Color {
        if pressed { return MuesliTheme.surfaceSelected }
        if hovering { return MuesliTheme.backgroundHover }
        return filled ? MuesliTheme.surfacePrimary : Color.clear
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
    let scopeText: String?
    let isBusy: Bool
    /// True while the chat settings inspector is open, so its button reads as pressed.
    var settingsOpen = false
    let onNewChat: () -> Void
    let onScope: () -> Void
    let onSearch: () -> Void
    let onSettings: () -> Void
    let leading: Leading
    let modelChip: ModelChip
    let skills: Skills
    let trailing: Trailing

    init(
        title: String,
        scopeText: String?,
        isBusy: Bool,
        settingsOpen: Bool = false,
        onNewChat: @escaping () -> Void,
        onScope: @escaping () -> Void,
        onSearch: @escaping () -> Void,
        onSettings: @escaping () -> Void,
        @ViewBuilder leading: () -> Leading,
        @ViewBuilder modelChip: () -> ModelChip,
        @ViewBuilder skills: () -> Skills,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.title = title
        self.scopeText = scopeText
        self.isBusy = isBusy
        self.settingsOpen = settingsOpen
        self.onNewChat = onNewChat
        self.onScope = onScope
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
                AIIcon(.squarePen, size: MuesliTheme.iconLarge)
            }
            .disabled(isBusy)
            VStack(alignment: .leading, spacing: metrics.titleSpacing) {
                Text(title)
                    .font(MuesliTheme.font(size: metrics.titleLineSize, weight: .semibold))
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .lineLimit(1)
                    .accessibilityAddTraits(.isHeader)
                // The model keeps its width first and the scope truncates, with a dot between
                // the two buttons so they never read as one phrase.
                HStack(spacing: metrics.rem(4)) {
                    modelChip
                        .disabled(isBusy)
                        .layoutPriority(1)
                    if let scopeText {
                        Text("·")
                            .font(MuesliTheme.font(size: metrics.subtitleLineSize))
                            .foregroundStyle(MuesliTheme.textTertiary)
                            .accessibilityHidden(true)
                        Button(action: onScope) {
                            Text(scopeText)
                                .font(MuesliTheme.font(size: metrics.subtitleLineSize))
                                .foregroundStyle(MuesliTheme.textTertiary)
                                .lineLimit(1)
                        }
                        .buttonStyle(.plain)
                        .disabled(isBusy)
                        .help("Search scope")
                        .accessibilityLabel("Choose meeting context")
                        .accessibilityIdentifier(ChatPopoverIdentifiers.scope)
                    }
                }
            }
            .layoutPriority(1)
            Spacer(minLength: metrics.rem(4))
            ChatHeaderIconButton(help: "Find in chat (⇧⌘F)", accessibilityLabel: ChatPopoverCopy.searchLabel,
                                 identifier: ChatPopoverIdentifiers.find, action: onSearch) {
                AIIcon(.search, size: MuesliTheme.iconLarge)
            }
            HStack(spacing: 0) {
                skills
                    .frame(width: metrics.controlSize, height: metrics.controlSize)
                Rectangle()
                    .fill(MuesliTheme.listHairline)
                    .frame(width: MuesliTheme.hairline, height: metrics.rem(16))
                    .accessibilityHidden(true)
                ChatHeaderIconButton(help: ChatPopoverCopy.settingsHelp, accessibilityLabel: ChatPopoverCopy.settingsLabel,
                                     filled: settingsOpen, action: onSettings) {
                    AIIcon(.slidersHorizontal, size: MuesliTheme.iconLarge)
                }
                .accessibilityValue(settingsOpen ? "Open" : "Closed")
            }
            .background(MuesliTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
            .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
            trailing
        }
        .padding(.horizontal, metrics.headerHorizontalPadding)
        .frame(height: metrics.headerHeight)
    }
}

// MARK: - 2B. MODEL CHIP
/// The model chip on the title line: the provider's glyph, the model's display name, the
/// thinking level when it has one and a chevron that says it opens a list. It sits in the
/// subtitle's 11 point line, takes the hover fill under the pointer and opens the model picker.
struct ChatModelChipLabel: View {
    let glyph: String
    let text: String
    @State private var hovering = false
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        let metrics = ChatPopoverMetrics.live
        HStack(spacing: metrics.rem(3)) {
            Image(systemName: glyph)
                .font(.system(size: metrics.rem(9), weight: .semibold))
                .accessibilityHidden(true)
            Text(text)
                .font(MuesliTheme.font(size: metrics.subtitleLineSize, weight: .medium))
                .lineLimit(1)
                .truncationMode(.tail)
            Image(systemName: "chevron.down")
                .font(.system(size: metrics.rem(8), weight: .semibold))
                .foregroundStyle(MuesliTheme.textTertiary)
                .accessibilityHidden(true)
        }
        .foregroundStyle(isEnabled ? MuesliTheme.textSecondary : MuesliTheme.textTertiary)
        .padding(.horizontal, metrics.rem(4))
        .frame(height: metrics.rem(16))
        .background(hovering && isEnabled ? MuesliTheme.backgroundHover : Color.clear,
                    in: RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
        .contentShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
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
                        .background(MuesliTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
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
                    Rectangle().fill(MuesliTheme.backgroundBase)
                    LinearGradient(
                        colors: [MuesliTheme.backgroundBase, MuesliTheme.backgroundBase.opacity(MuesliTheme.opacitySubtle)],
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
/// The single row composer: a 44 point rounded field with a hairline edge and no focus ring,
/// holding the host's leading plus menu, the native editor with its placeholder, and one
/// 24 point square send or stop. The host supplies the editor and its handlers, so every text
/// edit still runs through the one native editor and its undo stack. Inside the floating
/// panel the card is already the field, so `drawsField` turns the composer's own fill and
/// edge off and one edge remains.
struct ChatComposerBar<Leading: View, Editor: View>: View {
    let isFocused: Bool
    let isBusy: Bool
    let canSend: Bool
    let showsPlaceholder: Bool
    let placeholder: String
    let drawsField: Bool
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
        self.onSend = onSend
        self.onStop = onStop
        self.leading = leading()
        self.editor = editor()
    }

    var body: some View {
        let metrics = ChatPopoverMetrics.live
        AIPromptInput(
            isFocused: isFocused,
            isCompact: true,
            cornerRadius: MuesliTheme.cornerMedium,
            showsFocusRing: false,
            header: { EmptyView() },
            editor: {
                // The editor sets the row's height. The plus and Send sit the same inset above its
                // bottom, which centres them on a one-line draft and keeps them level with the last
                // line of a grown one. The placeholder takes the editor's own text inset and line
                // padding, so its line and the caret's are one line.
                HStack(alignment: .bottom, spacing: metrics.composerSpacing) {
                    leading
                        .frame(width: metrics.plusButtonSize, height: metrics.plusButtonSize)
                        .padding(.bottom, metrics.composerButtonBottomInset)
                    ZStack(alignment: .topLeading) {
                        if showsPlaceholder {
                            Text(placeholder)
                                .font(MuesliTheme.body())
                                .foregroundStyle(MuesliTheme.textPlaceholder)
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
            },
            footer: { EmptyView() }
        )
        .transformEnvironment(\.aiElementsTheme) { theme in
            guard !drawsField else { return }
            theme.surface = Color.clear
            theme.border = Color.clear
        }
    }

    @ViewBuilder
    private func sendOrStop(_ metrics: ChatPopoverMetrics) -> some View {
        // SF Symbols, which every button style draws, rather than stroked paths. A Send with
        // nothing to send keeps its arrow on the soft chip fill instead of fading the whole tile.
        if isBusy {
            Button(action: onStop) {
                Image(systemName: "stop.fill")
                    .font(.system(size: MuesliTheme.iconSmall, weight: .semibold))
                    .foregroundStyle(MuesliTheme.onAccent)
                    .frame(width: metrics.sendButtonSize, height: metrics.sendButtonSize)
                    .background(MuesliTheme.accent, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(ChatPopoverCopy.stopHelp)
            .accessibilityLabel(ChatPopoverCopy.stopLabel)
        } else {
            Button(action: onSend) {
                Image(systemName: "arrow.up")
                    .font(.system(size: MuesliTheme.iconSmall, weight: .semibold))
                    .foregroundStyle(canSend ? MuesliTheme.onAccent : MuesliTheme.textTertiary)
                    .frame(width: metrics.sendButtonSize, height: metrics.sendButtonSize)
                    .background(canSend ? MuesliTheme.accent : MuesliTheme.surfacePrimary,
                                in: RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(!canSend)
            .help(ChatPopoverCopy.sendHelp)
            .accessibilityLabel(ChatPopoverCopy.sendLabel)
            .accessibilityIdentifier(ChatPopoverIdentifiers.send)
        }
    }
}

/// The composer's plus: a 24 point square like Send, unfilled at rest with the hover fill under
/// the pointer, so its whole square is the target and it sits on Send's centre line.
struct ChatComposerPlusLabel: View {
    let size: CGFloat
    @State private var hovering = false
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Image(systemName: "plus")
            .font(.system(size: MuesliTheme.iconSmall, weight: .semibold))
            .foregroundStyle(isEnabled ? MuesliTheme.textSecondary : MuesliTheme.textTertiary)
            .frame(width: size, height: size)
            .background(hovering && isEnabled ? MuesliTheme.backgroundHover : Color.clear,
                        in: RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
            .contentShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
            .onHover { hovering = $0 }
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
        let root: [MuesliActionSection]
    }

    private var state: SidebarState {
        let sections = ChatIndexLogic.sections(coordinator.sessions, query: indexSearch, now: fixedNow ?? Date())
        let order = ChatIndexLogic.order(sections)
        let selection = ChatIndexLogic.effectiveSelection(index.selection, order: order)
        let id = ChatIndexLogic.chatID(selection)
        let chat = coordinator.sessions.first { $0.id == id }
        return SidebarState(sections: sections, order: order, selection: selection, chat: chat, root: indexActions(chat))
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: rem(8)) {
                Text(ChatPopoverCopy.sidebarTitle)
                    .font(MuesliTheme.metadata())
                    .foregroundStyle(MuesliTheme.textTertiary)
                    .padding(.horizontal, rem(4))
                    .accessibilityAddTraits(.isHeader)
                MuesliSearchField("Search chats…", text: $indexSearch, isFocused: $indexSearchFocused,
                                  accessibilityLabel: "Search chats",
                                  accessibilityIdentifier: ChatPopoverIdentifiers.search)
            }
            .padding(.horizontal, rem(12))
            .padding(.top, rem(12))
            .padding(.bottom, rem(8))
            listBody(state)
            actionBar(state)
        }
        .background(MuesliTheme.backgroundBase)
        .alert("Delete this chat?", isPresented: Binding(get: { deletingChat != nil }, set: { if !$0 { deletingChat = nil } })) {
            Button("Delete", role: .destructive) { if let id = deletingChat { Task { await coordinator.deleteChat(id: id) } }; deletingChat = nil }
            Button("Cancel", role: .cancel) { deletingChat = nil }
        }
        .alert("Rename chat", isPresented: Binding(get: { renamingChat != nil }, set: { if !$0 { renamingChat = nil } })) {
            TextField("Chat title", text: $newTitle)
            Button("Save") { if let id = renamingChat, !newTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { let title = newTitle; Task { await coordinator.renameChat(id: id, title: title) } }; renamingChat = nil }
            Button("Cancel", role: .cancel) { renamingChat = nil }
        }
        .onChange(of: state.order) { previous, current in
            index.selection = MuesliListSelection.reconciled(state.selection, previousOrder: previous, newOrder: current)
        }
        .onChange(of: indexSearch) { _, _ in index.selection = nil }
        .onChange(of: index.panel.isOpen) { _, open in if !open && !indexSearchFocused { indexSearchFocused = true } }
        .task(id: coordinator.sessions.map(\.updatedAt)) { messageCounts = await coordinator.messageCounts() }
        .onAppear {
            if let presetSearch { indexSearch = presetSearch } else { indexSearchFocused = true }
        }
        .onDisappear { index.panel.close() }
    }

    private func listKeyMonitor(_ content: some View) -> some View {
        content.muesliKeyMonitor(isActive: true, editorShortcuts: [ChatIndexShortcuts.ask]) { command, focus in
            if MuesliContextMenuCoordinator.isAnyOpen { return false }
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
                        .font(MuesliTheme.callout())
                        .foregroundStyle(MuesliTheme.textTertiary)
                        .padding(.horizontal, rem(16))
                        .padding(.top, rem(8))
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                } else if state.sections.isEmpty {
                    MuesliEmptyState(symbol: "magnifyingglass", title: ChatPopoverCopy.noMatchTitle,
                                     detail: ChatPopoverCopy.noMatchDetail)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    indexScroll(state)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if index.panel.isOpen { ActivityActionPanelOverlay(model: index, root: state.root) }
            }
        )
    }

    private func indexScroll(_ state: SidebarState) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(state.sections) { section in
                        MuesliListSectionHeader(title: section.title)
                        ForEach(section.chats) { chat in
                            indexRow(chat, selected: state.selection == ChatIndexLogic.itemID(chat.id))
                                .id(ChatIndexLogic.itemID(chat.id))
                        }
                    }
                }
                .padding(.horizontal, rem(6))
                .padding(.top, rem(4))
                .padding(.bottom, rem(12))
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
        return MuesliListRow(
            icon: nil,
            title: chat.title,
            accessories: ChatIndexLogic.accessories(messages: messageCounts[chat.id], updatedAt: chat.updatedAt, pending: pending,
                                                    now: fixedNow ?? Date()),
            isSelected: selected,
            accessibilityHint: "Open chat",
            onSelect: { index.selection = ChatIndexLogic.itemID(chat.id) },
            onActivate: {
                index.selection = ChatIndexLogic.itemID(chat.id)
                openIndexChat(chat)
            }
        )
        .disabled(pending != nil)
        .muesliItemContextMenu(
            itemID: ChatIndexLogic.itemID(chat.id),
            title: chat.title,
            sections: [MuesliActionSection(id: "chat", title: chat.title, actions: chatActions(chat))],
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

    private func indexActions(_ chat: MeetingChatSession?) -> [MuesliActionSection] {
        var sections: [MuesliActionSection] = []
        if let chat { sections.append(MuesliActionSection(id: "chat", title: chat.title, actions: chatActions(chat))) }
        sections.append(MuesliActionSection(id: "screen", title: "Chat", actions: [
            MuesliAction(id: "new-chat", title: "New chat", symbol: "square.and.pencil") {
                startNewChat()
            },
            MuesliAction(id: "ask", title: "Ask about meetings", symbol: "bubble.left.and.text.bubble.right",
                         shortcut: ChatIndexShortcuts.ask) {
                index.panel.close()
                onOpenChat()
                onFocusComposer()
            },
        ]))
        return sections
    }

    private func chatActions(_ chat: MeetingChatSession) -> [MuesliAction] {
        let idle = coordinator.pendingChatMutations[chat.id] == nil && !coordinator.isBusy
        return [
            MuesliAction(id: "open", title: "Open chat", symbol: "bubble.left.and.bubble.right", shortcut: ChatIndexShortcuts.open,
                         isEnabled: idle) { openIndexChat(chat) },
            MuesliAction(id: "rename", title: "Rename…", symbol: "pencil", shortcut: ChatIndexShortcuts.rename, isEnabled: idle) {
                index.panel.close()
                newTitle = chat.title
                renamingChat = chat.id
            },
            MuesliAction(id: "delete", title: "Delete chat…", symbol: "trash", shortcut: ChatIndexShortcuts.delete,
                         role: .destructive, isEnabled: idle) {
                index.panel.close()
                deletingChat = chat.id
            },
        ]
    }

    /// The sidebar column is too narrow for the full bar, so it names the count and Actions
    /// only: Open chat answers Return and a click on the row, Ask is the composer beside it,
    /// and both stay in the action panel with their keys.
    private func actionBar(_ state: SidebarState) -> some View {
        MuesliActionBar(
            title: "Chat",
            detail: ChatIndexLogic.chatCount(state.order.count),
            toast: index.toast,
            onActions: { index.togglePanel(chrome: indexChrome) }
        )
    }
}
