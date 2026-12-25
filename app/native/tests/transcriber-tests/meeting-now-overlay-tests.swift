// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Now Overlay Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

@Suite("MeetingNowOverlayLogic")
struct MeetingNowOverlayLogicTests {
    @Test("meeting 59 seconds away is due and 61 seconds away is quiet")
    func leadBoundary() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let at59 = overlayEvent(id: "at-59", start: now.addingTimeInterval(59))
        let at61 = overlayEvent(id: "at-61", start: now.addingTimeInterval(61))
        let at60 = overlayEvent(id: "at-60", start: now.addingTimeInterval(60))
        #expect(MeetingNowLogic.candidate(events: [at59], now: now, leadTime: 60) != nil)
        #expect(MeetingNowLogic.candidate(events: [at61], now: now, leadTime: 60) == nil)
        #expect(MeetingNowLogic.candidate(events: [at60], now: now, leadTime: 60) != nil)
    }

    @Test("start and end labels switch from Starts in to Starting now to Started and Ended, each capitalised")
    func startAndEndLabels() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let start = now.addingTimeInterval(42)
        let end = start.addingTimeInterval(1_800)
        let event = overlayEvent(id: "labels", start: start, duration: 1_800)
        let candidate = MeetingNowLogic.candidate(events: [event], now: now, leadTime: 60)
        #expect(candidate?.phase == .before)
        #expect(candidate?.timeLabel == "Starts in 42 sec")
        #expect(MeetingNowLogic.timeLabel(startDate: start, endDate: end, now: now).contains("Starts in"))
        #expect(MeetingNowLogic.timeLabel(startDate: start, endDate: end, now: start) == "Starting now")
        #expect(MeetingNowLogic.timeLabel(startDate: start, endDate: end, now: start.addingTimeInterval(60)) == "Started 1 min ago")
        #expect(MeetingNowLogic.timeLabel(startDate: start, endDate: end, now: start.addingTimeInterval(125)) == "Started 2 min ago")
        #expect(MeetingNowLogic.phase(for: event, at: start.addingTimeInterval(5)) == .started)
        #expect(MeetingNowLogic.phase(for: event, at: end) == .ended)
        #expect(MeetingNowLogic.timeLabel(startDate: start, endDate: end, now: end) == "Ended")
        #expect(MeetingNowLogic.timeRangeLabel(startDate: start, endDate: end)
            == "\(start.formatted(date: .omitted, time: .shortened)) to \(end.formatted(date: .omitted, time: .shortened))")
    }

    @Test("all-day, hidden, links-only and recording states yield no candidate")
    func eligibility() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let start = now.addingTimeInterval(30)
        let allDay = overlayEvent(id: "all-day", start: start, isAllDay: true)
        let hidden = overlayEvent(id: "hidden", start: start)
        let noLink = overlayEvent(id: "no-link", start: start, url: nil)
        let linked = overlayEvent(id: "linked", start: start)
        #expect(MeetingNowLogic.candidate(events: [allDay], now: now, leadTime: 60) == nil)
        #expect(MeetingNowLogic.candidate(events: [hidden], now: now, leadTime: 60, hiddenEventIDs: ["hidden"]) == nil)
        #expect(MeetingNowLogic.candidate(events: [noLink], now: now, leadTime: 60, meetingLinksOnly: true) == nil)
        #expect(MeetingNowLogic.candidate(events: [linked], now: now, leadTime: 60, meetingLinksOnly: true) != nil)
        #expect(MeetingNowLogic.candidate(events: [linked], now: now, leadTime: 60, isRecording: true) == nil)
        #expect(MeetingNowLogic.candidate(events: [linked], now: now, leadTime: 60, isStarting: true) == nil)
        #expect(MeetingNowLogic.candidate(events: [linked], now: now, leadTime: 60, autoRecordMeetings: true) == nil)
        #expect(MeetingNowLogic.candidate(events: [noLink], now: now, leadTime: 60, autoRecordMeetings: true) != nil)
    }

    @Test("no link event resolves to Transcribe only and an empty dropdown")
    func noLinkEventResolvesToTranscribeOnly() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let noLink = overlayEvent(id: "no-link", start: now.addingTimeInterval(30), url: nil)
        let candidate = MeetingNowLogic.candidate(events: [noLink], now: now, leadTime: 60)
        #expect(candidate != nil)
        #expect(candidate?.primaryAction(for: .joinAndRecord) == .recordOnly)
        #expect(candidate?.alternativeActions(for: .joinAndRecord).isEmpty == true)
        #expect(candidate?.primaryAction(for: .joinOnly) == .recordOnly)
        #expect(MeetingJoinDefaultAction.recordOnly.buttonLabel == "Transcribe only")
        let linked = overlayEvent(id: "linked", start: now.addingTimeInterval(30))
        let linkedCandidate = MeetingNowLogic.candidate(events: [linked], now: now, leadTime: 60)
        #expect(linkedCandidate?.primaryAction(for: .joinAndRecord) == .joinAndRecord)
        #expect(linkedCandidate?.alternativeActions(for: .joinAndRecord) == [.joinOnly, .recordOnly])
        #expect(linkedCandidate?.primaryAction(for: .joinOnly) == .joinOnly)
        #expect(linkedCandidate?.primaryAction(for: .recordOnly) == .recordOnly)
    }

    @Test("Transcribe only wears a meeting's waveform, so no join action shares its symbol")
    func transcribeOnlyHasItsOwnSymbol() {
        #expect(MeetingJoinDefaultAction.recordOnly.symbolName == "waveform")
        #expect(MeetingJoinDefaultAction.joinAndRecord.symbolName == "video")
        #expect(Set(MeetingJoinDefaultAction.allCases.map(\.symbolName)).count == MeetingJoinDefaultAction.allCases.count)
    }

    @Test("overlap shows one candidate with the earlier ending event and the other meeting count")
    func overlapShowsOneCandidateWithOtherCount() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let start = now.addingTimeInterval(30)
        let long = overlayEvent(id: "long", start: start, duration: 1_800)
        let short = overlayEvent(id: "short", start: start, duration: 900)
        let candidate = MeetingNowLogic.candidate(events: [long, short], now: now, leadTime: 60)
        #expect(candidate?.event.id == "short")
        #expect(candidate?.otherMeetingCount == 1)
        #expect(candidate?.alsoNowTitle == long.title)
        #expect(candidate?.alsoNowStart == long.startDate)
        let shortKey = MeetingNowLogic.occurrenceKey(id: short.id, startDate: short.startDate)
        let afterDismiss = MeetingNowLogic.candidate(
            events: [long, short],
            now: now,
            leadTime: 60,
            dismissedKeys: [shortKey]
        )
        #expect(afterDismiss?.event.id == "long")
        #expect(afterDismiss?.otherMeetingCount == 0)
        #expect(afterDismiss?.alsoNowTitle == nil)
    }

    @Test("back-to-back events swap the candidate at the boundary")
    func backToBackSwap() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let firstStart = now.addingTimeInterval(60)
        let first = overlayEvent(id: "first", start: firstStart, duration: 1_800)
        let secondStart = first.endDate
        let second = overlayEvent(id: "second", start: secondStart, duration: 1_800)
        let beforeBoundary = secondStart.addingTimeInterval(-10)
        let firstCandidate = MeetingNowLogic.candidate(events: [second, first], now: beforeBoundary, leadTime: 60)
        let atBoundary = MeetingNowLogic.candidate(events: [first, second], now: secondStart, leadTime: 60)
        #expect(firstCandidate?.event.id == "first")
        #expect(atBoundary?.event.id == "second")
        #expect(atBoundary?.phase == .started)
        #expect(firstCandidate?.occurrenceKey != atBoundary?.occurrenceKey)
    }

    @Test("reschedule makes a new occurrence key and a deleted event clears the candidate")
    func rescheduleAndDelete() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let originalStart = now.addingTimeInterval(30)
        let original = overlayEvent(id: "event", start: originalStart)
        let originalKey = MeetingNowLogic.occurrenceKey(id: original.id, startDate: original.startDate)
        #expect(MeetingNowLogic.candidate(events: [original], now: now, leadTime: 60, dismissedKeys: [originalKey]) == nil)
        let movedStart = now.addingTimeInterval(45)
        let moved = overlayEvent(id: "event", start: movedStart)
        let movedKey = MeetingNowLogic.occurrenceKey(id: moved.id, startDate: moved.startDate)
        #expect(movedKey != originalKey)
        #expect(MeetingNowLogic.candidate(events: [moved], now: now, leadTime: 60, dismissedKeys: [originalKey]) != nil)
        #expect(MeetingNowLogic.candidate(events: [], now: now, leadTime: 60) == nil)
    }

    @Test("the card names the platform a known link opens and nothing for an unknown host or no link")
    func platformNameForLink() {
        #expect(MeetingNowLogic.platformName(for: URL(string: "https://meet.google.com/abc-defg-hij")) == "Google Meet")
        #expect(MeetingNowLogic.platformName(for: URL(string: "https://acme.zoom.us/j/123")) == "Zoom")
        #expect(MeetingNowLogic.platformName(for: URL(string: "https://meet.example.com/abc-defg-hij")) == nil)
        #expect(MeetingNowLogic.platformName(for: nil) == nil)
    }

    @Test("people line caps at four names with a count, drops attendee emails and omits an empty list")
    func peopleLineAndAttendees() throws {
        let attendees = [
            overlayAttendee("Avery Quinn"),
            overlayAttendee("Jordan Vale"),
            overlayAttendee("Sam Ortega"),
            overlayAttendee("Riley Park"),
            overlayAttendee("Casey Moreno"),
            overlayAttendee("Morgan Tate"),
        ]
        let line = try #require(MeetingNowLogic.peopleLine(attendees: attendees))
        #expect(line == "Avery Quinn, Jordan Vale, Sam Ortega, Riley Park +\u{00A0}2\u{00A0}more")
        #expect(!line.contains("@"))
        let emailOnly = try #require(CalendarAttendee(
            identifier: "mailto:fixture@example.invalid",
            displayName: nil,
            emailAddress: "mailto:fixture@example.invalid"
        ))
        #expect(MeetingNowLogic.peopleLine(attendees: [emailOnly]) == nil)
        #expect(MeetingNowLogic.peopleLine(attendees: []) == nil)
        let event = overlayEvent(id: "people", start: Date(timeIntervalSinceReferenceDate: 1_000_030), attendees: attendees)
        let candidate = MeetingNowLogic.candidate(events: [event], now: Date(timeIntervalSinceReferenceDate: 1_000_000), leadTime: 60)
        #expect(candidate?.peopleLine == line)
    }

    @Test("overlay config decodes to its defaults and round-trips both settings")
    func configDefaultsAndRoundTrip() throws {
        let defaults = try JSONDecoder().decode(AppConfig.self, from: Data("{}".utf8))
        #expect(defaults.showMeetingNowOverlay)
        #expect(defaults.meetingNowLeadTime == .oneMinute)
        #expect(defaults.meetingNowLeadTime.seconds == 60)
        #expect(MeetingNowLeadTime.standard == .oneMinute)
        var config = defaults
        config.showMeetingNowOverlay = false
        config.meetingNowLeadTime = .threeMinutes
        let encoded = try JSONEncoder().encode(config)
        let json = try #require(try JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        #expect(json["meeting_now_overlay"] as? Bool == false)
        #expect(json["meeting_now_lead_time"] as? String == "three_minutes")
        let decoded = try JSONDecoder().decode(AppConfig.self, from: encoded)
        #expect(!decoded.showMeetingNowOverlay)
        #expect(decoded.meetingNowLeadTime == .threeMinutes)
    }
}

