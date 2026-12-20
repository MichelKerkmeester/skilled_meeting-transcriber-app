// ───────────────────────────────────────────────────────────────
// MODULE: Operator Navigation Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Testing
@testable import MuesliNativeApp

@MainActor
@Suite("Page history routing")
struct PageHistoryRoutingTests {
    private func source(_ name: String) throws -> String {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/muesli-native-app/" + name)
        return try String(contentsOf: url, encoding: .utf8)
    }

    @Test("Mouse button 3 is back, button 4 is forward and every other button is ignored")
    func mouseButtons() {
        #expect(PageHistoryEvent.direction(buttonNumber: 3) == .back)
        #expect(PageHistoryEvent.direction(buttonNumber: 4) == .forward)
        #expect(PageHistoryEvent.direction(buttonNumber: 2) == nil)
        #expect(PageHistoryEvent.direction(buttonNumber: 5) == nil)
        #expect(PageHistoryEvent.direction(buttonNumber: 0) == nil)
    }

    @Test("A trackpad swipe right goes back, a swipe left goes forward and a zero swipe is ignored")
    func swipeDirections() {
        #expect(PageHistoryEvent.direction(swipeDeltaX: -1) == .back)
        #expect(PageHistoryEvent.direction(swipeDeltaX: 1) == .forward)
        #expect(PageHistoryEvent.direction(swipeDeltaX: 0) == nil)
    }

    @Test("The active page resolves from the selected tab and the meetings navigation state")
    func activePage() {
        #expect(PageHistoryPage.resolve(selectedTab: .meetings, navigation: .browser) == .meetingsBrowser)
        #expect(PageHistoryPage.resolve(selectedTab: .meetings, navigation: .document(7)) == .meetingDocument)
        #expect(PageHistoryPage.resolve(selectedTab: .settings, navigation: .browser) == .settings)
        #expect(PageHistoryPage.resolve(selectedTab: .insights, navigation: .browser) == .none)
        #expect(PageHistoryPage.resolve(selectedTab: .people, navigation: .browser) == .none)
        #expect(PageHistoryPage.resolve(selectedTab: .dictations, navigation: .browser) == .none)
    }

    @Test("The browser calls folder back and forward, the document only back and Settings both")
    func pageActions() {
        #expect(PageHistoryRouter.action(direction: .back, page: .meetingsBrowser) == .folderBack)
        #expect(PageHistoryRouter.action(direction: .forward, page: .meetingsBrowser) == .folderForward)
        #expect(PageHistoryRouter.action(direction: .back, page: .meetingDocument) == .meetingBack)
        #expect(PageHistoryRouter.action(direction: .forward, page: .meetingDocument) == nil)
        #expect(PageHistoryRouter.action(direction: .back, page: .settings) == .settingsBack)
        #expect(PageHistoryRouter.action(direction: .forward, page: .settings) == .settingsForward)
        #expect(PageHistoryRouter.action(direction: .back, page: .none) == nil)
        #expect(PageHistoryRouter.action(direction: .forward, page: .none) == nil)
    }

    @Test("Text input, a sheet, an open menu and a window that is not the main one all ignore the event")
    func focusBlockers() {
        #expect(PageHistoryRouter.action(direction: .back, page: .meetingsBrowser,
                                         focus: PageHistoryFocus(hasTextInput: true, hasSheet: false, hasMenu: false)) == nil)
        #expect(PageHistoryRouter.action(direction: .back, page: .meetingsBrowser,
                                         focus: PageHistoryFocus(hasTextInput: false, hasSheet: true, hasMenu: false)) == nil)
        #expect(PageHistoryRouter.action(direction: .back, page: .meetingsBrowser,
                                         focus: PageHistoryFocus(hasTextInput: false, hasSheet: false, hasMenu: true)) == nil)
        #expect(PageHistoryRouter.action(direction: .back, page: .meetingsBrowser, isMainWindowKey: false) == nil)
        #expect(PageHistoryRouter.action(direction: .back, page: .meetingsBrowser) == .folderBack)
        #expect(PageHistoryRouter.blocks(PageHistoryFocus(hasTextInput: false, hasSheet: false, hasMenu: false)) == false)
    }

    @Test("The controller installs one app-level monitor and the pages install none")
    func singleMonitor() throws {
        let controller = try source("muesli-controller.swift")
        #expect(controller.contains("NSEvent.addLocalMonitorForEvents(matching: [.otherMouseDown, .swipe])"))
        #expect(controller.contains("func installPageHistoryMonitor()"))
        #expect(controller.contains("PageHistoryRouter.action("))
        #expect(controller.contains("performPageHistoryAction(action)"))
        #expect(controller.contains("case .folderBack: folderBrowserBack()"))
        #expect(controller.contains("case .folderForward: folderBrowserForward()"))
        #expect(controller.contains("case .meetingBack: backFromMeetingDocument()"))
        let views = try ["meetings-view.swift", "meeting-detail-view.swift", "settings-page.swift", "dashboard-root-view.swift"]
        for view in views {
            let text = try source(view)
            #expect(!text.contains(".otherMouseDown"), "\(view) installs a page-local back monitor")
            #expect(!text.contains(".swipe"), "\(view) installs a page-local swipe monitor")
        }
        let routing = try source("page-history-routing.swift")
        #expect(routing.contains("static let backMouseButton = 3"))
        #expect(routing.contains("static let forwardMouseButton = 4"))
    }
}
