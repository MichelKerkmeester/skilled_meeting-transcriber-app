// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Stats Line
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The shared figures line of the meetings area: the quiet stat links, the Privacy switch with
// its hover and focus explanation, and the persistent Privacy note while it is on. Every screen
// that shows the figures line reads this one family, so the wording and the warning stay alike.
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI
import TranscriberCore

// MARK: - 2. PRIVACY RULES
/// The Privacy wording and announcement rules, kept pure so the unit suite can pin what the
/// explanation warns before a toggle and what VoiceOver hears when the switch changes.
enum TranscriberPrivacyLogic {
    /// What Privacy keeps and pauses, shown under the line while it is on.
    static let note = "Only meetings and their recordings are saved on this Mac. Cotypist is paused."

    /// The 12 point explanation shown on keyboard focus and hover before Privacy is toggled. It
    /// names the tool that pauses and what Privacy does not stop, so the warning arrives before
    /// the toggle even while Privacy is off.
    static let explanation = note + " Switching clears temporary chats. History from other devices still syncs."
        + " Cloud providers still receive the audio and text you use them for. Only Mistral gets no audio."

    /// What VoiceOver hears after the Privacy switch changes.
    static func announcement(isOn: Bool) -> String {
        isOn ? "Privacy on. \(explanation)" : "Privacy off. New activity is saved again and Cotypist resumes."
    }

    /// Whether the explanation shows: under the hover pointer or while keyboard focus is on the switch.
    static func showsExplanation(hovering: Bool, isFocused: Bool, keyboardNavigation: Bool) -> Bool {
        hovering || (isFocused && keyboardNavigation)
    }
}

// MARK: - 3. STATS LINE METRICS
/// The fixed lengths of the figures line and its Privacy explanation.
enum TranscriberStatsMetrics {
    /// The width of the explanation panel under the Privacy control. Its height follows the text,
    /// so nothing may place the panel by a fixed distance to its bottom edge.
    static let explanationWidth: CGFloat = 300
}

// MARK: - 4. FIGURES LINE
/// The gray figures line as quiet links into Insights: each value in primary ink and its label
/// in gray, monospaced so the row does not shift as the figures change.
struct TranscriberStatsLine: View {
    let stats: [ActivityStat]
    var leadingPeriod: String? = nil
    let onSelect: (InsightsSection) -> Void

    var body: some View {
        HStack(spacing: TranscriberTheme.spacing16) {
            if let leadingPeriod {
                Text(leadingPeriod)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(1)
                    .accessibilityLabel("Period \(leadingPeriod)")
            }
            ForEach(Array(stats.enumerated()), id: \.offset) { _, stat in
                Button { onSelect(stat.section) } label: {
                    (Text(stat.value).foregroundStyle(TranscriberTheme.textPrimary).fontWeight(.medium)
                        + Text(" \(stat.label)").foregroundStyle(TranscriberTheme.textTertiary))
                        .font(TranscriberTheme.caption())
                        .monospacedDigit()
                        .lineLimit(1)
                        .contentShape(Rectangle())
                        .accessibilityLabel(stat.text)
                }
                .buttonStyle(.transcriber(.quiet))
                .help(stat.help)
                .accessibilityHint(stat.help)
            }
        }
        .fixedSize()
    }
}

// MARK: - 5. PRIVACY CONTROL
/// The Privacy switch of the gray figures line. The explanation hangs below the control from its
/// trailing edge, appears on keyboard focus and hover before toggling, and the change is announced.
/// A screen raises the figures line above the list under it, or the list covers the explanation.
struct TranscriberPrivacyControl: View {
    let appState: AppState
    let controller: TranscriberController
    /// False in a narrow row, which keeps the glyph and the switch.
    var showsTitle = true
    /// True on a line that starts at the pane's leading edge, where the explanation grows right
    /// from the control instead of left, so it never starts outside the pane.
    var explanationGrowsFromLeading = false
    @State private var hovering = false
    @FocusState private var focused: Bool

