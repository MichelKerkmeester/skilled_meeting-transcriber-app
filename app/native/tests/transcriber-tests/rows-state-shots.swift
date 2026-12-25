// ───────────────────────────────────────────────────────────────
// MODULE: Rows State Shots
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The pictures of the states of rows, tables and tiles, for the screenshot reference, and the
// rules of the row parts. Every name, title and address in them is invented.
import AppKit
import SwiftUI
import Testing
@testable import TranscriberApp

@MainActor
enum RowsStateShots {
    typealias Shot = ScreenshotReferenceRenderTests.Shot

    static func screens() -> [Shot] { [] }

    static func components() -> [Shot] { [rows, facesAndChips, stackedTasks] }

    private static var rows: Shot {
        shot("row-states", "A row with a caret closed and open, a drop line, hover on a raised surface, the two setup row heights, a reorderable row with its check box at the end and the group heading of a table") {
            VStack(alignment: .leading, spacing: rem(12)) {
                TranscriberListRow(icon: nil, title: "A dictation that runs past the end of its one line and keeps going well past the trailing caret",
                              isSelected: false,
                              caret: TranscriberRowCaret(isExpanded: false, label: "full dictation", onToggle: {}),
                              onSelect: {}, onActivate: {})
                TranscriberListRow(icon: .symbol("waveform"), title: "Quillet roadmap",
                              isSelected: true,
                              caret: TranscriberRowCaret(isExpanded: true, label: "full dictation", onToggle: {}),
                              onSelect: {}, onActivate: {})
                TranscriberListRow(icon: .symbol("note.text"), title: "Dragged in front of this one",
                              isSelected: false, showsDropLine: true, onSelect: {}, onActivate: {})
                TranscriberListRow(icon: .symbol("waveform"), title: "Hover on a raised surface",
                              isSelected: false, onRaisedSurface: true, onSelect: {}, onActivate: {})
                    .environment(\.transcriberForcedInteractionState, .hover)
                    .background(TranscriberTheme.backgroundRaised)
                TranscriberListRow(icon: .symbol("keyboard"), title: "Dictate into any app",
                              subtitle: "Hold to speak, then release to paste.", isSelected: false,
                              layout: .setup, onSelect: {}, onActivate: {})
                TranscriberListRow(icon: .symbol("keyboard"), title: "Dictate into any app",
                              subtitle: "One of four rows in a card.",
                              rowHeight: TranscriberListMetrics.setupCompactRowHeight, isSelected: false,
                              layout: .setup, onSelect: {}, onActivate: {})
                TranscriberReorderableRow(title: "Daily recap", isSelected: false, isDropTarget: false,
                                     isChecked: .constant(true), checkLabel: "In menu, Daily recap", checkboxTrails: true)
                TranscriberTableGroupHeader(title: "Needs a name", count: 2, needsAction: true)
                TranscriberTableGroupHeader(title: "Voices", count: 6, isFirst: false)
            }
        }
    }

    private static var facesAndChips: Shot {
        shot("faces-and-task-chips", "Voice sample bars at rest and playing, and task chips with every value, a long time and no value, in one column each") {
            VStack(alignment: .leading, spacing: rem(12)) {
                HStack(spacing: rem(16)) {
                    PeopleSampleBars().frame(width: rem(32), height: rem(12))
                    PeopleSampleBars(isPlaying: true).frame(width: rem(32), height: rem(12))
                }
                TranscriberTaskChips(owner: "Avery Quinn", due: "Today", timestamp: "08:41",
                                onOwner: {}, onDue: {}, onTimestamp: {})
                TranscriberTaskChips(owner: "Jordan Vale", due: "Fri 10 Oct", timestamp: "1:02:03",
                                onOwner: {}, onDue: {}, onTimestamp: {})
                TranscriberTaskChips(onOwner: {}, onDue: {})
            }
        }
    }

    private static var stackedTasks: Shot {
        shot("stacked-task-lines", "Stacked tasks of one, two and three lines: the tick stands between the two lines, else on the first") {
            VStack(alignment: .leading, spacing: 0) {
                TranscriberActionItemRow(text: "Draft the release note", layout: .stacked)
                TranscriberActionItemRow(text: "Check the dictionary import on a clean install",
                                         owner: "Jordan Vale", due: "Fri 10 Oct", layout: .stacked)
                TranscriberActionItemRow(text: "Send the six partner teams the dates of the beta and ask each one for a named contact",
                                         layout: .stacked)
            }
            .frame(width: rem(263))
        }
    }

    private static func shot(_ name: String, _ state: String, @ViewBuilder _ content: @escaping () -> some View) -> Shot {
        .init(name: name, state: state, fitWidth: 560, view: { _ in
            AnyView(content()
                .padding(rem(20))
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .background(TranscriberTheme.backgroundBase))
        }, canvas: .sheet, clearMargin: 20)
    }
}

