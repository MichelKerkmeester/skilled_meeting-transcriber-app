// ───────────────────────────────────────────────────────────────
// MODULE: Chat Skills Menu
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The model behind Chat's skills menu, the "/" suggestions and the Manage skills sheet: one
// grouping by source, one order and one hidden list, so the three surfaces never disagree.
// MARK: - 1. IMPORTS
import Foundation
import MuesliCore

// MARK: - 2. GROUP
/// One source group of skills in the person's order.
struct ChatSkillGroup: Identifiable, Equatable {
    let source: MuesliHistoryTask.Source
    let skills: [MuesliHistoryTask]

    var id: String { source.rawValue }
    var title: String { ChatSkillsMenu.title(of: source) }
    var note: String { ChatSkillsMenu.note(of: source) }
}

// MARK: - 3. LOGIC
enum ChatSkillsMenu {
    /// Remembers that the person closed the first-run tip, so it shows once per Mac.
    static let tipDefaultsKey = "MuesliChatSkillsTipDismissed"
    static let tipTitle = "Skills are saved instructions."
    static let tipMessage = "Pick one, add your question, then send. Chat reads your meetings and history the same way it always does."
    static let placeholder = "Search skills…"
    static let queryLabel = "Search skills"
    static let menuTitle = "Skills"
    /// The "/" list's height cap: about five described rows and two group titles, so the list
    /// never covers the conversation.
    static let slashListMaxHeight: CGFloat = 280
    static let manageTitle = "Manage skills…"
    /// The "/" list footer's short label, beside New skill and Import.
    static let manageShortTitle = "Manage…"
    /// The empty part of the skills menu, the "/" list and the sheet's list.
    static let emptyMessage = "No matching skills"
    static let editorErrorTitle = "Couldn’t open the skill"

    /// The sentence beside the sheet's Shown in menu switch.
    static func shownState(isHidden: Bool) -> String {
        isHidden ? "No. A search still finds it, and Chat may still choose it." : "Yes, in the sparkle menu and in /"
    }
    static let sheetSubtitle = "Saved instructions you can tag in Chat. Built-in skills can be hidden or duplicated, yours can be edited."
    static let builtInNote = "Built-in skills can't be edited or deleted. Duplicate one to change the copy."
    static let yoursNote = "This is also a meeting template, so a change here also changes meeting summaries that use it."

    static func title(of source: MuesliHistoryTask.Source) -> String {
        switch source {
        case .history: "From your history"
        case .template: "Meeting templates"
        case .yours: "Yours"
        }
    }

    static func note(of source: MuesliHistoryTask.Source) -> String {
        switch source {
        case .history: "Built in"
        case .template: "Shape a summary in Chat"
        case .yours: "Custom templates"
        }
    }

    /// The catalog in the person's order: ids in `order` first, in that order, then every other
    /// skill in catalog order. Order only ever moves a skill inside its own group.
    static func ordered(_ catalog: [MuesliHistoryTask], order: [String]) -> [MuesliHistoryTask] {
        let rank = Dictionary(order.enumerated().map { ($1, $0) }, uniquingKeysWith: { first, _ in first })
        return catalog.enumerated().sorted { lhs, rhs in
            switch (rank[lhs.element.id], rank[rhs.element.id]) {
            case let (l?, r?): l < r
            case (.some, nil): true
            case (nil, .some): false
            case (nil, nil): lhs.offset < rhs.offset
            }
        }.map(\.element)
    }

    /// The source groups in their fixed order, each in the person's order. Hidden skills are
    /// left out unless `includeHidden`, and an empty group is dropped.
    static func groups(_ catalog: [MuesliHistoryTask], order: [String], hidden: [String],
                       includeHidden: Bool = false) -> [ChatSkillGroup] {
        let hiddenIDs = Set(hidden)
        let sorted = ordered(catalog, order: order)
        return MuesliHistoryTask.Source.allCases.compactMap { source in
            let skills = sorted.filter { $0.source == source && (includeHidden || !hiddenIDs.contains($0.id)) }
            return skills.isEmpty ? nil : ChatSkillGroup(source: source, skills: skills)
        }
    }

