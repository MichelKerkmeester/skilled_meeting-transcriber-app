// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Discard
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Stop and discard: the one name every surface gives it, the confirmation sheet's buttons and
// answers, the order of a meeting's actions in the Meetings panel, and the phase of a stop that
// is still processing, which decides whether a discard can still land. The rules are pure
// values so a test can pin them without a running recording.
import AppKit

// MARK: - 1. NAMES
/// One name for discarding a live recording, in the casing each surface uses: sentence case in
/// the app's own panels, title case in the native menus.
enum MeetingDiscardCopy {
    static let panelTitle = "Stop and discard…"
    static let processingPanelTitle = "Discard and stop processing…"
    static let menuTitle = "Stop and Discard Recording…"
    static let processingMenuTitle = "Discard and Stop Processing…"
    static let symbol = "xmark.bin"
    /// What the notch, the floating pill and the meeting page header button say on hover.
    static let help = "Stop and discard…"
    static let accessibilityLabel = "Stop and discard"
}

/// The question before a saved meeting is deleted. It names the meeting on every surface, so a
/// delete aimed at another row than the one meant shows before anything is lost.
enum MeetingDeleteCopy {
    static let title = "Delete Meeting"
    static let button = "Delete"

    static func message(meetingTitle: String) -> String {
        let name = meetingTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let subject = name.isEmpty ? "this untitled meeting" : "\u{201C}\(name)\u{201D}"
        return "Are you sure you want to delete \(subject)? Saved notes, transcript, and any retained recording will be removed."
    }
}

// MARK: - 2. CONFIRMATION SHEET
/// The sheet every discard path opens. Cancel answers Return, so a stray Return never discards.
/// The destructive button comes last and needs Command-Delete, the key the Stop warning uses.
struct MeetingDiscardSheet: Equatable {
    enum Kind: Equatable {
        /// The recording is still capturing: discarding stops it and processes nothing.
        case live
        /// A plain Stop already started processing: discarding stops it before notes are saved.
        case processing
    }

    let kind: Kind
    let meetingTitle: String
    /// The person typed notes during the meeting, so the sheet offers to keep them.
    var hasWrittenNotes = false

    static let cancelTitle = "Cancel"
    static let processInsteadTitle = "Stop and process instead"
    static let discardTitle = "Stop and discard"
    static let processingDiscardTitle = "Discard and stop processing"
    static let keepNotesTitle = "Keep my written notes as a note-only meeting"
    static let liveTitle = "Stop and discard?"
    static let liveMessage = "Audio and the live transcript will be deleted permanently. We\u{2019}ll skip the summary, notes export and meeting hook."
    static let processingMessage = "Processing will stop before notes are saved. Audio and transcript will be deleted permanently."
    static let uncheckedNotesExplanation = "Unchecked, your written notes will also be deleted."
    static let checkedNotesOutcome = "Your written notes will stay in Meetings."
    static let checkedAudioOutcome = "Audio and the live transcript will still be deleted."
    static let footerHint = "Return and Escape cancel. Command Delete activates the coral action in the current sheet."

    var title: String {
        switch kind {
        case .live: return Self.liveTitle
        case .processing: return "Discard \u{201C}\(meetingTitle)\u{201D}?"
        }
    }

    var message: String {
        switch kind {
        case .live:
            let notes = hasWrittenNotes ? " \(Self.uncheckedNotesExplanation)" : ""
            return "\(meetingTitle)\n\n\(Self.liveMessage)\(notes)"
        case .processing:
            return "\(meetingTitle)\n\n\(Self.processingMessage)"
        }
    }

    /// The buttons in the order the sheet adds them: Cancel first so it takes Return, the
    /// destructive button last.
    var buttonTitles: [String] {
        switch kind {
        case .live: return [Self.cancelTitle, Self.processInsteadTitle, Self.discardTitle]
        case .processing: return [Self.cancelTitle, Self.processingDiscardTitle]
        }
    }

    /// What the person chose. Escape and Return end the sheet on its first button.
    func answer(for response: NSApplication.ModalResponse) -> MeetingDiscardAnswer {
        switch (kind, response) {
        case (.live, .alertSecondButtonReturn): return .processInstead
        case (.live, .alertThirdButtonReturn): return .discard
        case (.processing, .alertSecondButtonReturn): return .discard
        default: return .cancel
        }
    }
}

/// The answer to a discard sheet.
enum MeetingDiscardAnswer: Equatable {
    case cancel
    /// Stop the recording the usual way, with processing, as plain Stop does.
    case processInstead
    case discard
}

// MARK: - 3. STOP PHASE
/// Where a confirmed Stop is on its way to a saved meeting. A discard can land only while the
/// stop is processing. The persist gate and a discard request both run on the main actor, so a
/// discard can never fall between the gate's check and the save.
enum MeetingStopPhase: Equatable {
    case processing(MeetingProcessingStage)
    case discardRequested
    case committed

    /// A discard is still possible: nothing has been saved yet.
    var acceptsDiscard: Bool {
        if case .processing = self { return true }
        return false
    }

    /// Asks to discard. Refused once the meeting is saved or a discard is already asked for.
    @discardableResult
    mutating func requestDiscard() -> Bool {
        guard acceptsDiscard else { return false }
        self = .discardRequested
        return true
    }

    /// Follows the stop's progress while it is processing. A requested discard or a saved
    /// meeting keeps its phase.
    mutating func advance(to stage: MeetingProcessingStage) {
        guard acceptsDiscard else { return }
        self = .processing(stage)
    }

    /// The last step before the meeting is saved: throws when a discard was asked for, and
    /// otherwise commits so no later discard is accepted.
    mutating func passPersistGate() throws {
        if self == .discardRequested { throw MeetingLifecycleError.discardedDuringProcessing }
        self = .committed
    }
}

// MARK: - 4. MEETINGS PANEL ORDER
/// The order of one meeting's actions in the Meetings panel and its context menu: go to the
/// meeting, the recording with Stop first, organize, and the destructive rows last and apart,
/// so a slip from Stop lands on Pause or a separator and never on discard.
enum MeetingsMeetingActionLayout {
    struct Section: Equatable {
        let id: String
        let actionIDs: [String]
    }

    static func sections(isLive: Bool, hasCaptureMode: Bool, canDiscardProcessing: Bool) -> [Section] {
        var sections = [Section(id: "meeting", actionIDs: ["open", "copy-summary"])]
        if isLive {
            sections.append(Section(id: "recording",
                                    actionIDs: ["stop", "pause"] + (hasCaptureMode ? ["capture-mode"] : [])))
        }
        sections.append(Section(id: "organize", actionIDs: ["rename", "move", "edit-people"]))
        var destructive: [String] = []
        if isLive {
            destructive.append("discard")
        } else if canDiscardProcessing {
            destructive.append("discard-processing")
        }
        destructive.append("delete")
        sections.append(Section(id: "delete", actionIDs: destructive))
        return sections
    }

    static func title(of sectionID: String) -> String? {
        switch sectionID {
        case "recording": return "Recording"
        case "organize": return "Organize"
        case "delete": return "Delete"
        default: return nil
        }
    }
}
