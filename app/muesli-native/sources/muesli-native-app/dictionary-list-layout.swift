// ───────────────────────────────────────────────────────────────
// MODULE: Dictionary List Layout
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The rules of the Dictionary as a Raycast list: its keys, the threshold presets, the scope chip
// label, click selection, the inline edit draft and what each key does on the list.
// MARK: - 1. IMPORTS
import Foundation
import MuesliCore

// MARK: - 2. SHORTCUTS
enum DictionaryShortcuts {
    /// Return edits the selected word in place; Return again saves it.
    static let primary = MuesliShortcut.returnKey
    static let add = MeetingsBottomEdge.newMeetingShortcut
    static let actions = MeetingsBottomEdge.actionsShortcut
    static let threshold = MuesliShortcut("m", [.command, .shift])
    static let tags = MuesliShortcut("t", .command)
    static let duplicate = MuesliShortcut("d", .command)
    static let select = MuesliShortcut(key: .returnKey, [.command, .shift])
    static let delete = MeetingsBottomEdge.deleteShortcut
    static let importFile = MuesliShortcut("i", [.command, .shift])
    /// Command-E, as Export is on a meeting page.
    static let exportFile = MuesliShortcut("e", .command)
    /// Select All in the Edit menu owns Command-A; the list takes it only while the search field
    /// is empty, where selecting its text means nothing.
    static let selectAll = MuesliShortcut("a", .command)

    /// Every key the Dictionary list answers itself. None may belong to a menu item.
    static let listShortcuts: [MuesliShortcut] = [
        add, actions, threshold, tags, duplicate, select, delete, importFile, exportFile,
    ]
}

// MARK: - 3. THRESHOLD PRESETS
/// The three one-step thresholds the panel and the bulk bar offer. Any other value stays
/// reachable through the slider of the inline editor.
enum DictionaryThresholdPreset: String, CaseIterable, Identifiable {
    case strict, standard, loose

    var id: String { rawValue }

    var value: Double {
        switch self {
        case .strict: return 0.95
        case .standard: return Double(DictionaryBrowser.defaultThresholdPercent) / 100
        case .loose: return 0.75
        }
    }

    var name: String {
        switch self {
        case .strict: return "Strict"
        case .standard: return "Default"
        case .loose: return "Loose"
        }
    }

    var title: String { "\(name), \(Int((value * 100).rounded()))%" }

    /// The band a stored value falls in, read the same way the threshold filter reads it.
    static func band(for threshold: Double) -> DictionaryThresholdPreset {
        let percent = Int((threshold * 100).rounded())
        if percent > DictionaryBrowser.defaultThresholdPercent { return .strict }
        if percent < DictionaryBrowser.defaultThresholdPercent { return .loose }
        return .standard
    }

    static func matches(_ threshold: Double) -> DictionaryThresholdPreset? {
        allCases.first { Int(($0.value * 100).rounded()) == Int((threshold * 100).rounded()) }
    }
}

// MARK: - 4. LIST LOGIC
enum DictionaryListLogic {
    static let visibleTagLimit = 2
    static let suggestionPageSize = 10

    static func searchPlaceholder(total: Int) -> String {
        switch total {
        case 0: return "Search words…"
        case 1: return "Search 1 word…"
        default: return "Search \(total) words…"
        }
    }

    /// The text a row tints as a search match: the whole trimmed query, the same needle the filter
    /// looks for in a word and its replacement, so a one letter search still shows where it hit.
    static func highlightTerms(_ search: String) -> [String] {
        let needle = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return needle.isEmpty ? [] : [needle]
    }

    /// The count at the right of the Words header: the total, or how many of it a filter shows.
    static func headerCount(visible: Int, total: Int) -> String {
        visible == total ? "\(total)" : "\(visible) of \(total)"
    }

    static func percentLabel(_ threshold: Double) -> String {
        "\(Int((threshold * 100).rounded()))%"
    }

    /// The tags a row draws and how many more it holds.
    static func tagChips(_ tags: [String]) -> (shown: [String], overflow: Int) {
        (Array(tags.prefix(visibleTagLimit)), max(tags.count - visibleTagLimit, 0))
    }

    /// The threshold chip every row draws, as the approved mockup shows it: Strict, Default or Loose.
    static func bandChip(for threshold: Double) -> String {
        DictionaryThresholdPreset.band(for: threshold).name
    }

