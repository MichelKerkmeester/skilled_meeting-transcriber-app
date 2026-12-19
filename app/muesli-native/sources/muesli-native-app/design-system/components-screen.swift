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
    @State private var state: MuesliForcedInteractionState = .rest

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: MuesliTheme.spacing24) {
                    statePicker
                    atoms
                    molecules
                    organisms
                }
                .padding(MuesliTheme.spacing24)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .background(MuesliTheme.backgroundBase)
        .environment(\.muesliForcedInteractionState, state)
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: MuesliTheme.spacing4) {
                Text("Design system components")
                    .font(MuesliTheme.title2())
                    .foregroundStyle(MuesliTheme.textPrimary)
                Text("Debug build only. The state control forces hover, pressed, focus, disabled and selected proof.")
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textSecondary)
            }
            Spacer()
            MuesliBadge(text: "DEBUG", tone: .warning)
        }
        .padding(.horizontal, MuesliTheme.spacing24)
        .padding(.vertical, MuesliTheme.spacing16)
        .background(MuesliTheme.backgroundRaised)
        .overlay(alignment: .bottom) { MuesliDivider(tone: .list) }
    }

    private var statePicker: some View {
        MuesliSegmentedControl(
            options: [MuesliForcedInteractionState.rest, .hover, .pressed, .focused, .disabled, .selected],
            selection: $state,
            accessibilityLabel: "Forced interaction state",
            size: .compact,
            title: { name(for: $0) }
        )
    }

    private func name(for state: MuesliForcedInteractionState) -> String {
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
        VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
            sectionTitle("Atoms")
            sampleRow("Buttons") {
                Button {} label: { Text("Primary").padding(.horizontal, MuesliTheme.spacing12).frame(minHeight: rem(28)) }
                    .buttonStyle(.muesli(.primary))
                Button {} label: { Text("Secondary").padding(.horizontal, MuesliTheme.spacing12).frame(minHeight: rem(28)) }
                    .buttonStyle(.muesli(.secondary))
                Button {} label: { Text("Quiet").padding(.horizontal, MuesliTheme.spacing12).frame(minHeight: rem(28)) }
                    .buttonStyle(.muesli(.quiet))
                Button {} label: { Text("Destructive").padding(.horizontal, MuesliTheme.spacing12).frame(minHeight: rem(28)) }
                    .buttonStyle(.muesli(.destructive))
            }
            sampleRow("Icon buttons") {
                Button {} label: { MuesliIcon(.plus, size: MuesliTheme.glyphMedium) }.buttonStyle(.muesliIcon(size: .regular))
                Button {} label: { MuesliIcon(.pencilSimple, size: MuesliTheme.glyphSmall) }.buttonStyle(.muesliIcon(size: .compact, tone: .raised))
                Button {} label: { MuesliIcon(.gearSix, size: MuesliTheme.glyphLarge) }.buttonStyle(.muesliIcon(size: .large, tone: .secondary))
            }
            sampleRow("Switch and badge") {
                Toggle("", isOn: .constant(true)).labelsHidden().toggleStyle(.muesliSwitch)
                Toggle("", isOn: .constant(false)).labelsHidden().toggleStyle(.muesliSwitch)
                MuesliBadge(text: "Ready", tone: .success)
                MuesliBadge(text: "Needs review", tone: .warning)
            }
            sampleRow("Field") {
                TextField("", text: .constant("Quillet"))
                    .textFieldStyle(.plain)
                    .muesliField("Word", value: "Quillet", isFocused: state == .focused, isInvalid: state == .disabled)
                    .frame(width: 220)
            }
        }
    }

    private var molecules: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
            sectionTitle("Molecules")
            sampleRow("Pane header") {
                MuesliPaneHeader(title: "Parakeet", subtitle: "Downloaded · 660 MB",
                                 leading: { MuesliIcon(.microphone, size: MuesliTheme.glyphLarge).foregroundStyle(MuesliTheme.textSecondary) },
                                 accessory: { MuesliBadge(text: "Recommended", tone: .neutral, neutralInk: MuesliTheme.textSecondary) })
            }
            sampleRow("Notice") {
                MuesliNotice(style: .info, message: "Update available: an improved version of this model.")
                    .frame(maxWidth: 360)
            }
            sampleRow("List row") {
                MuesliListRow(icon: .symbol("waveform"), title: "Fixture standup",
                              accessories: [.tag("Recorded", .neutral)], isSelected: true, onSelect: {}, onActivate: {})
                    .frame(maxWidth: 360)
            }
        }
    }

    private var organisms: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
            sectionTitle("Organisms")
            sampleRow("Card") {
                MuesliCard(style: .raised) {
                    Text("Weekly recap").font(MuesliTheme.headline()).foregroundStyle(MuesliTheme.textPrimary)
                }
                MuesliCard(style: .inset) {
                    Text("Inset card").font(MuesliTheme.callout()).foregroundStyle(MuesliTheme.textSecondary)
                }
            }
            sampleRow("Player controls") {
                MuesliPlayerControls(isPlaying: true, isEnabled: true, onTogglePlayback: {}, onSkipBack: {}, onSkipForward: {})
            }
            sampleRow("Action bar") {
                MuesliActionBar(title: "Meetings", detail: "8 meetings", primaryLabel: "Open meeting", onAsk: {}, onActions: {})
                    .frame(maxWidth: 520)
            }
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(MuesliTheme.sectionHeading())
            .foregroundStyle(MuesliTheme.textSecondary)
            .accessibilityAddTraits(.isHeader)
    }

    private func sampleRow<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(alignment: .center, spacing: MuesliTheme.spacing16) {
            Text(label)
                .font(MuesliTheme.metadata())
                .foregroundStyle(MuesliTheme.textTertiary)
                .frame(width: 140, alignment: .leading)
            content()
        }
    }
}
#endif
