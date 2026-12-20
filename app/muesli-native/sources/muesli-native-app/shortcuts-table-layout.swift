// ───────────────────────────────────────────────────────────────
// MODULE: Shortcuts Table Layout
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The Shortcuts page as one table, as Raycast's hotkey settings draw it: every shortcut of the
// app grouped by area, the five global ones with a key-cap recorder, the rest marked as fixed so
// the page is a complete reference, and the note a recorded shortcut gets when it collides.
// MARK: - 1. IMPORTS
import AppKit

// MARK: - 2. AREAS
/// The groups of the table, in the order the page lists them.
enum ShortcutsArea: String, CaseIterable, Identifiable {
    case recording = "Recording"
    case dictation = "Dictation"
    case quillAndComputerUse = "Quill and Computer Use"
    case chat = "Chat"
    case meetings = "Meetings"
    case meetingPage = "Meeting page"
    case lists = "Lists"
    case people = "People"
    case navigation = "Navigation"
    case editing = "Editing"
    case appAndWindow = "App and window"

    var id: String { rawValue }
}

// MARK: - 3. ENTRY
/// One line of the table: what the shortcut does, its key and where it works.
struct ShortcutsTableEntry: Identifiable, Equatable {
    enum Binding: Equatable {
        /// A global shortcut the page records, saved in the app's settings.
        case editable(ShortcutAssignment)
        /// A key the app answers that cannot be changed: a menu item or a list key.
        case fixed(MuesliShortcut)
    }

    let id: String
    let area: ShortcutsArea
    let title: String
    let scope: String
    let binding: Binding

    var assignment: ShortcutAssignment? {
        if case .editable(let assignment) = binding { return assignment }
        return nil
    }

    var isFixed: Bool { assignment == nil }
}

struct ShortcutsTableSection: Identifiable, Equatable {
    let area: ShortcutsArea
    let entries: [ShortcutsTableEntry]
    var id: String { area.rawValue }
}

// MARK: - 4. SCOPES AND TITLES
enum ShortcutsScope {
    static let global = "Global"
    static let inApp = "In app"
    static let lists = "In lists"
    static let meetingPage = "On a meeting"
}

extension ShortcutAssignment {
    /// The action a global shortcut runs, as the table names it.
    func tableTitle(dictationToggles: Bool) -> String {
        switch self {
        case .meetingRecording: "Start or stop meeting recording"
        case .feedbackCapture: "Record a Vidshot"
        case .dictation: dictationToggles ? "Start or stop dictation" : "Hold to dictate"
        case .quil: "Hold to edit with Quill"
        case .computerUse: "Hold for a computer use command"
        }
    }

    var tableArea: ShortcutsArea {
        switch self {
        case .meetingRecording, .feedbackCapture: .recording
        case .dictation: .dictation
        case .quil, .computerUse: .quillAndComputerUse
        }
    }

    /// The Options row of the switch that turns this shortcut on or off.
    var switchTitle: String {
        switch self {
        case .meetingRecording: "Meeting recording shortcut"
        case .feedbackCapture: "Vidshot shortcut"
        case .dictation: "Push to talk dictation"
        case .quil: "Quill shortcut"
        case .computerUse: "Computer use shortcut"
        }
    }

    /// The settings switch that turns this shortcut on or off.
    var enableSettingID: String {
        switch self {
        case .dictation: "push_to_talk"
        case .computerUse: "cua_shortcut"
        case .quil: "quill"
        case .meetingRecording: "meeting_shortcut"
        case .feedbackCapture: "feedback_capture"
        }
    }

    var enableKeyPath: KeyPath<AppConfig, Bool> {
        switch self {
        case .dictation: \.enablePushToTalk
        case .computerUse: \.enableComputerUseHotkey
        case .quil: \.enableQuilMode
        case .meetingRecording: \.enableMeetingRecordingHotkey
        case .feedbackCapture: \.enableFeedbackCapture
        }
    }

    /// The key a fresh install starts with, which Reset to default puts back.
    var defaultHotkey: HotkeyConfig {
        switch self {
        case .dictation: .default
        case .computerUse: .computerUseDefault
        case .quil: .quilDefault
        case .meetingRecording: .meetingRecordingDefault
        case .feedbackCapture: .feedbackCaptureDefault
        }
    }

