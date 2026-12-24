// ───────────────────────────────────────────────────────────────
// MODULE: Status Panel Menu
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The status panel's root page and its pages, built fresh on every open from the live state.
// The order is pinned here so a test can read the titles without a running app.
// MARK: - 1. IMPORTS
import Foundation

// MARK: - 2. CONTENT
/// Everything the status panel's root page draws, with each row's action as a closure.
struct StatusPanelMenuContent {
    var upcomingSections: [TranscriberActionSection] = []
    var recordingRows: [StatusBarRecordingRow] = []
    var isRecordingRowEnabled: (StatusBarRecordingRow) -> Bool = { _ in true }
    var performRecordingRow: (StatusBarRecordingRow) -> Void = { _ in }
    var open: () -> Void = {}
    var recentActions: [TranscriberAction] = []
    var dictationModelSections: [TranscriberActionSection] = []
    var cleanupModelSections: [TranscriberActionSection] = []
    var meetingBackendSections: [TranscriberActionSection] = []
    var settings: () -> Void = {}
    var whatsNew: () -> Void = {}
    var checkForUpdates: (() -> Void)? = nil
    var quit: () -> Void = {}
}

// MARK: - 3. ROOT SECTIONS
/// The one order of the status panel: upcoming events, Open, the recording block, the choice
/// pages, the app rows and Quit, with a hairline between sections.
enum StatusPanelMenu {
    static let openTitle = "Open \(AppIdentity.displayName)"
    static let recentTitle = "Recent dictations"
    static let dictationModelTitle = "Dictation model"
    static let cleanupModelTitle = "Cleanup model"
    static let meetingBackendTitle = "Meeting summary provider"
    static let settingsTitle = "Settings…"
    static let whatsNewTitle = "What's new in \(AppIdentity.displayName)"
    static let checkForUpdatesTitle = "Check for updates…"
    static let quitTitle = "Quit \(AppIdentity.displayName)"
    static let noDictationsTitle = "No dictations yet"

    /// The key caps of the two app rows that also carry a key in the app menu.
    static let settingsShortcut = TranscriberShortcut(",", .command)
    static let quitShortcut = TranscriberShortcut("q", .command)

    static func sections(_ content: StatusPanelMenuContent) -> [TranscriberActionSection] {
        var root: [TranscriberActionSection] = []
        if !content.upcomingSections.isEmpty {
            root.append(contentsOf: content.upcomingSections)
        }
        root.append(TranscriberActionSection(id: "open", actions: [
            TranscriberAction(id: "open-app", title: openTitle, symbol: "arrow.up.right.square",
                         perform: content.open),
        ]))

        let recordingSections = recordingBlockSections(content)
        root.append(contentsOf: recordingSections)

        let recentList = content.recentActions.isEmpty
            ? [TranscriberAction(id: "no-dictations", title: noDictationsTitle, symbol: "clock", isEnabled: false)]
            : content.recentActions
        root.append(TranscriberActionSection(id: "recent", actions: [
            TranscriberAction(id: "recent-page", title: recentTitle, symbol: "clock",
                         children: [TranscriberActionSection(id: "recent-list", actions: recentList)]),
        ]))

        root.append(TranscriberActionSection(id: "dictation-model", actions: [
            TranscriberAction(id: "dictation-model-page", title: dictationModelTitle, symbol: "waveform",
                         children: content.dictationModelSections),
        ]))
        root.append(TranscriberActionSection(id: "cleanup-and-backend", actions: [
            TranscriberAction(id: "cleanup-model-page", title: cleanupModelTitle, symbol: "sparkles",
                         children: content.cleanupModelSections),
            TranscriberAction(id: "meeting-backend-page", title: meetingBackendTitle, symbol: "cloud",
                         children: content.meetingBackendSections),
        ]))

        root.append(TranscriberActionSection(id: "app", actions: [
            TranscriberAction(id: "settings", title: settingsTitle, symbol: "gearshape",
                         shortcut: settingsShortcut, perform: content.settings),
            TranscriberAction(id: "whats-new", title: whatsNewTitle, symbol: "sparkle", perform: content.whatsNew),
            TranscriberAction(id: "check-updates", title: checkForUpdatesTitle, symbol: "arrow.triangle.2.circlepath",
                         isEnabled: content.checkForUpdates != nil, perform: content.checkForUpdates ?? {}),
        ]))
        root.append(TranscriberActionSection(id: "quit", actions: [
            TranscriberAction(id: "quit-app", title: quitTitle, symbol: "power", shortcut: quitShortcut,
                         perform: content.quit),
        ]))
        return root
    }

    /// Splits the recording rows at their separators into untitled sections.
    static func recordingBlockSections(_ content: StatusPanelMenuContent) -> [TranscriberActionSection] {
        var sections: [TranscriberActionSection] = []
        var current: [TranscriberAction] = []
        var sectionIndex = 0

        func flush() {
            guard !current.isEmpty else { return }
            sectionIndex += 1
            sections.append(TranscriberActionSection(id: "recording-\(sectionIndex)", actions: current))
            current = []
        }

        for row in content.recordingRows {
            if row == .separator {
                flush()
                continue
            }
            current.append(action(for: row, content: content))
        }
        flush()
        return sections
    }

    private static func action(for row: StatusBarRecordingRow, content: StatusPanelMenuContent) -> TranscriberAction {
        let destructive: TranscriberAction.Role = (row == .discard || row == .discardProcessing) ? .destructive : .normal
        return TranscriberAction(id: "recording-" + row.id, title: row.title, symbol: symbol(for: row), role: destructive,
                            isEnabled: content.isRecordingRowEnabled(row)) {
            content.performRecordingRow(row)
        }
    }

    private static func symbol(for row: StatusBarRecordingRow) -> String {
        switch row {
        case .separator, .start, .keepRecording: return "play.circle"
        case .stop: return "stop.fill"
        case .pause, .pauseScreen: return "pause.fill"
        case .resume, .resumeScreen: return "play.fill"
        case .recordScreen, .preparingScreen: return "record.circle"
        case .stopScreen: return "stop.circle"
        case .discard, .discardProcessing: return "xmark.bin"
        }
    }
}

extension StatusBarRecordingRow {
    /// A stable identifier for accessibility and tests.
    var id: String {
        switch self {
        case .separator: return "separator"
        case .keepRecording: return "keep"
        case .stop: return "stop"
        case .pause: return "pause"
        case .resume: return "resume"
        case .recordScreen: return "record-screen"
        case .preparingScreen: return "preparing-screen"
        case .pauseScreen: return "pause-screen"
        case .resumeScreen: return "resume-screen"
        case .stopScreen: return "stop-screen"
        case .discard: return "discard"
        case .start: return "start"
        case .discardProcessing: return "discard-processing"
        }
    }
}
