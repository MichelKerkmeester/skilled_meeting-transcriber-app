// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Templates View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI
import UniformTypeIdentifiers
import MuesliCore

// MARK: - 2. TEMPLATES PAGE LOGIC
/// Pure page helpers behind the Templates page: duplicate naming, bounded moves, dirty and save
/// checks, import banner mapping and fixture preview selection.
enum MeetingTemplatesPageLogic {
    enum MoveDirection {
        case up
        case down
    }

    struct Draft: Equatable {
        var id: String?
        var name: String
        var prompt: String
        var icon: String
        var skeleton: String

        init(
            id: String? = nil,
            name: String = "",
            prompt: String = "",
            icon: String = MeetingTemplates.customIconFallback,
            skeleton: String = ""
        ) {
            self.id = id
            self.name = name
            self.prompt = prompt
            self.icon = icon
            self.skeleton = skeleton
        }

        init(template: CustomMeetingTemplate) {
            self.init(
                id: template.id,
                name: template.name,
                prompt: template.prompt,
                icon: MeetingTemplates.normalizedCustomIcon(named: template.icon),
                skeleton: template.skeleton ?? ""
            )
        }
    }

    struct SaveCheck: Equatable {
        let nameError: Bool
        let contentError: Bool
        let skeletonDiagnostics: [MeetingTemplateSkeletonDiagnostic]
        let normalizedSkeleton: String?
        let canSave: Bool
    }

    struct ImportBanner: Equatable {
        let message: String
        let isError: Bool
    }

    static let listColumnWidth: CGFloat = 270
    /// The list column's inset above its first section heading, in unzoomed points.
    static let listTopInset: CGFloat = 4
    /// Where the detail beside the list starts: the list's inset plus the heading's own top
    /// padding, so the editor's first row and the list's first heading share a top edge.
    static var detailTopInset: CGFloat { rem(listTopInset) + MuesliListSectionHeader.topInset }
    static let singleColumnThreshold: CGFloat = 900
    static let minimumWindowWidth: CGFloat = DashboardWindowLayout.minimumContentWidth
    static let minimumWindowHeight: CGFloat = DashboardWindowLayout.minimumContentHeight

    static func showsSingleColumn(width: CGFloat) -> Bool {
        width < singleColumnThreshold
    }

    static func duplicatedName(for name: String, existingNames: [String]) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let base = trimmed.isEmpty ? "Template Copy" : "\(trimmed) Copy"
        let existing = Set(existingNames.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() })
        if !existing.contains(base.lowercased()) { return base }
        var suffix = 2
        while existing.contains("\(base) \(suffix)".lowercased()) {
            suffix += 1
        }
        return "\(base) \(suffix)"
    }

    static func destinationIndex(from index: Int, direction: MoveDirection, count: Int) -> Int? {
        guard count > 1, index >= 0, index < count else { return nil }
        let target = direction == .up ? index - 1 : index + 1
        guard target >= 0, target < count else { return nil }
        return target
    }

    static func moved<T>(_ items: [T], at index: Int, direction: MoveDirection) -> [T] {
        guard let target = destinationIndex(from: index, direction: direction, count: items.count) else {
            return items
        }
        var copy = items
        let item = copy.remove(at: index)
        copy.insert(item, at: target)
        return copy
    }

    static func isDirty(draft: Draft, original: Draft?) -> Bool {
        if let original {
            return draft != original
        }
        return !draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !draft.prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !draft.skeleton.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || draft.icon != MeetingTemplates.customIconFallback
    }

    static func normalizedSkeletonText(_ skeleton: String) -> String? {
        let trimmed = skeleton.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    static func validateSave(name: String, prompt: String, skeleton: String) -> SaveCheck {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPrompt = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedSkeleton = normalizedSkeletonText(skeleton)
        let diagnostics = MeetingTemplateSkeletonValidator.validate(normalizedSkeleton)
        let nameError = trimmedName.isEmpty
        let contentError = trimmedPrompt.isEmpty && normalizedSkeleton == nil
        return SaveCheck(
            nameError: nameError,
            contentError: contentError,
            skeletonDiagnostics: diagnostics,
            normalizedSkeleton: normalizedSkeleton,
            canSave: !nameError && !contentError && diagnostics.isEmpty
        )
    }

    static func defaultTemplateIDAfterDelete(deletedID: String, currentDefaultID: String) -> String {
        deletedID == currentDefaultID ? MeetingTemplates.autoID : currentDefaultID
    }

    static func reconciledSelection(
        selectedID: String?,
        previousOrder: [String],
        newOrder: [String],
        starterIDs: [String]
    ) -> String? {
        guard let selectedID else { return nil }
        if newOrder.contains(selectedID) { return selectedID }
        if let oldIndex = previousOrder.firstIndex(of: selectedID) {
            let survivors = Set(newOrder)
            if let after = previousOrder[(oldIndex + 1)...].first(where: survivors.contains) { return after }
            if let before = previousOrder[..<oldIndex].last(where: survivors.contains) { return before }
        }
        return starterIDs.first ?? newOrder.first
    }

    static func importBanner(for message: String) -> ImportBanner {
        let lower = message.lowercased()
        let isError = lower.hasPrefix("could not") || lower.contains("newer version")
        return ImportBanner(message: message, isError: isError)
    }

    static func defaultFixture() -> MeetingTemplatePreviewFixture {
        MeetingTemplateSkeleton.fixtures[0]
    }

    static func fixture(id: String) -> MeetingTemplatePreviewFixture {
        MeetingTemplateSkeleton.fixtures.first { $0.id == id } ?? defaultFixture()
    }

    static func skeletonContainsPlaceholder(_ skeleton: String) -> Bool {
        MeetingTemplateSkeletonParser.parse(skeleton).tokens.contains { token in
            if case .literal = token { return false }
            return true
        }
    }

    /// One heading the instructions ask for: its level, two or three, and its title.
    struct PromptHeading: Equatable {
        let level: Int
        let title: String
    }

    /// The level-two and level-three headings of the instructions, in order. A heading inside a
    /// fenced code block is an example, not a section, so fences are skipped.
    static func promptHeadings(_ prompt: String) -> [PromptHeading] {
        var headings: [PromptHeading] = []
        var inFence = false
        for line in prompt.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("```") {
                inFence.toggle()
                continue
            }
            guard !inFence else { continue }
            let level: Int
            if trimmed.hasPrefix("### ") {
                level = 3
            } else if trimmed.hasPrefix("## ") {
                level = 2
            } else {
                continue
            }
            let title = String(trimmed.dropFirst(level + 1)).trimmingCharacters(in: .whitespaces)
            if !title.isEmpty { headings.append(PromptHeading(level: level, title: title)) }
        }
        return headings
    }

    /// The section titles an instruction-only template asks the model for, which the preview
    /// lists instead of echoing the instructions.
    static func promptHeadingOutline(_ prompt: String) -> [String] {
        promptHeadings(prompt).map(\.title)
    }

    /// The model placeholder a heading gets when a layout is made from the instructions. Only
    /// three sections have one, so any other heading keeps the text written under it.
    static func modelPlaceholder(forHeading title: String) -> MeetingTemplatePlaceholder? {
        let lower = title.lowercased()
        if lower.contains("action") { return .action_items }
        if lower.contains("decision") { return .decisions }
        if lower.contains("summary") || lower.contains("overview") { return .summary }
        return nil
    }

    /// How many headings of the instructions would get no generated content in a layout made
    /// from them, which the heading helper states before it is used.
    static func sectionsWithoutModelPlaceholder(_ prompt: String) -> Int {
        promptHeadings(prompt).filter { modelPlaceholder(forHeading: $0.title) == nil }.count
    }

    /// A layout made from the instructions' level-two and level-three headings, each heading
    /// kept at its level, under the app-filled title, date and attendees lines.
    static func skeletonFromPromptHeadings(_ prompt: String) -> String? {
        let headings = promptHeadings(prompt)
        guard !headings.isEmpty else { return nil }
        var skeleton = "# {{title}}\n\nDate: {{date}}\nAttendees: {{attendees}}\n"
        for heading in headings {
            skeleton += "\n\(String(repeating: "#", count: heading.level)) \(heading.title)\n"
            if let placeholder = modelPlaceholder(forHeading: heading.title) {
                skeleton += "\(placeholder.token)\n"
            }
        }
        return skeleton.trimmingCharacters(in: .whitespacesAndNewlines) + "\n"
    }

    /// The heading helper's note: how many headings it found and how many of them would keep
    /// only the text written under them, so the operator chooses with the limit in view.
    static func headingHelperNote(headingCount: Int, withoutPlaceholder: Int) -> (lead: String, rest: String) {
        let lead = "Your instructions contain \(headingCount) \(headingCount == 1 ? "heading" : "headings")."
        let copies = "Create layout from headings copies \(headingCount == 1 ? "it" : "them") here."
        let limit: String
        if withoutPlaceholder == 0 {
            limit = "Each one gets a placeholder the model fills."
        } else {
            let sections = withoutPlaceholder == 1 ? "1 section" : "\(withoutPlaceholder) sections"
            limit = "Only Summary, Action Items and Decisions have a placeholder the model fills, so \(withoutPlaceholder == headingCount ? "" : "the other ")\(sections) would keep the text you write under \(withoutPlaceholder == 1 ? "it" : "them"). Keep instructions only if you want the model to write every section."
        }
        return (lead, "\(copies) \(limit)")
    }

    static func starterSkeleton() -> String {
        "# {{title}}\n\nDate: {{date}}\nAttendees: {{attendees}}\n\n## Summary\n{{summary}}\n\n## Action Items\n{{action_items}}\n\n## Decisions\n{{decisions}}\n"
    }

    /// The fallback when the caret of the skeleton editor is out of reach: the token goes on a
    /// line of its own at the end, never glued to the last heading.
    static func appendingPlaceholder(_ token: String, to skeleton: String) -> String {
        if skeleton.isEmpty || skeleton.hasSuffix("\n") { return skeleton + token }
        return skeleton + "\n" + token
    }

    /// The line under the skeleton editor that counts the placeholder errors, with the verb
    /// agreeing with the count.
    static func validationSummary(errorCount: Int) -> String {
        errorCount == 1
            ? "1 placeholder error blocks saving."
            : "\(errorCount) placeholder errors block saving."
    }

    /// The count line the action bar shows, such as "2 custom, 6 starters".
    static func countLine(customCount: Int, starterCount: Int) -> String {
        "\(customCount) custom, \(starterCount) \(starterCount == 1 ? "starter" : "starters")"
    }

    struct EditorActions: Equatable {
        let showsSave: Bool
        let showsCancel: Bool
    }

    /// Save appears only once the draft differs from what is stored. Cancel also stays on an
    /// untouched new draft, which is the only way out of it besides picking another row.
    static func editorActions(isDirty: Bool, isNew: Bool) -> EditorActions {
        EditorActions(showsSave: isDirty, showsCancel: isDirty || isNew)
    }

    /// The selection the page opens with when nothing is selected yet. With no custom templates
    /// the detail pane shows Auto rather than a second empty state beside the empty list.
    static func initialSelection(current: String?, hasDraft: Bool, customIDs: [String]) -> String? {
        guard current == nil, !hasDraft, customIDs.isEmpty else { return current }
        return MeetingTemplates.autoID
    }

    enum PrimaryAction: Equatable {
        case save
        case edit
        case duplicate

        var title: String {
            switch self {
            case .save: return "Save"
            case .edit: return "Edit template"
            case .duplicate: return "Duplicate to edit"
            }
        }
    }

    /// The action the bar's primary button and Return run: Save for a changed or new draft,
    /// Edit for a stored custom template, and Duplicate to edit for a read-only starter.
    static func primaryAction(hasDraft: Bool, isNewDraft: Bool, isDirty: Bool, starterSelected: Bool) -> PrimaryAction? {
        if hasDraft { return isDirty || isNewDraft ? .save : .edit }
        return starterSelected ? .duplicate : nil
    }

    // MARK: Order and copy

    /// The list and keyboard order: the operator's custom templates first, then the starters,
    /// so Up and Down walk the rows in the order the screen shows them.
    static func listOrder(customIDs: [String], starterIDs: [String]) -> [String] {
        customIDs + starterIDs
    }

    /// The one line under the Starters heading.
    static let startersNote = "Read-only. Duplicate one to change it."

    /// What the Auto starter is for, since its name suggests it picks a template.
    static let autoNote = (
        lead: "Auto is the general fallback.",
        rest: "It is used when a meeting has no template and no default is set, and when the default template is deleted. It does not choose a template for you."
    )

    /// What every starter's detail says about editing it.
    static let starterNote = (
        lead: "Starters are read-only.",
        rest: "Duplicate one to change it. Your copy appears under Custom and will not pick up later changes to the starter."
    )

    /// The rule between the two text blocks, as the summary call applies it.
    static let layoutRule = "When a layout is set the model must follow it, and your instructions guide the content. Leave it empty and your instructions decide the layout."

    static let instructionsCaption = "What the model should write and how"

    /// The help line of the Instructions block, which depends on whether a layout decides the headings.
    static func instructionsHelp(hasLayout: Bool) -> String {
        hasLayout
            ? "Sent with every summary, before the layout. Describe focus and tone. The layout below decides the headings."
            : "Sent with every summary. Write the sections you want, what goes in each and the tone. Placeholders such as {{title}} are not filled here."
    }

    /// The help line of the Output layout block.
    static func layoutHelp(hasLayout: Bool) -> String {
        hasLayout
            ? "The model keeps these headings in this order and replaces each placeholder. Any other line is kept as you wrote it."
            : "The exact headings and order of the notes. " + layoutRule
    }

    static let emptyLayoutHint = "Empty. This template uses the layout written in its instructions."
    static let chipNote = "Click a chip to insert it at the cursor. Placeholders only work in the layout."

    /// The status line under the name, such as "Custom template · Default for new meetings ·
    /// Edited, not saved".
    static func statusLine(isNew: Bool, isDefault: Bool, isDirty: Bool) -> String {
        var parts = [isNew ? "New template" : "Custom template"]
        if !isNew { parts.append(isDefault ? "Default for new meetings" : "Not the default") }
        if isDirty { parts.append(isNew ? "Not saved" : "Edited, not saved") }
        return parts.joined(separator: " · ")
    }

    static let defaultSwitchTitle = "Use for new meetings"

    /// The line under the default switch, which says what the switch does in its current state.
    static func defaultSwitchHelp(isSaved: Bool, isOn: Bool, currentDefaultName: String?) -> String {
        guard isSaved else { return "Save the template first." }
        if isOn {
            return "New meetings are summarised with this template. You can still switch one meeting's template from its Template menu. Off falls back to Auto."
        }
        let current = currentDefaultName ?? "Auto"
        return "Off. New meetings use \(current). Turn on to use this template instead."
    }

    /// The preview intro for a template with no layout: the output depends on the meeting.
    static func outlineIntro(sectionCount: Int) -> String {
        sectionCount == 0
            ? "With instructions only, the exact output depends on the meeting. Your instructions name no sections, so the model decides the layout."
            : "With instructions only, the exact output depends on the meeting. These are the sections the model is asked for:"
    }
}

