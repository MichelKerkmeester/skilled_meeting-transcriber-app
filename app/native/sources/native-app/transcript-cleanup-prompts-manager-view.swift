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
struct TranscriptCleanupPromptsManagerView: View {
    let appState: AppState
    let controller: TranscriberController
    let onClose: () -> Void
    @Environment(\.zoomPresentingContentSize) private var presentingContentSize

    @State private var isCreatingPrompt = false
    @State private var editingPromptID: String?
    @State private var draftPromptName = ""
    @State private var draftPrompt = ""
    @State private var nameValidationMessage: String?
    @State private var showPromptValidationError = false
    @State private var promptToDelete: CustomTranscriptCleanupPrompt?
    @FocusState private var nameFocused: Bool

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
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing20) {
            header

            ScrollView {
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

                    if isCreatingPrompt || editingPromptID != nil {
                        promptEditor
                    }
                }
                .padding(.bottom, TranscriberTheme.spacing4)
            }
        }
        .padding(TranscriberTheme.spacing24)
        .frame(minWidth: sheetMinimum.width, minHeight: sheetMinimum.height)
        .background(TranscriberTheme.backgroundBase)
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
                Text(TranscriptCleanupPromptsManagerLogic.title)
                    .font(TranscriberTheme.title2())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                Text(TranscriptCleanupPromptsManagerLogic.detail)
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }

            Spacer()

            HStack(spacing: TranscriberTheme.spacing8) {
                if isCreatingPrompt || editingPromptID != nil {
                    actionButton("Cancel", systemImage: "xmark") {
                        resetPromptEditor()
                    }
                } else {
                    actionButton("New preset", systemImage: "plus", kind: .primary) {
                        beginCreatingPrompt()
                    }
                }

                actionButton("Done", systemImage: "checkmark") {
                    onClose()
                }
                .disabled(isEditingPromptInProgress)
                .help(isEditingPromptInProgress ? "Finish or cancel prompt editing before closing." : "Close prompt manager")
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
            Text(prompt)
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: TranscriberTheme.metrics.readingWidth, alignment: .leading)
                .textSelection(.enabled)
        }
        .padding(TranscriberTheme.spacing12)
        .background(TranscriberTheme.backgroundRaised)
        .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
        .overlay(
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                .strokeBorder(isActive ? TranscriberTheme.accent.opacity(TranscriberTheme.opacityMedium) : TranscriberTheme.surfaceBorder, lineWidth: 1)
        )
    }

    private var promptEditor: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            Text(isCreatingPrompt ? "New preset" : "Edit preset")
                .font(TranscriberTheme.captionMedium())
                .foregroundStyle(TranscriberTheme.textPrimary)

            VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
                Text("Name")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                TextField("", text: $draftPromptName)
                    .textFieldStyle(.plain)
                    .focused($nameFocused)
                    .transcriberField("Context-aware cleanup", value: draftPromptName, isFocused: nameFocused,
                                  isInvalid: nameValidationMessage != nil, accessibilityLabel: "Prompt name")
                    .onChange(of: draftPromptName) { _, newValue in
                        if !newValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            nameValidationMessage = nil
                        }
                    }
                if let nameValidationMessage {
                    Text(nameValidationMessage)
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.destructiveText)
                }
            }

            VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
                Text("Prompt")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                TextEditor(text: $draftPrompt)
                    .font(TranscriberTheme.font(size: TranscriptCleanupPromptsMetrics.promptEditorFontSize, design: .monospaced))
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: rem(180))
                    .padding(TranscriberTheme.spacing8)
                    .background(TranscriberTheme.backgroundBase)
                    .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
                    .overlay(
                        RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                            .strokeBorder(
                                showPromptValidationError ? TranscriberTheme.recording.opacity(TranscriberTheme.opacityHeavy) : TranscriberTheme.surfaceBorder,
                                lineWidth: 1
                            )
                    )
                    .onChange(of: draftPrompt) { _, newValue in
                        if !newValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            showPromptValidationError = false
                        }
                    }
                if showPromptValidationError {
                    Text("Enter cleanup instructions for this preset.")
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.destructiveText)
                }
            }

            HStack {
                Spacer()
                actionButton(
                    isCreatingPrompt ? "Create preset" : "Save changes",
                    systemImage: isCreatingPrompt ? "plus.circle" : "checkmark.circle"
                ) {
                    savePromptEditor()
                }
            }
        }
        .padding(TranscriberTheme.spacing12)
        .background(TranscriberTheme.surfacePrimary.opacity(TranscriberTheme.opacityMedium))
        .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
        .overlay(
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1)
        )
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
            nameValidationMessage = "Enter a preset name."
        } else if presetNameExists(trimmedName, excludingID: editingPromptID) {
            nameValidationMessage = "Use a unique preset name."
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
                    .font(TranscriberTheme.captionSemibold())
            }
            .padding(.horizontal, TranscriberTheme.spacing12)
            .frame(height: rem(28))
        }
        .buttonStyle(.transcriber(style))
    }
}

// MARK: - 4. TRANSCRIPT CLEANUP PROMPTS MANAGER METRICS
/// The prompt editor's monospaced size and badge spacing, in unzoomed points for the theme to scale.
private enum TranscriptCleanupPromptsMetrics {
    static let promptEditorFontSize: CGFloat = 12

    static var activeBadgeVerticalInset: CGFloat { rem(2) }
}
