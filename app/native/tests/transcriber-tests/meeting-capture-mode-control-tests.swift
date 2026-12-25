// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Capture Mode Control Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The capture mode control's state and copy: the live switch between the click and the engine's
// answer, the refused-switch readback, the event resolution the Today card reads, the stored
// summary on the meeting header, the key, the action panel items, the floating panel's hit
// zones and the notification's chevron menu.
import AppKit
import Foundation
import TranscriberCore
import Testing
@testable import TranscriberApp

@Suite("MeetingCaptureModeControl")
@MainActor
struct MeetingCaptureModeControlTests {

    // MARK: Live switch state

    @Test("an accepted switch shows the new mode at once and then reads it back from the engine")
    func acceptedSwitch() {
        var state = MeetingCaptureModeSwitchState()
        let accepted1 = state.request(.inPerson, active: .call)
        #expect(accepted1)
        #expect(state.isSwitching)
        // The confirmed mode stays in the selector; the pending notice names the request.
        #expect(state.displayed(active: .call) == .call)
        #expect(state.presentation(active: .call).pendingTitle == "Switching to In person…")
        #expect(state.presentation(active: .call).pendingMessage == "Waiting for call audio.")
        state.finish(applied: true)
        #expect(!state.isSwitching)
        #expect(state.notice == nil)
        // The engine now reports in person, and the control follows it.
        #expect(state.displayed(active: .inPerson) == .inPerson)
    }

    @Test("a refused switch reads back the old mode and names what it could not do")
    func refusedSwitchReadsBackTheOldMode() {
        var state = MeetingCaptureModeSwitchState()
        let accepted2 = state.request(.call, active: .inPerson)
        #expect(accepted2)
        state.finish(applied: false)
        // The engine keeps in person, so the control snaps back to it.
        #expect(state.displayed(active: .inPerson) == .inPerson)
        #expect(state.notice == "Couldn't switch to Live meeting")
        let presentation = state.presentation(active: .inPerson)
        #expect(presentation.mode == .inPerson)
        #expect(presentation.notice == "Couldn't switch to Live meeting")
        #expect(presentation.refusalMessage == "Call audio is off.")
        #expect(presentation.trailingDetail == "Microphone only")
        #expect(presentation.canRetry)
        #expect(presentation.retryMode == .call)
        #expect(MeetingCaptureModeControl.retryTitle == "Try again")
        state.clearNotice()
        #expect(state.notice == nil)
    }

    @Test("a new request clears the last refusal")
    func newRequestClearsTheNotice() {
        var state = MeetingCaptureModeSwitchState()
        _ = state.request(.call, active: .inPerson)
        state.finish(applied: false)
        let accepted3 = state.request(.call, active: .inPerson)
        #expect(accepted3)
        #expect(state.notice == nil)
    }

    @Test("Retry repeats the refused request and clears the notice")
    func retryRepeatsFailedRequest() {
        var state = MeetingCaptureModeSwitchState()
        _ = state.request(.call, active: .inPerson)
        state.finish(applied: false)
        #expect(state.notice == "Couldn't switch to Live meeting")
        let retried = state.retry(active: .inPerson)
        #expect(retried)
        #expect(state.notice == nil)
        #expect(state.isSwitching)
        #expect(state.presentation(active: .inPerson).pendingTitle == "Switching to Live meeting…")
        state.finish(applied: true)
        #expect(state.displayed(active: .call) == .call)
        #expect(state.presentation(active: .call).trailingDetail == "Microphone and call audio")
        let noRetry = state.retry(active: .call)
        #expect(!noRetry)
    }

    @Test("no request while one runs, for the mode in force, or with nothing recording")
    func refusedRequests() {
        var state = MeetingCaptureModeSwitchState()
        let accepted4 = state.request(.call, active: .call)
        #expect(!accepted4)
        let accepted5 = state.request(.call, active: nil)
        #expect(!accepted5)
        let accepted6 = state.request(.inPerson, active: .call)
        #expect(accepted6)
        let accepted7 = state.request(.call, active: .call)
        #expect(!accepted7)
        #expect(state.displayed(active: nil) == nil)
        #expect(state.presentation(active: nil).mode == nil)
        #expect(state.presentation(active: nil).isSwitching)
        #expect(state.presentation(active: nil).notice == nil)
    }

