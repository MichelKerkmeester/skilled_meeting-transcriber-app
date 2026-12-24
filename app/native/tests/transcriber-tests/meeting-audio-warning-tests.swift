// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Audio Warning Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberApp

// MARK: - 1. RULES AND VOICEOVER
@MainActor
@Suite("Meeting audio warning", .serialized)
struct MeetingAudioWarningTests {
    private let silent = ActiveMeetingAudioWarning(meetingID: 7, message: AudioWarningFixture.silent)
    private let missing = ActiveMeetingAudioWarning(
        meetingID: 7, message: MeetingMicHealthState.micCallbacksMissing.userMessage!)

    @Test("the open page of the meeting counts, any other place does not")
    func pageIsOpen() {
        func open(_ tab: DashboardTab, _ navigation: MeetingsNavigationState, search: Bool = false) -> Bool {
            MeetingAudioWarningRules.pageIsOpen(meetingID: 7, tab: tab, navigation: navigation, searchActive: search)
        }
        #expect(open(.meetings, .document(7)))
        #expect(open(.meetingChat, .document(7)))
        #expect(open(.dictionary, .document(7), search: true))
        #expect(!open(.dictionary, .document(7)))
        #expect(!open(.meetings, .document(8)))
        #expect(!open(.meetings, .browser))
    }

    @Test("an appearing or changed warning is said, a repeated or cleared one is not")
    func announcementRule() {
        #expect(MeetingAudioWarningRules.announcement(from: nil, to: silent) == silent.message)
        #expect(MeetingAudioWarningRules.announcement(from: silent, to: silent) == nil)
        #expect(MeetingAudioWarningRules.announcement(from: silent, to: missing) == missing.message)
        #expect(MeetingAudioWarningRules.announcement(from: silent, to: nil) == nil)
    }

    @Test("each appearance is said once, whichever pages show it")
    func saidOncePerAppearance() async throws {
        let fixture = try AudioWarningFixture()
        defer { fixture.remove() }
        var said: [String] = []
        fixture.appState.speakMeetingAudioWarning = { said.append($0) }
        fixture.openLivePage()
        let probe = fixture.probe()
        defer { probe.close() }
        await probe.settle()

        // The controller publishes the whole state again on every sync.
        fixture.warn()
        fixture.warn()
        await probe.settle()
        fixture.openOtherPage(.dictionary)
        await probe.settle()
        fixture.openOtherPage(.meetings)
        fixture.warn()
        await probe.settle()
        #expect(said == [silent.message])

        fixture.appState.activeMeetingAudioWarning = nil
        fixture.warn()
        #expect(said == [silent.message, silent.message])
    }
}

// MARK: - 2. ROOM AT EVERY ZOOM
/// The notice takes room from the panes below it and never from Stop. It changes the
/// process-wide zoom, so it runs only in its own process.
@MainActor
@Suite("Meeting audio warning at zoom", .serialized,
       .enabled(if: ProcessInfo.processInfo.environment["TRANSCRIBER_ZOOM_GLOBAL_TESTS"] == "1"))
struct MeetingAudioWarningZoomTests {
    private func setZoom(_ step: TranscriberZoomStep) {
        TranscriberTheme.zoom.set(step)
        UserDefaults.standard.removeObject(forKey: TranscriberZoom.preferenceKey)
    }

    private func frame(_ node: RenderedAccessibilityNode) -> CGRect? {
        (node.node.value(forKey: "accessibilityFrame") as? NSValue)?.rectValue
    }

    @Test("the notice keeps inside the window and clear of Stop", arguments: [
        (TranscriberZoomStep.percent100, CGSize(width: 520, height: 600)),
        (.percent100, CGSize(width: 1100, height: 760)),
        (.percent150, CGSize(width: 780, height: 900)),
        (.percent150, CGSize(width: 1440, height: 900)),
        (.percent200, CGSize(width: 1040, height: 900)),
        (.percent200, CGSize(width: 1440, height: 900)),
    ])
    func keepsItsPlace(_ step: TranscriberZoomStep, _ size: CGSize) async throws {
        setZoom(step)
        defer { setZoom(.percent100) }
        let fixture = try AudioWarningFixture()
        defer { fixture.remove() }
        fixture.openLivePage()
        fixture.warn()
        let probe = fixture.probe(width: size.width, height: size.height)
        defer { probe.close() }
        await probe.settle(12)
        #expect(TranscriberTheme.zoom.step == step)

        let window = probe.window.frame
        let notice = try #require(probe.node(containing: AudioWarningFixture.silent).flatMap(frame))
        let stops = probe.nodes.filter { $0.role == "AXButton" && $0.text.contains(TranscriberRecordingBarLogic.stopTitle) }
        let stop = try #require(stops.first.flatMap(frame))
        #expect(window.insetBy(dx: -1, dy: -1).contains(notice), "notice \(notice) in \(window)")
        #expect(window.insetBy(dx: -1, dy: -1).contains(stop), "stop \(stop) in \(window)")
        #expect(!notice.intersects(stop))
        // Screen coordinates grow upwards, so below means a smaller y.
        #expect(notice.maxY <= stop.minY)
    }

    @Test("a window without a sidebar keeps the notice inside and clear of every button", arguments: [
        (TranscriberZoomStep.percent150, CGSize(width: 780, height: 900)),
        (.percent150, CGSize(width: 800, height: 760)),
        (.percent200, CGSize(width: 1040, height: 900)),
    ], HiddenSidebarPage.allCases)
    func keepsItsPlaceWithoutSidebar(_ window: (TranscriberZoomStep, CGSize), _ page: HiddenSidebarPage) async throws {
        let (step, size) = window
        setZoom(step)
        defer { setZoom(.percent100) }
        let fixture = try AudioWarningFixture()
        defer { fixture.remove() }
        fixture.openLivePage()
        try fixture.open(page)
        // Longer than the real words, so a notice as wide as a page that overflows would not wrap.
        let words = [AudioWarningFixture.silent, AudioWarningFixture.silent].joined(separator: " ")
        fixture.warn(words)
        let sidebar = DashboardSidebarPresentation()
        let probe = fixture.probe(width: size.width, height: size.height, sidebar: sidebar)
        defer { probe.close() }
        await probe.settle(12)
        #expect(TranscriberTheme.zoom.step == step)
        #expect(sidebar.isHiddenByLayout)

        let notice = try #require(probe.node(containing: AudioWarningFixture.silent).flatMap(frame))
        #expect(probe.window.frame.insetBy(dx: -1, dy: -1).contains(notice), "notice \(notice) in \(probe.window.frame)")
        for button in probe.nodes where button.role == "AXButton" {
            guard let other = frame(button) else { continue }
            #expect(!notice.insetBy(dx: 1, dy: 1).intersects(other), "notice \(notice) over \(button.text) \(other)")
        }
    }
}
