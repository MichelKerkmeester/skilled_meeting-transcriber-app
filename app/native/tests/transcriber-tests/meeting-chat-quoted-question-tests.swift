// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Chat Quoted Question Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0

import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberCore
@testable import TranscriberApp

/// Guards a quote that is drawn but never sent, a long quote that gets the whole question refused,
/// and a question that goes out without the words it was asked about. The quote is a part of the
/// composer, so these join the composer suite, which the gate already runs.
extension ChatComposerRowTests {
    @Test("The sent question holds what was typed and the words it is about")
    func questionCarriesTheQuote() throws {
        let quote = try #require(MeetingChatQuote(meetingID: 7, text: "Launch Friday."))
        let asked = try #require(quote.question(about: "Is that date firm?"))
        #expect(asked.hasPrefix("Is that date firm?\n\n"))
        #expect(asked.hasSuffix("“Launch Friday.”"))
        #expect(!asked.contains(" at "))
    }

    @Test("A quote with a moment names it in the chip and the question")
    func momentIsNamed() throws {
        let quote = try #require(MeetingChatQuote(meetingID: 7, text: "Ship\nit", time: 61))
        #expect(quote.momentLabel == "1:01")
        #expect(quote.chipTitle == "1:01 · “Ship it”")
        #expect(try #require(quote.question(about: "Why?")).contains("at 1:01:"))
        #expect(MeetingChatQuote(meetingID: 7, text: "x", time: 3_723)?.momentLabel == "1:02:03")
    }

    @Test("A long quote is cut to the question limit, and too little room refuses")
    func longQuoteIsCut() throws {
        let quote = try #require(MeetingChatQuote(meetingID: 7, text: String(repeating: "word ", count: 600)))
        let asked = try #require(quote.question(about: "Summarise this"))
        #expect(asked.count <= 2_000)
        #expect(asked.hasSuffix("…”"))
        #expect(quote.question(about: String(repeating: "a", count: 1_950)) == nil)
    }

    /// Guards a sent question whose machine words and 2,000 characters of quote read as the person's.
    @Test("A sent question comes apart into what was typed, the moment and the words")
    func sentQuestionComesApart() throws {
        let plain = try #require(MeetingChatQuote(meetingID: 7, text: "Launch Friday.\nThen rest."))
        let asked = try #require(plain.question(about: "Is that firm?"))
        let parts = try #require(MeetingChatQuotedQuestion(sent: asked))
        #expect(parts.typed == "Is that firm?")
        #expect(parts.moment == nil)
        #expect(parts.words == "“Launch Friday.\nThen rest.”")
        let timed = try #require(MeetingChatQuote(meetingID: 7, text: "Ship it", time: 760))
        let timedQuestion = try #require(timed.question(about: "Why?"))
        #expect(MeetingChatQuotedQuestion(sent: timedQuestion)?.moment == "12:40")
        // Any other text is shown as it was written.
        #expect(MeetingChatQuotedQuestion(sent: "Is that firm?") == nil)
        #expect(MeetingChatQuotedQuestion(sent: asked + " And more") == nil)
        #expect(MeetingChatQuotedQuestion(sent: "A" + MeetingChatQuote.questionLead + " yesterday:\n“x”") == nil)
    }

