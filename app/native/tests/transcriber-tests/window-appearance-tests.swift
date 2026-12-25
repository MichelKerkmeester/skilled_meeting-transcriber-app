// ───────────────────────────────────────────────────────────────
// MODULE: Window Appearance Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import TranscriberCore
import SwiftUI
import Testing
@testable import TranscriberApp

@MainActor
@Suite("WindowAppearance", .serialized)
struct WindowAppearanceTests {

    @Test("Sidebar order restores defaults, removes unknown/duplicate IDs and appends new tabs")
    func sidebarOrderRecovery() {
        #expect(SidebarOrder.tabs(from: "") == SidebarOrder.defaults)
        let saved = "settings,retired,meetingChat,meetingChat"
        let restored = SidebarOrder.tabs(from: saved)
        #expect(Array(restored.prefix(2)) == [.meetingChat, .dictations])
        #expect(restored.count == SidebarOrder.defaults.count)
        #expect(Set(restored.map(\.rawValue)).count == restored.count)
        #expect(SidebarOrder.tabs(from: SidebarOrder.encode(restored,
            sectionOrder: SidebarOrder.sectionOrder(from: saved))) == restored)
    }

    @Test("Missing defaults join saved sidebar orders without losing existing positions, and Timeline drops out")
    func insightsSidebarRestoration() {
        let legacy = "meetingChat,timeline,dictations,meetings,dictionary"
        let restored = SidebarOrder.tabs(from: legacy)
        #expect(Array(restored.suffix(3)) == [.insights, .templates, .people])
        #expect(SidebarOrder.encode(Array(restored.dropLast(3)),
            sectionOrder: SidebarOrder.sectionOrder(from: legacy))
            == "section:library,section:capture,section:app,meetingChat,dictations,meetings,dictionary")
        #expect(restored.contains(.insights))
        let moved = SidebarOrder.inserting(.insights, relativeTo: .dictations, after: false, in: legacy)
        #expect(Array(SidebarOrder.tabs(from: moved).prefix(3)) == [.meetingChat, .insights, .dictations])
        #expect(DashboardTab.insights.sidebarLabel == "Insights")
    }

    @Test("Sidebar moves work in both directions while excluding fixed utility tabs")
    func sidebarOrderMoves() {
        let first = SidebarOrder.moving(.dictionary, to: .dictations, in: "")
        #expect(SidebarOrder.tabs(from: first).first == .dictionary)
        let last = SidebarOrder.moving(.dictionary, to: .meetingChat, in: first)
        #expect(SidebarOrder.tabs(from: last).last == .dictionary)
        #expect(SidebarOrder.tabs(from: last) == SidebarOrder.defaults)
        #expect(SidebarOrder.moving(.meetings, to: .meetings, in: last) == last)
    }

    @Test("Sidebar insertion matches the displayed before or after boundary")
    func sidebarInsertionBoundaries() {
        let before = SidebarOrder.inserting(.dictionary, relativeTo: .dictations, after: false, in: "")
        #expect(Array(SidebarOrder.tabs(from: before).prefix(3)) == [.dictionary, .dictations, .insights])
        let after = SidebarOrder.inserting(.insights, relativeTo: .dictations, after: true, in: "")
        #expect(Array(SidebarOrder.tabs(from: after).prefix(3)) == [.dictations, .insights, .meetings])
        #expect(SidebarOrder.inserting(.settings, relativeTo: .dictations, after: false, in: "") == "")
        #expect(SidebarOrder.inserting(.dictations, relativeTo: .about, after: true, in: "") == "")
    }

    @Test("Sidebar ordering persists in an isolated local preference domain")
    func sidebarOrderPersistence() throws {
        let suite = "transcriber.sidebar.tests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let saved = SidebarOrder.moving(.meetingChat, to: .dictations, in: "")
        defaults.set(saved, forKey: SidebarOrder.preferenceKey)
        let reopened = try #require(UserDefaults(suiteName: suite))
        #expect(SidebarOrder.tabs(from: reopened.string(forKey: SidebarOrder.preferenceKey) ?? "").first == .meetingChat)
        defaults.removeObject(forKey: SidebarOrder.preferenceKey)
        #expect(SidebarOrder.tabs(from: defaults.string(forKey: SidebarOrder.preferenceKey) ?? "") == SidebarOrder.defaults)
    }

    @Test("the theme draws its dark values whatever the system appearance")
    func themeDrawsItsDarkValues() throws {
        for name in [NSAppearance.Name.aqua, .darkAqua] {
            let appearance = try #require(NSAppearance(named: name))
            appearance.performAsCurrentDrawingAppearance {
                let background = TranscriberTheme.backgroundDeepNSColor.usingColorSpace(.sRGB)!
                func channel(_ value: CGFloat) -> Int { Int((min(max(value, 0), 1) * 255).rounded()) }
                let resolved = (channel(background.redComponent) << 16)
                    | (channel(background.greenComponent) << 8)
                    | channel(background.blueComponent)
                #expect(resolved == TranscriberTheme.backgroundDeepHex,
                        "backgroundDeep resolved \(String(format: "%06X", resolved)) in \(name.rawValue)")

                // Windows and panels drawn without SwiftUI take the raised step from the theme.
                let raised = TranscriberTheme.backgroundRaisedNSColor.usingColorSpace(.sRGB)!
                let raisedHex = (channel(raised.redComponent) << 16)
                    | (channel(raised.greenComponent) << 8)
                    | channel(raised.blueComponent)
                #expect(raisedHex == TranscriberTheme.backgroundRaisedHex,
                        "backgroundRaised resolved \(String(format: "%06X", raisedHex)) in \(name.rawValue)")

                // The accent is Raycast's neutral Mist, so it carries no hue in either appearance.
                let accent = NSColor(TranscriberTheme.defaultAccent).usingColorSpace(.sRGB)!
                #expect(abs(accent.blueComponent - accent.redComponent) < 0.01)
                #expect(abs(accent.greenComponent - accent.redComponent) < 0.01)
            }
        }
        #expect(TranscriberTheme.appKitAppearanceName == .darkAqua)
    }

    @Test("floating cards take the raised step and stay black under the notch")
    func floatingCardsFollowTheLadder() throws {
        let appearance = try #require(NSAppearance(named: .darkAqua))
        appearance.performAsCurrentDrawingAppearance {
            func resolved(_ color: Color) -> Int {
                let c = NSColor(color).usingColorSpace(.sRGB)!
                func channel(_ value: CGFloat) -> Int { Int((min(max(value, 0), 1) * 255).rounded()) }
                return (channel(c.redComponent) << 16) | (channel(c.greenComponent) << 8) | channel(c.blueComponent)
            }
            #expect(resolved(ComputerUseQuestionView.surface(notch: false)) == TranscriberTheme.backgroundRaisedHex)
            // Under the notch it stays neutral and darker than the page, so it merges with the
            // hardware cutout instead of showing a warm edge.
            for notch in [ComputerUseQuestionView.surface(notch: true)] {
                let hex = resolved(notch)
                let red = (hex >> 16) & 0xFF, green = (hex >> 8) & 0xFF, blue = hex & 0xFF
                #expect(red == green && green == blue, "notch surface \(String(format: "%06X", hex)) is tinted")
                #expect(TranscriberContrast.luminance(hex) < TranscriberContrast.luminance(TranscriberTheme.backgroundBaseHex))
            }
        }
    }

    @Test("switches show Ash and primary actions show Mist")
    func neutralAccentDrivesActions() throws {
        let appearance = try #require(NSAppearance(named: .darkAqua))
        appearance.performAsCurrentDrawingAppearance {
            func resolved(_ color: Color) -> Int {
                let c = NSColor(color).usingColorSpace(.sRGB)!
                func channel(_ value: CGFloat) -> Int { Int((min(max(value, 0), 1) * 255).rounded()) }
                return (channel(c.redComponent) << 16) | (channel(c.greenComponent) << 8) | channel(c.blueComponent)
            }
            #expect(resolved(TranscriberTheme.toggleAccent) == TranscriberTheme.toggleAccentHex)
            #expect(resolved(TranscriberTheme.accent) == TranscriberTheme.defaultAccentHex)
        }
    }

    @Test("the live dashboard always takes the dark appearance")
    func liveDashboardTakesTheDarkAppearance() async throws {
        let app = NSApplication.shared
        let originalAppearance = app.appearance
        defer { app.appearance = originalAppearance }
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = DictationStore(databaseURL: directory.appendingPathComponent("transcriber.db"))
        try store.migrateIfNeeded()
        let controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store, configStore: makeTestConfigStore(supportDirectory: directory))
        // Avoid the Timeline's first-run bridge onboarding and its telemetry in this UI fixture.
        controller.appState.selectedTab = .shortcuts
        let dashboard = RecentHistoryWindowController(store: store, controller: controller)
        dashboard.show()
        defer { dashboard.close() }
        let window = try #require(dashboard.presentationWindow)
        // A user whose system runs light still gets the dark theme.
        app.appearance = NSAppearance(named: .aqua)
        dashboard.applyThemeAppearance()
        // Let SwiftUI commit its appearance preferences to the actual hosting window.
        try await Task.sleep(for: .milliseconds(200))
        window.contentView?.layoutSubtreeIfNeeded()
        #expect(window.appearance?.name == .darkAqua)
        #expect(window.contentView?.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua)
    }

    // Settings and Models draw their rows in the form style and other pages keep the cards, so
    // the breakpoint must keep the editor alive in both.
    @Test("settings breakpoint preserves native editor focus selection and undo",
          arguments: [SettingsGroupStyle.form, .card])
    func settingsBreakpointPreservesEditor(style: SettingsGroupStyle) async throws {
        _ = NSApplication.shared
        let state = SettingsEditorLayoutState()
        state.style = style
        let host = NSHostingView(rootView: SettingsEditorLayoutHarness(state: state))
        host.frame = NSRect(x: 0, y: 0, width: 700, height: 200)
        let window = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = host
        defer { window.contentView = nil }
        host.layoutSubtreeIfNeeded()
        try await Task.sleep(for: .milliseconds(100))
        let editor = try #require(state.editor)
        editor.allowsUndo = true
        editor.undoManager?.groupsByEvent = false
        editor.undoManager?.beginUndoGrouping()
        editor.insertText("Endpoint draft", replacementRange: NSRange(location: 0, length: 0))
        editor.undoManager?.endUndoGrouping()
        let selection = NSRange(location: 2, length: 5)
        editor.setSelectedRange(selection)
        #expect(window.makeFirstResponder(editor))
        #expect(editor.undoManager?.canUndo == true)
        for stacked in [true, false, true] {
            state.stacked = stacked
            host.frame.size.width = stacked ? 420 : 700
            host.layoutSubtreeIfNeeded()
            try await Task.sleep(for: .milliseconds(100))
            #expect(state.creationCount == 1)
            #expect(state.editor === editor)
            #expect(window.firstResponder === editor)
            #expect(editor.selectedRange() == selection)
            #expect(editor.string == "Endpoint draft")
            #expect(editor.undoManager?.canUndo == true)
        }
        editor.undoManager?.undo()
        #expect(editor.string.isEmpty)
    }

    @Test("dashboard can shrink beside a call window")
    func dashboardUsesCompactMinimumWidth() {
        #expect(DashboardWindowLayout.minimumContentWidth == 520)
        #expect(DashboardWindowLayout.minimumContentWidth < 900)
        #expect(DashboardWindowLayout.minimumContentHeight == 600)
    }

    @Test("menu bar meeting placement uses the top-right of the active display")
    func menuBarMeetingPlacementUsesTopRightOfDisplay() {
        let visibleFrame = NSRect(x: -1920, y: 23, width: 1920, height: 1057)
        let frame = DashboardWindowPlacement.compactTrailingFrame(
            currentFrame: NSRect(x: 180, y: 140, width: 1120, height: 790),
            visibleFrame: visibleFrame,
            targetFrameWidth: DashboardWindowLayout.minimumContentWidth
        )

        #expect(frame.maxX == visibleFrame.maxX)
        #expect(frame.maxY == visibleFrame.maxY)
        #expect(frame.width == DashboardWindowLayout.minimumContentWidth)
        #expect(frame.height == 790)
    }

    @Test("menu bar meeting placement stays inside a smaller display")
    func menuBarMeetingPlacementClampsToDisplay() {
        let visibleFrame = NSRect(x: 0, y: 25, width: 500, height: 575)
        let frame = DashboardWindowPlacement.compactTrailingFrame(
            currentFrame: NSRect(x: 100, y: 100, width: 1120, height: 790),
            visibleFrame: visibleFrame,
            targetFrameWidth: DashboardWindowLayout.minimumContentWidth
        )

        #expect(frame == visibleFrame)
    }

    @Test("compact quick notes hides the sidebar only for an open meeting")
    func compactQuickNotesPresentationPolicy() {
        #expect(DashboardWindowLayout.usesCompactQuickNotes(width: 520, hasOpenMeeting: true))
        #expect(!DashboardWindowLayout.usesCompactQuickNotes(width: 600, hasOpenMeeting: true))
        #expect(!DashboardWindowLayout.usesCompactQuickNotes(width: 520, hasOpenMeeting: false))
    }

    @Test("persistent chat keeps its native editor and draft across browsing destinations")
    func persistentChatPreservesEditorAcrossTabs() async throws {
        let support = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let store = DictationStore(databaseURL: support.appendingPathComponent("transcriber.db"))
        try store.migrateIfNeeded()
        let controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: .temporaryDirectory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store, configStore: makeTestConfigStore(supportDirectory: support)
        )
        let coordinator = controller.meetingChatCoordinator
        let undoIdentity = coordinator.composerUndoIdentity
        let scope = coordinator.scope
        let host = NSHostingView(rootView: DashboardRootView(appState: controller.appState, controller: controller))
        host.frame = NSRect(x: 0, y: 0, width: 1100, height: 790)
        let window = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = host
        defer { window.contentView = nil }

        func editors(in view: NSView) -> [NSTextView] {
            let own = (view as? NSTextView).map { $0.identifier?.rawValue == "meeting-chat-editor" ? [$0] : [] } ?? []
            return own + view.subviews.flatMap { editors(in: $0) }
        }
        for _ in 0..<50 {
            host.layoutSubtreeIfNeeded()
            if !editors(in: host).isEmpty { break }
            try await Task.sleep(for: .milliseconds(10))
        }
        let original = try #require(editors(in: host).first)
        #expect(original.string.isEmpty)
        window.makeFirstResponder(original)
        original.insertText("A draft that follows navigation", replacementRange: NSRange(location: 0, length: 0))
        original.breakUndoCoalescing()
        original.insertText("!", replacementRange: NSRange(location: original.string.utf16.count, length: 0))
        original.breakUndoCoalescing()
        original.setSelectedRange(NSRange(location: 5, length: 3))
        for tab in [DashboardTab.dictations, .meetings, .dictations] {
            controller.appState.selectedTab = tab
            for _ in 0..<5 {
                await Task.yield()
                host.layoutSubtreeIfNeeded()
                try await Task.sleep(for: .milliseconds(10))
            }
            let current = editors(in: host)
            #expect(current.count == 1)
            #expect(current.first === original)
            #expect(original.string == "A draft that follows navigation!")
            #expect(original.selectedRange() == NSRange(location: 5, length: 3))
            #expect(coordinator.composerUndoIdentity == undoIdentity)
            #expect(coordinator.scope == scope)
        }
        let undo = try #require(original.undoManager)
        #expect(undo.canUndo)
        undo.undo()
        // Undo completion must update both native text and the sendable draft.
        for _ in 0..<10 {
            if coordinator.composerDraft.isEmpty { break }
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(original.string.isEmpty)
        #expect(coordinator.composerDraft.isEmpty)
        undo.redo()
        #expect(original.string == "A draft that follows navigation!")
        #expect(coordinator.composerDraft == "A draft that follows navigation!")
        coordinator.composerDraft = ""
        window.makeFirstResponder(nil)
        for _ in 0..<5 {
            await Task.yield()
            host.layoutSubtreeIfNeeded()
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(editors(in: host).first === original)
        #expect(original.string.isEmpty)
        controller.appState.selectedTab = .meetings
        for _ in 0..<5 {
            await Task.yield()
            host.layoutSubtreeIfNeeded()
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(editors(in: host).count == 1)
        #expect(editors(in: host).first?.string == "")
    }

    @Test("dashboard renders one working custom sidebar toggle")
    func dashboardRendersOneWorkingSidebarToggle() {
        var actionCount = 0
        let expandedControl = SidebarToggleButton(isCollapsed: false) {
            actionCount += 1
        }
        let expandedRenderer = ImageRenderer(content: expandedControl)
        expandedRenderer.proposedSize = ProposedViewSize(width: 36, height: 36)

        #expect(expandedControl.accessibilityTitle == "Hide sidebar")
        #expect(expandedRenderer.nsImage != nil)

        expandedControl.action()
        #expect(actionCount == 1)

        let collapsedControl = SidebarToggleButton(isCollapsed: true) {}
        let collapsedRenderer = ImageRenderer(content: collapsedControl)
        collapsedRenderer.proposedSize = ProposedViewSize(width: 36, height: 36)

        #expect(collapsedControl.accessibilityTitle == "Show sidebar")
        #expect(collapsedRenderer.nsImage != nil)
    }

    @Test("meeting header chooses its compact layout at a constrained width")
    func meetingHeaderRendersCompactControls() {
        let selection = LayoutSelectionRecorder()
        let content =
            ResponsiveHorizontalLayout(
                wideIdentifier: "meeting.header.wide",
                compactIdentifier: "meeting.header.compact"
            ) {
                LayoutSelectionProbe(name: "wide", width: 600, recorder: selection)
            } compact: {
                LayoutSelectionProbe(name: "compact", width: 100, recorder: selection)
            }
            .frame(width: 360, height: DashboardWindowLayout.minimumContentHeight)
        let renderer = ImageRenderer(content: content)
        renderer.proposedSize = ProposedViewSize(
            width: 360,
            height: DashboardWindowLayout.minimumContentHeight
        )

        #expect(renderer.nsImage != nil)

        #expect(selection.names == ["compact"])
    }

    @Test("compact formatting follows editable note-taking workflows")
    func compactFormattingPolicy() {
        #expect(CompactMeetingFormattingPolicy.showsFormattingControls(for: .recording, isPreparing: false))
        #expect(!CompactMeetingFormattingPolicy.showsFormattingControls(for: .recording, isPreparing: true))
        #expect(CompactMeetingFormattingPolicy.showsFormattingControls(for: .noteOnly, isPreparing: false))
        #expect(!CompactMeetingFormattingPolicy.showsFormattingControls(for: .failed, isPreparing: false))
        #expect(!CompactMeetingFormattingPolicy.showsFormattingControls(for: .processing, isPreparing: false))
        #expect(!CompactMeetingFormattingPolicy.showsFormattingControls(for: .completed, isPreparing: false))
    }

    @Test("compact threshold preserves dashboard detail identity")
    func compactThresholdPreservesDashboardDetailIdentity() async {
        let presentation = DashboardLayoutPresentation()
        let lifecycle = DashboardDetailLifecycleRecorder()
        let hostingView = NSHostingView(
            rootView: DashboardLayoutIdentityHarness(
                presentation: presentation,
                lifecycle: lifecycle
            )
        )
        hostingView.frame = NSRect(
            origin: .zero,
            size: NSSize(width: 700, height: DashboardWindowLayout.minimumContentHeight)
        )
        let window = NSWindow(
            contentRect: hostingView.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.contentView = hostingView

        hostingView.layoutSubtreeIfNeeded()
        #expect(await waitForAppearance(lifecycle))
        #expect(lifecycle.appearanceCount == 1)
        #expect(lifecycle.disappearanceCount == 0)

        presentation.usesCompactQuickNotes = true
        hostingView.frame.size.width = DashboardWindowLayout.minimumContentWidth
        hostingView.layoutSubtreeIfNeeded()
        await Task.yield()

        #expect(lifecycle.appearanceCount == 1)
        #expect(lifecycle.disappearanceCount == 0)

        presentation.usesCompactQuickNotes = false
        hostingView.frame.size.width = 700
        hostingView.layoutSubtreeIfNeeded()
        await Task.yield()

        #expect(lifecycle.appearanceCount == 1)
        #expect(lifecycle.disappearanceCount == 0)
    }

    private func waitForAppearance(_ lifecycle: DashboardDetailLifecycleRecorder) async -> Bool {
        for _ in 0..<50 {
            if lifecycle.appearanceCount > 0 {
                return true
            }
            await Task.yield()
            try? await Task.sleep(for: .milliseconds(10))
        }
        return lifecycle.appearanceCount > 0
    }

    @Test("the sidebar keeps its leading edge in the window as the window, the zoom and its content change")
    func sidebarLeadingEdgeStaysInWindow() async {
        let sidebar = DashboardSidebarPresentation()
        let presentation = SidebarWidthPresentation()
        let recorder = SidebarEdgeRecorder()
        let hostingView = NSHostingView(rootView: SidebarWidthHarness(sidebar: sidebar, presentation: presentation, recorder: recorder))
        hostingView.frame = NSRect(origin: .zero, size: NSSize(width: 1516, height: 800))
        let window = NSWindow(contentRect: hostingView.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = hostingView
        defer { window.contentView = nil }

        // Window widths a person moves through, the inline column and the rail, and content wider
        // than the column: a row that will not shrink once pushed a centered column 72 points off
        // the window's left edge.
        // A page that is wider than its column, as a tool bar was at 150 percent, comes with them.
        let steps: [(window: CGFloat, style: DashboardSidebarPresentationStyle, content: CGFloat, detail: CGFloat?)] = [
            (1516, .inline, 196, nil), (1516, .inline, 384, nil), (1225, .inline, 196, nil), (1516, .rail, 68, nil),
            (1100, .rail, 68, nil), (1516, .inline, 444, nil), (1516, .rail, 120, nil), (1516, .inline, 196, nil),
            (2200, .inline, 384, nil), (1225, .inline, 196, 1500), (1225, .rail, 68, 1500), (1225, .inline, 384, 1500),
        ]
        for step in steps {
            if (step.style == .rail) != sidebar.isCollapsed { sidebar.toggle() }
            presentation.contentWidth = step.content
            presentation.detailWidth = step.detail
            hostingView.setFrameSize(NSSize(width: step.window, height: 800))
            window.setContentSize(NSSize(width: step.window, height: 800))
            for _ in 0..<10 {
                hostingView.layoutSubtreeIfNeeded()
                await Task.yield()
                try? await Task.sleep(for: .milliseconds(10))
            }
            let sidebarWidth = DashboardWindowLayout.inlineWidth(for: step.style)
            let label = "window \(step.window), style \(step.style), content \(step.content)"
            #expect(abs(recorder.frame.minX) < 0.5, "\(label): content starts at \(recorder.frame.minX)")
            // The detail starts after the column and its one point hairline, whatever the content asked for.
            #expect(abs(recorder.detailMinX - (sidebarWidth + 1)) < 0.5, "\(label): the detail starts at \(recorder.detailMinX)")
        }
    }

    @Test("under a see-through titlebar only a screen that asks reaches the top edge; the sidebar stays below the lights")
    func detailReachesTopEdge() async throws {
        #expect(DashboardWindowLayout.sidebarWidth == 196)
        for (compact, asks) in [(false, true), (false, false), (true, true)] {
            let recorder = TopEdgeRecorder()
            let hostingView = NSHostingView(rootView: TopEdgeHarness(compact: compact, asks: asks, recorder: recorder))
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1100, height: 700),
                                  styleMask: [.titled, .closable, .resizable, .fullSizeContentView],
                                  backing: .buffered, defer: false)
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.contentView = hostingView
            defer { window.contentView = nil }
            for _ in 0..<10 {
                hostingView.layoutSubtreeIfNeeded()
                await Task.yield()
                try? await Task.sleep(for: .milliseconds(10))
            }
            let titlebar = window.frame.height - window.contentLayoutRect.height
            try #require(titlebar > 10, "the window reports no titlebar")
            let label = "compact \(compact), asks \(asks)"
            if compact || !asks {
                #expect(abs(recorder.detailMinY - titlebar) < 0.5, "\(label): detail at \(recorder.detailMinY)")
            } else {
                #expect(abs(recorder.detailMinY) < 0.5, "\(label): detail at \(recorder.detailMinY)")
            }
            if !compact {
                #expect(abs(recorder.sidebarMinY - titlebar) < 0.5, "\(label): sidebar at \(recorder.sidebarMinY), titlebar \(titlebar)")
                #expect(abs(recorder.detailMinX - 197) < 0.5, "\(label): detail starts at x \(recorder.detailMinX)")
            }
        }
    }

    @Test("a lifted bar keeps its first glyph clear of the traffic lights, whatever the zoom")
    func topEdgeClearsTrafficLights() {
        let lights: CGFloat = 70
        #expect(DashboardTopEdge.detailReachesTop(requested: true, hasSidebar: true, sidebarWidth: 196,
                                                  barInset: 16, windowButtonsMaxX: lights))
        #expect(DashboardTopEdge.detailReachesTop(requested: true, hasSidebar: true, sidebarWidth: 68,
                                                  barInset: 16, windowButtonsMaxX: lights))
        // The collapsed column at 80 percent zoom would put the lights on the search lens.
        #expect(!DashboardTopEdge.detailReachesTop(requested: true, hasSidebar: true, sidebarWidth: 68 * 0.8,
                                                   barInset: 16 * 0.8, windowButtonsMaxX: lights))
        #expect(!DashboardTopEdge.detailReachesTop(requested: false, hasSidebar: true, sidebarWidth: 196,
                                                   barInset: 16, windowButtonsMaxX: lights))
        #expect(!DashboardTopEdge.detailReachesTop(requested: true, hasSidebar: false, sidebarWidth: 196,
                                                   barInset: 16, windowButtonsMaxX: lights))
    }

    @Test("expanded sidebar fits the window when the folder tree is taller than it")
    func expandedSidebarScrollsLongFolderTree() {
        let supportDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-sidebar-test-\(UUID().uuidString)", isDirectory: true)
        let store = DictationStore(databaseURL: supportDirectory.appendingPathComponent("transcriber.db"))
        try? store.migrateIfNeeded()
        let controller = TranscriberController(
            runtime: RuntimePaths(
                repoRoot: FileManager.default.temporaryDirectory,
                menuIcon: nil,
                appIcon: nil,
                bundlePath: nil
            ),
            dictationStore: store,
            configStore: makeTestConfigStore(supportDirectory: supportDirectory)
        )
        // 40 visible folder rows are far taller than the minimum window.
        controller.appState.folders = (1...40).map { index in
            MeetingFolder(id: Int64(index), name: "Folder \(index)", createdAt: "2026-01-01T00:00:00Z")
        }

        let height = DashboardWindowLayout.minimumContentHeight
        let hostingController = NSHostingController(
            rootView: SidebarView(appState: controller.appState, controller: controller)
        )
        let fitted = hostingController.sizeThatFits(in: NSSize(width: 260, height: height))

        // Without a scroll container the stack cannot shrink below the height
        // of every row, so it reports far more than the window offers.
        #expect(fitted.height <= height)
    }

    @Test("dashboard wires the production sidebar toggle and compact meeting header")
    func dashboardWiresProductionSidebarAndCompactMeetingComposition() async {
        let supportDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-window-test-\(UUID().uuidString)", isDirectory: true)
        let databaseURL = supportDirectory.appendingPathComponent("transcriber.db")
        let store = DictationStore(databaseURL: databaseURL)
        try? store.migrateIfNeeded()
        let controller = TranscriberController(
            runtime: RuntimePaths(
                repoRoot: FileManager.default.temporaryDirectory,
                menuIcon: nil,
                appIcon: nil,
                bundlePath: nil
            ),
            dictationStore: store,
            configStore: makeTestConfigStore(supportDirectory: supportDirectory)
        )
        let meeting = MeetingRecord(
            id: 42,
            title: "Compact Header Test",
            startTime: ISO8601DateFormatter().string(from: Date()),
            durationSeconds: 0,
            rawTranscript: "",
            formattedNotes: "",
            wordCount: 0,
            folderID: nil,
            status: .recording
        )
        controller.appState.selectedTab = .meetings
        controller.appState.selectedMeetingID = meeting.id
        controller.appState.selectedMeetingRecord = meeting
        controller.appState.meetingsNavigationState = .document(meeting.id)

        let sidebarPresentation = DashboardSidebarPresentation()
        let rootView = DashboardRootView(
            appState: controller.appState,
            controller: controller,
            sidebarPresentation: sidebarPresentation
        )
        let productionSidebar = rootView.sidebarView
        #expect(!productionSidebar.isCollapsed)
        #expect(SidebarToggleButton.accessibilityIdentifier == "dashboard.sidebar.toggle")

        productionSidebar.onToggleCollapsed()
        #expect(sidebarPresentation.isCollapsed)
        #expect(rootView.sidebarView.isCollapsed)

        // The dashboard nests hosted platform views, so an ImageRenderer tears their graphs down
        // outside a SwiftUI update when it is released. A real window owns that teardown.
        let size = NSSize(
            width: DashboardWindowLayout.minimumContentWidth,
            height: DashboardWindowLayout.minimumContentHeight
        )
        let image = await renderInWindow(rootView, size: size)
        #expect(image != nil)
        #expect(image?.size.width == DashboardWindowLayout.minimumContentWidth)
        #expect(image?.size.height == DashboardWindowLayout.minimumContentHeight)
    }

    @Test("dashboard renders the People page in a window")
    func dashboardRendersPeoplePage() async throws {
        let supportDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-window-test-\(UUID().uuidString)", isDirectory: true)
        let store = DictationStore(databaseURL: supportDirectory.appendingPathComponent("transcriber.db"))
        try store.migrateIfNeeded()
        let controller = TranscriberController(
            runtime: RuntimePaths(
                repoRoot: FileManager.default.temporaryDirectory,
                menuIcon: nil,
                appIcon: nil,
                bundlePath: nil
            ),
            dictationStore: store,
            configStore: makeTestConfigStore(supportDirectory: supportDirectory)
        )
        controller.appState.selectedTab = .people
        let rootView = DashboardRootView(appState: controller.appState, controller: controller)

        let image = await renderInWindow(rootView, size: NSSize(width: 1100, height: 790))

        #expect(image?.size.width == 1100)
        #expect(image?.size.height == 790)
    }

    /// Hosts a view in a borderless window, lets SwiftUI settle, and returns a bitmap of it.
    /// The window is emptied before it returns, so the hosted graph is torn down by AppKit.
    private func renderInWindow<Content: View>(_ content: Content, size: NSSize) async -> NSBitmapImageRep? {
        _ = NSApplication.shared
        let host = NSHostingView(rootView: content)
        host.frame = NSRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = host
        defer { window.contentView = nil }
        for _ in 0..<5 {
            host.layoutSubtreeIfNeeded()
            await Task.yield()
            try? await Task.sleep(for: .milliseconds(20))
        }
        guard let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return nil }
        host.cacheDisplay(in: host.bounds, to: bitmap)
        return bitmap
    }

}