    /// The page's table order of the five global shortcuts.
    static let tableOrder: [ShortcutAssignment] = [.meetingRecording, .feedbackCapture, .dictation, .quil, .computerUse]
}

// MARK: - 5. KEY CAP TEXT
extension HotkeyConfig {
    /// The text of the one key cap a global shortcut draws: modifiers in the macOS order, then
    /// the key ("⌃⌥R"), or a bare modifier by its side ("Right ⌥", "fn").
    var capText: String {
        guard isCombination, let modifiers = resolvedCombinationModifiers, let code = combinationKeyCode else {
            return displayLabel
        }
        var text = ""
        if modifiers.contains(.control) { text += "⌃" }
        if modifiers.contains(.option) { text += "⌥" }
        if modifiers.contains(.shift) { text += "⇧" }
        if modifiers.contains(.command) { text += "⌘" }
        return text + (Self.keyLabel(for: code) ?? "?")
    }

    /// The same chord as a list shortcut, so it can be matched against the menu bar and the
    /// list keys. Nil for a bare modifier, which no menu item or list key uses.
    var listShortcut: MuesliShortcut? {
        guard isCombination, let modifiers = resolvedCombinationModifiers, let code = combinationKeyCode,
              let label = Self.keyLabel(for: code), label.count == 1 else { return nil }
        return MuesliShortcut(label, MuesliShortcut.modifiers(from: modifiers))
    }
}

// MARK: - 6. TABLE
enum ShortcutsTableLogic {
    /// Every row of the page: the five global shortcuts, the menu bar's key equivalents and the
    /// keys the list screens answer themselves.
    static func entries(config: AppConfig, menu: NSMenu?) -> [ShortcutsTableEntry] {
        let editable = ShortcutAssignment.tableOrder.map { assignment in
            ShortcutsTableEntry(id: "global-\(assignment.rawValue)", area: assignment.tableArea,
                                title: assignment.tableTitle(dictationToggles: config.isDictationCombinationToggle),
                                scope: ShortcutsScope.global, binding: .editable(assignment))
        }
        return editable + menuEntries(menu) + screenEntries
    }

    /// The table's sections in area order, each with the rows that match every word of `query`.
    static func sections(_ entries: [ShortcutsTableEntry], query: String, config: AppConfig) -> [ShortcutsTableSection] {
        let words = query.split(whereSeparator: \.isWhitespace).map(String.init)
        return ShortcutsArea.allCases.compactMap { area in
            let rows = entries.filter { $0.area == area && matches($0, words: words, config: config) }
            return rows.isEmpty ? nil : ShortcutsTableSection(area: area, entries: rows)
        }
    }

    /// The selection after the search text changes. A row the screen chose as it cleared the
    /// search stays selected, and so does the row a capture runs on. Any other edit drops the
    /// selection, so the first matching row takes it.
    static func selectionAfterSearchEdit(current: String?, held: String?, capturing: Bool) -> String? {
        held ?? (capturing ? current : nil)
    }

