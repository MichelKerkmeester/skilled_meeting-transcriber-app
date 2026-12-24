// ───────────────────────────────────────────────────────────────
// MODULE: Chat Skills Manager View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The Manage skills sheet of the Chat window: every skill grouped by source with a Show in menu
// box and a drag handle, and a detail pane that says what the selected skill reads, where else
// it is used, its instructions and the actions its source allows.
// MARK: - 1. IMPORTS
import AppKit
import TranscriberCore
import SwiftUI
import UniformTypeIdentifiers

// MARK: - 2. KEYS
/// The sheet's keys, kept apart from the view so a test can read them. Drag to reorder has a
/// keyboard twin, Option-Command with an arrow, as a list's move-up and move-down commands do.
enum ChatSkillsManagerKeys {
    enum Action: Equatable {
        case select(Int)
        case move(Int)
        case toggleShown
        case close
    }

    static let moveUp = TranscriberShortcut(key: .upArrow, [.command, .option])
    static let moveDown = TranscriberShortcut(key: .downArrow, [.command, .option])

    static func action(for command: TranscriberListCommand) -> Action? {
        switch command {
        case .moveUp: .select(-1)
        case .moveDown: .select(1)
        case .escape: .close
        case .shortcut(let shortcut) where shortcut == moveUp: .move(-1)
        case .shortcut(let shortcut) where shortcut == moveDown: .move(1)
        case .shortcut(let shortcut) where shortcut == TranscriberShortcut(" "): .toggleShown
        default: nil
        }
    }
}

// MARK: - 3. VIEW
struct ChatSkillsManagerView: View {
    let appState: AppState
    let controller: TranscriberController
    let onClose: () -> Void
    /// The skill selected when the sheet opens, set by tests and the screenshot reference.
    var initialSelection: String? = nil

    @State private var selectedID: String?
    @State private var query = ""
    /// A button of the header or the detail holds the keyboard.
    @FocusState private var buttonsFocused: Bool
    @FocusState private var queryFocused: Bool
    @State private var editor: SkillEditorDraft?
    @State private var deleting: TranscriberHistoryTask?
    /// Why the editor could not open, such as an unreadable SKILL.md, shown in an alert.
    @State private var editorError: String?
    @State private var dropTarget: String?

    private var catalog: [TranscriberHistoryTask] { TranscriberHistoryTask.catalog(custom: appState.config.customMeetingTemplates) }
    private var hidden: [String] { appState.config.chatHiddenSkillIDs }
    private var order: [String] { appState.config.chatSkillOrder }
    private var groups: [ChatSkillGroup] {
        ChatSkillsMenu.groups(catalog.filter { ChatSkillsMenu.matches($0, query: query) }, order: order,
                              hidden: hidden, includeHidden: true)
    }
    private var rows: [TranscriberHistoryTask] { groups.flatMap(\.skills) }
    private var selected: TranscriberHistoryTask? {
        rows.first { $0.id == selectedID } ?? rows.first
    }

