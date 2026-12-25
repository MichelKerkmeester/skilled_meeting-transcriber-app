// ───────────────────────────────────────────────────────────────
// MODULE: Chat Popover Layout Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberCore
@testable import TranscriberApp

private enum ChatPopoverTestSources {
    static let appSources: [(name: String, text: String)] = {
        let folder = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("sources/native-app")
        let paths = (try? FileManager.default.subpathsOfDirectory(atPath: folder.path)) ?? []
        return paths.filter { $0.hasSuffix(".swift") }.sorted().compactMap { relative in
            guard let text = try? String(contentsOf: folder.appendingPathComponent(relative), encoding: .utf8) else { return nil }
            return (name: relative, text: text)
        }
    }()

    static func source(_ name: String) throws -> String {
        let folder = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("sources/native-app")
        return try String(contentsOf: folder.appendingPathComponent(name), encoding: .utf8)
    }
}

@MainActor
@Suite("Chat popover layout")
struct ChatPopoverLayoutTests {
    @Test("metrics scale at 67, 100 and 200 percent from one rem source")
    func metricsScaleWithZoom() {
        for factor in [CGFloat(0.67), 1, 2] {
            let metrics = ChatPopoverMetrics(scale: factor)
            #expect(abs(metrics.headerHeight - 44 * factor) < 0.001)
            #expect(abs(metrics.composerRowHeight - 44 * factor) < 0.001)
            #expect(abs(metrics.controlSize - 32 * factor) < 0.001)
            #expect(abs(metrics.sendButtonSize - 24 * factor) < 0.001)
            #expect(abs(metrics.composerMaximumHeight - 144 * factor) < 0.001)
            #expect(abs(metrics.composerEditorRowHeight - 36 * factor) < 0.001)
        }
        #expect(ChatPopoverMetrics.panelWidth == 560)
        #expect(ChatPopoverMetrics.userPillWidthRatio == 0.70)
        let fixed = ChatPopoverMetrics.fixed
        #expect(fixed.headerHeight == 44)
        #expect(fixed.composerRowHeight == 44)
        #expect(fixed.userPillMaximumWidth(in: 500) == 350)
    }

    @Test("the floating panel keeps 560 points and narrows to the visible column less a 16 point gutter")
    func panelWidthClampsToVisibleColumn() {
        let fixed = ChatPopoverMetrics.fixed
        #expect(fixed.panelWidth(visibleColumn: nil) == 560)
        #expect(fixed.panelWidth(visibleColumn: 1028) == 560)
        // The 520 point window minimum less the 196 point sidebar and its hairline.
        #expect(fixed.panelWidth(visibleColumn: 323) == 291)
        #expect(fixed.panelWidth(visibleColumn: 10) == 0)
        #expect(ChatPopoverMetrics(scale: 2).panelWidth(visibleColumn: 3000) == 1120)
    }

    @Test("header and composer are 44 point rows and controls are 32 and 24 points")
    func headerAndComposerHeights() {
        let metrics = ChatPopoverMetrics.fixed
        #expect(metrics.headerHeight == 44)
        #expect(metrics.headerVerticalPadding == 6)
        #expect(metrics.controlSize == 32)
        #expect(metrics.composerHeight(lines: 1) == 44)
        #expect(metrics.sendButtonSize == 24)
        #expect(metrics.messageColumnMaximumWidth == 752)
    }

    @Test("composer grows to six lines then scrolls inside the 144 point cap")
    func composerGrowsToSixLinesAndScrolls() {
        let metrics = ChatPopoverMetrics.fixed
        let one = metrics.composerHeight(lines: 1)
        let three = metrics.composerHeight(lines: 3)
        let six = metrics.composerHeight(lines: 6)
        let seven = metrics.composerHeight(lines: 7)
        #expect(one == 44)
        #expect(three > one)
        #expect(six > three)
        #expect(six <= 144)
        #expect(seven == six)
        #expect(metrics.composerHeight(lines: 40) == six)
        #expect(ChatPopoverMetrics.composerMaximumLines == 6)
    }

    @Test("title subtitle carries the model with thinking and hides the default scope")
    func titleAndSubtitleLines() {
        #expect(ChatPopoverMetrics.modelLine(model: "Claude Sonnet 4.6", thinking: "High") == "Claude Sonnet 4.6 · High")
        #expect(ChatPopoverMetrics.modelLine(model: "Gemma 4", thinking: nil) == "Gemma 4")
        #expect(ChatPopoverMetrics.scopeLine(defaultScope: true, label: "All saved meetings", dates: nil) == nil)
        #expect(ChatPopoverMetrics.scopeLine(defaultScope: false, label: "Launch", dates: nil) == "Launch")
        #expect(ChatPopoverMetrics.scopeLine(defaultScope: false, label: "Launch", dates: "1 Dec") == "Launch · 1 Dec")
        #expect(ChatPopoverMetrics.scopeLine(defaultScope: true, label: "All saved meetings", dates: "From 1 Dec") == "From 1 Dec")
    }

    @Test("a new chat's empty meeting choice and all saved meetings leave the title line unnamed")
    func defaultScopesDrawNothing() {
        #expect(ChatPopoverMetrics.scopeIsDefault(.all))
        #expect(ChatPopoverMetrics.scopeIsDefault(.meetings([])))
        #expect(!ChatPopoverMetrics.scopeIsDefault(.meetings([7])))
        #expect(!ChatPopoverMetrics.scopeIsDefault(.folder(3)))
        let newChat = ChatPopoverMetrics.scopeLine(defaultScope: ChatPopoverMetrics.scopeIsDefault(.meetings([])),
                                                   label: "Saved history", dates: nil)
        #expect(newChat == nil)
    }

    @Test("plus menu holds every action and the composer asks a question")
    func plusMenuAndPlaceholder() {
        #expect(ChatPopoverCopy.placeholder == "Ask a question…")
        #expect(ChatPopoverCopy.emptyChatsTitle == "What would you like to know?")
        #expect(ChatPopoverCopy.emptyChatsDetail == "Use @ to add a meeting or / to choose a skill.")
        #expect(ChatPopoverCopy.plusMenuTitles == ["Attach files…", "Choose meetings…", "@ Attach a meeting…", "Prepare a question…", "Skills…"])
        let view = (try? ChatPopoverTestSources.source("meeting-chat-view.swift")) ?? ""
        for title in ChatPopoverCopy.plusMenuTitles {
            #expect(view.contains(title), "plus menu is missing \(title)")
        }
        #expect(!view.contains("Saved history…"))
        #expect(view.contains("composerPlusMenu"))
    }

