// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Discard Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Stop and discard: the sheet's buttons, keys and answers, the phase that decides whether a
// processing stop can still be discarded, the order of every recording surface, and the session
// gates that throw before audio is saved or meeting content is sent.
import AppKit
import Foundation
import TranscriberCore
import Testing
@testable import TranscriberApp

// MARK: - SHEET
@Suite("Meeting discard sheet")
@MainActor
struct MeetingDiscardSheetTests {
    @Test("The live sheet names the meeting and lists Cancel, Stop and process instead, then Stop and discard")
    func liveButtons() {
        let sheet = MeetingDiscardSheet(kind: .live, meetingTitle: "Fixture standup")
        #expect(sheet.title == "Stop and discard?")
        #expect(sheet.message.contains("Fixture standup"))
        #expect(sheet.message.contains("Audio and the live transcript will be deleted permanently."))
        #expect(sheet.message.contains("We\u{2019}ll skip the summary, notes export and meeting hook."))
        #expect(sheet.title == "Stop and discard?")
        #expect(MeetingDiscardSheet.footerHint.contains("Command Delete"))
        #expect(sheet.buttonTitles == ["Cancel", "Stop and process instead", "Stop and discard"])
    }

    @Test("Cancel takes Return and only the last button needs Command-Delete")
    func liveKeys() {
        let built = TranscriberController.discardAlert(for: MeetingDiscardSheet(kind: .live, meetingTitle: "Fixture standup"))
        let buttons = built.alert.buttons
        #expect(buttons.map(\.title) == ["Cancel", "Stop and process instead", "Stop and discard"])
        #expect(buttons[0].keyEquivalent == "\r")
        #expect(buttons[0].hasDestructiveAction == false)
        #expect(buttons[1].keyEquivalent.isEmpty)
        #expect(buttons[1].hasDestructiveAction == false)
        #expect(buttons[2].keyEquivalent == "\u{8}")
        #expect(buttons[2].keyEquivalentModifierMask == [.command])
        #expect(buttons[2].hasDestructiveAction == true)
        #expect(built.keepNotes == nil)
        #expect(built.alert.accessoryView == nil)
    }

    @Test("Return, Escape and the middle button never discard, and only the third does")
    func liveAnswers() {
        let sheet = MeetingDiscardSheet(kind: .live, meetingTitle: "Fixture standup")
        #expect(sheet.answer(for: .alertFirstButtonReturn) == .cancel)
        #expect(sheet.answer(for: .alertSecondButtonReturn) == .processInstead)
        #expect(sheet.answer(for: .alertThirdButtonReturn) == .discard)
        #expect(sheet.answer(for: .abort) == .cancel)
        #expect(sheet.answer(for: .cancel) == .cancel)
    }

    @Test("The processing sheet says notes are not saved and has Cancel then the discard")
    func processingSheet() {
        let sheet = MeetingDiscardSheet(kind: .processing, meetingTitle: "Fixture standup")
        #expect(sheet.title == "Discard \u{201C}Fixture standup\u{201D}?")
        #expect(sheet.message.contains("Processing will stop before notes are saved."))
        #expect(sheet.message.contains("Audio and transcript will be deleted permanently."))
        #expect(sheet.buttonTitles == ["Cancel", "Discard and stop processing"])
        #expect(sheet.answer(for: .alertFirstButtonReturn) == .cancel)
        #expect(sheet.answer(for: .alertSecondButtonReturn) == .discard)
        #expect(sheet.answer(for: .alertThirdButtonReturn) == .cancel)
        let buttons = TranscriberController.discardAlert(for: sheet).alert.buttons
        #expect(buttons[0].keyEquivalent == "\r")
        #expect(buttons[1].keyEquivalent == "\u{8}" && buttons[1].keyEquivalentModifierMask == [.command])
        #expect(buttons[1].hasDestructiveAction)
    }

