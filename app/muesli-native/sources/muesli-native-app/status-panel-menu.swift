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
    var upcomingSections: [MuesliActionSection] = []
    var recordingRows: [StatusBarRecordingRow] = []
    var isRecordingRowEnabled: (StatusBarRecordingRow) -> Bool = { _ in true }
    var performRecordingRow: (StatusBarRecordingRow) -> Void = { _ in }
    var open: () -> Void = {}
    var recentActions: [MuesliAction] = []
    var dictationModelSections: [MuesliActionSection] = []
    var cleanupModelSections: [MuesliActionSection] = []
    var meetingBackendSections: [MuesliActionSection] = []
    var timeTurnerSections: [MuesliActionSection] = []
    var vidshotTitle: String? = nil
    var vidshot: () -> Void = {}
    var settings: () -> Void = {}
    var whatsNew: () -> Void = {}
    var checkForUpdates: (() -> Void)? = nil
    var quit: () -> Void = {}
}

// MARK: - 3. ROOT SECTIONS
/// The one order of the status panel: upcoming events, Open, the recording block, the choice
/// pages, Time Turner, the app rows and Quit, with a hairline between sections.
enum StatusPanelMenu {
    static let openTitle = "Open \(AppIdentity.displayName)"
    static let recentTitle = "Recent dictations"
    static let dictationModelTitle = "Dictation model"
    static let cleanupModelTitle = "Cleanup model"
    static let meetingBackendTitle = "Meeting summary backend"
    static let timeTurnerTitle = "Time Turner"
    static let settingsTitle = "Settings…"
    static let whatsNewTitle = "What's New in \(AppIdentity.displayName)"
    static let checkForUpdatesTitle = "Check for updates…"
    static let quitTitle = "Quit \(AppIdentity.displayName)"
    static let noDictationsTitle = "No dictations yet"

    static func sections(_ content: StatusPanelMenuContent) -> [MuesliActionSection] {
        var root: [MuesliActionSection] = []
        if !content.upcomingSections.isEmpty {
            root.append(contentsOf: content.upcomingSections)
        }
        root.append(MuesliActionSection(id: "open", actions: [
            MuesliAction(id: "open-app", title: openTitle, symbol: "arrow.up.right.square",
                         perform: content.open),
        ]))

        var recordingSections = recordingBlockSections(content)
        if content.vidshotTitle != nil, !content.recordingRows.contains(.start) {
            recordingSections.append(MuesliActionSection(id: "vidshot", actions: [
                MuesliAction(id: "vidshot-row", title: content.vidshotTitle ?? "Vidshot", symbol: "record.circle",
                             perform: content.vidshot),
            ]))
        }
        root.append(contentsOf: recordingSections)

        let recentList = content.recentActions.isEmpty
            ? [MuesliAction(id: "no-dictations", title: noDictationsTitle, symbol: "clock", isEnabled: false)]
            : content.recentActions
        root.append(MuesliActionSection(id: "recent", actions: [
            MuesliAction(id: "recent-page", title: recentTitle, symbol: "clock",
                         children: [MuesliActionSection(id: "recent-list", actions: recentList)]),
        ]))

        root.append(MuesliActionSection(id: "dictation-model", actions: [
            MuesliAction(id: "dictation-model-page", title: dictationModelTitle, symbol: "waveform",
                         children: content.dictationModelSections),
        ]))
        root.append(MuesliActionSection(id: "cleanup-and-backend", actions: [
            MuesliAction(id: "cleanup-model-page", title: cleanupModelTitle, symbol: "sparkles",
                         children: content.cleanupModelSections),
            MuesliAction(id: "meeting-backend-page", title: meetingBackendTitle, symbol: "cloud",
                         children: content.meetingBackendSections),
        ]))
        root.append(MuesliActionSection(id: "time-turner", actions: [
            MuesliAction(id: "time-turner-page", title: timeTurnerTitle, symbol: "clock.counterclockwise",
                         children: content.timeTurnerSections),
        ]))

        root.append(MuesliActionSection(id: "app", actions: [
            MuesliAction(id: "settings", title: settingsTitle, symbol: "gearshape", perform: content.settings),
            MuesliAction(id: "whats-new", title: whatsNewTitle, symbol: "sparkle", perform: content.whatsNew),
            MuesliAction(id: "check-updates", title: checkForUpdatesTitle, symbol: "arrow.triangle.2.circlepath",
                         isEnabled: content.checkForUpdates != nil, perform: content.checkForUpdates ?? {}),
        ]))
        root.append(MuesliActionSection(id: "quit", actions: [
            MuesliAction(id: "quit-app", title: quitTitle, symbol: "power", perform: content.quit),
        ]))
        return root
    }

    /// Splits the recording rows at their separators into untitled sections, putting Vidshot
    /// beside Start meeting recording when idle.
    static func recordingBlockSections(_ content: StatusPanelMenuContent) -> [MuesliActionSection] {
        var sections: [MuesliActionSection] = []
        var current: [MuesliAction] = []
        var sectionIndex = 0

        func flush() {
            guard !current.isEmpty else { return }
            sectionIndex += 1
            sections.append(MuesliActionSection(id: "recording-\(sectionIndex)", actions: current))
            current = []
        }

        for row in content.recordingRows {
            if row == .separator {
                flush()
                continue
            }
            current.append(action(for: row, content: content))
            if row == .start, let vidshotTitle = content.vidshotTitle {
                current.append(MuesliAction(id: "vidshot-row", title: vidshotTitle, symbol: "record.circle",
                                            perform: content.vidshot))
            }
        }
        flush()
        return sections
    }

    private static func action(for row: StatusBarRecordingRow, content: StatusPanelMenuContent) -> MuesliAction {
        let destructive: MuesliAction.Role = (row == .discard || row == .discardProcessing) ? .destructive : .normal
        return MuesliAction(id: "recording-" + row.id, title: row.title, symbol: symbol(for: row), role: destructive,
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
