// ───────────────────────────────────────────────────────────────
// MODULE: Tool
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// Execution state supplied by the host, never inferred from output text.
public enum TranscriberToolState: Equatable, Sendable {
    case pending, running, completed, failed, cancelled

    public var label: String {
        switch self {
        case .pending: "Pending"
        case .running: "Running"
        case .completed: "Completed"
        case .failed: "Failed"
        case .cancelled: "Cancelled"
        }
    }
}

/// A native disclosure card for a real tool invocation. The host owns execution,
/// redaction, and truncation of potentially sensitive or large input/output.
/// Keep the view's identity stable to preserve manual expansion during updates.
public struct TranscriberTool: View {
    private let title: String
    private let state: TranscriberToolState
    private let input: String?
    private let output: String?
    private let error: String?
    @State private var isExpanded: Bool
    @Environment(\.chatTheme) private var theme

    public init(
        title: String,
        state: TranscriberToolState,
        input: String? = nil,
        output: String? = nil,
        error: String? = nil,
        initiallyExpanded: Bool = false
    ) {
        self.title = title
        self.state = state
        self.input = input
        self.output = output
        self.error = error
        _isExpanded = State(initialValue: initiallyExpanded)
    }

    public var body: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            VStack(alignment: .leading, spacing: theme.spacing12) {
                section("Input", text: input, ink: TranscriberTheme.textPrimary)
                section("Output", text: output, ink: TranscriberTheme.textPrimary)
                section("Error", text: error, ink: TranscriberTheme.destructiveText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, theme.spacing10)
        } label: {
            HStack(spacing: theme.spacing8) {
                TranscriberPhosphorIcon(.wrench, size: theme.glyphSmall).foregroundStyle(theme.muted)
                Text(title).font(theme.caption(.medium))
                Spacer(minLength: theme.spacing8)
                HStack(spacing: theme.spacing4) {
                    TranscriberExecutionIndicator(state: state).accessibilityHidden(true)
                    Text(state.label).font(theme.metadata()).foregroundStyle(theme.muted)
                }
            }
            .accessibilityElement(children: .combine)
        }
        .disclosureGroupStyle(TranscriberDisclosureStyle())
        .padding(theme.spacing12)
        .background(theme.surface, in: RoundedRectangle(cornerRadius: theme.cornerMedium))
        .overlay(RoundedRectangle(cornerRadius: theme.cornerMedium).stroke(theme.border, lineWidth: 1))
    }

    @ViewBuilder private func section(_ title: String, text: String?, ink: Color) -> some View {
        if let text, !text.isEmpty {
            VStack(alignment: .leading, spacing: theme.spacing4) {
                Text(title).font(theme.metadata(.semibold)).foregroundStyle(theme.muted)
                Text(verbatim: text).font(theme.codeFont(12))
                    .foregroundStyle(ink)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// Shared visual treatment, without a timer or inferred progress.
struct TranscriberExecutionIndicator: View {
    let state: TranscriberToolState
    @Environment(\.chatTheme) private var theme

    var body: some View {
        Group {
            switch state {
            case .pending: TranscriberPhosphorIcon(.circle, size: theme.glyphSmall).foregroundStyle(theme.muted)
            case .running: TranscriberPhosphorIcon(.clock, size: theme.glyphSmall).foregroundStyle(theme.accent)
            case .completed: TranscriberPhosphorIcon(.checkCircle, size: theme.glyphSmall).foregroundStyle(theme.muted)
            case .failed: TranscriberPhosphorIcon(.xCircle, size: theme.glyphSmall).foregroundStyle(TranscriberTheme.destructiveText)
            case .cancelled: TranscriberPhosphorIcon(.xCircle, size: theme.glyphSmall).foregroundStyle(theme.muted)
            }
        }.frame(width: theme.glyphMedium, height: theme.glyphMedium)
    }
}