    @Test("menu labels the borderless style draw Phosphor glyphs through the template image helper")
    func borderlessMenuLabelsDrawGlyphs() throws {
        let view = try ChatPopoverTestSources.source("meeting-chat-view.swift")
        let plus = try #require(view.range(of: "private func composerPlusMenu"))
        let plusMenu = String(view[plus.lowerBound...].prefix(2_400))
        // The plus is a 24 point button that opens the Menu panel, and its label is a Phosphor glyph.
        #expect(plusMenu.contains("ChatComposerPlusLabel(size: metrics.plusButtonSize)"))
        #expect(!plusMenu.contains("TranscriberPhosphorIcon(.plus"))
        let chrome = try ChatPopoverTestSources.source("chat-popover-chrome.swift")
        // The plus draws through the shared menu icon label, which renders its glyph with TranscriberIcon.
        #expect(chrome.contains("TranscriberMenuIconLabel(size: size, icon: .plus)"))
        let menu = try ChatPopoverTestSources.source("design-system/organisms/item-context-menu.swift")
        let label = try #require(menu.range(of: "struct TranscriberMenuIconLabel"))
        #expect(String(menu[label.lowerBound...].prefix(600)).contains("TranscriberIcon(icon, size: TranscriberTheme.glyphSmall)"))
        #expect(chrome.contains("TranscriberIcon(.arrowUp, size: TranscriberTheme.glyphSmall)"))
        #expect(!chrome.contains(".opacity(canSend ? 1 : TranscriberTheme.opacityMedium)"))
    }

    @Test("a failed tool card draws its reason in the failure ink")
    func toolReasonInk() throws {
        let tool = try ChatPopoverTestSources.source("design-system/molecules/tool.swift")
        #expect(tool.contains("section(\"Input\", text: input, ink: TranscriberTheme.textPrimary)"))
        #expect(tool.contains("section(\"Output\", text: output, ink: TranscriberTheme.textPrimary)"))
        #expect(tool.contains("section(\"Error\", text: error, ink: TranscriberTheme.destructiveText)"))
        #expect(tool.contains(".foregroundStyle(ink)"))
    }

    @Test("a source passage centres its number and open arrow on the row")
    func sourcePassageRowCentre() throws {
        let passage = try ChatPopoverTestSources.source("design-system/molecules/source-passage.swift")
        #expect(passage.contains("HStack(alignment: .center, spacing: theme.spacing10)"))
    }

    @Test("streaming fade runs only while live and Reduce Motion removes it")
    func streamingFadeAndWaitingCopy() {
        #expect(ChatPopoverStreaming.shouldFade(isStreaming: true, reduceMotion: false))
        #expect(!ChatPopoverStreaming.shouldFade(isStreaming: false, reduceMotion: false))
        #expect(!ChatPopoverStreaming.shouldFade(isStreaming: true, reduceMotion: true))
        #expect(ChatPopoverStreaming.usesWaitingPhrases(phase: "Writing answer"))
        #expect(ChatPopoverStreaming.usesWaitingPhrases(phase: "Preparing answer"))
        #expect(!ChatPopoverStreaming.usesWaitingPhrases(phase: "Searching meetings"))
        #expect(!ChatPopoverStreaming.usesWaitingPhrases(phase: "Finding meeting context"))
        #expect(ChatPopoverMetrics.pendingPhase("", turnIsFinding: true) == "Finding meeting context")
        #expect(ChatPopoverMetrics.pendingPhase("", turnIsFinding: false) == "Writing answer")
        #expect(ChatPopoverMetrics.pendingPhase("Reading meeting", turnIsFinding: false) == "Reading meeting")
        let chrome = (try? ChatPopoverTestSources.source("chat-popover-chrome.swift")) ?? ""
        #expect(chrome.contains("shouldFade(isStreaming: isStreaming, reduceMotion: reduceMotion)"))
        #expect(chrome.contains("accessibilityReduceMotion"))
        // The fade runs down the foot of the answer, never across the start of every line.
        #expect(!chrome.contains("startPoint: .leading"))
        let view = (try? ChatPopoverTestSources.source("meeting-chat-view.swift")) ?? ""
        #expect(view.contains(".chatStreamingFade(isStreaming: pending && isActiveTurn)"))
        #expect(!view.contains("ChatMessageView(role: .assistant, isStreaming"))
    }

    @Test("pending turns never replace a real tool phase with waiting copy")
    func pendingPhasesStayReal() {
        for phase in ["Finding meeting context", "Searching meetings", "Reading meeting", "Checking sources", "Retrying answer format"] {
            #expect(!ChatPopoverStreaming.usesWaitingPhrases(phase: phase))
        }
    }

    @Test("the panel draws one frame and shares the header, message and composer views")
    func panelSingleFrameAndSharedChrome() throws {
        let view = try ChatPopoverTestSources.source("meeting-chat-view.swift")
        let chrome = try ChatPopoverTestSources.source("chat-popover-chrome.swift")
        let metrics = try ChatPopoverTestSources.source("chat-popover-metrics.swift")
        #expect(metrics.contains("struct ChatPopoverMetrics"))
        #expect(chrome.contains("struct ChatHeaderBar"))
        #expect(chrome.contains("struct ChatMessageView"))
        #expect(chrome.contains("struct ChatComposerBar"))
        #expect(chrome.contains("struct ChatHistorySidebar"))
        #expect(view.contains("ChatHeaderBar("))
        #expect(view.contains("ChatMessageView("))
        #expect(view.contains("ChatComposerBar("))
        #expect(!view.contains("TranscriberMessage("))
        #expect(!view.contains("private var pageBar"))
        #expect(!view.contains("private var pageFooter"))
        #expect(!view.contains("private var pageBarDivider"))
        #expect(!view.contains(".padding(.horizontal, docked && expanded ? rem(16) : 0)"))
        #expect(!view.contains(".padding(.vertical, docked && expanded ? rem(12) : 0)"))
        #expect(!view.contains(".clipShape(RoundedRectangle(cornerRadius: docked && expanded ? rem(20) : 0))"))
        let metricsUses = view.components(separatedBy: "ChatPopoverMetrics").count - 1
        #expect(metricsUses > 0)
    }

