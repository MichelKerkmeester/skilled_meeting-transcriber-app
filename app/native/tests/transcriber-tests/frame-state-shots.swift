// ───────────────────────────────────────────────────────────────
// MODULE: Frame State Shots
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The pictures of the states of the bars, headers and side lists of a page, for the screenshot reference. Every
// name, title and address in them is invented.
import SwiftUI
@testable import TranscriberApp

@MainActor
enum FrameStateShots {
    typealias Shot = ScreenshotReferenceRenderTests.Shot

    static func screens() -> [Shot] { [] }

    static func components() -> [Shot] {
        [
            gallery("page-bar-widths", "The page bar at 1200, 903, 760, 620, 480 and 451 points: the notice, the hint, the key caps, the second action and the count leave in this order. A bar that takes a second line for its actions keeps the second action on it, without its key cap", width: 1240) {
                AnyView(widths { width in bar(width) { listBar } })
            },
            gallery("page-bar-edit-widths", "An open draft with an error at the same widths. The page, the field, Unsaved and the error count stay whole while the actions take a second line, and the item's name drops whole before any word is cut", width: 1240) {
                AnyView(widths { width in bar(width) { editBar } })
            },
            gallery("page-bar-marked", "The actions on three marked words at the same widths: on one line, then on two, and never fewer", width: 1240) {
                AnyView(widths { width in bar(width) { markedBar } })
            },
            gallery("page-bar-names", "The page bar with a count, with a long name, with a saved status and Undo and Redo, with a filled action, and as a footer", width: 1240) {
                AnyView(VStack(alignment: .leading, spacing: rem(12)) {
                    ForEach([CGFloat(903), 620, 451], id: \.self) { width in
                        bar(width) { countBar }
                        bar(width) { longNameBar }
                        bar(width) { notesBar }
                        bar(width) { filledBar }
                        bar(width) { footerBar }
                    }
                })
            },
            gallery("page-bar-pages", "Every page bar stands its glyph before the title: one row for each dashboard page", width: 900) {
                AnyView(VStack(alignment: .leading, spacing: rem(8)) {
                    ForEach(DashboardTab.allCases, id: \.self) { tab in
                        HStack(spacing: rem(12)) {
                            Text(tab.sidebarLabel)
                                .font(TranscriberTheme.metadata())
                                .foregroundStyle(TranscriberTheme.textTertiary)
                                .frame(width: rem(90), alignment: .leading)
                            TranscriberActionBar(title: tab.sidebarLabel, titleSymbol: tab.barSymbol,
                                                 onAsk: {}, onActions: {})
                        }
                    }
                })
            },
            gallery("page-bar-focus", "Keyboard focus draws one ring on one control at a time: the Find hint, the main action, Ask and Actions each on a row of its own", width: 900) {
                AnyView(VStack(alignment: .leading, spacing: rem(12)) {
                    ForEach(focusSlots, id: \.self) { slot in
                        HStack(spacing: rem(12)) {
                            Text(focusName(slot))
                                .font(TranscriberTheme.metadata())
                                .foregroundStyle(TranscriberTheme.textTertiary)
                                .frame(width: rem(70), alignment: .leading)
                            TranscriberActionBar(title: "Dictations", context: "8 dictations", titleSymbol: .microphone,
                                                 hintLabel: "Find", hintShortcut: TranscriberShortcut("f", .command),
                                                 primaryLabel: "Copy", onAsk: {}, onActions: {},
                                                 pictureFocusedSlot: slot)
                                .environment(\.transcriberForcedInteractionState, .focused)
                                .frame(width: rem(620))
                        }
                    }
                })
            },
            gallery("page-tabs-narrow", "Tabs in places narrower than their row, with the last tab open. Settings tabs take their own widths where the names still fit. A narrower row scrolls, snaps to whole tabs, keeps the open tab in sight and fades 24 points with a caret where more follow. Tabs with actions keep the rule on the tab line when the actions take a line of their own", width: 700) {
                AnyView(VStack(alignment: .leading, spacing: rem(16)) {
                    ForEach([CGFloat(620), 540, 420], id: \.self) { width in
                        FrameTabs().frame(width: rem(width))
                    }
                    FrameUnderlineTabs().frame(width: rem(260))
                    // The same tabs with actions: on one line, without the key caps, then over them.
                    ForEach([CGFloat(660), 560, 320], id: \.self) { width in
                        FrameTabsWithActions().frame(width: rem(width))
                    }
                })
            },
            gallery("page-actions-edge", "Page actions over a column: the first and the last word stand on its edges while the plate of an open action hangs outside", width: 700) {
                AnyView(pageActions)
            },
            gallery("page-scroll-column", "A short page and a long page under one pinned header with the always-shown scroll bars: each trailing inset exceeds its leading one by the bar width and all edges still stand on one line", width: 940, showsScrollBars: true) {
                AnyView(HStack(alignment: .top, spacing: rem(20)) {
                    scrollPage(rows: 2)
                    scrollPage(rows: 14)
                })
            },
        ]
    }

