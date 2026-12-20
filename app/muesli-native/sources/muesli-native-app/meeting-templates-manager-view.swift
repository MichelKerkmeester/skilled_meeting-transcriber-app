// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Templates Manager View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import UniformTypeIdentifiers
import SwiftUI
import MuesliCore

// MARK: - 2. SKILL EDITOR DRAFT
struct SkillEditorDraft: Identifiable {
    let id = UUID()
    var editID: String?
    var name = ""
    var prompt = ""
    var icon = MeetingTemplates.customIconFallback
    var importNote: String?
    /// The one-line description Chat shows under the skill's name.
    var summary = ""
    /// Set when the draft came from a SKILL.md file, so the saved template says it was imported.
    var origin: CustomMeetingTemplate.Origin?
}

// MARK: - 3. SKILL EDITOR DRAFT EXTENSION
extension SkillEditorDraft {
    init(importing url: URL) throws {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        let data = try handle.read(upToCount: 65_537) ?? Data()
        guard data.count <= 65_536, let text = String(data: data, encoding: .utf8) else {
            throw NSError(domain: "Skills", code: 1, userInfo: [NSLocalizedDescriptionKey: "Choose a UTF-8 Markdown file under 64 KB."])
        }
        let lines = text.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
        self.init(name: url.deletingPathExtension().lastPathComponent, prompt: text)
        if lines.first == "---", let end = lines.dropFirst().firstIndex(of: "---") {
            if let line = lines[1..<end].first(where: { $0.hasPrefix("name:") }) {
                name = String(line.dropFirst(5)).trimmingCharacters(in: .whitespaces.union(CharacterSet(charactersIn: "\"'")))
            }
            // The description becomes the line Chat shows under the skill, as it does in the file.
            if let line = lines[1..<end].first(where: { $0.hasPrefix("description:") }) {
                summary = String(line.dropFirst(12)).trimmingCharacters(in: .whitespaces.union(CharacterSet(charactersIn: "\"'")))
            }
            prompt = lines.dropFirst(end + 1).joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        }
        origin = .imported
        importNote = "Imports the instructions only. Scripts, supporting files and external tools aren’t available in \(AppIdentity.displayName)."
    }
}

// MARK: - 3b. MANAGER COPY AND ACTION ORDER
/// The manager's copy and which actions each state offers. New template leads creation, Import
/// sits beside it, and Export waits until a custom template exists to export.
enum MeetingTemplatesManagerLogic {
    enum Action: Equatable, Hashable {
        case importTemplates, exportTemplates, newTemplate
    }

    static let title = "Meeting templates"
    static let emptyTitle = "Create your first template"
    static let emptyDetail = "Reuse instructions in Chat and meeting summaries, like “List decisions and next steps.”"
    static let emptySymbol = "doc.on.doc"

    /// The empty state's drawn order, left to right: Import secondary then New template primary.
    static let emptyStateVisualOrder: [Action] = [.importTemplates, .newTemplate]
    /// The empty state's keyboard order, so Tab reaches creation first.
    static let emptyStateFocusOrder: [Action] = [.newTemplate, .importTemplates]

    static func showsExport(hasCustomTemplates: Bool) -> Bool {
        hasCustomTemplates
    }

    /// The header keeps only Done while the sheet is empty, because the empty state owns the
    /// creation actions. With custom templates the header offers Import, Export and New template.
    static func headerActions(hasCustomTemplates: Bool) -> [Action] {
        guard hasCustomTemplates else { return [] }
        var actions: [Action] = [.importTemplates]
        if showsExport(hasCustomTemplates: hasCustomTemplates) { actions.append(.exportTemplates) }
        actions.append(.newTemplate)
        return actions
    }
}

// MARK: - 3c. EMPTY STATE ACTION LAYOUT
/// Places the subviews in `visualOrder` from leading to trailing by their source index, so
/// Import draws left of New template while source order and focus keep New template first.
private struct EmptyStateActionsLayout: Layout {
    var spacing: CGFloat
    /// Source indices drawn left to right, from `MeetingTemplatesManagerLogic.emptyStateVisualOrder`.
    var visualOrder: [Int]

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        var width: CGFloat = 0
        for size in sizes {
            width += size.width
        }
        if sizes.count > 1 {
            width += spacing * CGFloat(sizes.count - 1)
        }
        let height = sizes.map(\.height).max() ?? 0
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        var x = bounds.minX
        for index in visualOrder where subviews.indices.contains(index) {
            subviews[index].place(at: CGPoint(x: x, y: bounds.midY), anchor: .leading,
                                  proposal: ProposedViewSize(width: sizes[index].width, height: sizes[index].height))
            x += sizes[index].width + spacing
        }
    }
}