    /// The scope chip names the one filter that is on, or how many are on, then a sort other
    /// than the default; search text is not a filter here because the field already shows it.
    static func scopeLabel(_ query: DictionaryQuery, tagCounts: [DictionaryTagCount]) -> String {
        let filters = filterLabel(query, tagCounts: tagCounts)
        guard query.sort != DictionaryQuery().sort else { return filters }
        return "\(filters) · \(query.sort.title)"
    }

    private static func filterLabel(_ query: DictionaryQuery, tagCounts: [DictionaryTagCount]) -> String {
        var active: [String] = []
        switch query.replacement {
        case .all: break
        case .withReplacement, .plain: active.append(query.replacement.title)
        }
        switch query.threshold {
        case .all: break
        case .strict: active.append("Strict")
        case .standard: active.append("Default")
        case .loose: active.append("Loose")
        }
        switch DictionaryBrowser.displayedTagFilter(query.tag, tagCounts: tagCounts) {
        case .all: break
        case .untagged: active.append("Untagged")
        case .tag(let name): active.append(name)
        }
        switch active.count {
        case 0: return "All words"
        case 1: return active[0]
        default: return "\(active.count) filters"
        }
    }

    static func hasFilters(_ query: DictionaryQuery) -> Bool {
        query.replacement != .all || query.threshold != .all || query.tag != .all
    }

    /// The selection after a click. A plain click selects one word and clears the marked set;
    /// Command toggles the word in the marked set; Shift marks the run from the anchor.
    static func clicked(
        _ id: UUID,
        command: Bool,
        shift: Bool,
        marked: Set<UUID>,
        anchor: UUID?,
        order: [UUID]
    ) -> (marked: Set<UUID>, anchor: UUID?) {
        if shift, let anchor, let from = order.firstIndex(of: anchor), let to = order.firstIndex(of: id) {
            let run = Set(order[min(from, to)...max(from, to)])
            return (command ? marked.union(run) : run, anchor)
        }
        if command {
            var next = marked
            if next.isEmpty, let anchor, anchor != id, order.contains(anchor) { next.insert(anchor) }
            if next.contains(id) { next.remove(id) } else { next.insert(id) }
            return (next, id)
        }
        return ([], id)
    }

    /// Command-A marks every shown word only where it cannot mean selecting text: with no text
    /// field holding the keyboard, or in the empty search field.
    static func selectAllApplies(focus: MuesliKeyRouting.Focus, fieldIsEmpty: Bool, isEditing: Bool) -> Bool {
        guard !isEditing else { return false }
        switch focus {
        case .none: return true
        case .singleLineField: return fieldIsEmpty
        case .multiLineEditor: return false
        }
    }

    static func deleteLabel(count: Int) -> String {
        "Delete \(count)"
    }

    enum EditorHandoff: Equatable {
        case none, keep, save, discard
    }

    /// What opening a word's editor does to the editor already open. Another word's draft saves
    /// first, as a click on another row does, and one with no word left is dropped as Escape
    /// drops it. Either way a pending Duplicate copy goes through the save or Escape that removes
    /// it when unchanged. The same word keeps its draft and the text typed into it.
    static func editorHandoff(from draft: DictionaryEditDraft?, opening id: UUID) -> EditorHandoff {
        guard let draft else { return .none }
        if draft.id == id { return .keep }
        return draft.canSave ? .save : .discard
    }

    /// Whether a click on a word row lands on the check box that leads it while words are marked.
    /// The row reads every click itself, so the box toggles its word alone instead of also
    /// running the plain click that clears the other marks.
    static func clickHitsMark(x: CGFloat, showsMarks: Bool, inset: CGFloat, boxWidth: CGFloat, spacing: CGFloat) -> Bool {
        showsMarks && x >= 0 && x < inset + boxWidth + spacing / 2
    }

    enum Outcome: Equatable {
        case moveUp, moveDown, edit, save, cancelEdit, clearMarked, clearQuery, toggleActions, toggleMark, itemMenu
        case action(MuesliShortcut)
        case ignore
    }

