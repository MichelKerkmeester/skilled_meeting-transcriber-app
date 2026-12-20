// ───────────────────────────────────────────────────────────────
// MODULE: Chat Settings Inspector
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The settings of one chat, in a side panel at the trailing edge: the meeting context and the
// library search permission right under it, the model and its thinking level, creativity,
// standing instructions and the privacy notice, with Reset and Use for new chats. Every change
// is live for this chat only. The panel follows Untitled UI's slideout menu (a header with a
// title, a scope badge and a close button, a body and a footer of actions) and Base UI's Dialog
// part names, as a non-modal panel: it docks beside the conversation in a wide chat window and
// overlays it in the floating panel or a narrow one.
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
    let pickerContext: ChatModelPickerContext
    /// Unique per surface, so the panel and the window each anchor their own picker.
    let surfaceID: String
    let scopeLabel: String
    let docks: Bool
    let onChange: (MeetingChatSettings?) -> Void
    let onSaveDefault: (MeetingChatSettings?) -> Void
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
    private var pickerHeader: AnyView {
        let name = ChatModelPickerSections.currentName(pickerContext) ?? modelText
        return AnyView(MuesliModelPickerHeader(label: ChatModelPickerSections.currentLabel, name: name))
    }
    private var selectedPickerID: String? { ChatModelPickerSections.rowID(modelKey: pickerContext.currentKey) }

    var body: some View {
        MuesliSidePanel(title: ChatPopoverCopy.inspectorTitle,
                        closeLabel: ChatPopoverCopy.inspectorCloseLabel,
                        badge: ChatPopoverCopy.inspectorThisChatBadge,
                        keyCap: "Esc",
                        docks: docks,
                        onClose: onClose) {
            contextBlock
            searchBlock
            Rectangle().fill(MuesliTheme.listBorder).frame(height: MuesliTheme.hairline).accessibilityHidden(true)
            modelBlock
            if !efforts.isEmpty { thinkingBlock }
            creativityBlock
            instructionsBlock
            privacyBlock
        } footer: {
            footer
        }
        .accessibilityIdentifier(ChatPopoverIdentifiers.inspector)
        .onAppear { loadInstructions() }
        .onDisappear { commitInstructions() }
        .onChange(of: requestConfig.chatInstructions) { _, _ in if !instructionsFocused { loadInstructions() } }
        // Typing is saved a moment after it pauses, so every keystroke does not write the chat.
        .task(id: instructions) {
            guard loadedInstructions != nil, instructions != loadedInstructions else { return }
            try? await Task.sleep(for: .milliseconds(450))
            guard !Task.isCancelled else { return }
            commitInstructions()
        }
    }

    // MARK: - 3. PARTS
    private var contextBlock: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
            MuesliFormSectionHeader("Meeting context")
            Button(action: onChooseScope) { MuesliMenuFieldLabel(glyph: "calendar", text: scopeLabel) }
                .buttonStyle(.plain)
                .accessibilityIdentifier(ChatPopoverIdentifiers.scope)
                .accessibilityLabel("Meeting context, " + scopeLabel)
                .accessibilityHint("Opens the meeting chooser")
        }
    }

    private var searchBlock: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing6) {
            HStack(alignment: .center, spacing: MuesliTheme.spacing8) {
                Text(ChatPopoverCopy.searchSavedMeetings)
                    .font(MuesliTheme.headline())
                    .foregroundStyle(MuesliTheme.textPrimary)
                Spacer(minLength: MuesliTheme.spacing8)
                Toggle("", isOn: Binding(
                    get: { requestConfig.chatSearchesLibrary },
                    set: { on in update { $0.searchesLibrary = on } }
                ))
                .labelsHidden()
                .toggleStyle(.muesliSwitch)
                .controlSize(.mini)
                .accessibilityLabel(ChatPopoverCopy.searchSavedMeetings)
            }
            Text(ChatPopoverCopy.searchSavedMeetingsHelp)
                .font(MuesliTheme.caption())
                .foregroundStyle(MuesliTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var modelBlock: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
            MuesliFormSectionHeader("Model")
            MuesliMenuTrigger(itemID: "chat.inspector.model." + surfaceID, title: "Model for this chat, " + modelText,
                              sections: pickerSections, keepsSectionTitles: true,
                              placeholder: ChatModelPickerSections.placeholder, footer: ChatModelPickerSections.footer,
                              width: MuesliListMetrics.pickerPanelWidth, notice: nil, selectedID: selectedPickerID,
                              header: pickerHeader,
                              onOpen: { onPickerOpenChange(true) }, onClose: { onPickerOpenChange(false) }) {
                MuesliMenuFieldLabel(glyph: modelGlyph, text: modelText)
            }
            Text(ChatPopoverCopy.inspectorSummaryNote)
                .font(MuesliTheme.caption())
                .foregroundStyle(MuesliTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel(ChatPopoverCopy.inspectorSummaryNote)
        }
    }

    private var thinkingBlock: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
            MuesliFormSectionHeader("Thinking", help: "How long the model reasons before it answers.")
            MuesliMenuTrigger(itemID: "chat.inspector.thinking." + surfaceID, title: "Thinking level, " + (effort?.label ?? "Default"),
                              sections: [MuesliActionSection(id: "thinking", actions: efforts.map { level in
                                  MuesliAction(id: level.rawValue, title: level.label,
                                               symbol: "brain", isChosen: level == effort) {
                                      update { $0.reasoningEffort = level.rawValue }
                                  }
                              })],
                              onOpen: { onPickerOpenChange(true) }, onClose: { onPickerOpenChange(false) }) {
                MuesliMenuFieldLabel(glyph: "brain", text: effort?.label ?? "Default")
            }
        }
    }

    private var creativityBlock: some View {
        let providerDefault = ChatModelPickerSections.providerDefaultTitle
        let customTitle = "Custom"
        let mode = Binding<String>(
            get: { requestConfig.chatCreativity == nil ? providerDefault : customTitle },
            set: { next in
                if next == customTitle {
                    if requestConfig.chatCreativity == nil { update { $0.creativity = ChatCreativity.medium.rawValue } }
                } else {
                    update { $0.creativity = ChatRequestOverlay.providerCreativity }
                }
            }
        )
        return VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
            MuesliFormSectionHeader("Creativity")
            MuesliSegmentedControl(
                options: [providerDefault, customTitle],
                selection: mode,
                accessibilityLabel: "Creativity",
                selectedKind: .primary,
                title: { $0 },
                unset: { $0 == providerDefault }
            )
            .disabled(ChatCreativityPolicy.unsupportedReason(provider: provider, model: model) != nil)
            // Provider default is a real unset value, so the slider appears only once Custom is chosen.
            if requestConfig.chatCreativity != nil {
                MuesliSteppedSlider(
                    label: "Custom creativity",
                    steps: ChatCreativity.allCases.map { .init(value: $0, title: $0.label) },
                    selection: Binding(
                        get: { requestConfig.chatCreativity },
                        set: { value in update { $0.creativity = value?.rawValue } }
                    ),
                    unsetTitle: providerDefault,
                    disabledReason: ChatCreativityPolicy.unsupportedReason(provider: provider, model: model)
                )
            }
            if let reason = ChatCreativityPolicy.unsupportedReason(provider: provider, model: model) {
                Text(reason)
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var instructionsBlock: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
            MuesliFormSectionHeader("Instructions", tag: "Optional", help: ChatPopoverCopy.inspectorInstructionsHelp)
            ZStack(alignment: .topLeading) {
                if instructions.isEmpty {
                    Text(ChatPopoverCopy.inspectorInstructionsPlaceholder)
                        .font(MuesliTheme.callout())
                        .foregroundStyle(MuesliTheme.textPlaceholder)
                        .padding(MuesliTheme.spacing6)
                        .padding(.leading, MuesliTheme.spacing4)
                        .padding(.top, MuesliTheme.spacing2)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                TextEditor(text: $instructions)
                    .font(MuesliTheme.callout())
                    .scrollContentBackground(.hidden)
                    .focused($instructionsFocused)
                    .padding(MuesliTheme.spacing6)
                    .accessibilityLabel("Instructions for this chat")
                    .onChange(of: instructionsFocused) { _, focused in if !focused { commitInstructions() } }
            }
            .frame(height: rem(86))
            .background(MuesliTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
            .overlay {
                RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                    .strokeBorder(instructionsFocused ? MuesliTheme.borderStrong : MuesliTheme.surfaceBorder,
                                  lineWidth: MuesliTheme.hairline)
                    .allowsHitTesting(false)
            }
        }
    }

    private var privacyBlock: some View {
        MuesliCallout(Text(ChatPopoverCopy.inspectorNoWebSearch))
    }

    private var footer: some View {
        HStack(spacing: MuesliTheme.spacing8) {
            Button {
                instructions = requestConfig.chatDefault?.instructions ?? ""
                loadedInstructions = instructions
                onChange(nil)
            } label: {
                actionLabel(ChatPopoverCopy.resetLabel)
            }
            .buttonStyle(.muesli(.quiet))
            .disabled(settings == nil && instructions == loadedInstructions)
            .help("Follow the chat default again")
            Spacer(minLength: 0)
            Button {
                commitInstructions()
                onSaveDefault(settingsWithInstructions)
            } label: {
                actionLabel(ChatPopoverCopy.saveDefaultLabel)
            }
            .buttonStyle(.muesli(.secondary))
            .help("New chats start with these settings")
        }
    }

    private func actionLabel(_ title: String) -> some View {
        Text(title)
            .font(MuesliTheme.callout())
            .lineLimit(1)
            .padding(.horizontal, MuesliTheme.spacing8)
            .frame(height: MuesliTheme.controlHeight)
            .contentShape(Rectangle())
    }

    // MARK: - 4. CHANGES
    private func update(_ change: (inout MeetingChatSettings) -> Void) {
        var next = settings ?? MeetingChatSettings()
        change(&next)
        onChange(next)
    }

    private func loadInstructions() {
        instructions = requestConfig.chatInstructions
        loadedInstructions = instructions
    }

    private var settingsWithInstructions: MeetingChatSettings? {
        guard loadedInstructions != nil else { return settings }
        let trimmed = instructions.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed != requestConfig.chatInstructions else { return settings }
        var next = settings ?? MeetingChatSettings()
        // An explicit empty string suppresses inherited instructions for this chat.
        next.instructions = trimmed
        return next
    }

    private func commitInstructions() {
        guard let loadedInstructions, loadedInstructions != instructions else { return }
        self.loadedInstructions = instructions
        if settingsWithInstructions != settings { onChange(settingsWithInstructions) }
    }
}