    // MARK: Copy and resolution

    @Test("the two modes have their own symbols, toggle into each other and name the switch")
    func copy() {
        #expect(MeetingCaptureModeControl.symbol(for: .call) == "person.2.wave.2")
        #expect(MeetingCaptureModeControl.symbol(for: .inPerson) == "person.2")
        #expect(MeetingCaptureModeSwitchMetrics.iconCompactSegment.width == 26)
        #expect(MeetingCaptureModeSwitchMetrics.iconCompactSegment.height == 18)
        #expect(MeetingCaptureModeSwitchMetrics.minimumHitHeight == 24)
        #expect(MeetingCaptureMode.call.toggled == .inPerson)
        #expect(MeetingCaptureMode.inPerson.toggled == .call)
        #expect(MeetingCaptureModeControl.switchTitle(from: .call) == "Switch to In person")
        #expect(MeetingCaptureModeControl.switchTitle(from: .inPerson) == "Switch to Live meeting")
        #expect(MeetingCaptureModeControl.help(for: .inPerson) == "In person: mic only, like a voice note.")
        #expect(MeetingCaptureModeControl.controlHelp(current: .call)
            == "Live meeting: call audio plus your mic, speakers split. Switch to In person with Command-L.")
    }

    @Test("the capture switch draws one ring around the track while a segment shows focus")
    func groupFocusRing() throws {
        #expect(MeetingCaptureModeControl.showsGroupFocusRing(isAnySegmentFocused: true, forced: nil,
                                                              keyboardNavigation: true, isEnabled: true))
        #expect(!MeetingCaptureModeControl.showsGroupFocusRing(isAnySegmentFocused: true, forced: nil,
                                                               keyboardNavigation: false, isEnabled: true))
        #expect(MeetingCaptureModeControl.showsGroupFocusRing(isAnySegmentFocused: false, forced: .focused,
                                                              keyboardNavigation: false, isEnabled: true))
        #expect(!MeetingCaptureModeControl.showsGroupFocusRing(isAnySegmentFocused: false, forced: nil,
                                                               keyboardNavigation: true, isEnabled: true))
        // Read before the check: with a forced state in the call, the check reports true for a rule
        // that returned false.
        let ringWhileOff = MeetingCaptureModeControl.showsGroupFocusRing(
            isAnySegmentFocused: true, forced: .focused, keyboardNavigation: true, isEnabled: false)
        let ringWhileForcedOff = MeetingCaptureModeControl.showsGroupFocusRing(
            isAnySegmentFocused: true, forced: .disabled, keyboardNavigation: true, isEnabled: true)
        #expect(!ringWhileOff)
        #expect(!ringWhileForcedOff)
        #expect(MeetingCaptureModeSwitchMetrics.inset == 2)
        #expect(MeetingCaptureModeSwitchMetrics.minimumHitHeight == 24)

        let designSystem = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("sources/native-app/design-system")
        let captureSource = try String(contentsOf: designSystem
            .appendingPathComponent("molecules/capture-mode-switch.swift"), encoding: .utf8)
        #expect(captureSource.contains("suppressesFocusRing: showsGroupFocusRing"))
        #expect(captureSource.contains(".focused($focusedSegment, equals: option)"))
        #expect(captureSource.contains(
            ".transcriberFocusRing(RoundedRectangle(cornerRadius: trackRadius), isFocused: showsGroupFocusRing)"))
        let buttonSource = try String(contentsOf: designSystem
            .appendingPathComponent("atoms/button-style.swift"), encoding: .utf8)
        #expect(buttonSource.contains("isFocused: showsFocus && !suppressesFocusRing"))
    }

    @Test("an upcoming card shows its own choice, else the default against its link")
    func eventResolution() {
        let choices: [String: MeetingCaptureMode] = ["linked": .inPerson]
        #expect(MeetingCaptureModeControl.eventMode(choices: choices, eventID: "linked", hasMeetingLink: true,
                                                    fallback: .automatic) == .inPerson)
        #expect(MeetingCaptureModeControl.eventMode(choices: choices, eventID: "room", hasMeetingLink: false,
                                                    fallback: .automatic) == .inPerson)
        #expect(MeetingCaptureModeControl.eventMode(choices: choices, eventID: "call", hasMeetingLink: true,
                                                    fallback: .automatic) == .call)
        #expect(MeetingCaptureModeControl.eventMode(choices: choices, eventID: "call", hasMeetingLink: true,
                                                    fallback: .inPerson) == .inPerson)
    }

    @Test("a card keeps its choice under the event id the controller consumes at the start")
    func choiceKeyMatchesTheController() {
        let event = UnifiedCalendarEvent(id: "evt-1", title: "Telodo roadmap sync", startDate: .distantFuture,
                                         endDate: .distantFuture, isAllDay: false, source: .eventKit)
        #expect(MeetingCaptureModeControl.choiceKey(for: event) == event.resolvedCalendarOccurrence.eventID)
        var choices = MeetingCaptureModeChoices()
        choices.set(.inPerson, forEventID: MeetingCaptureModeControl.choiceKey(for: event))
        let consumed = choices.consume(forEventID: event.resolvedCalendarOccurrence.eventID)
        #expect(consumed == .inPerson)
    }

    @Test("the header names a stored mode, a single switch and a busier ledger")
    func storedSummary() {
        #expect(MeetingCaptureModeControl.summary(mode: nil, segments: []) == nil)
        #expect(MeetingCaptureModeControl.summary(mode: .inPerson, segments: []) == "In person")
        let one = [MeetingCaptureModeSegment(mode: .call, start: 0, end: 720),
                   MeetingCaptureModeSegment(mode: .inPerson, start: 720, end: 2_400)]
        #expect(MeetingCaptureModeControl.summary(mode: .call, segments: one) == "Live meeting, then In person")
        #expect(MeetingCaptureModeControl.segmentsHelp(one) == "Live meeting 0:00 to 12:00, In person 12:00 to 40:00")
        let two = one + [MeetingCaptureModeSegment(mode: .call, start: 2_400, end: 4_000)]
        #expect(MeetingCaptureModeControl.summary(mode: .call, segments: two) == "Live meeting, 2 switches")
        #expect(MeetingCaptureModeControl.clock(3_725) == "1:02:05")
        #expect(MeetingCaptureModeControl.segmentsHelp([]) == nil)
    }

    @Test("the meta line puts the mode after the length and before the people")
    func metaLineOrder() {
        let line = MeetingDetailHeaderLogic.metaLine(
            startTime: "2025-10-09T09:53:00Z", durationSeconds: 1_500, showsDuration: true,
            isGranolaImport: false, people: ["Avery Quinn"], captureMode: "In person",
            locale: Locale(identifier: "en_GB"), timeZone: TimeZone(identifier: "UTC")!
        )
        #expect(line.hasSuffix("· 25m · In person · Avery Quinn"))
        let without = MeetingDetailHeaderLogic.metaLine(
            startTime: "2025-10-09T09:53:00Z", durationSeconds: 1_500, showsDuration: true,
            isGranolaImport: false, people: [], captureMode: nil,
            locale: Locale(identifier: "en_GB"), timeZone: TimeZone(identifier: "UTC")!
        )
        #expect(without.hasSuffix("· 25m"))
    }

    // MARK: Keys and actions

    @Test("Command-L is free in the app menu and answered by the list and the meeting page")
    func shortcutIsFree() {
        let menu = AppDelegate().standardMenus().mainMenu
        #expect(MeetingCaptureModeControl.shortcut.label == "⌘L")
        #expect(!MeetingCaptureModeControl.shortcut.isOwned(by: menu))
        #expect(MeetingsBottomEdge.listShortcuts.contains(MeetingCaptureModeControl.shortcut))
        #expect(MeetingDetailShortcuts.pageShortcuts.contains(MeetingCaptureModeControl.shortcut))
        #expect(MeetingCaptureModeControl.shortcut != MeetingsBottomEdge.todayShortcut)
        #expect(TranscriberKeyRouting.command(for: MeetingCaptureModeControl.shortcut, focus: .none, menuOwnsShortcut: false)
            == .shortcut(MeetingCaptureModeControl.shortcut))
    }

    @Test("a live meeting page offers the switch with its key, and holds it while a switch runs")
    func meetingPageAction() {
        var state = MeetingDetailChromeState(status: .recording, documentMode: .notes)
        state.isCapturing = true
        state.captureMode = .call
        let item = MeetingDetailActionLogic.groups(state).flatMap(\.items).first { $0.id == .switchCaptureMode }
        #expect(item?.title == "Switch to In person")
        #expect(item?.shortcut == MeetingDetailShortcuts.captureMode)
        #expect(item?.isEnabled == true)
        let sections = MeetingDetailActionLogic.groups(state).map { group in
            TranscriberActionSection(id: group.id, actions: group.items.map {
                TranscriberAction(id: $0.id.rawValue, title: $0.title, symbol: $0.symbol, shortcut: $0.shortcut,
                             isEnabled: $0.isEnabled, shortcutIsMenuOwned: $0.shortcutIsMenuOwned)
            })
        }
        #expect(TranscriberActionPanelLogic.action(for: MeetingDetailShortcuts.captureMode, in: sections)?.id == "switchCaptureMode")

        state.isSwitchingCaptureMode = true
        let busy = MeetingDetailActionLogic.groups(state).flatMap(\.items).first { $0.id == .switchCaptureMode }
        #expect(busy?.isEnabled == false)

        // A refused switch leaves the engine in person, and the item offers the call again.
        state.isSwitchingCaptureMode = false
        state.captureMode = .inPerson
        let back = MeetingDetailActionLogic.groups(state).flatMap(\.items).first { $0.id == .switchCaptureMode }
        #expect(back?.title == "Switch to Live meeting")

        let finished = MeetingDetailChromeState(status: .completed, documentMode: .notes)
        #expect(!MeetingDetailActionLogic.ids(finished).contains(.switchCaptureMode))
    }

    // MARK: Floating panel

    @Test("the floating transcript header gives each half of the mode control its own zone")
    func floatingPanelZones() {
        let frame = NSRect(x: 0, y: 0, width: 360, height: 320)
        let y: CGFloat = 300
        #expect(FloatingMeetingTranscriptInteraction.action(at: NSPoint(x: 260, y: y), in: frame) == .togglePause)
        #expect(FloatingMeetingTranscriptInteraction.action(at: NSPoint(x: 230, y: y), in: frame, showsCaptureMode: true)
            == .captureMode(.inPerson))
        #expect(FloatingMeetingTranscriptInteraction.action(at: NSPoint(x: 200, y: y), in: frame, showsCaptureMode: true)
            == .captureMode(.call))
        #expect(FloatingMeetingTranscriptInteraction.action(at: NSPoint(x: 100, y: y), in: frame, showsCaptureMode: true)
            == .openMeeting)
        // Without a live mode the same points open the meeting, as before.
        #expect(FloatingMeetingTranscriptInteraction.action(at: NSPoint(x: 230, y: y), in: frame) == .openMeeting)
        #expect(FloatingMeetingTranscriptInteraction.action(at: NSPoint(x: 230, y: 100), in: frame, showsCaptureMode: true) == nil)
    }

    // MARK: Notification

    @Test("the notification's chevron menu checks the mode in force and names it in its tooltip")
    func notificationMenu() {
        #expect(MeetingNotificationController.captureModeMenuEntries(current: nil).isEmpty)
        let entries = MeetingNotificationController.captureModeMenuEntries(current: .inPerson)
        #expect(entries.map(\.title) == ["Live meeting", "In person"])
        #expect(entries.map(\.isChecked) == [false, true])
        #expect(MeetingNotificationController.chevronToolTip(alternatives: ["Join only"], captureMode: .call)
            == "Join only · Records as Live meeting")
        #expect(MeetingNotificationController.chevronToolTip(alternatives: ["Join only"], captureMode: nil) == "Join only")
    }
}