// MARK: - 2b. KEYS
/// The keys the Templates page answers itself, shown beside their actions in the bar and panel.
enum TemplatesShortcuts {
    static let actions = MeetingsBottomEdge.actionsShortcut
    static let newTemplate = MeetingsBottomEdge.newMeetingShortcut
    static let duplicate = MuesliShortcut("d", .command)
    static let delete = MeetingsBottomEdge.deleteShortcut
    static let importFile = MuesliShortcut("i", [.command, .shift])
    static let exportFile = MuesliShortcut("e", .command)
}

// MARK: - 3. BANNER MESSAGE
private struct TemplatesBannerMessage: Identifiable, Equatable {
    let id = UUID()
    let message: String
    let isError: Bool
}

// MARK: - 4. TEMPLATES PAGE
/// The Templates page, laid out as the other library lists: a list column with the operator's
/// custom templates above the read-only starters, a detail pane for reading a starter or editing
/// a custom template as a guided stack of instructions, output layout and preview, and the action
/// bar with the count, New template, the primary action and the Command-K panel. The page labels
/// the stored prompt and skeleton as Instructions and Output layout.
struct TemplatesPage: View {
    let appState: AppState
    let controller: MuesliController
    /// The dashboard sidebar the Command-K panel offers to show or hide. Absent outside the
    /// dashboard, so a page drawn on its own lists no sidebar row.
    @Environment(DashboardSidebarPresentation.self) private var dashboardSidebar: DashboardSidebarPresentation?
    @Environment(\.templatesPageRenderState) private var renderState

    private enum PendingAction: Equatable {
        case select(String)
        case newDraft
        case duplicate(String)
    }

    @State private var selection: String?
    @State private var draft: MeetingTemplatesPageLogic.Draft?
    @State private var pendingAction: PendingAction?
    @State private var templateToDelete: CustomMeetingTemplate?
    @State private var banner: TemplatesBannerMessage?
    @State private var isImporting = false
    @State private var previewFixtureID: String = MeetingTemplatesPageLogic.defaultFixture().id
    @State private var showInstructionTail = false
    @State private var showNameError = false
    @State private var showContentError = false
    @State private var saveError: String?
    @State private var narrowShowsDetail = false
    @State private var panel = MuesliActionPanelState()
    @State private var showIconPicker = false
    @State private var iconAnchor = MuesliMenuAnchorModel()
    /// Set when the operator chose to keep an instruction-only template, which hides the
    /// heading helper until another template is opened.
    @State private var keepsInstructionsOnly = false
    @FocusState private var nameFocused: Bool
    @FocusState private var skeletonFocused: Bool
    @FocusState private var promptFocused: Bool

    private var customTemplates: [CustomMeetingTemplate] {
        appState.config.customMeetingTemplates
    }

    private var starters: [MeetingTemplateDefinition] {
        [MeetingTemplates.auto] + MeetingTemplates.builtIns
    }

    private var defaultID: String {
        appState.config.defaultMeetingTemplateID
    }