// MARK: - 4. MEETING TEMPLATES MANAGER VIEW
struct MeetingTemplatesManagerView: View {
    let appState: AppState
    let controller: MuesliController
    let onClose: () -> Void
    var initialDraft: SkillEditorDraft?
    var onSaved: ((String) -> Void)?
    @Environment(\.zoomPresentingContentSize) private var presentingContentSize

    @State private var isCreatingTemplate = false
    @State private var editingTemplateID: String?
    @State private var draftTemplateName = ""
    @State private var draftTemplatePrompt = ""
    @State private var draftTemplateIcon = MeetingTemplates.customIconFallback
    @State private var draftTemplateSummary = ""
    @FocusState private var summaryFocused: Bool
    @State private var showNameValidationError = false
    @State private var showPromptValidationError = false
    @State private var templateToDelete: CustomMeetingTemplate?
    @State private var transferMessage: String?
    @FocusState private var nameFocused: Bool

    var body: some View {
        Group {
            if let initialDraft {
                embeddedDraftSheet(initialDraft)
            } else {
                managerSheet
            }
        }
        .frame(minWidth: sheetMinimum.width, minHeight: sheetMinimum.height)
        .onAppear {
            if let initialDraft {
                editingTemplateID = initialDraft.editID
                isCreatingTemplate = initialDraft.editID == nil
                draftTemplateName = initialDraft.name
                draftTemplatePrompt = initialDraft.prompt
                draftTemplateIcon = initialDraft.icon
                draftTemplateSummary = initialDraft.summary
            }
        }
        .background(MuesliTheme.backgroundBase)
        .overlay {
            MuesliItemContextMenuPresenter()
        }
        .alert(
            "Templates",
            isPresented: Binding(
                get: { transferMessage != nil },
                set: { if !$0 { transferMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) {
                transferMessage = nil
            }
        } message: {
            Text(transferMessage ?? "")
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
                guard let template = templateToDelete else { return }
                controller.deleteCustomMeetingTemplate(id: template.id)
                if editingTemplateID == template.id {
                    resetTemplateEditor()
                }
                templateToDelete = nil
            }
        } message: {
            Text("This template will be permanently removed. Existing meetings will keep their saved template snapshot.")
        }
    }

    private var managerSheet: some View {
        VStack(spacing: 0) {
            managerHeader
            if isEditingTemplateInProgress {
                ScrollView {
                    customTemplateEditor
                        .padding(MuesliTheme.spacing24)
                }
            } else if controller.customMeetingTemplates().isEmpty {
                emptyState
            } else {
                ScrollView {
                    VStack(spacing: MuesliTheme.spacing8) {
                        ForEach(controller.customMeetingTemplates()) { template in
                            customTemplateRow(template)
                        }
                    }
                    .padding(MuesliTheme.spacing24)
                }
            }
        }
    }

    private var managerHeader: some View {
        let hasCustomTemplates = !controller.customMeetingTemplates().isEmpty
        return HStack(spacing: MuesliTheme.spacing8) {
            Text(MeetingTemplatesManagerLogic.title)
                .font(MuesliTheme.title2())
                .foregroundStyle(MuesliTheme.textPrimary)
            Spacer()
            if isEditingTemplateInProgress {
                actionButton("Cancel", systemImage: "xmark") {
                    resetTemplateEditor()
                }
                .keyboardShortcut(.cancelAction)
            } else {
                ForEach(MeetingTemplatesManagerLogic.headerActions(hasCustomTemplates: hasCustomTemplates), id: \.self) { action in
                    switch action {
                    case .importTemplates:
                        actionButton("Import", systemImage: "square.and.arrow.down") {
                            importTemplates()
                        }
                    case .exportTemplates:
                        actionButton("Export", systemImage: "square.and.arrow.up") {
                            exportTemplates()
                        }
                    case .newTemplate:
                        actionButton("New template", systemImage: "plus", kind: .primary) {
                            beginCreatingTemplate()
                        }
                    }
                }
            }
            actionButton("Done") {
                onClose()
            }
            .disabled(isEditingTemplateInProgress)
            .keyboardShortcut(.cancelAction)
            .help(isEditingTemplateInProgress ? "Finish or cancel template editing before closing." : "Close template manager")
        }
        .padding(.horizontal, MuesliTheme.spacing24)
        .frame(height: rem(68))
        .overlay(alignment: .bottom) {
            MuesliDivider(tone: .list)
        }
    }

    private func embeddedDraftSheet(_ draft: SkillEditorDraft) -> some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing20) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: MuesliTheme.spacing4) {
                    Text(draft.editID == nil ? "New skill" : "Edit skill")
                        .font(MuesliTheme.title2())
                        .foregroundStyle(MuesliTheme.textPrimary)
                    Text(draft.importNote ?? "Available in Chat and meeting summaries.")
                        .font(MuesliTheme.callout())
                        .foregroundStyle(MuesliTheme.textSecondary)
                }
                Spacer()
                actionButton("Cancel", systemImage: "xmark", action: onClose)
            }
            ScrollView {
                customTemplateEditor
            }
        }
        .padding(MuesliTheme.spacing24)
    }

    /// The sheet's minimum grows with the zoom as a window's does, but stays inside the window that
    /// presents it, falling back to the screen when there is none. The bases are in unzoomed points.
    private var sheetMinimum: CGSize {
        MuesliZoomWindowSizing.sheetContentSize(
            base: CGSize(width: initialDraft == nil ? 760 : 480, height: initialDraft == nil ? 520 : 420),
            factor: MuesliTheme.zoom.factor,
            screen: NSScreen.main?.visibleFrame.size,
            presenting: presentingContentSize)
    }

    private var emptyState: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            MuesliEmptyState(symbol: MeetingTemplatesManagerLogic.emptySymbol,
                             title: MeetingTemplatesManagerLogic.emptyTitle,
                             detail: MeetingTemplatesManagerLogic.emptyDetail) {
                emptyStateActions
            }
            Spacer(minLength: 0)
        }
        .padding(.bottom, MuesliTheme.spacing32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// The visual order draws Import left of New template while source order, Tab and VoiceOver
    /// reach New template first. The layout places each button from that order and the sort
    /// priorities name the spoken order without flipping the layout direction.
    private var emptyStateActions: some View {
        let focusOrder = MeetingTemplatesManagerLogic.emptyStateFocusOrder
        let visualOrder = MeetingTemplatesManagerLogic.emptyStateVisualOrder.compactMap {
            focusOrder.firstIndex(of: $0)
        }
        return EmptyStateActionsLayout(spacing: MuesliTheme.spacing8, visualOrder: visualOrder) {
            ForEach(focusOrder, id: \.self) { action in
                emptyStateButton(action)
            }
        }
        .padding(.top, MuesliTheme.spacing8)
    }

    @ViewBuilder
    private func emptyStateButton(_ action: MeetingTemplatesManagerLogic.Action) -> some View {
        switch action {
        case .importTemplates:
            Button { importTemplates() } label: {
                actionLabel("Import…", systemImage: "square.and.arrow.down")
            }
            .buttonStyle(.muesli(.secondary))
            .accessibilitySortPriority(0)
        case .newTemplate:
            Button { beginCreatingTemplate() } label: {
                actionLabel("New template", systemImage: "plus")
            }
            .buttonStyle(.muesli(.primary))
            .accessibilitySortPriority(1)
        case .exportTemplates:
            EmptyView()
        }
    }

    @ViewBuilder
    private func customTemplateRow(_ template: CustomMeetingTemplate) -> some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
            HStack(alignment: .top, spacing: MuesliTheme.spacing12) {
                VStack(alignment: .leading, spacing: MuesliTheme.spacing4) {
                    HStack(spacing: MuesliTheme.spacing6) {
                        MuesliStoredIcon(symbol: template.icon, size: MuesliTheme.glyphSmall)
                            .foregroundStyle(MuesliTheme.accentText)
                        Text(template.name)
                            .font(MuesliTheme.captionMedium())
                            .foregroundStyle(MuesliTheme.textPrimary)
                    }
                    Text(template.prompt)
                        .font(MuesliTheme.caption())
                        .foregroundStyle(MuesliTheme.textSecondary)
                        .lineLimit(2)
                }
                Spacer()
                HStack(spacing: MuesliTheme.spacing8) {
                    actionButton("Edit", systemImage: "pencil") {
                        beginEditingTemplate(template)
                    }
                    actionButton("Delete", systemImage: "trash", role: .destructive) {
                        templateToDelete = template
                    }
                }
            }
        }
        .padding(MuesliTheme.spacing12)
        .background(MuesliTheme.backgroundRaised)
        .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
        .overlay(
            RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: 1)
        )
        .muesliItemContextMenu(
            itemID: "template-\(template.id)",
            title: template.name,
            sections: templateMenuSections(template)
        )
    }

    private func templateMenuSections(_ template: CustomMeetingTemplate) -> [MuesliActionSection] {
        [
            MuesliActionSection(id: "template", title: template.name, actions: [
                MuesliAction(id: "edit", title: "Edit", symbol: "pencil") {
                    beginEditingTemplate(template)
                },
            ]),
            MuesliActionSection(id: "template-delete", actions: [
                MuesliAction(id: "delete", title: "Delete…", symbol: "trash", role: .destructive) {
                    templateToDelete = template
                },
            ]),
        ]
    }

    @ViewBuilder
    private var customTemplateEditor: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
            if initialDraft == nil { Text(isCreatingTemplate ? "New template" : "Edit template")
                .font(MuesliTheme.captionMedium())
                .foregroundStyle(MuesliTheme.textPrimary)

            }
            VStack(alignment: .leading, spacing: MuesliTheme.spacing6) {
                Text("Name")
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textSecondary)
                TextField("", text: $draftTemplateName)
                    .textFieldStyle(.plain)
                    .focused($nameFocused)
                    .muesliField("Customer follow-up", value: draftTemplateName, isFocused: nameFocused,
                                  isInvalid: showNameValidationError, accessibilityLabel: "Template name")
                    .onChange(of: draftTemplateName) { _, newValue in
                        if !newValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            showNameValidationError = false
                        }
                    }
                if showNameValidationError {
                    Text("Enter a template name.")
                        .font(MuesliTheme.caption())
                        .foregroundStyle(MuesliTheme.destructiveText)
                }
            }

            if initialDraft != nil {
                VStack(alignment: .leading, spacing: MuesliTheme.spacing6) {
                    Text("Description")
                        .font(MuesliTheme.caption())
                        .foregroundStyle(MuesliTheme.textSecondary)
                    TextField("", text: $draftTemplateSummary)
                        .textFieldStyle(.plain)
                        .focused($summaryFocused)
                        .muesliField("One line that says what it does", value: draftTemplateSummary, isFocused: summaryFocused,
                                     accessibilityLabel: "Skill description")
                }
            }

            DisclosureGroup("Icon") { customIconPicker }
                .font(MuesliTheme.caption())

            VStack(alignment: .leading, spacing: MuesliTheme.spacing6) {
                Text("Prompt")
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textSecondary)
                TextEditor(text: $draftTemplatePrompt)
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: rem(140))
                    .padding(MuesliTheme.spacing8)
                    .background(MuesliTheme.backgroundBase)
                    .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
                    .overlay(
                        RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                            .strokeBorder(
                                showPromptValidationError ? MuesliTheme.recording.opacity(MuesliTheme.opacityHeavy) : MuesliTheme.surfaceBorder,
                                lineWidth: 1
                            )
                    )
                    .onChange(of: draftTemplatePrompt) { _, newValue in
                        if !newValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            showPromptValidationError = false
                        }
                    }
                if showPromptValidationError {
                    Text("Enter the prompt instructions for this template.")
                        .font(MuesliTheme.caption())
                        .foregroundStyle(MuesliTheme.destructiveText)
                }
            }

            HStack {
                Spacer()
                actionButton(
                    initialDraft != nil ? "Save" : (isCreatingTemplate ? "Create template" : "Save changes"),
                    systemImage: isCreatingTemplate ? "plus.circle" : "checkmark.circle"
                ) {
                    saveTemplateEditor()
                }
            }
        }
        .padding(MuesliTheme.spacing12)
        .background(MuesliTheme.surfacePrimary.opacity(MuesliTheme.opacityMedium))
        .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
        .overlay(
            RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: 1)
        )
    }

    private func beginCreatingTemplate() {
        isCreatingTemplate = true
        editingTemplateID = nil
        draftTemplateName = ""
        draftTemplatePrompt = ""
        draftTemplateIcon = MeetingTemplates.customIconFallback
        clearValidationErrors()
    }

    private func beginEditingTemplate(_ template: CustomMeetingTemplate) {
        isCreatingTemplate = false
        editingTemplateID = template.id
        draftTemplateName = template.name
        draftTemplatePrompt = template.prompt
        draftTemplateIcon = MeetingTemplates.normalizedCustomIcon(named: template.icon)
        clearValidationErrors()
    }

    private func resetTemplateEditor() {
        isCreatingTemplate = false
        editingTemplateID = nil
        draftTemplateName = ""
        draftTemplatePrompt = ""
        draftTemplateIcon = MeetingTemplates.customIconFallback
        clearValidationErrors()
    }

    private func saveTemplateEditor() {
        let trimmedName = draftTemplateName.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPrompt = draftTemplatePrompt.trimmingCharacters(in: .whitespacesAndNewlines)
        showNameValidationError = trimmedName.isEmpty
        showPromptValidationError = trimmedPrompt.isEmpty
        guard !trimmedName.isEmpty, !trimmedPrompt.isEmpty else { return }

        if let editingTemplateID {
            controller.updateCustomMeetingTemplate(
                id: editingTemplateID,
                name: trimmedName,
                prompt: trimmedPrompt,
                icon: draftTemplateIcon
            )
            if initialDraft != nil {
                controller.setCustomMeetingTemplateSummary(id: editingTemplateID, summary: draftTemplateSummary)
            }
            onSaved?(editingTemplateID)
        } else {
            let createdID = controller.createCustomMeetingTemplate(
                name: trimmedName,
                prompt: trimmedPrompt,
                icon: draftTemplateIcon,
                summary: initialDraft == nil ? nil : draftTemplateSummary,
                origin: initialDraft == nil ? nil : (initialDraft?.origin ?? .made)
            )
            if let createdID { onSaved?(createdID) }
        }
        resetTemplateEditor()
    }

    private var isEditingTemplateInProgress: Bool {
        isCreatingTemplate || editingTemplateID != nil
    }

    private func clearValidationErrors() {
        showNameValidationError = false
        showPromptValidationError = false
    }

    @ViewBuilder
    private var customIconPicker: some View {
        let columns = [
            GridItem(.adaptive(minimum: rem(36), maximum: rem(36)), spacing: MuesliTheme.spacing6)
        ]

        VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
            HStack(spacing: MuesliTheme.spacing8) {
                MuesliStoredIcon(symbol: draftTemplateIcon, size: MuesliTheme.glyphMedium)
                    .foregroundStyle(MuesliTheme.accentText)
                    .frame(width: rem(24), height: rem(24))
                    .background(MuesliTheme.accentSubtle)
                    .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
                Text(selectedIconLabel)
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textSecondary)
            }

            LazyVGrid(columns: columns, alignment: .leading, spacing: MuesliTheme.spacing6) {
                ForEach(MeetingTemplates.customIconOptions) { icon in
                    Button {
                        draftTemplateIcon = icon.symbolName
                    } label: {
                        MuesliStoredIcon(symbol: icon.symbolName, size: MuesliTheme.glyphMedium)
                            .foregroundStyle(
                                draftTemplateIcon == icon.symbolName
                                    ? MuesliTheme.accentText
                                    : MuesliTheme.textSecondary
                            )
                            .frame(maxWidth: .infinity, minHeight: rem(28))
                            .background(
                                RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                                    .fill(
                                        draftTemplateIcon == icon.symbolName
                                            ? MuesliTheme.accent.opacity(MuesliTheme.opacitySubtle)
                                            : MuesliTheme.backgroundRaised
                                    )
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                                    .strokeBorder(
                                        draftTemplateIcon == icon.symbolName
                                            ? MuesliTheme.accent.opacity(MuesliTheme.opacityMedium)
                                            : MuesliTheme.surfaceBorder,
                                        lineWidth: 1
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                    .help(icon.label)
                    .accessibilityLabel(icon.label)
                    .accessibilityAddTraits(draftTemplateIcon == icon.symbolName ? .isSelected : [])
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var selectedIconLabel: String {
        MeetingTemplates.customIconOptions.first(where: { $0.symbolName == draftTemplateIcon })?.label ?? "Custom"
    }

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
            controller.importTemplates(from: url) { message in
                transferMessage = message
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
                transferMessage = message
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

    @ViewBuilder
    private func actionLabel(_ title: String, systemImage: String? = nil) -> some View {
        HStack(spacing: MuesliTheme.spacing6) {
            if let systemImage {
                MuesliStoredIcon(symbol: systemImage, size: MuesliTheme.glyphSmall)
            }
            Text(title)
                .font(MuesliTheme.calloutMedium())
                .lineLimit(1)
        }
        .padding(.horizontal, MuesliTheme.spacing12)
        .padding(.vertical, MuesliTheme.spacing6)
        // A narrow sheet must never wrap a label inside its button.
        .fixedSize()
    }

    @ViewBuilder
    private func actionButton(
        _ title: String,
        systemImage: String? = nil,
        role: ButtonRole? = nil,
        kind: MuesliButtonStyle.Kind = .secondary,
        action: @escaping () -> Void
    ) -> some View {
        let style: MuesliButtonStyle.Kind = role == .destructive ? .destructiveTinted : kind
        Button(action: action) {
            actionLabel(title, systemImage: systemImage)
        }
        .buttonStyle(.muesli(style))
    }
}
