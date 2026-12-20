// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Update Badge
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// The one update badge of the app: a compact text capsule on the accent fill beside the Settings
/// row. It carries no glyph, so the Settings label keeps one line when the badge appears, and
/// pressing it opens the destination its update lives in: About for an app update, the cleanup
/// models for a model update.
struct MuesliUpdateBadge: View {
    enum State: Equatable {
        /// An app update is available to download, or a cleanup model update is waiting.
        case available
        /// An update has downloaded and is ready to install.
        case ready
    }

    /// Where pressing the badge goes, so its help and accessible name match the update it shows.
    enum Destination: Equatable {
        /// The About page, which holds the app version block and the updater action.
        case about
        /// The Models page on the cleanup models, where a model update waits.
        case models
    }

    let state: State
    var destination: Destination = .about
    var action: (() -> Void)? = nil

    init(state: State, destination: Destination = .about, action: (() -> Void)? = nil) {
        self.state = state
        self.destination = destination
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
        switch (state, destination) {
        case (.available, .about): return "View available update"
        case (.ready, .about): return "View ready update"
        case (.available, .models): return "View available model update"
        case (.ready, .models): return "View ready model update"
        }
    }

    var help: String {
        switch (state, destination) {
        case (.available, .about): return "Open About to update \(AppIdentity.displayName)"
        case (.ready, .about): return "Open About to finish the update"
        case (.available, .models): return "Open Models to update the cleanup model"
        case (.ready, .models): return "Open Models to finish the model update"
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