@Suite("MeetingNowOverlayLifecycle")
struct MeetingNowOverlayLifecycleTests {
    @Test("dismiss suppresses the occurrence until the event ends")
    func dismissSuppressesOccurrence() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let event = overlayEvent(id: "dismiss", start: now.addingTimeInterval(30), duration: 1_800)
        let key = MeetingNowLogic.occurrenceKey(id: event.id, startDate: event.startDate)
        #expect(MeetingNowLogic.candidate(events: [event], now: now, leadTime: 60) != nil)
        #expect(MeetingNowLogic.candidate(events: [event], now: now, leadTime: 60, dismissedKeys: [key]) == nil)
        #expect(MeetingNowLogic.candidate(events: [event], now: now.addingTimeInterval(120), leadTime: 60, dismissedKeys: [key]) == nil)
        #expect(MeetingNowLogic.candidate(events: [event], now: event.endDate, leadTime: 60, dismissedKeys: [key]) == nil)
    }

    @Test("snooze hides the overlay for 60 seconds and brings it back while the event runs")
    func snoozeHidesFor60SecondsThenReturns() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let start = now.addingTimeInterval(59)
        let event = overlayEvent(id: "snooze", start: start, duration: 1_800)
        let key = MeetingNowLogic.occurrenceKey(id: event.id, startDate: event.startDate)
        let snoozedUntil = now.addingTimeInterval(60)
        #expect(MeetingNowLogic.snoozeDuration == 60)
        #expect(MeetingNowLogic.candidate(events: [event], now: now, leadTime: 60) != nil)
        #expect(MeetingNowLogic.candidate(events: [event], now: now, leadTime: 60, snoozedUntil: [key: snoozedUntil]) == nil)
        #expect(MeetingNowLogic.candidate(events: [event], now: now.addingTimeInterval(30), leadTime: 60, snoozedUntil: [key: snoozedUntil]) == nil)
        let returned = MeetingNowLogic.candidate(events: [event], now: snoozedUntil, leadTime: 60, snoozedUntil: [key: snoozedUntil])
        #expect(returned != nil)
        #expect(returned?.phase == .started)
        let shortEvent = overlayEvent(id: "short", start: now.addingTimeInterval(30), duration: 20)
        let shortKey = MeetingNowLogic.occurrenceKey(id: shortEvent.id, startDate: shortEvent.startDate)
        #expect(MeetingNowLogic.candidate(
            events: [shortEvent],
            now: now.addingTimeInterval(55),
            leadTime: 60,
            snoozedUntil: [shortKey: snoozedUntil]
        ) == nil)
    }

    @Test("escape dismisses the overlay only and leaves an established recording running")
    func escapeLeavesRecordingRunning() {
        #expect(MeetingNowLogic.action(for: .escape, isRecording: true) == .dismissOverlay)
        #expect(MeetingNowLogic.action(for: .escape, isRecording: false) == .dismissOverlay)
        #expect(MeetingNowLogic.action(for: .dismiss, isRecording: true) == .dismissOverlay)
        #expect(MeetingNowLogic.action(for: .snooze, isRecording: true) == .snoozeOverlay)
        #expect(MeetingNowOverlayAction.allCases == [
            .dismissOverlay, .snoozeOverlay, .joinAndRecord, .joinOnly, .recordOnly,
        ])
    }

    @Test("the status line turns amber only in the last three seconds and keeps its words at zero")
    func statusUrgencyBoundaries() {
        let start = Date(timeIntervalSinceReferenceDate: 1_000_000)
        #expect(MeetingNowLogic.statusUrgency(startDate: start, now: start.addingTimeInterval(-4)) == .upcoming)
        #expect(MeetingNowLogic.statusUrgency(startDate: start, now: start.addingTimeInterval(-3)) == .finalSeconds)
        #expect(MeetingNowLogic.statusUrgency(startDate: start, now: start.addingTimeInterval(-0.5)) == .finalSeconds)
        #expect(MeetingNowLogic.statusUrgency(startDate: start, now: start) == .started)
        #expect(MeetingNowLogic.statusUrgency(startDate: start, now: start.addingTimeInterval(90)) == .started)
    }

    @Test("a blocked microphone keeps Join only for a linked event and offers no recording action without a link")
    func blockedMicrophoneKeepsJoinOnly() throws {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let linked = try #require(MeetingNowLogic.candidate(
            events: [overlayEvent(id: "linked", start: now.addingTimeInterval(30))], now: now, leadTime: 60))
        let unlinked = try #require(MeetingNowLogic.candidate(
            events: [overlayEvent(id: "plain", start: now.addingTimeInterval(30), url: nil)], now: now, leadTime: 60))
        #expect(MeetingNowLogic.blockedPrimaryAction(for: linked) == .joinOnly)
        #expect(MeetingNowLogic.blockedPrimaryAction(for: unlinked) == nil)
    }

    @Test("the veil panel covers its display above the menu bar and can take the keyboard without activating the app")
    @MainActor
    func veilPanelConfiguration() {
        _ = NSApplication.shared
        let frame = CGRect(x: 0, y: 0, width: 1512, height: 982)
        let panel = MeetingDisplayPanel(frame: frame, content: Color.clear)
        defer { panel.contentView = nil; panel.close() }
        #expect(panel.frame == frame)
        #expect(panel.styleMask == [.borderless, .nonactivatingPanel])
        // A panel of an inactive app only becomes key when it floats.
        #expect(panel.isFloatingPanel)
        #expect(panel.canBecomeKey)
        #expect(!panel.canBecomeMain)
        #expect(!panel.hidesOnDeactivate)
        // The blur of the ground reads the desktop through the window.
        #expect(!panel.isOpaque)
        // Making the panel float resets its level, so the level is read from the finished panel.
        #expect(panel.level.rawValue > NSWindow.Level.mainMenu.rawValue)
        #expect(panel.level.rawValue < NSWindow.Level.popUpMenu.rawValue)
        #expect(panel.collectionBehavior.contains([.canJoinAllSpaces, .fullScreenAuxiliary]))
        // AppKit would otherwise push a window below the menu bar.
        #expect(panel.constrainFrameRect(frame, to: NSScreen.main) == frame)
    }

    @Test("Escape dismisses the veil and every other key stops there until Tab enters the card")
    @MainActor
    func keysStopAtTheVeil() async throws {
        let veil = try VeilProbe()
        defer { veil.close() }
        let gate = try await veil.keyGate()
        // Typing left over from the app behind the veil, including the keys that press a button.
        for (code, characters) in [(UInt16(0), "a"), (49, " "), (36, "\r"), (76, "\u{3}")] {
            let key = try veil.key(code, characters)
            #expect(!gate.admits(key))
            NSApp.sendEvent(key)
        }
        await veil.settle()
        #expect(veil.log.events.isEmpty)
        // A key of another window is not the veil's.
        #expect(gate.admits(try veil.key(0, "a", window: 0)))
        NSApp.sendEvent(try veil.key(53, "\u{1B}", window: 0))
        #expect(veil.log.events.isEmpty)
        // Tab is the deliberate step onto the controls, so later keys reach the window.
        #expect(gate.admits(try veil.key(48, "\t")))
        #expect(gate.admits(try veil.key(0, "a")))
        // Escape goes through the application, the path that runs the veil's own monitor.
        NSApp.sendEvent(try veil.key(53, "\u{1B}"))
        #expect(veil.log.events == ["dismiss"])
    }

    @Test("the first held key explains itself without moving a button, and Tab takes the line away")
    @MainActor
    func heldKeyIsExplained() async throws {
        let veil = try VeilProbe()
        defer { veil.close() }
        let gate = try await veil.keyGate()
        let before = try veil.frame("Snooze for 1 minute")
        #expect(!veil.shows(MeetingNowLogic.keyboardHint))
        #expect(!gate.admits(try veil.key(36, "\r")))
        await veil.settle()
        let hint = try veil.frame(MeetingNowLogic.keyboardHint)
        let after = try veil.frame("Snooze for 1 minute")
        #expect(after == before)
        // Screen coordinates: the line stands below the card's last row.
        #expect(hint.maxY < after.minY)
        #expect(gate.admits(try veil.key(48, "\t")))
        for _ in 0..<50 {
            await veil.settle()
            if !veil.shows(MeetingNowLogic.keyboardHint) { break }
        }
        #expect(!veil.shows(MeetingNowLogic.keyboardHint))
    }

    @Test("the veil takes the keyboard back after another app comes forward, but not from its own menu")
    @MainActor
    func veilReclaimsTheKeyboard() async throws {
        let veil = try VeilProbe()
        defer { veil.close() }
        let gate = try await veil.keyGate()
        let tab = try veil.key(48, "\t")
        #expect(gate.admits(tab))
        #expect(gate.admits(try veil.key(49, " ")))

        func loseTheKeyboard() async {
            veil.panel.holdsKey = false
            veil.panel.resignKey()
            try? await Task.sleep(for: .seconds(MeetingDisplayPanel.reclaimDelay * 2))
        }
        /// Other tests can hold the main thread far longer than the veil waits.
        func waitForKeyboard(_ requests: Int) async throws {
            for _ in 0..<100 where veil.panel.keyRequests < requests { try await Task.sleep(for: .milliseconds(50)) }
            #expect(veil.panel.keyRequests == requests)
        }
        await loseTheKeyboard()
        try await waitForKeyboard(1)
        // Keys typed for the other app in between are leftover typing again.
        #expect(!gate.admits(try veil.key(49, " ")))

        let menu = OpenMenuWindow(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: true)
        menu.isReleasedWhenClosed = false
        veil.panel.menus = [menu]
        await loseTheKeyboard()
        #expect(veil.panel.keyRequests == 1)
        // The menu closed while the other app stayed in front.
        veil.panel.menus = []
        NSWorkspace.shared.notificationCenter.post(name: NSWorkspace.didActivateApplicationNotification,
                                                   object: NSWorkspace.shared)
        try await waitForKeyboard(2)

        // A dismissed veil asks for nothing.
        veil.panel.presented = false
        await loseTheKeyboard()
        #expect(veil.panel.keyRequests == 2)
    }

    @Test("a system password prompt and an app alert keep the keyboard over the veil")
    @MainActor
    func veilLeavesSystemPromptsAlone() {
        func reclaims(alert: Bool = false, front: String? = "com.example.editor") -> Bool {
            MeetingDisplayPanel.reclaims(isPresented: true, isKey: false, menuIsOpen: false,
                                         alertIsRunning: alert, frontmostBundleID: front)
        }
        #expect(reclaims())
        #expect(reclaims(front: nil))
        #expect(!reclaims(alert: true))
        #expect(!reclaims(front: "com.apple.SecurityAgent"))
    }

    #if DEBUG
    @Test("the veil waits for a dictation at the lead boundary and comes back once its text arrived")
    @MainActor
    func veilWaitsForDictation() async throws {
        let (controller, directory) = try makeVeilController()
        defer { try? FileManager.default.removeItem(at: directory) }
        let board = NSPasteboard(name: .init("transcriber-veil-\(UUID())"))
        defer { board.releaseGlobally() }
        var presented = 0
        controller.presentMeetingNowPanelForTesting = { presented += 1; return true }
        listMeetings([overlayEvent(id: "due", start: Date().addingTimeInterval(30))], in: controller)

        // The meeting comes due while someone dictates into another app.
        controller.setDictationStateForTesting(.recording)
        controller.checkMeetingNowOverlay()
        #expect(controller.appState.meetingNowOverlay == nil)

        // The paste leaves without the veil, and the veil stays away until the keys arrived.
        var overlays: [String] = []
        func note(_ moment: String) {
            controller.checkMeetingNowOverlay()
            overlays.append("\(moment) \(controller.appState.meetingNowOverlay == nil ? "clear" : "veil")")
        }
        await withCheckedContinuation { continuation in
            controller.dictationOutputTestHooks = .init(
                pasteboard: board, targetApplication: { nil },
                dispatchPaste: { _ in note("paste"); return true },
                // Runs in the same turn as the end of the dictation, before any time passes.
                monitorCorrections: { _ in
                    note("\(controller.appState.dictationState.rawValue)")
                    continuation.resume()
                })
            controller.finishStandardFormattingForTesting("Synthetic dictation.")
        }
        #expect(overlays == ["paste clear", "idle clear"])
        for _ in 0..<100 where controller.appState.meetingNowOverlay == nil {
            try await Task.sleep(for: .milliseconds(50))
        }
        #expect(controller.appState.meetingNowOverlay?.event.id == "due")
        #expect(presented > 0)

        // A dictation that starts under the veil moves it aside at once.
        controller.setDictationStateForTesting(.preparing)
        #expect(controller.appState.meetingNowOverlay == nil)
        listMeetings([], in: controller)
    }

    @Test("a veil that waited for an alert or a sheet appears soon after it closes and steps aside when one opens")
    @MainActor
    func veilReturnsAfterADialog() async throws {
        let (controller, directory) = try makeVeilController()
        defer { try? FileManager.default.removeItem(at: directory) }
        var dialog = true
        controller.presentMeetingNowPanelForTesting = { true }
        controller.meetingNowDialogForTesting = { dialog }
        // Due now, with the next calendar boundary half a minute away.
        listMeetings([overlayEvent(id: "due", start: Date().addingTimeInterval(30))], in: controller)
        func waitForVeil(_ shown: Bool) async throws {
            for _ in 0..<100 where (controller.appState.meetingNowOverlay != nil) != shown {
                try await Task.sleep(for: .milliseconds(50))
            }
            #expect((controller.appState.meetingNowOverlay != nil) == shown)
        }
        controller.checkMeetingNowOverlay()
        #expect(controller.appState.meetingNowOverlay == nil)
        dialog = false
        try await waitForVeil(true)
        dialog = true
        controller.checkMeetingNowOverlay()
        #expect(controller.appState.meetingNowOverlay == nil)
        dialog = false
        try await waitForVeil(true)
        listMeetings([], in: controller)
        controller.checkMeetingNowOverlay()
    }

    @Test("a dashboard on another display keeps its search and its sheet while the veil is up, and one behind the veil gives way")
    @MainActor
    func dashboardOnAnotherDisplay() throws {
        let (controller, directory) = try makeVeilController()
        defer { try? FileManager.default.removeItem(at: directory) }
        let display = try #require(MeetingDisplayPanel.activeDisplay).frame
        let dashboard = SheetWindow(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: true)
        dashboard.isReleasedWhenClosed = false
        controller.meetingNowDashboardForTesting = dashboard
        controller.presentMeetingNowPanelForTesting = { true }
        listMeetings([overlayEvent(id: "due", start: Date().addingTimeInterval(30))], in: controller)
        defer {
            listMeetings([], in: controller)
            controller.checkMeetingNowOverlay()
        }

        dashboard.place = display.offsetBy(dx: display.width * 2, dy: 0)
        controller.appState.globalSearchPresented = true
        dashboard.openSheet = NSWindow(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: true)
        dashboard.openSheet?.isReleasedWhenClosed = false
        controller.checkMeetingNowOverlay()
        #expect(controller.appState.meetingNowOverlay != nil)
        #expect(!controller.appState.meetingNowCoversDashboard)
        #expect(controller.appState.globalSearchPresented)

        dashboard.place = display
        controller.checkMeetingNowOverlay()
        #expect(controller.appState.meetingNowOverlay == nil)
        dashboard.openSheet = nil
        controller.checkMeetingNowOverlay()
        #expect(controller.appState.meetingNowOverlay != nil)
        #expect(controller.appState.meetingNowCoversDashboard)
        #expect(!controller.appState.globalSearchPresented)
    }
    #endif

    @Test("a window on another display keeps the keyboard until the keyboard moves under the veil")
    @MainActor
    func veilLeavesOtherDisplaysAlone() async throws {
        let veil = try VeilProbe()
        defer { veil.close() }
        var checks = 0
        veil.panel.onKeyboardCheck = { checks += 1 }
        veil.panel.keyboardFrame = CGRect(x: 1600, y: 100, width: 800, height: 600)
        veil.panel.holdsKey = false
        veil.panel.resignKey()
        for _ in 0..<100 where checks == 0 { try await Task.sleep(for: .milliseconds(50)) }
        #expect(veil.panel.keyRequests == 0)
        #expect(checks > 0)
        // The same app moves on to a window behind the veil, which macOS does not report.
        veil.panel.keyboardFrame = CGRect(x: 100, y: 100, width: 800, height: 600)
        for _ in 0..<100 where veil.panel.keyRequests == 0 { try await Task.sleep(for: .milliseconds(50)) }
        #expect(veil.panel.keyRequests == 1)
        // The dashboard can move back under the veil, so that look is reported too.
        #expect(checks >= 2)
        // A window across both displays belongs to the one that shows most of it.
        #expect(!MeetingDisplayPanel.covers(CGRect(x: 1400, y: 0, width: 800, height: 600), veil: veil.panel.frame))
        #expect(MeetingDisplayPanel.covers(CGRect(x: 1000, y: 0, width: 800, height: 600), veil: veil.panel.frame))
    }

    @Test("the keyboard is found by its focus, then the last click, then the front app's document before its floating window")
    func keyboardWindowRule() throws {
        let veil = CGRect(x: 0, y: 0, width: 1512, height: 982)
        let here = CGRect(x: 100, y: 100, width: 800, height: 600)
        let there = CGRect(x: 1600, y: 100, width: 800, height: 600)
        let editor: pid_t = 10, finder: pid_t = 20, search: pid_t = 30, wallpaper: pid_t = 40
        func window(_ number: Int, _ owner: pid_t, _ level: Int, _ frame: CGRect) -> VeilScreenWindow {
            VeilScreenWindow(number: number, owner: owner, level: level, frame: frame)
        }
        func isCovered(_ windows: [VeilScreenWindow], focus: VeilKeyboardFocus? = nil,
                       click: VeilOutsideClick? = nil, front: pid_t? = 10) -> Bool {
            MeetingDisplayPanel.covers(
                VeilKeyboardRule.frame(focus: focus, click: click, front: front, windows: windows, veil: veil), veil: veil)
        }

        // A floating video says nothing about the document that takes the keys, whichever side it is on.
        #expect(!isCovered([window(1, editor, 3, here), window(2, editor, 0, there)]))
        #expect(isCovered([window(1, editor, 3, there), window(2, editor, 0, here)]))
        // An app with only a floating window has its keys there. The veil itself is no candidate.
        #expect(!isCovered([window(1, editor, 3, there)]))
        #expect(isCovered([window(1, editor, MeetingDisplayPanel.veilLevel.rawValue, there)]))
        #expect(isCovered([]))

        // A search panel takes the keys while the app in front stays on its covered window.
        let covered = [window(1, search, 8, there), window(2, editor, 0, here)]
        #expect(!isCovered(covered, focus: VeilKeyboardFocus(window: there, appWindow: here)))
        #expect(!isCovered(covered, focus: VeilKeyboardFocus(element: there, appWindow: here)))
        #expect(isCovered(covered, focus: VeilKeyboardFocus(appWindow: here)))
        #expect(isCovered([window(2, editor, 0, there)], focus: VeilKeyboardFocus(window: here)))
        func record(_ reading: VeilClickReading) -> VeilOutsideClick? {
            guard case .replaces(let click) = reading else { return nil }
            return click
        }
        let clicked = try #require(record(VeilKeyboardRule.click(at: CGPoint(x: 1700, y: 200), on: 1, windows: covered, finder: finder)))
        #expect(!isCovered(covered, focus: VeilKeyboardFocus(appWindow: here), click: clicked))
        #expect(isCovered([window(2, editor, 0, here)], click: clicked), "The panel closed.")

        // The desktop of the other display, with a Finder window behind the veil. A system process
        // owns the picture, and a frame across both displays does not tell which one was clicked.
        let bothDisplays = veil.union(CGRect(x: 1512, y: 0, width: 1512, height: 982))
        let desktop = [window(5, editor, 0, here), window(6, finder, 0, here), window(7, finder, 0, there),
                       window(8, wallpaper, -2_147_483_624, bothDisplays)]
        let rename = try #require(record(VeilKeyboardRule.click(at: CGPoint(x: 1700, y: 200), on: 8, windows: desktop, finder: finder)))
        #expect(rename.app == finder)
        #expect(!isCovered(desktop, focus: VeilKeyboardFocus(element: bothDisplays), click: rename, front: finder))
        #expect(isCovered(desktop, front: finder))
        // Another Finder window came forward behind the veil, so the click no longer counts.
        let moved = [window(9, finder, 0, here)] + desktop
        #expect(isCovered(moved, click: rename, front: finder))

        // The order of the windows already follows a click on a document. A click on the Dock drops the record too.
        #expect(VeilKeyboardRule.click(at: .zero, on: 6, windows: desktop, finder: finder) == .replaces(nil))
        let dock = window(4, 50, Int(CGWindowLevelForKey(.dockWindow)), there)
        #expect(VeilKeyboardRule.click(at: .zero, on: 4, windows: [dock], finder: finder) == .replaces(nil))
        #expect(VeilKeyboardRule.click(at: .zero, on: 99, windows: desktop, finder: finder) == .replaces(nil))
    }

    @Test("a click beside the veil counts until another app comes forward or the veil has the keyboard again")
    @MainActor
    func outsideClickExpires() async throws {
        let veil = try VeilProbe()
        defer { veil.close() }
        veil.panel.holdsKey = false
        veil.panel.keyboardFrame = CGRect(x: 1600, y: 100, width: 800, height: 600)
        // The person at this Mac can switch apps while the test runs.
        veil.panel.hearsActivations = false
        let app = NSRunningApplication.current
        let click = VeilOutsideClick(point: CGPoint(x: 1700, y: 200), window: 1, app: app.processIdentifier, documents: [:])
        func look(_ step: () -> Void) async throws -> VeilOutsideClick? {
            let count = veil.panel.clicks.count
            step()
            for _ in 0..<100 where veil.panel.clicks.count == count { try await Task.sleep(for: .milliseconds(50)) }
            #expect(veil.panel.clicks.count > count)
            return veil.panel.clicks.last ?? nil
        }
        func activate(_ app: NSRunningApplication?) {
            veil.panel.hearsActivations = true
            veil.panel.applicationActivated(Notification(
                name: NSWorkspace.didActivateApplicationNotification,
                userInfo: app.map { [NSWorkspace.applicationUserInfoKey: $0] }))
            veil.panel.hearsActivations = false
        }
        #expect(try await look { veil.panel.noteOutsideClick(.replaces(click)) } == click)
        // The click itself brings its own app forward.
        #expect(try await look { activate(app) } == click)
        #expect(try await look { activate(nil) } == nil)
        #expect(try await look { veil.panel.noteOutsideClick(.replaces(click)) } == click)
        #expect(try await look { veil.panel.becomeKey(); veil.panel.resignKey() } == nil)
    }

    @Test("a click in the menu bar, a menu or a notification keeps the desktop click, a click on a document drops it")
    @MainActor
    func passingClickKeepsTheDesktopClick() async throws {
        let veil = try VeilProbe()
        defer { veil.close() }
        veil.panel.holdsKey = false
        veil.panel.keyboardFrame = CGRect(x: 1600, y: 100, width: 800, height: 600)
        // The person at this Mac can switch apps while the test runs.
        veil.panel.hearsActivations = false
        let finder: pid_t = 20
        let frame = CGRect(x: 1600, y: 100, width: 800, height: 600)
        let passing = [CGWindowLevelForKey(.mainMenuWindow),
                       CGWindowLevelForKey(.statusWindow) - 2, CGWindowLevelForKey(.popUpMenuWindow)].map(Int.init)
        let windows = [VeilScreenWindow(number: 1, owner: finder, level: -2_147_483_603, frame: frame),
                       VeilScreenWindow(number: 2, owner: 10, level: 0, frame: frame)]
            + passing.enumerated().map { VeilScreenWindow(number: 3 + $0.offset, owner: 50, level: $0.element, frame: frame) }
        func click(on number: Int) async throws -> VeilOutsideClick? {
            let count = veil.panel.clicks.count
            veil.panel.noteOutsideClick(VeilKeyboardRule.click(
                at: CGPoint(x: 1700, y: 200), on: number, windows: windows, finder: finder))
            for _ in 0..<100 where veil.panel.clicks.count == count { try await Task.sleep(for: .milliseconds(50)) }
            #expect(veil.panel.clicks.count > count)
            return veil.panel.clicks.last ?? nil
        }
        let desktop = try #require(try await click(on: 1))
        for (offset, level) in passing.enumerated() {
            #expect(try await click(on: 3 + offset) == desktop, "level \(level)")
        }
        #expect(try await click(on: 2) == nil)
    }

    @Test("a click on the Dock drops the desktop click, so the veil takes the keyboard from the Finder window behind it")
    @MainActor
    func dockClickDropsTheDesktopClick() async throws {
        let probe = try VeilProbe()
        defer { probe.close() }
        probe.panel.holdsKey = false
        probe.panel.keyboardFrame = CGRect(x: 1600, y: 100, width: 800, height: 600)
        // The person at this Mac can switch apps while the test runs.
        probe.panel.hearsActivations = false
        let finder: pid_t = 20
        let veil = CGRect(x: 0, y: 0, width: 1512, height: 982)
        let here = CGRect(x: 100, y: 100, width: 800, height: 600)
        let there = CGRect(x: 1600, y: 100, width: 800, height: 600)
        let windows = [VeilScreenWindow(number: 1, owner: finder, level: -2_147_483_603, frame: there),
                       VeilScreenWindow(number: 2, owner: 50, level: Int(CGWindowLevelForKey(.dockWindow)), frame: there),
                       VeilScreenWindow(number: 3, owner: finder, level: 0, frame: here)]
        func click(on number: Int) async throws -> VeilOutsideClick? {
            let count = probe.panel.clicks.count
            probe.panel.noteOutsideClick(VeilKeyboardRule.click(
                at: CGPoint(x: 1700, y: 200), on: number, windows: windows, finder: finder))
            for _ in 0..<100 where probe.panel.clicks.count == count { try await Task.sleep(for: .milliseconds(50)) }
            #expect(probe.panel.clicks.count > count)
            return probe.panel.clicks.last ?? nil
        }
        func isCovered(_ click: VeilOutsideClick?) -> Bool {
            MeetingDisplayPanel.covers(
                VeilKeyboardRule.frame(focus: nil, click: click, front: finder, windows: windows, veil: veil), veil: veil)
        }
        let desktop = try #require(try await click(on: 1))
        #expect(!isCovered(desktop))
        let afterDock = try await click(on: 2)
        #expect(afterDock == nil)
        #expect(isCovered(afterDock))
    }

    @Test("an alert that opens over the veil moves the veil aside instead of staying behind it")
    @MainActor
    func veilStepsAsideForAnAlert() async throws {
        let veil = try VeilProbe()
        defer { veil.close() }
        var alerts = 0
        veil.panel.onAlert = { alerts += 1 }
        veil.panel.alert = true
        veil.panel.holdsKey = false
        veil.panel.resignKey()
        for _ in 0..<100 where alerts == 0 { try await Task.sleep(for: .milliseconds(50)) }
        #expect(alerts == 1)
        #expect(veil.panel.keyRequests == 0)
    }

    @Test("with no main action Snooze and Dismiss stay at the trailing edge")
    @MainActor
    func secondaryActionsKeepTheirPlace() throws {
        // Without a link and without the microphone the card offers no main action.
        func places(blocked: Bool) throws -> [CGRect] {
            let veil = try VeilProbe(url: nil, microphoneBlocked: blocked)
            defer { veil.close() }
            veil.panel.contentView?.layoutSubtreeIfNeeded()
            return [try veil.frame("Snooze for 1 minute"), try veil.frame("Dismiss")]
        }
        for (usual, alone) in zip(try places(blocked: false), try places(blocked: true)) {
            #expect(abs(usual.minX - alone.minX) < 0.5, "\(alone) left the place of \(usual)")
        }
    }

    @Test("the card keeps its size and its buttons their place from the countdown to the last minute",
          arguments: TranscriberZoomStep.allCases, [true, false])
    @MainActor
    func buttonsStayPutWhileTheClockRuns(zoom: TranscriberZoomStep, linked: Bool) throws {
        defer { TranscriberTheme.zoom.set(.percent100) }
        TranscriberTheme.zoom.set(zoom)
        let url = linked ? URL(string: "https://meet.example.com/abc-defg-hij") : nil
        // Seconds from the start: a countdown, its last seconds, the first minute and later ones.
        let places = try [-300, -42, -9, 30, 90, 1_770].map { seconds -> CGRect in
            let veil = try VeilProbe(url: url, secondsFromStart: TimeInterval(seconds))
            defer { veil.close() }
            veil.panel.contentView?.layoutSubtreeIfNeeded()
            return try veil.frame("Snooze for 1 minute")
        }
        #expect(places.allSatisfy { abs($0.minY - places[0].minY) < 0.5 }, "\(places.map(\.minY))")
    }

    @Test("the veil regroups its actions on a narrow display and grows with the zoom only where the card fits")
    @MainActor
    func compactActionsOnANarrowDisplay() throws {
        defer { TranscriberTheme.zoom.set(.percent100) }
        func layout(_ width: CGFloat) throws -> (join: CGRect, snooze: CGRect) {
            let veil = try VeilProbe(size: CGSize(width: width, height: 800))
            defer { veil.close() }
            veil.panel.contentView?.layoutSubtreeIfNeeded()
            return (try veil.frame("Join & transcribe"), try veil.frame("Snooze for 1 minute"))
        }
        let regular = try layout(1_512)
        #expect(abs(regular.join.midY - regular.snooze.midY) < 2)
        let compact = try layout(420)
        // Screen coordinates: the secondary row sits below and the primary spans the card.
        #expect(compact.snooze.maxY < compact.join.minY)
        #expect(compact.join.width > 200)
        TranscriberTheme.zoom.set(.percent150)
        let grown = try layout(1_512)
        #expect(abs(grown.join.width - 1.5 * regular.join.width) < 2)
        #expect(abs(grown.join.height - 1.5 * regular.join.height) < 2)
        // The grown card takes its clearance with it: 1.5 times 472 plus 2 times 36 is 780.
        // 756 points cannot hold all of it, so the card keeps actual size there, and 780 holds it exactly.
        #expect(!MeetingNowMetrics.growsAcross(width: 600, factor: 1.5))
        #expect(!MeetingNowMetrics.growsAcross(width: 756, factor: 1.5))
        #expect(MeetingNowMetrics.growsAcross(width: 780, factor: 1.5))
        #expect(!MeetingNowMetrics.growsAcross(width: 2_000, factor: 0.8))
        let small = try layout(600)
        TranscriberTheme.zoom.set(.percent100)
        let actual = try layout(600)
        #expect(small.join == actual.join)
        #expect(small.snooze == actual.snooze)
    }

    @Test("a no-link event keeps its whole time range at the zoomed text sizes", arguments: [
        TranscriberZoomStep.percent100, .percent125, .percent150,
    ])
    @MainActor
    func noLinkTimeRangeStaysWhole(zoom: TranscriberZoomStep) throws {
        let veil = try VeilProbe(url: nil)
        defer { TranscriberTheme.zoom.set(.percent100); veil.close() }
        TranscriberTheme.zoom.set(zoom)
        veil.panel.contentView?.layoutSubtreeIfNeeded()
        let start = Date(timeIntervalSinceReferenceDate: 1_000_030)
        let range = MeetingNowLogic.timeRangeLabel(startDate: start, endDate: start.addingTimeInterval(1_800))
        let whole = NSAttributedString(string: range, attributes: [.font: TranscriberTheme.nativeFont(size: 14, scale: 1)]).size().width
        #expect(try veil.frame(range).width >= whole - 2)
    }

    @Test("a card without a link keeps the same gap over its actions as a linked one")
    @MainActor
    func captureKeepsItsGapWithoutALink() throws {
        func gap(url: URL?, explanation: String, action: String) throws -> CGFloat {
            let veil = try VeilProbe(url: url)
            defer { veil.close() }
            veil.panel.contentView?.layoutSubtreeIfNeeded()
            // Screen coordinates grow upwards, so the actions stand under the explanation.
            return try veil.frame(explanation).minY - veil.frame(action).maxY
        }
        let linked = try gap(url: URL(string: "https://meet.example.com/abc-defg-hij"),
                             explanation: "Records call audio and your microphone.", action: "Join & transcribe")
        let unlinked = try gap(url: nil, explanation: "Microphone only.", action: "Transcribe only")
        #expect(abs(unlinked - linked) < 2, "\(unlinked) against \(linked)")
    }

    @Test("a card the display holds below its full width gives the time range a line under the countdown")
    @MainActor
    func narrowCardStacksTheStatus() throws {
        let start = Date(timeIntervalSinceReferenceDate: 1_000_030)
        let range = MeetingNowLogic.timeRangeLabel(startDate: start, endDate: start.addingTimeInterval(1_800))
        func places(width: CGFloat) throws -> (clock: CGRect, range: CGRect) {
            let veil = try VeilProbe(size: CGSize(width: width, height: 800))
            defer { veil.close() }
            veil.panel.contentView?.layoutSubtreeIfNeeded()
            return (try veil.frame("Starts in 30 sec"), try veil.frame(range))
        }
        let full = try places(width: 1_512)
        #expect(abs(full.clock.midY - full.range.midY) < 2)
        // Screen coordinates: the range stands below the countdown.
        let narrow = try places(width: 420)
        #expect(narrow.range.maxY <= narrow.clock.minY + 1, "\(narrow)")
    }

    @Test("escape is consumed only for the window that hosts the overlay")
    func escapeStaysInItsWindow() {
        #expect(MeetingNowLogic.consumesEscape(keyCode: 53, eventWindowNumber: 7, hostWindowNumber: 7))
        #expect(!MeetingNowLogic.consumesEscape(keyCode: 53, eventWindowNumber: 9, hostWindowNumber: 7))
        #expect(!MeetingNowLogic.consumesEscape(keyCode: 53, eventWindowNumber: nil, hostWindowNumber: 7))
        #expect(!MeetingNowLogic.consumesEscape(keyCode: 53, eventWindowNumber: 7, hostWindowNumber: nil))
        #expect(!MeetingNowLogic.consumesEscape(keyCode: 36, eventWindowNumber: 7, hostWindowNumber: 7))
    }
}

