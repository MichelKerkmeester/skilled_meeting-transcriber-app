// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Audio Warning View Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberCore
@testable import TranscriberApp

// MARK: - 1. FIXTURE
/// The dashboard over a temporary store with one recording meeting. The capture state is set as
/// the controller publishes it, so no microphone, call or window of the person is touched.
@MainActor
struct AudioWarningFixture {
    static let silent = MeetingMicHealthState.micAllZeroWhileSystemActive.userMessage!

    let controller: TranscriberController
    let meetingID: Int64
    let directory: URL
    var appState: AppState { controller.appState }

    init() throws {
        _ = NSApplication.shared
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("audio-warning-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
        try store.migrateIfNeeded()
        meetingID = try store.insertMeeting(
            title: "Synthetic sync", calendarEventID: nil, startTime: Date(), endTime: Date(),
            rawTranscript: "", formattedNotes: "", micAudioPath: nil, systemAudioPath: nil
        )
        try store.updateMeetingStatus(id: meetingID, status: .recording)
        let configStore = makeTestConfigStore(supportDirectory: directory)
        controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store, configStore: configStore
        )
        controller.testingIndicator.presentsWindows = false
        controller.syncAppState()
    }

    /// The live meeting is recording and its page is open.
    func openLivePage() {
        appState.selectedTab = .meetings
        appState.selectedMeetingID = meetingID
        appState.selectedMeetingRecord = controller.meeting(id: meetingID)
        appState.meetingsNavigationState = .document(meetingID)
        controller.syncAppState()
        appState.isMeetingRecording = true
        appState.activeMeetingCaptureID = meetingID
    }

    func openOtherPage(_ tab: DashboardTab) {
        appState.meetingsNavigationState = .browser
        appState.selectedMeetingID = nil
        appState.selectedTab = tab
    }

    func warn(_ message: String = silent, meeting: Int64? = nil) {
        appState.activeMeetingAudioWarning = ActiveMeetingAudioWarning(meetingID: meeting ?? meetingID, message: message)
    }

    func probe(width: CGFloat = 1100, height: CGFloat = 760,
               sidebar: DashboardSidebarPresentation = DashboardSidebarPresentation()) -> RenderedViewProbe<AnyView> {
        RenderedViewProbe(AnyView(
            DashboardRootView(appState: appState, controller: controller, sidebarPresentation: sidebar)
                .environment(\.meetingRecordingElapsedText, "21:09")
                .frame(width: width, height: height)
        ), width: width, height: height)
    }

    func remove() {
        try? FileManager.default.removeItem(at: directory)
    }
}

extension RenderedViewProbe {
    /// How many elements say `text`. One element can carry it in its label and its value.
    func count(of text: String) -> Int {
        nodes.filter { $0.text.contains { $0.contains(text) } }.count
    }
}

/// A page that is not the live meeting's own while the live meeting is still the open document,
/// which is what makes a narrow window drop its sidebar.
enum HiddenSidebarPage: CaseIterable {
    case dictionary, settings, anotherMeeting
}

extension AudioWarningFixture {
    /// The View menu and Settings change the page only, so the meeting stays the open document.
    func open(_ page: HiddenSidebarPage) throws {
        switch page {
        case .dictionary: appState.selectedTab = .dictionary
        case .settings: appState.selectedTab = .settings
        case .anotherMeeting:
            let other = try DictationStore(databaseURL: directory.appendingPathComponent("test.db")).insertMeeting(
                title: "Synthetic review", calendarEventID: nil, startTime: Date(), endTime: Date(),
                rawTranscript: "", formattedNotes: "", micAudioPath: nil, systemAudioPath: nil
            )
            controller.syncAppState()
            appState.isMeetingRecording = true
            appState.activeMeetingCaptureID = meetingID
            appState.selectedMeetingID = other
            appState.selectedMeetingRecord = controller.meeting(id: other)
            appState.meetingsNavigationState = .document(other)
        }
    }
}

