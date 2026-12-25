// ───────────────────────────────────────────────────────────────
// MODULE: Activity List Components
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// What the activity feed and the Dictations list share: the selection, panel, toast and delete state with
// its key handling, the one-line row, the details shown under a row, and the action panel overlay.
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI
import TranscriberCore

// MARK: - 2. LIST MODEL
/// The keyboard state of the activity feed or the Dictations list. Each screen keeps one and hands it
/// the order of its rows and the actions of the selected one.
@MainActor
@Observable
final class ActivityListModel {
    var selection: String?
    var scrollTarget: String?
    var panel = TranscriberActionPanelState()
    var toast: String?
    var expanded: Set<String> = []
    var deleteTarget: TimelineEntry?
    private var toastGeneration = 0

    func showToast(_ text: String) {
        toast = text
        toastGeneration &+= 1
        let generation = toastGeneration
        AccessibilityNotification.Announcement(text).post()
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(3))
            if toastGeneration == generation { toast = nil }
        }
    }

    func toggleDetails(_ id: String) {
        if expanded.contains(id) { expanded.remove(id) } else { expanded.insert(id) }
    }

    /// Runs an action from the panel or its key. One with choices opens its page instead.
    func run(_ action: TranscriberAction) {
        guard let action = panel.run(action) else { return }
        action.perform()
    }

    func togglePanel(chrome: MeetingsListChrome) {
        if panel.isOpen {
            panel.close()
        } else {
            chrome.chatPanelOpen = false
            panel.open()
        }
    }

    /// Answers a list key. The screen gets back true when the key was used. `restsUnmarked` is for
    /// a list that marks no row before a person moves there.
    func handle(
        _ command: TranscriberListCommand,
        focus: TranscriberKeyRouting.Focus,
        order: [String],
        root: [TranscriberActionSection],
        chrome: MeetingsListChrome,
        query: Binding<String>,
        restsUnmarked: Bool = false,
        runPrimary: (String) -> Void
    ) -> Bool {
        if TranscriberContextMenuCoordinator.isAnyOpen { return false }
        if panel.isOpen { return handlePanel(command, root: root, chrome: chrome) }
        let current = ActivityListLogic.effectiveSelection(selection, order: order)
        let outcome = ActivityKeyLogic.outcome(for: command, focus: focus, chatOpen: chrome.chatPanelOpen,
                                               hasQuery: !query.wrappedValue.isEmpty, hasRows: !order.isEmpty)
        switch outcome {
        case .moveUp, .moveDown:
            // From rest the first arrow chooses the first row instead of stepping past it.
            let start = restsUnmarked
                ? ActivityListLogic.chosenRow(selection, order: order, query: query.wrappedValue) : current
            let next = TranscriberListSelection.moved(start, in: order, by: outcome == .moveUp ? -1 : 1)
            selection = next
            scrollTarget = next
            return true
        case .runPrimary:
            guard let current else { return false }
            selection = current
            runPrimary(current)
            return true
        case .closeChat:
            chrome.closeChatPanel()
            return true
        case .clearQuery:
            query.wrappedValue = ""
            return true
        case .toggleChat:
            panel.close()
            chrome.toggleChatPanel()
            return true
        case .toggleActions:
            togglePanel(chrome: chrome)
            return true
        case .itemMenu:
            guard let current else { return false }
            selection = current
            scrollTarget = current
            return TranscriberSecondaryClickRegistry.shared.trigger(itemID: current)
        case .action(let shortcut):
            guard let action = TranscriberActionPanelLogic.action(for: shortcut, in: root) else { return false }
            run(action)
            return true
        case .ignore:
            return false
        }
    }

    private func handlePanel(_ command: TranscriberListCommand, root: [TranscriberActionSection], chrome: MeetingsListChrome) -> Bool {
        switch command {
        case .moveUp, .moveDown:
            panel.move(by: command == .moveUp ? -1 : 1, root: root)
            return true
        case .activate:
            let current = panel.selectedID(root: root)
            if let action = TranscriberActionPanelLogic.flattened(panel.visibleSections(root: root)).first(where: { $0.id == current }) {
                run(action)
            }
            return true
        case .escape:
            panel.back()
            return true
        case .itemMenu:
            return false
        case .shortcut(let shortcut):
            if shortcut == ActivityShortcuts.actions { panel.close(); return true }
            if shortcut == ActivityShortcuts.ask {
                panel.close()
                chrome.toggleChatPanel()
                return true
            }
            guard let action = TranscriberActionPanelLogic.action(for: shortcut, in: panel.currentSections(root: root)) else { return false }
            run(action)
            return true
        }
    }
}

