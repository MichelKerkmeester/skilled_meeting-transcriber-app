// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Page Scroll Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// A finished page too low for its document scrolls as a whole, keeps the document at its floor or
// its own height, and keeps what was typed when the window crosses that point.
import AppKit
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

@MainActor
@Suite("Meeting page in a low window")
struct MeetingPageScrollTests {
    @Test("The page scrolls only when less than the floor is left for the document, at every zoom")
    func floorRule() {
        for factor in [CGFloat(1), 1.5, 2] {
            let floor = MeetingPageMetrics.documentFloorHeight * factor
            #expect(!MeetingPageLayout.pageScrolls(viewport: 300 + floor, documentTop: 300, factor: factor))
            #expect(MeetingPageLayout.pageScrolls(viewport: 299 + floor, documentTop: 300, factor: factor))
        }
        // Nothing is measured yet, so nothing moves.
        #expect(!MeetingPageLayout.pageScrolls(viewport: 0, documentTop: 300, factor: 1))
        #expect(!MeetingPageLayout.pageScrolls(viewport: 500, documentTop: 0, factor: 1))
    }

    @Test("The wheel goes to the page only from a part with nothing of its own to scroll")
    func wheelRule() {
        #expect(MeetingPageScroll.handsOn(deltaX: 0, deltaY: -8, innerCanScroll: false, pageCanScroll: true))
        #expect(!MeetingPageScroll.handsOn(deltaX: 0, deltaY: -8, innerCanScroll: true, pageCanScroll: true))
        #expect(!MeetingPageScroll.handsOn(deltaX: 0, deltaY: -8, innerCanScroll: false, pageCanScroll: false))
        // A sideways turn stays with a wide table.
        #expect(!MeetingPageScroll.handsOn(deltaX: -8, deltaY: -1, innerCanScroll: false, pageCanScroll: true))
    }

    @Test("A low page scrolls as a whole and no part of its document scrolls, with and without the right column",
          arguments: [CGFloat(520), 1_225], ["Notes", "Transcript", "empty"])
    func oneScrollView(width: CGFloat, document: String) async throws {
        let page = try await MeetingPageProbe.make(width: width, height: 360) { library, id in
            if document == "empty" { _ = library.controller.updateMeetingNotes(id: id, notes: "") }
        }
        defer { page.close() }
        if document == "Transcript" { try await page.press("Transcript") }
        await page.settle(20)
        let whole = try #require(page.pageScroll)
        #expect(MeetingPageScroll.canScroll(whole))
        #expect(page.innerScrolls.filter(MeetingPageScroll.canScroll).isEmpty, "\(document) at \(width)")
    }

    @Test("A page with room keeps still")
    func tallPageHoldsStill() async throws {
        let page = try await MeetingPageProbe.make(height: 900)
        defer { page.close() }
        let whole = try #require(page.pageScroll)
        #expect(!MeetingPageScroll.canScroll(whole))
    }

    @Test("A short note on a low page still has the floor under it")
    func documentHasTheFloor() async throws {
        let page = try await MeetingPageProbe.make(width: 520, height: 360) { library, id in
            _ = library.controller.updateMeetingNotes(id: id, notes: "One line.")
        }
        defer { page.close() }
        await page.settle(20)
        try expectFloor(on: page, factor: 1)
    }

    @Test("A draft, the caret and undo survive a window that crosses the floor")
    func draftSurvivesCrossing() async throws {
        let page = try await MeetingPageProbe.make(width: 520, height: 900)
        defer { page.close() }
        await page.show()
        let editor = try #require(page.editor as? NotesEditorTextView)
        editor.window?.makeFirstResponder(editor)
        editor.insertText("Typed draft ", replacementRange: NSRange(location: 0, length: 0))
        await page.settle()
        let caret = editor.selectedRange()

        await page.setHeight(360)
        let low = try #require(page.pageScroll)
        #expect(MeetingPageScroll.canScroll(low))
        #expect(page.editor === editor)
        #expect(editor.string.contains("Typed draft"))
        #expect(editor.selectedRange() == caret)

        await page.setHeight(900)
        let tall = try #require(page.pageScroll)
        #expect(!MeetingPageScroll.canScroll(tall))
        #expect(page.editor === editor)
        #expect(editor.selectedRange() == caret)
        editor.undo(nil)
        await page.settle()
        #expect(!editor.string.contains("Typed draft"))
    }
}

/// The document starts above its editor, so what lies under the editor's top is the least it has.
@MainActor
private func expectFloor(on page: MeetingPageProbe, factor: CGFloat) throws {
    let whole = try #require(page.pageScroll)
    let content = try #require(whole.documentView)
    let editor = try #require(page.editor?.enclosingScrollView)
    let top = editor.convert(editor.bounds, to: content).minY
    // The room between the tabs and the first line is part of the document too.
    let lead = MeetingPageMetrics.notesShortTopGap * factor + TranscriberTheme.spacing8
    #expect(content.frame.height - top >= MeetingPageMetrics.documentFloorHeight * factor - lead - 1)
}

/// Changes the process-wide zoom, so it runs only in its own process.
@MainActor
@Suite("Meeting page in a low window at zoom", .serialized,
       .enabled(if: ProcessInfo.processInfo.environment["TRANSCRIBER_ZOOM_GLOBAL_TESTS"] == "1"))
struct MeetingPageScrollZoomTests {
    private func setZoom(_ step: TranscriberZoomStep) {
        TranscriberTheme.zoom.set(step)
        UserDefaults.standard.removeObject(forKey: TranscriberZoom.preferenceKey)
    }

    @Test("The smallest window at 150 percent gives the document its floor")
    func smallestWindow() async throws {
        setZoom(.percent150)
        defer { setZoom(.percent100) }
        let page = try await MeetingPageProbe.make(width: 520, height: 600)
        defer { page.close() }
        await page.settle(20)
        let whole = try #require(page.pageScroll)
        #expect(MeetingPageScroll.canScroll(whole))
        try expectFloor(on: page, factor: 1.5)
    }
}