    /// A row matches when every word appears in its action name, its area, its scope or its key,
    /// so "meeting" also finds the rows under Meeting page. A key can be typed as its glyphs
    /// ("⌘J") or spelled out ("cmd j", "command j").
    static func matches(_ entry: ShortcutsTableEntry, words: [String], config: AppConfig) -> Bool {
        if let chord = spelledChord(words) {
            return keyCapText(for: entry, config: config) == chord
        }
        let haystack = [entry.title, entry.area.rawValue, entry.scope, keySearchText(for: entry, config: config)]
            .joined(separator: " ")
        return words.allSatisfy { haystack.range(of: $0, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
    }

    /// A search made only of modifier names and one key, such as "command j" or "ctrl opt r",
    /// read as that exact key cap ("⌘J", "⌃⌥R"), so it finds the rows with that chord rather
    /// than every title holding the letter. Nil for any other search.
    static func spelledChord(_ words: [String]) -> String? {
        let glyphs: [String: Character] = [
            "control": "⌃", "ctrl": "⌃", "option": "⌥", "opt": "⌥", "alt": "⌥",
            "shift": "⇧", "command": "⌘", "cmd": "⌘",
        ]
        var held: Set<Character> = []
        var key: String?
        for word in words.map({ $0.lowercased() }) {
            if let glyph = glyphs[word] {
                held.insert(glyph)
            } else if key == nil, word.count == 1 {
                key = word.uppercased()
            } else {
                return nil
            }
        }
        guard !held.isEmpty, let key else { return nil }
        return String("⌃⌥⇧⌘".filter(held.contains)) + key
    }

    /// What the key cap of a row reads.
    static func keyCapText(for entry: ShortcutsTableEntry, config: AppConfig) -> String {
        switch entry.binding {
        case .editable(let assignment): config[keyPath: assignment.keyPath].capText
        case .fixed(let shortcut): shortcut.label
        }
    }

    /// The key cap text with the modifier names spelled out, so "command k" finds ⌘K.
    static func keySearchText(for entry: ShortcutsTableEntry, config: AppConfig) -> String {
        let cap = keyCapText(for: entry, config: config)
        var words = [cap]
        for (glyph, names) in modifierNames where cap.contains(glyph) { words.append(names) }
        return words.joined(separator: " ")
    }

    private static let modifierNames: [(String, String)] = [
        ("⌃", "control ctrl"), ("⌥", "option opt alt"), ("⇧", "shift"), ("⌘", "command cmd"),
        ("↵", "return enter"), ("esc", "escape"), ("↑", "up arrow"), ("↓", "down arrow"),
    ]

    // MARK: Menu bar

    /// The key equivalents of the menu bar, one row each, named by their menu item. Hidden
    /// alternates such as the plain Command = of Zoom In are left out: they repeat a visible item.
    static func menuEntries(_ menu: NSMenu?) -> [ShortcutsTableEntry] {
        guard let menu else { return [] }
        var entries: [ShortcutsTableEntry] = []
        for (index, top) in menu.items.enumerated() {
            guard let submenu = top.submenu else { continue }
            for item in submenu.items where !item.isHidden && !item.isSeparatorItem && !item.keyEquivalent.isEmpty {
                guard let shortcut = shortcut(of: item) else { continue }
                let title = rowTitle(of: item)
                entries.append(ShortcutsTableEntry(
                    id: "menu-\(index)-\(title)-\(shortcut.label)",
                    area: area(ofMenu: index == 0 ? nil : submenu.title, item: item),
                    title: title, scope: ShortcutsScope.inApp, binding: .fixed(shortcut)))
            }
        }
        return entries
    }

    /// A menu item's row title. A toggle item whose menu title follows its state, such as the
    /// sidebar's Hide Sidebar and Show Sidebar, gets one stable name for both states, so the row
    /// and its id do not change with whatever the menu last showed.
    static func rowTitle(of item: NSMenuItem) -> String {
        if item.action == #selector(AppDelegate.toggleDashboardSidebar(_:)) {
            return DashboardSidebarCommand.tableTitle
        }
        return rowTitle(menuTitle: item.title.replacingOccurrences(of: "…", with: ""))
    }

    /// Names that keep their capitals inside a row title, because they name a page or feature.
    private static let properNames: Set<String> = ["Time Turner"]

    /// A menu item's title as a table row: the menu bar keeps the macOS title case ("Zoom In"),
    /// while every row of the table reads in sentence case ("Zoom in"), like the screen's own rows.
    /// The app's own name keeps its spelling, even when it spans several words, so
    /// "Hide Skilled Transcriber" and a dev lane's "Hide muesli" both read as the menu shows them.
    static func rowTitle(menuTitle: String) -> String {
        guard !properNames.contains(menuTitle) else { return menuTitle }
        let words = menuTitle.split(separator: " ", omittingEmptySubsequences: false)
        guard let first = words.first, words.count > 1 else { return menuTitle }
        let appName = AppIdentity.displayName
        let rest = words.dropFirst().joined(separator: " ")
            .components(separatedBy: appName)
            .map { $0.lowercased() }
            .joined(separator: appName)
        return String(first) + " " + rest
    }

    private static func area(ofMenu title: String?, item: NSMenuItem) -> ShortcutsArea {
        if item.action == #selector(AppDelegate.openPreferences(_:)) || item.action == #selector(AppDelegate.focusSearch(_:)) {
            return .navigation
        }
        switch title {
        case "Edit": return .editing
        case "View": return .navigation
        case "Meeting": return .recording
        default: return .appAndWindow
        }
    }