    @Test("With written notes the sheet offers to keep them, unticked, so the default deletes the draft")
    func keepNotesBox() throws {
        let built = TranscriberController.discardAlert(for: MeetingDiscardSheet(kind: .live, meetingTitle: "Fixture",
                                                                            hasWrittenNotes: true))
        let box = try #require(built.keepNotes)
        #expect(box.title == "Keep my written notes as a note-only meeting")
        #expect(box.state == .off)
        #expect(built.alert.accessoryView === box)
        #expect(TranscriberController.discardResolution(for: .discard, keepWrittenNotes: false) == .deleteDraft)
        #expect(TranscriberController.discardResolution(for: .discard, keepWrittenNotes: true) == .keepManualNotes)
        #expect(TranscriberController.discardResolution(for: .discard, keepWrittenNotes: nil) == .discardRecording)
        #expect(TranscriberController.discardResolution(for: .cancel, keepWrittenNotes: true) == nil)
        #expect(TranscriberController.discardResolution(for: .processInstead, keepWrittenNotes: nil) == nil)
    }

    @Test("Both warnings focus Cancel even with an accessory and explain the draft only when present")
    func safeInitialFocus() {
        let stop = TranscriberController.stopRecordingAlert(for: StopRecordingWarning(meetingTitle: "Fixture"))
        #expect(stop.window.initialFirstResponder === stop.buttons[0])
        for kind in [MeetingDiscardSheet.Kind.live, .processing] {
            for hasNotes in [false, true] {
                let sheet = MeetingDiscardSheet(kind: kind, meetingTitle: "Fixture", hasWrittenNotes: hasNotes)
                let built = TranscriberController.discardAlert(for: sheet)
                #expect(built.alert.window.initialFirstResponder === built.alert.buttons[0])
                #expect(built.alert.buttons[0].keyEquivalentModifierMask.isEmpty)
                let offersNotes = hasNotes && kind == .live
                #expect(built.alert.informativeText.contains("Unchecked, your written notes will also be deleted.") == offersNotes)
                #expect(built.alert.buttons[0].keyEquivalent == "\r")
                if offersNotes { #expect(built.keepNotes?.state == .off) }
                #expect((built.keepNotes != nil) == offersNotes)
            }
        }
    }

    @Test("A confirmed live discard after another stop starts becomes a processing discard")
    func confirmedDiscardAfterStopStarted() {
        #expect(TranscriberController.liveDiscardAction(for: .cancel, keepWrittenNotes: nil, isRecording: false) == .ignore)
        #expect(TranscriberController.liveDiscardAction(for: .cancel, keepWrittenNotes: nil, isRecording: true) == .ignore)
        #expect(TranscriberController.liveDiscardAction(for: .processInstead, keepWrittenNotes: nil, isRecording: false) == .ignore)
        #expect(TranscriberController.liveDiscardAction(for: .processInstead, keepWrittenNotes: nil, isRecording: true) == .stop)
        #expect(TranscriberController.liveDiscardAction(for: .discard, keepWrittenNotes: nil, isRecording: true)
            == .discardLive(.discardRecording))
        #expect(TranscriberController.liveDiscardAction(for: .discard, keepWrittenNotes: nil, isRecording: false)
            == .discardProcessing(keepWrittenNotes: false))
        #expect(TranscriberController.liveDiscardAction(for: .discard, keepWrittenNotes: false, isRecording: false)
            == .discardProcessing(keepWrittenNotes: false))
        #expect(TranscriberController.liveDiscardAction(for: .discard, keepWrittenNotes: true, isRecording: false)
            == .discardProcessing(keepWrittenNotes: true))
    }

    @Test("The Stop warning's plain Discard button names what it deletes and discards once")
    func stopWarningDiscardInstead() {
        let alert = TranscriberController.stopRecordingAlert(for: StopRecordingWarning(meetingTitle: "Fixture standup"))
        #expect(alert.buttons.map(\.title) == ["Cancel", "Stop and process", "Discard recording"])
        #expect(alert.buttons[1].keyEquivalent == "\u{8}")
        #expect(alert.buttons[1].keyEquivalentModifierMask == [.command])
        #expect(alert.buttons[1].hasDestructiveAction == true)
        #expect(alert.buttons[2].keyEquivalent.isEmpty)
        #expect(alert.buttons[2].hasDestructiveAction == false)
        #expect(alert.buttons[2].toolTip == "Deletes the audio and the live transcript.")
        #expect(TranscriberController.stopWarningConfirmation(for: .alertThirdButtonReturn) == .discard)
        var stops = 0
        var discards = 0
        let presenter = StopRecordingWarningPresenter(stopMeetingRecording: { stops += 1 },
                                                      discardMeetingRecording: { discards += 1 })
        presenter.respond(.cancel)
        #expect(stops == 0 && discards == 0)
        presenter.respond(.discard)
        #expect(stops == 0 && discards == 1)
        presenter.respond(.confirm)
        #expect(stops == 1 && discards == 1)
    }
}

