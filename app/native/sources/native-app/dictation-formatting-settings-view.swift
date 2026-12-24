// ───────────────────────────────────────────────────────────────
// MODULE: Dictation Formatting Settings View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import SwiftUI
import TranscriberCore

// MARK: - 2. FORMATTING SETTINGS VIEW
struct DictationFormattingSettingsView: View {
    let appState: AppState
    let controller: TranscriberController
    @State private var usage: [InsightsUsage] = []
    @State private var loadFailed = false
    @State private var expandedAppIDs: Set<String> = []
    @State private var templateToSave: DictationAppFormattingRule?
    private let suggestionPreferences = DictationFormattingSuggestionPreferences.shared

    private var visibleRules: [DictationAppFormattingRule] {
        appState.config.dictationAppFormattingRules.filter {
            $0.formatting != .unchanged || expandedAppIDs.contains($0.bundleID)
        }
    }

    private var suggestions: [DictationFormattingSuggestion] {
        Array(DictationFormattingSuggestion.ranked(usage: usage,
            excluding: visibleRules, dismissed: suggestionPreferences.dismissed).prefix(5))
    }

    /// The rows of the App formatting card. The card around them is the Settings group's own, and
    /// the explanation that belongs under the card is `DictationFormattingFootnote`.
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SettingsCardBlock(inset: SettingsFormMetrics.cardBlockCompactInset) {
                SettingsNote("Set a writing style for each app.")
            }

            ForEach(visibleRules) { rule in
                if rule.id != visibleRules.first?.id { SettingsDivider() }
                appRow(rule)
            }

            if !suggestions.isEmpty {
                if !visibleRules.isEmpty { SettingsDivider() }
                SettingsCardBlock(inset: SettingsFormMetrics.cardBlockCompactInset) {
                    Text("Most-used apps")
                        .font(TranscriberTheme.captionSemibold())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                    SettingsNote("Based on your last 30 days of dictation.")
                }
                ForEach(suggestions) { suggestion in
                    if suggestion.id != suggestions.first?.id { SettingsDivider() }
                    suggestionRow(suggestion)
                }
            }

            if !visibleRules.isEmpty || !suggestions.isEmpty { SettingsDivider() }
            SettingsRow(label: "", description: emptyMessage, controlWidth: nil) {
                formButton("Add app…") {
                    NewFeatureDiscovery.shared.markUsed(.appFormatting)
                    controller.chooseDictationFormattingApp(onChoose: beginEditing)
                }
            }

