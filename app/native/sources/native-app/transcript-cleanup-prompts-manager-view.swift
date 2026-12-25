// ───────────────────────────────────────────────────────────────
// MODULE: Transcript Cleanup Prompts Manager View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import SwiftUI

// MARK: - 1b. ROW ACTIONS AND COPY
/// The actions a cleanup preset row offers, in the order they draw.
enum CleanupPresetRowAction: Equatable, Hashable {
    case use, duplicate, edit, delete
}

enum TranscriptCleanupPromptsManagerLogic {
    static let title = "Manage cleanup presets"
    static let detail = "Create reusable prompts for local and cloud dictation cleanup."
    static let emptyGuidance = "Duplicate a built-in preset or start blank. New preset opens a prompt you can write from scratch."

    /// A list shows this much of each prompt until it is asked for more.
    static let clippedLineCount = 3
    static let showFullPrompt = "Show full prompt"
    static let showLess = "Show less"

    /// The errors the form shows, pinned here so a picture passes the same words the app sets.
    static let nameRequiredError = "Enter a preset name."
    static let nameTakenError = "Use a unique preset name."
    static let promptRequiredError = "Enter cleanup instructions for this preset."

    /// Drops blank lines so the collapsed preview spends all its lines on words.
    static func collapsedPreview(_ prompt: String) -> String {
        prompt.split(whereSeparator: \.isNewline)
            .map { String($0).trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: "\n")
    }

    /// The sheet names the form while it is open, so the name stands once.
    static func heading(creating: Bool, editing: Bool) -> String {
        if creating { return "New preset" }
        return editing ? "Edit preset" : title
    }

    /// The sentence under the heading. Editing a preset changes it rather than creating one.
    static func detail(editing: Bool) -> String {
        editing ? "Change the name or the prompt of this preset." : detail
    }

    static func saveTitle(creating: Bool) -> String {
        creating ? "Create preset" : "Save changes"
    }

