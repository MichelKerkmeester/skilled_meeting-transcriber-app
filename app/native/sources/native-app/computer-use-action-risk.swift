// ───────────────────────────────────────────────────────────────
// MODULE: Computer Use Action Risk
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import ApplicationServices

/// Decides which computer use actions stop before they act. The words are tested against the
/// model's own label and, because a model can leave that out or get it wrong, against the text
/// of the control that would be pressed.
enum ComputerUseActionRisk {
    /// What an app says about one of its controls. The value is left out on purpose, because the
    /// value of a text is its contents, and a click in a letter that holds "send" sends nothing.
    struct Control: Equatable {
        let role: String
        var title = ""
        var description = ""
        var help = ""
    }

    static let pressedRoles: Set<String> = [
        kAXButtonRole as String,
        "AXLink",
        kAXMenuItemRole as String,
    ]

    private static let riskyWords: Set<String> = [
        "archive", "buy", "cancel", "checkout", "confirm", "delete", "discard",
        "pay", "purchase", "remove", "send", "submit", "unsubscribe",
        // The same actions on a Dutch screen, as an order and as a verb.
        "archiveer", "archiveren", "koop", "kopen", "bestel", "bestellen",
        "annuleer", "annuleren", "opzeggen", "afrekenen", "bevestig", "bevestigen",
        "verwijder", "verwijderen", "wis", "wissen", "weggooien", "betaal", "betalen",
        "verzend", "verzenden", "verstuur", "versturen", "stuur", "sturen",
        "indienen", "uitschrijven", "afmelden",
    ]

    /// Command with one of these quits, closes, sends or deletes. Plain Return stays free,
    /// because a run needs it for a new line and for every search.
    private static let riskyCommandKeys: Set<String> = [
        "q", "w", "return", "enter", "delete", "backspace",
    ]

    static func containsRiskyWord(_ text: String) -> Bool {
        !riskyWords.isDisjoint(with: words(text))
    }

    static func isRiskyKey(_ key: String, modifiers: [ComputerUseKeyModifier]) -> Bool {
        modifiers.contains(.command) && riskyCommandKeys.contains(words(key).joined(separator: " "))
    }

    /// `AXConfirm` answers a dialog or a form and `AXDelete` deletes. The other names that start
    /// with AX open, scroll or step. An app names its own actions in words, as in `Name:Archive`.
    static func isRiskyAccessibilityAction(_ name: String) -> Bool {
        if name.hasPrefix("AX") { return ["AXConfirm", "AXDelete"].contains(name) }
        return containsRiskyWord(name)
    }

    /// The risky text of the control a click lands in, or nil. The chain starts at the clicked
    /// element and goes up through its parents, because a click on the word inside a button
    /// presses the button.
    static func riskyText(in chain: [Control]) -> String? {
        guard let control = chain.first(where: { pressedRoles.contains($0.role) }),
              let text = [control.title, control.description, control.help].first(where: containsRiskyWord)
        else { return nil }
        return String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80))
    }

    private static func words(_ text: String) -> [String] {
        text.lowercased()
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
            .map(String.init)
    }
}
