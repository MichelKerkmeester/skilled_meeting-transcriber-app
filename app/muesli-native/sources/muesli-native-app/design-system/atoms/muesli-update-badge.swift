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
    var label: String { Self.label(for: state) }

    /// The accessible name names what pressing the badge does, so a screen reader never reads
    /// the capsule word alone.
    var accessibleName: String { Self.accessibleName(state: state, destination: destination) }

    var help: String { Self.help(state: state, destination: destination) }

    static func label(for state: State) -> String {
        switch state {
        case .available: return "Update"
        case .ready: return "Ready"
        }
    }

    static func accessibleName(state: State, destination: Destination) -> String {
        switch (state, destination) {
        case (.available, .about): return "View available update"
        case (.ready, .about): return "View ready update"
        case (.available, .models): return "View available model update"
        case (.ready, .models): return "View ready model update"
        }
    }

    static func help(state: State, destination: Destination) -> String {
        switch (state, destination) {
        case (.available, .about): return "Open About to update \(AppIdentity.displayName)"
        case (.ready, .about): return "Open About to finish the update"
        case (.available, .models): return "Open Models to update the cleanup model"
        case (.ready, .models): return "Open Models to finish the model update"
        }
    }

    /// The one update decision for the Settings row, the About tab dot and the badge routes. Its
    /// state, destination, label, accessible name and help all come from this value.
    struct Status: Equatable {
        let state: State
        let destination: Destination

        var label: String { MuesliUpdateBadge.label(for: state) }
        var accessibleName: String { MuesliUpdateBadge.accessibleName(state: state, destination: destination) }
        var help: String { MuesliUpdateBadge.help(state: state, destination: destination) }

        /// The Settings window page the badge opens for this update.
        var settingsDestination: SettingsDestination {
            switch destination {
            case .about: return .about
            case .models: return .models(.postProcessing)
            }
        }
    }

    /// The pending update shown by the Settings row: an app update wins over a cleanup model
    /// update, and no update returns nil so the row opens its last tab.
    static func status(sparkle: SparkleUpdateStatus, modelUpdates: Int) -> Status? {
        switch sparkle {
        case .available:
            return Status(state: .available, destination: .about)
        case .downloaded:
            return Status(state: .ready, destination: .about)
        case .idle, .checking, .busy, .installing, .upToDate, .disabled, .failed:
            return modelUpdates > 0 ? Status(state: .available, destination: .models) : nil
        }
    }

    /// Whether an app update is waiting, the fact the About tab dot and the Settings row both read.
    static func appUpdatePending(_ status: SparkleUpdateStatus) -> Bool {
        switch status {
        case .available, .downloaded: return true
        case .idle, .checking, .busy, .installing, .upToDate, .disabled, .failed: return false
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
