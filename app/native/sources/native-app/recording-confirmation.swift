// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Recording Confirmation
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Both recording warnings use AppKit's sheet layout and the same safe keyboard contract.
import AppKit

// MARK: - 1. RECORDING CONFIRMATION
@MainActor
enum TranscriberRecordingConfirmation {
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
            discard.toolTip = StopRecordingWarning.discardHint
        case .discard(let sheet):
            // Only the live discard offers the keep-notes choice; a processing discard has
            // no live recording choices and never shows the checkbox.
            if sheet.kind == .live, sheet.hasWrittenNotes { alert.accessoryView = keepNotesCheckbox() }
            buttons = sheet.buttonTitles.map { alert.addButton(withTitle: $0) }
        }
        // AppKit assigns keys as buttons are added. Set the final roles only once
        // the complete footer exists, including the optional disclosure.
        for button in buttons {
            button.keyEquivalent = ""
            button.keyEquivalentModifierMask = []
            button.hasDestructiveAction = false
        }
        // Cancel always takes Return and Escape. The coral action takes Command-Delete:
        // The Stop warning's confirm and the discard sheet's last button are both destructive.
        buttons.first?.keyEquivalent = "\r"
        let destructive: NSButton?
        switch actions {
        case .stop: destructive = buttons.dropFirst().first
        case .discard: destructive = buttons.last
        }
        destructive?.keyEquivalent = "\u{8}"
        destructive?.keyEquivalentModifierMask = [.command]
        destructive?.hasDestructiveAction = true
        alert.window.initialFirstResponder = buttons.first
        return alert
    }

    private static func keepNotesCheckbox() -> NSButton {
        let checkbox = NSButton(checkboxWithTitle: MeetingDiscardSheet.keepNotesTitle, target: nil, action: nil)
        checkbox.font = AppFonts.font(size: NSFont.systemFontSize)
        checkbox.state = .off
        checkbox.toolTip = MeetingDiscardSheet.uncheckedNotesExplanation
        checkbox.setAccessibilityHelp(MeetingDiscardSheet.uncheckedNotesExplanation + " " + MeetingDiscardSheet.checkedNotesOutcome)
        checkbox.sizeToFit()
        return checkbox
    }
}
