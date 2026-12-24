// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Recording Confirmation
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Both recording warnings draw our own card as a window sheet and keep one safe keyboard
// contract. The NSAlert still carries the buttons, keys and answers, so every caller and every
// answer stays the same.
import AppKit
import SwiftUI

// MARK: - 1. RECORDING CONFIRMATION
@MainActor
enum TranscriberRecordingConfirmation {
    struct Header {
        let title: String
        let message: String
    }

    /// The optional alternative precedes discard. The Stop warning instead ends on a quiet
    /// discard button, which acts at once and carries no key.
    enum Actions {
        case stop(StopRecordingWarning)
        case discard(MeetingDiscardSheet)
    }

    static func make(header: Header, actions: Actions) -> NSAlert {
        let alert = TranscriberConfirmationAlert()
        alert.content = TranscriberConfirmationContent.make(header: header, actions: actions)
        alert.alertStyle = .warning
        alert.messageText = header.title
        alert.informativeText = header.message
        let buttons: [NSButton]
        switch actions {
        case .stop(let warning):
            buttons = [StopRecordingWarning.cancelTitle, StopRecordingWarning.confirmTitle].map {
                alert.addButton(withTitle: $0)
            }
            let discard = alert.addButton(withTitle: StopRecordingWarning.discardTitle)
            discard.toolTip = warning.discardOutcome
        case .discard(let sheet):
            // Only the live discard offers the keep-notes choice; a processing discard has
            // no live recording choices and never shows the checkbox.
            if sheet.kind == .live, sheet.hasWrittenNotes { alert.accessoryView = keepNotesCheckbox() }
            buttons = sheet.buttonTitles.map { alert.addButton(withTitle: $0) }
        }
        // AppKit assigns keys as buttons are added. Set the final roles only once
        // the complete footer exists, including the quiet discard button.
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

// MARK: - 2. CONTENT
/// What the card says and offers, as plain values so a test can pin each of the three dialogs.
struct TranscriberConfirmationContent: Equatable {
    enum Glyph: Equatable {
        case stop, discard, processing
    }

    enum Role: Equatable {
        case cancel, secondary, destructive, quiet

        /// The key cap the button shows. The keys themselves are bound on the card.
        var keyLabel: String? {
            switch self {
            case .cancel: return TranscriberShortcut.returnKey.label
            case .destructive: return TranscriberShortcut(key: .delete, .command).label
            case .secondary, .quiet: return nil
            }
        }
    }

    struct Choice: Equatable {
        let title: String
        let role: Role
        let response: NSApplication.ModalResponse
        var hint: String? = nil
    }

    let glyph: Glyph
    let title: String
    let meetingName: String?
    let message: String
    let offersKeepNotes: Bool
    let choices: [Choice]
    /// The processing dialog has two choices and puts them in one row.
    let sideBySide: Bool

    /// The line or lines under the keep-notes checkbox, which say what happens either way.
    static func keepNotesOutcome(checked: Bool) -> [String] {
        checked
            ? [MeetingDiscardSheet.checkedNotesOutcome, MeetingDiscardSheet.checkedAudioOutcome]
            : [MeetingDiscardSheet.uncheckedNotesExplanation]
    }

    @MainActor
    static func make(
        header: TranscriberRecordingConfirmation.Header,
        actions: TranscriberRecordingConfirmation.Actions
    ) -> TranscriberConfirmationContent {
        switch actions {
        case .stop(let warning):
            // The Stop warning's message is the meeting's name, a blank line and the sentence.
            let split = header.message.range(of: "\n\n", options: .backwards)
            return TranscriberConfirmationContent(
                glyph: .stop,
                title: header.title,
                meetingName: split.map { String(header.message[..<$0.lowerBound]) },
                message: split.map { String(header.message[$0.upperBound...]) } ?? header.message,
                offersKeepNotes: false,
                choices: [
                    Choice(title: StopRecordingWarning.cancelTitle, role: .cancel, response: .alertFirstButtonReturn),
                    Choice(title: StopRecordingWarning.confirmTitle, role: .destructive,
                           response: .alertSecondButtonReturn),
                    Choice(title: StopRecordingWarning.discardTitle, role: .quiet,
                           response: .alertThirdButtonReturn, hint: warning.discardOutcome),
                ],
                sideBySide: false
            )
        case .discard(let sheet):
            let live = sheet.kind == .live
            var choices = [Choice(title: MeetingDiscardSheet.cancelTitle, role: .cancel,
                                  response: .alertFirstButtonReturn)]
            if live {
                choices.append(Choice(title: MeetingDiscardSheet.processInsteadTitle, role: .secondary,
                                      response: .alertSecondButtonReturn))
                choices.append(Choice(title: MeetingDiscardSheet.discardTitle, role: .destructive,
                                      response: .alertThirdButtonReturn))
            } else {
                choices.append(Choice(title: MeetingDiscardSheet.processingDiscardTitle, role: .destructive,
                                      response: .alertSecondButtonReturn))
            }
            return TranscriberConfirmationContent(
                glyph: live ? .discard : .processing,
                title: header.title,
                // The processing title already names the meeting.
                meetingName: live ? sheet.meetingTitle : nil,
                message: live ? MeetingDiscardSheet.liveMessage : MeetingDiscardSheet.processingMessage,
                offersKeepNotes: live && sheet.hasWrittenNotes,
                choices: choices,
                sideBySide: !live
            )
        }
    }
}

// MARK: - 3. ALERT HOST
/// Shows the card in the alert's own window, so a caller that ends the sheet or watches its
/// parent still works on `alert.window`.
final class TranscriberConfirmationAlert: NSAlert {
    var content: TranscriberConfirmationContent?

    override func beginSheetModal(for sheetWindow: NSWindow,
                                  completionHandler handler: ((NSApplication.ModalResponse) -> Void)? = nil) {
        guard let content else {
            super.beginSheetModal(for: sheetWindow, completionHandler: handler)
            return
        }
        let panel = window
        let checkbox = accessoryView as? NSButton
        let visible = (sheetWindow.screen ?? NSScreen.main)?.visibleFrame
        let width = Self.cardWidth(hostWidth: sheetWindow.frame.width,
                                   hostIsPanel: sheetWindow is NSPanel,
                                   screenWidth: visible?.width ?? .greatestFiniteMagnitude)
        let card = TranscriberConfirmationCard(
            content: content,
            width: width,
            onKeepNotesChange: { checkbox?.state = $0 ? .on : .off },
            onChoose: { [weak panel] response in
                guard let panel, let parent = panel.sheetParent else { return }
                parent.endSheet(panel, returnCode: response)
            }
        )
        var hosting = NSHostingView(rootView: AnyView(card))
        var size = hosting.fittingSize
        let tallest = visible?.height ?? size.height
        if size.height > tallest - TranscriberTheme.spacing32 {
            size.height = tallest - TranscriberTheme.spacing32
            hosting = NSHostingView(rootView: AnyView(ScrollView { card }.frame(width: size.width, height: size.height)))
        }
        panel.appearance = NSAppearance(named: .darkAqua)
        panel.backgroundColor = TranscriberTheme.backgroundRaisedNSColor
        panel.contentView = hosting
        panel.setContentSize(size)
        panel.initialFirstResponder = hosting
        panel.setAccessibilityLabel(content.title)
        sheetWindow.beginSheet(panel) { response in handler?(response) }
    }

    /// The card keeps its own width. Only a normal window at least as wide as the window minimum
    /// holds it in. A panel such as the recording pill can be narrower than one button, and a
    /// sheet may be wider than its host.
    static func cardWidth(hostWidth: CGFloat, hostIsPanel: Bool, screenWidth: CGFloat) -> CGFloat {
        let full = min(rem(TranscriberConfirmationMetrics.width), screenWidth - TranscriberTheme.spacing32)
        guard !hostIsPanel, hostWidth >= rem(DashboardWindowLayout.minimumContentWidth) else { return full }
        return min(full, hostWidth - TranscriberTheme.spacing32)
    }
}

// MARK: - 4. CARD
struct TranscriberConfirmationCard: View {
    let content: TranscriberConfirmationContent
    let width: CGFloat
    /// Only renders set this: the choice drawn with the focus ring, which an offscreen card
    /// never receives. The focus the card takes as it appears stays as it is.
    let drawnFocus: TranscriberConfirmationContent.Role?
    let onKeepNotesChange: (Bool) -> Void
    let onChoose: (NSApplication.ModalResponse) -> Void

    @State private var keepsNotes: Bool
    @FocusState private var focusedChoice: String?

    init(content: TranscriberConfirmationContent,
         width: CGFloat,
         keepsNotes: Bool = false,
         drawnFocus: TranscriberConfirmationContent.Role? = nil,
         onKeepNotesChange: @escaping (Bool) -> Void = { _ in },
         onChoose: @escaping (NSApplication.ModalResponse) -> Void) {
        self.content = content
        self.width = width
        self.drawnFocus = drawnFocus
        self.onKeepNotesChange = onKeepNotesChange
        self.onChoose = onChoose
        _keepsNotes = State(initialValue: keepsNotes)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
            header
            TranscriberDivider(tone: .list)
            // One sentence per line in the card; the alert text keeps its words.
            Text(content.message.replacingOccurrences(of: ". ", with: ".\n"))
                .font(TranscriberTheme.callout())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if content.offersKeepNotes {
                keepNotesChoice
            }
            choiceButtons
                .padding(.top, TranscriberTheme.spacing8)
        }
        .padding(TranscriberTheme.spacing24)
        .frame(width: width, alignment: .leading)
        .background(TranscriberTheme.backgroundRaised,
                    in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerPanel))
        .overlay {
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerPanel)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1)
                .allowsHitTesting(false)
        }
        // Escape cancels as Return does, also where no caller watches for it.
        .background {
            Button(MeetingDiscardSheet.cancelTitle) { onChoose(.alertFirstButtonReturn) }
                .keyboardShortcut(.cancelAction)
                .opacity(0)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .onAppear { focusedChoice = content.choices.first?.title }
    }

    private var header: some View {
        HStack(spacing: TranscriberTheme.spacing12) {
            TranscriberIcon(glyphName, size: TranscriberTheme.glyphLarge)
                .foregroundStyle(content.glyph == .discard
                    ? TranscriberTheme.destructiveText : TranscriberTheme.textSecondary)
                .frame(width: rem(TranscriberConfirmationMetrics.glyphTile),
                       height: rem(TranscriberConfirmationMetrics.glyphTile))
                .background(TranscriberTheme.surfacePrimary,
                            in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                Text(content.title)
                    .font(TranscriberTheme.title3Semibold())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                if let meetingName = content.meetingName {
                    Text(meetingName)
                        .font(TranscriberTheme.captionMedium())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .lineLimit(2)
                }
            }
        }
    }

    private var glyphName: TranscriberPhosphorName {
        switch content.glyph {
        case .stop: return .stop
        case .discard: return .trash
        case .processing: return .arrowClockwise
        }
    }

    private var keepNotesChoice: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
            Toggle(MeetingDiscardSheet.keepNotesTitle, isOn: $keepsNotes)
                .toggleStyle(ZoomedCheckboxStyle(showsLabel: true))
                .font(TranscriberTheme.calloutSemibold())
                .foregroundStyle(TranscriberTheme.textPrimary)
            ForEach(TranscriberConfirmationContent.keepNotesOutcome(checked: keepsNotes), id: \.self) { line in
                Text(line)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, TranscriberTheme.spacing24)
            }
        }
        .onChange(of: keepsNotes) { _, keeps in onKeepNotesChange(keeps) }
    }

    @ViewBuilder
    private var choiceButtons: some View {
        if content.sideBySide {
            HStack(spacing: TranscriberTheme.spacing16) {
                ForEach(content.choices, id: \.title) { choice in
                    choiceButton(choice)
                        .frame(width: choice.role == .cancel
                            ? rem(TranscriberConfirmationMetrics.sideCancelWidth) : nil)
                }
            }
        } else {
            VStack(spacing: TranscriberTheme.spacing16) {
                ForEach(content.choices, id: \.title) { choice in
                    VStack(spacing: TranscriberTheme.spacing4) {
                        choiceButton(choice)
                        if let hint = choice.hint {
                            Text(hint)
                                .font(TranscriberTheme.caption())
                                .foregroundStyle(TranscriberTheme.textTertiary)
                                .frame(maxWidth: .infinity)
                        }
                    }
                }
            }
        }
    }

    private func choiceButton(_ choice: TranscriberConfirmationContent.Choice) -> some View {
        Button { onChoose(choice.response) } label: {
            TranscriberButtonLabel(choice.title)
                .frame(maxWidth: .infinity)
                .overlay(alignment: .trailing) {
                    if let key = choice.role.keyLabel {
                        TranscriberKeyCap(glyph: key)
                            .padding(.trailing, TranscriberTheme.spacing8)
                            .accessibilityHidden(true)
                    }
                }
        }
        .buttonStyle(.transcriber(buttonKind(choice.role), size: .regular))
        .keyboardShortcut(keyboardShortcut(choice.role))
        .focused($focusedChoice, equals: choice.title)
        .transcriberPictureState(drawnFocus == choice.role ? .focused : nil)
    }

    private func buttonKind(_ role: TranscriberConfirmationContent.Role) -> TranscriberButtonStyle.Kind {
        switch role {
        case .cancel, .secondary: return .secondary
        case .destructive: return .destructiveTinted
        case .quiet: return .quiet
        }
    }

    private func keyboardShortcut(_ role: TranscriberConfirmationContent.Role) -> KeyboardShortcut? {
        switch role {
        case .cancel: return .defaultAction
        case .destructive: return KeyboardShortcut(.delete, modifiers: .command)
        case .secondary, .quiet: return nil
        }
    }
}

// MARK: - 5. METRICS
/// The card's lengths in plain points, scaled where they are used.
private enum TranscriberConfirmationMetrics {
    static let width: CGFloat = 520
    static let glyphTile: CGFloat = 36
    static let sideCancelWidth: CGFloat = 160
}
