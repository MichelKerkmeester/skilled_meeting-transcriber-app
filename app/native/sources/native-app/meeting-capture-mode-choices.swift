// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Capture Mode Choices
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation
import TranscriberCore

// MARK: - 2. PER-EVENT CHOICES
/// The capture mode picked for one upcoming event, keyed by event id. A choice
/// lives only until the recording it belongs to starts, because the meeting
/// record carries the mode from then on.
struct MeetingCaptureModeChoices: Equatable {
    private(set) var modes: [String: MeetingCaptureMode] = [:]

    func mode(forEventID eventID: String?) -> MeetingCaptureMode? {
        guard let eventID else { return nil }
        return modes[eventID]
    }

    mutating func set(_ mode: MeetingCaptureMode?, forEventID eventID: String?) {
        guard let eventID else { return }
        if let mode {
            modes[eventID] = mode
        } else {
            modes[eventID] = nil
        }
    }

    /// The chosen mode for a starting event, dropped in the same call.
    mutating func consume(forEventID eventID: String?) -> MeetingCaptureMode? {
        guard let eventID, let mode = modes.removeValue(forKey: eventID) else { return nil }
        return mode
    }

    mutating func removeAll() {
        modes.removeAll()
    }

    /// What the mode control reads: the event's own choice, the configured
    /// default resolved against the meeting link, or the manual start mode.
    func resolved(
        forEventID eventID: String?,
        hasMeetingLink: Bool,
        fallback: MeetingCaptureModeDefault
    ) -> MeetingCaptureMode {
        if let chosen = mode(forEventID: eventID) { return chosen }
        guard eventID != nil else { return MeetingCaptureMode.manualStart }
        return fallback.resolve(hasMeetingLink: hasMeetingLink)
    }
}
