// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Search Bar
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The one search bar of every list screen and of the global search panel: a bare field behind a
// magnifying glass, a clear button while it holds text, an optional gray count and the screen's
// scope chip, with the same focus, clear and Escape rules everywhere.
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI

// MARK: - 2. ESCAPE
enum MuesliSearchFieldLogic {
    enum EscapeOutcome: Equatable {
        /// Empty the field and keep the caret in it.
        case clear
        /// Give the keyboard back to the list, so the arrows and shortcuts reach it.
        case release
    }

    /// Escape first empties a field that holds text, and only an empty field lets go of the caret.
    static func escape(text: String) -> EscapeOutcome {
        text.isEmpty ? .release : .clear
    }

    /// The clear button shows only while the field holds text, spaces included, since they
    /// still narrow some lists.
    static func showsClearButton(text: String) -> Bool {
        !text.isEmpty
    }

    /// What the clear button leaves: an empty query, so the list shows everything again, with the
    /// caret still in the field, the same as the first Escape.
    static func cleared() -> (text: String, keepsFocus: Bool) {
        ("", true)
    }

    /// Whether the field editor is composing text through an input method, when a key belongs to
    /// the composition and never to the list.
    @MainActor static func isComposing(in window: NSWindow?) -> Bool {
        (window?.firstResponder as? NSTextView)?.hasMarkedText() == true
    }
}

// MARK: - 3. MATCH COUNT
/// How often a search matches in one item, as the gray accessory of its row: "1 match", "50 matches".
enum MuesliMatchCount {
    static func label(_ count: Int) -> String {
        count == 1 ? "1 match" : "\(count) matches"
    }

    /// The bar's gray total while a search lists counted items: every match of the listed items,
    /// or nil when nothing was counted.
    static func total(_ counts: some Sequence<Int>) -> String? {
        let sum = counts.reduce(0, +)
        return sum > 0 ? label(sum) : nil
    }

    /// The accessory for `count`, or nil when the item was not counted or matched nowhere countable.
    static func accessory(_ count: Int?) -> MuesliListAccessory? {
        guard let count, count > 0 else { return nil }
        return .text(label(count))
    }

    /// The position counter of a stepped search, such as a transcript find bar: `2 of 4` for the
    /// second of four matches and `No matches` when the query matches nothing.
    static func findPosition(_ index: Int?, count: Int) -> String {
        guard count > 0 else { return "No matches" }
        let position = min(max((index ?? 0) + 1, 1), count)
        return "\(position) of \(count)"
    }
}

// MARK: - 3b. PRESET SEARCH
/// A search a list starts with. The app never sets one; the screenshot reference sets one to
/// draw a searched list.
private struct MuesliPresetSearchKey: EnvironmentKey {
    static let defaultValue: String? = nil
}

extension EnvironmentValues {
    var muesliPresetSearch: String? {
        get { self[MuesliPresetSearchKey.self] }
        set { self[MuesliPresetSearchKey.self] = newValue }
    }
}

// MARK: - 4. SEARCH FIELD
/// A search field drawn bare at the list's 14 point size behind a magnifying glass, with a clear
/// button at its trailing edge while it holds text. Focus shows only the caret: no focus ring and
/// no border of any color. Escape empties the field, then gives the keyboard back. A screen that
/// must keep the keyboard, such as a floating panel, takes Tab with `onTab`.
struct MuesliSearchField: View {
    let placeholder: String
    @Binding var text: String
    var isFocused: FocusState<Bool>.Binding
    var accessibilityLabel: String?
    var accessibilityIdentifier: String?
    var onSubmit: (() -> Void)?
    var onTab: (() -> Void)?
    /// Runs in place of letting go of the caret when Escape reaches an empty field, for a field
    /// whose second Escape closes its window, as the Settings window's search does.
    var onEmptyEscape: (() -> Void)?

    init(
        _ placeholder: String,
        text: Binding<String>,
        isFocused: FocusState<Bool>.Binding,
        accessibilityLabel: String? = nil,
        accessibilityIdentifier: String? = nil,
        onSubmit: (() -> Void)? = nil,
        onTab: (() -> Void)? = nil,
        onEmptyEscape: (() -> Void)? = nil
    ) {
        self.placeholder = placeholder
        _text = text
        self.isFocused = isFocused
        self.accessibilityLabel = accessibilityLabel
        self.accessibilityIdentifier = accessibilityIdentifier
        self.onSubmit = onSubmit
        self.onTab = onTab
        self.onEmptyEscape = onEmptyEscape
    }

    var body: some View {
        HStack(spacing: rem(6)) {
            TextField("", text: $text)
                .textFieldStyle(.plain)
                .focused(isFocused)
                .focusEffectDisabled()
                .accessibilityIdentifier(accessibilityIdentifier ?? "")
                .muesliField(placeholder, value: text, isFocused: isFocused.wrappedValue,
                             leadingSymbol: "magnifyingglass", font: MuesliTheme.font(size: 14),
                             accessibilityLabel: accessibilityLabel, chrome: .bare)
                .background(MuesliCaretAtEndOnFocus(isFocused: isFocused.wrappedValue).accessibilityHidden(true))
                .onSubmit { onSubmit?() }
                .onExitCommand {
                    switch MuesliSearchFieldLogic.escape(text: text) {
                    case .clear: text = ""
                    case .release:
                        if let onEmptyEscape { onEmptyEscape() } else { isFocused.wrappedValue = false }
                    }
                }
                .onKeyPress(keys: [.tab, KeyEquivalent("\u{19}")]) { _ in
                    guard let onTab else { return .ignored }
                    onTab()
                    return .handled
                }
            if MuesliSearchFieldLogic.showsClearButton(text: text) {
                MuesliSearchClearButton(action: clear)
            }
        }
    }

