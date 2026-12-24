// ───────────────────────────────────────────────────────────────
// MODULE: Today Card Action
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The action a Today card's footer row runs, which click target owns it and the warning that
// stands before a live recording is finalized. The rules are pure values so a test can pin
// every card state and keep the row, the capture mode control and the card body apart.
import Foundation

// MARK: - 1. ROW ACTION
/// What a Today card's footer row does when it is clicked.
enum TodayCardAction: Equatable {
    case stop
    case join(MeetingJoinDefaultAction)
    case addToMeetings
    case none
}

/// Everything one footer row draws and announces, resolved together so its label, key cap and
/// action cannot disagree.
struct TodayCardRowAction: Equatable {
    let action: TodayCardAction
    let label: String
    let shortcut: TranscriberShortcut
    let spokenShortcut: String

    /// The one VoiceOver name for the card's action, with the shortcut read in words.
    var accessibilityName: String {
        switch action {
        case .stop: return "Stop recording, \(spokenShortcut)"
        case .join, .addToMeetings: return "\(label), \(spokenShortcut)"
        case .none: return label
        }
    }

    /// The tooltip of the row: the action and its shortcut in words.
    var helpText: String {
        switch action {
        case .stop: return "Stop recording (\(spokenShortcut))"
        case .join, .addToMeetings: return "\(label) (\(spokenShortcut))"
        case .none: return label
        }
    }

    static let stop = TodayCardRowAction(action: .stop, label: "Stop",
                                         shortcut: MeetingsBottomEdge.stopShortcut,
                                         spokenShortcut: "Command-period")
    static let none = TodayCardRowAction(action: .none, label: "", shortcut: .returnKey, spokenShortcut: "")
}

/// The last join activation of one calendar event, so a double click on the row or Return does
/// not open the same call twice.
struct TodayCardJoinActivation: Equatable {
    let eventID: String
    let at: Date
}

/// Resolves the footer row action for a card state. Upcoming cards reuse `TodayEventPrimary` so
/// the row and the Return action name the same thing; a recorded card has no row action.
enum TodayCardActionLogic {
    static func resolve(
        kind: TodayCard.Kind,
        hasMeetingURL: Bool,
        joinDefault: MeetingJoinDefaultAction,
        isRecordingBusy: Bool
    ) -> TodayCardRowAction {
        switch kind {
        case .live:
            return .stop
        case .upcoming:
            let primary = TodayEventPrimary.resolve(
                hasMeetingURL: hasMeetingURL,
                joinDefault: joinDefault,
                isRecordingBusy: isRecordingBusy
            )
            switch primary {
            case .join(let action):
                return TodayCardRowAction(action: .join(action), label: primary.label,
                                          shortcut: .returnKey, spokenShortcut: "Return")
            case .addToMeetings:
                return TodayCardRowAction(action: .addToMeetings, label: primary.label,
                                          shortcut: .returnKey, spokenShortcut: "Return")
            }
        case .recorded:
            return .none
        }
    }

    /// Whether a join for this event may run: a second activation of the same event inside the
    /// double-click interval is ignored so a double click opens the call once.
    static func allowsJoinActivation(
        _ previous: TodayCardJoinActivation?,
        eventID: String,
        now: Date,
        interval: TimeInterval
    ) -> Bool {
        guard let previous, previous.eventID == eventID else { return true }
        return now.timeIntervalSince(previous.at) >= interval
    }

    /// Return runs the selected card, so only that card shows its Return key cap; with nothing
    /// selected, the next upcoming card shows it instead.
    static func showsReturnShortcut(
        on cardID: TodayCardID,
        selection: TodayCardID?,
        nextCardID: TodayCardID?
    ) -> Bool {
        if let selection { return selection == cardID }
        return nextCardID == cardID
    }
}

// MARK: - 2. HIT ROUTING
/// The parts of a Today card that can be clicked without overlapping each other.
enum TodayCardHitTarget: Equatable {
    case actionRow
    case captureMode
    case body
}

/// What a click on a Today card does: run the row action, switch the capture mode or select the
/// card. Only the action row can ever run an action, so a body click cannot stop or join.
enum TodayCardHitRouting {
    enum Outcome: Equatable {
        case run(TodayCardAction)
        case switchCaptureMode
        case select
    }

    static func resolve(target: TodayCardHitTarget, rowAction: TodayCardRowAction) -> Outcome {
        switch target {
        case .actionRow:
            return rowAction.action == .none ? .select : .run(rowAction.action)
        case .captureMode:
            return .switchCaptureMode
        case .body:
            return .select
        }
    }
}

// MARK: - 3. STOP WARNING
/// The answer to the warning shown before a live recording is finalized.
enum StopRecordingConfirmation: Equatable {
    case cancel
    case confirm
    /// Throw the recording away instead of processing it. The Stop question was the question,
    /// so nothing asks again.
    case discard
}

/// The warning before a stop: the title, the meeting it names and the consequence.
struct StopRecordingWarning: Equatable {
    let meetingTitle: String
    /// Notes typed during the meeting outlive a discard from here, which has no box to ask about them.
    var hasWrittenNotes = false

    static let title = "Stop recording?"
    static let confirmTitle = "Stop and process"
    static let cancelTitle = "Cancel"
    static let discardTitle = "Discard recording"
    static let discardHint = "Deletes the audio and the live transcript."
    static let keptNotesHint = "Your written notes stay in Meetings."
    static let bodyLine = "Recording will end and processing will begin."
    static let resumeNote = "You can\u{2019}t resume this recording."

    /// What the discard button deletes, and that typed notes stay.
    var discardOutcome: String {
        hasWrittenNotes ? "\(Self.discardHint) \(Self.keptNotesHint)" : Self.discardHint
    }

    var message: String {
        "\(meetingTitle)\n\n\(Self.bodyLine) \(Self.resumeNote)"
    }
}

/// Answers a stop warning: a cancel changes nothing, a confirm stops the recording once and
/// a discard throws it away once.
struct StopRecordingWarningPresenter {
    let stopMeetingRecording: () -> Void
    var discardMeetingRecording: () -> Void = {}

    func respond(_ confirmation: StopRecordingConfirmation) {
        switch confirmation {
        case .cancel: return
        case .confirm: stopMeetingRecording()
        case .discard: discardMeetingRecording()
        }
    }
}
