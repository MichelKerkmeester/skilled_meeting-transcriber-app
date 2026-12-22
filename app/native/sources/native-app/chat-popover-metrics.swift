// ───────────────────────────────────────────────────────────────
// MODULE: Chat Popover Metrics
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The shared numbers of the chat panel and the separate chat window. Every length is a
// multiple of the zoom factor, so both surfaces stay in step with the rest of the app.
// MARK: - 1. IMPORTS
import Foundation
import SwiftUI
import TranscriberCore

// MARK: - 2. CHAT LAYOUT TOKENS
/// The chat window's layout lengths in unzoomed points. The window docks the inspector only when
/// the history column, the minimum reading column and the inspector fit side by side, so the
/// conversation never shrinks below a readable measure.
enum TranscriberChatLayout {
    static let sidebarWidth: CGFloat = 268
    static let conversationMinimumWidth: CGFloat = 420
    static let inspectorWidth: CGFloat = 300
    static let historySearchHeight: CGFloat = 42
    static let historyFooterHeight: CGFloat = 36
    static let composerMinimumHeight: CGFloat = 44
    static let headerHeight: CGFloat = 44
    /// The narrowest window that holds history, the reading column and the inspector together.
    static let dockMinimumWidth: CGFloat = sidebarWidth + conversationMinimumWidth + inspectorWidth
}

// MARK: - 3. CHAT POPOVER METRICS
/// The chrome of the chat panel and the chat window: one 44 point header, one 44 point
/// composer row that grows to six lines, a right aligned question pill capped at 70 percent
/// of the width and one remembered window frame.
struct ChatPopoverMetrics: Equatable {
    let scale: CGFloat

    init(scale: CGFloat = TranscriberTheme.zoom.factor) {
        self.scale = scale
    }

    static var live: ChatPopoverMetrics { ChatPopoverMetrics() }
    static let fixed = ChatPopoverMetrics(scale: 1)

    /// Unscaled reference numbers that more than one surface shares.
    static let panelWidth: CGFloat = 560
    static let minimumWindowWidth: CGFloat = 520
    static let minimumWindowHeight: CGFloat = 420
    static let defaultWindowWidth: CGFloat = 720
    static let defaultWindowHeight: CGFloat = 620
    static let userPillWidthRatio: CGFloat = 0.70
    static let composerMaximumLines = 6
    static let composerMaximumHeightPoints: CGFloat = 144

    /// A length in points at the current scale.
    func rem(_ points: CGFloat) -> CGFloat { points * scale }

    // Header
    var headerHeight: CGFloat { rem(44) }
    var headerHorizontalPadding: CGFloat { rem(12) }
    var headerVerticalPadding: CGFloat { rem(6) }
    var headerSpacing: CGFloat { rem(8) }
    var controlSize: CGFloat { rem(32) }
    var titleLineSize: CGFloat { 13 }
    var subtitleLineSize: CGFloat { 11 }
    var titleSpacing: CGFloat { rem(2) }

    // Messages
    var messageSpacing: CGFloat { rem(28) }
    var messageColumnMaximumWidth: CGFloat { rem(752) }
    var messagePadding: CGFloat { rem(24) }
    var userPillHorizontalPadding: CGFloat { rem(12) }
    var userPillVerticalPadding: CGFloat { rem(10) }
    var answerLineSize: CGFloat { 16 }
    /// The band at the foot of a streaming answer that fades out, about its newest line.
    var streamingFadeHeight: CGFloat { rem(28) }

    // Composer
    var composerRowHeight: CGFloat { rem(44) }
    var composerEditorHeight: CGFloat { rem(34) }
    var composerEditorRowHeight: CGFloat { rem(36) }
    var composerVerticalPadding: CGFloat { rem(5) }
    var composerHorizontalPadding: CGFloat { rem(12) }
    var composerSpacing: CGFloat { rem(8) }
    var composerMaximumHeight: CGFloat { rem(Self.composerMaximumHeightPoints) }
    var sendButtonSize: CGFloat { rem(24) }
    /// The plus is the same 24 point square as Send, so the two ends of the row match.
    var plusButtonSize: CGFloat { sendButtonSize }
    /// The native editor's top and bottom text inset. The editor and its placeholder both read
    /// it, so the placeholder's first line sits exactly where the caret's does.
    var composerTextInset: CGFloat { rem(8) }
    /// AppKit's line fragment padding. The editor keeps it unzoomed, so the placeholder does too.
    static let editorLineFragmentPadding: CGFloat = 5
    var placeholderLeading: CGFloat { Self.editorLineFragmentPadding }
    var placeholderTop: CGFloat { composerTextInset }
    /// How far the plus and Send sit above the row's bottom: half the room a one-line editor
    /// leaves around a 24 point button. A one-line row is centred on one line this way, and a
    /// grown draft keeps both buttons level with its last line instead of drifting to its middle.
    var composerButtonBottomInset: CGFloat { (composerEditorHeight - sendButtonSize) / 2 }
    /// The field chrome's inset around the editor row. The folded prompt field drew these
    /// unscaled and the inline field keeps that rendering, so like the editor's line fragment
    /// padding they stay unzoomed while every other composer length follows the zoom.
    var composerFieldHorizontalInset: CGFloat { 14 }
    var composerFieldVerticalInset: CGFloat { 4 }

