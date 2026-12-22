// ───────────────────────────────────────────────────────────────
// MODULE: Stats Header View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI
import TranscriberCore

struct StatsHeaderView: View {
    let dictationStats: DictationStats
    let meetingStats: MeetingStats
    var showsMeetingStat = true
    var tracksInsightsFeatureTour = false
    let onSelect: (InsightsSection) -> Void

    @ViewBuilder
    var body: some View {
        if tracksInsightsFeatureTour {
            cards
                .featureTourTarget(.insightsEntry)
        } else {
            cards
        }
    }

    private var cards: some View {
        HStack(spacing: TranscriberTheme.spacing16) {
            StatCard(
                icon: "flame.fill",
                iconColor: TranscriberTheme.textSecondary,
                value: "\(dictationStats.currentStreakDays)",
                label: "day streak",
                accessibilityHint: "Open streak insights",
                action: { onSelect(.streak) }
            )
            StatCard(
                icon: "character.cursor.ibeam",
                iconColor: TranscriberTheme.textSecondary,
                value: formatWordCount(dictationStats.totalWords),
                label: "words dictated",
                accessibilityHint: "Open word activity insights",
                action: { onSelect(.words) }
            )
            StatCard(
                icon: "gauge.with.dots.needle.33percent",
                iconColor: TranscriberTheme.textSecondary,
                value: String(format: "%.0f", dictationStats.averageWPM),
                label: "avg WPM",
                accessibilityHint: "Open speaking pace insights",
                action: { onSelect(.pace) }
            )
            if showsMeetingStat {
                StatCard(
                    icon: "person.2.fill",
                    iconColor: TranscriberTheme.textSecondary,
                    value: "\(meetingStats.totalMeetings)",
                    label: "meetings",
                    accessibilityHint: "Open meeting insights",
                    action: { onSelect(.meetings) }
                )
            }
        }
        .padding(.horizontal, TranscriberTheme.pageInset)
        .padding(.vertical, TranscriberTheme.spacing16)
    }

    private func formatWordCount(_ count: Int) -> String {
        if count >= 1000 {
            return String(format: "%.1fk", Double(count) / 1000.0)
        }
        return "\(count)"
    }
}

private struct StatCard: View {
    let icon: String
    let iconColor: Color
    let value: String
    let label: String
    let accessibilityHint: String
    let action: () -> Void
    @State private var isHovered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: action) {
            TranscriberCard(style: .inset, inset: TranscriberTheme.spacing16,
                       fill: isHovered ? TranscriberTheme.backgroundHover : TranscriberTheme.backgroundRaised,
                       border: isHovered ? TranscriberTheme.textSecondary : TranscriberTheme.surfaceBorder) {
            VStack(spacing: TranscriberTheme.spacing8) {
                TranscriberStoredIcon(symbol: icon, size: TranscriberTheme.glyphLarge)
                    .foregroundStyle(iconColor)
                Text(value)
                    .font(TranscriberTheme.title2())
                    .monospacedDigit()
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .contentTransition(.numericText())
                Text(label)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, alignment: .center)
            .contentShape(Rectangle())
            }
        }
        .buttonStyle(InsightsStatButtonStyle(reduceMotion: reduceMotion))
        .onHover { hovering in
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.12)) { isHovered = hovering }
        }
        .help(accessibilityHint)
        .accessibilityLabel("\(value) \(label)")
        .accessibilityHint(accessibilityHint)
    }
}

