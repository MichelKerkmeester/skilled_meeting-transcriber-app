// ───────────────────────────────────────────────────────────────
// MODULE: Chat Skills Menu Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Testing
@testable import TranscriberCore
@testable import TranscriberApp

private enum ChatSkillsTestSources {
    static func source(_ name: String) throws -> String {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/" + name)
        return try String(contentsOf: url, encoding: .utf8)
    }

    static let mine = CustomMeetingTemplate(id: "mine", name: "Meeting", prompt: "## Summary", summary: "Your general meeting summary layout.",
                                            origin: .made)
    static let daily = CustomMeetingTemplate(id: "daily", name: "Daily", prompt: "## Today", origin: .imported)
    static var catalog: [TranscriberHistoryTask] { TranscriberHistoryTask.catalog(custom: [mine, daily]) }
}

// MARK: - CATALOG, GROUPS AND ORDER
@Suite("Chat skills catalog")
struct ChatSkillsCatalogTests {
    @Test("skills group by source in a fixed order, and every row says what it does")
    func groupsBySource() {
        let groups = ChatSkillsMenu.groups(ChatSkillsTestSources.catalog, order: [], hidden: [])
        #expect(groups.map(\.title) == ["From your history", "Meeting templates", "Yours"])
        #expect(groups.map(\.note) == ["Built in", "Shape a summary in Chat", "Custom templates"])
        #expect(groups[0].skills.map(\.id) == TranscriberHistoryTask.allCases.map(\.id))
        #expect(groups[1].skills.first?.title == "Meeting summary")
        #expect(groups[1].skills.count == 1 + MeetingTemplates.builtIns.count)
        #expect(groups[2].skills.map(\.title) == ["Meeting", "Daily"])
        let byID = Dictionary(uniqueKeysWithValues: ChatSkillsTestSources.catalog.map { ($0.id, $0) })
        #expect(byID["template-auto"]?.summary == "The default structure: overview, decisions, action items.")
        #expect(byID["template-one-to-one"]?.summary == "Check-in, updates, feedback and next steps.")
        #expect(byID["template-hiring"]?.summary == "Candidate summary: strengths, concerns and a clear signal.")
        #expect(byID["template-mine"]?.summary == "Your general meeting summary layout.")
        #expect(byID["template-daily"]?.summary == "Imported from a SKILL.md file.")
        #expect(byID["template-daily"]?.imported == true)
        // No row falls back to a bare category word.
        for skill in ChatSkillsTestSources.catalog {
            #expect(!["Team", "Commercial", "Recruiting", "Custom", "Meeting template"].contains(skill.summary), "\(skill.id)")
        }
    }

    @Test("the person's order moves skills inside their group, and new skills keep catalog order after it")
    func orderInsideGroups() {
        let catalog = ChatSkillsTestSources.catalog
        let order = ["template-daily", "find-meetings", "template-hiring"]
        let groups = ChatSkillsMenu.groups(catalog, order: order, hidden: [])
        #expect(groups[0].skills.first?.id == "find-meetings")
        #expect(groups[0].skills.dropFirst().map(\.id) == ["daily-recap", "resume-work", "project-brief", "follow-ups"])
        #expect(groups[1].skills.first?.id == "template-hiring")
        #expect(groups[2].skills.map(\.id) == ["template-daily", "template-mine"])
        // A stale id in the order list changes nothing.
        #expect(ChatSkillsMenu.groups(catalog, order: ["template-gone"], hidden: []) == ChatSkillsMenu.groups(catalog, order: [], hidden: []))
    }