// MARK: - CARD
@Suite("Meeting confirmation card")
@MainActor
struct MeetingConfirmationCardTests {
    private func content(_ alert: NSAlert) throws -> TranscriberConfirmationContent {
        try #require((alert as? TranscriberConfirmationAlert)?.content)
    }

    @Test("The Stop card splits the meeting's name from the sentence and keeps the alert's answers")
    func stopCard() throws {
        let warning = StopRecordingWarning(meetingTitle: "Fixture standup")
        let card = try content(TranscriberController.stopRecordingAlert(for: warning))
        #expect(card.glyph == .stop && !card.sideBySide && !card.offersKeepNotes)
        #expect(card.title == "Stop recording?")
        #expect(card.meetingName == "Fixture standup")
        #expect(card.message == "Recording will end and processing will begin. You can’t resume this recording.")
        #expect(card.choices.map(\.title) == ["Cancel", "Stop and process", "Discard recording"])
        #expect(card.choices.map(\.response) == [.alertFirstButtonReturn, .alertSecondButtonReturn, .alertThirdButtonReturn])
        #expect(card.choices.map(\.role) == [.cancel, .destructive, .quiet])
        #expect(card.choices.last?.hint == "Deletes the audio and the live transcript.")
        #expect(TranscriberConfirmationContent.Role.cancel.keyLabel == "↵")
        #expect(TranscriberConfirmationContent.Role.destructive.keyLabel == "⌘⌫")
    }

    @Test("The Stop card says that written notes outlive a discard")
    func stopCardKeepsWrittenNotes() throws {
        let warning = StopRecordingWarning(meetingTitle: "Fixture standup", hasWrittenNotes: true)
        let card = try content(TranscriberController.stopRecordingAlert(for: warning))
        #expect(card.choices.last?.hint
            == "Deletes the audio and the live transcript. Your written notes stay in Meetings.")
        #expect(TranscriberController.liveDiscardAction(for: .discard, keepWrittenNotes: true, isRecording: true)
            == .discardLive(.keepManualNotes))
    }

    @Test("The live and processing discard cards offer the sheet's choices in its order")
    func discardCards() throws {
        for kind in [MeetingDiscardSheet.Kind.live, .processing] {
            let sheet = MeetingDiscardSheet(kind: kind, meetingTitle: "Fixture standup", hasWrittenNotes: true)
            let card = try content(TranscriberController.discardAlert(for: sheet).alert)
            #expect(card.title == sheet.title)
            #expect(card.choices.map(\.title) == sheet.buttonTitles)
            #expect(card.choices.map { sheet.answer(for: $0.response) }
                == (kind == .live ? [.cancel, .processInstead, .discard] : [.cancel, .discard]))
            #expect(card.offersKeepNotes == (kind == .live))
            #expect(card.sideBySide == (kind == .processing))
            #expect(card.meetingName == (kind == .live ? "Fixture standup" : nil))
        }
        #expect(TranscriberConfirmationContent.keepNotesOutcome(checked: false)
            == ["Unchecked, your written notes will also be deleted."])
        #expect(TranscriberConfirmationContent.keepNotesOutcome(checked: true).count == 2)
    }

    @Test("The card opens as the alert's own window sheet and ends with the answer it was given")
    func sheetHost() async throws {
        _ = NSApplication.shared
        let parent = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 800, height: 560),
                              styleMask: [.titled], backing: .buffered, defer: false)
        parent.isReleasedWhenClosed = false
        defer { parent.close() }
        let alert = TranscriberController.stopRecordingAlert(for: StopRecordingWarning(meetingTitle: "Fixture"))
        var responses: [NSApplication.ModalResponse] = []
        alert.beginSheetModal(for: parent) { responses.append($0) }
        // The controller's Escape monitor relies on this link.
        #expect(alert.window.sheetParent === parent)
        parent.endSheet(alert.window, returnCode: .alertFirstButtonReturn)
        for _ in 0..<50 where responses.isEmpty {
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(responses == [.alertFirstButtonReturn])
    }

    // Guards a card as narrow as its host: 44 points on the recording pill, unreadable and unclickable.
    @Test("The card keeps its full width on a host as narrow as the recording pill")
    func pillHost() throws {
        _ = NSApplication.shared
        let pill = InteractiveFloatingPanel(contentRect: NSRect(x: 0, y: 0, width: 76, height: 22),
                                            styleMask: [.borderless, .nonactivatingPanel],
                                            backing: .buffered, defer: false)
        pill.isReleasedWhenClosed = false
        defer { pill.close() }
        let alert = TranscriberController.stopRecordingAlert(for: StopRecordingWarning(meetingTitle: "Fixture"))
        alert.beginSheetModal(for: pill) { _ in }
        defer { pill.endSheet(alert.window) }
        let screen = try #require(pill.screen ?? NSScreen.main)
        #expect(alert.window.contentView?.frame.width
            == min(rem(520), screen.visibleFrame.width - TranscriberTheme.spacing32))
    }

    @Test("Only a normal window at least as wide as the window minimum holds the card in")
    func cardWidth() {
        func width(_ host: CGFloat, panel: Bool = false, screen: CGFloat = 4000) -> CGFloat {
            TranscriberConfirmationAlert.cardWidth(hostWidth: host, hostIsPanel: panel, screenWidth: screen)
        }
        #expect(width(rem(1120)) == rem(520))
        #expect(width(rem(520)) == rem(520) - TranscriberTheme.spacing32)
        #expect(width(rem(520), panel: true) == rem(520))
        #expect(width(rem(519)) == rem(520))
        #expect(width(76) == rem(520))
        #expect(width(76, screen: rem(400)) == rem(400) - TranscriberTheme.spacing32)
    }
}