    @Test("every accessibility identifier is kept and the composer label stays")
    func accessibilityIdentifiersStay() throws {
        #expect(ChatPopoverIdentifiers.kept == [
            "chat.historyTasks", "chat.skillSuggestions", "chat.search",
            "meeting-chat-scope", "meeting-chat-attach-files",
            "meeting-chat-mention-suggestions", "meeting-chat-send",
        ])
        let surfaces = (try ChatPopoverTestSources.source("chat-popover-chrome.swift"))
            + "\n" + (try ChatPopoverTestSources.source("meeting-chat-view.swift"))
            + "\n" + (try ChatPopoverTestSources.source("chat-settings-inspector.swift"))
        for name in ["historyTasks", "skillSuggestions", "search", "scope", "attachFiles", "mentionSuggestions", "send"] {
            #expect(surfaces.contains("ChatPopoverIdentifiers.\(name)"), "identifier \(name) is not applied to a control")
        }
        let view = try ChatPopoverTestSources.source("meeting-chat-view.swift")
        let inspector = try ChatPopoverTestSources.source("chat-settings-inspector.swift")
        #expect(inspector.contains(".accessibilityIdentifier(ChatPopoverIdentifiers.scope)"))
        #expect(!view.contains(".accessibilityIdentifier(ChatPopoverIdentifiers.scope)"))
        let combined = surfaces + "\n" + (try ChatPopoverTestSources.source("chat-popover-metrics.swift"))
        #expect(combined.contains("Question about saved meetings. Type @ to attach a meeting or / to choose a skill."))
        #expect(combined.contains("accessibilityAddTraits(.isHeader)"))
        // VoiceOver reads key names as words; the tooltips keep the key caps.
        #expect(ChatPopoverCopy.sendLabel == "Send question, Command Return")
        #expect(ChatPopoverCopy.stopLabel == "Stop answer, Escape")
        #expect(!ChatPopoverCopy.sendLabel.contains("⌘"))
        #expect(ChatPopoverCopy.sendHelp.contains("⌘↵"))
        #expect(ChatPopoverCopy.sendHelp.contains("↵"))
        #expect(ChatPopoverCopy.composerHint == ChatPopoverCopy.sendKeyDescription)
        #expect(ChatPopoverCopy.sendHelp.contains(ChatPopoverCopy.sendKeyDescription))
    }

    @Test("a fresh draft clears the history selection and deleting the active chat returns to a clean draft")
    @MainActor
    func draftClearsHistorySelection() async throws {
        let now = Date(timeIntervalSince1970: 1_760_000_000)
        let session = MeetingChatSession(id: UUID(), title: "Quarterly planning follow-ups", scope: .init(),
                                         createdAt: now, updatedAt: now, contextStartOrdinal: 0)
        let item = ChatIndexLogic.itemID(session.id)
        #expect(ChatIndexLogic.effectiveSelection(nil, order: [item]) == nil)
        #expect(ChatIndexLogic.effectiveSelection("chat:gone", order: [item]) == nil)
        #expect(ChatIndexLogic.effectiveSelection(item, order: [item]) == item)
        let chrome = try ChatPopoverTestSources.source("chat-popover-chrome.swift")
        #expect(chrome.contains("coordinator.selectedSessionID.map(ChatIndexLogic.itemID)"))
        #expect(chrome.contains(".onChange(of: coordinator.selectedSessionID)"))
        #expect(chrome.contains("index.selection = id.map(ChatIndexLogic.itemID)"))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("chat-draft-\(UUID())")
        defer { try? FileManager.default.removeItem(at: directory) }
        let db = directory.appendingPathComponent("test.db")
        try DictationStore(databaseURL: db).migrateIfNeeded()
        let chats = MeetingChatStore(databaseURL: db)
        let saved = try chats.createSession(scope: .init(selection: .meetings([])), title: "Saved chat")
        let coordinator = MeetingChatCoordinator(databaseURL: db)
        coordinator.selectChat(id: saved.id)
        #expect(coordinator.selectedSessionID == saved.id)
        coordinator.startDraft()
        #expect(coordinator.selectedSessionID == nil)
        coordinator.selectChat(id: saved.id)
        await coordinator.deleteChat(id: saved.id)
        #expect(coordinator.selectedSessionID == nil)
    }

    @Test("history rows put message count and time on a secondary line under the title")
    func historyMetaSitsBelowTitle() {
        let date = Date(timeIntervalSince1970: 1_760_000_000)
        let line = ChatIndexLogic.metaLine(messages: 2, updatedAt: date, pending: nil,
                                           locale: Locale(identifier: "en_150"),
                                           timeZone: TimeZone(identifier: "Europe/Amsterdam")!)
        #expect(line.hasPrefix("2 messages · "))
        #expect(line.count == "2 messages · 09:33".count || line.contains(":"))
        #expect(!line.contains("Oct") && !line.contains("October"))
        let row = try? ChatPopoverTestSources.source("design-system/molecules/list-row.swift")
        #expect(row?.contains("metaLine") == true)
        #expect(row?.contains("TranscriberTheme.metadata()") == true)
        #expect(row?.contains("var titleWeight: Font.Weight = .medium") == true)
        #expect(row?.contains("weight: titleWeight") == true)
        #expect(row?.contains("weight: .semibold") == false)
        let chrome = try? ChatPopoverTestSources.source("chat-popover-chrome.swift")
        #expect(chrome?.contains("metaLine: ChatIndexLogic.metaLine") == true)
        #expect(chrome?.contains("titleWeight: .semibold") == true)
        #expect(chrome?.contains("accessories: ChatIndexLogic.accessories") == false)
        #expect(chrome?.contains("barHeight: TranscriberChatLayout.historyFooterHeight") == true)
        let layout = try? ChatPopoverTestSources.source("chat-index-layout.swift")
        #expect(layout?.contains("static func accessories") == false)
        let bar = try? ChatPopoverTestSources.source("design-system/organisms/action-bar.swift")
        #expect(bar?.contains("var barHeight: CGFloat = TranscriberActionBar.height") == true)
    }

    @Test("an empty library and a search with no matches show different copy")
    func historyEmptyLibraryDiffersFromNoMatch() {
        #expect(ChatPopoverCopy.sidebarEmptyLine == "No chats yet")
        #expect(ChatPopoverCopy.noMatchTitle == "No matching chats")
        #expect(ChatPopoverCopy.noMatchDetail == "Try another search")
        #expect(ChatPopoverCopy.emptyChatsTitle == "What would you like to know?")
        #expect(!ChatPopoverCopy.sidebarEmptyLine.contains("What would"))
        let chrome = try? ChatPopoverTestSources.source("chat-popover-chrome.swift")
        #expect(chrome?.contains("coordinator.sessions.isEmpty") == true)
        #expect(chrome?.contains("state.sections.isEmpty") == true)
        #expect(chrome?.contains("ChatPopoverCopy.sidebarEmptyLine") == true)
        #expect(chrome?.contains("ChatPopoverCopy.noMatchTitle") == true)
        let view = try? ChatPopoverTestSources.source("meeting-chat-view.swift")
        #expect(view?.contains("ChatPopoverCopy.emptyChatsTitle") == true)
        #expect(view?.contains("ChatPopoverCopy.emptyChatsDetail") == true)
    }

    @Test("Escape closes find first, then stops the answer, keeps the partial text and returns focus to the draft")
    func escapeClosesFindThenStopsAndKeepsPartial() {
        let model = ChatWindowModel()
        model.findIsOpen = true
        model.inspectorIsOpen = true
        #expect(model.escapeAction(isAnswering: true) == .closeFind)
        model.findIsOpen = false
        #expect(model.escapeAction(isAnswering: true) == .closeInspector)
        model.inspectorIsOpen = false
        #expect(model.escapeAction(isAnswering: true) == .stopAnswer)
        #expect(ChatPopoverCopy.stopTitle == "Stop")
        let view = (try? ChatPopoverTestSources.source("meeting-chat-view.swift")) ?? ""
        #expect(view.contains("if isFinding { closeFind(); return true }"))
        #expect(view.contains("case .stopAnswer: coordinator.stop(); focusComposer(); return true"))
        let chrome = (try? ChatPopoverTestSources.source("chat-popover-chrome.swift")) ?? ""
        #expect(chrome.contains("Text(ChatPopoverCopy.stopTitle)"))
    }

    @Test("dimmed controls read as unavailable while an answer streams")
    func dimmedControlsReadUnavailable() {
        #expect(ChatPopoverMetrics.dimmedControlHint(isStreaming: true) == "Unavailable while an answer streams")
        #expect(ChatPopoverMetrics.dimmedControlHint(isStreaming: false) == nil)
        let view = (try? ChatPopoverTestSources.source("meeting-chat-view.swift")) ?? ""
        #expect(view.contains("ChatPopoverMetrics.dimmedControlHint(isStreaming: coordinator.isBusy)"))
        #expect(view.contains(".disabled(coordinator.isBusy || coordinator.isUpdatingChat)"))
        #expect(view.contains("footerControlsDisabled"))
    }

    @Test("the composer drops the empty-state glyph at 202 points before shrinking its 44 point row")
    func composerDropsGlyphAtMinimumHeight() {
        #expect(!ChatPopoverMetrics.fixed.emptyStateShowsGlyph(availableHeight: 202))
        #expect(ChatPopoverMetrics.fixed.emptyStateShowsGlyph(availableHeight: 240))
        #expect(ChatPopoverMetrics.fixed.emptyStateShowsGlyph(availableHeight: 313))
        // Guards a glyph that stayed down to 147 points at 150 percent: 303 drawn points are 202.
        #expect(!ChatPopoverMetrics(scale: 1.5).emptyStateShowsGlyph(availableHeight: 303))
        #expect(ChatPopoverMetrics(scale: 1.5).emptyStateShowsGlyph(availableHeight: 330))
        #expect(ChatPopoverMetrics.fixed.composerHeight(lines: 1) == 44)
        #expect(ChatPopoverCopy.composerHint == ChatPopoverCopy.sendKeyDescription)
        let view = (try? ChatPopoverTestSources.source("meeting-chat-view.swift")) ?? ""
        #expect(view.contains("metrics.emptyStateShowsGlyph(availableHeight: surfaceHeight)"))
        let empty = (try? ChatPopoverTestSources.source("design-system/molecules/empty-state.swift")) ?? ""
        #expect(empty.contains("showsGlyph"))
    }

    /// Guards a fixed 440 point "/" list that pushes past a narrow column or stops short of the field.
    @Test("the slash list takes the composer's width")
    func slashListFitsTheComposer() {
        let metrics = ChatPopoverMetrics.fixed
        #expect(metrics.slashListWidth(room: 0, offered: 396) == TranscriberListMetrics.describedPanelWidth)
        // A grown measure is capped by the column the composer offers, so the list never widens it.
        #expect(metrics.slashListWidth(room: 700, offered: 396) == 396)
        // A 420 point column less the composer's two 12 point sides.
        #expect(metrics.slashListWidth(room: 396, offered: 396) == 396)
        // The room is in drawn points and the width in unzoomed ones, so 200 percent scales once.
        #expect(ChatPopoverMetrics(scale: 2).slashListWidth(room: 792, offered: 396) == 396)
        #expect(!ChatPopoverMetrics.slashListShowsReviewNote(width: 396))
        #expect(ChatPopoverMetrics.slashListShowsReviewNote(width: 428))
        // Below the foot's natural width the note leaves whole instead of being cut mid-word.
        #expect(!ChatPopoverMetrics.slashListShowsReviewNote(width: 427))
        #expect(ChatPopoverMetrics.slashListShowsReviewNote(width: 428))
        let view = (try? ChatPopoverTestSources.source("meeting-chat-view.swift")) ?? ""
        #expect(view.contains("slashListWidth(room: slashRoom, offered: slashOfferedWidth)"))
        #expect(view.components(separatedBy: ".padding(.leading, TranscriberTheme.spacing12)").count == 3)
        #expect(view.components(separatedBy: ".padding(.trailing, TranscriberTheme.spacing8)").count == 3)
        #expect(view.contains(".fixedSize()\n                }\n                Spacer(minLength: 0)"))
        #expect(!view.contains("width: TranscriberListMetrics.describedPanelWidth,\n            header: header"))
    }

    /// Guards a list of 364 points that pushes the header off a window of 420, or off one of 720 at
    /// 150 percent, and a list that opens on half a row.
    @Test("the slash and mention lists stay under the header and show two whole rows at the least")
    func suggestionsFitTheWindow() throws {
        let metrics = ChatPopoverMetrics.fixed
        let smallest = try #require(metrics.suggestionMaximumHeight(
            windowHeight: ChatPopoverMetrics.minimumWindowHeight, belowList: 44, isFinding: false))
        let drawn = smallest + ChatPopoverMetrics.suggestionExtraHeight
        #expect(44 + ChatPopoverMetrics.suggestionTopGap + drawn + 6 + 44 + 8 + 12 <= ChatPopoverMetrics.minimumWindowHeight)
        // The same window at 150 percent gives the same unzoomed room.
        #expect(ChatPopoverMetrics(scale: 1.5).suggestionMaximumHeight(windowHeight: 630, belowList: 66, isFinding: false) == smallest)
        let roomy = metrics.suggestionMaximumHeight(windowHeight: 900, belowList: 44, isFinding: false)
        #expect(roomy == TranscriberListMetrics.actionPanelScrollCap)
        // Rows, foot and the More line at the floor.
        let list = TranscriberActionPanelLogic.listHeight(
            maximumHeight: ChatPopoverMetrics.suggestionMinimumHeight, showsFilterField: false, hasBackRow: false, hasPreview: false,
            footerReserved: TranscriberListMetrics.actionPanelFooterHeight + TranscriberListMetrics.actionPanelHairline)
        let row = TranscriberListMetrics.actionPanelTwoLineRowHeight, pad = TranscriberListMetrics.actionPanelPadding
        let fit = TranscriberActionPanelLogic.listFit(edges: (1...6).map { pad + CGFloat($0) * row }, cap: list)
        #expect(fit.continues && fit.rowsHeight == pad + 2 * row)
        #expect(metrics.suggestionMaximumHeight(windowHeight: 200, belowList: 44, isFinding: false) == ChatPopoverMetrics.suggestionMinimumHeight)
        #expect(metrics.suggestionMaximumHeight(windowHeight: 0, belowList: 44, isFinding: false) == nil)
        let view = try ChatPopoverTestSources.source("meeting-chat-view.swift")
        #expect(view.components(separatedBy: "maximumHeight: suggestionMaximumHeight").count == 3)
    }

    /// Guards a history column that cuts the title, the rows and the composer of a small window.
    @Test("the history gives way under the reading column's minimum and the docking step stays one step")
    func historyGivesWayInANarrowWindow() throws {
        // The recent chats menu takes the column's place, with the open chat's rename and delete.
        let view = try ChatPopoverTestSources.source("meeting-chat-view.swift")
        #expect(view.contains("sections += historyActions(chat)"))
        let metrics = ChatPopoverMetrics.fixed
        #expect(metrics.overlayHidesHistory(surface: .window, width: 520, inspectorOpen: false))
        #expect(metrics.overlayHidesHistory(surface: .window, width: 619, inspectorOpen: false))
        #expect(!metrics.overlayHidesHistory(surface: .window, width: 620, inspectorOpen: false))
        #expect(!metrics.historyGivesWay(width: 0))
        #expect(ChatPopoverMetrics(scale: 1.5).historyGivesWay(width: 929))
        #expect(!ChatPopoverMetrics(scale: 1.5).historyGivesWay(width: 930))
        // One point apart, the two widths differ by the docking step and nothing else.
        #expect(metrics.inspectorDocks(surface: .window, width: 988))
        #expect(!metrics.inspectorDocks(surface: .window, width: 987))
        #expect(!metrics.overlayHidesHistory(surface: .window, width: 988, inspectorOpen: true))
        #expect(metrics.overlayHidesHistory(surface: .window, width: 987, inspectorOpen: true))
        // The side column and the side panel narrow with the window and keep their full widths.
        #expect(metrics.historyWidth(window: 1225) == 268)
        #expect(metrics.historyWidth(window: 720) == 200)
        #expect(metrics.inspectorWidth(surface: 1225) == 344)
        #expect(metrics.inspectorWidth(surface: 988) == 296)
        #expect(metrics.inspectorWidth(surface: 720) == 284)
        #expect(ChatPopoverMetrics(scale: 1.5).inspectorWidth(surface: 1482) == 445)
        // Docked at the step, the two fluid columns still leave the reading column its minimum.
        let reading = 988 - metrics.historyWidth(window: 988) - metrics.inspectorWidth(surface: 988)
        #expect(reading >= TranscriberChatLayout.conversationMinimumWidth)
    }

    /// Guards an empty state that keeps its height under an open list and pushes the composer out.
    @Test("the empty chat gives up whole parts to the composer")
    func emptyChatGivesWayToTheComposer() throws {
        let view = try ChatPopoverTestSources.source("meeting-chat-view.swift")
        #expect(view.contains("ViewThatFits(in: .vertical) {"))
        #expect(view.contains("emptyChat(showsGlyph: false, showsQuestions: false, showsDetail: false)\n                    .padding(.vertical, TranscriberTheme.spacing16)\n                Color.clear"))
        #expect(view.components(separatedBy: ".padding(.vertical, TranscriberTheme.spacing16)").count == 5)
        #expect(view.contains(".frame(minHeight: 0, maxHeight: .infinity, alignment: .top)"))
    }

    /// Guards a composer that spans a window of 1440 while its messages stay in the middle.
    @Test("the composer and its lists end 12 points outside the message text in every window")
    func composerKeepsTheColumn() {
        for metrics in [ChatPopoverMetrics.fixed, ChatPopoverMetrics(scale: 1.5)] {
            let text = metrics.messageColumnMaximumWidth - 2 * metrics.messagePadding
            #expect(metrics.composerMaximumWidth - text == 2 * metrics.composerHorizontalPadding)
            #expect(metrics.composerFieldHorizontalInset == metrics.rem(14))
            #expect(metrics.composerFieldVerticalInset == metrics.rem(4))
        }
    }

    /// Guards an error that says what is wrong and leaves the person to find the page that repairs it.
    @Test("a chat error leads to its repair")
    @MainActor
    func errorsLeadToTheirRepair() throws {
        #expect(ChatNoticeRepair.repair(for: ChatPopoverCopy.connectProvider) == .openSettings)
        #expect(ChatNoticeRepair.repair(for: MeetingChatScopePolicy.invalidDatesMessage) == .chooseMeetings)
        #expect(ChatNoticeRepair.repair(for: "Something else happened.") == nil)
        #expect(ChatNoticeRepair.repair(for: MeetingChatCoordinator.emptyScopeMessage) == .chooseMeetings)
        #expect(ChatNoticeRepair.repair(for: MeetingChatCoordinator.historyReadError) == .reload)
        let view = try ChatPopoverTestSources.source("meeting-chat-view.swift")
        #expect(view.contains("coordinator.errorMessage = ChatPopoverCopy.connectProvider"))
        #expect(view.contains("TranscriberButtonLabel(ChatPopoverCopy.tryAgain)"))
    }

    /// Guards a new chat with nothing to click, and buttons that push the composer off a short window.
    @Test("a new chat offers the four prepared questions and drops them before its title")
    func emptyChatOffersPreparedQuestions() {
        let metrics = ChatPopoverMetrics.fixed
        #expect(MeetingChatQuickAction.allCases.map(\.label) == ["My next steps", "Decisions", "Draft follow-up", "Weekly recap"])
        #expect(metrics.emptyStateShowsQuestions(availableHeight: ChatPopoverMetrics.defaultWindowHeight))
        #expect(metrics.emptyStateShowsQuestions(availableHeight: ChatPopoverMetrics.minimumWindowHeight))
        #expect(!metrics.emptyStateShowsQuestions(availableHeight: 313))
        // The glyph is still there when the questions have already left.
        #expect(ChatPopoverMetrics.fixed.emptyStateShowsGlyph(availableHeight: 313))
        // At 200 percent the same buttons need twice the height.
        #expect(!ChatPopoverMetrics(scale: 2).emptyStateShowsQuestions(availableHeight: 620))
        let view = (try? ChatPopoverTestSources.source("meeting-chat-view.swift")) ?? ""
        #expect(view.contains("metrics.emptyStateShowsQuestions(availableHeight: surfaceHeight)"))
        #expect(view.contains("prepare(action, name: appState.config.userName)"))
        #expect(view.contains("ChatQuestionGridLayout(spacing: TranscriberTheme.spacing8)"))
        // Guards three buttons and one below them, and rows of two with ragged widths.
        #expect(ChatQuestionGridLayout.columns(count: 4, widest: 116, spacing: 8, width: 420) == 2)
        #expect(ChatQuestionGridLayout.columns(count: 4, widest: 116, spacing: 8, width: 200) == 1)
        #expect(ChatQuestionGridLayout.columns(count: 4, widest: 116, spacing: 8, width: nil) == 4)
        // Guards four buttons crowded into one row of the default window, whose column offers 488
        // points. One row needs 160 for each, at every zoom.
        let minimum = metrics.questionRowColumnMinimum
        #expect(minimum == 160)
        #expect(ChatQuestionGridLayout.columns(count: 4, widest: 116, spacing: 8, width: 488, rowColumnMinimum: minimum) == 2)
        #expect(ChatQuestionGridLayout.columns(count: 4, widest: 116, spacing: 8, width: 663, rowColumnMinimum: minimum) == 2)
        #expect(ChatQuestionGridLayout.columns(count: 4, widest: 116, spacing: 8, width: 664, rowColumnMinimum: minimum) == 4)
        let zoomed = ChatPopoverMetrics(scale: 1.5)
        #expect(ChatQuestionGridLayout.columns(count: 4, widest: 174, spacing: 12, width: 732,
                                               rowColumnMinimum: zoomed.questionRowColumnMinimum) == 2)
        // The size the row answered with holds the choice, so placing asks no minimum again.
        #expect(ChatQuestionGridLayout.columns(count: 4, widest: 116, spacing: 8, width: 488.5) == 4)
        #expect(ChatQuestionGridLayout.columns(count: 4, widest: 116, spacing: 8, width: 240.5) == 2)
    }

    /// Guards settings laid over a reading area that keeps its full brightness, one point under the
    /// docking width, and a history rule that steps at another width than the scrim.
    @Test("one point under the docking width the scrim lies over the reading area")
    func scrimStepsWithTheDockingWidth() throws {
        for metrics in [ChatPopoverMetrics.fixed, ChatPopoverMetrics(scale: 1.5)] {
            let dock = metrics.rem(ChatPopoverMetrics.inspectorDockMinimumWidth)
            #expect(!metrics.showsInspectorScrim(surface: .window, width: dock, inspectorOpen: true))
            #expect(metrics.showsInspectorScrim(surface: .window, width: dock - metrics.scale, inspectorOpen: true))
            #expect(!metrics.showsInspectorScrim(surface: .window, width: dock - metrics.scale, inspectorOpen: false))
            #expect(metrics.showsInspectorScrim(surface: .panel, width: dock, inspectorOpen: true))
        }
        #expect(ChatPopoverMetrics.fixed.showsInspectorScrim(surface: .window, width: 987, inspectorOpen: true))
        #expect(!ChatPopoverMetrics.fixed.showsInspectorScrim(surface: .window, width: 988, inspectorOpen: true))
        let view = try ChatPopoverTestSources.source("meeting-chat-view.swift")
        #expect(view.contains("metrics.showsInspectorScrim(surface: surface, width: effectiveSurfaceWidth,"))
        // The window hands the chat the width its own history rule reads, from the first frame.
        let window = try ChatPopoverTestSources.source("chat-window-controller.swift")
        #expect(window.contains("overlayHidesHistory(surface: .window, width: proxy.size.width"))
        #expect(window.contains("hostWidth: proxy.size.width"))
        // A view rebuilt after Terminal says its inspector is closed, so the history comes back.
        #expect(view.contains("onInspectorOpenChange?(showInspector)"))
        #expect(view.contains("onFindOpenChange?(isFinding)"))
    }

    /// Guards a floating panel that runs out of a low window.
    @Test("the floating panel's conversation gives way to the window it stands in")
    func floatingPanelStaysInsideItsWindow() throws {
        let metrics = ChatPopoverMetrics.fixed
        // 420 less 6 under the card, 6 inside it at each end and the 16 point margin.
        let room = metrics.floatingPanelMaximumHeight(windowHeight: 420, belowPanel: 6)
        #expect(room == 386)
        #expect(metrics.floatingConversationHeight(usual: 260, panelMaximum: room, aroundConversation: 100) == 260)
        #expect(metrics.floatingConversationHeight(usual: 260, panelMaximum: room, aroundConversation: 180) == 206)
        #expect(metrics.floatingConversationHeight(usual: 260, panelMaximum: 100, aroundConversation: 180) == 0)
        #expect(metrics.floatingConversationHeight(usual: 260, panelMaximum: nil, aroundConversation: 180) == 260)
        // The zoom scales the card's room and the margin once.
        #expect(ChatPopoverMetrics(scale: 1.5).floatingPanelMaximumHeight(windowHeight: 630, belowPanel: 9) == 579)
        let view = try ChatPopoverTestSources.source("meeting-chat-view.swift")
        #expect(view.contains("floatingConversationHeight : nil"))
    }

    /// Guards a low Terminal page that rests on half a button, and answer lengths that stay put
    /// while the words around them zoom.
    @Test("a low Terminal page rests on whole parts and an answer's lengths follow the zoom")
    func lowPagesAndAnswerLengths() throws {
        let terminal = try ChatPopoverTestSources.source("agent-terminal-screen.swift")
        #expect(terminal.contains("TranscriberActionPanelLogic.listFit(edges: edges"))
        #expect(terminal.contains("TranscriberActionPanelMore()"))
        #expect(terminal.contains("TranscriberListMetrics.actionPanelFadeHeight"))
        let answer = try ChatPopoverTestSources.source("design-system/organisms/markdown-response.swift")
        for length in ["lineSpacing", "quoteBarWidth", "quoteInset"] {
            #expect(answer.contains("theme.metric(Self.\(length))"))
        }
    }

    @Test("streaming first tokens, cancellation, retry and Reduce Motion stay honest")
    func streamingStatesHonorReduceMotion() {
        #expect(ChatPopoverStreaming.shouldFade(isStreaming: true, reduceMotion: false))
        #expect(!ChatPopoverStreaming.shouldFade(isStreaming: true, reduceMotion: true))
        #expect(ChatPopoverStreaming.usesWaitingPhrases(phase: "Writing answer"))
        let view = (try? ChatPopoverTestSources.source("meeting-chat-view.swift")) ?? ""
        #expect(view.contains("if reduceMotion"))
        #expect(view.contains("MeetingChatWaitingLabel"))
        let coordinator = (try? ChatPopoverTestSources.source("meeting-chat-coordinator.swift")) ?? ""
        #expect(coordinator.contains("func stop()"))
        #expect(coordinator.contains("func retry("))
    }

    @Test("find in chat searches the open conversation and wraps to its hits")
    func findInChat() {
        func turn(_ question: String, _ answer: String?) -> MeetingChatTurn {
            MeetingChatTurn(id: UUID(), sessionID: UUID(), ordinal: 0, question: question, scope: .init(), state: .completed,
                            originalAnswer: answer, editableDraft: nil, citations: [], provider: "test", model: "test",
                            error: nil, coverage: nil)
        }
        let first = turn("What is the budget split?", "The budget waits for next week.")
        let second = turn("When is launch?", "Friday, once the budget is signed.")
        #expect(ChatPopoverFind.matchingTurnIDs(turns: [first, second], query: "split") == [first.id])
        #expect(ChatPopoverFind.matchingTurnIDs(turns: [first, second], query: "BUDGET") == [first.id, second.id])
        // Every word must match, in the question or the answer.
        #expect(ChatPopoverFind.matchingTurnIDs(turns: [first, second], query: "budget launch") == [second.id])
        #expect(ChatPopoverFind.matchingTurnIDs(turns: [first, second], query: "split launch").isEmpty)
        #expect(ChatPopoverFind.matchingTurnIDs(turns: [first, second], query: "lanterns").isEmpty)
        #expect(ChatPopoverFind.matchingTurnIDs(turns: [first, second], query: "   ").isEmpty)
        #expect(ChatPopoverFind.next(after: nil, in: [first.id, second.id]) == first.id)
        #expect(ChatPopoverFind.next(after: first.id, in: [first.id, second.id]) == second.id)
        #expect(ChatPopoverFind.next(after: second.id, in: [first.id, second.id]) == first.id)
    }

    @Test("find uses the shared search highlight in its questions and answers")
    func findUsesSharedHighlight() {
        let answer = MeetingChatView.attributedAnswer("The **budget** waits and Budget review follows.", citations: [])
        let terms = TranscriberSearchHighlightLogic.terms(in: "budget")
        let tinted = TranscriberSearchHighlightLogic.highlighted(answer, terms: terms)
        typealias Background = AttributeScopes.SwiftUIAttributes.BackgroundColorAttribute
        let marked = tinted.runs.filter { $0[Background.self] != nil }.map { String(tinted[$0.range].characters) }
        #expect(marked.map { $0.lowercased() } == ["budget", "budget"])
        #expect(tinted.runs.contains { $0[Background.self] == TranscriberTheme.searchHighlight })
        let plain = TranscriberSearchHighlightLogic.highlighted(answer, terms: [])
        #expect(plain.runs.allSatisfy { $0[Background.self] == nil })
        #expect(String(plain.characters) == String(answer.characters))
        let view = (try? ChatPopoverTestSources.source("meeting-chat-view.swift")) ?? ""
        let response = (try? ChatPopoverTestSources.source("meeting-chat-response-view.swift")) ?? ""
        for text in [view, response] { #expect(text.contains("TranscriberSearchHighlightLogic")) }
        for forbidden in ["MeetingChatView.highlighted", "SearchExcerptHighlight", "TranscriberTheme.searchMatch", "func highlighted("] {
            #expect(!view.contains(forbidden), "meeting-chat-view still holds \(forbidden)")
            #expect(!response.contains(forbidden), "meeting-chat-response-view still holds \(forbidden)")
        }
    }
}

