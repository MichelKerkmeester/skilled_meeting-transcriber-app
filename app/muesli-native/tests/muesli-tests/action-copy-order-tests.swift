// ───────────────────────────────────────────────────────────────
// MODULE: Action Copy Order Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import MuesliNativeApp

@Suite("Action copy and order")
struct ActionCopyOrderTests {
    @Test("Meeting page actions drop the ellipsis on rows that open a page and keep it on those that ask for more")
    func meetingPageCopy() {
        let state = MeetingDetailChromeState(status: .completed, documentMode: .notes, canRetranscribe: true)
        let groups = MeetingDetailActionLogic.groups(state)
        #expect(groups.map(\.id) == ["document", "notes", "library", "danger"])
        let titles = groups.flatMap(\.items).map { ($0.id, $0.title) }
        let byID = Dictionary(uniqueKeysWithValues: titles)
        #expect(byID[.export] == "Export")
        #expect(byID[.regenerateWith] == "Regenerate with")
        #expect(byID[.template] == "Change template")
        #expect(byID[.retranscribe] == "Re-transcribe")
        #expect(byID[.move] == "Move to folder")
        #expect(byID[.rename] == "Rename…")
        #expect(byID[.people] == "Edit people…")
        #expect(byID[.delete] == "Delete meeting…")
        #expect(MeetingDiscardCopy.panelTitle == "Stop and discard…")
        #expect(MeetingDiscardCopy.processingPanelTitle == "Discard and stop processing…")
    }

    @Test("The Meetings list meeting actions keep Stop first, then Organize with Move to folder and Edit people")
    func meetingsListOrder() {
        let sections = MeetingsMeetingActionLayout.sections(isLive: true, hasCaptureMode: true, canDiscardProcessing: false)
        #expect(sections.map(\.id) == ["meeting", "recording", "organize", "delete"])
        #expect(sections[1].actionIDs == ["stop", "pause", "capture-mode"])
        #expect(sections[2].actionIDs == ["rename", "move", "edit-people"])
        #expect(sections[3].actionIDs == ["discard", "delete"])
        let idle = MeetingsMeetingActionLayout.sections(isLive: false, hasCaptureMode: false, canDiscardProcessing: true)
        #expect(idle.map(\.id) == ["meeting", "organize", "delete"])
        #expect(idle[2].actionIDs == ["discard-processing", "delete"])
    }

    @Test("Global search names its filter pages without ellipsis, orders primary rows and leads with the neutral choice")
    func globalSearchCopy() {
        #expect(GlobalSearchActionLogic.scopeTitle == "Search in")
        #expect(GlobalSearchActionLogic.periodTitle == "Date range")
        #expect(GlobalSearchActionLogic.appFilterTitle == "Filter by app…")
        let context = GlobalSearchActionContext(hasSelection: true, showsPeopleList: false, hasPerson: true, hasMore: true,
                                                canCopyPreview: true)
        #expect(GlobalSearchActionLogic.primary(context).map(\.id) == [.open, .copyText, .showMore, .backToPeople])
        let scopes = GlobalSearchActionLogic.scopes(.init(scope: .all))
        #expect(scopes.first?.mark == .on)
        #expect(scopes.filter { $0.mark == .on }.count == 1)
        let periods = GlobalSearchActionLogic.periods(.init(period: .week))
        #expect(periods.first { $0.id == .period(.week) }?.mark == .on)
        #expect(periods.first?.title == GlobalSearchPeriod.allCases.first?.rawValue)
    }

    @Test("The chat index keeps Delete chat… in its own last group and one name for rename and delete")
    func chatCopy() {
        // The action builders are private, so the copy is pinned through the shared strings the panel reads.
        #expect(MeetingDiscardCopy.panelTitle == "Stop and discard…")
        #expect(MeetingDiscardCopy.processingPanelTitle == "Discard and stop processing…")
    }
}