// MARK: - STOP PHASE
@Suite("Meeting stop phase")
struct MeetingStopPhaseTests {
    @Test("A processing stop takes a discard once and then refuses another")
    func requestDiscard() {
        var phase = MeetingStopPhase.processing(.transcribingAudio)
        #expect(phase.acceptsDiscard)
        let first = phase.requestDiscard()
        #expect(first)
        #expect(phase == .discardRequested)
        #expect(!phase.acceptsDiscard)
        let second = phase.requestDiscard()
        #expect(!second)
    }

    @Test("Progress moves the stage only while processing")
    func advance() {
        var phase = MeetingStopPhase.processing(.stoppingCapture)
        phase.advance(to: .summarizingNotes)
        #expect(phase == .processing(.summarizingNotes))
        phase.requestDiscard()
        phase.advance(to: .generatingTitle)
        #expect(phase == .discardRequested)
    }

    @Test("The persist gate throws for a requested discard and commits otherwise")
    func persistGate() throws {
        var discarded = MeetingStopPhase.processing(.summarizingNotes)
        discarded.requestDiscard()
        var threw = false
        do { try discarded.passPersistGate() } catch MeetingLifecycleError.discardedDuringProcessing { threw = true }
        #expect(threw)
        #expect(discarded == .discardRequested)
        var kept = MeetingStopPhase.processing(.summarizingNotes)
        try kept.passPersistGate()
        #expect(kept == .committed)
    }

    @Test("A discard after the meeting is saved is refused")
    func refusedAfterCommit() throws {
        var phase = MeetingStopPhase.processing(.generatingTitle)
        try phase.passPersistGate()
        #expect(!phase.acceptsDiscard)
        let accepted = phase.requestDiscard()
        #expect(!accepted)
        #expect(phase == .committed)
    }

    @Test("Detection stays quiet for the rest of the event, two minutes at least")
    func quietPeriod() {
        let now = Date(timeIntervalSince1970: 10_000)
        #expect(TranscriberController.detectionQuietAfterDiscard(calendarEnd: nil, now: now) == 120)
        #expect(TranscriberController.detectionQuietAfterDiscard(calendarEnd: now.addingTimeInterval(1_800), now: now) == 1_800)
        #expect(TranscriberController.detectionQuietAfterDiscard(calendarEnd: now.addingTimeInterval(30), now: now) == 120)
    }
}