            if !appState.config.dictationFormattingTemplates.isEmpty {
                SettingsDivider()
                templatesRow
            }
        }
        .task {
            do { usage = try await controller.insightsSnapshot(range: .thirtyDays).appUsage }
            catch { loadFailed = true }
        }
        .sheet(item: $templateToSave) { rule in
            DictationFormattingTemplateSheet(controller: controller, rule: rule)
        }
        .onChange(of: appState.config.dictationAppFormattingRules.map(\.bundleID)) { oldIDs, newIDs in
            let currentIDs = Set(newIDs)
            expandedAppIDs.formIntersection(currentIDs)
            expandedAppIDs.formUnion(currentIDs.subtracting(oldIDs))
        }
    }

    /// Said beside Add app while there is no app and no suggestion to show.
    private var emptyMessage: String? {
        guard suggestions.isEmpty, visibleRules.isEmpty else { return nil }
        return loadFailed ? "App usage couldn't be loaded. You can still choose any installed app."
            : "Choose an app to customize its formatting."
    }

    private func appRow(_ rule: DictationAppFormattingRule) -> some View {
        DisclosureGroup(isExpanded: expansion(for: rule.bundleID)) {
            VStack(alignment: .leading, spacing: 0) {
                control("Template", id: "dictation_format_preset_" + rule.bundleID,
                    description: templateDescription(rule.formatting))
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
                    Text("Preview").font(TranscriberTheme.metadata()).foregroundStyle(TranscriberTheme.textSecondary)
                    Text(rule.formatting.apply(to: DictationFormattingTemplate.previewText))
                        .font(TranscriberTheme.callout())
                        .textSelection(.enabled)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(TranscriberTheme.spacing12)
                .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))

                DisclosureGroup {
                    VStack(alignment: .leading, spacing: 0) {
                        control("Capitalization", id: "dictation_format_case_" + rule.bundleID,
                            description: "Lowercase includes names, acronyms and links.")
                        SettingsDivider()
                        control("Final period", id: "dictation_format_period_" + rule.bundleID,
                            description: "Removing the final period keeps other punctuation.")
                        formButton("Save as template…") { templateToSave = rule }
                            .disabled(rule.formatting == .unchanged)
                            .padding(.bottom, TranscriberTheme.spacing12)
                    }
                } label: {
                    disclosureLabel("Customize style")
                }
                .disclosureGroupStyle(TranscriberDisclosureStyle(metric: { rem($0) }))

                formButton("Remove app", kind: .destructive) {
                    controller.removeDictationFormattingApp(bundleID: rule.bundleID)
                }
                .accessibilityLabel("Remove formatting for " + rule.appName)
                .padding(.bottom, TranscriberTheme.spacing12)
            }
        } label: {
            HStack(spacing: TranscriberTheme.spacing12) {
                TargetApplicationIconView(appName: rule.appName, bundleIdentifier: rule.bundleID, size: TranscriberTheme.glyphDisplay)
                    .accessibilityHidden(true)
                Text(rule.appName)
                    .font(TranscriberTheme.body())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                Spacer()
                Text(DictationFormattingTemplate.selected(for: rule,
                    saved: appState.config.dictationFormattingTemplates)?.name ?? "Custom")
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
            .frame(minHeight: rem(SettingsFormMetrics.rowHeight) - TranscriberTheme.hairline)
        }
        .disclosureGroupStyle(TranscriberDisclosureStyle(metric: { rem($0) }))
    }

    private func suggestionRow(_ suggestion: DictationFormattingSuggestion) -> some View {
        HStack(spacing: TranscriberTheme.spacing12) {
            TargetApplicationIconView(appName: suggestion.appName, bundleIdentifier: suggestion.bundleID, size: TranscriberTheme.glyphDisplay)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: rem(SettingsFormMetrics.descriptionSpacing)) {
                Text(suggestion.appName)
                    .font(TranscriberTheme.body())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                SettingsNote("\(suggestion.sessions) dictations" + (suggestion.suggestsLowercaseChat
                    ? " · Try lowercase chat" : ""))
            }
            formButton("Customize") {
                beginEditing(bundleID: suggestion.bundleID, name: suggestion.appName)
            }
            .accessibilityLabel("Customize dictation in " + suggestion.appName)
            Button {
                suggestionPreferences.dismiss(suggestion.bundleID)
                NewFeatureDiscovery.shared.markUsed(.appFormatting)
            } label: {
                TranscriberIcon(.x, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
            .buttonStyle(.transcriberIcon(size: .regular))
            .help("Dismiss suggestion")
            .accessibilityLabel("Dismiss suggestion for " + suggestion.appName)
        }
        .padding(.vertical, TranscriberTheme.spacing12)
    }

    private var templatesRow: some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: 0) {
                SettingsNote("Removing a template keeps the formatting already applied to apps.")
                    .padding(.bottom, TranscriberTheme.spacing8)
                ForEach(appState.config.dictationFormattingTemplates) { template in
                    SettingsDivider()
                    SettingsRow(label: template.name,
                        description: template.formatting.apply(to: DictationFormattingTemplate.previewText),
                        controlWidth: nil) {
                        formButton("Remove", kind: .destructive) {
                            controller.removeDictationFormattingTemplate(id: template.id)
                        }
                        .accessibilityLabel("Remove template " + template.name)
                    }
                }
            }
        } label: {
            disclosureLabel("My templates (\(appState.config.dictationFormattingTemplates.count))")
        }
        .disclosureGroupStyle(TranscriberDisclosureStyle(metric: { rem($0) }))
    }

    /// A folded row of the card: as high as a setting row, with its caret on the card's right edge.
    private func disclosureLabel(_ title: String) -> some View {
        HStack {
            Text(title)
                .font(TranscriberTheme.body())
                .foregroundStyle(TranscriberTheme.textPrimary)
            Spacer()
        }
        .frame(minHeight: rem(SettingsFormMetrics.rowHeight) - TranscriberTheme.hairline)
    }

    private func formButton(_ title: String, kind: TranscriberButtonStyle.Kind = .secondary,
                            action: @escaping () -> Void) -> some View {
        Button(role: kind == .destructive ? .destructive : nil, action: action) { TranscriberButtonLabel(title) }
            .buttonStyle(.transcriber(kind, size: .regular))
            .fixedSize()
    }

    private func beginEditing(bundleID: String, name: String) {
        NewFeatureDiscovery.shared.markUsed(.appFormatting)
        controller.addDictationFormattingApp(bundleID: bundleID, name: name)
        expandedAppIDs.insert(bundleID)
    }

    private func expansion(for bundleID: String) -> Binding<Bool> {
        Binding(
            get: { expandedAppIDs.contains(bundleID) },
            set: { isExpanded in
                NewFeatureDiscovery.shared.markUsed(.appFormatting)
                if isExpanded { expandedAppIDs.insert(bundleID) }
                else {
                    expandedAppIDs.remove(bundleID)
                    if appState.config.dictationAppFormattingRules.first(where: { $0.bundleID == bundleID })?.formatting == .unchanged {
                        controller.removeDictationFormattingApp(bundleID: bundleID)
                    }
                }
            }
        )
    }

    private func templateDescription(_ formatting: DictationAppFormatting) -> String {
        switch formatting.preset {
        case "unchanged": "Keep the original formatting. Apps using Original do not need a saved rule."
        case "lowercase_chat": "Lowercase messages with no final period. Keeps questions, exclamations and ellipses."
        case "no_final_period": "Keep capitalization and drop the final period for a lighter chat style."
        default: "Use lowercase while keeping punctuation."
        }
    }

    private func control(_ label: String, id: String, description: String? = nil) -> some View {
        SettingsRow(label: label, description: description) {
            TranscriberSettingControl(controller: controller, id: id)
        }
    }
}

