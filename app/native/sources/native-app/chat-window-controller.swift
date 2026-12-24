// ───────────────────────────────────────────────────────────────
// MODULE: Chat Window Controller
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The separate non-modal chat window, one remembered frame and its content. The chat page is
// retired as a destination; this window is the only chat destination, so the library stays
// reachable behind it.
import AppKit
import Foundation
import Observation
import SwiftUI
import TranscriberCore

// MARK: - 1. CHAT MODE
/// The two faces the chat window can show: the meeting chat and the agent terminal. The mode
/// is a plain value so a test reaches it without a window.
enum ChatPageMode: String, CaseIterable, Identifiable {
    case chat
    case terminal

    var id: String { rawValue }

    var label: String {
        switch self {
        case .chat: "Chat"
        case .terminal: "Terminal"
        }
    }

    var symbolName: String {
        switch self {
        case .chat: "bubble.left.and.bubble.right"
        case .terminal: "terminal"
        }
    }
}

/// Which surface hosts MeetingChatView: the floating panel in the lower corner or the separate
/// chat window.
enum ChatPresentationSurface: Equatable {
    case panel
    case window
}

// MARK: - 2. WINDOW FRAME STORE
/// One remembered size and position for the chat window. A saved frame that falls off screen
/// is clamped back into the visible frame; a missing or malformed value falls back to the
/// default narrow window beside the library.
struct ChatWindowFrameStore {
    static let preferenceKey = "chat.window.frame.v1"
    let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load(visible: NSRect, fallback: NSSize) -> NSRect {
        if let raw = defaults.string(forKey: Self.preferenceKey) {
            let frame = NSRectFromString(raw)
            if frame.width >= 1, frame.height >= 1 {
                return Self.clamped(frame, inside: visible)
            }
        }
        return Self.defaultFrame(visible: visible, size: fallback)
    }

    func save(_ frame: NSRect) {
        defaults.set(NSStringFromRect(frame), forKey: Self.preferenceKey)
    }

    static func clamped(_ frame: NSRect, inside visible: NSRect) -> NSRect {
        let width = min(frame.width, visible.width)
        let height = min(frame.height, visible.height)
        let x = min(max(frame.origin.x, visible.minX), visible.maxX - width)
        let y = min(max(frame.origin.y, visible.minY), visible.maxY - height)
        return NSRect(x: x, y: y, width: width, height: height)
    }

    static func defaultFrame(visible: NSRect, size: NSSize) -> NSRect {
        let width = min(size.width, visible.width)
        let height = min(size.height, visible.height)
        let inset = TranscriberTheme.spacing24
        return NSRect(x: visible.maxX - width - inset, y: visible.maxY - height - inset,
                      width: width, height: height)
    }
}

// MARK: - 3. WINDOW MODEL
@MainActor
@Observable
final class ChatWindowModel {
    var mode: ChatPageMode
    var showsSidebar: Bool
    var focusRequest = 0
    var findRequest = 0
    /// True while the chat's find bar is open, so Escape closes it before the window.
    var findIsOpen = false
    var closeFindRequest = 0
    /// Whether the chat settings inspector is open, so Escape closes it before the window.
    var inspectorIsOpen = false
    var closeInspectorRequest = 0

    /// The history sidebar belongs to the meeting chat; the terminal face takes the whole frame.
    var drawsSidebar: Bool { showsSidebar && mode == .chat }

    /// What Escape does in the window, in order: close find, close the chat settings, stop an
    /// answer, close the window.
    enum EscapeAction: Equatable { case closeFind, closeInspector, stopAnswer, closeWindow }

    func escapeAction(isAnswering: Bool) -> EscapeAction {
        if findIsOpen && mode == .chat { return .closeFind }
        if inspectorIsOpen && mode == .chat { return .closeInspector }
        return isAnswering ? .stopAnswer : .closeWindow
    }

    init(mode: ChatPageMode = .chat, showsSidebar: Bool = true) {
        self.mode = mode
        self.showsSidebar = showsSidebar
    }
}

// MARK: - 4. WINDOW CONTENT
/// The chat window's one frame: the history sidebar beside the same header, message views and
/// composer the floating panel draws. The terminal face takes the main column in terminal mode.
struct ChatWindowContent: View {
    let controller: TranscriberController
    let model: ChatWindowModel
    var onClose: () -> Void
    var onToggle: () -> Void