    @Test("moving up and down stays inside the group and stops at its ends")
    func moveWithinGroup() {
        let catalog = ChatSkillsTestSources.catalog
        let down = ChatSkillsMenu.moved("daily-recap", by: 1, catalog: catalog, order: [])
        #expect(ChatSkillsMenu.groups(catalog, order: down, hidden: [])[0].skills.prefix(2).map(\.id) == ["resume-work", "daily-recap"])
        let up = ChatSkillsMenu.moved("daily-recap", by: -1, catalog: catalog, order: down)
        #expect(ChatSkillsMenu.groups(catalog, order: up, hidden: [])[0].skills.prefix(2).map(\.id) == ["daily-recap", "resume-work"])
        // The first skill of a group cannot leave it upward, and the last cannot leave it downward.
        let top = ChatSkillsMenu.moved("template-auto", by: -1, catalog: catalog, order: [])
        #expect(ChatSkillsMenu.groups(catalog, order: top, hidden: [])[1].skills.first?.id == "template-auto")
        let bottom = ChatSkillsMenu.moved("template-daily", by: 1, catalog: catalog, order: [])
        #expect(ChatSkillsMenu.groups(catalog, order: bottom, hidden: [])[2].skills.last?.id == "template-daily")
        #expect(ChatSkillsMenu.groups(catalog, order: bottom, hidden: [])[0].skills.map(\.id) == TranscriberHistoryTask.allCases.map(\.id))
    }

    @Test("a drop lands in front of its target or at the end of the group, never in another group")
    func dropReorders() {
        let catalog = ChatSkillsTestSources.catalog
        let front = ChatSkillsMenu.dropped("follow-ups", before: "daily-recap", catalog: catalog, order: [])
        #expect(ChatSkillsMenu.groups(catalog, order: front, hidden: [])[0].skills.first?.id == "follow-ups")
        let end = ChatSkillsMenu.dropped("daily-recap", before: nil, catalog: catalog, order: [])
        #expect(ChatSkillsMenu.groups(catalog, order: end, hidden: [])[0].skills.last?.id == "daily-recap")
        let across = ChatSkillsMenu.dropped("daily-recap", before: "template-hiring", catalog: catalog, order: [])
        #expect(ChatSkillsMenu.groups(catalog, order: across, hidden: []) == ChatSkillsMenu.groups(catalog, order: [], hidden: []))
    }

    @Test("the sheet refuses a drop outside the dragged skill's group, so the row springs back")
    func dropStaysInItsGroup() throws {
        let groups = ChatSkillsMenu.groups(ChatSkillsTestSources.catalog, order: [], hidden: [])
        let history = try #require(groups.first { $0.source == .history })
        let templates = try #require(groups.first { $0.source == .template })
        #expect(ChatSkillsMenu.acceptsDrop("follow-ups", before: "daily-recap", in: history))
        #expect(ChatSkillsMenu.acceptsDrop("daily-recap", before: nil, in: history))
        // Onto a row or the end gap of another group, or onto itself.
        #expect(!ChatSkillsMenu.acceptsDrop("daily-recap", before: "template-hiring", in: templates))
        #expect(!ChatSkillsMenu.acceptsDrop("daily-recap", before: nil, in: templates))
        #expect(!ChatSkillsMenu.acceptsDrop("daily-recap", before: "daily-recap", in: history))
        // Text dragged in from elsewhere is no skill id.
        #expect(!ChatSkillsMenu.acceptsDrop("Some dragged text", before: nil, in: history))
    }
}

// MARK: - HIDING AND THE "/" LIST
@Suite("Chat skills hiding and slash list")
struct ChatSkillsSlashTests {
    @Test("a hidden skill leaves the menu and the empty / list, and a search still finds it")
    func hiddenOnlyLeavesTheMenu() {
        let catalog = ChatSkillsTestSources.catalog
        let hidden = ChatSkillsMenu.settingHidden("template-hiring", true, in: [])
        #expect(hidden == ["template-hiring"])
        #expect(ChatSkillsMenu.settingHidden("template-hiring", false, in: hidden).isEmpty)
        let shown = ChatSkillsMenu.groups(catalog, order: [], hidden: hidden).flatMap(\.skills).map(\.id)
        #expect(!shown.contains("template-hiring"))
        for empty in ["", "s", "skills"] {
            #expect(!ChatSkillsMenu.slashMatches(empty, catalog: catalog, order: [], hidden: hidden).map(\.id).contains("template-hiring"))
        }
        #expect(ChatSkillsMenu.slashMatches("hiring", catalog: catalog, order: [], hidden: hidden).map(\.id) == ["template-hiring"])
        // Hiding is a menu setting only: Chat's own skill list still offers every skill.
        let tools = try? ChatSkillsTestSources.source("chat-skill-tool-session.swift")
        #expect(tools?.contains("chatHiddenSkillIDs") == false)
    }

