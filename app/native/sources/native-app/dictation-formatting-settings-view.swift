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

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
            Text("Set a writing style for each app.")
                .font(TranscriberTheme.callout())
                .foregroundStyle(TranscriberTheme.textSecondary)

            ForEach(visibleRules) { rule in
                DisclosureGroup(isExpanded: expansion(for: rule.bundleID)) {
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
                        control("Template", id: "dictation_format_preset_" + rule.bundleID)
                        Text(templateDescription(rule.formatting))
                            .font(TranscriberTheme.font(.caption)).foregroundStyle(TranscriberTheme.textSecondary)
                        VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
                            Text("Preview").font(TranscriberTheme.metadata()).foregroundStyle(TranscriberTheme.textSecondary)
                            Text(rule.formatting.apply(to: DictationFormattingTemplate.previewText))
                                .font(TranscriberTheme.callout())
                                .textSelection(.enabled)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(TranscriberTheme.spacing12)
                        .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))

                        DisclosureGroup("Customize style") {
                            VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
                                control("Capitalization", id: "dictation_format_case_" + rule.bundleID,
                                    description: "Lowercase includes names, acronyms and links.")
                                control("Final period", id: "dictation_format_period_" + rule.bundleID,
                                    description: "Removing the final period keeps other punctuation.")
                                Button("Save as Template…") { templateToSave = rule }
                                    .disabled(rule.formatting == .unchanged)
                            }
                            .padding(.top, TranscriberTheme.spacing12)
                        }

                        Button("Remove App", role: .destructive) {
                            controller.removeDictationFormattingApp(bundleID: rule.bundleID)
                        }.accessibilityLabel("Remove formatting for " + rule.appName)
                    }
                    .padding(.top, TranscriberTheme.spacing12)
                } label: {
                    HStack(spacing: TranscriberTheme.spacing12) {
                        TargetApplicationIconView(appName: rule.appName, bundleIdentifier: rule.bundleID, size: rem(28))
                            .accessibilityHidden(true)
                        Text(rule.appName).font(TranscriberTheme.body())
                        Spacer()
                        Text(DictationFormattingTemplate.selected(for: rule,
                            saved: appState.config.dictationFormattingTemplates)?.name ?? "Custom")
                            .font(TranscriberTheme.callout())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                }
                Divider()
            }

            if !suggestions.isEmpty {
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                    Text("Most-used apps")
                        .font(TranscriberTheme.callout())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                    Text("Based on your last 30 days of dictation.")
                        .font(TranscriberTheme.caption()).foregroundStyle(TranscriberTheme.textSecondary)
                }
                ForEach(suggestions) { suggestion in
                    HStack(alignment: .top) {
                        TargetApplicationIconView(appName: suggestion.appName, bundleIdentifier: suggestion.bundleID, size: rem(28))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                            Text(suggestion.appName).font(TranscriberTheme.body())
                            Text("\(suggestion.sessions) dictations" + (suggestion.suggestsLowercaseChat
                                ? " · Try lowercase chat" : ""))
                                .font(TranscriberTheme.caption()).foregroundStyle(TranscriberTheme.textSecondary)
                        }
                        Spacer()
                        Button("Customize") {
                            beginEditing(bundleID: suggestion.bundleID, name: suggestion.appName)
                        }
                        .fixedSize()
                        .accessibilityLabel("Customize dictation in " + suggestion.appName)
                        Button {
                            suggestionPreferences.dismiss(suggestion.bundleID)
                            NewFeatureDiscovery.shared.markUsed(.appFormatting)
                        } label: {
                            TranscriberIcon(.x, size: TranscriberTheme.glyphSmall)
                                .foregroundStyle(TranscriberTheme.textSecondary)
                                .frame(width: rem(24), height: rem(24))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .help("Dismiss suggestion")
                        .accessibilityLabel("Dismiss suggestion for " + suggestion.appName)
                    }
                }
            } else if visibleRules.isEmpty {
                Text(loadFailed ? "App usage couldn't be loaded. You can still choose any installed app."
                    : "Choose an app to customize its formatting.")
                    .font(TranscriberTheme.font(.callout)).foregroundStyle(TranscriberTheme.textSecondary)
            }
            Button("Add App…") {
                NewFeatureDiscovery.shared.markUsed(.appFormatting)
                controller.chooseDictationFormattingApp(onChoose: beginEditing)
            }

            if !appState.config.dictationFormattingTemplates.isEmpty {
                DisclosureGroup("My templates (\(appState.config.dictationFormattingTemplates.count))") {
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
                        Text("Removing a template keeps the formatting already applied to apps.")
                            .font(TranscriberTheme.font(.caption)).foregroundStyle(TranscriberTheme.textSecondary)
                        ForEach(appState.config.dictationFormattingTemplates) { template in
                            HStack {
                                VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                                    Text(template.name).font(TranscriberTheme.font(.body).weight(.medium))
                                    Text(template.formatting.apply(to: DictationFormattingTemplate.previewText))
                                        .font(TranscriberTheme.font(.caption)).foregroundStyle(TranscriberTheme.textSecondary)
                                }
                                Spacer()
                                Button("Remove", role: .destructive) {
                                    controller.removeDictationFormattingTemplate(id: template.id)
                                }.accessibilityLabel("Remove template " + template.name)
                            }
                        }
                    }
                    .padding(.top, TranscriberTheme.spacing12)
                }
            }

            Text("Formatting changes capitalization and punctuation, not wording or tone. Browser rules apply to every website.")
                .font(TranscriberTheme.font(.caption)).foregroundStyle(TranscriberTheme.textSecondary)
            if !DictationAppFormattingRule.activeRules(appState.config.dictationAppFormattingRules).isEmpty {
                Text("Starting dictation in a formatted app delays insertion until you stop, using the receiving app’s rule. Sessions started elsewhere stay live and keep their original formatting, even if you switch apps.")
                    .font(TranscriberTheme.font(.caption)).foregroundStyle(TranscriberTheme.textSecondary)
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

// MARK: - 3. TEMPLATE SHEET
private struct DictationFormattingTemplateSheet: View {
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
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Save Template") {
                    do {
                        try controller.saveDictationFormattingTemplate(name: name, from: rule)
                        dismiss()
                    } catch { errorMessage = error.localizedDescription }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(TranscriberTheme.spacing24)
        .frame(width: rem(440))
        .background(TranscriberTheme.backgroundBase)
    }
}

// MARK: - 4. SETUP CARD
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
                        Button("Set Up App Formatting") { controller.openDictationFormattingSettings() }
                        Button("Skip") { controller.dismissDictationFormattingSetup() }
                            .buttonStyle(.borderless)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, TranscriberTheme.pageInset)
            .padding(.bottom, TranscriberTheme.spacing12)
        }
    }
}