    /// The vertical centre of each part of a one-line composer row, from the row's bottom, for
    /// the alignment check: the plus, the placeholder's line, the caret's line and Send.
    func oneLineCentres(lineHeight: CGFloat) -> (plus: CGFloat, placeholder: CGFloat, caret: CGFloat, send: CGFloat) {
        let editorBottom: CGFloat = 0
        let caret = editorBottom + composerEditorHeight - composerTextInset - lineHeight / 2
        let placeholder = editorBottom + composerEditorHeight - placeholderTop - lineHeight / 2
        let button = composerButtonBottomInset + sendButtonSize / 2
        return (button, placeholder, caret, button)
    }

    // Chat settings inspector
    /// Below this window width the inspector overlays the conversation instead of docking, so
    /// the conversation keeps a readable column at the 520 point minimum.
    static let inspectorDockMinimumWidth: CGFloat = TranscriberChatLayout.dockMinimumWidth
    /// Below this height the empty chat drops its display glyph before the composer gives up any room.
    static let emptyStateGlyphMinimumHeight: CGFloat = 220

    /// Whether the inspector docks beside the conversation or overlays it.
    func inspectorDocks(surface: ChatPresentationSurface, width: CGFloat) -> Bool {
        surface == .window && width >= rem(Self.inspectorDockMinimumWidth)
    }

    /// Whether an open inspector hides the history column temporarily to give the conversation its
    /// full minimum width. Docked panels keep the history beside them.
    func overlayHidesHistory(surface: ChatPresentationSurface, width: CGFloat, inspectorOpen: Bool) -> Bool {
        inspectorOpen && !inspectorDocks(surface: surface, width: width)
    }

    /// At a short window height the empty state drops its glyph so the composer keeps its 44 point row.
    static func emptyStateShowsGlyph(availableHeight: CGFloat) -> Bool {
        availableHeight >= emptyStateGlyphMinimumHeight
    }

    /// The accessibility note on controls that dim while an answer streams.
    static func dimmedControlHint(isStreaming: Bool) -> String? {
        isStreaming ? "Unavailable while an answer streams" : nil
    }

    /// The docked composer's own fill: the page's, so list rows never scroll under it and show
    /// in the gap below it. Floating, the panel card is the fill. Folded, there is nothing to fill.
    static func dockedComposerFillOpacity(floats: Bool, collapsed: Bool) -> Double {
        floats || collapsed ? 0 : 1
    }

    // Window
    var sidebarWidth: CGFloat { rem(TranscriberChatLayout.sidebarWidth) }
    var historySearchHeight: CGFloat { rem(TranscriberChatLayout.historySearchHeight) }
    var historyFooterHeight: CGFloat { rem(TranscriberChatLayout.historyFooterHeight) }
    var inspectorWidth: CGFloat { rem(TranscriberChatLayout.inspectorWidth) }
    var minimumWindowSize: CGSize {
        CGSize(width: rem(Self.minimumWindowWidth), height: rem(Self.minimumWindowHeight))
    }
    var defaultWindowSize: CGSize {
        CGSize(width: rem(Self.defaultWindowWidth), height: rem(Self.defaultWindowHeight))
    }
    var windowCorner: CGFloat { TranscriberTheme.cornerLarge }

    /// The floating panel's width over a content column that shows `visibleColumn` points: 560
    /// at most, and never wider than the column less a 16 point gutter on each side, so Send
    /// stays on screen at the 520 point window minimum.
    func panelWidth(visibleColumn: CGFloat?) -> CGFloat {
        let widest = rem(Self.panelWidth)
        guard let visibleColumn else { return widest }
        return max(0, min(widest, visibleColumn - 2 * rem(16)))
    }

    /// The width a question pill may take inside a column of `container` width.
    func userPillMaximumWidth(in container: CGFloat) -> CGFloat {
        max(0, container * Self.userPillWidthRatio)
    }