    /// The view and the coordinator hold no quote type of their own here, so the wiring is read
    /// from source: the chip is drawn, removable and focuses the composer, and send saves it.
    @Test("Chat draws the chip and sends the quoted question")
    func chatDrawsAndSendsTheQuote() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app")
        let view = try String(contentsOf: root.appendingPathComponent("meeting-chat-view.swift"), encoding: .utf8)
        #expect(view.contains("if let quote = coordinator.composerQuote { quoteChip(quote) }"))
        #expect(view.contains("coordinator.setComposerQuote(nil)"))
        #expect(view.contains(".onChange(of: coordinator.composerQuote, initial: true)"))
        let coordinator = try String(contentsOf: root.appendingPathComponent("meeting-chat-coordinator.swift"), encoding: .utf8)
        #expect(coordinator.contains("beginTurn(sessionID: id, question: asked"))
    }

    /// A press fills the composer, and typing then has to continue after the question.
    @Test("A pressed prepared question leaves the caret after its last word")
    func preparedQuestionLeavesTheCaretAtTheEnd() async throws {
        let chat = try await ChatComposerProbe()
        defer { chat.close() }
        let label = MeetingChatQuickAction.decisions.label
        let button = try #require(chat.probe.nodes.first { $0.label == label && $0.role == "AXButton" })
        #expect(button.press())
        await chat.probe.settle(20)
        let editor = try #require(chat.editor)
        #expect(!editor.string.isEmpty)
        #expect(editor.selectedRange() == NSRange(location: (editor.string as NSString).length, length: 0))
    }

    /// Guards a lit Send beside an open "@" list, which asked the raw "@" text while Return attached.
    @Test("An open @ list disables Send, and Command-Return attaches the meeting without asking")
    func openMentionListNeverSends() async throws {
        let chat = try await ChatComposerProbe(draft: "@")
        defer { chat.close() }
        let coordinator = chat.controller.meetingChatCoordinator
        let listSend = try #require(chat.probe.node(label: ChatPopoverCopy.sendLabel))
        #expect(!listSend.isEnabled)
        let editor = try #require(chat.editor)
        let commandReturn = try #require(NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: .command, timestamp: 0,
            windowNumber: chat.probe.window.windowNumber, context: nil, characters: "\r",
            charactersIgnoringModifiers: "\r", isARepeat: false, keyCode: 36))
        editor.keyDown(with: commandReturn)
        await chat.probe.settle(20)
        await coordinator.waitForIdle()
        #expect(coordinator.scope.selection == .meetings([chat.meetingID]))
        #expect(coordinator.turns.isEmpty)
        #expect(coordinator.composerDraft.isEmpty)
        #expect(chat.probe.node(label: ChatPopoverCopy.sendLabel) != nil)

        // A disabled button cannot be pressed, so the guard inside send itself is read from source.
        let view = try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/meeting-chat-view.swift"), encoding: .utf8)
        let send = try #require(view.range(of: "private func send() {"))
        let ask = try #require(view.range(of: "await coordinator.send(question:", range: send.upperBound..<view.endIndex))
        #expect(view[send.upperBound..<ask.lowerBound].contains("if let mention, !mentionMatches.isEmpty {"))
    }

    @Test("An @ that matches no meeting keeps a live Send")
    func unmatchedMentionKeepsSend() async throws {
        let chat = try await ChatComposerProbe(draft: "@zeppelin")
        defer { chat.close() }
        let send = try #require(chat.probe.node(label: ChatPopoverCopy.sendLabel))
        #expect(send.isEnabled)
    }
}

// MARK: - COMPOSER PROBE
/// The chat page on a library of one meeting, so a test can press its buttons and read its composer.
@MainActor
private struct ChatComposerProbe {
    let directory: URL
    let controller: TranscriberController
    let meetingID: Int64
    let probe: RenderedViewProbe<AnyView>

    init(draft: String? = nil) async throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent("chat-composer-\(UUID())")
        let store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
        try store.migrateIfNeeded()
        meetingID = try store.insertMeeting(title: "Launch", calendarEventID: nil, startTime: Date(), endTime: Date(),
            rawTranscript: "[00:00:01] You: Launch Friday.", formattedNotes: "## Decision\nLaunch Friday.",
            micAudioPath: nil, systemAudioPath: nil)
        controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store, configStore: makeTestConfigStore(supportDirectory: directory))
        let coordinator = controller.meetingChatCoordinator
        await coordinator.waitForIdle()
        await coordinator.refreshChoices()
        let view = MeetingChatView(appState: controller.appState, controller: controller,
                                   coordinator: coordinator, surface: .window)
            .environment(\.chatRenderComposerDraft, draft)
        probe = RenderedViewProbe(AnyView(view), width: 720, height: 620)
        probe.window.setFrameOrigin(NSPoint(x: -10_000, y: -10_000))
        probe.window.orderFront(nil)
        await probe.settle(20)
    }

    var editor: NSTextView? {
        func find(_ view: NSView) -> NSTextView? {
            if let text = view as? NSTextView, text.identifier?.rawValue == "meeting-chat-editor" { return text }
            return view.subviews.lazy.compactMap(find).first
        }
        return probe.window.contentView.flatMap(find)
    }

    func close() {
        probe.close()
        try? FileManager.default.removeItem(at: directory)
    }
}