    /// A menu item's key equivalent as a list shortcut. An uppercase equivalent needs Shift.
    static func shortcut(of item: NSMenuItem) -> MuesliShortcut? {
        let equivalent = item.keyEquivalent
        guard !equivalent.isEmpty else { return nil }
        var modifiers = MuesliShortcut.modifiers(from: item.keyEquivalentModifierMask)
        if equivalent != equivalent.lowercased() { modifiers.insert(.shift) }
        if equivalent == "\r" { return MuesliShortcut(key: .returnKey, modifiers) }
        return MuesliShortcut(equivalent, modifiers)
    }

    /// The menu item that answers `shortcut`, matched the way `MuesliShortcut.isOwned(by:)` does.
    static func menuItem(owning shortcut: MuesliShortcut, in menu: NSMenu?) -> NSMenuItem? {
        guard let menu else { return nil }
        for item in menu.items {
            if let submenu = item.submenu, let owner = menuItem(owning: shortcut, in: submenu) { return owner }
            if !item.keyEquivalent.isEmpty, Self.shortcut(of: item) == shortcut { return item }
        }
        return nil
    }

    // MARK: Screen keys

    /// The keys the list screens and the meeting page answer themselves, named by their action.
    static var screenEntries: [ShortcutsTableEntry] {
        func row(_ area: ShortcutsArea, _ title: String, _ shortcut: MuesliShortcut, _ scope: String = ShortcutsScope.lists) -> ShortcutsTableEntry {
            ShortcutsTableEntry(id: "screen-\(area.rawValue)-\(title)", area: area, title: title, scope: scope, binding: .fixed(shortcut))
        }
        return [
            row(.recording, "Mark this moment", MeetingDetailShortcuts.mark, ShortcutsScope.meetingPage),
            row(.recording, "Switch Live meeting or In person", MeetingDetailShortcuts.captureMode, ShortcutsScope.meetingPage),
            row(.chat, "Ask about meetings", MeetingsBottomEdge.askShortcut),
            row(.chat, "Find in chat", ChatPopoverKeys.find),
            row(.chat, "Choose the chat model", ChatPopoverKeys.modelPicker),
            row(.chat, "Show chat settings", ChatPopoverKeys.chatSettings),
            row(.meetings, "New meeting", MeetingsBottomEdge.newMeetingShortcut),
            row(.meetings, "Next meeting", MeetingsBottomEdge.todayShortcut),
            row(.meetings, "Switch Live meeting or In person", MeetingsBottomEdge.captureModeShortcut),
            row(.meetings, "Rename", MeetingsBottomEdge.renameShortcut),
            row(.meetings, "Move to folder", MeetingsBottomEdge.moveShortcut),
            row(.meetings, "Delete", MeetingsBottomEdge.deleteShortcut),
            row(.meetings, "Show person card", MeetingsBottomEdge.personShortcut),
            row(.meetingPage, "Show notes", MeetingDetailShortcuts.notes, ShortcutsScope.meetingPage),
            row(.meetingPage, "Show transcript", MeetingDetailShortcuts.transcript, ShortcutsScope.meetingPage),
            row(.meetingPage, "Copy notes", MeetingDetailShortcuts.copy, ShortcutsScope.meetingPage),
            row(.meetingPage, "Edit notes", MeetingDetailShortcuts.edit, ShortcutsScope.meetingPage),
            row(.meetingPage, "Regenerate notes", MeetingDetailShortcuts.regenerate, ShortcutsScope.meetingPage),
            row(.meetingPage, "Change template", MeetingDetailShortcuts.template, ShortcutsScope.meetingPage),
            row(.meetingPage, "Export", MeetingDetailShortcuts.export, ShortcutsScope.meetingPage),
            row(.meetingPage, "Edit people", MeetingDetailShortcuts.people, ShortcutsScope.meetingPage),
            row(.meetingPage, "Resume recording", MeetingDetailShortcuts.resume, ShortcutsScope.meetingPage),
            row(.meetingPage, "Play or pause recording", MeetingDetailShortcuts.playPause, ShortcutsScope.meetingPage),
            row(.lists, "Run the selected action", ActivityShortcuts.primary),
            row(.lists, "Open actions", MeetingsBottomEdge.actionsShortcut),
            row(.lists, "Select the previous item", .upArrow),
            row(.lists, "Select the next item", .downArrow),
            row(.lists, "Close a panel or clear the search", .escape),
            row(.lists, "Paste to front app", ActivityShortcuts.paste),
            row(.lists, "Show details", ActivityShortcuts.details),
            row(.people, "Edit the selected name", PeopleShortcuts.primary),
            row(.people, "Play a voice sample", PeopleShortcuts.play),
            row(.people, "Show a person's meetings", .rightArrow),
            row(.people, "Hide a person's meetings", .leftArrow),
            row(.people, "Merge with another person", PeopleShortcuts.merge),
        ]
    }