// MARK: - 2. TESTS
@MainActor
@Suite("Meeting audio warning on screen", .serialized)
struct MeetingAudioWarningViewTests {
    @Test("the live page shows the warning while the state holds and drops it after")
    func livePageFollowsTheState() async throws {
        let fixture = try AudioWarningFixture()
        defer { fixture.remove() }
        fixture.openLivePage()
        let probe = fixture.probe()
        defer { probe.close() }
        await probe.settle()
        #expect(probe.count(of: AudioWarningFixture.silent) == 0)

        fixture.warn()
        await probe.settle()
        // Once: the sidebar does not repeat what the open page already says.
        #expect(probe.count(of: AudioWarningFixture.silent) == 1)

        fixture.appState.activeMeetingAudioWarning = nil
        await probe.settle()
        #expect(probe.count(of: AudioWarningFixture.silent) == 0)
    }

    @Test("another page of the app shows the warning by the running recording", arguments: [
        DashboardTab.dictionary, DashboardTab.dictations, DashboardTab.meetings,
    ])
    func otherPagesShowIt(_ tab: DashboardTab) async throws {
        let fixture = try AudioWarningFixture()
        defer { fixture.remove() }
        fixture.openLivePage()
        fixture.openOtherPage(tab)
        fixture.warn()
        let probe = fixture.probe()
        defer { probe.close() }
        await probe.settle()
        #expect(probe.count(of: AudioWarningFixture.silent) == 1)

        fixture.appState.activeMeetingAudioWarning = nil
        await probe.settle()
        #expect(probe.count(of: AudioWarningFixture.silent) == 0)
    }

    @Test("a window that drops its sidebar still shows the warning", arguments: HiddenSidebarPage.allCases)
    func hiddenSidebarShowsIt(_ page: HiddenSidebarPage) async throws {
        let fixture = try AudioWarningFixture()
        defer { fixture.remove() }
        fixture.openLivePage()
        try fixture.open(page)
        fixture.warn()
        let sidebar = DashboardSidebarPresentation()
        let probe = fixture.probe(width: 560, height: 700, sidebar: sidebar)
        defer { probe.close() }
        await probe.settle()
        #expect(sidebar.isHiddenByLayout)
        #expect(probe.count(of: AudioWarningFixture.silent) == 1)

        fixture.appState.activeMeetingAudioWarning = nil
        await probe.settle()
        #expect(probe.count(of: AudioWarningFixture.silent) == 0)
    }

    @Test("a window wide enough for the sidebar says it once on another meeting's page")
    func wideOtherMeetingSaysItOnce() async throws {
        let fixture = try AudioWarningFixture()
        defer { fixture.remove() }
        fixture.openLivePage()
        try fixture.open(.anotherMeeting)
        fixture.warn()
        let probe = fixture.probe()
        defer { probe.close() }
        await probe.settle()
        #expect(probe.count(of: AudioWarningFixture.silent) == 1)
    }

    @Test("the collapsed sidebar says the warning too")
    func railSaysIt() async throws {
        let fixture = try AudioWarningFixture()
        defer { fixture.remove() }
        fixture.openLivePage()
        fixture.openOtherPage(.dictionary)
        fixture.warn()
        let rail = DashboardSidebarPresentation()
        rail.toggle()
        let probe = fixture.probe(sidebar: rail)
        defer { probe.close() }
        await probe.settle()
        #expect(rail.isCollapsed)
        #expect(probe.count(of: AudioWarningFixture.silent) >= 1)
    }

    @Test("a warning of another meeting stays off this one")
    func otherMeetingsWarningStaysOff() async throws {
        let fixture = try AudioWarningFixture()
        defer { fixture.remove() }
        fixture.openLivePage()
        fixture.warn(meeting: fixture.meetingID + 1)
        let probe = fixture.probe()
        defer { probe.close() }
        await probe.settle()
        #expect(probe.count(of: AudioWarningFixture.silent) == 0)
    }
}