@Suite("Transcriber row parts")
struct TranscriberRowPartTests {
    @Test("a list picks one form of faces from its width")
    @MainActor
    func facesByListWidth() {
        #expect(TranscriberAvatarStack.listFaces(width: 620) == 3)
        #expect(TranscriberAvatarStack.listFaces(width: 480) == 3)
        #expect(TranscriberAvatarStack.listFaces(width: 420) == 2)
        #expect(TranscriberAvatarStack.listFaces(width: 320) == nil)
        #expect(TranscriberAvatarStack.overflow(5, shown: 2) == 3)
    }

    @Test("a title cut inside a match keeps the letters it shows marked and no mark for the ellipsis")
    @MainActor
    func cutTitleMarksOnlyItsLetters() throws {
        let title = "Check whether the vendor contract renews at the end of the month"
        let marks = TranscriberSearchHighlightLogic.ranges(in: title, terms: ["the"])
        let font = TranscriberTheme.nativeFont(size: TranscriberListMetrics.titleSize, weight: .medium)
        let shown = "Check whether the vendor contract renews at th"
        let width = ((shown + "\u{2026}") as NSString).size(withAttributes: [.font: font]).width
        let cut = TranscriberRowTitleCut.visible(title, marks: marks, width: width + 0.5, font: font, markFont: font)
        #expect(cut.letters == shown)
        #expect(cut.marks.map { String(cut.letters[$0]) } == ["the", "the", "th"])
        let whole = TranscriberRowTitleCut.visible(title, marks: marks, width: width * 4, font: font, markFont: font)
        #expect(whole.marks.count == marks.count)
    }

    @Test("a column that must be whole leaves before it is cut")
    func wholeColumnDrops() {
        var columns = [
            TranscriberTableColumn(key: "name", title: "Name", minWidth: 100),
            TranscriberTableColumn(key: "email", title: "Email", minWidth: 80, dropOrder: 1),
        ]
        columns[1].wholeWidth = 180
        let measured: [String: CGFloat] = ["name": 170, "email": 200]
        let narrow = TranscriberInlineTableLayout.layout(columns, tableWidth: 300, measuredWidths: measured)
        #expect(!narrow.shows("email"))
        let wide = TranscriberInlineTableLayout.layout(columns, tableWidth: 420, measuredWidths: measured)
        #expect((wide.width("email") ?? 0) >= 180)
    }

    @Test("a finished task keeps its date grey")
    @MainActor
    func finishedDateIsGrey() {
        #expect(TranscriberActionItemRowLogic.dueInk(isDone: true) == TranscriberTheme.textTertiary)
        #expect(TranscriberActionItemRowLogic.dueInk(isDone: false) == TranscriberTheme.textSecondary)
    }

    @Test("task chips give up the date's spare width, then the gap, then the end of the name")
    func chipsGiveWayInOrder() {
        func widths(_ room: CGFloat) -> TranscriberTaskChipWidths {
            TranscriberActionItemRowLogic.chipWidths(room: room, owner: 120, due: 90, dueMinimum: 76, time: 70,
                                                     gap: 8, tightGap: 4)
        }
        #expect(widths(296) == TranscriberTaskChipWidths(owner: 120, due: 90, gap: 8))
        #expect(widths(287) == TranscriberTaskChipWidths(owner: 120, due: 81, gap: 8))
        #expect(widths(278) == TranscriberTaskChipWidths(owner: 120, due: 76, gap: 6))
        #expect(widths(250) == TranscriberTaskChipWidths(owner: 96, due: 76, gap: 4))
    }

    @Test("task chips never stand wider than the column of a window 347 wide")
    @MainActor
    func chipsStayInTheColumn() {
        // The window less the 16 point margin on each side and the column of the tick.
        let room = rem(347 - 2 * 16 - NotesEditorMetrics.taskTextInset)
        for playsTimes in [true, false] {
            let chips = TranscriberTaskChips(owner: "Jordan Vale", due: "Fri 10 Oct", timestamp: "1:02:03",
                                             onOwner: {}, onDue: {}, onTimestamp: {}, playsTimes: playsTimes)
            let fitted = NSHostingController(rootView: chips).sizeThatFits(in: CGSize(width: room, height: rem(100)))
            #expect(fitted.width <= room + 0.5)
        }
    }

    @Test("the tap frame of a stacked task adds no height above its first line")
    @MainActor
    func stackedTickAddsNoHeight() {
        let words = "One\nTwo\nThree"
        func height(_ view: some View) -> CGFloat {
            NSHostingController(rootView: view.frame(width: rem(263)))
                .sizeThatFits(in: CGSize(width: rem(263), height: rem(400))).height
        }
        let text = height(Text(words)
            .font(TranscriberTheme.font(size: MeetingPageMetrics.actionTextSize))
            .fixedSize(horizontal: false, vertical: true))
        for onToggle in [nil, {}] as [(() -> Void)?] {
            let row = height(TranscriberActionItemRow(text: words, onToggle: onToggle, layout: .stacked))
            #expect(abs(row - text - TranscriberTheme.spacing4 * 2) <= 1, "row \(row), words \(text)")
        }
    }

    @Test("task chips take their own line under 200 points of words")
    func chipsGoBelow() {
        #expect(TranscriberActionItemRowLogic.chipsGoBelow(wordsRoom: 199))
        #expect(!TranscriberActionItemRowLogic.chipsGoBelow(wordsRoom: 200))
    }
}
