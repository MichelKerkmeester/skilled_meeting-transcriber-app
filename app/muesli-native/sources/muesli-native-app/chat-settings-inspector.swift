// ───────────────────────────────────────────────────────────────
// MODULE: Chat Settings Inspector
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: MIT
// The settings of one chat, in a side panel at the trailing edge: the model and its thinking
// level, creativity, standing instructions, the meeting context and the library tool, with
// Reset and Save as chat default. Every change is live for this chat only. The panel follows
// Untitled UI's slideout menu (a header with a title and a close button, a body and a footer
// of actions) and Base UI's Dialog part names, as a non-modal panel: it docks beside the
// conversation in a wide chat window and overlays it in the floating panel or a narrow one.
// MARK: - 1. IMPORTS
import SwiftUI
import MuesliCore

// MARK: - 2. INSPECTOR
struct ChatSettingsInspector: View {
    /// The chat's own settings, nil when it follows the chat default in every field.
    let settings: MeetingChatSettings?
    /// The settings in force: the chat's over the chat default over the summary settings.
    let requestConfig: AppConfig
    let modelText: String
    let modelGlyph: String
    let pickerSections: [MuesliActionSection]
    /// Unique per surface, so the panel and the window each anchor their own picker.
    let surfaceID: String
    let scopeLabel: String
    let docks: Bool
    let onChange: (MeetingChatSettings?) -> Void
    let onSaveDefault: () -> Void
    let onChooseScope: () -> Void
    let onPickerOpenChange: (Bool) -> Void
    let onClose: () -> Void

    @State private var instructions = ""
    @State private var loadedInstructions: String?
    @FocusState private var instructionsFocused: Bool

    private var provider: MeetingSummaryBackendOption {
        MeetingSummaryBackendOption.resolved(requestConfig.meetingSummaryBackend)
    }
    private var model: String { MeetingTextGenerationClient.model(requestConfig) }
    private var efforts: [ReasoningEffort] { ReasoningEffortPolicy.selectableEfforts(for: model) }
    private var effort: ReasoningEffort? {
        ReasoningEffortPolicy.resolvedEffort(for: model, preferred: requestConfig.meetingSummaryReasoningEffort)
    }

    var body: some View {
        let metrics = ChatPopoverMetrics.live
        VStack(spacing: 0) {
            header(metrics)
            Rectangle().fill(MuesliTheme.surfaceBorder).frame(height: MuesliTheme.hairline).accessibilityHidden(true)
            ScrollView {
                VStack(alignment: .leading, spacing: MuesliTheme.spacing20) {
                    modelBlock
                    if !efforts.isEmpty { thinkingBlock }
                    creativityBlock
                    instructionsBlock
                    contextBlock
                    toolsBlock
                }
                .padding(MuesliTheme.spacing16)
            }
            Rectangle().fill(MuesliTheme.surfaceBorder).frame(height: MuesliTheme.hairline).accessibilityHidden(true)
            footer
        }
        .frame(width: metrics.inspectorWidth)
        .frame(maxHeight: .infinity)
        .background(docks ? MuesliTheme.backgroundBase : MuesliTheme.backgroundRaised)
        .overlay(alignment: .leading) {
            Rectangle().fill(MuesliTheme.surfaceBorder).frame(width: MuesliTheme.hairline).accessibilityHidden(true)
        }
        .shadow(color: .black.opacity(docks ? 0 : 0.45), radius: rem(18), x: rem(-4))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(ChatPopoverCopy.inspectorTitle)
        .accessibilityIdentifier(ChatPopoverIdentifiers.inspector)
        .onAppear { loadInstructions() }
        .onChange(of: settings?.instructions) { _, _ in if !instructionsFocused { loadInstructions() } }
        // Typing is saved a moment after it pauses, so every keystroke does not write the chat.
        .task(id: instructions) {
            guard loadedInstructions != nil, instructions != (settings?.instructions ?? "") else { return }
            try? await Task.sleep(for: .milliseconds(450))
            guard !Task.isCancelled else { return }
            commitInstructions()
        }
    }