    /// The screen keys a list answers itself, which the menu bar must leave free.
    static var screenShortcuts: [MuesliShortcut] {
        screenEntries.compactMap { if case .fixed(let shortcut) = $0.binding { shortcut } else { nil } }
    }
}

// MARK: - 7. CONFLICTS
/// The amber note a global shortcut gets when its keys are already taken: by another muesli
/// shortcut, a menu item, a key a list answers, or a shortcut other apps commonly use. A
/// shortcut that is turned off listens to nothing, so it never conflicts.
enum ShortcutConflictLogic {
    static func note(for assignment: ShortcutAssignment, config: AppConfig, menu: NSMenu?,
                     screenEntries: [ShortcutsTableEntry] = ShortcutsTableLogic.screenEntries) -> String? {
        guard config[keyPath: assignment.enableKeyPath] else { return nil }
        let hotkey = config[keyPath: assignment.keyPath]
        for other in ShortcutAssignment.tableOrder where other != assignment && config[keyPath: other.enableKeyPath] {
            let otherKey = config[keyPath: other.keyPath]
            let overlaps = assignment == .feedbackCapture || other == .feedbackCapture
                ? ShortcutHotkeyPolicy.feedbackCaptureHotkeysConflict(hotkey, otherKey)
                : ShortcutHotkeyPolicy.hotkeysConflict(hotkey, otherKey)
            if overlaps {
                return "Conflicts with \(other.tableTitle(dictationToggles: config.isDictationCombinationToggle))"
            }
        }
        if let shortcut = hotkey.listShortcut {
            if let item = ShortcutsTableLogic.menuItem(owning: shortcut, in: menu) {
                return "Conflicts with \(ShortcutsTableLogic.rowTitle(of: item)) in the menu"
            }
            if let entry = screenEntries.first(where: { $0.binding == .fixed(shortcut) }) {
                return "Conflicts with \(entry.title) in \(entry.area.rawValue)"
            }
        }
        switch ShortcutHotkeyPolicy.commonGlobalShortcutWarning(for: hotkey) {
        case ShortcutHotkeyPolicy.commandSpaceWarning?: return "Conflicts with Spotlight"
        case .some: return "Often used by other apps"
        case nil: return nil
        }
    }

    /// The global shortcuts with a note, in table order, for the count in the search bar.
    static func conflicting(config: AppConfig, menu: NSMenu?) -> [ShortcutAssignment] {
        ShortcutAssignment.tableOrder.filter { note(for: $0, config: config, menu: menu) != nil }
    }
}

// MARK: - 8. ROW STATE AND AVAILABILITY
/// One row of the Shortcuts page as the view draws it: its availability word, its blocked reason
/// and the one recovery action that opens the missing permission, plus the conflict note and
/// replacement offer the selected row carries.
struct ShortcutRowState: Equatable {
    let availability: String
    let reason: String?
    let recoveryTitle: String?
    let conflictNote: String?
    let replacementTitle: String?

    /// Whether the row offers a working access recovery action.
    var offersRecovery: Bool { recoveryTitle != nil }
}

enum ShortcutRowStateLogic {
    /// The availability word a row reads in its own column, in words so it never rests on a
    /// colour or a switch position alone.
    static func availability(for entry: ShortcutsTableEntry, config: AppConfig,
                             permissions: OnboardingPermissionSnapshot?) -> String {
        if entry.isFixed { return "Fixed" }
        guard let assignment = entry.assignment else { return "Fixed" }
        let enabled = config[keyPath: assignment.enableKeyPath]
        if enabled, !missingGrants(for: assignment, permissions: permissions).isEmpty {
            return "Mic access needed"
        }
        return enabled ? "On" : "Off"
    }