// MARK: - ORDER
@Suite("Meeting discard order", .serialized)
@MainActor
struct MeetingDiscardOrderTests {
    @Test("The Meetings panel puts Stop first in Recording and discard first in Delete, two rows and a group below Stop")
    func meetingsPanelLive() {
        let sections = MeetingsMeetingActionLayout.sections(isLive: true, hasCaptureMode: true, canDiscardProcessing: false)
        #expect(sections.map(\.id) == ["meeting", "recording", "organize", "delete"])
        #expect(sections[1].actionIDs == ["stop", "pause", "capture-mode"])
        #expect(sections[3].actionIDs == ["discard", "delete"])
        let flat = sections.flatMap(\.actionIDs)
        let stop = flat.firstIndex(of: "stop")!
        let discard = flat.firstIndex(of: "discard")!
        #expect(discard - stop > 2)
        #expect(MeetingsMeetingActionLayout.title(of: "delete") == "Delete")
        #expect(MeetingsMeetingActionLayout.title(of: "recording") == "Recording")
    }

    @Test("A processing meeting shows Discard and stop processing in the same slot until it is saved")
    func meetingsPanelProcessing() {
        let before = MeetingsMeetingActionLayout.sections(isLive: false, hasCaptureMode: false, canDiscardProcessing: true)
        #expect(before.map(\.id) == ["meeting", "organize", "delete"])
        #expect(before.last?.actionIDs == ["discard-processing", "delete"])
        let saved = MeetingsMeetingActionLayout.sections(isLive: false, hasCaptureMode: false, canDiscardProcessing: false)
        #expect(saved.last?.actionIDs == ["delete"])
    }

    @Test("The meeting page puts Stop and discard first in the Delete group with the menu's key")
    func meetingPage() {
        let live = pageState(.recording) {
            $0.isCapturing = true
            $0.canDelete = false
        }
        let groups = MeetingDetailActionLogic.groups(live)
        let recording = groups.first { $0.id == "recording" }
        #expect(recording?.items.first?.id == .stopRecording)
        #expect(recording?.items.contains { $0.id == .discardRecording } == false)
        let danger = groups.last
        #expect(danger?.id == "danger")
        #expect(danger?.items.map(\.id) == [.discardRecording, .delete])
        let discard = danger?.items.first
        #expect(discard?.title == "Stop and discard…")
        #expect(discard?.shortcut == MeetingDetailShortcuts.discard)
        #expect(discard?.shortcutIsMenuOwned == true)
        #expect(discard?.isDestructive == true)
        #expect(!MeetingDetailShortcuts.pageShortcuts.contains(MeetingDetailShortcuts.discard))

        let processing = pageState(.processing) { $0.canDiscardProcessing = true }
        #expect(MeetingDetailActionLogic.groups(processing).last?.items.map(\.id) == [.discardProcessing, .delete])
        #expect(MeetingDetailActionLogic.groups(processing).flatMap(\.items).first { $0.id == .discardProcessing }?.title == "Discard and stop processing…")
        let saved = pageState(.processing)
        #expect(MeetingDetailActionLogic.groups(saved).last?.items.map(\.id) == [.delete])
    }

    @Test("The Meeting menu sets discard apart behind a separator with Option-Command-period, never as an alternate")
    func meetingMenu() throws {
        _ = NSApplication.shared
        let delegate = AppDelegate()
        let menu = try #require(delegate.standardMenus().mainMenu.item(withTitle: "Meeting")?.submenu)
        let stop = try #require(menu.item(withTitle: "Stop Recording"))
        let discard = try #require(menu.item(withTitle: "Stop and Discard Recording…"))
        let stopIndex = menu.index(of: stop)
        let discardIndex = menu.index(of: discard)
        #expect(discardIndex > stopIndex + 1)
        #expect(menu.items[discardIndex - 1].isSeparatorItem)
        #expect(discard.action == #selector(AppDelegate.discardMeeting(_:)))
        #expect(discard.keyEquivalent == ".")
        #expect(discard.keyEquivalentModifierMask == [.command, .option])
        #expect(!discard.isAlternate)
        #expect(!stop.isAlternate)
        #expect(!delegate.validateMenuItem(discard))
        #expect(MeetingsBottomEdge.discardShortcut == TranscriberShortcut(".", [.command, .option]))
        #expect(MeetingsBottomEdge.discardShortcut.isOwned(by: delegate.standardMenus().mainMenu))
    }