    private var orderedIDs: [String] {
        MeetingTemplatesPageLogic.listOrder(customIDs: customTemplates.map(\.id), starterIDs: starters.map(\.id))
    }

    private var selectedDefinition: MeetingTemplateDefinition? {
        if let starter = starters.first(where: { $0.id == selection }) {
            return starter
        }
        if let custom = customTemplates.first(where: { $0.id == selection }) {
            return MeetingTemplates.customDefinition(from: custom)
        }
        return nil
    }

    private var storedDraft: MeetingTemplatesPageLogic.Draft? {
        guard let id = draft?.id, let template = customTemplates.first(where: { $0.id == id }) else {
            return nil
        }
        return MeetingTemplatesPageLogic.Draft(template: template)
    }

    private var isDirty: Bool {
        guard let draft else { return false }
        return MeetingTemplatesPageLogic.isDirty(draft: draft, original: storedDraft)
    }

    private var draftBinding: Binding<MeetingTemplatesPageLogic.Draft> {
        Binding(
            get: { draft ?? MeetingTemplatesPageLogic.Draft() },
            set: { draft = $0 }
        )
    }

    private var isNewDraft: Bool {
        draft != nil && draft?.id == nil
    }

    private var primaryAction: MeetingTemplatesPageLogic.PrimaryAction? {
        MeetingTemplatesPageLogic.primaryAction(
            hasDraft: draft != nil,
            isNewDraft: isNewDraft,
            isDirty: isDirty,
            starterSelected: draft == nil && starters.contains { $0.id == selection }
        )
    }

    var body: some View {
        let root = actionSections()
        return VStack(spacing: 0) {
            pageContent
                .overlay(alignment: .bottomTrailing) {
                    if panel.isOpen { panelOverlay(root) }
                }
            MuesliActionBar(
                title: "Templates",
                detail: MeetingTemplatesPageLogic.countLine(customCount: customTemplates.count, starterCount: starters.count),
                secondaryLabel: "New template",
                secondaryShortcut: TemplatesShortcuts.newTemplate,
                onSecondary: { beginNewTemplate() },
                primaryLabel: primaryAction?.title,
                onPrimary: { runPrimary() },
                onActions: { togglePanel() }
            )
        }
        .background(MuesliTheme.backgroundBase)
        .muesliKeyMonitor(
            isActive: templateToDelete == nil && pendingAction == nil,
            editorShortcuts: [TemplatesShortcuts.actions]
        ) { command, focus in
            handleKey(command, focus: focus, root: root)
        }
        .onChange(of: panel.query) { _, _ in panel.selection = nil }
        .onChange(of: appState.config.customMeetingTemplates.map(\.id)) { previous, current in
            reconcileSelection(previousCustomIDs: previous, currentCustomIDs: current)
        }
        .onAppear {
            applyRenderStateIfNeeded()
            selection = MeetingTemplatesPageLogic.initialSelection(
                current: selection,
                hasDraft: draft != nil,
                customIDs: customTemplates.map(\.id)
            )
        }
        .onDisappear { panel.close() }
        .alert(
            "Discard unsaved changes?",
            isPresented: Binding(
                get: { pendingAction != nil },
                set: { if !$0 { pendingAction = nil } }
            )
        ) {
            Button("Cancel", role: .cancel) {
                pendingAction = nil
            }
            Button("Discard", role: .destructive) {
                let action = pendingAction
                pendingAction = nil
                if let action { run(action) }
            }
        } message: {
            Text("Your edits to this template have not been saved.")
        }
        .alert(
            "Delete \"\(templateToDelete?.name ?? "")\"?",
            isPresented: Binding(
                get: { templateToDelete != nil },
                set: { if !$0 { templateToDelete = nil } }
            )
        ) {
            Button("Cancel", role: .cancel) {
                templateToDelete = nil
            }
            Button("Delete", role: .destructive) {
                confirmDelete()
            }
        } message: {
            Text("This template will be permanently removed. Existing meetings will keep their saved template snapshot.")
        }
    }