@Suite("MeetingNowOverlayTimer")
struct MeetingNowOverlayTimerTests {
    @Test("nextBoundary names the lead, start and end boundaries and never a past date")
    func nextBoundary() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let upcoming = overlayEvent(id: "upcoming", start: now.addingTimeInterval(120), duration: 1_800)
        let lead = MeetingNowLogic.nextBoundary(events: [upcoming], now: now, leadTime: 60)
        #expect(lead == upcoming.startDate.addingTimeInterval(-60))
        #expect((lead ?? now) > now)
        let soon = overlayEvent(id: "soon", start: now.addingTimeInterval(30), duration: 1_800)
        let start = MeetingNowLogic.nextBoundary(events: [soon], now: now, leadTime: 60)
        #expect(start == soon.startDate)
        #expect((start ?? now) > now)
        let running = overlayEvent(id: "running", start: now.addingTimeInterval(-60), duration: 660)
        let end = MeetingNowLogic.nextBoundary(events: [running], now: now, leadTime: 60)
        #expect(end == running.endDate)
        #expect((end ?? now) > now)
        let ended = overlayEvent(id: "ended", start: now.addingTimeInterval(-600), duration: 540)
        #expect(MeetingNowLogic.nextBoundary(events: [ended], now: now, leadTime: 60) == nil)
    }

    @Test("nextBoundary wakes at snooze expiry and skips dismissed occurrences")
    func nextBoundarySnoozeAndDismiss() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let running = overlayEvent(id: "running", start: now.addingTimeInterval(-60), duration: 660)
        let key = MeetingNowLogic.occurrenceKey(id: running.id, startDate: running.startDate)
        let snoozeBoundary = MeetingNowLogic.nextBoundary(
            events: [running],
            now: now,
            leadTime: 60,
            snoozedUntil: [key: now.addingTimeInterval(60)]
        )
        #expect(snoozeBoundary == now.addingTimeInterval(60))
        #expect(MeetingNowLogic.nextBoundary(
            events: [running],
            now: now,
            leadTime: 60,
            dismissedKeys: [key]
        ) == nil)
    }

    @Test("overlay ownership suppresses the scheduled panel for a due, dismissed or snoozed occurrence")
    func overlayOwnsOccurrence() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let due = overlayEvent(id: "due", start: now.addingTimeInterval(30))
        let key = MeetingNowLogic.occurrenceKey(id: due.id, startDate: due.startDate)
        func owns(
            event: UnifiedCalendarEvent = due,
            now moment: Date = now,
            dismissed: Set<String> = [],
            snoozed: [String: Date] = [:],
            recording: Bool = false,
            enabled: Bool = true
        ) -> Bool {
            MeetingNowLogic.ownsOccurrence(
                event,
                now: moment,
                leadTime: 60,
                hiddenEventIDs: [],
                dismissedKeys: dismissed,
                snoozedUntil: snoozed,
                isRecording: recording,
                isStarting: false,
                meetingLinksOnly: false,
                autoRecordMeetings: false,
                overlayEnabled: enabled
            )
        }
        #expect(owns())
        #expect(owns(dismissed: [key]))
        #expect(owns(snoozed: [key: now.addingTimeInterval(30)]))
        #expect(!owns(enabled: false))
        #expect(!owns(recording: true))
        #expect(!owns(event: overlayEvent(id: "later", start: now.addingTimeInterval(120))))
        #expect(!owns(now: due.endDate))
    }
}