    /// Whether the form's main button may act. A preset needs a free name and a prompt, and an
    /// edit also needs something that differs from what is saved.
    static func canSave(name: String, prompt: String, nameIsTaken: Bool,
                        original: CustomTranscriptCleanupPrompt?) -> Bool {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let prompt = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, !prompt.isEmpty, !nameIsTaken else { return false }
        guard let original else { return true }
        return name != original.name.trimmingCharacters(in: .whitespacesAndNewlines)
            || prompt != original.prompt.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The sentence under the name field. A taken name says so while it is typed, because the
    /// resting button cannot be pressed to ask for the reason.
    static func nameError(nameIsTaken: Bool, raised: String?) -> String? {
        nameIsTaken ? nameTakenError : raised
    }

    /// Only a field that had text and lost it asks for text. One nobody has filled yet stays calm.
    static func wasEmptied(from old: String, to new: String) -> Bool {
        !old.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && new.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Active keeps its badge and loses the dim Use control. Duplicate leads the built-in row so a
    /// copy stays near the original, and Use is offered only on inactive presets.
    static func actions(builtIn: Bool, isActive: Bool) -> [CleanupPresetRowAction] {
        if builtIn {
            return isActive ? [.duplicate] : [.duplicate, .use]
        }
        return isActive ? [.edit, .delete] : [.use, .edit, .delete]
    }
}

// MARK: - 2. TRANSCRIPT CLEANUP PROMPTS MANAGER VIEW
/// The editor state a picture of the sheet opens in. Nil in the app, which opens on the list and
/// fills the editor from the row actions, so a picture passes the form, its draft and its errors.
struct CleanupPromptsEditorPreviewState {
    var isCreating = false
    var editingPromptID: String? = nil
    var draftName = ""
    var draftPrompt = ""
    var nameValidationMessage: String? = nil
    var showsPromptValidationError = false
    /// True on a render whose window does not hand the name field first responder, so the field
    /// still draws its focus ring.
    var forcesNameFocus = false
}

struct TranscriptCleanupPromptsManagerView: View {
    let appState: AppState
    let controller: TranscriberController
    let onClose: () -> Void
    private let forcesNameFocus: Bool
    @Environment(\.zoomPresentingContentSize) private var presentingContentSize

    @State private var isCreatingPrompt: Bool
    @State private var editingPromptID: String?
    @State private var draftPromptName: String
    @State private var draftPrompt: String
    @State private var nameValidationMessage: String?
    @State private var showPromptValidationError: Bool
    @State private var promptToDelete: CustomTranscriptCleanupPrompt?
    @FocusState private var nameFocused: Bool
    @FocusState private var promptFocused: Bool

    init(appState: AppState, controller: TranscriberController, onClose: @escaping () -> Void,
         previewState: CleanupPromptsEditorPreviewState? = nil) {
        self.appState = appState
        self.controller = controller
        self.onClose = onClose
        self.forcesNameFocus = previewState?.forcesNameFocus ?? false
        _isCreatingPrompt = State(initialValue: previewState?.isCreating ?? false)
        _editingPromptID = State(initialValue: previewState?.editingPromptID)
        _draftPromptName = State(initialValue: previewState?.draftName ?? "")
        _draftPrompt = State(initialValue: previewState?.draftPrompt ?? "")
        _nameValidationMessage = State(initialValue: previewState?.nameValidationMessage)
        _showPromptValidationError = State(initialValue: previewState?.showsPromptValidationError ?? false)
        _promptToDelete = State(initialValue: nil)
    }

    private var activePromptID: String {
        appState.config.activeTranscriptCleanupPromptId
    }

    private var builtInPresets: [TranscriptCleanupPromptPreset] {
        TranscriptCleanupPrompts.builtIns
    }

    private var customPresets: [CustomTranscriptCleanupPrompt] {
        appState.config.customTranscriptCleanupPrompts
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing20) {
                header

                // The form takes the lists' place, so it is never below the fold.
                if isEditingPromptInProgress {
                    promptEditor
                } else {
                    // Header and footer stay, and a band says when presets wait below. The cards
                    // are tall, so a cut one fades instead of hiding and leaving a hole.
                    SidebarFadingScroll(surface: TranscriberTheme.backgroundBase,
                                        keepsSystemScroller: true,
                                        bottomInset: TranscriberTheme.spacing4) {
                        presetLists
                    }
                }
            }
            .padding([.top, .horizontal], TranscriberTheme.spacing24)
            // The list's cue band already keeps the last card off the footer.
            .padding(.bottom, isEditingPromptInProgress ? TranscriberTheme.spacing24 : TranscriberTheme.spacing8)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)

            footer
        }
        .frame(minWidth: sheetMinimum.width, minHeight: sheetMinimum.height)
        .background(TranscriberTheme.backgroundBase)
        .background {
            // Escape closes the list. In the form, Escape belongs to Cancel.
            if !isEditingPromptInProgress {
                Button("Close", action: onClose)
                    .keyboardShortcut(.cancelAction)
                    .opacity(0)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .alert(
            "Delete \"\(promptToDelete?.name ?? "")\"?",
            isPresented: Binding(
                get: { promptToDelete != nil },
                set: { if !$0 { promptToDelete = nil } }
            )
        ) {
            Button("Cancel", role: .cancel) {
                promptToDelete = nil
            }
            Button("Delete", role: .destructive) {
                guard let preset = promptToDelete else { return }
                controller.deleteTranscriptCleanupPrompt(id: preset.id)
                if editingPromptID == preset.id {
                    resetPromptEditor()
                }
                promptToDelete = nil
            }
        } message: {
            Text("This prompt preset will be permanently removed. Existing dictations are not affected.")
        }
    }

    /// The sheet's minimum grows with the zoom as a window's does, but stays inside the window that
    /// presents it, falling back to the screen when there is none. The base is in unzoomed points.
    private var sheetMinimum: CGSize {
        TranscriberZoomWindowSizing.sheetContentSize(base: CGSize(width: 760, height: 560),
                                                factor: TranscriberTheme.zoom.factor,
                                                screen: NSScreen.main?.visibleFrame.size,
                                                presenting: presentingContentSize)
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                Text(TranscriptCleanupPromptsManagerLogic.heading(creating: isCreatingPrompt, editing: editingPromptID != nil))
                    .font(TranscriberTheme.title2())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                Text(TranscriptCleanupPromptsManagerLogic.detail(editing: editingPromptID != nil))
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }

            Spacer()

            if !isEditingPromptInProgress {
                actionButton("New preset", systemImage: "plus") {
                    beginCreatingPrompt()
                }
            }
        }
    }

    private var presetLists: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
            presetSection(title: "Built-in presets") {
                VStack(spacing: TranscriberTheme.spacing8) {
                    ForEach(builtInPresets) { preset in
                        builtInPresetRow(preset)
                    }
                }
            }

            presetSection(title: "Custom presets") {
                if customPresets.isEmpty {
                    emptyState
                } else {
                    VStack(spacing: TranscriberTheme.spacing8) {
                        ForEach(customPresets) { preset in
                            customPresetRow(preset)
                        }
                    }
                }
            }
        }
        .padding(.bottom, TranscriberTheme.spacing4)
    }

    private var footer: some View {
        TranscriberSheetFooter(height: 60) {
            Spacer(minLength: TranscriberTheme.spacing8)
            if isEditingPromptInProgress {
                Button { resetPromptEditor() } label: { TranscriberSheetActionLabel("Cancel") }
                    .buttonStyle(.transcriber(.secondary))
                    .keyboardShortcut(.cancelAction)
                Button { savePromptEditor() } label: {
                    TranscriberSheetActionLabel(TranscriptCleanupPromptsManagerLogic.saveTitle(creating: isCreatingPrompt))
                }
                .buttonStyle(.transcriber(.primary))
                // Return starts a new line while the prompt is being written.
                .keyboardShortcut(promptFocused ? nil : .defaultAction)
                .disabled(!canSaveDraft)
            } else {
                Button { onClose() } label: { TranscriberSheetActionLabel("Done") }
                    .buttonStyle(.transcriber(.primary))
                    .keyboardShortcut(.defaultAction)
                    .help("Close prompt manager")
            }
        }
    }

    private func presetSection<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            // A gray sentence-case heading at the 11 point semibold of every Settings group heading.
            Text(title)
                .font(TranscriberTheme.sectionHeading())
                .foregroundStyle(TranscriberTheme.textTertiary)
                .accessibilityAddTraits(.isHeader)
            content()
        }
    }

    private var emptyState: some View {
        Text(TranscriptCleanupPromptsManagerLogic.emptyGuidance)
            .font(TranscriberTheme.callout())
            .foregroundStyle(TranscriberTheme.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func builtInPresetRow(_ preset: TranscriptCleanupPromptPreset) -> some View {
        let isActive = activePromptID == preset.id
        return presetRow(
            name: preset.name,
            prompt: preset.prompt,
            isActive: isActive,
            systemImage: "sparkles"
        ) {
            ForEach(TranscriptCleanupPromptsManagerLogic.actions(builtIn: true, isActive: isActive), id: \.self) { action in
                switch action {
                case .duplicate:
                    actionButton("Duplicate", systemImage: "doc.on.doc") {
                        beginDuplicatingPrompt(name: preset.name, prompt: preset.prompt)
                    }
                case .use:
                    actionButton("Use", systemImage: "checkmark") {
                        controller.selectTranscriptCleanupPrompt(id: preset.id)
                    }
                case .edit, .delete:
                    EmptyView()
                }
            }
        }
    }

    private func customPresetRow(_ preset: CustomTranscriptCleanupPrompt) -> some View {
        let isActive = activePromptID == preset.id
        return presetRow(
            name: preset.name,
            prompt: preset.prompt,
            isActive: isActive,
            systemImage: "text.badge.checkmark"
        ) {
            ForEach(TranscriptCleanupPromptsManagerLogic.actions(builtIn: false, isActive: isActive), id: \.self) { action in
                switch action {
                case .use:
                    actionButton("Use", systemImage: "checkmark") {
                        controller.selectTranscriptCleanupPrompt(id: preset.id)
                    }
                case .edit:
                    actionButton("Edit", systemImage: "pencil") {
                        beginEditingPrompt(preset)
                    }
                case .delete:
                    actionButton("Delete", systemImage: "trash", role: .destructive) {
                        promptToDelete = preset
                    }
                case .duplicate:
                    EmptyView()
                }
            }
        }
    }

    private func presetRow<Actions: View>(
        name: String,
        prompt: String,
        isActive: Bool,
        systemImage: String,
        @ViewBuilder actions: () -> Actions
    ) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            HStack(alignment: .center, spacing: TranscriberTheme.spacing12) {
                HStack(spacing: TranscriberTheme.spacing6) {
                    TranscriberStoredIcon(symbol: systemImage, size: TranscriberTheme.glyphSmall)
                        .foregroundStyle(TranscriberTheme.accentText)
                    Text(name)
                        .font(TranscriberTheme.captionMedium())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                    if isActive {
                        Text("Active")
                            .font(TranscriberTheme.sectionHeading())
                            .foregroundStyle(TranscriberTheme.accentText)
                            .padding(.horizontal, TranscriberTheme.spacing6)
                            .padding(.vertical, TranscriberTheme.spacing2)
                            .background(TranscriberTheme.accentSubtle)
                            .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
                    }
                }
                Spacer(minLength: TranscriberTheme.spacing8)
                HStack(spacing: TranscriberTheme.spacing8) {
                    actions()
                }
            }
            CleanupPresetPromptText(prompt: prompt)
        }
        .padding(TranscriberTheme.spacing12)
        .background(TranscriberTheme.backgroundRaised)
        .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
        .overlay(
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                .strokeBorder(isActive ? TranscriberTheme.accent : TranscriberTheme.surfaceBorder, lineWidth: 1)
        )
    }

    private var promptEditor: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
                Text("Name")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                TextField("", text: $draftPromptName)
                    .textFieldStyle(.plain)
                    .focused($nameFocused)
                    .onAppear { nameFocused = true }
                    .transcriberField("Context-aware cleanup", value: draftPromptName, isFocused: nameFocused || forcesNameFocus,
                                  isInvalid: shownNameError != nil, accessibilityLabel: "Prompt name")
                    .onChange(of: draftPromptName) { oldValue, newValue in
                        if TranscriptCleanupPromptsManagerLogic.wasEmptied(from: oldValue, to: newValue) {
                            nameValidationMessage = TranscriptCleanupPromptsManagerLogic.nameRequiredError
                        } else if !newValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            nameValidationMessage = nil
                        }
                    }
                if let shownNameError {
                    Text(shownNameError)
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.destructiveText)
                }
            }

            VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
                Text("Prompt")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                TextEditor(text: $draftPrompt)
                    .focused($promptFocused)
                    .transcriberEditor(isFocused: promptFocused, isInvalid: showPromptValidationError)
                    // The prompt takes the free height, eight lines at the least.
                    .frame(minHeight: rem(TranscriptCleanupPromptsMetrics.promptMinHeight), maxHeight: .infinity)
                    .onChange(of: draftPrompt) { oldValue, newValue in
                        if TranscriptCleanupPromptsManagerLogic.wasEmptied(from: oldValue, to: newValue) {
                            showPromptValidationError = true
                        } else if !newValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            showPromptValidationError = false
                        }
                    }
                if showPromptValidationError {
                    Text(TranscriptCleanupPromptsManagerLogic.promptRequiredError)
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.destructiveText)
                }
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private func beginCreatingPrompt() {
        isCreatingPrompt = true
        editingPromptID = nil
        draftPromptName = ""
        draftPrompt = ""
        clearValidationErrors()
    }

    private func beginDuplicatingPrompt(name: String, prompt: String) {
        isCreatingPrompt = true
        editingPromptID = nil
        draftPromptName = suggestedUniqueName(for: "\(name) Copy")
        draftPrompt = prompt
        clearValidationErrors()
    }

    private func beginEditingPrompt(_ preset: CustomTranscriptCleanupPrompt) {
        isCreatingPrompt = false
        editingPromptID = preset.id
        draftPromptName = preset.name
        draftPrompt = preset.prompt
        clearValidationErrors()
    }

    private func resetPromptEditor() {
        isCreatingPrompt = false
        editingPromptID = nil
        draftPromptName = ""
        draftPrompt = ""
        clearValidationErrors()
    }

    private func savePromptEditor() {
        let trimmedName = draftPromptName.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPrompt = draftPrompt.trimmingCharacters(in: .whitespacesAndNewlines)
        nameValidationMessage = nil
        showPromptValidationError = trimmedPrompt.isEmpty
        if trimmedName.isEmpty {
            nameValidationMessage = TranscriptCleanupPromptsManagerLogic.nameRequiredError
        } else if presetNameExists(trimmedName, excludingID: editingPromptID) {
            nameValidationMessage = TranscriptCleanupPromptsManagerLogic.nameTakenError
        }
        guard nameValidationMessage == nil, !trimmedPrompt.isEmpty else { return }

        if let editingPromptID {
            controller.updateTranscriptCleanupPrompt(
                id: editingPromptID,
                name: trimmedName,
                prompt: trimmedPrompt
            )
        } else {
            controller.createTranscriptCleanupPrompt(
                name: trimmedName,
                prompt: trimmedPrompt
            )
        }
        resetPromptEditor()
    }

    private var isEditingPromptInProgress: Bool {
        isCreatingPrompt || editingPromptID != nil
    }

    private var draftNameIsTaken: Bool {
        presetNameExists(draftPromptName, excludingID: editingPromptID)
    }

    private var shownNameError: String? {
        TranscriptCleanupPromptsManagerLogic.nameError(nameIsTaken: draftNameIsTaken, raised: nameValidationMessage)
    }

    private var canSaveDraft: Bool {
        TranscriptCleanupPromptsManagerLogic.canSave(
            name: draftPromptName, prompt: draftPrompt, nameIsTaken: draftNameIsTaken,
            original: customPresets.first { $0.id == editingPromptID })
    }

    private func clearValidationErrors() {
        nameValidationMessage = nil
        showPromptValidationError = false
    }

    private func presetNameExists(_ name: String, excludingID: String?) -> Bool {
        let normalizedName = normalizedPresetName(name)
        if builtInPresets.contains(where: { normalizedPresetName($0.name) == normalizedName }) {
            return true
        }
        return customPresets.contains { preset in
            preset.id != excludingID && normalizedPresetName(preset.name) == normalizedName
        }
    }

    private func suggestedUniqueName(for baseName: String) -> String {
        let trimmedBase = baseName.trimmingCharacters(in: .whitespacesAndNewlines)
        let fallbackBase = trimmedBase.isEmpty ? "Custom Cleanup" : trimmedBase
        if !presetNameExists(fallbackBase, excludingID: nil) {
            return fallbackBase
        }
        for suffix in 2...99 {
            let candidate = "\(fallbackBase) \(suffix)"
            if !presetNameExists(candidate, excludingID: nil) {
                return candidate
            }
        }
        return "\(fallbackBase) \(UUID().uuidString.prefix(4))"
    }

    private func normalizedPresetName(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .lowercased()
    }

    private func actionButton(
        _ title: String,
        systemImage: String? = nil,
        role: ButtonRole? = nil,
        kind: TranscriberButtonStyle.Kind = .secondary,
        action: @escaping () -> Void
    ) -> some View {
        let style: TranscriberButtonStyle.Kind = role == .destructive ? .destructiveTinted : kind
        return Button(role: role, action: action) {
            HStack(spacing: TranscriberTheme.spacing6) {
                if let systemImage {
                    TranscriberStoredIcon(symbol: systemImage, size: TranscriberTheme.glyphSmall)
                }
                Text(title)
                    .font(TranscriberTheme.captionMedium())
            }
            .padding(.horizontal, TranscriberTheme.spacing10)
            .frame(height: TranscriberTheme.controlHeight)
        }
        .buttonStyle(.transcriber(style))
    }
}

