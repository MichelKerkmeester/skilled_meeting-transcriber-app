// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Status Display
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI
import TranscriberCore

extension MeetingStatus {
    var displayLabel: String {
        switch self {
        case .recording:
            return "Recording"
        case .processing:
            return "Processing"
        case .completed:
            return "Completed"
        case .noteOnly:
            return "Note only"
        case .failed:
            return "Failed"
        }
    }

    /// A meeting that is still starting records nothing, whatever its row says.
    func displayLabel(isStarting: Bool) -> String {
        self == .recording && isStarting ? MeetingStartCopy.startingTitle : displayLabel
    }

    var displayColor: Color {
        switch self {
        case .recording:
            return TranscriberTheme.recording
        case .processing:
            return TranscriberTheme.transcribing
        case .completed:
            return TranscriberTheme.success
        case .noteOnly:
            return TranscriberTheme.textTertiary
        case .failed:
            return TranscriberTheme.recording
        }
    }

    /// Status pill text; `displayColor` remains the dot and tint color.
    var displayTextColor: Color {
        switch self {
        case .recording:
            return TranscriberTheme.destructiveText
        case .processing:
            return TranscriberTheme.warningText
        case .completed:
            return TranscriberTheme.successText
        case .noteOnly:
            return TranscriberTheme.textTertiary
        case .failed:
            return TranscriberTheme.destructiveText
        }
    }
}