private func overlayEvent(
    id: String,
    start: Date,
    duration: TimeInterval = 1_800,
    isAllDay: Bool = false,
    url: URL? = URL(string: "https://meet.example.com/abc-defg-hij"),
    attendees: [CalendarAttendee] = []
) -> UnifiedCalendarEvent {
    UnifiedCalendarEvent(
        id: id,
        title: "Fixture review",
        startDate: start,
        endDate: start.addingTimeInterval(duration),
        isAllDay: isAllDay,
        source: .eventKit,
        meetingURL: url,
        attendees: attendees
    )
}

private func overlayAttendee(_ name: String) -> CalendarAttendee {
    CalendarAttendee(identifier: "fixture-\(name)", displayName: name, emailAddress: nil)!
}

#if DEBUG
/// A controller with its own store and settings, ready to raise the veil. The caller removes the
/// folder.
@MainActor
private func makeVeilController() throws -> (controller: TranscriberController, directory: URL) {
    _ = NSApplication.shared
    _ = try #require(NSScreen.main)
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let database = DictationStore(databaseURL: directory.appendingPathComponent("transcriber.db"))
    try database.migrateIfNeeded()
    let store = makeTestConfigStore(supportDirectory: directory)
    var config = AppConfig()
    config.hasCompletedOnboarding = true
    config.enableDictionaryCorrectionPrompts = true
    store.save(config)
    let controller = TranscriberController(
        runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
        dictationStore: database, configStore: store)
    return (controller, directory)
}