// MARK: - 3. FOOTNOTE
/// What formatting does and does not change, set under the App formatting card.
struct DictationFormattingFootnote: View {
    let rules: [DictationAppFormattingRule]

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
            SettingsNote("Formatting changes capitalization and punctuation, not wording or tone. Browser rules apply to every website.")
            if !DictationAppFormattingRule.activeRules(rules).isEmpty {
                SettingsNote("Starting dictation in a formatted app delays insertion until you stop, using the receiving app’s rule. Sessions started elsewhere stay live and keep their original formatting, even if you switch apps.")
            }
        }
        .padding(.top, rem(SettingsFormMetrics.cardHeadingBottomSpacing))
        .padding(.horizontal, rem(SettingsFormMetrics.cardHeadingInset))
    }
}

// MARK: - 4. TEMPLATE SHEET
struct DictationFormattingTemplateSheet: View {
    let controller: TranscriberController
    let rule: DictationAppFormattingRule
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var errorMessage: String?
    @FocusState private var nameFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
            Text("Save a writing template").font(TranscriberTheme.font(.title2))
            Text("Reuse this style in other apps. Each app keeps its own copy of the formatting.")
                .font(TranscriberTheme.font(.callout)).foregroundStyle(TranscriberTheme.textSecondary)
            TextField("", text: $name)
                .textFieldStyle(.plain)
                .focused($nameFocused)
                .transcriberField("Template name", value: name, isFocused: nameFocused)
            Text(rule.formatting.apply(to: DictationFormattingTemplate.previewText))
                .font(TranscriberTheme.font(.callout))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(TranscriberTheme.spacing12)
                .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
            if let errorMessage {
                SettingsNote(errorMessage, tone: .error)
            }
            HStack {
                Spacer()
                Button { dismiss() } label: { TranscriberButtonLabel("Cancel") }
                    .buttonStyle(.transcriber(.quiet, size: .regular))
                    .keyboardShortcut(.cancelAction)
                Button {
                    do {
                        try controller.saveDictationFormattingTemplate(name: name, from: rule)
                        dismiss()
                    } catch { errorMessage = error.localizedDescription }
                } label: { TranscriberButtonLabel("Save template") }
                .buttonStyle(.transcriber(.primary, size: .regular))
                .keyboardShortcut(.defaultAction)
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(TranscriberTheme.spacing24)
        .frame(width: DictationFormattingMetrics.templateSheetWidth)
        .background(TranscriberTheme.backgroundBase)
    }
}

/// Lengths of the formatting sheets, scaled by the zoom where they are read.
private enum DictationFormattingMetrics {
    static var templateSheetWidth: CGFloat { rem(440) }
}

// MARK: - 5. SETUP CARD
/// A skippable, one-time invitation for both existing and newly onboarded users.
/// Configuration remains available in Dictation settings after dismissal.
struct DictationFormattingSetupCard: View {
    let appState: AppState
    let controller: TranscriberController

    var body: some View {
        if !appState.config.dictationFormattingSetupDismissed,
           appState.config.dictationAppFormattingRules.isEmpty,
           appState.config.resolvedOnboardingUseCase.includesDictation {
            TranscriberCard(style: .raised, inset: TranscriberTheme.spacing16, fill: TranscriberTheme.surfacePrimary) {
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                    Text("Your words, formatted for each app").font(TranscriberTheme.font(.headline))
                    Text("Prefer lowercase messages or fewer final periods? Set up formatting for your most-used apps.")
                        .font(TranscriberTheme.font(.callout)).foregroundStyle(TranscriberTheme.textSecondary)
                    HStack {
                        Button { controller.openDictationFormattingSettings() } label: {
                            TranscriberButtonLabel("Set up app formatting")
                        }
                        .buttonStyle(.transcriber(.primary, size: .regular))
                        Button { controller.dismissDictationFormattingSetup() } label: { TranscriberButtonLabel("Skip") }
                            .buttonStyle(.transcriber(.quiet, size: .regular))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, TranscriberTheme.pageInset)
            .padding(.bottom, TranscriberTheme.spacing12)
        }
    }
}
