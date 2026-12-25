// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Setting Control
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// What a setting definition reports when its control cannot apply: the label-column reason
/// and the inline recovery action that opens the missing permission beside it.
struct TranscriberSettingAvailability {
    let reason: String
    var recoveryTitle: String? = nil
    var recoveryHelp: String? = nil
    var recovery: (() -> Void)? = nil
    /// The short availability word a Shortcuts row reads for the same permission gate.
    var word: String? = nil
}

/// The reasons a definition reports that the availability slots treat on their own.
enum SettingAvailabilityReason {
    /// A model that only has to be downloaded. Its row offers the step once, as a button.
    static let notDownloaded = "Not downloaded"
    static let needsDownloadedModel = "Needs a downloaded model"
    static let appContextFirst = "Enable app context first."
    static let cotypistNotIncluded = "Cotypist isn't included in this build."
    /// Reasons that no grant in System Settings would lift, so no Review access stands beside them.
    static let notGrants: Set<String> = [appContextFirst, cotypistNotIncluded]
}

/// Settings UI and CUA consume the same definition; no separate voice binding.
/// A new finite setting needs only its definition and a control with that ID.
struct TranscriberSettingControl: View {
    private enum Metrics {
        /// The widest column the availability slots of a form switch wrap in.
        static let toggleSlotsWidth: CGFloat = 240
        /// The column of the chosen step's name beside a slider.
        static let stepNameWidth: CGFloat = 80
    }

    let controller: TranscriberController
    let id: String
    var allowedChoiceIDs: Set<String>? = nil
    var onShortcutCapture: ((ShortcutAssignment, String) -> Void)? = nil
    /// Whether the control draws the definition's reason and recovery action itself. A row
    /// that places those slots in its label column turns this off so the slots are never drawn twice.
    var showsUnavailableReason = true
    /// The grants to read availability from, when the host has one reading for many controls.
    /// Without it each gated definition asks macOS itself.
    var permissions: OnboardingPermissionSnapshot? = nil
    @Environment(\.transcriberSettingDefinitions) private var definitions
    @Environment(\.settingsGroupStyle) private var groupStyle
    @State private var errorMessage: String?
    @State private var isApplying = false