// MARK: - 3. ROW
/// One activity as one line: the kind glyph, the text as the title, then app, kind and time on
/// the right, as a meetings row draws them, and its details below it when they are shown. A row
/// without a glyph, on the Dictations list, leads with its time instead.
struct ActivityRowView: View {
    let row: ActivityRow
    let entry: TimelineEntry
    let isSelected: Bool
    let isExpanded: Bool
    let controller: TranscriberController
    /// The row's panel actions, offered again on a right click.
    var menuActions: [TranscriberAction] = []
    let onSelect: () -> Void
    let onActivate: () -> Void
    var onMenuClose: () -> Void = {}
    /// Words of the activity search to mark in the row's title through the shared highlight.
    var highlightTerms: [String] = []
    /// Draws the caret that opens the row's whole text, for a list whose every row can open. On a
    /// list that mixes rows with and without details it needs `reservesCaretSlot` too.
    var showsCaret = false
    var onToggleDetails: () -> Void = {}
    /// Keeps the room of a caret on every row and draws the caret into it where there are details,
    /// so the time and length columns keep one x down a mixed list.
    var reservesCaretSlot = false
    /// Draws the row's line only while it stands whole, for a list that ends over "More below".
    /// What the row opens under its line is never hidden.
    var wholeOnly = false
    /// The drawn width of the line's trailing accessories, read while the row is open.
    @State private var lineEndWidth: CGFloat = 0
    @State private var isHoveringOpened = false

    /// The searched row's match count, or nil where nothing is counted.
    private var matchCount: Int? {
        row.fixedMatchCount.flatMap { $0 > 0 ? $0 : nil }
    }

    /// An open dictation with text, which stands whole in place of its cut line.
    private var showsOpenedText: Bool {
        isExpanded && row.kind == .dictation && !(row.text ?? "").isEmpty
    }

    private var lineTitle: String { showsOpenedText ? "" : row.title }

    /// A row that leads with its time stands empty once opened, so the text starts on that line.
    /// A row with a glyph ends in its time columns, which the text's trailing edge does not clear.
    private var opensOnItsLine: Bool { showsOpenedText && row.icon == nil }

    private var caret: TranscriberRowCaret? {
        guard showsCaret, row.hasDetails else { return nil }
        return TranscriberRowCaret(isExpanded: isExpanded, label: row.kind == .quill ? "conversation" : "full dictation") {
            onSelect()
            onToggleDetails()
        }
    }

    /// Where the open details start: under the row's text, past the time column or the glyph.
    static func detailsLeadingInset(hasIcon: Bool) -> CGFloat {
        let lead = hasIcon ? ActivityListComponentsMetrics.iconSide : TranscriberListMetrics.leadingTextWidth
        return rem(TranscriberListMetrics.rowInset + lead) + TranscriberTheme.spacing10
    }

    /// The room the open details leave at the trailing edge, clear of the app chip column.
    static func detailsTrailingInset(hasIcon: Bool) -> CGFloat {
        hasIcon ? ActivityListComponentsMetrics.detailsTrailingInset : ActivityListComponentsMetrics.appColumnRoom
    }

    /// The trailing inset of text that shares the row's line: the usual one, widened where the
    /// accessories reach further in, as a search's count moves the app chip.
    static func openedTrailingInset(base: CGFloat, endWidth: CGFloat, caretRoom: CGFloat) -> CGFloat {
        guard endWidth > 0 else { return base }
        return max(base, rem(TranscriberListMetrics.rowInset) + caretRoom + endWidth + TranscriberTheme.spacing8)
    }

    /// Asks the line for the width of its end only while text shares the line.
    private var endWidthReport: ((CGFloat) -> Void)? {
        guard opensOnItsLine else { return nil }
        return { lineEndWidth = $0 }
    }

    private var detailsLeadingInset: CGFloat {
        Self.detailsLeadingInset(hasIcon: row.icon != nil)
    }

    private var detailsTrailingInset: CGFloat {
        let base = Self.detailsTrailingInset(hasIcon: row.icon != nil)
        // A line that lost its accessories reports no new width, so the last one no longer holds.
        return opensOnItsLine && !accessories.isEmpty
            ? Self.openedTrailingInset(base: base, endWidth: lineEndWidth, caretRoom: caretRoom) : base
    }

    /// The accessories, with the empty columns that hold the match count's room.
    private var accessories: [TranscriberListAccessory] {
        row.accessories + (matchCount == nil ? [] : ActivityListLogic.matchCountRoom)
    }