    // MARK: - BARS
    private static func widths(_ row: @escaping (CGFloat) -> some View) -> some View {
        VStack(alignment: .leading, spacing: rem(12)) {
            ForEach([CGFloat(1200), 903, 760, 620, 480, 451], id: \.self) { width in row(width) }
        }
    }

    /// One bar at a width in unzoomed points, with that width above it and both ends marked.
    private static func bar(_ width: CGFloat, @ViewBuilder _ content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: rem(4)) {
            Text("\(Int(width))")
                .font(TranscriberTheme.metadata())
                .foregroundStyle(TranscriberTheme.textTertiary)
            content()
                .frame(width: rem(width))
                .overlay {
                    Rectangle().strokeBorder(TranscriberTheme.listHairline, lineWidth: TranscriberTheme.hairline)
                        .allowsHitTesting(false)
                }
        }
    }

    private static var listBar: some View {
        TranscriberActionBar(
            title: "Dictations", context: "8 dictations", titleSymbol: .microphone,
            notice: AnyView(Text("Tip: hold the key to speak")
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(1)),
            hintLabel: "Find", hintShortcut: TranscriberShortcut("f", .command),
            secondaryLabel: "Paste to front app", secondaryShortcut: ActivityShortcuts.paste,
            primaryLabel: "Copy", onAsk: {}, onActions: {})
    }

    private static var editBar: some View {
        TranscriberActionBar(
            title: "People", titleSymbol: .identificationCard, onAsk: {}, onActions: {}, placement: .headerWithRule,
            editSession: .draft(context: "Avery Quinn · Email", isDirty: true, errorCount: 1))
    }

    private static var markedBar: some View {
        TranscriberActionBar(
            title: "Dictionary", context: "3 selected", titleSymbol: .bookBookmark,
            itemActions: [
                TranscriberActionBarItem(id: "clear", label: "Clear", kind: .quiet, shortcut: .escape),
                TranscriberActionBarItem(id: "delete", label: "Delete…", kind: .destructive, spoken: "Delete 3 words…"),
                TranscriberActionBarItem(id: "tag", label: "Add tag"),
                TranscriberActionBarItem(id: "match", label: "Set match", choices: [
                    TranscriberActionSection(id: "match", title: "Match", actions: [
                        TranscriberAction(id: "85", title: "85 percent", symbol: "waveform"),
                    ]),
                ]),
            ],
            onAsk: {}, onActions: {}, placement: .headerWithRule)
    }

    private static var countBar: some View {
        TranscriberActionBar(
            title: "Settings / Models", context: "12 models", titleSymbol: .gearSix,
            hintLabel: "Find", hintShortcut: TranscriberShortcut("f", .command),
            secondaryLabel: "Set active", primaryLabel: "Download", onAsk: {}, onActions: {}, placement: .headerWithRule)
    }

    private static var longNameBar: some View {
        TranscriberActionBar(
            title: "Client workshops and planning sessions",
            detail: "8 meetings · 5h 10m", titleSymbol: .userSound,
            secondaryLabel: "Move", secondaryShortcut: MeetingsBottomEdge.moveShortcut,
            primaryLabel: "Open meeting", onAsk: {}, onActions: {})
    }

    private static var notesBar: some View {
        TranscriberActionBar(
            title: "Notes", titleSymbol: .waveform, savedStatus: "Saved on this Mac",
            history: TranscriberActionBarHistory(canUndo: true, canRedo: false, onUndo: {}, onRedo: {}),
            primaryLabel: "Copy", primaryShortcut: MeetingDetailShortcuts.copy, onAsk: {}, onActions: {})
    }

    private static var filledBar: some View {
        TranscriberActionBar(
            title: "Settings", titleSymbol: .gearSix, primaryLabel: "Find",
            primaryShortcut: TranscriberShortcut("f", .command), primaryProminence: .filled,
            onAsk: {}, onActions: {}, placement: .headerWithRule)
    }

    private static var footerBar: some View {
        TranscriberActionBar(
            title: "Search", detail: "12 results in all meetings", primaryLabel: "Open meeting",
            onActions: {}, onClose: {}, placement: .footer)
    }

    private static let focusSlots: [TranscriberActionBarFocusedSlot] = [.hint, .primary, .ask, .actions]

    private static func focusName(_ slot: TranscriberActionBarFocusedSlot) -> String {
        switch slot {
        case .hint: return "Find"
        case .primary: return "Copy"
        case .ask: return "Ask"
        case .actions: return "Actions"
        case .secondary: return "Second"
        case .pageAction: return "Page action"
        case .close: return "Close"
        case .cancel: return "Cancel"
        case .save: return "Save"
        case .item(_): return "Item"
        }
    }

    // MARK: - PAGE ACTIONS AND COLUMN
    private static var pageActions: some View {
        VStack(alignment: .leading, spacing: rem(12)) {
            ForEach([CGFloat(0), TranscriberPageGrid.listTextInset], id: \.self) { inset in
                VStack(spacing: 0) {
                    HStack(spacing: 0) {
                        TranscriberPageActions(actions: [
                            TranscriberPageAction(id: "copy", title: "Copy notes", symbol: "doc.on.doc", isActive: true),
                        ], wordInset: inset).fixedSize()
                        Spacer(minLength: 0)
                        TranscriberPageActions(actions: [
                            TranscriberPageAction(id: "move", title: "Move", symbol: "folder", isEnabled: false),
                            TranscriberPageAction(id: "export", title: "Export", showsChevron: true, isActive: true),
                        ], wordInset: inset).fixedSize()
                    }
                    Rectangle().fill(TranscriberTheme.listHairline).frame(height: TranscriberTheme.hairline)
                }
                .frame(width: rem(600))
            }
        }
        .padding(.leading, rem(12))
    }

    private static func scrollPage(rows: Int) -> some View {
        VStack(spacing: 0) {
            block(height: 28).transcriberPinnedPageColumn(maxWidth: 320)
                .padding(.bottom, TranscriberTheme.spacing8)
            TranscriberPageScroll(maxWidth: 320) {
                VStack(spacing: TranscriberTheme.spacing8) {
                    ForEach(0..<rows, id: \.self) { _ in block(height: 36) }
                }
            }
        }
        .frame(width: rem(430), height: rem(320))
        .overlay(alignment: .bottomTrailing) { scrollBar(rows: rows) }
        .background(TranscriberTheme.backgroundBase)
        .overlay { Rectangle().strokeBorder(TranscriberTheme.listHairline, lineWidth: TranscriberTheme.hairline) }
    }

    /// A picture taken off screen shows no scroller, so this draws one in the room the page leaves
    /// for it: under the pinned header, its knob sized by how much of the column is in view.
    private static func scrollBar(rows: Int) -> some View {
        let room = TranscriberScrollBarRoom.shared.width
        let viewport = rem(320) - rem(28) - TranscriberTheme.spacing8
        let content = CGFloat(rows) * rem(36) + CGFloat(rows - 1) * TranscriberTheme.spacing8
        let knob = viewport * min(1, viewport / content)
        return Capsule()
            .fill(TranscriberTheme.listBorder)
            .padding(.horizontal, room / 4)
            .frame(width: room, height: knob)
            .frame(height: viewport, alignment: .top)
    }

    private static func block(height: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
            .fill(TranscriberTheme.surfacePrimary)
            .frame(maxWidth: .infinity)
            .frame(height: rem(height))
    }

    // MARK: - HOST
    private static func gallery(_ name: String, _ state: String, width: CGFloat,
                                showsScrollBars: Bool = false, _ view: @escaping () -> AnyView) -> Shot {
        var shot = Shot(name: name, state: state, fitWidth: width, view: { _ in
            AnyView(view().padding(rem(20)).frame(maxWidth: .infinity, alignment: .topLeading)
                .background(TranscriberTheme.backgroundBase))
        }, canvas: .sheet, clearMargin: 20)
        shot.terms.showsScrollBars = showsScrollBars
        return shot
    }
}

