// ───────────────────────────────────────────────────────────────
// MODULE: System Panel State Shots
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The pictures of the states of the panels and guides that macOS draws beside the window, for the screenshot reference. Every
// name, title and address in them is invented.
import AppKit
import SwiftUI
import UniformTypeIdentifiers
@testable import TranscriberApp

@MainActor
enum SystemPanelStateShots {
    typealias Shot = ScreenshotReferenceRenderTests.Shot

    static func screens() -> [Shot] { [] }

    static func components() -> [Shot] {
        [
            sheet("status-panel-rest", "Menu bar panel at rest: every row in its order, key caps on Settings and Quit, Check for updates dimmed without an updater, scrolled to the app rows", width: 360, scrolledToEnd: true) {
                panel(isRecording: false, hasUpdater: false)
            },
            sheet("status-panel-recording", "Menu bar panel while a meeting records: Stop leads and Discard sits apart", width: 360) {
                panel(isRecording: true, hasUpdater: false)
            },
            sheet("status-panel-update", "Menu bar panel of a build with an updater, scrolled to the app rows: Check for updates is live and Quit is below it", width: 360, scrolledToEnd: true) {
                panel(isRecording: false, hasUpdater: true)
            },
            sheet("word-suggestion", "Word suggestion with short words and with words of 40 characters: the words end in dots and no button moves", width: 400, floats: true) {
                VStack(alignment: .leading, spacing: 16) {
                    DictionarySuggestionCard(observed: "cube control", replacement: "kubectl")
                    DictionarySuggestionCard(observed: String(repeating: "lorem ipsum ", count: 4),
                                             replacement: String(repeating: "dolor sit am", count: 4))
                }
            },
            resting(sheet("permission-guides", "Permission guides for Accessibility and Screen Recording, the note after a drop and the row to drag", width: 680, floats: true) {
                VStack(alignment: .leading, spacing: 16) {
                    guide(.accessibility, dropped: false)
                    guide(.screenRecording, dropped: false)
                    guide(.accessibility, dropped: true)
                    AccessibilityPermissionDragRowView(appName: "Skilled Transcriber", appIcon: appIcon)
                        .frame(width: 616, height: 70)
                }
                .environment(\.transcriberZoomExempt, true)
            }),
            sheet("cotypist-guide", "Cotypist guide while it waits for the input source and after a log out is suggested", width: 660, floats: true) {
                HStack(alignment: .top, spacing: 16) {
                    cotypist(suggestsRelogin: false)
                    cotypist(suggestsRelogin: true)
                }
            },
            report("report-sheet-failure", "Report sheet after a failure at 520 by 600: header, scrolling body and the sheet footer", kind: .meetingStartFailed, stage: .startMeetingRecording),
            report("report-sheet-manual", "Report sheet opened by hand at 520 by 600", kind: .manualReport, stage: .manualReport),
            sheet("launch-moving-library", "Launch window that moves a library in", width: launchWidth) {
                IdentityLaunchView()
            },
            sheet("launch-installing", "Launch window that copies the app into Applications", width: launchWidth) {
                LaunchProgressView(headline: "Copying Skilled Transcriber to Applications…")
            },
        ]
    }

    /// The margin a picture keeps around what it draws.
    private static let margin: CGFloat = 20

    /// The launch view with a margin on both sides, so it stands in the middle. In points at 100
    /// percent, because the canvas of a sheet grows with the zoom by itself.
    private static var launchWidth: CGFloat { LaunchProgressView.width + 2 * margin }

    /// The icon the app bundle is built from, so the row to drag shows what macOS would list.
    private static var appIcon: NSImage {
        let app = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent()
        return NSImage(contentsOf: app.appendingPathComponent("assets/app_icon.png"))
            ?? NSWorkspace.shared.icon(for: .applicationBundle)
    }

    /// Stands the drag arrow still, which otherwise swings for as long as the guide is open and
    /// gives every run another picture.
    private static func resting(_ shot: Shot) -> Shot {
        var shot = shot
        shot.terms.reducesMotion = true
        return shot
    }

    private static func panel(isRecording: Bool, hasUpdater: Bool) -> some View {
        var content = StatusPanelMenuContent()
        content.recordingRows = StatusBarRecordingRow.rows(isRecording: isRecording, isPaused: false,
                                                           isCallEndCountdownActive: false,
                                                           screen: .idle(preparing: false),
                                                           canDiscardProcessing: false)
        content.recentActions = [TranscriberAction(id: "recent-0", title: "A dictation", symbol: "doc.on.doc")]
        if hasUpdater { content.checkForUpdates = {} }
        return TranscriberActionPanel(sections: StatusPanelMenu.sections(content), selectedID: nil,
                                      query: .constant(""), showsFilterField: false, onRun: { _ in })
    }

    private static func guide(_ permission: PermissionDragGuidePermission, dropped: Bool) -> some View {
        let model = AccessibilityPermissionGuideModel()
        model.permission = permission
        model.didAttemptDrop = dropped
        return CompactAccessibilityPermissionGuideView(appName: "Skilled Transcriber", model: model)
            .frame(width: dropped ? 512 : 640, height: dropped ? 56 : 128)
    }

    private static func cotypist(suggestsRelogin: Bool) -> some View {
        let model = CotypistSetupGuideModel()
        model.inputSourceName = "Cotypist"
        model.suggestsRelogin = suggestsRelogin
        return CotypistSetupGuideView(model: model, appIcon: appIcon, onClose: {})
            .frame(width: CotypistSetupGuideLayout.size.width, height: CotypistSetupGuideLayout.size.height)
    }

    private static func report(_ name: String, _ state: String, kind: DiagnosticIncidentKind,
                               stage: DiagnosticIncidentStage) -> Shot {
        .init(name: name, state: state, size: NSSize(width: 520, height: 600), view: { _ in
            AnyView(
                DiagnosticIncidentReportView(incident: DiagnosticIncident(kind: kind, stage: stage),
                                             onOpenIssue: {}, onDismiss: {})
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    .background(TranscriberTheme.backgroundBase)
            )
        }, canvas: .sheet)
    }

    /// A panel that floats beside the window keeps actual size, margin and all, so its two zooms
    /// are one picture. Anything else follows the zoom with its margin, so its pair is one
    /// picture at two scales.
    private static func sheet(_ name: String, _ state: String, width: CGFloat, scrolledToEnd: Bool = false,
                              floats: Bool = false, @ViewBuilder _ content: @escaping () -> some View) -> Shot {
        .init(name: name, state: state, fitWidth: width, view: { _ in
            AnyView(
                content()
                    .padding(floats ? margin : rem(margin))
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .background(TranscriberTheme.backgroundBase)
            )
        }, afterLayout: scrolledToEnd ? { _, window in scrollToEnd(window) } : nil,
           canvas: floats ? .actualSize : nil)
    }

    /// Brings the panel's own scroll view to the last rows, so the app section and Quit draw.
    private static func scrollToEnd(_ window: NSWindow) {
        func scrolls(_ view: NSView) -> [NSScrollView] {
            (view as? NSScrollView).map { [$0] } ?? view.subviews.flatMap(scrolls)
        }
        for scroll in window.contentView.map(scrolls) ?? [] {
            guard let document = scroll.documentView else { continue }
            let end = max(0, document.frame.height - scroll.contentView.bounds.height)
            scroll.contentView.scroll(to: NSPoint(x: 0, y: document.isFlipped ? end : 0))
            scroll.reflectScrolledClipView(scroll.contentView)
        }
    }
}