    /// The first missing permission a global shortcut needs for the feature it belongs to.
    static func missingGrants(for assignment: ShortcutAssignment,
                              permissions: OnboardingPermissionSnapshot?) -> [String] {
        guard let permissions else { return [] }
        switch assignment {
        // Push to talk keeps its own permission profile and never blocks the row.
        case .dictation: return []
        case .meetingRecording, .feedbackCapture, .quil, .computerUse:
            var missing: [String] = []
            if !permissions.microphone { missing.append("Microphone") }
            if !permissions.accessibility { missing.append("Accessibility") }
            if !permissions.inputMonitoring { missing.append("Input Monitoring") }
            return missing
        }
    }

    /// The reason a missing grant blocks a feature, naming the first missing permission so the
    /// reader knows which one to grant first.
    static func reason(for assignment: ShortcutAssignment, permissions: OnboardingPermissionSnapshot?) -> String? {
        guard let first = missingGrants(for: assignment, permissions: permissions).first else { return nil }
        switch first {
        case "Microphone": return "Mic access needed to use \(assignment.label)."
        case "Accessibility": return "Accessibility access is needed to use \(assignment.label)."
        default: return "Input Monitoring is needed to use \(assignment.label)."
        }
    }

    /// The whole row state a global or fixed row draws.
    static func state(for entry: ShortcutsTableEntry, config: AppConfig,
                      permissions: OnboardingPermissionSnapshot?, conflictNote: String? = nil,
                      replacementTitle: String? = nil) -> ShortcutRowState {
        let assignment = entry.assignment
        let reason = assignment.flatMap { reason(for: $0, permissions: permissions) }
        let recovery = assignment.flatMap { missingGrants(for: $0, permissions: permissions).isEmpty ? nil : "Review access" }
        return ShortcutRowState(availability: availability(for: entry, config: config, permissions: permissions),
                                reason: assignment == nil ? nil : reason,
                                recoveryTitle: assignment == nil ? nil : recovery,
                                conflictNote: conflictNote,
                                replacementTitle: replacementTitle)
    }
}

/// The competing binding that already owns a global shortcut's chord: a fixed screen key or a
/// menu item, with the words the selected conflicted row names it by.
struct ShortcutFixedCompetitor: Equatable {
    let shortcutLabel: String
    let title: String
    let area: String

    /// The sentence the selected conflicted row prints, such as
    /// `⌘J is fixed for “Ask about meetings” in Chat.`
    var sentence: String {
        "\(shortcutLabel) is fixed for “\(title)” in \(area)."
    }
}

/// The amber conflict count and the replacement offer of the Shortcuts page.
struct ShortcutConflictSummary: Equatable {
    let count: Int
    let label: String
    let firstAssignment: ShortcutAssignment?
    let competitor: ShortcutFixedCompetitor?
    let replacementTitle: String?

    static let none = ShortcutConflictSummary(count: 0, label: "", firstAssignment: nil, competitor: nil, replacementTitle: nil)

    var firstRowID: String? { firstAssignment.map { "global-\($0.rawValue)" } }
}

extension ShortcutConflictLogic {
    /// The fixed action that already owns the chord of `assignment`, in table order, or nil when
    /// no fixed key competes.
    static func fixedCompetitor(for assignment: ShortcutAssignment, config: AppConfig, menu: NSMenu?,
                                screenEntries: [ShortcutsTableEntry] = ShortcutsTableLogic.screenEntries) -> ShortcutFixedCompetitor? {
        guard config[keyPath: assignment.enableKeyPath] else { return nil }
        let hotkey = config[keyPath: assignment.keyPath]
        guard let shortcut = hotkey.listShortcut else { return nil }
        for entry in screenEntries {
            guard case .fixed(let fixed) = entry.binding, fixed == shortcut else { continue }
            return ShortcutFixedCompetitor(shortcutLabel: shortcut.label, title: entry.title, area: entry.area.rawValue)
        }
        if let item = ShortcutsTableLogic.menuItem(owning: shortcut, in: menu) {
            return ShortcutFixedCompetitor(shortcutLabel: shortcut.label,
                                           title: ShortcutsTableLogic.rowTitle(of: item), area: "the menu bar")
        }
        return nil
    }

