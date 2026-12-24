// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Update Badge
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// The one update badge of the app: a compact 6 point rounded text tag on the accent fill beside
/// the Settings row. It carries no glyph, so the Settings label keeps one line when the badge
/// appears, and pressing it opens the destination its update lives in: About for an app update,
/// the cleanup models for a model update. The label and indicator sizes let the row give the
/// badge less room before its own label could truncate.
struct TranscriberUpdateBadge: View {
    enum Size: Equatable {
        case label
        case indicator
    }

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

    private let modernState: State?
    private let destination: Destination
    private let action: (() -> Void)?
    private let legacyLabel: String?
    private let legacySize: Size?
    private let legacyAccessibilityLabel: String?
    private let legacyAccessibilityValue: String
    @Environment(\.transcriberUpdateBadgeSize) private var environmentSize: TranscriberUpdateBadge.Size

    init(state: State, destination: Destination = .about, action: (() -> Void)? = nil) {
        self.modernState = state
        self.destination = destination
        self.action = action
        self.legacyLabel = nil
        self.legacySize = nil
        self.legacyAccessibilityLabel = nil
        self.legacyAccessibilityValue = ""
    }

    /// The compatibility initializer for callers that hand the badge its word and accessibility
    /// text directly. It draws the same text-only 6 point tag as the state-driven badge.
    init(label: String, symbol: String = "arrow.down", size: Size = .label,
         accessibilityLabel: String, accessibilityValue: String = "") {
        self.modernState = nil
        self.destination = .about
        self.action = nil
        self.legacyLabel = label
        self.legacySize = size
        self.legacyAccessibilityLabel = accessibilityLabel
        self.legacyAccessibilityValue = accessibilityValue
    }

    /// The capsule word. It stays a single word so the badge never wraps beside a row label.
    var label: String {
        if let legacyLabel { return legacyLabel }
        return Self.label(for: modernState ?? .available)
    }

    /// The accessible name names what pressing the badge does, so a screen reader never reads
    /// the capsule word alone.
    var accessibleName: String {
        Self.accessibleName(state: modernState ?? .available, destination: destination)
    }

    var accessibilityLabel: String { legacyAccessibilityLabel ?? accessibleName }

    var accessibilityValue: String { legacyAccessibilityValue }

    var size: Size { legacySize ?? environmentSize }

    var help: String {
        guard let modernState else { return "" }
        return Self.help(state: modernState, destination: destination)
    }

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

        var label: String { TranscriberUpdateBadge.label(for: state) }
        var accessibleName: String { TranscriberUpdateBadge.accessibleName(state: state, destination: destination) }
        var help: String { TranscriberUpdateBadge.help(state: state, destination: destination) }

        /// The Settings section the badge opens for this update.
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
                .buttonStyle(.transcriber(.quiet, compresses: false, extendsHitArea: true))
                .help(help)
                .accessibilityLabel(accessibilityLabel)
            } else {
                capsule
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(accessibilityLabel)
                    .accessibilityValue(accessibilityValue)
            }
        }
        .fixedSize()
    }

    private var capsule: some View {
        Text(label)
            .font(TranscriberTheme.metadata())
            .fontWeight(.medium)
            .lineLimit(1)
            .foregroundStyle(TranscriberTheme.onAccent)
            .padding(.horizontal, size == .indicator ? TranscriberTheme.spacing6 : TranscriberTheme.spacing8)
            .padding(.vertical, TranscriberTheme.spacing4)
            .background(TranscriberTheme.accent,
                        in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
            .contentShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
    }
}

/// The room the Settings row gives its update badge on a given fit attempt.
private struct TranscriberUpdateBadgeSizeKey: EnvironmentKey {
    static let defaultValue: TranscriberUpdateBadge.Size = .label
}

extension EnvironmentValues {
    var transcriberUpdateBadgeSize: TranscriberUpdateBadge.Size {
        get { self[TranscriberUpdateBadgeSizeKey.self] }
        set { self[TranscriberUpdateBadgeSizeKey.self] = newValue }
    }
}
