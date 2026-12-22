// ───────────────────────────────────────────────────────────────
// MODULE: Components Screen
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
#if DEBUG
import SwiftUI

/// The debug-only Components screen: the live design-system gallery at real hover, zoom and
/// keyboard focus, driven by the same forced-state environment the render sheet uses. It is built
/// only in DEBUG builds and is never part of the normal navigation.
struct ComponentsScreen: View {
    @State private var state: TranscriberForcedInteractionState = .rest

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing24) {
                    statePicker
                    atoms
                    molecules
                    organisms
                }
                .padding(TranscriberTheme.spacing24)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .background(TranscriberTheme.backgroundBase)
        .environment(\.transcriberForcedInteractionState, state)
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                Text("Design system components")
                    .font(TranscriberTheme.title2())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                Text("Debug build only. The state control forces hover, pressed, focus, disabled and selected proof.")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
            Spacer()
            TranscriberBadge(text: "DEBUG", tone: .warning)
        }
        .padding(.horizontal, TranscriberTheme.spacing24)
        .padding(.vertical, TranscriberTheme.spacing16)
        .background(TranscriberTheme.backgroundRaised)
        .overlay(alignment: .bottom) { TranscriberDivider(tone: .list) }
    }

    private var statePicker: some View {
        TranscriberSegmentedControl(
            options: [TranscriberForcedInteractionState.rest, .hover, .pressed, .focused, .disabled, .selected],
            selection: $state,
            accessibilityLabel: "Forced interaction state",
            size: .compact,
            title: { name(for: $0) }
        )
    }

    private func name(for state: TranscriberForcedInteractionState) -> String {
        switch state {
        case .rest: return "Rest"
        case .hover: return "Hover"
        case .pressed: return "Pressed"
        case .focused: return "Focused"
        case .disabled: return "Disabled"
        case .selected: return "Selected"
        }
    }

    private var atoms: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            sectionTitle("Atoms")
            sampleRow("Buttons") {
                Button {} label: { Text("Primary").padding(.horizontal, TranscriberTheme.spacing12).frame(minHeight: rem(28)) }
                    .buttonStyle(.transcriber(.primary))
                Button {} label: { Text("Secondary").padding(.horizontal, TranscriberTheme.spacing12).frame(minHeight: rem(28)) }
                    .buttonStyle(.transcriber(.secondary))
                Button {} label: { Text("Quiet").padding(.horizontal, TranscriberTheme.spacing12).frame(minHeight: rem(28)) }
                    .buttonStyle(.transcriber(.quiet))
                Button {} label: { Text("Destructive").padding(.horizontal, TranscriberTheme.spacing12).frame(minHeight: rem(28)) }
                    .buttonStyle(.transcriber(.destructive))
            }
            sampleRow("Icon buttons") {
                Button {} label: { TranscriberIcon(.plus, size: TranscriberTheme.glyphMedium) }.buttonStyle(.transcriberIcon(size: .regular))
                Button {} label: { TranscriberIcon(.pencilSimple, size: TranscriberTheme.glyphSmall) }.buttonStyle(.transcriberIcon(size: .compact, tone: .raised))
                Button {} label: { TranscriberIcon(.gearSix, size: TranscriberTheme.glyphLarge) }.buttonStyle(.transcriberIcon(size: .large, tone: .secondary))
            }
            sampleRow("Switch and badge") {
                Toggle("", isOn: .constant(true)).labelsHidden().toggleStyle(.transcriberSwitch)
                Toggle("", isOn: .constant(false)).labelsHidden().toggleStyle(.transcriberSwitch)
                TranscriberBadge(text: "Ready", tone: .success)
                TranscriberBadge(text: "Needs review", tone: .warning)
            }
            sampleRow("Field") {
                TextField("", text: .constant("Quillet"))
                    .textFieldStyle(.plain)
                    .transcriberField("Word", value: "Quillet", isFocused: state == .focused, isInvalid: state == .disabled)
                    .frame(width: 220)
            }
        }
    }

    private var molecules: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            sectionTitle("Molecules")
            sampleRow("Pane header") {
                TranscriberPaneHeader(title: "Parakeet", subtitle: "Downloaded · 660 MB",
                                 leading: { TranscriberIcon(.microphone, size: TranscriberTheme.glyphLarge).foregroundStyle(TranscriberTheme.textSecondary) },
                                 accessory: { TranscriberBadge(text: "Recommended", tone: .neutral, neutralInk: TranscriberTheme.textSecondary) })
            }
            sampleRow("Notice") {
                TranscriberNotice(style: .info, message: "Update available: an improved version of this model.")
                    .frame(maxWidth: 360)
            }
            sampleRow("List row") {
                TranscriberListRow(icon: .symbol("waveform"), title: "Fixture standup",
                              accessories: [.tag("Recorded", .neutral)], isSelected: true, onSelect: {}, onActivate: {})
                    .frame(maxWidth: 360)
            }
        }
    }

    private var organisms: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            sectionTitle("Organisms")
            sampleRow("Card") {
                TranscriberCard(style: .raised) {
                    Text("Weekly recap").font(TranscriberTheme.headline()).foregroundStyle(TranscriberTheme.textPrimary)
                }
                TranscriberCard(style: .inset) {
                    Text("Inset card").font(TranscriberTheme.callout()).foregroundStyle(TranscriberTheme.textSecondary)
                }
            }
            sampleRow("Player controls") {
                TranscriberPlayerControls(isPlaying: true, isEnabled: true, onTogglePlayback: {}, onSkipBack: {}, onSkipForward: {})
            }
            sampleRow("Action bar") {
                TranscriberActionBar(title: "Meetings", detail: "8 meetings", primaryLabel: "Open meeting", onAsk: {}, onActions: {})
                    .frame(maxWidth: 520)
            }
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(TranscriberTheme.sectionHeading())
            .foregroundStyle(TranscriberTheme.textSecondary)
            .accessibilityAddTraits(.isHeader)
    }

    private func sampleRow<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(alignment: .center, spacing: TranscriberTheme.spacing16) {
            Text(label)
                .font(TranscriberTheme.metadata())
                .foregroundStyle(TranscriberTheme.textTertiary)
                .frame(width: 140, alignment: .leading)
            content()
        }
    }
}
#endif