@MainActor
private final class LayoutSelectionRecorder {
    var names: [String] = []
}

private struct LayoutSelectionProbe: View {
    let name: String
    let width: CGFloat
    let recorder: LayoutSelectionRecorder

    var body: some View {
        Color.clear
            .frame(width: width, height: 40)
            .onAppear { recorder.names.append(name) }
    }
}

@MainActor
@Observable
private final class DashboardLayoutPresentation {
    var usesCompactQuickNotes = false
}

@MainActor
private final class DashboardDetailLifecycleRecorder {
    var appearanceCount = 0
    var disappearanceCount = 0
}

private struct DashboardLayoutIdentityHarness: View {
    let presentation: DashboardLayoutPresentation
    let lifecycle: DashboardDetailLifecycleRecorder

    var body: some View {
        DashboardContentLayout(
            usesCompactQuickNotes: presentation.usesCompactQuickNotes
        ) { _, _ in
            Color.clear
                .frame(minWidth: 240, idealWidth: 260, maxWidth: 300)
        } detail: {
            DashboardDetailIdentityProbe(lifecycle: lifecycle)
        }
    }
}

@MainActor
@Observable
private final class SidebarWidthPresentation {
    var contentWidth: CGFloat = 240
    /// The least width of the page beside the sidebar, nil for a page that takes any.
    var detailWidth: CGFloat?
}