    /// The count the search bar shows and the replacement the selected conflicted row offers.
    /// Replacing keeps the competing fixed action in place, so the offer names it and stays
    /// available until the conflict clears.
    static func summary(config: AppConfig, menu: NSMenu?,
                        screenEntries: [ShortcutsTableEntry] = ShortcutsTableLogic.screenEntries) -> ShortcutConflictSummary {
        let conflicted = ShortcutAssignment.tableOrder.filter { note(for: $0, config: config, menu: menu, screenEntries: screenEntries) != nil }
        guard let first = conflicted.first else { return .none }
        let competitor = fixedCompetitor(for: first, config: config, menu: menu, screenEntries: screenEntries)
        let replacement = competitor == nil ? nil : "Replace shortcut"
        return ShortcutConflictSummary(count: conflicted.count,
                                       label: conflicted.count == 1 ? "1 conflict" : "\(conflicted.count) conflicts",
                                       firstAssignment: first, competitor: competitor,
                                       replacementTitle: replacement)
    }
}

/// What Escape does in the Shortcuts page: it cancels an active capture before it clears the
/// search, and a page with neither lets the key go.
enum ShortcutsEscapeOrder {
    enum Action: Equatable { case cancelCapture, clearSearch, none }

    static func action(isCapturing: Bool, hasSearch: Bool) -> Action {
        if isCapturing { return .cancelCapture }
        if hasSearch { return .clearSearch }
        return .none
    }
}

// MARK: - 9. SEARCH RESULT
extension ShortcutsTableLogic {
    /// The parts one shortcut search result carries beside its highlighted title: its scope, its
    /// parent group, its availability word and its key cap. Settings search draws all four so a
    /// result reads as its row in the table does.
    struct SearchResult: Equatable {
        let title: String
        let scope: String
        let parentGroup: String
        let availability: String
        let keyCap: String

        /// The one line VoiceOver and the result's detail read.
        var detail: String {
            [scope, parentGroup, availability].filter { !$0.isEmpty }.joined(separator: " · ")
        }
    }

    static func searchResult(for entry: ShortcutsTableEntry, config: AppConfig,
                             permissions: OnboardingPermissionSnapshot? = nil) -> SearchResult {
        SearchResult(title: entry.title,
                     scope: entry.scope,
                     parentGroup: entry.area.rawValue,
                     availability: ShortcutRowStateLogic.availability(for: entry, config: config, permissions: permissions),
                     keyCap: keyCapText(for: entry, config: config))
    }

    /// The filtered row count shown beside the shortcut search field while a query is active,
    /// formatted through the shared match count style.
    static func filteredCountLabel(_ count: Int, hasQuery: Bool) -> String? {
        guard hasQuery else { return nil }
        return MuesliMatchCount.total([count])
    }
}

// MARK: - 10. METRICS
/// The numbers of the table: 36 point rows like every Raycast list, a 28 point column header,
/// and the mockup's 1.3 : 1.5 : 0.5 split of the row between action, shortcut and scope.
enum ShortcutsTableMetrics {
    static let rowHeight: CGFloat = MuesliListMetrics.rowHeight
    static let headerHeight: CGFloat = 28
    static let recorderHeight: CGFloat = 24
    /// The row's text inset from the page edge: the list's 6 point margin and the row's 10.
    static let horizontalInset: CGFloat = 16
    static let columnGap: CGFloat = 10
    /// The trailing availability column: the availability word, the Review access recovery and
    /// the global row's enablement switch sit here, clear of the variable-width key caps.
    static let availabilityWidth: CGFloat = 190
    /// The board's column split: a narrow key column, a short scope column, a fixed
    /// availability column and the action name taking the remaining width.
    static let shortcutFraction: CGFloat = 0.12
    static let scopeFraction: CGFloat = 0.15

    struct Columns: Equatable {
        let shortcut: CGFloat
        let scope: CGFloat
    }

    /// The key and scope column widths of a table `tableWidth` wide; the action name takes the rest.
    static func columns(tableWidth: CGFloat) -> Columns {
        let inner = max(tableWidth - 2 * rem(horizontalInset) - 2 * rem(columnGap), 0)
        return Columns(shortcut: (inner * shortcutFraction).rounded(),
                       scope: (inner * scopeFraction).rounded())
    }
}
