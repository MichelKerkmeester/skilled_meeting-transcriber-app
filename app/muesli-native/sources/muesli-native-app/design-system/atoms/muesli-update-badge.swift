// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Update Badge
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// The one update badge of the app: a compact text capsule on the accent fill beside the Settings
/// row and at the head of About. It carries no glyph, so the Settings label keeps one line when
/// the badge appears, and pressing it opens About directly with the updater one action away.
struct MuesliUpdateBadge: View {
    enum State: Equatable {
        /// An app update is available to download.
        case available
        /// An update has downloaded and is ready to install.
        case ready
    }

    let state: State
    /// Opens About, the page that holds the version block and the updater action.
    var action: (() -> Void)? = nil

    init(state: State, action: (() -> Void)? = nil) {
        self.state = state
        self.action = action
    }

    /// The capsule word. It stays a single word so the badge never wraps beside a row label.
    var label: String {
        switch state {
        case .available: return "Update"
        case .ready: return "Ready"
        }
    }

    /// The accessible name names what pressing the badge does, so a screen reader never reads
    /// the capsule word alone.
    var accessibleName: String {
        switch state {
        case .available: return "View available update"
        case .ready: return "View ready update"
        }
    }

    var help: String {
        switch state {
        case .available: return "Open About to update \(AppIdentity.displayName)"
        case .ready: return "Open About to finish the update"
        }
    }

    var body: some View {
        Group {
            if let action {
                Button(action: action) {
                    capsule
                }
                .buttonStyle(.muesli(.quiet, compresses: false))
                .help(help)
                .accessibilityLabel(accessibleName)
            } else {
                capsule
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(accessibleName)
            }
        }
        .fixedSize()
    }

    private var capsule: some View {
        Text(label)
            .font(MuesliTheme.metadata())
            .fontWeight(.bold)
            .lineLimit(1)
            .foregroundStyle(MuesliTheme.onAccent)
            .padding(.horizontal, MuesliTheme.spacing8)
            .padding(.vertical, MuesliTheme.spacing4)
            .background(MuesliTheme.accent, in: Capsule())
            .contentShape(Capsule())
    }
}
