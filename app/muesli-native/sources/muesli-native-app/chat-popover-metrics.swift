// ───────────────────────────────────────────────────────────────
// MODULE: Chat Popover Metrics
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The shared numbers of the chat panel and the separate chat window. Every length is a
// multiple of the zoom factor, so both surfaces stay in step with the rest of the app.
import Foundation
import SwiftUI
import MuesliCore

/// The chrome of the chat panel and the chat window: one 44 point header, one 44 point
/// composer row that grows to six lines, a right aligned question pill capped at 70 percent
/// of the width and one remembered window frame.
struct ChatPopoverMetrics: Equatable {
    let scale: CGFloat

    init(scale: CGFloat = MuesliTheme.zoom.factor) {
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
    var placeholderLeading: CGFloat { rem(5) }
    var placeholderTop: CGFloat { rem(6) }

    // Window
    var sidebarWidth: CGFloat { rem(268) }
    var minimumWindowSize: CGSize {
        CGSize(width: rem(Self.minimumWindowWidth), height: rem(Self.minimumWindowHeight))
    }
    var defaultWindowSize: CGSize {
        CGSize(width: rem(Self.defaultWindowWidth), height: rem(Self.defaultWindowHeight))
    }
    var windowCorner: CGFloat { MuesliTheme.cornerLarge }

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

/// The copy and keys the chat chrome shares.
enum ChatPopoverCopy {
    static let placeholder = "Ask about your meetings, @ a meeting, / for skills…"
    static let newChat = "New chat"
    static let findPlaceholder = "Find in chat…"
    static let sendLabel = "Send question, Command Return"
    static let sendHelp = "Send question (⌘↵). Return starts a new line."
    static let stopLabel = "Stop answer, Escape"
    static let stopHelp = "Stop answer (esc)"
    static let plusMenuLabel = "More chat options"
    static let chooseMeetings = "Choose meetings…"
    static let plusMenuTitles = ["Attach files…", chooseMeetings, "@ Attach a meeting…", "Prepare a question…", "Skills…"]
    static let historyLabel = "Recent chats"
    static let sidebarLabel = "Show or hide chat history"
    static let searchLabel = "Find in chat"
    static let closeFindLabel = "Close find"
    static let skillsLabel = "Skills"
    static let settingsLabel = "AI Settings"
    static let openWindowLabel = "Open Chat in a window"
    static let hideLabel = "Hide conversation"
    static let showLabel = "Show conversation"
    static let sidebarTitle = "Recent"
    static let emptyChatsTitle = "No chats yet"
    static let emptyChatsDetail = "Ask about your meetings below. ⌘↵ sends."
    /// The sidebar's one plain line while no chat is saved; the full empty state is the pane's.
    static let sidebarEmptyLine = "No chats yet"
    static let noMatchTitle = "No matching chats"
    static let noMatchDetail = "Try another search"
}

/// The shortcuts of the chat surfaces. Find belongs to no menu item; the collision test
/// proves it against the live main menu.
enum ChatPopoverKeys {
    static let find = MuesliShortcut("f", [.command, .shift])
    static let toggleWindow = MeetingsBottomEdge.askShortcut
}

/// The accessibility identifiers the chat surfaces keep, unchanged from the retired page.
enum ChatPopoverIdentifiers {
    static let historyTasks = "chat.historyTasks"
    static let skillSuggestions = "chat.skillSuggestions"
    static let search = "chat.search"
    static let find = "chat.find"
    static let scope = "meeting-chat-scope"
    static let attachFiles = "meeting-chat-attach-files"
    static let mentionSuggestions = "meeting-chat-mention-suggestions"
    static let send = "meeting-chat-send"

    static let kept = [historyTasks, skillSuggestions, search, scope, attachFiles, mentionSuggestions, send]
}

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

/// Whether the screenshot reference draws the floating panel opened on its conversation, so the
/// expanded header, pill and answer have a picture. The app never sets it.
private struct ChatPanelRenderExpandedKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var chatPanelRenderExpanded: Bool {
        get { self[ChatPanelRenderExpandedKey.self] }
        set { self[ChatPanelRenderExpandedKey.self] = newValue }
    }
}