    @Test("Escape closes the / list even when nothing matches, and other keys stay with the editor")
    func emptyListKeys() {
        #expect(MeetingChatComposerKeys.handlesSuggestionList(.escape, hasMatches: false))
        #expect(MeetingChatComposerKeys.handlesSuggestionList(.escape, hasMatches: true))
        for key in [MeetingChatComposerKeys.Key.up, .down, .choose, .send, .tab] {
            #expect(!MeetingChatComposerKeys.handlesSuggestionList(key, hasMatches: false))
            #expect(MeetingChatComposerKeys.handlesSuggestionList(key, hasMatches: true))
        }
    }

    @Test("/ matches on the description, keeps ties in source order and keeps every skill's source")
    func slashMatchesDescription() {
        let catalog = ChatSkillsTestSources.catalog
        let byDescription = ChatSkillsMenu.slashMatches("decisions", catalog: catalog, order: [], hidden: [])
        #expect(byDescription.map(\.id).contains("daily-recap"))
        #expect(byDescription.map(\.id).contains("template-auto"))
        let scores = byDescription.map { ChatSkillsMenu.relevance($0, query: "decisions") ?? -1 }
        #expect(scores == scores.sorted())
        let sum = ChatSkillsMenu.slashMatches("sum", catalog: catalog, order: [], hidden: [])
        #expect(sum.map(\.source).contains(.template))
        #expect(sum.map(\.source).contains(.yours))
        #expect(ChatSkillsMenu.slashMatches("zzz", catalog: catalog, order: [], hidden: []).isEmpty)
        let query = TranscriberSkillQuery.find(in: "/recap", selection: NSRange(location: 6, length: 0))
        #expect(query?.matches(in: catalog).map(\.id).contains("daily-recap") == true)
    }

    @Test("the config keeps the hidden list and the order, and an old config loads without them")
    func configCoding() throws {
        var config = AppConfig()
        config.chatHiddenSkillIDs = ["template-hiring"]
        config.chatSkillOrder = ["find-meetings"]
        let data = try JSONEncoder().encode(config)
        let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(object["chat_hidden_skill_ids"] as? [String] == ["template-hiring"])
        #expect(object["chat_skill_order"] as? [String] == ["find-meetings"])
        #expect(try JSONDecoder().decode(AppConfig.self, from: data).chatSkillOrder == ["find-meetings"])
        var old = object
        old.removeValue(forKey: "chat_hidden_skill_ids")
        old.removeValue(forKey: "chat_skill_order")
        let loaded = try JSONDecoder().decode(AppConfig.self, from: JSONSerialization.data(withJSONObject: old))
        #expect(loaded.chatHiddenSkillIDs.isEmpty && loaded.chatSkillOrder.isEmpty)
    }

