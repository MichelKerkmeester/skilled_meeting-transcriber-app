// ───────────────────────────────────────────────────────────────
// MODULE: Settings Section Bar
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. BAR VALUE
/// What a Settings section wants to stand in the page's one bar, such as the model count and the
/// download action of Models. The section publishes it and the Settings page draws it.
struct SettingsSectionBar: Equatable {
    enum Command: Equatable {
        case primary, secondary, toastAction, cancel
    }

    struct Button: Equatable {
        var label: String
        var shortcut: TranscriberShortcut?
        var isEnabled = true
    }

    var title: String
    var count: String?
    var primary: Button?
    var secondary: Button?
    var toast: String?
    var toastActionLabel: String?
    /// The section is capturing keys, as Shortcuts does while a new one is pressed. Command-K then
    /// belongs to the capture, so Actions shows no key and Cancel shows instead.
    var isRecordingKeys = false
    /// Runs a press of the page's bar. Closures cannot be compared and an equal bar is not sent
    /// again, so this reads the section's state when it runs instead of holding a copy.
    var perform: @MainActor (Command) -> Void

    static func == (lhs: SettingsSectionBar, rhs: SettingsSectionBar) -> Bool {
        lhs.title == rhs.title && lhs.count == rhs.count
            && lhs.primary == rhs.primary && lhs.secondary == rhs.secondary
            && lhs.toast == rhs.toast && lhs.toastActionLabel == rhs.toastActionLabel
            && lhs.isRecordingKeys == rhs.isRecordingKeys
    }
}

// MARK: - 2. PREFERENCE
struct SettingsSectionBarKey: PreferenceKey {
    static var defaultValue: SettingsSectionBar? { nil }

    /// One section is open at a time. A part without a bar never clears the one its section set.
    static func reduce(value: inout SettingsSectionBar?, nextValue: () -> SettingsSectionBar?) {
        value = nextValue() ?? value
    }
}

extension View {
    /// Hands this section's bar to the Settings page. Nil leaves the page with its own.
    func settingsSectionBar(_ bar: SettingsSectionBar?) -> some View {
        preference(key: SettingsSectionBarKey.self, value: bar)
    }
}
