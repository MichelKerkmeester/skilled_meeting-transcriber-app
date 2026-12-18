// ───────────────────────────────────────────────────────────────
// MODULE: Status Panel Menu Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import MuesliNativeApp

@Suite("Status panel menu")
struct StatusPanelMenuTests {
    private func idleContent() -> StatusPanelMenuContent {
        var content = StatusPanelMenuContent()
        content.recordingRows = StatusBarRecordingRow.rows(isRecording: false, isPaused: false,
                                                          isCallEndCountdownActive: false,
                                                          screen: .idle(preparing: false),
                                                          canDiscardProcessing: false)
        content.recentActions = [MuesliAction(id: "recent-0", title: "A dictation", symbol: "doc.on.doc")]
        content.dictationModelSections = [MuesliActionSection(id: "dictation-local", title: "On This Mac", actions: [
            MuesliAction(id: "dictation-local-one", title: "One", symbol: "cpu", mark: .on),
        ], kind: .radio)]
        content.cleanupModelSections = [MuesliActionSection(id: "cleanup-enable", actions: [
            MuesliAction(id: "cleanup-toggle-on", title: "Turn on cleanup", symbol: "sparkles"),
        ])]
        content.meetingBackendSections = [MuesliActionSection(id: "meeting-backend", actions: [
            MuesliAction(id: "meeting-backend-a", title: "Anthropic", symbol: "cloud", mark: .on),
        ], kind: .radio)]
        content.timeTurnerSections = [MuesliActionSection(id: "tt-enable", actions: [
            MuesliAction(id: "tt-enable-row", title: "Enable Time Turner…", symbol: "play.circle"),
        ])]
        return content
    }

    @Test("The root page lists Open, the recording block, the pages, the app rows and Quit in one order")
    func rootOrder() {
        let sections = StatusPanelMenu.sections(idleContent())
        #expect(sections.map(\.id) == ["open", "recording-1", "recent", "dictation-model", "cleanup-and-backend",
                                       "time-turner", "app", "quit"])
        let titles = sections.flatMap(\.actions).map(\.title)
        #expect(titles == [
            "Open Skilled Transcriber",
            "Start meeting recording",
            "Recent dictations",
            "Dictation model",
            "Cleanup model",
            "Meeting summary backend",
            "Time Turner",
            "Settings…",
            "What's New in Skilled Transcriber",
            "Check for updates…",
            "Quit Skilled Transcriber",
        ])
        let root = sections.flatMap(\.actions)
        #expect(root.first { $0.id == "recent-page" }?.children?.first?.actions.first?.title == "A dictation")
        #expect(root.first { $0.id == "dictation-model-page" }?.children?.first?.title == "On This Mac")
        #expect(root.first { $0.id == "check-updates" }?.isEnabled == false)
    }

    @Test("While recording, Stop leads, Discard sits alone and apart in the last group, and destructive rows are coral")
    func recordingOrder() {
        var content = idleContent()
        content.recordingRows = StatusBarRecordingRow.rows(isRecording: true, isPaused: false,
                                                          isCallEndCountdownActive: false,
                                                          screen: .idle(preparing: false),
                                                          canDiscardProcessing: false)
        let sections = StatusPanelMenu.sections(content)
        let recording = sections.filter { $0.id.hasPrefix("recording-") }
        #expect(recording.count == 2)
        #expect(recording[0].actions.map(\.title) == ["Stop meeting recording", "Pause meeting recording", "Record screen…"])
        #expect(recording[1].actions.map(\.title) == ["Stop and discard recording…"])
        #expect(recording[1].actions.first?.role == .destructive)
        let flat = sections.flatMap(\.actions)
        let stopIndex = flat.firstIndex { $0.title == "Stop meeting recording" } ?? -1
        let discardIndex = flat.firstIndex { $0.title == "Stop and discard recording…" } ?? -1
        #expect(discardIndex - stopIndex >= 3)
        #expect(flat.first { $0.title == "Record screen…" }?.isEnabled == true)
        content.isRecordingRowEnabled = { $0 == .recordScreen ? false : true }
        let disabled = StatusPanelMenu.sections(content).flatMap(\.actions).first { $0.title == "Record screen…" }
        #expect(disabled?.isEnabled == false)
    }

    @Test("Vidshot moves up beside Start meeting recording when idle and appears as its own row while recording")
    func vidshotPlacement() {
        var content = idleContent()
        content.vidshotTitle = "Start Vidshot"
        let idle = StatusPanelMenu.sections(content).flatMap(\.actions).map(\.title)
        let start = idle.firstIndex(of: "Start meeting recording") ?? -1
        #expect(idle.indices.contains(start + 1) && idle[start + 1] == "Start Vidshot")
        content.recordingRows = StatusBarRecordingRow.rows(isRecording: true, isPaused: false,
                                                          isCallEndCountdownActive: false,
                                                          screen: .idle(preparing: false),
                                                          canDiscardProcessing: false)
        let recording = StatusPanelMenu.sections(content)
        #expect(recording.contains { $0.id == "vidshot" && $0.actions.first?.title == "Start Vidshot" })
    }

    @Test("An empty recent dictations page shows one dimmed row and a discardable processing stop sits apart after Start")
    func emptyRecentAndProcessingDiscard() {
        var content = idleContent()
        content.recentActions = []
        content.recordingRows = StatusBarRecordingRow.rows(isRecording: false, isPaused: false,
                                                          isCallEndCountdownActive: false,
                                                          screen: .idle(preparing: false),
                                                          canDiscardProcessing: true)
        let sections = StatusPanelMenu.sections(content)
        let recentPage = sections.flatMap(\.actions).first { $0.id == "recent-page" }?.children?.first?.actions
        #expect(recentPage?.count == 1)
        #expect(recentPage?.first?.title == "No dictations yet")
        #expect(recentPage?.first?.isEnabled == false)
        let recording = sections.filter { $0.id.hasPrefix("recording-") }.flatMap(\.actions).map(\.title)
        #expect(recording == ["Start meeting recording", "Discard and stop processing…"])
        let discard = sections.filter { $0.id.hasPrefix("recording-") }.flatMap(\.actions).last
        #expect(discard?.role == .destructive)
    }

    @Test("Check for updates stays visible dimmed without an updater and is enabled with one")
    func checkUpdates() {
        var content = idleContent()
        content.checkForUpdates = {}
        let enabled = StatusPanelMenu.sections(content).flatMap(\.actions).first { $0.id == "check-updates" }
        #expect(enabled?.isEnabled == true)
    }
}