@MainActor
private final class SidebarEdgeRecorder {
    var frame: CGRect = .zero
    var detailMinX: CGFloat = 0
}

/// The production layout with the inline column or the rail, reporting where its content lands
/// in the window and where the detail begins.
private struct SidebarWidthHarness: View {
    let sidebar: DashboardSidebarPresentation
    let presentation: SidebarWidthPresentation
    let recorder: SidebarEdgeRecorder

    var body: some View {
        DashboardContentLayout(presentation: sidebar, usesCompactQuickNotes: false) { _, _ in
            Color.clear
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { recorder.frame = $0 }
                .frame(width: presentation.contentWidth)
        } detail: {
            Color.clear
                .frame(minWidth: presentation.detailWidth)
                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minX } action: { recorder.detailMinX = $0 }
        }
    }
}

@MainActor
private final class TopEdgeRecorder {
    var sidebarMinY: CGFloat = -1
    var detailMinY: CGFloat = -1
    var detailMinX: CGFloat = -1
}

/// The production layout in its default width, reporting where each column's content starts,
/// with a detail that asks for the top edge or not.
private struct TopEdgeHarness: View {
    let compact: Bool
    let asks: Bool
    let recorder: TopEdgeRecorder

    var body: some View {
        DashboardContentLayout(usesCompactQuickNotes: compact) { _, _ in
            Color.clear
                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { recorder.sidebarMinY = $0 }
        } detail: {
            Color.clear
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: {
                    recorder.detailMinY = $0.minY
                    recorder.detailMinX = $0.minX
                }
                .dashboardReachesTopEdge(asks)
        }
    }
}

