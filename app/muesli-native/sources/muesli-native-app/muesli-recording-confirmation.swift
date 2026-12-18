// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Recording Confirmation
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Both recording warnings use AppKit's sheet layout and the same safe keyboard contract.
import AppKit

// MARK: - 1. RECORDING CONFIRMATION
@MainActor
enum MuesliRecordingConfirmation {
    struct Header {
        let title: String
        let message: String
    }

    /// The optional alternative precedes discard. The Stop warning instead has a
    /// disclosure after its destructive action, which opens a separate confirmation.
    enum Actions {
        case stop
        case discard(MeetingDiscardSheet)
    }

    static func make(header: Header, actions: Actions) -> NSAlert {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = header.title
        alert.informativeText = header.message
        let buttons: [NSButton]
        switch actions {
        case .stop:
            buttons = [StopRecordingWarning.cancelTitle, StopRecordingWarning.confirmTitle].map {
                alert.addButton(withTitle: $0)
            }
            let discard = alert.addButton(withTitle: StopRecordingWarning.discardTitle)
            discard.keyEquivalent = ""
            discard.hasDestructiveAction = false
        case .discard(let sheet):
            if sheet.hasWrittenNotes { alert.accessoryView = keepNotesCheckbox() }
            buttons = sheet.buttonTitles.map { alert.addButton(withTitle: $0) }
        }
        // AppKit assigns keys as buttons are added. Set the final roles only once
        // the complete footer exists, including the optional disclosure.
        for button in buttons {
            button.keyEquivalent = ""
            button.keyEquivalentModifierMask = []
            button.hasDestructiveAction = false
        }
        buttons.first?.keyEquivalent = "\r"
        buttons.last?.keyEquivalent = "\u{8}"
        buttons.last?.keyEquivalentModifierMask = [.command]
        buttons.last?.hasDestructiveAction = true
        alert.window.initialFirstResponder = buttons.first
        return alert
    }

    private static func keepNotesCheckbox() -> NSButton {
        let checkbox = NSButton(checkboxWithTitle: MeetingDiscardSheet.keepNotesTitle, target: nil, action: nil)
        checkbox.font = AppFonts.font(size: NSFont.systemFontSize)
        checkbox.state = .off
        checkbox.sizeToFit()
        return checkbox
    }
}
