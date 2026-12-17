// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Setting Control
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// Settings UI and CUA consume the same definition; no separate voice binding.
/// A new finite setting needs only its definition and a control with that ID.
struct MuesliSettingControl: View {
    let controller: MuesliController
    let id: String
    var allowedChoiceIDs: Set<String>? = nil
    var onShortcutCapture: ((ShortcutAssignment, String) -> Void)? = nil
    /// Whether a switch draws its permission reason under itself. A surface that shows the
    /// reason on its own row turns this off so the switch row keeps one line.
    var showsUnavailableReason = true
    @Environment(\.muesliSettingDefinitions) private var definitions
    @Environment(\.settingsGroupStyle) private var groupStyle
    @State private var errorMessage: String?
    @State private var isApplying = false

    var body: some View {
        // Permission grants can change availability without changing saved config.
        let _ = controller.appState.interactionPermissionSnapshot
        Group {
            if let setting = definitions.first(where: { $0.id == id }) {
                let state = filteredSnapshot(setting)
                if Set(state.choices.map(\.id)) == ["on", "off"] {
                    VStack(alignment: .leading, spacing: rem(6)) {
                        HStack {
                            if state.unavailable["on"] != nil,
                               let requestPermission = setting.requestPermission {
                                Button("Review access", action: requestPermission)
                                    .help(state.unavailable["on"] ?? "Grant the required permissions")
                            }
                            Spacer()
                            Toggle("", isOn: Binding(get: { state.current == "on" }, set: { apply($0 ? "on" : "off") }))
                                .toggleStyle(.muesliSwitch)
                                .labelsHidden()
                                .modifier(FormSwitchSize(isForm: groupStyle == .form))
                                .accessibilityLabel(state.label)
                                .disabled(state.unavailable[state.current == "on" ? "off" : "on"] != nil)
                                .help(state.unavailable[state.current == "on" ? "off" : "on"] ?? state.label)
                        }
                        if showsUnavailableReason, let reason = state.unavailable["on"], setting.requestPermission != nil {
                            Text(reason).font(MuesliTheme.caption()).foregroundStyle(MuesliTheme.textSecondary)
                                .multilineTextAlignment(groupStyle == .form ? .trailing : .leading)
                                .fixedSize(horizontal: false, vertical: true)
                                // A switch row sizes its control to fit, so in the form the reason
                                // wraps in a bounded column and leaves the label its width.
                                .frame(width: groupStyle == .form ? rem(240) : nil,
                                       alignment: groupStyle == .form ? .trailing : .leading)
                        }
                    }
                } else if setting.presentation == .discreteSlider, !state.choices.isEmpty {
                    let index = state.choices.firstIndex { $0.id == state.current } ?? 0
                    HStack(spacing: rem(12)) {
                        Slider(value: Binding(get: { Double(index) }, set: { value in
                            let next = min(max(Int(value.rounded()), 0), state.choices.count - 1)
                            apply(state.choices[next].id)
                        }), in: 0...Double(max(state.choices.count - 1, 1)), step: 1)
                            .tint(MuesliTheme.accent)
                            .accessibilityLabel(state.label)
                            .accessibilityValue(state.choices[index].label)
                            .disabled(state.choices.count < 2)
                        Text(state.choices[index].label)
                            .font(MuesliTheme.caption())
                            .foregroundStyle(MuesliTheme.textSecondary)
                            .frame(width: rem(80), alignment: .trailing)
                    }
                    .frame(height: rem(24))
                } else {
                    let selected = state.choices.first { $0.id == state.current }?.label ?? state.current
                    // Preserve custom/current values without manufacturing a selectable option.
                    let hasCurrent = state.choices.contains { $0.id == state.current }
                    let placeholder = selected.isEmpty ? "Choose an option…" : selected
                    let labels = (hasCurrent ? [] : [placeholder]) + state.choices.map(\.label)
                    FixedWidthPopUp(selection: hasCurrent ? selected : placeholder, options: labels,
                        disabledOptions: Set(state.choices.filter {
                            state.unavailable[$0.id] != nil
                                && !(onShortcutCapture != nil && setting.shortcutCapturePreparation($0.id) != nil)
                        }.map(\.label))
                            .union(hasCurrent ? [] : [placeholder]), onSelectIndex: { index in
                            let choiceIndex = index - (hasCurrent ? 0 : 1)
                            guard state.choices.indices.contains(choiceIndex) else { return }
                            let value = state.choices[choiceIndex].id
                            if let target = setting.shortcutCapturePreparation(value), let onShortcutCapture {
                                onShortcutCapture(target, value)
                            } else {
                                apply(value)
                            }
                        })
                        .frame(height: rem(24))
                        .accessibilityLabel(state.label)
                        .disabled(state.choices.isEmpty)
                }
            } else {
                Text("Setting unavailable").foregroundStyle(MuesliTheme.textSecondary)
            }
        }
        .disabled(isApplying)
        .alert("Setting could not be changed", isPresented: Binding(
            get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button("OK") { errorMessage = nil }
            } message: { Text(errorMessage ?? "") }
    }

    private func filteredSnapshot(_ setting: MuesliSetting) -> MuesliSetting.Snapshot {
        let state = setting.snapshot(config: controller.appState.config, source: .manualUI)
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

/// The Raycast form draws its switches at the mini control size, near its 30 by 18 points.
private struct FormSwitchSize: ViewModifier {
    let isForm: Bool

    func body(content: Content) -> some View {
        if isForm {
            content.controlSize(MuesliTheme.controlSize(.mini))
        } else {
            content
        }
    }
}

private struct MuesliSettingDefinitionsKey: EnvironmentKey {
    static let defaultValue: [MuesliSetting] = []
}
extension EnvironmentValues {
    var muesliSettingDefinitions: [MuesliSetting] {
        get { self[MuesliSettingDefinitionsKey.self] }
        set { self[MuesliSettingDefinitionsKey.self] = newValue }
    }
}