    @Test("a custom template keeps its description and origin, and an old one loads without them")
    func templateDescriptionCoding() throws {
        let data = try JSONEncoder().encode([ChatSkillsTestSources.mine, ChatSkillsTestSources.daily])
        let decoded = try JSONDecoder().decode([TranscriberCore.CustomMeetingTemplate].self, from: data)
        #expect(decoded == [ChatSkillsTestSources.mine, ChatSkillsTestSources.daily])
        let text = String(decoding: data, as: UTF8.self)
        #expect(text.contains("\"description\":\"Your general meeting summary layout.\""))
        #expect(text.contains("\"origin\":\"imported\""))
        let old = try JSONDecoder().decode([TranscriberCore.CustomMeetingTemplate].self,
                                           from: Data(#"[{"id":"x","name":"Old","prompt":"P","origin":"future"}]"#.utf8))
        #expect(old.first?.summary == nil && old.first?.origin == nil)
        #expect(CustomMeetingTemplate.normalizedSummary("  One line\nsecond line ") == "One line")
        #expect(CustomMeetingTemplate.normalizedSummary("   ") == nil)
        // A merge keeps a description the file leaves out.
        let merged = CustomMeetingTemplateCodec.merge([CustomMeetingTemplate(name: "Meeting", prompt: "## New")], into: [ChatSkillsTestSources.mine])
        #expect(merged.templates.first?.summary == "Your general meeting summary layout.")
    }

    @Test("an imported SKILL.md keeps its description and is marked imported")
    func importKeepsDescription() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("SKILL.md")
        try "---\nname: Weekly digest\ndescription: \"The week in five bullets.\"\n---\n# Digest\nKeep it short.".write(to: file, atomically: true, encoding: .utf8)
        let draft = try SkillEditorDraft(importing: file)
        #expect(draft.name == "Weekly digest")
        #expect(draft.summary == "The week in five bullets.")
        #expect(draft.origin == .imported)
        #expect(draft.prompt == "# Digest\nKeep it short.")
    }
}

// MARK: - MENU PANEL PARTS AND KEYS
@Suite("Chat skills menu panel")
struct ChatSkillsPanelTests {
    private func panelSections(hidden: [String] = []) -> [TranscriberActionSection] {
        ChatSkillsMenu.groups(ChatSkillsTestSources.catalog, order: [], hidden: hidden, includeHidden: true).map { group in
            TranscriberActionSection(id: group.id, title: group.title, actions: group.skills.map { skill in
                TranscriberAction(id: skill.id, title: skill.title, symbol: skill.icon,
                             badges: ChatSkillsMenu.badges(skill, isHidden: hidden.contains(skill.id)),
                             subtitle: skill.summary, preview: ChatSkillsMenu.preview(skill),
                             isSearchOnly: hidden.contains(skill.id))
            }, note: group.note)
        }
    }

    @Test("the panel filter matches the description line and leaves search-only rows out of an empty query")
    func panelFilter() {
        let sections = panelSections(hidden: ["template-hiring"])
        let empty = TranscriberActionPanelLogic.filtered(sections, query: "")
        #expect(!TranscriberActionPanelLogic.flattened(empty).map(\.id).contains("template-hiring"))
        #expect(empty.map(\.note) == ["Built in", "Shape a summary in Chat", "Custom templates"])
        let search = TranscriberActionPanelLogic.filtered(sections, query: "candidate")
        #expect(TranscriberActionPanelLogic.flattened(search).map(\.id) == ["template-hiring"])
        #expect(TranscriberActionPanelLogic.flattened(search).first?.badges.first?.text == "Hidden")
        // A plain panel with no description or search-only rows filters as it always did.
        let plain = [TranscriberActionSection(id: "a", actions: [TranscriberAction(id: "r", title: "Rename", symbol: "pencil")])]
        #expect(TranscriberActionPanelLogic.filtered(plain, query: "").map(\.id) == ["a"])
        #expect(TranscriberActionPanelLogic.filtered(plain, query: "pencil").isEmpty)
    }

    @Test("described rows, the notice and the preview raise the estimate and the height cap")
    func panelHeights() {
        let plain = [TranscriberActionSection(id: "a", actions: (0..<3).map { TranscriberAction(id: "\($0)", title: "Row", symbol: "circle") })]
        let described = [TranscriberActionSection(id: "a", actions: (0..<3).map {
            TranscriberAction(id: "\($0)", title: "Row", symbol: "circle", subtitle: "What it does.", preview: "Reads.")
        })]
        let base = TranscriberContextMenuLayout.estimatedHeight(of: plain)
        let rows = 3 * (TranscriberListMetrics.actionPanelTwoLineRowHeight - TranscriberListMetrics.actionPanelRowHeight)
        #expect(TranscriberContextMenuLayout.estimatedHeight(of: described) == base + rows + TranscriberListMetrics.actionPanelPreviewHeight)
        #expect(TranscriberContextMenuLayout.estimatedHeight(of: described, hasNotice: true)
                == base + rows + TranscriberListMetrics.actionPanelPreviewHeight + TranscriberListMetrics.actionPanelNoticeHeight)
        #expect(TranscriberContextMenuLayout.extraHeight(of: plain, hasNotice: false) == 0)
    }