    /// What the match count stands clear of at the row's end.
    private var caretRoom: CGFloat {
        caret == nil && !reservesCaretSlot ? 0 : rem(TranscriberListMetrics.caretHitSize) + TranscriberTheme.spacing10
    }

    var body: some View {
        // One set of children under either layout, so opening a row never rebuilds its line.
        let layout = opensOnItsLine
            ? AnyLayout(ZStackLayout(alignment: Alignment(horizontal: .leading,
                                                          vertical: .transcriberLeadingTextBaseline)))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
        layout {
            TranscriberListRow(
                icon: row.icon,
                title: lineTitle,
                titleHighlights: highlightTerms.isEmpty ? row.searchTerms : highlightTerms,
                titleMatchesWholeWords: matchCount != nil,
                leadingText: row.icon == nil ? ActivityListLogic.alignedTime(row.time) : nil,
                accessories: accessories,
                isSelected: isSelected,
                accessibilityHint: row.primary.label,
                caret: caret,
                reservesCaretSlot: reservesCaretSlot,
                drawsPlate: !opensOnItsLine,
                onEndWidthChange: endWidthReport,
                onSelect: onSelect,
                onActivate: onActivate
            )
            // The count stands in a fixed column inside the lit row, so every app chip keeps its
            // place while it changes from "1 match" to "12 matches". A click on it selects the row.
            .overlay(alignment: .trailing) {
                if let matchCount {
                    Text(TranscriberMatchCount.label(matchCount))
                        .font(TranscriberTheme.metadata())
                        .foregroundStyle(TranscriberTheme.listAsh)
                        .monospacedDigit()
                        .lineLimit(1)
                        .frame(width: rem(ActivityListLogic.matchCountColumnWidth), alignment: .trailing)
                        .padding(.trailing, rem(TranscriberListMetrics.rowInset) + caretRoom)
                        .allowsHitTesting(false)
                        .accessibilityLabel(TranscriberMatchCount.label(matchCount))
                }
            }
            .transcriberItemContextMenu(
                itemID: entry.id,
                title: row.title,
                sections: menuActions.isEmpty ? [] : [TranscriberActionSection(id: "activity", title: row.title, actions: menuActions)],
                isEnabled: !menuActions.isEmpty,
                onSelect: onSelect,
                onClose: onMenuClose
            )
            // The line alone: what it opens is drawn also while the window's edge cuts the line.
            .modifier(ActivityWholeLine(isOn: wholeOnly))
            if isExpanded {
                ActivityDetailsView(entry: entry, controller: controller)
                    .padding(.leading, detailsLeadingInset)
                    // The text ends before the app chip's column.
                    .padding(.trailing, detailsTrailingInset)
                    .padding(.top, opensOnItsLine ? 0 : TranscriberTheme.spacing8)
                    .padding(.bottom, TranscriberTheme.spacing8)
            }
        }
        // Text that starts on the line shares its plate, so the plate's edge never crosses the words.
        .background {
            if opensOnItsLine {
                TranscriberSelectionPlate(isSelected: isSelected, isHovering: isHoveringOpened)
            }
        }
        .onHover { isHoveringOpened = opensOnItsLine && $0 }
    }
}

/// Hides a row's line while the window's edge would cut it, only in a list that asks for it.
private struct ActivityWholeLine: ViewModifier {
    let isOn: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if isOn { content.modifier(SidebarWholeRow()) } else { content }
    }
}

// MARK: - 4. DETAILS
/// The full text, trace or conversation of a row, shown under it with Command-Y.
struct ActivityDetailsView: View {
    let entry: TimelineEntry
    let controller: TranscriberController