    /// What a key does while the action panel is closed. An open editor keeps every key but
    /// Return, which saves, Escape, which cancels, and Command-K, which saves and opens the panel.
    /// Escape on the list clears the marked words first, then the search. With words marked,
    /// Return opens the actions for them instead of editing one and dropping the marks.
    /// Shift-Command-Return marks or unmarks the cursor word whether or not others are marked.
    static func outcome(
        for command: MuesliListCommand,
        isEditing: Bool,
        hasMarked: Bool,
        hasQuery: Bool,
        hasRows: Bool
    ) -> Outcome {
        if isEditing {
            switch command {
            case .activate: return .save
            case .escape: return .cancelEdit
            case .shortcut(let shortcut) where shortcut == DictionaryShortcuts.actions: return .toggleActions
            default: return .ignore
            }
        }
        switch command {
        case .moveUp: return hasRows ? .moveUp : .ignore
        case .moveDown: return hasRows ? .moveDown : .ignore
        case .activate:
            guard hasRows else { return .ignore }
            return hasMarked ? .toggleActions : .edit
        case .escape:
            if hasMarked { return .clearMarked }
            return hasQuery ? .clearQuery : .ignore
        case .itemMenu:
            return hasRows ? .itemMenu : .ignore
        case .shortcut(let shortcut):
            if shortcut == DictionaryShortcuts.actions { return .toggleActions }
            if shortcut == DictionaryShortcuts.select { return hasRows ? .toggleMark : .ignore }
            return .action(shortcut)
        }
    }
}

// MARK: - 5. EDIT DRAFT
/// The word being edited in place, or a new one when `id` is nil.
struct DictionaryEditDraft: Equatable {
    var id: UUID?
    var word: String
    var replacement: String
    var threshold: Double

    init(id: UUID? = nil, word: String = "", replacement: String = "",
         threshold: Double = Double(DictionaryBrowser.defaultThresholdPercent) / 100) {
        self.id = id
        self.word = word
        self.replacement = replacement
        self.threshold = threshold
    }

    init(editing word: CustomWord) {
        self.init(id: word.id, word: word.word, replacement: word.replacement ?? "", threshold: word.matchingThreshold)
    }

    var isNew: Bool { id == nil }

    private var trimmedWord: String { word.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var trimmedReplacement: String? {
        let value = replacement.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    var canSave: Bool { !trimmedWord.isEmpty }

    /// The entry to store, or nil when the word is empty or nothing changed. An edit keeps the
    /// original's id, date and tags.
    func committed(original: CustomWord?, now: Date) -> CustomWord? {
        guard canSave else { return nil }
        if let original {
            let unchanged = trimmedWord == original.word && trimmedReplacement == original.replacement
                && abs(threshold - original.matchingThreshold) < 0.001
            if unchanged { return nil }
            return CustomWord(id: original.id, word: trimmedWord, replacement: trimmedReplacement,
                              matchingThreshold: threshold, addedAt: original.addedAt, tags: original.tags)
        }
        return CustomWord(word: trimmedWord, replacement: trimmedReplacement, matchingThreshold: threshold, addedAt: now)
    }
}

// MARK: - 6. OPEN STATE
/// A state the Dictionary opens in. The app always opens with none; the screenshot reference
/// sets one to draw the inline editor and the marked words.
enum DictionaryOpenState: Equatable {
    case none
    case editing(UUID)
    case marked(Set<UUID>)
}

// MARK: - 7. ACTION IDS
/// The ids of the panel's tag pages. The panel finds its cursor and runs Return by id, so a
/// fixed choice and a tag's choice must never share one: every fixed id and every tag prefix
/// below differ, which no tag name can bridge.
enum DictionaryActionIDs {
    static let tagFilterAll = "filter-tag-any"
    static let tagFilterUntagged = "filter-tag-untagged"
    static let newTag = "add-tag-create"

    static func tagFilter(_ tag: String) -> String { "filter-tag-named-\(tag)" }
    static func addTag(_ tag: String) -> String { "add-tag-named-\(tag)" }
    static func removeTag(_ tag: String) -> String { "remove-tag-named-\(tag)" }

    /// The ids of the Tag filter page, in the order it draws them.
    static func tagFilterPage(tags: [String]) -> [String] {
        [tagFilterAll, tagFilterUntagged] + tags.map(tagFilter)
    }

    /// The ids of an Add tag page, in the order it draws them.
    static func addTagPage(tags: [String]) -> [String] {
        tags.map(addTag) + [newTag]
    }
}