@MainActor
@Suite("Chat popover keys")
struct ChatPopoverKeyTests {
    @Test("find in chat is free of the main menu and joins the shortcuts table")
    func findKeyCollisionTest() throws {
        let menu = AppDelegate().standardMenus().mainMenu
        #expect(!ChatPopoverKeys.find.isOwned(by: menu))
        let entries = ShortcutsTableLogic.entries(config: AppConfig(), menu: menu)
        let find = try #require(entries.first { $0.title == "Find in chat" })
        #expect(find.area == .chat)
        #expect(find.binding == .fixed(ChatPopoverKeys.find))
        let ask = try #require(entries.first { $0.title == "Ask about meetings" })
        #expect(ask.binding == .fixed(MeetingsBottomEdge.askShortcut))
        #expect(ChatPopoverKeys.toggleWindow == MeetingsBottomEdge.askShortcut)
    }

    @Test("Escape in the chat window closes find first, then stops an answer, then closes")
    func windowEscapeOrder() {
        let model = ChatWindowModel()
        #expect(model.escapeAction(isAnswering: false) == .closeWindow)
        #expect(model.escapeAction(isAnswering: true) == .stopAnswer)
        model.findIsOpen = true
        #expect(model.escapeAction(isAnswering: true) == .closeFind)
        #expect(model.escapeAction(isAnswering: false) == .closeFind)
        model.mode = .terminal
        #expect(model.escapeAction(isAnswering: false) == .closeWindow)
    }