private struct DashboardDetailIdentityProbe: View {
    let lifecycle: DashboardDetailLifecycleRecorder

    var body: some View {
        Color.clear
            .onAppear { lifecycle.appearanceCount += 1 }
            .onDisappear { lifecycle.disappearanceCount += 1 }
    }
}


@MainActor
@Observable
private final class SettingsEditorLayoutState {
    var stacked = false
    var style = SettingsGroupStyle.form
    @ObservationIgnored var editor: SettingsIdentityTextView?
    @ObservationIgnored var creationCount = 0
}

private struct SettingsEditorLayoutHarness: View {
    let state: SettingsEditorLayoutState
    var body: some View {
        SettingsRow(label: "Endpoint", description: "Provider URL") {
            SettingsIdentityEditor(state: state).frame(height: 28)
        }
        .environment(\.settingsStacksControls, state.stacked)
        .environment(\.settingsGroupStyle, state.style)
    }
}

private struct SettingsIdentityEditor: NSViewRepresentable {
    let state: SettingsEditorLayoutState
    func makeNSView(context: Context) -> SettingsIdentityTextView {
        let editor = SettingsIdentityTextView()
        state.editor = editor
        state.creationCount += 1
        return editor
    }
    func updateNSView(_ nsView: SettingsIdentityTextView, context: Context) {}
}

@MainActor
private final class SettingsIdentityTextView: NSTextView {
    private let testUndo = UndoManager()
    override var undoManager: UndoManager? { testUndo }
}