    var body: some View {
        switch entry {
        case .dictation(let record):
            DictationDetailView(record: record)
        case .cotypist(let record):
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                ForEach(Array(record.acceptances.enumerated()), id: \.offset) { _, acceptance in
                    (Text(acceptance.contextBefore).foregroundStyle(TranscriberTheme.textTertiary)
                        + Text(acceptance.text).foregroundStyle(TranscriberTheme.textPrimary).fontWeight(.semibold))
                        .font(TranscriberTheme.reading())
                        .lineSpacing(rem(ActivityListComponentsMetrics.readingLineSpacing))
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        case .quill(let record):
            QuillConversationDetail(record: record, loadConversation: { await controller.loadQuillConversation(id: record.id) })
        case .meeting:
            EmptyView()
        }
    }
}

/// Every exchange of a Quill conversation, loaded when it is shown.
struct QuillConversationDetail: View {
    let record: QuillConversationRecord
    let loadConversation: () async -> QuillConversationRecord?
    @State private var fullConversation: QuillConversationRecord?
    @State private var loadFailed = false
    @State private var copiedTurn: UUID?

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            if fullConversation == nil {
                Text(loadFailed ? "Conversation unavailable" : "Loading conversation…")
                    .font(TranscriberTheme.body()).foregroundStyle(TranscriberTheme.textSecondary)
            }
            ForEach(fullConversation?.turns ?? []) { turn in
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                    Text(turn.question ?? "Question transcript unavailable")
                        .font(TranscriberTheme.body()).foregroundStyle(TranscriberTheme.textSecondary)
                        .textSelection(.enabled)
                    TranscriberMarkdownResponse(turn.answer).font(TranscriberTheme.body())
                    Button {
                        NSPasteboard.general.clearContents()
                        if NSPasteboard.general.setString(turn.answer, forType: .string) { copiedTurn = turn.id }
                    } label: {
                        HStack(spacing: TranscriberTheme.spacing4) {
                            TranscriberIcon(copiedTurn == turn.id ? .check : .copy, size: TranscriberTheme.glyphMedium)
                            Text(copiedTurn == turn.id ? "Copied" : "Copy answer")
                        }
                        .font(TranscriberTheme.caption())
                        .frame(minHeight: TranscriberTheme.controlHeight)
                    }.buttonStyle(.transcriber(.quiet))
                }.padding(.vertical, TranscriberTheme.spacing4)
                if turn.id != fullConversation?.turns.last?.id { Divider() }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .task(id: QuillTimelineLoadKey(expanded: true, turnCount: record.turnCount, preview: record.turns)) {
            loadFailed = false
            let loaded = await loadConversation()
            guard !Task.isCancelled else { return }
            fullConversation = loaded
            loadFailed = loaded == nil
        }
        .chatTheme(TranscriberTheme.metrics.chatElements)
    }
}

// MARK: - 6. ROW ACTIONS
extension ActivityListModel {
    /// The panel actions of one row with what each does. `onOpen` opens a meeting;
    /// a delete waits for the confirmation of `activityDeleteConfirmation`.
    func actions(
        for row: ActivityRow,
        entry: TimelineEntry,
        controller: TranscriberController,
        onOpen: @escaping () -> Void
    ) -> [TranscriberAction] {
        ActivityActionLogic.items(for: row, entry: entry, isExpanded: expanded.contains(row.id),
                                  pasteDestination: controller.pasteDestinationName()).map { item in
            TranscriberAction(
                id: item.id.rawValue,
                title: item.title,
                symbol: item.symbol,
                shortcut: item.shortcut,
                role: item.isDestructive ? .destructive : .normal,
                isEnabled: item.isEnabled
            ) { [weak self] in
                self?.perform(item.id, row: row, entry: entry, controller: controller, onOpen: onOpen)
            }
        }
    }

    func perform(
        _ id: ActivityActionItem.ID,
        row: ActivityRow,
        entry: TimelineEntry,
        controller: TranscriberController,
        onOpen: () -> Void
    ) {
        switch id {
        case .open:
            onOpen()
        case .copy:
            if let text = row.text, !text.isEmpty {
                controller.copyToClipboard(text)
                showToast("Copied")
            }
        case .paste:
            if let text = row.text, !text.isEmpty { controller.pasteToFrontApp(text) }
        case .details:
            toggleDetails(row.id)
        case .copyTrace:
            if case .dictation(let record) = entry {
                controller.copyToClipboard(ComputerUseTraceFormatter.debugText(for: record))
                showToast("Trace copied")
            }
        case .delete:
            deleteTarget = entry
        }
    }

    /// Return on a row: copy its text or open it.
    func runPrimary(_ row: ActivityRow, entry: TimelineEntry, controller: TranscriberController, onOpen: () -> Void) {
        switch row.primary {
        case .open: perform(.open, row: row, entry: entry, controller: controller, onOpen: onOpen)
        case .copy: perform(.copy, row: row, entry: entry, controller: controller, onOpen: onOpen)
        }
    }

    /// Deletes the entry the confirmation asked about.
    func confirmDelete(controller: TranscriberController) {
        guard let entry = deleteTarget else { return }
        deleteTarget = nil
        switch entry {
        case .dictation(let record):
            controller.deleteDictation(id: record.id)
            showToast("Dictation deleted")
        case .cotypist(let record):
            controller.deleteCotypistSession(id: record.id)
            showToast("Removed from activity")
        case .quill(let record):
            controller.deleteQuillConversation(record)
            showToast("Conversation deleted")
        case .meeting:
            break
        }
    }
}