    @Test("every row carries its description, a preview reserved for inputs, and glyph badges")
    func rowsAndPreview() {
        let skills = ChatSkillsTestSources.catalog
        let brief: TranscriberHistoryTask! = skills.first { $0.id == "project-brief" }
        #expect(ChatSkillsMenu.preview(brief!)?.contains("Add the project or topic after it.") == true)
        #expect(ChatSkillsMenu.preview(brief!)?.contains("Nothing is sent until you send.") == true)
        #expect(ChatSkillsMenu.preview(skills[0]) == nil)
        #expect(ChatSkillsMenu.badges(brief!, isHidden: true).map(\.text) == ["Hidden", "Needs a topic"])
        for badge in ChatSkillsMenu.badges(brief!, isHidden: true) { #expect(badge.symbol != nil) }
        let daily = skills.first { $0.id == "template-daily" }!
        #expect(ChatSkillsMenu.badges(daily, isHidden: false).map(\.text) == ["Imported"])
        #expect(ChatSkillsMenu.alsoUsedFor(daily).hasPrefix("Meeting summaries"))
        #expect(ChatSkillsMenu.kind(of: daily) == "Your template" && ChatSkillsMenu.origin(of: daily) == "Imported")
        #expect(ChatSkillsMenu.origin(of: skills[0]) == "Built in")
        #expect(ChatSkillsMenu.slashSourceLabel(skills[0]) == "Built in")
        #expect(ChatSkillsMenu.slashSourceLabel(skills.first { $0.id == "template-auto" }!) == "Meeting template")
        #expect(ChatSkillsMenu.slashSourceLabel(daily) == "Yours")
    }

    @Test("the sheet's keys: arrows select, Option-Command arrows reorder, Space shows or hides, Escape closes")
    func managerKeys() {
        #expect(ChatSkillsManagerKeys.action(for: .moveUp) == .select(-1))
        #expect(ChatSkillsManagerKeys.action(for: .moveDown) == .select(1))
        #expect(ChatSkillsManagerKeys.action(for: .escape) == .close)
        #expect(ChatSkillsManagerKeys.action(for: .shortcut(TranscriberShortcut(key: .upArrow, [.command, .option]))) == .move(-1))
        #expect(ChatSkillsManagerKeys.action(for: .shortcut(TranscriberShortcut(key: .downArrow, [.command, .option]))) == .move(1))
        #expect(ChatSkillsManagerKeys.action(for: .shortcut(TranscriberShortcut(" "))) == .toggleShown)
        #expect(ChatSkillsManagerKeys.action(for: .activate) == nil)
        // The routing hands Option-Command arrows to the sheet even while the search field is focused.
        #expect(TranscriberKeyRouting.command(for: ChatSkillsManagerKeys.moveUp, focus: .singleLineField, menuOwnsShortcut: false)
                == .shortcut(ChatSkillsManagerKeys.moveUp))
    }

