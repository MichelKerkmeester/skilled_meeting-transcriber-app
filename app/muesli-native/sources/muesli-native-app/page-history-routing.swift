// ───────────────────────────────────────────────────────────────
// MODULE: Page History Routing
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The pure routing behind the mouse back and forward buttons and the trackpad swipe. One
// app-level monitor translates the event and asks this router which page action it means, so
// every page shares one table and no page carries its own monitor.
import AppKit
import Foundation

// MARK: - 1. DIRECTION
enum PageHistoryDirection: Equatable, Sendable {
    case back, forward
}

// MARK: - 2. EVENT TRANSLATION
enum PageHistoryEvent {
    static let backMouseButton = 3
    static let forwardMouseButton = 4

    /// Mouse button 3 is back and button 4 is forward, as on a browser mouse.
    static func direction(buttonNumber: Int) -> PageHistoryDirection? {
        switch buttonNumber {
        case backMouseButton: return .back
        case forwardMouseButton: return .forward
        default: return nil
        }
    }

    /// A trackpad swipe reports a negative horizontal delta for the two-finger swipe to the
    /// right that goes back, and a positive delta for the swipe to the left that goes forward.
    static func direction(swipeDeltaX: CGFloat) -> PageHistoryDirection? {
        if swipeDeltaX < 0 { return .back }
        if swipeDeltaX > 0 { return .forward }
        return nil
    }
}

// MARK: - 3. ACTIVE PAGE
enum PageHistoryPage: Equatable, Sendable {
    case meetingsBrowser
    case meetingDocument
    case settings
    case none

    static func resolve(selectedTab: DashboardTab, navigation: MeetingsNavigationState) -> PageHistoryPage {
        switch selectedTab {
        case .meetings:
            if case .document = navigation { return .meetingDocument }
            return .meetingsBrowser
        case .settings:
            return .settings
        default:
            return .none
        }
    }
}

// MARK: - 4. ACTION
enum PageHistoryAction: Equatable, Sendable {
    case folderBack, folderForward, meetingBack, settingsBack, settingsForward
}

/// What keeps a back or forward press from stealing input meant for editing, a sheet or a menu.
struct PageHistoryFocus: Equatable, Sendable {
    var hasTextInput: Bool
    var hasSheet: Bool
    var hasMenu: Bool

    static let clear = PageHistoryFocus(hasTextInput: false, hasSheet: false, hasMenu: false)
}

enum PageHistoryRouter {
    static func blocks(_ focus: PageHistoryFocus) -> Bool {
        focus.hasTextInput || focus.hasSheet || focus.hasMenu
    }

    /// The action one back or forward press means on the active page, or nil when the event
    /// belongs to someone else (another window), a text field, sheet or menu has focus, or the
    /// page has no history in that direction and must do nothing.
    static func action(
        direction: PageHistoryDirection,
        page: PageHistoryPage,
        focus: PageHistoryFocus = .clear,
        isMainWindowKey: Bool = true
    ) -> PageHistoryAction? {
        guard isMainWindowKey, !blocks(focus) else { return nil }
        switch page {
        case .meetingsBrowser:
            return direction == .back ? .folderBack : .folderForward
        case .meetingDocument:
            return direction == .back ? .meetingBack : nil
        case .settings:
            return direction == .back ? .settingsBack : .settingsForward
        case .none:
            return nil
        }
    }
}