    /// The composer's height for a draft of `lines` lines: one line is the 44 point row,
    /// each extra line adds one line of editor space up to six lines, and anything longer
    /// scrolls inside the 144 point ceiling.
    func composerHeight(lines: Int) -> CGFloat {
        let clamped = min(max(lines, 1), Self.composerMaximumLines)
        let lineHeight = rem(18)
        let grown = composerVerticalPadding * 2 + composerEditorHeight + CGFloat(clamped - 1) * lineHeight
        return min(composerMaximumHeight, max(composerRowHeight, grown))
    }

    /// The model subtitle: the model name, followed by the thinking level when the provider has one.
    /// The model chip's VoiceOver label: what it is, then the value it shows.
    static func modelChipLabel(model: String, thinking: String?) -> String {
        "Model for this chat, " + modelLine(model: model, thinking: thinking)
    }

    static func modelLine(model: String, thinking: String?) -> String {
        guard let thinking, !thinking.isEmpty else { return model }
        return model + " · " + thinking
    }

    /// Whether a scope is a default that the title line leaves unnamed: all saved meetings, or a
    /// new chat's empty meeting choice. A folder or chosen meetings are always named.
    static func scopeIsDefault(_ selection: MeetingChatSelection) -> Bool {
        switch selection {
        case .all: return true
        case .meetings(let ids): return ids.isEmpty
        case .folder: return false
        }
    }

    /// The scope subtitle: nothing for a default scope with no date range, otherwise the scope
    /// label with its date range when one is set.
    static func scopeLine(defaultScope: Bool, label: String, dates: String?) -> String? {
        if defaultScope { return dates }
        guard let dates, !dates.isEmpty else { return label }
        return label + " · " + dates
    }

    /// The label a pending turn shows while it waits: a real phase when the coordinator has
    /// one, else Finding meeting context or Writing answer.
    static func pendingPhase(_ phase: String, turnIsFinding: Bool) -> String {
        if !phase.isEmpty { return phase }
        return turnIsFinding ? "Finding meeting context" : "Writing answer"
    }
}

// MARK: - 3. CHAT POPOVER COPY
/// The copy and keys the chat chrome shares.
enum ChatPopoverCopy {
    static let placeholder = "Ask a question…"
    /// Shorter prompts for a narrow composer, longest first, so the prompt shortens before it clips.
    static let placeholderShort = "Ask a question…"
    static let placeholderMinimal = "Ask a question…"
    static let newChat = "New chat"
    static let findPlaceholder = "Find in chat…"
    static let sendLabel = "Send question, Command Return"
    static let sendKeyDescription = "⌘↵ sends, ↵ starts a new line"
    static let sendHelp = "Send question. ⌘↵ sends, ↵ starts a new line."
    static let composerHint = "⌘↵ sends, ↵ starts a new line"
    static let stopLabel = "Stop answer, Escape"
    static let stopHelp = "Stop answer (esc)"
    static let stopTitle = "Stop"
    static let plusMenuLabel = "More chat options"
    static let chooseMeetings = "Choose meetings…"
    static let plusMenuTitles = ["Attach files…", chooseMeetings, "@ Attach a meeting…", "Prepare a question…", "Skills…"]
    static let historyLabel = "Recent chats"
    static let sidebarLabel = "Show or hide chat history"
    static let searchLabel = "Find in chat"
    static let closeFindLabel = "Close find"
    /// Tooltip names the slash key beside the Skills label.
    static let skillsLabel = "Skills (/)"
    static let settingsLabel = "Chat settings"
    static let settingsHelp = "Chat settings (⌥⌘I)"
    static let modelHelp = "Choose the model for this chat (⌥⌘M)"
    static let inspectorTitle = "Chat settings"
    static let inspectorCloseLabel = "Close chat settings"
    static let inspectorThisChatBadge = "This chat"
    static let searchSavedMeetings = "Search saved meetings"
    static let searchSavedMeetingsHelp = "This chat can search your entire meeting library, including unattached meetings."
    static let canSearchAllMeetings = "Can search all meetings"
    static let inspectorSummaryNote = "Meeting summaries use the model chosen in Settings."
    static let inspectorInstructionsHelp = "Set the tone, length or format for this chat. The app's source rules still apply."
    static let inspectorInstructionsPlaceholder = "e.g. Keep replies brief"
    static let inspectorNoWebSearch = "Files are read when attached. Meeting content goes only to the selected model. Web search is off."
    static let resetLabel = "Reset"
    static let saveDefaultLabel = "Use for new chats"
    static let openWindowLabel = "Open Chat in a window"
    static let hideLabel = "Hide conversation"
    static let showLabel = "Show conversation"
    static let emptyChatsTitle = "What would you like to know?"
    static let emptyChatsDetail = "Use @ to add a meeting or / to choose a skill."
    /// The sidebar's one plain line while no chat is saved; the full empty state is the pane's.
    static let sidebarEmptyLine = "No chats yet"
    static let noMatchTitle = "No matching chats"
    static let noMatchDetail = "Try another search"
    static let searchChatsPlaceholder = "Search chats…"
}

