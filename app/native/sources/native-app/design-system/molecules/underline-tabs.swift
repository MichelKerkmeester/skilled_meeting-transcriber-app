// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Underline Tabs
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// The tabs keyboard, written once as pure rules so a test reaches it without a window: Left and
/// Right move and open the previous or next tab and wrap at the ends, as React Aria's tabs do,
/// and Home and End jump to the first and last tab.
enum TranscriberUnderlineTabsLogic {
    enum Key: Equatable { case previous, next, first, last }

    static func moved(from index: Int, count: Int, key: Key) -> Int {
        guard count > 0 else { return 0 }
        let current = min(max(index, 0), count - 1)
        switch key {
        case .previous: return (current - 1 + count) % count
        case .next: return (current + 1) % count
        case .first: return 0
        case .last: return count - 1
        }
    }

    /// The tab a key opens, or nil when the key is not a tab key.
    static func target<Option: Hashable>(_ key: Key, from selection: Option, in options: [Option]) -> Option? {
        guard !options.isEmpty else { return nil }
        let index = options.firstIndex(of: selection) ?? 0
        return options[moved(from: index, count: options.count, key: key)]
    }
}

/// Tabs over a document, in Raycast's ghost link treatment: 14 point labels in Ash that turn
/// white under the pointer, the selected tab white with a 2 point Mist rule under it,
/// all over one list hairline. Each tab may carry its key cap, and its tooltip names the key too.
struct TranscriberUnderlineTabs<Option: Hashable>: View {
    let options: [Option]
    @Binding var selection: Option
    let accessibilityLabel: String
    let title: (Option) -> String
    var shortcut: (Option) -> TranscriberShortcut? = { _ in nil }
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(alignment: .bottom, spacing: rem(TranscriberUnderlineTabMetrics.spacing)) {
            ForEach(options, id: \.self) { option in
                TranscriberUnderlineTab(
                    name: title(option),
                    shortcut: shortcut(option),
                    isSelected: selection == option
                ) {
                    selection = option
                }
            }
            Spacer(minLength: 0)
        }
        .frame(minHeight: rem(TranscriberUnderlineTabMetrics.height), alignment: .bottom)
        .overlay(alignment: .bottom) {
            Rectangle().fill(TranscriberTheme.listHairline).frame(height: 1).allowsHitTesting(false)
        }
        .focusable()
        .focused($isFocused)
        .focusEffectDisabled()
        .onKeyPress(.leftArrow) { move(.previous) }
        .onKeyPress(.rightArrow) { move(.next) }
        .onKeyPress(.home) { move(.first) }
        .onKeyPress(.end) { move(.last) }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityLabel)
    }

    private func move(_ key: TranscriberUnderlineTabsLogic.Key) -> KeyPress.Result {
        guard let target = TranscriberUnderlineTabsLogic.target(key, from: selection, in: options) else { return .ignored }
        selection = target
        return .handled
    }
}

/// The numbers of the tabs, kept apart so the tests read them.
enum TranscriberUnderlineTabMetrics {
    static let labelSize: CGFloat = 14
    static let height: CGFloat = 36
    static let underline: CGFloat = 2
    static let spacing: CGFloat = 20
}

private struct TranscriberUnderlineTab: View {
    let name: String
    let shortcut: TranscriberShortcut?
    let isSelected: Bool
    let action: () -> Void
    @State private var isHovering = false
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            HStack(spacing: TranscriberTheme.spacing8) {
                Text(name)
                    // One weight in both states, so selecting a tab never shifts its neighbours.
                    .font(TranscriberTheme.font(size: TranscriberUnderlineTabMetrics.labelSize, weight: .medium))
                    .foregroundStyle(isSelected || (isHovering && isEnabled) ? TranscriberTheme.textPrimary : TranscriberTheme.listAsh)
                if let shortcut {
                    TranscriberShortcutHint(shortcut: shortcut)
                        .opacity(isSelected ? 1 : 0.7)
                }
            }
            .padding(.bottom, TranscriberUnderlineTabViewMetrics.labelBottomInset)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(isSelected ? TranscriberTheme.accent : Color.clear)
                    .frame(height: rem(TranscriberUnderlineTabMetrics.underline))
                    .allowsHitTesting(false)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(TranscriberUnderlineTabButtonStyle())
        .opacity(isEnabled ? 1 : 0.5)
        .onHover { isHovering = $0 }
        .help(shortcut.map { "\(name) (\($0.label))" } ?? name)
        .accessibilityLabel(name)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

// MARK: - TRANSCRIBER UNDERLINE TAB VIEW METRICS
/// Local inset under a tab label. The theme applies the window zoom when it reads a length.
private enum TranscriberUnderlineTabViewMetrics {
    static var labelBottomInset: CGFloat { rem(9) }
}