    @Test("slash search ranks title word prefixes before description and embedded-letter matches")
    func slashRanksTitlePrefixesFirst() {
        let catalog = ChatSkillsTestSources.catalog
        let matches = ChatSkillsMenu.slashMatches("sum", catalog: catalog, order: [], hidden: [])
        let ids = matches.map(\.id)
        #expect(ids.first == "template-auto")
        let titleScore = ChatSkillsMenu.relevance(catalog.first { $0.id == "template-auto" }!, query: "sum")
        let descriptionScore = ChatSkillsMenu.relevance(catalog.first { $0.id == "daily-recap" }!, query: "sum")
        let embeddedScore = ChatSkillsMenu.relevance(catalog.first { $0.id == "resume-work" }!, query: "sum")
        #expect(titleScore == 0)
        #expect(descriptionScore == 1)
        #expect(embeddedScore == 2)
        #expect(ids.firstIndex(of: "template-auto")! < ids.firstIndex(of: "daily-recap")!)
        #expect(ids.firstIndex(of: "daily-recap")! < ids.firstIndex(of: "resume-work")!)
        #expect(ChatSkillsMenu.slashMatches("zzz", catalog: catalog, order: [], hidden: []).isEmpty)
    }

    @Test("the slash list disables Send, inserts a choice for review and keeps the literal draft on Escape")
    func slashDisablesSendAndKeepsDraftOnEscape() {
        #expect(MeetingChatComposerKeys.handlesSuggestionList(.escape, hasMatches: false))
        #expect(MeetingChatComposerKeys.handlesSuggestionList(.escape, hasMatches: true))
        #expect(MeetingChatComposerKeys.handlesSuggestionList(.choose, hasMatches: true))
        let draft = "/sum"
        let query = TranscriberSkillQuery.find(in: draft, selection: NSRange(location: (draft as NSString).length, length: 0))
        #expect(query?.query == "sum")
        #expect(query?.removing(from: draft) == "")
        let hirDraft = "/hir"
        let hir = TranscriberSkillQuery.find(in: hirDraft, selection: NSRange(location: (hirDraft as NSString).length, length: 0))
        #expect(hir?.query == "hir")
        #expect(ChatSkillsMenu.slashKeep(query?.query ?? "") == "Keep /sum")
        #expect(ChatSkillsMenu.slashKeep(hir?.query ?? "") == "Keep /hir")
        let view = try? ChatSkillsTestSources.source("meeting-chat-view.swift")
        #expect(view?.contains("canSend: !sendDisabled && !suggestionsOwnSend,") == true)
        // An "@" or "/" that matches nothing is ordinary text: Send stays live and Return is not held.
        #expect(view?.contains("if let skillQuery, !slashMatches(skillQuery).isEmpty { return true }") == true)
        #expect(view?.contains("return !mentionMatches.isEmpty") == true)
        #expect(view?.contains("if let mention, MeetingChatComposerKeys.handlesSuggestionList(key, hasMatches: !mentionMatches.isEmpty) {") == true)
        #expect(view?.contains("if let mention, !mentionMatches.isEmpty {") == true)
        #expect(view?.contains("case .escape: dismissedSkill = query") == true)
        #expect(view?.contains("Review before sending") == false || view?.contains("ChatSkillsMenu.slashReview") == true)
        #expect(view?.contains("keep: ChatSkillsMenu.slashKeep(query.query)") == true)
        let chrome = try? ChatSkillsTestSources.source("chat-popover-chrome.swift")
        // Send never leaves the composer row: it has one dim face for every reason it cannot send.
        #expect(chrome?.contains("showsSend") == false)
        #expect(chrome?.contains(".disabled(!canSend)") == true)
        let menu = try? ChatSkillsTestSources.source("chat-skills-menu.swift")
        #expect(menu?.contains("suppressesSend") == false)
        #expect(menu?.contains("static let slashReview = \"Review before sending\"") == true)
        #expect(menu?.contains("static let slashHeaderTitle = \"Insert skill\"") == true)
        #expect(menu?.contains("static let slashKeep") == false)
        #expect(menu?.contains("static func slashKeep(_ query: String) -> String { \"Keep /\\(query)\" }") == true)
    }