    @Test("the terminal face takes the whole window and hides the chat history sidebar")
    func terminalHidesSidebar() {
        let model = ChatWindowModel()
        #expect(model.drawsSidebar)
        model.mode = .terminal
        #expect(!model.drawsSidebar)
        model.mode = .chat
        model.showsSidebar = false
        #expect(!model.drawsSidebar)
    }

    @Test("Command-Return sends, Return types a new line and the composer keys keep their meaning")
    func composerKeyboardTest() {
        #expect(MeetingChatComposerKeys.key(keyCode: 36, flags: [.command]) == .send)
        #expect(MeetingChatComposerKeys.key(keyCode: 36, flags: []) == .choose)
        #expect(MeetingChatComposerKeys.key(keyCode: 36, flags: [.shift]) == nil)
        #expect(MeetingChatComposerKeys.key(keyCode: 126, flags: []) == .up)
        #expect(MeetingChatComposerKeys.key(keyCode: 125, flags: []) == .down)
        #expect(MeetingChatComposerKeys.key(keyCode: 48, flags: []) == .tab)
        #expect(MeetingChatComposerKeys.key(keyCode: 53, flags: []) == .escape)
        #expect(MeetingChatComposerKeys.escapeAction(isAnswering: true, closesPanel: true) == .stopAnswer)
        #expect(MeetingChatComposerKeys.escapeAction(isAnswering: false, closesPanel: true) == .closePanel)
        #expect(MeetingChatComposerKeys.escapeAction(isAnswering: false, closesPanel: false) == .none)
        #expect(MeetingChatShortcuts.send.label == "⌘↵")
        #expect(MeetingChatShortcuts.stop.label == "esc")
    }
}

