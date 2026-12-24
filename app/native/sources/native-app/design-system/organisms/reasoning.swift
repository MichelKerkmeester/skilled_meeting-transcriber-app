// ───────────────────────────────────────────────────────────────
// MODULE: Reasoning
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

public enum TranscriberReasoningState: Equatable, Sendable {
    case waiting, streaming, completed

    public var label: String {
        switch self {
        case .waiting: "Thinking…"
        case .streaming: "Thinking…"
        case .completed: "Reasoning"
        }
    }
}

/// Displays only provider-visible reasoning summaries supplied by the host.
/// This component never synthesizes reasoning, requests hidden chain of thought,
/// or runs a timer. Elapsed duration is optional and supplied by the host.
/// Manual disclosure state survives text/state updates with a stable view identity.
public struct TranscriberReasoning: View {
    /// The column of the elapsed time, sized for its widest form.
    private static let durationColumnWidth: CGFloat = 48

    private let summary: String
    private let state: TranscriberReasoningState
    private let elapsedSeconds: TimeInterval?
    @State private var isExpanded: Bool
    @Environment(\.chatTheme) private var theme

    public init(
        summary: String,
        state: TranscriberReasoningState,
        elapsedSeconds: TimeInterval? = nil,
        initiallyExpanded: Bool = false
    ) {
        self.summary = summary
        self.state = state
        self.elapsedSeconds = elapsedSeconds
        _isExpanded = State(initialValue: initiallyExpanded)
    }

    public var body: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            if !summary.isEmpty {
                TranscriberMarkdownResponse(summary, inlineContent: Self.summaryInlineContent).font(theme.caption())
                    .foregroundStyle(theme.muted)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, theme.spacing10)
            }
        } label: {
            HStack(spacing: theme.spacing8) {
                TranscriberPhosphorIcon(.brain, size: theme.glyphMedium).accessibilityHidden(true)
                Group {
                    if state == .completed {
                        Text(state.label)
                    } else {
                        TranscriberShimmer(state.label)
                    }
                }.font(theme.caption(.medium))
                Spacer(minLength: theme.spacing8)
                if let duration = Self.durationLabel(elapsedSeconds) {
                    // The settled clock form, right aligned in a fixed column sized for its widest form.
                    Text(duration).font(theme.metadata().monospacedDigit())
                        .foregroundStyle(theme.muted)
                        .frame(width: theme.metric(Self.durationColumnWidth), alignment: .trailing)
                        .accessibilityLabel("Elapsed \(duration)")
                }
            }
            .accessibilityElement(children: .combine)
        }
        .foregroundStyle(theme.muted)
        .disclosureGroupStyle(TranscriberDisclosureStyle())
    }

    // Reasoning is explanatory content, not a source of executable links/actions.
    static func summaryInlineContent(_ markdown: String) -> AttributedString {
        var result = (try? AttributedString(markdown: markdown, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))) ?? AttributedString(markdown)
        for run in Array(result.runs) where run.link != nil { result[run.range].link = nil }
        return result
    }

    /// The settled duration form: mm:ss under an hour, h:mm:ss above it, as every clock reads.
    static func durationLabel(_ seconds: TimeInterval?) -> String? {
        guard let seconds, seconds.isFinite, seconds >= 0 else { return nil }
        // Avoid overflow for erroneous host durations while preserving useful values.
        let total = Int(min(seconds.rounded(.down), 31_536_000))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let remainder = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, remainder)
        }
        return String(format: "%02d:%02d", minutes, remainder)
    }
}
