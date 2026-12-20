// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Stats Line
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The shared figures line of the meetings area: the quiet stat links, the Privacy switch with
// its hover and focus explanation, and the persistent Privacy note while it is on. Every screen
// that shows the figures line reads this one family, so the wording and the warning stay alike.
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI
import MuesliCore

// MARK: - 2. PRIVACY RULES
/// The Privacy wording and announcement rules, kept pure so the unit suite can pin what the
/// explanation warns before a toggle and what VoiceOver hears when the switch changes.
enum MuesliPrivacyLogic {
    /// The 12 point explanation shown on focus and hover before Privacy is toggled and kept
    /// under the line while it is on. It names both tools that pause, so the warning arrives
    /// before the toggle even while Privacy is off.
    static let explanation = "Only meetings and their recordings are saved on this Mac. Time Turner and Cotypist are paused."

    /// What VoiceOver hears after the Privacy switch changes.
    static func announcement(isOn: Bool) -> String {
        isOn ? "Privacy on. \(explanation)" : "Privacy off. New activity is saved again and Time Turner and Cotypist resume."
    }
}

// MARK: - 3. STATS LINE METRICS
/// The fixed lengths of the figures line and its Privacy explanation.
enum MuesliStatsMetrics {
    /// The width of the explanation panel under the Privacy label.
    static let explanationWidth: CGFloat = 300
    /// How far the explanation drops below the Privacy label so it clears the control.
    static let explanationOffset: CGFloat = 22
}

// MARK: - 4. FIGURES LINE
/// The gray figures line as quiet links into Insights: each value in primary ink and its label
/// in gray, monospaced so the row does not shift as the figures change.
struct MuesliStatsLine: View {
    let stats: [ActivityStat]
    var leadingPeriod: String? = nil
    let onSelect: (InsightsSection) -> Void

    var body: some View {
        HStack(spacing: MuesliTheme.spacing16) {
            if let leadingPeriod {
                Text(leadingPeriod)
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .lineLimit(1)
                    .accessibilityLabel("Period \(leadingPeriod)")
            }
            ForEach(Array(stats.enumerated()), id: \.offset) { _, stat in
                Button { onSelect(stat.section) } label: {
                    (Text(stat.value).foregroundStyle(MuesliTheme.textPrimary).fontWeight(.medium)
                        + Text(" \(stat.label)").foregroundStyle(MuesliTheme.textTertiary))
                        .font(MuesliTheme.caption())
                        .monospacedDigit()
                        .lineLimit(1)
                        .contentShape(Rectangle())
                        .accessibilityLabel(stat.text)
                }
                .buttonStyle(.muesli(.quiet))
                .help(stat.help)
                .accessibilityHint(stat.help)
            }
        }
        .fixedSize()
    }
}

// MARK: - 5. PRIVACY CONTROL
/// The Privacy switch of the gray figures line. The explanation anchors to the leading edge of
/// the Privacy label, appears on focus and hover before toggling, and the change is announced.
struct MuesliPrivacyControl: View {
    let appState: AppState
    let controller: MuesliController
    @State private var hovering = false
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: MuesliTheme.spacing6) {
            Label { Text("Privacy") } icon: { MuesliIcon(.eyeSlash, size: MuesliTheme.glyphMedium) }
                .font(MuesliTheme.captionMedium())
                .foregroundStyle(MuesliTheme.textSecondary)
                .onHover { hovering = $0 }
            Toggle("Privacy mode", isOn: Binding(get: { appState.privateMode }, set: { next in
                controller.setPrivateMode(next)
                AccessibilityNotification.Announcement(MuesliPrivacyLogic.announcement(isOn: next)).post()
            }))
            .toggleStyle(.muesliSwitch)
            .labelsHidden()
            .focused($focused)
        }
        .controlSize(MuesliTheme.controlSize(.small))
        .fixedSize()
        .overlay(alignment: .bottomLeading) {
            if hovering || focused {
                Text(MuesliPrivacyLogic.explanation)
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(MuesliTheme.spacing8)
                    .frame(width: rem(MuesliStatsMetrics.explanationWidth), alignment: .leading)
                    .background(MuesliTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
                    .overlay {
                        RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                            .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: MuesliTheme.hairline)
                    }
                    .offset(y: rem(MuesliStatsMetrics.explanationOffset))
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .help(MuesliPrivacyLogic.explanation)
        .accessibilityElement(children: .contain)
    }
}

// MARK: - 6. PRIVACY NOTE
/// What Privacy keeps, shown persistently under the figures line while Privacy is on.
struct MuesliPrivacyNote: View {
    var body: some View {
        Text(MuesliPrivacyLogic.explanation)
            .font(MuesliTheme.caption())
            .foregroundStyle(MuesliTheme.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}