    @Test("slash search marks matching substrings with the shared highlight")
    func slashMarksMatchesWithSharedHighlight() throws {
        let terms = TranscriberSearchHighlightLogic.terms(in: "sum")
        let marked = TranscriberSearchHighlightLogic.attributed("Meeting summary", terms: terms, font: TranscriberTheme.font(size: 13))
        typealias Background = AttributeScopes.SwiftUIAttributes.BackgroundColorAttribute
        #expect(marked.runs.contains { $0[Background.self] == TranscriberTheme.searchHighlight })
        let panel = try ChatSkillsTestSources.source("design-system/organisms/action-panel.swift")
        #expect(panel.contains("TranscriberSearchHighlightLogic.attributed(text, terms: terms, font: font)"))
        let view = try ChatSkillsTestSources.source("meeting-chat-view.swift")
        #expect(view.contains("highlightTerms: highlight"))
        #expect(view.contains("TranscriberSearchHighlightLogic.terms(in: query.query)"))
        let action = TranscriberAction(id: "skill:template-auto", title: "Meeting summary", symbol: "doc", highlightTerms: terms)
        #expect(action.highlightTerms == ["sum"])
    }

    @Test("a hidden skill stays searchable with the exact hidden sentence and Hidden badge")
    func hiddenSkillStaysSearchable() {
        let catalog = ChatSkillsTestSources.catalog
        let hidden = ChatSkillsMenu.settingHidden("template-hiring", true, in: [])
        let hiring = catalog.first { $0.id == "template-hiring" }!
        #expect(ChatSkillsMenu.hiddenExplanation(for: hiring)
                == "Hidden from the Skills menu and the initial / list. You can still find Hiring by typing /hir or searching Skills.")
        #expect(ChatSkillsMenu.visibilityNote(for: hiring, isHidden: true) == ChatSkillsMenu.hiddenExplanation(for: hiring))
        #expect(ChatSkillsMenu.badges(hiring, isHidden: true).first?.text == "Hidden")
        #expect(ChatSkillsMenu.slashMatches("hir", catalog: catalog, order: [], hidden: hidden).map(\.id) == ["template-hiring"])
        #expect(ChatSkillsMenu.slashMatches("sum", catalog: catalog, order: [], hidden: hidden).map(\.id).contains("template-hiring"))
        let manager = try? ChatSkillsTestSources.source("chat-skills-manager-view.swift")
        #expect(manager?.contains("ChatSkillsMenu.visibilityNote") == true)
        #expect(manager?.contains("Text(\"In menu\")") == true)
        #expect(manager?.contains("checkLabel: \"In menu") == true)
        #expect(manager?.contains("Toggle(\"Show \\(skill.title) in the menu\"") == false)
        let menu = try? ChatSkillsTestSources.source("chat-skills-menu.swift")
        #expect(menu?.contains("Hidden from the Skills menu") == true)
    }

    @Test("the skills tip is short, the preview stays for inputs and dismissing the tip keeps focus in search")
    func skillsTipKeepsFocusInSearch() throws {
        #expect(ChatSkillsMenu.tipMessage == "Pick one, add your question, then send.")
        #expect(ChatSkillsMenu.tipMessage.count < 60)
        let catalog = ChatSkillsTestSources.catalog
        #expect(ChatSkillsMenu.preview(catalog.first { $0.id == "project-brief" }!) != nil)
        #expect(ChatSkillsMenu.preview(catalog.first { $0.id == "daily-recap" }!) == nil)
        #expect(ChatSkillsMenu.builtInNote == "Built-in skills can't be edited or deleted. Edit a copy instead.")
        let panel = try ChatSkillsTestSources.source("design-system/organisms/action-panel.swift")
        #expect(panel.contains("notice.onDismiss()\n                    queryFocused = true"))
        let view = try ChatSkillsTestSources.source("meeting-chat-view.swift")
        #expect(view.contains("ChatPopoverCopy.skillsLabel"))
        #expect(view.contains("TranscriberTextButton(ChatSkillsMenu.manageTitle)"))
        #expect(ChatPopoverCopy.skillsLabel == "Skills (/)")
        let chrome = try ChatSkillsTestSources.source("chat-popover-chrome.swift")
        #expect(chrome.contains("isOpen ? TranscriberTheme.surfaceSelected"))
    }

    @Test("Manage skills gives reorder, visibility and detail separate keyboard targets and restores focus after Done")
    func managerKeepsDistinctKeyboardTargets() throws {
        let manager = try ChatSkillsTestSources.source("chat-skills-manager-view.swift")
        #expect(manager.contains("TranscriberReorderableRow("))
        #expect(manager.contains(".focusable()"))
        #expect(manager.contains(".onKeyPress(.return)"))
        #expect(manager.contains("accessibilityAction(named: \"Move up\")"))
        #expect(manager.contains("accessibilityAction(named: \"Move down\")"))
        #expect(manager.contains("accessibilityAction(named: isShown ? \"Hide from menu\" : \"Show in menu\")"))
        #expect(manager.contains("scrollCueHeight"))
        #expect(ChatSkillsManagerMetrics.instructionsHeight >= 190)
        #expect(manager.contains("ChatSkillsManagerMetrics.scrollCueHeight"))
        #expect(manager.contains("button(skill.personal ? \"Duplicate…\" : \"Duplicate to edit…\""))
        let view = try ChatSkillsTestSources.source("meeting-chat-view.swift")
        #expect(view.contains("restoreFocusAfterSkillsManager"))
        #expect(view.contains(".sheet(isPresented: $showSkillsManager, onDismiss: restoreFocusAfterSkillsManager)"))
        // The button takes the keyboard only with Keyboard navigation on. Without it the request would
        // select the first text field of the page. The composer always takes it back.
        #expect(view.contains("case .menu: skillsTriggerFocused = NSApp.isFullKeyboardAccessEnabled"))
        #expect(view.contains("case .composer: focusComposer()"))
        #expect(ChatSkillsManagerKeys.action(for: .shortcut(TranscriberShortcut(" "))) == .toggleShown)
    }

    /// Guards a Skills button that wears the model's own glyph, about 250 points from the model name.
    @Test("Skills has its own glyph, and the sparkle stays the hosted model's")
    func skillsGlyphIsNotTheModelGlyph() throws {
        let chrome = try ChatSkillsTestSources.source("chat-popover-chrome.swift")
        #expect(chrome.contains("TranscriberIcon(.book, size: TranscriberTheme.glyphMedium)"))
        #expect(!chrome.contains(".sparkle"))
        let view = try ChatSkillsTestSources.source("meeting-chat-view.swift")
        #expect(view.contains("title: \"Skills…\", symbol: \"text.book.closed\""))
        #expect(view.contains("suggestionHeader(icon: .book"))
        #expect(TranscriberGlyphTranslation.descriptor(for: "text.book.closed")?.name == .book)
    }

    @Test("Skills opens the app's Menu panel, not a native menu, and the new files add no raw colour")
    func customMenuOnly() throws {
        let view = try ChatSkillsTestSources.source("meeting-chat-view.swift")
        let start = try #require(view.range(of: "private func skillsMenuButton"))
        let button = String(view[start.lowerBound...].prefix(2_400))
        #expect(button.contains("TranscriberMenuTrigger("))
        #expect(button.contains("ChatSkillsMenu.placeholder"))
        #expect(!button.contains("Menu {") && !button.contains(".menuStyle("))
        #expect(!view.contains("skillMenuItems"))
        for file in ["chat-skills-menu.swift", "chat-skills-manager-view.swift"] {
            let text = try ChatSkillsTestSources.source(file)
            // A SwiftUI Menu, a menu-style Picker, a context menu or an AppKit menu, by whole name.
            let native = text.range(of: #"(?<![A-Za-z])(Menu \{|Picker\(|NSMenu|NSPopUpButton)|\.contextMenu"#, options: .regularExpression)
            #expect(native == nil, "native menu in \(file)")
            #expect(!text.contains("Color(red:") && !text.contains("NSColor(") && !text.contains("Color(hex:"), "raw colour in \(file)")
        }
    }
}