/// Lists `events` as macOS Calendar's newest answer. The veil acts on that record, and the list on
/// screen follows it.
@MainActor
private func listMeetings(_ events: [UnifiedCalendarEvent], in controller: TranscriberController) {
    let now = Date()
    let question = controller.calendarAnswers.ask(CalendarAnswers.macID, at: now, upTo: now.addingTimeInterval(3_600))
    controller.calendarAnswers.settle(question, CalendarAccountFetchResult(events: events))
    controller.appState.upcomingCalendarEvents = events
}
#endif

private final class SheetWindow: NSWindow {
    var place = CGRect.zero
    var openSheet: NSWindow?
    override var frame: NSRect { place }
    override var attachedSheet: NSWindow? { openSheet }
}

private final class OpenMenuWindow: NSWindow {
    override var isVisible: Bool { true }
}

/// The veil's own window class, which counts how often it asks for the keyboard and acts as
/// visible without ever being ordered onto the screen.
private final class CountingVeilPanel: MeetingDisplayPanel {
    var presented = true
    var holdsKey = true
    var keyRequests = 0
    var menus: [NSWindow] = []
    var alert = false
    var keyboardFrame: CGRect?
    var clicks: [VeilOutsideClick?] = []
    override var alertIsRunning: Bool { alert }
    var hearsActivations = true
    override func applicationActivated(_ notification: Notification) {
        if hearsActivations { super.applicationActivated(notification) }
    }
    override func keyboardWindowFrame(after click: VeilOutsideClick?) async -> CGRect? {
        clicks.append(click)
        return keyboardFrame
    }
    override var isVisible: Bool { presented }
    override var isKeyWindow: Bool { holdsKey }
    override var childWindows: [NSWindow]? { menus }
    override func makeKey() {
        keyRequests += 1
        holdsKey = true
    }
}