    private func pageState(_ status: MeetingStatus,
                           configure: (inout MeetingDetailChromeState) -> Void = { _ in }) -> MeetingDetailChromeState {
        var state = MeetingDetailChromeState(status: status, documentMode: .notes)
        configure(&state)
        return state
    }

    @Test("After a plain Stop the Meeting menu item reads Discard and Stop Processing until the meeting is saved")
    func meetingMenuProcessing() {
        #expect(AppDelegate.discardMenuTitle(isMeetingRecording: true) == "Stop and Discard Recording…")
        #expect(AppDelegate.discardMenuTitle(isMeetingRecording: false) == "Discard and Stop Processing…")
        #expect(!AppDelegate.discardCommandEnabled(isMeetingRecording: false, canDiscardProcessing: false))
    }

    @Test("The status menu leads with Stop and sets discard alone after a separator, two rows below Stop")
    func statusMenu() {
        let rows = StatusBarRecordingRow.rows(isRecording: true, isPaused: false, isCallEndCountdownActive: false,
                                              screen: .idle(preparing: false), canDiscardProcessing: false)
        #expect(rows == [.separator, .stop, .pause, .recordScreen, .separator, .discard, .separator])
        #expect(rows.map(\.title).contains("Stop and discard recording…"))
        let countdown = StatusBarRecordingRow.rows(isRecording: true, isPaused: true, isCallEndCountdownActive: true,
                                                   screen: .recording(paused: false), canDiscardProcessing: false)
        #expect(countdown == [.separator, .keepRecording, .stop, .resume, .pauseScreen, .stopScreen, .separator, .discard, .separator])
        #expect(StatusBarRecordingRow.keepRecording.title == "Keep recording")
        let idle = StatusBarRecordingRow.rows(isRecording: false, isPaused: false, isCallEndCountdownActive: false,
                                              screen: .idle(preparing: false), canDiscardProcessing: false)
        #expect(idle == [.separator, .start, .separator])
        let processing = StatusBarRecordingRow.rows(isRecording: false, isPaused: false, isCallEndCountdownActive: false,
                                                    screen: .idle(preparing: false), canDiscardProcessing: true)
        #expect(processing == [.separator, .start, .separator, .discardProcessing, .separator])
        #expect(StatusBarRecordingRow.discardProcessing.title == "Discard and stop processing…")
    }

    @Test("Every surface uses one name for discard, and no shortcut is listed twice")
    func oneName() {
        #expect(MeetingDiscardCopy.panelTitle == "Stop and discard…")
        #expect(MeetingDiscardCopy.menuTitle.lowercased() == "stop and discard recording…")
        #expect(MeetingDiscardCopy.help == MeetingDiscardCopy.panelTitle)
        let entries = ShortcutsTableLogic.entries(config: AppConfig(), menu: AppDelegate().standardMenus().mainMenu)
        let discardRows = entries.filter { $0.binding == .fixed(MeetingsBottomEdge.discardShortcut) }
        #expect(discardRows.count == 1)
        #expect(discardRows.first?.title == "Stop and discard recording")
        #expect(!ShortcutsTableLogic.screenShortcuts.contains(MeetingsBottomEdge.discardShortcut))
    }
}

// MARK: - SESSION GATES
/// Answers the summary request so a test can count whether one was sent.
private final class DiscardGateSummaryURLProtocol: URLProtocol {
    final class Counter: @unchecked Sendable {
        private let lock = NSLock()
        private var value = 0
        func increment() { lock.lock(); value += 1; lock.unlock() }
        func reset() { lock.lock(); value = 0; lock.unlock() }
        var count: Int { lock.lock(); defer { lock.unlock() }; return value }
    }

    static let requests = Counter()

    override class func canInit(with request: URLRequest) -> Bool {
        request.url?.host == "discard-gate-summary.example.test"
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        Self.requests.increment()
        guard let url = request.url else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }
        let payload = Data(#"{"choices":[{"message":{"content":"Synthetic notes"}}]}"#.utf8)
        let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1",
                                       headerFields: ["Content-Type": "application/json"])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: payload)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

@Suite("Meeting stop abandon gates", .serialized)
@MainActor
struct MeetingStopAbandonGateTests {
    /// Counts the gate's questions from the stop's own task.
    private final class GateProbe: @unchecked Sendable {
        private let lock = NSLock()
        private var asked = 0
        private var ready = 0
        let abandonAt: Int

