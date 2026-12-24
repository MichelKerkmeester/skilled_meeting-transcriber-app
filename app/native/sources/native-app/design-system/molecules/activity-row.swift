// ───────────────────────────────────────────────────────────────
// MODULE: Activity Row
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

public enum TranscriberActivityState: Equatable, Sendable {
    case pending
    case running
    case completed
    case failed

    fileprivate var accessibilityDescription: String {
        switch self {
        case .pending: "Pending"
        case .running: "Running"
        case .completed: "Completed"
        case .failed: "Failed"
        }
    }
}

/// Displays an explicit state supplied by the execution layer.
public struct TranscriberActivityRow: View {
    private let title: String
    private let detail: String?
    private let state: TranscriberActivityState
    @Environment(\.chatTheme) private var theme

    public init(title: String, detail: String? = nil, state: TranscriberActivityState) {
        self.title = title
        self.detail = detail
        self.state = state
    }

    public var body: some View {
        HStack(alignment: .top, spacing: theme.metric(8)) {
            stateIndicator.frame(width: theme.metric(16), height: theme.metric(16)).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: theme.metric(3)) {
                Text(title).font(theme.font(size: 12, weight: .medium))
                if let detail, !detail.isEmpty {
                    Text(detail).font(theme.font(size: 12)).foregroundStyle(theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(state.accessibilityDescription)
    }

    @ViewBuilder private var stateIndicator: some View {
        switch state {
        case .pending: TranscriberExecutionIndicator(state: .pending)
        case .running: TranscriberExecutionIndicator(state: .running)
        case .completed: TranscriberExecutionIndicator(state: .completed)
        case .failed: TranscriberExecutionIndicator(state: .failed)
        }
    }
}