    var body: some View {
        VStack(spacing: 0) {
            header.focused($buttonsFocused)
            Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberTheme.hairline)
            HStack(spacing: 0) {
                list
                    .frame(width: rem(ChatSkillsManagerMetrics.listWidth))
                Rectangle().fill(TranscriberTheme.listHairline).frame(width: TranscriberTheme.hairline)
                detail
                    .focused($buttonsFocused)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
        .frame(width: rem(ChatSkillsManagerMetrics.width), height: rem(ChatSkillsManagerMetrics.height))
        .background(TranscriberTheme.backgroundBase)
        .onAppear { selectedID = initialSelection ?? selectedID }
        .transcriberKeyMonitor(isActive: editor == nil && deleting == nil && editorError == nil) { command, focus in
            handle(command, focus: focus)
        }
        // A focused row keeps Space for its In menu switch. The buttons around the list press.
        .environment(\.transcriberControlHoldsFocus, buttonsFocused)
        .sheet(item: $editor) { draft in
            MeetingTemplatesManagerView(appState: appState, controller: controller, onClose: { editor = nil },
                                        initialDraft: draft, onSaved: { id in
                // A search could hide the saved skill, which would select another one instead.
                query = ""
                selectedID = "template-" + id
                editor = nil
            })
        }
        .alert(ChatSkillsMenu.editorErrorTitle,
               isPresented: Binding(get: { editorError != nil }, set: { if !$0 { editorError = nil } })) {
            Button("OK", role: .cancel) { editorError = nil }
        } message: {
            Text(editorError ?? "")
        }
        .alert(deleting.map { "Delete “\($0.title)”?" } ?? "",
               isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } })) {
            // Cancel is the default for a destructive choice; Delete takes Command-Backspace.
            Button("Cancel", role: .cancel) { deleting = nil }
            Button("Delete", role: .destructive) { deleteSelected() }
                .keyboardShortcut(.delete, modifiers: .command)
        } message: {
            Text("It is also a meeting template, so it is removed from the template picker too. Meetings already summarized keep their notes.")
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Manage skills")
        .accessibilityIdentifier(ChatPopoverIdentifiers.skillsManager)
    }

    // MARK: Header
    private var header: some View {
        HStack(alignment: .center, spacing: TranscriberTheme.spacing12) {
            Text(ChatSkillsMenu.managerSheetTitle)
                .font(TranscriberTheme.title3())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)
                .help(ChatSkillsMenu.sheetSubtitle)
                .frame(maxWidth: .infinity, alignment: .leading)
            button("Import SKILL.md…", kind: .secondary) { importSkill() }
            button("New skill", kind: .primary) { editor = SkillEditorDraft() }
            button("Done", kind: .quiet) { onClose() }
                .keyboardShortcut(.cancelAction)
        }
        .padding(.horizontal, TranscriberTheme.spacing16)
        .padding(.vertical, TranscriberTheme.spacing12)
    }

    // MARK: List
    private var list: some View {
        VStack(spacing: 0) {
            HStack(spacing: TranscriberTheme.spacing8) {
                TranscriberSearchField(ChatSkillsMenu.placeholder, text: $query, isFocused: $queryFocused,
                                  accessibilityLabel: "Search skills")
                Text("In menu")
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .fixedSize()
                    .accessibilityAddTraits(.isHeader)
            }
            .padding(TranscriberTheme.spacing8)
            // The caption's middle stands over the boxes, as on the approved board.
            .padding(.trailing, TranscriberTheme.spacing6)
            Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberTheme.hairline)
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        if rows.isEmpty {
                            TranscriberActionPanelEmpty(message: ChatSkillsMenu.emptyMessage)
                        }
                        ForEach(groups) { group in
                            TranscriberActionSectionHeader(title: group.title)
                            ForEach(group.skills) { skill in
                                listRow(skill, in: group).id(skill.id)
                            }
                            // The end of a group takes a drop too, so a skill can move to the last place.
                            Color.clear.frame(height: rem(ChatSkillsManagerMetrics.groupEndDropHeight))
                                .dropDestination(for: String.self) { ids, _ in
                                    drop(ids.first, in: group, before: nil)
                                }
                        }
                    }
                    .padding(rem(TranscriberListMetrics.actionPanelPadding))
                }
                .onChange(of: selectedID) { _, id in
                    if let id { proxy.scrollTo(id) }
                }
            }
        }
    }

    private func listRow(_ skill: TranscriberHistoryTask, in group: ChatSkillGroup) -> some View {
        let isSelected = skill.id == selected?.id
        let isShown = !hidden.contains(skill.id)
        let terms = TranscriberSearchHighlightLogic.terms(in: query)
        return TranscriberReorderableRow(title: skill.title, isSelected: isSelected, isDropTarget: dropTarget == skill.id,
                                    isChecked: Binding(get: { isShown }, set: { setShown(skill, $0) }),
                                    checkLabel: "In menu, \(skill.title)",
                                    handleHelp: "Drag to reorder. Option-Command-Up and Down move the selected skill.",
                                    highlightTerms: terms,
                                    checkboxTrails: true)
        .focusable()
        .onKeyPress(.return) {
            selectedID = skill.id
            return .handled
        }
        .onTapGesture { selectedID = skill.id }
        .draggable(skill.id)
        .dropDestination(for: String.self) { ids, _ in
            drop(ids.first, in: group, before: skill.id)
        } isTargeted: { targeted in
            dropTarget = targeted ? skill.id : (dropTarget == skill.id ? nil : dropTarget)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(skill.title)
        .accessibilityValue(isShown ? "Shown in menu" : "Hidden from menu")
        .accessibilityAddTraits(isSelected ? [.isSelected, .isButton] : .isButton)
        .accessibilityAction { selectedID = skill.id }
        .accessibilityAction(named: isShown ? "Hide from menu" : "Show in menu") { setShown(skill, !isShown) }
        .accessibilityAction(named: "Move up") { move(skill, by: -1) }
        .accessibilityAction(named: "Move down") { move(skill, by: 1) }
    }

    // MARK: Detail
    @ViewBuilder
    private var detail: some View {
        if let skill = selected {
            ScrollView {
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing12 + TranscriberTheme.spacing2) {
                    HStack(spacing: TranscriberTheme.spacing8 + TranscriberTheme.spacing2) {
                        TranscriberStoredIcon(symbol: skill.icon, size: TranscriberTheme.glyphMedium)
                            .foregroundStyle(TranscriberTheme.accentText)
                            .frame(width: TranscriberTheme.controlHeight, height: TranscriberTheme.controlHeight)
                            .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
                            .accessibilityHidden(true)
                        Text(skill.title)
                            .font(TranscriberTheme.font(size: ChatSkillsManagerMetrics.detailTitleSize, weight: .semibold))
                            .foregroundStyle(TranscriberTheme.textPrimary)
                            .lineLimit(1)
                            .accessibilityAddTraits(.isHeader)
                        TranscriberBadge(text: ChatSkillsMenu.kind(of: skill), tone: .neutral, neutralInk: TranscriberTheme.textSecondary)
                        TranscriberBadge(text: ChatSkillsMenu.origin(of: skill), tone: .neutral, neutralInk: TranscriberTheme.textSecondary)
                    }
                    Text(skill.summary)
                        .font(TranscriberTheme.callout())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    TranscriberCard(style: .inset, inset: 0) {
                        HStack(alignment: .top, spacing: TranscriberTheme.spacing8) {
                            TranscriberIcon(.magnifyingGlass, size: TranscriberTheme.glyphSmall)
                                .foregroundStyle(TranscriberTheme.textSecondary)
                                .accessibilityHidden(true)
                            Text(ChatSkillsMenu.visibilityNote(for: skill, isHidden: hidden.contains(skill.id)))
                                .font(TranscriberTheme.callout())
                                .foregroundStyle(TranscriberTheme.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.horizontal, TranscriberTheme.spacing12)
                        .padding(.vertical, TranscriberTheme.spacing8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .accessibilityElement(children: .combine)
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                        fact("Reads") { factText(ChatSkillsMenu.reads(skill).prefix(1).uppercased() + ChatSkillsMenu.reads(skill).dropFirst()) }
                        fact("Also used for") { factText(ChatSkillsMenu.alsoUsedFor(skill)) }
                        fact("Tag") {
                            Text(ChatSkillsMenu.tag(of: skill))
                                .font(TranscriberTheme.calloutSemibold())
                                .foregroundStyle(TranscriberTheme.textPrimary)
                                .textSelection(.enabled)
                        }
                    }
                    HStack(spacing: TranscriberTheme.spacing8) {
                        Text("Instructions")
                            .font(TranscriberTheme.captionMedium())
                            .foregroundStyle(TranscriberTheme.textPrimary)
                            .accessibilityAddTraits(.isHeader)
                        Spacer(minLength: 0)
                        Text("Read only")
                            .font(TranscriberTheme.metadata())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                    // A fixed box that scrolls, so long instructions can be read to the end without
                    // pushing the actions below out of the pane.
                    ScrollView {
                        Text((try? skill.loadInstructions()) ?? "These instructions could not be read.")
                            .font(TranscriberTheme.font(size: ChatSkillsManagerMetrics.codeSize, design: .monospaced))
                            .foregroundStyle(TranscriberTheme.textSecondary)
                            .textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(TranscriberTheme.spacing8 + TranscriberTheme.spacing2)
                    }
                    .id(skill.id)
                    .frame(height: rem(ChatSkillsManagerMetrics.instructionsHeight))
                    .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
                    .overlay(alignment: .trailing) {
                        // A visible scroll cue shows that the read-only instructions continue below.
                        Capsule()
                            .fill(TranscriberTheme.borderStrong)
                            .frame(width: rem(ChatSkillsManagerMetrics.scrollCueWidth),
                                   height: rem(ChatSkillsManagerMetrics.scrollCueHeight))
                            .padding(.trailing, TranscriberTheme.spacing4)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                    .overlay(RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                        .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline).allowsHitTesting(false))
                    actions(for: skill)
                }
                .padding(TranscriberTheme.spacing16 + TranscriberTheme.spacing2)
            }
        } else {
            Text("No skill selected")
                .font(TranscriberTheme.callout())
                .foregroundStyle(TranscriberTheme.textTertiary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func fact<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing12) {
            Text(label)
                .font(TranscriberTheme.callout())
                .foregroundStyle(TranscriberTheme.textTertiary)
                .frame(width: rem(ChatSkillsManagerMetrics.factLabelWidth), alignment: .leading)
            content()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }

    private func factText(_ text: String) -> some View {
        Text(text)
            .font(TranscriberTheme.callout())
            .foregroundStyle(TranscriberTheme.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func actions(for skill: TranscriberHistoryTask) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            HStack(spacing: TranscriberTheme.spacing8) {
                if skill.personal {
                    button("Edit…", kind: .secondary) { edit(skill, duplicate: false) }
                }
                button(skill.personal ? "Duplicate…" : "Duplicate to edit…", kind: .secondary) { edit(skill, duplicate: true) }
                if skill.source != .history {
                    button("Open in Templates", kind: .secondary) { openInTemplates() }
                }
                if skill.personal {
                    button("Delete…", kind: .destructive) { deleting = skill }
                }
            }
            Text(skill.personal ? ChatSkillsMenu.yoursNote : ChatSkillsMenu.builtInNote)
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// A labelled button: the label carries the padding and height, the style the fills.
    private func button(_ title: String, kind: TranscriberButtonStyle.Kind, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            TranscriberButtonLabel(title)
        }
        .buttonStyle(.transcriber(kind, size: .regular))
        .fixedSize()
    }

    // MARK: Changes
    private func handle(_ command: TranscriberListCommand, focus: TranscriberKeyRouting.Focus) -> Bool {
        guard let action = ChatSkillsManagerKeys.action(for: command) else { return false }
        switch action {
        case .select(let offset):
            selectedID = TranscriberListSelection.moved(selected?.id, in: rows.map(\.id), by: offset)
        case .move(let offset):
            guard let skill = selected else { return true }
            move(skill, by: offset)
        case .toggleShown:
            guard focus == .none, let skill = selected else { return false }
            setShown(skill, hidden.contains(skill.id))
        case .close:
            onClose()
        }
        return true
    }

    private func setShown(_ skill: TranscriberHistoryTask, _ isShown: Bool) {
        controller.updateConfig { $0.chatHiddenSkillIDs = ChatSkillsMenu.settingHidden(skill.id, !isShown, in: $0.chatHiddenSkillIDs) }
    }

    private func move(_ skill: TranscriberHistoryTask, by offset: Int) {
        selectedID = skill.id
        controller.updateConfig { $0.chatSkillOrder = ChatSkillsMenu.moved(skill.id, by: offset, catalog: catalog, order: $0.chatSkillOrder) }
    }

    private func drop(_ id: String?, in group: ChatSkillGroup, before target: String?) -> Bool {
        dropTarget = nil
        guard let id, ChatSkillsMenu.acceptsDrop(id, before: target, in: group) else { return false }
        controller.updateConfig { $0.chatSkillOrder = ChatSkillsMenu.dropped(id, before: target, catalog: catalog, order: $0.chatSkillOrder) }
        selectedID = id
        return true
    }

    private func edit(_ skill: TranscriberHistoryTask, duplicate: Bool) {
        do {
            editor = try ChatSkillsMenu.editorDraft(for: skill, duplicate: duplicate, custom: appState.config.customMeetingTemplates)
        } catch { editorError = error.localizedDescription }
    }

    private func deleteSelected() {
        guard let skill = deleting, let id = ChatSkillsMenu.templateID(of: skill) else { deleting = nil; return }
        deleting = nil
        controller.deleteCustomMeetingTemplate(id: id)
        // The deleted skill's id leaves the hidden list and the order, so neither keeps a ghost.
        controller.updateConfig {
            $0.chatHiddenSkillIDs.removeAll { $0 == skill.id }
            $0.chatSkillOrder.removeAll { $0 == skill.id }
        }
        selectedID = nil
    }

    private func openInTemplates() {
        onClose()
        controller.openHistoryWindow(tab: .templates)
    }

    private func importSkill() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [UTType(filenameExtension: "md") ?? .plainText]
        panel.allowsMultipleSelection = false
        panel.prompt = "Review skill"
        panel.begin { result in
            guard result == .OK, let url = panel.url else { return }
            do { editor = try SkillEditorDraft(importing: url) }
            catch { editorError = error.localizedDescription }
        }
    }
}

// MARK: - 4. METRICS
enum ChatSkillsManagerMetrics {
    static let width: CGFloat = 760
    static let height: CGFloat = 600
    static let listWidth: CGFloat = 260
    static let factLabelWidth: CGFloat = 100
    /// The instructions box: a taller read-only preview that scrolls its long instructions.
    static let instructionsHeight: CGFloat = 206
    static let scrollCueWidth: CGFloat = 3
    static let scrollCueHeight: CGFloat = 36
    /// The room under a group that takes a dropped skill.
    static let groupEndDropHeight: CGFloat = 6
    static let detailTitleSize: CGFloat = 17
    static let codeSize: CGFloat = 12
}
