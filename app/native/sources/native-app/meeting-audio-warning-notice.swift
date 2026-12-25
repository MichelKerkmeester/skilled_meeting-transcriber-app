// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Audio Warning Notice
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The running meeting's microphone warning, where the person looks: under the recording bar on
// the meeting's page, under the sidebar's recording row on every other page, and at the head of
// the page in a window so narrow that it draws no sidebar. Each takes its own room in the
// layout, so none can cover Stop.
import SwiftUI

// MARK: - 1. RULES
enum MeetingAudioWarningRules {
    /// The words for this meeting, nil while its microphone is heard.
    static func message(_ warning: ActiveMeetingAudioWarning?, meetingID: Int64) -> String? {
        guard let warning, warning.meetingID == meetingID else { return nil }
        return warning.message
    }

    /// True while the window draws that meeting's page, which carries the warning itself.
    static func pageIsOpen(meetingID: Int64, tab: DashboardTab, navigation: MeetingsNavigationState,
                           searchActive: Bool) -> Bool {
        guard navigation == .document(meetingID) else { return false }
        return searchActive || tab == .meetings || tab == .meetingChat
    }

    /// The words for a place that is not the meeting's page, nil there while the page is open and
    /// says them itself.
    @MainActor
    static func messageAwayFromPage(_ appState: AppState, meetingID: Int64) -> String? {
        guard !pageIsOpen(meetingID: meetingID, tab: appState.selectedTab,
                          navigation: appState.meetingsNavigationState,
                          searchActive: appState.isSearchActive) else { return nil }
        return message(appState.activeMeetingAudioWarning, meetingID: meetingID)
    }

    /// What VoiceOver says for a change of the state: a warning that appears or changes its words.
    static func announcement(from old: ActiveMeetingAudioWarning?, to new: ActiveMeetingAudioWarning?) -> String? {
        guard new != old else { return nil }
        return new?.message
    }

    @MainActor
    static func speak(_ message: String) {
        AccessibilityNotification.Announcement(message).post()
    }
}

// MARK: - 2. MEETING PAGE
/// The notice under the live page's recording bar.
struct MeetingAudioWarningNotice: View {
    let appState: AppState
    let meetingID: Int64
    /// A page too low for its notices keeps a third of its height for the panes under them.
    var isShort = false

    var body: some View {
        if let message = MeetingAudioWarningRules.message(appState.activeMeetingAudioWarning, meetingID: meetingID) {
            TranscriberNotice(style: .warning, message: message)
                // The recording bar's edges, which the notice stands under.
                .transcriberPageGutter()
                .padding(.top, isShort ? TranscriberTheme.spacing4 : TranscriberTheme.spacing8)
                .padding(.bottom, isShort ? 0 : TranscriberTheme.spacing8)
        }
    }
}

// MARK: - 3. SIDEBAR
/// The notice under the sidebar's recording row. The collapsed rail has room for the glyph only,
/// which names the words in its tooltip and to VoiceOver.
struct MeetingAudioWarningSidebarNotice: View {
    let appState: AppState
    let meetingID: Int64
    let isCollapsed: Bool

    var body: some View {
        if let message = MeetingAudioWarningRules.messageAwayFromPage(appState, meetingID: meetingID) {
            if isCollapsed {
                TranscriberIcon(.warning, size: TranscriberTheme.glyphMedium, weight: .state, label: message)
                    .foregroundStyle(TranscriberTheme.warningText)
                    .frame(maxWidth: .infinity, minHeight: TranscriberTheme.controlHeight)
                    .contentShape(Rectangle())
                    .help(message)
            } else {
                TranscriberNotice(style: .warning, presentation: .compact, message: message)
                    .padding(.horizontal, TranscriberTheme.spacing8)
                    .padding(.bottom, TranscriberTheme.spacing6)
                    // A column that scrolls with a standing scroll bar lays out wider than it
                    // shows, and the words must wrap inside the part that shows.
                    .frame(maxWidth: rem(DashboardWindowLayout.sidebarWidth), alignment: .leading)
            }
        }
    }
}

// MARK: - 4. WINDOW WITHOUT A SIDEBAR
/// The notice at the head of the page while the layout draws no sidebar, so no recording row:
/// a narrow window with a meeting still open, on any page that is not the live meeting's own.
struct MeetingAudioWarningPageHeadNotice: View {
    let appState: AppState
    /// The window's width while it draws no sidebar, nil while the sidebar is there.
    let widthWithoutSidebar: CGFloat?

    var body: some View {
        if let widthWithoutSidebar, appState.isMeetingRecording, let meetingID = appState.activeMeetingCaptureID,
           let message = MeetingAudioWarningRules.messageAwayFromPage(appState, meetingID: meetingID) {
            TranscriberNotice(style: .warning, message: message)
                .padding(.horizontal, TranscriberTheme.spacing16)
                .padding(.vertical, TranscriberTheme.spacing8)
                // A page can lay out wider than a window this narrow, and the words must wrap
                // inside the part that shows.
                .frame(maxWidth: widthWithoutSidebar, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(TranscriberTheme.backgroundBase)
        }
    }
}