    /// Whether a skill text matches every word of a search, on its title, its description or its id.
    static func matches(_ skill: MuesliHistoryTask, query: String) -> Bool {
        let words = query.split(whereSeparator: \.isWhitespace).map(String.init)
        guard !words.isEmpty else { return true }
        let text = skill.title + " " + skill.summary + " " + skill.id
        return words.allSatisfy { text.range(of: $0, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
    }

    /// The "/" list: an empty query, or any start of "skills", lists every shown skill in its
    /// group. Typed letters search every skill, hidden ones too, on title, description and id.
    static func slashGroups(_ query: String, catalog: [MuesliHistoryTask], order: [String],
                            hidden: [String]) -> [ChatSkillGroup] {
        let key = query.lowercased()
        if key.isEmpty || "skills".hasPrefix(key) {
            return groups(catalog, order: order, hidden: hidden)
        }
        return groups(catalog.filter { matches($0, query: query) }, order: order, hidden: hidden, includeHidden: true)
    }

    /// Moves a skill up or down inside its own group and returns the full new order. A move past
    /// either end of the group leaves the order as it was.
    static func moved(_ id: String, by offset: Int, catalog: [MuesliHistoryTask], order: [String]) -> [String] {
        let sorted = ordered(catalog, order: order)
        guard let skill = sorted.first(where: { $0.id == id }) else { return order }
        let group = sorted.filter { $0.source == skill.source }.map(\.id)
        guard let from = group.firstIndex(of: id) else { return order }
        let to = from + offset
        guard group.indices.contains(to), to != from else { return sorted.map(\.id) }
        return placed(id, before: offset > 0 ? (group.indices.contains(to + 1) ? group[to + 1] : nil) : group[to],
                      in: sorted, group: group)
    }

    /// Drops a dragged skill in front of another skill of the same group, or at the end of its
    /// group when `target` is nil. A skill dropped on another group stays where it was.
    static func dropped(_ id: String, before target: String?, catalog: [MuesliHistoryTask], order: [String]) -> [String] {
        let sorted = ordered(catalog, order: order)
        guard let skill = sorted.first(where: { $0.id == id }), id != target else { return sorted.map(\.id) }
        let group = sorted.filter { $0.source == skill.source }.map(\.id)
        if let target, !group.contains(target) { return sorted.map(\.id) }
        return placed(id, before: target, in: sorted, group: group)
    }

    /// Whether a drop of `id` in front of `target`, or at the end of the group when `target` is
    /// nil, lands inside the dragged skill's own group. The sheet refuses any other drop, so the
    /// dragged row springs back instead of a drop that silently changes nothing.
    static func acceptsDrop(_ id: String, before target: String?, in group: ChatSkillGroup) -> Bool {
        guard group.skills.contains(where: { $0.id == id }) else { return false }
        guard let target else { return true }
        return target != id && group.skills.contains { $0.id == target }
    }

    private static func placed(_ id: String, before target: String?, in sorted: [MuesliHistoryTask], group: [String]) -> [String] {
        var reordered = group.filter { $0 != id }
        let index = target.flatMap { reordered.firstIndex(of: $0) } ?? reordered.endIndex
        reordered.insert(id, at: index)
        // Every other group keeps its place; only this group's slots take the new sequence.
        var queue = reordered[...]
        return sorted.map { skill in
            guard group.contains(skill.id) else { return skill.id }
            return queue.popFirst() ?? skill.id
        }
    }

    /// The hidden list after showing or hiding one skill.
    static func settingHidden(_ id: String, _ isHidden: Bool, in hidden: [String]) -> [String] {
        let rest = hidden.filter { $0 != id }
        return isHidden ? rest + [id] : rest
    }

    /// What a skill reads when it runs, in the words of the preview and the detail pane.
    static func reads(_ skill: MuesliHistoryTask) -> String {
        switch skill.id {
        case MuesliHistoryTask.dailyRecap.id: "today's meetings and enabled history"
        case MuesliHistoryTask.resumeWork.id: "your most recent history"
        case MuesliHistoryTask.projectBrief.id: "the day's history about the topic you add"
        case MuesliHistoryTask.followUps.id: "your recent meetings and history"
        case MuesliHistoryTask.findMeetings.id: "your saved meetings by date and title"
        default: "the meetings attached with @, or the chat's saved-history scope"
        }
    }

    /// Where else the skill is used, so a change to a template is never a surprise.
    static func alsoUsedFor(_ skill: MuesliHistoryTask) -> String {
        skill.source == .history
            ? "The skills an agent lists through muesli-cli"
            : "Meeting summaries, when picked as the template of a meeting"
    }

    /// The preview part for the highlighted row: what it reads and what picking it does.
    static func preview(_ skill: MuesliHistoryTask) -> String {
        let ask = skill.requiresQuery ? "Add the project or topic after it." : "You can add a question."
        return "Reads \(reads(skill)). Inserts \(skill.title) into the message. \(ask) Nothing is sent until you send."
    }

    /// The neutral tags after a skill's title. Each carries a glyph, so none rests on colour.
    static func badges(_ skill: MuesliHistoryTask, isHidden: Bool) -> [MuesliActionBadge] {
        var badges: [MuesliActionBadge] = []
        if isHidden { badges.append(MuesliActionBadge(text: "Hidden", symbol: "eye.slash")) }
        if skill.requiresQuery { badges.append(MuesliActionBadge(text: "Needs a topic", symbol: "text.cursor")) }
        if skill.imported { badges.append(MuesliActionBadge(text: "Imported", symbol: "square.and.arrow.down")) }
        return badges
    }

    /// What kind of skill it is, for the detail pane's first badge.
    static func kind(of skill: MuesliHistoryTask) -> String {
        switch skill.source {
        case .history: "History skill"
        case .template: "Meeting template"
        case .yours: "Your template"
        }
    }

    /// Who made it, for the detail pane's second badge.
    static func origin(of skill: MuesliHistoryTask) -> String {
        guard skill.personal else { return "Built in" }
        return skill.imported ? "Imported" : "Made by you"
    }

    /// The template id inside a template skill's id, or nil for a bundled history skill.
    static func templateID(of skill: MuesliHistoryTask) -> String? {
        skill.id.hasPrefix("template-") ? String(skill.id.dropFirst("template-".count)) : nil
    }

    /// The editor draft that edits a custom skill in place or starts a copy of any skill. A copy
    /// keeps the description, so a duplicated built-in still says what it does.
    static func editorDraft(for skill: MuesliHistoryTask, duplicate: Bool,
                            custom: [CustomMeetingTemplate]) throws -> SkillEditorDraft {
        let own = templateID(of: skill).flatMap { id in custom.first { $0.id == id } }
        var draft = SkillEditorDraft(editID: duplicate ? nil : own?.id,
                                     name: duplicate ? skill.title + " copy" : skill.title,
                                     prompt: try skill.loadInstructions(), icon: skill.icon)
        // A custom template without its own line shows a fallback, which a copy must not store.
        draft.summary = own.map { $0.summary ?? "" } ?? skill.summary
        draft.origin = duplicate ? .made : own?.origin
        return draft
    }

    /// The tag the composer writes for a skill.
    static func tag(of skill: MuesliHistoryTask) -> String { "$" + skill.id }
}
