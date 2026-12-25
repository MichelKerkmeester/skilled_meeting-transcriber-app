// ───────────────────────────────────────────────────────────────
// MODULE: Notification Chevron Menu Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
import TranscriberCore
@testable import TranscriberApp

@Suite("Notification chevron menu")
@MainActor
struct NotificationChevronMenuTests {
    @Test("Join alternatives come first, then a Record as header with the capture modes as a radio group")
    func sections() {
        var joined: [MeetingJoinDefaultAction] = []
        var modes: [MeetingCaptureMode] = []
        let order = MeetingCaptureModeControl.order
        let current = order[1]
        let sections = MeetingNotificationController.chevronMenuSections(
            alternatives: [.joinOnly, .recordOnly],
            labels: [.joinOnly: "Join only", .recordOnly: "Record only"],
            current: current,
            onAction: { joined.append($0) },
            onMode: { modes.append($0) }
        )
        let ids: [String] = sections.map { $0.id }
        #expect(ids == ["join-actions", "record-as"])
        let joinTitles: [String] = sections[0].actions.map { $0.title }
        #expect(joinTitles == ["Join only", "Record only"])
        let joinSymbols: [String] = sections[0].actions.map { $0.symbol }
        #expect(joinSymbols == ["arrow.up.forward.app.fill", "waveform"])
        let recordSection: TranscriberActionSection = sections[1]
        #expect(recordSection.title == "Record as")
        #expect(recordSection.kind == .radio)
        let modeTitles: [String] = recordSection.actions.map { $0.title }
        let expectedTitles: [String] = order.map { $0.label }
        #expect(modeTitles == expectedTitles)
        let chosenTitles: [String] = recordSection.actions.filter { $0.mark == .on }.map { $0.title }
        #expect(chosenTitles == [current.label])
        let marksValid: Bool = recordSection.actions.allSatisfy { $0.mark == .on || $0.mark == .off }
        #expect(marksValid)
        sections[0].actions[0].perform()
        sections[1].actions[0].perform()
        #expect(joined == [.joinOnly])
        #expect(modes == [order[0]])
    }

    @Test("Without a capture mode the menu has only the join alternatives and no Record as header")
    func noCaptureMode() {
        let sections = MeetingNotificationController.chevronMenuSections(
            alternatives: [.recordOnly], labels: [:], current: nil, onAction: { _ in }, onMode: { _ in }
        )
        #expect(sections.map(\.id) == ["join-actions"])
        #expect(sections[0].actions.first?.title == MeetingJoinDefaultAction.recordOnly.buttonLabel)
    }
}