    private var pageContent: some View {
        GeometryReader { proxy in
            let singleColumn = MeetingTemplatesPageLogic.showsSingleColumn(width: proxy.size.width)
            VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
                if let banner {
                    bannerView(banner)
                }
                if singleColumn {
                    if narrowShowsDetail {
                        detailPane(singleColumn: true)
                    } else {
                        listColumn()
                    }
                } else {
                    HStack(alignment: .top, spacing: 0) {
                        listColumn()
                            .frame(width: rem(MeetingTemplatesPageLogic.listColumnWidth))
                        Rectangle()
                            .fill(MuesliTheme.listHairline)
                            .frame(width: MuesliTheme.hairline)
                        detailPane(singleColumn: false)
                            .frame(maxWidth: .infinity, alignment: .topLeading)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
            }
            // The page sits against the sidebar like the other library lists rather than
            // centring in the wide-page cap, which left a dead band beside the list. The editor
            // column carries its own cap instead.
            .padding(.horizontal, MuesliTheme.pageInset)
            .padding(.top, MuesliTheme.pageTop)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    // MARK: - 5. ACTION PANEL

    /// The Command-K panel: the selected template's actions first, then the page's own.
    private func actionSections() -> [MuesliActionSection] {
        var sections: [MuesliActionSection] = []
        if draft == nil, let starter = starters.first(where: { $0.id == selection }) {
            var actions = [
                MuesliAction(id: "duplicate", title: "Duplicate to edit", symbol: "plus.square.on.square",
                             shortcut: TemplatesShortcuts.duplicate) { requestDuplicate(starter.id) },
            ]
            if defaultID != starter.id {
                actions.append(MuesliAction(id: "set-default", title: "Set as default", symbol: "star") {
                    controller.updateDefaultMeetingTemplate(id: starter.id)
                })
            }
            sections.append(MuesliActionSection(id: "starter", title: starter.title, actions: actions))
        } else if let id = draft?.id, let template = customTemplates.first(where: { $0.id == id }) {
            let index = customTemplates.firstIndex(where: { $0.id == id })
            var actions: [MuesliAction] = []
            if isDirty {
                actions.append(MuesliAction(id: "save", title: "Save", symbol: "checkmark") { persistDraft() })
            }
            if defaultID != id {
                actions.append(MuesliAction(id: "set-default", title: "Set as default", symbol: "star") {
                    controller.updateDefaultMeetingTemplate(id: id)
                })
            }
            actions.append(MuesliAction(id: "duplicate", title: "Duplicate", symbol: "plus.square.on.square",
                                        shortcut: TemplatesShortcuts.duplicate) { requestDuplicate(id) })
            actions.append(MuesliAction(id: "move-up", title: "Move up", symbol: "arrow.up",
                                        isEnabled: !isDirty && index != 0) {
                moveTemplate(id: id, direction: .up)
            })
            actions.append(MuesliAction(id: "move-down", title: "Move down", symbol: "arrow.down",
                                        isEnabled: !isDirty && index != customTemplates.count - 1) {
                moveTemplate(id: id, direction: .down)
            })
            sections.append(MuesliActionSection(id: "template", title: template.name, actions: actions))
            sections.append(MuesliActionSection(id: "template-delete", actions: [
                MuesliAction(id: "delete", title: "Delete…", symbol: "trash",
                             shortcut: TemplatesShortcuts.delete, role: .destructive,
                             isEnabled: !isDirty) {
                    templateToDelete = template
                },
            ]))
        } else if isNewDraft {
            sections.append(MuesliActionSection(id: "draft", title: "New template", actions: [
                MuesliAction(id: "save", title: "Save", symbol: "checkmark") { persistDraft() },
                MuesliAction(id: "cancel", title: "Cancel", symbol: "xmark") { cancelDraft() },
            ]))
        }
        sections.append(MuesliActionSection(id: "page", title: "Templates", actions: [
            MuesliAction(id: "new", title: "New template", symbol: "plus",
                         shortcut: TemplatesShortcuts.newTemplate) { beginNewTemplate() },
            MuesliAction(id: "import", title: "Import templates…", symbol: "square.and.arrow.down",
                         shortcut: TemplatesShortcuts.importFile, isEnabled: !isImporting) { importTemplates() },
            MuesliAction(id: "export", title: "Export templates…", symbol: "square.and.arrow.up",
                         shortcut: TemplatesShortcuts.exportFile,
                         isEnabled: !customTemplates.isEmpty) { exportTemplates() },
        ]))
        sections.append(contentsOf: DashboardSidebarCommand.panelSections(dashboardSidebar))
        return sections
    }

    private func togglePanel() {
        if panel.isOpen {
            panel.close()
        } else {
            panel.open()
        }
    }

    private func runPanelAction(_ action: MuesliAction) {
        guard let action = panel.run(action) else { return }
        action.perform()
    }

    private func panelOverlay(_ root: [MuesliActionSection]) -> some View {
        ZStack(alignment: .bottomTrailing) {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture { panel.close() }
                .accessibilityHidden(true)
            MuesliActionPanel(
                pageTitle: panel.pageTitle,
                sections: panel.visibleSections(root: root),
                selectedID: panel.selectedID(root: root),
                query: $panel.query,
                onRun: runPanelAction
            )
            .padding(.trailing, MuesliTheme.spacing8)
            .padding(.bottom, MuesliTheme.spacing6)
        }
    }

    @ViewBuilder
    private func bannerView(_ banner: TemplatesBannerMessage) -> some View {
        HStack(alignment: .top, spacing: MuesliTheme.spacing8) {
            MuesliIcon((banner.isError) ? .warning : .info, size: MuesliTheme.glyphSmall)
                .accessibilityHidden(true)
            Text(banner.message)
                .font(MuesliTheme.callout())
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button {
                self.banner = nil
            } label: {
                MuesliIcon(.x, size: MuesliTheme.glyphSmall)
                    .frame(width: rem(28), height: rem(28))
            }
            .buttonStyle(.muesli(.quiet))
            .accessibilityLabel("Dismiss message")
        }
        .foregroundStyle(banner.isError ? MuesliTheme.destructiveText : MuesliTheme.textSecondary)
        .padding(.horizontal, MuesliTheme.spacing12)
        .padding(.vertical, MuesliTheme.spacing8)
        .background(MuesliTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
        .overlay {
            RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: MuesliTheme.hairline)
        }
    }

    // MARK: - 6. LIST COLUMN

    @ViewBuilder
    private func listColumn() -> some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                MuesliListSectionHeader(title: "Custom")
                if customTemplates.isEmpty {
                    MuesliEmptyState(
                        symbol: "doc.text",
                        title: "No custom templates yet",
                        detail: "Create a template to reuse your meeting instructions and output layout."
                    ) {
                        HStack(spacing: MuesliTheme.spacing8) {
                            Button { beginNewTemplate() } label: {
                                buttonLabel("New template")
                            }
                            .buttonStyle(.muesli(.secondary))
                            Button { importTemplates() } label: {
                                buttonLabel("Import", weight: .regular)
                            }
                            .buttonStyle(.muesli(.quiet))
                            .disabled(isImporting)
                        }
                    }
                    .padding(.horizontal, MuesliTheme.spacing8)
                    .padding(.top, MuesliTheme.spacing16)
                    .padding(.bottom, MuesliTheme.spacing24)
                } else {
                    ForEach(customTemplates) { template in
                        customRow(template)
                    }
                }
                MuesliListSectionHeader(title: "Starters")
                Text(MeetingTemplatesPageLogic.startersNote)
                    .font(MuesliTheme.metadata())
                    .foregroundStyle(MuesliTheme.textTertiary)
                    .padding(.horizontal, MuesliTheme.spacing8)
                    .padding(.bottom, MuesliTheme.spacing6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                ForEach(starters) { definition in
                    starterRow(definition)
                }
            }
            .padding(.horizontal, MuesliTheme.spacing6)
            .padding(.top, rem(MeetingTemplatesPageLogic.listTopInset))
            .padding(.bottom, MuesliTheme.spacing12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func starterRow(_ definition: MeetingTemplateDefinition) -> some View {
        let isSelected = selection == definition.id && draft == nil
        var accessories: [MuesliListAccessory] = []
        if defaultID == definition.id {
            accessories.append(.tag("Default", .accent))
        }
        if definition.kind == .auto {
            accessories.append(.tag("Fallback", .neutral))
        }
        // Every built-in starter carries a skeleton, so a chip on starters would say nothing
        // and cost title width; the detail pane and VoiceOver still name it.
        let label = "\(definition.title), \(kindLabel(definition.kind)) starter\(definition.kind == .auto ? ", fallback" : "")\(defaultID == definition.id ? ", default" : ""), \(definition.skeleton == nil ? "no output layout" : "has output layout")"
        return MuesliListRow(
            icon: .symbol(definition.icon),
            title: definition.title,
            accessories: accessories,
            isSelected: isSelected,
            accessibilityHint: "View starter",
            onSelect: { requestSelection(definition.id) },
            onActivate: { requestSelection(definition.id) }
        )
        .help(definition.title)
        .accessibilityLabel(Text(label))
    }

    private func customRow(_ template: CustomMeetingTemplate) -> some View {
        let isSelected = selection == template.id && draft?.id == template.id
        var accessories: [MuesliListAccessory] = []
        if defaultID == template.id {
            accessories.append(.tag("Default", .accent))
        }
        if template.skeleton != nil {
            accessories.append(.tag("Layout", .neutral))
        }
        let label = "\(template.name), custom\(defaultID == template.id ? ", default" : ""), \(template.skeleton == nil ? "no output layout" : "has output layout")"
        let index = customTemplates.firstIndex(where: { $0.id == template.id })
        return MuesliListRow(
            icon: .symbol(MeetingTemplates.normalizedCustomIcon(named: template.icon)),
            title: template.name,
            accessories: accessories,
            isSelected: isSelected,
            accessibilityHint: "Edit template",
            onSelect: { requestSelection(template.id) },
            onActivate: {
                requestSelection(template.id)
                nameFocused = true
            }
        )
        .help(template.name)
        .accessibilityLabel(Text(label))
        .muesliItemContextMenu(
            itemID: Self.menuItemID(template.id),
            title: template.name,
            sections: templateMenuSections(template, index: index),
            onSelect: { requestSelection(template.id) }
        )
        .accessibilityAction(named: "Move up") {
            moveTemplate(id: template.id, direction: .up)
        }
        .accessibilityAction(named: "Move down") {
            moveTemplate(id: template.id, direction: .down)
        }
        .draggable(template.id)
        .dropDestination(for: String.self) { items, _ in
            guard !isDirty,
                  let sourceID = items.first,
                  let targetIndex = customTemplates.firstIndex(where: { $0.id == template.id }),
                  sourceID != template.id else { return false }
            return controller.moveCustomMeetingTemplate(id: sourceID, toIndex: targetIndex)
        }
    }

    /// The registry id of a custom template row, which the context-menu key opens by.
    static func menuItemID(_ id: String) -> String { "template-\(id)" }

    /// The actions a custom template row offers in the anchored item menu: edit and duplicate,
    /// then reorder, then delete. Reorder and delete wait while the draft has unsaved edits.
    private func templateMenuSections(_ template: CustomMeetingTemplate, index: Int?) -> [MuesliActionSection] {
        [
            MuesliActionSection(id: "template", title: template.name, actions: [
                MuesliAction(id: "edit", title: "Edit", symbol: "pencil") { requestSelection(template.id) },
                MuesliAction(id: "duplicate", title: "Duplicate", symbol: "plus.square.on.square") {
                    requestDuplicate(template.id)
                },
            ]),
            MuesliActionSection(id: "order", actions: [
                MuesliAction(id: "move-up", title: "Move up", symbol: "arrow.up",
                             isEnabled: !isDirty && index != 0) {
                    moveTemplate(id: template.id, direction: .up)
                },
                MuesliAction(id: "move-down", title: "Move down", symbol: "arrow.down",
                             isEnabled: !isDirty && index != customTemplates.count - 1) {
                    moveTemplate(id: template.id, direction: .down)
                },
            ]),
            MuesliActionSection(id: "delete", actions: [
                MuesliAction(id: "delete", title: "Delete…", symbol: "trash", role: .destructive,
                             isEnabled: !isDirty) {
                    templateToDelete = template
                },
            ]),
        ]
    }

    // MARK: - 7. DETAIL PANE

    @ViewBuilder
    private func detailPane(singleColumn: Bool) -> some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
            if singleColumn {
                Button {
                    narrowShowsDetail = false
                } label: {
                    HStack(spacing: MuesliTheme.spacing6) {
                        MuesliIcon(.caretLeft, size: MuesliTheme.glyphMedium)
                        Text("Back")
                    }
                    .font(MuesliTheme.callout())
                    .padding(.horizontal, MuesliTheme.spacing8)
                    .frame(minHeight: rem(28))
                }
                .buttonStyle(.muesli(.quiet))
                .accessibilityLabel("Back to templates")
            }
            ScrollView {
                VStack(alignment: .leading, spacing: MuesliTheme.spacing16) {
                    if draft != nil {
                        editorPane()
                    } else if let definition = selectedDefinition {
                        starterDetail(definition)
                    } else {
                        noSelectionState
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, MuesliTheme.spacing16)
            }
        }
        .padding(.leading, singleColumn ? 0 : MuesliTheme.spacing20)
        // Beside the list the detail starts where the list's first section heading starts, the
        // list's own top inset plus the heading's top padding, so the two columns share a top
        // edge instead of the editor pressing against the window's top.
        .padding(.top, singleColumn ? 0 : MeetingTemplatesPageLogic.detailTopInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    @ViewBuilder
    private var noSelectionState: some View {
        MuesliEmptyState(
            symbol: "doc.text",
            title: "Select a template or create one",
            detail: "Choose a starter or custom template on the left, or create a new template."
        )
        .padding(.top, TemplatesViewMetrics.emptyStateTopInset)
    }

    @ViewBuilder
    private func starterDetail(_ definition: MeetingTemplateDefinition) -> some View {
        let hasLayout = !(definition.skeleton ?? "").isEmpty
        VStack(alignment: .leading, spacing: MuesliTheme.spacing20) {
            HStack(alignment: .top, spacing: MuesliTheme.spacing12) {
                MuesliStoredIcon(symbol: definition.icon, size: MuesliTheme.glyphLarge)
                    .foregroundStyle(MuesliTheme.accentText)
                    .frame(width: rem(36), height: rem(36))
                    .background(MuesliTheme.accentSubtle, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: MuesliTheme.spacing4) {
                    Text(definition.title)
                        .font(MuesliTheme.title2())
                        .foregroundStyle(MuesliTheme.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    HStack(spacing: MuesliTheme.spacing8) {
                        if let category = definition.category {
                            MuesliBadge(text: category, tone: .neutral)
                        }
                        MuesliBadge(text: "Starter", tone: .neutral)
                        // Default before Fallback, the order the list row shows them in.
                        if defaultID == definition.id {
                            MuesliBadge(text: "Default", tone: .accent)
                        }
                        if definition.kind == .auto {
                            MuesliBadge(text: "Fallback", tone: .neutral)
                        }
                    }
                }
                Spacer(minLength: 0)
                if defaultID != definition.id {
                    Button {
                        controller.updateDefaultMeetingTemplate(id: definition.id)
                    } label: {
                        buttonLabel("Set as default")
                    }
                    .buttonStyle(.muesli(.quiet))
                }
                Button {
                    beginDuplicate(id: definition.id)
                } label: {
                    buttonLabel("Duplicate to edit")
                }
                .buttonStyle(.muesli(.primary))
                .help("Copy this starter into a new custom template")
            }
            if definition.kind == .auto {
                MuesliCallout(MuesliCallout.lead(MeetingTemplatesPageLogic.autoNote.lead, MeetingTemplatesPageLogic.autoNote.rest))
            }
            MuesliCallout(MuesliCallout.lead(MeetingTemplatesPageLogic.starterNote.lead, MeetingTemplatesPageLogic.starterNote.rest))
            // The same block headers, well and type as the editor a duplicate opens in, read-only,
            // so a starter reads as the template it will become rather than as a different page.
            // The editor's help lines are left out because they tell the reader what to write.
            VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
                MuesliFormSectionHeader("Instructions", caption: MeetingTemplatesPageLogic.instructionsCaption)
                readOnlyText(definition.promptBody, design: .default)
            }
            VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
                if let skeleton = definition.skeleton, hasLayout {
                    MuesliFormSectionHeader("Output layout")
                    readOnlyText(skeleton, design: .monospaced)
                } else {
                    MuesliFormSectionHeader(
                        "Output layout",
                        help: "None. \(definition.title) uses the layout written in its instructions."
                    )
                }
            }
        }
        .frame(maxWidth: MuesliTheme.editorColumnMaxWidth, alignment: .leading)
    }

    /// A button's label in the shared geometry: the style draws its chrome around the padding
    /// and height set here, so the label owns them rather than the button.
    private func buttonLabel(_ title: String, weight: Font.Weight = .medium) -> some View {
        Text(title)
            .font(TemplatesViewMetrics.buttonLabelFont(weight))
            .lineLimit(1)
            .padding(.horizontal, TemplatesViewMetrics.buttonLabelHorizontalInset)
            .frame(minHeight: rem(28))
    }

    /// A starter's text in the editor's well and type: selectable, never editable. It carries no
    /// accessibility label, because a label on static text replaces what VoiceOver reads, and the
    /// section header above already names the block as a heading.
    private func readOnlyText(_ text: String, design: Font.Design) -> some View {
        Text(text)
            .font(TemplatesViewMetrics.readOnlyTextFont(design: design))
            .foregroundStyle(MuesliTheme.textPrimary)
            .textSelection(.enabled)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(MuesliTheme.spacing12)
            .muesliTextArea()
    }

    // MARK: - 8. EDITOR

    /// The editor of a custom template as one guided column: the icon and name with a status
    /// line, the default switch with its effect spelled out, then Instructions, Output layout and
    /// Preview, each named for what it does with one line of help.
    @ViewBuilder
    private func editorPane() -> some View {
        let current = draftBinding.wrappedValue
        let check = MeetingTemplatesPageLogic.validateSave(
            name: current.name,
            prompt: current.prompt,
            skeleton: current.skeleton
        )
        let diagnostics = check.skeletonDiagnostics
        let normalizedSkeleton = check.normalizedSkeleton
        let headingSkeleton = MeetingTemplatesPageLogic.skeletonFromPromptHeadings(current.prompt)
        let fixture = MeetingTemplatesPageLogic.fixture(id: previewFixtureID)
        let editorActions = MeetingTemplatesPageLogic.editorActions(isDirty: isDirty, isNew: current.id == nil)

        VStack(alignment: .leading, spacing: MuesliTheme.spacing20) {
            VStack(alignment: .leading, spacing: MuesliTheme.spacing6) {
                HStack(alignment: .center, spacing: MuesliTheme.spacing8) {
                    iconButton(current: current)
                    TextField("", text: draftBinding.name)
                        .textFieldStyle(.plain)
                        .focused($nameFocused)
                        .muesliField(
                            "Customer follow-up",
                            value: current.name,
                            isFocused: nameFocused,
                            isInvalid: showNameError,
                            font: MuesliTheme.title3(),
                            accessibilityLabel: "Template name"
                        )
                        .onChange(of: current.name) { _, newValue in
                            if !newValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                showNameError = false
                            }
                        }
                    if editorActions.showsCancel {
                        Button {
                            cancelDraft()
                        } label: {
                            buttonLabel("Cancel")
                        }
                        .buttonStyle(.muesli(.quiet))
                    }
                    if editorActions.showsSave {
                        Button {
                            persistDraft()
                        } label: {
                            buttonLabel("Save")
                        }
                        .buttonStyle(.muesli(.primary))
                        .disabled(!check.skeletonDiagnostics.isEmpty)
                    }
                }
                HStack(spacing: MuesliTheme.spacing8) {
                    Text(MeetingTemplatesPageLogic.statusLine(
                        isNew: current.id == nil,
                        isDefault: current.id.map { $0 == defaultID } ?? false,
                        isDirty: isDirty
                    ))
                    .font(MuesliTheme.metadata())
                    .foregroundStyle(MuesliTheme.textTertiary)
                    if let saveError {
                        Text(saveError)
                            .font(MuesliTheme.metadata())
                            .foregroundStyle(MuesliTheme.destructiveText)
                    }
                    Spacer(minLength: 0)
                    if current.id == nil {
                        MuesliMenuButton(
                            itemID: "templates-start-from",
                            title: "Start from a starter",
                            sections: startFromSections()
                        )
                    }
                }
                .padding(.leading, TemplatesViewMetrics.headerStatusLeadingInset)
                if showNameError {
                    Text("Enter a template name.")
                        .font(MuesliTheme.caption())
                        .foregroundStyle(MuesliTheme.destructiveText)
                        .padding(.leading, TemplatesViewMetrics.headerStatusLeadingInset)
                }
            }

            defaultSwitchRow(current: current)

            instructionsEditor(current: current, normalizedSkeleton: normalizedSkeleton)

            layoutEditor(
                current: current,
                diagnostics: diagnostics,
                normalizedSkeleton: normalizedSkeleton,
                headingSkeleton: headingSkeleton
            )

            previewPanel(current: current, fixture: fixture, normalizedSkeleton: normalizedSkeleton)
        }
        .frame(maxWidth: MuesliTheme.editorColumnMaxWidth, alignment: .leading)
    }

    /// The rows of the Start from a starter menu: the starters, then the custom templates.
    private func startFromSections() -> [MuesliActionSection] {
        var sections = [
            MuesliActionSection(id: "starters", title: "Starters", actions: starters.map { definition in
                MuesliAction(id: "start-\(definition.id)", title: definition.title, symbol: definition.icon) {
                    startDraft(from: definition)
                }
            }),
        ]
        if !customTemplates.isEmpty {
            sections.append(MuesliActionSection(id: "custom", title: "Custom", actions: customTemplates.map { template in
                MuesliAction(id: "start-\(template.id)", title: template.name,
                             symbol: MeetingTemplates.normalizedCustomIcon(named: template.icon)) {
                    startDraft(from: MeetingTemplates.customDefinition(from: template))
                }
            }))
        }
        return sections
    }

    /// The icon as a button left of the name. It opens the icon grid in a titled popover, so the
    /// choice sits where the icon shows rather than behind a disclosure under the form.
    private func iconButton(current: MeetingTemplatesPageLogic.Draft) -> some View {
        Button {
            showIconPicker = true
        } label: {
            MuesliStoredIcon(symbol: current.icon, size: MuesliTheme.glyphLarge)
                .foregroundStyle(MuesliTheme.accentText)
                .frame(width: rem(36), height: rem(36))
        }
        .buttonStyle(.muesli(.raised))
        .muesliMenuAnchor(iconAnchor)
        .help("Choose an icon")
        .accessibilityLabel("Icon, \(selectedIconLabel(current.icon))")
        .accessibilityHint("Opens the icon picker")
        .onChange(of: showIconPicker) { _, show in
            if show {
                presentIconPicker()
            } else {
                MuesliCustomPanelHost.shared.close(notify: false)
            }
        }
    }

    /// The icon grid on the floating Menu panel surface, below the icon button.
    private func presentIconPicker() {
        MuesliCustomPanelHost.shared.present(width: 280, anchor: .list(trigger: iconAnchor.screenFrame),
                                             parent: iconAnchor.window,
                                             onDismiss: { showIconPicker = false }) {
            VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
                MuesliPopoverTitle(title: "Icon", detail: selectedIconLabel(draftBinding.wrappedValue.icon))
                iconPicker(draftBinding.icon)
            }
            .padding(MuesliTheme.spacing12)
            .frame(width: rem(280))
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Icon picker")
        }
    }

    /// The default switch as a card: what it does on the left, the switch on the right, and the
    /// effect of its current state spelled out under the title.
    @ViewBuilder
    private func defaultSwitchRow(current: MeetingTemplatesPageLogic.Draft) -> some View {
        let storedID = current.id.flatMap { id in customTemplates.contains(where: { $0.id == id }) ? id : nil }
        let isOn = storedID.map { defaultID == $0 } ?? false
        let currentDefaultName = (starters.first { $0.id == defaultID }?.title)
            ?? customTemplates.first { $0.id == defaultID }?.name
        MuesliCard(inset: MuesliTheme.spacing12) {
        HStack(alignment: .center, spacing: MuesliTheme.spacing12) {
            VStack(alignment: .leading, spacing: TemplatesViewMetrics.defaultSwitchTextSpacing) {
                Text(MeetingTemplatesPageLogic.defaultSwitchTitle)
                    .font(MuesliTheme.callout())
                    .foregroundStyle(storedID == nil ? MuesliTheme.textSecondary : MuesliTheme.textPrimary)
                Text(MeetingTemplatesPageLogic.defaultSwitchHelp(
                    isSaved: storedID != nil,
                    isOn: isOn,
                    currentDefaultName: currentDefaultName
                ))
                .font(MuesliTheme.caption())
                .foregroundStyle(MuesliTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Toggle(
                MeetingTemplatesPageLogic.defaultSwitchTitle,
                isOn: Binding(
                    get: { isOn },
                    set: { newValue in
                        guard let storedID else { return }
                        if newValue {
                            controller.updateDefaultMeetingTemplate(id: storedID)
                        } else if defaultID == storedID {
                            controller.updateDefaultMeetingTemplate(id: MeetingTemplates.autoID)
                        }
                    }
                )
            )
            .labelsHidden()
            .toggleStyle(.muesliSwitch)
            .disabled(storedID == nil)
        }
        }

    }

    @ViewBuilder
    private func instructionsEditor(
        current: MeetingTemplatesPageLogic.Draft,
        normalizedSkeleton: String?
    ) -> some View {
        let trimmedPrompt = current.prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
            MuesliFormSectionHeader(
                "Instructions",
                caption: MeetingTemplatesPageLogic.instructionsCaption,
                help: MeetingTemplatesPageLogic.instructionsHelp(hasLayout: normalizedSkeleton != nil)
            )
            TextEditor(text: draftBinding.prompt)
                .font(MuesliTheme.caption())
                .foregroundStyle(MuesliTheme.textPrimary)
                .scrollContentBackground(.hidden)
                .focused($promptFocused)
                .frame(minHeight: rem(130))
                .padding(MuesliTheme.spacing8)
                .muesliTextArea(
                    isFocused: promptFocused,
                    isInvalid: showContentError && trimmedPrompt.isEmpty && normalizedSkeleton == nil
                )
                .accessibilityLabel("Instructions")
            if trimmedPrompt.isEmpty && normalizedSkeleton != nil {
                Text("No instructions. The output layout is sent alone.")
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textTertiary)
            }
            if showContentError && trimmedPrompt.isEmpty && normalizedSkeleton == nil {
                Text("Write instructions or an output layout for this template.")
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.destructiveText)
            }
        }
    }

    @ViewBuilder
    private func layoutEditor(
        current: MeetingTemplatesPageLogic.Draft,
        diagnostics: [MeetingTemplateSkeletonDiagnostic],
        normalizedSkeleton: String?,
        headingSkeleton: String?
    ) -> some View {
        let headingCount = MeetingTemplatesPageLogic.promptHeadings(current.prompt).count
        VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
            MuesliFormSectionHeader(
                "Output layout",
                tag: "Optional",
                help: MeetingTemplatesPageLogic.layoutHelp(hasLayout: normalizedSkeleton != nil)
            )

            VStack(alignment: .leading, spacing: MuesliTheme.spacing6) {
                MuesliTagGroup(
                    title: "Filled by the app",
                    tags: placeholderTags(MeetingTemplatePlaceholder.appFilled),
                    onInsert: { insertPlaceholder($0.label, into: current) }
                )
                MuesliTagGroup(
                    title: "Written by the model",
                    tags: placeholderTags(MeetingTemplatePlaceholder.modelFilled),
                    onInsert: { insertPlaceholder($0.label, into: current) }
                )
            }

            TextEditor(text: draftBinding.skeleton)
                .font(MuesliTheme.font(size: TemplatesViewMetrics.templateCodeSize, design: .monospaced))
                .foregroundStyle(MuesliTheme.textPrimary)
                .scrollContentBackground(.hidden)
                .focused($skeletonFocused)
                .frame(minHeight: rem(normalizedSkeleton == nil ? 60 : 170))
                .padding(MuesliTheme.spacing8)
                .overlay(alignment: .topLeading) {
                    if current.skeleton.isEmpty {
                        Text(MeetingTemplatesPageLogic.emptyLayoutHint)
                            .font(MuesliTheme.font(size: TemplatesViewMetrics.templateCodeSize, design: .monospaced))
                            .foregroundStyle(MuesliTheme.textTertiary)
                            .padding(.horizontal, MuesliTheme.spacing12)
                            .padding(.vertical, MuesliTheme.spacing8)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
                .muesliTextArea(isFocused: skeletonFocused, isInvalid: !diagnostics.isEmpty)
                .accessibilityLabel("Output layout")
                .accessibilityHint(current.skeleton.isEmpty ? MeetingTemplatesPageLogic.emptyLayoutHint : "")

            Text(MeetingTemplatesPageLogic.chipNote)
                .font(MuesliTheme.caption())
                .foregroundStyle(MuesliTheme.textTertiary)

            if let normalizedSkeleton, !MeetingTemplatesPageLogic.skeletonContainsPlaceholder(normalizedSkeleton) {
                Text("This layout has no placeholders.")
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textTertiary)
            }
            if !diagnostics.isEmpty {
                VStack(alignment: .leading, spacing: MuesliTheme.spacing4) {
                    Text(MeetingTemplatesPageLogic.validationSummary(errorCount: diagnostics.count))
                        .font(MuesliTheme.captionMedium())
                        .foregroundStyle(MuesliTheme.destructiveText)
                    ForEach(Array(diagnostics.enumerated()), id: \.offset) { _, diagnostic in
                        Text(diagnostic.message)
                            .font(MuesliTheme.caption())
                            .foregroundStyle(MuesliTheme.destructiveText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .accessibilityElement(children: .combine)
            }

            if normalizedSkeleton == nil, !keepsInstructionsOnly, let headingSkeleton {
                let note = MeetingTemplatesPageLogic.headingHelperNote(
                    headingCount: headingCount,
                    withoutPlaceholder: MeetingTemplatesPageLogic.sectionsWithoutModelPlaceholder(current.prompt)
                )
                MuesliCallout(MuesliCallout.lead(note.lead, note.rest), tone: .suggestion) {
                    HStack(spacing: MuesliTheme.spacing8) {
                        Button {
                            var updated = current
                            updated.skeleton = headingSkeleton
                            draft = updated
                        } label: {
                            buttonLabel("Create layout from headings")
                        }
                        .buttonStyle(.muesli(.secondary))
                        Button {
                            keepsInstructionsOnly = true
                        } label: {
                            buttonLabel("Keep instructions only", weight: .regular)
                        }
                        .buttonStyle(.muesli(.quiet))
                    }
                }
            }
        }
    }

    /// The placeholders of one filler as insert tags, with the model's own description as help.
    private func placeholderTags(_ placeholders: [MeetingTemplatePlaceholder]) -> [MuesliTagGroup.Tag] {
        placeholders.map { placeholder in
            MuesliTagGroup.Tag(
                id: placeholder.rawValue,
                label: placeholder.token,
                symbol: placeholder.filler == .model ? "sparkle" : nil,
                help: placeholder.legendDescription.map { "The model writes \($0)" }
                    ?? "The app fills this from the meeting."
            )
        }
    }

    @ViewBuilder
    private func previewPanel(
        current: MeetingTemplatesPageLogic.Draft,
        fixture: MeetingTemplatePreviewFixture,
        normalizedSkeleton: String?
    ) -> some View {
        let validLayout = normalizedSkeleton.flatMap { MeetingTemplateSkeletonValidator.isValid($0) ? $0 : nil }
        let outline = MeetingTemplatesPageLogic.promptHeadingOutline(current.prompt)
        let tailText = MeetingTemplateSkeleton.instructionTail(
            prompt: current.prompt,
            skeleton: normalizedSkeleton,
            fixture: fixture
        )
        VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
            MuesliFormSectionHeader("Preview", caption: "No model call, invented sample meeting") {
                if validLayout != nil {
                    MuesliSegmentedControl(
                        options: MeetingTemplateSkeleton.fixtures.map(\.id),
                        selection: $previewFixtureID,
                        accessibilityLabel: "Preview fixture",
                        selectedKind: .tinted,
                        size: .compact,
                        title: { id in MeetingTemplatesPageLogic.fixture(id: id).title }
                    )
                }
            }
            if let validLayout {
                Text(MeetingTemplateSkeleton.previewSampleNotice)
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textTertiary)
                Text(MeetingTemplateSkeleton.preview(skeleton: validLayout, fixture: fixture))
                    .font(MuesliTheme.font(size: TemplatesViewMetrics.templateCodeSize, design: .monospaced))
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(MuesliTheme.spacing12)
                    .muesliTextArea()
            } else if current.prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text("No content to preview yet.")
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textTertiary)
            } else {
                Text(MeetingTemplatesPageLogic.outlineIntro(sectionCount: outline.count))
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                if !outline.isEmpty {
                    VStack(alignment: .leading, spacing: TemplatesViewMetrics.outlineRowSpacing) {
                        ForEach(Array(outline.enumerated()), id: \.offset) { index, title in
                            Text("\(index + 1). \(title)")
                                .font(MuesliTheme.callout())
                                .foregroundStyle(MuesliTheme.textPrimary)
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Sections: \(outline.joined(separator: ", "))")
                }
            }
            DisclosureGroup("What is sent to the model", isExpanded: $showInstructionTail) {
                Text(tailText)
                    .font(MuesliTheme.font(size: TemplatesViewMetrics.templateCodeSize, design: .monospaced))
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(MuesliTheme.spacing12)
                    .muesliTextArea()
                    .padding(.top, MuesliTheme.spacing6)
            }
            .font(MuesliTheme.caption())
        }
    }

    @ViewBuilder
    private func iconPicker(_ selection: Binding<String>) -> some View {
        let columns = [
            GridItem(.adaptive(minimum: rem(36), maximum: rem(36)), spacing: MuesliTheme.spacing6),
        ]
        let currentIcon = selection.wrappedValue
        VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
            LazyVGrid(columns: columns, alignment: .leading, spacing: MuesliTheme.spacing6) {
                ForEach(MeetingTemplates.customIconOptions) { icon in
                    Button {
                        selection.wrappedValue = icon.symbolName
                    } label: {
                        MuesliStoredIcon(symbol: icon.symbolName, size: MuesliTheme.glyphMedium)
                            .foregroundStyle(
                                currentIcon == icon.symbolName
                                    ? MuesliTheme.accentText
                                    : MuesliTheme.textSecondary
                            )
                            .frame(maxWidth: .infinity, minHeight: rem(28))
                            .background(
                                RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                                    .fill(
                                        currentIcon == icon.symbolName
                                            ? MuesliTheme.accent.opacity(MuesliTheme.opacitySubtle)
                                            : MuesliTheme.backgroundRaised
                                    )
                            )
                            .overlay {
                                RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                                    .strokeBorder(
                                        currentIcon == icon.symbolName
                                            ? MuesliTheme.accent.opacity(MuesliTheme.opacityMedium)
                                            : MuesliTheme.surfaceBorder,
                                        lineWidth: MuesliTheme.hairline
                                    )
                            }
                    }
                    .buttonStyle(.plain)
                    .help(icon.label)
                    .accessibilityLabel(icon.label)
                    .accessibilityAddTraits(currentIcon == icon.symbolName ? .isSelected : [])
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func selectedIconLabel(_ icon: String) -> String {
        MeetingTemplates.customIconOptions.first(where: { $0.symbolName == icon })?.label ?? "Custom"
    }

    private func kindLabel(_ kind: MeetingTemplateKind) -> String {
        switch kind {
        case .auto: return "Auto"
        case .builtin: return "Built-in"
        case .custom: return "Custom"
        }
    }

    // MARK: - 9. ACTIONS AND STATE

    private func applyRenderStateIfNeeded() {
        guard let renderState else { return }
        if let renderDraft = renderState.draft {
            selection = renderState.selection ?? renderDraft.id
            draft = renderDraft
        } else if let selection = renderState.selection {
            applySelection(selection)
        }
        if let previewFixtureID = renderState.previewFixtureID {
            self.previewFixtureID = previewFixtureID
        }
        if renderState.showInstructionTail {
            showInstructionTail = true
        }
    }

    private func requestSelection(_ id: String) {
        if isDirty {
            pendingAction = .select(id)
            return
        }
        applySelection(id)
    }

    private func applySelection(_ id: String) {
        selection = id
        keepsInstructionsOnly = false
        showNameError = false
        showContentError = false
        saveError = nil
        if let custom = customTemplates.first(where: { $0.id == id }) {
            draft = MeetingTemplatesPageLogic.Draft(template: custom)
        } else {
            draft = nil
        }
        narrowShowsDetail = true
    }

    private func beginNewTemplate() {
        if isDirty {
            pendingAction = .newDraft
            return
        }
        startNewDraft()
    }

    private func startNewDraft() {
        selection = nil
        keepsInstructionsOnly = false
        draft = MeetingTemplatesPageLogic.Draft()
        showNameError = false
        showContentError = false
        saveError = nil
        narrowShowsDetail = true
    }

    private func requestDuplicate(_ id: String) {
        if isDirty {
            pendingAction = .duplicate(id)
            return
        }
        beginDuplicate(id: id)
    }

    private func beginDuplicate(id: String) {
        let source: MeetingTemplatesPageLogic.Draft
        if let starter = starters.first(where: { $0.id == id }) {
            source = MeetingTemplatesPageLogic.Draft(
                id: nil,
                name: starter.title,
                prompt: starter.promptBody,
                icon: starter.icon,
                skeleton: starter.skeleton ?? ""
            )
        } else if let custom = customTemplates.first(where: { $0.id == id }) {
            source = MeetingTemplatesPageLogic.Draft(
                id: nil,
                name: custom.name,
                prompt: custom.prompt,
                icon: custom.icon,
                skeleton: custom.skeleton ?? ""
            )
        } else {
            return
        }
        let unique = MeetingTemplatesPageLogic.duplicatedName(
            for: source.name,
            existingNames: customTemplates.map(\.name)
        )
        selection = nil
        draft = MeetingTemplatesPageLogic.Draft(
            id: nil,
            name: unique,
            prompt: source.prompt,
            icon: source.icon,
            skeleton: source.skeleton
        )
        showNameError = false
        showContentError = false
        saveError = nil
        narrowShowsDetail = true
    }

    private func startDraft(from definition: MeetingTemplateDefinition) {
        let unique = MeetingTemplatesPageLogic.duplicatedName(
            for: definition.title,
            existingNames: customTemplates.map(\.name)
        )
        selection = nil
        draft = MeetingTemplatesPageLogic.Draft(
            id: nil,
            name: unique,
            prompt: definition.promptBody,
            icon: definition.icon,
            skeleton: definition.skeleton ?? ""
        )
        showNameError = false
        showContentError = false
        saveError = nil
        narrowShowsDetail = true
    }

    private func run(_ action: PendingAction) {
        switch action {
        case .select(let id):
            applySelection(id)
        case .newDraft:
            startNewDraft()
        case .duplicate(let id):
            beginDuplicate(id: id)
        }
    }

    private func persistDraft() {
        guard let current = draft else { return }
        let check = MeetingTemplatesPageLogic.validateSave(
            name: current.name,
            prompt: current.prompt,
            skeleton: current.skeleton
        )
        showNameError = check.nameError
        showContentError = check.contentError
        guard check.canSave else {
            AccessibilityNotification.Announcement("Cannot save the template yet.").post()
            return
        }
        let trimmedName = current.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPrompt = current.prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        let savedID: String
        if let id = current.id {
            guard customTemplates.contains(where: { $0.id == id }) else {
                saveError = "This template no longer exists."
                return
            }
            let saved = controller.updateCustomMeetingTemplate(
                id: id,
                name: trimmedName,
                prompt: trimmedPrompt,
                icon: current.icon,
                skeleton: check.normalizedSkeleton
            )
            guard saved else {
                saveError = "Could not save the template to config.json."
                return
            }
            savedID = id
        } else {
            guard let newID = controller.createCustomMeetingTemplate(
                name: trimmedName,
                prompt: trimmedPrompt,
                icon: current.icon,
                skeleton: check.normalizedSkeleton
            ) else {
                saveError = "Could not save the template to config.json."
                return
            }
            savedID = newID
        }
        let savedTemplate = CustomMeetingTemplate(
            id: savedID,
            name: trimmedName,
            prompt: trimmedPrompt,
            icon: current.icon,
            skeleton: check.normalizedSkeleton
        )
        selection = savedID
        draft = MeetingTemplatesPageLogic.Draft(template: savedTemplate)
        saveError = nil
        showNameError = false
        showContentError = false
        nameFocused = false
        AccessibilityNotification.Announcement("Template saved.").post()
    }

    private func cancelDraft() {
        if let id = draft?.id, let custom = customTemplates.first(where: { $0.id == id }) {
            draft = MeetingTemplatesPageLogic.Draft(template: custom)
        } else {
            draft = nil
        }
        showNameError = false
        showContentError = false
        saveError = nil
        nameFocused = false
    }

    private func confirmDelete() {
        guard let template = templateToDelete else { return }
        let previousCustomIDs = customTemplates.map(\.id)
        let remainingCustomIDs = customTemplates.filter { $0.id != template.id }.map(\.id)
        let selectedWasDeleted = selection == template.id || draft?.id == template.id
        controller.deleteCustomMeetingTemplate(id: template.id)
        templateToDelete = nil
        guard selectedWasDeleted else { return }
        let next = MeetingTemplatesPageLogic.reconciledSelection(
            selectedID: selection ?? template.id,
            previousOrder: previousCustomIDs,
            newOrder: remainingCustomIDs,
            starterIDs: starters.map(\.id)
        ) ?? MeetingTemplates.autoID
        applySelection(next)
    }

    private func moveTemplate(id: String, direction: MeetingTemplatesPageLogic.MoveDirection) {
        guard !isDirty else { return }
        _ = controller.moveCustomMeetingTemplate(id: id, direction: direction)
    }

    private func reconcileSelection(previousCustomIDs: [String], currentCustomIDs: [String]) {
        guard let currentID = draft?.id ?? (selection.flatMap { previousCustomIDs.contains($0) ? $0 : nil }),
              !currentCustomIDs.contains(currentID) else { return }
        let next = MeetingTemplatesPageLogic.reconciledSelection(
            selectedID: currentID,
            previousOrder: previousCustomIDs,
            newOrder: currentCustomIDs,
            starterIDs: starters.map(\.id)
        ) ?? MeetingTemplates.autoID
        applySelection(next)
    }

    private func handleKey(
        _ command: MuesliListCommand,
        focus: MuesliKeyRouting.Focus,
        root: [MuesliActionSection]
    ) -> Bool {
        if MuesliContextMenuCoordinator.isAnyOpen { return false }
        if panel.isOpen { return handlePanelKey(command, root: root) }
        switch command {
        case .moveUp:
            guard focus == .none else { return false }
            if let next = MuesliListSelection.moved(selection ?? draft?.id, in: orderedIDs, by: -1) {
                requestSelection(next)
            }
            return true
        case .moveDown:
            guard focus == .none else { return false }
            if let next = MuesliListSelection.moved(selection ?? draft?.id, in: orderedIDs, by: 1) {
                requestSelection(next)
            }
            return true
        case .activate:
            guard focus == .none, primaryAction != nil else { return false }
            runPrimary()
            return true
        case .escape:
            if narrowShowsDetail {
                narrowShowsDetail = false
                return true
            }
            return false
        case .itemMenu:
            guard focus == .none, let selected = selection,
                  customTemplates.contains(where: { $0.id == selected }) else { return false }
            return MuesliSecondaryClickRegistry.shared.trigger(itemID: Self.menuItemID(selected))
        case .shortcut(let shortcut):
            if shortcut == TemplatesShortcuts.actions {
                togglePanel()
                return true
            }
            guard focus == .none,
                  let action = MuesliActionPanelLogic.action(for: shortcut, in: root) else { return false }
            action.perform()
            return true
        }
    }

    private func handlePanelKey(_ command: MuesliListCommand, root: [MuesliActionSection]) -> Bool {
        switch command {
        case .moveUp, .moveDown:
            panel.move(by: command == .moveUp ? -1 : 1, root: root)
            return true
        case .activate:
            let current = panel.selectedID(root: root)
            if let action = MuesliActionPanelLogic.flattened(panel.visibleSections(root: root)).first(where: { $0.id == current }) {
                runPanelAction(action)
            }
            return true
        case .escape:
            panel.back()
            return true
        case .itemMenu:
            return false
        case .shortcut(let shortcut):
            if shortcut == TemplatesShortcuts.actions {
                panel.close()
                return true
            }
            guard let action = MuesliActionPanelLogic.action(for: shortcut, in: panel.currentSections(root: root)) else {
                return false
            }
            runPanelAction(action)
            return true
        }
    }

    /// The bar's primary button and Return in the list run the same action.
    private func runPrimary() {
        switch primaryAction {
        case .save:
            persistDraft()
        case .edit:
            narrowShowsDetail = true
            nameFocused = true
        case .duplicate:
            if let selection { requestDuplicate(selection) }
        case nil:
            break
        }
    }

    /// Puts a placeholder at the caret of the skeleton editor through the text view itself, so
    /// undo and the selection behave as for typed text. When the editor does not hold the caret
    /// the token goes on its own line at the end, and the editor takes focus.
    private func insertPlaceholder(_ token: String, into current: MeetingTemplatesPageLogic.Draft) {
        if skeletonFocused,
           let editor = NSApp.keyWindow?.firstResponder as? NSTextView,
           !editor.isFieldEditor,
           editor.string == current.skeleton {
            editor.insertText(token, replacementRange: editor.selectedRange())
            return
        }
        var updated = current
        updated.skeleton = MeetingTemplatesPageLogic.appendingPlaceholder(token, to: current.skeleton)
        draft = updated
        skeletonFocused = true
    }

    // MARK: - 10. IMPORT AND EXPORT

    private func importTemplates() {
        let panel = NSOpenPanel()
        panel.title = "Import \(AppIdentity.displayName) Templates"
        panel.message = "Choose a JSON template file"
        panel.prompt = "Import"
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canCreateDirectories = false
        presentFilePanel(panel) { url in
            isImporting = true
            let task = controller.importTemplates(from: url) { message in
                let mapped = MeetingTemplatesPageLogic.importBanner(for: message)
                banner = TemplatesBannerMessage(message: mapped.message, isError: mapped.isError)
                isImporting = false
            }
            if task == nil {
                isImporting = false
                banner = TemplatesBannerMessage(message: "An import is already running.", isError: true)
            }
        }
    }

    private func exportTemplates() {
        let panel = NSSavePanel()
        panel.title = "Export \(AppIdentity.displayName) Templates"
        panel.prompt = "Export"
        panel.nameFieldStringValue = "muesli-templates.json"
        panel.allowedContentTypes = [.json]
        panel.canCreateDirectories = true
        presentFilePanel(panel) { url in
            controller.exportTemplates(to: url) { message in
                let mapped = MeetingTemplatesPageLogic.importBanner(for: message)
                banner = TemplatesBannerMessage(message: mapped.message, isError: mapped.isError)
            }
        }
    }

    private func presentFilePanel(_ panel: NSSavePanel, onPick: @escaping (URL) -> Void) {
        NSApp.activate()
        if let window = NSApp.keyWindow ?? NSApp.mainWindow {
            panel.beginSheetModal(for: window) { response in
                guard response == .OK, let url = panel.url else { return }
                onPick(url)
            }
        } else {
            panel.begin { response in
                guard response == .OK, let url = panel.url else { return }
                onPick(url)
            }
        }
    }
}

// MARK: - 11. SCREENSHOT RENDER STATE
/// The state the screenshot reference opens the Templates page in, such as a selected template,
/// an edited draft or a chosen preview fixture. The app never sets one.
struct TemplatesPageRenderState: Equatable {
    var selection: String?
    var draft: MeetingTemplatesPageLogic.Draft?
    var previewFixtureID: String?
    var showInstructionTail = false
}

private struct TemplatesPageRenderStateKey: EnvironmentKey {
    static let defaultValue: TemplatesPageRenderState? = nil
}

extension EnvironmentValues {
    var templatesPageRenderState: TemplatesPageRenderState? {
        get { self[TemplatesPageRenderStateKey.self] }
        set { self[TemplatesPageRenderStateKey.self] = newValue }
    }
}

// MARK: - XCODE PREVIEW
#if DEBUG
#Preview("Templates", traits: .fixedLayout(width: 1225, height: 800)) {
    let library = SampleLibrary.preview { library in
        SampleLibrary.installCustomTemplates(in: library.controller)
    }
    return TemplatesPage(appState: library.controller.appState, controller: library.controller)
        .environment(\.templatesPageRenderState, TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID))
}
#endif

// MARK: - 12. TEMPLATES VIEW METRICS
/// Local lengths and text sizes for the templates list, editor and preview. The theme applies the
/// window zoom when it builds a font or reads a length.
private enum TemplatesViewMetrics {
    static let buttonLabelSize: CGFloat = 12
    static let readOnlyTextSize: CGFloat = 12
    static let templateCodeSize: CGFloat = 12

    static func buttonLabelFont(_ weight: Font.Weight) -> Font {
        MuesliTheme.metrics.font(size: buttonLabelSize, weight: weight)
    }

    static func readOnlyTextFont(design: Font.Design) -> Font {
        MuesliTheme.metrics.font(size: readOnlyTextSize, design: design)
    }

    static var emptyStateTopInset: CGFloat { rem(64) }
    static var buttonLabelHorizontalInset: CGFloat { rem(10) }
    static var headerStatusLeadingInset: CGFloat { rem(44) }
    static var defaultSwitchTextSpacing: CGFloat { rem(2) }
    static var outlineRowSpacing: CGFloat { rem(3) }
}