    // MARK: - 3. PARTS
    private func header(_ metrics: ChatPopoverMetrics) -> some View {
        HStack(spacing: MuesliTheme.spacing8) {
            Text(ChatPopoverCopy.inspectorTitle)
                .font(MuesliTheme.font(size: metrics.titleLineSize, weight: .semibold))
                .foregroundStyle(MuesliTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            ChatHeaderIconButton(help: ChatPopoverCopy.inspectorCloseLabel + " (esc)",
                                 accessibilityLabel: ChatPopoverCopy.inspectorCloseLabel, action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: MuesliTheme.iconSmall, weight: .semibold))
            }
        }
        .padding(.leading, MuesliTheme.spacing16)
        .padding(.trailing, metrics.headerHorizontalPadding)
        .frame(height: metrics.headerHeight)
    }

    private var modelBlock: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
            MuesliFormSectionHeader("Model", help: ChatPopoverCopy.inspectorSummaryNote)
            MuesliMenuTrigger(itemID: "chat.inspector.model." + surfaceID, title: "Model for this chat, " + modelText,
                              sections: pickerSections, keepsSectionTitles: true,
                              placeholder: ChatModelPickerSections.placeholder, footer: ChatModelPickerSections.footer,
                              width: MuesliListMetrics.pickerPanelWidth, onOpen: { onPickerOpenChange(true) }, onClose: { onPickerOpenChange(false) }) {
                fieldRow(glyph: modelGlyph, text: modelText)
            }
        }
    }

    private var thinkingBlock: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
            MuesliFormSectionHeader("Thinking", help: "How long the model reasons before it answers.")
            MuesliMenuTrigger(itemID: "chat.inspector.thinking." + surfaceID, title: "Thinking level, " + (effort?.label ?? "Default"),
                              sections: [MuesliActionSection(id: "thinking", actions: efforts.map { level in
                                  MuesliAction(id: level.rawValue, title: level.label,
                                               symbol: level == effort ? "checkmark" : "brain", isChosen: level == effort) {
                                      update { $0.reasoningEffort = level.rawValue }
                                  }
                              })],
                              onOpen: { onPickerOpenChange(true) }, onClose: { onPickerOpenChange(false) }) {
                fieldRow(glyph: "brain", text: effort?.label ?? "Default")
            }
        }
    }

    private var creativityBlock: some View {
        MuesliSteppedSlider(
            label: "Creativity",
            steps: ChatCreativity.allCases.map { .init(value: $0, title: $0.label) },
            selection: Binding(
                get: { requestConfig.chatCreativity },
                set: { value in update { $0.creativity = value?.rawValue } }
            ),
            unsetTitle: ChatModelPickerSections.providerDefaultTitle,
            disabledReason: ChatCreativityPolicy.unsupportedReason(provider: provider, model: model)
        )
    }

    private var instructionsBlock: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
            MuesliFormSectionHeader("Instructions", tag: "Optional",
                                    help: "Tone, length or format for every answer in this chat. The app's source rules still come first.")
            TextEditor(text: $instructions)
                .font(MuesliTheme.callout())
                .scrollContentBackground(.hidden)
                .focused($instructionsFocused)
                .padding(MuesliTheme.spacing6)
                .frame(height: rem(96))
                .background(MuesliTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
                .overlay {
                    RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                        .strokeBorder(instructionsFocused ? MuesliTheme.borderStrong : MuesliTheme.surfaceBorder,
                                      lineWidth: MuesliTheme.hairline)
                        .allowsHitTesting(false)
                }
                .accessibilityLabel("Instructions for this chat")
                .onChange(of: instructionsFocused) { _, focused in if !focused { commitInstructions() } }
        }
    }

    private var contextBlock: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
            MuesliFormSectionHeader("Meeting context", help: "Which meetings this chat answers from.")
            Button(action: onChooseScope) { fieldRow(glyph: "calendar", text: scopeLabel) }
                .buttonStyle(.plain)
                .accessibilityLabel("Meeting context, " + scopeLabel)
                .accessibilityHint("Opens the meeting chooser")
        }
    }

    private var toolsBlock: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
            MuesliFormSectionHeader("Tools")
            HStack(alignment: .firstTextBaseline, spacing: MuesliTheme.spacing8) {
                VStack(alignment: .leading, spacing: MuesliTheme.spacing4) {
                    Text("Search saved meetings")
                        .font(MuesliTheme.callout())
                        .foregroundStyle(MuesliTheme.textPrimary)
                    Text("Lets a new chat look up meetings beyond the ones attached.")
                        .font(MuesliTheme.caption())
                        .foregroundStyle(MuesliTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: MuesliTheme.spacing8)
                Toggle("Search saved meetings", isOn: Binding(
                    get: { requestConfig.chatSearchesLibrary },
                    set: { on in update { $0.searchesLibrary = on } }
                ))
                .toggleStyle(.muesliSwitch)
                .controlSize(.mini)
            }
            Text("Attached files are read when you add them.")
                .font(MuesliTheme.caption())
                .foregroundStyle(MuesliTheme.textSecondary)
            MuesliCallout(Text(ChatPopoverCopy.inspectorNoWebSearch))
        }
    }

    private var footer: some View {
        HStack(spacing: MuesliTheme.spacing8) {
            Button(ChatPopoverCopy.resetLabel) {
                instructions = ""
                loadedInstructions = ""
                onChange(nil)
            }
            .buttonStyle(.muesli(.quiet))
            .disabled(settings == nil)
            .help("Follow the chat default again")
            Spacer(minLength: 0)
            Button(ChatPopoverCopy.saveDefaultLabel, action: onSaveDefault)
                .buttonStyle(.muesli(.secondary))
                .help("New chats start with these settings")
        }
        .padding(.horizontal, MuesliTheme.spacing16)
        .frame(height: ChatPopoverMetrics.live.headerHeight)
    }

    /// A field-like row: the select trigger's well with a glyph, the value and a chevron.
    private func fieldRow(glyph: String, text: String) -> some View {
        HStack(spacing: MuesliTheme.spacing8) {
            Image(systemName: glyph)
                .font(.system(size: MuesliTheme.iconSmall, weight: .medium))
                .foregroundStyle(MuesliTheme.textSecondary)
                .accessibilityHidden(true)
            Text(text)
                .font(MuesliTheme.callout())
                .foregroundStyle(MuesliTheme.textPrimary)
                .lineLimit(1)
                .truncationMode(.tail)
            Spacer(minLength: MuesliTheme.spacing4)
            Image(systemName: "chevron.down")
                .font(.system(size: rem(9), weight: .semibold))
                .foregroundStyle(MuesliTheme.textTertiary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, MuesliTheme.spacing8)
        .frame(height: MuesliTheme.controlHeight)
        .frame(maxWidth: .infinity)
        .background(MuesliTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
        .overlay {
            RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: MuesliTheme.hairline)
                .allowsHitTesting(false)
        }
        .contentShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
    }

    // MARK: - 4. CHANGES
    private func update(_ change: (inout MeetingChatSettings) -> Void) {
        var next = settings ?? MeetingChatSettings()
        change(&next)
        onChange(next)
    }

    private func loadInstructions() {
        instructions = settings?.instructions ?? ""
        loadedInstructions = instructions
    }

    private func commitInstructions() {
        let trimmed = instructions.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed != (settings?.instructions ?? "") else { return }
        loadedInstructions = instructions
        update { $0.instructions = trimmed.isEmpty ? nil : trimmed }
    }
}