        init(abandonAt: Int) { self.abandonAt = abandonAt }

        func ask() -> Bool {
            lock.lock(); defer { lock.unlock() }
            asked += 1
            return asked >= abandonAt
        }

        func recordingReady() { lock.lock(); ready += 1; lock.unlock() }
        var readyCount: Int { lock.lock(); defer { lock.unlock() }; return ready }
        var askedCount: Int { lock.lock(); defer { lock.unlock() }; return asked }
    }

    @Test("A discard before the recording is ready throws, never saves the audio and never sends a summary")
    func abandonBeforeRecordingReady() async throws {
        try await withSession(abandonAt: 1) { session, probe in
            let chunkFiles = session.testingChunkFileURLs.filter { FileManager.default.fileExists(atPath: $0.path) }
            #expect(chunkFiles.count == 2)
            #expect(chunkFiles.contains { $0.path.contains(MeetingSession.micChunkDirectoryName) })
            #expect(chunkFiles.contains { $0.path.contains(MeetingSession.systemChunkDirectoryName) })
            await #expect(throws: MeetingLifecycleError.self) {
                _ = try await session.stop { _, _ in probe.recordingReady() }
            }
            #expect(probe.readyCount == 0)
            #expect(DiscardGateSummaryURLProtocol.requests.count == 0)
            for url in chunkFiles {
                #expect(!FileManager.default.fileExists(atPath: url.path))
            }
        }
    }

    @Test("A discard at the summary gate keeps the summary from being sent")
    func abandonAtSummaryGate() async throws {
        try await withSession(abandonAt: 4) { session, probe in
            await #expect(throws: MeetingLifecycleError.self) {
                _ = try await session.stop { _, _ in probe.recordingReady() }
            }
            #expect(probe.readyCount == 1)
            #expect(probe.askedCount == 4)
            #expect(DiscardGateSummaryURLProtocol.requests.count == 0)
        }
    }

    @Test("A stop nobody discards asks at four gates and sends its summary once")
    func unabandonedStop() async throws {
        try await withSession(abandonAt: Int.max) { session, probe in
            let result = try await session.stop { _, _ in probe.recordingReady() }
            for url in [result.retainedRecordingURL, result.systemRecordingURL].compactMap({ $0 }) {
                try? FileManager.default.removeItem(at: url)
            }
            #expect(probe.askedCount == 4)
            #expect(DiscardGateSummaryURLProtocol.requests.count == 1)
            #expect(result.formattedNotes == "Synthetic notes")
        }
    }

    private func withSession(
        abandonAt: Int,
        _ exercise: @MainActor (MeetingSession, GateProbe) async throws -> Void
    ) async throws {
        DiscardGateSummaryURLProtocol.requests.reset()
        URLProtocol.registerClass(DiscardGateSummaryURLProtocol.self)
        defer { URLProtocol.unregisterClass(DiscardGateSummaryURLProtocol.self) }
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("meeting-discard-gate-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        var config = AppConfig()
        config.meetingSummaryBackend = MeetingSummaryBackendOption.customLLM.backend
        config.customLLMURL = "https://discard-gate-summary.example.test/v1"
        config.customLLMModel = "synthetic-model"
        config.customLLMFormat = CustomLLMFormat.openAI.rawValue
        config.meetingSummaryRetryCount = 0
        config.enableLiveStreamingPartials = false
        config.enableScreenContext = false
        config.soundEnabled = false
        let coordinator = TranscriptionCoordinator()
        await coordinator.testingInstallASR(prepare: { _ in }, infer: { _, _ in .init(text: "", segments: []) })
        let producer = ContractProducer(useQueue: false, wrapped: false)
        let route = RouteAwareMeetingMicRecorder(systemDefaultRecorder:
            StreamingMeetingMicRecorderAdapter(recorder: producer, kind: .systemDefaultStreaming))
        let systemAudio = ContractSystemAudio()
        let session = MeetingSession(
            title: "Synthetic meeting",
            calendarEventID: nil,
            backend: .parakeetEnglish,
            runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            config: config,
            templateSnapshot: .init(id: "test", name: "test", kind: .custom, prompt: ""),
            transcriptionCoordinator: coordinator,
            meetingMicRecorder: route,
            systemAudioCapture: systemAudio,
            aec: MeetingNeuralAec(preloadedProcessor: ContractAecProcessor())
        )
        session.liveTitleProvider = { "Synthetic title" }
        session.manualNotesProvider = { "synthetic notes" }
        let probe = GateProbe(abandonAt: abandonAt)
        session.shouldAbandonStop = { probe.ask() }
        try await session.testingStartCapture()
        try producer.emit([1, 2, 3], at: 100)
        systemAudio.onPCMSamples?([Int16](repeating: 0, count: 512))
        try await exercise(session, probe)
    }
}