// MARK: - 3. CLIPPED PROMPT
/// A preset's prompt, clipped to three lines. The button shows only when something is cut off.
private struct CleanupPresetPromptText: View {
    let prompt: String

    @State private var isExpanded = false
    @State private var clippedHeight: CGFloat = 0
    @State private var fullHeight: CGFloat = 0

    private var lineCount: Int { TranscriptCleanupPromptsManagerLogic.clippedLineCount }
    private var previewPrompt: String {
        TranscriptCleanupPromptsManagerLogic.collapsedPreview(prompt)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
            text(isExpanded ? prompt : previewPrompt, lineLimit: isExpanded ? nil : lineCount)
                .textSelection(.enabled)
                // Two unseen copies at the same width say whether three lines hold the whole prompt.
                .background(alignment: .topLeading) {
                    ZStack(alignment: .topLeading) {
                        text(previewPrompt, lineLimit: lineCount)
                            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { clippedHeight = $0 }
                        text(previewPrompt, lineLimit: nil)
                            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { fullHeight = $0 }
                    }
                    .hidden()
                    .accessibilityHidden(true)
                }
            if fullHeight > clippedHeight {
                Button { isExpanded.toggle() } label: {
                    TranscriberButtonLabel(isExpanded ? TranscriptCleanupPromptsManagerLogic.showLess
                        : TranscriptCleanupPromptsManagerLogic.showFullPrompt, size: .compact)
                }
                .buttonStyle(.transcriber(.quiet, size: .compact, extendsHitArea: true))
                // The label starts on the prompt text line, and the hover plate still surrounds it.
                .padding(.leading, -TranscriberTheme.spacing8)
            }
        }
    }

    private func text(_ string: String, lineLimit: Int?) -> some View {
        Text(string)
            .font(TranscriberTheme.caption())
            .foregroundStyle(TranscriberTheme.textSecondary)
            .lineLimit(lineLimit)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: TranscriberTheme.metrics.readingWidth, alignment: .leading)
    }
}

// MARK: - 4. TRANSCRIPT CLEANUP PROMPTS MANAGER METRICS
/// The prompt editor's monospaced size and badge spacing, in unzoomed points for the theme to scale.
private enum TranscriptCleanupPromptsMetrics {
    static let promptMinHeight: CGFloat = 160

    static var activeBadgeVerticalInset: CGFloat { rem(2) }
}