    private func clear() {
        let cleared = MuesliSearchFieldLogic.cleared()
        text = cleared.text
        if cleared.keepsFocus { isFocused.wrappedValue = true }
    }
}

/// The x at the trailing edge of a search field: a gray circled cross that brightens under the
/// pointer. It never takes the keyboard, so Tab and the caret stay in the field.
private struct MuesliSearchClearButton: View {
    let action: () -> Void
    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            MuesliIcon(.xCircle, size: MuesliTheme.glyphMedium, weight: .state)
                .foregroundStyle(isHovering ? MuesliTheme.textSecondary : MuesliTheme.listAsh)
                .frame(width: rem(20), height: rem(20))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusable(false)
        .onHover { isHovering = $0 }
        .help("Clear search")
        .accessibilityLabel("Clear search")
        .accessibilityIdentifier("search.clear")
    }
}

/// AppKit selects all of a field's text when the field takes the keyboard with text in it. A
/// search field shows only its caret instead, so for a moment after it takes focus a selection
/// of the whole text collapses to a caret at the end. A selection made later, such as Command-A,
/// is left alone. The native field and its field editor also lose the system focus ring, so an
/// active search field never draws a ring or border of any color, in a key window or not.
private struct MuesliCaretAtEndOnFocus: NSViewRepresentable {
    let isFocused: Bool
    /// How long after focus arrives an automatic select-all still counts as AppKit's.
    static let window: TimeInterval = 0.5

    final class Coordinator {
        var focusedAt: Date?
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSView { NSView() }

    func updateNSView(_ view: NSView, context: Context) {
        let coordinator = context.coordinator
        guard isFocused else { coordinator.focusedAt = nil; return }
        DispatchQueue.main.async { [weak view] in
            guard let editor = view?.window?.firstResponder as? NSTextView, editor.isFieldEditor else { return }
            editor.focusRingType = .none
            (editor.delegate as? NSView)?.focusRingType = .none
        }
        if coordinator.focusedAt == nil { coordinator.focusedAt = Date() }
        guard let focusedAt = coordinator.focusedAt else { return }
        for delay in [0.0, 0.1, 0.25] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak view] in
                guard Date().timeIntervalSince(focusedAt) < Self.window,
                      let editor = view?.window?.firstResponder as? NSTextView, editor.isFieldEditor else { return }
                let length = (editor.string as NSString).length
                if length > 0, editor.selectedRange() == NSRange(location: 0, length: length) {
                    editor.setSelectedRange(NSRange(location: length, length: 0))
                }
            }
        }
    }
}

// MARK: - 5. SEARCH BAR
/// The top line of a list screen: the search field, a gray count when one is given, and the
/// screen's accessory, usually its scope chip, on one 48 point line with a hairline under it.
struct MuesliSearchBar<Accessory: View>: View {
    let placeholder: String
    @Binding var text: String
    var isFocused: FocusState<Bool>.Binding
    var count: String?
    var accessibilityLabel: String?
    var accessibilityIdentifier: String?
    var dragsWindow: Bool
    var onSubmit: (() -> Void)?
    var onTab: (() -> Void)?
    let accessory: Accessory

    init(
        _ placeholder: String,
        text: Binding<String>,
        isFocused: FocusState<Bool>.Binding,
        count: String? = nil,
        accessibilityLabel: String? = nil,
        accessibilityIdentifier: String? = nil,
        dragsWindow: Bool = true,
        onSubmit: (() -> Void)? = nil,
        onTab: (() -> Void)? = nil,
        @ViewBuilder accessory: () -> Accessory
    ) {
        self.placeholder = placeholder
        _text = text
        self.isFocused = isFocused
        self.count = count
        self.accessibilityLabel = accessibilityLabel
        self.accessibilityIdentifier = accessibilityIdentifier
        self.dragsWindow = dragsWindow
        self.onSubmit = onSubmit
        self.onTab = onTab
        self.accessory = accessory()
    }

    var body: some View {
        HStack(spacing: rem(10)) {
            MuesliSearchField(placeholder, text: $text, isFocused: isFocused,
                              accessibilityLabel: accessibilityLabel,
                              accessibilityIdentifier: accessibilityIdentifier, onSubmit: onSubmit, onTab: onTab)
            if let count {
                Text(count)
                    .font(MuesliTheme.font(size: 12))
                    .foregroundStyle(MuesliTheme.listAsh)
                    .monospacedDigit()
                    .lineLimit(1)
                    .fixedSize()
            }
            accessory
        }
        .muesliListSearchBar(dragsWindow: dragsWindow)
    }
}

extension MuesliSearchBar where Accessory == EmptyView {
    init(
        _ placeholder: String,
        text: Binding<String>,
        isFocused: FocusState<Bool>.Binding,
        count: String? = nil,
        accessibilityLabel: String? = nil,
        accessibilityIdentifier: String? = nil,
        dragsWindow: Bool = true,
        onSubmit: (() -> Void)? = nil
    ) {
        self.init(placeholder, text: text, isFocused: isFocused, count: count,
                  accessibilityLabel: accessibilityLabel, accessibilityIdentifier: accessibilityIdentifier,
                  dragsWindow: dragsWindow, onSubmit: onSubmit) { EmptyView() }
    }
}