extension View {
    /// The confirmation every destructive row action waits for.
    func activityDeleteConfirmation(model: ActivityListModel, controller: TranscriberController) -> some View {
        let confirmation = model.deleteTarget.map(ActivityActionLogic.deleteConfirmation(for:))
        return alert(
            confirmation?.title ?? "Delete",
            isPresented: Binding(get: { model.deleteTarget != nil }, set: { if !$0 { model.deleteTarget = nil } })
        ) {
            Button(confirmation?.button ?? "Delete", role: .destructive) { model.confirmDelete(controller: controller) }
            Button("Cancel", role: .cancel) { model.deleteTarget = nil }
        } message: {
            Text(confirmation?.message ?? "")
        }
    }
}

// MARK: - 7. STATLINE CONTROLS
/// The date menu at the end of the gray line: a gray filter glyph while every date shows, and the
/// range's name once one is chosen, in an accent capsule on the statline and in a chip in a search row.
struct StatlineDateMenu<Filter: Hashable>: View {
    let filters: [Filter]
    let current: Filter
    let all: Filter
    /// True in the Meetings search row, where a chosen range wears the chip face of the
    /// controls beside it. The statline keeps its accent capsule.
    var showsChip = false
    /// False in the short form of a crowded row, where the words and the caret stand without the funnel.
    var showsGlyph = true
    let label: (Filter) -> String
    let onPick: (Filter) -> Void

    private var sections: [TranscriberActionSection] {
        [TranscriberActionSection(id: "date-range", actions: filters.map { filter in
            TranscriberAction(id: "date-\(String(describing: filter))", title: label(filter), symbol: "calendar",
                         mark: current == filter ? .on : .off) { onPick(filter) }
        }, kind: .radio)]
    }

    var body: some View {
        let narrowed = current != all
        TranscriberMenuTrigger(itemID: "statline.date-range", title: "Date range", sections: sections,
                          keepsSectionTitles: true, help: "Date range", variant: .list) {
            if narrowed && showsChip {
                // The search row face: funnel and words in the chip type, the caret drawn by the chip.
                HStack(spacing: TranscriberTheme.spacing6) {
                    if showsGlyph {
                        TranscriberTheme.menuLabelSymbol("line.3.horizontal.decrease",
                                                    ink: TranscriberTheme.textSecondary)
                            .font(TranscriberTheme.metadataRegular())
                    }
                    Text(label(current))
                        .font(TranscriberTheme.captionMedium())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .lineLimit(1)
                }
                .transcriberScopeChip()
            } else {
                HStack(spacing: TranscriberTheme.spacing4) {
                    TranscriberTheme.menuLabelSymbol("line.3.horizontal.decrease",
                                                ink: narrowed ? TranscriberTheme.accentText : TranscriberTheme.textSecondary)
                        .font(TranscriberTheme.metadataRegular())
                    if narrowed {
                        Text(label(current))
                            .font(TranscriberTheme.metadataRegular())
                    }
                }
                .foregroundStyle(narrowed ? TranscriberTheme.accentText : TranscriberTheme.textTertiary)
                .padding(.horizontal, narrowed ? TranscriberTheme.spacing8 : 0)
                .padding(.vertical, TranscriberTheme.spacing4)
                .background(narrowed ? TranscriberTheme.accent.opacity(TranscriberTheme.opacitySubtle) : Color.clear)
                .clipShape(Capsule())
            }
        }
        .fixedSize()
    }
}

// MARK: - 8. LOADING
/// The list's spinner while rows are on their way. It waits a moment, so a quick answer shows none.
struct ActivityLoadingView: View {
    let label: String
    @State private var isShown = false

    var body: some View {
        ProgressView()
            .transcriberSpinner()
            .opacity(isShown ? 1 : 0)
            .accessibilityLabel(label)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .task {
                try? await Task.sleep(for: .milliseconds(ActivityListComponentsMetrics.spinnerDelayMilliseconds))
                if !Task.isCancelled { isShown = true }
            }
    }
}

// MARK: - 10. ACTIVITY LIST COMPONENT METRICS
/// The open row's insets beside the shared theme spacing roles. The theme applies
/// the window zoom when it reads a length.
private enum ActivityListComponentsMetrics {
    static var detailsTrailingInset: CGFloat { rem(10) }
    /// The room of the app chip, the count and the caret at the end of a Dictations row.
    static var appColumnRoom: CGFloat { rem(140) }
    /// The side of a row's glyph, in plain points.
    static let iconSide: CGFloat = 15
    static let spinnerDelayMilliseconds = 300
    /// The extra space between the lines of an open row's full text.
    static let readingLineSpacing: CGFloat = 3
}