    var body: some View {
        let coordinator = controller.meetingChatCoordinator
        let metrics = ChatPopoverMetrics.live
        GeometryReader { proxy in
            let overlayHidesHistory = metrics.overlayHidesHistory(surface: .window, width: proxy.size.width, inspectorOpen: model.inspectorIsOpen)
            HStack(spacing: 0) {
                if model.drawsSidebar && !overlayHidesHistory {
                    ChatHistorySidebar(
                        coordinator: coordinator,
                        onFocusComposer: {
                            model.mode = .chat
                            model.focusRequest &+= 1
                        },
                        onOpenChat: { model.mode = .chat },
                        onToggleWindow: onToggle
                    )
                    .frame(width: metrics.historyWidth(window: proxy.size.width))
                    Rectangle()
                        .fill(TranscriberTheme.listHairline)
                        .frame(width: TranscriberTheme.hairline)
                        .accessibilityHidden(true)
                }
                Group {
                    if model.mode == .terminal {
                        AgentTerminalScreen(appState: controller.appState, controller: controller)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        MeetingChatView(
                            appState: controller.appState,
                            controller: controller,
                            coordinator: coordinator,
                            docked: true,
                            focusRequest: model.focusRequest,
                            findRequest: model.findRequest,
                            onEscape: onClose,
                            surface: .window,
                            windowSidebarVisible: model.showsSidebar,
                            onWindowSidebarToggle: { model.showsSidebar.toggle() },
                            closeFindRequest: model.closeFindRequest,
                            onFindOpenChange: { model.findIsOpen = $0 },
                            closeInspectorRequest: model.closeInspectorRequest,
                            onInspectorOpenChange: { model.inspectorIsOpen = $0 },
                            hostWidth: proxy.size.width
                        )
                    }
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
        }
        // The whole window drags from any point that is not an interactive control, as the
        // header did: typing, text selection, controls and links keep their own mouse events.
        .background(WindowDragStrip().accessibilityHidden(true))
        .background(TranscriberTheme.backgroundBase)
        .clipShape(RoundedRectangle(cornerRadius: metrics.windowCorner))
        .overlay {
            RoundedRectangle(cornerRadius: metrics.windowCorner)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
                .allowsHitTesting(false)
        }
        // The history rows and the chat's own rows open their item menus in this window.
        .overlay {
            TranscriberItemContextMenuPresenter()
        }
        .transcriberKeyMonitor(isActive: true, editorShortcuts: [ChatPopoverKeys.find, ChatPopoverKeys.toggleWindow]) { command, _ in
            if TranscriberContextMenuCoordinator.isAnyOpen { return false }
            if command == .escape {
                switch model.escapeAction(isAnswering: coordinator.isBusy) {
                case .closeFind: model.closeFindRequest &+= 1
                case .closeInspector: model.closeInspectorRequest &+= 1
                case .stopAnswer: coordinator.stop()
                case .closeWindow: onClose()
                }
                return true
            }
            if command == .shortcut(ChatPopoverKeys.find) { model.findRequest &+= 1; return true }
            if command == .shortcut(ChatPopoverKeys.toggleWindow) { onToggle(); return true }
            return false
        }
    }
}

// MARK: - 5. WINDOW CONTROLLER
/// One non-modal window for both the sidebar Chat item and Command-J. It floats above Skilled Transcriber
/// only: a floating level with hidesOnDeactivate, no full screen mode, never activating another
/// app, and one remembered frame reused on every reopen.
@MainActor
final class ChatWindowController: NSObject, NSWindowDelegate {
    let controller: TranscriberController
    private let frameStore: ChatWindowFrameStore
    private(set) var model = ChatWindowModel()
    private var window: NSWindow?

    var presentationWindow: NSWindow? { window }
    var isShowing: Bool { window?.isVisible == true }

    init(controller: TranscriberController, defaults: UserDefaults = .standard) {
        self.controller = controller
        self.frameStore = ChatWindowFrameStore(defaults: defaults)
        super.init()
    }

    /// Builds the window without showing it.
    func loadWindow() {
        if window == nil { buildWindow() }
    }

    func show(mode: ChatPageMode = .chat, sidebar: Bool? = nil) {
        _ = NSApplication.shared
        loadWindow()
        guard let window else { return }
        model.mode = mode
        if let sidebar { model.showsSidebar = sidebar }
        controller.appState.chatPageMode = mode
        if mode == .chat { controller.meetingChatCoordinator.prepareSearch() }
        window.title = mode == .terminal ? "Terminal" : "Chat"
        window.appearance = NSAppearance(named: TranscriberTheme.appKitAppearanceName)
        window.backgroundColor = TranscriberTheme.backgroundDeepNSColor
        if !window.isVisible {
            let visible = (window.screen ?? NSScreen.main)?.visibleFrame
                ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
            let size = ChatPopoverMetrics.live.defaultWindowSize
            window.setFrame(frameStore.load(visible: visible, fallback: size), display: false)
        }
        if NSApplication.shared.isActive {
            window.makeKeyAndOrderFront(nil)
        } else {
            window.orderFront(nil)
        }
    }

    func toggle(mode: ChatPageMode = .chat) {
        if isShowing {
            close()
        } else {
            show(mode: mode)
        }
    }

    func close() {
        window?.close()
    }

    func windowDidMove(_ notification: Notification) { saveFrame() }
    func windowDidResize(_ notification: Notification) { saveFrame() }
    func windowWillClose(_ notification: Notification) { saveFrame() }

    private func saveFrame() {
        guard let window else { return }
        frameStore.save(window.frame)
    }

    private func buildWindow() {
        let metrics = ChatPopoverMetrics.live
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: metrics.defaultWindowSize.width, height: metrics.defaultWindowSize.height),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "Chat"
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.titlebarAppearsTransparent = true
        window.titlebarSeparatorStyle = .none
        window.titleVisibility = .hidden
        window.isMovableByWindowBackground = true
        window.level = .floating
        window.hidesOnDeactivate = true
        window.collectionBehavior = [.fullScreenNone]
        window.backgroundColor = TranscriberTheme.backgroundDeepNSColor
        window.appearance = NSAppearance(named: TranscriberTheme.appKitAppearanceName)
        // A window minimum takes the operator's step alone, never the scale the main window's width adds.
        let minimum = ChatPopoverMetrics(scale: TranscriberTheme.zoom.step.factor).minimumWindowSize
        window.contentMinSize = NSSize(width: minimum.width, height: minimum.height)
        let content = ChatWindowContent(
            controller: controller,
            model: model,
            onClose: { [weak self] in self?.close() },
            onToggle: { [weak self] in
                guard let self else { return }
                self.toggle(mode: self.model.mode)
            }
        )
        window.contentView = NSHostingView(rootView: content)
        self.window = window
    }
}