@MainActor
@Suite("Chat window controller")
struct ChatWindowControllerTests {
    private func makeController() throws -> (TranscriberController, URL) {
        _ = NSApplication.shared
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("chat-window-\(UUID())")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
        try store.migrateIfNeeded()
        let controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store,
            configStore: makeTestConfigStore(supportDirectory: directory))
        return (controller, directory)
    }

    @Test("window frame is remembered across close and reopen and clamped to the screen")
    func windowRemembersFrameAcrossReopen() throws {
        let suite = "chat-window-frame-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let visible = NSRect(x: 0, y: 0, width: 1440, height: 900)
        let store = ChatWindowFrameStore(defaults: defaults)
        let fallback = NSSize(width: 720, height: 620)
        let first = store.load(visible: visible, fallback: fallback)
        #expect(first.size == fallback)
        #expect(first.maxX <= visible.maxX && first.maxY <= visible.maxY)
        #expect(first.minX >= visible.minX && first.minY >= visible.minY)
        let saved = NSRect(x: 140, y: 120, width: 700, height: 580)
        store.save(saved)
        #expect(ChatWindowFrameStore(defaults: defaults).load(visible: visible, fallback: fallback) == saved)
        let offscreen = NSRect(x: -2000, y: 4000, width: 700, height: 580)
        let clamped = ChatWindowFrameStore.clamped(offscreen, inside: visible)
        #expect(clamped.maxX <= visible.maxX && clamped.maxY <= visible.maxY)
        #expect(clamped.minX >= visible.minX && clamped.minY >= visible.minY)
        #expect(ChatWindowFrameStore.clamped(NSRect(x: 0, y: 0, width: 3000, height: 3000), inside: visible).size == visible.size)
    }

    @Test("window reuses one instance, keeps its frame and the draft across Escape close")
    func windowReopenKeepsFrameAndDraft() throws {
        let (controller, directory) = try makeController()
        defer { try? FileManager.default.removeItem(at: directory) }
        defer { controller.closeMeetingChatWindow() }
        let suite = "chat-window-controller-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let windowController = ChatWindowController(controller: controller, defaults: defaults)
        windowController.show()
        let window = try #require(windowController.presentationWindow)
        #expect(windowController.isShowing)
        #expect(window.level == .floating)
        #expect(window.hidesOnDeactivate)
        let target = NSRect(x: 160, y: 140, width: 680, height: 540)
        window.setFrame(target, display: false)
        let remembered = window.frame
        controller.meetingChatCoordinator.composerDraft = "A draft that survives the close"
        windowController.close()
        #expect(!windowController.isShowing)
        windowController.show()
        #expect(windowController.presentationWindow === window)
        #expect(windowController.presentationWindow?.frame == remembered)
        #expect(controller.meetingChatCoordinator.composerDraft == "A draft that survives the close")
        windowController.toggle()
        #expect(!windowController.isShowing)
        windowController.toggle()
        #expect(windowController.isShowing)
    }

    @Test("the floating chat window drags from any non-interactive point and still remembers its frame")
    func windowDragsFromAnywhere() throws {
        let source = try ChatPopoverTestSources.source("chat-window-controller.swift")
        #expect(source.contains(".background(WindowDragStrip().accessibilityHidden(true))"))
        #expect(source.contains("window.isMovableByWindowBackground = true"))
        #expect(source.contains("func windowDidMove(_ notification: Notification) { saveFrame() }"))
        #expect(source.contains("ChatWindowFrameStore"))
        let strip = try ChatPopoverTestSources.source("list-components.swift")
        #expect(strip.contains("window.performDrag(with: event)"))
    }

    @Test("sidebar Chat and Command-J open the same one window and keep the library page")
    func sidebarAndCommandJOpenOneWindow() throws {
        let (controller, directory) = try makeController()
        defer { try? FileManager.default.removeItem(at: directory) }
        defer {
            controller.closeMeetingChatWindow()
            UserDefaults.standard.removeObject(forKey: ChatWindowFrameStore.preferenceKey)
        }
        controller.appState.selectedTab = .meetings
        controller.showMeetingChatIndex()
        #expect(controller.appState.selectedTab == .meetings)
        #expect(controller.isChatWindowShowing)
        controller.showMeetingChatWindow()
        #expect(controller.isChatWindowShowing)
        controller.toggleMeetingChatWindow()
        #expect(!controller.isChatWindowShowing)
        controller.toggleMeetingChatWindow()
        #expect(controller.isChatWindowShowing)
    }
}