    var body: some View {
        // Permission grants can change availability without changing saved config.
        let _ = controller.appState.interactionPermissionSnapshot
        Group {
            if let setting = definitions.first(where: { $0.id == id }) {
                let state = filteredSnapshot(setting)
                let availability = showsUnavailableReason ? Self.availability(for: setting, state: state) : nil
                if Set(state.choices.map(\.id)) == ["on", "off"] {
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
                        HStack {
                            Spacer()
                            Toggle("", isOn: Binding(get: { state.current == "on" }, set: { apply($0 ? "on" : "off") }))
                                .toggleStyle(.transcriberSwitch)
                                .labelsHidden()
                                // The plain size, 36 by 20 in every form: the switch scales with the zoom itself.
                                .controlSize(.small)
                                .accessibilityLabel(state.label)
                                .disabled(state.unavailable[state.current == "on" ? "off" : "on"] != nil)
                                .help(state.unavailable[state.current == "on" ? "off" : "on"] ?? state.label)
                        }
                        if let availability {
                            Self.AvailabilitySlots(availability: availability)
                                .multilineTextAlignment(groupStyle.isForm ? .trailing : .leading)
                                // A switch row sizes its control to fit, so in the form the slots
                                // wrap in a column bounded above and leave the label its width.
                                .frame(maxWidth: groupStyle.isForm ? rem(Metrics.toggleSlotsWidth) : nil,
                                       alignment: groupStyle.isForm ? .trailing : .leading)
                        }
                    }
                } else if setting.presentation == .discreteSlider, !state.choices.isEmpty {
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
                        let index = state.choices.firstIndex { $0.id == state.current } ?? 0
                        HStack(spacing: TranscriberTheme.spacing12) {
                            // The app's own track: a native slider and its marks stay small when zoomed.
                            TranscriberSteppedSlider(
                                label: state.label,
                                steps: state.choices.map { .init(value: $0.id, title: $0.label) },
                                selection: Binding(get: { state.choices[index].id },
                                                   set: { if let value = $0 { apply(value) } }),
                                showsHeading: false)
                                .disabled(state.choices.count < 2)
                            Text(state.choices[index].label)
                                .font(TranscriberTheme.caption())
                                .foregroundStyle(TranscriberTheme.textSecondary)
                                .frame(width: rem(Metrics.stepNameWidth), alignment: .trailing)
                        }
                        if let availability {
                            Self.AvailabilitySlots(availability: availability)
                        }
                    }
                } else {
                    let selected = state.choices.first { $0.id == state.current }?.label ?? state.current
                    // Preserve custom or current values as a disabled first row, never as a choice.
                    let hasCurrent = state.choices.contains { $0.id == state.current }
                    let placeholder = selected.isEmpty ? "Choose an option…" : selected
                    let choices = popUpChoices(setting: setting, state: state, hasCurrent: hasCurrent, placeholder: placeholder)
                    let offset = hasCurrent ? 0 : 1
                    let selectedIndex = hasCurrent
                        ? state.choices.firstIndex(where: { $0.id == state.current })
                        : 0
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
                        TranscriberPopUpButton(
                            itemID: "setting-" + id, label: state.label, choices: choices,
                            selectedIndex: selectedIndex, isEnabled: !state.choices.isEmpty,
                            menuContract: setting.presentation == .languageMenu ? .language : .standard,
                            // The pop-up stands in one column with fields, so it wears the field
                            // edge rather than the surface edge.
                            isFormField: true,
                            onSelect: { index in
                                let choiceIndex = index - offset
                                guard state.choices.indices.contains(choiceIndex) else { return }
                                let value = state.choices[choiceIndex].id
                                if state.unavailable[value] != nil, let fix = setting.choiceHint(value)?.fix {
                                    fix()
                                } else if let target = setting.shortcutCapturePreparation(value), let onShortcutCapture {
                                    onShortcutCapture(target, value)
                                } else {
                                    apply(value)
                                }
                            })
                        if let availability {
                            Self.AvailabilitySlots(availability: availability)
                        }
                    }
                }
            } else {
                Text("Setting unavailable").foregroundStyle(TranscriberTheme.textSecondary)
            }
        }
        .disabled(isApplying)
        .alert("Setting could not be changed", isPresented: Binding(
            get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button("OK") { errorMessage = nil }
            } message: { Text(errorMessage ?? "") }
    }

    private func popUpChoices(setting: TranscriberSetting, state: TranscriberSetting.Snapshot,
                              hasCurrent: Bool, placeholder: String) -> [TranscriberAction] {
        var choices: [TranscriberAction] = []
        if !hasCurrent {
            choices.append(TranscriberAction(id: "custom-current-" + id, title: placeholder, symbol: "",
                                        isEnabled: false))
        }
        for choice in state.choices {
            let unavailable = state.unavailable[choice.id] != nil
                && !(onShortcutCapture != nil && setting.shortcutCapturePreparation(choice.id) != nil)
            let hint = setting.choiceHint(choice.id)
            var action = TranscriberAction(id: choice.id, title: choice.label, symbol: "",
                                           isEnabled: !unavailable || hint?.fix != nil)
            let maker = ModelMaker.of(settingID: setting.id, choiceID: choice.id)
            action.subtitle = Self.choiceSubtitle(maker: maker, hint: hint,
                                                  blockedReason: unavailable ? state.unavailable[choice.id] : nil)
            if unavailable, let fixTitle = hint?.fixTitle {
                action.valueText = fixTitle
                // The step the whole row runs wears the outlined button, so it never reads as disabled.
                action.valueIsStep = true
            }
            choices.append(action)
        }
        return choices
    }

    /// The line under a choice: its maker and what it does. A row that cannot run and offers no
    /// step says why instead, since a dimmed name alone gives no way on.
    static func choiceSubtitle(maker: String?, hint: TranscriberSetting.ChoiceHint?,
                               blockedReason: String?) -> String? {
        let why = hint?.fix == nil ? blockedReason : nil
        return ModelMaker.line(maker, why ?? hint?.detail)
    }

    private func filteredSnapshot(_ setting: TranscriberSetting) -> TranscriberSetting.Snapshot {
        let state = setting.snapshot(config: controller.appState.config, source: .manualUI, permissions: permissions)
        guard let allowedChoiceIDs else { return state }
        return .init(id: state.id, label: state.label, current: state.current,
            choices: state.choices.filter { allowedChoiceIDs.contains($0.id) }, unavailable: state.unavailable)
    }

    private func apply(_ value: String) {
        isApplying = true
        Task { @MainActor in
            defer { isApplying = false }
            do { try await controller.applySetting(id, value: value) }
            catch is CancellationError { return }
            catch { errorMessage = error.localizedDescription }
        }
    }
}

extension TranscriberSettingControl {
    static let reviewAccessTitle = "Review access"

    /// The availability slots a setting definition reports from its live snapshot.
    @MainActor
    static func availability(for setting: TranscriberSetting, state: TranscriberSetting.Snapshot) -> TranscriberSettingAvailability? {
        let isToggle = Set(state.choices.map(\.id)) == ["on", "off"]
        let reason = isToggle ? (state.unavailable["on"] ?? state.unavailable["off"])
                              : state.unavailable[state.current]
        guard let reason, !reason.isEmpty else { return nil }
        // A missing model or an unconnected provider brings its own step.
        if !isToggle, let hint = setting.choiceHint(state.current), let fix = hint.fix, let title = hint.fixTitle,
           reason == SettingAvailabilityReason.notDownloaded || title == MistralSettingsCopy.connectTitle {
            return TranscriberSettingAvailability(reason: reason, recoveryTitle: title,
                                              recoveryHelp: hint.detail ?? reason, recovery: fix)
        }
        // Review access shows only where a grant is what is missing.
        let lacksGrant = setting.requestPermission != nil && !SettingAvailabilityReason.notGrants.contains(reason)
        return TranscriberSettingAvailability(
            reason: reason,
            recoveryTitle: lacksGrant ? reviewAccessTitle : nil,
            recoveryHelp: lacksGrant ? reason : nil,
            recovery: lacksGrant ? setting.requestPermission : nil)
    }