    var body: some View {
        TranscriberPrivacyControlChrome(
            isOn: Binding(get: { appState.privateMode }, set: { next in
                controller.setPrivateMode(next)
                AccessibilityNotification.Announcement(TranscriberPrivacyLogic.announcement(isOn: next)).post()
            }),
            hovering: hovering,
            isFocused: focused,
            focus: $focused,
            onHover: { hovering = $0 },
            showsTitle: showsTitle,
            explanationGrowsFromLeading: explanationGrowsFromLeading
        )
    }
}

/// The Privacy label, switch and explanation placement. The focus state and hover input are
/// passed in so the shared explanation rule is decided by the rendered chrome.
struct TranscriberPrivacyControlChrome: View {
    let isOn: Binding<Bool>
    let hovering: Bool
    let isFocused: Bool
    var focus: FocusState<Bool>.Binding
    let onHover: (Bool) -> Void
    var showsTitle = true
    var explanationGrowsFromLeading = false
    @State private var focusModality = TranscriberFocusModality.shared
    @Environment(\.transcriberForcedInteractionState) private var forced
    @Environment(\.transcriberLooksEnabled) private var looksEnabled

    private var showsExplanation: Bool {
        if looksEnabled && (forced == .hover || forced == .focused) { return true }
        return TranscriberPrivacyLogic.showsExplanation(
            hovering: hovering,
            isFocused: isFocused,
            keyboardNavigation: focusModality.lastInput == .keyboard
        )
    }

    var body: some View {
        HStack(spacing: TranscriberTheme.spacing6) {
            Group {
                if showsTitle {
                    Label { Text("Privacy") } icon: { TranscriberIcon(.eyeSlash, size: TranscriberTheme.glyphMedium) }
                } else {
                    // The switch beside it already reads "Privacy mode".
                    TranscriberIcon(.eyeSlash, size: TranscriberTheme.glyphMedium)
                        .contentShape(Rectangle())
                        .accessibilityHidden(true)
                }
            }
            .font(TranscriberTheme.captionMedium())
            .foregroundStyle(TranscriberTheme.textSecondary)
            .onHover { onHover($0) }
            Toggle("Privacy mode", isOn: isOn)
                .toggleStyle(.transcriberCompactSwitch)
                .labelsHidden()
                .focused(focus)
        }
        .fixedSize()
        // The control sits near the trailing edge of the page, so the panel grows to the left.
        // A zero-size anchor at the control's bottom edge hangs the panel from its top edge,
        // so a longer text only grows down and never covers the label or the row above.
        // On a line that starts at the pane's leading edge the panel grows right from the
        // control's leading edge instead, so it never starts outside the pane.
        .overlay(alignment: explanationGrowsFromLeading ? .bottomLeading : .bottomTrailing) {
            Color.clear
                .frame(width: 0, height: 0)
                .overlay(alignment: explanationGrowsFromLeading ? .topLeading : .topTrailing) {
                    if showsExplanation {
                        explanation.offset(y: TranscriberTheme.spacing4)
                    }
                }
        }
        .help(TranscriberPrivacyLogic.explanation)
        .accessibilityElement(children: .contain)
    }

    private var explanation: some View {
        Text(TranscriberPrivacyLogic.explanation)
            .font(TranscriberTheme.caption())
            .foregroundStyle(TranscriberTheme.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(TranscriberTheme.spacing8)
            .frame(width: rem(TranscriberStatsMetrics.explanationWidth), alignment: .leading)
            .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
            .overlay {
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                    .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

// MARK: - 6. PRIVACY NOTE
/// What Privacy keeps, shown persistently under the figures line while Privacy is on.
struct TranscriberPrivacyNote: View {
    var body: some View {
        Text(TranscriberPrivacyLogic.note)
            .font(TranscriberTheme.caption())
            .foregroundStyle(TranscriberTheme.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}