// MARK: - TABS
private struct FrameTabs: View {
    @State private var selection = SettingsTab.allCases.last ?? .general

    var body: some View {
        TranscriberToolbarTabs(
            tabs: SettingsTab.allCases.map { TranscriberToolbarTab(id: $0, title: $0.title, symbol: $0.symbol) },
            selection: $selection, accessibilityLabel: "Settings sections", distributesWidth: true, scrolls: true)
    }
}

private struct FrameTabsWithActions: View {
    @State private var selection = "Notes"

    var body: some View {
        TranscriberUnderlineTabsBlock(
            options: ["Notes", "Transcript"], selection: $selection, accessibilityLabel: "Sample tabs",
            title: { $0 },
            shortcut: { $0 == "Notes" ? MeetingDetailShortcuts.notes : MeetingDetailShortcuts.transcript }
        ) { _ in
            // The actions of the Notes tab, titled and symboled by MeetingTabAction as the meeting
            // page titles them, so the gallery teaches the same words the app draws.
            TranscriberPageActions(actions: MeetingTabAction.actions(for: .notes).map { action in
                TranscriberPageAction(id: action.rawValue, title: action.title(hasTemplateChange: false),
                                      symbol: action.symbol, showsChevron: action == .template)
            }, wordInset: 0)
            .fixedSize(horizontal: true, vertical: false)
        }
    }
}

private struct FrameUnderlineTabs: View {
    @State private var selection = "Action items"

    var body: some View {
        TranscriberUnderlineTabs(options: ["Notes", "Transcript", "People", "Action items"], selection: $selection,
                                 accessibilityLabel: "Sample tabs", title: { $0 }, scrolls: true)
    }
}