    /// The availability slots for one definition from an explicit permission snapshot, so a row
    /// or search hit reports the same grant as the setting form and its switch.
    @MainActor
    static func availability(for setting: TranscriberSetting, config: AppConfig,
                             permissions: OnboardingPermissionSnapshot? = nil) -> TranscriberSettingAvailability? {
        let state = setting.snapshot(config: config, source: .manualUI, permissions: permissions)
        guard var value = availability(for: setting, state: state) else { return nil }
        if let permissions {
            value.word = setting.availabilityWord(config: config, permissions: permissions)
        }
        return value
    }

    /// The availability slots for one definition in the live catalog.
    @MainActor
    static func availability(forSettingID id: String, definitions: [TranscriberSetting],
                             config: AppConfig,
                             permissions: OnboardingPermissionSnapshot? = nil) -> TranscriberSettingAvailability? {
        guard let setting = definitions.first(where: { $0.id == id }) else { return nil }
        return availability(for: setting, config: config, permissions: permissions)
    }

    /// The reason a setting definition reports for its label when it cannot apply.
    @MainActor
    static func labelReason(forSettingID id: String, definitions: [TranscriberSetting],
                            config: AppConfig,
                            permissions: OnboardingPermissionSnapshot? = nil) -> String? {
        availability(forSettingID: id, definitions: definitions, config: config, permissions: permissions)?.reason
    }

    /// The one inline recovery action a setting definition offers, such as Review access.
    @MainActor
    static func recoveryAction(forSettingID id: String, definitions: [TranscriberSetting],
                               config: AppConfig,
                               permissions: OnboardingPermissionSnapshot? = nil) -> (() -> Void)? {
        availability(forSettingID: id, definitions: definitions, config: config, permissions: permissions)?.recovery
    }

    /// The shared label reason and inline recovery action slots of a setting definition. A
    /// settings row places them in the label column, and a shortcut row or search hit repeats
    /// the same drawing for the same availability.
    struct AvailabilitySlots: View {
        let availability: TranscriberSettingAvailability

        init(reason: String, recoveryTitle: String? = nil, recoveryHelp: String? = nil,
             recovery: (() -> Void)? = nil) {
            self.availability = TranscriberSettingAvailability(reason: reason, recoveryTitle: recoveryTitle,
                                                          recoveryHelp: recoveryHelp, recovery: recovery)
        }

        init(availability: TranscriberSettingAvailability) {
            self.availability = availability
        }

        var body: some View {
            HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing8) {
                Text(availability.reason)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                if let title = availability.recoveryTitle, let recovery = availability.recovery {
                    InlineRecoveryAction(title: title, help: availability.recoveryHelp, action: recovery)
                }
            }
        }
    }

    /// The inline recovery action button, such as Review access, drawn beside a reason or a
    /// row's availability word with the shared secondary button style at the regular height of
    /// the selects and buttons that share its card.
    struct InlineRecoveryAction: View {
        let title: String
        var help: String? = nil
        let action: () -> Void

        var body: some View {
            Button(action: action) { TranscriberButtonLabel(title) }
                .buttonStyle(.transcriber(.secondary, size: .regular))
                .fixedSize()
                .help(help ?? title)
        }
    }
}

/// A permission's state at the end of its row: Granted with its mark, or the button that grants
/// it. The General rows and a permission found by search draw the same one.
struct SettingsPermissionStatus: View {
    private static let dotSide: CGFloat = 8
    /// Wide enough for the dot and the word Granted. Both states take at least this much, so
    /// whatever stands before them holds one column down the rows.
    private static let minWidth: CGFloat = 64

    let granted: Bool
    var actionTitle = "Grant"
    var isBusy = false
    let action: () -> Void

    var body: some View {
        status.frame(minWidth: rem(Self.minWidth), alignment: .trailing)
    }

    @ViewBuilder
    private var status: some View {
        if granted {
            HStack(spacing: TranscriberTheme.spacing6) {
                Circle().fill(TranscriberTheme.successText).frame(width: rem(Self.dotSide), height: rem(Self.dotSide))
                    .accessibilityHidden(true)
                Text("Granted").font(TranscriberTheme.caption())
            }
            .foregroundStyle(TranscriberTheme.successText)
            .accessibilityElement(children: .combine)
        } else {
            Button(action: action) { TranscriberButtonLabel(isBusy ? "Checking…" : actionTitle) }
                .buttonStyle(.transcriber(.secondary, size: .regular))
                .fixedSize()
                .disabled(isBusy)
        }
    }
}

private struct TranscriberSettingDefinitionsKey: EnvironmentKey {
    static let defaultValue: [TranscriberSetting] = []
}
extension EnvironmentValues {
    var transcriberSettingDefinitions: [TranscriberSetting] {
        get { self[TranscriberSettingDefinitionsKey.self] }
        set { self[TranscriberSettingDefinitionsKey.self] = newValue }
    }
}