@MainActor
@Suite("Chat popover navigation")
struct ChatPopoverNavigationTests {
    @Test("no sidebar item, command or deep link reaches the retired Chat page")
    func noPathReachesRetiredPage() {
        let sources = ChatPopoverTestSources.appSources
        #expect(!sources.isEmpty)
        #expect(!sources.contains { $0.name == "chat-terminal-page.swift" })
        for source in sources {
            #expect(!source.text.contains("ChatTerminalPage"), "\(source.name) still names ChatTerminalPage")
            #expect(!source.text.contains("ChatPageModeSwitch"), "\(source.name) still names ChatPageModeSwitch")
            #expect(!source.text.contains("selectedTab = .meetingChat"), "\(source.name) still opens the retired page")
        }
        let dashboard = sources.first { $0.name == "dashboard-root-view.swift" }?.text ?? ""
        #expect(dashboard.contains("MeetingsView(appState: appState, controller: controller, chrome: meetingsChrome)"))
        let sidebar = sources.first { $0.name.hasSuffix("sidebar-view.swift") }?.text ?? ""
        #expect(sidebar.contains("controller.showMeetingChatWindow(mode: mode)"))
        #expect(sidebar.contains("ChatPageMode.terminal.label"))
    }

    @Test("the window sidebar lists the same sessions, groups and item actions as the old index")
    func sidebarListsSameSessionsAndActions() throws {
        let chrome = try ChatPopoverTestSources.source("chat-popover-chrome.swift")
        let metrics = try ChatPopoverTestSources.source("chat-popover-metrics.swift")
        let window = try ChatPopoverTestSources.source("chat-window-controller.swift")
        let sidebarSources = chrome + "\n" + metrics
        #expect(window.contains("ChatHistorySidebar("))
        for needle in [
            "ChatIndexLogic.sections", "ChatIndexLogic.metaLine", "ChatIndexLogic.effectiveSelection",
            "ChatIndexShortcuts.open", "ChatIndexShortcuts.rename", "ChatIndexShortcuts.delete", "ChatIndexShortcuts.ask",
            "TranscriberActionPanelOverlay", "Search chats…", "Open chat", "Rename…", "Delete chat…", "New chat",
        ] {
            #expect(sidebarSources.contains(needle), "sidebar is missing \(needle)")
        }
        #expect(!metrics.contains("sidebarTitle = \"Recent\""))
        #expect(!chrome.contains("Text(ChatPopoverCopy.sidebarTitle)"))
        let now = Date(timeIntervalSince1970: 1_760_000_000)
        let session = MeetingChatSession(id: UUID(), title: "Lantern check-in", scope: .init(),
                                         createdAt: now, updatedAt: now, contextStartOrdinal: 0)
        let sections = ChatIndexLogic.sections([session], query: "", now: now)
        #expect(ChatIndexLogic.order(sections) == [ChatIndexLogic.itemID(session.id)])
        #expect(ChatIndexLogic.chatCount(1) == "1 chat")
        #expect(ChatIndexLogic.effectiveSelection("chat:gone", order: [ChatIndexLogic.itemID(session.id)]) == nil)
    }