// MARK: - 4. CHAT POPOVER KEYS
/// The shortcuts of the chat surfaces. Find belongs to no menu item; the collision test
/// proves it against the live main menu.
enum ChatPopoverKeys {
    static let find = TranscriberShortcut("f", [.command, .shift])
    static let toggleWindow = MeetingsBottomEdge.askShortcut
    /// Opens the model picker from the header chip.
    static let modelPicker = TranscriberShortcut("m", [.command, .option])
    /// Shows or hides the chat settings inspector.
    static let chatSettings = TranscriberShortcut("i", [.command, .option])
    /// The keys a chat surface takes even while the composer holds the caret.
    static let surfaceKeys: Set<TranscriberShortcut> = [find, modelPicker, chatSettings]
}

// MARK: - 5. CHAT POPOVER IDENTIFIERS
/// The accessibility identifiers the chat surfaces keep, unchanged from the retired page.
enum ChatPopoverIdentifiers {
    static let historyTasks = "chat.historyTasks"
    static let skillSuggestions = "chat.skillSuggestions"
    static let skillsManager = "chat.skillsManager"
    static let search = "chat.search"
    static let find = "chat.find"
    static let scope = "meeting-chat-scope"
    static let attachFiles = "meeting-chat-attach-files"
    static let mentionSuggestions = "meeting-chat-mention-suggestions"
    static let send = "meeting-chat-send"
    static let modelChip = "chat.modelChip"
    static let plus = "chat.plus"
    static let inspector = "chat.settingsInspector"

    static let kept = [historyTasks, skillSuggestions, search, scope, attachFiles, mentionSuggestions, send]
}

// MARK: - 6. CHAT POPOVER STREAMING
/// Pure rules of the streaming state, so the fade and the waiting copy are testable without a view.
enum ChatPopoverStreaming {
    /// The leading fade runs only on a live stream and is removed when Reduce Motion is on.
    static func shouldFade(isStreaming: Bool, reduceMotion: Bool) -> Bool {
        isStreaming && !reduceMotion
    }

    /// Whether a pending turn's phase is a real provider wait that may cycle the waiting copy.
    static func usesWaitingPhrases(phase: String) -> Bool {
        ["Contacting meeting AI", "Writing answer", "Preparing answer"].contains(phase)
    }
}

// MARK: - 7. CHAT POPOVER FIND
/// Find in chat searches the open conversation's turns, questions and answers alike, keeps a turn
/// only when it holds every word of the query, and names the turn a hit scrolls to.
enum ChatPopoverFind {
    static func matchingTurnIDs(turns: [MeetingChatTurn], query: String) -> [UUID] {
        let words = query.split(whereSeparator: \.isWhitespace).map(String.init)
        guard !words.isEmpty else { return [] }
        return turns.filter { turn in
            let haystack = turn.question + "\n" + (turn.originalAnswer ?? "")
            return words.allSatisfy { haystack.range(of: $0, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
        }.map(\.id)
    }

    static func next(after current: UUID?, in matches: [UUID]) -> UUID? {
        guard !matches.isEmpty else { return nil }
        guard let current, let index = matches.firstIndex(of: current) else { return matches.first }
        return matches[(index + 1) % matches.count]
    }
}

// MARK: - 8. CHAT RENDER ENVIRONMENT
/// Whether the screenshot reference draws the floating panel opened on its conversation, so the
/// expanded header, pill and answer have a picture. The app never sets it.
private struct ChatPanelRenderExpandedKey: EnvironmentKey {
    static let defaultValue = false
}

/// Whether the screenshot reference draws the chat with its settings panel open. The app never sets it.
private struct ChatSettingsRenderOpenKey: EnvironmentKey {
    static let defaultValue = false
}

/// A draft the screenshot reference types into the composer with the caret at its end, so the
/// "/" list is drawn as the person sees it. The app never sets it.
private struct ChatRenderComposerDraftKey: EnvironmentKey {
    static let defaultValue: String? = nil
}

extension EnvironmentValues {
    var chatPanelRenderExpanded: Bool {
        get { self[ChatPanelRenderExpandedKey.self] }
        set { self[ChatPanelRenderExpandedKey.self] = newValue }
    }

    var chatSettingsRenderOpen: Bool {
        get { self[ChatSettingsRenderOpenKey.self] }
        set { self[ChatSettingsRenderOpenKey.self] = newValue }
    }

    var chatRenderComposerDraft: String? {
        get { self[ChatRenderComposerDraftKey.self] }
        set { self[ChatRenderComposerDraftKey.self] = newValue }
    }
}