/// The veil as the controller presents it, never ordered onto the screen, with its actions logged.
@MainActor
private final class VeilProbe {
    final class Log {
        var events: [String] = []
    }

    let log = Log()
    let panel: CountingVeilPanel

    init(size: CGSize = CGSize(width: 1512, height: 982),
         url: URL? = URL(string: "https://meet.example.com/abc-defg-hij"),
         secondsFromStart: TimeInterval = -30, microphoneBlocked: Bool = false) throws {
        _ = NSApplication.shared
        let start = Date(timeIntervalSinceReferenceDate: 1_000_030)
        let now = start.addingTimeInterval(secondsFromStart)
        let candidate = try #require(MeetingNowLogic.candidate(
            events: [overlayEvent(id: "veil", start: start, url: url)], now: now, leadTime: 300))
        let log = log
        panel = CountingVeilPanel(
            frame: CGRect(origin: .zero, size: size),
            content: MeetingNowOverlay(
                candidate: candidate, defaultAction: .joinAndRecord, captureMode: .call,
                microphoneBlocked: microphoneBlocked,
                onAction: { _ in log.events.append("action") },
                onSelectCaptureMode: { _ in log.events.append("capture") },
                onDismiss: { log.events.append("dismiss") },
                onSnooze: { log.events.append("snooze") }
            )
            .environment(\.meetingNowFrozenNow, now)
        )
        panel.contentView?.layoutSubtreeIfNeeded()
    }

    /// The gate the veil's key monitor asks, once SwiftUI has built it in the panel, however busy
    /// the machine is. AppKit runs key monitors in no fixed order, so a second monitor cannot tell
    /// whether the veil kept a key. The gate's own answer can.
    func keyGate() async throws -> MeetingNowEscapeMonitor.KeyGate {
        func find(_ view: NSView?) -> MeetingNowEscapeMonitor.KeyGate? {
            guard let view else { return nil }
            return view as? MeetingNowEscapeMonitor.KeyGate ?? view.subviews.lazy.compactMap(find).first
        }
        for _ in 0..<200 where find(panel.contentView)?.window == nil { await settle() }
        return try #require(find(panel.contentView))
    }

    func key(_ code: UInt16, _ characters: String, window: Int? = nil) throws -> NSEvent {
        try #require(NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0,
            windowNumber: window ?? panel.windowNumber, context: nil, characters: characters,
            charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code))
    }

    private func node(_ label: String) -> RenderedAccessibilityNode? {
        guard let view = panel.contentView else { return nil }
        _ = renderedText(view)
        return RenderedAccessibilityNode.all(view).first { $0.label == label || $0.value == label }
    }

    /// A failed `#require` counts as an issue even when it is caught, so absence is asked for here.
    func shows(_ label: String) -> Bool { node(label) != nil }

    func frame(_ label: String) throws -> CGRect {
        let node = try #require(node(label))
        return try #require(node.node.value(forKey: "accessibilityFrame") as? NSValue).rectValue
    }

    func settle() async {
        for _ in 0..<8 {
            panel.contentView?.layoutSubtreeIfNeeded()
            await Task.yield()
            try? await Task.sleep(for: .milliseconds(20))
        }
    }

    func close() {
        panel.presented = false
        panel.contentView = nil
        panel.close()
    }
}
