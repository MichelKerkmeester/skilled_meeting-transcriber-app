// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Capture Mode Choices
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation
import TranscriberCore

// MARK: - 2. PER-EVENT CHOICES
/// The capture mode picked for one upcoming event, under its `CalendarAnswers.key`.
/// A choice lives only until the recording it belongs to starts, because the
/// meeting record carries the mode from then on.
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

    /// Moves each choice to the copy that its meeting is listed as now, given all that each listed
    /// meeting is known by. A calendar that reports a move first puts its own copy in the list.
    mutating func follow(_ entries: [String: Set<String>]) {
        guard !modes.isEmpty else { return }
        for (listed, names) in entries.sorted(by: { $0.key < $1.key }) where modes[listed] == nil {
            guard let former = names.sorted().first(where: { modes[$0] != nil && entries[$0] == nil }) else { continue }
            modes[listed] = modes.removeValue(forKey: former)
        }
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
