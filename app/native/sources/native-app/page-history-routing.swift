// ───────────────────────────────────────────────────────────────
// MODULE: Page History Routing
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The pure routing behind the mouse back and forward buttons and the swipe gesture. One
// app-level monitor translates the event and asks this router what it means, so every page
// shares one table and no page carries its own monitor.
import AppKit
import Foundation

// MARK: - 1. DIRECTION
enum PageHistoryDirection: Equatable, Sendable {
    case back, forward
}

// MARK: - 2. EVENT TRANSLATION
/// The two ways a press arrives: a side button as itself, or the swipe that a trackpad and many
/// mouse drivers send in its place.
enum PageHistorySource: Equatable, Sendable {
    case button(Int)
    case swipe(deltaX: CGFloat)
}

enum PageHistoryEvent {
    static let backMouseButton = 3
    static let forwardMouseButton = 4

    static func source(of event: NSEvent) -> PageHistorySource? {
        switch event.type {
        case .otherMouseDown: return .button(event.buttonNumber)
        case .swipe: return .swipe(deltaX: event.deltaX)
        default: return nil
        }
    }

    static func direction(of source: PageHistorySource) -> PageHistoryDirection? {
        switch source {
        case .button(let number): return direction(buttonNumber: number)
        case .swipe(let deltaX): return direction(swipeDeltaX: deltaX)
        }
    }

    /// Mouse button 3 is back and button 4 is forward, as on a browser mouse.
    static func direction(buttonNumber: Int) -> PageHistoryDirection? {
        switch buttonNumber {
        case backMouseButton: return .back
        case forwardMouseButton: return .forward
        default: return nil
        }
    }

    /// AppKit reports a swipe to the left as a positive `deltaX` and a swipe to the right as a
    /// negative one (NSEvent.h). Browsers take the swipe to the left as back, and mouse drivers
    /// send that swipe for the back button, so the app follows them. A swipe up or down has no
    /// horizontal delta. Sideways scrolling sends scroll events and never a swipe.
    static func direction(swipeDeltaX: CGFloat) -> PageHistoryDirection? {
        if swipeDeltaX > 0 { return .back }
        if swipeDeltaX < 0 { return .forward }
        return nil
    }
}

// MARK: - 3. ACTIVE PAGE
/// Settings steps its own sections. Every other page is one visit of the app-wide page history.
enum PageHistoryPage: Equatable, Sendable {
    case visit
    case settings

    static func resolve(selectedTab: DashboardTab) -> PageHistoryPage {
        selectedTab == .settings ? .settings : .visit
    }
}

// MARK: - 4. ACTION
enum PageHistoryAction: Equatable, Sendable {
    case pageBack, pageForward, settingsBack, settingsForward
}

/// What lies over the page when a press arrives. A text field with the cursor is not among
/// them: a browser goes back from a field too, and the edit is kept on the way.
struct PageHistoryFocus: Equatable, Sendable {
    var hasSheet: Bool
    var hasMenu: Bool

    static let clear = PageHistoryFocus(hasSheet: false, hasMenu: false)
}

enum PageHistoryOutcome: Equatable, Sendable {
    /// The press belongs to someone else and goes on unchanged.
    case pass
    /// The press closes the open menu and steps nowhere.
    case closeMenu
    case step(PageHistoryAction)
}

enum PageHistoryRouter {
    /// What one back or forward press means. `isOverMainWindow` covers the window itself and
    /// the panels that hang from it. A sheet or a cover keeps the page still.
    static func outcome(
        direction: PageHistoryDirection,
        page: PageHistoryPage,
        focus: PageHistoryFocus = .clear,
        isOverMainWindow: Bool = true
    ) -> PageHistoryOutcome {
        guard isOverMainWindow, !focus.hasSheet else { return .pass }
        if focus.hasMenu { return .closeMenu }
        switch page {
        case .visit:
            return .step(direction == .back ? .pageBack : .pageForward)
        case .settings:
            return .step(direction == .back ? .settingsBack : .settingsForward)
        }
    }
}