// MARK: - TEMP CLEANUP
@Suite("Meeting temporary audio cleanup")
struct MeetingTemporaryAudioCleanupTests {
    @Test("Meeting chunk temp folders carry this app's bundle identity")
    func meetingTempFoldersAreAppScoped() {
        let suffix = "-\(Bundle.main.bundleIdentifier ?? "unknown")"
        #expect(MeetingSession.micChunkDirectoryName.hasSuffix(suffix))
        #expect(MeetingSession.systemChunkDirectoryName.hasSuffix(suffix))
        #expect(MeetingSession.micRepairDirectoryName.hasSuffix(suffix))
        #expect(MeetingSession.micDiarizationDirectoryName.hasSuffix(suffix))
        #expect(AudioFileImportController.temporaryDirectoryName.hasSuffix(suffix))
    }

    @Test("Launch cleanup sweeps the raw streaming microphone folders")
    func launchCleanupSweepsRawMicrophoneFolders() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("meeting-temp-raw-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let names = [
            MeetingSession.streamingMicDirectoryName,
            MeetingSession.audioQueueMicDirectoryName,
            MeetingSession.appScopedFallbackMicDirectoryName,
        ]
        let swept = Set(TranscriberController.meetingTemporaryAudioDirectories.map { $0.name })
        for name in names {
            #expect(swept.contains(name))
            let folder = root.appendingPathComponent(name, isDirectory: true)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try Data([1, 2, 3]).write(to: folder.appendingPathComponent("raw.wav"))
        }
        TranscriberController.cleanupMeetingTemporaryAudio(in: root)
        for name in names {
            let contents = try FileManager.default.contentsOfDirectory(
                atPath: root.appendingPathComponent(name).path
            )
            #expect(contents.isEmpty)
        }
    }

    @Test("Launch cleanup sweeps every meeting audio folder and the launch path calls it")
    func launchCleanupSweepsMeetingAudioFolders() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("meeting-temp-cleanup-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let names = TranscriberController.meetingTemporaryAudioDirectories.map { $0.name }
        let required = Set([
            "transcriber-system-audio",
            "transcriber-meeting-recordings",
            MeetingSession.micChunkDirectoryName,
            MeetingSession.systemChunkDirectoryName,
            MeetingSession.micRepairDirectoryName,
            MeetingSession.micDiarizationDirectoryName,
            MeetingSession.streamingMicDirectoryName,
            MeetingSession.audioQueueMicDirectoryName,
            MeetingSession.appScopedFallbackMicDirectoryName,
            AudioFileImportController.temporaryDirectoryName,
            AudioFileImportController.earlierTemporaryDirectoryName,
        ])
        #expect(required.isSubset(of: Set(names)))
        for name in names {
            let folder = root.appendingPathComponent(name, isDirectory: true)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try Data([1, 2, 3]).write(to: folder.appendingPathComponent("stale.wav"))
        }
        TranscriberController.cleanupMeetingTemporaryAudio(in: root)
        for name in names {
            let contents = try FileManager.default.contentsOfDirectory(
                atPath: root.appendingPathComponent(name).path
            )
            #expect(contents.isEmpty)
        }
        let repo = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let controller = try String(
            contentsOf: repo.appendingPathComponent("native/sources/native-app/controller.swift"),
            encoding: .utf8
        )
        let start = try #require(controller.range(of: "func start()"))
        let call = try #require(controller.range(of: "Self.cleanupMeetingTemporaryAudio()"))
        #expect(start.lowerBound < call.lowerBound)
        #expect(controller.contains("Self.cleanupMeetingTemporaryAudio()"))
    }
}