    @Test("the window floats above Skilled Transcriber only, never over another app and never full screen")
    func windowFloatsAboveTranscriberOnly() throws {
        let window = try ChatPopoverTestSources.source("chat-window-controller.swift")
        #expect(window.contains("NSWindow"))
        #expect(window.contains("window.level = .floating"))
        #expect(window.contains("window.hidesOnDeactivate = true"))
        #expect(window.contains("window.collectionBehavior = [.fullScreenNone]"))
        #expect(!window.contains("activate(ignoringOtherApps"))
        #expect(!window.contains("NSApp.activate"))
        #expect(ChatPopoverMetrics.minimumWindowWidth == 520)
        #expect(ChatPopoverMetrics.defaultWindowWidth < 1225)
    }

    @Test("the panel and window share the same 44 point header and composer")
    func sharedComponentsStayTokenOnly() throws {
        let dashboard = try ChatPopoverTestSources.source("dashboard-root-view.swift")
        let view = try ChatPopoverTestSources.source("meeting-chat-view.swift")
        let metrics = try ChatPopoverTestSources.source("chat-popover-metrics.swift")
        let chrome = try ChatPopoverTestSources.source("chat-popover-chrome.swift")
        #expect(dashboard.contains("MeetingChatView(appState: appState, controller: controller,"))
        #expect(dashboard.contains(".padding(floats ? TranscriberTheme.spacing6 : 0)"))
        // The floating panel takes the panel corner and stands 16 over the edge, a gap its own
        // height limit has to mirror.
        #expect(dashboard.contains("RoundedRectangle(cornerRadius: TranscriberTheme.cornerPanel)"))
        #expect(!dashboard.contains("RoundedRectangle(cornerRadius: TranscriberTheme.cornerLarge)"))
        #expect(dashboard.contains("floats ? TranscriberTheme.spacing16 + (showsMeetingDocument"))
        #expect(view.contains("let below = TranscriberTheme.spacing16 + ("))
        #expect(view.contains("surface == .window"))
        #expect(view.contains("surface == .panel"))
        #expect(metrics.contains("composerMaximumHeight"))
        #expect(view.contains("ChatComposerBar("))
        #expect(chrome.contains("ChatHeaderBar"))
    }
}
